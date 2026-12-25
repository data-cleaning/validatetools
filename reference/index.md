# Package index

## Find problems

Do rules contradict each other?

- [`validatetools-package`](https://data-cleaning.github.io/validatetools/reference/validatetools.md)
  [`validatetools`](https://data-cleaning.github.io/validatetools/reference/validatetools.md)
  : Find and solve problems in validation rules
- [`is_infeasible()`](https://data-cleaning.github.io/validatetools/reference/is_infeasible.md)
  : Do the rules contradict each other?
- [`detect_infeasible_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_infeasible_rules.md)
  : Which rules should be removed to solve a contradiction?
- [`is_contradicted_by()`](https://data-cleaning.github.io/validatetools/reference/is_contradicted_by.md)
  : Which rules contradict a rule?
- [`make_feasible()`](https://data-cleaning.github.io/validatetools/reference/make_feasible.md)
  : Remove rules that cause a contradiction
- [`detect_contradicting_if_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_contradicting_if_rules.md)
  : Which if-rules have a condition that can never be true?

## Inspect

Which values are allowed by the rules?

- [`detect_boundary_num()`](https://data-cleaning.github.io/validatetools/reference/detect_boundary_num.md)
  : Which range of values is allowed for numerical variables?
- [`detect_boundary_cat()`](https://data-cleaning.github.io/validatetools/reference/detect_boundary_cat.md)
  : Which values are allowed for categorical variables?
- [`detect_fixed_variables()`](https://data-cleaning.github.io/validatetools/reference/detect_fixed_variables.md)
  : Which variables can have only one value?

## Simplify

Remove (parts of) rules that are not needed

- [`simplify_rules()`](https://data-cleaning.github.io/validatetools/reference/simplify_rules.md)
  : Simplify a rule set
- [`substitute_values()`](https://data-cleaning.github.io/validatetools/reference/substitute_values.md)
  : Fill in the value of a variable
- [`simplify_fixed_variables()`](https://data-cleaning.github.io/validatetools/reference/simplify_fixed_variables.md)
  : Replace variables that can have only one value
- [`simplify_conditional()`](https://data-cleaning.github.io/validatetools/reference/simplify_conditional.md)
  : Simplify if-rules
- [`remove_redundancy()`](https://data-cleaning.github.io/validatetools/reference/remove_redundancy.md)
  : Remove superfluous rules
- [`detect_redundancy()`](https://data-cleaning.github.io/validatetools/reference/detect_redundancy.md)
  : Which rules are superfluous?
- [`is_implied_by()`](https://data-cleaning.github.io/validatetools/reference/is_implied_by.md)
  : Why is a rule superfluous?

## Rule types

- [`is_linear()`](https://data-cleaning.github.io/validatetools/reference/is_linear.md)
  : Which rules are linear?
- [`is_categorical()`](https://data-cleaning.github.io/validatetools/reference/is_categorical.md)
  : Which rules are categorical?
- [`is_conditional()`](https://data-cleaning.github.io/validatetools/reference/is_conditional.md)
  : Which rules are conditional?
