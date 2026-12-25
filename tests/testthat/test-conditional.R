context("conditional rules")

describe("is_condition_",{
  it("can detect a complex rule", {
    e <- quote(y == 1 | z <= 1)
    expect_true(is_condition_(e))
  })
  it("can use negated expression", {
    e <- quote(!y == 1 | z <= 1)
    expect_true(is_condition_(e))
  })
  it("can use nested expression", {
    e <- quote((y == 1) | z <= 1)
    expect_true(is_condition_(e))
  })
  it("can use negated nested expression", {
    e <- quote(!(y == 1 & x > 1) | z <= 1)
    expect_true(is_condition_(e))
  })
})

describe("conditional", {
  it("can detect conditional rules", {
    v <- validator( if ( x > 1) y == 1,
                    if (x > 1) a == "a1",
                    a %in% c("a1", "a2"), # pure categorical
                    if (A=="a") B == "b", # pure categorical
                    x > 1                 # pure linear
    )
    expect_equal( is_conditional(v)
                , c(TRUE, TRUE, FALSE, FALSE, FALSE))
  })
  it("can detect more complex rules", {
    v <- validator( if ( x > 1 && z >= 1) y == 1,
                    if (x > 1) y == 1 || z <= 1,
                    if (x > 1) y == 1 | z <= 1,
                    y == 1 | z <= 1
    )
    expect_equal( is_conditional(v)
                  , c(TRUE, TRUE, TRUE, TRUE))
  })
})

describe("conditional rules as mip rules", {
  it("transforms simple rule",{
    mr <- to_miprules(validator(if(x>1) y>2))
    expect_equal(vapply(mr, as.character, ""), c(
      "V1._lin1 + V1._lin2 <= 1",
      "x - 1e+07*V1._lin1 <= 1",
      "-y - 1e+07*V1._lin2 < -2"
    ))
  })
  it("uses different variables for each clause", {
    mr <- to_miprules(validator(if (x > 1) y > 2 & z > 3))
    expect_equal(
      get_mr_rules(mr),
      c("V1", "V1._lin1", "V1._lin2", "V1", "V1._lin3", "V1._lin4")
    )
  })
})
