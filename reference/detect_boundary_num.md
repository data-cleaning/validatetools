# Which range of values is allowed for numerical variables?

Finds the lowest and highest value of each numerical variable that is
allowed by the combination of all rules. This is an easy check with
common sense: is it right that `income` can not be larger than 5000? If
not, one of the rules is too strict.

## Usage

``` r
detect_boundary_num(x, eps = 1e-08, ...)
```

## Arguments

- x:

  [`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
  object with the rules. The rules should not contradict each other, see
  [`is_infeasible()`](https://data-cleaning.github.io/validatetools/reference/is_infeasible.md).

- eps:

  precision of the bounds: they are rounded to this value.

- ...:

  not used

## Value

[`data.frame()`](https://rdrr.io/r/base/data.frame.html) with a row for
each numerical variable and columns "variable", "lowerbound" and
"upperbound".

## Details

- `-Inf` and `Inf` mean that the rules have no lower or upper bound.

- A bound can be a value that is not allowed itself: the lower bound of
  `x > 1` is 1.

- Values within the range are not always allowed: the rule
  `x < 1 | x > 5` leaves a gap that is not shown.

## Supported rules

The functions use rules about one record with:

- linear equations and inequalities: `profit == turnover - cost`,
  `x + 2 * y <= 10`, `x != 1`;

- a ratio with a constant: `cost / turnover >= 0.6`, and
  `in_range(age, 0, 120)`;

- categories: `job %in% c("employed", "none")`, `job != "none"`;

- logical variables: `has_job == TRUE`;

- combinations of these with `if`, `&`, `|` and `!`.

Other rules are ignored with a warning, for example rules with
`mean(x)`, `is.na(x)`, `x * y`, `log(x)` or regular expressions. So a
contradiction with such a rule is not found.

Missing values are not taken into account: a variable is assumed to have
a value.

Very small differences are not seen: two numbers should differ at least
0.00001, or 1e-9 times the largest number with which the variable is
compared.

## References

Statistical Data Cleaning with Applications in R (2018), Chapter 8, M.
van der Loo and E. de Jonge

Simplifying constraints in data editing (2015). Technical Report
2015\|18, Statistics Netherlands, J. Daalmans

## See also

[`detect_fixed_variables()`](https://data-cleaning.github.io/validatetools/reference/detect_fixed_variables.md)
for variables with only one possible value.

Other feasibility:
[`detect_boundary_cat()`](https://data-cleaning.github.io/validatetools/reference/detect_boundary_cat.md),
[`detect_contradicting_if_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_contradicting_if_rules.md),
[`detect_infeasible_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_infeasible_rules.md),
[`is_contradicted_by()`](https://data-cleaning.github.io/validatetools/reference/is_contradicted_by.md),
[`is_infeasible()`](https://data-cleaning.github.io/validatetools/reference/is_infeasible.md),
[`make_feasible()`](https://data-cleaning.github.io/validatetools/reference/make_feasible.md)

## Examples

``` r
rules <- validator(
  job   %in% c("employed", "none"),
  hours >= 0,
  hours + travel_time <= 60,
  travel_time >= 5,
  if (job == "none") hours == 0,
  hours > 10
)

# `hours` can not be more than 55, because of the travel time
detect_boundary_num(rules)
#>                variable lowerbound upperbound
#> hours             hours         10         55
#> travel_time travel_time          5         50

# "none" is not possible, because `hours` is always more than 10
detect_boundary_cat(rules)
#> $job
#> [1] "employed"
#> 

# also show the categories that are not allowed
detect_boundary_cat(rules, as_df = TRUE)
#>   variable    value min max
#> 1      job employed   1   1
#> 2      job     none   0   0
```
