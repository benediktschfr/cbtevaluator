# cbtevaluator

Evaluate psychometric questionnaires over the course of a cognitive behavioral therapy.

cbtevaluator recognises questionnaires in a data set by the names of their item columns, scores them, plots the course over time and, for routine care, works directly with a LimeSurvey installation: pick a patient, download and evaluate the answers, send invitations. A small terminal program (`cbt`) wraps this workflow.

* Works on any data frame. LimeSurvey is one data source, not a requirement.
* Instruments are declared, not hard-wired. A new questionnaire is one short file.
* Patient data stays on your machine. Credentials are read from environment variables.

## Installation

```r
# from a local copy of the repository
devtools::install()
```

The terminal program `cbt` needs Node.js 20 or newer. Install it once after installing or updating the package:

```r
cbtevaluator::install_cbt()
```

If Node.js is missing, the function says so and explains how to get it (download from <https://nodejs.org/en/download>, `winget install OpenJS.NodeJS.LTS` on Windows, `brew install node` on macOS). The R functions work without Node.js.

## Use in R

Instruments are found by column name. `gad7_1`, `gad7_01`, `gad_7_1` and `GAD7[1]` all refer to item 1 of the GAD-7.

```r
library(cbtevaluator)

data <- data.frame(
  gad7_1 = c(2, 1), gad7_2 = c(1, 1), gad7_3 = c(3, 0), gad7_4 = c(2, 1),
  gad7_5 = c(1, 0), gad7_6 = c(2, 1), gad7_7 = c(1, 0),
  date = as.Date(c("2026-01-10", "2026-02-10"))
)

detect_instruments(data)                 # what is in the data, and is it complete?
score_instruments(data, date = "date")   # scores in long format
```

`detect_instruments()` reports one status per instrument:

| Status | Meaning |
|---|---|
| `complete` | all items present with valid values |
| `partial` | at least half of the items present; scored only with `allow_partial = TRUE` |
| `values_out_of_range` | all items present, but answers do not fit the instrument (probably a different questionnaire) |
| `ambiguous` | the same columns fit more than one instrument; nothing is guessed |
| `absent` | not in the data |

`score_instruments()` returns one row per measurement and scale (`row`, optional `id` and `date`, `instrument`, `scale`, `score`), which feeds straight into ggplot2, dplyr or a spreadsheet. Instruments that cannot be scored raise a warning instead of being skipped silently.

### Custom plots from the scores

```r
library(ggplot2)

scores <- score_instruments(data, date = "date")
ggplot(scores, aes(date, score)) +
  geom_line() +
  geom_point() +
  facet_wrap(~ instrument + scale)
```

## Use with LimeSurvey

Enable the JSON-RPC interface in LimeSurvey (global settings) and put the credentials into your `.Renviron`:

```
LIM_URL=https://your-server/index.php/admin/remotecontrol
LIM_USER=your-user
LIM_PW=your-password
```

Patients are surveys whose title looks like `Lastname, Firstname`. Question codes in the survey have to follow the item naming of the instrument (`gad7`, `bdi1` ... `bdi21`, `lsas`, and so on, see the table below); group names are not used.

```r
list_patients()
evaluate_patient(survey_id = 123456, title = "Lastname, Firstname")
invite_patient(survey_id = 123456, first = FALSE)   # TRUE = first invitation
```

`evaluate_patient()` downloads the completed responses, cleans them, scores every recognised instrument and writes a folder per patient: `01-rohdaten` (raw data and scores as CSV) and `02-abbildungen` (one figure per instrument, only with more than one measurement). Patients without answers yet are reported, not treated as errors. Columns that belong to no known instrument are listed so nothing is dropped unnoticed.

Sending an invitation sends real e-mail. Test with an address you control first.

## The `cbt` terminal program

```
cbt                          start screen with menu
cbt auswerten [name]         load, evaluate and plot one patient
cbt auswerten --alle         all patients
cbt einladen [name]          send an invitation or reminder (asks for confirmation)
cbt instrumente              list known instruments
```

The name is part of `Lastname, Firstname`; case, umlauts and word order do not matter. If several patients match, you pick from a list you can filter by typing. `--ausgabe <folder>` sets where the patient folders are written, `--ja` skips the confirmation when inviting, `--erstmalig` marks a first invitation. The interface is in German.

## Supported instruments

| Id | Instrument | Items | Scales |
|---|---|---|---|
| `asrs` | ASRS v1.1 symptom checklist | 18 | `screener` (Part A, items 1-6, count of marks in shaded answers; 4 or more is positive) |
| `bai` | Beck Anxiety Inventory | 21 | `total` |
| `bdi_ii` | Beck Depression Inventory II | 21 | `total` |
| `bdi_v` | Beck Depression Inventory V | 20 | `total` |
| `bsl_23` | Borderline Symptom List 23 | 23 | `total` |
| `ede_q` | Eating Disorder Examination Questionnaire | 28 | four subscale means, `global`, items 13-18 on item level |
| `gad_7` | GAD-7 | 7 | `total` |
| `ies_r` | Impact of Event Scale Revised | 22 | `intrusion`, `vermeidung`, `hyperarousal` |
| `lsas` | Liebowitz Social Anxiety Scale | 48 | `fear_anxiety`, `avoidance`, `total` |
| `mk_hai` | Health Anxiety Inventory (MK-HAI) | 14 | `total` |
| `mom_ai` | Mind over Mood Anxiety Inventory | 24 | `total` |
| `mom_di` | Mind over Mood Depression Inventory | 19 | `total` |
| `oci_r` | Obsessive-Compulsive Inventory Revised | 18 | `total` |
| `pswq_d` | Penn State Worry Questionnaire (German) | 16 | `total` (5 items reverse-scored) |
| `therapieerfolg` | Therapy success and distress, four single questions | 4 | reported as they are |
| `wai_sr` | Working Alliance Inventory, short revised | 12 | `bond`, `tasks`, `goals` |
| `who_5` | WHO-5 Well-Being Index | 5 | `total` (0-100) |
| `wi_d` | Whiteley Index, German | 14 | `total` |

Scoring rules (missing-value handling, reverse items, answer codes) are documented in the instrument's file under `R/inst-<id>.R`. Check them against the manual of the version you use before relying on them clinically.

## Extending the package

### Add an instrument

An instrument is a function named `instrument_<id>()` that returns a declaration made with `new_instrument()`. The package finds all such functions automatically, so a new instrument needs no registration, no export and no changes elsewhere.

1. Create `R/inst-<id>.R`:

```r
instrument_ews <- function() {
  new_instrument(
    id = "ews",
    label = "Example Worry Scale",
    prefix = "ews",                 # columns ews_1 ... ews_5
    dims = 5,                       # number of items
    values = 0:3,                   # valid answers, NULL skips the check
    score = score_sum(reverse = "ews_2", range = c(0, 3)),
    plot = list(y_range = c(0, 15))
  )
}
```

2. Run `devtools::test()`. The generic tests check that every registered instrument is detected as itself and is not mistaken for another one, and that a figure can be drawn for it.
3. Add a line to `NEWS.md`.

What the declaration can express:

| Argument | Purpose |
|---|---|
| `prefix` | one or more accepted column prefixes (`c("gad7", "gad_7")`); the first is canonical |
| `dims` | items per index: `7` for `x_1 ... x_7`, `c(24, 2)` for `x_1_1 ... x_24_2` |
| `values` | valid answers; data outside this set is not mistaken for the instrument |
| `value_items` | check only these items (for instruments that mix rating and count items) |
| `block` | allow a LimeSurvey block number inside the name (`edeq2_13` is item 13 of `edeq`) |
| `items` | explicit column names instead of prefix and dims (see `R/inst-therapieerfolg.R`) |
| `coerce` | how to turn raw columns into numbers (the BDI-II reads codes like `1a`) |
| `score` | a scoring function, see below |
| `plot` | hints for the generic figure: `y_range`, `hlines`, `scale_labels` |

Scoring helpers:

```r
score_sum()                                        # total of all items
score_sum(multiplier = 4)                          # e.g. WHO-5
score_sum(reverse = c("pswqd_1", "pswqd_3"), range = c(1, 5))
score_subscales(                                   # subscales as sums or means
  fear = paste0("ews_", 1:3),
  avoidance = paste0("ews_", 4:5),
  fun = "mean", max_missing = 0.5, total = TRUE
)
```

For anything else, `score` is a plain function. It receives a data frame of numeric items named like the canonical items (`ews_1`, ...) and returns a named list with one numeric vector per scale:

```r
score = function(items) {
  list(total = rowSums(items), screener = rowSums(items >= 2))
}
```

See `R/inst-edeq.R` (missing-value rules, overlapping subscales) and `R/inst-asrs.R` (screener with item-specific thresholds) for realistic examples.

### Add an instrument without touching the package

Pass your own registry, a list of instruments.

```r
registry <- c(instrument_registry(), list(ews = instrument_ews()))

detect_instruments(data, registry = registry)
score_instruments(data, registry = registry)
evaluate_patient(survey_id, title, registry = registry)
```

The `cbt` program uses the instruments built into the package, so an instrument that should show up there belongs into the package.

### Plots

Every instrument gets a generic figure: a line with points over time, one panel per scale, each showing the full possible score range. With `score_sum()` and `score_subscales()` the range follows from `values` and the number of items; instruments with their own scoring function declare `y_range`. The `plot` argument of `new_instrument()` adjusts the figure:

```r
plot = list(
  y_range = c(0, 21),                         # only needed for custom scoring
  hlines = c(5, 10, 15),                      # dashed reference lines (cut-offs)
  scale_labels = c(total = "Gesamtwert")      # panel titles
)
```

For a layout of its own, set `fun` to a function `(scores, instrument)` that returns a ggplot or patchwork object, and `height` (cm) if it needs more room. `scores` is the long score table of that instrument. See `R/inst-edeq.R` and `R/inst-therapieerfolg.R`.

### Add a command to `cbt`

The terminal program (in `inst/cli/`) is a thin Node.js layer. All logic lives in R and is reached through `serve()`, which reads one JSON request per line and answers with one JSON line (`{"id": 1, "method": "ping", "params": {}}`). To expose a new function, add a method to `.backend_methods()` in `R/backend.R`, then call it from `inst/cli/bin/cbt.js` with `backend.call("method", params)`. Bump `.protocol` in `R/backend.R` and `PROTOCOL` in `inst/cli/src/backend.js` together if a change breaks the contract. Run the program from a source checkout with `node inst/cli/bin/cbt.js`; it then loads the package from source.

## Development

```r
devtools::load_all()
devtools::test()
devtools::document()
```

The older functions `lime_eval_*()`, `lime_plot_*()` and `lime_evaluate_instruments()` are kept for now. A test compares the new scoring with them for every instrument that has an old counterpart.

## Notes on instruments and data

The package contains scoring code only, no item texts. Questionnaires may be protected by copyright; make sure you are allowed to use the ones you deploy. Processing patient data brings data protection duties (storage, access, consent) that this software does not handle for you.

## License

MIT, see [LICENSE.md](LICENSE.md).
