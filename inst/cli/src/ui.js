import pc from 'picocolors';

export const STATUS = {
  complete: { icon: '✔', text: 'vollständig', color: pc.green },
  partial: { icon: '◐', text: 'unvollständig', color: pc.yellow },
  ambiguous: { icon: '⚠', text: 'mehrdeutig', color: pc.yellow },
  values_out_of_range: { icon: '✖', text: 'Werte ungültig', color: pc.red },
  absent: { icon: '·', text: 'nicht vorhanden', color: pc.dim },
};

const pad = (value, width, right = false) => {
  const s = String(value ?? '');
  return right ? s.padStart(width) : s.padEnd(width);
};

/** Plain-text table. Cells may be styled via column.color(row) -> (text) => string. */
export function table(rows, columns) {
  const cells = rows.map((row) => columns.map((c) => String(c.get(row) ?? '')));
  const widths = columns.map((c, i) => Math.max(c.title.length, ...cells.map((r) => r[i].length)));
  const head = columns.map((c, i) => pc.dim(pad(c.title, widths[i], c.right))).join('   ');
  const body = rows.map((row, r) =>
    columns
      .map((c, i) => {
        const text = pad(cells[r][i], widths[i], c.right);
        return c.color ? c.color(row)(text) : text;
      })
      .join('   '),
  );
  return [head, ...body].join('\n');
}

export const truncate = (s, n) => (s.length > n ? `${s.slice(0, n - 1)}…` : s);

export const number = (x) =>
  x == null ? '–' : Number(x).toLocaleString('de-DE', { maximumFractionDigits: 2 });

export const germanDate = (iso) => (iso ? iso.split('-').reverse().join('.') : '–');

const delta = (row) => {
  if (row.previous == null) return '–';
  const d = Math.round((row.last - row.previous) * 100) / 100;
  if (d === 0) return '● 0';
  return `${d > 0 ? '▲ +' : '▼ −'}${number(Math.abs(d))}`;
};

/** Latest value and change per instrument and scale. */
export function summaryTable(summary) {
  const rows = [];
  let lastInstrument = null;
  for (const s of summary) {
    rows.push({ ...s, first: s.instrument !== lastInstrument });
    lastInstrument = s.instrument;
  }
  const multi = new Set(summary.filter((s) => s.scale !== 'total').map((s) => s.instrument));
  const scaleName = (s) => (s.scale === 'total' ? (multi.has(s.instrument) ? 'gesamt' : '') : s.scale_label ?? s.scale.replaceAll('_', ' '));

  return table(rows, [
    { title: 'Instrument', get: (r) => (r.first ? truncate(r.label, 18) : '') },
    { title: 'Skala', get: scaleName },
    { title: 'Datum', get: (r) => germanDate(r.last_date) },
    { title: 'Wert', get: (r) => number(r.last), right: true },
    { title: 'Δ zuvor', get: delta, color: () => pc.cyan, right: true },
  ]);
}

export function missingHint(instrument) {
  const items = instrument.missing ?? [];
  if (!items.length) return '';
  const shown = items.slice(0, 6).join(', ');
  return `${instrument.label}: fehlt ${shown}${items.length > 6 ? ` … (+${items.length - 6})` : ''}`;
}

/** Lower case, no diacritics, for forgiving name search. */
export const fold = (s) =>
  String(s ?? '')
    .normalize('NFD')
    .replace(/\p{Diacritic}/gu, '')
    .toLowerCase();

/** Every search word must occur somewhere in the patient title. */
export function matchPatients(patients, query) {
  const words = fold(query).split(/[\s,]+/).filter(Boolean);
  return patients.filter((p) => words.every((w) => fold(p.title).includes(w)));
}
