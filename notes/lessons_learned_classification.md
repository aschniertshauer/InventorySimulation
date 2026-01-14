# Lessons Learned: R Package Development for Inventory Simulation - Classification

## Overview

This document summarizes key learnings from developing an R package for spare parts demand classification using the Syntetos-Boylan-Croston (SBC) classification scheme.

---

## 1. Roxygen2 Documentation

Write roxygen2 comments before or alongside functions. Claude.AI greatly eases this task and is doing a really good job!

### Key Tags

| Tag | Purpose |
|-----|---------|
| `@param` | Document input parameters |
| `@return` | Describe return value |
| `@details` | Additional context and methodology |
| `@examples` | Usage examples (wrap in `\dontrun{}` if not executable) |
| `@references` | Academic citations |
| `@seealso` | Links to related functions |
| `@importFrom` | Declare package dependencies |
| `@export` | Make function available to users |
| `@keywords internal` | Mark as internal function |
| `@noRd` | Suppress .Rd file generation for helper functions |

### Structured Descriptions

Use `\describe{}` and `\itemize{}` for structured documentation:

```r
#' @return A tibble with columns:
#'   \describe{
#'     \item{Class_SBC}{Character. Classification result.}
#'     \item{CV2}{Numeric. Squared coefficient of variation.}
#'   }
```

### File Organization

- **Functions**: Save in `R/` folder (e.g., `R/classify_parts_rolling.R`)
- **Dataset documentation**: Save in `R/data.R` (all datasets in one file)
- **Helper functions**: Include in same file as main function, mark with `@noRd`

### Common Pitfall

Do not reference internal/undocumented functions in `@seealso`. If a helper function is marked with `@noRd`, remove it from cross-references.

---

## 2. Dataset Documentation

Datasets require special documentation format:

```r
#' Daily Demand Data
#'
#' Description of the dataset.
#'
#' @format A tibble with X rows and Y variables:
#' \describe{
#'   \item{Column1}{Description}
#'   \item{Column2}{Description}
#' }
#'
#' @source Data origin
#' @keywords datasets
"dataset_name"
```

The quoted string at the end links documentation to the data object.

---

## 3. DESCRIPTION File Best Practices

### Essential Fields

```
Package: InventorySimulation
Title: Spare Parts Demand Classification and Inventory Simulation
Description: Tools for analyzing and classifying spare parts demand patterns
    using the Syntetos-Boylan-Croston (SBC) classification scheme...
License: MIT + file LICENSE
Imports:
    dplyr (>= 1.0.0),
    data.table (>= 1.14.0),
    tibble (>= 3.0.0)
```

### Dependency Types

| Section | Purpose |
|---------|---------|
| `Depends` | Required packages, loaded with your package |
| `Imports` | Required packages, not loaded (preferred) |
| `Suggests` | Optional packages (testing, vignettes) |

### License Questions

Having thought about MIT+ and GPL-3 I have chosen the latter.

As does MIT+, GPL-3 allows commercial use, but with an important restriction:

#### GPL-3 and Commercial Use

| Aspect | Allowed? |
|--------|----------|
| Selling GPL-3 software | ✅ Yes |
| Commercial use internally | ✅ Yes |
| Use in commercial products | ✅ Yes |
| Keep derivative works closed-source | ❌ No |

#### The Key Difference

**GPL-3 (Copyleft):**
```
You can use the code commercially, BUT if you distribute it,
your derivative work must also be licensed under GPL-3
and the source code must be made available.
```

**MIT (Permissive):**
```
You can use the code commercially AND incorporate it into
closed-source products without disclosing the source code.
```

#### Practical Example

| Scenario | MIT | GPL-3 |
|----------|-----|-------|
| Company uses package internally for analysis | ✅ | ✅ |
| Company builds package into own tool and sells it | ✅ Closed-source possible | ✅ But source code must be available |
| Company improves package and keeps improvements private | ✅ | ❌ Must be open if distributed |

#### Why Some Companies Avoid GPL

Many companies avoid GPL-licensed code not because of commercial use, but because they don't want to disclose their own modifications. This is called the "viral" effect of GPL.

#### For Your Package

If InventorySimulation is primarily used for internal analysis (not distributed), the difference hardly matters. Both licenses allow that.

---

## 4. Performance Optimization

### The Problem

Initial implementation using `slider::slide()` with `tidyr::unnest_wider()` was extremely slow (~30+ minutes for 11M rows).

### The Solution

Use `data.table` with fully vectorized operations:

| Approach | Performance (11M rows) |
|----------|------------------------|
| slider + unnest_wider | 30+ minutes |
| data.table + frollapply | 5-10 minutes |
| data.table + frollsum (vectorized) | 30-60 seconds |

### Key Optimization Techniques

1. **Use `frollsum` instead of `frollapply`**: Rolling sums are much faster than applying custom functions.

2. **Calculate metrics algebraically**:
   ```r
   # Instead of applying sd() in a rolling window:
   # CV2 = Var / Mean^2
   # Var = E[X^2] - E[X]^2 (with Bessel's correction)
   
   mean_nz <- roll_sum / roll_n
   var_nz <- (roll_sum_sq / roll_n - mean_nz^2) * roll_n / (roll_n - 1L)
   CV2 <- var_nz / (mean_nz^2)
   ```

3. **Use `data.table` syntax**:
   - `fifelse()` instead of `ifelse()`
   - `fcase()` for multiple conditions
   - `:=` for in-place modification
   - `by = Part` for grouped operations

4. **Avoid unnecessary conversions**: Convert to data.table once, perform all operations, convert back once.

---

## 5. Statistical Correctness

### IDI (Inter-Demand Interval)

**Critical lesson**: The formula `mean(diff(which(x > 0)))` which Claude.AI suggested is **WRONG**!
I happened to sense that when checking the resuling dataframe/example. And needed subsequently to do some checks and calculations by myself.

| Formula | Result | Correct? |
|---------|--------|----------|
| `mean(diff(which(x > 0)))` | Only measures gaps *between* demands | ❌ WRONG |
| `length(x) / sum(x > 0)` | Includes time to first demand | ✅ CORRECT |

**Example showing the difference:**

```r
x <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1)
#      1  2  3  4  5  6  7  8  9  10 11 12
#                                    ^  ^
# Positive demand at positions: 11, 12

# WRONG formula:
mean(diff(which(x > 0)))  # mean(diff(c(11, 12))) = mean(1) = 1

# CORRECT formula:
length(x) / sum(x > 0)    # 12 / 2 = 6
```

**Why the correct formula works:**

The IDI represents the average time *until* demand occurs, including the time to the first demand:
- Time to first demand: 11 periods
- Time from first to second demand: 1 period
- Total waiting time: 11 + 1 = 12 periods
- Average: 12 / 2 = **6**

This matches `tsintermittent::idclass()` which returns `p = 6` for this series.

**The simple formula `Periods / Positive` is:**
- Mathematically correct per Syntetos & Boylan
- Much faster to compute (fully vectorizable with `frollsum`)
- Consistent with `tsintermittent::idclass()`

### CV² (Squared Coefficient of Variation)

```r
CV2 <- (sd(x[x > 0]) / mean(x[x > 0]))^2
```

For rolling windows, use algebraic expansion with Bessel's correction:
```r
var_nz <- (E[X^2] - E[X]^2) * n / (n - 1)
CV2 <- var_nz / E[X]^2
```

---

## 6. Code Design Patterns

### Tidyverse Consistency

When returning multiple values from rolling operations:

| Approach | Pros | Cons |
|----------|------|------|
| `sapply()` | No extra dependencies | Not tidyverse-style |
| `unnest_wider()` | Clean, readable | Requires tidyr, slower |
| Vectorized data.table | Fastest | Different syntax |

### Function Design

- **Single responsibility**: One function per task
- **Configurable parameters**: e.g., `window_size = 12`
- **Return original format**: Convert back to tibble if input was tibble
- **Preserve original data**: Use `copy()` to avoid side effects

---

## 7. SBC Classification Summary

The Syntetos-Boylan-Croston scheme classifies demand patterns:

| Class | CV² | IDI | Description |
|-------|-----|-----|-------------|
| Non-Moving | - | - | No demand |
| One-Timer | - | - | Single demand occurrence |
| Smooth | < 0.5 | < 1.33 | Regular, predictable |
| Intermittent | < 0.5 | ≥ 1.33 | Sporadic, consistent size |
| Erratic | ≥ 0.5 | < 1.33 | Regular, variable size |
| Lumpy | ≥ 0.5 | ≥ 1.33 | Sporadic, variable size |

**Reference**: Syntetos, A. A., & Boylan, J. E. (2005). The accuracy of intermittent demand estimates. International Journal of Forecasting, 21(2), 303-314.

---

## 8. Workflow Summary

1. **Document as you code**: Write roxygen2 comments before or alongside functions
2. **Run `devtools::document()`**: Generate .Rd files after changes
3. **Check cross-references**: Ensure all `@seealso` links exist
4. **Profile first, optimize second**: Identify bottlenecks before rewriting
5. **Validate against reference implementations**: Compare results with established packages (e.g., `tsintermittent`)
6. **Test edge cases**: Non-moving parts, one-timers, incomplete windows
