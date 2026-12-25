#' Detect contradictory if-rules
#' 
#' Detect whether conditions in conditional if-rules may generate contradictions. Strictly
#' speaking these rules do not make the rule set infeasible but rather make
#' the if-condition unsatisfiable. 
#' Semantically speaking these rules are 
#' contradicting, because the writer of the rule set did not have the intention 
#' to make the condition forbidden.
#' 
#' In general it detects (variations on) cases where:
#' 
#' - `if (A) B` and `if (A) !B`, which probably is not intended, but logically equals `!A`.
#' - `if (A) B` and `if (B) !A`, which probably is not intended but logically equals `!A`. 
#' 
#' See examples for more details.
#' 
#' @param x A validator object.
#' @param ... not used.
#' @param verbose Logical. If `TRUE`, print the results.
#' @return A list of contradictions found in the if clauses, or `NULL` if none are found.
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
      x_c <- x[res[[i]]]
      
      expr <- sapply(x_c$rules, function(r){
        deparse(r@expr)
      })
      cat(paste0("  ", res[[i]], ": ", expr, collapse = "\n"))
      cat("\n")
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

# The condition of an if-rule, also when it is written as `!(condition) | consequent`. NULL if there is none.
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
