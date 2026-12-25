# Do the rules contradict each other?

A rule set is *infeasible* when no record can satisfy all its rules,
because some of them contradict each other. For example `age >= 18` and
`age < 12`. With such a rule set every record is wrong, so the
contradiction has to be solved first: most other functions of this
package stop with an error.

## Usage

``` r
is_infeasible(x, ..., verbose = interactive())
```

## Arguments

- x:

  [`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html)
  object with the rules.

- ...:

  not used

- verbose:

  if `TRUE`, print advice on what to do next. The default is `TRUE` in
  an interactive session.

## Value

`TRUE` if the rules contradict each other, otherwise `FALSE`.

## Details

If the result is `TRUE`, use
[`detect_infeasible_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_infeasible_rules.md)
to find a rule that causes the problem and
[`is_contradicted_by()`](https://data-cleaning.github.io/validatetools/reference/is_contradicted_by.md)
to see with which rules it conflicts.

If the result is `FALSE` there is at least one record that satisfies all
rules. That does not mean that the rules are what you intended: also
check
[`detect_contradicting_if_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_contradicting_if_rules.md).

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

Other feasibility:
[`detect_boundary_cat()`](https://data-cleaning.github.io/validatetools/reference/detect_boundary_cat.md),
[`detect_boundary_num()`](https://data-cleaning.github.io/validatetools/reference/detect_boundary_num.md),
[`detect_contradicting_if_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_contradicting_if_rules.md),
[`detect_infeasible_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_infeasible_rules.md),
[`is_contradicted_by()`](https://data-cleaning.github.io/validatetools/reference/is_contradicted_by.md),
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
