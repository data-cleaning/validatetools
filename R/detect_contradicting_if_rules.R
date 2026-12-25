#' Which if-rules have a condition that can never be true?
#'
#' If-rules can contradict each other without making the rule set infeasible. For example:
#'
#' ```
#' if (job == "none") income == 0
#' if (job == "none") income > 0
#' ```
#'
#' Both rules are satisfied by everybody who has a job, so [is_infeasible()] returns `FALSE`. But
#' together they say that nobody can have `job == "none"`. That is probably not what was intended.
#'
#' The function checks for each if-rule whether its condition is possible, given all rules. It
#' finds:
#'
#' - `if (A) B` and `if (A) !B`: the rules have the same condition and opposite results;
#' - `if (A) B` and `if (B) !A`: the rules contradict each other in a chain;
#' - a condition that is not allowed by other rules, e.g. `if (age < 0) ...` and `age >= 0`.
#'
#' If a condition is reported, one of the rules is wrong, or the rule set says in a complicated way
#' that the condition is not allowed. In the last case, replace the rules with that statement, e.g.
#' `job != "none"`.
#'
#' @inheritSection validatetools Supported rules
#' @param x [validate::validator()] object with the rules. The rules should not contradict each
#'   other, see [is_infeasible()].
#' @param ... not used.
#' @param verbose if `TRUE`, print the result with the text of the rules. The default is `TRUE` in
#'   an interactive session.
#' @return named `list` with an element for each condition that is not possible. The name is the
#'   condition, the value has the names of the rules that contradict each other. `NULL` if there
#'   are none.
#' @family feasibility
#' @example ./examples/detect_contradicting_if_rules.R
#' @export
detect_contradicting_if_rules <- function(x, ..., verbose = interactive()){
  res <- detect_if_clauses(x, ...)
  if (length(res) == 0){
    if (verbose){
      message("No contradictory if clauses found.")
    }
    return(NULL)
  }
  
  if (verbose){
    message(
      length(res), 
      " contradiction(s) with if clauses found:"
    )
    for (i in seq_along(res)){
      cat(sprintf("When %s:\n", names(res)[i]))
      cat(rules_to_text(x, res[[i]]), "\n", sep = "")
    }
  }
  
  invisible(res)
}

# For each if-rule: is its condition possible, given all rules? If not, which rules prevent it?
detect_if_clauses <- function(x, ...){
  x <- check_validator(x)
  clauses <- to_feasible_clauses(x)

  exprs <- expand_exprs(x)
  is_used <- lengths(clauses)[attr(exprs, "rule_nr")] > 0
  translated <- translate_clauses(clauses)
  conditions <- lapply(unname(exprs[is_used]), if_condition)
  conditions <- conditions[!vapply(conditions, is.null, TRUE)]

  l <- list()
  for (cond in conditions){
    test <- list(.condition = as_dnfs(cond))
    if (is_infeasible_(c(translated, test))){
      l[[deparse_all(cond)]] <- contradicted_by(c(translated, test), ".condition")
    }
  }
  l
}

# The condition of an if-rule, also when it is written as `!(condition) | consequent`. NULL if
# there is none.
if_condition <- function(e){
  e <- consume(e)
  if (op_to_s(e) == "if"){
    return(consume(left(e)))
  }
  if (!op_to_s(e) %in% c("|", "||")){
    return(NULL)
  }
  while (op_to_s(e) %in% c("|", "||")){
    e <- consume(left(e))
  }
  if (op_to_s(e) == "!") consume(left(e))
}
