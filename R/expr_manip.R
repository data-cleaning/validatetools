# Shared with errorlocate: this file is based on version 1.5.0.9000 (commit ae8ffec). Differences are
# marked with "DIFFERS from errorlocate", see also issues/errorlocate-sync.md

negate_ <- function(e, ...){
  op <- op_to_s(e)

  # don't do double negation: that complicates analysis of expressions
  if (op == '!'){
    return(consume(e[[2]]))
  }

  expr <- if (is.call(e) && op != '('){
    if (op == "!="){
      substitute( l == r, list(l = left(e), r = right(e)))
    } else if (op == "=="){
      if (is.logical(right(e))){
        substitute( l == r, list(l = left(e), r = !right(e)))
      } else {
        substitute( l != r, list(l = left(e), r = right(e)))
      }
    } else if (op %in% c("||", "|")){
      substitute(
        (nl & nr),
        list(
          nl = invert_or_negate(e[[2]]),
          nr = invert_or_negate(e[[3]])
        )
      )

    } else {
      substitute( !(e), list(e=e) )
    }
  } else {
    substitute( !e, list(e=e))
  }
  expr
}

invert_ <- function(e, ...){
  op <- op_to_s(e)
  s <- switch (op,
    "<"   = ">=",
    ">"   = "<=",
    "<="  = ">",
    ">="  = "<",
    #  "==" = "!=",
    # "!="  = "==",
    stop(op, " not supported")
  )
  substitute(a %op% b, list(a=left(e), b=right(e), "%op%"=as.symbol(s)))
}

# a number, or an expression with only numbers such as `-2` or `(1 + 2)`
# DIFFERS from errorlocate: that checks only the first number, so it fails on `x * (2 + y)`
is_constant <- function(e){
  if (is.call(e)){
    return(op_to_s(e) %in% c("+", "-", "*", "/", "(") && all(vapply(as.list(e)[-1], is_constant, TRUE)))
  }
  is.numeric(e) && length(e) == 1 && !is.na(e)
}

# a/b >= n, in which `a` and `b` are linear
is_ratio <- function(e){
  if (!op_to_s(e) %in% c(">=", "<=", "==", "<", ">") || !is_constant(right(e))){
    return(FALSE)
  }
  ratio <- consume(left(e))
  op_to_s(ratio) == "/" &&
    is_lin_(consume(left(ratio)), top = FALSE) &&
    is_lin_(consume(right(ratio)), top = FALSE)
}

# a/b >= n  ->  (b > 0 & a >= n*b) | (b < 0 & a <= n*b)
#
# DIFFERS from errorlocate: that assumes that `b` is positive. We compare rules with each other, so an
# assumption that is not in the rules may lead to a wrong conclusion.
rewrite_ratio <- function(e){
  if (!is_ratio(e)){
    return(e)
  }
  ratio <- consume(left(e))
  op <- op_to_s(e)
  flipped <- switch(op, ">=" = "<=", "<=" = ">=", ">" = "<", "<" = ">", op)
  a <- consume(left(ratio))
  b <- consume(right(ratio))
  n <- eval(right(e))

  if (is_constant(b)){
    b <- eval(b)
    if (b == 0){
      return(e)
    }
    return(call(if (b > 0) op else flipped, a, n * b))
  }
  rhs <- bquote(.(n) * .(b))
  bquote((.(b) > 0 & .(call(op, a, rhs))) | (.(b) < 0 & .(call(flipped, a, rhs))))
}

# DIFFERS from errorlocate: also works for `validate::in_range()` and for `strict = TRUE`
is_num_range <- function(e){
  if (!(op_to_s(e) %in% c("in_range", "validate::in_range"))){
    return(FALSE)
  }
  args <- in_range_args(e)
  is.logical(args$strict) &&
    !is.null(args$min) && !is.null(args$max) &&
    is_lin_(args$x, top = FALSE) && is_lin_(args$min, top = FALSE) && is_lin_(args$max, top = FALSE)
}

in_range_args <- function(e){
  args <- as.list(match.call(function(x, min, max, strict = FALSE, ...) NULL, e))[-1]
  if (is.null(args$strict)){
    args$strict <- FALSE
  }
  args
}

rewrite_in_range <- function(e){
  if (!is_num_range(e)){
    return(e)
  }
  args <- in_range_args(e)
  if (args$strict){
    bquote((.(args$x) > .(args$min)) & (.(args$x) < .(args$max)))
  } else {
    bquote((.(args$x) >= .(args$min)) & (.(args$x) <= .(args$max)))
  }
}
