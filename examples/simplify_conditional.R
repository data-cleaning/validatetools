# `age >= 16` can never be true, so nobody has an income
rules <- validator(
  r1 = if (income > 0) age >= 16,
  r2 = age < 12
)
simplify_conditional(rules)

# `income >= 0` is always true, so the condition of r2 is not needed
rules <- validator(
  r1 = if (age < 16) income == 0,
  r2 = if (age >= 16) income >= 0
)
simplify_conditional(rules)

# `income > 0` is not needed
rules <- validator(
  r1 = if (income > 0 & income > 1000) age >= 18
)
simplify_conditional(rules)
