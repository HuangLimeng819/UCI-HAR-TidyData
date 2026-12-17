#!/usr/bin/env Rscript

# Getting and Cleaning Data Course Project
# UCI Human Activity Recognition Using Smartphones (UCI HAR) tidy-data pipeline
#
# Run from any directory with:
#   Rscript run_analysis.R
#
# The script uses only base R. It first looks for the extracted UCI HAR files in
# the project's data/raw directory or in the current working directory (either
# directly as "UCI HAR Dataset" or under data/raw). If none are complete, it
# downloads and verifies the official archive before extracting the files.
# It writes three files beside this script:
#   tidy_data.txt        one row per subject-activity pair (mean of each feature)
#   tidy_merged_data.txt one row per original 2.56-second window
#   feature_mapping.csv  original feature index/name -> descriptive variable name

options(stringsAsFactors = FALSE, warn = 1)

# Locate this script so the pipeline works regardless of the current directory.
find_script_dir <- function() {
  command_line <- commandArgs(trailingOnly = FALSE)
  file_argument <- grep("^--file=", command_line, value = TRUE)

  if (length(file_argument) > 0L) {
    script_path <- sub("^--file=", "", file_argument[[1L]])
    return(dirname(normalizePath(script_path, winslash = "/", mustWork = TRUE)))
  }

  frames <- sys.frames()
  if (length(frames) > 0L && !is.null(frames[[1L]]$ofile)) {
    return(dirname(normalizePath(frames[[1L]]$ofile,
                                 winslash = "/", mustWork = TRUE)))
  }

  normalizePath(getwd(), winslash = "/", mustWork = TRUE)
}

project_dir <- find_script_dir()
working_dir <- normalizePath(getwd(), winslash = "/", mustWork = TRUE)
raw_dir <- file.path(project_dir, "data", "raw")
dataset_dir <- file.path(raw_dir, "UCI HAR Dataset")
archive_path <- file.path(raw_dir, "UCI-HAR-Dataset.zip")
archive_url <- paste0(
  "https://d396qusza40orc.cloudfront.net/",
  "getdata%2Fprojectfiles%2FUCI%20HAR%20Dataset.zip"
)
# MD5 of the official CloudFront archive; also its S3 ETag.
archive_md5 <- "d29710c9530a31f303801b6bc34bd895"

required_inputs <- c(
  "features.txt",
  "activity_labels.txt",
  file.path("train", c("X_train.txt", "y_train.txt", "subject_train.txt")),
  file.path("test", c("X_test.txt", "y_test.txt", "subject_test.txt"))
)

ensure_input_data <- function() {
  # Prefer a complete local copy. Besides the project's data/raw location, this
  # accepts the usual layout used by reviewers: an extracted "UCI HAR Dataset"
  # folder in the current working directory.
  candidate_dirs <- unique(c(
    file.path(project_dir, "data", "raw", "UCI HAR Dataset"),
    file.path(project_dir, "UCI HAR Dataset"),
    file.path(working_dir, "UCI HAR Dataset"),
    file.path(working_dir, "data", "raw", "UCI HAR Dataset")
  ))
  for (candidate in candidate_dirs) {
    if (all(file.exists(file.path(candidate, required_inputs)))) {
      dataset_dir <<- normalizePath(candidate, winslash = "/", mustWork = TRUE)
      message("Using existing UCI HAR files in: ", dataset_dir)
      return(invisible(TRUE))
    }
  }

  dir.create(raw_dir, recursive = TRUE, showWarnings = FALSE)
  if (!file.exists(archive_path)) {
    message("Downloading the UCI HAR dataset archive...")
    download_result <- tryCatch(
      download.file(archive_url, archive_path, mode = "wb", quiet = TRUE),
      error = function(error) error
    )
    if (inherits(download_result, "error") || !isTRUE(download_result == 0L)) {
      stop("Could not download the UCI HAR dataset archive. Check the internet ",
           "connection, or place the zip at: ", archive_path, call. = FALSE)
    }
  }

  observed_md5 <- tolower(unname(tools::md5sum(archive_path)))
  if (!identical(observed_md5, archive_md5)) {
    stop("The dataset archive failed its MD5 integrity check. ",
         "Delete and re-download: ", archive_path, call. = FALSE)
  }

  message("Extracting the UCI HAR dataset archive...")
  utils::unzip(archive_path, exdir = raw_dir)

  still_missing <- required_inputs[!file.exists(file.path(dataset_dir, required_inputs))]
  if (length(still_missing) > 0L) {
    stop("The archive is missing needed files: ",
         paste(still_missing, collapse = ", "), call. = FALSE)
  }

  message("Dataset ready: ", dataset_dir)
  invisible(TRUE)
}

ensure_input_data()

# ---- Reference tables -------------------------------------------------------

features <- read.table(
  file.path(dataset_dir, "features.txt"),
  header = FALSE, sep = "", quote = "", comment.char = "",
  col.names = c("feature_index", "original_feature")
)
if (nrow(features) != 561L ||
    !identical(as.integer(features$feature_index), 1:561)) {
  stop("Unexpected features.txt: expected 561 consecutively indexed features.")
}

activity_labels <- read.table(
  file.path(dataset_dir, "activity_labels.txt"),
  header = FALSE, sep = "", quote = "", comment.char = "",
  col.names = c("activity_code", "activity")
)
activity_labels <- activity_labels[order(activity_labels$activity_code), ]
if (nrow(activity_labels) != 6L ||
    !identical(as.integer(activity_labels$activity_code), 1:6) ||
    anyDuplicated(activity_labels$activity)) {
  stop("Unexpected activity_labels.txt: expected six codes 1-6 with unique labels.")
}
activity_levels <- activity_labels$activity

# ---- Requirement 2: select only mean() and std() ----------------------------

# Match the exact feature suffixes mean() and std(). This deliberately excludes
# meanFreq(), which is a weighted mean of frequency components, not the mean of
# a measurement; it also excludes angle(), energy(), etc.
mean_std_pattern <- "-(mean|std)\\(\\)(-[XYZ])?$"
selected_columns <- grep(mean_std_pattern, features$original_feature)
if (length(selected_columns) != 66L) {
  stop("Expected 66 mean()/std() feature columns, found ",
       length(selected_columns), ".", call. = FALSE)
}
if (anyDuplicated(features$original_feature[selected_columns])) {
  stop("The selected mean()/std() original feature names are not unique.")
}

# ---- Requirement 4: descriptive, syntactically valid variable names ---------

make_tidy_feature_names <- function(original_names) {
  # Abbreviations are expanded into readable words. The duplicated "BodyBody"
  # in three original frequency-domain magnitude names is normalised to one
  # "body"; the mapping remains explicit in feature_mapping.csv.
  base_map <- c(
    tBodyAcc = "time_body_accelerometer",
    tGravityAcc = "time_gravity_accelerometer",
    tBodyAccJerk = "time_body_accelerometer_jerk",
    tBodyGyro = "time_body_gyroscope",
    tBodyGyroJerk = "time_body_gyroscope_jerk",
    tBodyAccMag = "time_body_accelerometer_magnitude",
    tGravityAccMag = "time_gravity_accelerometer_magnitude",
    tBodyAccJerkMag = "time_body_accelerometer_jerk_magnitude",
    tBodyGyroMag = "time_body_gyroscope_magnitude",
    tBodyGyroJerkMag = "time_body_gyroscope_jerk_magnitude",
    fBodyAcc = "frequency_body_accelerometer",
    fBodyAccJerk = "frequency_body_accelerometer_jerk",
    fBodyGyro = "frequency_body_gyroscope",
    fBodyAccMag = "frequency_body_accelerometer_magnitude",
    fBodyBodyAccJerkMag = "frequency_body_accelerometer_jerk_magnitude",
    fBodyBodyGyroMag = "frequency_body_gyroscope_magnitude",
    fBodyBodyGyroJerkMag = "frequency_body_gyroscope_jerk_magnitude"
  )

  base_name <- sub("-(mean|std)\\(\\)(-[XYZ])?$", "", original_names)
  statistic <- ifelse(grepl("-mean\\(\\)", original_names), "mean", "std")

  axis <- rep("", length(original_names))
  has_axis <- grepl("-[XYZ]$", original_names)
  axis[has_axis] <- tolower(
    sub("^.*-([XYZ])$", "\\1", original_names[has_axis])
  )

  expanded_base <- unname(base_map[base_name])
  if (anyNA(expanded_base)) {
    stop("Could not label these original features: ",
         paste(original_names[is.na(expanded_base)], collapse = ", "),
         call. = FALSE)
  }

  tidy_names <- paste0(expanded_base, "_", statistic)
  tidy_names[has_axis] <- paste0(tidy_names[has_axis], "_", axis[has_axis])

  if (anyDuplicated(tidy_names) ||
      any(!grepl("^[a-z][a-z0-9_]*$", tidy_names))) {
    stop("The generated feature names are not unique valid descriptive names.")
  }
  tidy_names
}

feature_names <- make_tidy_feature_names(features$original_feature[selected_columns])
if (sum(grepl("_mean(_[xyz])?$", feature_names)) != 33L ||
    sum(grepl("_std(_[xyz])?$", feature_names)) != 33L) {
  stop("Expected 33 mean and 33 standard-deviation feature names.")
}

# ---- Requirements 1 and 3: read each split, label, and combine --------------

read_split <- function(part) {
  split_dir <- file.path(dataset_dir, part)
  x_path <- file.path(split_dir, paste0("X_", part, ".txt"))
  y_path <- file.path(split_dir, paste0("y_", part, ".txt"))
  subject_path <- file.path(split_dir, paste0("subject_", part, ".txt"))

  # Read only the 66 selected feature columns; the other columns are skipped.
  column_classes <- rep("NULL", nrow(features))
  column_classes[selected_columns] <- "numeric"
  observations <- read.table(
    x_path, header = FALSE, quote = "", comment.char = "",
    colClasses = column_classes, check.names = FALSE
  )

  activity_code <- scan(y_path, what = integer(), quiet = TRUE)
  subject <- scan(subject_path, what = integer(), quiet = TRUE)

  expected_rows <- switch(part, train = 7352L, test = 2947L)
  if (nrow(observations) != expected_rows ||
      length(activity_code) != expected_rows ||
      length(subject) != expected_rows) {
    stop("Unexpected row count in the ", part, " split.")
  }
  if (ncol(observations) != length(selected_columns)) {
    stop("Unexpected number of selected columns in the ", part, " split.")
  }
  if (anyNA(observations) || anyNA(activity_code) || anyNA(subject)) {
    stop("Missing values were found in the ", part, " split.")
  }
  if (any(observations < -1 | observations > 1)) {
    stop("Selected feature values in the ", part,
         " split fall outside the documented [-1, 1] range.")
  }

  activity_position <- match(activity_code, activity_labels$activity_code)
  if (anyNA(activity_position)) {
    stop("Unknown activity code in the ", part, " split.")
  }
  activity <- factor(activity_levels[activity_position], levels = activity_levels)
  if (anyNA(activity) || any(subject < 1L | subject > 30L)) {
    stop("Invalid activity or subject identifier in the ", part, " split.")
  }

  names(observations) <- feature_names
  data.frame(
    subject = as.integer(subject),
    activity = activity,
    observations,
    check.names = FALSE
  )
}

train_data <- read_split("train")
test_data <- read_split("test")

if (!identical(names(train_data), names(test_data)) ||
    !identical(vapply(train_data, class, character(1)),
               vapply(test_data, class, character(1)))) {
  stop("The training and test splits do not have matching columns and types.")
}

merged_data <- rbind(train_data, test_data)
rownames(merged_data) <- NULL

# Sort the merged observations for a deterministic, readable row order. Every
# row remains one original window; no records are aggregated in this object.
merged_data <- merged_data[order(merged_data$subject, merged_data$activity), , drop = FALSE]
rownames(merged_data) <- NULL

# ---- Validate the merged, labeled data set ----------------------------------

if (nrow(merged_data) != 10299L || ncol(merged_data) != 68L) {
  stop("merged_data should have 10,299 rows and 68 columns.")
}
if (!identical(names(merged_data), c("subject", "activity", feature_names)) ||
    anyDuplicated(names(merged_data))) {
  stop("Unexpected column names in merged_data.")
}
if (anyNA(merged_data) ||
    !identical(sort(unique(merged_data$subject)), 1:30) ||
    !identical(levels(merged_data$activity), activity_levels)) {
  stop("merged_data has missing values, an unexpected subject, or a bad activity factor.")
}
if (!identical(order(merged_data$subject, merged_data$activity), seq_len(nrow(merged_data)))) {
  stop("merged_data is not sorted by subject and activity.")
}
if (nrow(unique(merged_data[c("subject", "activity")])) != 180L) {
  stop("Expected all 30 subjects to have all 6 activities in merged_data.")
}
if (!all(vapply(merged_data[feature_names], is.numeric, logical(1))) ||
    any(!is.finite(as.matrix(merged_data[feature_names])))) {
  stop("All 66 feature columns must be finite numeric values.")
}

# ---- Requirement 5: final tidy data set of averages ------------------------

tidy_data <- aggregate(
  merged_data[feature_names],
  by = list(subject = merged_data$subject, activity = merged_data$activity),
  FUN = mean
)

tidy_data <- tidy_data[
  order(tidy_data$subject, tidy_data$activity),
  c("subject", "activity", feature_names),
  drop = FALSE
]
tidy_data$subject <- as.integer(tidy_data$subject)
tidy_data$activity <- factor(tidy_data$activity, levels = activity_levels)
rownames(tidy_data) <- NULL

if (nrow(tidy_data) != 180L || ncol(tidy_data) != 68L) {
  stop("tidy_data should have 180 rows and 68 columns.")
}
if (!identical(names(tidy_data), names(merged_data)) ||
    anyNA(tidy_data) ||
    anyDuplicated(tidy_data[c("subject", "activity")])) {
  stop("tidy_data has unexpected names, missing values, or duplicate groups.")
}

summary_keys <- paste(tidy_data$subject, as.character(tidy_data$activity), sep = "|")
expected_keys <- unlist(
  lapply(1:30, function(subject) paste(subject, activity_levels, sep = "|")),
  use.names = FALSE
)
if (!setequal(summary_keys, expected_keys)) {
  stop("tidy_data does not contain exactly one row for every subject-activity pair.")
}
if (!identical(order(tidy_data$subject, tidy_data$activity),
               seq_len(nrow(tidy_data)))) {
  stop("tidy_data is not sorted by subject and activity.")
}
if (!all(vapply(tidy_data[feature_names], is.numeric, logical(1))) ||
    any(!is.finite(as.matrix(tidy_data[feature_names]))) ||
    any(as.matrix(tidy_data[feature_names]) < -1 |
        as.matrix(tidy_data[feature_names]) > 1)) {
  stop("tidy_data feature values must be finite and within [-1, 1].")
}

# ---- Write the deliverables ------------------------------------------------

write_tab_delimited <- function(data, path) {
  write.table(
    data, file = path, sep = "\t", quote = FALSE,
    row.names = FALSE, col.names = TRUE, na = "",
    eol = "\n", fileEncoding = "UTF-8"
  )
}

merged_data_path <- file.path(project_dir, "tidy_merged_data.txt")
tidy_data_path <- file.path(project_dir, "tidy_data.txt")
mapping_path <- file.path(project_dir, "feature_mapping.csv")

write_tab_delimited(merged_data, merged_data_path)
write_tab_delimited(tidy_data, tidy_data_path)

feature_mapping <- data.frame(
  original_column_index = features$feature_index[selected_columns],
  original_feature = features$original_feature[selected_columns],
  tidy_variable = feature_names,
  check.names = FALSE
)
write.csv(
  feature_mapping, file = mapping_path, row.names = FALSE,
  quote = FALSE, fileEncoding = "UTF-8"
)

message("Wrote ", merged_data_path, " (", nrow(merged_data), " rows x ",
        ncol(merged_data), " columns).")
message("Wrote ", tidy_data_path, " (", nrow(tidy_data), " rows x ",
        ncol(tidy_data), " columns).")
message("Wrote ", mapping_path, " (", nrow(feature_mapping), " feature mappings).")
