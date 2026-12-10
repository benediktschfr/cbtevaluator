import { spawn } from 'node:child_process';
import { existsSync } from 'node:fs';
import path from 'node:path';
import { createInterface } from 'node:readline';
import { fileURLToPath } from 'node:url';

// Source checkout: <repo>/inst/cli/src. Installed package: <library>/cbtevaluator/cli/src.
const repoRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..', '..');

// Must match `protocol` in the R backend's `ping` (R/backend.R).
const PROTOCOL = 1;

/** One long-lived R process speaking JSON lines (see cbtevaluator::serve). */
export class Backend {
  constructor() {
    const inRepo =
      existsSync(path.join(repoRoot, 'DESCRIPTION')) && existsSync(path.join(repoRoot, 'inst', 'cli', 'package.json'));
    this.dev = process.env.CBT_DEV ? process.env.CBT_DEV === '1' : inRepo;
    this.rscript = process.env.CBT_RSCRIPT ?? 'Rscript';
    this.nextId = 1;
    this.pending = new Map();
    this.stderr = '';
    this.child = null;
  }

  start() {
    const root = repoRoot.replaceAll('\\', '/');
    const code = this.dev
      ? `suppressMessages(pkgload::load_all("${root}", quiet = TRUE)); serve()`
      : 'cbtevaluator::serve()';

    this.child = spawn(this.rscript, ['-e', code], {
      stdio: ['pipe', 'pipe', 'pipe'],
      windowsHide: true,
    });

    this.child.on('error', (err) => {
      const msg =
        err.code === 'ENOENT'
          ? 'Rscript wurde nicht gefunden. Ist R installiert und im PATH?'
          : err.message;
      this.#failAll(new Error(msg));
    });
    this.child.on('exit', (code) => {
      const tail = this.stderr.trim().split('\n').slice(-8).join('\n');
      const missingPackage = /there is no package called/.test(this.stderr);
      this.#failAll(
        new Error(
          missingPackage
            ? 'Das R-Paket cbtevaluator ist nicht installiert (z. B. devtools::install()).'
            : `R-Prozess beendet (Code ${code}).\n${tail}`,
        ),
      );
    });
    this.child.stderr.setEncoding('utf8');
    this.child.stderr.on('data', (chunk) => {
      this.stderr = (this.stderr + chunk).slice(-4000);
    });

    createInterface({ input: this.child.stdout }).on('line', (line) => {
      let msg;
      try {
        msg = JSON.parse(line);
      } catch {
        return; // not protocol output
      }
      const entry = this.pending.get(msg.id);
      if (!entry) return;
      this.pending.delete(msg.id);
      if (msg.ok) entry.resolve(msg);
      else entry.reject(new Error(msg.error ?? 'Unbekannter Fehler'));
    });
    return this;
  }

  /** Resolves with { result, warnings }. */
  async call(method, params = {}) {
    if (!this.child) this.start();
    if (!this.checked) {
      this.checked = true;
      const { result } = await this.call('ping');
      if (result.protocol !== PROTOCOL) {
        throw new Error(
          'Das cbt-Programm und das R-Paket cbtevaluator passen nicht zusammen. ' +
            'Bitte in R ausführen: cbtevaluator::install_cbt()',
        );
      }
    }
    const id = this.nextId++;
    return new Promise((resolve, reject) => {
      this.pending.set(id, { resolve, reject });
      this.child.stdin.write(JSON.stringify({ id, method, params }) + '\n');
    });
  }

  close() {
    this.child?.stdin.end();
  }

  #failAll(err) {
    for (const { reject } of this.pending.values()) reject(err);
    this.pending.clear();
  }
}
