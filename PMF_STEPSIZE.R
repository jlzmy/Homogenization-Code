source("/root/RHtestsV4_20190301.r")

stations <- readLines("/mnt/d/meteorological_date/homo_n/xi/mCs_new/2/pmf_stations.txt")
total_stations <- length(stations)

# Set input and output 

raw_dir <- "/mnt/d/meteorological_date/homo_n/msws/2"  # for input series (InSeries)

input_dir <- "/mnt/d/meteorological_date/homo_n/xi/mCs_new/2"
output_dir <- "/mnt/d/meteorological_date/homo_n/xi/out_put_1/2"
# Create output directory if needed 
if (!dir.exists(output_dir)) {
  dir.create(output_dir, recursive = TRUE)
}

# Process all stations
cat("\n=================================================\n")
cat("Starting processing of", total_stations, "stations for PMF StepSize\n")
cat("=================================================\n\n")

for (i in 1:total_stations) {
  station_id <- stations[i]
  
  cat("=================================================\n")
  cat("Processing station:", station_id, paste0("(", i, "/", total_stations, ")\n"))
  cat("=================================================\n")
  
  # Construct file paths
  mCs_file <- file.path(input_dir, paste0("pmf2_", station_id, "_mCs.txt"))
  bseries_file <- file.path(raw_dir, paste0("sws2", station_id, ".txt"))  # this is now InSeries
  output_prefix <- file.path(output_dir, paste0("pmf2_", station_id))  # new prefix for PMF
  
  # Check if files exist
  if (!file.exists(mCs_file)) {
    cat("!! WARNING: mCs file not found -", mCs_file, "\n")
    next
  }
  if (!file.exists(bseries_file)) {
    cat("!! WARNING: Input series file not found -", bseries_file, "\n")
    next
  }
  
  # Print file paths for verification
  cat("Input series path:", bseries_file, "\n")
  cat("mCs file:", mCs_file, "\n")
  cat("Output prefix:", output_prefix, "\n\n")
  
  # Execute StepSize for PMF
  tryCatch({
    start_time <- Sys.time()
    StepSize(
      InSeries = bseries_file,
      MissingValueCode = "-999.0000",
      Iadj = 10000,
      p.lev = 0.90,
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