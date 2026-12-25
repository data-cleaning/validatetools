#' Do the rules contradict each other?
#'
#' A rule set is *infeasible* when no record can satisfy all its rules, because some of them
#' contradict each other. For example `age >= 18` and `age < 12`. With such a rule set every record
#' is wrong, so the contradiction has to be solved first: most other functions of this package stop
#' with an error.
#'
#' If the result is `TRUE`, use [detect_infeasible_rules()] to find a rule that causes the problem
#' and [is_contradicted_by()] to see with which rules it conflicts.
#'
#' If the result is `FALSE` there is at least one record that satisfies all rules. That does not
#' mean that the rules are what you intended: also check [detect_contradicting_if_rules()].
#'
#' @inheritSection validatetools Supported rules
#' @example ./examples/feasible.R
#' @param x [validate::validator()] object with the rules.
#' @param ... not used
#' @param verbose if `TRUE`, print advice on what to do next. The default is `TRUE` in an
#'   interactive session.
#' @family feasibility
#' @return `TRUE` if the rules contradict each other, otherwise `FALSE`.
#' @export
is_infeasible <- function(x, ..., verbose = interactive()){
  x <- check_validator(x)
  infeasible <- is_infeasible_(to_clauses(x))

  if (isTRUE(verbose)){
    if (infeasible){
      message(
        "The rule set is infeasible:\n",
        "  use `detect_infeasible_rules()` and `is_contradicted_by()` to find out\n",
        "  which rules are causing infeasibility,\n",
        "  or `make_feasible()` to make the rule set feasible."
      )
    } else {
      message(
        "The rule set is feasible,\n",
        "  but may contain contradictions in conditional if-rules.\n",
        "  use `detect_contradicting_if_rules()` to find out whether there are \n",
        "  contradictions in the if-clauses."
      )
    }
  }
  infeasible
}


#' Remove rules that cause a contradiction
#'
#' Removes the rules that are found by [detect_infeasible_rules()], so the remaining rules do not
#' contradict each other.
#'
#' This is a quick way to continue with a rule set, but it removes rules that someone has written
#' for a reason. It is often better to look at the contradiction with [is_contradicted_by()] and to
#' correct the rule that is wrong. Use `weight` to protect the rules that you trust.
#'
#' @export
#' @param x [validate::validator()] object with the rules.
#' @param ... passed to [detect_infeasible_rules()], e.g. `weight`.
#' @param verbose if `TRUE`, print the result with the text of the rules. The default is `TRUE` in
#'   an interactive session.
#' @family feasibility
#' @example ./examples/feasible.R
#' @return [validate::validator()] object without the rules that cause a contradiction.
make_feasible <- function(x, ..., verbose = interactive()){
  dropping <- detect_infeasible_rules(x, ..., verbose = verbose) 
  
  if (length(dropping) == 0){
    message("No infeasibility found, returning original rule set")
    return(x)
  }
  
  message("Dropping rule(s): ", paste0('"', dropping, '"', collapse=", "))
  select_rules(x, !names(x) %in% dropping)
}

#' Which rules should be removed to solve a contradiction?
#'
#' Finds the smallest number of rules that have to be removed, such that the other rules do not
#' contradict each other.
#'
#' A contradiction always has several rules, and the function can not know which of them is wrong.
#' For `age >= 18` and `age < 12` it is enough to remove one of both. If several solutions are
#' equally good, the first rules are chosen. So see the result as a starting point:
#'
#' - use [is_contradicted_by()] to find the other rules of the contradiction;
#' - use `weight` for rules that you want to keep. The function minimizes the total weight of the
#'   rules that are removed. Rules with weight `Inf` are never removed.
#'
#' @export
#' @example ./examples/feasible.R
#' @param x [validate::validator()] object with the rules.
#' @param weight named `numeric` with the weight of rules, e.g. `c(rule1 = 10)`. Rules that are not
#'   mentioned have weight 1.
#' @family feasibility
#' @param ... not used
#' @param verbose if `TRUE`, print the result with the text of the rules. The default is `TRUE` in
#'   an interactive session.
#' @return `character` with the names of the rules to remove. It is empty if there is no
#'   contradiction.
detect_infeasible_rules <- function(x, weight = numeric(), ..., verbose = interactive()){
  x <- check_validator(x)
  check_weight(weight, names(x))

  dropping <- find_infeasible_rules(to_clauses(x), weight)
  if (is.null(dropping)){
    stop(
      "The rule set can not be made feasible: the rules with an infinite weight contradict each other.",
      call. = FALSE
    )
  }
  if (isTRUE(verbose) && length(dropping)){
    message("Found: \n", rules_to_text(x, dropping))
  }
  dropping
}

check_weight <- function(weight, rule_names){
  if (length(weight) == 0){
    return(invisible())
  }
  if (!is.numeric(weight) || anyNA(weight) || any(weight < 0)){
    stop("`weight` should have numbers of 0 or higher.", call. = FALSE)
  }
  if (is.null(names(weight))){
    stop("`weight` needs the names of the rules, e.g. `c(", rule_names[1], " = 10)`.", call. = FALSE)
  }
  unknown <- setdiff(names(weight), rule_names)
  if (length(unknown)){
    stop(
      "Unknown rule(s) in `weight`: ", paste0('"', unknown, '"', collapse = ", "), ".",
      call. = FALSE
    )
  }
}

# Names of the rules that must be removed to make the rules feasible, such that their total weight
# is as low as possible. Rules with weight `Inf` are kept. Returns NULL when that is not possible.
#
# At least one rule of each conflict must be removed. So collect minimal conflicts, and remove the
# cheapest rules that are part of all of them. If the other rules still have a conflict: add it,
# and choose again. The result is optimal, because no choice can skip a conflict.
#
# This is much faster than one large problem in which each rule can be switched off, as in
# errorlocate. That needs a big M for all rules.
find_infeasible_rules <- function(clauses, weight = numeric()){
  clauses <- translate_clauses(clauses[lengths(clauses) > 0])
  is_conflict <- function(nms) is_infeasible_(clauses[nms])

  is_hard <- names(clauses) %in% names(weight)[weight == Inf]
  hard <- names(clauses)[is_hard]
  if (is_conflict(hard)){
    return(NULL)
  }
  cost <- setNames(rep(1, sum(!is_hard)), names(clauses)[!is_hard])
  known <- intersect(names(weight), names(cost))
  cost[known] <- weight[known]

  conflicts <- list()
  removed <- character()
  repeat {
    kept <- setdiff(names(cost), removed)
    if (!is_conflict(c(hard, kept))){
      return(removed)
    }
    # look for several conflicts at once: these have no rules in common
    while (is_conflict(c(hard, kept))){
      conflict <- minimal_conflict(is_conflict, hard, kept)
      conflicts <- c(conflicts, list(conflict))
      kept <- setdiff(kept, conflict)
    }
    removed <- cheapest_rules(conflicts, cost)
  }
}

# The cheapest set of rules that has at least one rule of each conflict: minimize `sum(cost * z)`,
# with `sum(z) >= 1` for the rules in each conflict. For equal costs the first rule is chosen.
cheapest_rules <- function(conflicts, cost){
  rules <- unique(unlist(conflicts))
  mr <- lapply(conflicts, function(conflict){
    z <- setNames(rep(-1, length(conflict)), paste0(".delta_", conflict))
    mip_rule(z, "<=", -1, rule = "conflict", type = binary_type(z))
  })
  # a rule with weight 0 is also only removed when it is needed
  cost <- pmax(cost, 1e-6 * max(cost)) * (1 + 1e-6 * seq_along(cost) / length(cost))
  objective <- setNames(cost[rules], paste0(".delta_", rules))
  z <- solve_miprules(mr, objective)$values[names(objective)]
  names(cost)[names(cost) %in% rules[z > 0.5]]
}
