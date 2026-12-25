context("lpsolve")

describe("lp_solve",{
  it("can translate simple lin rule", {
    v <- validator(3*x <= 2)

    lin_rules <- lin_as_mip_rules(v)
    exp <- list( a = 3,
                 op = "<=",
                 b = 2,
                 rule = "V1",
                 type = "double",
                 weight = Inf)

    expect_equivalent(lin_rules[[1]], exp)
  })
  it("can translate lin rules to lpsolve object", {
    v <- validator(x > 1, y < 3)
    lin_rules <- lin_as_mip_rules(v)
    lp <- translate_mip_lp(lin_rules)
    expect_equal(dim(lp), c(2, 2))
    expect_equal(colnames(lp), c("x", "y"))
    # strict inequalities: -x <= -1 - eps, y <= 3 - eps
    expect_equal(lpSolveAPI::get.constr.value(lp), c(-1.001, 2.999))
  })
})
