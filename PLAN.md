# cbtevaluator restructuring plan

Branch: `develop`. This file is the source of truth for the restructuring: update it as decisions are made and work progresses.

## Goals

1. **Instrument detection from column names**, not from LimeSurvey group names. `bdi_1` ... `bdi_21` in any data frame means "evaluate the BDI-II". The core must work without LimeSurvey so other researchers can use it.
2. **Adding an instrument = one file** that declares its items, valid values, scoring and plot.
3. **A nicer, self-built CLI** (clear layout, interactive selection, in the style of `npx skills`), with the logic in testable package functions.

## Target architecture

```
R/instrument.R        new_instrument(), score_sum(), score_subscales()
R/detect.R            normalize_names(), match_columns(), detect_instruments()
R/score.R             score_instruments(): data -> long tibble (row, id, date, instrument, scale, score)
R/inst-<name>.R       one file per instrument: instrument_<name>() constructor
R/registry.R          instrument_registry(): discovers all instrument_*() constructors
R/plot-*.R            generic plot_scales() + custom plots   (phase 3)
R/limesurvey-*.R      API client, only one data source       (phase 4)
R/workflow.R          evaluate_patient(), run_evaluation(), send_invitation()  (phase 5)
exec/praxis.R         thin CLI layer                          (phase 6)
```

Score output is a long tibble, so scorers and plotters no longer share column-name contracts.

### Detection rules

- Normalise names: lower case, non-alphanumerics -> `_` (`BDI[1]`, `bdi.1`, `bdi01`, `bdi_1` are the same item).
- Each instrument has one or more prefix variants and item dimensions (`24 x 2` for LSAS).
- Status per instrument: `complete`, `partial` (>= 50 % of items, evaluated only with `allow_partial = TRUE`), `absent`, `values_out_of_range`, `ambiguous` (the same columns claimed by several complete instruments).
- Never guess on ambiguity. Explicit mapping overrides detection (phase 2).

## Decisions

| Decision | Choice | Why |
|---|---|---|
| Registry | functions `instrument_<id>()` discovered by name | avoids collation-order problems; no manual list to maintain |
| Score format | long tibble | uniform for plotting, export, many participants |
| LimeSurvey group names | fallback only (later) | existing surveys keep working |
| CLI | **Decided: Node frontend (`inst/cli/`, `@clack/prompts`) + persistent R backend** speaking JSON lines over stdio (`cbtevaluator::serve()`) | looks matter most for adoption; the R session stays warm and holds the LimeSurvey session key; backend stays plain R functions so the frontend is swappable |

## LimeSurvey API facts (api.limesurvey.org, RemoteControl handle)

- `export_responses(sSessionKey, iSurveyID, sDocumentType, sLanguageCode = null, sCompletionStatus = 'all', sHeadingType = 'code', sResponseType = 'short', iFromResponseID, iToResponseID, aFields, aAdditionalOptions)`
- `invite_participants(sSessionKey, iSurveyID, aTokenIds = null, bEmail = true, continueOnError = false)`
- `list_questions(sSessionKey, iSurveyID, iGroupID = null, sLanguage = null)`
- **Risk:** `lime_call_api()` sends named params. If the server maps params by position, `sCompletionStatus = "complete"` lands in `sLanguageCode` and `bEmail` lands in `aTokenIds`. Needs a test against the real server. Fix: send positional params with explicit `null`s.

## Phases

- [~] **0. Verify scoring against manuals**: EDE-Q done in the new engine (see log). Still open: BDI-II `starts_with("bdi")` collision with `bdiv` (solved by detection in the new engine, check on migration), `lime_eval_therapieerfolg` column range.
- [~] **1. Core**: testthat setup, `new_instrument()`, detection, long-format scoring; GAD-7 and LSAS as first instruments, with tests.
- [x] **2. Migrate remaining instruments** (scoring, detection, value checks; open: mapping override / `cbtevaluator.yml`, reverse-scored items, deprecate old `lime_eval_*`); mapping override (argument and `cbtevaluator.yml`); item value validation; reverse-scored items; missing-value policy; legacy `lime_eval_*` as deprecated wrappers.
- [~] **3. Generic plotting** (done: generic plot in `R/plot.R` showing the full score range, German scale labels, custom EDE-Q / Therapieerfolg layouts via `plot$fun`; cutoffs/interpretation ranges deferred by the user, not needed for now; if added, values come from the user's manuals, never guessed): `plot_scales()`, cutoffs and `ymax` in the instrument spec; custom plots only for EDE-Q and Therapieerfolg.
- [~] **4. LimeSurvey client** (done: credential loading from any `.Renviron`, session reuse with reconnect, robust export; named params verified on the server, positional `null` params give HTTP 500, so keep named. `list_participants` info is shown before inviting): session helper (`with_lime_session()`), positional params, `list_questions`-based pre-check, source-agnostic `evaluate(data, id, time)`.
- [~] **5. Workflow functions** (done: `list_patients()`, `evaluate_patient()`, `invite_patient()`, generic plot. `--nur-neue` done; `faellig` dropped by the user, as due dates are too individual): per-patient `tryCatch`, status table, output writer (folders, CSV, plots), `benelib` made optional and declared.
- [~] **6. CLI** (frontend skeleton done: menu, `pruefen`, `auswerten`, `instrumente` for CSV files; LimeSurvey commands wait for phase 4/5): commands `liste`, `auswerten`, `einladen` (with `--erstmalig`, confirmation), `instrumente`, `pruefen`; interactive picker for ambiguous patient names.
- [ ] **7. Cleanup**: DESCRIPTION title/description, docs, `NEWS.md`, version bump, copyright note (no item texts in the package).

## Progress log

- 2026-12-10: plan written; phase 1 started.
- 2026-12-10: phase 1 core done: `new_instrument()`, `detect_instruments()`, `score_instruments()`, registry, GAD-7 and LSAS, 21 tests passing. Nothing committed yet.
- Note: local roxygen2 is 8.1.2 but the repo pins 7.3.3; `devtools::document()` rewrites every old man page and `RoxygenNote`. After documenting, revert unrelated `man/` diffs (or agree to upgrade roxygen once).
- Test survey for API work: "Test, Jochen" (survey ID 366219), authorised by the user.
- 2026-12-10: roxygen2 upgraded to 8.1.2 (man pages regenerated, `Config/roxygen2/version` replaces `RoxygenNote`).
- 2026-12-10: EDE-Q migrated per the German manual: subscale mean needs <= 50 % missing items, global = mean of 4 subscale means (max 1 missing), items 13-18 item-level. Engine additions: `block` (LimeSurvey `edeq2_13` naming), `value_items` (skip count items in value check), `score_subscales(fun, max_missing)`. **Item-to-subscale assignment is from the standard scoring sheet (item 8 in both Weight and Shape Concern), not from the pasted text. User to verify against the Auswertungsbogen.** The old code had a typo (`2|2|3|4|5`, restraint item 1 missing) that the new definition fixes; the old `lime_eval_ede_q` is untouched. 34 tests passing.

- 2026-12-10: user confirmed the EDE-Q item assignment (item 8 in two subscales). User chose option A (Node frontend).
- 2026-12-10: backend `R/backend.R` (`serve()`, methods `ping`, `instruments`, `check_file`, `score_file`) and frontend `inst/cli/` (`bin/cbt.js`, `src/backend.js`, `src/ui.js`) built and run end to end on a CSV. Found and fixed a `tibble()` shadowing bug in `detect_instruments()` (`missing` was wrong) via that run; regression test added. 48 R tests passing. The interactive menu prompts could not be exercised in a non-TTY shell, only the non-interactive commands were run.
- **Blocked:** `LIM_URL`, `LIM_USER`, `LIM_PW` are not set in the agent's environment, so the API check with survey 366219 is pending. The user should set them in `~/.Renviron` (not in chat).
- 2026-12-10: added 26 instruments for breadth (44 total) from web research, only those marked as found in sources. **Scoring not yet checked against manuals**; answer coding is the main risk (PSS-10, RSES, EAT-26, ASI-3). Not added: PDSS-SR (no German version confirmed), subscales of ASI-3 and DERS-16 (item assignment unverified), ISR total.
- 2026-12-10: decided to stay with **one package, for use in the user's own practice** (no split into core and practice package). `evaluate_data()` separates evaluation from the LimeSurvey download.
- 2026-12-10: user confirmed that invitations to the test patient work. `cbt einladen` now shows the recipients first (`list_participants()`, checked read-only against survey 366219); protocol version 2.
- **Proposal, not yet approved: changing the questionnaires per round without losing data.** One survey per patient holds every instrument it may need; optional groups are switched via group relevance (`set_group_properties(grelevance = "0"/"1")`), state read with `list_groups`. `import_group`/`delete_group` refuse active surveys (LimeSurvey source), so no injecting at runtime. Open: live write test on survey 366219 (source has no active-survey check for group properties, unverified on the server); a new response per round with token persistence; skip instruments without any answer and connect lines across rounds in which an instrument was off.
- 2026-12-10, verified on the server (user allows free testing and mails on survey 366219): group relevance `0` hides a group in the **active** survey; `import_group` is refused for active surveys; all `.lsg` files in `praxis/99 sonstiges/instrumente` import into a new survey and their codes match the package (LSAS dual scale not checked this way). `set_group_properties` renumbers `group_order` from 0, keeping the order. `invite_participants(bEmail = FALSE)` re-sends the invitation and updates `sent`, it is not a reminder (`remind_participants`). Full cycle confirmed by the user: with WHO-5 off the survey starts fresh without it, the new response has empty WHO-5 cells; switched on again. Invitation fixes and empty-figure handling done. Next: choose extra questionnaires in `cbt einladen`.
- 2026-12-10: **decided: every patient survey holds all instruments**, optional ones switched off. Source is the inactive template `therapie-evaluation` (sid 126983; groups BDI-II, WHO-5, WAI-SR, Therapieerfolg; invitation text hard-codes `Liebe Frau {LASTNAME}`). Proposed: `cbt vorlage` (import missing `.lsg`, set defaults), `cbt neu` (copy template, activate, participant with salutation in `attribute_1`, invite), group choice in `cbt einladen`. Untested: copy keeps relevance and mail texts, activation, adding participants.
- 2026-12-10: **built** `cbt neu`, `cbt vorlage` and the questionnaire choice in `cbt einladen` (protocol 3). Verified live with a draft copy of the template (`therapie-evaluation (Entwurf)`, sid 449935: 14 questionnaires imported and switched off, salutation `{ATTRIBUTE_1}`) and a test patient (sid 547189, to be deleted after the mail was checked): the participant page showed exactly the chosen groups. Finding (Benedikt): a copy keeps the template's access mode, and the template is open (`access_mode = O`), so `create_patient()` sets `C` and checks it. Open: user checks the draft and renames it to `therapie-evaluation`; check access mode of patient surveys created by hand.
- 2026-12-10: questionnaire choice grouped by area (found by question codes; order in LimeSurvey stays the user's). Closed access is set at activation by the user anyway, so hand-made surveys are fine. README documents all `cbt` commands and the manual route (deactivate, import, restore) for adding a questionnaire to one survey, untested. Merging two surveys of one patient is not built.

## Frontend protocol (cli <-> R)

One JSON object per line on stdin/stdout. Request `{id, method, params}`, response `{id, ok, result|error, warnings[]}`. Messages and progress go to stderr. Add a backend method by adding it to `.backend_methods()` in `R/backend.R`.

- 2026-12-10: user wants the CLI **always LimeSurvey-based** (daily routine); file commands removed from the CLI, `check_file`/`score_file` stay as backend methods for package use. Commands now: `cbt` menu, `auswerten [name|--alle]`, `einladen [name] [--erstmalig] [--ja]`, `instrumente`.
- 2026-12-10: verified live against survey 366219 ("Test, Jochen") only: patient list (58), export, scoring OCI-R / MoM-DI / WHO-5, output files, empty export handled. **Invitations were not sent** (would email). User permission covers the test patient only; a scan of all patients' columns for instrument specs was refused, correctly.
- ~~**Parity gap (important):**~~ (resolved below) only GAD-7, LSAS, EDE-Q, OCI-R, MoM-DI, WHO-5 exist in the new engine. Still missing: MoM-AI, BSL-23, BAI, WI-d, MK-HAI, BDI-II, BDI-V, IES-R, WAI-SR, Therapieerfolg. The new CLI reports them under 'Nicht ausgewertet'. Keep using `exec/praxis.R` for daily work until they are migrated. Needs per instrument: item count, valid values, scale/subscale rules. MoM-DI value range is unknown (value check off).

- 2026-12-10: specs read from the LimeSurvey group files in `praxis/99 sonstiges/instrumente` (structure only). All 16 old instruments are now in the new engine; parity test against the old evaluators passes. Findings: IES-R answer codes are 0/1/3/5, WAI-SR is 1-5, WI-d is 0/1, BDI-II items 16/18 have a/b codes (parsed via `coerce`), Therapieerfolg is 4 single questions (`items` instead of prefix). **Not implemented** (in the folder but not in the old package): ASRS (18 items, 0-4), PSWQ-d (16/17 items, 1-5, has reverse items), SCL-90. Need scoring rules before adding.
- 2026-12-10: start screen with the cognitive-model logo (`cli/src/logo.js`); menu leads with *Patient auswerten* and *Patient einladen*. 121 R tests passing.
- **Next:** `exec/praxis.R` can be retired once the user has run `cbt` against a few real patients. Open questions: invitation test with a controlled address; whether `bEmail` really means first invitation vs reminder.

- 2026-12-10: ASRS (Part A screener = count of shaded answers, items 1-3 from code 2, items 4-6 from code 3; >= 4 positive; Part B not scored) and PSWQ-d (16 items, 1-5, reverse 1/3/8/10/11, total 16-80) added with tests. `score_sum()` gained `reverse`/`range`. SCL-90 deliberately left out. **ASRS shading thresholds are from the ASRS v1.1 screener as I know it, not from the pasted text (which only says 'darkly shaded boxes'); user to verify.** The PSWQ-d LimeSurvey file has a 17th sub-question (`SQ017`); it is not scored and would show up as an unrecognised column.

- 2026-12-10: frontend moved to `inst/cli/` (ships with the package). `install_cbt()` checks Node.js (>= 20) and gives install instructions (nodejs.org, winget, brew, nvm), installs npm dependencies, registers `cbt` globally. Protocol handshake (`ping` returns `protocol`; frontend compares) tells the user to re-run `install_cbt()` on mismatch; a missing R package gives a clear message. Verified end to end with a built tarball in a temporary R library and a temporary npm prefix (global npm untouched). Dev mode (load from source) is used only when running from a source checkout. **Old interface:** `install_cbtevaluator_cli()` and `exec/praxis.R` (Rapp) still exist; remove together with the Rapp import once `cbt` has been used on real patients.

