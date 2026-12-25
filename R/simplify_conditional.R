#' Simplify conditional statements
#' 
#' Conditional rules (if-rules) may be constrained by the others rules in a validation rule set.
#' This procedure tries to simplify conditional statements.
#' @inheritSection substitute_values Metadata
#' @references TODO non-constraining, non-relaxing
#' @example ./examples/simplify_conditional.R
#' @export
#' @param x [validate::validator()] object with the validation rules.
#' @param ... not used.
#' @return [validate::validator()] simplified rule set.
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
