# Compares the results with an evaluation of the rules by R, see helper-reference.R

# A small comparison that is always done, also on CRAN
describe("results are correct for a few rule sets", {
  it("for numbers", {
    expect_reference(c("if (x > 0) y > 0", "x > 1", "y > -1"))
  })
  it("for categories and logicals", {
    expect_reference(c("if (A == 'a') L == TRUE", "A %in% c('a', 'b')", "L == FALSE"))
  })
  it("for a contradiction", {
    expect_reference(c("if (A == 'a') x > 0", "x < 0", "A == 'a'"))
  })
})

describe("results are correct", {
  # The complete comparison takes too long for CRAN
  skip_on_cran()

  it("for repeated and overlapping clauses", {
    expect_reference("x > 0 | x > 0 | y > 1")
    expect_reference("x > 0 | x > 1 | y > 1")
    expect_reference("if (x <= 0) x > 0")
    expect_reference(c("if (L == FALSE) L == TRUE", "y > 0"))
    expect_reference(c("x == -1", "if (y == -1 & y < 1) y < -1"))
  })
  it("for equalities within an 'or'", {
    expect_reference(c("if (x > 0) y == 2 | L == TRUE | A == 'a'", "A == 'b'"))
    expect_reference(c("y == 2 | x == 1 | L == TRUE | A == 'a'", "A == 'b'"))
  })
  it("for rules that are always true", {
    expect_reference("x > 0 | x <= 1")
    expect_reference(c("x > 0 | x <= 1", "if (y == 0 & y > 1) x >= 1"))
  })
  it("for rule sets that failed with presolve", {
    # a redundant rule was missed
    expect_reference(c(
      "A == 'b'", "A %in% c('a', 'b') | y < 0 | x == -1", "if (A %in% c('a', 'b')) L == FALSE"
    ))
    # lpSolve did not stop
    expect_reference(c(
      "L == FALSE | y <= 2 | y < 1", "A == 'b' | L == FALSE | x == -1", "L == TRUE | A == 'b'",
      "if (y >= 0 & x < 2) y < -1"
    ))
  })
  it("for random rule sets", {
    set.seed(1)
    for (i in 1:25){
      expect_reference(replicate(sample(2:3, 1), random_rule()))
    }
  })
  it("for small and large numbers", {
    set.seed(2)
    for (i in 1:10){
      rules <- replicate(sample(2:3, 1), random_rule())
      expect_reference_unit(rules, x = 0.0001)
      expect_reference_unit(rules, x = 5e7)
      expect_reference_unit(rules, x = 0.01, y = 3e7)
    }
  })
  it("for conflicts", {
    set.seed(3)
    for (i in 1:40){
      rules <- rules_from_text(replicate(4, random_rule()))
      if (any(satisfies(to_exprs(rules)))){
        next
      }
      expect_equal(
        is_contradicted_by(rules, "r1", verbose = FALSE), reference_conflict(rules, "r1"),
        label = paste("conflict of", rules_to_text(rules, names(rules)))
      )
    }
  })
})
