# These rules can only be satisfied when nobody is self-employed
rules <- validator(
  hours_min = if (job == "self-employed") hours >= 10,
  hours_max = if (job == "self-employed") hours < 5
)

# there is no contradiction, as long as nobody is self-employed
is_infeasible(rules, verbose = FALSE)

conflicts <- detect_contradicting_if_rules(rules, verbose = TRUE)
conflicts

# A chain: if you have an income you have a job, and with a job you have no income
rules <- validator(
  rule1 = if (income > 0) job == "yes",
  rule2 = if (job == "yes") income == 0
)

detect_contradicting_if_rules(rules, verbose = TRUE)
