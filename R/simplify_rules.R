#' Simplify a rule set
#'
#' Applies all simplifications of this package. The result has fewer or shorter rules, and accepts
#' the same data as the original rule set. These steps are executed:
#'
#' 1. [substitute_values()]: fill in the values that you supply, if any.
#' 2. [simplify_fixed_variables()]: replace variables that can have only one value.
#' 3. [simplify_conditional()]: remove parts of if-rules that are not needed.
#' 4. [remove_redundancy()]: remove rules that follow from the other rules.
#'
#' Use the separate functions if you want to check each step.
#'
#' Solve problems in the rules first, with [is_infeasible()] and [detect_contradicting_if_rules()].
#' Otherwise a mistake is simplified too, and is more difficult to recognize.
#'
#' @inheritSection substitute_values Metadata
#' @inheritSection validatetools Supported rules
#' @example ./examples/simplify_rules.R
#' @export
#' @param .x [validate::validator()] object with the rules.
#' @param .values named `list` with values of variables, for example to get the rules for one
#'   group.
#' @param ... values of variables, e.g. `job = "none"`. Can be combined with `.values`.
#' @family redundancy
#' @return [validate::validator()] object with the simplified rules.
simplify_rules <- function(.x, .values = list(), ...){
  .x <- substitute_values(.x, .values, ...)
  .x <- simplify_fixed_variables(.x)
  .x <- simplify_conditional(.x)
  .x <- remove_redundancy(.x, verbose=FALSE)
  .x
}


