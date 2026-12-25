# Problems that are not solved yet, the numbers refer to section 2 of plan.md. See `known_problem()` in
# helper-rules.R: a test fails when its problem is solved.

infeasible <- function(...) is_infeasible(validator(...), verbose = FALSE)

describe("known problems: wrong results", {
  it("W5: small difference between strict inequalities", {
    known_problem("W5", expect_false(infeasible(x > 0, x < 0.001)))
  })
  it("W6: small difference and redundancy", {
    known_problem("W6", {
      red <- detect_redundancy(validator(r1 = x > 1, r2 = x >= 1.0005), verbose = FALSE)
      expect_equal(red, c(r1 = TRUE, r2 = FALSE))
    })
  })
  it("W7: small range is not a fixed value", {
    known_problem("W7", expect_null(detect_fixed_variables(validator(x > 0, x < 0.002))))
  })
  it("W8: value larger than big M", {
    known_problem("W8", expect_false(infeasible(if (A == "a") x > 0, x == -3e7)))
  })
  it("W9: boundary of a variable in an if-rule", {
    known_problem("W9", {
      bounds <- detect_boundary_num(validator(x > 1, if (x > 0) y > 0))
      expect_equal(bounds$upperbound, c(Inf, Inf))
    })
  })
  it("W10: unrelated contradictions", {
    known_problem("W10", {
      rules <- validator(r1 = x > 1, r2 = x < 0, r3 = y > 1, r4 = y < 0)
      expect_equal(is_contradicted_by(rules, "r1", verbose = FALSE), "r2")
    })
  })
  it("W11: category with a colon", {
    known_problem("W11", {
      expect_equal(detect_fixed_variables(validator(A == "nace:01")), list(A = "nace:01"))
    })
  })
  it("W12: all if-rules in a conflict", {
    known_problem("W12", {
      rules <- validator(
        r1 = if (a == "a") b == "b1",
        r2 = if (a == "a") b == "b2",
        r3 = if (a == "a") b == "b3"
      )
      conflicts <- detect_contradicting_if_rules(rules, verbose = FALSE)
      expect_setequal(conflicts[[1]], c("r1", "r2", "r3"))
    })
  })
})

describe("known problems: errors", {
  it("weight with an unknown name", {
    known_problem("2.2", {
      rules <- validator(r1 = x > 1, r2 = x < 0)
      expect_error(detect_infeasible_rules(rules, weight = c(zz = 3)), "zz")
    })
  })
  it("substitute a missing value", {
    known_problem("2.2", {
      expect_error(substitute_values(validator(x > 1), x = NA), "missing value for|`NA`")
    })
  })
  it("values given in both ways", {
    known_problem("2.2", {
      rules_s <- substitute_values(validator(x > 1, y < z), list(x = 3), z = 9)
      expect_true(".const_z" %in% names(rules_s))
    })
  })
})
