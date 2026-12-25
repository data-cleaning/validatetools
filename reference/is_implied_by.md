# Why is a rule superfluous?

Finds the rules from which a redundant rule follows. Use it to check the
result of
[`detect_redundancy()`](https://data-cleaning.github.io/validatetools/reference/detect_redundancy.md):
is the rule really superfluous, or is one of the other rules wrong?

## Usage

``` r
is_implied_by(x, rule_name, ..., verbose = interactive())
```

## Arguments

- x:

  [`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
  object with the rules.

- rule_name:

  `character` with the names of the rules to be checked.

- ...:

  not used

- verbose:

  if `TRUE`, print the result with the text of the rules. The default is
  `TRUE` in an interactive session.

## Value

`character` with the names of the rules that imply `rule_name`. It is
empty if the rule is not redundant.

## Details

The result has all rules that are used in an explanation. If there is
more than one explanation, the rules of these explanations are combined.
Only the names in `rule_name` are not used as explanation, so check
rules that say the same one at a time.

## See also

Other redundancy:
[`detect_fixed_variables()`](https://data-cleaning.github.io/validatetools/reference/detect_fixed_variables.md),
[`detect_redundancy()`](https://data-cleaning.github.io/validatetools/reference/detect_redundancy.md),
[`remove_redundancy()`](https://data-cleaning.github.io/validatetools/reference/remove_redundancy.md),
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
