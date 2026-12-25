# Translate mip rules into an lpSolve problem

Translate mip rules into an lpSolve problem

## Usage

``` r
translate_mip_lp(rules, objective = NULL, eps = STRICT_EPS, ...)
```

## Arguments

- rules:

  `list` of
  [`mip_rule()`](https://data-cleaning.github.io/validatetools/reference/mip_rule.md)
  objects.

- objective:

  named `numeric` with the cost of variables, this is minimized.

- eps:

  a mixed integer problem has no strict inequalities: `x < b` is solved
  as `x <= b - eps`.

- ...:

  options for lpSolve, see
  [`lpSolveAPI::lp.control.options()`](https://rdrr.io/pkg/lpSolveAPI/man/lp.control.options.html).

## Value

an `lpSolveAPI` object.
