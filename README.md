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

### Evaluate a person's course in one step

```r
evaluate_data(data, "Muster, Max", out_dir = "auswertungen", date = "date")
```

Writes the data, the scores and one figure per instrument, for data from any source (a CSV export of another survey tool, for example). Dates have to be `Date` values or `YYYY-MM-DD` text. `evaluate_patient()` does the same after downloading from LimeSurvey.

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

Patients are surveys whose title looks like `Lastname, Firstname`. Question codes in the survey have to follow the item naming of the instrument (`gad7`, `ocir_1` ..., `lsas`, and so on, see [INSTRUMENTS.md](INSTRUMENTS.md)); group names are not used.

```r
list_patients()
evaluate_patient(survey_id = 123456, title = "Lastname, Firstname")
list_participants(survey_id = 123456)               # who gets the e-mail, last invitation
invite_patient(survey_id = 123456, first = FALSE)   # TRUE = first invitation
```

`evaluate_patient()` downloads the completed responses, cleans them, scores every recognised instrument and writes a folder per patient: `01-rohdaten` (raw data and scores as CSV) and `02-abbildungen` (one figure per instrument, only with more than one measurement). Patients without answers yet are reported, not treated as errors. Columns that belong to no known instrument are listed so nothing is dropped unnoticed.

Sending an invitation sends real e-mail. Test with an address you control first.

## One survey per patient, questionnaires switched on and off

Keep one **template survey** (`therapie-evaluation`, not activated) that holds every questionnaire you might use, each as its own question group. The groups switched on in the template are what a new patient gets. The others are hidden (group condition `0`) and can be switched on at any time, also in an active survey. Nothing is lost when a questionnaire is switched off: earlier answers stay and the course continues when it is switched on again.

Use `{ATTRIBUTE_1}` as the first line of the invitation text of the template. It is filled with the salutation of each patient.

The same steps are available as R functions:

```r
update_template("path/to/lsg-files", dry_run = TRUE)   # what is missing in the template?
create_patient("Muster", "Max", "max@example.org", "Lieber Herr Muster", invite = TRUE)
survey_groups(survey_id)                               # what does the patient see?
set_survey_groups(survey_id, c("WHO-5", "BAI"))
```

## The `cbt` terminal program

| Command | What it does |
|---|---|
| `cbt` | start screen with a menu of everything below |
| `cbt neu` | set up a new patient from the template |
| `cbt einladen [name]` | choose questionnaires, send or re-send the invitation |
| `cbt auswerten [name]` | load, evaluate and plot answers |
| `cbt vorlage` | import missing questionnaires into the template |
| `cbt instrumente` | list the instruments that can be evaluated |

`cbt --help` shows all options. The interface is in German. Lists are used with the arrow keys, Space ticks an entry, Enter confirms, Ctrl+C or Esc cancels.

**Names.** `[name]` is any part of `Lastname, Firstname`; case, umlauts and word order do not matter. If several patients match, or you give no name, you pick from a list that you can filter by typing.

### `cbt neu`: new patient

Asks for last name, first name, e-mail address, salutation (`Liebe Frau …`, `Lieber Herr …`, `Hallo …` or your own text; nothing is guessed from the name) and the questionnaires, grouped by area and pre-ticked as in the template. After a summary you choose:

- **Anlegen und Einladung senden**: create and send the first invitation right away
- **Nur anlegen**: create only, invite later with `cbt einladen`
- **Abbrechen**: nothing happens

The template is copied and renamed to `Lastname, Firstname`, restricted to participants with an access code (whatever the template says), activated with date stamps and without anonymisation, and the patient is added as the only participant with a generated code. A title that already exists is refused. If a step fails after copying, the message names the survey ID so you can check or delete it in LimeSurvey.

`cbt neu` needs an interactive terminal.

### `cbt einladen`: invite and choose questionnaires

1. Shows who receives the e-mail and when they were last invited or reminded. Addresses that LimeSurvey marks as faulty, and surveys that can be opened without an access code, are warned about.
2. Asks whether this is the first invitation or the same one again.
3. Offers the questionnaires of the survey, grouped by area, with the currently active ones ticked. Tick an additional one for a particular week, untick it the next time.
4. Asks for confirmation. Only then are the questionnaires switched and the e-mail sent; if you decline, nothing changes.

| Option | Effect |
|---|---|
| `--erstmalig` | first invitation, skips the question |
| `--ja` | send without confirmation; the questionnaires stay as they are |

Without an interactive terminal both options are needed for a first invitation. A repeated invitation cannot be sent from a script.

Sending an invitation sends real e-mail. Test with an address you control first.

### `cbt auswerten`: evaluate

| Option | Effect |
|---|---|
| `--alle` | all patients |
| `--nur-neue` | only patients with new or changed answers (all patients if no name is given) |
| `--ausgabe <folder>` | where the patient folders are written (default: current folder) |

For each patient a folder is written with `01-rohdaten` (`rohdaten.csv` with the answers, `auswertung.csv` with the scores) and `02-abbildungen` (one figure per instrument, only with more than one measurement). The terminal shows the latest score of each scale next to the previous one, lists incomplete instruments and columns that belong to no known instrument, and offers to open the folder. Rounds in which a questionnaire was switched off are left out of its figure.

`--nur-neue` compares with the files already in the output folder, so use the same folder every time.

### `cbt vorlage`: maintain the template

Lists what is in the template and what new patients get, then compares with a folder of LimeSurvey group files (`.lsg`). Missing questionnaires are imported **switched off** after you confirm. A hard-coded salutation such as `Liebe Frau {LASTNAME}` in the invitation text is replaced by `{ATTRIBUTE_1}`. The template must not be activated.

| Option | Effect |
|---|---|
| `--instrumente <folder>` | folder with the `.lsg` files; otherwise `CBT_INSTRUMENTE`, otherwise you are asked |

Which questionnaires are on by default, and their order, is set in LimeSurvey. Changes to the template apply to patients created afterwards, not to existing surveys.

### `cbt instrumente`: what can be evaluated

Lists every instrument with item count and column prefix. See [INSTRUMENTS.md](INSTRUMENTS.md) for details.

### Settings

| Environment variable | Meaning |
|---|---|
| `LIM_URL`, `LIM_USER`, `LIM_PW` | LimeSurvey access (required) |
| `CBT_VORLAGE` | title of the template survey (default `therapie-evaluation`) |
| `CBT_INSTRUMENTE` | folder with the `.lsg` files |
| `CBT_RSCRIPT` | path to `Rscript` if it is not on the `PATH` |

## Adding a questionnaire to one patient's survey later

Usually there is nothing to do: the survey is a copy of a template that holds all questionnaires, so tick the questionnaire in `cbt einladen`.

The exception is a survey that does not contain it, because the questionnaire is new or the survey is older than the template. LimeSurvey cannot import into an active survey, and its API cannot deactivate one, so this is done by hand. **Deactivating archives answers and participant list; both have to be restored.** The menu names below follow the LimeSurvey manual and differ between versions. This procedure has not been tested with this package, so try it on a test survey first.

1. **Save the current state.** Run `cbt auswerten <name>` and note the number of measurements. In LimeSurvey, also export the survey as survey archive (`.lsa`).
2. **Deactivate.** Choose *Deactivate survey*, not *Stop / pause*, which does not unlock the structure.
3. **Import the group.** Add a question group and import the `.lsg` file. Do not change or remove existing questions, otherwise their old answers may not come back.
4. **Reactivate and keep the answers.** Choose *Reactivate*, *Keep existing responses* and the latest response table. In the classic editor: activate, then *Responses → Import → Import responses from an archived response table*. Keep date stamps on and anonymisation off.
5. **Restore the participant list.** Under *Participants → Restore options* choose the archived list and *Restore*. Do this before adding anyone or creating a new list; the access code and the old link then stay valid.
6. **Set the access mode to closed** again.
7. **Check.** `cbt auswerten <name>` has to report the same number of measurements as in step 1. `cbt einladen <name>` has to show the participant without a warning about open access. Choose the questionnaires there.

For later patients, put the file into your questionnaire folder and run `cbt vorlage`. A questionnaire the package does not know is imported and filled in all the same, but only evaluated once it is [added as an instrument](#add-an-instrument).

Manual: [deactivating](https://help.limesurvey.org/portal/en/kb/articles/survey-deactivation), [importing archived responses](https://www.limesurvey.org/manual/Import_responses), [participant list](https://www.limesurvey.org/manual/Survey_participants).

## Supported instruments

44 questionnaires for depression, anxiety, OCD and trauma, general symptoms and functioning, personality and transdiagnostic constructs, eating, substance use, sleep, ADHD and therapy process. **[INSTRUMENTS.md](INSTRUMENTS.md) lists all of them** with item count, answer values, scales and expected column names. In R, `names(instrument_registry())` gives the ids.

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
    category = "Angst",
    prefix = "ews",                 # columns ews_1 ... ews_5
    dims = 5,                       # number of items
    values = 0:3,                   # valid answers, NULL skips the check
    score = score_sum(reverse = "ews_2", range = c(0, 3)),
    plot = list(y_range = c(0, 15))
  )
}
```

2. Run `devtools::test()`. The generic tests check that every registered instrument is detected as itself and is not mistaken for another one, and that a figure can be drawn for it.
3. Regenerate `INSTRUMENTS.md` (command at the top of `R/overview.R`) and add a line to `NEWS.md`.

What the declaration can express:

| Argument | Purpose |
|---|---|
| `category` | area under which the instrument appears in `INSTRUMENTS.md` |
| `prefix` | one or more accepted column prefixes (`c("gad7", "gad_7")`); the first is canonical |
| `dims` | items per index: `7` for `x_1 ... x_7`, `c(24, 2)` for `x_1_1 ... x_24_2` |
| `values` | valid answers; data outside this set is not mistaken for the instrument |
| `value_items` | check only these items (for instruments that mix rating and count items) |
| `block` | allow a LimeSurvey block number inside the name (`edeq2_13` is item 13 of `edeq`) |
| `items` | explicit column names instead of prefix and dims (see `R/inst-therapieerfolg.R`) |
| `coerce` | how to turn raw columns into numbers (for answer codes that are not plain numbers) |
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

Figures use the package theme. `use_cbt_theme()` applies it to your own ggplot2 plots too, `theme_cbt()` adds it to a single plot.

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
