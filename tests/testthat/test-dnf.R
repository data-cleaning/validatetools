context("dnf")

# for rules that are translated into one clause
one_clause <- function(e){
  clauses <- as_dnfs(e)
  expect_length(clauses, 1)
  clauses[[1]]
}

test_that("dnf", {
  expr <- quote(if (x > 1) y > 3)
  clause <- one_clause(expr)
  expect_equal(length(clause), 2)
})

test_that("rewritten if", {
  expr <- quote(!(gender %in% "male" & y > 3) | x > 6)
  clause <- one_clause(expr)
  expect_equal(as.character(clause), '!(gender %in% "male") | y <= 3 | x > 6')
})

test_that("clause as.character", {
  expr <- quote(if (x > 1) y > 3)
  clause <- one_clause(expr)
  expect_equal(as.character(clause), "x <= 1 | y > 3")
})

test_that("clause as if", {
  expr <- quote(if (x > 1) y > 3)
  clause <- one_clause(expr)
  expect_equal(as.character(clause, as_if = TRUE), "if (x > 1) y > 3")
  
  expr <- quote(if (x > 1) (y > 3))
  clause <- one_clause(expr)
  expect_equal(as.character(clause, as_if = TRUE), "if (x > 1) y > 3")

  expr <- quote(!(x > 1)|(y > 3))
  clause <- one_clause(expr)
  expect_equal(as.character(clause, as_if = TRUE), "if (x > 1) y > 3")

  expr <- quote(!(x > 1) | y > 3)
  clause <- one_clause(expr)
  expect_equal(as.character(clause, as_if = TRUE), "if (x > 1) y > 3")

  expr <- quote(!(x > 1 & z > 2) | y > 3)
  clause <- one_clause(expr)
  expect_equal(as.character(clause), "x <= 1 | z <= 2 | y > 3")
  expect_equal(as.character(clause, as_if=TRUE), "if (x > 1 & z > 2) y > 3")
})

test_that("simple clause works",{
  expr <- quote(x > 1)
  clause <- one_clause(expr)
  expect_equal(as.character(clause), "x > 1")
  
  expr <- quote((x > 1))
  clause <- one_clause(expr)
  expect_equal(as.character(clause), "x > 1")

  expr <- quote(!(x > 1))
  clause <- one_clause(expr)
  expect_equal(as.character(clause), "x <= 1")
})

test_that("low level stuff works", {
  # to test for op edge case
  expect_equal(op(quote(1)), 1)
  
  # to test for or statement
  expr <- quote( x > 1 || y > 2)
  dnf <- one_clause(expr)
  expect_equal(as.character(dnf), "x > 1 | y > 2")
  
  # to test for print (output is equal to previous test)
  expect_output(print(dnf), as.character(dnf))
  
  # invalid expression
  expr <- quote(while(true){})
  expect_false(is_translatable_(expr))
})

test_that("long statement works", {
  long_sum <- paste0("x", 1:100, collapse = " + ")
  text <- paste0(long_sum, " == 0")
  expr <- parse(text = text)[[1]]
  dnf <- one_clause(expr)
  s <- as.character(dnf)
  expect_equal(s, text)
})


describe("as_dnfs, one clause", {
  it("works with simple expressions", {
    dnf <- one_clause(quote(x > 1))
    expect_equal(dnf[[1]], quote(x > 1))
    expect_equal(length(dnf), 1)
    
    dnf <- one_clause(quote(x == 1))
    expect_equal(dnf[[1]], quote(x == 1))
    expect_equal(length(dnf), 1)
    
    dnf <- one_clause(quote(A == "a"))
    expect_equal(dnf[[1]], quote(A == "a"))
    expect_equal(length(dnf), 1)
  })
  
  it("works with if statements", {
    dnf <- one_clause(quote(if (x > 1) y < 0))
    expect_equivalent(dnf, expression(x <=1, y < 0))
    
    
    dnf <- one_clause(quote(if (A == "a") y < 0))
    expect_equivalent(dnf, expression(A != "a", y < 0))
    
    dnf <- one_clause(quote(if (A != "a") y < 0))
    expect_equivalent(dnf, expression(A == "a", y < 0))
    
    dnf <- one_clause(quote(if (A %in% "a") y < 0))
    expect_equivalent(dnf, expression(!(A %in% "a"), y < 0))
  })
  
  it("works with complex if statements", {
    dnf <- one_clause(quote(if (x > 1 & z > 1) y < 0))
    expect_equal(dnf[[1]], quote(x <= 1))
    expect_equal(dnf[[2]], quote(z <= 1))
    expect_equal(dnf[[3]], quote(y < 0))
    
    expect_equal(length(dnf), 3)
    
    dnf <- one_clause(quote(if (x > 1 & z > 1 & w > 1) y < 0))
    expect_equivalent(dnf, expression(x <= 1, z <= 1, w <= 1, y < 0))
  })
  
  it("works on issue of negated linear consequent", {
    dnf <- one_clause(quote(if (A==TRUE) !x < 0))
    expect_equivalent(as.expression(dnf), expression(A == FALSE | x >= 0))
    
    dnf <- one_clause(quote(if (y > 0) !x < 0))
    expect_equivalent(as.expression(dnf), expression(y <= 0 | x >= 0))
    
    dnf <- one_clause(quote(if (!y > 0) !x < 0))
    expect_equivalent(as.expression(dnf), expression(y > 0 | x >= 0))
    
    dnf <- one_clause(quote(if (!y > 0) !x < 0 | z > 0))
    expect_equivalent(as.expression(dnf), expression(y > 0 | x >= 0 | z > 0))
    
    dnf <- one_clause(quote(if (!y > 0) !x < 0 | !z > 0))
    expect_equivalent(as.expression(dnf), expression(y > 0 | x >= 0 | z <= 0))
  })
  
  
})

describe("as_dnfs", {
  to_text <- function(e) vapply(as_dnfs(e), as.character, "")

  it("gives a clause for each part of an 'and'", {
    expect_equal(to_text(quote(x > 0 & y > 0)), c("x > 0", "y > 0"))
    expect_equal(to_text(quote(if (x > 0) y > 0 & z > 0)), c("x <= 0 | y > 0", "x <= 0 | z > 0"))
    expect_equal(to_text(quote(if (x > 0 | y > 0) z > 0)), c("x <= 0 | z > 0", "y <= 0 | z > 0"))
    expect_equal(to_text(quote(!(x > 0 | y > 0))), c("x <= 0", "y <= 0"))
  })
  it("rewrites in_range", {
    expect_equal(to_text(quote(in_range(x, 0, 1))), c("x >= 0", "x <= 1"))
    expect_equal(to_text(quote(validate::in_range(x, max = 1, min = 0))), c("x >= 0", "x <= 1"))
    expect_equal(to_text(quote(in_range(x, 0, 1, strict = TRUE))), c("x > 0", "x < 1"))
  })
  it("rewrites ratios", {
    expect_equal(to_text(quote(a / 2 >= 3)), "a >= 6")
    expect_equal(to_text(quote(a / -2 >= 3)), "a <= -6")
    # the sign of b is not known
    expect_equal(
      to_text(quote(a / b >= 3)),
      c("b > 0 | b < 0", "b > 0 | a <= 3 * b", "a >= 3 * b | b < 0", "a >= 3 * b | a <= 3 * b")
    )
  })
})
