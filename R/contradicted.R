#' Find out which rules are conflicting 
#' 
#' Find out for a contradicting rule which rules are conflicting. This helps in determining and assessing conflicts in rule sets. Which
#' of the rules should stay and which should go? 
#'
#' The result has the rules that are part of a minimal conflict: a group of rules, including `rule_name`, that
#' contradict each other, but do not when one of them is left out. Contradictions between other rules
#' are not reported. When a rule set has several overlapping contradictions, a conflicting rule can be missed: solve
#' the contradictions that were found and check again.
#' @export
#' @example ./examples/feasible.R
#' @param x [validate::validator()] object with rules.
#' @param rule_name `character` with the names of the rules that are causing infeasibility.
#' @param verbose if `TRUE` prints the conflicting rules.
#' @family feasibility
#' @return `character` with the names of the conflicting rules, in the order of the rule set.
is_contradicted_by <- function(x, rule_name, verbose = interactive()){
  x <- check_validator(x)
  is_known <- rule_name %in% names(x)
  if (any(!is_known)){
    nms <- paste0('"',rule_name[!is_known], '"', collapse = ", ")
    warning("Rule(s) ", nms, " not found in rule set 'x'.", call. = FALSE)
  }

  res <- contradicted_by(to_clauses(x), rule_name)
  if (isTRUE(verbose) && length(res)){
    message(
      "Rule(s): \n", rules_to_text(x, rule_name[is_known]),
      "\ncontradicted by:\n", rules_to_text(x, res)
    )
  }
  res
}

# Find the rules that contradict the rules `rule_name`: all rules that are part of a minimal conflict with these
# rules, in the order of the rule set.
#
# Keep the rules `rule_name`, and remove other rules until there is no contradiction. Each removed rule is
# part of a conflict. Removed rules get a large weight, so a next round finds other conflicts.
contradicted_by <- function(clauses, rule_name){
  weight <- setNames(rep(Inf, length(rule_name)), rule_name)
  res <- character()
  repeat {
    removed <- find_infeasible_rules(clauses, weight)
    if (length(removed) == 0 || any(removed %in% names(weight))){
      break
    }
    kept <- setdiff(names(clauses), c(rule_name, removed))
    for (rule in setdiff(removed, res)){
      res <- c(res, find_conflict(clauses, rule_name, rule, kept))
    }
    weight[removed] <- length(clauses)
  }
  if (length(res) == 0 && length(weight) > length(rule_name)){
    # all rules of a conflict were removed, because they also have a conflict with other rules
    res <- find_conflict(clauses, rule_name, character(), setdiff(names(clauses), rule_name))
  }
  intersect(names(clauses), res)
}

# A minimal conflict of `rule_name` and `rule` with some of the rules `kept`. Returns the names of `rule` and
# these other rules, or nothing if `rule` is only part of a conflict that has nothing to do with
# `rule_name`. In rare cases it misses a conflict, when it overlaps with several other conflicts.
find_conflict <- function(clauses, rule_name, rule, kept){
  is_conflict <- function(nms) is_infeasible_(clauses[nms])
  while (is_conflict(c(rule_name, rule, kept))){
    others <- minimal_conflict(is_conflict, c(rule_name, rule), kept)
    if (!is_conflict(c(rule, others))){
      return(c(rule, others))
    }
    if (length(others) == 0){
      break # `rule_name` or `rule` contradicts itself
    }
    # a conflict without `rule_name`: break it, and look for another one
    kept <- setdiff(kept, others[1])
  }
  character()
}

# The smallest part of `candidates` that is needed for a conflict with `background`: none of them can be
# left out. `background` and all `candidates` together must be a conflict.
#
# This is the QuickXplain algorithm (Junker, 2004): by splitting the candidates in two halves it does not need
# to check each rule separately.
minimal_conflict <- function(is_conflict, background, candidates){
  if (length(candidates) == 0 || is_conflict(background)){
    return(candidates[0])
  }
  if (length(candidates) == 1){
    return(candidates)
  }
  is_first <- seq_along(candidates) <= length(candidates) / 2
  first <- candidates[is_first]
  second <- minimal_conflict(is_conflict, c(background, first), candidates[!is_first])
  c(minimal_conflict(is_conflict, c(background, second), first), second)
}
