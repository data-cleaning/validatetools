#' Find out which rules are conflicting 
#' 
#' Find out for a contradicting rule which rules are conflicting. This helps in determining and assessing conflicts in rule sets. Which
#' of the rules should stay and which should go? 
#' @export
#' @example ./examples/feasible.R
#' @param x [validate::validator()] object with rules.
#' @param rule_name `character` with the names of the rules that are causing infeasibility.
#' @param verbose if `TRUE` prints the 
#' @family feasibility
#' @return `character` with conflicting rules.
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

# Find the rules that contradict the rules `rule_name`: keep these rules, and remove other rules until there
# is no contradiction. Rules that were found get a large weight, so a next round finds other rules.
contradicted_by <- function(clauses, rule_name){
  weight <- setNames(rep(Inf, length(rule_name)), rule_name)
  res <- character()
  repeat {
    contra <- find_infeasible_rules(clauses, weight)
    if (length(contra) == 0 || any(contra %in% names(weight))){
      return(res)
    }
    res <- c(res, contra)
    weight[contra] <- length(clauses)
  }
}
