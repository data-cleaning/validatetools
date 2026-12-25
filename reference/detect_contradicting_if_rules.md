# Which if-rules have a condition that can never be true?

If-rules can contradict each other without making the rule set
infeasible. For example:

## Usage

``` r
detect_contradicting_if_rules(x, ..., verbose = interactive())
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

named `list` with an element for each condition that is not possible.
The name is the condition, the value has the names of the rules that
contradict each other. `NULL` if there are none.

## Details

    if (job == "none") income == 0
    if (job == "none") income > 0

Both rules are satisfied by everybody who has a job, so
[`is_infeasible()`](https://data-cleaning.github.io/validatetools/reference/is_infeasible.md)
returns `FALSE`. But together they say that nobody can have
`job == "none"`. That is probably not what was intended.

The function checks for each if-rule whether its condition is possible,
given all rules. It finds:

- `if (A) B` and `if (A) !B`: the rules have the same condition and
  opposite results;

- `if (A) B` and `if (B) !A`: the rules contradict each other in a
  chain;

- a condition that is not allowed by other rules, e.g.
  `if (age < 0) ...` and `age >= 0`.

If a condition is reported, one of the rules is wrong, or the rule set
says in a complicated way that the condition is not allowed. In the last
case, replace the rules with that statement, e.g. `job != "none"`.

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
[`detect_infeasible_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_infeasible_rules.md),
[`is_contradicted_by()`](https://data-cleaning.github.io/validatetools/reference/is_contradicted_by.md),
[`is_infeasible()`](https://data-cleaning.github.io/validatetools/reference/is_infeasible.md),
[`make_feasible()`](https://data-cleaning.github.io/validatetools/reference/make_feasible.md)

## Examples

``` r
# These rules can only be satisfied when nobody is self-employed
rules <- validator(
  hours_min = if (job == "self-employed") hours >= 10,
  hours_max = if (job == "self-employed") hours < 5
)

# there is no contradiction, as long as nobody is self-employed
is_infeasible(rules, verbose = FALSE)
#> [1] FALSE

conflicts <- detect_contradicting_if_rules(rules, verbose = TRUE)
#> 1 contradiction(s) with if clauses found:
#> When job == "self-employed":
#>   hours_min: if (job == "self-employed") hours >= 10
#>   hours_max: if (job == "self-employed") hours < 5
conflicts
#> $`job == "self-employed"`
#> [1] "hours_min" "hours_max"
#> 

# A chain: if you have an income you have a job, and with a job you have no income
rules <- validator(
  rule1 = if (income > 0) job == "yes",
  rule2 = if (job == "yes") income == 0
)

detect_contradicting_if_rules(rules, verbose = TRUE)
#> 1 contradiction(s) with if clauses found:
#> When income > 0:
#>   rule1: if (income > 0) job == "yes"
#>   rule2: if (job == "yes") income == 0
```
