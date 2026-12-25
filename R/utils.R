# Checks that `x` is a rule set, and returns it with unique rule names
check_validator <- function(x){
  if (!inherits(x, "validator")){
    stop(
      "This method needs a 'validator' object, but was given a '", class(x)[1], "'.",
      call. = FALSE
    )
  }
  if (anyDuplicated(names(x))){
    rule_names <- make.unique(names(x))
    x <- select_rules(x) # copy, otherwise the rule set of the user is changed
    names(x) <- rule_names
  }
  invisible(x)
}

# The expressions of the rules, as written by the user
to_exprs <- function(x, ...){
  exprs <- x$exprs(
    lin_eq_eps    = 0,
    lin_ineq_eps  = 0,
    replace_in    = FALSE,
    vectorize     = FALSE,
    expand_groups = FALSE
  )
  lapply(exprs, drop_reference)
}

# `validate` adds the number of the rule to an expression, then it is not identical to that of the
# rule itself
drop_reference <- function(e){
  attr(e, "reference") <- NULL
  e
}

# The expressions of the rules in which assignments (`:=`) are filled in and variable groups are
# expanded. The attribute "rule_nr" is the number of the rule in `x` of each expression: a rule
# with a `var_group` has several expressions, an assignment has none.
#
# DIFFERS from `to_exprs()` in errorlocate: that does not keep track of the original rules
expand_exprs <- function(x){
  exprs <- x$exprs(
    lin_eq_eps         = 0,
    lin_ineq_eps       = 0,
    replace_in         = FALSE,
    vectorize          = FALSE,
    expand_assignments = TRUE,
    expand_groups      = TRUE
  )
  rule_nr <- vapply(exprs, function(e) as.integer(attr(e, "reference"))[1], 1L)
  exprs <- lapply(exprs, drop_reference)
  attr(exprs, "rule_nr") <- unname(rule_nr)
  exprs
}

# Copy of `x` with the rules `i`. In contrast to `x[i]` it does not turn the options into local
# options, which gives a message when the result is printed.
select_rules <- function(x, i = seq_along(x)){
  res <- x$copy()
  res$rules <- x$rules[i]
  res
}

# Copy of `x` with new expressions: `exprs[[i]]` replaces the expression of rule `rule_nr[i]`.
# Rules that are not in `rule_nr` are removed. Rules that are not changed keep all their metadata.
replace_exprs <- function(x, exprs, rule_nr = seq_along(x)){
  res <- select_rules(x)
  res$rules <- Map(function(nr, e){
    rule <- x$rules[[nr]]
    if (identical(rule@expr, e)) rule else change_rule(rule, e)
  }, rule_nr, unname(exprs))
  res
}

# The value of `origin` for rules that are changed or created by this package
ORIGIN <- "validatetools"

# Give a rule a new expression, and add the original to the description. Label and other metadata
# are kept.
change_rule <- function(rule, expr){
  if (!identical(rule@origin, ORIGIN)){ # otherwise it already has the original
    rule@description <- add_description(
      rule@description,
      paste0("Simplified by validatetools, original rule: ", deparse_all(rule@expr))
    )
    rule@origin <- ORIGIN
  }
  rule@expr <- expr
  rule@created <- Sys.time()
  rule
}

add_description <- function(description, text){
  has_text <- length(description) == 1 && !is.na(description) && nzchar(description)
  if (has_text) paste0(description, "\n", text) else text
}

# numerical variables in a list of mip rules
get_variables_num <- function(mr){
  type <- get_mr_type(mr)
  names(type)[type == "double"]
}

# categories in a list of mip rules, the name of a category can contain a ":"
get_variables_cat <- function(mr){
  var_cat <- get_category_names(mr)
  data.frame(
    bin_variable = as.character(var_cat),
    variable     = sub(":.*$", "", var_cat),
    value        = sub("^[^:]*:", "", var_cat),
    stringsAsFactors = FALSE
  )
}

# logical variables in a list of mip rules
get_variables_logical <- function(mr){
  setdiff(get_binary_names(mr), get_category_names(mr))
}

# message with the names and expressions of rules
rules_to_text <- function(x, rule_names){
  exprs <- to_exprs(x)[rule_names]
  paste0("  ", names(exprs), ": ", vapply(exprs, deparse_all, ""), collapse = "\n")
}
