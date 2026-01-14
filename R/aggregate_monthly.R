#' Aggregate Demand and Lines per Part and Control Period
#'
#' This function aggregates daily demand and order line data to the Control
#' Period level (artificial month) for each part.
#'
#' @param df_daily A tibble/data.frame containing the daily data. Must include
#'   the following columns:
#'   \describe{
#'     \item{Part}{Character. Unique part identifier.}
#'     \item{Price}{Numeric. Price of the part.}
#'     \item{Day}{Integer. Day number.}
#'     \item{Control_Period}{Integer. Artificial month period.}
#'     \item{Demand}{Numeric. Daily demand quantity.}
#'     \item{Lines}{Numeric. Number of order lines.}
#'   }
#'
#' @return A tibble with aggregated data per Part and Control Period:
#'   \describe{
#'     \item{Part}{Character. Part identifier.}
#'     \item{Price}{Numeric. Price of the part.}
#'     \item{Control_Period}{Integer. Artificial month period.}
#'     \item{Period_Demand}{Numeric. Total demand for the period.}
#'     \item{Period_Lines}{Numeric. Total order lines for the period.}
#'   }
#'
#' @examples
#' \dontrun{
#' df_monthly <- aggregate_monthly(df_daily)
#' }
#'
#' @importFrom dplyr arrange group_by summarise ungroup
#' @export
aggregate_monthly <- function(df_daily) {

  df_monthly <- df_daily %>%
    arrange(Part, Day) %>%
    group_by(Part, Price, Control_Period) %>%
    summarise(
      Period_Demand = sum(Demand),
      Period_Lines = sum(Lines),
      .groups = "drop"
    ) %>%
    ungroup()

  return(df_monthly)
}
