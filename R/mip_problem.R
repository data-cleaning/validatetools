# Shared with errorlocate: this file is based on version 1.5.0.9000 (commit ae8ffec). Differences
# are marked with "DIFFERS from errorlocate", see also issues/errorlocate-sync.md

# A mixed integer problem, independent of the solver that is used.

# There are no strict inequalities in a mip: `a*x < b` is solved as `a*x <= b - STRICT_EPS`. See
# `SOLVER_PASSES` for smaller differences.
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
# - `strict_eps`: the part of `rhs` that is caused by strict inequalities, see `linear_part()`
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
      A          = m$A,
      operator   = ifelse(is_strict, "<=", m$operator),
      rhs        = ifelse(is_strict, m$b - eps, m$b),
      cost       = cost,
      is_binary  = unname(get_mr_type(rules)[variables] == "binary"),
      strict_eps = ifelse(is_strict, eps, 0)
    ),
    class = "mip_problem"
  )
}

# Is a solution really a solution? Solvers use tolerances: with a big M of 1e7 a binary variable of
# 1e-6 counts as 0, but it still allows a value to change by 10. So round the binary variables and
# check the constraints in `rows`.
#
# `tol` is the deviation that is allowed, it is less than the margin of strict inequalities.
is_valid_solution <- function(problem, values, rows = TRUE, tol = 1e-7){
  x <- round_binary(problem, values)
  A <- problem$A[rows, , drop = FALSE]
  rhs <- problem$rhs[rows]
  terms <- A * rep(x, each = nrow(A))
  excess <- rowSums(terms) - rhs

  # allow for rounding errors, relative to the numbers in the constraint
  tol <- tol + 1e-5 * tol * (rowSums(abs(terms)) + abs(rhs))
  is_eq <- problem$operator[rows] == "=="
  is_ge <- problem$operator[rows] == ">="
  excess[is_eq] <- abs(excess[is_eq])
  excess[is_ge] <- -excess[is_ge]
  all(excess <= tol)
}

round_binary <- function(problem, values){
  values[problem$is_binary] <- round(values[problem$is_binary])
  values
}

# Which constraints have a real variable? The others have only binary variables.
is_linear_row <- function(problem){
  rowSums(problem$A[, !problem$is_binary, drop = FALSE] != 0) > 0
}

# Without big M ----------------------------------------------------------------
#
# DIFFERS from errorlocate, which does not have this part.
#
# A linear constraint that can be switched off has a binary variable: `a*x - M*z <= b`, see
# `soft_lin_rule()`. Rounding errors in `z` are multiplied with M. When the values of the binary
# variables are known, M is not needed: a constraint with z = 1 is dropped, and with z = 0 it is
# `a*x <= b`.

# The linear problem that is left for the (rounded) binary variables of a solution. `is_open` drops
# the margin of strict inequalities, which is needed for boundaries: the lower bound of `x > 1` is
# 1.
linear_part <- function(problem, values, is_open = FALSE){
  z <- round_binary(problem, values)[problem$is_binary]
  switches <- problem$A[, problem$is_binary, drop = FALSE] != 0
  is_off <- rowSums(switches[, z == 1, drop = FALSE]) > 0
  is_active <- is_linear_row(problem) & !is_off

  is_real <- !problem$is_binary
  problem$A <- problem$A[is_active, is_real, drop = FALSE]
  problem$operator <- problem$operator[is_active]
  problem$rhs <- (problem$rhs + if (is_open) problem$strict_eps else 0)[is_active]
  problem$cost <- problem$cost[is_real]
  problem$is_binary <- problem$is_binary[is_real]
  problem$strict_eps <- problem$strict_eps[is_active]
  problem
}

# Exclude a solution of which the linear part is not possible. Find the smallest group of active
# constraints that contradict each other: at least one of these must be switched off, so `sum(z) >=
# 1` for their variables `z`, which are now 0. The smaller the group, the more solutions are
# excluded at once.
#
# `is_possible` is a function that checks a linear problem. Returns NULL if there is nothing to
# switch off.
exclude_solution <- function(problem, values, is_possible){
  is_switch <- problem$is_binary &
    colSums(problem$A[is_linear_row(problem), , drop = FALSE] != 0) > 0
  active <- which(is_switch & round_binary(problem, values) == 0)

  is_conflict <- function(switches){
    values[is_switch] <- 1
    values[switches] <- 0
    !is_possible(linear_part(problem, values))
  }
  if (is_conflict(integer())){
    return(NULL)
  }
  conflict <- minimal_conflict(is_conflict, integer(), unname(active))

  problem$A <- rbind(problem$A, .exclude = as.numeric(seq_along(values) %in% conflict))
  problem$operator <- c(problem$operator, ">=")
  problem$rhs <- c(problem$rhs, 1)
  problem$strict_eps <- c(problem$strict_eps, 0)
  problem
}

# Units ------------------------------------------------------------------------
#
# DIFFERS from errorlocate, which scales with the values of a record.
#
# A solver has problems with a combination of small, large and big M numbers. So each variable gets
# its own unit: with `x = s * y` the constraint `a*x <= b` becomes `(a*s)*y <= b`. After that each
# constraint is divided by its largest coefficient. All units are powers of 2, so this has no
# rounding errors.

# Variables with constants between 1 and this value are not scaled. The constants are then at most
# 1/10 of the smallest big M, see `SOLVER_PASSES`
MAX_UNSCALED <- 1e4

# The unit of each real variable, based on the largest constant it is compared with
variable_unit <- function(rules){
  is_linear <- vapply(rules, function(r) any(r$type == "double"), TRUE)
  linear <- lapply(rules[is_linear], function(r){
    a <- abs(r$a[r$type[names(r$a)] == "double" & r$a != 0])
    list(a = a, b = abs(r$b))
  })
  size <- setNames(numeric(), character())
  for (r in linear){
    known <- size[names(r$a)]
    size[names(r$a)] <- pmax(r$b / r$a, known, na.rm = TRUE)
  }

  # `x == 1000 * y`: a variable that is not compared with a constant gets its size from other
  # variables
  repeat {
    n_unknown <- sum(size == 0)
    for (r in linear){
      variable <- names(r$a)
      unknown <- size[variable] == 0
      size[variable[unknown]] <- max(0, r$a * size[variable]) / r$a[unknown]
    }
    if (sum(size == 0) == n_unknown){
      break
    }
  }

  unit <- ifelse(size > MAX_UNSCALED, size / MAX_UNSCALED, pmin(size, 1))
  unit[size == 0] <- 1
  setNames(power_of_2(unit), names(size))
}

power_of_2 <- function(x) 2^round(log2(x))

# Set the units and the big M of the linear constraints
scale_rules <- function(rules, unit, M){
  lapply(rules, function(r){
    is_real <- r$type[names(r$a)] == "double"
    if (any(is_real)){
      a <- r$a[is_real] * unit[names(r$a)[is_real]]
      largest <- if (any(a != 0)) power_of_2(max(abs(a))) else 1
      r$a[is_real] <- a / largest
      r$b <- r$b / largest
      r$a[!is_real] <- -M # see `soft_lin_rule()`
    }
    r
  })
}
