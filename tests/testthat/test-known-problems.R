# Problems of version 0.6 and before that gave a wrong result

infeasible <- function(...) is_infeasible(validator(...), verbose = FALSE)

describe("problems that are solved", {
  it("small difference between strict inequalities", {
    expect_false(infeasible(x > 0, x < 0.001))
  })
  it("small difference and redundancy", {
    red <- detect_redundancy(validator(r1 = x > 1, r2 = x >= 1.0005), verbose = FALSE)
    expect_equal(red, c(r1 = TRUE, r2 = FALSE))
  })
  it("small range is not a fixed value", {
    expect_null(detect_fixed_variables(validator(x > 0, x < 0.002)))
  })
  it("value larger than big M", {
    expect_false(infeasible(if (A == "a") x > 0, x == -3e7))
  })
  it("boundary of a variable in an if-rule", {
    bounds <- detect_boundary_num(validator(x > 1, if (x > 0) y > 0))
    expect_equal(bounds$upperbound, c(Inf, Inf))
  })
  it("unrelated contradictions", {
    rules <- validator(r1 = x > 1, r2 = x < 0, r3 = y > 1, r4 = y < 0)
    expect_equal(is_contradicted_by(rules, "r1", verbose = FALSE), "r2")
  })
  it("category with a colon", {
    expect_equal(detect_fixed_variables(validator(A == "nace:01")), list(A = "nace:01"))
  })
  it("all if-rules in a conflict", {
    rules <- validator(
      r1 = if (a == "a") b == "b1",
      r2 = if (a == "a") b == "b2",
      r3 = if (a == "a") b == "b3"
    )
    conflicts <- detect_contradicting_if_rules(rules, verbose = FALSE)
    expect_setequal(conflicts[[1]], c("r1", "r2", "r3"))
  })
  it("very large and very small numbers", {
    expect_true(infeasible(if (A == "a") x > 5e10, x < 3e10, A == "a"))
    expect_false(infeasible(x > 1e6, x < 1e6 + 0.5))
    expect_false(infeasible(if (x > 0) y > 5e8, x == 0.0001))
  })
  it("rule names with a colon", {
    rules <- validator(x > 1 | y > 1, if (x > 0) z > 1, z < 0)
    names(rules) <- c("r:1", "r:2", "r:3")
    expect_null(detect_boundary_cat(rules))
    expect_false(any(detect_redundancy(rules, verbose = FALSE)))
  })
  it("logical variables", {
    rules <- validator(L == TRUE, if (L == TRUE) M == FALSE, N == TRUE | y > 1)
    expect_equal(detect_fixed_variables(rules), list(L = TRUE, M = FALSE))
    expect_equal(detect_boundary_cat(rules), list(L = TRUE, M = FALSE, N = c(TRUE, FALSE)))
    bounds <- detect_boundary_cat(rules, as_df = TRUE)
    expect_equal(bounds$value, rep(c("TRUE", "FALSE"), 3))
    expect_equal(bounds$min, c(1, 0, 0, 1, 0, 0))
    expect_equal(bounds$max, c(1, 0, 0, 1, 1, 1))
  })
  it("conflicts of categorical rules", {
    # to ignore `A != "a"` should not mean that `A == "a"`
    rules <- validator(r1 = A != "a" & L == FALSE, r2 = A == "a" & A != "a", r3 = A == "b", r4 = L == TRUE)
    expect_setequal(detect_infeasible_rules(rules, weight = c(r1 = 0.5), verbose = FALSE), c("r1", "r2"))
  })
})
