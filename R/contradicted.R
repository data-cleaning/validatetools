#' Which rules contradict a rule?
#'
#' Finds the rules that are in conflict with the rules in `rule_name`. Use it after
#' [detect_infeasible_rules()], to see all rules of a contradiction and decide which one is wrong.
#'
#' The result has the rules that are part of a minimal conflict: a group of rules, including
#' `rule_name`, that contradict each other, but do not when one of them is left out. Contradictions
#' between other rules are not reported.
#'
#' For a large rule set with many overlapping contradictions the result can be incomplete: solve
#' the contradictions that were found and check again.
#' @export
#' @example ./examples/feasible.R
#' @param x [validate::validator()] object with the rules.
#' @param rule_name `character` with the names of one or more rules.
#' @param verbose if `TRUE`, print the result with the text of the rules. The default is `TRUE` in
#'   an interactive session.
#' @family feasibility
#' @return `character` with the names of the conflicting rules, in the order of the rule set. It is
#'   empty if there is no conflict.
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

# The number of times that `contradicted_by()` looks for a conflict. Large rule sets with many
# overlapping conflicts have more, then the result can be incomplete.
MAX_CONFLICTS <- 100

# Find the rules that contradict the rules `rule_name`: all rules that are part of a minimal
# conflict with these rules, in the order of the rule set.
#
# After a conflict is found one of its rules is removed to find the next one. Different rules can
# lead to different conflicts, so each of them is tried: this is the "hitting set tree" of Reiter
# (1987). It uses conflicts that are already known, so most steps do not need the solver.
contradicted_by <- function(clauses, rule_name){
  clauses <- translate_clauses(clauses)
  is_conflict <- function(nms) is_infeasible_(clauses[nms])
  if (is_conflict(rule_name)){
    return(character())
  }

  others <- setdiff(names(clauses), rule_name)
  res <- character()
  conflicts <- list()
  n_search <- 0
  done <- character()
  todo <- list(character()) # sets of rules to remove
  while (length(todo) && n_search < MAX_CONFLICTS && length(done) < 10 * MAX_CONFLICTS){
    removed <- todo[[length(todo)]]
    todo <- todo[-length(todo)]
    key <- paste(match(removed, others), collapse = ",")
    if (key %in% done){
      next
    }
    done <- c(done, key)

    conflict <- Find(function(rules) !any(rules %in% removed), conflicts)
    if (is.null(conflict)){
      n_search <- n_search + 1
      kept <- setdiff(others, removed)
      if (!is_conflict(c(rule_name, kept))){
        next
      }
      conflict <- minimal_conflict(is_conflict, rule_name, kept)
      conflicts <- c(conflicts, list(conflict))
      if (!is_conflict(conflict)){ # otherwise it has nothing to do with `rule_name`
        res <- c(res, conflict)
      }
    }
    todo <- c(todo, lapply(rev(conflict), function(rule) others[others %in% c(removed, rule)]))
  }
  intersect(others, res)
}

# The smallest part of `candidates` that is needed for a conflict with `background`: none of them
# can be left out. `background` and all `candidates` together must be a conflict.
#
# This is the QuickXplain algorithm (Junker, 2004): by splitting the candidates in two halves it
# does not need to check each rule separately.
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
