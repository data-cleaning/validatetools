rules <- validator(
  rule1 = if (age < 16) income == 0,
  rule2 = job %in% c("yes", "no"),
  rule3 = if (job == "yes") income > 0
)

# which rules are left for somebody with a job?
simplify_rules(rules, job = "yes")

# and for a child?
simplify_rules(rules, age = 13)
