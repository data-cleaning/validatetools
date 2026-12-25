# Replace variables that can have only one value

Finds the variables that can have only one value with
[`detect_fixed_variables()`](https://data-cleaning.github.io/validatetools/reference/detect_fixed_variables.md),
and fills in these values in all rules with
[`substitute_values()`](https://data-cleaning.github.io/validatetools/reference/substitute_values.md).
The rules become shorter, and a rule such as `x == 0` is added for each
fixed variable, so the result accepts the same data as the original.

## Usage

``` r
simplify_fixed_variables(x, eps = 1e-08, ...)
```

## Arguments

- x:

  [`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
  object with the rules.

- eps:

  largest difference between the lowest and highest value of a numerical
  variable that is seen as fixed.

- ...:

  passed to
  [`substitute_values()`](https://data-cleaning.github.io/validatetools/reference/substitute_values.md).

## Value

[`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
object in which the fixed variables are replaced with their value.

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
[`simplify_rules()`](https://data-cleaning.github.io/validatetools/reference/simplify_rules.md),
[`substitute_values()`](https://data-cleaning.github.io/validatetools/reference/substitute_values.md)

## Examples

``` r
rules <- validator(
  total   == part_a + part_b,
  part_a  >= 0,
  part_b  >= 0,
  total   <= 0
)

# parts that are not negative with a total of 0
detect_fixed_variables(rules)
#> $part_a
#> [1] 0
#> 
#> $part_b
#> [1] 0
#> 
#> $total
#> [1] 0
#> 

simplify_fixed_variables(rules)
#> Object of class 'validator' with 3 elements:
#>  .const_part_a: part_a == 0
#>  .const_part_b: part_b == 0
#>  .const_total : total == 0
```
