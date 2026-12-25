context("miprule")

describe("get_mr_type",{
  it("can return correct type",{
    v <- validator(x > 1, A %in% 'b', x + y==3)
    rules <- c(cat_as_mip_rules(v), lin_as_mip_rules(v))
    expect_equal(get_mr_type(rules), c("A:b"="binary", x="double", y="double"))
  })
  it("can print", {
    v <- validator(x > 1, A %in% 'b', x + y==3)
    rules <- c(cat_as_mip_rules(v), lin_as_mip_rules(v))
    expect_output(print(rules))
  })
  it("can be an expression",{
    rules <- validator( x > 1
                      , A %in% 'b'
                      , x + y==3
                      )
    mr <- lin_as_mip_rules(rules)
    expect_equal(get_mr_expression(mr), expression(V1 = -x < -1, V3 = x + y == 3))
    expect_equal(get_mr_weights(mr), c(V1 = Inf, V3 = Inf))
  })
  it("can be a negative coefficient",{
    rules <- validator(-2*x > 0)
    mr <- lin_as_mip_rules(rules)[[1]]
    expect_equal(mr$a, c(x = 2))
    expect_equal(mr$op, "<")
    expect_equal(mr$b, 0)
  })
})
