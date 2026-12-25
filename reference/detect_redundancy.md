# Which rules are superfluous?

A rule is *redundant* when it is always true if the other rules are
satisfied. For example, `age > 12` is redundant if there is also a rule
`age > 18`. Without a redundant rule the rule set accepts exactly the
same data.

## Usage

``` r
detect_redundancy(x, ..., verbose = interactive())
```

## Arguments

- x:

  [`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
  object with the rules. The rules should not contradict each other, see
  [`is_infeasible()`](https://data-cleaning.github.io/validatetools/reference/is_infeasible.md).

- ...:

  not used.

- verbose:

  if `TRUE`, print the result with the text of the rules. The default is
  `TRUE` in an interactive session.

## Value

named `logical` with for each rule whether it is redundant.

## Details

Each rule is compared with all other rules. So if two rules say the
same, both are reported, but only one of them can be removed. Use
[`remove_redundancy()`](https://data-cleaning.github.io/validatetools/reference/remove_redundancy.md)
to remove rules, and
[`is_implied_by()`](https://data-cleaning.github.io/validatetools/reference/is_implied_by.md)
to see why a rule is redundant.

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
[`is_implied_by()`](https://data-cleaning.github.io/validatetools/reference/is_implied_by.md),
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
