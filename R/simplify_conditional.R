#' Simplify if-rules
#'
#' An if-rule can have parts that are not needed, because of the other rules. This function removes
#' them. The result accepts exactly the same data as the original rule set.
#'
#' An if-rule is the same as an "or": `if (A) B` equals `!A | B`. The function removes a part in
#' three cases:
#'
#' - **a part that can never be true** (*non-relaxing*). With the rule `age < 12`, the rule
#'   `if (income > 0) age >= 16` becomes `income <= 0`.
#' - **a part that is always true** (*non-constraining*). Then the other parts are not needed. The
#'   rules `if (age < 16) income == 0` and `if (age >= 16) income >= 0` together mean that
#'   `income >= 0` for everybody, so the second rule becomes `income >= 0`.
#' - **a part that repeats another part**: `if (x > 0 & x > 1) y > 0` becomes `if (x > 1) y > 0`.
#'
#' Rules that can not be simplified keep their original form.
#'
#' @inheritSection substitute_values Metadata
#' @inheritSection validatetools Supported rules
#' @references Statistical Data Cleaning with Applications in R (2018), Chapter 8, M. van der Loo
#'   and E. de Jonge
#' @example ./examples/simplify_conditional.R
#' @export
#' @param x [validate::validator()] object with the rules. The rules should not contradict each
#'   other, see [is_infeasible()].
#' @param ... not used.
#' @family redundancy
#' @return [validate::validator()] object with the simplified rules.
simplify_conditional <- function(x, ...){
  x <- check_validator(x)
  clauses <- to_feasible_clauses(x)
  exprs <- to_exprs(x)

  is_cond <- is_conditional(x) | is_categorical(x)
  translated <- translate_clauses(clauses)
  # the other rules are checked with the new version of this rule
  update_clause <- function(i, k, clause){
    if (length(clause) < length(clauses[[i]][[k]])){
      clauses[[i]][[k]] <<- clause
      translated[i] <<- translate_clauses(clauses[i])
    }
  }
  for (i in which(is_cond)){
    original <- clauses[[i]]
    for (k in seq_along(original)){
      update_clause(i, k, simplify_repeated(clauses[[i]][[k]]))
      update_clause(i, k, simplify_non_constraining(clauses[[i]][[k]], translated))
      update_clause(i, k, simplify_non_relaxing(clauses[[i]][[k]], translated))
    }
    # rules that can not be simplified keep their original form
    if (!identical(lengths(clauses[[i]]), lengths(original))){
      exprs[[i]] <- clauses_to_expr(clauses[[i]])
    }
  }
  replace_exprs(x, exprs)
}

# Remove the atoms that imply another atom of the same clause: `x > 0 | x > 1` equals `x > 0`.
simplify_repeated <- function(clause){
  is_removed <- logical(length(clause))
  for (i in seq_along(clause)){
    for (j in seq_along(clause)){
      # Equal atoms imply each other. An atom that is already removed may not remove the other one.
      if (i == j || is_removed[i] || is_removed[j]){
        next
      }
      is_removed[j] <- is_implied_clause(clause[i], list(.test = list(clause[j])))
    }
  }
  clause[!is_removed]
}

# If an atom is always true, given all rules, the other atoms are not needed: with the rules
# `if (x < 0) y > 0` and `x < -1` the first rule can be written as `y > 0`.
simplify_non_constraining <- function(clause, clauses){
  if (length(clause) > 1){
    for (i in seq_along(clause)){
      if (is_implied_clause(clause[i], clauses)){
        return(clause[i])
      }
    }
  }
  clause
}

# Remove atoms that are never true, given all rules.
simplify_non_relaxing <- function(clause, clauses){
  if (length(clause) == 1){
    return(clause)
  }
  is_possible <- vapply(seq_along(clause), function(i){
    !is_infeasible_(c(clauses, list(.test = list(clause[i]))))
  }, TRUE)
  clause[is_possible]
}
