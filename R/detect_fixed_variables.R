#' Detect fixed variables
#' 
#' Detects variables that are constrained by the rule set to have one fixed value.
#' To simplify a rule set, these variables can be substituted with their value.
#' See examples.
#' @example ./examples/detect_fixed_variables.R
#' @seealso [simplify_fixed_variables()]
#' @param x [validate::validator()] object with the validation rules.
#' @param eps detected fixed values will have this precission.
#' @param ... not used.
#' @family redundancy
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
  if (length(fixed)) fixed
}

#' Simplify fixed variables
#' 
#' Detect variables of which the values are restricted to a single value by the
#' rule set. Simplify the rule set by replacing fixed variables with these values.
#' 
#'   
#' @export
#' @example ./examples/detect_fixed_variables.R
#' @param x [validate::validator()] object with validation rules
#' @param eps detected fixed values will have this precission.
#' @param ... passed to [substitute_values()].
#' @family redundancy
#' @return [validate::validator()] object in which 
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
