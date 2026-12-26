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

const REPO_MUSIC_DIR = path.join(REPO, 'src/main/resources/static/classic-game/res/music');
const APK_MUSIC_DIR = path.join(APK, 'res/music');
const MUSIC_DIR = fs.existsSync(path.join(REPO_MUSIC_DIR, 'bgm')) ? REPO_MUSIC_DIR : APK_MUSIC_DIR;
const DATA_DIR = path.join(APK, 'src/data');
const EFFECTS_JSON = path.join(REPO, 'src/main/resources/static/assets/hvbv-pack/classic/effects.json');
const CATALOG_JSON = path.join(REPO, 'src/main/resources/static/classic/data/hero-catalog.json');
const OUT_JSON = path.join(REPO, 'src/main/resources/static/classic/data/original-audio-map.json');

function listAudio(sub) {
  const dir = path.join(MUSIC_DIR, sub);
  if (!fs.existsSync(dir)) return new Map();
  // Map basename -> filename (.ogg được ưu tiên nếu trùng basename với .mp3; .mp3 hỗ trợ tốt cả iOS Safari & Chrome)
  const map = new Map();
  for (const f of fs.readdirSync(dir).sort()) {
    const low = f.toLowerCase();
    if (!low.endsWith('.ogg') && !low.endsWith('.mp3')) continue;
    const base = f.replace(/\.(ogg|mp3)$/i, '');
    if (!map.has(base) || low.endsWith('.ogg')) {
      map.set(base, f);
    }
  }
  return map;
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

/** Nối TAB_X_1.lua với các file bổ sung TAB_X_<heroId>.lua (hvbv_hero_patch.py). */
function readTab(name) {
  return fs.readdirSync(DATA_DIR).filter(f => new RegExp(`^${name}_\\d+\\.lua$`).test(f)).sort()
    .map(f => fs.readFileSync(path.join(DATA_DIR, f), 'utf8')).join('\n');
}

function stripStr(v) {
  const s = String(v || '').trim();
  if ((s.startsWith('"') && s.endsWith('"')) || (s.startsWith("'") && s.endsWith("'"))) {
    return s.slice(1, -1);
  }
  return s;
}

const bgmMap = listAudio('bgm');
const uiMap = listAudio('ui');
const effMap = listAudio('effect');
const guideMap = listAudio('guide');

// 1. BGM
const bgm = {};
for (const [k, f] of [...bgmMap.entries()].sort((a, b) => a[0].localeCompare(b[0]))) {
  bgm[k] = `/classic-game/res/music/bgm/${f}`;
}

// 2. UI SFX & Dialogues
const ui = {};
for (const [k, f] of [...uiMap.entries()].sort((a, b) => a[0].localeCompare(b[0]))) {
  ui[k] = `/classic-game/res/music/ui/${f}`;
}

// 3. Guide VO
const guide = {};
for (const [k, f] of [...guideMap.entries()].sort((a, b) => a[0].localeCompare(b[0]))) {
  guide[k] = `/classic-game/res/music/guide/${f}`;
}

// 4. Hero voices from TAB_Hero_1.lua (only files verified on disk)
const heroVoices = {};
const heroLua = readTab('TAB_Hero');
for (const line of heroLua.split(/\r?\n/)) {
  const m = line.match(/^TAB_Hero\[(\d+)\]\s*=\s*\{(.+)\}\s*$/);
  if (!m) continue;
  const heroId = m[1];
  const cols = splitLuaRow(m[2]);
  const voice = Number(cols[22]);
  if (voice > 0 && uiMap.has(`ui_${voice}`)) {
    heroVoices[heroId] = `ui_${voice}`;
  }
}

// 5. EffectPerfor -> StartSound + HitSound + audio metadata chuẩn 100% TAB_EffectPerfor_1.lua (chỉ ghi file âm thanh có thật trên đĩa)
// Ánh xạ nhóm HitSound (1..15 + 31517010 + 63501011) sang đúng bộ SFX chiến đấu thật của APK (res/music/effect/StartSound_*.ogg)
// vì bản APK gốc tách HitSound_*.ogg sang gói tải nhỏ (g_checkResNeedReplay), khiến 85/97 tướng im lặng khi đánh thường.
const RAW_HIT_SOUND_MAP = {
  '1': 'StartSound_41514010',        // Kiếm nhẹ / vũ khí gọn (0.74s — Tohka)
  '2': 'StartSound_51509030',        // Đao / Katana / Song kiếm (0.70s — Sesshomaru)
  '3': 'StartSound_63501020',        // Băng / Thủy / Pháp kiếm (0.94s — Rimuru)
  '4': 'StartSound_52517010',        // Ma pháp / Hỏa / Hắc ám (1.21s — Gojo)
  '5': 'StartSound_44516010',        // Thanh tẩy / Buff / Phép nhẹ (1.60s — Orihime)
  '6': 'StartSound_61503010',        // Quang minh / Cung tên / Thiên Sứ (1.29s — Yhwach)
  '7': 'StartSound_54514030',        // Sóng âm / Khí công / Xung kích (1.26s — Miku)
  '8': 'StartSound_53516010',        // Sấm sét / Lôi kích (1.60s — Sasuke)
  '9': 'StartSound_54518010',        // Súng đạn / Hỏa lực (2.14s — Bayonetta)
  '10': 'StartSound_41518010',       // Quyền thuật / Đấm thép (1.62s — Luffy)
  '11': 'StartSound_51502110',       // Đấm nặng / Thể thuật / Võ sư (1.06s — Songoku)
  '12': 'StartSound_44516010',       // Trị liệu / Hồi sinh / Hộ thuẫn (1.60s — Orihime)
  '13': 'StartSound_51515020',       // Chém lửa / Pháp thuật kỹ năng (1.19s — Iori)
  '14': 'StartSound_42515010',       // Ma thuật nặng / Hắc ám kỹ năng (1.32s — Lelouch)
  '15': 'StartSound_64502010',       // Tuyệt kỹ / Nổ lớn năng lượng (1.51s — Kaguya)
  '31517010': 'StartSound_51509030', // Kirito đánh thường — song kiếm sắc gọn
  '63501011': 'StartSound_63501020', // Rimuru đánh thường — chính SFX đánh thường skin Rimuru
};
const hitSoundMap = {};
for (const [hid, key] of Object.entries(RAW_HIT_SOUND_MAP)) {
  if (effMap.has(key)) hitSoundMap[hid] = key;
}
// Có HitSound_*.ogg gốc (lấy từ APK 2.2121.4) thì luôn dùng, bảng mượn tiếng ở trên chỉ để dự phòng khi thiếu file
for (const key of effMap.keys()) {
  const own = key.match(/^HitSound_(\d+)$/);
  if (own) hitSoundMap[own[1]] = key;
}

// Bổ sung ngoại lệ đánh thường có StartSound=0 & HitSound=0 trong TAB_EffectPerfor gốc
const EXTRA_PERFOR_HIT_IDS = {
  '1001': '1',     // Đánh thường vật lý (quái/mặc định)
  '1002': '4',     // Đánh thường ma pháp
  '1003': '2',     // Đánh thường sát thương chuẩn
  '1010': '13',    // Kỹ năng vật lý (quái)
  '1020': '14',    // Kỹ năng ma pháp (quái)
  '1200111': '13', // Boss Guild (52512)
  '54506010': '9', // Dạ Ma Nữ / Akemi Homura (skin 54506020 dùng HitSound=9 súng đạn)
};

const perforStartSounds = {};
const perforHitSounds = {};
const perforMeta = {};
const epLua = readTab('TAB_EffectPerfor');
for (const line of epLua.split(/\r?\n/)) {
  const m = line.match(/^TAB_EffectPerfor\[(\d+)\]\s*=\s*\{(.+)\}\s*$/);
  if (!m) continue;
  const pid = m[1];
  const cols = splitLuaRow(m[2]);
  const startSound = Number(cols[21]) || 0;
  const orbSound = Number(cols[22]) || 0;
  const hitSound = Number(cols[23]) || 0;
  let bigSound = Number(cols[24]) || 0;
  // Nếu TAB_EffectPerfor gốc để BigSound=0 nhưng trên đĩa có file voice bổ sung khớp đúng pid (<pid>.mp3/.ogg), tự động nối vào perforMeta
  if (bigSound <= 0 && effMap.has(pid)) {
    bigSound = Number(pid);
  } else if (bigSound <= 0 && pid.length === 8 && /(20|30|40)$/.test(pid)) {
    // Biến thể skin (*20/*30/*40) tự động kế thừa voice chiêu thức tương ứng của bản gốc (*10) nếu có trên đĩa
    const basePid = pid.slice(0, 6) + '10';
    if (effMap.has(basePid)) {
      bigSound = Number(basePid);
    } else if (perforMeta[basePid]?.big && effMap.has(String(perforMeta[basePid].big))) {
      bigSound = Number(perforMeta[basePid].big);
    } else if (effMap.has(pid.slice(0, 5) + '1') && pid[5] === '3') {
      bigSound = Number(pid.slice(0, 5) + '1');
    }
  }
  const meta = {};
  if (startSound > 0) {
    meta.start = startSound;
    if (effMap.has(`StartSound_${startSound}`)) {
      perforStartSounds[pid] = `StartSound_${startSound}`;
    }
  }
  if (orbSound > 0) meta.orb = orbSound;
  if (hitSound > 0) {
    meta.hit = hitSound;
    if (hitSoundMap[String(hitSound)]) {
      perforHitSounds[pid] = hitSoundMap[String(hitSound)];
    }
  } else if (EXTRA_PERFOR_HIT_IDS[pid] && hitSoundMap[EXTRA_PERFOR_HIT_IDS[pid]]) {
    perforHitSounds[pid] = hitSoundMap[EXTRA_PERFOR_HIT_IDS[pid]];
  }
  if (bigSound > 0) meta.big = bigSound;
  if (Object.keys(meta).length) perforMeta[pid] = meta;
}

// Skin (*20/*30/*40) có StartSound bị thiếu file trên đĩa & HitSound=0 (vd: 14511020 Thương Ngự Đỏ skin) kế thừa SFX đánh thường/kỹ năng từ bản gốc (*10)
for (const pid of Object.keys(perforMeta)) {
  if (!perforStartSounds[pid] && !perforHitSounds[pid] && pid.length === 8 && /(20|30|40)$/.test(pid)) {
    const basePid = pid.slice(0, 6) + '10';
    if (perforStartSounds[basePid]) {
      perforHitSounds[pid] = perforStartSounds[basePid];
    } else if (perforHitSounds[basePid]) {
      perforHitSounds[pid] = perforHitSounds[basePid];
    }
  }
}

// 6. Hero & Skin -> Action -> SFX (ưu tiên StartSound chính xác, fallback sang perforHitSounds chuẩn TAB_EffectPerfor.HitSound;
// TUYỆT ĐỐI không ghép đoán theo 5 số đầu để tránh trộn Stand *1111 hay skin vào tướng gốc!)
const effJson = fs.existsSync(EFFECTS_JSON) ? JSON.parse(fs.readFileSync(EFFECTS_JSON, 'utf8')) : {};
const heroSkillSounds = {};

for (const [key, entry] of Object.entries(effJson)) {
  if (key === 'basic' || key === 'anchors' || !entry || typeof entry !== 'object') continue;
  const bag = {};
  for (const act of ['att', 'skill', 'ult', 'chase']) {
    const pid = entry[act]?.pid;
    const pidStr = pid ? String(pid) : '';
    const resolved = (pidStr && (perforStartSounds[pidStr] || perforHitSounds[pidStr])) || null;
    if (resolved) bag[act] = resolved;
  }
  // Đảm bảo skill/ult bị thiếu file StartSound trong APK vẫn kế thừa đúng âm thanh vũ khí đánh thường của chính tướng đó
  if (bag.att) {
    if (entry.skill && !bag.skill) bag.skill = bag.att;
    if (entry.ult && !bag.ult) bag.ult = bag.att;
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
  if (!uiMap.has(voiceId)) continue;
  if (!supportVoices[heartenId]) supportVoices[heartenId] = {};
  if (!supportVoices[heartenId][sceneType]) supportVoices[heartenId][sceneType] = [];
  supportVoices[heartenId][sceneType].push({ id: voiceId, text });
}

// 8. All verified effect files index (StartSound + BigSound skill voices; .mp3 gắn ?v=<size> để bust cache khi tinh chỉnh voice)
const effectFiles = {};
for (const [k, f] of [...effMap.entries()].sort((a, b) => a[0].localeCompare(b[0]))) {
  let suffix = '';
  if (f.toLowerCase().endsWith('.mp3')) {
    try {
      const st = fs.statSync(path.join(MUSIC_DIR, 'effect', f));
      suffix = `?v=${st.size}`;
    } catch { /* ignore */ }
  }
  effectFiles[k] = `/classic-game/res/music/effect/${f}${suffix}`;
}

const bigSoundCount = new Set(
  Object.values(perforMeta)
    .map(m => m.big)
    .filter(id => id > 0 && effMap.has(String(id)))
).size;

const manifest = {
  version: 2,
  baseUrl: '/classic-game/res/music',
  stats: {
    totalFiles: bgmMap.size + uiMap.size + effMap.size + guideMap.size,
    bgmCount: bgmMap.size,
    uiCount: uiMap.size,
    effectCount: effMap.size,
    guideCount: guideMap.size,
    bigSoundCount,
    heroVoiceCount: Object.keys(heroVoices).length,
    perforStartSoundCount: Object.keys(perforStartSounds).length,
    perforHitSoundCount: Object.keys(perforHitSounds).length,
    perforMetaCount: Object.keys(perforMeta).length,
    heroSkillSoundHeroCount: Object.keys(heroSkillSounds).length,
    supportHeroineCount: Object.keys(supportVoices).length,
  },
  bgm,
  ui,
  effect: effectFiles,
  guide,
  heroVoices,
  hitSoundMap,
  perforStartSounds,
  perforHitSounds,
  perforMeta,
  heroSkillSounds,
  supportVoices,
};

fs.writeFileSync(OUT_JSON, JSON.stringify(manifest, null, 2), 'utf8');
console.log('Generated:', OUT_JSON);
console.log('Stats:', JSON.stringify(manifest.stats, null, 2));
