# Reference without a mip solver: evaluate the rules with R on a grid of values.
# Slow, but independent of the translation into a mixed integer problem.

# `if`, `||` and `&&` made vectorized, so rules can be evaluated on a whole grid
VECTORIZED <- list(
  `if` = function(cond, cons) !cond | cons,
  `||` = `|`,
  `&&` = `&`
)

# The grid is exact for rules with one variable per comparison and whole numbers from -1 to 2: it has a
# value for each of these numbers, between them and outside them. "other" is a category that is not
# used in the rules.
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

  expect_same_records(simplify_conditional(rules), rules, label("simplify_conditional"))
  expect_same_records(remove_redundancy(rules, verbose = FALSE), rules, label("remove_redundancy"))
  suppressMessages({
    expect_same_records(simplify_fixed_variables(rules), rules, label("simplify_fixed_variables"))
    expect_same_records(simplify_rules(rules), rules, label("simplify_rules"))
  })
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
