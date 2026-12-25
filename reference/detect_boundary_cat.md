# Which values are allowed for categorical variables?

Finds the categories of each categorical variable, and the values of
each logical variable, that are allowed by the combination of all rules.
If a category is missing in the result, the rules make it impossible.
Check if that is intended:
[`detect_contradicting_if_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_contradicting_if_rules.md)
can show the cause.

## Usage

``` r
detect_boundary_cat(x, ..., as_df = FALSE)
```

## Arguments

- x:

  [`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
  object with the rules. The rules should not contradict each other, see
  [`is_infeasible()`](https://data-cleaning.github.io/validatetools/reference/is_infeasible.md).

- ...:

  not used

- as_df:

  if `TRUE`, return a `data.frame` that also has the categories that are
  not allowed.

## Value

named `list` with the allowed values of each variable, or `NULL` if
there are no categorical variables. If `as_df = TRUE`: a `data.frame`
with a row for each category and columns `variable`, `value`, `min` and
`max`. With `max = 0` the category is not allowed, with `min = 1` it is
the only category that is allowed.

## Details

Only categories that are used in the rules are known. A rule with all
categories, e.g. `job %in% c("employed", "none")`, makes the result
complete.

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

## See also

Other feasibility:
[`detect_boundary_num()`](https://data-cleaning.github.io/validatetools/reference/detect_boundary_num.md),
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
