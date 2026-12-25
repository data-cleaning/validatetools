#' Detect redundant rules
#' 
#' Detect redundancies in a rule set, but do not remove the rules.
#' A rule in a ruleset can be redundant if it is implied by another rule
#' or by a combination of rules. See the examples for more information.
#' @note For removal of duplicate rules, simplify
#' @example ./examples/redundancy.R
#' @param x [validate::validator()] object with the validation rules.
#' @param ... not used.
#' @param verbose if `TRUE` print the redundant rule(s) to the console
#' 
#' @family redundancy
#' 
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

#' Remove redundant rules
#' 
#' Simplify a rule set by removing redundant rules, i.e. rules that are implied by other rules.
#' @export
#' @example ./examples/redundancy.R
#' @param x [validate::validator()] object with validation rules.
#' @param ... not used
#' @param verbose if `TRUE` print the remove rules to the console.
#' 
#' @family redundancy
#' 
#' @return simplified [validate::validator()] object, in which redundant rules are removed.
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
