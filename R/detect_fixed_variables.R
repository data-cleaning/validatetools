#' Which variables can have only one value?
#'
#' Finds variables for which the rules allow exactly one value. For example, `x >= 0` and `x <= 0`
#' together mean `x == 0`. This may be a mistake in the rules. If it is intended, the rules can be
#' simplified with [simplify_fixed_variables()].
#'
#' @inheritSection validatetools Supported rules
#' @example ./examples/detect_fixed_variables.R
#' @seealso [simplify_fixed_variables()]
#' @param x [validate::validator()] object with the rules. The rules should not contradict each
#'   other, see [is_infeasible()].
#' @param eps largest difference between the lowest and highest value of a numerical variable that
#'   is seen as fixed.
#' @param ... not used.
#' @family redundancy
#' @return named `list` with the value of each fixed variable, or `NULL` if there are none.
#' @export
detect_fixed_variables <- function(x, eps = x$options("lin.eq.eps"), ...){
  x <- check_validator(x)
  mr <- clauses_to_miprules(to_feasible_clauses(x))

  num <- boundary_num(mr, eps)
  num <- num[num$upperbound - num$lowerbound <= eps, ]
  cat <- boundary_cat(mr)
  is_logical <- cat$variable %in% attr(cat, "logical")
  is_fixed <- cat$min == 1
  lgl <- cat[is_fixed & is_logical, ]
  cat <- cat[is_fixed & !is_logical, ]

  fixed <- c(
    as.list(setNames(num$lowerbound, num$variable)),
    as.list(setNames(cat$value, cat$variable)),
    as.list(setNames(as.logical(lgl$value), lgl$variable))
  )
  if (length(fixed)) fixed else NULL
}

#' Replace variables that can have only one value
#'
#' Finds the variables that can have only one value with [detect_fixed_variables()], and fills in
#' these values in all rules with [substitute_values()]. The rules become shorter, and a rule such
#' as `x == 0` is added for each fixed variable, so the result accepts the same data as the
#' original.
#'
#' @inheritSection substitute_values Metadata
#' @export
#' @example ./examples/detect_fixed_variables.R
#' @param x [validate::validator()] object with the rules.
#' @param eps largest difference between the lowest and highest value of a numerical variable that
#'   is seen as fixed.
#' @param ... passed to [substitute_values()].
#' @family redundancy
#' @return [validate::validator()] object in which the fixed variables are replaced with their
#'   value.
simplify_fixed_variables <- function(x, eps = 1e-8, ...){
  x <- check_validator(x)
  fv <- detect_fixed_variables(x, eps = eps, ...)
  if (length(fv)) {
    substitute_values(x, .values = fv, ...)
  } else {
    message("No fixed values found.")
    x
  }
}
