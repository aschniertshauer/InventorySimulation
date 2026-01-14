#' Daily Demand and Order Line Data per Part
#'
#' A dataset containing daily demand and order line information for spare parts
#' over multiple years. Each row represents a unique combination of part and day.
#'
#' @format A tibble with 8223840 rows and 9 variables:
#' \describe{
#'   \item{Part}{Character. Unique part identifier (hashed).}
#'   \item{Price}{Numeric. Unit price of the part.}
#'   \item{Date}{Date. Calendar date of the observation.}
#'   \item{Month}{Character. Year-month identifier in format "YYYY-MM".}
#'   \item{Demand}{Numeric. Quantity demanded on this day.}
#'   \item{Lines}{Numeric. Number of order lines on this day.}
#'   \item{Day}{Integer. Sequential day number starting from 1.}
#'   \item{Control_Day}{Integer. Day number within the control period.}
#'   \item{Control_Period}{Integer. Artificial month period for analysis purposes.}
#' }
#'
#' @details
#' The dataset spans from January 2016 onwards and is structured as a panel
#' dataset with parts observed across multiple days. The Control_Period variable
#' represents an artificial month construct that may differ from calendar months,
#' used for demand aggregation and forecasting purposes.
#'
#' @source Internal company data (anonymized).
#'
#' @examples
#' \dontrun{
#' # Load the dataset
#' data(df_daily)
#'
#' # View structure
#' str(df_daily)
#'
#' # Summary statistics
#' summary(df_daily)
#'
#' # Count unique parts
#' length(unique(df_daily$Part))
#' }
#'
#' @keywords datasets
"df_daily"
