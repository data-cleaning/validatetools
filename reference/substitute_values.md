# Fill in the value of a variable

Replaces variables with a value, and simplifies the rules that use them.
This is useful to see which rules are left for a certain group, e.g.
everybody with `job = "none"`, or to fill in a parameter, e.g.
`max_height = 250`.

## Usage

``` r
substitute_values(.x, .values = list(), ..., .add_constraints = TRUE)
```

## Arguments

- .x:

  [`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
  object with the rules. The rules should not contradict each other, see
  [`is_infeasible()`](https://data-cleaning.github.io/validatetools/reference/is_infeasible.md).

- .values:

  named `list` with one value for each variable.

- ...:

  values of variables, e.g. `job = "none"`. Can be combined with
  `.values`.

- .add_constraints:

  if `TRUE`, add a rule such as `job == "none"` for each value.

## Value

[`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
object in which the variables are replaced with their value.

## Details

Rules that are always true for these values are removed. Rules that are
never true are also removed, with a warning: the values are not allowed
by the rules.

## Metadata

Rules keep their name, label and other metadata. A rule that is changed
has origin "validatetools", and the original rule is added to its
description.

## See also

Other redundancy:
[`detect_fixed_variables()`](https://data-cleaning.github.io/validatetools/reference/detect_fixed_variables.md),
[`detect_redundancy()`](https://data-cleaning.github.io/validatetools/reference/detect_redundancy.md),
[`is_implied_by()`](https://data-cleaning.github.io/validatetools/reference/is_implied_by.md),
[`remove_redundancy()`](https://data-cleaning.github.io/validatetools/reference/remove_redundancy.md),
[`simplify_conditional()`](https://data-cleaning.github.io/validatetools/reference/simplify_conditional.md),
[`simplify_fixed_variables()`](https://data-cleaning.github.io/validatetools/reference/simplify_fixed_variables.md),
[`simplify_rules()`](https://data-cleaning.github.io/validatetools/reference/simplify_rules.md)

## Examples

``` r
rules <- validator(
  rule1 = height <= max_height,
  rule2 = if (job == "employed") age >= 16
)

# fill in a parameter
substitute_values(rules, max_height = 250)
#> Object of class 'validator' with 3 elements:
#>  rule1            : height <= 250
#>  rule2            : job != "employed" | (age >= 16)
#>  .const_max_height: max_height == 250

# the same, with a list
substitute_values(rules, list(max_height = 250))
#> Object of class 'validator' with 3 elements:
#>  rule1            : height <= 250
#>  rule2            : job != "employed" | (age >= 16)
#>  .const_max_height: max_height == 250

# without a rule for the value
substitute_values(rules, max_height = 250, .add_constraints = FALSE)
#> Object of class 'validator' with 2 elements:
#>  rule1: height <= 250
#>  rule2: job != "employed" | (age >= 16)

# the condition of rule2 is true
substitute_values(rules, job = "employed")
#> Object of class 'validator' with 3 elements:
#>  rule1     : height <= max_height
#>  rule2     : age >= 16
#>  .const_job: job == "employed"

# rule2 is always true for other jobs, so it is removed
substitute_values(rules, job = "none")
#> Object of class 'validator' with 2 elements:
#>  rule1     : height <= max_height
#>  .const_job: job == "none"
```
