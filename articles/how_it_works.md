# How does it work?

You do not need this article to use `validatetools`. It is for users who
want to know how the results are found, how reliable they are, and what
the warnings and errors mean.

``` r

library(validatetools)
#> Loading required package: validate
```

## One question answers all others

All functions use the same question: *is there a record that satisfies
these rules?* If not, the rules are *infeasible*. The other questions
can be written in this form:

| Question | Is answered with |
|----|----|
| Do the rules contradict each other? | Are the rules infeasible? |
| Does rule $`R`$ follow from the other rules? | Are the other rules together with “not $`R`$” infeasible? |
| Is the condition $`A`$ of an if-rule impossible? | Are the rules together with $`A`$ infeasible? |
| Can a part of an if-rule be removed? | Can that part never be true, or is it always true? |
| What is the highest value of $`x`$? | Which record that satisfies the rules has the largest $`x`$? |

For example, `age > 12` follows from `age > 18`, because there is no age
for which `age > 18` is true and `age > 12` is not:

``` r

is_infeasible(validator(
  rule          = age > 18,
  not_redundant = !(age > 12)
))
#> [1] TRUE
```

And that is the same as:

``` r

detect_redundancy(validator(r1 = age > 12, r2 = age > 18))
#>    r1    r2 
#>  TRUE FALSE
```

## From rules to a mathematical problem

The question is answered by a *solver*: a program that searches for a
solution of a set of linear constraints. The package uses
[`lpSolveAPI`](https://CRAN.R-project.org/package=lpSolveAPI). A solver
does not know “if” or “or”, so the rules are translated in two steps.

### Step 1: only “or” and “and”

Each rule is rewritten as a list of clauses that must all be true. A
clause only has parts that are combined with “or”:

| Rule           | Clauses                                 |
|----------------|-----------------------------------------|
| if (A) B       | $`\neg A \lor B`$                       |
| if (A) B and C | $`\neg A \lor B`$ and $`\neg A \lor C`$ |
| if (A or B) C  | $`\neg A \lor C`$ and $`\neg B \lor C`$ |

This is the reason that a simplified if-rule can look different from the
original.

### Step 2: only linear constraints

A category becomes a variable that is 0 or 1. For `job`, the variable
$`z_{employed}`$ is 1 if the job is “employed”. A person has at most one
job, so

``` math
z_{employed} + z_{self\text{-}employed} + z_{none} \le 1
```

A linear rule such as `income >= 0` is already a constraint. In an “or”,
it must be possible to switch it off. Take
`if (job == "employed") age >= 16`. It gets an extra variable $`s`$,
that is 1 if the linear part is switched off:

``` math
\begin{aligned}
z_{employed} + s &\le 1 \\
age &\ge 16 - M s
\end{aligned}
```

Here $`M`$ is a very large number. If somebody is employed, $`s`$ must
be 0, and then the second constraint is $`age \ge 16`$. If not, $`s`$
can be 1, and the second constraint has no effect. This is called the
*big M* method, and the whole is a *mixed integer problem*.

`errorlocate` uses the same translation, to find out which values in a
record are wrong.

## Finding the rules of a contradiction

If rules are infeasible, there is at least one *minimal conflict*: a
group of rules that contradict each other, but do not when you leave out
one of them.

- [`is_contradicted_by()`](https://data-cleaning.github.io/validatetools/reference/is_contradicted_by.md)
  searches for the minimal conflicts that contain a certain rule.
- [`detect_infeasible_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_infeasible_rules.md)
  searches for the cheapest set of rules that has at least one rule from
  every minimal conflict. Removing these rules solves all
  contradictions. You decide with `weight` how expensive it is to remove
  a rule.

``` r

rules <- validator(
  r1 = x > 1,
  r2 = y > 1,
  r3 = x + y < 1,
  r4 = z > 0
)
is_contradicted_by(rules, "r3")
#> [1] "r1" "r2"
detect_infeasible_rules(rules)
#> [1] "r1"
detect_infeasible_rules(rules, weight = c(r1 = 2, r2 = 2, r3 = 5))
#> [1] "r1"
```

The three rules contradict each other, so removing one of them is
enough. Rule `r4` has nothing to do with it. In the last call it is
cheaper to remove `r1` or `r2` than `r3`. Both cost the same, then the
first one is chosen.

## How accurate is it?

A solver calculates with a limited number of digits. This has
consequences for small differences and large numbers.

**Strict inequalities.** For a solver `<` does not exist, only `<=`. So
`x < 5` is solved as `x <= 5 - e`, with a very small number `e`. That is
why differences smaller than 0.00001 are not seen. If a variable is
compared with numbers above 10,000, this limit is larger: a billionth
(1e-9) of the largest number.

``` r

is_infeasible(validator(x > 0, x < 0.001))
#> [1] FALSE
is_infeasible(validator(x > 10000, x < 10000.000001))
#> [1] TRUE
```

The second answer is not correct: there are numbers between these two
values. In practice such rules are rare.

**The big M.** With a large $`M`$, a tiny rounding error in $`s`$ has a
large effect. So the package does not trust the answer of the solver
directly. For each solution it checks the constraints that are switched
on again, this time without $`M`$. If that fails, this combination is
excluded and the solver searches for another one. A problem without a
solution is tried with two values of $`M`$, before the rules are called
infeasible.

**Boundaries.**
[`detect_boundary_num()`](https://data-cleaning.github.io/validatetools/reference/detect_boundary_num.md)
gives the limit of the allowed values. This can be a value that is just
not allowed: the lower bound of `x > 1` is 1.

``` r

detect_boundary_num(validator(x > 1, if (x > 5) y <= 2 * x))
#>   variable lowerbound upperbound
#> x        x          1        Inf
#> y        y       -Inf        Inf
```

The results have been compared with a method that does not use a solver:
evaluate the rules in R for many values. This was done for thousands of
random rule sets, and is part of the tests of the package.

## Warnings and errors

| Message | What does it mean, and what can you do? |
|----|----|
| `Ignoring rules: ...` | These rules can not be translated, for example because of `mean(x)` or `x * y`. The result is only about the other rules. |
| `There are no rules that can be checked` | None of the rules can be translated. |
| `This rule set is infeasible` | The rules contradict each other, so the question has no meaning. Solve the contradiction first, see [`?detect_infeasible_rules`](https://data-cleaning.github.io/validatetools/reference/detect_infeasible_rules.md). |
| `The time limit of 60 seconds was reached` | The solver needs more time. Check a part of the rules, for example the rules about the same variables, or increase the limit with `options(validatetools.timeout = 600)`. |
| `The solver could not find out if the rules can be satisfied` | The numbers in the rules are too different in size. Use other units, for example thousands of euros. |

## Read more

- M. van der Loo and E. de Jonge (2018). *Statistical Data Cleaning with
  Applications in R*. Wiley. Chapter 8 is about simplifying rule sets.
- J. Daalmans (2015). *Simplifying constraints in data editing*.
  Technical Report 2015\|18, Statistics Netherlands.
