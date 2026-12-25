# validatetools 0.6.2

* `simplify_conditional()` and `simplify_rules()` could return a rule set that accepts other data than the
original rules. It is advised to simplify your rule sets again with this version. This happened for:

    - rules in which a clause is repeated, e.g. `x > 0 | x > 0 | y > 1` was simplified into `y > 1`. When all
    clauses are equal, e.g. `if (x <= 0) x > 0`, it gave an error.
    
    - rules with an equality within an "or", e.g. `if (x > 0) y == 2 | z > 1 | w > 3`, when one of the clauses
    is removed.

* `substitute_values()` had the same problem with an equality within an "or".

* Some rule sets were solved incorrectly, or the calculation did not stop, e.g. in `simplify_conditional()`.
This was caused by the presolve option of `lpSolveAPI`, which is no longer used, and by its accuracy settings,
which are improved. In rare cases
`detect_redundancy()` now finds other redundant rules than before. When several solutions are equally good,
`detect_infeasible_rules()` and `make_feasible()` can choose another rule, and the order of the reported rules
can differ. Use `weight` to choose which rules you want to keep.

* `remove_redundancy()` gave an error when all rules are always true, e.g. `x > 0 | x <= 1`. It now returns an
empty rule set.

# validatetools 0.6.1

* added a fix when categorical variables where used, without a rule that specified the domain. (issue #15) Thanks to
Romina Filippini and Simona Toti for reporting. 

* added a new function `detect_contradicting_if_rules`. (issue #16)
  It detects all rules that are not satisfiable together with the if condition.
  Thanks to Romina Filippini and Simona Toti for the suggestion.
  
* added a `verbose` argument to most functions, which allows to print more information
  about the detection or simplification process.
  
* fix for `is_contradicted_by` and `detect_infeasible_rules` when the rules contained 
if statements.

* added extra simplification for conditional statements (issue #10)
  
# validatetools 0.5.2

* Added fix for change `is.atomic(NULL)==FALSE` in R 4.3.2

# validatetools 0.5

* improved dnf parsing: more complex if statements are parsed as dnf, 
* complex if statements were failing with simplify_conditional: issue #13

# validatetools 0.4.7

* Fix for issue 12, Thanks to Sander Scholtus: substitute_values was failing on conditional statements.

# validatetools 0.4.6

* Fix for issue 11, Thanks to Ton de Waal: simplify_conditional was not working
correctly on pure categorical rules
* output of detect_boundary_cat has changed (improved)

# validatetools 0.4.4

* Negative coeficients in linear rules were ignored, now fixed

# validatetools 0.4.3

* Fixed issue #9, bug with pure categorical rules.

# validatetools 0.4.2

* Internal updates for compatability with 'validate' version 0.2.3.

# validatetools 0.4.1

* initial release
