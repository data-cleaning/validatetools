# Shared with errorlocate: this file is based on version 1.5.0.9000 (commit ae8ffec). Differences are
# marked with "DIFFERS from errorlocate", see also issues/errorlocate-sync.md

# Soft constraints -------------------------------------------------------------
#
# A soft constraint may be violated, but that sets the binary variable `.delta_<rule>` to 1, which adds the
# weight of the rule to the objective.
#
# DIFFERS from errorlocate: here the rules are soft (to find contradictions), there the values of a record.
# So `expect_values()` is not needed.

# Largest absolute value that is supported, and the big M used to switch off a linear constraint.
# If M is too small, valid solutions are excluded: a value can not change more than M.
# If it is too large the solver sees a tiny (rounded) `.delta_` as zero, so M is a compromise.
MAX_VALUE <- 1e7

# convert statements of A == '1' into A + .delta_A == '1'
# convert statements of a:a - b:b <= 0 into a:a - b:b - delta <= 0
soft_cat_rule <- function(x, prefix=".delta_", name = x$rule,  ...){
  stopifnot(inherits(x, "mip_rule"))
  nm <- paste0(prefix, name, collapse = "")
  neg <- min(sum(x$a[x$a < 0]), -1L)
  delta <- ifelse(x$op == "==", 1L, neg)
  delta <- setNames(delta, nm)
  x$a <- c(x$a, delta)
  x$type <- c(x$type, setNames("binary", nm))
  x
}

# a*x <= b   ->   a*x - M*delta <= b, so with delta == 1 the constraint has no effect.
# Assumes that the rule has been normalized with `rewrite_mip_rule()`.
soft_lin_rule <- function(
  x, prefix=".delta_", name = x$rule, ...,
  M = MAX_VALUE
){
  stopifnot(inherits(x, "mip_rule"))
  nm <- paste0(prefix, name)
  x$a <- c(x$a, setNames(-M, nm))
  x$type <- c(x$type, setNames("binary", nm))
  x
}
