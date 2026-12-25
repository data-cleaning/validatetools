#' Detect the allowed range for numerical variables
#' 
#' Detect for each numerical variable in a validation rule set, what its maximum and minimum allowed values are.
#' The rule set may constrain numerical variables to a subset of their values.
#' This allows for manual rule set checking: does rule set `x` overly constrain numerical values?
#' 
#' This procedure only finds minimum and maximum values, but misses gaps.
#' 
#' @seealso [detect_fixed_variables()]
#' @references Statistical Data Cleaning with R (2017), Chapter 8, M. van der Loo, E. de Jonge
#' @references Simplifying constraints in data editing (2015). Technical Report 2015|18, Statistics Netherlands, J. Daalmans
#' @example ./examples/detect_boundary.R
#' @export
#' @param x [validate::validator()] object, rule set to be checked
#' @param eps detected fixed values will have this precision.
#' @param ... currently not used
#' @family feasibility
#' @return [data.frame()] with columns "variable", "lowerbound", "upperbound".
detect_boundary_num <- function(x, eps = 1e-8, ...){
  x <- check_validator(x)
  boundary_num(clauses_to_miprules(to_feasible_clauses(x)), eps)
}

boundary_num <- function(mr, eps){
  variable <- get_variables_num(mr)
  mr <- fix_cat_domain(mr)
  digits <- -log(eps, 10)
  bound <- function(sign){
    vapply(variable, function(v) solve_boundary(mr, v, sign, unknown = -sign * Inf), 1)
  }
  data.frame(
    variable = variable,
    lowerbound = round(bound(1), digits),
    upperbound = round(bound(-1), digits),
    stringsAsFactors = FALSE
  )
}

# Lowest (sign = 1) or highest (sign = -1) value of a variable. `unknown` is returned if the solver finds no
# solution, for a numerical variable this means that there is no bound.
solve_boundary <- function(mr, variable, sign, unknown){
  lp <- translate_mip_lp(mr, objective = setNames(sign, variable))
  if (solve(lp) %in% c(0,1,4,12)){ # TODO warn if failure...
    lpSolveAPI::get.variables(lp)[match(variable, colnames(lp))]
  } else {
    unknown
  }
}


#' Detect domains for categorical variables
#' 
#' Detect the allowed values for categorical variables: the rule set may constrain
#' the categorical variables to a subset of their values.
#' `detect_boundary_cat()` finds the categories that are allowed by the rule set.
#' @example ./examples/detect_boundary.R
#' @param x [validate::validator()] object with rules
#' @param as_df return result as data.frame (before 0.4.5)
#' @param ... not used
#' @family feasibility
#' @return `data.frame` with columns `$variable`, `$value`, `$min`, `$max`. Each row is a 
#' category/value of a categorical variable.
#' @export
detect_boundary_cat <- function(x, ..., as_df = FALSE){
  x <- check_validator(x)
  bounds <- boundary_cat(clauses_to_miprules(to_clauses(x)))
  if (nrow(bounds) == 0){
    return(NULL)
  }
  if (isTRUE(as_df)){
    return(bounds)
  }
  vals <- bounds[bounds$max == 1, ]
  vals <- tapply(vals$value, vals$variable, c, simplify = FALSE)
  lapply(vals, function(x) x) # trick make an list array into a named list
}

boundary_cat <- function(mr){
  var_cat <- get_variables_cat(mr)
  mr <- fix_cat_domain(mr)
  bound <- function(sign, unknown){
    vapply(var_cat$bin_variable, function(v) solve_boundary(mr, v, sign, unknown), 1, USE.NAMES = FALSE)
  }
  cbind(var_cat[-1], min = bound(1, 0), max = bound(-1, 1))
}
