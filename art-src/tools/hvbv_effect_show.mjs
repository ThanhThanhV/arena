#!/usr/bin/env node
/**
 * 1. Xuất static/classic/data/original-effect-show.json từ TAB_EffectShow_1.lua (bản gốc APK).
 * 2. Dọn sạch 3 chuỗi mô tả kỹ năng tiếng Trung còn sót của tướng 43513 trong hero-catalog.json
 *    và 1 chuỗi "公会BOSS-龙爪" trong original-hero-source.json sang tiếng Việt chuẩn HVBV.
 */
import fs from 'fs';
import path from 'path';

const APK = 'C:/Users/ADMIN/Downloads/game/assets';
const STATIC_DATA = 'C:/Users/ADMIN/IdeaProjects/academy-arena/src/main/resources/static/classic/data';

function splitLuaRow(body) {
  const out = [];
  let cur = '', depth = 0, inStr = false, q = '';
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

function unquote(s) {
  s = String(s || '').trim();
  if ((s.startsWith('"') && s.endsWith('"')) || (s.startsWith("'") && s.endsWith("'"))) {
    return s.slice(1, -1).replace(/\\"/g, '"').replace(/\\n/g, '\n');
  }
  return s;
}

// 1. Export TAB_EffectShow_1.lua -> original-effect-show.json
const esTxt = fs.readFileSync(path.join(APK, 'src/data/TAB_EffectShow_1.lua'), 'utf8');
const byId = {};
const byName = {};
for (const line of esTxt.split(/\r?\n/)) {
  const m = line.match(/^TAB_EffectShow\[(\d+)\]\s*=\s*\{(.+)\}\s*$/);
  if (!m) continue;
  const id = String(Number(m[1]));
  const cols = splitLuaRow(m[2]);
  const name = unquote(cols[0]);
  const desc = unquote(cols[1]);
  const type = unquote(cols[2]);
  if (!name || /[\u4e00-\u9fff]/.test(name)) continue;
  byId[id] = { id: Number(id), name, desc, type };
  const norm = name.toLowerCase().trim();
  if (!byName[norm]) byName[norm] = Number(id);
}
const outEs = path.join(STATIC_DATA, 'original-effect-show.json');
fs.writeFileSync(outEs, JSON.stringify({ count: Object.keys(byId).length, byId, byName }, null, 2), 'utf8');
console.log(`Exported ${Object.keys(byId).length} TAB_EffectShow entries -> ${outEs}`);

// 2. Fix 3 Chinese descriptions on hero 43513 in hero-catalog.json
const catPath = path.join(STATIC_DATA, 'hero-catalog.json');
const catRaw = fs.readFileSync(catPath, 'utf8');
const catReplacements = [
  [
    '对敌方全体单位造成90%的伤害，并有30%的概率附加20%的【破甲】，持续2回合',
    'Gây cho toàn thể kẻ địch sát thương bằng 90% Công, có 30% tỉ lệ kèm 20% 【Phá giáp】, duy trì 2 lượt',
  ],
  [
    '恢复自身生命上限14%的生命，且为自己添加一个恢复2次的【回春】效果。回合开始时，恢复自身生命上限10%的生命',
    'Hồi cho bản thân 14% HP tối đa, đồng thời tự cộng hiệu quả 【Hồi xuân】 2 lần. Đầu mỗi lượt hồi 10% HP tối đa',
  ],
  [
    '回合开始时，选择我方优先后排生命最低的1个单位，若其生命值低于50%，则为其添加【绝对援护】效果，持续1回合',
    'Đầu lượt chọn 1 đồng minh (ưu tiên hàng sau) có HP thấp nhất; nếu HP dưới 50%, cộng hiệu quả 【Tuyệt Đối Viện Hộ】, duy trì 1 lượt',
  ],
];
let catFixed = catRaw;
let catCount = 0;
for (const [cn, vi] of catReplacements) {
  if (catFixed.includes(cn)) {
    catFixed = catFixed.split(cn).join(vi);
    catCount++;
  }
}
if (catCount > 0) {
  fs.writeFileSync(catPath, catFixed, 'utf8');
}
const remCatCn = (catFixed.match(/[\u4e00-\u9fff]/g) || []).length;
console.log(`hero-catalog.json: replaced ${catCount} strings, remaining CJK chars=${remCatCn}`);

// 3. Fix 1 Chinese string in original-hero-source.json
const srcPath = path.join(STATIC_DATA, 'original-hero-source.json');
const srcRaw = fs.readFileSync(srcPath, 'utf8');
const srcFixed = srcRaw.split('公会BOSS-龙爪').join('Boss Bang Hội - Long Trảo');
if (srcFixed !== srcRaw) {
  fs.writeFileSync(srcPath, srcFixed, 'utf8');
}
const remSrcCn = (srcFixed.match(/[\u4e00-\u9fff]/g) || []).length;
console.log(`original-hero-source.json: remaining CJK chars=${remSrcCn}`);
