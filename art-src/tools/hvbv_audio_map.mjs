#!/usr/bin/env node
/**
 * Sinh static/classic/data/original-audio-map.json từ dữ liệu APK gốc (TAB_Hero, TAB_EffectPerfor,
 * TAB_HeartenVoice) và danh sách file .ogg thực tế trong static/classic-game/res/music/.
 *
 * Đảm bảo 100% đường dẫn xuất ra đều tồn tại trên đĩa → tuyệt đối không phát sinh HTTP 404.
 */
import fs from 'fs';
import path from 'path';

const REPO = path.resolve(process.argv[2] || 'C:/Users/ADMIN/IdeaProjects/academy-arena');
const APK = path.resolve(process.argv[3] || 'C:/Users/ADMIN/Downloads/game/assets');

const MUSIC_DIR = path.join(REPO, 'src/main/resources/static/classic-game/res/music');
const DATA_DIR = path.join(APK, 'src/data');
const EFFECTS_JSON = path.join(REPO, 'src/main/resources/static/assets/hvbv-pack/classic/effects.json');
const CATALOG_JSON = path.join(REPO, 'src/main/resources/static/classic/data/hero-catalog.json');
const OUT_JSON = path.join(REPO, 'src/main/resources/static/classic/data/original-audio-map.json');

function listOgg(sub) {
  const dir = path.join(MUSIC_DIR, sub);
  if (!fs.existsSync(dir)) return new Set();
  return new Set(fs.readdirSync(dir).filter(f => f.toLowerCase().endsWith('.ogg')));
}

function splitLuaRow(body) {
  const out = [];
  let cur = '';
  let depth = 0;
  let inStr = false;
  let q = '';
  for (let i = 0; i < body.length; i++) {
    const ch = body[i];
    if (inStr) {
      cur += ch;
      if (ch === '\\' && i + 1 < body.length) { cur += body[++i]; continue; }
      if (ch === q) inStr = false;
    } else if (ch === '"' || ch === "'") {
      inStr = true; q = ch; cur += ch;
    } else if (ch === '{') {
      depth++; cur += ch;
    } else if (ch === '}') {
      depth--; cur += ch;
    } else if (ch === ',' && depth === 0) {
      out.push(cur.trim()); cur = '';
    } else {
      cur += ch;
    }
  }
  if (cur.trim()) out.push(cur.trim());
  return out;
}

function stripStr(v) {
  const s = String(v || '').trim();
  if ((s.startsWith('"') && s.endsWith('"')) || (s.startsWith("'") && s.endsWith("'"))) {
    return s.slice(1, -1);
  }
  return s;
}

const bgmSet = listOgg('bgm');
const uiSet = listOgg('ui');
const effSet = listOgg('effect');
const guideSet = listOgg('guide');

// 1. BGM
const bgm = {};
for (const f of [...bgmSet].sort()) {
  const k = f.replace(/\.ogg$/i, '');
  bgm[k] = `/classic-game/res/music/bgm/${f}`;
}

// 2. UI SFX & Dialogues
const ui = {};
for (const f of [...uiSet].sort()) {
  const k = f.replace(/\.ogg$/i, '');
  ui[k] = `/classic-game/res/music/ui/${f}`;
}

// 3. Guide VO
const guide = {};
for (const f of [...guideSet].sort()) {
  const k = f.replace(/\.ogg$/i, '');
  guide[k] = `/classic-game/res/music/guide/${f}`;
}

// 4. Hero voices from TAB_Hero_1.lua (only files verified on disk)
const heroVoices = {};
const heroLua = fs.readFileSync(path.join(DATA_DIR, 'TAB_Hero_1.lua'), 'utf8');
for (const line of heroLua.split(/\r?\n/)) {
  const m = line.match(/^TAB_Hero\[(\d+)\]\s*=\s*\{(.+)\}\s*$/);
  if (!m) continue;
  const heroId = m[1];
  const cols = splitLuaRow(m[2]);
  const voice = Number(cols[22]);
  if (voice > 0 && uiSet.has(`ui_${voice}.ogg`)) {
    heroVoices[heroId] = `ui_${voice}`;
  }
}

// 5. EffectPerfor -> StartSound + audio metadata chuẩn 100% TAB_EffectPerfor_1.lua (chỉ ghi file .ogg có thật trên đĩa)
const perforStartSounds = {};
const perforMeta = {};
const epLua = fs.readFileSync(path.join(DATA_DIR, 'TAB_EffectPerfor_1.lua'), 'utf8');
for (const line of epLua.split(/\r?\n/)) {
  const m = line.match(/^TAB_EffectPerfor\[(\d+)\]\s*=\s*\{(.+)\}\s*$/);
  if (!m) continue;
  const pid = m[1];
  const cols = splitLuaRow(m[2]);
  const startSound = Number(cols[21]) || 0;
  const orbSound = Number(cols[22]) || 0;
  const hitSound = Number(cols[23]) || 0;
  const bigSound = Number(cols[24]) || 0;
  const meta = {};
  if (startSound > 0) {
    meta.start = startSound;
    if (effSet.has(`StartSound_${startSound}.ogg`)) {
      perforStartSounds[pid] = `StartSound_${startSound}`;
    }
  }
  if (orbSound > 0) meta.orb = orbSound;
  if (hitSound > 0) meta.hit = hitSound;
  if (bigSound > 0) meta.big = bigSound;
  if (Object.keys(meta).length) perforMeta[pid] = meta;
}

// 6. Hero & Skin -> Action -> StartSound (100% chuẩn theo effects.json pid -> TAB_EffectPerfor.StartSound;
// TUYỆT ĐỐI không ghép đoán theo 5 số đầu để tránh trộn Stand *1111 (vd Saitama -> The Hand) hay skin vào tướng gốc!)
const effJson = fs.existsSync(EFFECTS_JSON) ? JSON.parse(fs.readFileSync(EFFECTS_JSON, 'utf8')) : {};
const heroSkillSounds = {};

for (const [key, entry] of Object.entries(effJson)) {
  if (key === 'basic' || key === 'anchors' || !entry || typeof entry !== 'object') continue;
  const bag = {};
  for (const act of ['att', 'skill', 'ult', 'chase']) {
    const pid = entry[act]?.pid;
    if (pid && perforStartSounds[String(pid)]) {
      bag[act] = perforStartSounds[String(pid)];
    }
  }
  if (Object.keys(bag).length) heroSkillSounds[key] = bag;
}

// 7. Support / Hearten voices from TAB_HeartenVoice_1.lua (only files verified on disk)
const supportVoices = {};
const hvLua = fs.readFileSync(path.join(DATA_DIR, 'TAB_HeartenVoice_1.lua'), 'utf8');
for (const line of hvLua.split(/\r?\n/)) {
  const m = line.match(/^TAB_HeartenVoice\[(\d+)\]\s*=\s*\{(.+)\}\s*$/);
  if (!m) continue;
  const cols = splitLuaRow(m[2]);
  const heartenId = String(Number(cols[0]));
  const sceneType = String(Number(cols[1]));
  const voiceId = stripStr(cols[2]);
  const text = stripStr(cols[3]);
  if (!uiSet.has(`${voiceId}.ogg`)) continue;
  if (!supportVoices[heartenId]) supportVoices[heartenId] = {};
  if (!supportVoices[heartenId][sceneType]) supportVoices[heartenId][sceneType] = [];
  supportVoices[heartenId][sceneType].push({ id: voiceId, text });
}

// 8. All verified effect files index
const effectFiles = {};
for (const f of [...effSet].sort()) {
  const k = f.replace(/\.ogg$/i, '');
  effectFiles[k] = `/classic-game/res/music/effect/${f}`;
}

const manifest = {
  version: 2,
  baseUrl: '/classic-game/res/music',
  stats: {
    totalFiles: bgmSet.size + uiSet.size + effSet.size + guideSet.size,
    bgmCount: bgmSet.size,
    uiCount: uiSet.size,
    effectCount: effSet.size,
    guideCount: guideSet.size,
    heroVoiceCount: Object.keys(heroVoices).length,
    perforStartSoundCount: Object.keys(perforStartSounds).length,
    perforMetaCount: Object.keys(perforMeta).length,
    heroSkillSoundHeroCount: Object.keys(heroSkillSounds).length,
    supportHeroineCount: Object.keys(supportVoices).length,
  },
  bgm,
  ui,
  effect: effectFiles,
  guide,
  heroVoices,
  perforStartSounds,
  perforMeta,
  heroSkillSounds,
  supportVoices,
};

fs.writeFileSync(OUT_JSON, JSON.stringify(manifest, null, 2), 'utf8');
console.log('Generated:', OUT_JSON);
console.log('Stats:', JSON.stringify(manifest.stats, null, 2));
