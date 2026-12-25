infeasible <- function(...) is_infeasible(validator(...), verbose = FALSE)

describe("types of rules that can be used", {
  it("and (#14)", {
    expect_true(infeasible(x > 0 & y > 0, y < -1))
    expect_true(infeasible(if (x > 0) y > 0 & z > 0, x > 1, z < -1))

    rules <- validator(r1 = A1 == 0 & A2 == 0 & A3 <= A4, r2 = A1 == 0 & A2 == 0 & A3 > A4)
    expect_true(is_infeasible(rules, verbose = FALSE))
    expect_length(detect_infeasible_rules(rules, verbose = FALSE), 1)
  })
  it("or in a condition", {
    expect_true(infeasible(if (x > 0 | y > 0) z > 0, y > 1, z < -1))
  })
  it("in_range", {
    expect_true(infeasible(in_range(x, 0, 1), x > 2))
    expect_true(infeasible(in_range(x, 0, 1, strict = TRUE), x == 0))
  })
  it("ratios", {
    expect_true(infeasible(a / b >= 0.6, b == 10, a == 1))
    expect_true(infeasible(if (x > 0) a / b >= 0.6, x > 1, b == 10, a == 1))
    # a negative denominator
    expect_false(infeasible(a / b >= 0.6, b == -10, a == -10))
    expect_true(infeasible(a / b >= 0.6, b == -10, a == 10))
  })
  it("!= for numbers", {
    expect_true(infeasible(x != 1, x == 1))
    expect_false(infeasible(x != 1, x > 0))
    expect_true(infeasible(if (x != 1) y > 0, x > 1, y < 0))
  })
  it("brackets and factors", {
    expect_true(infeasible((x + y) > 1, 2 * (x + y) < 1))
    expect_true(infeasible(x * (1 + 1) > 4, x < 1))
    expect_warning(infeasible(x * (2 + y) > 1, x > 0), "Ignoring rules: V1")
  })
  it("variable groups and assignments", {
    expect_true(infeasible(G := var_group(x, y), G > 0, x < -1))
    expect_true(infeasible(m := x + y, m > 5, x < 1, y < 1))
  })
  it("logicals and categories", {
    expect_reference("L == TRUE | L == FALSE")
    expect_false(infeasible(A %in% c(TRUE, FALSE), A == FALSE))
    expect_false(infeasible(A %in% c(TRUE, FALSE) | x > 0, A == FALSE, x < 0))
    expect_true(infeasible(A != FALSE, A == FALSE))
    expect_true(infeasible(A != TRUE, A == TRUE))
    expect_false(infeasible(A %in% c("a", "a")))
  })
  it("gives an error when no rule can be used", {
    expect_error(expect_warning(infeasible(mean(x) > 1), "Ignoring"), "There are no rules")
  })
  it("works for an empty rule set", {
    expect_false(infeasible())
    expect_length(remove_redundancy(validator()), 0)
  })
})

describe("rules keep their form and metadata", {
  rules <- validator(r1 = if (x > 0) y > 0 & z > 0, r2 = if (x > 1) z > 0, r3 = z > -10)
  label(rules) <- c("one", "two", "three")

  it("when other rules are removed", {
    rules_r <- remove_redundancy(rules, verbose = FALSE)
    expect_equal(names(rules_r), c("r1", "r3"))
    expect_equal(to_exprs(rules_r)$r1, quote(if (x > 0) y > 0 & z > 0))
    expect_equal(unname(label(rules_r)), c("one", "three"))
  })
  it("when values are substituted", {
    rules_s <- substitute_values(rules, x = 0.5)
    expect_equal(to_exprs(rules_s)$r1, quote(y > 0 & z > 0))
    expect_equal(unname(label(rules_s))[1:2], c("one", "three"))
    # the original is not changed
    expect_equal(to_exprs(rules)$r1, quote(if (x > 0) y > 0 & z > 0))
  })
  it("when a rule has a variable group", {
    rules <- validator(G := var_group(x, y), r1 = G > 0, r2 = G > -1, r3 = z > 1)
    expect_equal(
      detect_redundancy(rules, verbose = FALSE),
      c(V1 = FALSE, r1 = FALSE, r2 = TRUE, r3 = FALSE)
    )
    expect_equal(names(remove_redundancy(rules, verbose = FALSE)), c("V1", "r1", "r3"))
    rules_s <- substitute_values(rules, x = 3, .add_constraints = FALSE)
    expect_equal(unname(to_exprs(rules_s)), list(quote(y > 0), quote(y > -1), quote(z > 1)),
                 ignore_attr = TRUE)
  })
})

describe("simplify_conditional with 'and' and 'or'", {
  simplify <- function(...) to_exprs(simplify_conditional(validator(...)))$V1
  it("combines the clauses again", {
    expect_equal(simplify(if (x > 0 & x > 1) y > 0 & z > 0), quote(if (x > 1) y > 0 & z > 0))
    expect_equal(simplify(if (x > 0) y > 0 & z > 0, x > 1), quote(y > 0 & z > 0))
  })
  it("removes a clause that is not needed", {
    expect_equal(simplify(if (x > 0 | y > 0) z > 0, x > 1), quote(z > 0))
  })
  it("does not change rules that can not be simplified", {
    expect_equal(simplify(if (x > 0 | y == 1) z > 0), quote(if (x > 0 | y == 1) z > 0))
  })
})

describe("is_implied_by with 'and'", {
  it("combines the rules for each clause", {
    rules <- validator(r1 = x > 0 & y > 0, r2 = x > 1, r3 = y > 1, r4 = z > 1)
    expect_setequal(is_implied_by(rules, "r1", verbose = FALSE), c("r2", "r3"))
  })
  it("needs all clauses", {
    rules <- validator(r1 = x > 0 & y > 0, r2 = x > 1)
    expect_equal(is_implied_by(rules, "r1", verbose = FALSE), character())
  })
})

describe("detect_contradicting_if_rules", {
  it("checks only the condition of an if", {
    # `y <= 0` is not possible, but that is not a condition
    rules <- validator(if (x > 0) y > 0, y > 1)
    expect_null(detect_contradicting_if_rules(rules, verbose = FALSE))
    rules <- validator(x > 0 | y > 0, x < -1)
    expect_null(detect_contradicting_if_rules(rules, verbose = FALSE))
  })
  it("works for an if that is written with |", {
    rules <- validator(!(A %in% c("a", "b")) | y > 0, !(A %in% c("a", "b")) | y < 0)
    conflicts <- detect_contradicting_if_rules(rules, verbose = FALSE)
    expect_equal(lapply(conflicts, sort), list("A %in% c(\"a\", \"b\")" = c("V1", "V2")))
  })
})
