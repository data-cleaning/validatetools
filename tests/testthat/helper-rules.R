# Synthetic rule sets, see also plan.md

# A small rule set about persons, with one example of each type of problem
person_rules <- function(){
  validate::validator(
    age_min    = age >= 0,
    age_max    = age <= 120,
    job_values = job %in% c("employed", "self-employed", "none"),
    income_pos = income >= 0,
    work_age   = if (job == "employed") age >= 16,
    has_wage   = if (job == "employed") income > 0,
    adult_wage = if (income > 0) age >= 15,
    no_job     = if (job == "none") income == 0,
    no_job2    = if (income > 0) job != "none",
    hours_min  = hours >= 0,
    hours_max  = hours <= 80,
    hours_max2 = hours <= 100,
    no_hours   = if (job == "none") hours == 0,
    self_a     = if (job == "self-employed") hours >= 10,
    self_b     = if (job == "self-employed") hours < 5
  )
}

# A large rule set with the structure of business statistics: totals that are the sum of parts,
# non-negative values, if-rules and an ordering of the totals. It has 8*n - 1 rules and 4*n variables.
business_rules <- function(n = 13){
  i <- seq_len(n)
  rules <- c(
    sprintf("total_%d == part_a_%d + part_b_%d", i, i, i),
    sprintf("%s_%d >= 0", rep(c("total", "part_a", "part_b", "staff"), each = n), i),
    sprintf("if (staff_%d > 0) part_a_%d > 0", i, i),
    sprintf("if (total_%d > 0) staff_%d > 0", i, i),
    sprintf("total_%d >= total_%d", i[-n], i[-1])
  )
  rules_from_text(rules)
}

# Check a problem that is not solved yet: `expr` contains the correct expectation. The test is skipped as
# long as it fails, and fails when the problem is solved: then remove `known_problem()`.
known_problem <- function(id, expr){
  skip_on_cran()
  solved <- tryCatch({
    suppressWarnings(suppressMessages(force(expr)))
    TRUE
  }, error = function(e) FALSE)
  if (!solved){
    skip(paste0("known problem ", id, ", see plan.md"))
  }
  fail(paste0("Problem ", id, " is solved: remove `known_problem()` from this test."))
}
