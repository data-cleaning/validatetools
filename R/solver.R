# Shared with errorlocate: this file is based on version 1.5.0.9000 (commit ae8ffec). Differences
# are marked with "DIFFERS from errorlocate", see also issues/errorlocate-sync.md

# Interface of a solver --------------------------------------------------------
#
# A solver has a method for each of these generics. There is only one solver: lpSolve. To add a
# solver, such as HiGHS: write a function that calls `new_solver()` and add these methods.
#
# DIFFERS from errorlocate: the solver is not an argument of the user facing functions.

# Solve a mip problem within `timeout` seconds. Returns the result of `mip_result()`.
solve_mip <- function(solver, problem, timeout = Inf){
  UseMethod("solve_mip")
}

# The solver to use when there is no result, because of numerical problems. NULL if there is none.
alternative_solver <- function(solver){
  UseMethod("alternative_solver")
}

new_solver <- function(name, options){
  structure(
    list(name = name, options = options),
    class = c(paste0("solver_", name), "solver")
  )
}

# The outcome of a solver. `outcome` is one of:
#
# - "optimal"   : the best solution
# - "feasible"  : a solution, but there may be a better one, e.g. because of the time limit
# - "unbounded" : there are solutions, with a cost that can be as low as you like
# - "infeasible": there is no solution
# - "timeout"   : no solution found within the time limit
# - "error"     : no solution because of another problem, e.g. numerical instability
#
# `status` is the code of the solver itself and `model` the solver specific problem.
#
# DIFFERS from errorlocate: "unbounded" is a separate outcome, a variable without a bound is a
# normal result.
mip_result <- function(problem, outcome, status, values = NULL, model = NULL){
  if (outcome %in% c("optimal", "feasible")){
    values <- setNames(values, colnames(problem$A))
    # the linear constraints are checked in `solve_miprules()`
    if (!is_valid_solution(problem, values, rows = !is_linear_row(problem))){
      outcome <- "error"
    }
  }
  list(
    outcome = outcome,
    status  = as.integer(status),
    values  = values,
    model   = model
  )
}

# Solving mip rules ------------------------------------------------------------

# Solve a list of mip rules, gives an error if it is not known whether there is a solution. Without
# an `objective` any solution is good enough.
#
# DIFFERS from errorlocate, which uses one big M and one margin for strict inequalities. The solver
# sees a binary variable below 1e-11 (`epsint`) as 0, so in a constraint with big M it can not see
# differences that are smaller than about `1e-11 * M`. With a large M small differences are lost,
# with a small M large values are. So the problem is solved with both:
SOLVER_PASSES <- list(
  list(M = 1e7, eps = 1e-3), # the values of errorlocate, `MAX_VALUE` and `STRICT_EPS`
  list(M = 1e5, eps = 1e-5)
)

# A solution is always checked without big M, so a solution of one of the passes is enough. The
# rules are infeasible when none of the passes finds a solution.
solve_miprules <- function(mr, objective = NULL){
  unit <- variable_unit(mr)
  mr <- fix_cat_domain(mr)

  passes <- SOLVER_PASSES
  has_big_m <- any(vapply(mr, function(r) length(unique(r$type)) == 2, TRUE))
  if (!has_big_m){
    passes <- passes[length(passes)]
  }

  best <- NULL
  for (pass in passes){
    problem <- mip_problem(scale_rules(mr, unit, pass$M), objective, eps = pass$eps)
    res <- solve_checked(problem)
    if (is.null(best) || res$cost < best$cost){
      best <- res
    }
    # there can not be a better solution
    if (best$outcome == "unbounded" || (is.null(objective) && best$outcome != "infeasible")){
      break
    }
  }
  if (!is.null(best$values)){
    best$values[names(unit)] <- unit * best$values[names(unit)]
  }
  best
}

# Solve a problem and check the linear part of the solution without big M. If it is not possible,
# that combination of constraints is excluded and the problem is solved again.
solve_checked <- function(problem){
  no_solution <- list(outcome = "infeasible", cost = Inf)
  is_possible <- function(linear){
    solve_or_stop(without_cost(linear))$outcome != "infeasible"
  }
  timeout <- get_timeout()
  start <- proc.time()[["elapsed"]]
  repeat {
    if (proc.time()[["elapsed"]] - start > timeout){
      stop_timeout(timeout)
    }
    res <- solve_or_stop(problem)
    if (res$outcome == "infeasible"){
      return(no_solution)
    }
    if (res$outcome == "unbounded"){
      return(list(outcome = "unbounded", cost = -Inf))
    }
    if (is_valid_solution(problem, res$values) || is_possible(linear_part(problem, res$values))){
      break
    }
    problem <- exclude_solution(problem, res$values, is_possible)
    if (is.null(problem)){
      return(no_solution)
    }
  }

  values <- round_binary(problem, res$values)
  is_real <- !problem$is_binary
  if (any(problem$cost[is_real] != 0)){
    # the exact value, not limited by big M or the margin of strict inequalities
    exact <- solve_or_stop(linear_part(problem, values, is_open = TRUE))
    if (exact$outcome == "unbounded"){
      return(list(outcome = "unbounded", cost = -Inf))
    }
    values[is_real] <- exact$values
  }
  list(outcome = res$outcome, cost = sum(problem$cost * values), values = values)
}

without_cost <- function(problem){
  problem$cost[] <- 0
  problem
}

# Solve a problem, stops if the solver has no answer.
solve_or_stop <- function(problem){
  any_solution <- all(problem$cost == 0)
  if (nrow(problem$A) == 0){ # no constraints
    outcome <- if (all(problem$cost == 0)) "optimal" else "unbounded"
    return(mip_result(problem, outcome, status = 0, values = numeric(ncol(problem$A))))
  }
  timeout <- get_timeout()
  solver <- solver_lpsolve(break.at.first = any_solution)

  res <- solve_mip(solver, problem, timeout)
  while (res$outcome == "error" && !is.null(solver <- alternative_solver(solver))){
    res <- solve_mip(solver, problem, timeout)
  }

  is_too_slow <- res$outcome == "timeout" || (res$outcome == "feasible" && !any_solution)
  if (is_too_slow){
    stop_timeout(timeout)
  }
  if (res$outcome == "error"){
    stop(
      "The solver could not find out if the rules can be satisfied (status ", res$status, "). ",
      "This can happen when the rules contain very large and very small numbers.",
      call. = FALSE
    )
  }
  res
}

# number of seconds for one problem. A check of a rule set solves many problems, most take
# milliseconds
DEFAULT_TIMEOUT <- 60

get_timeout <- function(){
  timeout <- getOption("validatetools.timeout", DEFAULT_TIMEOUT)
  if (!is.numeric(timeout) || length(timeout) != 1 || is.na(timeout) || timeout <= 0){
    stop("Option `validatetools.timeout` should be a positive number of seconds.", call. = FALSE)
  }
  timeout
}

stop_timeout <- function(timeout){
  stop(
    "The time limit of ", timeout, " seconds was reached. Check a smaller part of the rules, or increase ",
    "the limit, e.g. `options(validatetools.timeout = ", 10 * timeout, ")`.",
    call. = FALSE
  )
}
