# =============================================================================
# RHtestsV4 PMF StepSize — 多核并行版本（WSL / Linux）
# =============================================================================

source("/root/RHtestsV4_20190301.r")
library(parallel)

# 输入、输出路径
input_dir <-"/mnt/e/review/Q2_corr/t_3_20_2000/08_1no_mCs/2"
raw_dir   <-"/mnt/e/review/Q2_corr/raw_sws_nor/20"
station_file <-  "/mnt/e/review/Q2_corr/t_3_20_2000/pmf.txt"
output_dir <- "/mnt/e/review/Q2_corr/t_3_20_2000/09_re/2"

if (!dir.exists(output_dir)) {
  dir.create(output_dir, recursive = TRUE)
}
if (!dir.exists(output_dir)) {
  stop("无法创建输出目录：", output_dir)
}

# 读取站点，去除空行和重复项，避免同一站点并行写入相同文件
stations <- trimws(readLines(station_file, warn = FALSE))
stations <- unique(stations[nzchar(stations)])
total_stations <- length(stations)

if (total_stations == 0L) {
  stop("站点列表为空：", station_file)
}

# 并行进程数：检测到的核心数减 6，至少为 1，不超过站点数量
detected_cores <- detectCores()
available_cores <- if (is.na(detected_cores)) 1L else detected_cores
ncore <- min(total_stations, max(1L, available_cores - 3L))

cat("\n=================================================\n")
cat("Total stations:", total_stations, "\n")
cat("detectCores =", detected_cores, "; using ncore =", ncore, "\n")
cat("Starting parallel PMF StepSize processing\n")
cat("=================================================\n\n")

# 单站点处理函数
process_one <- function(station_id) {
  start_time <- Sys.time()
  
  mCs_file <- file.path(input_dir, paste0("pmf_", station_id, "_mCs.txt"))
  bseries_file <- file.path(raw_dir, paste0(station_id, ".txt"))
  output_prefix <- file.path(output_dir, paste0("pmf_", station_id))
  
  # 统一返回格式
  make_result <- function(ok, msg) {
    data.frame(
      station_id = station_id,
      ok = ok,
      msg = msg,
      duration_sec = round(
        as.numeric(difftime(Sys.time(), start_time, units = "secs")),
        1
      ),
      stringsAsFactors = FALSE
    )
  }
  
  tryCatch({
    if (!file.exists(mCs_file)) {
      return(make_result(FALSE, paste("mCs file not found:", mCs_file)))
    }
    
    if (!file.exists(bseries_file)) {
      return(make_result(
        FALSE, paste("Input series file not found:", bseries_file)
      ))
    }
    
    cat(sprintf("[START] Station: %s\n", station_id))
    
    StepSize(
      InSeries = bseries_file,
      MissingValueCode = "-999.00",
      Iadj = 10000,
      p.lev = 0.95,
      Mq = 10,
      Ny4a = 0,
      InCs = mCs_file,
      output = output_prefix
    )
    
    result <- make_result(TRUE, "success")
    
    cat(sprintf(
      "[SUCCESS] Station: %s; time: %.1f seconds\n",
      station_id, result$duration_sec
    ))
    
    result
  }, error = function(e) {
    msg <- conditionMessage(e)
    cat(sprintf("[ERROR] Station: %s; %s\n", station_id, msg))
    make_result(FALSE, msg)
  })
}

# 并行执行
batch_start <- Sys.time()

ans <- mclapply(
  stations,
  process_one,
  mc.cores = ncore,
  mc.preschedule = FALSE
)

# 兜底记录进程异常退出等未正常返回的情况
ans <- lapply(seq_along(ans), function(i) {
  result <- ans[[i]]
  
  if (is.data.frame(result)) {
    return(result)
  }
  
  msg <- if (inherits(result, "try-error")) {
    as.character(result)
  } else {
    "Worker did not return a result; check logs and memory usage"
  }
  
  data.frame(
    station_id = stations[i],
    ok = FALSE,
    msg = msg,
    duration_sec = NA_real_,
    stringsAsFactors = FALSE
  )
})

# 保存汇总
res_df <- do.call(rbind, ans)
summary_file <- file.path(output_dir, "pmf_stepsize_parallel_summary.csv")
write.csv(res_df, summary_file, row.names = FALSE)

batch_duration <- round(
  as.numeric(difftime(Sys.time(), batch_start, units = "secs")),
  1
)

cat("\n=================================================\n")
cat("Processing completed\n")
cat("Total stations:", total_stations, "\n")
cat("Success:", sum(res_df$ok), "\n")
cat("Failed or missing files:", sum(!res_df$ok), "\n")
cat("Total elapsed time:", batch_duration, "seconds\n")
cat("Output directory:", output_dir, "\n")
cat("Summary saved to:", summary_file, "\n")
cat("=================================================\n")