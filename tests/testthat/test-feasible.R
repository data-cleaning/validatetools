context("feasible")

test_that("trivial feasible works", {
  rules <- validator( x > 0)
  
  expect_false(is_infeasible(rules))
})

test_that("infeasible works", {
  rules <- validator( x > 0
                    , x < 0
                    )
  
  expect_true(is_infeasible(rules))
})

test_that("trivial feasible works", {
  rules <- validator( x > 0)
  expect_message({
    rules_s <- make_feasible(rules)
  }, "returning original rule set")
  expect_identical(rules_s, rules)
})

test_that("errorring works",{
  expect_error(is_infeasible("A"), "This method needs a 'validator'")
})

test_that("make_feasible works", {
  rules <- validator( x > 1, r2 = x < 0, x > 2)
  expect_message(rules_f <- make_feasible(rules))
  exprs_f <- to_exprs(rules_f)
  expect_equal(exprs_f[[1]], quote(x > 1))
  expect_equal(exprs_f[[2]], quote(x > 2))
})

test_that("make_feasible works with weights", {
  rules <- validator( x > 1, r2 = x < 0, x > 2)
  expect_message(rules_f <- make_feasible(rules, weight = c(r2=10)))
  exprs_f <- to_exprs(rules_f)
  expect_equal(exprs_f[[1]], quote(x < 0))
})

test_that("detect_infeasible_rules with equality constraint works",{
  rules <- validator( r1 = x == 0
                    , r2 = x == 1
                    )
  res <- detect_infeasible_rules(rules)
  expect_equal(res, "r1")
})


test_that("detect_infeasible_rules with equality constraint works",{
  rules <- validator( r1 = if ( x > 1) y < 0
                    , r2 = x > 2
                    , r3 = y > 1
                    )
  res <- detect_infeasible_rules(rules, weight = c(r1=Inf))
  expect_equal(res, "r2") # r2 and r3 are equally good, the first is chosen
  res <- detect_infeasible_rules(rules, weight = c(r1=Inf, r2=2))
  expect_equal(res, "r3")
})

test_that("detect_infeasible works on categorical rules", {
  rules <- validator( dA = A %in% c("a1", "a2")
                      , r1 = A == "a1"
                      , r2 = A == "a2"
  )
  res <- detect_infeasible_rules(rules)
  expect_equal(res, "r1")
})

test_that("detect_infeasible works on negated categorical rules", {
  rules <- validator( dA = A %in% c("a1", "a2")
                      , r1 = A == "a1"
                      , r2 = !(A == "a1")
  )
  res <- detect_infeasible_rules(rules)
  expect_equal(res, "r1")
})

describe("weight", {
  rules <- validator(r1 = x > 1, r2 = x < 0, r3 = nchar(z) > 3)
  infeasible_rules <- function(weight){
    suppressWarnings(detect_infeasible_rules(rules, weight = weight, verbose = FALSE))
  }
  it("chooses the rule to keep", {
    expect_equal(infeasible_rules(c(r1 = 9)), "r2")
    expect_equal(infeasible_rules(c(r2 = Inf)), "r1")
  })
  it("can be given for a rule that is ignored", {
    expect_equal(infeasible_rules(c(r3 = 5, r1 = 9)), "r2")
  })
  it("stops for an unknown rule", {
    expect_error(infeasible_rules(c(zz = 3)), "zz")
  })
  it("needs names and valid numbers", {
    expect_error(infeasible_rules(3), "needs the names")
    expect_error(infeasible_rules(c(r1 = NA_real_)), "0 or higher")
    expect_error(infeasible_rules(c(r1 = -1)), "0 or higher")
  })
  it("stops when rules that must be kept contradict each other", {
    expect_error(infeasible_rules(c(r1 = Inf, r2 = Inf)), "can not be made feasible")
  })
})

describe("find_infeasible_rules", {
  it("removes as few rules as possible", {
    # r3 contradicts both r1 and r2
    rules <- validator(r1 = x > 1, r2 = y > 1, r3 = x < 0 & y < 0)
    expect_equal(detect_infeasible_rules(rules, verbose = FALSE), "r3")
    expect_equal(detect_infeasible_rules(rules, weight = c(r3 = 3), verbose = FALSE), c("r1", "r2"))
  })
  it("does not remove a rule with weight 0 when it is not needed", {
    rules <- validator(r1 = x > 1, r2 = x < 0, r3 = y > 1, r4 = z > 1)
    res <- detect_infeasible_rules(rules, weight = c(r2 = 0, r3 = 0), verbose = FALSE)
    expect_equal(res, "r2")
  })
})
