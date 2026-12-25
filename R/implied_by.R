#' Why is a rule superfluous?
#'
#' Finds the rules from which a redundant rule follows. Use it to check the result of
#' [detect_redundancy()]: is the rule really superfluous, or is one of the other rules wrong?
#'
#' The result has all rules that are used in an explanation. If there is more than one explanation,
#' the rules of these explanations are combined. Only the names in `rule_name` are not used as
#' explanation, so check rules that say the same one at a time.
#'
#' @example ./examples/redundancy.R
#' @export
#' @param x [validate::validator()] object with the rules.
#' @param rule_name `character` with the names of the rules to be checked.
#' @param ... not used
#' @param verbose if `TRUE`, print the result with the text of the rules. The default is `TRUE` in
#'   an interactive session.
#' @family redundancy
#' @return `character` with the names of the rules that imply `rule_name`. It is empty if the rule
#'   is not redundant.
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
