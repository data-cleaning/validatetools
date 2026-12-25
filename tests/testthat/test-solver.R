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
  it("has other settings for numerical problems", {
    solver <- solver_lpsolve(break.at.first = TRUE)
    for (i in seq_along(LP_ALTERNATIVES)){
      solver <- alternative_solver(solver)
      expect_s3_class(solver, "solver_lpsolve")
      expect_true(solver$options$break.at.first)
    }
    expect_null(alternative_solver(solver))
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
  it("a solution with invalid binary variables", {
    local_mocked_bindings(solve_mip = fake_solver("optimal", values = c("A:a" = 0)))
    rules <- list(mip_rule(c("A:a" = 1), "==", 1, rule = "r1", type = c("A:a" = "binary")))
    expect_error(solve_miprules(rules), "could not find out")
  })
  it("tries the alternative first", {
    solve_twice <- function(solver, problem, timeout){
      is_first <- is.null(solver$attempt)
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

describe("linear part without big M", {
  # x > 0 can be switched off with z1 and x <= 0 with z2
  switched <- function(op, b, a, z){
    type <- setNames(c("double", "binary"), c("x", z))
    mip_rule(c(x = a, setNames(-1e7, z)), op, b, rule = z, type = type)
  }
  problem <- mip_problem(list(switched("<", 0, -1, "z1"), switched("<=", 0, 1, "z2")), c(x = 1))
  values <- c(x = 0, z1 = 0, z2 = 0)

  it("has only the constraints that are active", {
    expect_equal(nrow(linear_part(problem, values)$A), 2)
    linear <- linear_part(problem, c(x = 5, z1 = 1e-9, z2 = 1))
    expect_equal(linear$A, matrix(-1, dimnames = list(rule = "z1", variable = "x")))
    expect_equal(linear$rhs, -STRICT_EPS, ignore_attr = TRUE)
    expect_equal(linear_part(problem, c(x = 5, z1 = 0, z2 = 1), is_open = TRUE)$rhs, 0, ignore_attr = TRUE)
  })
  it("excludes a solution that is not possible", {
    is_possible <- function(linear) nrow(linear$A) < 2
    excluded <- exclude_solution(problem, values, is_possible)
    expect_equal(excluded$A[3, ], c(x = 0, z1 = 1, z2 = 1))
    expect_equal(excluded$rhs[3], 1, ignore_attr = TRUE)
    expect_null(exclude_solution(problem, values, function(linear) FALSE))
  })
})

describe("variable_unit", {
  unit_of <- function(...){
    rules <- list(...)
    names(rules) <- paste0("r", seq_along(rules))
    variable_unit(clauses_to_miprules(lapply(rules, as_dnfs)))
  }
  it("does not change normal numbers", {
    expect_equal(unit_of(quote(x > 1), quote(x < 5000), quote(y > x)), c(x = 1, y = 1))
  })
  it("is a power of 2 for large and small numbers", {
    unit <- unit_of(quote(x > 5e7), quote(y < 0.001))
    expect_equal(log2(unit), round(log2(unit)))
    expect_gt(unit[["x"]], 1000)
    expect_lt(unit[["y"]], 0.01)
  })
  it("uses related variables", {
    unit <- unit_of(quote(x > 5e7), quote(y == 1000 * x), quote(z > y))
    expect_equal(log2(unit[["y"]] / unit[["x"]]), 10)
    expect_equal(unit[["z"]], unit[["y"]])
  })
})
