# Remove superfluous rules

Removes the rules that follow from the other rules, see
[`detect_redundancy()`](https://data-cleaning.github.io/validatetools/reference/detect_redundancy.md).
The result accepts exactly the same data as the original rule set.

## Usage

``` r
remove_redundancy(x, ..., verbose = interactive())
```

## Arguments

- x:

  [`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
  object with the rules. The rules should not contradict each other, see
  [`is_infeasible()`](https://data-cleaning.github.io/validatetools/reference/is_infeasible.md).

- ...:

  not used

- verbose:

  if `TRUE`, print the rules that are removed. The default is `TRUE` in
  an interactive session.

## Value

[`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
object without the redundant rules.

## Details

The rules are checked one by one, starting with the last rule. So if two
rules say the same, the first one is kept.

A redundant rule can still be useful: `age > 12` may give a clearer
message to users of the data than the more complicated rules from which
it follows. Look at the rules that are removed before you replace the
original rule set.

## Metadata

Rules keep their name, label and other metadata. A rule that is changed
has origin "validatetools", and the original rule is added to its
description.

## See also

Other redundancy:
[`detect_fixed_variables()`](https://data-cleaning.github.io/validatetools/reference/detect_fixed_variables.md),
[`detect_redundancy()`](https://data-cleaning.github.io/validatetools/reference/detect_redundancy.md),
[`is_implied_by()`](https://data-cleaning.github.io/validatetools/reference/is_implied_by.md),
[`simplify_conditional()`](https://data-cleaning.github.io/validatetools/reference/simplify_conditional.md),
[`simplify_fixed_variables()`](https://data-cleaning.github.io/validatetools/reference/simplify_fixed_variables.md),
[`simplify_rules()`](https://data-cleaning.github.io/validatetools/reference/simplify_rules.md),
[`substitute_values()`](https://data-cleaning.github.io/validatetools/reference/substitute_values.md)

## Examples

``` r
rules <- validator(
  rule1 = age > 12,
  rule2 = age > 18
)

# rule1 is not needed
detect_redundancy(rules)
#> rule1 rule2 
#>  TRUE FALSE 

# because it follows from rule2
is_implied_by(rules, "rule1", verbose = TRUE)
#> Rule(s)
#>   rule1: age > 12
#> implied by:
#>   rule2: age > 18
#> [1] "rule2"

remove_redundancy(rules, verbose = TRUE)
#> Removed redundant rule(s):
#>   rule1: age > 12
#> Object of class 'validator' with 1 elements:
#>  rule2: age > 18

# Two rules that say the same
rules <- validator(
  rule1 = if (job == "none") income == 0,
  rule2 = if (income != 0) job != "none"
)

# both are redundant, because of the other one
detect_redundancy(rules)
#> rule1 rule2 
#>  TRUE  TRUE 

# but only the last one is removed
remove_redundancy(rules, verbose = TRUE)
#> Removed redundant rule(s):
#>   rule2: if (income != 0) job != "none"
#> Object of class 'validator' with 1 elements:
#>  rule1: job != "none" | (income == 0)
```
