# Reference without a mip solver: evaluate the rules with R on a grid of values.
# Slow, but independent of the translation into a mixed integer problem.

# `if`, `||` and `&&` made vectorized, so rules can be evaluated on a whole grid
VECTORIZED <- list(
  `if` = function(cond, cons) !cond | cons,
  `||` = `|`,
  `&&` = `&`
)

# The grid is exact for rules with one variable per comparison and whole numbers from -1 to 2: it
# has a value for each of these numbers, between them and outside them. "other" is a category that
# is not used in the rules.
REFERENCE_GRID <- expand.grid(
  x = seq(-1.5, 2.5, by = 0.5),
  y = seq(-1.5, 2.5, by = 0.5),
  A = c("a", "b", "other"),
  L = c(TRUE, FALSE),
  stringsAsFactors = FALSE
)

# which records of the grid satisfy all rules?
satisfies <- function(exprs, grid = REFERENCE_GRID){
  ok <- rep(TRUE, nrow(grid))
  for (e in as.list(exprs)){
    ok <- ok & as.logical(eval(e, c(as.list(grid), VECTORIZED)))
  }
  ok
}

rules_from_text <- function(text){
  validate::validator(.data = data.frame(rule = text, name = paste0("r", seq_along(text))))
}

# `rules_s` should accept exactly the same records as `rules`
expect_same_records <- function(rules_s, rules, label = NULL){
  expect_equal(satisfies(to_exprs(rules_s)), satisfies(to_exprs(rules)), label = label)
}

# Compare all functions that check or simplify a rule set with the reference
expect_reference <- function(text){
  rules <- rules_from_text(text)
  exprs <- to_exprs(rules)
  label <- function(what) paste0(what, " of '", paste(text, collapse = "; "), "'")

  infeasible <- !any(satisfies(exprs))
  expect_equal(is_infeasible(rules, verbose = FALSE), infeasible, label = label("infeasibility"))
  if (infeasible){
    return(invisible())
  }

  # a rule is redundant if the other rules only accept records that satisfy the rule
  redundant <- vapply(seq_along(exprs), function(i){
    all(satisfies(exprs[i])[satisfies(exprs[-i])])
  }, TRUE)
  expect_equal(
    unname(detect_redundancy(rules, verbose = FALSE)), redundant,
    label = label("redundancy")
  )

  expect_reference_boundary(rules, label)
  expect_same_records(simplify_conditional(rules), rules, label("simplify_conditional"))
  expect_same_records(remove_redundancy(rules, verbose = FALSE), rules, label("remove_redundancy"))
  suppressMessages({
    expect_same_records(simplify_fixed_variables(rules), rules, label("simplify_fixed_variables"))
    expect_same_records(simplify_rules(rules), rules, label("simplify_rules"))
  })
}

# The lowest and highest values of the grid mean "no bound". A half is a value between two whole
# numbers: the bound is the next whole number, because rules only have whole numbers.
expect_reference_boundary <- function(rules, label){
  records <- REFERENCE_GRID[satisfies(to_exprs(rules)), ]
  num <- detect_boundary_num(rules)
  lower <- vapply(num$variable, function(v) floor(min(records[[v]])), 1)
  upper <- vapply(num$variable, function(v) ceiling(max(records[[v]])), 1)
  lower[lower == -2] <- -Inf
  upper[upper == 3] <- Inf
  expect_equal(num$lowerbound, unname(lower), label = label("lower bound"))
  expect_equal(num$upperbound, unname(upper), label = label("upper bound"))

  cat <- detect_boundary_cat(rules, as_df = TRUE)
  for (i in seq_len(NROW(cat))){
    has_value <- as.character(records[[cat$variable[i]]]) == cat$value[i]
    expect_equal(cat$min[i], as.numeric(all(has_value)), label = label("min of category"))
    expect_equal(cat$max[i], as.numeric(any(has_value)), label = label("max of category"))
  }
}

# The same rules, with all numbers of a variable multiplied: only the size of the numbers is
# different, so the results should be the same.
expect_reference_unit <- function(text, x = 1, y = x){
  exprs <- to_exprs(rules_from_text(text))
  unit <- c(x = x, y = y)
  with_unit <- vapply(text, function(rule){
    for (v in names(unit)){
      pattern <- paste0("(\\b", v, " [<>=]+ )(-?[0-9]+)")
      rule <- gsub(pattern, paste0("\\1(\\2 * ", format(unit[[v]], scientific = FALSE), ")"), rule)
    }
    gsub("in_range(x, 0, 1)", paste0("in_range(x, 0, ", format(x, scientific = FALSE), ")"), rule, fixed = TRUE)
  }, "", USE.NAMES = FALSE)
  # `validate` does not calculate: 2 * 10 -> 20
  with_unit <- vapply(with_unit, function(rule){
    products <- regmatches(rule, gregexpr("\\(-?[0-9]+ \\* [0-9.]+\\)", rule))[[1]]
    for (p in products){
      value <- format(eval(str2lang(p)), scientific = FALSE, digits = 15)
      rule <- sub(p, value, rule, fixed = TRUE)
    }
    rule
  }, "", USE.NAMES = FALSE)
  rules <- rules_from_text(with_unit)
  label <- function(what) paste0(what, " of '", paste(with_unit, collapse = "; "), "'")

  infeasible <- !any(satisfies(exprs))
  expect_equal(is_infeasible(rules, verbose = FALSE), infeasible, label = label("infeasibility"))
  if (!infeasible){
    redundant <- vapply(seq_along(exprs), function(i){
      all(satisfies(exprs[i])[satisfies(exprs[-i])])
    }, TRUE)
    expect_equal(
      unname(detect_redundancy(rules, verbose = FALSE)), redundant,
      label = label("redundancy")
    )
  }
}

# The rules that are part of a minimal conflict with `rule`, by trying all combinations of rules
reference_conflict <- function(rules, rule){
  exprs <- to_exprs(rules)
  is_conflict <- function(i) !any(satisfies(exprs[i]))
  sets <- lapply(seq_len(2^length(exprs) - 1), function(k) which(bitwAnd(k, 2^(seq_along(exprs) - 1)) > 0))
  is_minimal <- vapply(sets, function(i){
    is_conflict(i) && !any(vapply(seq_along(i), function(j) is_conflict(i[-j]), TRUE))
  }, TRUE)
  conflicts <- Filter(function(i) rule %in% names(exprs)[i], sets[is_minimal])
  setdiff(names(exprs)[sort(unique(unlist(conflicts)))], rule)
}

# Random rules of all types that are supported.
random_rule <- function(){
  one_of <- function(...) sample(c(...), 1)
  sprintf_atoms <- function(fmt) do.call(sprintf, c(fmt, as.list(sample(atoms))[seq_len(n_atoms(fmt))]))
  n_atoms <- function(fmt) lengths(regmatches(fmt, gregexpr("%s", fmt, fixed = TRUE)))
  number <- function(){
    paste(one_of("x", "y"), one_of(">", ">=", "<", "<=", "=="), one_of(-1:2))
  }
  category <- function() one_of("A == 'a'", "A == 'b'", "A != 'a'", "A %in% c('a', 'b')")
  logical <- function() one_of("L == TRUE", "L == FALSE", "L != TRUE", "L != FALSE")
  range <- "in_range(x, 0, 1)"
  atoms <- c(number(), number(), number(), category(), category(), logical(), logical(), range)

  sprintf_atoms(one_of(
    "%s",
    "if (%s) %s",
    "if (%s & %s) %s",
    "if (%s | %s) %s",
    "if (%s) %s & %s",
    "%s | %s",
    "%s | %s | %s",
    "%s & %s",
    "!(%s) | %s",
    "!(%s | %s)"
  ))
}
