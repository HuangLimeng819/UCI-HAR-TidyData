# UCI HAR Tidy Data

**Getting and Cleaning Data course project**  
Author: [HuangLimeng819](https://github.com/HuangLimeng819)

## Overview

This repository contains a complete, reproducible R pipeline that prepares the
UCI Human Activity Recognition Using Smartphones (UCI HAR) dataset for analysis.
It merges the training and test records, keeps only the source mean and standard
deviation features, replaces activity codes with descriptive names, gives every
variable a readable name, and computes a second data set of averages for each
subject and activity.

The workflow uses **base R only**. No packages need to be installed.

### Output data sets

| File | Data rows | Columns | Unit of observation |
|---|---:|---:|---|
| [`tidy_data.txt`](tidy_data.txt) | 180 | 68 | One subject-activity pair (**final submission**) |
| [`tidy_merged_data.txt`](tidy_merged_data.txt) | 10,299 | 68 | One original 2.56-second sensor window |

Both files have the same 68 columns: `subject`, `activity`, and 66 numeric
features. The features are 33 mean features and 33 standard-deviation features.
Both files are tab-delimited UTF-8 text with a header, no row names, a period as
the decimal mark, and no missing values. `tidy_data.txt` is the tidy data set to
submit for the course project: the average of every feature for each of the 180
subject-activity groups. It is derived from the merged window-level data in
`tidy_merged_data.txt`.

## Repository contents

| File | Purpose |
|---|---|
| [`run_analysis.R`](run_analysis.R) | The complete pipeline: download/verify, read, clean, label, merge, summarize, validate, and write. |
| [`tidy_data.txt`](tidy_data.txt) | Final tidy data set: the mean of every feature for every subject-activity group (180 rows). |
| [`tidy_merged_data.txt`](tidy_merged_data.txt) | Merged, selected, and descriptively labeled data for all 10,299 original windows. |
| [`CodeBook.md`](CodeBook.md) | Data dictionary, variable definitions, units, formulas, and all transformations. |
| [`feature_mapping.csv`](feature_mapping.csv) | Audit table linking all 66 kept features to their original UCI feature number and name. |
| [`.gitignore`](.gitignore) | Keeps the downloaded raw data and local R/OS files out of version control. |

The raw UCI archive is not committed. It is downloaded again when necessary and
is used only as input; the generated tidy files above are included.

## Requirements and running the pipeline

Requirements:

- R with `Rscript` on `PATH` (developed and tested with R 4.6.2)
- No contributed R packages
- An internet connection only if the raw files are not already present
- About 350 MB of free space for the downloaded archive and its extracted files

From the repository root, run:

```bash
Rscript run_analysis.R
```

The script locates its own directory, so it can also be invoked from elsewhere
with its full path. It writes the two `.txt` files and
[`feature_mapping.csv`](feature_mapping.csv) beside itself, replacing earlier
copies of those outputs.

`run_analysis.R` first looks for the complete extracted files in the project's
`data/raw/UCI HAR Dataset/` directory. It also accepts the usual reviewer
layout: an extracted `UCI HAR Dataset/` folder in the current working directory,
or in `data/raw/` beneath that directory. When a complete local copy is found,
the script uses it and does not download anything.

If no complete local copy exists, the script downloads the official archive
from the original course URL into `data/raw/UCI-HAR-Dataset.zip`, checks its MD5
digest (`d29710c9530a31f303801b6bc34bd895`), and extracts it to `data/raw/`. If
the extracted files are absent but the zip is present, it checks and extracts
that zip. A failed download or checksum check stops the run with an explanatory
error.

## How the pieces fit together

`run_analysis.R` is the only analysis script. Its functions and data flow are:

```text
features.txt, activity_labels.txt
        |
        | choose 66 columns; expand names; map codes to labels
        v
X_train + y_train + subject_train --\
                                      +--> rbind -> sort -> tidy_merged_data.txt
X_test  + y_test  + subject_test  --/                         |
                                                                +--> mean by
                                                                     subject + activity
                                                                          |
                                                                          v
                                                                      tidy_data.txt

the selected feature names ----------------------------------------> feature_mapping.csv
```

Within each split, `X`, `y`, and `subject` are row-aligned: row *i* in all three
files describes the same original window. The pipeline therefore adds the three
fields by position rather than performing a many-to-many join. The two
split-level data frames are then stacked with `rbind` into `merged_data`.
The final `tidy_data` is calculated from that same in-memory `merged_data`; it
is not read back from the text file.

## What `run_analysis.R` does

### 1. Prepare and validate the input

- Looks for complete extracted files in the project's `data/raw/` directory,
  beside the script, or in the current working directory as
  `UCI HAR Dataset/` or `data/raw/UCI HAR Dataset/`.
- Uses the first complete local copy it finds; only if none exists does it
  download, check, and extract the official archive.
- Checks the reference files: 561 consecutively indexed features and six unique
  activity labels with codes 1 through 6.

### 2. Select mean and standard-deviation features

The script selects the 66 columns whose original names end in `-mean()`,
`-std()`, or one of those with an `-X`, `-Y`, or `-Z` suffix. This exact rule
keeps 33 mean and 33 standard-deviation features. Features such as `meanFreq()`
(a weighted mean of frequency components), `angle()`, `energy()`, and other
estimates are not means or standard deviations of a measurement and are not
kept. Only the selected columns are loaded from the large `X` files.

### 3. Name the activities and merge the splits

For train and test separately, the script checks row counts (7,352 and 2,947),
reads the activity codes and subject IDs, maps codes 1 through 6 to the labels
in `activity_labels.txt`, and creates an ordered factor. It validates row
counts, allowed codes, subject range, missing values, and the documented
normalized range before combining columns and stacking the two splits.

All 10,299 windows are retained. Rows are sorted by `subject` and then by the
ordered `activity` factor. No imputation, outlier removal, deduplication, or
additional rescaling is done.

### 4. Build descriptive variable names

The 66 selected features are renamed to lowercase `snake_case`. The original
abbreviations are expanded as follows:

- `t` / `f` become `time` / `frequency`.
- `Body` / `Gravity` and `Acc` / `Gyro` become `body` / `gravity` and
  `accelerometer` / `gyroscope`.
- `Jerk` and `Mag` become `jerk` and `magnitude`.
- `mean()` / `std()` become `_mean` / `_std`.
- An axis suffix becomes `_x`, `_y`, or `_z`; magnitude variables have no axis
  suffix because they are scalar Euclidean norms.

The original frequency-domain names containing `BodyBody` are normalized to a
single `body` in their descriptive names. The exact original-to-new
correspondence for every kept column is in
[`feature_mapping.csv`](feature_mapping.csv) and in the full table in
[`CodeBook.md`](CodeBook.md). The script checks that all 66 new names are unique
and syntactically valid.

An example is `tBodyAccJerk-mean()-X` -> `time_body_accelerometer_jerk_mean_x`.
The full naming grammar and all variable definitions are in the code book.

### 5. Write the merged data and compute the summary

The merged observation-level data is written to
[`tidy_merged_data.txt`](tidy_merged_data.txt). The script then groups it by `subject` and
`activity` and applies `mean` to every one of the 66 numeric columns. This
produces 30 x 6 = 180 rows, written to
[`tidy_data.txt`](tidy_data.txt).

Every numeric value in `tidy_data.txt` is an arithmetic mean across the
windows in its group, including columns whose names end in `_std` or `_mean`.
For example, `time_body_accelerometer_std_x` in the final data is the average of
the per-window standard-deviation features with that name, not a new standard
deviation. Group sizes vary from 36 to 95 windows (median 54.5), so the group
means use unequal group sizes; every window contributes equal weight within its
group. No standard errors, confidence intervals, or row-count column are added.

### 6. Validate the result

The script stops with an error if any expected invariant fails. It checks exact
dimensions, column order and names, absence of missing or non-finite numeric
values, the six factor levels, subject coverage 1 through 30, complete
subject-activity coverage, sort order, and the `[-1, 1]` normalized range. The
last message reports the paths and dimensions of the files written.

Expected results:

- `tidy_data.txt`: 180 data rows, 68 columns, one row per valid subject-activity pair
- `tidy_merged_data.txt`: 10,299 data rows, 68 columns, 30 subjects, 6 activities
- 66 names shared by both files, with 33 `_mean` and 33 `_std` source features
- No missing values and no duplicate column names

As an extra preparation check, the 66 kept columns were compared directly with
the raw `X` files (maximum absolute difference 0), and the 180 group means were
recomputed independently from the raw data (maximum absolute difference
5.6 x 10^-16).

## Interpreting the numbers and units

The 66 numeric features are the UCI authors' **normalized** window-level
features. Their values are bounded within `[-1, 1]` and are dimensionless.
Although the original accelerometer and gyroscope signals were measured in
standard gravity units (`g`) and radians per second, respectively, the published
feature vector was normalized before distribution. There is no conversion back
to physical units in these files, and the values should not be reported as `g`
or radians per second.

Because of that normalization, a feature whose original name contains `std()`
is a normalized standard-deviation feature, not a raw nonnegative standard
deviation; it can be negative. All source values are kept unchanged. Adjacent
windows overlap by 50%, so the 10,299 rows are not all statistically
independent. These details, the naming grammar, formulas, and all variable
definitions are documented in [`CodeBook.md`](CodeBook.md).

## Data source and attribution

The data are the **Human Activity Recognition Using Smartphones Data Set,
version 1.0**, donated by Davide Anguita, Alessandro Ghio, Luca Oneto, Xavier
Parra, and Jorge L. Reyes-Ortiz.

- Dataset page: <https://archive.ics.uci.edu/ml/datasets/Human+Activity+Recognition+Using+Smartphones>
- Course archive: <https://d396qusza40orc.cloudfront.net/getdata%2Fprojectfiles%2FUCI%20HAR%20Dataset.zip>
- Archive MD5: `d29710c9530a31f303801b6bc34bd895`

The dataset README describes 30 volunteers aged 19-48 wearing a Samsung Galaxy
S II on the waist while performing six activities. Sensor signals were captured
at 50 Hz and processed into overlapping 2.56-second windows (128 readings per
window, 50% overlap). The original data were partitioned into 7,352 training
windows from 21 volunteers and 2,947 test windows from 9 volunteers; the two
subject groups are disjoint, and this project combines all 30 for the merged
data set.

Contributors
====================

* [Jeff Leek](http://biostat.jhsph.edu/~jleek/) - Wrote the initial version.
* [L. Collado-Torres](http://bit.ly/LColladoTorres) - Fixed typos, added links.
* [Nick Reich](http://people.umass.edu/nick/) - Added tips on storing data as text.
* [Nick Horton](https://www.amherst.edu/people/facstaff/nhorton) - Minor wording suggestions.
