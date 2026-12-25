# Shared with errorlocate: this file is based on version 1.5.0.9000 (commit ae8ffec). Differences
# are marked with "DIFFERS from errorlocate", see also issues/errorlocate-sync.md

# Interface to lpSolveAPI, see "Interface of a solver" in solver.R

# The meaning of the status codes of `lpSolveAPI::solve.lpExtPtr()`
LP_OUTCOME <- c(
  "0"  = "optimal",
  "1"  = "feasible",   # sub optimal, e.g. the best one within the time limit
  "2"  = "infeasible",
  "3"  = "unbounded",  # DIFFERS from errorlocate
  "4"  = "optimal",    # degenerate
  "5"  = "error",      # numerical failure
  "6"  = "error",      # process aborted
  "7"  = "timeout",
  "9"  = "optimal",    # presolved
  "10" = "error",      # branch and bound failed
  "11" = "error",      # branch and bound stopped
  "12" = "feasible",   # a feasible branch and bound found
  "13" = "infeasible"  # no feasible branch and bound found
)

# These settings had no errors in a comparison of random rules with brute force.
#
# DIFFERS from errorlocate:
# - no presolve: with `presolve = "rows"` lpSolve sometimes reports a wrong status or does not stop
#   at all
# - `bb.rule`: the order in which binary variables are chosen. With the default some checks of a
#   rule set with 100 rules take more than a second, with this rule a few milliseconds
# - the default `epsd` (1e-9): with 1e-12 it sometimes finds a solution that is not valid
#
# With very small values for `epsint` and `epspivot`, such as 1e-15, it misses solutions.
solver_lpsolve <- function(...){
  defaults <- list(
    presolve = "none",
    epsint   = 1e-11,
    epspivot = 1e-9,
    bb.rule  = "pseudononint"
  )
  new_solver("lpsolve", utils::modifyList(defaults, list(...)))
}

#' @export
solve_mip.solver_lpsolve <- function(solver, problem, timeout = Inf){
  options <- solver$options
  # lpSolve only accepts whole seconds and uses 0 for "no limit"
  options$timeout <- if (is.finite(timeout)) ceiling(timeout) else 0

  lp <- lpsolve_model(problem, options)
  status <- lpSolveAPI::solve.lpExtPtr(lp)

  outcome <- unname(LP_OUTCOME[as.character(status)])
  if (is.na(outcome)){
    outcome <- "error"
  }
  values <- lpSolveAPI::get.variables(lp)
  if (outcome == "optimal" && any(abs(values[problem$cost != 0]) >= LP_INFINITE)){
    outcome <- "unbounded"
  }
  mip_result(problem, outcome, status, values, model = lp)
}

# lpSolve sometimes reports a huge value, such as 5e33, for a variable without a bound
LP_INFINITE <- 1e15

# Settings to try, in this order, after a numerical failure (status 5). These solved all failures
# in a test with random rules.
#
# DIFFERS from errorlocate
LP_ALTERNATIVES <- list(
  list(epsint = 1e-9),
  list(simplextype = c("primal", "primal"))
)

#' @export
alternative_solver.solver_lpsolve <- function(solver){
  attempt <- if (is.null(solver$attempt)) 1 else solver$attempt + 1
  if (attempt > length(LP_ALTERNATIVES)){
    return(NULL)
  }
  any_solution <- isTRUE(solver$options$break.at.first)
  options <- c(LP_ALTERNATIVES[[attempt]], break.at.first = any_solution)
  solver <- do.call(solver_lpsolve, options)
  solver$attempt <- attempt
  solver
}

#' Translate mip rules into an lpSolve problem
#'
#' @param rules `list` of [mip_rule()] objects.
#' @param objective named `numeric` with the cost of variables, this is minimized.
#' @param eps a mixed integer problem has no strict inequalities: `x < b` is solved as
#' `x <= b - eps`.
#' @param ... options for lpSolve, see [lpSolveAPI::lp.control.options()].
#' @return an `lpSolveAPI` object.
#' @keywords internal
translate_mip_lp <- function(rules, objective = NULL, eps = STRICT_EPS, ...){
  lpsolve_model(mip_problem(rules, objective, eps), solver_lpsolve(...)$options)
}

#' @importFrom lpSolveAPI dimnames<-.lpExtPtr
lpsolve_model <- function(problem, options = list()){
  A <- problem$A
  lp <- lpSolveAPI::make.lp(nrow = nrow(A), ncol = ncol(A))
  do.call(lpSolveAPI::lp.control, c(list(lp), options))
  dimnames(lp) <- dimnames(A)

  for (v in seq_len(ncol(A))){
    lpSolveAPI::set.column(lp, v, A[,v])
  }

  binary <- which(problem$is_binary)
  if (length(binary)){
    lpSolveAPI::set.type(lp, binary, "binary")
  }
  real <- which(!problem$is_binary)
  if (length(real)){
    lpSolveAPI::set.type(lp, real, "real")
    lpSolveAPI::set.bounds(lp, lower = rep(-Inf, length(real)), columns = real)
  }

  has_cost <- which(problem$cost != 0)
  if (length(has_cost)){
    lpSolveAPI::set.objfn(lp, unname(problem$cost[has_cost]), has_cost)
  }

  lpSolveAPI::set.constr.type(lp, types = sub("==", "=", problem$operator, fixed = TRUE))
  lpSolveAPI::set.constr.value(lp, problem$rhs)
  lp
}
