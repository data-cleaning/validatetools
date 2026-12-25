#' Find which rule(s) imply a rule
#' 
#' Find out which rules are causing rule_name(s) to be redundant.
#' A rule set can contain rules that are implied by the other rules, so it is
#' superfluous, see examples.
#' @example ./examples/redundancy.R
#' @export
#' @param x [validate::validator()] object with rule
#' @param rule_name `character` with the names of the rules to be checked
#' @param ... not used
#' @param verbose if `TRUE` print information to the console
#' @family redundancy
#' @return `character` with the names of the rule that cause the implication.
is_implied_by <- function(x, rule_name, ..., verbose = interactive()){
  x <- check_validator(x)
  is_known <- rule_name %in% names(x)
  if (any(!is_known)){
    nms <- paste0('"', rule_name[!is_known],'"', collapse = ", ")
    warning("Rule(s) ", nms, " not found in 'x'", call. = FALSE)
  }
  rule_name <- rule_name[is_known]
  if (length(rule_name) == 0){
    return(character())
  }

  clauses <- to_clauses(x)
  others <- translate_clauses(clauses[!names(clauses) %in% rule_name])

  # a rule is implied when all its clauses are
  implied_by <- lapply(clauses[rule_name], function(rule){
    is_implied <- vapply(rule, is_implied_clause, TRUE, clauses = others)
    if (!all(is_implied)){
      return(character())
    }
    unlist(lapply(rule, function(clause){
      negated <- negate_clause(clause)
      contradicted_by(c(others, negated), names(negated))
    }))
  })
  res <- unique(as.character(unlist(implied_by)))

  if (isTRUE(verbose) && length(res)){
    message(
      "Rule(s)\n", rules_to_text(x, rule_name),
      "\nimplied by:\n", rules_to_text(x, res)
    )
  }
  res
}
