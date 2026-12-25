# a solver that always has the same outcome
fake_solver <- function(outcome, values = NULL){
  function(solver, problem, timeout){
    mip_result(problem, outcome, status = 99, values = values)
  }
}

x_rule <- function(op, b, a = c(x = 1)){
  mip_rule(a, op, b, rule = paste0("x", op, b), type = c(x = "double"))
}

describe("mip_problem", {
  it("translates strict inequalities", {
    problem <- mip_problem(list(x_rule("<", 2), x_rule("<=", 3), x_rule("==", 1)))
    expect_equal(problem$operator, c("<=", "<=", "=="), ignore_attr = TRUE)
    expect_equal(problem$rhs, c(2 - STRICT_EPS, 3, 1), ignore_attr = TRUE)
  })
  it("stops for an unknown variable in the objective", {
    expect_error(mip_problem(list(x_rule("<=", 2)), c(zz = 1)), "zz")
  })
})

describe("is_valid_solution", {
  problem <- mip_problem(list(
    mip_rule(c(x = 1, b = -1e7), "<=", 0, rule = "r1", type = c(x = "double", b = "binary")),
    x_rule("==", 5)
  ))
  it("accepts a solution", {
    expect_true(is_valid_solution(problem, c(x = 5, b = 1)[colnames(problem$A)]))
  })
  it("does not accept a value that is wrong", {
    expect_false(is_valid_solution(problem, c(x = 6, b = 1)[colnames(problem$A)]))
  })
  it("does not accept a binary variable that is almost 0", {
    expect_false(is_valid_solution(problem, c(x = 5, b = 1e-6)[colnames(problem$A)]))
  })
})

describe("solve_mip with lpSolve", {
  outcome <- function(rules, objective = NULL){
    solve_mip(solver_lpsolve(), mip_problem(rules, objective), timeout = 10)$outcome
  }
  it("finds the best solution", {
    res <- solve_mip(solver_lpsolve(), mip_problem(list(x_rule("<=", 2)), c(x = -1)), timeout = 10)
    expect_equal(res$outcome, "optimal")
    expect_equal(res$values, c(x = 2))
  })
  it("knows infeasible and unbounded", {
    expect_equal(outcome(list(x_rule("<=", 2), x_rule("<=", -3, a = c(x = -1)))), "infeasible")
    expect_equal(outcome(list(x_rule("<=", 2)), c(x = 1)), "unbounded")
  })
  it("has one alternative", {
    alternative <- alternative_solver(solver_lpsolve())
    expect_s3_class(alternative, "solver_lpsolve")
    expect_null(alternative_solver(alternative))
  })
})

describe("no result of the solver is not the same as infeasible", {
  rules <- validator(r1 = x > 1, r2 = x < 0)

  it("time limit", {
    local_mocked_bindings(solve_mip = fake_solver("timeout"))
    expect_error(is_infeasible(rules, verbose = FALSE), "time limit of 60 seconds")
  })
  it("a solution that may not be the best one", {
    local_mocked_bindings(solve_mip = fake_solver("feasible", values = c(x = 0)))
    expect_error(solve_miprules(list(x_rule("<=", 2)), c(x = 1)), "time limit")
    expect_equal(solve_miprules(list(x_rule("<=", 2)))$outcome, "feasible")
  })
  it("numerical problems", {
    local_mocked_bindings(solve_mip = fake_solver("error"))
    expect_error(is_infeasible(rules, verbose = FALSE), "could not find out")
  })
  it("a solution that is not valid", {
    local_mocked_bindings(solve_mip = fake_solver("optimal", values = c(x = 9)))
    expect_error(solve_miprules(list(x_rule("<=", 2))), "could not find out")
  })
  it("tries the alternative first", {
    solve_twice <- function(solver, problem, timeout){
      is_first <- solver$options$epspivot == solver_lpsolve()$options$epspivot
      mip_result(problem, if (is_first) "error" else "infeasible", status = 99)
    }
    local_mocked_bindings(solve_mip = solve_twice)
    expect_equal(solve_miprules(list(x_rule("<=", 2)))$outcome, "infeasible")
  })
})

describe("option validatetools.timeout", {
  rules <- validator(x > 1)
  with_timeout <- function(timeout, expr){
    old <- options(validatetools.timeout = timeout)
    on.exit(options(old))
    expr
  }
  it("is used", {
    used <- NULL
    local_mocked_bindings(solve_mip = function(solver, problem, timeout){
      used <<- timeout
      mip_result(problem, "infeasible", status = 2)
    })
    with_timeout(5, is_infeasible(rules, verbose = FALSE))
    expect_equal(used, 5)
  })
  it("can be infinite", {
    expect_false(with_timeout(Inf, is_infeasible(rules, verbose = FALSE)))
  })
  it("should be a positive number", {
    expect_error(with_timeout("a", is_infeasible(rules, verbose = FALSE)), "validatetools.timeout")
    expect_error(with_timeout(0, is_infeasible(rules, verbose = FALSE)), "validatetools.timeout")
  })
})
