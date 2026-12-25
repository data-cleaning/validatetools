# Shared with errorlocate: this file is based on version 1.5.0.9000 (commit ae8ffec). Differences are
# marked with "DIFFERS from errorlocate", see also issues/errorlocate-sync.md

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

# These settings had no errors in a comparison of 60,000 random problems with brute force.
#
# DIFFERS from errorlocate:
# - no presolve: with `presolve = "rows"` lpSolve sometimes reports a wrong status or does not stop at all
# - the default `epsd` (1e-9): with 1e-12 it sometimes finds a solution that is not valid
#
# With smaller values for `epsint` and `epspivot`, such as 1e-15, it misses solutions.
solver_lpsolve <- function(...){
  defaults <- list(
    presolve = "none",
    epsint   = 1e-11,
    epspivot = 1e-9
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
  mip_result(problem, outcome, status, lpSolveAPI::get.variables(lp), model = lp)
}

# Other tolerances can solve a numerical problem
#' @export
alternative_solver.solver_lpsolve <- function(solver){
  if (solver$options$epspivot == 1e-11){
    return(NULL)
  }
  solver$options$epspivot <- 1e-11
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
