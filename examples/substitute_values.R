rules <- validator(
  rule1 = height <= max_height,
  rule2 = if (job == "employed") age >= 16
)

# fill in a parameter
substitute_values(rules, max_height = 250)

# the same, with a list
substitute_values(rules, list(max_height = 250))

# without a rule for the value
substitute_values(rules, max_height = 250, .add_constraints = FALSE)

# the condition of rule2 is true
substitute_values(rules, job = "employed")

# rule2 is always true for other jobs, so it is removed
substitute_values(rules, job = "none")
