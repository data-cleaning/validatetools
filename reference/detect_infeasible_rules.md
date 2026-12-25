# Which rules should be removed to solve a contradiction?

Finds the smallest number of rules that have to be removed, such that
the other rules do not contradict each other.

## Usage

``` r
detect_infeasible_rules(x, weight = numeric(), ..., verbose = interactive())
```

## Arguments

- x:

  [`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
  object with the rules.

- weight:

  named `numeric` with the weight of rules, e.g. `c(rule1 = 10)`. Rules
  that are not mentioned have weight 1.

- ...:

  not used

- verbose:

  if `TRUE`, print the result with the text of the rules. The default is
  `TRUE` in an interactive session.

## Value

`character` with the names of the rules to remove. It is empty if there
is no contradiction.

## Details

A contradiction always has several rules, and the function can not know
which of them is wrong. For `age >= 18` and `age < 12` it is enough to
remove one of both. If several solutions are equally good, the first
rules are chosen. So see the result as a starting point:

- use
  [`is_contradicted_by()`](https://data-cleaning.github.io/validatetools/reference/is_contradicted_by.md)
  to find the other rules of the contradiction;

- use `weight` for rules that you want to keep. The function minimizes
  the total weight of the rules that are removed. Rules with weight
  `Inf` are never removed.

## See also

Other feasibility:
[`detect_boundary_cat()`](https://data-cleaning.github.io/validatetools/reference/detect_boundary_cat.md),
[`detect_boundary_num()`](https://data-cleaning.github.io/validatetools/reference/detect_boundary_num.md),
[`detect_contradicting_if_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_contradicting_if_rules.md),
[`is_contradicted_by()`](https://data-cleaning.github.io/validatetools/reference/is_contradicted_by.md),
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
