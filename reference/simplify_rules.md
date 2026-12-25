# Simplify a rule set

Applies all simplifications of this package. The result has fewer or
shorter rules, and accepts the same data as the original rule set. These
steps are executed:

## Usage

``` r
simplify_rules(.x, .values = list(), ...)
```

## Arguments

- .x:

  [`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
  object with the rules.

- .values:

  named `list` with values of variables, for example to get the rules
  for one group.

- ...:

  values of variables, e.g. `job = "none"`. Can be combined with
  `.values`.

## Value

[`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
object with the simplified rules.

## Details

1.  [`substitute_values()`](https://data-cleaning.github.io/validatetools/reference/substitute_values.md):
    fill in the values that you supply, if any.

2.  [`simplify_fixed_variables()`](https://data-cleaning.github.io/validatetools/reference/simplify_fixed_variables.md):
    replace variables that can have only one value.

3.  [`simplify_conditional()`](https://data-cleaning.github.io/validatetools/reference/simplify_conditional.md):
    remove parts of if-rules that are not needed.

4.  [`remove_redundancy()`](https://data-cleaning.github.io/validatetools/reference/remove_redundancy.md):
    remove rules that follow from the other rules.

Use the separate functions if you want to check each step.

Solve problems in the rules first, with
[`is_infeasible()`](https://data-cleaning.github.io/validatetools/reference/is_infeasible.md)
and
[`detect_contradicting_if_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_contradicting_if_rules.md).
Otherwise a mistake is simplified too, and is more difficult to
recognize.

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

## See also

Other redundancy:
[`detect_fixed_variables()`](https://data-cleaning.github.io/validatetools/reference/detect_fixed_variables.md),
[`detect_redundancy()`](https://data-cleaning.github.io/validatetools/reference/detect_redundancy.md),
[`is_implied_by()`](https://data-cleaning.github.io/validatetools/reference/is_implied_by.md),
[`remove_redundancy()`](https://data-cleaning.github.io/validatetools/reference/remove_redundancy.md),
[`simplify_conditional()`](https://data-cleaning.github.io/validatetools/reference/simplify_conditional.md),
[`simplify_fixed_variables()`](https://data-cleaning.github.io/validatetools/reference/simplify_fixed_variables.md),
[`substitute_values()`](https://data-cleaning.github.io/validatetools/reference/substitute_values.md)

## Examples

``` r
rules <- validator(
  rule1 = if (age < 16) income == 0,
  rule2 = job %in% c("yes", "no"),
  rule3 = if (job == "yes") income > 0
)

# which rules are left for somebody with a job?
simplify_rules(rules, job = "yes")
#> Object of class 'validator' with 3 elements:
#>  rule1     : age >= 16
#>  rule3     : income > 0
#>  .const_job: job == "yes"

# and for a child?
simplify_rules(rules, age = 13)
#> Object of class 'validator' with 3 elements:
#>  .const_income: income == 0
#>  .const_age   : age == 13
#>  .const_job   : job == "no"
```
