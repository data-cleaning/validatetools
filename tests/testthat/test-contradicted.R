context("contradicted")

test_that("is_contradicted_by works", {
  rules <- validator( r1 = x > 1
                    , r2 = x < 0
                    , r3 = x > 2
                    )
  rules_cd <- is_contradicted_by(rules, "r2")
  expect_equal(rules_cd, c("r1", "r3"))
})

test_that("is_contradicted_by works for non-contradicting rule", {
  rules <- validator( r1 = x > 1
                    , r2 = y > 2
                    )
  rules_cd <- is_contradicted_by(rules, "r2")
  expect_equal(rules_cd, character())
})

test_that("is_contradicted_by works for multiple rules (IIS)", {
  rules <- validator( r1 = x > 0
                    , r2 = y > 0
                    , r3 = x + y == -1
                    )
  
  rules_cd <- is_contradicted_by(rules,"r3")
  expect_equal(rules_cd, c("r1", "r2"))
})


test_that("is_contradicted_by works for empty rule", {
  rules <- validator( r1 = x > 1
                    , r2 = y > 2
  )
  rules_cd <- is_contradicted_by(rules, NULL)
  expect_equal(rules_cd, character())
})


test_that("is_contradicted_by works on wrong rule", {
  rules <- validator( r1 = x > 1
                    , r2 = y > 2
  )
  expect_warning(rules_cd <- is_contradicted_by(rules, "r3"))
  expect_equal(rules_cd, character())
})



describe("minimal_conflict", {
  # b, e and f together are a conflict
  is_conflict <- function(nms) all(c("b", "e", "f") %in% nms)
  it("finds only the elements that are needed", {
    expect_setequal(minimal_conflict(is_conflict, character(), letters[1:8]), c("b", "e", "f"))
    expect_equal(minimal_conflict(is_conflict, c("b", "e"), letters[6:8]), "f")
  })
  it("is empty when the background is a conflict", {
    expect_equal(minimal_conflict(is_conflict, c("b", "e", "f"), "a"), character())
  })
})

describe("overlapping conflicts", {
  it("are all found", {
    # r1 contradicts r4 with r6. Rule r3 contradicts itself, r5 contradicts r4 and r6
    rules <- validator(
      r1 = if (L == FALSE) in_range(x, 0, 1),
      r2 = y > 0,
      r3 = x == -1 & x == 2,
      r4 = !(A == "b" | L != FALSE),
      r5 = x == 0 & A == "b",
      r6 = !(in_range(x, 0, 1) | y > 2)
    )
    expect_equal(is_contradicted_by(rules, "r1", verbose = FALSE), c("r4", "r6"))
  })
})
