# Rule sets as clauses -----------------------------------------------------------
#
# All checks work on the clauses of the rules (see dnf.R): a list with for each rule of the validator object
# a list of clauses that must all hold. This has two advantages:
#
# - rules are translated once, also when many combinations of rules are checked;
# - the rules in the validator object are not touched, so rules that are not changed keep the form in which
#   the user has written them.

# Can all parts of an expression be translated?
is_translatable_ <- function(e){
  atoms <- unlist(rule_clauses(e), recursive = FALSE)
  all(vapply(atoms, function(atom) is_lin_(atom) || is_cat_(atom), TRUE))
}

# Translates the rules into clauses, warns for rules that are not supported.
#
# A rule without clauses is ignored: it is not supported or is an assignment (`:=`), which is filled in
# the rules that use it.
to_clauses <- function(x){
  exprs <- expand_exprs(x)
  is_ok <- vapply(exprs, is_translatable_, TRUE)
  rule_nr <- attr(exprs, "rule_nr")

  ignored <- unique(rule_nr[!is_ok])
  if (length(ignored)){
    warning("Ignoring rules: ", paste(names(x)[ignored], collapse = ", "), call. = FALSE)
  }
  if (length(exprs) && all(rule_nr %in% ignored)){
    stop(
      "There are no rules that can be checked: at least one linear, categorical or conditional rule ",
      "is needed.",
      call. = FALSE
    )
  }

  # a rule with a `var_group` has several expressions
  clauses <- lapply(seq_along(x), function(i){
    if (i %in% ignored){
      return(list())
    }
    unlist(lapply(unname(exprs[rule_nr == i]), as_dnfs), recursive = FALSE)
  })
  setNames(clauses, names(x))
}

# Clauses of a rule set that should be feasible
to_feasible_clauses <- function(x){
  clauses <- to_clauses(x)
  if (is_infeasible_(clauses)){
    stop(
      "This rule set is infeasible. Please fix and repair the rule set with `make_feasible` ",
      "before continuing.",
      call. = FALSE
    )
  }
  clauses
}

# Translate the clauses of each rule into mip rules, the result has the same names as `clauses`. It can be used
# instead of the clauses in all functions that check rules. Checking many combinations of the same rules is
# then faster: most of the time was spent on translating.
translate_clauses <- function(clauses){
  is_done <- vapply(clauses, inherits, TRUE, what = "mip_rules")
  clauses[!is_done] <- Map(translate_rule, clauses[!is_done], names(clauses)[!is_done])
  clauses
}

translate_rule <- function(clauses, name){
  mip_rules <- list()
  n_lin <- 0L
  for (d in clauses){
    mip_rules <- c(mip_rules, dnf_to_mip_rule(d, name = name, lin_offset = n_lin))
    n_lin <- n_lin + sum(vapply(d, is_lin_, TRUE))
  }
  structure(lapply(mip_rules, rewrite_mip_rule), class = "mip_rules")
}

# One list with the mip rules of all rules
clauses_to_miprules <- function(clauses){
  unlist(lapply(unname(translate_clauses(clauses)), unclass), recursive = FALSE)
}

# Translates the validator rules into mip rules
to_miprules <- function(x, ...){
  clauses_to_miprules(to_clauses(check_validator(x)))
}

to_lp <- function(x, objective = NULL, eps = STRICT_EPS){
  translate_mip_lp(rules = fix_cat_domain(to_miprules(x)), objective = objective, eps = eps)
}

is_infeasible_ <- function(clauses){
  mr <- clauses_to_miprules(clauses)
  if (length(mr) == 0){
    return(FALSE) # no constraints
  }
  solve_miprules(mr)$outcome == "infeasible"
}

# The negation of a clause: `!(A | B)` equals `!A & !B`, so a rule for each atom
negate_clause <- function(clause, prefix = ".negated"){
  negated <- lapply(unclass(clause), function(atom){
    lapply(rule_clauses(atom, negate = TRUE), structure, class = "dnf")
  })
  setNames(negated, paste0(prefix, seq_along(negated)))
}

# is a clause always true when the rules in `clauses` are satisfied?
is_implied_clause <- function(clause, clauses){
  is_infeasible_(c(clauses, negate_clause(clause)))
}

# Turn the clauses of one rule back into an expression
clauses_to_expr <- function(clauses){
  clauses <- drop_weaker_clauses(clauses)
  if (length(clauses) == 1){
    return(as.expression(clauses[[1]], as_if = TRUE)[[1]])
  }

  # clauses with the same condition:  (!A | B) & (!A | C)  ->  if (A) B & C
  conditions <- vapply(clauses, function(d) as.character(d[-length(d)]), "")
  n_atoms <- lengths(clauses)
  and <- function(e1, e2) call("&", e1, e2)
  if (all(n_atoms > 1) && length(unique(conditions)) == 1){
    ifs <- lapply(clauses, function(d) as.expression(d, as_if = TRUE)[[1]])
    if (all(vapply(ifs, op_to_s, "") == "if")){
      return(call("if", left(ifs[[1]]), Reduce(and, lapply(ifs, right))))
    }
  }

  exprs <- lapply(clauses, function(d){
    e <- as.expression(d)[[1]]
    if (length(d) > 1) call("(", e) else e
  })
  Reduce(and, exprs)
}

# A clause is not needed if all atoms of another clause are part of it: `A & (A | B)` equals `A`
drop_weaker_clauses <- function(clauses){
  atoms <- lapply(clauses, function(d) vapply(d, deparse_all, ""))
  clauses <- clauses[!duplicated(lapply(atoms, sort))]
  atoms <- lapply(clauses, function(d) vapply(d, deparse_all, ""))
  is_weaker <- vapply(seq_along(atoms), function(i){
    any(vapply(atoms[-i], function(a) all(a %in% atoms[[i]]), TRUE))
  }, TRUE)
  clauses[!is_weaker]
}
