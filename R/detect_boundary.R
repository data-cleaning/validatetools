#' Which range of values is allowed for numerical variables?
#'
#' Finds the lowest and highest value of each numerical variable that is allowed by the combination
#' of all rules. This is an easy check with common sense: is it right that `income` can not be
#' larger than 5000? If not, one of the rules is too strict.
#'
#' - `-Inf` and `Inf` mean that the rules have no lower or upper bound.
#' - A bound can be a value that is not allowed itself: the lower bound of `x > 1` is 1.
#' - Values within the range are not always allowed: the rule `x < 1 | x > 5` leaves a gap that is
#'   not shown.
#'
#' @inheritSection validatetools Supported rules
#' @seealso [detect_fixed_variables()] for variables with only one possible value.
#' @references Statistical Data Cleaning with Applications in R (2018), Chapter 8, M. van der Loo
#'   and E. de Jonge
#' @references Simplifying constraints in data editing (2015). Technical Report 2015|18, Statistics
#'   Netherlands, J. Daalmans
#' @example ./examples/detect_boundary.R
#' @export
#' @param x [validate::validator()] object with the rules. The rules should not contradict each
#'   other, see [is_infeasible()].
#' @param eps precision of the bounds: they are rounded to this value.
#' @param ... not used
#' @family feasibility
#' @return [data.frame()] with a row for each numerical variable and columns "variable",
#'   "lowerbound" and "upperbound".
detect_boundary_num <- function(x, eps = 1e-8, ...){
  x <- check_validator(x)
  boundary_num(clauses_to_miprules(to_feasible_clauses(x)), eps)
}

boundary_num <- function(mr, eps){
  variable <- get_variables_num(mr)
  digits <- -log(eps, 10)
  bound <- function(sign){
    vapply(variable, function(v) solve_boundary(mr, v, sign), 1)
  }
  data.frame(
    variable = variable,
    lowerbound = round(bound(1), digits),
    upperbound = round(bound(-1), digits),
    stringsAsFactors = FALSE
  )
}

# Lowest (sign = 1) or highest (sign = -1) value of a variable, given that the rules are feasible.
solve_boundary <- function(mr, variable, sign){
  res <- solve_miprules(mr, objective = setNames(sign, variable))
  if (res$outcome == "infeasible"){
    stop("The solver found no boundary for `", variable, "`, but the rules are feasible.", call. = FALSE)
  }
  if (res$outcome == "unbounded") -sign * Inf else res$values[[variable]]
}


#' Which values are allowed for categorical variables?
#'
#' Finds the categories of each categorical variable, and the values of each logical variable, that
#' are allowed by the combination of all rules. If a category is missing in the result, the rules
#' make it impossible. Check if that is intended: [detect_contradicting_if_rules()] can show the
#' cause.
#'
#' Only categories that are used in the rules are known. A rule with all categories, e.g.
#' `job %in% c("employed", "none")`, makes the result complete.
#'
#' @inheritSection validatetools Supported rules
#' @example ./examples/detect_boundary.R
#' @param x [validate::validator()] object with the rules. The rules should not contradict each
#'   other, see [is_infeasible()].
#' @param as_df if `TRUE`, return a `data.frame` that also has the categories that are not allowed.
#' @param ... not used
#' @family feasibility
#' @return named `list` with the allowed values of each variable, or `NULL` if there are no
#'   categorical variables. If `as_df = TRUE`: a `data.frame` with a row for each category and
#'   columns `variable`, `value`, `min` and `max`. With `max = 0` the category is not allowed, with
#'   `min = 1` it is the only category that is allowed.
#' @export
detect_boundary_cat <- function(x, ..., as_df = FALSE){
  x <- check_validator(x)
  bounds <- boundary_cat(clauses_to_miprules(to_feasible_clauses(x)))
  if (nrow(bounds) == 0){
    return(NULL)
  }
  if (isTRUE(as_df)){
    attr(bounds, "logical") <- NULL
    return(bounds)
  }
  vals <- bounds[bounds$max == 1, ]
  is_logical <- vals$variable %in% attr(bounds, "logical")
  c(
    split(vals$value[!is_logical], vals$variable[!is_logical]),
    split(as.logical(vals$value[is_logical]), vals$variable[is_logical])
  )
}

# The lowest and highest value of the binary variable of each category: `max = 0` is a category
# that is not allowed, `min = 1` is the only one that is allowed. The attribute "logical" has the
# names of the logical variables.
boundary_cat <- function(mr){
  bound <- function(variable, sign){
    round(vapply(variable, function(v) solve_boundary(mr, v, sign), 1, USE.NAMES = FALSE))
  }
  var_cat <- get_variables_cat(mr)
  categories <- cbind(
    var_cat[-1],
    min = bound(var_cat$bin_variable, 1),
    max = bound(var_cat$bin_variable, -1)
  )

  # a logical is one binary variable: FALSE is the opposite of TRUE
  var_lgl <- get_variables_logical(mr)
  min_true <- bound(var_lgl, 1)
  max_true <- bound(var_lgl, -1)
  logicals <- data.frame(
    variable = rep(var_lgl, 2),
    value    = rep(c("TRUE", "FALSE"), each = length(var_lgl)),
    min      = c(min_true, 1 - max_true),
    max      = c(max_true, 1 - min_true),
    stringsAsFactors = FALSE
  )
  logicals <- logicals[order(match(logicals$variable, var_lgl)), ]

  bounds <- rbind(categories, logicals)
  rownames(bounds) <- NULL
  attr(bounds, "logical") <- var_lgl
  bounds
}
