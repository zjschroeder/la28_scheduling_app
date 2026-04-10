# ============================================================================
# DEBUG SCRIPT — Run this in your R console (not as a Shiny app)
# It tests build_schedule() step-by-step to find exactly where the error is.
#
# HOW TO USE:
#   1) Open R / RStudio
#   2) setwd() to the la28_shiny_app folder
#   3) Source this file:  source("debug_schedule.R")
#   4) Copy the FULL console output and share it
# ============================================================================

cat("\n========== LA28 DEBUG START ==========\n\n")

# --- Step 1: Load libraries ---
cat("STEP 1: Loading libraries...\n")
tryCatch({
  library(dplyr)
  cat("  dplyr version:", as.character(packageVersion("dplyr")), "\n")
  library(bslib)
  cat("  bslib version:", as.character(packageVersion("bslib")), "\n")
  library(DT)
  cat("  DT version:", as.character(packageVersion("DT")), "\n")
  library(ggplot2)
  cat("  ggplot2 version:", as.character(packageVersion("ggplot2")), "\n")
  library(lubridate)
  cat("  lubridate version:", as.character(packageVersion("lubridate")), "\n")
  library(tidyr)
  cat("  tidyr version:", as.character(packageVersion("tidyr")), "\n")
  library(shiny)
  cat("  shiny version:", as.character(packageVersion("shiny")), "\n")
  cat("  R version:", R.version.string, "\n")
  cat("  OK\n\n")
}, error = function(e) {
  cat("  FAILED:", conditionMessage(e), "\n\n")
})

# --- Step 2: Load data ---
cat("STEP 2: Loading CSV data...\n")
tryCatch({
  sessions <- read.csv("sessions_data.csv", stringsAsFactors = FALSE)
  cat("  Raw rows:", nrow(sessions), "\n")
  cat("  Columns:", paste(names(sessions), collapse = ", "), "\n")
  cat("  date column class:", class(sessions$date), "\n")
  cat("  date[1]:", sessions$date[1], "\n")

  sessions <- sessions %>%
    mutate(
      date = as.Date(date),
      start_hour = as.numeric(sub(":.*", "", start_time)),
      start_min  = as.numeric(sub(".*:", "", start_time)),
      end_hour   = as.numeric(sub(":.*", "", end_time)),
      end_min    = as.numeric(sub(".*:", "", end_time)),
      start_decimal = start_hour + start_min / 60,
      end_decimal   = end_hour + end_min / 60,
      end_decimal   = ifelse(end_decimal < start_decimal, end_decimal + 24, end_decimal),
      duration_hrs  = round(end_decimal - start_decimal, 2),
      est_cost_mid  = round((est_cost_low + est_cost_high) / 2),
      day_label     = format(date, "%a %b %d"),
      time_slot = case_when(
        start_hour < 12 ~ "Morning",
        start_hour < 17 ~ "Afternoon",
        TRUE ~ "Evening"
      ),
      is_gold_session   = session_type == "Final",
      is_bronze_session = session_type == "Bronze"
    )
  cat("  Processed rows:", nrow(sessions), "\n")
  cat("  date column class after mutate:", class(sessions$date), "\n")
  cat("  date[1] after mutate:", as.character(sessions$date[1]), "\n")
  cat("  OK\n\n")
}, error = function(e) {
  cat("  FAILED:", conditionMessage(e), "\n\n")
})

# --- Step 3: Load zone distances ---
cat("STEP 3: Loading zone distances...\n")
tryCatch({
  zone_dist <- read.csv("zone_distances.csv", stringsAsFactors = FALSE)
  cat("  Rows:", nrow(zone_dist), "\n")

  zone_drive_mins <- list()
  for (i in seq_len(nrow(zone_dist))) {
    from_z <- zone_dist$from_zone[i]
    to_z   <- zone_dist$to_zone[i]
    mins   <- zone_dist$drive_minutes[i]
    if (is.null(zone_drive_mins[[from_z]])) zone_drive_mins[[from_z]] <- list()
    zone_drive_mins[[from_z]][[to_z]] <- mins
  }

  get_drive_minutes <- function(z1, z2) {
    if (z1 == z2) return(0)
    val <- zone_drive_mins[[z1]][[z2]]
    if (is.null(val)) 45 else val
  }

  cat("  Test: DTLA -> Carson =", get_drive_minutes("DTLA", "Carson"), "min\n")
  cat("  Test: DTLA -> DTLA =", get_drive_minutes("DTLA", "DTLA"), "min\n")
  cat("  OK\n\n")
}, error = function(e) {
  cat("  FAILED:", conditionMessage(e), "\n\n")
})

# --- Step 4: Test build_schedule ---
cat("STEP 4: Testing build_schedule...\n")

# Simulate what the Shiny app sends
all_sports <- sort(unique(sessions$sport))
excitement_scores <- setNames(rep(5, length(all_sports)), all_sports)

cat("  Sports count:", length(all_sports), "\n")
cat("  Date range: 2028-07-14 to 2028-07-30\n")
cat("  Budget: 3000, Max price: 300\n\n")

tryCatch({
  cat("  4a: Filtering pool by date...\n")
  dr <- as.Date(c("2028-07-14", "2028-07-30"))
  pool <- sessions[sessions$date >= dr[1] & sessions$date <= dr[2], , drop = FALSE]
  cat("      Pool after date filter:", nrow(pool), "rows\n")

  cat("  4b: Adding user_excitement...\n")
  pool$user_excitement <- sapply(pool$sport, function(s) {
    if (s %in% names(excitement_scores)) excitement_scores[[s]] else 4.5
  })
  cat("      user_excitement class:", class(pool$user_excitement), "\n")

  cat("  4c: Adding cost...\n")
  pool$cost <- pool$est_cost_mid
  cat("      cost class:", class(pool$cost), "\n")

  cat("  4d: Max price filter...\n")
  pool <- pool[pool$cost <= 300, , drop = FALSE]
  cat("      Pool after price filter:", nrow(pool), "rows\n")

  cat("  4e: Min excitement filter...\n")
  pool <- pool[pool$user_excitement >= 4, , drop = FALSE]
  cat("      Pool after excitement filter:", nrow(pool), "rows\n")

  cat("  4f: Computing scores...\n")
  finals_mult <- 0.2 + (8 - 1) * (1.8 / 9)
  bronze_mult <- 0.2 + (5 - 1) * (1.8 / 9)
  pool$type_multiplier <- ifelse(pool$session_type == "Final", finals_mult,
    ifelse(pool$session_type == "Bronze", bronze_mult,
    ifelse(pool$session_type == "Semifinal", 1 + (finals_mult - 1) * 0.4,
    ifelse(pool$session_type == "Quarterfinal", 1 + (finals_mult - 1) * 0.2, 1.0))))
  pool$base_score <- pool$user_excitement * pool$type_multiplier
  pool$zone_bonus <- 0
  pool$is_required <- FALSE
  cat("      base_score range:", range(pool$base_score), "\n")

  cat("  4g: Adding date_chr...\n")
  pool$date_chr <- as.character(pool$date)
  cat("      date_chr[1]:", pool$date_chr[1], " class:", class(pool$date_chr), "\n")

  cat("  4h: Initializing selected...\n")
  selected <- pool[0, ]
  selected$adj_score <- numeric(0)
  selected$zone_hop <- character(0)
  selected$selection_reason <- character(0)
  cat("      selected rows:", nrow(selected), " cols:", ncol(selected), "\n")
  cat("      selected colnames:", paste(names(selected), collapse = ", "), "\n")

  cat("  4i: Starting PASS 2 loop...\n")
  fill_pool <- pool
  day_strings <- sort(unique(fill_pool$date_chr))
  cat("      Unique days:", length(day_strings), "\n")
  cat("      First 3 days:", paste(head(day_strings, 3), collapse = ", "), "\n")

  remaining_budget <- 3000
  max_sessions_per_day <- 2
  zone_hop_penalty <- 2

  has_overlap <- function(cand_start, cand_end, sel_df) {
    if (nrow(sel_df) == 0) return(FALSE)
    any(cand_start < sel_df$end_decimal & cand_end > sel_df$start_decimal)
  }

  sessions_added <- 0

  for (d_chr in day_strings) {
    day_already <- if (nrow(selected) > 0) {
      selected[selected$date_chr == d_chr, , drop = FALSE]
    } else {
      selected
    }
    slots_left <- max_sessions_per_day - nrow(day_already)
    if (slots_left <= 0) next

    day_pool <- fill_pool[fill_pool$date_chr == d_chr & fill_pool$cost <= remaining_budget, , drop = FALSE]
    day_pool <- day_pool[order(-day_pool$base_score - day_pool$zone_bonus), , drop = FALSE]
    if (nrow(day_pool) == 0) next

    day_new_list <- list()

    for (i in seq_len(nrow(day_pool))) {
      if (length(day_new_list) >= slots_left) break
      cand <- day_pool[i, , drop = FALSE]

      if (length(day_new_list) > 0) {
        day_new_tmp <- do.call(rbind, day_new_list)
        combined <- rbind(day_already, day_new_tmp)
      } else {
        combined <- day_already
      }

      if (has_overlap(cand$start_decimal, cand$end_decimal, combined)) next
      if (cand$cost > remaining_budget) next

      zone_pen <- 0
      min_drive <- 0
      if (nrow(combined) > 0 && zone_hop_penalty > 0) {
        existing_zones <- unique(combined$zone)
        if (!cand$zone %in% existing_zones) {
          drive_mins <- sapply(existing_zones, function(z) get_drive_minutes(z, cand$zone))
          min_drive <- min(drive_mins)
          zone_pen <- zone_hop_penalty * (min_drive / 15)
        }
      }

      adj <- cand$base_score + cand$zone_bonus - zone_pen
      if (adj > 0) {
        cand$adj_score <- adj
        cand$zone_hop <- if (zone_pen > 0) paste0(min_drive, " min") else "No"
        cand$selection_reason <- "Optimized"
        day_new_list[[length(day_new_list) + 1]] <- cand
        remaining_budget <- remaining_budget - cand$cost
        sessions_added <- sessions_added + 1
      }
    }
    if (length(day_new_list) > 0) {
      selected <- rbind(selected, do.call(rbind, day_new_list))
    }
  }

  cat("      Sessions added:", sessions_added, "\n")
  cat("      selected rows:", nrow(selected), "\n")
  cat("      Remaining budget:", remaining_budget, "\n")

  if (nrow(selected) > 0) {
    selected$date_chr <- NULL
    selected <- selected[order(selected$date, selected$start_decimal), ]
    cat("\n  SUCCESS! Schedule generated with", nrow(selected), "sessions\n")
    cat("  Sample:\n")
    print(selected[1:min(5, nrow(selected)), c("date", "start_time", "sport", "session_type", "cost", "zone_hop")])
  } else {
    cat("\n  WARNING: Schedule is empty — 0 sessions selected\n")
    cat("  This means all sessions were filtered out or scored <= 0\n")
  }

}, error = function(e) {
  cat("\n  *** FAILED ***\n")
  cat("  Error:", conditionMessage(e), "\n")
  cat("  Call:", deparse(conditionCall(e)), "\n")
  cat("  Traceback:\n")
  traceback()
})

cat("\n========== LA28 DEBUG END ==========\n")
