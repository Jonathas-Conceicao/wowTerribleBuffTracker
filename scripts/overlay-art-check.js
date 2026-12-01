// PROC-04 / PROC-09: proves ProcOverlays.lua's ns.OVERLAY_ART rows, its Forever ProcRow rows, the
// shipped Media/Textures/overlay_* files and scripts/png2blp.js's SOURCELESS_BLPS list all agree, so
// a new texture is one row plus one file and nothing can drift.
//
//   node scripts/overlay-art-check.js             -- check the repo, exit 1 on any problem
//   node scripts/overlay-art-check.js --selftest  -- run the checker against embedded fixtures
//   any other argument exits 2 without checking anything.
//
// Rules: ids are unique; the id assigned to ns.OVERLAY_DEFAULT_ART names a row; every row has
// exactly one of path / file; every file row names an existing overlay_* .blp/.tga (case
// insensitive, as WoW paths are); every overlay_* file is named by exactly one row.
// Proc rows (Phase 96): every non-comment ProcRow( call has the exact shape
// ProcRow("<CLASS>", <spellID>, "<art>", "<position>", <scale>, <r>, <g>, <b>) (a malformed call is
// a problem, never skipped); its art names a file row (not the placeholder path row); its position
// is a key of ns.OVERLAY_POSITIONS; its scale is within [ns.OVERLAY_SCALE_MIN, ns.OVERLAY_SCALE_MAX];
// r, g, b are integers 0-255; its class is a class file token; no spellID appears twice; every
// shipped overlay_* file is used by at least one proc row. png2blp.js's SOURCELESS_BLPS equals the
// set of shipped overlay_* base names (both directions, case insensitive), and no name in it has a
// PNG of the same base name in Media/Source.
const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, '..');

const CLASSES = new Set([
  'WARRIOR', 'PALADIN', 'HUNTER', 'ROGUE', 'PRIEST', 'DEATHKNIGHT', 'SHAMAN', 'MAGE', 'WARLOCK',
  'MONK', 'DRUID', 'DEMONHUNTER', 'EVOKER',
]);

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

// The body of the brace table opened by the first `{` after marker, or null.
function tableBody(src, marker) {
  const start = src.indexOf(marker);
  if (start < 0) return null;
  const open = src.indexOf('{', start);
  let depth = 0;
  for (let i = open; i < src.length; i++) {
    if (src[i] === '{') depth++;
    else if (src[i] === '}' && --depth === 0) return src.slice(open + 1, i);
  }
  return null;
}

// png2blp.js's SOURCELESS_BLPS names (lower case), or null when the list is missing.
function parseAllowlist(pngSrc) {
  const marker = 'SOURCELESS_BLPS = new Set([';
  const start = pngSrc.indexOf(marker);
  if (start < 0) return null;
  const end = pngSrc.indexOf(']', start + marker.length);
  if (end < 0) return null;
  const names = new Set();
  const re = /"([^"]+)"|'([^']+)'/g;
  let m;
  const body = pngSrc.slice(start + marker.length, end);
  while ((m = re.exec(body))) names.add((m[1] || m[2]).toLowerCase());
  return names;
}

const PROC_SHAPE =
  /^ProcRow\("([A-Z]+)",\s*(\d+),\s*"([a-z_0-9]+)",\s*"([A-Za-z]+)",\s*(\d+(?:\.\d+)?),\s*(\d+),\s*(\d+),\s*(\d+)\)/;

function check(luaSrc, files, pngSrc, sourcePngs) {
  const problems = [];
  const src = stripComments(luaSrc);
  if (src.indexOf('ns.OVERLAY_ART = {') < 0) return ['ns.OVERLAY_ART = { not found'];
  const body = tableBody(src, 'ns.OVERLAY_ART = {');
  if (body === null) return ['ns.OVERLAY_ART table is not closed'];
  // Rows are the depth-1 brace groups of the table body.
  const rows = [];
  let depth = 0;
  let rs = -1;
  for (let i = 0; i < body.length; i++) {
    if (body[i] === '{') { if (depth++ === 0) rs = i; }
    else if (body[i] === '}' && --depth === 0) rows.push(body.slice(rs, i + 1));
  }
  const ids = new Set();
  const named = new Map();
  const fileOfArt = new Map();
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
      fileOfArt.set(id, base);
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

  // Proc rows.
  const positions = new Set();
  const posBody = tableBody(src, 'ns.OVERLAY_POSITIONS = {');
  if (posBody !== null) {
    const re = /\bkey\s*=\s*"([^"]+)"/g;
    let m;
    while ((m = re.exec(posBody))) positions.add(m[1]);
  }
  const scaleMin = Number((/ns\.OVERLAY_SCALE_MIN\s*=\s*(\d+(?:\.\d+)?)/.exec(src) || [])[1]);
  const scaleMax = Number((/ns\.OVERLAY_SCALE_MAX\s*=\s*(\d+(?:\.\d+)?)/.exec(src) || [])[1]);
  const procRows = [];
  const callRe = /(^|[^A-Za-z0-9_.:])ProcRow\s*\(/g;
  let cm;
  while ((cm = callRe.exec(src))) {
    const at = cm.index + cm[1].length;
    if (/function\s+$/.test(src.slice(Math.max(0, at - 20), at))) continue;
    const m = PROC_SHAPE.exec(src.slice(at));
    if (!m) {
      problems.push(`malformed proc row: ${src.slice(at, src.indexOf('\n', at) < 0 ? src.length : src.indexOf('\n', at)).trim()}`);
      continue;
    }
    procRows.push({ cls: m[1], spellID: m[2], art: m[3], position: m[4], scale: Number(m[5]), rgb: [m[6], m[7], m[8]] });
  }
  const spellIDs = new Set();
  const usedFiles = new Set();
  for (const p of procRows) {
    const tag = `proc row ${p.spellID}`;
    if (!CLASSES.has(p.cls)) problems.push(`${tag} has unknown class ${p.cls}`);
    if (spellIDs.has(p.spellID)) problems.push(`duplicate proc spellID ${p.spellID}`);
    spellIDs.add(p.spellID);
    if (!ids.has(p.art)) problems.push(`${tag} names unknown art ${p.art}`);
    else if (!fileOfArt.has(p.art)) problems.push(`${tag} names art ${p.art}, which has no file`);
    else usedFiles.add(fileOfArt.get(p.art));
    if (!positions.has(p.position)) problems.push(`${tag} has unknown position ${p.position}`);
    if (!(Number.isFinite(scaleMin) && Number.isFinite(scaleMax))) problems.push('ns.OVERLAY_SCALE_MIN / MAX not found');
    else if (!(p.scale >= scaleMin && p.scale <= scaleMax)) problems.push(`${tag} scale ${p.scale} is outside [${scaleMin}, ${scaleMax}]`);
    for (const v of p.rgb) if (!(Number(v) >= 0 && Number(v) <= 255)) problems.push(`${tag} colour ${v} is outside 0-255`);
  }
  for (const base of have) if (!usedFiles.has(base)) problems.push(`shipped file ${base} is used by no proc row`);

  // png2blp.js source-less allowlist.
  const allow = parseAllowlist(pngSrc || '');
  if (allow === null) problems.push('SOURCELESS_BLPS list not found in png2blp.js');
  else {
    for (const base of have) if (!allow.has(base)) problems.push(`shipped file ${base} is missing from SOURCELESS_BLPS`);
    for (const name of allow) if (!have.has(name)) problems.push(`SOURCELESS_BLPS names unshipped file ${name}`);
    const pngs = new Set((sourcePngs || []).filter((f) => /\.png$/i.test(f)).map((f) => f.replace(/\.png$/i, '').toLowerCase()));
    for (const name of allow) if (pngs.has(name)) problems.push(`SOURCELESS_BLPS name ${name} has a PNG in Media/Source`);
  }
  problems.rows = ids.size;
  problems.procRows = procRows.length;
  problems.sourceless = allow ? allow.size : 0;
  return problems;
}

function selftest() {
  const POS = 'ns.OVERLAY_POSITIONS = {\n{ key = "Top", label = "Top" },\n{ key = "LeftRight", label = "LR" },\n}\nns.OVERLAY_SCALE_MIN = 0.5\nns.OVERLAY_SCALE_MAX = 2\n';
  const lua = (rows, def, procs) =>
    `${POS}ns.OVERLAY_ART = {\n${rows}\n}\nns.OVERLAY_DEFAULT_ART = "${def || 'placeholder'}"\n` +
    'local function ProcRow(class, spellID, art, position, scale, r, g, b)\nend\n' + (procs || '');
  const allow = (...names) => `const SOURCELESS_BLPS = new Set([\n${names.map((n) => `\t"${n}",`).join('\n')}\n]);\n`;
  const ph = '{ id = "placeholder", label = "P", path = "x", defaultColor = { r = 1 } },';
  const fr = '{ id = "a", label = "A", file = "overlay_a" },';
  const pr = 'ProcRow("MAGE", 11213, "a", "LeftRight", 1, 255, 255, 255) -- ok\n';
  const pr2 = (s) => `ProcRow("DRUID", 16870, ${s}) -- x\n`;
  const full = lua(ph + fr, null, pr);
  const A = ['overlay_a.blp'];
  const cases = [
    ['placeholder only', lua(ph), [], allow(), [], 0],
    ['one file row', full, A, allow('overlay_a'), [], 0],
    ['orphan file', lua(ph), A, allow('overlay_a'), [], 1],
    ['missing file', lua(ph + fr, null, pr), [], allow(), [], 1],
    ['duplicate id', lua(ph + ph), [], allow(), [], 1],
    ['missing default', lua(ph, 'nope'), [], allow(), [], 1],
    ['path and file', lua('{ id = "placeholder", path = "x", file = "overlay_a" },'), A, allow('overlay_a'), [], 1],
    ['comment ignored', lua(ph + '\n-- { id = "z", file = "overlay_z" },'), [], allow(), [], 0],
    ['valid full fixture', full, A, allow('overlay_a'), ['icon_buff.png'], 0],
    ['proc row with unknown art', lua(ph + fr, null, pr + pr2('"zz", "Top", 1, 255, 255, 255')), A, allow('overlay_a'), [], 1],
    ['proc row naming the placeholder', lua(ph + fr, null, pr + pr2('"placeholder", "Top", 1, 255, 255, 255')), A, allow('overlay_a'), [], 1],
    ['shipped file used by no proc row', lua(ph + fr), A, allow('overlay_a'), [], 1],
    ['allowlist missing a shipped file', full, A, allow(), [], 1],
    ['allowlist naming an unshipped file', full, A, allow('overlay_a', 'overlay_b'), [], 1],
    ['allowlist missing entirely', full, A, '', [], 1],
    ['allowlisted name with a PNG', full, A, allow('overlay_a'), ['overlay_a.png'], 1],
    ['proc row with unknown position', lua(ph + fr, null, pr + pr2('"a", "Nowhere", 1, 255, 255, 255')), A, allow('overlay_a'), [], 1],
    ['proc row with scale 3', lua(ph + fr, null, pr + pr2('"a", "Top", 3, 255, 255, 255')), A, allow('overlay_a'), [], 1],
    ['proc row with colour 300', lua(ph + fr, null, pr + pr2('"a", "Top", 1, 300, 255, 255')), A, allow('overlay_a'), [], 1],
    ['proc row with unknown class', lua(ph + fr, null, pr + 'ProcRow("PIRATE", 1, "a", "Top", 1, 255, 255, 255)\n'), A, allow('overlay_a'), [], 1],
    ['duplicate proc spellID', lua(ph + fr, null, pr + pr), A, allow('overlay_a'), [], 1],
    ['malformed proc row', lua(ph + fr, null, pr + 'ProcRow("DRUID", 16870, "a", "Top")\n'), A, allow('overlay_a'), [], 1],
    ['commented-out proc row ignored', lua(ph + fr, null, pr + '-- ProcRow("DRUID", 16870, "zz", "Top")\n'), A, allow('overlay_a'), [], 0],
  ];
  let bad = 0;
  for (const [name, src, files, pngSrc, pngs, want] of cases) {
    const got = check(src, files, pngSrc, pngs).length > 0 ? 1 : 0;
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
  const pngSrc = fs.readFileSync(path.join(ROOT, 'scripts', 'png2blp.js'), 'utf8');
  const srcDir = path.join(ROOT, 'Media', 'Source');
  const sourcePngs = fs.existsSync(srcDir) ? fs.readdirSync(srcDir) : [];
  const problems = check(lua, files, pngSrc, sourcePngs);
  if (problems.length) {
    for (const p of problems) console.error('OVERLAY-ART: ' + p);
    process.exit(1);
  }
  const nFiles = files.filter((f) => /^overlay_/i.test(f)).length;
  console.log(`OVERLAY-ART CHECK PASS (${problems.rows} rows, ${nFiles} files, ${problems.procRows} proc rows, ${problems.sourceless} sourceless)`);
} else {
  console.error('usage: node scripts/overlay-art-check.js [--selftest]');
  process.exit(2);
}
