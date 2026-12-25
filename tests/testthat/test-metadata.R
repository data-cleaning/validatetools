describe("metadata of simplified rules (#5)", {
  rules <- validator(.data = data.frame(
    rule        = c("if (x > 0) y > 0", "x > 1", "z == 2", "if (z > 1) w > 0"),
    name        = c("r1", "r2", "r3", "r4"),
    label       = paste("label", 1:4),
    description = c("first", "second", "third", ""),
    origin      = "my_rules"
  ))
  voptions(rules, raise = "all")
  rules_s <- suppressMessages(simplify_rules(rules))

  it("is kept for rules that are not changed", {
    expect_equal(rules_s$rules[[2]], rules$rules[[2]])
  })
  it("has the original rule for rules that are changed", {
    expect_equal(names(rules_s)[c(1, 3)], c("r1", "r4"))
    expect_equal(unname(label(rules_s))[c(1, 3)], c("label 1", "label 4"))
    expect_equal(unname(origin(rules_s))[c(1, 3)], rep("validatetools", 2))
    expect_equal(
      unname(description(rules_s))[c(1, 3)],
      c(
        "first\nSimplified by validatetools, original rule: if (x > 0) y > 0",
        "Simplified by validatetools, original rule: if (z > 1) w > 0"
      )
    )
  })
  it("keeps the first original when a rule is changed twice", {
    rules <- validator(r1 = if (x > 0 & z > 1) y > 0, r2 = x > 1)
    rules_s <- simplify_conditional(substitute_values(rules, z = 2))
    expect_equal(to_exprs(rules_s)$r1, quote(y > 0))
    expect_match(description(rules_s)[["r1"]], "original rule: if (x > 0 & z > 1) y > 0", fixed = TRUE)
  })
  it("shows that a rule is created", {
    expect_equal(names(rules_s)[4], ".const_z")
    expect_equal(origin(rules_s)[[4]], "validatetools")
    expect_match(description(rules_s)[[4]], "substituted")
  })
  it("keeps the options of the rule set", {
    expect_equal(rules_s$options("raise"), "all")
  })
  it("does not change the rules of the user", {
    expect_equal(unname(origin(rules)), rep("my_rules", 4))
  })
})
