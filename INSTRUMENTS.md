# Implementierte Fragebögen

44 Instrumente. Diese Seite wird aus den Definitionen in `R/inst-*.R` erzeugt (siehe `R/overview.R`).

- **Antwortwerte** sind die Zahlen, die in den Daten stehen müssen. Die Umfrage muss genauso codiert sein; eine verschobene Codierung (z. B. 1–4 statt 0–3) kann zu falschen Werten führen.
- Die Auswertungsregeln stehen mit Anmerkungen in der jeweiligen Datei. Bitte vor klinischer Verwendung mit dem Manual abgleichen.
- Das Paket enthält nur die Auswertung, keine Itemtexte. Die Nutzungsrechte je Fragebogen sind selbst zu klären.

## Depression

| Instrument | Kürzel | Items | Antwortwerte | Skalen | Spalten |
|---|---|---|---|---|---|
| BDI-V | `bdi_v` | 20 | 0–5 | Gesamtwert | `bdiv_1` … `bdiv_20` |
| Beck Depression Inventory - II | `bdi_ii` | 21 | 0–3 | Gesamtwert | `bdi_1` … `bdi_21` |
| Mind over Mood-Depression Inventory | `mom_di` | 19 | 0–3 | Gesamtwert | `momdi_1` … `momdi_19` |
| PHQ-9 | `phq_9` | 9 | 0–3 | Gesamtwert | `phq9_1` … `phq9_9` |

## Angst

| Instrument | Kürzel | Items | Antwortwerte | Skalen | Spalten |
|---|---|---|---|---|---|
| Angstkognitionen (ACQ, AKV) | `acq` | 14 | 1–5 | Mittelwert | `acq_1` … `acq_14` |
| Angstsensitivitätsindex (ASI-3) | `asi_3` | 18 | 0–4 | Gesamtwert | `asi3_1` … `asi3_18` |
| BAI | `bai` | 21 | 0–3 | Gesamtwert | `bai_1` … `bai_21` |
| GAD-7 | `gad_7` | 7 | 0–3 | Gesamtwert | `gad7_1` … `gad7_7` |
| Körperempfindungen (BSQ, AKV) | `bsq` | 17 | 1–5 | Mittelwert | `bsq_1` … `bsq_17` |
| Liebowitz Social Anxiety Scale | `lsas` | 48 | 0–3 | Furcht/Angst, Vermeidung, Gesamtwert | `lsas_1_1` … `lsas_24_2` |
| MK-HAI | `mk_hai` | 14 | 0–4 | Gesamtwert | `mkhai_1` … `mkhai_14` |
| Mind over Mood-Anxiety Inventory | `mom_ai` | 24 | 0–3 | Gesamtwert | `momai_1` … `momai_24` |
| OASIS (Angst: Schwere und Beeinträchtigung) | `oasis` | 5 | 0–4 | Gesamtwert | `oasis_1` … `oasis_5` |
| Penn State Worry Questionnaire | `pswq_d` | 16 | 1–5 | Gesamtwert | `pswqd_1` … `pswqd_16` |
| Social Phobia Inventory (SPIN) | `spin` | 17 | 0–4 | Gesamtwert | `spin_1` … `spin_17` |
| Soziale-Interaktions-Angst-Skala (SIAS) | `sias` | 20 | 0–4 | Gesamtwert | `sias_1` … `sias_20` |
| Soziale-Phobie-Skala (SPS) | `sps` | 20 | 0–4 | Gesamtwert | `sps_1` … `sps_20` |
| WI-d | `wi_d` | 14 | 0, 1 | Gesamtwert | `wid_1` … `wid_14` |

## Zwang und Trauma

| Instrument | Kürzel | Items | Antwortwerte | Skalen | Spalten |
|---|---|---|---|---|---|
| Impact of Event Scale - Revised | `ies_r` | 22 | 0, 1, 3, 5 | Intrusion, Vermeidung, Hyperarousal | `iesr_1` … `iesr_22` |
| OCI-R | `oci_r` | 18 | 0–4 | Gesamtwert | `ocir_1` … `ocir_18` |
| PTSD-Checkliste (PCL-5) | `pcl_5` | 20 | 0–4 | Intrusionen (B), Vermeidung (C), Kognition/Stimmung (D), Arousal (E), Gesamtwert | `pcl5_1` … `pcl5_20` |

## Allgemein und Funktionsniveau

| Instrument | Kürzel | Items | Antwortwerte | Skalen | Spalten |
|---|---|---|---|---|---|
| DASS-21 | `dass_21` | 21 | 0–3 | Depression, Angst, Stress | `dass21_1` … `dass21_21` |
| ICD-10-Symptom-Rating (ISR) | `isr` | 29 | 0–4 | Depression, Angst, Zwang, Somatisierung, Essstörung | `isr_1` … `isr_29` |
| PHQ-15 (Somatische Symptome) | `phq_15` | 15 | 0–2 | Gesamtwert | `phq15_1` … `phq15_15` |
| PHQ-4 | `phq_4` | 4 | 0–3 | Depression (PHQ-2), Angst (GAD-2), Gesamtwert | `phq4_1` … `phq4_4` |
| WHO-5 | `who_5` | 5 | 0–5 | Gesamtwert | `who5_1` … `who5_5` |
| WHODAS 2.0 (12 Items) | `whodas_12` | 12 | 0–4 | Gesamtwert | `whodas_1` … `whodas_12` |
| Work and Social Adjustment Scale (WSAS) | `wsas` | 5 | 0–8 | Gesamtwert | `wsas_1` … `wsas_5` |

## Persönlichkeit und transdiagnostisch

| Instrument | Kürzel | Items | Antwortwerte | Skalen | Spalten |
|---|---|---|---|---|---|
| Akzeptanz und Handeln (FAH-II) | `fah_2` | 7 | 1–7 | Gesamtwert | `fah2_1` … `fah2_7` |
| BSL-23 | `bsl_23` | 23 | 0–4 | Gesamtwert | `bsl23_1` … `bsl23_23` |
| Emotionsregulation (DERS-16) | `ders_16` | 16 | 1–5 | Gesamtwert | `ders16_1` … `ders16_16` |
| Perceived Stress Scale (PSS-10) | `pss_10` | 10 | 0–4 | Gesamtwert | `pss10_1` … `pss10_10` |
| Perseverative Thinking Questionnaire (PTQ) | `ptq` | 15 | 0–4 | Kernmerkmale, Unproduktivität, Belegte Kapazität, Gesamtwert | `ptq_1` … `ptq_15` |
| Persönlichkeitsinventar (PID-5-BF) | `pid_5_bf` | 25 | 0–3 | Negative Affektivität, Verschlossenheit, Antagonismus, Enthemmtheit, Psychotizismus, Gesamtwert | `pid5bf_1` … `pid5bf_25` |
| Rosenberg-Selbstwertskala (RSES) | `rses` | 10 | 0–3 | Gesamtwert | `rses_1` … `rses_10` |
| Satisfaction with Life Scale (SWLS) | `swls` | 5 | 1–7 | Gesamtwert | `swls_1` … `swls_5` |

## Essen

| Instrument | Kürzel | Items | Antwortwerte | Skalen | Spalten |
|---|---|---|---|---|---|
| Eating Attitudes Test (EAT-26) | `eat_26` | 26 | 0–3 | Gesamtwert | `eat26_1` … `eat26_26` |
| Eating Disorder Examination-Questionnaire | `ede_q` | 28 | 0–6 | Gezügeltes Essen, Essensbezogene Sorgen, Gewichtssorgen, Figursorgen, Gesamtwert, Häufigkeit viel Nahrung, Häufigkeit Essanfälle, Tage mit Essanfällen, Häufigkeit Erbrechen, Häufigkeit Abführmittel, Häufigkeit Sport | `edeq_1` … `edeq_28` |

## Sucht

| Instrument | Kürzel | Items | Antwortwerte | Skalen | Spalten |
|---|---|---|---|---|---|
| Alkoholkonsum (AUDIT) | `audit` | 10 | 0–4 | Gesamtwert | `audit_1` … `audit_10` |
| Drogenkonsum (DUDIT) | `dudit` | 11 | 0–4 | Gesamtwert | `dudit_1` … `dudit_11` |

## Schlaf und ADHS

| Instrument | Kürzel | Items | Antwortwerte | Skalen | Spalten |
|---|---|---|---|---|---|
| ASRS v1.1 (Screener) | `asrs` | 18 | 0–4 | Screener (Teil A) | `asrs_1` … `asrs_18` |
| Insomnia Severity Index (ISI) | `isi` | 7 | 0–4 | Gesamtwert | `isi_1` … `isi_7` |

## Therapieverlauf

| Instrument | Kürzel | Items | Antwortwerte | Skalen | Spalten |
|---|---|---|---|---|---|
| Therapieerfolg | `therapieerfolg` | 4 | frei | Therapieerfolg, Arbeit/Ausbildung, Freizeit/Sozialleben, Familienleben/Häuslich | `therapieerfolg_1`, `arbeitausbildung_1`, `freizeitsozialleben_1`, `familienleben_1` |
| Working Alliance Inventory - Short Revised | `wai_sr` | 12 | 1–5 | Bindung, Aufgaben, Ziele | `waisr_1` … `waisr_12` |

