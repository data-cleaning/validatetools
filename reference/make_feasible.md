# Remove rules that cause a contradiction

Removes the rules that are found by
[`detect_infeasible_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_infeasible_rules.md),
so the remaining rules do not contradict each other.

## Usage

``` r
make_feasible(x, ..., verbose = interactive())
```

## Arguments

- x:

  [`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
  object with the rules.

- ...:

  passed to
  [`detect_infeasible_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_infeasible_rules.md),
  e.g. `weight`.

- verbose:

  if `TRUE`, print the result with the text of the rules. The default is
  `TRUE` in an interactive session.

## Value

[`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
object without the rules that cause a contradiction.

## Details

This is a quick way to continue with a rule set, but it removes rules
that someone has written for a reason. It is often better to look at the
contradiction with
[`is_contradicted_by()`](https://data-cleaning.github.io/validatetools/reference/is_contradicted_by.md)
and to correct the rule that is wrong. Use `weight` to protect the rules
that you trust.

## See also

Other feasibility:
[`detect_boundary_cat()`](https://data-cleaning.github.io/validatetools/reference/detect_boundary_cat.md),
[`detect_boundary_num()`](https://data-cleaning.github.io/validatetools/reference/detect_boundary_num.md),
[`detect_contradicting_if_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_contradicting_if_rules.md),
[`detect_infeasible_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_infeasible_rules.md),
[`is_contradicted_by()`](https://data-cleaning.github.io/validatetools/reference/is_contradicted_by.md),
[`is_infeasible()`](https://data-cleaning.github.io/validatetools/reference/is_infeasible.md)

## Examples

``` r
rules <- validator(
  adult = age >= 18,
  child = age < 12,
  work  = if (income > 0) age >= 15
)

# no age can satisfy both `adult` and `child`
is_infeasible(rules)
#> [1] TRUE

# removing one rule is enough
detect_infeasible_rules(rules, verbose = TRUE)
#> Found: 
#>   adult: age >= 18
#> [1] "adult"

# with which rules is it in conflict?
is_contradicted_by(rules, "adult", verbose = TRUE)
#> Rule(s): 
#>   adult: age >= 18
#> contradicted by:
#>   child: age < 12
#> [1] "child"

# `adult` is right, so keep it: `child` is now chosen
detect_infeasible_rules(rules, weight = c(adult = Inf), verbose = TRUE)
#> Found: 
#>   child: age < 12
#> [1] "child"

# remove the rule
make_feasible(rules, weight = c(adult = Inf), verbose = TRUE)
#> Found: 
#>   child: age < 12
#> Dropping rule(s): "child"
#> Object of class 'validator' with 2 elements:
#>  adult: age >= 18
#>  work : income <= 0 | (age >= 15)
```
