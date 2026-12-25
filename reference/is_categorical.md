# Which rules are categorical?

A categorical rule only has categorical or logical variables, e.g.
`job %in% c("employed", "none")` or
`if (job == "none") has_wage == FALSE`.

## Usage

``` r
is_categorical(x, ...)
```

## Arguments

- x:

  [`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
  object with the rules.

- ...:

  not used

## Value

`logical` with for each rule whether it only has categorical and logical
variables.

## See also

Other rule types:
[`is_conditional()`](https://data-cleaning.github.io/validatetools/reference/is_conditional.md),
[`is_linear()`](https://data-cleaning.github.io/validatetools/reference/is_linear.md)

## Examples

``` r
rules <- validator(
  job    %in% c("employed", "none"),
  profit == turnover - cost,
  if (job == "none") income == 0,
  if (job == "none") has_wage == FALSE
)

is_categorical(rules)
#> [1]  TRUE FALSE FALSE  TRUE
```
