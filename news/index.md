# Changelog

## validatetools 0.7.0

- New documentation:
  [`vignette("clean_up_rules")`](https://data-cleaning.github.io/validatetools/articles/clean_up_rules.md)
  shows how to check and simplify a rule set step by step, and
  [`vignette("how_it_works")`](https://data-cleaning.github.io/validatetools/articles/how_it_works.md)
  describes the method and its limits. All help pages are rewritten.

- Many rules that were ignored are now used. **A rule set that was
  reported as feasible can therefore now be infeasible.** The
  translation of rules is taken from `errorlocate` 1.5.0. New are:

  - rules with “and”, also in the consequent: `if (x > 0) y > 0 & z > 0`
    (issue
    [\#14](https://github.com/data-cleaning/validatetools/issues/14),
    thanks to balima78)

  - rules with “or” in the condition: `if (x > 0 | y > 0) z > 0`

  - [`in_range()`](https://rdrr.io/pkg/validate/man/in_range.html),
    ratios such as `cost / turnover >= 0.6`, brackets and `!=` for
    numbers

  - variable groups (`var_group`) and assignments (`:=`), these gave an
    error.

- Rules with a logical variable were sometimes translated incorrectly:
  `A != FALSE`, `A %in% c(TRUE, FALSE)` and rules in which the variable
  is used more than once, e.g. `L == TRUE | L == FALSE`.

- [`detect_contradicting_if_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_contradicting_if_rules.md)
  only checks the condition of an `if`. It also reported other parts of
  a rule, e.g. `y <= 0` for the rules `if (x > 0) y > 0` and `y > 1`.

- A rule such as `A %in% B`, in which `B` is a variable in the data, is
  ignored with a warning. It stopped all checks with the error “object
  ‘B’ not found”.

- A clear error when none of the rules can be checked.

- More accurate results, solutions are checked without the “big M” of
  1e7:

  - small differences: `x > 0` and `x < 0.001` was reported as
    infeasible, and `x > 0` and `x < 0.002` as a fixed value. The
    smallest difference that is used is now about 0.00001, or 1e-9 times
    the largest number a variable is compared with.

  - very large and small numbers, e.g. `if (A == "a") x > 0` and
    `x == -3e7`.

  - [`detect_boundary_num()`](https://data-cleaning.github.io/validatetools/reference/detect_boundary_num.md)
    returned 1e7 for variables without a bound in an if-rule, and 1.001
    for `x > 1`. This is now `Inf` and 1.

- [`is_contradicted_by()`](https://data-cleaning.github.io/validatetools/reference/is_contradicted_by.md),
  [`is_implied_by()`](https://data-cleaning.github.io/validatetools/reference/is_implied_by.md)
  and
  [`detect_contradicting_if_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_contradicting_if_rules.md)
  report all rules that are part of a conflict, and no longer report
  rules of another conflict. The rules are in the order of the rule set.

- [`detect_infeasible_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_infeasible_rules.md)
  could remove too many rules when categorical rules contradict each
  other. If several solutions are equally good, the first rules are
  removed.

- [`detect_boundary_cat()`](https://data-cleaning.github.io/validatetools/reference/detect_boundary_cat.md)
  and
  [`detect_fixed_variables()`](https://data-cleaning.github.io/validatetools/reference/detect_fixed_variables.md)
  also use logical variables, and work for categories with a `:`, such
  as `"nace:01"`.

- All checks are faster, most for large rule sets:
  [`detect_redundancy()`](https://data-cleaning.github.io/validatetools/reference/detect_redundancy.md)
  for 103 rules takes 1 second instead of 11.

- Simplified rules keep their name, label and other metadata, and rules
  that are not changed keep everything, also the form in which they were
  written:
  [`remove_redundancy()`](https://data-cleaning.github.io/validatetools/reference/remove_redundancy.md)
  no longer changes `if (x > 0) y > 0` into `x <= 0 | y > 0`. Changed
  rules have origin “validatetools”, and the original rule is added to
  the description. Rules that are created for fixed values also have
  this origin (issue
  [\#5](https://github.com/data-cleaning/validatetools/issues/5)).

- If the solver can not find out whether rules contradict each other,
  you now get an error. This was reported as “infeasible”. The solver
  stops after 60 seconds for each problem it has to solve, this can be
  changed with `options(validatetools.timeout = 600)`.

- [`detect_boundary_cat()`](https://data-cleaning.github.io/validatetools/reference/detect_boundary_cat.md)
  gives an error for an infeasible rule set, just like
  [`detect_boundary_num()`](https://data-cleaning.github.io/validatetools/reference/detect_boundary_num.md).

- [`detect_infeasible_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_infeasible_rules.md)
  and
  [`make_feasible()`](https://data-cleaning.github.io/validatetools/reference/make_feasible.md)
  check the names and values of `weight`. A misspelled rule name was
  ignored or gave an unclear error.

- [`substitute_values()`](https://data-cleaning.github.io/validatetools/reference/substitute_values.md)
  and
  [`simplify_rules()`](https://data-cleaning.github.io/validatetools/reference/simplify_rules.md)
  give an error for missing values, and use both `.values` and `...`
  when both are given.

## validatetools 0.6.2

- [`simplify_conditional()`](https://data-cleaning.github.io/validatetools/reference/simplify_conditional.md)
  and
  [`simplify_rules()`](https://data-cleaning.github.io/validatetools/reference/simplify_rules.md)
  could return a rule set that accepts other data than the original
  rules. It is advised to simplify your rule sets again with this
  version. This happened for:

  - rules in which a clause is repeated, e.g. `x > 0 | x > 0 | y > 1`
    was simplified into `y > 1`. When all clauses are equal,
    e.g. `if (x <= 0) x > 0`, it gave an error.

  - rules with an equality within an “or”,
    e.g. `if (x > 0) y == 2 | z > 1 | w > 3`, when one of the clauses is
    removed.

- [`substitute_values()`](https://data-cleaning.github.io/validatetools/reference/substitute_values.md)
  had the same problem with an equality within an “or”.

- Some rule sets were solved incorrectly, or the calculation did not
  stop, e.g. in
  [`simplify_conditional()`](https://data-cleaning.github.io/validatetools/reference/simplify_conditional.md).
  This was caused by the presolve option of `lpSolveAPI`, which is no
  longer used, and by its accuracy settings, which are improved. In rare
  cases
  [`detect_redundancy()`](https://data-cleaning.github.io/validatetools/reference/detect_redundancy.md)
  now finds other redundant rules than before. When several solutions
  are equally good,
  [`detect_infeasible_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_infeasible_rules.md)
  and
  [`make_feasible()`](https://data-cleaning.github.io/validatetools/reference/make_feasible.md)
  can choose another rule, and the order of the reported rules can
  differ. Use `weight` to choose which rules you want to keep.

- [`remove_redundancy()`](https://data-cleaning.github.io/validatetools/reference/remove_redundancy.md)
  gave an error when all rules are always true, e.g. `x > 0 | x <= 1`.
  It now returns an empty rule set.

## validatetools 0.6.1

CRAN release: 2025-07-11

- added a fix when categorical variables where used, without a rule that
  specified the domain. (issue
  [\#15](https://github.com/data-cleaning/validatetools/issues/15))
  Thanks to Romina Filippini and Simona Toti for reporting.

- added a new function `detect_contradicting_if_rules`. (issue
  [\#16](https://github.com/data-cleaning/validatetools/issues/16)) It
  detects all rules that are not satisfiable together with the if
  condition. Thanks to Romina Filippini and Simona Toti for the
  suggestion.

- added a `verbose` argument to most functions, which allows to print
  more information about the detection or simplification process.

- fix for `is_contradicted_by` and `detect_infeasible_rules` when the
  rules contained if statements.

- added extra simplification for conditional statements (issue
  [\#10](https://github.com/data-cleaning/validatetools/issues/10))

## validatetools 0.5.2

CRAN release: 2023-09-30

- Added fix for change `is.atomic(NULL)==FALSE` in R 4.3.2

## validatetools 0.5

- improved dnf parsing: more complex if statements are parsed as dnf,
- complex if statements were failing with simplify_conditional: issue
  [\#13](https://github.com/data-cleaning/validatetools/issues/13)

## validatetools 0.4.7

CRAN release: 2019-12-19

- Fix for issue 12, Thanks to Sander Scholtus: substitute_values was
  failing on conditional statements.

## validatetools 0.4.6

CRAN release: 2019-03-08

- Fix for issue 11, Thanks to Ton de Waal: simplify_conditional was not
  working correctly on pure categorical rules
- output of detect_boundary_cat has changed (improved)

## validatetools 0.4.4

- Negative coeficients in linear rules were ignored, now fixed

## validatetools 0.4.3

CRAN release: 2018-03-27

- Fixed issue
  [\#9](https://github.com/data-cleaning/validatetools/issues/9), bug
  with pure categorical rules.

## validatetools 0.4.2

- Internal updates for compatability with ‘validate’ version 0.2.3.

## validatetools 0.4.1

CRAN release: 2017-11-03

- initial release
