rules <- validator(
  job    %in% c("employed", "none"),
  profit == turnover - cost,
  if (job == "none") income == 0,
  if (job == "none") has_wage == FALSE
)

is_conditional(rules)
