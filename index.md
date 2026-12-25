# validatetools

Validation rules describe what correct data looks like. Rule sets grow,
and after a few years they can contain rules that contradict each other,
that say the same thing twice, or that together do not allow something
that is perfectly normal.

`validatetools` finds these problems in rules that are written with
[`validate`](https://github.com/data-cleaning/validate), and helps to
simplify them. It only needs the rules, no data.

## Installation

``` r

install.packages("validatetools")
```

The development version is available from r-universe:

``` r

install.packages(
  "validatetools",
  repos = c("https://data-cleaning.r-universe.dev", "https://cloud.r-project.org")
)
```

## Example

These rules look fine at first sight:

``` r

library(validatetools)
#> Loading required package: validate

rules <- validator(
  job_values = job %in% c("employed", "self-employed", "none"),
  work_age   = if (job == "employed") age >= 16,
  no_job     = if (job == "none") hours == 0,
  no_job2    = if (hours != 0) job != "none",
  hours_min  = hours >= 0,
  hours_max  = hours <= 80,
  self_a     = if (job == "self-employed") hours >= 10,
  self_b     = if (job == "self-employed") hours < 5
)
```

### Find problems

The rules do not contradict each other, so there is data that satisfies
all rules:

``` r

is_infeasible(rules)
#> [1] FALSE
```

But the if-rules do not allow anybody to be self-employed:

``` r

conflicts <- detect_contradicting_if_rules(rules, verbose = TRUE)
#> 1 contradiction(s) with if clauses found:
#> When job == "self-employed":
#>   self_a: if (job == "self-employed") hours >= 10
#>   self_b: if (job == "self-employed") hours < 5
detect_boundary_cat(rules)
#> $job
#> [1] "employed" "none"
```

Rule `self_b` is a mistake, so we remove it. Now all jobs are possible:

``` r

rules <- rules[names(rules) != "self_b"]
detect_boundary_cat(rules)
#> $job
#> [1] "employed"      "self-employed" "none"
```

### Simplify

Two rules say the same thing. One of them can be removed:

``` r

smaller <- remove_redundancy(rules, verbose = TRUE)
#> Removed redundant rule(s):
#>   no_job2: if (hours != 0) job != "none"
```

Which rules are left for an employee?

``` r

simplify_rules(rules, job = "employed")
#> Object of class 'validator' with 4 elements:
#>  work_age  : age >= 16
#>  hours_min : hours >= 0
#>  hours_max : hours <= 80
#>  .const_job: job == "employed"
#> Rules are evaluated using locally defined options
```

## Overview

| Question | Function |
|----|----|
| Do the rules contradict each other? | [`is_infeasible()`](https://data-cleaning.github.io/validatetools/reference/is_infeasible.md) |
| Which rules cause this? | [`detect_infeasible_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_infeasible_rules.md), [`is_contradicted_by()`](https://data-cleaning.github.io/validatetools/reference/is_contradicted_by.md) |
| Do if-rules make something impossible? | [`detect_contradicting_if_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_contradicting_if_rules.md) |
| Which values are allowed? | [`detect_boundary_num()`](https://data-cleaning.github.io/validatetools/reference/detect_boundary_num.md), [`detect_boundary_cat()`](https://data-cleaning.github.io/validatetools/reference/detect_boundary_cat.md), [`detect_fixed_variables()`](https://data-cleaning.github.io/validatetools/reference/detect_fixed_variables.md) |
| Which rules are not needed, and why? | [`detect_redundancy()`](https://data-cleaning.github.io/validatetools/reference/detect_redundancy.md), [`is_implied_by()`](https://data-cleaning.github.io/validatetools/reference/is_implied_by.md) |
| Can the rules be simpler? | [`simplify_rules()`](https://data-cleaning.github.io/validatetools/reference/simplify_rules.md), [`simplify_conditional()`](https://data-cleaning.github.io/validatetools/reference/simplify_conditional.md), [`remove_redundancy()`](https://data-cleaning.github.io/validatetools/reference/remove_redundancy.md) |
| Which rules are left for a certain group? | [`substitute_values()`](https://data-cleaning.github.io/validatetools/reference/substitute_values.md), [`simplify_rules()`](https://data-cleaning.github.io/validatetools/reference/simplify_rules.md) |

## Read more

- [Clean up a rule
  set](https://data-cleaning.github.io/validatetools/articles/clean_up_rules.html):
  all steps, with advice about what to do with the results.
- [How does it
  work?](https://data-cleaning.github.io/validatetools/articles/how_it_works.html):
  the method, its accuracy, and the meaning of warnings and errors.
- *Statistical Data Cleaning with Applications in R* (2018), M. van der
  Loo and E. de Jonge, chapter 8.
