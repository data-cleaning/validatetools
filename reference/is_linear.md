# Which rules are linear?

A linear rule compares sums of numerical variables, e.g.
`profit == turnover - cost` or `2 * x + y <= 10`.

## Usage

``` r
is_linear(x, ...)
```

## Arguments

- x:

  [`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
  object with the rules.

- ...:

  not used

## Value

`logical` with for each rule whether it is linear.

## See also

Other rule types:
[`is_categorical()`](https://data-cleaning.github.io/validatetools/reference/is_categorical.md),
[`is_conditional()`](https://data-cleaning.github.io/validatetools/reference/is_conditional.md)

## Examples

``` r
rules <- validator(
  job    %in% c("employed", "none"),
  profit == turnover - cost,
  if (job == "none") income == 0,
  if (job == "none") has_wage == FALSE
)

is_linear(rules)
#> [1] FALSE  TRUE FALSE FALSE
```
