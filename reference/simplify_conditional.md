# Simplify if-rules

An if-rule can have parts that are not needed, because of the other
rules. This function removes them. The result accepts exactly the same
data as the original rule set.

## Usage

``` r
simplify_conditional(x, ...)
```

## Arguments

- x:

  [`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
  object with the rules. The rules should not contradict each other, see
  [`is_infeasible()`](https://data-cleaning.github.io/validatetools/reference/is_infeasible.md).

- ...:

  not used.

## Value

[`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
object with the simplified rules.

## Details

An if-rule is the same as an "or": `if (A) B` equals `!A | B`. The
function removes a part in three cases:

- **a part that can never be true** (*non-relaxing*). With the rule
  `age < 12`, the rule `if (income > 0) age >= 16` becomes
  `income <= 0`.

- **a part that is always true** (*non-constraining*). Then the other
  parts are not needed. The rules `if (age < 16) income == 0` and
  `if (age >= 16) income >= 0` together mean that `income >= 0` for
  everybody, so the second rule becomes `income >= 0`.

- **a part that repeats another part**: `if (x > 0 & x > 1) y > 0`
  becomes `if (x > 1) y > 0`.

Rules that can not be simplified keep their original form.

## Metadata

Rules keep their name, label and other metadata. A rule that is changed
has origin "validatetools", and the original rule is added to its
description.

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

## See also

Other redundancy:
[`detect_fixed_variables()`](https://data-cleaning.github.io/validatetools/reference/detect_fixed_variables.md),
[`detect_redundancy()`](https://data-cleaning.github.io/validatetools/reference/detect_redundancy.md),
[`is_implied_by()`](https://data-cleaning.github.io/validatetools/reference/is_implied_by.md),
[`remove_redundancy()`](https://data-cleaning.github.io/validatetools/reference/remove_redundancy.md),
[`simplify_fixed_variables()`](https://data-cleaning.github.io/validatetools/reference/simplify_fixed_variables.md),
[`simplify_rules()`](https://data-cleaning.github.io/validatetools/reference/simplify_rules.md),
[`substitute_values()`](https://data-cleaning.github.io/validatetools/reference/substitute_values.md)

## Examples

``` r
# `age >= 16` can never be true, so nobody has an income
rules <- validator(
  r1 = if (income > 0) age >= 16,
  r2 = age < 12
)
simplify_conditional(rules)
#> Object of class 'validator' with 2 elements:
#>  r1: income <= 0
#>  r2: age < 12

# `income >= 0` is always true, so the condition of r2 is not needed
rules <- validator(
  r1 = if (age < 16) income == 0,
  r2 = if (age >= 16) income >= 0
)
simplify_conditional(rules)
#> Object of class 'validator' with 2 elements:
#>  r1: age >= 16 | (income == 0)
#>  r2: income >= 0

# `income > 0` is not needed
rules <- validator(
  r1 = if (income > 0 & income > 1000) age >= 18
)
simplify_conditional(rules)
#> Object of class 'validator' with 1 elements:
#>  r1: income <= 1000 | (age >= 18)
```
