# cbtevaluator (development version)
* New `cbt neu` (`create_patient()`): copies the template survey, closes it to participants with an access code, activates it, adds the patient with their salutation and optionally sends the invitation.
* New `cbt vorlage` (`update_template()`): imports missing `.lsg` questionnaires into the template, switched off.
* `cbt einladen` lets you choose which questionnaires the patient sees, grouped by area; new `survey_groups()` and `set_survey_groups()`. It warns if a survey can be opened without an access code. Run `install_cbt()` again after updating.
* Fixed: sending to a survey with several participants was reported as failed although the mails went out; failed recipients are now named. What `cbt` called a reminder is labelled as re-sending the invitation, which it is.
* Fixed: instruments without any answer no longer get an empty figure, and lines run across rounds in which an instrument was not asked.
* New instrument engine: `detect_instruments()` recognises instruments by item column names (`bdi_1`, `gad7[3]`, `lsas_5_2`, ...), `score_instruments()` scores them into a long tibble. Instruments are declared with `new_instrument()`; a new instrument is one file `R/inst-<id>.R`.
* `evaluate_patient()`, `list_patients()` and `invite_patient()` cover the daily LimeSurvey workflow as plain R functions.
* EDE-Q: scoring follows the German manual (missing-value rules, global score as mean of the four subscale means). The old `lime_eval_ede_q()` had a wrong Restraint item set.
* All 18 instruments are available in the new engine (ASRS, PSWQ-d, BAI, BDI-II, BDI-V, BSL-23, EDE-Q, GAD-7, IES-R, LSAS, MK-HAI, MoM-AI, MoM-DI, OCI-R, Therapieerfolg, WAI-SR, WHO-5, WI-d); a test checks that the 14 that existed before give the same numbers as the old `lime_eval_*()`. New: ASRS (screener) and PSWQ-d (with reverse scoring).
* New terminal frontend `cbt` (Node.js >= 20 plus an R backend via `serve()`): `cbt auswerten [name]`, `cbt einladen [name]`, start screen with menu. Run `install_cbt()` once after installing or updating the package; it checks for Node.js and explains how to get it if missing. `install_cbtevaluator_cli()` (Rapp) is superseded but still available.
* Figures show the full possible score range of each scale (derived from item count and response values), use German scale names, and have their own layouts for the EDE-Q and Therapieerfolg.
* 26 additional instruments: PHQ-9, PHQ-4, PHQ-15, DASS-21, ISR, WSAS, WHODAS 2.0 (12), PCL-5, SPIN, SIAS, SPS, ASI-3, ACQ, BSQ, OASIS, PTQ, FAH-II, PSS-10, RSES, SWLS, DERS-16, PID-5-BF, AUDIT, DUDIT, EAT-26 and ISI. `INSTRUMENTS.md` lists all 44; `new_instrument()` gained `category`.
* New `evaluate_data()`: scores, files and figures for data from any source; `evaluate_patient()` now only downloads and calls it.
* `cbt einladen` shows recipient, address and the date of the last invitation or reminder before sending; new `list_participants()`. Run `install_cbt()` again after updating.
* `cbt auswerten --nur-neue` (and a menu entry) only re-evaluates patients whose answers or scores changed.
* Own ggplot2 theme `theme_cbt()` / `use_cbt_theme()` (bundled Rubik font, Chatsworth inspired colours) used for all figures; the `benelib` theme is no longer used. Needs ggplot2 4.0.0 or newer.

# cbtevaluator (development version)

# cbtevaluator 2.2.0
* Implement the MK-HAI as instrument

# cbtevaluator 2.1.0
* Include the LSAS as instrument

# cbtevaluator 2.0.0
* Inlcude CLI app powered by `Rapp`. Survey evaluations and invitations are now triggerd by this. Make sure to run `install_cbtevaluator_cli()` after package installation once.

# cbtevaluator 1.11.0
* Include GAD-7 as instrument

# cbtevaluator 1.10.0
* Include BDI-V as instrument

# cbtevaluator 1.9.0
* Remove rlang dependency
* Clean up some deprecations from `dplyr`

# cbtevaluator 1.8.0
* Include the WI-d as instrument

# cbtevaluator 1.7.0
* Include the EDE-Q as instrument

# cbtevaluator 1.6.0
* Include the BAI as instrument

# cbtevaluator 1.5.0
* Include BSL-23 as instrument
* Include WAI-SR ranges for interpretation in plotting function
* Fixed spelling for _Mind over Mood_ instruments

# cbtevaluator 1.4.1
* Fix evaluation session script (referenced missing files before)

# cbtevaluator 1.4.0
* Update cli messages to German

# cbtevaluator 1.3.2
* Simplify invitation batch file

# cbtevaluator 1.3.1
* Update main batch file

# cbtevaluator 1.3.0
* Include BDI-II

# cbtevaluator 1.2.0
* Include WAI-SR

# cbtevaluator 1.1.0
* Include IES-R
