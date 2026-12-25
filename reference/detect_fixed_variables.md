# Which variables can have only one value?

Finds variables for which the rules allow exactly one value. For
example, `x >= 0` and `x <= 0` together mean `x == 0`. This may be a
mistake in the rules. If it is intended, the rules can be simplified
with
[`simplify_fixed_variables()`](https://data-cleaning.github.io/validatetools/reference/simplify_fixed_variables.md).

## Usage

``` r
detect_fixed_variables(x, eps = x$options("lin.eq.eps"), ...)
```

## Arguments

- x:

  [`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
  object with the rules. The rules should not contradict each other, see
  [`is_infeasible()`](https://data-cleaning.github.io/validatetools/reference/is_infeasible.md).

- eps:

  largest difference between the lowest and highest value of a numerical
  variable that is seen as fixed.

- ...:

  not used.

## Value

named `list` with the value of each fixed variable, or `NULL` if there
are none.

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

[`simplify_fixed_variables()`](https://data-cleaning.github.io/validatetools/reference/simplify_fixed_variables.md)

Other redundancy:
[`detect_redundancy()`](https://data-cleaning.github.io/validatetools/reference/detect_redundancy.md),
[`is_implied_by()`](https://data-cleaning.github.io/validatetools/reference/is_implied_by.md),
[`remove_redundancy()`](https://data-cleaning.github.io/validatetools/reference/remove_redundancy.md),
[`simplify_conditional()`](https://data-cleaning.github.io/validatetools/reference/simplify_conditional.md),
[`simplify_fixed_variables()`](https://data-cleaning.github.io/validatetools/reference/simplify_fixed_variables.md),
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
