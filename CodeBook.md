# CodeBook: UCI HAR Tidy Data

This code book documents the data, every variable, the units, and every
cleaning and calculation step used for this project. For instructions on
running the pipeline and a description of how the pieces connect, see
[`README.md`](README.md).

## 1. Data sets and file structure

The repository contains two analysis-ready, tab-delimited text files. Row counts
below exclude the single header row.

| File | Data rows | Columns | One row represents | Role |
|---|---:|---:|---|---|
| [`tidy_data.txt`](tidy_data.txt) | 180 | 68 | One subject-activity group | **Final tidy data set for submission**; arithmetic means of all 66 features |
| [`tidy_merged_data.txt`](tidy_merged_data.txt) | 10,299 | 68 | One original 2.56-second sensor window | Merged, selected, labeled, window-level data from steps 1 through 4 |

Both files have the same 68 columns in the same order:

1. `subject` (participant identifier)
2. `activity` (descriptive activity label)
3. 66 numeric feature columns, in the order in which those features occur in the
   original UCI feature vector

Formatting and ordering rules shared by both files:

- UTF-8 plain text with one header row and no row-name/index column.
- Fields are separated by a tab. Text fields are not quoted.
- The decimal mark is a period (`.`); no thousands separators or percent signs.
- Missing data are absent; no blank fields or missing-value codes occur.
- Rows are sorted by `subject` from 1 to 30, then by the six ordered activity
  levels listed in Section 4.1.
- After `run_analysis.R` reads them, `subject` is an integer, `activity` is an
  ordered factor with six levels, and the 66 feature columns are numeric
  (double precision).

### Why these files are tidy

In [`tidy_data.txt`](tidy_data.txt), each row is one unique subject-activity
combination (the unit of analysis), each column is one variable, and the
subject and activity are the two grouping identifiers. The 66 numeric columns
are 66 distinct measurements, not repeated measurements of the same variable.
In [`tidy_merged_data.txt`](tidy_merged_data.txt), each row is one original
window and the same 68 columns are used. Neither file mixes measured values
with identifiers or hides a variable in a column name. Group sizes are used only
in calculating the means and are not stored as a data column; see Section 5.

## 2. Source data, provenance, and units

### Original experiment

The source is the **Human Activity Recognition Using Smartphones Data Set,
version 1.0** from the UCI Machine Learning Repository, donated by Davide
Anguita, Alessandro Ghio, Luca Oneto, Xavier Parra, and Jorge L. Reyes-Ortiz.

- Thirty volunteers aged 19-48 took part.
- Each volunteer performed six activities while carrying a Samsung Galaxy S II
  smartphone on the waist: walking, walking upstairs, walking downstairs,
  sitting, standing, and laying.
- The phone's embedded accelerometer and gyroscope captured 3-axial linear
  acceleration and 3-axial angular velocity at 50 Hz.
- The source authors pre-processed the sensor signals with noise filters and
  sampled them in fixed-width sliding windows of 2.56 seconds (128 readings per
  window) with 50% overlap.
- They separated body and gravity acceleration components and derived jerk and
  magnitude signals. Each window was summarized into a 561-feature vector.
- The source contains 7,352 training windows from 21 volunteers and 2,947 test
  windows from 9 volunteers. The two volunteer sets are disjoint and together
  cover subjects 1 through 30.
- The UCI authors state that all 561 features are **normalized and bounded
  within [-1, 1]**.

The input files used by the pipeline are `features.txt`,
`activity_labels.txt`, and, for each of the train and test splits, `X_*.txt`,
`y_*.txt`, and `subject_*.txt`. The raw `Inertial Signals` time series were not
used; the two retained data sets are derived from the published window-level
feature vectors.

- Dataset page:
  <https://archive.ics.uci.edu/ml/datasets/Human+Activity+Recognition+Using+Smartphones>
- Original course archive:
  <https://d396qusza40orc.cloudfront.net/getdata%2Fprojectfiles%2FUCI%20HAR%20Dataset.zip>
- Archive MD5: `d29710c9530a31f303801b6bc34bd895`
- Archive SHA-256:
  `50dabbc800629611831a85b8b71c87040525ca4af6a152c6ba9360ec6e6b92dc`

The official archive is not committed to the repository. The script downloads
it when needed, verifies its MD5, and extracts it to the ignored `data/raw/`
directory.

### Units

Before the UCI authors' normalization, the accelerometer signals were expressed
in standard gravity units (`g`) and the gyroscope angular-velocity signals in
radians per second (`rad/s`). The pre-computed 561-feature vectors released by
the authors were normalized and bounded to [-1, 1]. **The 66 feature variables
in these tidy files therefore have no physical units; they are dimensionless
normalized feature values.** No conversion back to `g` or `rad/s` is possible
from the information supplied with the source data, and such units must not be
attached to these columns.

The word `std` in a source feature name does not mean the tidy value is a raw,
nonnegative standard deviation in physical units. It identifies the source
authors' normalized standard-deviation feature, which can be negative. The
pipeline keeps those values unchanged. Every value in
[`tidy_data.txt`](tidy_data.txt) is an arithmetic mean of these dimensionless
values, is also dimensionless, and remains within [-1, 1].

The 10,299 original windows include adjacent windows with 50% overlap, so the
window-level rows are not all statistically independent. The 180 group rows in
the final data are derived from those windows.

## 3. Cleaning and transformation steps

All steps below are implemented in [`run_analysis.R`](run_analysis.R) using base
R. The script stops if an expected input shape, label, dimension, or value check
fails.

### Step 1: Acquire, verify, and read the source

The script resolves its own directory and looks for all required files in, in
order: `data/raw/UCI HAR Dataset/` under the script directory,
`UCI HAR Dataset/` beside the script, `UCI HAR Dataset/` in the current working
directory, and `data/raw/UCI HAR Dataset/` in the current working directory. If
one of these locations is complete it is used directly, without a download.
Otherwise the script downloads the archive to `data/raw/UCI-HAR-Dataset.zip` if
needed, checks its MD5 digest against the value in Section 2, extracts the
archive, and confirms that all required files exist. It then reads the
561-row feature reference table and the six-row activity-label table.

### Step 2: Extract only mean and standard-deviation measurements

The original feature names are filtered with the exact regular expression
`-(mean|std)\(\)(-[XYZ])?$`. This selects only features named `mean()` or
`std()`, optionally followed by an axis suffix `-X`, `-Y`, or `-Z`.

- Selected: **66** features, comprising **33 mean** and **33 standard
  deviation** features.
- Excluded: all other source estimates, including `meanFreq()` (a weighted mean
  of frequency components, not the mean of a measurement), `angle()`, `energy()`,
  `iqr()`, `correlation()`, `bandsEnergy()`, and all remaining 495 columns.
- The selected feature indices are 1-6, 41-46, 81-86, 121-126, 161-166, 201-202,
  214-215, 227-228, 240-241, 253-254, 266-271, 345-350, 424-429, 503-504,
  516-517, 529-530, and 542-543.

Only these 66 columns are loaded from each large `X` matrix; the other 495
columns are skipped while reading.

### Step 3: Label activities and merge the training and test splits

For the train and test files separately:

1. The script checks that `X` has 561 available columns and that the split has
   the expected number of rows: 7,352 for train and 2,947 for test.
2. It reads the subject ID for each window from `subject_*.txt` and the numeric
   activity code from `y_*.txt`. Row *i* in `X`, `y`, and `subject` refers to
   the same window, so the fields are aligned by position.
3. Activity codes 1-6 are mapped through `activity_labels.txt` to
   `WALKING`, `WALKING_UPSTAIRS`, `WALKING_DOWNSTAIRS`, `SITTING`, `STANDING`,
   and `LAYING`. The result is a factor with those levels in that order.
4. It checks for missing values, valid subject IDs (1-30), valid activity
   codes, numeric feature columns, finite values, and values in the documented
   [-1, 1] range.
5. Subject, activity, and the 66 selected features are combined into one
   split-level data frame.

The training and test data frames are checked for identical column names and
types and then combined with `rbind` into `merged_data`. This yields 10,299
rows and 68 columns. Rows are sorted by subject, then by the ordered activity
factor. No records are removed, duplicated, imputed, or modified; the row sort
only changes the order. The result is written to
[`tidy_merged_data.txt`](tidy_merged_data.txt).

### Step 4: Apply descriptive variable names

The 66 selected feature names are converted to lowercase `snake_case` using a
fixed lookup table that expands the original abbreviations:

| Original token | Descriptive token | Meaning |
|---|---|---|
| `t...` | `time_...` | Time-domain signal |
| `f...` | `frequency_...` | Frequency-domain signal after an FFT |
| `Body` | `body` | Body-motion component |
| `Gravity` | `gravity` | Gravity component |
| `Acc` | `accelerometer` | Linear acceleration measured by the accelerometer |
| `Gyro` | `gyroscope` | Angular velocity measured by the gyroscope |
| `Jerk` | `jerk` | Jerk (time derivative of acceleration or angular velocity) |
| `Mag` | `magnitude` | Euclidean-norm magnitude (no axis) |
| `mean()` | `mean` | Source mean estimate for the window |
| `std()` | `std` | Source standard-deviation estimate for the window |
| `-X`, `-Y`, `-Z` | `_x`, `_y`, `_z` | Axis of a 3-axial signal |

Thus the general pattern is
`{time|frequency}_{body|gravity}_{accelerometer|gyroscope}[_jerk][_magnitude]_{mean|std}[_{x|y|z}]`.
Magnitude variables have no axis suffix. The original source names contain
`BodyBody` in six features from three frequency-domain magnitude signals; these
are normalized to one `body` token in the descriptive name. The exact original name for every
new variable is listed in Section 4.3 and in
[`feature_mapping.csv`](feature_mapping.csv).

Names are built with `make_tidy_feature_names()`. The script verifies that all
66 names are unique, contain only lowercase letters, digits, and underscores,
start with a letter, and include 33 `_mean` and 33 `_std` feature names. The
descriptive names are assigned as the 66 feature-column names before the split
data are merged.

### Step 5: Calculate the subject-and-activity averages

From the in-memory `merged_data`, the script groups rows by `subject` and
`activity` and applies `mean` to every one of the 66 numeric columns using
`aggregate()`. This creates `tidy_data`, the final data frame with 30 x 6 = 180
rows and 68 columns. It is sorted by subject and activity, has no row names,
and is written to [`tidy_data.txt`](tidy_data.txt). The final data set is
independent as an object but is calculated in the same script run from the
step-4 data; it is not read back from the merged text file.

No additional normalizing, scaling, imputation, outlier handling, feature
engineering, or variable selection is performed after Step 2. The summary adds
no standard errors, confidence intervals, or group-size column; its numeric
columns are only the 66 group means. The formula is in Section 5.

## 4. Variable definitions

### 4.1 Identifier variables

These two columns appear first in both files.

| Variable | R type after `run_analysis.R` | Values and meaning |
|---|---|---|
| `subject` | integer | Anonymous participant identifier from the source, ranging from 1 to 30. All 30 subjects occur. |
| `activity` | ordered factor, 6 levels | Descriptive activity performed during the window. Levels are ordered by source activity code as listed below. |

Activity code mapping (codes are used only for lookup and do not appear as a
column in either output):

| Source code | `activity` label |
|---:|---|
| 1 | `WALKING` |
| 2 | `WALKING_UPSTAIRS` |
| 3 | `WALKING_DOWNSTAIRS` |
| 4 | `SITTING` |
| 5 | `STANDING` |
| 6 | `LAYING` |

The labels are the source authors' descriptive labels, retained verbatim. In
the plain-text files they are written as text. The source identifiers are
anonymous; no names or other personal details are present.

### 4.2 Feature naming scheme and shared properties

Every remaining column is numeric (double precision after import), unitless,
normalized by the source authors, finite, and within [-1, 1]. All 66 appear in
both files. In [`tidy_merged_data.txt`](tidy_merged_data.txt) a cell is the
source feature value for one window. In [`tidy_data.txt`](tidy_data.txt) a cell
is the arithmetic mean of that feature over all windows for the row's subject
and activity.

The names have the form
`{domain}_{component}_{sensor}[_jerk][_magnitude]_{statistic}[_{axis}]`:

- **domain** — `time` (original `t` prefix, time-domain signal) or `frequency`
  (original `f` prefix, frequency-domain signal after FFT).
- **component** — `body` (body-motion component) or `gravity` (gravity
  component).
- **sensor** — `accelerometer` (linear acceleration) or `gyroscope` (angular
  velocity).
- **jerk** — present when the signal is a jerk (time derivative) signal.
- **magnitude** — present when the value is a magnitude (Euclidean norm); these
  columns have no axis suffix.
- **statistic** — `mean` or `std`, identifying the source authors' mean or
  standard-deviation feature estimated over the window.
- **axis** — `x`, `y`, or `z` for a 3-axial signal; omitted for magnitudes.

The statistic suffix is part of the source feature's name. In
[`tidy_data.txt`](tidy_data.txt), every numeric column is a subject-activity
mean regardless of whether its name ends in `_mean` or `_std`. For example,
`time_body_accelerometer_std_x` in the final data is the mean, over the group's
windows, of the per-window normalized `tBodyAcc-std()-X` feature.

### 4.3 Complete list of the 66 feature variables

The table lists every feature column in both data sets, in file order. `Domain`,
`Signal`, `Axis`, and `Source statistic` describe the original window-level
feature. `Axis = None` means a magnitude variable with no axis. The original
names are reproduced exactly, including `BodyBody` where the source uses it.

| # | Tidy variable | Original UCI feature | Domain | Signal | Axis | Source statistic |
|---:|---|---|---|---|---|---|
| 1 | `time_body_accelerometer_mean_x` | `tBodyAcc-mean()-X` | Time | Body accelerometer | X | Mean |
| 2 | `time_body_accelerometer_mean_y` | `tBodyAcc-mean()-Y` | Time | Body accelerometer | Y | Mean |
| 3 | `time_body_accelerometer_mean_z` | `tBodyAcc-mean()-Z` | Time | Body accelerometer | Z | Mean |
| 4 | `time_body_accelerometer_std_x` | `tBodyAcc-std()-X` | Time | Body accelerometer | X | Standard deviation |
| 5 | `time_body_accelerometer_std_y` | `tBodyAcc-std()-Y` | Time | Body accelerometer | Y | Standard deviation |
| 6 | `time_body_accelerometer_std_z` | `tBodyAcc-std()-Z` | Time | Body accelerometer | Z | Standard deviation |
| 7 | `time_gravity_accelerometer_mean_x` | `tGravityAcc-mean()-X` | Time | Gravity accelerometer | X | Mean |
| 8 | `time_gravity_accelerometer_mean_y` | `tGravityAcc-mean()-Y` | Time | Gravity accelerometer | Y | Mean |
| 9 | `time_gravity_accelerometer_mean_z` | `tGravityAcc-mean()-Z` | Time | Gravity accelerometer | Z | Mean |
| 10 | `time_gravity_accelerometer_std_x` | `tGravityAcc-std()-X` | Time | Gravity accelerometer | X | Standard deviation |
| 11 | `time_gravity_accelerometer_std_y` | `tGravityAcc-std()-Y` | Time | Gravity accelerometer | Y | Standard deviation |
| 12 | `time_gravity_accelerometer_std_z` | `tGravityAcc-std()-Z` | Time | Gravity accelerometer | Z | Standard deviation |
| 13 | `time_body_accelerometer_jerk_mean_x` | `tBodyAccJerk-mean()-X` | Time | Body accelerometer jerk | X | Mean |
| 14 | `time_body_accelerometer_jerk_mean_y` | `tBodyAccJerk-mean()-Y` | Time | Body accelerometer jerk | Y | Mean |
| 15 | `time_body_accelerometer_jerk_mean_z` | `tBodyAccJerk-mean()-Z` | Time | Body accelerometer jerk | Z | Mean |
| 16 | `time_body_accelerometer_jerk_std_x` | `tBodyAccJerk-std()-X` | Time | Body accelerometer jerk | X | Standard deviation |
| 17 | `time_body_accelerometer_jerk_std_y` | `tBodyAccJerk-std()-Y` | Time | Body accelerometer jerk | Y | Standard deviation |
| 18 | `time_body_accelerometer_jerk_std_z` | `tBodyAccJerk-std()-Z` | Time | Body accelerometer jerk | Z | Standard deviation |
| 19 | `time_body_gyroscope_mean_x` | `tBodyGyro-mean()-X` | Time | Body gyroscope | X | Mean |
| 20 | `time_body_gyroscope_mean_y` | `tBodyGyro-mean()-Y` | Time | Body gyroscope | Y | Mean |
| 21 | `time_body_gyroscope_mean_z` | `tBodyGyro-mean()-Z` | Time | Body gyroscope | Z | Mean |
| 22 | `time_body_gyroscope_std_x` | `tBodyGyro-std()-X` | Time | Body gyroscope | X | Standard deviation |
| 23 | `time_body_gyroscope_std_y` | `tBodyGyro-std()-Y` | Time | Body gyroscope | Y | Standard deviation |
| 24 | `time_body_gyroscope_std_z` | `tBodyGyro-std()-Z` | Time | Body gyroscope | Z | Standard deviation |
| 25 | `time_body_gyroscope_jerk_mean_x` | `tBodyGyroJerk-mean()-X` | Time | Body gyroscope jerk | X | Mean |
| 26 | `time_body_gyroscope_jerk_mean_y` | `tBodyGyroJerk-mean()-Y` | Time | Body gyroscope jerk | Y | Mean |
| 27 | `time_body_gyroscope_jerk_mean_z` | `tBodyGyroJerk-mean()-Z` | Time | Body gyroscope jerk | Z | Mean |
| 28 | `time_body_gyroscope_jerk_std_x` | `tBodyGyroJerk-std()-X` | Time | Body gyroscope jerk | X | Standard deviation |
| 29 | `time_body_gyroscope_jerk_std_y` | `tBodyGyroJerk-std()-Y` | Time | Body gyroscope jerk | Y | Standard deviation |
| 30 | `time_body_gyroscope_jerk_std_z` | `tBodyGyroJerk-std()-Z` | Time | Body gyroscope jerk | Z | Standard deviation |
| 31 | `time_body_accelerometer_magnitude_mean` | `tBodyAccMag-mean()` | Time | Body accelerometer magnitude | None | Mean |
| 32 | `time_body_accelerometer_magnitude_std` | `tBodyAccMag-std()` | Time | Body accelerometer magnitude | None | Standard deviation |
| 33 | `time_gravity_accelerometer_magnitude_mean` | `tGravityAccMag-mean()` | Time | Gravity accelerometer magnitude | None | Mean |
| 34 | `time_gravity_accelerometer_magnitude_std` | `tGravityAccMag-std()` | Time | Gravity accelerometer magnitude | None | Standard deviation |
| 35 | `time_body_accelerometer_jerk_magnitude_mean` | `tBodyAccJerkMag-mean()` | Time | Body accelerometer jerk magnitude | None | Mean |
| 36 | `time_body_accelerometer_jerk_magnitude_std` | `tBodyAccJerkMag-std()` | Time | Body accelerometer jerk magnitude | None | Standard deviation |
| 37 | `time_body_gyroscope_magnitude_mean` | `tBodyGyroMag-mean()` | Time | Body gyroscope magnitude | None | Mean |
| 38 | `time_body_gyroscope_magnitude_std` | `tBodyGyroMag-std()` | Time | Body gyroscope magnitude | None | Standard deviation |
| 39 | `time_body_gyroscope_jerk_magnitude_mean` | `tBodyGyroJerkMag-mean()` | Time | Body gyroscope jerk magnitude | None | Mean |
| 40 | `time_body_gyroscope_jerk_magnitude_std` | `tBodyGyroJerkMag-std()` | Time | Body gyroscope jerk magnitude | None | Standard deviation |
| 41 | `frequency_body_accelerometer_mean_x` | `fBodyAcc-mean()-X` | Frequency | Body accelerometer | X | Mean |
| 42 | `frequency_body_accelerometer_mean_y` | `fBodyAcc-mean()-Y` | Frequency | Body accelerometer | Y | Mean |
| 43 | `frequency_body_accelerometer_mean_z` | `fBodyAcc-mean()-Z` | Frequency | Body accelerometer | Z | Mean |
| 44 | `frequency_body_accelerometer_std_x` | `fBodyAcc-std()-X` | Frequency | Body accelerometer | X | Standard deviation |
| 45 | `frequency_body_accelerometer_std_y` | `fBodyAcc-std()-Y` | Frequency | Body accelerometer | Y | Standard deviation |
| 46 | `frequency_body_accelerometer_std_z` | `fBodyAcc-std()-Z` | Frequency | Body accelerometer | Z | Standard deviation |
| 47 | `frequency_body_accelerometer_jerk_mean_x` | `fBodyAccJerk-mean()-X` | Frequency | Body accelerometer jerk | X | Mean |
| 48 | `frequency_body_accelerometer_jerk_mean_y` | `fBodyAccJerk-mean()-Y` | Frequency | Body accelerometer jerk | Y | Mean |
| 49 | `frequency_body_accelerometer_jerk_mean_z` | `fBodyAccJerk-mean()-Z` | Frequency | Body accelerometer jerk | Z | Mean |
| 50 | `frequency_body_accelerometer_jerk_std_x` | `fBodyAccJerk-std()-X` | Frequency | Body accelerometer jerk | X | Standard deviation |
| 51 | `frequency_body_accelerometer_jerk_std_y` | `fBodyAccJerk-std()-Y` | Frequency | Body accelerometer jerk | Y | Standard deviation |
| 52 | `frequency_body_accelerometer_jerk_std_z` | `fBodyAccJerk-std()-Z` | Frequency | Body accelerometer jerk | Z | Standard deviation |
| 53 | `frequency_body_gyroscope_mean_x` | `fBodyGyro-mean()-X` | Frequency | Body gyroscope | X | Mean |
| 54 | `frequency_body_gyroscope_mean_y` | `fBodyGyro-mean()-Y` | Frequency | Body gyroscope | Y | Mean |
| 55 | `frequency_body_gyroscope_mean_z` | `fBodyGyro-mean()-Z` | Frequency | Body gyroscope | Z | Mean |
| 56 | `frequency_body_gyroscope_std_x` | `fBodyGyro-std()-X` | Frequency | Body gyroscope | X | Standard deviation |
| 57 | `frequency_body_gyroscope_std_y` | `fBodyGyro-std()-Y` | Frequency | Body gyroscope | Y | Standard deviation |
| 58 | `frequency_body_gyroscope_std_z` | `fBodyGyro-std()-Z` | Frequency | Body gyroscope | Z | Standard deviation |
| 59 | `frequency_body_accelerometer_magnitude_mean` | `fBodyAccMag-mean()` | Frequency | Body accelerometer magnitude | None | Mean |
| 60 | `frequency_body_accelerometer_magnitude_std` | `fBodyAccMag-std()` | Frequency | Body accelerometer magnitude | None | Standard deviation |
| 61 | `frequency_body_accelerometer_jerk_magnitude_mean` | `fBodyBodyAccJerkMag-mean()` | Frequency | Body accelerometer jerk magnitude | None | Mean |
| 62 | `frequency_body_accelerometer_jerk_magnitude_std` | `fBodyBodyAccJerkMag-std()` | Frequency | Body accelerometer jerk magnitude | None | Standard deviation |
| 63 | `frequency_body_gyroscope_magnitude_mean` | `fBodyBodyGyroMag-mean()` | Frequency | Body gyroscope magnitude | None | Mean |
| 64 | `frequency_body_gyroscope_magnitude_std` | `fBodyBodyGyroMag-std()` | Frequency | Body gyroscope magnitude | None | Standard deviation |
| 65 | `frequency_body_gyroscope_jerk_magnitude_mean` | `fBodyBodyGyroJerkMag-mean()` | Frequency | Body gyroscope jerk magnitude | None | Mean |
| 66 | `frequency_body_gyroscope_jerk_magnitude_std` | `fBodyBodyGyroJerkMag-std()` | Frequency | Body gyroscope jerk magnitude | None | Standard deviation |

The table contains 66 rows, numbered in output order. For every row, the tidy
variable in the second column is the name shared by
[`tidy_data.txt`](tidy_data.txt) and [`tidy_merged_data.txt`](tidy_merged_data.txt).

## 5. Calculated summary

Let $D_{i,j}$ be the value in row $i$ of
[`tidy_merged_data.txt`](tidy_merged_data.txt) for numeric feature $j$, and
let $G_{s,a}$ be the set of rows with subject $s$ and activity $a$. The
final data set contains, for each of 30 subjects, 6 activities, and 66
features:

$$
T_{s,a,j} = \frac{1}{n_{s,a}} \sum_{i \in G_{s,a}} D_{i,j},
\qquad
n_{s,a} = |G_{s,a}|.
$$

Here $T_{s,a,j}$ is the cell in [`tidy_data.txt`](tidy_data.txt) for subject
$s$, activity $a$, and feature $j$. Every one of the 66 features is
aggregated with the arithmetic mean in the same way. There are 180 unique
subject-activity combinations, each appearing exactly once. The script uses
`aggregate(..., by = list(subject, activity), FUN = mean)` in base R.

All windows in a group have equal weight; groups are not weighted by their
size, and no additional weighting, standardization, or balancing is applied.
The number of windows per group varies from 36 to 95 (median 54.5), because the
number of original windows differs by subject and activity. Group sizes are not
stored as a column in the tidy data. There are no overall summary rows and no
extra calculated statistics in the output files.

The final tidy data is computed from the step-4 data in the same script run,
not by rereading the text output. Its column names are inherited unchanged from
the merged data; therefore each `_mean` column is the group mean of a source
mean feature and each `_std` column is the group mean of a source standard
deviation feature.

## 6. Validation and source-data notes

The pipeline contains explicit checks that stop execution if an invariant is
violated. The final outputs satisfy:

- Exact dimensions: 10,299 x 68 for the merged window-level data and 180 x 68
  for the final tidy data.
- Exactly 68 columns in the same order in both files: two identifiers and 66
  unique numeric features; 33 `_mean` and 33 `_std` feature names.
- No missing or non-finite feature values, no duplicate column names, and all
  feature values within the documented normalized range [-1, 1].
- Subject coverage 1-30, all six activity labels present in the expected factor
  order, and all 180 subject-activity combinations present exactly once in
  `tidy_data.txt` without repeated group rows.
- Rows sorted by subject and then ordered activity; 7,352 training and 2,947
  test windows were used, for 10,299 in total.

During preparation, the 66 kept columns in `tidy_merged_data.txt` were also
compared directly with the corresponding raw `X_train`/`X_test` columns after
the same sort: the maximum absolute difference was 0. The 180 group means were
independently recomputed from the raw data and agreed with `tidy_data.txt` to
within 5.6 x 10^-16.

Two source details are worth recording:

- `features.txt` contains repeated names among some excluded
  `bandsEnergy()` features (these duplicate names do not identify axes).
  None of those duplicated names is among the 66 selected features; all 66
  selected original names are unique. The script selects by column index and
  validates the selected subset, rather than requiring all 561 original names
  to be unique.
- Three original frequency-domain magnitude signals (six features, each with a
  mean and a standard-deviation version) have names containing `BodyBody`:
  `fBodyBodyAccJerkMag-mean()`, `fBodyBodyAccJerkMag-std()`,
  `fBodyBodyGyroMag-mean()`, `fBodyBodyGyroMag-std()`,
  `fBodyBodyGyroJerkMag-mean()`, and `fBodyBodyGyroJerkMag-std()`.
  Their descriptive names use a single `body` token. The exact
  mapping is preserved in Section 4.3 and in `feature_mapping.csv`.

## 7. Files, reproduction, and attribution

| File | Role |
|---|---|
| [`run_analysis.R`](run_analysis.R) | Complete base-R pipeline; creates all three generated files from the source. |
| [`tidy_data.txt`](tidy_data.txt) | Final 180-row tidy data set (subject-activity means). |
| [`tidy_merged_data.txt`](tidy_merged_data.txt) | 10,299-row merged window-level data set. |
| [`feature_mapping.csv`](feature_mapping.csv) | 66-row mapping with fields `original_column_index`, `original_feature`, and `tidy_variable`. Index is the 1-based column position in the original 561-column feature vector. |
| [`README.md`](README.md) | Overview, run instructions, pipeline explanation, and source credit. |
| [`.gitignore`](.gitignore) | Ignore rules for downloaded raw data and local R/OS artifacts. |

The pipeline was run and verified with R 4.6.2 on Windows, using only base R.
From the repository root, `Rscript run_analysis.R` performs all steps and
overwrites the three generated files. Output is deterministic. No manual
editing is required between steps.

The UCI HAR dataset is third-party data; please acknowledge and cite the
original authors:

> Davide Anguita, Alessandro Ghio, Luca Oneto, Xavier Parra and Jorge L.
> Reyes-Ortiz. Human Activity Recognition on Smartphones using a Multiclass
> Hardware-Friendly Support Vector Machine. International Workshop of Ambient
> Assisted Living (IWAAL 2012), Vitoria-Gasteiz, Spain, December 2012.
