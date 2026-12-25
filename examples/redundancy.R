rules <- validator(
  rule1 = age > 12,
  rule2 = age > 18
)

# rule1 is not needed
detect_redundancy(rules)

# because it follows from rule2
is_implied_by(rules, "rule1", verbose = TRUE)

remove_redundancy(rules, verbose = TRUE)

# Two rules that say the same
rules <- validator(
  rule1 = if (job == "none") income == 0,
  rule2 = if (income != 0) job != "none"
)

# both are redundant, because of the other one
detect_redundancy(rules)

# but only the last one is removed
remove_redundancy(rules, verbose = TRUE)
