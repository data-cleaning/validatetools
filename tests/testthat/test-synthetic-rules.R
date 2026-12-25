describe("person rules", {
  rules <- person_rules()

  it("are feasible, but have contradicting if-rules", {
    expect_false(is_infeasible(rules, verbose = FALSE))
    conflicts <- detect_contradicting_if_rules(rules, verbose = FALSE)
    expect_equal(names(conflicts), 'job == "self-employed"')
    expect_setequal(conflicts[[1]], c("self_a", "self_b"))
    expect_equal(detect_boundary_cat(rules)$job, c("employed", "none"))
  })

  it("can be simplified", {
    skip_on_cran()
    rules <- rules[names(rules) != "self_b"]
    rules_r <- remove_redundancy(rules, verbose = FALSE)
    expect_setequal(setdiff(names(rules), names(rules_r)), c("no_job2", "hours_max2"))

    rules_s <- suppressMessages(simplify_rules(rules, job = "none"))
    expect_setequal(
      names(rules_s),
      c("age_min", "age_max", ".const_income", ".const_hours", ".const_job")
    )
  })

  it("contradict an extra rule", {
    rules <- rules + validator(teen = age < 0)
    expect_equal(is_contradicted_by(rules, "teen", verbose = FALSE), "age_min")
  })
})

describe("business rules", {
  it("can be checked for a large rule set", {
    skip_on_cran()
    rules <- business_rules()
    expect_length(rules, 103)
    expect_false(is_infeasible(rules, verbose = FALSE))
    expect_true(is_infeasible(rules + validator(total_1 < total_13), verbose = FALSE))
  })
})
