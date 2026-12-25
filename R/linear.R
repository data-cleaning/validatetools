# Shared with errorlocate: this file is based on version 1.5.0.9000 (commit ae8ffec). Differences
# are marked with "DIFFERS from errorlocate", see also issues/errorlocate-sync.md

# code is mainly copied from validate, but needed for linear sub expressions in
# conditional statements.

# DIFFERS from errorlocate: logarithms are not supported, these are approximated using the values
# of a record.

#' Which rules are linear?
#'
#' A linear rule compares sums of numerical variables, e.g. `profit == turnover - cost` or
#' `2 * x + y <= 10`.
#'
#' @export
#' @param x [validate::validator()] object with the rules.
#' @param ... not used
#' @family rule types
#' @return `logical` with for each rule whether it is linear.
#' @example examples/linear.R
is_linear <- function(x, ...){
  if (is.expression(x)){
    return(vapply(x, is_lin_, TRUE))
  }

  stopifnot(inherits(x, "validator"))
  vapply(x$rules, function(rule){
    is_lin_(rule@expr)
  }, TRUE)
}

# only the linear rules of a validator, without `STRICT_EPS`
lin_as_mip_rules <- function(x, ...){
  lin_rules <- x[is_linear(x)]

  lapply(lin_rules$rules, function(rule){
    rewrite_mip_rule(lin_mip_rule_(rule@expr, name=rule@name), eps=0)
  })
}

# check if a (sub) expression is linear
is_lin_ <- function(expr, top=TRUE, ...){
  op <- op_to_s(expr)
  l <- consume(left(expr))
  r <- consume(right(expr))

  if (top){
    if (is_num_range(expr)){
      return(TRUE)
    }
    if (!(op %in% c("==", ">", ">=", "<=", "<"))){ return(FALSE) }
    return(is_lin_(l, FALSE) && is_lin_(r, FALSE))
  }

  if (is.null(expr)){
    return(TRUE)
  }

  if (is.atomic(expr)){
    return(is.numeric(expr))
  }

  if (is.symbol(expr)){ return(TRUE) }

  if (op %in% c("+","-")){
      return( is_lin_(l, FALSE) && is_lin_(r, FALSE))
    }

  if (op == "*"){
      # DIFFERS from errorlocate: `is_constant()`
      if (is_constant(l)){ return(is_lin_(r, FALSE)) }
      if (is_constant(r)){ return(is_lin_(l, FALSE)) }
  }
  FALSE
}
#
# create a linear mip_rule from a linear expression.
# assumes that it is checked with is_lin_
lin_mip_rule_ <- function(e, sign = 1, name, ...){

  if (is.symbol(e)){
    return(setNames(sign, deparse(e)))
  }

  if (is.numeric(e)){
    return(c(.b=sign*e))
  }

  if (is.null(e)){  # catches unary operators +-
    return(NULL)
  }

  op <- op_to_s(e)
  l <- consume(left(e))
  r <- consume(right(e))

  if (op %in% c("==", ">", ">=", "<=", "<")){
    coef <- c(lin_mip_rule_(l, sign), lin_mip_rule_(r, -sign), .b=0) # makes sure that .b exists
    coef <- tapply(coef, names(coef), sum) # sum up coefficients
    b <- names(coef) == ".b"
    return(mip_rule(coef[!b], op, -coef[b], rule = name))
  }

  if (op == '-'){
    if (is.null(r)){ # unary "-l"
      return(lin_mip_rule_(l, -sign))
    } # else binary "l-r"
    return(c(lin_mip_rule_(l, sign), lin_mip_rule_(r, -sign)))
  }

  if (op == '+'){
    if (is.null(r)){ # unary "+l"
      return(lin_mip_rule_(l, sign))
    } # else binary "l+r"
    return(c(lin_mip_rule_(l, sign), lin_mip_rule_(r, sign)))
  }

  if (op == '*'){
    # DIFFERS from errorlocate: `is_constant()`
    if (is_constant(l)){ return(lin_mip_rule_(r, sign*eval(l))) }
    if (is_constant(r)){ return(lin_mip_rule_(l, sign*eval(r))) }
  }
  stop("Invalid linear statement")
}
