# Shared with errorlocate: this file is based on version 1.5.0.9000 (commit ae8ffec). Differences are
# marked with "DIFFERS from errorlocate", see also issues/errorlocate-sync.md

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

#' Check whether rules are conditional rules
#'
#' Check whether rules are conditional rules
#' @export
#' @param rules validator object containing validation rules
#' @param ... not used
#' @return logical indicating which rules are conditional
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
