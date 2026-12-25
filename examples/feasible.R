rules <- validator(
  adult = age >= 18,
  child = age < 12,
  work  = if (income > 0) age >= 15
)

# no age can satisfy both `adult` and `child`
is_infeasible(rules)

# removing one rule is enough
detect_infeasible_rules(rules, verbose = TRUE)

# with which rules is it in conflict?
is_contradicted_by(rules, "adult", verbose = TRUE)

# `adult` is right, so keep it: `child` is now chosen
detect_infeasible_rules(rules, weight = c(adult = Inf), verbose = TRUE)

# remove the rule
make_feasible(rules, weight = c(adult = Inf), verbose = TRUE)
