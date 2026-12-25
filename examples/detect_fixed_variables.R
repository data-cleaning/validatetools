rules <- validator(
  total   == part_a + part_b,
  part_a  >= 0,
  part_b  >= 0,
  total   <= 0
)

# parts that are not negative with a total of 0
detect_fixed_variables(rules)

simplify_fixed_variables(rules)
