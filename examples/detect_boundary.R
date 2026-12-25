rules <- validator(
  job   %in% c("employed", "none"),
  hours >= 0,
  hours + travel_time <= 60,
  travel_time >= 5,
  if (job == "none") hours == 0,
  hours > 10
)

# `hours` can not be more than 55, because of the travel time
detect_boundary_num(rules)

# "none" is not possible, because `hours` is always more than 10
detect_boundary_cat(rules)

# also show the categories that are not allowed
detect_boundary_cat(rules, as_df = TRUE)
