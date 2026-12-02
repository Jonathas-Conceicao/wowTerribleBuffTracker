// MTRK-01 / MTRK-02: static proof of the meta-tracker identity invariants, so nothing can drift.
//
//   node scripts/meta-identity-check.js             -- check the repo, exit 1 on any problem
//   node scripts/meta-identity-check.js --selftest  -- run the checker against embedded fixtures
//   any other argument exits 2 without checking anything.
//
// Rules (on comment-stripped text unless noted):
//   R1  Core.lua: ns.META_KINDS holds exactly the ns.KIND values that start with "meta", and
//       function ns:IsMetaKey( is defined after it.
//   R2  CDMTab.lua: every itemPool:Acquire() is followed by item.spellID = ... and then
//       ApplyTileBanner(item), both before the next Acquire(); ApplyTileBanner is defined after
//       CreateIconFrame and before its first call, and its body asks ns:IsMetaKey( and sets the
//       banner with Banner:SetShown(.
//   R3  CDMTab.lua: no Banner:Show(, exactly one Banner:SetShown(, banner:Hide() in CreateIconFrame
//       and frame.Banner:Hide() in the pool reset.
//   R4  The banner textures are drawn nowhere else: no meta_banner/item_banner and no .Banner outside CDMTab.
//   R5  (raw text, comments count) no META_DESCRIPTIONS and no descriptionLines anywhere.
//   R6  Display.lua: function ns:ShowMetaTrackerTooltip( exists, the header string occurs once across
//       all files, every META_KEY field has a META_TRACKER_TEXT entry and every meta kind has a
//       META_KIND_LINE entry.
const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, '..');
const HEADER = 'TBT Meta Tracker: ';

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

// The body of a top-level `function name(...)` / `local function name(...)` up to the next line that
// is exactly `end` at column 0 (an indented `end` closes a nested block, not the function).
function funcBody(src, header) {
  const at = src.indexOf(header);
  if (at < 0) return null;
  const m = /\nend[ \t]*(\n|$)/.exec(src.slice(at));
  return m ? src.slice(at, at + m.index) : src.slice(at);
}

function check(files) {
  const problems = [];
  const norm = (t) => (t || '').replace(/\r/g, '');
  const raw = { core: norm(files.core), cdm: norm(files.cdm), display: norm(files.display) };
  const others = {};
  for (const k of Object.keys(files.others || {})) others[k] = norm(files.others[k]);
  const core = stripComments(raw.core);
  const cdm = stripComments(raw.cdm);
  const display = stripComments(raw.display);
  const otherStripped = {};
  for (const k of Object.keys(others)) otherStripped[k] = stripComments(others[k]);

  // R1
  const kindBody = tableBody(core, 'ns.KIND = {');
  const metaBody = tableBody(core, 'ns.META_KINDS = {');
  const kindNames = new Map();
  if (kindBody === null) problems.push('R1: ns.KIND table not found in Core.lua');
  else {
    const re = /([A-Z_]+)\s*=\s*"([A-Za-z]+)"/g;
    let m;
    while ((m = re.exec(kindBody))) kindNames.set(m[1], m[2]);
  }
  const metaNames = [];
  if (metaBody === null) problems.push('R1: ns.META_KINDS table not found in Core.lua');
  else {
    const re = /\[ns\.KIND\.([A-Z_]+)\]\s*=\s*true/g;
    let m;
    while ((m = re.exec(metaBody))) metaNames.push(m[1]);
  }
  const wantMeta = [...kindNames].filter(([, v]) => v.startsWith('meta')).map(([k]) => k).sort();
  const haveMeta = [...metaNames].sort();
  if (kindBody !== null && metaBody !== null && wantMeta.join() !== haveMeta.join()) {
    problems.push(`R1: ns.META_KINDS is [${haveMeta}] but the meta kinds are [${wantMeta}]`);
  }
  const metaAt = core.indexOf('ns.META_KINDS =');
  const fnAt = core.indexOf('function ns:IsMetaKey(');
  if (fnAt < 0) problems.push('R1: function ns:IsMetaKey( not found in Core.lua');
  else if (metaAt >= 0 && fnAt < metaAt) problems.push('R1: ns:IsMetaKey is defined before ns.META_KINDS');

  // R2 / R3
  const acquireRe = /itemPool:Acquire\(\)/g;
  const acquires = [];
  let am;
  while ((am = acquireRe.exec(cdm))) acquires.push(am.index);
  acquires.forEach((at, i) => {
    const next = i + 1 < acquires.length ? acquires[i + 1] : cdm.length;
    const span = cdm.slice(at, Math.min(next, at + 2500));
    const bannerAt = span.indexOf('ApplyTileBanner(item)');
    if (bannerAt < 0) problems.push(`R2: Acquire() #${i + 1} has no ApplyTileBanner(item) before the next Acquire()`);
    else {
      // The pool reset clears spellID, so a banner applied before the assignment always hides.
      const assignAt = span.search(/item\.spellID\s*=(?!=)/);
      if (assignAt < 0 || assignAt > bannerAt) problems.push(`R2: Acquire() #${i + 1} calls ApplyTileBanner(item) before item.spellID is assigned`);
    }
  });
  const defHeader = 'local function ApplyTileBanner(';
  const defAt = cdm.indexOf(defHeader);
  const createAt = cdm.indexOf('local function CreateIconFrame(');
  const calls = [];
  const callRe = /ApplyTileBanner\(/g;
  let cm;
  while ((cm = callRe.exec(cdm))) if (cm.index !== defAt + 'local function '.length) calls.push(cm.index);
  if (defAt < 0) problems.push('R2: local function ApplyTileBanner( not found in CDMTab.lua');
  else {
    if (calls.length !== acquires.length) problems.push(`R2: ${calls.length} ApplyTileBanner calls for ${acquires.length} Acquire() calls`);
    if (createAt < 0 || defAt < createAt) problems.push('R2: ApplyTileBanner is defined before CreateIconFrame');
    if (calls.length && defAt > calls[0]) problems.push('R2: ApplyTileBanner is defined below its first call');
    const body = funcBody(cdm, defHeader) || '';
    if (body.indexOf('ns:IsMetaKey(') < 0) problems.push('R2: ApplyTileBanner does not call ns:IsMetaKey(');
    if (body.indexOf('Banner:SetShown(') < 0) problems.push('R2: ApplyTileBanner does not call Banner:SetShown(');
  }
  if (/Banner:Show\(/.test(cdm)) problems.push('R3: a Banner:Show( call exists');
  const setShown = (cdm.match(/Banner:SetShown\(/g) || []).length;
  if (setShown !== 1) problems.push(`R3: ${setShown} Banner:SetShown( calls, expected exactly 1`);
  const createBody = funcBody(cdm, 'local function CreateIconFrame(') || '';
  if (createBody.indexOf('banner:Hide()') < 0) problems.push('R3: CreateIconFrame does not hide the banner');
  if (cdm.indexOf('frame.Banner:Hide()') < 0) problems.push('R3: the pool reset does not call frame.Banner:Hide()');

  // R4
  const nonCdm = Object.assign({ 'Display.lua': display }, otherStripped);
  for (const name of Object.keys(nonCdm)) {
    for (const art of ['meta_banner', 'item_banner']) if (nonCdm[name].indexOf(art) >= 0) problems.push(`R4: ${name} names ${art}`);
    if (/\.Banner\b/.test(nonCdm[name])) problems.push(`R4: ${name} touches .Banner`);
  }

  // R5
  const rawAll = Object.assign({ 'Core.lua': raw.core, 'CDMTab.lua': raw.cdm, 'Display.lua': raw.display }, others);
  for (const name of Object.keys(rawAll)) {
    if (rawAll[name].indexOf('META_DESCRIPTIONS') >= 0) problems.push(`R5: ${name} mentions META_DESCRIPTIONS`);
    if (rawAll[name].indexOf('descriptionLines') >= 0) problems.push(`R5: ${name} mentions descriptionLines`);
  }

  // R6
  if (display.indexOf('function ns:ShowMetaTrackerTooltip(') < 0) problems.push('R6: function ns:ShowMetaTrackerTooltip( not found in Display.lua');
  const strippedAll = [core, cdm, display, ...Object.values(otherStripped)];
  const headerCount = strippedAll.reduce((n, t) => n + t.split(HEADER).length - 1, 0);
  if (headerCount !== 1) problems.push(`R6: "${HEADER}" occurs ${headerCount} times, expected exactly 1`);
  const keyBody = tableBody(core, 'ns.META_KEY = {') || '';
  const keyNames = [];
  const keyRe = /([A-Z_]+)\s*=\s*ns:TrackerKey\(/g;
  let km;
  while ((km = keyRe.exec(keyBody))) keyNames.push(km[1]);
  const textBody = tableBody(display, 'META_TRACKER_TEXT = {');
  if (textBody === null) problems.push('R6: META_TRACKER_TEXT table not found in Display.lua');
  else for (const n of keyNames) if (textBody.indexOf(`[ns.META_KEY.${n}]`) < 0) problems.push(`R6: META_KEY.${n} has no META_TRACKER_TEXT entry`);
  const lineBody = tableBody(display, 'META_KIND_LINE = {');
  if (lineBody === null) problems.push('R6: META_KIND_LINE table not found in Display.lua');
  else for (const n of wantMeta) if (lineBody.indexOf(`[ns.KIND.${n}]`) < 0) problems.push(`R6: KIND.${n} has no META_KIND_LINE entry`);
  return problems;
}

function good() {
  const core = [
    'ns.KIND = {',
    '\tUSER_BUFF = "userBuff",',
    '\tMETA_SKILL = "metaSkill",',
    '\tMETA_ITEM = "metaItem",',
    '\tMETA_REMINDER = "metaReminder",',
    '\tMETA_OVERLAY = "metaOverlay",',
    '}',
    'ns.META_KEY = {',
    '\tLUST = ns:TrackerKey(ns.KIND.META_SKILL, "lust"),',
    '\tPOT = ns:TrackerKey(ns.KIND.META_ITEM, "pot"),',
    '}',
    'ns.META_KINDS = {',
    '\t[ns.KIND.META_SKILL] = true,',
    '\t[ns.KIND.META_ITEM] = true,',
    '\t[ns.KIND.META_REMINDER] = true,',
    '\t[ns.KIND.META_OVERLAY] = true,',
    '}',
    'function ns:IsMetaKey(key)',
    '\treturn ns.META_KINDS[ns:KeyKind(key)] == true',
    'end',
    '',
  ].join('\n');
  const cdm = [
    'local function CreateIconFrame()',
    '\tbanner:Hide()',
    'end',
    'local function ApplyTileBanner(item)',
    '\titem.Banner:SetShown(ns:IsMetaKey(item.key))',
    'end',
    'local function Build()',
    '\tlocal item = itemPool:Acquire()',
    '\titem.spellID = key',
    '\tApplyTileBanner(item)',
    '\tlocal item = itemPool:Acquire()',
    '\titem.spellID = other',
    '\tApplyTileBanner(item)',
    'end',
    'local function Reset(frame)',
    '\tframe.Banner:Hide()',
    'end',
    '',
  ].join('\n');
  const display = [
    'local META_TRACKER_TEXT = {',
    '\t[ns.META_KEY.LUST] = { name = "Lust", line = "x" },',
    '\t[ns.META_KEY.POT] = { name = "Pot", line = "x" },',
    '}',
    'local META_KIND_LINE = {',
    '\t[ns.KIND.META_SKILL] = "a",',
    '\t[ns.KIND.META_ITEM] = "b",',
    '\t[ns.KIND.META_REMINDER] = "c",',
    '\t[ns.KIND.META_OVERLAY] = "d",',
    '}',
    'function ns:ShowMetaTrackerTooltip(frame, key)',
    '\tGameTooltip:SetText("' + HEADER + '" .. name)',
    'end',
    '',
  ].join('\n');
  return { core, cdm, display, others: { 'Providers.lua': 'local x = 1\n' } };
}

function selftest() {
  const mutate = (fn) => {
    const f = good();
    fn(f);
    return f;
  };
  const sub = (key, from, to) => (f) => {
    if (f[key].indexOf(from) < 0) throw new Error(`fixture lacks ${from}`);
    f[key] = f[key].split(from).join(to);
  };
  const cases = [
    ['good fixture', good(), 0],
    ['CRLF fixture', mutate((f) => { for (const k of ['core', 'cdm', 'display']) f[k] = f[k].replace(/\n/g, '\r\n'); }), 0],
    ['second Acquire without a banner', mutate(sub('cdm', '\tApplyTileBanner(item)\n\tlocal item = itemPool:Acquire()', '\tlocal item = itemPool:Acquire()')), 1],
    ['banner applied before spellID is assigned', mutate(sub('cdm', '\titem.spellID = other\n\tApplyTileBanner(item)', '\tApplyTileBanner(item)\n\titem.spellID = other')), 1],
    ['indented end before banner:Hide in CreateIconFrame', mutate(sub('cdm', '\tbanner:Hide()', '\tif x then\n\t\ty()\n\tend\n\tbanner:Hide()')), 0],
    ['Banner:Show call', mutate((f) => { f.cdm += 'item.Banner:Show()\n'; }), 1],
    ['second Banner:SetShown', mutate((f) => { f.cdm += 'item.Banner:SetShown(true)\n'; }), 1],
    ['META_KINDS holds a user kind', mutate(sub('core', '\t[ns.KIND.META_OVERLAY] = true,', '\t[ns.KIND.META_OVERLAY] = true,\n\t[ns.KIND.USER_BUFF] = true,')), 1],
    ['META_KINDS missing metaOverlay', mutate(sub('core', '\t[ns.KIND.META_OVERLAY] = true,\n', '')), 1],
    ['META_DESCRIPTIONS in a comment', mutate((f) => { f.cdm += '-- META_DESCRIPTIONS\n'; }), 1],
    ['descriptionLines in Display', mutate((f) => { f.display += 'local x = info.descriptionLines\n'; }), 1],
    ['META_KEY without a text entry', mutate(sub('core', '\tPOT = ns:TrackerKey(ns.KIND.META_ITEM, "pot"),', '\tPOT = ns:TrackerKey(ns.KIND.META_ITEM, "pot"),\n\tNEW = ns:TrackerKey(ns.KIND.META_ITEM, "new"),')), 1],
    ['meta kind without a kind line', mutate(sub('display', '\t[ns.KIND.META_OVERLAY] = "d",\n', '')), 1],
    ['meta_banner in Display', mutate((f) => { f.display += 'local t = "meta_banner"\n'; }), 1],
    ['item_banner in Display', mutate((f) => { f.display += 'local t = "item_banner"\n'; }), 1],
    ['.Banner in another file', mutate((f) => { f.others['Providers.lua'] = 'frame.Banner:Hide()\n'; }), 1],
    ['ApplyTileBanner defined below its first call', mutate((f) => {
      const def = 'local function ApplyTileBanner(item)\n\titem.Banner:SetShown(ns:IsMetaKey(item.key))\nend\n';
      f.cdm = f.cdm.replace(def, '') + def;
    }), 1],
    ['header string twice', mutate((f) => { f.others['Providers.lua'] = 'local s = "' + HEADER + '"\n'; }), 1],
    ['pool reset missing the banner hide', mutate(sub('cdm', '\tframe.Banner:Hide()\n', '')), 1],
    ['ApplyTileBanner without IsMetaKey', mutate(sub('cdm', 'ns:IsMetaKey(item.key)', 'true')), 1],
    ['commented-out header ignored', mutate((f) => { f.others['Providers.lua'] = '-- "' + HEADER + '"\n'; }), 0],
  ];
  let bad = 0;
  for (const [name, files, want] of cases) {
    const got = check(files);
    const ok = (got.length > 0 ? 1 : 0) === want;
    console.log(`${ok ? 'PASS' : 'FAIL'}: ${name}${got.length ? ' -> ' + got[0] : ''}`);
    if (!ok) bad++;
  }
  if (bad) process.exit(1);
  console.log(`META-IDENTITY SELFTEST PASS (${cases.length} cases)`);
}

const args = process.argv.slice(2);
if (args.length === 1 && args[0] === '--selftest') {
  selftest();
} else if (args.length === 0) {
  const read = (n) => fs.readFileSync(path.join(ROOT, n), 'utf8');
  const others = {};
  for (const n of fs.readdirSync(ROOT)) {
    if (/\.lua$/i.test(n) && !['Core.lua', 'CDMTab.lua', 'Display.lua'].includes(n)) others[n] = read(n);
  }
  const problems = check({ core: read('Core.lua'), cdm: read('CDMTab.lua'), display: read('Display.lua'), others });
  if (problems.length) {
    for (const p of problems) console.error('meta-identity-check: ' + p);
    process.exit(1);
  }
  console.log('meta-identity-check: OK');
} else {
  console.error('usage: node scripts/meta-identity-check.js [--selftest]');
  process.exit(2);
}
