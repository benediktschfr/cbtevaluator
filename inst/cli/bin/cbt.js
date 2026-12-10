#!/usr/bin/env node
import { spawn } from 'node:child_process';
import path from 'node:path';
import { parseArgs } from 'node:util';
import * as p from '@clack/prompts';
import pc from 'picocolors';
import { Backend } from '../src/backend.js';
import { renderLogo } from '../src/logo.js';
import { STATUS, germanDate, matchPatients, missingHint, summaryTable, table, truncate } from '../src/ui.js';

const HELP = `
${pc.bold('cbt')} – Therapieverlauf auswerten (LimeSurvey)

${pc.bold('Verwendung')}
  cbt                              interaktives Menü
  cbt auswerten [name]             Patient laden, auswerten, Abbildungen erstellen
  cbt auswerten --alle             alle Patienten auswerten
  cbt auswerten --nur-neue         nur Patienten mit neuen Antworten
  cbt neu                          neuen Patienten aus der Vorlage anlegen
  cbt einladen [name]              Fragebögen wählen und Einladung versenden
        --erstmalig                erste Einladung (statt erneut senden)
        --ja                       ohne Rückfrage senden
  cbt vorlage                      fehlende Fragebögen in die Vorlage importieren
        --instrumente <ordner>     Ordner mit den .lsg-Dateien
  cbt instrumente                  bekannte Instrumente anzeigen

${pc.bold('Optionen')}
  --ausgabe <ordner>               Zielordner für Auswertungen (Standard: aktueller Ordner)
  --help                           diese Hilfe

${pc.dim('Der Name ist ein Teil von „Nachname, Vorname“; Groß-/Kleinschreibung und Umlaute spielen keine Rolle.')}
${pc.dim('Zugangsdaten: LIM_URL, LIM_USER, LIM_PW (Umgebungsvariablen oder ~/.Renviron).')}
`;

const note = (message, title) => p.note(message, title, { format: (line) => line });
const backend = new Backend();

/** Prompts need a terminal; scripted runs must fail instead of waiting forever. */
const needTerminal = (reason) => {
  if (!process.stdin.isTTY) throw new Error(`${reason} (keine interaktive Eingabe möglich)`);
};

const cancelled = () => {
  p.cancel('Abgebrochen.');
  backend.close();
  process.exit(0);
};
const ask = async (promise) => {
  const value = await promise;
  if (p.isCancel(value)) cancelled();
  return value;
};

async function call(label, method, params, done = () => 'Fertig') {
  const s = p.spinner();
  s.start(label);
  try {
    const response = await backend.call(method, params);
    s.stop(done(response.result));
    for (const w of response.warnings ?? []) p.log.warn(w);
    return response.result;
  } catch (err) {
    s.stop(pc.red('Fehlgeschlagen'), 1);
    throw err;
  }
}

let patientCache = null;
async function patients() {
  patientCache ??= await call(
    'Verbinde mit LimeSurvey …',
    'patients',
    {},
    (r) => `Verbunden – ${r.length} Patienten`,
  );
  return patientCache;
}

/** Resolve a name to exactly one patient: direct hit, otherwise search-as-you-type. */
async function pickPatient(query, message = 'Welcher Patient?') {
  const all = await patients();
  const hits = query ? matchPatients(all, query) : all;

  if (query && hits.length === 1) {
    p.log.success(`Gefunden: ${pc.bold(hits[0].title)}`);
    return hits[0];
  }
  if (query && hits.length === 0) {
    p.log.warn(`Kein Patient passt zu „${query}“. Such weiter:`);
  } else if (query) {
    p.log.info(`${hits.length} Treffer für „${query}“ – bitte auswählen:`);
  }

  needTerminal(query ? `Kein eindeutiger Treffer für „${query}“` : 'Kein Patientenname angegeben');
  const options = (hits.length ? hits : all).map((x) => ({ value: x.survey_id, label: x.title }));
  const id = await ask(p.autocomplete({ message: `${message} ${pc.dim('(tippen zum Filtern)')}`, options, maxItems: 8 }));
  return all.find((x) => x.survey_id === id);
}

function openFolder(folder) {
  const [cmd, args] =
    process.platform === 'win32' ? ['explorer', [folder]] : process.platform === 'darwin' ? ['open', [folder]] : ['xdg-open', [folder]];
  spawn(cmd, args, { detached: true, stdio: 'ignore' }).unref();
}

function showEvaluation(r) {
  if (r.status === 'unchanged') {
    p.log.info(`Keine neuen Antworten für ${pc.bold(r.title)} seit der letzten Auswertung in diesem Ordner.`);
    return;
  }
  if (r.status === 'no_data') {
    p.log.warn(`Für ${pc.bold(r.title)} liegen noch keine ausgefüllten Fragebögen vor.`);
    return;
  }
  if (r.summary.length) note(summaryTable(r.summary), `${r.title} · ${r.measurements} Messung${r.measurements === 1 ? '' : 'en'}`);
  else p.log.warn('Es wurde kein bekanntes Instrument ausgewertet.');

  for (const a of r.instruments.filter((a) => a.status !== 'complete')) {
    const s = STATUS[a.status] ?? STATUS.absent;
    p.log.warn(`${s.icon} ${a.label}: ${s.text}${a.status === 'partial' ? ` – ${missingHint(a)}` : ''}`);
  }
  if (r.unrecognised?.length) {
    p.log.warn(`Nicht ausgewertet (kein bekanntes Instrument): ${r.unrecognised.join(', ')}`);
  }
  const figures = r.files.filter((f) => f.endsWith('.png')).length;
  p.log.success(
    `Gespeichert in ${pc.underline(path.normalize(r.folder))}` +
      (figures ? pc.dim(` · ${figures} Abbildung${figures === 1 ? '' : 'en'}`) : pc.dim(' · keine Abbildungen (nur eine Messung)')),
  );
}

async function evaluateOne(patient, outDir, interactive, onlyNew = false) {
  const result = await call(
    `Auswertung für ${patient.title} …`,
    'evaluate_patient',
    { survey_id: patient.survey_id, title: patient.title, out_dir: outDir, only_new: onlyNew },
    (r) => `${patient.title}${{ ok: ' ausgewertet', unchanged: ': nichts Neues', no_data: ': keine Daten' }[r.status]}`,
  );
  showEvaluation(result);
  if (interactive && result.status === 'ok' && (await ask(p.confirm({ message: 'Ordner öffnen?', initialValue: false })))) {
    openFolder(result.folder);
  }
}

async function evaluateAll(outDir, onlyNew = false) {
  const all = await patients();
  p.log.info(`Zielordner: ${pc.underline(outDir)}`);
  const s = p.spinner();
  s.start('Starte …');
  const tally = { ok: 0, no_data: 0, unchanged: 0 };
  const updated = [];
  const errors = [];
  for (const [i, patient] of all.entries()) {
    s.message(`${i + 1}/${all.length}  ${patient.title}`);
    try {
      const { result } = await backend.call('evaluate_patient', {
        survey_id: patient.survey_id,
        title: patient.title,
        out_dir: outDir,
        only_new: onlyNew,
      });
      tally[result.status] += 1;
      if (result.status === 'ok') updated.push(patient.title);
    } catch (err) {
      errors.push({ title: patient.title, message: err.message.split('\n')[0] });
    }
  }
  s.stop(`${all.length} Patienten bearbeitet`);
  p.log.success(`${tally.ok} ausgewertet`);
  // with --nur-neue the names are the interesting part
  if (onlyNew && updated.length) note(updated.join('\n'), 'Neue Antworten');
  if (tally.unchanged) p.log.info(`${tally.unchanged} ohne neue Antworten`);
  if (tally.no_data) p.log.info(`${tally.no_data} ohne ausgefüllte Fragebögen`);
  if (errors.length) {
    note(table(errors, [{ title: 'Patient', get: (e) => e.title }, { title: 'Fehler', get: (e) => e.message }]), `${errors.length} Fehler`);
  }
}

/** Show who gets the e-mail and when they were last written to. */
async function showParticipants(patient) {
  const list = await call('Prüfe Teilnehmer …', 'participants', { survey_id: patient.survey_id }, (r) =>
    `${r.length} Teilnehmer`,
  );
  if (list.length) {
    note(
      table(list, [
        { title: 'Name', get: (a) => a.name || '–' },
        { title: 'E-Mail', get: (a) => a.email || '–' },
        { title: 'Zuletzt eingeladen', get: (a) => germanDate(a.invited?.slice(0, 10)) },
        { title: 'Erinnert', get: (a) => (a.reminded ? `${germanDate(a.reminded.slice(0, 10))} (${a.reminder_count}×)` : '–') },
      ]),
      `Empfänger · ${patient.title}`,
    );
  }
  for (const a of list.filter((a) => !a.email_ok)) {
    p.log.warn(`E-Mail-Adresse von ${a.name || a.email} ist in LimeSurvey als fehlerhaft markiert.`);
  }
  return list;
}

const askText = (message, validate) =>
  ask(p.text({ message, validate: (v) => (!v?.trim() ? 'Bitte ausfüllen.' : validate?.(v.trim())) })).then((v) => v.trim());

/** Multiselect over question groups by area, the currently active ones ticked. */
const pickGroups = (message, groups) => {
  const options = {};
  // the backend delivers them sorted by area
  for (const g of groups) (options[g.category] ??= []).push({ value: g.name, label: g.name });
  return ask(
    p.groupMultiselect({
      message: `${message} ${pc.dim('(Leertaste wählt, Enter bestätigt)')}`,
      options,
      initialValues: groups.filter((g) => g.active).map((g) => g.name),
      required: true,
      selectableGroups: false,
      maxItems: 20,
    }),
  );
};

const activeNames = (groups) => groups.filter((g) => g.active).map((g) => g.name);

async function invite(query, { first, yes }) {
  const patient = await pickPatient(query, 'Wen einladen?');
  const participants = await showParticipants(patient);
  if (!participants.length) {
    return p.log.warn('Für diese Umfrage sind keine Teilnehmer angelegt. Nichts gesendet.');
  }
  const uninvited = participants.some((a) => !a.invited);
  if (first === undefined) needTerminal('Art der Einladung unklar, nutze --erstmalig oder die Rückfrage');
  const mode =
    first ??
    (await ask(
      p.select({
        message: 'Welche Art von Einladung?',
        initialValue: uninvited,
        options: [
          { value: false, label: 'Einladung erneut senden', hint: 'Teilnehmer wurde bereits eingeladen' },
          { value: true, label: 'Erste Einladung', hint: 'sehr erste E-Mail an diesen Patienten' },
        ],
      }),
    ));

  if (mode && !uninvited) p.log.warn('Alle Teilnehmer wurden bereits eingeladen. Meist ist „erneut senden“ richtig.');
  if (!mode && participants.every((a) => !a.invited)) p.log.warn('Noch niemand wurde eingeladen. Meist ist die erste Einladung richtig.');

  // which questionnaires the patient sees this time
  const groups = await call('Lade Fragebögen …', 'groups', { survey_id: patient.survey_id }, (r) => `${r.length} Fragebögen`);
  const before = activeNames(groups);
  let chosen = before;
  if (!yes && process.stdin.isTTY && groups.length > 1) chosen = await pickGroups('Welche Fragebögen diesmal?', groups);
  const changed = chosen.length !== before.length || chosen.some((name) => !before.includes(name));
  p.log.info(`Aktive Fragebögen: ${chosen.join(', ')}`);

  if (!yes) {
    needTerminal('Bestätigung nötig, nutze --ja zum Senden ohne Rückfrage');
    const ok = await ask(
      p.confirm({
        message: `${mode ? 'Erste Einladung' : 'Einladung erneut'} an ${pc.bold(patient.title)} jetzt per E-Mail senden?`,
        initialValue: false,
      }),
    );
    if (!ok) return p.log.info('Nichts gesendet, Fragebögen unverändert.');
  }
  if (changed) {
    await call('Stelle Fragebögen ein …', 'set_groups', { survey_id: patient.survey_id, groups: chosen }, () =>
      'Fragebögen eingestellt',
    );
  }
  await call('Sende Einladung …', 'invite_patient', { survey_id: patient.survey_id, first: mode }, () =>
    `Einladung an ${patient.title} versendet`,
  );
}

async function newPatient() {
  needTerminal('Neue Patienten werden interaktiv angelegt');
  const template = await call('Lade Vorlage …', 'template', {}, (r) => `Vorlage „${r.title}“`);

  const lastname = await askText('Nachname');
  const firstname = await askText('Vorname');
  const email = await askText('E-Mail', (v) => (/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(v) ? undefined : 'Keine gültige Adresse.'));
  // never guessed from the name
  let salutation = await ask(
    p.select({
      message: 'Anrede in der Einladung',
      options: [
        ...[`Liebe Frau ${lastname}`, `Lieber Herr ${lastname}`, `Hallo ${firstname}`].map((value) => ({ value, label: value })),
        { value: '', label: 'Eigene Anrede eingeben' },
      ],
    }),
  );
  salutation ||= await askText('Anrede (ohne Komma)');
  const groups = await pickGroups('Welche Fragebögen?', template.groups);

  note(
    [`Name:       ${lastname}, ${firstname}`, `E-Mail:     ${email}`, `Anrede:     ${salutation},`, `Fragebögen: ${groups.join(', ')}`].join('\n'),
    'Neuer Patient',
  );
  const action = await ask(
    p.select({
      message: 'So anlegen?',
      options: [
        { value: 'invite', label: 'Anlegen und Einladung senden', hint: 'verschickt sofort eine E-Mail' },
        { value: 'create', label: 'Nur anlegen', hint: 'später mit „cbt einladen“' },
        { value: 'cancel', label: 'Abbrechen' },
      ],
    }),
  );
  if (action === 'cancel') return p.log.info('Nichts angelegt.');

  const created = await call(
    'Lege Patient an …',
    'create_patient',
    { lastname, firstname, email, salutation, groups, invite: action === 'invite' },
    (r) => `${r.title} angelegt`,
  );
  patientCache = null;
  if (created.invited) p.log.success('Einladung versendet.');
  else p.log.info('Noch keine Einladung versendet.');
}

const IMPORT_STATUS = {
  import: 'wird importiert',
  imported: 'importiert, ausgeschaltet',
  present: 'schon vorhanden',
  overlap: 'teils vorhanden, nicht importiert',
  failed: 'fehlgeschlagen',
};

async function maintainTemplate(dir) {
  const template = await call('Lade Vorlage …', 'template', {}, (r) => `Vorlage „${r.title}“`);
  note(
    table(template.groups, [
      { title: 'Bereich', get: (g) => g.category },
      { title: 'Fragebogen', get: (g) => g.name },
      { title: 'Bei neuen Patienten', get: (g) => (g.active ? 'an' : 'aus') },
    ]),
    'Inhalt der Vorlage',
  );

  let folder = dir ?? template.instrument_dir;
  if (!folder) {
    if (!process.stdin.isTTY) return p.log.info('Zum Importieren --instrumente <ordner> angeben.');
    folder = await askText('Ordner mit den .lsg-Dateien');
  }
  const preview = await call('Vergleiche mit dem Ordner …', 'update_template', { dir: folder, dry_run: true });
  const missing = preview.files.filter((f) => f.status === 'import');
  for (const f of preview.files.filter((f) => f.status === 'overlap')) p.log.warn(`${f.file}: ${IMPORT_STATUS.overlap}`);
  if (!missing.length && !preview.salutation) return p.log.success('Die Vorlage ist vollständig.');

  if (missing.length) note(missing.map((f) => f.name).join('\n'), `${missing.length} fehlen in der Vorlage`);
  if (preview.salutation) p.log.info('Die feste Anrede im Einladungstext wird durch {ATTRIBUTE_1} ersetzt.');
  needTerminal('Änderungen an der Vorlage nur mit Bestätigung');
  if (!(await ask(p.confirm({ message: `Vorlage „${template.title}“ jetzt ändern?`, initialValue: false })))) {
    return p.log.info('Vorlage unverändert.');
  }
  const done = await call('Importiere …', 'update_template', { dir: folder });
  note(
    table(done.files.filter((f) => f.status !== 'present'), [
      { title: 'Fragebogen', get: (f) => f.name },
      { title: 'Ergebnis', get: (f) => IMPORT_STATUS[f.status] },
    ]),
    'Vorlage aktualisiert',
  );
}

async function showInstruments() {
  const list = await call('Lade Instrumente …', 'instruments', {}, (r) => `${r.length} Instrumente`);
  note(
    table(list, [
      { title: 'Kürzel', get: (a) => a.id },
      { title: 'Name', get: (a) => truncate(a.label, 30) },
      { title: 'Items', get: (a) => a.items, right: true },
      // the canonical prefix; accepted variants are listed in the instrument files
      { title: 'Spaltenpräfix', get: (a) => [].concat(a.prefix)[0] || '(einzeln)' },
    ]),
    'Bekannte Instrumente',
  );
}

async function menu(opts) {
  for (;;) {
    const action = await ask(
      p.select({
        message: 'Was möchtest du tun?',
        options: [
          { value: 'evaluate', label: 'Patient auswerten', hint: 'laden → auswerten → Abbildungen' },
          { value: 'invite', label: 'Patient einladen', hint: 'Fragebögen wählen, E-Mail senden' },
          { value: 'create', label: 'Neuen Patienten anlegen', hint: 'aus der Vorlage' },
          { value: 'all', label: 'Alle Patienten auswerten' },
          { value: 'new', label: 'Neue Antworten auswerten', hint: 'alle Patienten, nur Geändertes' },
          { value: 'template', label: 'Vorlage pflegen', hint: 'fehlende Fragebögen importieren' },
          { value: 'instruments', label: 'Instrumente anzeigen' },
          { value: 'quit', label: 'Beenden' },
        ],
      }),
    );
    if (action === 'quit') return;
    try {
      if (action === 'evaluate') await evaluateOne(await pickPatient(), opts.outDir, true);
      else if (action === 'invite') await invite(undefined, {});
      else if (action === 'create') await newPatient();
      else if (action === 'template') await maintainTemplate(opts.instrumentDir);
      else if (action === 'all') await evaluateAll(opts.outDir);
      else if (action === 'new') await evaluateAll(opts.outDir, true);
      else await showInstruments();
    } catch (err) {
      p.log.error(err.message);
    }
  }
}

async function main() {
  const { values, positionals } = parseArgs({
    allowPositionals: true,
    options: {
      help: { type: 'boolean', short: 'h' },
      alle: { type: 'boolean' },
      'nur-neue': { type: 'boolean' },
      erstmalig: { type: 'boolean' },
      ja: { type: 'boolean' },
      ausgabe: { type: 'string' },
      instrumente: { type: 'string' },
    },
  });
  if (values.help) return console.log(HELP);

  const [command, ...rest] = positionals;
  const query = rest.join(' ').trim() || undefined;
  const opts = {
    outDir: path.resolve(values.ausgabe ?? process.cwd()),
    instrumentDir: values.instrumente && path.resolve(values.instrumente),
  };
  const interactive = Boolean(process.stdin.isTTY);

  if (!command) {
    const logo = renderLogo();
    if (logo) console.log(logo);
    p.intro(pc.bgCyan(pc.black(' cbt ')));
    await menu(opts);
    p.outro('Bis bald.');
  } else if (command === 'auswerten') {
    p.intro(`${pc.bgCyan(pc.black(' cbt '))} ${pc.dim('auswerten')}`);
    const onlyNew = values['nur-neue'] ?? false;
    // --nur-neue without a name means: all patients
    if (values.alle || (onlyNew && !query)) await evaluateAll(opts.outDir, onlyNew);
    else await evaluateOne(await pickPatient(query), opts.outDir, interactive, onlyNew);
    p.outro('Fertig.');
  } else if (command === 'einladen') {
    p.intro(`${pc.bgCyan(pc.black(' cbt '))} ${pc.dim('einladen')}`);
    await invite(query, { first: values.erstmalig ? true : undefined, yes: values.ja });
    p.outro('Fertig.');
  } else if (command === 'neu') {
    p.intro(`${pc.bgCyan(pc.black(' cbt '))} ${pc.dim('neu')}`);
    await newPatient();
    p.outro('Fertig.');
  } else if (command === 'vorlage') {
    p.intro(`${pc.bgCyan(pc.black(' cbt '))} ${pc.dim('vorlage')}`);
    await maintainTemplate(opts.instrumentDir);
    p.outro('Fertig.');
  } else if (command === 'instrumente') {
    p.intro(`${pc.bgCyan(pc.black(' cbt '))} ${pc.dim('instrumente')}`);
    await showInstruments();
    p.outro('Fertig.');
  } else {
    p.intro(pc.bgCyan(pc.black(' cbt ')));
    p.log.error(`Unbekannter Befehl: ${command}`);
    console.log(HELP);
    process.exitCode = 1;
  }
}

main()
  .catch((err) => {
    p.log.error(err.message);
    process.exitCode = 1;
  })
  .finally(() => backend.close());
