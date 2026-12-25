# Shared with errorlocate: this file is based on version 1.5.0.9000 (commit ae8ffec). Differences
# are marked with "DIFFERS from errorlocate", see also issues/errorlocate-sync.md

is_condition_ <- function(expr, or=TRUE, top=TRUE, ...){
  op <- op_to_s(expr)
  l <- left(expr)
  r <- right(expr)

  if (op == 'if' && !top){
    return(FALSE)
  }

  if (is_lin_(expr) || is_cat_(expr)){
    return(!top) # this prohibits that a pure categorical or linear rule is detected as conditional
  }

  switch (op,
    'if'  = is_condition_(l, !or, FALSE) && is_condition_(r, or, FALSE),
    "|"   = is_condition_(l, or, FALSE) && is_condition_(r, or, FALSE),
    "||"  = is_condition_(l, or, FALSE) && is_condition_(r, or, FALSE),
    "&"   = is_condition_(l, or, FALSE) && is_condition_(r, or, FALSE),
    "&&"  = is_condition_(l, or, FALSE) && is_condition_(r, or, FALSE),
    "!"   = is_condition_(l, !or, FALSE),
    "("   = is_condition_(l, or, FALSE),
    FALSE
  )
}

#' Which rules are conditional?
#'
#' A conditional rule is an if-rule, or a rule with "or", that has at least one numerical part,
#' e.g. `if (job == "none") income == 0`. An if-rule with only categories is a categorical rule,
#' see [is_categorical()].
#'
#' @export
#' @param rules [validate::validator()] object with the rules.
#' @param ... not used
#' @family rule types
#' @return `logical` with for each rule whether it is conditional.
#' @example examples/conditional.R
is_conditional <- function(rules, ...){
  if (is.expression(rules)){
    return(vapply(rules, is_condition_, TRUE))
  }
  stopifnot(inherits(rules, "validator"))
  vapply(rules$rules, function(rule){
    is_condition_(rule@expr)
  }, TRUE)
}
