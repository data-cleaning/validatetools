# Shared code with errorlocate

The translation of rules into a mixed integer problem is shared with errorlocate. It was last synchronized with
version 1.5.0.9000 (commit `ae8ffec`, 2026-12-25). The differences are marked in the code with `DIFFERS from errorlocate`.

| File | Same as errorlocate, except |
|---|---|
| `R/dnf.R` | a faster `op_to_s()`; ratios are also rewritten within an `if`; `!=` for numbers; `as_if` for rules with `==`; `to_miprules()` is in `clauses.R` |
| `R/expr_manip.R` | ratios with a negative denominator; `in_range(strict = TRUE)`; `is_constant()`; no `vectorize_logic()` |
| `R/categorical.R` | logicals (`A != FALSE`, both values), repeated categories, `fix_cat_domain()` |
| `R/conditional.R` | documentation only |
| `R/linear.R` | no logarithms, `is_constant()` |
| `R/mip_rule.R` | extra: `get_mr_expression()` and `get_mr_weights()` |
| `R/soft-rule.R` | no `expect_values()` and `soft_cat_rule()` |
| `R/mip_problem.R` | negative costs, no SOS constraints and no observed values; the linear part without big M; a unit for each variable |
| `R/solver.R` | "unbounded" is a separate outcome; `solve_miprules()` with two passes, a check without big M, the time limit and error messages; internal |
| `R/solver_lpsolve.R` | solver settings; two alternatives (`LP_ALTERNATIVES`) are tried after a numerical failure |

Not shared: `R/clauses.R` and `R/utils.R`.

There is no HiGHS solver yet. It can be added with a file `R/solver_highs.R` that has the methods `solve_mip()` and
`alternative_solver()`, see the comments in `R/solver.R`.

## Why we differ

- **No data.** errorlocate combines rules with the values of a record. We compare rules with each other, so we
  have no weights for variables, noise, logarithms or scaling with observed values.
- **A ratio `a / b >= n`** is translated for both signs of `b`. errorlocate assumes that `b` is positive.
- **Domains of categories** are linear constraints. errorlocate uses SOS constraints, which crash lpSolve in
  combination with `presolve = "rows"`.
- **Order of binary variables.** `bb.rule = "pseudononint"` is up to 40 times faster for if-rules in large rule sets.
- **Conflicts.** `find_infeasible_rules()` and `contradicted_by()` use minimal conflicts, not one large problem in which
  each rule can be switched off. That took more than 60 seconds for some rule sets with 100 rules.
- **Solver settings.** No presolve, `epsint = 1e-11`, `epspivot = 1e-9` and the default `epsd`. In 59,710 random
  problems these had no errors. With `epsd = 1e-12`, as in errorlocate, there were 19 in 17,983.
- **Big M and strict inequalities.** We compare rules with each other, so small differences matter more. Each
  problem is solved with two combinations of big M and margin, and each solution is checked without big M. See
  `SOLVER_PASSES`.
- **Units.** Without a record we do not know the size of the values, so it comes from the constants in the rules, see
  `variable_unit()`.
- **Clauses** are kept for each rule, so unchanged rules keep the form in which the user wrote them.

## How to synchronize

1. `diff` the shared files with the new version of errorlocate, and take over the changes.
2. Keep the parts that are marked with `DIFFERS`, unless errorlocate has solved the problem.
3. Run all tests with `NOT_CRAN=true`: `test-reference.R` compares the results with brute force.
4. Update the version and commit in the header of the files and in this document.
