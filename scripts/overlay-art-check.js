// PROC-04: proves ProcOverlays.lua's ns.OVERLAY_ART rows and the shipped Media/Textures/overlay_*
// files match one-to-one, so a new texture is one row plus one file and nothing can drift.
//
//   node scripts/overlay-art-check.js             -- check the repo, exit 1 on any problem
//   node scripts/overlay-art-check.js --selftest  -- run the checker against embedded fixtures
//   any other argument exits 2 without checking anything.
//
// Rules: ids are unique; the id assigned to ns.OVERLAY_DEFAULT_ART names a row; every row has
// exactly one of path / file; every file row names an existing overlay_* .blp/.tga (case
// insensitive, as WoW paths are); every overlay_* file is named by exactly one row.
const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, '..');

// Blank Lua comments, keeping strings and line structure.
function stripComments(src) {
  let out = '';
  let i = 0;
  while (i < src.length) {
    const c = src[i];
    if (c === '"' || c === "'") {
      let j = i + 1;
      while (j < src.length && src[j] !== c && src[j] !== '\n') j += src[j] === '\\' ? 2 : 1;
      out += src.slice(i, j + 1);
      i = j + 1;
    } else if (src.startsWith('--', i)) {
      const m = /^--\[(=*)\[/.exec(src.slice(i, i + 40));
      if (m) {
        const close = ']' + m[1] + ']';
        const end = src.indexOf(close, i);
        const stop = end < 0 ? src.length : end + close.length;
        out += src.slice(i, stop).replace(/[^\n]/g, ' ');
        i = stop;
      } else {
        let j = src.indexOf('\n', i);
        if (j < 0) j = src.length;
        out += ' '.repeat(j - i);
        i = j;
      }
    } else {
      out += c;
      i++;
    }
  }
  return out;
}

function check(luaSrc, files) {
  const problems = [];
  const src = stripComments(luaSrc);
  const start = src.indexOf('ns.OVERLAY_ART = {');
  if (start < 0) return ['ns.OVERLAY_ART = { not found'];
  let depth = 0;
  let end = -1;
  const open = src.indexOf('{', start);
  for (let i = open; i < src.length; i++) {
    if (src[i] === '{') depth++;
    else if (src[i] === '}' && --depth === 0) { end = i; break; }
  }
  if (end < 0) return ['ns.OVERLAY_ART table is not closed'];
  const body = src.slice(open + 1, end);
  // Rows are the depth-1 brace groups of the table body.
  const rows = [];
  depth = 0;
  let rs = -1;
  for (let i = 0; i < body.length; i++) {
    if (body[i] === '{') { if (depth++ === 0) rs = i; }
    else if (body[i] === '}' && --depth === 0) rows.push(body.slice(rs, i + 1));
  }
  const ids = new Set();
  const named = new Map();
  for (const row of rows) {
    const id = (/\bid\s*=\s*"([^"]+)"/.exec(row) || [])[1];
    const file = (/\bfile\s*=\s*"([^"]+)"/.exec(row) || [])[1];
    const hasPath = /\bpath\s*=/.test(row);
    if (!id) { problems.push('a row has no id'); continue; }
    if (ids.has(id)) problems.push(`duplicate id ${id}`);
    ids.add(id);
    if (hasPath === !!file) problems.push(`row ${id} needs exactly one of path / file`);
    if (file) {
      const base = file.toLowerCase();
      if (!base.startsWith('overlay_')) problems.push(`row ${id} file ${file} is outside the overlay_ prefix`);
      named.set(base, (named.get(base) || 0) + 1);
    }
  }
  const def = (/ns\.OVERLAY_DEFAULT_ART\s*=\s*"([^"]+)"/.exec(src) || [])[1];
  if (!def || !ids.has(def)) problems.push(`default art id ${def} names no row`);
  const have = new Set();
  for (const f of files) {
    const m = /^(overlay_.+)\.(blp|tga)$/i.exec(f);
    if (m) have.add(m[1].toLowerCase());
  }
  for (const [base, n] of named) {
    if (n > 1) problems.push(`file ${base} named by ${n} rows`);
    if (!have.has(base)) problems.push(`row names missing file ${base}`);
  }
  for (const base of have) if (!named.has(base)) problems.push(`orphan file ${base}`);
  problems.rows = ids.size;
  return problems;
}

function selftest() {
  const lua = (rows, def) => `ns.OVERLAY_ART = {\n${rows}\n}\nns.OVERLAY_DEFAULT_ART = "${def || 'placeholder'}"\n`;
  const ph = '{ id = "placeholder", label = "P", path = "x", defaultColor = { r = 1 } },';
  const fr = '{ id = "a", label = "A", file = "overlay_a" },';
  const cases = [
    ['placeholder only', lua(ph), [], 0],
    ['one file row', lua(ph + fr), ['overlay_a.blp'], 0],
    ['orphan file', lua(ph), ['overlay_a.blp'], 1],
    ['missing file', lua(ph + fr), [], 1],
    ['duplicate id', lua(ph + ph), [], 1],
    ['missing default', lua(ph, 'nope'), [], 1],
    ['path and file', lua('{ id = "placeholder", path = "x", file = "overlay_a" },'), ['overlay_a.blp'], 1],
    ['comment ignored', lua(ph + '\n-- { id = "z", file = "overlay_z" },'), [], 0],
  ];
  let bad = 0;
  for (const [name, src, files, want] of cases) {
    const got = check(src, files).length > 0 ? 1 : 0;
    if (got !== want) { bad++; console.error(`selftest case failed: ${name}`); }
  }
  if (bad) process.exit(1);
  console.log(`OVERLAY-ART SELFTEST PASS (${cases.length} cases)`);
}

const args = process.argv.slice(2);
if (args.length === 1 && args[0] === '--selftest') {
  selftest();
} else if (args.length === 0) {
  const lua = fs.readFileSync(path.join(ROOT, 'ProcOverlays.lua'), 'utf8');
  const files = fs.readdirSync(path.join(ROOT, 'Media', 'Textures'));
  const problems = check(lua, files);
  if (problems.length) {
    for (const p of problems) console.error('OVERLAY-ART: ' + p);
    process.exit(1);
  }
  const rows = problems.rows;
  console.log(`OVERLAY-ART CHECK PASS (${rows} rows, ${files.filter(f => /^overlay_/i.test(f)).length} files)`);
} else {
  console.error('usage: node scripts/overlay-art-check.js [--selftest]');
  process.exit(2);
}
