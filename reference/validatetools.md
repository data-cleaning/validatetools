# Find and solve problems in validation rules

Rule sets grow. After a few years nobody knows exactly what is in there:
rules contradict each other, say the same thing twice, or together do
not allow something that is perfectly normal. `validatetools` finds
these problems in rules that are written with
[`validate::validator()`](https://rdrr.io/pkg/validate/man/validator.html),
and helps to simplify the rules. It only needs the rules, no data.

## Getting started

1.  Do the rules contradict each other?
    [`is_infeasible()`](https://data-cleaning.github.io/validatetools/reference/is_infeasible.md)
    tells you. If so, find the cause with
    [`detect_infeasible_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_infeasible_rules.md)
    and
    [`is_contradicted_by()`](https://data-cleaning.github.io/validatetools/reference/is_contradicted_by.md).

2.  Do the if-rules make something impossible? Use
    [`detect_contradicting_if_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_contradicting_if_rules.md).

3.  Are the values that are allowed as you expect? Look at
    [`detect_boundary_num()`](https://data-cleaning.github.io/validatetools/reference/detect_boundary_num.md)
    and
    [`detect_boundary_cat()`](https://data-cleaning.github.io/validatetools/reference/detect_boundary_cat.md).

4.  Make the rules simpler with
    [`simplify_rules()`](https://data-cleaning.github.io/validatetools/reference/simplify_rules.md),
    or find rules that are not needed with
    [`detect_redundancy()`](https://data-cleaning.github.io/validatetools/reference/detect_redundancy.md).

See
[`vignette("clean_up_rules")`](https://data-cleaning.github.io/validatetools/articles/clean_up_rules.md)
for an example with all steps, and
[`vignette("how_it_works")`](https://data-cleaning.github.io/validatetools/articles/how_it_works.md)
for the method.

## Terms

- **infeasible**: no record can satisfy all rules, because they
  contradict each other.

- **redundant**: a rule that is not needed, because it follows from the
  other rules.

- **implied by**: `age > 12` is implied by `age > 18`, because it
  follows from it.

- **fixed variable**: a variable that can have only one value.

- **boundary**: the lowest and highest value that a variable can have.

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

## Options

A check that takes more than 60 seconds stops with an error. Change the
number of seconds with `options(validatetools.timeout = 600)`.

## References

Statistical Data Cleaning with Applications in R (2018), Mark van der
Loo and Edwin de Jonge, ISBN: 978-1-118-89715-7

## See also

Useful links:

- <https://github.com/data-cleaning/validatetools>

- <https://data-cleaning.github.io/validatetools/>

- Report bugs at <https://github.com/data-cleaning/validatetools/issues>

## Author

**Maintainer**: Edwin de Jonge <edwindjonge@gmail.com>
([ORCID](https://orcid.org/0000-0002-6580-4718))

Authors:

- Edwin de Jonge <edwindjonge@gmail.com>
  ([ORCID](https://orcid.org/0000-0002-6580-4718))

- Mark van der Loo <mark.vanderloo@gmail.com>

Other contributors:

- Jacco Daalmans \[contributor\]
