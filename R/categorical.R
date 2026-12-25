# Shared with errorlocate: this file is based on version 1.5.0.9000 (commit ae8ffec). Differences
# are marked with "DIFFERS from errorlocate", see also issues/errorlocate-sync.md

INFIX_CAT_NAME <- ":"

# determine if a rule is categorical
is_cat_ <- function(expr, or=TRUE, ...){
  # this allows for logicals such as "if (A) B"
  if (is.symbol(expr)){
    return(TRUE)
  }

  if(is.atomic(expr) || is.null(expr)){
    return(is.logical(expr))
  }

  op = op_to_s(expr)

  l <- left(expr)
  r <- right(expr)

  switch (op,
    "%in%"  = has_known_values(r),
    "%vin%" = has_known_values(r), # Added to comply with validate >= 0.2.2
    "("    = is_cat_(l, or),
    "!"    = is_cat_(l, !or),
    "=="   = is.character(r) || is.logical(r),
    "!="   = is.character(r) || is.logical(r),
    "if"   = is_cat_(l, !or) && is_cat_(r, or),
    "|"    = or && is_cat_(l, or) && is_cat_(r, or),
    "||"   = or && is_cat_(l, or) && is_cat_(r, or),
    "&"    = !or && is_cat_(l, or) && is_cat_(r, or),
    "&&"   = !or && is_cat_(l, or) && is_cat_(r, or),
    FALSE
  )
}

# Are the values in `A %in% <values>` known? They can be written in the rule or be a variable in the
# workspace, but not another variable in the data: `A %in% B`.
#
# DIFFERS from errorlocate: that gives an error for `A %in% B`
has_known_values <- function(values){
  tryCatch(is.atomic(eval(values, globalenv())), error = function(e) FALSE)
}

# cat var info, utility function for collecting info with get_catvar
cvi <- function(var, value, not){
  list(list(
    var = deparse(var),
    value = eval(value, globalenv()),
    not = not)) # this indicates if "var %in% value" or "!(var %in% value)"
}

# collect variable information within a rule, assumes that is_cat_ has been used
# to check whether it is categorical
get_catvar <- function(expr, not = FALSE){
  if (is.symbol(expr)){
    return(cvi(expr, TRUE, not))
  }

  op = op_to_s(expr)
  l <- left(expr)
  r <- right(expr)

  switch ( op,
          "%in%" = cvi(l, r, not),
          "%vin%" = cvi(l,r,not),
          "=="   = cvi(l, r, not),
          "!="   = cvi(l, r, !not),
          "if"   = c( get_catvar(l, !not), get_catvar(r, not)),
          "("    = get_catvar(l, not),
          "!"    = get_catvar(l, !not),
          "|"    = c( get_catvar(l, not), get_catvar(r, not)),
          "||"   = c( get_catvar(l, not), get_catvar(r, not)),
          "&"    = c( get_catvar(l, not), get_catvar(r, not)),
          "&&"   = c( get_catvar(l, not), get_catvar(r, not)),
          NULL
  )
}

# generate binary variable names from vars and their values.
bin_var_name <- function(x, infix=INFIX_CAT_NAME){
  if (is.logical(x$value)){
    x$var
  } else {
    if (is.numeric(x$value)){
      warning("'", x$var, "' seems a categorical variable, please recode it as a factor in the data.
Only use character or logical values in %in% rules to prevent this warning.",
              call. = FALSE)

    }
    paste0(x$var, infix, x$value)
  }
}

#' Which rules are categorical?
#'
#' A categorical rule only has categorical or logical variables, e.g.
#' `job %in% c("employed", "none")` or `if (job == "none") has_wage == FALSE`.
#'
#' @export
#' @param x [validate::validator()] object with the rules.
#' @param ... not used
#' @family rule types
#' @return `logical` with for each rule whether it only has categorical and logical variables.
#' @example examples/categorical.R
is_categorical <- function(x, ...){

  if (is.expression(x)){
    return(vapply(x, is_cat_, TRUE))
  }

  stopifnot(inherits(x, "validator"))
  vapply(x$rules, function(rule){
    is_cat_(rule@expr)
  }, TRUE)
}

#' Coefficients of categorical rules
#'
#' Creates a matrix with a row for each categorical rule and a column for each category
#' `<variable>:<category>`.
#'
#' @param x validator object
#' @param ... not used
#' @return `list` with the matrix `A`, the `operator` and the right hand side `b` of each rule.
#' @keywords internal
cat_coefficients <- function(x, ...){
  stopifnot(inherits(x, "expressionset"))
  mr <- cat_as_mip_rules(x, ...)
  get_mr_matrix(mr)
}

#' Translate categorical rules into mip rules
#'
#' Rules that are not categorical are skipped.
#'
#' @param x validator object
#' @param ... not used
#' @return `list` of [mip_rule()] objects.
#' @keywords internal
cat_as_mip_rules <- function(x, ...){
  cat_rules <- x[is_categorical(x)]
  lapply(cat_rules$rules, function(rule){
    cat_mip_rule_(rule@expr, name=rule@name)
  })
}

# Translate a clause with only categorical/logical atoms into one mip rule.
#
# Each category is a binary variable `<var>:<category>`, a logical is a binary `<var>`.
# At least one atom must be true. With P the variables in positive atoms and N those in negated
# atoms:
#
#     sum(P) + sum(1 - N) >= 1    ->    sum(P) - sum(N) >= 1 - (number of negated atoms)
#
# This is stored in its normalized form, i.e. multiplied by -1 and with "<=".
#
# DIFFERS from errorlocate, which has a wrong result for these atoms:
# - `A != FALSE` and `A != TRUE` were always true
# - `A %in% c(TRUE, FALSE)` is always true, but within an "or" it was read as `A == TRUE`
# - `A %in% c("a", "a")`, a repeated category, was never true
cat_mip_rule_ <- function(e, name, ...){
  atoms <- lapply(get_catvar(e), function(x){
    x$value <- unique(x$value)
    x
  })

  # an atom with both logical values is always true, or always false when it is negated
  has_both <- vapply(atoms, function(x) is.logical(x$value) && all(c(TRUE, FALSE) %in% x$value), TRUE)
  is_not <- vapply(atoms, function(x) x$not, TRUE)
  always_true <- any(has_both & !is_not)
  if (always_true || all(has_both)){
    a <- setNames(0, atoms[[1]]$var)
    # 0 <= 0 or 0 <= -1
    return(mip_rule(a, "<=", b = if (always_true) 0 else -1, rule = name, type = binary_type(a)))
  }
  atoms <- atoms[!has_both]

  # `A == FALSE` is a negated atom, `!(A == FALSE)` is a positive one
  is_negated <- vapply(atoms, function(x) xor(x$not, all(x$value == FALSE)), TRUE)

  a <- unlist(Map(function(x, negated){
    vars <- bin_var_name(x)
    setNames(rep(if (negated) -1 else 1, length(vars)), vars)
  }, atoms, is_negated))

  # a variable can be used in several atoms
  a <- vapply(split(a, factor(names(a), levels = unique(names(a)))), sum, 1)
  b <- 1 - sum(is_negated)

  if (length(atoms) > 1){
    return(mip_rule(-a, op = "<=", b = -b, rule = name, type = binary_type(a)))
  }

  # With one atom the constraint is exact: precisely one of the categories is set (b = 1) or
  # none of them (b = 0).
  mip_rule(a, op = "==", b = b, rule = name, type = binary_type(a))
}

binary_type <- function(a){
  setNames(rep("binary", length(a)), names(a))
}

# The binary variables `<variable>:<category>` in a list of mip rules
get_category_names <- function(rules){
  variable <- get_binary_names(rules)
  variable[grepl(INFIX_CAT_NAME, variable, fixed = TRUE)]
}

# The binary variables that are used in the rules, without the helper variables `.delta_<rule>` and
# `<rule>._lin<i>`: the name of a rule may contain a ":"
get_binary_names <- function(rules){
  type <- get_mr_type(rules)
  is_helper <- grepl("^\\.delta_|\\._lin[0-9]+$", names(type))
  names(type)[type == "binary" & !is_helper]
}

# Make sure that a categorical variable has at most one value: A:a + A:b + ... <= 1. This is not
# guaranteed when no rule specifies the domain.
#
# DIFFERS from errorlocate: that uses SOS constraints. In combination with `presolve = "rows"`
# these crash lpSolve.
fix_cat_domain <- function(rules){
  categories <- get_category_names(rules)
  domains <- split(categories, sub(paste0(INFIX_CAT_NAME, ".*$"), "", categories))
  domain_rules <- lapply(names(domains), function(variable){
    a <- setNames(rep(1, length(domains[[variable]])), domains[[variable]])
    mip_rule(a, "<=", b = 1, rule = paste0(".domain.", variable), type = binary_type(a))
  })
  c(rules, domain_rules)
}
