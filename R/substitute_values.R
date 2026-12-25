#' Fill in the value of a variable
#'
#' Replaces variables with a value, and simplifies the rules that use them. This is useful to see
#' which rules are left for a certain group, e.g. everybody with `job = "none"`, or to fill in a
#' parameter, e.g. `max_height = 250`.
#'
#' Rules that are always true for these values are removed. Rules that are never true are also
#' removed, with a warning: the values are not allowed by the rules.
#'
#' @section Metadata:
#' Rules keep their name, label and other metadata. A rule that is changed has origin
#' "validatetools", and the original rule is added to its description.
#' @example ./examples/substitute_values.R
#' @param .x [validate::validator()] object with the rules. The rules should not contradict each
#'   other, see [is_infeasible()].
#' @param .values named `list` with one value for each variable.
#' @param .add_constraints if `TRUE`, add a rule such as `job == "none"` for each value.
#' @param ... values of variables, e.g. `job = "none"`. Can be combined with `.values`.
#' @family redundancy
#' @return [validate::validator()] object in which the variables are replaced with their value.
#' @export
substitute_values <- function (.x, .values = list(), ..., .add_constraints = TRUE){
  .x <- check_validator(.x)
  .values <- check_values(c(as.list(.values), list(...)))
  to_feasible_clauses(.x)

  if (length(.values) == 0){
    return(.x)
  }

  exprs <- to_exprs(.x)
  rule_nr <- seq_along(exprs)
  if (any(vapply(exprs, op_to_s, "") == ":=")){
    # a value can not be substituted in a variable group, so expand these
    exprs <- expand_exprs(.x)
    rule_nr <- attr(exprs, "rule_nr")
  }
  exprs <- lapply(exprs, function(e) simplify_constants(substituteDirect(e, .values)))

  is_true <- vapply(exprs, isTRUE, TRUE)
  is_false <- vapply(exprs, isFALSE, TRUE)
  if (any(is_false)){
    warning(
      "Invalid substitution/rule set: rule(s) ",
      paste0("'", vapply(to_exprs(.x)[unique(rule_nr[is_false])], deparse_all, ""), "'", collapse = ", "),
      " evaluate to FALSE",
      call. = FALSE
    )
  }
  is_kept <- !(is_true | is_false)
  res <- replace_exprs(.x, exprs[is_kept], rule_nr[is_kept])
  if (any(is_kept)){
    names(res) <- names(exprs)[is_kept] # rules of a variable group have a new name
  }

  if (isTRUE(.add_constraints)){
    eq_ <- lapply(names(.values), function(v){
      substitute(v == value, list(v=as.symbol(v), value=.values[[v]]))
    })
    names(eq_) <- paste0(".const_", names(.values))
    constants <- lapply(do.call(validate::validator, eq_)$rules, function(rule){
      rule@origin <- ORIGIN
      rule@description <- "Value that is substituted in the other rules by validatetools"
      rule
    })
    res$rules <- c(res$rules, constants)
  }
  res
}

# Checks the values to substitute: a named list with one value for each variable.
check_values <- function(values){
  if (length(values) == 0){
    return(list())
  }
  if (is.null(names(values)) || any(names(values) == "")){
    stop("Values should have the name of a variable, e.g. `list(x = 1)`.", call. = FALSE)
  }
  if (anyDuplicated(names(values))){
    stop(
      "There is more than one value for '", names(values)[anyDuplicated(names(values))], "'.",
      call. = FALSE
    )
  }
  is_ok <- vapply(values, function(v) is.atomic(v) && length(v) == 1 && !is.na(v), TRUE)
  if (!all(is_ok)){
    stop(
      "Each variable needs one value, that is not `NA`. Check: ",
      paste0("'", names(values)[!is_ok], "'", collapse = ", "), ".",
      call. = FALSE
    )
  }
  lapply(values, function(v) if (is.factor(v)) as.character(v) else unname(v))
}

# Evaluate (the parts of) an expression that do not contain variables. Returns `TRUE` or `FALSE` if
# the result is known, otherwise an expression.
simplify_constants <- function(e){
  value <- eval_constant(e)
  if (is.logical(value)){
    return(value)
  }
  if (!is_translatable_(e)){
    return(e)
  }

  is_changed <- FALSE
  clauses <- list()
  for (clause in as_dnfs(e)){
    values <- lapply(clause, eval_constant)
    if (any(vapply(values, isTRUE, TRUE))){
      is_changed <- TRUE # this clause is always true
      next
    }
    is_false <- vapply(values, isFALSE, TRUE)
    if (all(is_false)){
      return(FALSE)
    }
    is_changed <- is_changed || any(is_false)
    clauses <- c(clauses, list(clause[!is_false]))
  }
  if (length(clauses) == 0){
    return(TRUE)
  }
  if (is_changed) clauses_to_expr(clauses) else e
}

# The value of an expression without variables, NULL if it has variables
eval_constant <- function(e){
  # we need to explicitly include the '%in%'-replacement from 'validate'
  tryCatch(
    eval(e, envir = list(`%vin%` = validate::`%vin%`), enclos = NULL),
    error = function(err) NULL
  )
}
