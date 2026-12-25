#' Which rules are superfluous?
#'
#' A rule is *redundant* when it is always true if the other rules are satisfied. For example,
#' `age > 12` is redundant if there is also a rule `age > 18`. Without a redundant rule the rule
#' set accepts exactly the same data.
#'
#' Each rule is compared with all other rules. So if two rules say the same, both are reported, but
#' only one of them can be removed. Use [remove_redundancy()] to remove rules, and
#' [is_implied_by()] to see why a rule is redundant.
#'
#' @inheritSection validatetools Supported rules
#' @example ./examples/redundancy.R
#' @param x [validate::validator()] object with the rules. The rules should not contradict each
#'   other, see [is_infeasible()].
#' @param ... not used.
#' @param verbose if `TRUE`, print the result with the text of the rules. The default is `TRUE` in
#'   an interactive session.
#' @family redundancy
#' @return named `logical` with for each rule whether it is redundant.
#' @export
detect_redundancy <- function(x, ..., verbose=interactive()){
  x <- check_validator(x)
  clauses <- to_feasible_clauses(x)
  translated <- translate_clauses(clauses)
  ret <- vapply(seq_along(clauses), function(i) is_redundant(clauses[[i]], translated[-i]), TRUE)
  names(ret) <- names(clauses)

  if (isTRUE(verbose) && any(ret)){
    message("Redundant rule(s):\n", rules_to_text(x, names(ret)[ret]))
  }
  ret
}

#' Remove superfluous rules
#'
#' Removes the rules that follow from the other rules, see [detect_redundancy()]. The result
#' accepts exactly the same data as the original rule set.
#'
#' The rules are checked one by one, starting with the last rule. So if two rules say the same, the
#' first one is kept.
#'
#' A redundant rule can still be useful: `age > 12` may give a clearer message to users of the data
#' than the more complicated rules from which it follows. Look at the rules that are removed before
#' you replace the original rule set.
#'
#' @inheritSection substitute_values Metadata
#' @export
#' @example ./examples/redundancy.R
#' @param x [validate::validator()] object with the rules. The rules should not contradict each
#'   other, see [is_infeasible()].
#' @param ... not used
#' @param verbose if `TRUE`, print the rules that are removed. The default is `TRUE` in an
#'   interactive session.
#' @family redundancy
#' @return [validate::validator()] object without the redundant rules.
remove_redundancy <- function(x, ..., verbose = interactive()){
  x <- check_validator(x)
  clauses <- to_feasible_clauses(x)

  is_removed <- logical(length(x))
  translated <- translate_clauses(clauses)
  for (i in rev(seq_along(clauses))){  # remove later rules before older rules
    is_other <- !is_removed & seq_along(clauses) != i
    is_removed[i] <- is_redundant(clauses[[i]], translated[is_other])
  }
  if (any(is_removed) && isTRUE(verbose)){
    message("Removed redundant rule(s):\n", rules_to_text(x, rev(names(x)[is_removed])))
  }
  select_rules(x, !is_removed)
}

# Is a rule implied by the other rules? This is the case when each of its clauses is.
is_redundant <- function(rule, others){
  for (clause in rule){
    if (!is_implied_clause(clause, others)){
      return(FALSE)
    }
  }
  length(rule) > 0
}
