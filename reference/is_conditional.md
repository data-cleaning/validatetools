# Which rules are conditional?

A conditional rule is an if-rule, or a rule with "or", that has at least
one numerical part, e.g. `if (job == "none") income == 0`. An if-rule
with only categories is a categorical rule, see
[`is_categorical()`](https://data-cleaning.github.io/validatetools/reference/is_categorical.md).

## Usage

``` r
is_conditional(rules, ...)
```

## Arguments

- rules:

  [`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
  object with the rules.

- ...:

  not used

## Value

`logical` with for each rule whether it is conditional.

## See also

Other rule types:
[`is_categorical()`](https://data-cleaning.github.io/validatetools/reference/is_categorical.md),
[`is_linear()`](https://data-cleaning.github.io/validatetools/reference/is_linear.md)

## Examples

``` r
rules <- validator(
  job    %in% c("employed", "none"),
  profit == turnover - cost,
  if (job == "none") income == 0,
  if (job == "none") has_wage == FALSE
)

is_conditional(rules)
#> [1] FALSE FALSE  TRUE FALSE
```
