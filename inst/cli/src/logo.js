import { readFileSync } from 'node:fs';
import pc from 'picocolors';

const version = JSON.parse(readFileSync(new URL('../package.json', import.meta.url), 'utf8')).version;

const INNER = 11; // inner box width
const GAP = ' ──▶ ';
const INDENT = '  ';

const center = (text) => {
  const left = Math.floor((INNER - text.length) / 2);
  return ' '.repeat(left) + text + ' '.repeat(INNER - text.length - left);
};

const boxes = [
  { label: 'Situation', color: pc.cyan },
  { label: 'Gedanken', color: pc.magenta },
  { label: 'Gefühle', color: pc.yellow },
  { label: 'Verhalten', color: pc.green },
];

const width = boxes.length * (INNER + 2) + (boxes.length - 1) * GAP.length + INDENT.length;

/** The cognitive model as ASCII art with a small wordmark. Empty if the terminal is too narrow. */
export function renderLogo() {
  if (!process.stdout.isTTY || (process.stdout.columns ?? 80) < width + 2) return '';

  const top = boxes.map((b) => b.color('╭' + '─'.repeat(INNER) + '╮')).join(' '.repeat(GAP.length));
  const mid = boxes.map((b) => b.color('│') + pc.bold(b.color(center(b.label))) + b.color('│')).join(pc.dim(GAP));
  const bottom = boxes.map((b) => b.color('╰' + '─'.repeat(INNER) + '╯')).join(' '.repeat(GAP.length));

  const first = 1 + Math.floor(INNER / 2); // column of the first box's centre
  const last = (boxes.length - 1) * (INNER + 2 + GAP.length) + first;
  const between = last - first - 1;
  const loopUp = ' '.repeat(first) + pc.cyan('▲') + ' '.repeat(between) + pc.green('│');
  const loopBack = ' '.repeat(first) + pc.dim('╰' + '─'.repeat(between) + '╯');

  const wordmark = ['┏━╸┏┓ ╺┳╸', '┃  ┣┻┓ ┃ ', '┗━╸┗━┛ ╹ '].map((l) => pc.bold(pc.cyan(l)));
  const title = [
    `${wordmark[0]}    ${pc.bold('Therapieverlauf auswerten')}`,
    `${wordmark[1]}    ${pc.dim(`LimeSurvey · Version ${version}`)}`,
    wordmark[2],
  ];

  return ['', ...title, '', top, mid, bottom, loopUp, loopBack, '']
    .map((l) => (l ? INDENT + l : l))
    .join('\n');
}
