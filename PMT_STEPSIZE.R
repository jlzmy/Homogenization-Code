# 加载必要的包
source("/root/RHtestsV4_20190301.r")


# Read station
stations <- readLines("/mnt/d/meteorological_date/homo_n/pmt_com_station.txt")
total_stations <- length(stations)

# Set
input_dir <- "/mnt/f/review/Q1/(c)/mCs/8"
output_dir <- "/mnt/f/review/Q2/(c)/re/8"
raw_dir <- "/mnt/d/meteorological_date/homo_n/msws/8"
r_dir <- "/mnt/d/meteorological_date/homo_n/hom_mgws/8"
# Create output directory if needed
if (!dir.exists(output_dir)) {
  dir.create(output_dir, recursive = TRUE)
}

# Process all stations
cat("\n=================================================\n")
cat("Starting processing of", total_stations, "stations\n")
cat("=================================================\n\n")

for (i in 1:total_stations) {
  station_id <- stations[i]
  
  # Create header for station processing
  cat("=================================================\n")
  cat("Processing station:", station_id, paste0("(", i, "/", total_stations, ")\n"))
  cat("=================================================\n")
  
  # Construct file paths
  mCs_file <- file.path(input_dir, paste0("pmt8_", station_id, "_mCs.txt"))
  bseries_file <- file.path(raw_dir, paste0("sws8", station_id, ".txt"))
  rseries_file <- file.path(r_dir, paste0("gws8", station_id, ".txt"))
  output_prefix <- file.path(output_dir, paste0("pmt8_", station_id))
  
  # Check if files exist
  if (!file.exists(mCs_file)) {
    cat("!! WARNING: mCs file not found -", mCs_file, "\n")
    next
  }
  if (!file.exists(bseries_file)) {
    cat("!! WARNING: Bseries file not found -", bseries_file, "\n")
    next
  }
  if (!file.exists(rseries_file)) {
    cat("!! WARNING: Rseries file not found -", rseries_file, "\n")
    next
  }
  
  # Print file paths for verification
  cat("Bseries path:", bseries_file, "\n")
  cat("Rseries path:", rseries_file, "\n")
  cat("mCs file:", mCs_file, "\n")
  cat("Output prefix:", output_prefix, "\n\n")
  
  # Execute StepSize.wRef
  tryCatch({
    start_time <- Sys.time()
    StepSize.wRef(
      Bseries = bseries_file,
      Rseries = rseries_file,
      MissingValueCode = "-999.0000",
      p.lev = 0.99,
      Iadj = 10000,
      Mq = 2,
      Ny4a = 0,
      InCs = mCs_file,
      output = output_prefix
    )
    end_time <- Sys.time()
    duration <- round(as.numeric(difftime(end_time, start_time, units = "secs")), 1)
    cat("SUCCESS: Processed station", station_id, "in", duration, "seconds\n")
  }, error = function(e) {
    cat("!! ERROR processing station", station_id, ":", e$message, "\n")
  })
  
  cat("\n")  # Add space between stations
}

# Final summary
cat("\n=================================================\n")
cat("Processing completed for", total_stations, "stations\n")
cat("Output directory:", output_dir, "\n")
cat("=================================================\n")