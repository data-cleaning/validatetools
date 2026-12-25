#' Check the feasibility of a rule set
#' 
#' An infeasible rule set cannot be satisfied by any data because of internal 
#' contradictions: the combination of the rules make it inconsistent.
#' This function checks whether the record-wise linear,
#' categorical and conditional rules in a rule set are consistent.
#' Note that is it wise to also check `detect_contradicting_if_rules()`: 
#' conditional If-rules
#' may not be strictly inconsistent, but can be semantically inconsistent.
#'  
#' @example ./examples/feasible.R
#' @param x `validator` object with validation rules.
#' @param ... not used
#' @param verbose if `TRUE` print information to the console
#' @family feasibility
#' @return TRUE or FALSE
#' @export
is_infeasible <- function(x, ..., verbose = interactive()){
  x <- check_validator(x)
  infeasible <- is_infeasible_(to_clauses(x))

  if (isTRUE(verbose)){
    if (infeasible){
      message(
        "The rule set is infeasible:\n",
        "  use `detect_infeasible_rules()` and `is_contradicted_by` to find out\n",
        "  which rules are causing infeasibility.",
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

is_feasible <- function(x, ...){
  !is_infeasible(x, ...)
}


#' Make an infeasible system feasible.
#' 
#' Make an infeasible system feasible, by removing the minimum (weighted) number of rules, such that the remaining
#' rules are not conflicting.
#' This function uses [detect_infeasible_rules()] for determining the rules to be removed.
#' Note that this may not result in your desired system, because some rules may be more important. 
#' This can be mediated by supplying weights for the rules. Default weight is 1.
#' 
#' Also `make_feasible()` does not check for contradictions in `if` rules, so it is wise to also check
#' `detect_contradicting_if_rules()` after making the system feasible.
#' @export
#' @param x [validate::validator()] object with the validation rules.
#' @param ... passed to [detect_infeasible_rules()]
#' @param verbose if `TRUE` print information to the console
#' @family feasibility
#' @example ./examples/feasible.R
#' @return [validate::validator()] object with feasible rules.
make_feasible <- function(x, ..., verbose = interactive()){
  dropping <- detect_infeasible_rules(x, ..., verbose = verbose) 
  
  if (length(dropping) == 0){
    message("No infeasibility found, returning original rule set")
    return(x)
  }
  
  message("Dropping rule(s): ", paste0('"', dropping, '"', collapse=", "))
  select_rules(x, !names(x) %in% dropping)
}

#' Detect which rules cause infeasibility
#' 
#' Detect which rules cause infeasibility. This methods tries to remove the minimum number of rules to make the system
#' mathematically feasible. Note that this may not result in your desired system, because some rules may be more important
#' to you than others. This can be mitigated by supplying weights for the rules. Default weight is 1.
#' @export
#' @example ./examples/feasible.R
#' @param x [validate::validator()] object with rules
#' @param weight optional named [numeric()] with weights. Unnamed variables in the weight are given the default
#' weight `1`.
#' @family feasibility
#' @param ... not used
#' @param verbose if `TRUE` it prints the infeasible rules that have been found.
#' @return `character` with the names of the rules that are causing infeasibility.
detect_infeasible_rules <- function(x, weight = numeric(), ..., verbose = interactive()){
  x <- check_validator(x)
  check_weight(weight, names(x))
  clauses <- to_clauses(x)
  if (!is_infeasible_(clauses)){
    return(character())
  }

  dropping <- find_infeasible_rules(clauses, weight)
  if (is.null(dropping)){
    stop(
      "The rule set can not be made feasible: the rules with an infinite weight contradict each other.",
      call. = FALSE
    )
  }
  if (isTRUE(verbose)){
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

# Names of the rules that must be removed to make the rules feasible, such that their total weight is as low
# as possible. Rules with weight `Inf` are kept. Returns NULL when that is not possible.
#
# Each rule is made soft: it may be violated, but then its variable `.delta_<rule>` is 1.
find_infeasible_rules <- function(clauses, weight = numeric()){
  mr <- split_equalities(clauses_to_miprules(clauses))
  is_hard <- function(name){
    identical(unname(weight[name]), Inf)
  }

  delta <- character()
  mr <- lapply(mr, function(r){
    if (is_hard(r$rule)){
      return(r)
    }
    if (all(r$type == "double")){
      r <- soft_lin_rule(r)
    } else if (all(r$type == "binary")){
      r <- soft_cat_rule(r)
    } else {
      return(r) # `<rule>._lin<i>`: the linear part of a conditional rule, switched by the rule itself
    }
    delta <<- c(delta, r$rule)
    r
  })
  delta <- unique(delta)
  objective <- setNames(rep(1, length(delta)), delta)
  # rules that are ignored have no `delta`
  weight <- weight[is.finite(weight) & names(weight) %in% delta]
  objective[names(weight)] <- weight
  if (length(objective)){
    names(objective) <- paste0(".delta_", names(objective))
  }

  res <- solve_miprules(mr, objective)
  if (res$outcome == "infeasible"){
    return(NULL)
  }
  delta[res$values[paste0(".delta_", delta)] > 0.5]
}

# Replace each equality with two inequalities, these can be made soft. This is also needed for categories: a soft
# version of `A:a == 0` with one delta, `A:a - delta == 0`, does not switch the rule off, but requires `A:a = 1`.
split_equalities <- function(mr){
  is_equality <- vapply(mr, function(m) m$op == "==", TRUE)
  lower <- lapply(mr[is_equality], function(m){
    m$op <- "<="
    m$a <- -m$a
    m$b <- -m$b
    m
  })
  mr[is_equality] <- lapply(mr[is_equality], function(m){
    m$op <- "<="
    m
  })
  c(mr, lower)
}
