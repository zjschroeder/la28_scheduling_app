# LA28 Olympic Schedule Builder — Shiny App

An interactive R Shiny application that helps users build their personalized 
schedule for the Los Angeles 2028 Olympic Games.

## Features

- **Sport Excitement Sliders**: Rate every Olympic sport from 1-10 to reflect your personal preferences
- **Budget Optimizer**: Set a total ticket budget and the algorithm maximizes value within it
- **Zone-Efficiency Engine**: Minimizes cross-venue travel across LA's sprawling Olympic footprint
- **Finals vs Prelims Weighting**: Adjustable multiplier to prioritize gold medal sessions
- **Interactive Schedule Table**: Sortable, filterable, color-coded by session type
- **Visualizations**: Spending by sport, sessions by day, zone distribution, excitement vs cost
- **Session Browser**: Search and filter all 251 sessions in the complete database
- **CSV/Excel Export**: Download your optimized schedule

## How the Algorithm Works

The optimizer uses a **greedy weighted-scoring approach** with zone-cohesion bonuses:

1. **Score each session**: `user_excitement × session_type_multiplier + zone_bonus`
   - Finals get a user-adjustable multiplier (default 1.5×)
   - Semifinals: 50% of bonus, Quarterfinals: 30%, Prelims: 1.0×
   - Sessions in preferred zones get a +0.5 bonus

2. **Day-by-day greedy selection**: For each day, pick the highest-scoring 
   non-overlapping sessions that fit the remaining budget

3. **Zone cohesion**: If you've already selected a session in Zone A for a given 
   day, adding another session in Zone A is free, but adding one in Zone B incurs 
   a configurable penalty (discouraging cross-city travel)

4. **Budget tracking**: Running budget decreases with each selection

## Quick Start

### Prerequisites

```r
install.packages(c("shiny", "DT", "dplyr", "tidyr", "lubridate", "ggplot2", "bslib"))
# Optional for Excel export:
install.packages("openxlsx")
```

### Run Locally

```r
# Clone or download this folder, then:
shiny::runApp("la28_shiny_app")
```

### Deploy to shinyapps.io

```r
# Install rsconnect if needed
install.packages("rsconnect")

# Configure your account (one-time)
rsconnect::setAccountInfo(
  name   = "your-account",
  token  = "your-token",
  secret = "your-secret"
)

# Deploy
rsconnect::deployApp("la28_shiny_app")
```

### Deploy with Docker

```dockerfile
FROM rocker/shiny:4.3.0
RUN install2.r shiny DT dplyr tidyr lubridate ggplot2 bslib openxlsx
COPY la28_shiny_app /srv/shiny-server/la28
EXPOSE 3838
CMD ["/usr/bin/shiny-server"]
```

## Project Structure

```
la28_shiny_app/
├── app.R                  # Main Shiny application (UI + server + optimizer)
├── sessions_data.csv      # 251 Olympic sessions with metadata
├── zone_distances.csv     # Drive-time matrix between venue zones
├── build_sessions_data.py # Script that generated the CSVs (for reference)
└── README.md              # This file
```

## Data Sources

- **Session data**: Extracted from the official LA28 Olympic Competition Schedule 
  Version 3.0 (as of March 16, 2026)
- **Cost estimates**: Approximations based on Paris 2024 Olympic ticket price ranges
- **Zone distances**: Approximate drive times between LA-area venue clusters
- All times are Pacific Time (PT).

## License

Not affiliated with... anybody
