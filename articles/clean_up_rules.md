# Clean up a rule set

Validation rules describe what correct data looks like: an age is not
negative, somebody without a job has no income from work. A rule set
often starts small, and grows when new mistakes are found in the data.
After a while it is difficult to see whether all rules still fit
together.

This article shows how to check and simplify a rule set in five steps:

1.  Do the rules contradict each other?
2.  Do the if-rules make something impossible?
3.  Are the values that are allowed as you expect?
4.  Which rules are not needed?
5.  Is the new rule set really the same?

You need rules that are written with the package
[`validate`](https://CRAN.R-project.org/package=validate). You do not
need data.

## The rules

We use rules for a small survey about age, job, income and working
hours. Each rule has a name, so it is easy to recognize in the output.

``` r

library(validatetools)
#> Loading required package: validate

rules <- validator(
  age_min    = age >= 0,
  age_max    = age <= 120,
  job_values = job %in% c("employed", "self-employed", "none"),
  income_pos = income >= 0,
  work_age   = if (job == "employed") age >= 16,
  has_wage   = if (job == "employed") income > 0,
  adult_wage = if (income > 0) age >= 15,
  no_job     = if (job == "none") income == 0,
  no_job2    = if (income > 0) job != "none",
  hours_min  = hours >= 0,
  hours_max  = hours <= 80,
  hours_max2 = hours <= 100,
  no_hours   = if (job == "none") hours == 0,
  self_a     = if (job == "self-employed") hours >= 10,
  self_b     = if (job == "self-employed") hours < 5
)
```

Some of these rules are wrong or not needed. Can you see which ones?

## Step 1: do the rules contradict each other?

If rules contradict each other, no record can be correct. Such a rule
set is called *infeasible*.

``` r

is_infeasible(rules)
#> [1] FALSE
```

The answer is `FALSE`: at least one record satisfies all rules. This is
always the first check, because the other functions need rules that do
not contradict each other.

### What if they do?

Suppose that a colleague adds a rule for teenagers, and makes a mistake:

``` r

new_rules <- rules + validator(teen = age < 0)
is_infeasible(new_rules)
#> [1] TRUE
```

[`detect_infeasible_rules()`](https://data-cleaning.github.io/validatetools/reference/detect_infeasible_rules.md)
finds the smallest number of rules that you have to remove to solve
this:

``` r

detect_infeasible_rules(new_rules, verbose = TRUE)
#> Found: 
#>   age_min: age >= 0
#> [1] "age_min"
```

With `verbose = TRUE` the rules are printed too. In an interactive
session that is the default.

The function mentions `age_min`, but that does not mean that `age_min`
is the rule that is wrong. A contradiction always has more than one
rule, and the function only knows that removing this one is enough. So
ask for the other side of the contradiction:

``` r

is_contradicted_by(new_rules, "age_min", verbose = TRUE)
#> Rule(s): 
#>   age_min: age >= 0
#> contradicted by:
#>   teen: age < 0
#> [1] "teen"
```

Now it is clear: `teen` is wrong. The best solution is to correct the
rule. If you only want to remove it, tell
[`make_feasible()`](https://data-cleaning.github.io/validatetools/reference/make_feasible.md)
which rules you trust. Rules with weight `Inf` are never removed:

``` r

corrected <- make_feasible(new_rules, weight = c(age_min = Inf))
#> Dropping rule(s): "teen"
"teen" %in% names(corrected)
#> [1] FALSE
```

## Step 2: do the if-rules make something impossible?

If-rules can be wrong without a contradiction in the whole rule set. An
if-rule says nothing about records for which the condition is false. So
two rules with opposite results are both satisfied, as long as nobody
meets the condition.

``` r

conflicts <- detect_contradicting_if_rules(rules, verbose = TRUE)
#> 1 contradiction(s) with if clauses found:
#> When job == "self-employed":
#>   self_a: if (job == "self-employed") hours >= 10
#>   self_b: if (job == "self-employed") hours < 5
```

According to `self_a` a self-employed person works at least 10 hours,
and according to `self_b` less than 5. No number of hours is right, so
the rules together say that nobody can be self-employed. The data of all
self-employed people would be reported as wrong.

There are two ways to solve this:

- One of the rules is wrong. Correct or remove it.
- The condition should indeed not be possible. Then say so with one
  clear rule, such as `job != "self-employed"`.

Here `self_b` is a mistake, so we remove it:

``` r

rules <- rules[names(rules) != "self_b"]
detect_contradicting_if_rules(rules, verbose = TRUE)
#> No contradictory if clauses found.
#> NULL
```

## Step 3: are the allowed values as you expect?

All rules together determine which values are possible. Compare these
with your own knowledge. For numbers you get the lowest and highest
value:

``` r

detect_boundary_num(rules)
#>        variable lowerbound upperbound
#> age         age          0        120
#> income   income          0        Inf
#> hours     hours          0         80
```

- `age` and `hours` have the limits that we expect.
- `income` has no upper limit (`Inf`). That can be right, but maybe a
  rule is missing: do you want to accept an income of a billion?

A limit does not have to be in one of the rules: it can be the result of
a combination of rules. So a limit that you do not recognize is a reason
to look for a mistake.

For categories you get the values that are possible:

``` r

detect_boundary_cat(rules)
#> $job
#> [1] "employed"      "self-employed" "none"
```

All three categories are there. Before we removed `self_b`,
`"self-employed"` was missing. So this is another way to find the
problem of step 2.

Finally, check whether there are variables that can have only one value:

``` r

detect_fixed_variables(rules)
#> NULL
```

There are none. If a variable is in this list, ask yourself whether that
is intended.

## Step 4: which rules are not needed?

A rule is *redundant* if it follows from the other rules. You can remove
it without changing which data is accepted.

``` r

detect_redundancy(rules, verbose = TRUE)
#> Redundant rule(s):
#>   no_job: if (job == "none") income == 0
#>   no_job2: if (income > 0) job != "none"
#>   hours_max2: hours <= 100
#>    age_min    age_max job_values income_pos   work_age   has_wage adult_wage 
#>      FALSE      FALSE      FALSE      FALSE      FALSE      FALSE      FALSE 
#>     no_job    no_job2  hours_min  hours_max hours_max2   no_hours     self_a 
#>       TRUE       TRUE      FALSE      FALSE       TRUE      FALSE      FALSE
```

For each of these rules you can ask why it is not needed:

``` r

is_implied_by(rules, "hours_max2", verbose = TRUE)
#> Rule(s)
#>   hours_max2: hours <= 100
#> implied by:
#>   hours_max: hours <= 80
#> [1] "hours_max"
is_implied_by(rules, "no_job2", verbose = TRUE)
#> Rule(s)
#>   no_job2: if (income > 0) job != "none"
#> implied by:
#>   no_job: if (job == "none") income == 0
#> [1] "no_job"
```

- `hours_max2` follows from `hours_max`: at most 80 hours is also at
  most 100 hours. Check which limit is right: maybe 80 is an old limit,
  and somebody forgot to remove it.
- `no_job2` says the same as `no_job`, in other words: an income can not
  be negative, so it is 0 or more than 0.

Both `no_job` and `no_job2` are reported, because each follows from the
other one. You need one of them.
[`remove_redundancy()`](https://data-cleaning.github.io/validatetools/reference/remove_redundancy.md)
takes care of this. It keeps the first one:

``` r

smaller <- remove_redundancy(rules, verbose = TRUE)
#> Removed redundant rule(s):
#>   hours_max2: hours <= 100
#>   no_job2: if (income > 0) job != "none"
smaller
#> Object of class 'validator' with 12 elements:
#>  age_min   : age >= 0
#>  age_max   : age <= 120
#>  job_values: job %in% c("employed", "self-employed", "none")
#>  income_pos: income >= 0
#>  work_age  : job != "employed" | (age >= 16)
#>  has_wage  : job != "employed" | (income > 0)
#>  adult_wage: income <= 0 | (age >= 15)
#>  no_job    : job != "none" | (income == 0)
#>  hours_min : hours >= 0
#>  hours_max : hours <= 80
#>  no_hours  : job != "none" | (hours == 0)
#>  self_a    : job != "self-employed" | (hours >= 10)
#> Rules are evaluated using locally defined options
```

`validate` prints an if-rule as an “or”: `job != "none" | (income == 0)`
means the same as `if (job == "none") income == 0`. The last line is a
message of `validate` about the options of the rule set, and can be
ignored.

You do not have to remove every redundant rule. A simple rule such as
`age >= 0` gives a clear message when a record is wrong, also when it
follows from a more complicated rule.

### Rules for one group

[`simplify_rules()`](https://data-cleaning.github.io/validatetools/reference/simplify_rules.md)
combines all simplifications, and can fill in values. That is useful to
explain the rules. For example, what do we require of somebody without a
job?

``` r

no_job <- simplify_rules(rules, job = "none")
no_job
#> Object of class 'validator' with 5 elements:
#>  age_min      : age >= 0
#>  age_max      : age <= 120
#>  .const_income: income == 0
#>  .const_hours : hours == 0
#>  .const_job   : job == "none"
#> Rules are evaluated using locally defined options
```

Of the 14 rules, 5 are left. For somebody without a job the income and
hours must be 0. The rules that start with `.const_` contain the values
that are filled in, or that follow from the other rules.

And for an employee:

``` r

simplify_rules(rules, job = "employed")
#> Object of class 'validator' with 6 elements:
#>  age_max   : age <= 120
#>  work_age  : age >= 16
#>  has_wage  : income > 0
#>  hours_min : hours >= 0
#>  hours_max : hours <= 80
#>  .const_job: job == "employed"
#> Rules are evaluated using locally defined options
```

The if-rules are gone, because we know that the condition is true. The
rule `age >= 0` is not needed anymore, because an employee is at least
16.

### Which rules are changed?

Rules that are not changed keep their name, label, description and
origin. A changed rule has origin “validatetools”, and the original rule
is in its description:

``` r

employed <- simplify_rules(rules, job = "employed")
origin(employed)
#>         age_max        work_age        has_wage       hours_min       hours_max 
#>  "command-line" "validatetools" "validatetools"  "command-line"  "command-line" 
#>      .const_job 
#> "validatetools"
cat(description(employed)[["work_age"]])
#> Simplified by validatetools, original rule: if (job == "employed") age >= 16
```

## Step 5: is the new rule set really the same?

The simplified rules should accept the same data as the rules you
started with. You can check this with your own data, or with random
data:

``` r

set.seed(1)
n <- 1000
persons <- data.frame(
  age    = sample(-5:125, n, replace = TRUE),
  job    = sample(c("employed", "self-employed", "none"), n, replace = TRUE),
  income = sample(c(-100, 0, 1000), n, replace = TRUE),
  hours  = sample(c(0, 5, 20, 40, 90), n, replace = TRUE)
)

# is a record correct according to all rules?
is_correct <- function(rules) {
  rowSums(!values(confront(persons, rules))) == 0
}

table(original = is_correct(rules), smaller = is_correct(smaller))
#>         smaller
#> original FALSE TRUE
#>    FALSE   820    0
#>    TRUE      0  180
```

The two rule sets agree about every record.

## What to keep in mind

- **Not all rules can be checked.** Rules with, for example,
  `mean(income)` or `is.na(age)` are ignored, with a warning that
  mentions their names. Problems with these rules are not found. See
  “Supported rules” in
  [`?validatetools`](https://data-cleaning.github.io/validatetools/reference/validatetools.md).
- **The functions do not know what you mean.** They find rules that do
  not fit together, but you have to decide which rule is right.
- **Missing values are not taken into account.** The functions assume
  that each variable has a value.

Do you want to know how the functions find these problems? See
[`vignette("how_it_works")`](https://data-cleaning.github.io/validatetools/articles/how_it_works.md).
