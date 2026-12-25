# Shared with errorlocate: this file is based on version 1.5.0.9000 (commit ae8ffec). Differences are
# marked with "DIFFERS from errorlocate", see also issues/errorlocate-sync.md

# A mixed integer problem, independent of the solver that is used.

# There are no strict inequalities in a mip: `a*x < b` is solved as `a*x <= b - STRICT_EPS`
STRICT_EPS <- 1e-3

# Translate a list of mip rules into a mip problem:
#
#     minimize cost * x   such that   A * x (operator) rhs
#
# in which `x` is a vector with binary (0 or 1) and real variables.
#
# DIFFERS from errorlocate:
# - the cost can be negative: the upper bound of `x` is found by minimizing `-x`
# - no `sos1`: domains of categorical variables are linear constraints, see `fix_cat_domain()`
# - no `sos2` and `observed`: these are for logarithms and the values of a record
mip_problem <- function(rules, objective = NULL, eps = STRICT_EPS){
  m <- get_mr_matrix(rules)
  variables <- colnames(m$A)

  unknown <- setdiff(names(objective), variables)
  if (length(unknown)){
    stop("Invalid objective function, unknown: ", paste(unknown, collapse = ", "), call. = FALSE)
  }
  cost <- setNames(numeric(length(variables)), variables)
  cost[names(objective)] <- objective

  is_strict <- m$operator == "<"
  structure(
    list(
      A         = m$A,
      operator  = ifelse(is_strict, "<=", m$operator),
      rhs       = ifelse(is_strict, m$b - eps, m$b),
      cost      = cost,
      is_binary = get_mr_type(rules)[variables] == "binary"
    ),
    class = "mip_problem"
  )
}

# Is a solution really a solution? Solvers use tolerances: with a big M of 1e7 a binary variable of
# 1e-6 counts as 0, but it still allows a value to change by 10. So round the binary variables and
# check all constraints.
#
# `tol` is the deviation that is allowed: more than the accuracy of lpSolve (about 1e-5) and less than
# `STRICT_EPS`.
is_valid_solution <- function(problem, values, tol = STRICT_EPS / 10){
  x <- values
  x[problem$is_binary] <- round(x[problem$is_binary])
  terms <- problem$A * rep(x, each = nrow(problem$A))
  excess <- rowSums(terms) - problem$rhs

  # allow for rounding errors, relative to the numbers in the constraint
  tol <- tol + 1e-5 * tol * (rowSums(abs(terms)) + abs(problem$rhs))
  is_eq <- problem$operator == "=="
  is_ge <- problem$operator == ">="
  excess[is_eq] <- abs(excess[is_eq])
  excess[is_ge] <- -excess[is_ge]
  all(excess <= tol)
}
