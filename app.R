# ============================================================================
# LA28 Olympic Schedule Builder — Interactive Shiny App (v3)
# ============================================================================
# Features:
#   1) Per-sport excitement sliders (1-10)
#   2) Separate finals excitement and bronze excitement sliders
#   3) Max price per session filter
#   4) Per-sport checkboxes to REQUIRE finals and/or bronze sessions
#   5) Zone-efficiency optimization with configurable penalty
#   6) Budget constraint with greedy weighted-scoring algorithm
#   7) Dark mode toggle, polished Olympic-themed design
#
# Algorithm: Two-pass greedy — first reserves required sessions, then fills
#            remaining slots with highest-scoring options.
# ============================================================================

library(shiny)
library(DT)
library(dplyr)
library(ggplot2)
library(bslib)

# ---------------------------------------------------------------------------
# DATA LOADING
# ---------------------------------------------------------------------------
sessions <- read.csv("sessions_data.csv", stringsAsFactors = FALSE) %>%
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

zone_dist <- read.csv("zone_distances.csv", stringsAsFactors = FALSE)

# Build a named lookup for zone-to-zone drive minutes: zone_drive_mins[["ZoneA"]][["ZoneB"]]
zone_drive_mins <- list()
for (i in seq_len(nrow(zone_dist))) {
  from_z <- zone_dist$from_zone[i]
  to_z   <- zone_dist$to_zone[i]
  mins   <- zone_dist$drive_minutes[i]
  if (is.null(zone_drive_mins[[from_z]])) zone_drive_mins[[from_z]] <- list()
  zone_drive_mins[[from_z]][[to_z]] <- mins
}

# Helper: get drive minutes between two zones (default 45 if unknown)
get_drive_minutes <- function(z1, z2) {
  if (z1 == z2) return(0)
  val <- zone_drive_mins[[z1]][[z2]]
  if (is.null(val)) 45 else val
}

all_sports <- sort(unique(sessions$sport))

default_scores_df <- sessions %>% distinct(sport, default_excitement)
default_scores <- setNames(default_scores_df$default_excitement, default_scores_df$sport)

all_zones <- sort(unique(sessions$zone))

# Per-sport gender availability
genders_by_sport <- sessions %>%
  distinct(sport, gender) %>%
  group_by(sport) %>%
  summarise(genders = list(sort(unique(gender))), .groups = "drop") %>%
  { setNames(.$genders, .$sport) }

sports_with_finals <- sessions %>%
  filter(session_type == "Final") %>%
  pull(sport) %>%
  unique() %>%
  sort()

sports_with_bronze <- sessions %>%
  filter(session_type == "Bronze") %>%
  pull(sport) %>%
  unique() %>%
  sort()

# ---------------------------------------------------------------------------
# OPTIMIZER FUNCTION (v2 — two-pass with required sessions)
# ---------------------------------------------------------------------------
#
# Pass 1: Schedule all "required" sessions (user checked must-see finals/bronze).
#         These are placed first, respecting time overlaps, budget, and max price,
#         but they outprioritize all non-required sessions.
#
# Pass 2: Fill remaining day slots with highest-scoring non-required sessions,
#         using base_score = user_excitement * type_multiplier + zone_bonus - zone_penalty.
#
# Scoring:
#   type_multiplier for Finals  = map(finals_excitement, 1..10 -> 0.2..2.0)
#   type_multiplier for Bronze  = map(bronze_excitement, 1..10 -> 0.2..2.0)
#   type_multiplier for Semifinal    = 1 + (finals_mult - 1) * 0.4
#   type_multiplier for Quarterfinal = 1 + (finals_mult - 1) * 0.2
#   type_multiplier for Preliminary  = 1.0
#
#   base_score = user_excitement * type_multiplier
#   adj_score  = base_score + zone_bonus - zone_penalty
#
# Zone penalty: scaled by actual drive time between zones (from zone_distances.csv).
#   penalty = zone_hop_penalty * (drive_minutes / 15), where 15-min normalises
#   so a 15-min drive = 1× the slider value and a 45-min drive = 3×.
# ---------------------------------------------------------------------------

build_schedule <- function(
  sessions_df,
  excitement_scores,
  budget,
  max_price_per_session,
  max_sessions_per_day,
  date_range,
  zone_hop_penalty,
  finals_excitement,
  bronze_excitement,
  min_excitement,
  use_cost_low = FALSE,
  excluded_sports = character(0),
  required_finals_sports = character(0),
  required_bronze_sports = character(0),
  preferred_zones = character(0),
  sport_gender_selections = list(),
  zone_drive_fn = get_drive_minutes
) {

  # --- Filter pool ---
  message("[build_schedule] Starting... budget=", budget,
          " max_price=", max_price_per_session,
          " date_range=", date_range[1], " to ", date_range[2])

  pool <- sessions_df[sessions_df$date >= date_range[1] &
                       sessions_df$date <= date_range[2] &
                       !sessions_df$sport %in% excluded_sports, , drop = FALSE]

  # Per-sport gender filter: for each sport, only keep sessions whose gender
  # is in the user's selection for that sport. If no selection provided, keep all.
  if (length(sport_gender_selections) > 0 && "gender" %in% names(pool)) {
    keep_gender <- sapply(seq_len(nrow(pool)), function(i) {
      sp <- pool$sport[i]
      g  <- pool$gender[i]
      sel <- sport_gender_selections[[sp]]
      if (is.null(sel)) return(TRUE)  # no selection = keep all
      g %in% sel
    })
    pool <- pool[keep_gender, , drop = FALSE]
  }

  message("[build_schedule] Pool after date/sport/gender filter: ", nrow(pool), " rows")

  pool$user_excitement <- sapply(pool$sport, function(s) {
    if (s %in% names(excitement_scores)) excitement_scores[[s]] else 4.5
  })

  pool$cost <- if (use_cost_low) pool$est_cost_low else pool$est_cost_mid

  # Max price filter (base R)
  pool <- pool[pool$cost <= max_price_per_session, , drop = FALSE]
  message("[build_schedule] Pool after price filter: ", nrow(pool), " rows")

  # Identify required session codes (base R)
  required_codes <- character(0)
  if (length(required_finals_sports) > 0) {
    idx <- pool$sport %in% required_finals_sports & pool$session_type == "Final"
    required_codes <- c(required_codes, pool$session_code[idx])
  }
  if (length(required_bronze_sports) > 0) {
    idx <- pool$sport %in% required_bronze_sports & pool$session_type == "Bronze"
    required_codes <- c(required_codes, pool$session_code[idx])
  }
  required_codes <- unique(required_codes)

  # Min excitement filter — but always keep required sessions (base R)
  keep <- pool$user_excitement >= min_excitement | pool$session_code %in% required_codes
  pool <- pool[keep, , drop = FALSE]
  message("[build_schedule] Pool after excitement filter: ", nrow(pool), " rows")

  # --- Compute scores (base R) ---
  finals_mult <- 0.2 + (finals_excitement - 1) * (1.8 / 9)
  bronze_mult <- 0.2 + (bronze_excitement - 1) * (1.8 / 9)

  pool$type_multiplier <- ifelse(pool$session_type == "Final", finals_mult,
    ifelse(pool$session_type == "Bronze", bronze_mult,
    ifelse(pool$session_type == "Semifinal", 1 + (finals_mult - 1) * 0.4,
    ifelse(pool$session_type == "Quarterfinal", 1 + (finals_mult - 1) * 0.2,
    1.0))))
  pool$base_score <- pool$user_excitement * pool$type_multiplier
  pz <- if (is.null(preferred_zones)) character(0) else preferred_zones
  pool$zone_bonus <- ifelse(pool$zone %in% pz & length(pz) > 0, 0.5, 0)
  pool$is_required <- pool$session_code %in% required_codes

  message("[build_schedule] Scores computed. base_score range: ",
          round(min(pool$base_score), 2), " - ", round(max(pool$base_score), 2))

  # --- Overlap helper ---
  has_overlap <- function(cand_start, cand_end, sel_df) {
    if (nrow(sel_df) == 0) return(FALSE)
    any(cand_start < sel_df$end_decimal & cand_end > sel_df$start_decimal)
  }

  # Add a character date column for safe comparisons (avoids R Date == issues)
  pool$date_chr <- as.character(pool$date)

  # --- PASS 1: Required sessions ---
  # Use a list to accumulate rows, then rbind once (avoids repeated bind_rows)
  selected_list <- list()
  remaining_budget <- budget

  if (length(required_codes) > 0) {
    req_pool <- pool %>%
      filter(is_required) %>%
      arrange(desc(base_score), date, start_decimal)

    for (i in seq_len(nrow(req_pool))) {
      cand <- req_pool[i, ]
      if (cand$cost > remaining_budget) next

      # Get already-selected sessions on this day
      day_sel <- if (length(selected_list) > 0) {
        tmp <- do.call(rbind, selected_list)
        tmp[tmp$date_chr == cand$date_chr, , drop = FALSE]
      } else {
        pool[0, ]  # empty with correct types
      }

      if (nrow(day_sel) >= max_sessions_per_day) next
      if (has_overlap(cand$start_decimal, cand$end_decimal, day_sel)) next

      cand$adj_score <- cand$base_score + 100
      if (nrow(day_sel) > 0 && !cand$zone %in% unique(day_sel$zone)) {
        drive_mins <- sapply(unique(day_sel$zone), function(z) zone_drive_fn(z, cand$zone))
        cand$zone_hop <- paste0(min(drive_mins), " min")
      } else {
        cand$zone_hop <- "No"
      }
      cand$selection_reason <- "Required"
      selected_list[[length(selected_list) + 1]] <- cand
      remaining_budget <- remaining_budget - cand$cost
    }
  }

  # Consolidate pass-1 results
  if (length(selected_list) > 0) {
    selected <- do.call(rbind, selected_list)
  } else {
    selected <- pool[0, ]
    selected$adj_score <- numeric(0)
    selected$zone_hop <- character(0)
    selected$selection_reason <- character(0)
  }

  # --- PASS 2: Fill with best remaining ---
  fill_pool <- pool[!pool$session_code %in% selected$session_code, , drop = FALSE]

  day_strings <- sort(unique(fill_pool$date_chr))

  for (d_chr in day_strings) {
    day_already <- if (nrow(selected) > 0) {
      selected[selected$date_chr == d_chr, , drop = FALSE]
    } else {
      selected  # zero-row, correct types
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

      # Combine already-selected and newly-selected for this day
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
          drive_mins <- sapply(existing_zones, function(z) zone_drive_fn(z, cand$zone))
          min_drive  <- min(drive_mins)
          zone_pen   <- zone_hop_penalty * (min_drive / 15)
        }
      }

      adj <- cand$base_score + cand$zone_bonus - zone_pen
      if (adj > 0) {
        cand$adj_score <- adj
        cand$zone_hop <- if (zone_pen > 0) paste0(min_drive, " min") else "No"
        cand$selection_reason <- "Optimized"
        day_new_list[[length(day_new_list) + 1]] <- cand
        remaining_budget <- remaining_budget - cand$cost
      }
    }
    if (length(day_new_list) > 0) {
      selected <- rbind(selected, do.call(rbind, day_new_list))
    }
  }

  # --- Report failed required sessions ---
  if (length(required_codes) > 0) {
    missing <- setdiff(required_codes, selected$session_code)
    if (length(missing) > 0) {
      missed <- pool[pool$session_code %in% missing, , drop = FALSE]
      missed$adj_score <- NA_real_
      missed$zone_hop <- "N/A"
      missed$selection_reason <- "FAILED \u2014 conflict/budget"
      selected <- rbind(selected, missed)
    }
  }

  # Drop helper column and return sorted
  selected$date_chr <- NULL
  result <- selected[order(selected$date, selected$start_decimal), ]
  message("[build_schedule] DONE. Returning ", nrow(result), " sessions, ",
          "total cost: $", sum(result$cost, na.rm = TRUE))
  result
}


# ---------------------------------------------------------------------------
# UI
# ---------------------------------------------------------------------------
sport_id <- function(s) gsub("[^A-Za-z0-9]", "_", s)

# Custom CSS for polish, hover effects, transitions, Olympic branding, and collapsible sections
custom_css <- "
/* --- Collapsible section headers --- */
.collapsible-header {
  cursor: pointer;
  user-select: none;
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 6px 4px;
  border-radius: 6px;
  transition: background 0.15s ease;
}
.collapsible-header:hover {
  background: rgba(11,61,145,0.05);
}
.collapsible-header .chevron {
  transition: transform 0.25s ease;
  color: #0B3D91;
  font-size: 0.85em;
}
.collapsible-header.collapsed .chevron {
  transform: rotate(-90deg);
}
.collapsible-body {
  overflow: hidden;
  transition: max-height 0.35s ease, opacity 0.25s ease;
  max-height: 1000px;
  opacity: 1;
}
.collapsible-body.collapsed {
  max-height: 0;
  opacity: 0;
}

/* --- Sport selector chips --- */
.sport-chip {
  display: inline-block;
  padding: 5px 14px;
  margin: 3px 4px;
  border-radius: 20px;
  border: 2px solid #0B3D91;
  background: white;
  color: #0B3D91;
  font-weight: 600;
  font-size: 0.85em;
  cursor: pointer;
  transition: all 0.2s ease;
  user-select: none;
}
.sport-chip:hover {
  background: rgba(11,61,145,0.08);
  transform: translateY(-1px);
}
.sport-chip.selected {
  background: #0B3D91;
  color: white;
  box-shadow: 0 2px 8px rgba(11,61,145,0.3);
}
[data-bs-theme='dark'] .sport-chip {
  border-color: #6eb5ff;
  color: #6eb5ff;
  background: transparent;
}
[data-bs-theme='dark'] .sport-chip.selected {
  background: #6eb5ff;
  color: #1a1a2e;
}

/* --- Olympic-branded gradient accents --- */
.navbar { background: linear-gradient(135deg, #0B3D91 0%, #1A56C4 60%, #2980B9 100%) !important; }
.navbar .navbar-brand { font-weight: 700; letter-spacing: 0.5px; }

/* --- Card hover lift effect --- */
.card {
  transition: transform 0.2s ease, box-shadow 0.2s ease;
  border: none;
  border-radius: 12px;
  box-shadow: 0 2px 8px rgba(0,0,0,0.06);
}
.card:hover {
  transform: translateY(-3px);
  box-shadow: 0 8px 24px rgba(11,61,145,0.12);
}

/* --- Card headers --- */
.card-header {
  border-radius: 12px 12px 0 0 !important;
  font-weight: 600;
  letter-spacing: 0.3px;
}
.card-header.bg-primary {
  background: linear-gradient(135deg, #0B3D91 0%, #1A56C4 100%) !important;
}

/* --- Value boxes --- */
.bslib-value-box {
  border-radius: 12px !important;
  transition: transform 0.2s ease, box-shadow 0.2s ease;
  margin-bottom: 10px;
}
.bslib-value-box:hover {
  transform: translateY(-2px);
  box-shadow: 0 6px 16px rgba(0,0,0,0.1);
}

/* --- Generate button glow --- */
#generate {
  background: linear-gradient(135deg, #0B3D91, #2980B9) !important;
  border: none !important;
  border-radius: 10px !important;
  font-weight: 700;
  letter-spacing: 0.5px;
  transition: all 0.25s ease;
  box-shadow: 0 4px 12px rgba(11,61,145,0.3);
}
#generate:hover {
  transform: translateY(-2px);
  box-shadow: 0 6px 20px rgba(11,61,145,0.45);
}
#generate:active {
  transform: translateY(0px);
}

/* --- Sidebar polish --- */
.bslib-sidebar-layout > .sidebar {
  border-right: 1px solid rgba(0,0,0,0.06);
  overflow-y: auto;
}
/* Make sure selectize dropdowns in the sidebar aren't clipped */
.sidebar .selectize-dropdown {
  position: static !important;
  max-height: 200px;
  overflow-y: auto;
}
.sidebar .sidebar-title {
  font-weight: 700;
  font-size: 1.1em;
  color: #0B3D91;
}

/* --- Sport preference rows --- */
.sport-row {
  border-bottom: 1px solid #eee;
  padding: 6px 0;
  transition: background 0.15s ease;
  border-radius: 6px;
  margin: 0 -6px;
  padding-left: 6px;
  padding-right: 6px;
}
.sport-row:hover {
  background: rgba(11,61,145,0.03);
}

/* --- Slider styling --- */
.irs--shiny .irs-bar { background: #0B3D91; border-top: 1px solid #0B3D91; border-bottom: 1px solid #0B3D91; }
.irs--shiny .irs-handle { border-color: #0B3D91; }
.irs--shiny .irs-from, .irs--shiny .irs-to, .irs--shiny .irs-single { background: #0B3D91; }

/* --- Download buttons --- */
.btn-success, .btn-primary {
  border-radius: 8px !important;
  font-weight: 600;
  transition: all 0.2s ease;
}

/* --- DT table polish --- */
.dataTables_wrapper { font-size: 0.92em; }
table.dataTable thead th {
  background: #f8f9fa;
  font-weight: 700;
  border-bottom: 2px solid #0B3D91 !important;
}

/* --- Tab content spacing --- */
.tab-content { padding-top: 12px; }

/* --- Dark mode refinements --- */
[data-bs-theme='dark'] .card { box-shadow: 0 2px 8px rgba(0,0,0,0.2); }
[data-bs-theme='dark'] .card:hover { box-shadow: 0 8px 24px rgba(0,0,0,0.3); }
[data-bs-theme='dark'] .sport-row:hover { background: rgba(255,255,255,0.04); }
[data-bs-theme='dark'] table.dataTable thead th { background: #2c3034; }
[data-bs-theme='dark'] .sidebar .sidebar-title { color: #6eb5ff; }

/* --- Smooth page transitions --- */
.tab-pane { animation: fadeIn 0.3s ease; }
@keyframes fadeIn { from { opacity: 0; transform: translateY(6px); } to { opacity: 1; transform: translateY(0); } }

/* --- Alert styling --- */
.alert-warning {
  border-radius: 10px;
  border-left: 4px solid #F39C12;
}
"

ui <- page_navbar(
  id = "main_nav",
  title = tags$span(
    tags$img(
      src = "https://upload.wikimedia.org/wikipedia/en/thumb/d/d6/2028_Summer_Olympics_logo.svg/120px-2028_Summer_Olympics_logo.svg.png",
      height = "32px", style = "margin-right: 10px; vertical-align: middle;"),
    "LA28 Olympic Schedule Builder"
  ),
  theme = bs_theme(
    bootswatch = "flatly",
    base_font = font_google("Source Sans Pro"),
    heading_font = font_google("Poppins"),
    primary = "#0B3D91", success = "#27AE60",
    warning = "#F39C12", danger = "#E74C3C",
    "border-radius" = "0.75rem"
  ) |> bs_add_rules(custom_css),
  bg = "#0B3D91", inverse = TRUE,

  # Custom JS for chip toggling
  header = tags$head(tags$script(HTML("
    Shiny.addCustomMessageHandler('toggleChip', function(msg) {
      var chip = document.getElementById(msg.id);
      if (chip) {
        if (msg.selected) {
          chip.classList.add('selected');
        } else {
          chip.classList.remove('selected');
        }
      }
    });
  "))),

  # Dark mode toggle + spacing in navbar
  nav_spacer(),
  nav_item(input_dark_mode(id = "dark_mode", mode = "light")),


  # === TAB 1 ===
  nav_panel(
    "1. Tell Us What You Like", icon = icon("sliders"),
    layout_sidebar(
      sidebar = sidebar(
        width = 380, title = tags$span(icon("gear"), " Your Settings"),

        # --- Collapsible: Budget & Logistics ---
        tags$div(
          class = "collapsible-header",
          onclick = "
            this.classList.toggle('collapsed');
            this.nextElementSibling.classList.toggle('collapsed');
          ",
          tags$h5(icon("dollar-sign"), " Budget & Logistics",
                  style = "color: #0B3D91; font-weight: 700; margin: 0;"),
          tags$span(class = "chevron", icon("chevron-down"))
        ),
        tags$div(
          class = "collapsible-body",
          numericInput("budget", "How much do you want to spend total?",
                       value = 3000, min = 500, max = 20000, step = 250),
          numericInput("max_price", "Most you'd pay for a single session?",
                       value = 300, min = 25, max = 1000, step = 25),
          sliderInput("max_sessions", "How many sessions can you handle per day?",
                      min = 1, max = 3, value = 2, step = 1),
          dateRangeInput("date_range", "When are you in town?",
                         start = "2028-07-14", end = "2028-07-30",
                         min = "2028-07-10", max = "2028-07-30"),
          checkboxInput("use_low_cost",
                        "Be optimistic about ticket prices", value = FALSE)
        ),

        hr(),

        # --- Collapsible: Medal Session Excitement ---
        tags$div(
          class = "collapsible-header",
          onclick = "
            this.classList.toggle('collapsed');
            this.nextElementSibling.classList.toggle('collapsed');
          ",
          tags$h5(icon("trophy"), " Medal Session Excitement",
                  style = "color: #0B3D91; font-weight: 700; margin: 0;"),
          tags$span(class = "chevron", icon("chevron-down"))
        ),
        tags$div(
          class = "collapsible-body",
          p("Do you want to prioritize gold medal finals, or are preliminary rounds just as fun?",
            class = "text-muted", style = "font-size: 0.85em;"),
          sliderInput("finals_excitement",
                      "How much do you care about seeing finals?",
                      min = 1, max = 10, value = 8, step = 0.5,
                      ticks = FALSE),
          tags$div(
            style = "display: flex; justify-content: space-between; font-size: 0.75em; color: #888; margin-top: -12px; margin-bottom: 12px; padding: 0 4px;",
            tags$span("Prefer Prelims"),
            tags$span("Neutral"),
            tags$span("Strongly Prefer Finals")
          ),
          sliderInput("bronze_excitement",
                      "What about bronze medal matches?",
                      min = 1, max = 10, value = 5, step = 0.5,
                      ticks = FALSE),
          tags$div(
            style = "display: flex; justify-content: space-between; font-size: 0.75em; color: #888; margin-top: -12px; margin-bottom: 8px; padding: 0 4px;",
            tags$span("Skip Bronze"),
            tags$span("Neutral"),
            tags$span("Always Include")
          )
        ),

        hr(),

        # --- Collapsible: Travel & Filtering ---
        tags$div(
          class = "collapsible-header",
          onclick = "
            this.classList.toggle('collapsed');
            this.nextElementSibling.classList.toggle('collapsed');
          ",
          tags$h5(icon("route"), " Travel & Filtering",
                  style = "color: #0B3D91; font-weight: 700; margin: 0;"),
          tags$span(class = "chevron", icon("chevron-down"))
        ),
        tags$div(
          class = "collapsible-body",
          sliderInput("zone_penalty", "How do you feel about traveling between zones?",
                      min = 0, max = 5, value = 2, step = 0.5,
                      ticks = FALSE),
          tags$div(
            style = "display: flex; justify-content: space-between; font-size: 0.75em; color: #888; margin-top: -12px; margin-bottom: 12px; padding: 0 4px;",
            tags$span("I don't care"),
            tags$span("Strongly avoid")
          ),
          selectInput("preferred_zones", "Any zones you'd prefer to stay near?",
                      choices = all_zones, multiple = TRUE, selected = NULL)
        ),

        hr(),
        actionButton("generate", "Build My Schedule",
                     class = "btn-primary btn-lg w-100",
                     icon = icon("calendar-check"))
      ),

      # --- Main: 2-step sport selection ---
      tagList(
        # Step 1: Sport selector chips
        card(
          card_header(class = "bg-primary text-white",
            tags$span(icon("hand-pointer"), " Step 1: Pick Your Sports",
                      style = "font-size: 1.05em;"),
            tags$span("Click the sports you want to see",
                      style = "font-size: 0.82em; opacity: 0.85; margin-left: 8px;")
          ),
          card_body(
            style = "padding: 20px 24px;",
            p("Which sports are you excited about? Click to select the ones you care about \u2014 ",
              "anything you don't pick will be left out of your schedule entirely.",
              class = "text-muted", style = "margin-bottom: 12px;"),
            tags$div(
              style = "margin-bottom: 8px;",
              actionLink("select_all_sports", "Select all",
                         style = "font-size: 0.85em; margin-right: 12px;"),
              actionLink("deselect_all_sports", "Clear all",
                         style = "font-size: 0.85em;")
            ),
            tags$div(
              id = "sport_chips_container",
              lapply(all_sports, function(s) {
                sid <- sport_id(s)
                tags$span(
                  class = "sport-chip",
                  id = paste0("chip_", sid),
                  onclick = sprintf(
                    "var chip = document.getElementById('chip_%s');
                     chip.classList.toggle('selected');
                     var isSelected = chip.classList.contains('selected');
                     Shiny.setInputValue('sport_selected_%s', isSelected, {priority: 'event'});",
                    sid, sid),
                  s
                )
              })
            )
          )
        ),

        # Step 2: Excitement sliders for selected sports (dynamic)
        card(
          card_header(class = "bg-primary text-white",
            tags$span(icon("star"), " Step 2: Rate Your Excitement",
                      style = "font-size: 1.05em;"),
            tags$span("Fine-tune how much you want to see each sport",
                      style = "font-size: 0.82em; opacity: 0.85; margin-left: 8px;")
          ),
          card_body(
            style = "padding: 20px 24px;",
            p("Drag the sliders to tell us how excited you are about each sport (1\u201310). ",
              "You can also lock in must-see finals or bronze sessions, ",
              "and pick which events (Men's, Women's, Mixed) you want for each sport.",
              class = "text-muted", style = "margin-bottom: 16px;"),

            # Header row
            fluidRow(
              column(4, tags$b("Sport & Excitement (1\u201310)",
                               style = "font-size: 0.9em; color: #0B3D91;")),
              column(2, tags$b("Must See Finals?",
                               style = "font-size: 0.9em; color: #0B3D91;")),
              column(2, tags$b("Must See Bronze?",
                               style = "font-size: 0.9em; color: #0B3D91;")),
              column(4, tags$b("Events to Include",
                               style = "font-size: 0.9em; color: #0B3D91;")),
              style = paste0("border-bottom: 2px solid #0B3D91; ",
                             "padding-bottom: 8px; margin-bottom: 12px;")
            ),

            uiOutput("selected_sport_sliders")
          )
        )
      )
    )
  ),

  # === TAB 2 ===
  nav_panel(
    "2. Your Schedule", icon = icon("calendar"),
    layout_sidebar(
      sidebar = sidebar(
        width = 300, title = tags$span(icon("chart-pie"), " Schedule Summary"),
        uiOutput("summary_cards"),
        hr(),
        downloadButton("download_csv", "Download CSV",
                       class = "btn-success w-100 mb-2",
                       icon = icon("file-csv")),
        downloadButton("download_schedule", "Download Excel",
                       class = "btn-primary w-100",
                       icon = icon("file-excel"))
      ),
      tagList(
        uiOutput("required_warnings"),
        card(
          card_header(class = "bg-primary text-white",
                      tags$span(icon("calendar-check"),
                                " Your Optimized Schedule")),
          card_body(
            style = "padding: 16px;",
            DTOutput("schedule_table")
          )
        )
      )
    )
  ),

  # === TAB 3 ===
  nav_panel(
    "3. Visualize", icon = icon("chart-bar"),
    div(style = "padding: 8px;",
      layout_column_wrap(
        width = 1/2, heights_equal = "row",
        card(card_header(tags$span(icon("coins"), " Spending by Sport")),
             card_body(style = "padding: 12px;",
                       plotOutput("plot_cost_sport", height = "380px"))),
        card(card_header(tags$span(icon("calendar-day"), " Sessions by Day")),
             card_body(style = "padding: 12px;",
                       plotOutput("plot_sessions_day", height = "380px"))),
        card(card_header(tags$span(icon("map-marker-alt"), " Zone Distribution")),
             card_body(style = "padding: 12px;",
                       plotOutput("plot_zones", height = "380px"))),
        card(card_header(tags$span(icon("bolt"), " Excitement vs Cost")),
             card_body(style = "padding: 12px;",
                       plotOutput("plot_excitement_cost", height = "380px")))
      )
    )
  ),

  # === TAB 4 ===
  nav_panel(
    "4. Browse Sessions", icon = icon("database"),
    card(
      card_header(class = "bg-primary text-white",
                  tags$span(icon("table"),
                            paste0(" All Available Sessions (", nrow(sessions), " total)"))),
      card_body(
        style = "padding: 16px;",
        p("Here's everything that's happening at the Games. Search, filter, and explore to your heart's content.",
          class = "text-muted", style = "margin-bottom: 12px;"),
        DTOutput("all_sessions_table")
      )
    )
  ),

  # === TAB 5 ===
  nav_panel(
    "About", icon = icon("info-circle"),
    div(style = "max-width: 800px; margin: 0 auto;",
      card(card_body(
        style = "padding: 28px 32px;",
        tags$h3("How Does This Work?",
                style = "color: #0B3D91; font-weight: 700; margin-bottom: 16px;"),
        p("Behind the scenes, we use a smart scoring system to build the best schedule for you. Here's the gist:"),
        tags$ol(
          style = "line-height: 1.7;",
          tags$li(tags$b("We score every session: "),
            "Your excitement rating gets multiplied by how important the session type is ",
            "(finals get a boost if you love them, prelims stay neutral). ",
            "Semifinals get 40% of the finals boost, quarterfinals get 20%."),
          tags$li(tags$b("Your must-sees go first: "),
            "Any sport where you checked \u2018Must See Finals\u2019 or \u2018Must See Bronze\u2019 ",
            "gets reserved before anything else. If one can't fit due to timing or budget, ",
            "we'll let you know."),
          tags$li(tags$b("Then we fill in the rest: "),
            "Each day, we pick the highest-scoring sessions that don't overlap ",
            "and still fit your budget."),
          tags$li(tags$b("We keep travel in mind: "),
            "Staying in the same zone is free. Hopping to a different one costs points based on ",
            "actual drive time \u2014 a 15-min drive is a small penalty, a 45-min drive is a big one. ",
            "How much that matters depends on your travel preference slider."),
          tags$li(tags$b("Price caps keep things affordable: "),
            "Any session above your per-ticket max gets filtered out before scoring, ",
            "so pricey finals won't eat your whole budget.")
        ),
        hr(style = "margin: 20px 0;"),
        tags$h4("Where's the Data From?",
                style = "color: #0B3D91; font-weight: 700;"),
        p("LA28 Olympic Competition Schedule v3.0 (March 16, 2026). ",
          "All times are Pacific. Things could change. ",
          "Ticket prices are ballpark estimates based on what Paris 2024 looked like."),
        hr(style = "margin: 20px 0;"),
        p(tags$em("Not affiliated with the IOC or LA28."), class = "text-muted")
      ))
    )
  )
)


# ---------------------------------------------------------------------------
# SERVER
# ---------------------------------------------------------------------------
server <- function(input, output, session) {
  message("[SERVER] Server function started OK")

  # --- Track which sports are selected via chips ---
  selected_sports <- reactiveVal(character(0))

  # Observe each sport's chip toggle
  lapply(all_sports, function(s) {
    sid <- sport_id(s)
    observeEvent(input[[paste0("sport_selected_", sid)]], {
      is_sel <- input[[paste0("sport_selected_", sid)]]
      current <- selected_sports()
      if (isTRUE(is_sel) && !s %in% current) {
        selected_sports(sort(c(current, s)))
      } else if (!isTRUE(is_sel) && s %in% current) {
        selected_sports(setdiff(current, s))
      }
    }, ignoreInit = TRUE)
  })

  # Select all / Deselect all
  observeEvent(input$select_all_sports, {
    selected_sports(all_sports)
    for (s in all_sports) {
      sid <- sport_id(s)
      session$sendCustomMessage("toggleChip", list(id = paste0("chip_", sid), selected = TRUE))
    }
  })
  observeEvent(input$deselect_all_sports, {
    selected_sports(character(0))
    for (s in all_sports) {
      sid <- sport_id(s)
      session$sendCustomMessage("toggleChip", list(id = paste0("chip_", sid), selected = FALSE))
    }
  })

  # --- Dynamic UI: render sliders only for selected sports ---
  output$selected_sport_sliders <- renderUI({
    sel <- selected_sports()
    if (length(sel) == 0) {
      return(p("Pick some sports above and they'll appear here for fine-tuning.",
               class = "text-muted", style = "font-style: italic; padding: 20px 0;"))
    }

    lapply(sel, function(s) {
      sid <- sport_id(s)
      def <- as.numeric(default_scores[s])
      if (is.na(def)) def <- 4.5
      has_f <- s %in% sports_with_finals
      has_b <- s %in% sports_with_bronze
      sport_genders <- genders_by_sport[[s]]

      # Build gender choices with friendly labels
      gender_choices <- c()
      if ("Men" %in% sport_genders) gender_choices <- c(gender_choices, c("Men's" = "Men"))
      if ("Women" %in% sport_genders) gender_choices <- c(gender_choices, c("Women's" = "Women"))
      if ("Mixed" %in% sport_genders) gender_choices <- c(gender_choices, c("Mixed" = "Mixed"))

      fluidRow(
        class = "sport-row",
        column(4,
          sliderInput(paste0("exc_", sid), label = s,
                      min = 1, max = 10, value = def,
                      step = 0.5, ticks = FALSE, width = "100%")
        ),
        column(2,
          if (has_f) {
            checkboxInput(paste0("req_final_", sid),
                          label = "Must see", value = FALSE)
          } else {
            tags$span("None",
                      class = "text-muted",
                      style = "font-size: 0.78em; font-style: italic;")
          }
        ),
        column(2,
          if (has_b) {
            checkboxInput(paste0("req_bronze_", sid),
                          label = "Must see", value = FALSE)
          } else {
            tags$span("\u2014", class = "text-muted",
                      style = "font-size: 0.78em;")
          }
        ),
        column(4,
          if (length(gender_choices) > 1) {
            checkboxGroupInput(paste0("gender_", sid), label = NULL,
                               choices = gender_choices,
                               selected = unname(gender_choices),
                               inline = TRUE)
          } else {
            tags$span(paste0(names(gender_choices), " only"),
                      class = "text-muted",
                      style = "font-size: 0.82em; font-style: italic; padding-top: 8px; display: inline-block;")
          }
        )
      )
    })
  })

  get_excitement_scores <- reactive({
    sel <- selected_sports()
    scores <- setNames(numeric(length(sel)), sel)
    for (s in sel) {
      val <- input[[ paste0("exc_", sport_id(s)) ]]
      scores[s] <- if (!is.null(val)) val else 4.5
    }
    scores
  })

  get_excluded_sports <- reactive({
    setdiff(all_sports, selected_sports())
  })

  get_sport_gender_selections <- reactive({
    sel <- selected_sports()
    genders <- list()
    for (s in sel) {
      sid <- sport_id(s)
      val <- input[[ paste0("gender_", sid) ]]
      if (!is.null(val)) {
        genders[[s]] <- val
      } else {
        # Sport has only one gender option — include everything available
        genders[[s]] <- genders_by_sport[[s]]
      }
    }
    genders
  })

  get_required_finals <- reactive({
    sel <- selected_sports()
    out <- character(0)
    for (s in intersect(sel, sports_with_finals)) {
      val <- input[[ paste0("req_final_", sport_id(s)) ]]
      if (!is.null(val) && val) out <- c(out, s)
    }
    out
  })

  get_required_bronze <- reactive({
    sel <- selected_sports()
    out <- character(0)
    for (s in intersect(sel, sports_with_bronze)) {
      val <- input[[ paste0("req_bronze_", sport_id(s)) ]]
      if (!is.null(val) && val) out <- c(out, s)
    }
    out
  })

  # Use reactiveVal + observeEvent instead of eventReactive.

  # eventReactive is LAZY — it only computes when an output reads it.
  # Since all consuming outputs live on Tab 2/3 (not visible on Tab 1),
  # the schedule never gets built. observeEvent is EAGER — it runs
  # immediately when the button is clicked, regardless of which tab is active.
  schedule_data <- reactiveVal(NULL)

  observeEvent(input$generate, {
    message("[SERVER] Generate button clicked! input$generate = ", input$generate)
    message("[SERVER] input$budget = ", input$budget,
            ", input$max_price = ", input$max_price,
            ", input$date_range = ", paste(input$date_range, collapse = " to "))

    progress <- shiny::Progress$new(session, min = 0, max = 1)
    progress$set(message = "Building your schedule...", value = 0.3)
    on.exit(progress$close())

    tryCatch({
      result <- build_schedule(
        sessions_df           = sessions,
        excitement_scores     = get_excitement_scores(),
        budget                = input$budget,
        max_price_per_session = input$max_price,
        max_sessions_per_day  = input$max_sessions,
        date_range            = input$date_range,
        zone_hop_penalty      = input$zone_penalty,
        finals_excitement     = input$finals_excitement,
        bronze_excitement     = input$bronze_excitement,
        min_excitement        = 1,
        use_cost_low          = input$use_low_cost,
        excluded_sports       = get_excluded_sports(),
        required_finals_sports = get_required_finals(),
        required_bronze_sports = get_required_bronze(),
        preferred_zones       = input$preferred_zones,
        sport_gender_selections = get_sport_gender_selections()
      )
      progress$set(message = "Done!", value = 1)
      schedule_data(result)

      # Auto-switch to "Your Schedule" tab
      nav_select("main_nav", selected = "2. Your Schedule")

      showNotification(
        paste0("You're all set! ", nrow(result), " sessions lined up for you."),
        type = "message", duration = 5
      )
    }, error = function(e) {
      msg <- paste("Something went wrong building your schedule:", conditionMessage(e))
      message("[ERROR] ", msg)
      showNotification(msg, type = "error", duration = 15)
      schedule_data(NULL)
    })
  }, ignoreInit = TRUE)

  # --- Warnings for failed required sessions ---
  output$required_warnings <- renderUI({
    sched <- schedule_data()
    if (is.null(sched) || nrow(sched) == 0) return(NULL)

    failed <- sched %>%
      filter(grepl("FAILED", selection_reason, fixed = TRUE))
    if (nrow(failed) == 0) return(NULL)

    tags$div(
      class = "alert alert-warning", role = "alert",
      icon("exclamation-triangle"),
      tags$b(" Heads up \u2014 we couldn't fit some of your must-see sessions:"),
      tags$ul(
        lapply(seq_len(nrow(failed)), function(i) {
          r <- failed[i, ]
          tags$li(paste0(
            r$sport, " \u2014 ", r$session_type, " (", r$session_code,
            ", ", r$day_label, " ", r$start_time, "\u2013", r$end_time,
            ", $", r$cost, ")"))
        })
      ),
      p("You could try bumping up your budget, raising the per-ticket max, or being a little less picky about must-sees.",
        class = "text-muted mb-0", style = "font-size: 0.85em;")
    )
  })

  # --- Summary cards ---
  output$summary_cards <- renderUI({
    sched <- schedule_data()
    if (is.null(sched) || nrow(sched) == 0) {
      return(p("Hit 'Build My Schedule' to get started!", class = "text-muted"))
    }

    good <- sched %>%
      filter(!grepl("FAILED", selection_reason, fixed = TRUE))
    total_cost <- sum(good$cost, na.rm = TRUE)

    tagList(
      value_box("Total Cost",
        paste0("$", format(total_cost, big.mark = ",")),
        theme = if (total_cost <= input$budget) "success" else "danger",
        showcase = icon("dollar-sign")),
      value_box("Sessions", nrow(good),
        theme = "primary", showcase = icon("ticket")),
      value_box("Days", length(unique(good$date)),
        theme = "info", showcase = icon("calendar")),
      value_box("Gold Medal", sum(good$is_gold_session, na.rm = TRUE),
        theme = "warning", showcase = icon("medal")),
      value_box("Bronze Medal", sum(good$is_bronze_session, na.rm = TRUE),
        theme = "secondary", showcase = icon("award")),
      value_box("Required", sum(good$selection_reason == "Required", na.rm = TRUE),
        theme = "info", showcase = icon("lock")),
      value_box("Zone Hops", sum(good$zone_hop != "No", na.rm = TRUE),
        theme = "secondary", showcase = icon("car")),
      value_box("Sports", length(unique(good$sport)),
        theme = "info", showcase = icon("running")),
      value_box("Avg Excitement",
        round(mean(good$user_excitement, na.rm = TRUE), 2),
        theme = "primary", showcase = icon("fire"))
    )
  })

  # --- Schedule table ---
  output$schedule_table <- renderDT({
    sched <- schedule_data()
    if (is.null(sched) || nrow(sched) == 0) return(NULL)

    display <- sched %>% transmute(
      Date = day_label,
      Time = paste(start_time, "-", end_time),
      Sport = sport,
      Event = description,
      Gender = gender,
      Venue = venue,
      Zone = zone,
      Type = session_type,
      Code = session_code,
      Excitement = user_excitement,
      Cost = paste0("$", cost),
      `Zone Hop` = zone_hop,
      Reason = selection_reason
    )

    datatable(display,
      options = list(pageLength = 50, dom = "frtip", scrollX = TRUE,
        columnDefs = list(
          list(width = "180px", targets = 3),
          list(width = "110px", targets = 4))),
      rownames = FALSE, filter = "top"
    ) %>%
      formatStyle("Type",
        backgroundColor = styleEqual(
          c("Final","Bronze","Semifinal","Quarterfinal","Preliminary"),
          c("#FFD700","#CD7F32","#C0C0C0","#E8E8E8","#FFFFFF")),
        fontWeight = styleEqual(c("Final","Bronze"), c("bold","bold"))
      ) %>%
      formatStyle("Zone Hop",
        color = JS("function(value) { return value === 'No' ? '#27AE60' : value === 'N/A' ? '#999' : '#E74C3C'; }"),
        fontWeight = JS("function(value) { return (value !== 'No' && value !== 'N/A') ? 'bold' : 'normal'; }")
      ) %>%
      formatStyle("Reason",
        color = styleEqual(
          c("Required","Optimized","FAILED \u2014 conflict/budget"),
          c("#0B3D91","#666","#E74C3C")),
        fontWeight = styleEqual(
          c("Required","FAILED \u2014 conflict/budget"), c("bold","bold"))
      )
  })

  # --- Plots (filter out FAILED rows) ---
  good_sched <- reactive({
    sched <- schedule_data()
    if (is.null(sched) || nrow(sched) == 0) return(NULL)
    sched %>% filter(!grepl("FAILED", selection_reason, fixed = TRUE))
  })

  # --- Custom ggplot2 theme for consistent, polished charts ---
  theme_la28 <- function(base_size = 14) {
    theme_minimal(base_family = "sans", base_size = base_size) %+replace%
    theme(
      plot.title = element_text(face = "bold", size = base_size + 2,
                                color = "#0B3D91", margin = margin(b = 12)),
      plot.subtitle = element_text(color = "#666", size = base_size - 1,
                                   margin = margin(b = 10)),
      axis.title = element_text(face = "bold", color = "#444", size = base_size - 1),
      axis.text = element_text(color = "#555"),
      panel.grid.major = element_line(color = "#e8e8e8", linewidth = 0.4),
      panel.grid.minor = element_blank(),
      legend.position = "bottom",
      legend.text = element_text(size = base_size - 2),
      legend.title = element_text(face = "bold", size = base_size - 1),
      plot.margin = margin(16, 16, 12, 12)
    )
  }

  # Olympic medal palette for session types
  medal_palette <- c(
    "Final" = "#FFD700", "Bronze" = "#CD7F32", "Semifinal" = "#A0A0A0",
    "Quarterfinal" = "#5DADE2", "Preliminary" = "#2E86C1"
  )

  output$plot_cost_sport <- renderPlot({
    df <- good_sched(); if (is.null(df)) return(NULL)
    df %>%
      group_by(sport) %>%
      summarise(total = sum(cost), .groups = "drop") %>%
      arrange(desc(total)) %>%
      mutate(sport = factor(sport, levels = sport)) %>%
      ggplot(aes(x = sport, y = total, fill = total)) +
      geom_col(width = 0.75, show.legend = FALSE) +
      scale_fill_gradient(low = "#5DADE2", high = "#0B3D91") +
      coord_flip() +
      labs(x = NULL, y = "Total Estimated Cost ($)") +
      theme_la28()
  })

  output$plot_sessions_day <- renderPlot({
    df <- good_sched(); if (is.null(df)) return(NULL)
    df %>%
      mutate(day_label = factor(day_label,
        levels = unique(day_label[order(date)]))) %>%
      ggplot(aes(x = day_label, fill = session_type)) +
      geom_bar(width = 0.7) +
      scale_fill_manual(values = medal_palette) +
      labs(x = NULL, y = "Sessions", fill = "Type") +
      theme_la28() +
      theme(axis.text.x = element_text(angle = 45, hjust = 1, size = 10))
  })

  output$plot_zones <- renderPlot({
    df <- good_sched(); if (is.null(df)) return(NULL)
    df %>%
      count(zone) %>% arrange(desc(n)) %>%
      mutate(zone = factor(zone, levels = zone)) %>%
      ggplot(aes(x = zone, y = n, fill = n)) +
      geom_col(width = 0.75, show.legend = FALSE) +
      scale_fill_gradient(low = "#85C1E9", high = "#0B3D91") +
      coord_flip() + labs(x = NULL, y = "Number of Sessions") +
      theme_la28()
  })

  output$plot_excitement_cost <- renderPlot({
    df <- good_sched(); if (is.null(df)) return(NULL)
    ggplot(df, aes(x = cost, y = user_excitement,
                   color = session_type, size = duration_hrs)) +
      geom_point(alpha = 0.75, stroke = 0.5) +
      scale_color_manual(values = medal_palette) +
      scale_size_continuous(range = c(3, 10)) +
      labs(x = "Estimated Cost ($)", y = "Excitement Score",
           color = "Type", size = "Duration (hrs)") +
      theme_la28()
  })

  # --- Browse all sessions ---
  output$all_sessions_table <- renderDT({
    sessions %>% transmute(
      Date = day_label, `Games Day` = games_day,
      Time = paste(start_time, "-", end_time),
      Sport = sport, Event = description, Gender = gender,
      Venue = venue, Zone = zone, Type = session_type,
      Code = session_code, `Def. Exc.` = default_excitement,
      `Cost Low` = paste0("$", est_cost_low),
      `Cost Mid` = paste0("$", est_cost_mid),
      `Cost High` = paste0("$", est_cost_high)
    ) %>%
      datatable(options = list(pageLength = 25, scrollX = TRUE),
                rownames = FALSE, filter = "top")
  })

  # --- Downloads ---
  output$download_csv <- downloadHandler(
    filename = function() paste0("LA28_Schedule_", Sys.Date(), ".csv"),
    content = function(file) {
      schedule_data() %>%
        select(date, start_time, end_time, sport, description, gender, venue, zone,
               session_type, session_code, user_excitement, cost, zone_hop,
               selection_reason) %>%
        write.csv(file, row.names = FALSE)
    }
  )

  output$download_schedule <- downloadHandler(
    filename = function() paste0("LA28_Schedule_", Sys.Date(), ".xlsx"),
    content = function(file) {
      out <- schedule_data() %>%
        select(date, start_time, end_time, sport, description, gender, venue, zone,
               session_type, session_code, user_excitement, cost, zone_hop,
               selection_reason)
      if (requireNamespace("openxlsx", quietly = TRUE)) {
        openxlsx::write.xlsx(out, file)
      } else {
        write.csv(out, file, row.names = FALSE)
      }
    }
  )
}

shinyApp(ui = ui, server = server)
