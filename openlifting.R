# ----- [Libraries (Used / Unused)] -----
library(dplyr)
library(ggplot2)

windowsFonts(calibri_light = windowsFont("Calibri Light"))

# ----- [Downloading Data set] -----

#Creates data/raw and data/clean directories while suppressing warnings, recursive tells R to create missing parent folders.
dir.create("data/raw", recursive = TRUE, showWarnings = FALSE)
dir.create("data/clean", recursive = TRUE, showWarnings = FALSE)

# Checks if the zip file exists, if it doesn't then it downloads it
if (!file.exists("data/raw/openpowerlifting-latest.zip")) {download.file(url = "https://openpowerlifting.gitlab.io/opl-csv/files/openpowerlifting-latest.zip", destfile = "data/raw/openpowerlifting-latest.zip", mode = "wb")}

# Unzips the downloaded folder
unzip(zipfile = "data/raw/openpowerlifting-latest.zip", exdir = "data/raw/")

# Because openpowerlifting updates often, the extracted .csv file needs to be renamed.
# Data below taken from https://stackoverflow.com/questions/74713794/what-is-the-meaning-of-recursive-and-full-names-in-the-list-files-function
extract <- list.files(path = "data/raw", pattern = "^openpowerlifting.*\\.csv$", recursive = TRUE, full.names = TRUE)

# Data below taken from https://stackoverflow.com/questions/74713794/what-is-the-meaning-of-recursive-and-full-names-in-the-list-files-function

# Automatically renames the .csv file if the length of the name is over 0.
# File manipulation can be found here: https://stat.ethz.ch/R-manual/R-devel/library/base/html/files.html, got the idea of using length() from my Intro Comp Sci class.
if (length(extract) > 0 && !file.exists("data/raw/openpowerlifting.csv")) {file.rename(from = extract[1], to = "data/raw/openpowerlifting.csv")}


# ----- [Setting up data set] -----

openlift <- read.csv("data/raw/openpowerlifting.csv", stringsAsFactors = TRUE)

# ----- [Data Cleaning] -----

# --- [Separating needed columns from unneeded columns] ---

# Listing the columns I want to be seperated so I can focus on this data specifically.
Needed <- c("Sex","Event","Equipment","Age","BodyweightKg","Squat1Kg", "Squat2Kg", "Squat3Kg", "Best3SquatKg","Bench1Kg", "Bench2Kg", "Bench3Kg", "Best3BenchKg","Deadlift1Kg", "Deadlift2Kg", "Deadlift3Kg", "Best3DeadliftKg","TotalKg","Dots", "Wilks","Date","Tested","Country","State")

# Storing the trimmed version as a new data frame.
openlifttrim <- openlift %>% select(any_of(Needed))

# Ensuring all dates are in the same format. (precaution)
openlifttrim$Date <- as.Date(openlifttrim$Date)

# Convert fake made up units (Kg) to actual people units (Lbs)
openlifttrim <- openlifttrim %>% mutate(across(ends_with("Kg"), ~ .x * 2.20462)) %>% rename_with (~sub("Kg$", "Lbs", .x), ends_with( "Kg"))

# Eliminates all untested lifters 
openlifttrim <- openlifttrim %>% filter(Tested == "Yes")

# ----- [Part 3 Requirements] -----

# --- [Writing the clean .csv] ---
write.csv(openlifttrim, "data/clean/openpowerliftingclean.csv", row.names = FALSE)

# --- [Graph Creation] ---
opencountry <- openlifttrim %>% filter(!is.na(Country), Country != '', !is.na(BodyweightLbs), BodyweightLbs > 0, !is.na(TotalLbs), TotalLbs > 0)

# Creates a segregated and refined data set, set up work for graphing.
strongestcountries <- opencountry %>% filter(Event =="SBD", !is.na(Dots), Dots > 0) %>% group_by(Country) %>%
  summarise(lifternumbers = n (),
            dotsaverage = mean(Dots),
            .groups = "drop") %>% filter(lifternumbers >= 100) %>% slice_max(dotsaverage, n = 10)
                                                                                                  

ggplot(strongestcountries, aes(x = reorder(Country, dotsaverage), y = dotsaverage)) +
  geom_bar(stat = "identity", fill = "red") +
  coord_flip() +
  labs(title = "Strongest Countries in Powerlifting",
       x = "Country Name",
       y = "Average Dots Score"
       ) +
  theme(
    plot.title = element_text(family = "Calibri light", size = 18),
    axis.title = element_text(family = "Calibri light", size = 16)
  )

# ----- [Data Analysis] -----

# ----- [Total Lifts per Body weight] -----

# Creates a data frame for the trinity events.
opentrinityequ <- openlifttrim %>% filter( Event == "SBD", !is.na(BodyweightLbs), BodyweightLbs > 0, !is.na(TotalLbs), TotalLbs > 0, Equipment %in% c ("Raw", "Wraps", "Single-ply", "Multi-ply"))
opentrinity <- openlifttrim %>% filter( Event == "SBD", !is.na(BodyweightLbs), BodyweightLbs > 0, !is.na(TotalLbs), TotalLbs > 0)

ggplot(opentrinityequ, aes(x = BodyweightLbs, y = TotalLbs, color = Equipment)) +
  geom_smooth(method = "gam", se = TRUE, linewidth = 2) +
  labs(title = "Total Lifts to Bodyweight with Equipment",
       x = "Bodyweight (Lbs)",
       y = "Total Weight Lifted (Lbs)",
       color = "Equipment"
  ) +
  theme(
    plot.title = element_text(family = "Calibri light", size = 18),
    axis.title = element_text(family = "Calibri light", size = 16)
  )

ggplot(opentrinity, aes(x = BodyweightLbs, y = TotalLbs)) +
  geom_smooth(method = "gam", se = TRUE, linewidth = 2) +
  labs(title = "Total Lifts to Bodyweight",
       x = "Bodyweight (Lbs)",
       y = "Total Weight Lifted (Lbs)",
  ) +
  theme(
    plot.title = element_text(family = "Calibri light", size = 18),
    axis.title = element_text(family = "Calibri light", size = 16)
  )

# ----- [Bodyweight-to-lift Ratios] -----

# Creates a date frames for individual lifters strength to body weight
openbench <- openlifttrim %>% filter(!is.na(BodyweightLbs), BodyweightLbs > 0, !is.na(Best3BenchLbs), Best3BenchLbs >0)
opensquat <- openlifttrim %>% filter(!is.na(BodyweightLbs), BodyweightLbs > 0, !is.na(Best3SquatLbs), Best3SquatLbs >0)
opendead <- openlifttrim %>% filter(!is.na(BodyweightLbs), BodyweightLbs > 0, !is.na(Best3DeadliftLbs), Best3DeadliftLbs >0)

ratiolift <- bind_rows(opensquat %>% filter(Event %in% c("SBD", "S")) %>% mutate(Lift = "Squat", Ratio = Best3SquatLbs / BodyweightLbs, .keep = "none"),
                       openbench %>% filter(Event %in% c("SBD", "B")) %>% mutate(Lift = "Bench", Ratio = Best3BenchLbs / BodyweightLbs, .keep = "none"),
                       opendead %>% filter(Event %in% c("SBD", "D")) %>% mutate(Lift = "Deadlift", Ratio = Best3DeadliftLbs / BodyweightLbs, .keep = "none") %>%
                       filter(!is.na(Ratio), Ratio > 0.2, Ratio < 6) %>%
                       mutate(Lift = factor(Lift, levels = c("Squat", "Bench", "Deadlift"))))

ggplot(ratiolift, aes(x = Lift, y = Ratio, fill = Lift)) +
  geom_boxplot(outlier.alpha = 0.05, width = 0.55) +
  labs(
    title = "Lift / Bodyweight Ratio Distribution (Tested)",
    x = NULL,
    y = "Lift / Bodyweight Ratio"
  ) +
  theme_minimal() +
  theme(legend.position = "none")

ratioliftgender <- bind_rows(
  opensquat %>% filter(Event %in% c("SBD", "S"), Sex %in% c("M", "F")) %>% mutate(Sex, Lift = "Squat", Ratio = Best3SquatLbs / BodyweightLbs, .keep = "none"),
  openbench %>% filter(Event %in% c("SBD", "B"), Sex %in% c("M", "F")) %>% mutate(Sex, Lift = "Bench", Ratio = Best3BenchLbs / BodyweightLbs, .keep = "none"),
  opendead %>% filter(Event %in% c("SBD", "D"), Sex %in% c("M", "F")) %>% mutate(Sex, Lift = "Deadlift", Ratio = Best3DeadliftLbs / BodyweightLbs, .keep = "none")) %>%
  filter(!is.na(Ratio), Ratio > 0.2, Ratio < 6) %>% mutate(Lift = factor(Lift, levels = c("Squat", "Bench", "Deadlift")), Sex = factor(recode(as.character(Sex), "M" = "Male", "F" = "Female"), levels = c("Female", "Male")))

ggplot(ratioliftgender, aes(x = Lift, y = Ratio, fill = Lift)) +
  geom_boxplot(outlier.alpha = 0.05, width = 0.55) +
  facet_wrap(~Sex) +
  labs(
    title = "Lift / Bodyweight Ratio Distribution by Gender (Tested)",
    x = NULL,
    y = "Lift / Bodyweight Ratio"
  ) +
  theme_minimal() +
  theme(legend.position = "none")

# ----- [Checking Data / Events] -----

# This code is for checking, doesn't need to be run.

colSums(is.na(openlifttrim[, c("BodyweightKg", "TotalKg", "Dots", "Wilks", "Country")]))
table(openlifttrim$Event, useNA = "ifany")
sum(openlifttrim$Country == "", na.rm = TRUE)
# ----- [Descriptions] -----

# Sex             - Competitive gender category
# Equipment       - Supportive gear (i.e. Wraps, straps)
# Age             - Lifters Exact age at time of competing (may have .5 if birthyear is unknown)
# AgeClass        - Competitive Age Bracket
# BirthYearClass  - Age bracket by birth year
# BodyweightKG    - Body weight in made up units (Kg :(, convert this trash))
# SquatXKg        - Weighted attempts per 1st, 2nd, 3rd, 4th attempt (4th will be removed since its not related to TotalKg)
# Best3SquatKG    - Heaviest squat among first three attempts
# BenchXKg        - Same rules as Squat
# Best3BenchKG    - Same rules as Best3SquatKg
# DeadliftxKg     - Same rules as Squat
# Best3DeadliftKg - Same rules as Best3SquatKg
# TotalKg         - Sum of Best3SquatKg, Best3BenchKg, and Best3DeadliftKg
# Country         - Lifter's home country
# State           - Lifter's home state, province, or region
# Date            - Date of Competition

# ----- [Event Translation] -----

# B     - Bench event
# BD    - Bench / Dead lift event
# D     - Deadlift event
# S     - Squat event
# SB    - Squat / Bench event
# SBD   - Trinity event
# SD    - Squat / Dead lift event