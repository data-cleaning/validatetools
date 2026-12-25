# Which rules contradict a rule?

Finds the rules that are in conflict with the rules in `rule_name`. Use
it after
[`detect_infeasible_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_infeasible_rules.md),
to see all rules of a contradiction and decide which one is wrong.

## Usage

``` r
is_contradicted_by(x, rule_name, verbose = interactive())
```

## Arguments

- x:

  [`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
  object with the rules.

- rule_name:

  `character` with the names of one or more rules.

- verbose:

  if `TRUE`, print the result with the text of the rules. The default is
  `TRUE` in an interactive session.

## Value

`character` with the names of the conflicting rules, in the order of the
rule set. It is empty if there is no conflict.

## Details

The result has the rules that are part of a minimal conflict: a group of
rules, including `rule_name`, that contradict each other, but do not
when one of them is left out. Contradictions between other rules are not
reported.

For a large rule set with many overlapping contradictions the result can
be incomplete: solve the contradictions that were found and check again.

## See also

Other feasibility:
[`detect_boundary_cat()`](https://data-cleaning.github.io/validatetools/reference/detect_boundary_cat.md),
[`detect_boundary_num()`](https://data-cleaning.github.io/validatetools/reference/detect_boundary_num.md),
[`detect_contradicting_if_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_contradicting_if_rules.md),
[`detect_infeasible_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_infeasible_rules.md),
[`is_infeasible()`](https://data-cleaning.github.io/validatetools/reference/is_infeasible.md),
[`make_feasible()`](https://data-cleaning.github.io/validatetools/reference/make_feasible.md)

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
