// Classic — màn trận đánh gốc (UIFight) phát lại BattleReport của backend bằng Spine 3.5 tướng gốc.
// Bố cục ô đứng: Panel_hero_1..18 của UIFight.csb (1–9 phe mình, 10–18 phe địch; 1–3 hàng đầu, trên → dưới).
// Thời điểm trúng đòn: sự kiện Spine "faqi_*" / "chufa_*" trong động tác (như Hero.lua gốc), không có thì 50%.
/* global spine */

import { heroItemCell, itemCell, loadLayout, mountHvbvScreen, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
const ROLE_FALLBACK_MODEL = { TANK: 'sanim_131011', DPS: 'sanim_112021', CONTROL: 'sanim_221011', SUPPORT: 'sanim_144041' };
import { packIcon } from '../engine/icon-pack.js';
import { BUFF_FX_DIR, FX_DIR, HERO_SCALE, SpineStage, createUiSpineOverlay, loadEffects } from '../engine/spine-stage.js';
import { AudioEngine, playSupportVoice } from '../engine/audio.js';
import { GameApi } from '../core/api.js';

let battleNavigator = null;
export function setBattleNavigator(fn) {
    battleNavigator = typeof fn === 'function' ? fn : null;
}

const FACTION_TO_RACE_ID = { SCIENCE: 1, MAGIC: 2, COMBAT: 3, DIVINE: 4, DEMON: 5, CHAOS: 7 };
// Bảng 27 cấu hình biểu tượng Hào Quang chuẩn TAB_Formation.lua (res/icon/Race/race_<icon>.png)
const FORMATION_ICONS = [
    { races: [4], icon: 4 }, { races: [4, 5], icon: 25 }, { races: [4, 1], icon: 7 }, { races: [4, 2], icon: 8 },
    { races: [4, 3], icon: 9 }, { races: [4, 5, 1], icon: 10 }, { races: [4, 5, 2], icon: 11 }, { races: [4, 5, 3], icon: 12 },
    { races: [4, 1, 2], icon: 13 }, { races: [4, 1, 3], icon: 14 }, { races: [4, 2, 3], icon: 15 }, { races: [5], icon: 5 },
    { races: [5, 1], icon: 16 }, { races: [5, 2], icon: 17 }, { races: [5, 3], icon: 18 }, { races: [5, 1, 2], icon: 19 },
    { races: [5, 2, 3], icon: 20 }, { races: [5, 1, 3], icon: 21 }, { races: [1], icon: 1 }, { races: [1, 2], icon: 22 },
    { races: [1, 3], icon: 23 }, { races: [2], icon: 2 }, { races: [2, 3], icon: 24 }, { races: [3], icon: 3 },
    { races: [6], icon: 6 }, { races: [7], icon: 27 },
];
// Hiệu ứng Spine chuẩn TAB_EffectPerfor của 5 Thần Khí gốc (60001..60005 — Weapon.lua: self.heroScale = 0.6)
const WEAPON_HERO_SCALE = 0.6;
const ARTIFACT_FX_TABLE = {
    1: { icon: 60001, sc: 150, ht: 1, start: [60001, 5, 0], hit: [600001, 5, 0] },
    2: { icon: 60002, sc: 150, ht: 1, start: [60002, 5, 0], hit: [100110111, 5, 0] },
    3: { icon: 60003, sc: 150, ht: 1, start: [60003, 5, 0], hit: [60003, 5, 1] },
    4: { icon: 60004, sc: 150, ht: 2, start: [60004, 5, 0], hit: [600004, 5, 0] },
    5: { icon: 60005, sc: 150, ht: 2, start: [60005, 5, 0], hit: [600005, 5, 0] },
};
// Hiệu ứng Spine chuẩn TAB_EffectPerfor của 10 Tiếp Ứng gốc (70001..70010 — Hearten.lua: self.heroScale = 0.6, startScale = 0.6 * 1.5 * sc / 100)
const HEARTEN_HERO_SCALE = 0.6;
const SUPPORT_FX_TABLE = {
    1:  { sc: 140, ht: 1, start: [[70001, 5, 0]], hit: [700001, 5, 0] },
    2:  { sc: 150, ht: 3, start: [[70002, 5, 0]], hit: [700002, 5, 0] },
    3:  { sc: 120, ht: 2, start: [[70003, 5, 0]], hit: [700003, 5, 0] },
    4:  { sc: 130, ht: 2, start: [[70004, 5, 0]], hit: [700004, 5, 0] },
    5:  { sc: 60,  ht: 2, start: [[70005, 5, 0]], hit: [700005, -5, 0] },
    6:  { sc: 40,  ht: 2, start: [[70006, 5, 0]], hit: [700006, 5, 0] },
    7:  { sc: 50,  ht: 2, start: [[70007, 5, 0]], hit: [700007, 5, 0] },
    8:  { sc: 50,  ht: 2, start: [[70008, 5, 0]], hit: [44508320111, 5, 3] },
    9:  { sc: 38,  ht: 2, start: [[70009, 5, 0]], hit: [700009, 5, 0], at: 2, aux: [[700009, -5, 1]] },
    10: { sc: 50,  ht: 2, start: [[70010, 5, 0], [70110, 6, 0]], hit: [700010, 5, 0] },
};
// Hiệu ứng 10 Linh Sủng phối hợp chuẩn TAB_EffectPerfor[700001..700010] + UIBigMoveNew.lua (bigmove_700001..700010.png + seffect_70000)
const SUPPORT_SPRITE_FX_TABLE = {
    1:  { ht: 1, bigMove: 700001, hit: [70000, 5, 0] }, // Puck
    2:  { ht: 3, bigMove: 700002, hit: [70000, 5, 0] }, // Bicorn
    3:  { ht: 2, bigMove: 700003, hit: [70000, 5, 0] }, // Ukogi
    4:  { ht: 2, bigMove: 700004, hit: [70000, 5, 0] }, // Leo
    5:  { ht: 2, bigMove: 700005, hit: [70000, 5, 0] }, // Salome
    6:  { ht: 2, bigMove: 700006, hit: [70000, 5, 0] }, // Nhẫn Phong
    7:  { ht: 2, bigMove: 700007, hit: [70000, 5, 0] }, // Cheese Kun
    8:  { ht: 2, bigMove: 700008, hit: [70000, 5, 0] }, // Chocobo
    9:  { ht: 2, bigMove: 700009, hit: [70000, 5, 0] }, // Thỏ
    10: { ht: 2, bigMove: 700010, hit: [70000, 5, 0] }, // Tử Hồn Trùng
};

/** Tính biểu tượng Hào Quang Hệ & số tướng kích hoạt chuẩn UIFight.lua:546-746 (TAB_ArrangmentAtt + TAB_Formation). */
function computeFormationVisual(unitList) {
    const counts = { 1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 7: 0 };
    (unitList || []).forEach(u => {
        const rid = FACTION_TO_RACE_ID[u.faction];
        if (rid) counts[rid] = (counts[rid] || 0) + 1;
    });
    const hasHarmony = counts[1] >= 1 && counts[2] >= 1 && counts[3] >= 1 && counts[4] >= 1 && counts[5] >= 1;
    const activeGroups = [];
    const activeRaceNum = {};
    if (hasHarmony) {
        activeGroups.push(6);
    } else {
        [1, 2, 3].forEach(r => { if (counts[r] >= 2) { activeGroups.push(r); activeRaceNum[r] = counts[r]; } });
        [4, 5].forEach(r => { if (counts[r] >= 1) { activeGroups.push(r); activeRaceNum[r] = counts[r]; } });
    }
    let icon = 99;
    let matchedRaces = [];
    if (activeGroups.length) {
        const sorted = [...activeGroups].sort((a, b) => a - b);
        const found = FORMATION_ICONS.find(f => f.races.length === sorted.length && f.races.every(r => sorted.includes(r)));
        if (found) { icon = found.icon; matchedRaces = found.races; }
    }
    if (icon === 99 && counts[7] > 0) icon = 27;
    return { icon, matchedRaces, activeRaceNum, counts, hasHarmony };
}

let duelDiskFxPromise = null;
function loadDuelDiskEffects() {
    if (!duelDiskFxPromise) {
        duelDiskFxPromise = fetch('/classic/data/original-dueldisk-effects.json')
            .then(r => (r.ok ? r.json() : { byCardId: {}, byCardType: {} }))
            .catch(() => ({ byCardId: {}, byCardType: {} }));
    }
    return duelDiskFxPromise;
}

const W = 720;
const H = 1280;
// Toạ độ chân (Image_hero_line_k) theo UIFight.csb gốc — dùng khi chưa có bố cục trong gói
const SLOT_FEET = {
    1: [258, 712], 2: [258, 581], 3: [258, 436], 4: [156, 712], 5: [156, 581], 6: [156, 436], 7: [55, 712], 8: [55, 581], 9: [55, 436],
    10: [462, 712], 11: [462, 581], 12: [462, 436], 13: [565, 712], 14: [565, 581], 15: [565, 436], 16: [667, 712], 17: [667, 581], 18: [667, 436],
};
const MVP_DIR = '/classic-game/res/icon/HeroMvp/';
const BIGMOVE_DIR = '/classic-game/res/icon/BigMove/';
const UI_FX_DIR = '/classic-game/res/uieffect/';
const FACTION_RACE_TEX = {
    SCIENCE: 'common_33.png',
    MAGIC: 'common_34.png',
    COMBAT: 'common_35.png',
    DIVINE: 'common_36.png',
    DEMON: 'common_37.png',
    CHAOS: 'common_382.png',
};
// Mốc đội hình của UIFight gốc (Panel_enemy_center_1/2, Panel_center) — y đã trừ nửa ô (50) như Hero.lua
const CENTER_L = [150, 583];
const CENTER_R = [560, 583];
const CENTER_MID = [355, 583];
const ACTION_ANIM = { BASIC_ATTACK: 'att', ACTIVE_SKILL: 'skill', ULTIMATE: 'ultimateskill' };
const ACTION_PERF = { BASIC_ATTACK: 'att', ACTIVE_SKILL: 'skill', ULTIMATE: 'ult' };
const PERF_ACTION_TYPE = {
    1: 'att', 2: 'skill', 3: 'ultimateskill',
    4: 'superskill', 5: 'superskill2', 6: 'superskill3',
    7: 'superskill4', 8: 'superskill5', 9: 'superskill6',
};
const SPEED_STORAGE_KEY = 'hvbv_battle_speed';

function playSfx(kind) {
    if (kind === 'win') { AudioEngine.playBattleResultSfx(true); return; }
    if (kind === 'lose') { AudioEngine.playBattleResultSfx(false); return; }
}

const CSS = `
.cb-root{position:absolute;inset:0;z-index:1400;background:#000}
/* Chuẩn bố cục Hero.csb Panel_title + tỷ lệ ảnh gốc hp_bg (92×14) / hp_loadingbar (88×10):
   Neo gọn ngay trên đỉnh đầu mỗi tướng, tách sạch huy hiệu hệ bên trái để KHÔNG BAO GIỜ che mép trái thanh HP hay thanh giáp ảo:
   - Image_type (common_33..37/382.png): 24×24 tại left:0, sát mép trái thanh HP (không lấn vào ruột HP/giáp ảo)
   - Image_1 (common_67.png): 46×13, chỉ số cấp trắng viền đen 1px
   - Image_2 (hp_bg.png): 78×11; ruột LoadingBar_hp 74×7 rõ nét cả khi thu nhỏ trên desktop; giáp ảo full-height trắng-xanh nối ngay sau HP
   - ListView_buff: 84×18 ngay dưới thanh HP (16.5×16.5 mỗi icon sạch, tối đa 5 icon) */
.cb-unit-hud{position:absolute;width:104px;height:44px;margin-left:-52px;pointer-events:none;z-index:4}
.cb-hud-race{position:absolute;left:0px;bottom:18px;width:24px;height:24px;background:center/contain no-repeat;filter:drop-shadow(0 1px 2px rgba(0,0,0,.85));z-index:4}
.cb-hud-lvpill{position:absolute;left:20px;bottom:29px;width:46px;height:13px;padding-left:8px;box-sizing:border-box;display:flex;align-items:center;justify-content:flex-start;background:url('/assets/hvbv-pack/ui/tex/common_67.png') center/100% 100% no-repeat;z-index:2}
.cb-hud-lv{font:800 11.5px/1 'HVBV-UTM',system-ui,sans-serif;color:#fff;text-shadow:-1px 0 #000,1px 0 #000,0 -1px #000,0 1px #000}
.cb-hud-hp{position:absolute;left:22px;bottom:19px;width:78px;height:11px;padding:2px;box-sizing:border-box;background:url('/classic-game/res/icon/UIFight/hp_bg.png') center/100% 100% no-repeat;filter:drop-shadow(0 1px 1.5px rgba(0,0,0,.85));z-index:3}
.cb-hud-hp.has-shield{box-shadow:0 0 0 1px rgba(186,230,253,.96),0 0 6px rgba(56,189,248,.85);border-radius:2px}
.cb-hud-hp-track{position:relative;width:74px;height:7px;overflow:hidden;border-radius:1px;background:rgba(12,10,16,.78)}
.cb-hud-hp b{position:absolute;left:0;top:0;bottom:0;background:url('/classic-game/res/icon/UIFight/hp_sub_loadingbar.png') left center/74px 100% no-repeat;transition:width .48s .14s ease-out;z-index:1}
.cb-hud-hp.enemy b{background-image:url('/classic-game/res/icon/UIFight/hp_sub_loadingbar_m.png')}
.cb-hud-hp i{position:absolute;left:0;top:0;bottom:0;background:url('/classic-game/res/icon/UIFight/hp_loadingbar.png') left center/74px 100% no-repeat;transition:width .18s ease-out;z-index:2}
.cb-hud-hp.enemy i{background-image:url('/classic-game/res/icon/UIFight/hp_loadingbar_m.png')}
.cb-hud-hp u{position:absolute;left:0;top:0;bottom:0;display:none;background:linear-gradient(180deg,#ffffff 0%,#e0f7ff 45%,#7dd3fc 100%);box-shadow:inset 0 0 0 1px rgba(14,165,233,.45),0 0 4px rgba(186,230,253,.95);border-left:1px solid rgba(12,74,110,.78);box-sizing:border-box;transition:left .18s ease-out,width .18s ease-out;text-decoration:none;z-index:3}
.cb-status{position:absolute;left:22px;bottom:0px;width:84px;height:18px;display:flex;justify-content:flex-start;align-items:center;gap:1.5px;pointer-events:auto;white-space:nowrap;z-index:5}
.cb-status .cb-bf{position:relative;display:inline-block;width:16.5px;height:16.5px;flex:0 0 16.5px;background:center/contain no-repeat;filter:drop-shadow(0 1px 1.5px rgba(0,0,0,.9));cursor:pointer}
.cb-status .cb-bf em{position:absolute;right:0;bottom:-1px;font:800 9.5px/1 'HVBV-UTM',system-ui,sans-serif;font-style:normal;color:#fff;text-shadow:-1px 0 #000,1px 0 #000,0 -1px #000,0 1px #000}
.cb-num{position:absolute;width:220px;margin-left:-110px;text-align:center;font:900 32px 'HVBV-UTM',system-ui,sans-serif;pointer-events:none;z-index:20;
  text-shadow:-2px 0 #000,2px 0 #000,0 -2px #000,0 2px #000,0 3px 4px rgba(0,0,0,.7);animation:cbUp 1.05s ease-out forwards}
.cb-num.dmg{color:#ffe14a}.cb-num.crit{color:#ff5b3a;font-size:40px}.cb-num.heal{color:#6dff6d}.cb-num.info{color:#9fe0ff;font-size:22px}
.cb-num.absorb{color:#bae6fd;font-size:23px;letter-spacing:.3px;text-shadow:-2px 0 #082f49,2px 0 #082f49,0 -2px #082f49,0 2px #082f49,0 3px 5px rgba(0,0,0,.85)}
.cb-num.counter{color:#ffb347;font-size:20px;letter-spacing:.4px}
.cb-num.dodge{color:#7dd3fc;font-size:24px}
/* Chuẩn Hero.lua:2614 playBuffActionText: nền dải atg_bg.png + chữ xanh lá (buff) / đỏ hồng (debuff) / xanh băng (khiên) */
.cb-num.buff,.cb-num.debuff,.cb-num.shield{width:auto;min-width:128px;margin-left:0;transform:translateX(-50%);padding:3px 18px;font-size:20px;line-height:1.2;white-space:nowrap;
  background:url('/classic-game/res/icon/UIFight/atg_bg.png') center/100% 100% no-repeat;animation:cbBuffUp 1.12s ease-out forwards}
.cb-num.buff{color:#55dd6f}.cb-num.debuff{color:#ff8080}.cb-num.shield{color:#7dd3fc}.cb-num.dot{color:#ff9c42;font-size:25px}
@keyframes cbUp{0%{transform:translateY(0) scale(.65);opacity:0}16%{transform:translateY(-12px) scale(1.14);opacity:1}100%{transform:translateY(-74px) scale(1);opacity:0}}
@keyframes cbBuffUp{0%{transform:translate(-50%,0) scale(.7);opacity:0}18%{transform:translate(-50%,-10px) scale(1.08);opacity:1}78%{transform:translate(-50%,-42px) scale(1);opacity:1}100%{transform:translate(-50%,-62px) scale(.96);opacity:0}}
.cb-banner{position:absolute;left:18px;right:18px;padding:0 10px;box-sizing:border-box;text-align:center;font:900 32px/1.15 'HVBV-Cafeta','HVBV-UTM',system-ui,sans-serif;color:#ffe873;text-shadow:-2px 0 #4a1c00,2px 0 #4a1c00,0 -2px #4a1c00,0 2px #4a1c00,0 4px 10px #000;white-space:normal;word-break:break-word;pointer-events:none;z-index:25;animation:cbBan 1.05s ease-out forwards}
@keyframes cbBan{0%{transform:scale(1.85);opacity:0}20%{transform:scale(1);opacity:1}80%{opacity:1}100%{opacity:0}}
.cb-result{position:absolute;inset:0;display:grid;place-items:center;background:rgba(0,0,0,.55);z-index:40}
.cb-result div{font:900 76px system-ui;color:#ffe873;text-shadow:0 0 8px #000,4px 4px 0 #7a3a00;text-align:center}
.cb-result small{display:block;font:700 22px system-ui;color:#fff;margin-top:14px}
.cb-result.lose div{color:#b9c4ff;text-shadow:0 0 8px #000,4px 4px 0 #1a2260}
.cb-end{position:absolute;inset:0;z-index:40;background:rgba(0,0,0,.6);animation:cbFade .3s}
.cb-mvp{position:absolute;inset:0;background-size:100% 100%}
.cb-rew{position:absolute;left:60px;right:60px;bottom:470px;display:flex;flex-wrap:wrap;justify-content:center;gap:18px;font:700 22px system-ui;color:#fff;text-shadow:0 0 3px #000}
.cb-rew span{display:inline-flex;align-items:center;gap:6px}
@keyframes cbFade{from{opacity:0}to{opacity:1}}
/* Chuẩn UIBigMove.csb: Panel_hero_show (150px, không nền tím giả) kẹp giữa uieffect_56 (dưới, clip 150px) và uieffect_55 (trên, clip 150px) */
.cb-cut{position:absolute;left:0;bottom:765px;width:720px;height:150px;z-index:35;pointer-events:none;overflow:hidden;
  background:transparent;animation:cbCutBg .82s ease-out forwards}
.cb-cut img{position:absolute;left:0;top:-9px;width:720px;height:167px;max-width:none;object-fit:contain;
  filter:drop-shadow(0 4px 12px rgba(0,0,0,.78));animation:cbCutL .82s cubic-bezier(.16,1,.3,1) forwards}
.cb-cut.enemy img{left:0;animation-name:cbCutR;transform:scaleX(-1)}
.cb-cut img.is-mvp{left:50%;top:0;width:auto;height:150px;margin-left:-120px}
.cb-cut b{position:absolute;right:18px;bottom:8px;max-width:56%;padding:3px 14px;border-radius:8px;
  background:linear-gradient(90deg,rgba(12,6,26,0),rgba(12,6,26,.78) 22%,rgba(12,6,26,.88));
  text-align:right;font:900 26px/1.15 'HVBV-Cafeta','HVBV-UTM',system-ui,sans-serif;color:#ffe873;letter-spacing:.6px;
  text-shadow:-2px 0 #4a1800,2px 0 #4a1800,0 -2px #4a1800,0 2px #4a1800,0 3px 8px #000;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;
  animation:cbCutT .82s ease-out forwards}
.cb-cut.enemy b{right:auto;left:18px;text-align:left;background:linear-gradient(270deg,rgba(12,6,26,0),rgba(12,6,26,.78) 22%,rgba(12,6,26,.88))}
.cb-flash{position:absolute;inset:0;z-index:34;pointer-events:none;animation:cbFlash .48s ease-out forwards}
@keyframes cbFlash{0%{opacity:.78}100%{opacity:0}}
.cb-mute{position:absolute;left:18px;bottom:1098px;z-index:36;width:44px;height:44px;border-radius:50%;border:2px solid #ffd36b;
  background:rgba(16,12,28,.84);color:#ffe873;font:700 20px/1 system-ui;display:grid;place-items:center;cursor:pointer;pointer-events:auto;box-shadow:0 2px 6px rgba(0,0,0,.55)}
@keyframes cbCutBg{0%{opacity:0}12%{opacity:1}82%{opacity:1}100%{opacity:0}}
@keyframes cbCutL{0%{translate:-540px 0;opacity:0}18%{translate:0 0;opacity:1}82%{translate:18px 0;opacity:1}100%{translate:140px 0;opacity:0}}
@keyframes cbCutR{0%{translate:540px 0;opacity:0}18%{translate:0 0;opacity:1}82%{translate:-18px 0;opacity:1}100%{translate:-140px 0;opacity:0}}
@keyframes cbCutT{0%{opacity:0;translate:60px 0}22%{opacity:1;translate:0 0}82%{opacity:1}100%{opacity:0}}
@keyframes cbDuelGlow{0%,100%{box-shadow:0 0 0 4px #ffe484,0 0 20px rgba(255,212,96,.95);filter:brightness(1.22)}50%{box-shadow:0 0 0 7px #fff7c2,0 0 32px rgba(96,165,250,1);filter:brightness(1.45)}}
.cb-duel-slot-active{z-index:12 !important;border-radius:10px;animation:cbDuelGlow .48s ease-in-out infinite}
@keyframes cbSupGlow{0%,100%{filter:drop-shadow(0 0 10px rgba(255,212,96,.95)) brightness(1.18)}50%{filter:drop-shadow(0 0 22px rgba(255,240,160,1)) brightness(1.38)}}
.cb-sup-casting{z-index:28 !important;animation:cbSupGlow .48s ease-in-out infinite}
.cb-art-badge{position:relative;width:100%;height:100%;display:flex;flex-direction:column;align-items:center;justify-content:center;pointer-events:none}
.cb-art-badge img{width:76px;height:76px;object-fit:contain;filter:drop-shadow(0 3px 8px rgba(251,191,36,.65));animation:cbArtFloat 2.4s ease-in-out infinite}
@keyframes cbArtFloat{0%,100%{transform:translateY(0)}50%{transform:translateY(-6px)}}`;

function ensureCss() {
    if (document.getElementById('cb-css')) return;
    const st = document.createElement('style');
    st.id = 'cb-css';
    st.textContent = CSS;
    document.head.appendChild(st);
}

const sleep = (ms) => new Promise(r => setTimeout(r, ms));

// ------------------------------------------------------------------ Spine

// ------------------------------------------------------------------ phát lại trận
function animDuration(data, name) {
    const a = data.findAnimation(name);
    return a ? a.duration : 0;
}

/**
 * Mở màn trận đánh và phát lại báo cáo trận.
 * @param {object} report BattleReportDto
 * @param {{host: HTMLElement, title?: string, onClose?: Function}} opts
 */
export async function playBattle(report, opts) {
    ensureCss();
    const root = document.createElement('div');
    root.className = 'cb-root';
    // Ẩn tạm các overlay CSB (.hvu-overlay z-index 1320) đang mở phía dưới (UIAdventureDaily, UITower, UITowerPurgatory...)
    // để màn chiến đấu và UIWin/UILose không bị che khuất hoặc chặn thao tác.
    const hiddenOverlays = [...document.querySelectorAll('.hvu-overlay')].map((ov) => ({
        el: ov,
        vis: ov.style.visibility,
        pe: ov.style.pointerEvents,
    }));
    const restoreOverlays = () => {
        hiddenOverlays.forEach(({ el, vis, pe }) => {
            el.style.visibility = vis;
            el.style.pointerEvents = pe;
        });
    };
    hiddenOverlays.forEach(({ el }) => {
        el.style.visibility = 'hidden';
        el.style.pointerEvents = 'none';
    });
    opts.host.appendChild(root);

    let ui = null;
    try {
        ui = await mountHvbvScreen('UIFight', root);
    } catch {
        ui = null; // chưa có bố cục trong gói: vẫn đánh trên nền tối
    }
    // lớp gốc thiết kế 720×1280 của bố cục (toạ độ Cocos: gốc dưới-trái)
    const field = ui ? (ui.el('Panel_heros') || ui.root) : null;
    const layer = field || root;
    if (ui) {
        ['Panel_artifact_enemies_pets', 'Panel_artifact_my_pets', 'Panel_artifact_enemies', 'Panel_artifact_my',
            'Image_help_my', 'Image_help_other', 'Panel_skill_show', 'Panel_gift_time', 'Panel_hurt_all',
            'Panel_wave_times', 'Panel_adv_buff', 'Panel_reward_tips', 'Panel_adv_reward', 'Panel_fight_black',
            'Panel_duelcard', 'Panel_dueldisk', 'Panel_my_support_duel', 'Panel_enemy_support_duel'].forEach(n => ui.all(n).forEach(e => ui.hide(e)));
        ui.show('Button_buff');
        ui.show('Image_outpost');
        ui.show('Button_fight_close');
        const roundNumEl = ui.el('Text_round_num');
        const roundDesEl = ui.el('Text_round_des');
        if (roundNumEl) {
            roundNumEl.style.left = '22px';
            roundNumEl.style.width = '102px';
            roundNumEl.style.justifyContent = 'flex-end';
            roundNumEl.style.whiteSpace = 'nowrap';
            ui.text(roundNumEl, '1/15');
        }
        if (roundDesEl) {
            roundDesEl.style.left = '132px';
            roundDesEl.style.width = '68px';
            roundDesEl.style.justifyContent = 'flex-start';
            roundDesEl.style.whiteSpace = 'nowrap';
            ui.text(roundDesEl, 'Lượt');
        }
        for (let k = 1; k <= 18; k++) ui.all(`Image_hero_line_${k}`).forEach(e => ui.hide(e));
        const t = ui.el('Text_outpost');
        if (t) ui.text(t, opts.title || report.stageTitle || 'Trận đánh');
        // Đồng bộ ngay toàn bộ chữ HUD tĩnh trước khi await API phụ để không nháy placeholder ("999999999", "Xem", "Rời chiến đấu")
        ['Text_skip', 'Text_buff'].forEach(n => { const e = ui.el(n); if (e) ui.text(e, n === 'Text_skip' ? 'Bỏ qua' : 'Buff'); });
        const tc0 = ui.el('Text_fight_close');
        if (tc0) ui.text(tc0, 'Thoát');
        const pwr0 = (side) => (report.initialUnits || []).filter(u => u.playerSide === side)
            .reduce((total, unit) => total + (unit.combatPower != null
                ? Number(unit.combatPower)
                : unit.atk * 5 + unit.def * 3 + Math.round(unit.maxHp / 2)), 0);
        ui.text('Text_myname', opts.playerName || 'Bạn');
        ui.text('Text_foename', opts.enemyName || report.stageTitle || 'Đối thủ');
        const fn0 = ui.all('Text_fight_num');
        if (fn0[0]) { ui.text(fn0[0], String(pwr0(true))); fn0[0].style.paddingLeft = '22px'; }
        if (fn0[1]) { ui.text(fn0[1], String(pwr0(false))); fn0[1].style.paddingLeft = '22px'; }
    }

    const hasDuelEvents = (report.events || []).some(ev =>
        ev.type === 'DUEL_DISK_SKILL' || String(ev.actorUnitId || '').startsWith('DUEL:') || String(ev.actorUnitId || '').startsWith('DUEL_CARD:')
    );
    const [duelDiskFxTable, duelOverview, supportOverview, artifactOverview] = await Promise.all([
        hasDuelEvents ? loadDuelDiskEffects() : Promise.resolve({ byCardId: {}, byCardType: {} }),
        GameApi.getOriginalDuelDisk().catch(() => null),
        GameApi.getOriginalSupport().catch(() => null),
        GameApi.getOriginalArtifacts().catch(() => null),
    ]);
    const equippedDuelHoles = (duelOverview?.holes || []).filter(h => h && h.unlocked && h.card && Number(h.card.id) > 0);
    const deployedSupport = (supportOverview?.heartens || []).find(h => h && h.deployed) || null;
    const equippedArtId = Number(artifactOverview?.equippedArtifactId || 0);
    const equippedArtifact = equippedArtId > 0
        ? (artifactOverview?.artifacts || []).find(a => a && Number(a.id) === equippedArtId && a.unlocked) || null
        : null;
    const duelSlotEls = [];
    let supportHelpEl = null;
    let supportAngerEls = [];
    let artifactBarEl = null;
    let artifactPanelEl = null;
    if (ui && equippedArtifact) {
        artifactPanelEl = ui.el('Panel_artifact_my');
        if (artifactPanelEl) {
            ui.show(artifactPanelEl);
            artifactPanelEl.style.zIndex = '5';
            artifactPanelEl.style.pointerEvents = 'none';
            const artFxHost = artifactPanelEl.querySelector('[data-n="Panel_artifact_effect"]');
            const artChangeTxt = artifactPanelEl.querySelector('[data-n="Text_artifact_change"]');
            if (artChangeTxt) ui.hide(artChangeTxt);
            artifactBarEl = artifactPanelEl.querySelector('[data-n="LoadingBar_artifact"]');
            if (artFxHost) {
                artFxHost.innerHTML = `<div class="cb-art-badge"><img src="/classic-game/res/icon/Magic/magic_${equippedArtifact.icon || (60000 + equippedArtId)}.png" alt=""></div>`;
            }
            if (artifactBarEl) {
                artifactBarEl.style.width = '45px';
                artifactBarEl.style.transition = 'width .28s ease';
            }
        }
    }
    const updateArtifactBar = (round, resetZero = false) => {
        if (!artifactBarEl) return;
        const pct = resetZero ? 0 : (((Math.max(1, Number(round) || 1) - 1) % 3) + 1) / 3;
        artifactBarEl.style.width = `${Math.round(136 * pct)}px`;
    };
    const updateSupportAnger = (round, resetZero = false) => {
        if (!supportAngerEls.length) return;
        // Chuẩn UIFight.lua:976-997 & Hearten.lua:38-40: num = {3, 4, 1, 2} theo round % 4;
        // Hiệp 1 sáng 3/4 vạch cong, hiệp 2 sáng 4/4 rồi khi tung chiêu ẩn toàn bộ 4 vạch về 0.
        const seq = [3, 4, 1, 2];
        const filled = resetZero ? 0 : seq[(Math.max(1, Number(round) || 1) - 1) % 4];
        supportAngerEls.forEach((seg, idx) => {
            if (seg) ui.show(seg, idx < filled);
        });
    };

    // ---- Tiếp Ứng trong trận chuẩn 100% UIFight.json + UIFight.lua:469-499 (`Image_help_my` tại pos=[57.8,161], sc=0.76)
    const firstSupEv = (report.events || []).find(ev => String(ev.actorUnitId || '').startsWith('SUPPORT:'));
    const activeSupportIcon = deployedSupport?.icon
        || (firstSupEv ? Number(String(firstSupEv.actorUnitId).split(':')[2] || 1) : 0);
    if (ui && activeSupportIcon > 0) {
        const helpMy = ui.el('Image_help_my');
        if (helpMy) {
            supportHelpEl = helpMy;
            ui.show(helpMy);
            helpMy.style.backgroundImage = 'none'; // bỏ vòng tròn mờ nền phía sau khiên ui_fight_5.png
            helpMy.style.overflow = 'visible';
            helpMy.style.zIndex = '25';
            helpMy.style.pointerEvents = 'none';
            const shieldBg = helpMy.querySelector('[data-n="Image_help_my_bg"]');
            const supImg = helpMy.querySelector('[data-n="Image_support"]');
            const gaugeBg = helpMy.querySelector('[data-n="Image_help_bg"]');
            if (shieldBg) { ui.show(shieldBg); shieldBg.style.zIndex = '1'; }
            if (supImg) {
                supImg.style.backgroundImage = `url('/classic-game/res/icon/Support/support_line_${activeSupportIcon}.png')`;
                supImg.style.zIndex = '2';
                ui.show(supImg);
            }
            if (gaugeBg) { ui.show(gaugeBg); gaugeBg.style.zIndex = '3'; }
            supportAngerEls = [];
            for (let j = 1; j <= 4; j++) {
                const seg = helpMy.querySelector(`[data-n="Image_help_anger_${j}"]`);
                if (seg) seg.style.zIndex = '4';
                supportAngerEls.push(seg);
            }
            updateSupportAnger(1);
        }
    }

    // ---- Duel Disk 4 ô kỹ năng trong trận chuẩn 100% UIFight.json + UIFight.lua:249-311 (`Panel_my_support_duel` -> `Panel_my_duel`)
    if (ui && equippedDuelHoles.length > 0) {
        const supWrap = ui.el('Panel_my_support_duel');
        const myDuelPanel = supWrap ? supWrap.querySelector('[data-n="Panel_my_duel"]') : ui.el('Panel_my_duel');
        if (supWrap) {
            ui.show(supWrap);
            supWrap.style.zIndex = '24';
            supWrap.style.pointerEvents = 'none';
            const legacySup = supWrap.querySelector('[data-n="Panel_support"]');
            if (legacySup) ui.hide(legacySup);
        }
        if (myDuelPanel) {
            ui.show(myDuelPanel);
            myDuelPanel.style.pointerEvents = 'none';
            const barBg = myDuelPanel.querySelector(':scope > [data-n="Image_duel_bg"]');
            if (barBg) ui.hide(barBg);
            (duelOverview.holes || []).slice(0, 4).forEach((hole, idx) => {
                const slot = myDuelPanel.querySelector(`[data-n="Panel_duel_${idx + 1}"]`);
                if (!slot) return;
                duelSlotEls[idx] = slot;
                const bg = slot.querySelector(':scope > [data-n="Image_duel_bg"]');
                const ic = slot.querySelector('[data-n="Image_duel_skill"]');
                const lock = slot.querySelector('[data-n="Image_lock"]');
                const blk = slot.querySelector('[data-n="Image_black"]');
                const cls = slot.querySelector('[data-n="Image_class"]');
                const clsNum = slot.querySelector('[data-n="Text_class_num"]');
                const lastNum = slot.querySelector('[data-n="Text_last_num"]');
                const card = hole?.unlocked ? hole.card : null;

                if (lock) ui.hide(lock); // UIFight.json: Image_black chính là ổ khóa common_194.png ở tâm, luôn ẩn Image_lock tránh trùng
                if (cls) { cls.style.zIndex = '5'; ui.hide(cls); }
                if (lastNum) { lastNum.style.zIndex = '6'; lastNum.textContent = ''; }
                if (!hole?.unlocked) {
                    if (bg) {
                        bg.style.backgroundImage = `url('${uiTex('quality_bg_0.png')}')`;
                        [...bg.children].forEach(x => ui.show(x));
                    }
                    if (blk) { blk.style.zIndex = '4'; blk.style.opacity = '1'; ui.show(blk); }
                    if (ic) ui.hide(ic);
                } else if (card) {
                    if (blk) ui.hide(blk);
                    if (bg) {
                        bg.style.zIndex = '1';
                        bg.style.backgroundImage = `url('${uiTex(`quality_bg_${Math.max(1, Math.min(5, Number(card.quality) || 2))}.png`)}')`;
                        [...bg.children].forEach(x => ui.hide(x));
                    }
                    if (ic) {
                        ic.style.zIndex = '2';
                        ui.show(ic);
                        if (card.skillIcon) {
                            ic.style.backgroundImage = `url('/classic-game/res/icon/Skill/skill_${card.skillIcon}.png')`;
                            ic.style.backgroundSize = '100% 100%';
                        } else {
                            ic.style.backgroundImage = `url('/classic-game/res/icon/UIDuelCard/duelcard_role_${card.icon || 1710100}.png')`;
                            ic.style.backgroundSize = 'cover';
                            ic.style.backgroundPosition = 'center';
                        }
                    }
                    if (cls && clsNum) {
                        ui.show(cls);
                        clsNum.textContent = String(card.skillLevel || 1);
                    }
                } else {
                    if (bg) {
                        bg.style.backgroundImage = `url('${uiTex('quality_bg_0.png')}')`;
                        [...bg.children].forEach(x => ui.show(x));
                    }
                    if (blk) ui.hide(blk);
                    if (ic) ui.hide(ic);
                }
            });
        }
    }
    const updateDuelRoundBadges = (round) => {
        if (!duelSlotEls.length || !duelOverview?.holes) return;
        const r = Math.max(1, Number(round) || 1);
        duelOverview.holes.slice(0, 4).forEach((hole, idx) => {
            const slot = duelSlotEls[idx];
            if (!slot) return;
            slot.classList.remove('cb-duel-slot-active');
            const lastNum = slot.querySelector('[data-n="Text_last_num"]');
            const ic = slot.querySelector('[data-n="Image_duel_skill"]');
            if (!lastNum) return;
            if (!hole?.unlocked || !hole.card) {
                lastNum.textContent = '';
                return;
            }
            // Chu kỳ u_SkillRound: ô idx (0..3) kích hoạt tại (round - 1) % 4 === idx; làm tối icon thay vì bật Image_black (ổ khóa)
            const rem = (idx - ((r - 1) % 4) + 4) % 4;
            lastNum.textContent = rem === 0 ? '' : String(rem);
            if (ic) ic.style.filter = rem === 0 ? '' : 'brightness(0.45)';
        });
    };

    /**
     * Giai đoạn 1 chuẩn UIFight.lua:1418–1503 (`deldiskPlayer`):
     * Clone lá bài thật `Panel_duelcard` (khung phẩm chất, tranh quái thú `duelcard_role_<icon>.png`, sao, tên, đặc tính)
     * bay từ thanh 4 ô Duel Disk ở đáy trái (228,170) lên (190,750) phóng to 1.0x → lơ lửng (190,700) → thu gọn rồi kích hoạt `Dueldisk:attack()`.
     */
    async function animateDuelCardLaunch(fxCfg, cardQuality, slotCard) {
        if (!ui || skip || closed) return;
        const duelLayer = ui.el('Panel_dueldisk');
        const myCardAnchor = duelLayer ? duelLayer.querySelector('[data-n="Panel_my_card"]') : null;
        const cardClone = ui.clone('Panel_duelcard');
        if (!duelLayer || !myCardAnchor || !cardClone) return;

        const q = Math.max(1, Math.min(5, Number(cardQuality || fxCfg?.quality || slotCard?.quality || 2)));
        const icon = Number(slotCard?.icon || fxCfg?.icon || 1710100);
        const star = Math.max(1, Math.min(5, Number(slotCard?.star || fxCfg?.star || 1)));
        const cardName = String(slotCard?.name || fxCfg?.name || 'Thẻ Quyết Đấu');
        const features = String(slotCard?.features || fxCfg?.features || '').trim();

        const bgEl = cardClone.el('Image_card_bg');
        if (bgEl) bgEl.style.backgroundImage = `url('/classic-game/res/icon/UIDuelCard/duelcard_${q}.png')`;
        const rateEl = cardClone.el('Image_rate');
        if (rateEl) rateEl.style.backgroundImage = `url('/classic-game/res/icon/UIDuelCard/duelcard_rank_${q}.png')`;
        const roleEl = cardClone.el('Image_card_role');
        if (roleEl) {
            roleEl.style.backgroundImage = `url('/classic-game/res/icon/UIDuelCard/duelcard_role_${icon}.png')`;
            roleEl.style.backgroundSize = 'contain';
            roleEl.style.backgroundPosition = 'center';
        }
        const nameEl = cardClone.el('Text_card_name');
        if (nameEl) {
            cardClone.text(nameEl, cardName);
            nameEl.style.width = '184px';
            nameEl.style.left = '9px';
            nameEl.style.justifyContent = 'center';
            nameEl.style.textAlign = 'center';
            nameEl.style.fontSize = cardName.length > 14 ? '15px' : '18px';
            nameEl.style.whiteSpace = 'nowrap';
        }
        for (let s = 1; s <= 5; s++) {
            const stEl = cardClone.el(`Image_star_${s}`);
            if (stEl) cardClone.show(stEl, s <= star);
        }
        const desEl = cardClone.el('Text_card_des');
        if (desEl) {
            cardClone.text(desEl, features ? `Đặc tính: ${features}` : 'Kỹ năng Quyết Đấu');
            desEl.style.width = '172px';
            desEl.style.left = '2px';
            desEl.style.justifyContent = 'center';
            desEl.style.textAlign = 'center';
            desEl.style.fontSize = '15px';
            desEl.style.whiteSpace = 'nowrap';
        }

        const cardRoot = cardClone.root;
        cardRoot.style.left = '0px';
        cardRoot.style.bottom = '0px';
        cardRoot.style.display = 'block';
        cardRoot.classList.remove('hvu-hide');

        duelLayer.style.zIndex = '28';
        duelLayer.style.pointerEvents = 'none';
        ui.show(duelLayer);
        const enemyCardAnchor = duelLayer.querySelector('[data-n="Panel_enemy_card"]');
        if (enemyCardAnchor) ui.hide(enemyCardAnchor);

        myCardAnchor.innerHTML = '';
        myCardAnchor.style.backgroundColor = 'transparent';
        myCardAnchor.style.background = 'none';
        myCardAnchor.style.opacity = '1';
        myCardAnchor.style.transformOrigin = '50% 50%';
        myCardAnchor.style.left = '127px';
        myCardAnchor.style.bottom = '23px';
        myCardAnchor.style.zIndex = '30';
        ui.show(myCardAnchor);
        myCardAnchor.appendChild(cardRoot);

        // 4 pha chuẩn UIFight.lua:1465–1500 (24fps: 3f + 5f + 9f + 4f = 21f ≈ 875ms chia stage.speed)
        const durMs = Math.max(260, Math.round(875 / Math.max(0.5, stage?.speed || 1)));
        const anim = myCardAnchor.animate([
            { offset: 0.00, transform: 'translate(0px, 0px) scale(0.12)', opacity: 0 },
            { offset: 0.14, transform: 'translate(-13px, -195px) scale(0.42)', opacity: 0.65 },
            { offset: 0.38, transform: 'translate(-38px, -550px) scale(1.0)', opacity: 1 },
            { offset: 0.81, transform: 'translate(-38px, -500px) scale(1.0)', opacity: 1 },
            { offset: 1.00, transform: 'translate(-38px, -500px) scale(0.22)', opacity: 0 },
        ], { duration: durMs, easing: 'linear', fill: 'forwards' });
        try {
            await anim.finished;
        } catch { /* bỏ qua nếu bị hủy */ }
        myCardAnchor.innerHTML = '';
        ui.hide(duelLayer);
    }

    // canvas Spine nằm trên nền bản đồ, dưới các nút — giữ tối thiểu 1.5× (1080×1920) tới 2× (1440×2560) để chiêu thức sắc nét, không bị mờ khi phóng to/zoom
    const canvas = document.createElement('canvas');
    const dpr = Math.min(2, Math.max(1.5, window.devicePixelRatio || 1));
    canvas.width = Math.round(W * dpr);
    canvas.height = Math.round(H * dpr);
    canvas.style.cssText = `position:absolute;left:0;bottom:0;width:${W}px;height:${H}px;pointer-events:none;z-index:2`;
    // chèn ngay sau nhánh chứa nền bản đồ: tướng đứng trên nền, dưới các nút
    // (sau cả Panel_fight_black: màn tối của tuyệt kỹ chỉ phủ nền, tướng vẫn sáng như bản gốc)
    let mapTop = ui && (ui.el('Panel_fight_black') || ui.el('Image_map'));
    while (mapTop && mapTop.parentElement !== field) mapTop = mapTop.parentElement;
    if (field && mapTop) field.insertBefore(canvas, mapTop.nextSibling);
    else if (field) field.insertBefore(canvas, field.firstChild);
    else { canvas.style.cssText = 'position:absolute;inset:0;width:100%;height:100%;pointer-events:none;z-index:2'; layer.appendChild(canvas); }
    const overlay = document.createElement('div');
    overlay.style.cssText = field ? `position:absolute;left:0;bottom:0;width:${W}px;height:${H}px;pointer-events:none;z-index:4`
        : 'position:absolute;inset:0;pointer-events:none;z-index:4';
    layer.appendChild(overlay);
    // toạ độ thiết kế → CSS trong lớp phủ
    const k = field ? 1 : (root.clientHeight / H);
    const place = (el, x, y) => {
        if (field) { el.style.left = `${x}px`; el.style.bottom = `${y}px`; }
        else { el.style.left = `${x * k + (root.clientWidth - W * k) / 2}px`; el.style.bottom = `${y * k}px`; }
    };

    let stage;
    try {
        stage = new SpineStage(canvas);
    } catch (e) {
        root.remove();
        restoreOverlays();
        throw e;
    }

    // Giữ thanh VS trên cùng & các nút điều khiển luôn sáng, bấm được ngay cả khi Tiếp Ứng (supBackdrop z=15, supUpCanvas z=18) đang thi triển
    if (ui) {
        ['Panel_message', 'Image_outpost', 'Image_round', 'Button_buff', 'Button_ff', 'Button_skip', 'Button_fight_close']
            .forEach(n => { const el = ui.el(n); if (el) el.style.zIndex = '22'; });
    }

    // Lớp nền tối (z=15) + sân khấu Spine tiền cảnh (z=18, chuẩn UIFight.lua:41 Panel_up_effect_layer:setZOrder(999))
    // dành riêng cho Tiếp Ứng / Linh Sủng để hình nhân vật toàn màn hình luôn nằm TRÊN toàn bộ thanh HP tướng (z=4) & biểu tượng Thần Khí (z=5)
    const supBackdrop = document.createElement('div');
    supBackdrop.style.cssText = field
        ? `position:absolute;left:-180px;bottom:-320px;width:${W + 360}px;height:${H + 640}px;background:rgba(0,0,0,.64);opacity:0;pointer-events:none;z-index:15;transition:opacity .22s ease;`
        : 'position:absolute;inset:0;background:rgba(0,0,0,.64);opacity:0;pointer-events:none;z-index:15;transition:opacity .22s ease;';
    (field || root).appendChild(supBackdrop);
    function setSupportDark(on) {
        supBackdrop.style.opacity = on ? '1' : '0';
    }
    let supUpCanvas = null;
    let supUpStage = null;
    let supSkillBarFx24P = null;
    let activeSupSkillBarFx = null;
    function ensureSupportUpStage() {
        if (supUpStage) return supUpStage;
        if (closed || typeof spine === 'undefined') return null;
        const c = document.createElement('canvas');
        c.width = Math.round(W * dpr);
        c.height = Math.round(H * dpr);
        c.style.cssText = field
            ? `position:absolute;left:0;bottom:0;width:${W}px;height:${H}px;pointer-events:none;z-index:18`
            : 'position:absolute;inset:0;width:100%;height:100%;pointer-events:none;z-index:18';
        (field || root).appendChild(c);
        try {
            supUpStage = new SpineStage(c, W, H);
            supUpStage.speed = stage.speed;
            supUpCanvas = c;
            supSkillBarFx24P = supUpStage.loadData('uieffect_24', UI_FX_DIR).catch(() => null);
            return supUpStage;
        } catch {
            c.remove();
            supUpStage = null;
            supUpCanvas = null;
            return null;
        }
    }
    function clearSupportUpEffects() {
        if (supUpStage && Array.isArray(supUpStage.actors)) {
            supUpStage.actors.forEach(a => { a.done = true; });
        }
        activeSupSkillBarFx = null;
    }

    let closed = false;
    let skip = false;
    let openBuffUi = null;
    let openBuffDetailUi = null;
    let openRestraintUi = null;
    let openStatsUi = null;
    let resultSpine = null;
    let bigMoveDownOverlay = null;
    let bigMoveUpOverlay = null;
    let activeSkillBarFx = null;
    let refreshBuffInspector = null;
    let onAudioSettingsSync = null;
    if (!opts._replaying) {
        AudioEngine.pushBgm('fight');
        AudioEngine.playUiSfx('ui_invasion', { debounceMs: 300, volumeScale: 0.78 });
        // Nạp trước toàn bộ hiệu ứng Spine của Tiếp Ứng xuất chiến & Linh Sủng (seffect_70001..70010, 70110, 700001..700010, 70000) để hiệp 2 tung chiêu không trễ
        if (stage && activeSupportIcon > 0) {
            const preloadSupFx = SUPPORT_FX_TABLE[activeSupportIcon];
            if (preloadSupFx) {
                const upSt = ensureSupportUpStage();
                preloadSupFx.start.forEach(([sid, ord]) => {
                    const targetSt = (Number(ord) >= 0 && upSt) ? upSt : stage;
                    targetSt.loadData(`seffect_${sid}`, FX_DIR).catch(() => {});
                });
                if (preloadSupFx.hit?.[0]) stage.loadData(`seffect_${preloadSupFx.hit[0]}`, FX_DIR).catch(() => {});
                if (Array.isArray(preloadSupFx.aux)) {
                    preloadSupFx.aux.forEach(([aid]) => stage.loadData(`seffect_${aid}`, FX_DIR).catch(() => {}));
                }
            }
            const hasSpriteEv = (report.events || []).some(e => String(e.actorUnitId || '').startsWith('SUPPORT_SPRITE:'));
            if (hasSpriteEv || Number(deployedSupport?.sprite?.activeStar || 0) > 0) {
                stage.loadData('seffect_70000', FX_DIR).catch(() => {});
            }
        }
    }
    const closeBuffPopups = () => {
        if (openBuffDetailUi) { openBuffDetailUi.close(); openBuffDetailUi = null; }
        if (openBuffUi) { openBuffUi.close(); openBuffUi = null; }
        if (openRestraintUi) { openRestraintUi.close(); openRestraintUi = null; }
        if (openStatsUi) { openStatsUi.close(); openStatsUi = null; }
    };
    const close = () => {
        if (closed) return;
        closed = true;
        if (onAudioSettingsSync) {
            document.removeEventListener('classic:audio-settings', onAudioSettingsSync);
            onAudioSettingsSync = null;
        }
        AudioEngine.stopCombatAudio();
        AudioEngine.popBgm();
        closeBuffPopups();
        if (bigMoveDownOverlay) { bigMoveDownOverlay.dispose(); bigMoveDownOverlay = null; }
        if (bigMoveUpOverlay) { bigMoveUpOverlay.dispose(); bigMoveUpOverlay = null; }
        if (supUpStage) { supUpStage.dispose(); supUpStage = null; }
        if (supUpCanvas) { supUpCanvas.remove(); supUpCanvas = null; }
        if (resultSpine) { resultSpine.dispose(); resultSpine = null; }
        stage.dispose();
        root.remove();
        restoreOverlays();
        if (typeof opts.onClose === 'function') opts.onClose();
    };
    if (ui) {
        ui.click('Button_fight_close', close);
        ui.click('Button_skip', () => {
            skip = true;
            setSupportDark(false);
            clearSupportUpEffects();
            if (supportHelpEl) supportHelpEl.classList.remove('cb-sup-casting');
            AudioEngine.stopCombatAudio();
        });
        const ff = ui.el('Text_ff');
        // Tách speedLevel hiển thị (×1/×2/×3) khỏi hệ số tốc độ thực tế để ×2/×3 mượt và không bị trôi lượt quá nhanh
        const speedScaleOf = (lvl) => (lvl === 3 ? 2.15 : (lvl === 2 ? 1.60 : 1.0));
        const savedSpeed = Number(localStorage.getItem(SPEED_STORAGE_KEY) || '1');
        let speedLevel = savedSpeed === 3 ? 3 : (savedSpeed === 2 ? 2 : 1);
        stage._speedLevel = speedLevel;
        stage.speed = speedScaleOf(speedLevel);
        const paintSpeed = () => { if (ff) ui.text(ff, `×${speedLevel}`); };
        ui.click('Button_ff', () => {
            speedLevel = speedLevel === 1 ? 2 : (speedLevel === 2 ? 3 : 1);
            stage._speedLevel = speedLevel;
            stage.speed = speedScaleOf(speedLevel);
            if (supUpStage) supUpStage.speed = stage.speed;
            if (bigMoveDownOverlay?.stage) bigMoveDownOverlay.stage.speed = stage.speed;
            if (bigMoveUpOverlay?.stage) bigMoveUpOverlay.stage.speed = stage.speed;
            try { localStorage.setItem(SPEED_STORAGE_KEY, String(speedLevel)); } catch { /* bỏ qua */ }
            paintSpeed();
        });
        paintSpeed();
        const muteBtn = document.createElement('button');
        muteBtn.type = 'button';
        muteBtn.className = 'cb-mute';
        const syncMute = () => {
            const muted = AudioEngine.isMutedAll();
            muteBtn.textContent = muted ? '🔇' : '🔊';
            muteBtn.title = muted ? 'Bật âm thanh trận đánh' : 'Tắt âm thanh trận đánh';
        };
        syncMute();
        onAudioSettingsSync = syncMute;
        document.addEventListener('classic:audio-settings', syncMute);
        muteBtn.onclick = (ev) => {
            ev.stopPropagation();
            AudioEngine.toggleMuteAll();
            syncMute();
        };
        (field || root).appendChild(muteBtn);
        ['Text_skip', 'Text_buff'].forEach(n => { const e = ui.el(n); if (e) ui.text(e, n === 'Text_skip' ? 'Bỏ qua' : 'Buff'); });
        ui.click('Button_buff', () => openBattleBuffInspector());
        // APK UIFight.drawMessage cộng warriorinfo.battlepower; backend giữ combatPower từ nguồn TAB_*
        // (đặc biệt TAB_Monster.MonsterFightValue). Chỉ fallback cho report cũ chưa có trường này.
        const power = (side) => report.initialUnits.filter(u => u.playerSide === side)
            .reduce((total, unit) => total + (unit.combatPower != null
                ? Number(unit.combatPower)
                : unit.atk * 5 + unit.def * 3 + Math.round(unit.maxHp / 2)), 0);
        ui.text('Text_myname', opts.playerName || 'Bạn');
        ui.text('Text_foename', opts.enemyName || report.stageTitle || 'Đối thủ');
        const fn = ui.all('Text_fight_num');
        if (fn[0]) { ui.text(fn[0], String(power(true))); fn[0].style.paddingLeft = '22px'; }
        if (fn[1]) { ui.text(fn[1], String(power(false))); fn[1].style.paddingLeft = '22px'; }

        // Biểu tượng Hào Quang Hệ 2 phe chuẩn UIFight.lua:546-613 + bấm mở UIMyHeroRestraint
        const paintSideCamp = (isPlayer) => {
            const sideUnits = (report.initialUnits || []).filter(u => u.playerSide === isPlayer);
            const vis = computeFormationVisual(sideUnits);
            const campImg = ui.el(isPlayer ? 'Image_my_camp' : 'Image_foeline_camp');
            if (campImg) {
                campImg.style.backgroundImage = `url('/classic-game/res/icon/Race/race_${vis.icon}.png')`;
                campImg.style.backgroundSize = 'contain';
                campImg.style.backgroundPosition = 'center';
            }
            const imgPrefix = isPlayer ? 'Image_line_num_' : 'Image_line_other_';
            const txtPrefix = isPlayer ? 'Text_line_title_' : 'Text_line_other_';
            let posSlots = [];
            if (vis.icon < 26 && !vis.hasHarmony) {
                if (vis.matchedRaces.length >= 3) posSlots = [1, 3, 4];
                else if (vis.matchedRaces.length === 2) posSlots = [1, 2];
                else if (vis.matchedRaces.length === 1) posSlots = [1];
            }
            let rIdx = 0;
            for (let k = 1; k <= 4; k++) {
                const badge = ui.el(imgPrefix + k);
                const lbl = ui.el(txtPrefix + k);
                if (posSlots.includes(k) && rIdx < vis.matchedRaces.length) {
                    const cnt = vis.activeRaceNum[vis.matchedRaces[rIdx++]] || 0;
                    if (badge) ui.show(badge);
                    if (lbl) ui.text(lbl, String(cnt));
                } else {
                    if (badge) ui.hide(badge);
                    if (lbl) ui.text(lbl, '');
                }
            }
        };
        paintSideCamp(true);
        paintSideCamp(false);
        ui.click('Image_myline', () => openRestraintPopup(true));
        ui.click('Image_foeline', () => openRestraintPopup(false));
        const tc = ui.el('Text_fight_close');
        if (tc) ui.text(tc, 'Thoát');
        ui.text('Text_round_num', '1/15');
    }

    /** Popup Khắc Chế Hệ & Hào Quang chuẩn UIFight.lua:537 -> UIMyHeroRestraint.csb */
    async function openRestraintPopup(isPlayer) {
        if (openRestraintUi) { openRestraintUi.close(); openRestraintUi = null; }
        const rUi = await openHvbvScreen('UIMyHeroRestraint', {
            zIndex: 1510,
            onClose: () => { if (openRestraintUi === rUi) openRestraintUi = null; },
        });
        openRestraintUi = rUi;
        ['Panel_activate_att', 'Panel_type_att'].forEach(n => rUi.hide(n));
        const t1 = rUi.el('Text_title_1');
        if (t1) { t1.textContent = 'KHẮC CHẾ & HÀO QUANG'; t1.style.width = '560px'; t1.style.left = '80px'; t1.style.justifyContent = 'center'; }
        const t2 = rUi.el('Text_title_2');
        if (t2) rUi.hide(t2);
        const showAtt = rUi.el('Text_show_att');
        if (showAtt) {
            showAtt.textContent = 'Khắc mạnh: +25% ST, +20% CX • Thần/Ma khắc 3 hệ thường: +15% ST, +12% CX • Hỗn Loạn khắc toàn bộ';
            showAtt.style.left = '56px';
            showAtt.style.width = '608px';
            showAtt.style.fontSize = '15px';
            showAtt.style.justifyContent = 'center';
            showAtt.style.whiteSpace = 'normal';
            showAtt.style.textAlign = 'center';
        }
        const aura = isPlayer ? report.playerAura : report.enemyAura;
        const tot = rUi.el('Text_totalbonus');
        if (tot) {
            tot.textContent = aura && aura.name
                ? `${isPlayer ? 'Phe Ta' : 'Phe Địch'}: ${aura.name}`
                : `${isPlayer ? 'Phe Ta' : 'Phe Địch'}: Chưa kích hoạt Hào Quang hệ`;
            tot.style.left = '112px';
            tot.style.width = '496px';
            tot.style.fontSize = '16px';
            tot.style.justifyContent = 'center';
            tot.style.whiteSpace = 'nowrap';
            tot.style.overflow = 'hidden';
            tot.style.textOverflow = 'ellipsis';
        }
        const list = rUi.el('ListView_activate_att');
        if (list) {
            list.innerHTML = '';
            list.style.display = 'flex';
            list.style.flexDirection = 'column';
            list.style.gap = '8px';
            list.style.padding = '8px 6px';
            list.style.overflowY = 'auto';
            const sideUnits = (report.initialUnits || []).filter(u => u.playerSide === isPlayer);
            const vis = computeFormationVisual(sideUnits);
            const RACE_INFO = [
                { id: 1, name: 'Khoa Học', tiers: '2: HP+7% Công+5% · 3: HP+11% Công+8% · 4: HP+16% Công+12% · 5: HP+22% Công+16% Né+3%' },
                { id: 2, name: 'Ma Pháp', tiers: '2: HP+7% Công+5% · 3: HP+11% Công+8% · 4: HP+16% Công+12% · 5: HP+22% Công+16% Khống chế+3%' },
                { id: 3, name: 'Chiến Đấu', tiers: '2: HP+7% Công+5% · 3: HP+11% Công+8% · 4: HP+16% Công+12% · 5: HP+22% Công+16% Bạo+3%' },
                { id: 4, name: 'Thần Minh', tiers: '1: HP+6% Công+4% · 2: HP+10% Công+7% · 3: HP+15% Công+11% · 4: HP+22% Công+15% · 5: HP+30% Công+20% ST+3%' },
                { id: 5, name: 'Ác Ma', tiers: '1: HP+6% Công+4% · 2: HP+10% Công+7% · 3: HP+15% Công+11% · 4: HP+22% Công+15% · 5: HP+30% Công+20% Miễn ST+3%' },
                { id: 7, name: 'Hỗn Loạn', tiers: '1: HP+9% Công+6% · 2: HP+17% Công+11% · 3: HP+23% Công+16% · 4: HP+29% Công+21% · 5: HP+36% Công+26% Kháng KC+5%' },
            ];
            RACE_INFO.forEach(ri => {
                const cnt = vis.counts[ri.id] || 0;
                const active = (ri.id >= 4 ? cnt >= 1 : cnt >= 2);
                const row = document.createElement('div');
                row.style.cssText = `flex:0 0 auto;display:flex;align-items:center;gap:10px;padding:8px 12px;border-radius:10px;border:1.5px solid ${active ? '#d97706' : '#c7b08e'};background:${active ? '#fff8df' : 'rgba(255,250,238,.72)'}`;
                row.innerHTML = `<img src="/classic-game/res/icon/Race/race_${ri.id}.png" alt="" style="width:46px;height:46px;flex:0 0 46px;object-fit:contain">`
                    + `<div style="flex:1;min-width:0"><div style="display:flex;justify-content:space-between;align-items:center"><span style="font:900 17px HVBV-UTM,sans-serif;color:#4a2204">${ri.name} (Hiện có: ${cnt})</span>`
                    + `<span style="padding:1px 8px;border-radius:999px;font:800 12px system-ui;background:${active ? '#15803d' : '#9ca3af'};color:#fff">${active ? 'Đang kích hoạt' : 'Chưa kích hoạt'}</span></div>`
                    + `<div style="font:600 12.5px/1.35 system-ui;color:#5c3a16;margin-top:3px">${ri.tiers}</div></div>`;
                list.appendChild(row);
            });
        }
    }

    // ------------------------------------------------ dựng đội hình
    const units = new Map();
    const fx = await loadEffects();
    if (stage) {
        // Nạp trước hiệu ứng Spine hồi máu chuẩn APK dùng chung cho hồi máu bị động/lai/thiếu HitEffect
        stage.loadData('seffect_24510110111', FX_DIR).catch(() => {});
    }
    AudioEngine.preloadBattleAudio(report.initialUnits || [], fx);
    const anchors = fx.anchors || {};
    await Promise.all(report.initialUnits.map(async (u) => {
        const kSlot = (u.playerSide ? 1 : 10) + Math.max(0, Math.min(8, u.slotIndex));
        const [x, y] = SLOT_FEET[kSlot];
        let data = null;
        const rawModel = typeof u.assetKey === 'string' && u.assetKey.startsWith('sanim_')
            ? u.assetKey : (ROLE_FALLBACK_MODEL[u.role] || ROLE_FALLBACK_MODEL.DPS);
        let model = rawModel;
        try {
            data = await stage.loadData(model);
        } catch {
            model = null;
        }
        const unit = { ...u, hp: u.currentHp, shield: u.shield || 0, max: Math.max(1, u.maxHp), model, x, y, h: 150 };
        const rawModelKey = rawModel ? rawModel.replace('sanim_', '') : '';
        const modelKey = model ? model.replace('sanim_', '') : rawModelKey;
        unit.modelKey = modelKey;
        unit.portraitModelKey = modelKey;
        unit.anchor = (modelKey && (anchors[modelKey] || anchors[modelKey.split('_')[0]])) || null;
        // Giữ nguyên modelKey gốc (vd Gojo 525171) ngay cả khi chưa có PNG Spine để banner, ảnh đại diện & âm thanh kỹ năng luôn chuẩn xác.
        const templateId = String(u.templateCode || '').match(/\d{5,}/)?.[0];
        const heroIdFromTemplate = Number(templateId || 0);
        const heroIdFromModel = modelKey ? Math.floor(Number(modelKey.split('_')[0]) / 10) : 0;
        unit.heroId = (heroIdFromTemplate && fx[heroIdFromTemplate])
            ? heroIdFromTemplate
            : (heroIdFromModel || heroIdFromTemplate);
        // Ưu tiên hiệu ứng riêng theo skin (TAB_Skin.u_EffectPerforID) rồi mới rơi về heroId gốc.
        unit.perf = (modelKey && fx[modelKey]) || fx[unit.heroId] || {};
        if (data) {
            unit.actor = stage.addActor(data, x, y, !u.playerSide);
            const headY = unit.anchor?.head?.[1];
            unit.h = (typeof headY === 'number' && headY > 60)
                ? Math.max(90, Math.min(260, headY * HERO_SCALE))
                : unit.actor.h;
            unit.actor.st.addListener({ event: (_e, ev) => { if (unit.onEvent) unit.onEvent(ev.data.name); } });
        }
        // Nạp sẵn TOÀN BỘ hiệu ứng chiêu của tướng (gồm cả các stage phụ & hình thái Biến Hình TYPE_108 nếu có trong trận)
        const preloadIds = new Set();
        const collectIds = (pfObj) => {
            if (!pfObj) return;
            [...(pfObj.start || []), ...(pfObj.aux || []), ...(pfObj.scene || []), ...(pfObj.hit ? [pfObj.hit] : [])].forEach(e => {
                if (Array.isArray(e) && e[0]) preloadIds.add(e[0]);
            });
            if (pfObj.orbId) preloadIds.add(pfObj.orbId);
            if (Array.isArray(pfObj.stages)) pfObj.stages.forEach(collectIds);
        };
        Object.values(unit.perf).forEach(collectIds);
        // Preload Spine & VFX cho mọi model biến hình (Songoku 5150211, Asta 5151911, Orochi 5251311...)
        const transformModels = new Set();
        for (const ev of (report.events || [])) {
            if (ev.type === 'TRANSFORM' && ev.transformModelKey
                    && (ev.actorUnitId === u.unitId || ev.targetUnitId === u.unitId)) {
                transformModels.add(ev.transformModelKey);
            }
        }
        transformModels.forEach((tm) => {
            if (tm && tm !== model) {
                stage.loadData(tm).catch(() => {});
            }
            const tKey = String(tm || '').replace(/^sanim_/, '');
            if (tKey && fx[tKey]) {
                Object.values(fx[tKey]).forEach(collectIds);
            }
            if (tKey.startsWith('5151911')) {
                // TAB_Buffer[51519211].u_BuffEffect = {{50}} (Hào quang Hình thái Ác Ma của Asta)
                stage.loadData('sbuff_50', BUFF_FX_DIR).catch(() => {});
            }
        });
        preloadIds.forEach(id => { stage.loadData(`seffect_${id}`, FX_DIR).catch(() => {}); });
        // Dựng cụm HUD trên đầu tướng chuẩn 100% Hero.csb Panel_title (huy hiệu hệ 36×36 + pill cấp 50×14 chỉ số cấp + thanh HP 70×8 ruột 66×4 + dải icon buff 19×19 dưới thanh HP)
        const hudEl = document.createElement('div');
        hudEl.className = 'cb-unit-hud';
        hudEl.title = u.name || '';

        const lvPill = document.createElement('div');
        lvPill.className = 'cb-hud-lvpill';
        const lvEl = document.createElement('span');
        lvEl.className = 'cb-hud-lv';
        lvEl.textContent = String(u.level || 1);
        lvPill.appendChild(lvEl);
        hudEl.appendChild(lvPill);

        const hp = document.createElement('div');
        hp.className = 'cb-hud-hp' + (u.playerSide ? '' : ' enemy');
        hp.innerHTML = '<div class="cb-hud-hp-track"><b></b><i></i><u></u></div>';
        hudEl.appendChild(hp);

        const statusEl = document.createElement('div');
        statusEl.className = 'cb-status';
        hudEl.appendChild(statusEl);

        const raceTex = FACTION_RACE_TEX[u.faction];
        if (raceTex) {
            const raceEl = document.createElement('span');
            raceEl.className = 'cb-hud-race';
            raceEl.style.backgroundImage = `url('${uiTex(raceTex)}')`;
            hudEl.appendChild(raceEl);
        }

        // Neo cụm HUD (cao 44px) ngay trên đỉnh đầu tướng: nếu ô ngay phía trên cùng cột trống (hoặc ở hàng 1), cho phép nâng tới y+128 để không đè trán tướng cao; nếu có đồng đội/địch đứng ngay trên thì giữ dưới y+106 để không đè chân hàng trên
        const hasUnitAbove = (u.slotIndex % 3 !== 0)
            && (report.initialUnits || []).some(o => o.playerSide === u.playerSide && o.slotIndex === u.slotIndex - 1);
        const hudX = Math.max(56, Math.min(W - 56, x));
        const maxHudY = hasUnitAbove ? (y + 106) : (y + 128);
        const minHudY = hasUnitAbove ? (y + 90) : (y + 94);
        const hudY = Math.min(maxHudY, Math.max(minHudY, y + Math.round((unit.h || 105) + (hasUnitAbove ? 2 : 4))));
        place(hudEl, hudX, hudY);
        overlay.appendChild(hudEl);
        unit.hudEl = hudEl;
        unit.hpEl = hp;
        unit.nameEl = null;
        unit.statusEl = statusEl;
        unit._floatSeq = 0;
        units.set(u.unitId, unit);
    }));

    // Tải trước hiệu ứng Spine cắt cảnh Tuyệt Kỹ gốc (UIBigMove.lua: uieffect_55/56) & thanh tên chiêu (UIFight.lua:1107 uieffect_24)
    const bigMoveFx55P = stage.loadData('uieffect_55', UI_FX_DIR).catch(() => null);
    const bigMoveFx56P = stage.loadData('uieffect_56', UI_FX_DIR).catch(() => null);
    const skillBarFx24P = stage.loadData('uieffect_24', UI_FX_DIR).catch(() => null);

    // ---- Cụm Chiến Xa & Viện Quân (tướng thứ 6 — chuẩn UIFight.lua:356-465, 920-955, 1526-1616)
    const VEH_FIGHT_X = 73.4;
    const VEH_FIGHT_Y = 918;
    const playerVehicleSpec = report.playerVehicle || null;
    const reliefSnap = report.playerReinforcement || null;
    let vehicleFxActor = null;
    let vehicleHeroStandActor = null;
    let vehicleBuffFx241Data = null;
    let reliefPreloadedData = null;
    let reliefUnitMeta = null;

    if (stage && (playerVehicleSpec || reliefSnap)) {
        const vModelId = Number(playerVehicleSpec?.modelId || 160);
        const needBuff241 = Number(playerVehicleSpec?.reformLevel || 0) >= 1;
        const preloadTasks = [];
        preloadTasks.push(stage.loadData(`uieffect_${vModelId}`, UI_FX_DIR).then((vData) => {
            if (!vData || closed) return;
            const vAnim = vData.findAnimation('holdon')
                ? 'holdon'
                : (vData.findAnimation('light') ? 'light' : vData.animations[0]?.name);
            vehicleFxActor = stage.addEffect(vData, vAnim, VEH_FIGHT_X, VEH_FIGHT_Y, { scale: 0.36, loop: true, hold: true, z: -2 });
        }).catch(() => {}));
        if (needBuff241) {
            preloadTasks.push(stage.loadData('uieffect_241', UI_FX_DIR).then((d) => {
                vehicleBuffFx241Data = d;
            }).catch(() => {}));
        }
        if (reliefSnap) {
            const rRawModel = typeof reliefSnap.assetKey === 'string' && reliefSnap.assetKey.startsWith('sanim_')
                ? reliefSnap.assetKey : (ROLE_FALLBACK_MODEL[reliefSnap.role] || ROLE_FALLBACK_MODEL.DPS);
            preloadTasks.push(stage.loadData(rRawModel).then((rData) => {
                reliefPreloadedData = rData;
                if (!rData || closed) return;
                vehicleHeroStandActor = stage.addActor(rData, VEH_FIGHT_X, VEH_FIGHT_Y + 12, false);
                vehicleHeroStandActor.scale = 0.36;
                vehicleHeroStandActor.z = -1;
                if (rData.findAnimation('holdon')) vehicleHeroStandActor.st.setAnimation(0, 'holdon', true);
            }).catch(() => {}));
            // Preload audio & VFX cho tướng thứ 6
            AudioEngine.preloadBattleAudio([reliefSnap], fx);
            const rModelKey = rRawModel.replace('sanim_', '');
            const rTemplateId = String(reliefSnap.templateCode || '').match(/\d{5,}/)?.[0];
            const rHeroId = (rTemplateId && fx[Number(rTemplateId)]) ? Number(rTemplateId) : Math.floor(Number(rModelKey.split('_')[0]) / 10);
            const rPerf = (rModelKey && fx[rModelKey]) || fx[rHeroId] || {};
            const rIds = new Set();
            const collectR = (pfObj) => {
                if (!pfObj) return;
                [...(pfObj.start || []), ...(pfObj.aux || []), ...(pfObj.scene || []), ...(pfObj.hit ? [pfObj.hit] : [])].forEach(e => {
                    if (Array.isArray(e) && e[0]) rIds.add(e[0]);
                });
                if (pfObj.orbId) rIds.add(pfObj.orbId);
                if (Array.isArray(pfObj.stages)) pfObj.stages.forEach(collectR);
            };
            Object.values(rPerf).forEach(collectR);
            rIds.forEach(id => { stage.loadData(`seffect_${id}`, FX_DIR).catch(() => {}); });
            reliefUnitMeta = { rawModel: rRawModel, modelKey: rModelKey, heroId: rHeroId, perf: rPerf };
        }
        await Promise.all(preloadTasks);
    }

    // Helper dựng HUD chuẩn cho 1 tướng (dùng chung cho cả Viện Quân khi nhảy vào sân)
    function attachUnitHud(unit, x, y, slotIdx) {
        const hudEl = document.createElement('div');
        hudEl.className = 'cb-unit-hud';
        hudEl.title = unit.name || '';
        const lvPill = document.createElement('div');
        lvPill.className = 'cb-hud-lvpill';
        const lvEl = document.createElement('span');
        lvEl.className = 'cb-hud-lv';
        lvEl.textContent = String(unit.level || 1);
        lvPill.appendChild(lvEl);
        hudEl.appendChild(lvPill);
        const hp = document.createElement('div');
        hp.className = 'cb-hud-hp' + (unit.playerSide ? '' : ' enemy');
        hp.innerHTML = '<div class="cb-hud-hp-track"><b></b><i></i><u></u></div>';
        hudEl.appendChild(hp);
        const statusEl = document.createElement('div');
        statusEl.className = 'cb-status';
        hudEl.appendChild(statusEl);
        const raceTex = FACTION_RACE_TEX[unit.faction];
        if (raceTex) {
            const raceEl = document.createElement('span');
            raceEl.className = 'cb-hud-race';
            raceEl.style.backgroundImage = `url('${uiTex(raceTex)}')`;
            hudEl.appendChild(raceEl);
        }
        const hasUnitAbove = (slotIdx % 3 !== 0)
            && [...units.values()].some(o => o.playerSide === unit.playerSide && o.slotIndex === slotIdx - 1 && !o.actor?.dead);
        const hudX = Math.max(56, Math.min(W - 56, x));
        const maxHudY = hasUnitAbove ? (y + 106) : (y + 128);
        const minHudY = hasUnitAbove ? (y + 90) : (y + 94);
        const hudY = Math.min(maxHudY, Math.max(minHudY, y + Math.round((unit.h || 105) + (hasUnitAbove ? 2 : 4))));
        place(hudEl, hudX, hudY);
        overlay.appendChild(hudEl);
        unit.hudEl = hudEl;
        unit.hpEl = hp;
        unit.nameEl = null;
        unit.statusEl = statusEl;
        unit._floatSeq = 0;
        if (typeof setHp === 'function') setHp(unit, unit.hp, { instant: true });
        if (typeof setShieldBar === 'function') setShieldBar(unit, unit.shield, { syncSpine: false, instant: true });
    }

    /** Tìm mốc thời gian (giây) của sự kiện đầu tiên khớp prefix trong EventTimeline của animation Spine. */
    function firstSpineEventTime(data, animName, prefix) {
        const a = data?.findAnimation?.(animName);
        if (!a || !Array.isArray(a.timelines)) return -1;
        for (const tl of a.timelines) {
            if (tl instanceof spine.EventTimeline && Array.isArray(tl.events)) {
                for (let ei = 0; ei < tl.events.length; ei++) {
                    const evObj = tl.events[ei];
                    if (String(evObj?.data?.name || '').includes(prefix)) {
                        return Number(evObj.time ?? tl.frames?.[ei] ?? 0);
                    }
                }
            }
        }
        return -1;
    }

    let skillBannerTimer = null;
    /** Thanh tên Kỹ năng chủ động gốc chuẩn UIFight.lua:1031-1143 (Panel_skill_show + Image_skill_icon 44×44 + Spine uieffect_24 460×55 tại 365.5, 833). */
    function showSkillBanner(skillName, { iconUrl = '', isPlayer = true, durationMs = 820, aboveSupport = false } = {}) {
        if (skip || !skillName) return;
        const panel = ui && ui.el('Panel_skill_show');
        if (!panel) { banner(skillName); return; }
        const ic = panel.querySelector('[data-n="Image_skill_icon"]');
        const nm = panel.querySelector('[data-n="Text_skill_show_name"]');
        // Khớp tuyệt đối dải sáng uieffect_24 (460×55 tâm 365.5, 833 -> y = 805.5..860.5)
        panel.style.left = '160px';
        panel.style.bottom = '805px';
        panel.style.width = '410px';
        panel.style.height = '56px';
        panel.style.zIndex = '26';
        panel.style.opacity = '1';
        panel.style.pointerEvents = 'none';
        if (ic) {
            if (iconUrl) {
                ic.style.backgroundImage = `url('${iconUrl}')`;
                ic.style.backgroundSize = 'cover';
                ic.style.backgroundPosition = 'center';
                ic.style.borderRadius = '7px';
                ic.style.border = `2px solid ${isPlayer ? '#93c5fd' : '#fca5a5'}`;
                ic.style.boxShadow = '0 2px 6px rgba(0,0,0,.65)';
                ic.style.left = '44px';
                ic.style.bottom = '6px';
                ic.style.width = '44px';
                ic.style.height = '44px';
                ic.style.opacity = '1';
                ui.show(ic);
                ic.animate?.([{ transform: 'translateX(28px)', opacity: 0.78 }, { transform: 'translateX(0)', opacity: 1 }], { duration: 130, easing: 'ease-out' });
            } else {
                ui.hide(ic);
            }
        }
        if (nm) {
            nm.textContent = skillName;
            nm.style.left = iconUrl ? '98px' : '24px';
            nm.style.bottom = '8px';
            nm.style.width = iconUrl ? '292px' : '362px';
            nm.style.height = '40px';
            nm.style.fontSize = skillName.length > 18 ? '20px' : '23px';
            nm.style.fontWeight = '900';
            nm.style.color = '#fff4b8';
            nm.style.opacity = '1';
            nm.style.justifyContent = iconUrl ? 'flex-start' : 'center';
            nm.style.whiteSpace = 'nowrap';
            nm.style.overflow = 'hidden';
            nm.style.textOverflow = 'ellipsis';
            nm.style.textShadow = '-2px 0 #260a00,2px 0 #260a00,0 -2px #260a00,0 2px #260a00,0 3px 8px rgba(0,0,0,.95)';
            nm.animate?.([{ transform: 'translateX(28px)', opacity: 0.78 }, { transform: 'translateX(0)', opacity: 1 }], { duration: 130, easing: 'ease-out' });
        }
        ui.show(panel);
        if (aboveSupport) {
            const upSt = ensureSupportUpStage();
            if (upSt && supSkillBarFx24P) {
                supSkillBarFx24P.then(d24 => {
                    if (!d24 || skip || closed || !supUpStage) return;
                    if (activeSupSkillBarFx) { activeSupSkillBarFx.done = true; activeSupSkillBarFx = null; }
                    activeSupSkillBarFx = supUpStage.addEffect(d24, isPlayer ? 'blue' : 'red', 365.5, 833, { scale: 1.0, z: 30 });
                });
            }
        } else {
            skillBarFx24P.then(d24 => {
                if (!d24 || skip || closed) return;
                if (activeSkillBarFx) { activeSkillBarFx.done = true; activeSkillBarFx = null; }
                activeSkillBarFx = stage.addEffect(d24, isPlayer ? 'blue' : 'red', 365.5, 833, { scale: 1.0, z: 24 });
            });
        }
        if (skillBannerTimer) clearTimeout(skillBannerTimer);
        skillBannerTimer = setTimeout(() => {
            if (panel) ui.hide(panel);
            skillBannerTimer = null;
        }, Math.max(420, Math.round((Number(durationMs) || 820) / Math.max(1, stage?.speed || 1))));
    }

    /** Cập nhật đồng bộ thanh HP thực (i), thanh tụt trễ (b) và thanh giáp ảo nối liền full-height (u) để không bao giờ lệch hay bị che. */
    function renderHpAndShield(unit, { instant = false, hpDropped = false } = {}) {
        if (!unit?.hpEl) return;
        const hp = Math.max(0, Number(unit.hp) || 0);
        const max = Math.max(1, Number(unit.max) || 1);
        const shield = Math.max(0, Number(unit.shield) || 0);
        const denom = Math.max(max, hp + shield);
        const hpPct = Math.max(0, Math.min(100, (hp / denom) * 100));
        const rawShieldPct = (shield / denom) * 100;
        const shieldPct = shield > 0 ? Math.max(hp > 0 ? 4.5 : 6, Math.min(100 - hpPct, rawShieldPct)) : 0;

        const fillEl = unit.hpEl.querySelector('i');
        const trailEl = unit.hpEl.querySelector('b');
        const shieldEl = unit.hpEl.querySelector('u');
        if (instant && fillEl) fillEl.style.transition = 'none';
        if ((instant || !hpDropped) && trailEl) trailEl.style.transition = 'none';
        if (fillEl) fillEl.style.width = `${hpPct}%`;
        if (trailEl) trailEl.style.width = `${hpPct}%`;
        if (shieldEl) {
            if (instant) shieldEl.style.transition = 'none';
            shieldEl.style.display = shield > 0 ? 'block' : 'none';
            shieldEl.style.left = `${hpPct}%`;
            shieldEl.style.width = `${shieldPct}%`;
            if (instant) {
                void shieldEl.offsetWidth;
                shieldEl.style.transition = '';
            }
        }
        if (instant && fillEl) {
            void fillEl.offsetWidth;
            fillEl.style.transition = '';
        }
        if ((instant || !hpDropped) && trailEl) {
            void trailEl.offsetWidth;
            trailEl.style.transition = '';
        }
        unit.hpEl.classList.toggle('has-shield', shield > 0);
    }

    function setHp(unit, hp, { instant = false } = {}) {
        const prev = Number(unit.hp) || 0;
        const next = Math.max(0, Number(hp) || 0);
        unit.hp = next;
        renderHpAndShield(unit, { instant, hpDropped: next < prev });
    }

    function setShieldBar(unit, shieldVal, { syncSpine = true, instant = false } = {}) {
        unit.shield = Math.max(0, Number(shieldVal) || 0);
        renderHpAndShield(unit, { instant, hpDropped: false });
        if (!syncSpine) return;
        // Tự đồng bộ hiệu ứng vòng khiên Spine (sbuff_9) khi có giáp ảo và gỡ ngay khi giáp về 0
        const base = (unit.activeStatuses || []).filter(c => unit.shield > 0 || c !== 'SHIELD');
        const codes = unit.shield > 0 ? [...new Set([...base, 'SHIELD'])] : [...new Set(base)];
        syncBuffSpineEffects(unit, codes);
    }

    // Bảng 19 hiệu ứng Buff/Debuff gốc khớp 100% TAB_Buffer_1/2.lua + Hero.lua:2406 (addTo(self.animation.effect) thừa hưởng heroScale = 0.30)
    // Theo bản chính APK: các buff/debuff chỉ số thuần (ATK_UP, DEF_UP, SPD_UP, CRIT_UP, IMMUNITY, DEF_DOWN, ATK_DOWN, SPD_DOWN, HEAL_REDUCE)
    // chỉ hiện icon 20×20 trong ListView_buff + chữ nổi atg_bg.png (KHÔNG gắn cột hào quang Spine khổng lồ che thân tướng).
    // pt (BuffPoint): 1=đầu (head), 2=thân (body), 3=chân (foot). dx/dy hiệu chỉnh lệch tâm bone của từng file sbuff_*.json gốc.
    const BUFF_ICON_DIR = '/assets/hvbv-pack/ui/buff/';
    const STATUS_META = {
        ATK_UP:      { name: 'Tăng Công',       cat: 'Tăng Ích',       icon: 'buff_31.png',   sbuff: null, pt: 3, z: -2, sc: 0.30, dx:   0, dy:   0, buff: true,  desc: 'Tăng lực tấn công cho đơn vị mang trạng thái này.' },
        DEF_UP:      { name: 'Tăng Thủ',        cat: 'Tăng Ích',       icon: 'buff_34.png',   sbuff: null, pt: 3, z: -2, sc: 0.30, dx:   0, dy:   0, buff: true,  desc: 'Tăng phòng thủ, giảm sát thương gánh chịu.' },
        SPD_UP:      { name: 'Tăng Tốc',        cat: 'Tăng Ích',       icon: 'buff_72.png',   sbuff: null, pt: 3, z: -2, sc: 0.30, dx:   0, dy:   0, buff: true,  desc: 'Tăng tốc độ hành động, ưu tiên ra chiêu sớm hơn.' },
        CRIT_UP:     { name: 'Tăng Bạo',        cat: 'Tăng Ích',       icon: 'buff_28.png',   sbuff: null, pt: 3, z: -2, sc: 0.30, dx:   0, dy:   0, buff: true,  desc: 'Tăng tỷ lệ bạo kích khi tấn công đối phương.' },
        // TAB_Buffer_1.lua (61 buff Khiên Type=32): sbuff_9 sc=0.21 + dy=+14 cho vòm lục giác ~92×72px ôm vừa thân tướng, không tràn sang ô kế bên
        SHIELD:      { name: 'Khiên',           cat: 'Tăng Ích',       icon: 'buff_49.png',   sbuff: 9,    pt: 3, z:  5, sc: 0.21, dx:   0, dy:  14, buff: true,  desc: 'Tạo lớp khiên bảo vệ hấp thụ sát thương nhận vào.' },
        TAUNT:       { name: 'Khiêu Khích',     cat: 'Tăng Ích',       icon: 'buff_39.png',   sbuff: 8,    pt: 1, z:  8, sc: 0.18, dx:   4, dy:  -4, buff: true,  desc: 'Thu hút đòn tấn công của kẻ địch nhắm về phía bản thân.' },
        IMMUNITY:    { name: 'Miễn Nhiễm',      cat: 'Tăng Ích',       icon: 'buff_32.png',   sbuff: null, pt: 3, z: -2, sc: 0.30, dx:   0, dy:   0, buff: true,  desc: 'Miễn nhiễm hoàn toàn với hiệu ứng khống chế và bất lợi.' },
        STUN:        { name: 'Choáng',          cat: 'Dạng Khống Chế', icon: 'buff_63.png',   sbuff: 3,    pt: 1, z:  9, sc: 0.26, dx:   0, dy:  -6, buff: false, desc: 'Đơn vị mang trạng thái này không thể hành động trong lượt.' },
        FREEZE:      { name: 'Đóng Băng',       cat: 'Dạng Khống Chế', icon: 'buff_1024.png', sbuff: 1,    pt: 3, z:  7, sc: 0.20, dx:   0, dy:   8, buff: false, desc: 'Đơn vị bị đóng băng, không thể hành động trong thời gian duy trì.' },
        // sbuff_2.json có bone.translate=(115, 96) -> dx=-26, dy=-16 đưa biểu tượng Trầm Mặc về đúng chính giữa đỉnh đầu
        SILENCE:     { name: 'Trầm Mặc',        cat: 'Dạng Khống Chế', icon: 'buff_33.png',   sbuff: 2,    pt: 1, z:  9, sc: 0.24, dx: -26, dy: -16, buff: false, desc: 'Không thể sử dụng kỹ năng chủ động và tuyệt kỹ.' },
        BURN:        { name: 'Thiêu Đốt',       cat: 'Dạng Rơi HP',    icon: 'buff_21.png',   sbuff: 6,    pt: 3, z:  5, sc: 0.22, dx:   0, dy:  14, buff: false, desc: 'Đơn vị chịu sát thương lửa thiêu mất HP mỗi đầu lượt.' },
        BLEED:       { name: 'Mất HP',          cat: 'Dạng Rơi HP',    icon: 'buff_23.png',   sbuff: 4,    pt: 2, z:  6, sc: 0.22, dx:   6, dy:  -6, buff: false, desc: 'Xuất huyết tổn thất HP liên tục mỗi đầu lượt.' },
        POISON:      { name: 'Trúng Độc',       cat: 'Dạng Rơi HP',    icon: 'buff_46.png',   sbuff: 20,   pt: 2, z:  6, sc: 0.18, dx:   0, dy:   0, buff: false, desc: 'Trúng độc tổn thất HP liên tục mỗi đầu lượt.' },
        CURSE:       { name: 'Lời Nguyền',      cat: 'Dạng Rơi HP',    icon: 'buff_48.png',   sbuff: 21,   pt: 2, z:  6, sc: 0.14, dx:   0, dy:   0, buff: false, desc: 'Lời nguyền gây sát thương liên tục mỗi đầu lượt.' },
        DEF_DOWN:    { name: 'Phá Giáp',        cat: 'Dạng Trạng Thái', icon: 'buff_27.png',  sbuff: null, pt: 2, z:  5, sc: 0.30, dx:   0, dy:   0, buff: false, desc: 'Phòng thủ của đơn vị bị suy giảm, chịu thêm sát thương.' },
        ATK_DOWN:    { name: 'Giảm Công',       cat: 'Dạng Trạng Thái', icon: 'buff_30.png',  sbuff: null, pt: 3, z: -1, sc: 0.30, dx:   0, dy:   0, buff: false, desc: 'Lực tấn công của đơn vị bị giảm trong thời gian duy trì.' },
        SPD_DOWN:    { name: 'Giảm Tốc',        cat: 'Dạng Trạng Thái', icon: 'buff_24.png',  sbuff: null, pt: 3, z: -1, sc: 0.30, dx:   0, dy:   0, buff: false, desc: 'Giảm tốc độ hành động của đơn vị mang trạng thái.' },
        HEAL_BLOCK:  { name: 'Cấm Hồi',         cat: 'Dạng Trạng Thái', icon: 'buff_55.png',  sbuff: 26,   pt: 3, z:  4, sc: 0.17, dx:   0, dy:   6, buff: false, desc: 'Không thể nhận hiệu quả trị liệu hồi phục HP.' },
        PROVOKED:    { name: 'Bị Khiêu Khích',  cat: 'Dạng Khống Chế', icon: 'buff_39.png',   sbuff: 8,    pt: 1, z:  8, sc: 0.18, dx:   4, dy:  -4, buff: false, desc: 'Chỉ có thể dùng đánh thường vào mục tiêu khiêu khích.' },
        HEAL_REDUCE: { name: 'Giảm Trị Liệu',   cat: 'Dạng Trạng Thái', icon: 'buff_54.png',  sbuff: null, pt: 3, z:  4, sc: 0.30, dx:   0, dy:   0, buff: false, desc: 'Giảm mạnh lượng HP hồi phục nhận được từ trị liệu.' },
        DAMAGE_SHARE: { name: 'Kết Giới Linh Hồn', cat: 'Tăng Ích',     icon: 'buff_50.png',  sbuff: null, pt: 3, z:  4, sc: 0.30, dx:   0, dy:   0, buff: true,  desc: 'Chia đều sát thương tấn công giữa tất cả đồng đội còn sống.' },
        DAMAGE_GUARD: { name: 'Hiệp Trợ',       cat: 'Tăng Ích',        icon: 'buff_49.png',  sbuff: null, pt: 3, z:  4, sc: 0.30, dx:   0, dy:   0, buff: true,  desc: 'Đồng đội bảo hộ hấp thu 50% sát thương gánh chịu thay cho đơn vị này.' },
        DAMAGE_REDUCTION: { name: 'Miễn Sát Thương', cat: 'Tăng Ích',   icon: 'buff_40.png',  sbuff: null, pt: 3, z:  4, sc: 0.30, dx:   0, dy:   0, buff: true,  desc: 'Giảm phần trăm sát thương phải chịu.' },
    };
    const buffSpineCache = new Map();

    // Tải trước bất đồng bộ các sbuff xuất hiện trong BattleReport (không chặn mở trận)
    (() => {
        const usedCodes = new Set();
        (report.events || []).forEach(ev => {
            if (ev.appliedStatus) usedCodes.add(ev.appliedStatus);
            (ev.targetStatuses || []).forEach(c => usedCodes.add(c));
            (ev.actorStatuses || []).forEach(c => usedCodes.add(c));
        });
        usedCodes.forEach(code => {
            const meta = STATUS_META[code];
            if (meta?.icon) {
                const img = new Image();
                img.src = `${BUFF_ICON_DIR}${meta.icon}`;
            }
            const sid = meta?.sbuff;
            if (sid && !buffSpineCache.has(sid)) {
                const p = stage.loadData(`sbuff_${sid}`, BUFF_FX_DIR).catch(() => null);
                buffSpineCache.set(sid, p);
            }
        });
    })();

    /** Điểm neo sbuff khớp 100% Hero:getBuffEffectPos(BuffPoint) bằng animation_config.lua (1=head, 2=body, 3=foot). */
    function buffAnchorOffset(unit, pt) {
        const anc = unit?.anchor;
        const sc = unit?.actor?.scale || HERO_SCALE;
        const sign = unit?.actor?.flip ? -1 : 1;
        if (pt === 1) {
            if (Array.isArray(anc?.head) && anc.head.length >= 2) {
                return [Math.round(anc.head[0] * sc * sign), Math.round(anc.head[1] * sc)];
            }
            return [0, Math.round((unit?.h || 140) * 0.92)];
        }
        if (pt === 2) {
            if (Array.isArray(anc?.body) && anc.body.length >= 2) {
                return [Math.round(anc.body[0] * sc * sign), Math.round(anc.body[1] * sc)];
            }
            return [0, Math.round((unit?.h || 140) * 0.48)];
        }
        if (Array.isArray(anc?.foot) && anc.foot.length >= 2) {
            return [Math.round(anc.foot[0] * sc * sign), Math.round(anc.foot[1] * sc)];
        }
        return [0, 4];
    }

    function clearBuffEffects(unit) {
        if (!unit?.buffFxMap) return;
        unit.buffFxMap.forEach((entry) => {
            entry.cancelled = true;
            if (Array.isArray(entry.fx)) entry.fx.forEach(fx => { if (fx) fx.done = true; });
            else if (entry.fx) entry.fx.done = true;
        });
        unit.buffFxMap.clear();
    }

    function applyUnitStatusTint(unit) {
        if (!unit?.actor) return;
        if (unit.actor.dead) {
            unit.actor.tint = null;
            return;
        }
        unit.actor.tint = unit._dimmedDark ? [0.38, 0.38, 0.44] : (unit._statusTint || null);
    }

    function syncBuffSpineEffects(unit, activeCodes) {
        if (!unit?.actor || unit.actor.dead) {
            clearBuffEffects(unit);
            if (unit?.actor) { unit.actor.paused = false; unit._statusTint = null; unit.actor.tint = null; }
            return;
        }
        if (!unit.buffFxMap) unit.buffFxMap = new Map();
        const merged = unit.shield > 0 && !activeCodes.includes('SHIELD')
            ? [...activeCodes, 'SHIELD']
            : activeCodes;
        const nextSet = new Set(merged);
        // Áp dụng sắc thái thân tướng chuẩn APK theo trạng thái khống chế / nguyên tố đang mang (không bị ghi đè khi Dark=1)
        unit.actor.paused = nextSet.has('FREEZE');
        if (nextSet.has('FREEZE')) unit._statusTint = [0.62, 0.88, 1.18];
        else if (nextSet.has('IMMUNITY')) unit._statusTint = [1.14, 1.10, 0.86];
        else if (nextSet.has('BURN')) unit._statusTint = [1.15, 0.86, 0.74];
        else if (nextSet.has('POISON')) unit._statusTint = [0.82, 1.08, 0.78];
        else if (nextSet.has('BLEED')) unit._statusTint = [1.12, 0.80, 0.80];
        else if (nextSet.has('STUN') || nextSet.has('SILENCE')) unit._statusTint = [0.84, 0.84, 0.94];
        else unit._statusTint = null;
        applyUnitStatusTint(unit);

        // Gỡ ngay hiệu ứng Spine của các buff/debuff vừa hết hạn hoặc bị thanh tẩy
        for (const [code, entry] of [...unit.buffFxMap.entries()]) {
            if (!nextSet.has(code)) {
                entry.cancelled = true;
                if (Array.isArray(entry.fx)) entry.fx.forEach(fx => { if (fx) fx.done = true; });
                else if (entry.fx) entry.fx.done = true;
                unit.buffFxMap.delete(code);
            }
        }
        // Gắn hiệu ứng Spine sbuff_* vòng lặp theo đúng BuffPoint & tỷ lệ chuẩn cho mỗi trạng thái mới xuất hiện
        merged.forEach((code) => {
            if (unit.buffFxMap.has(code)) return;
            const meta = STATUS_META[code];
            if (!meta?.sbuff) return;
            const sid = meta.sbuff;
            const entry = { sid, fx: null, cancelled: false };
            unit.buffFxMap.set(code, entry);
            let p = buffSpineCache.get(sid);
            if (!p) {
                p = stage.loadData(`sbuff_${sid}`, BUFF_FX_DIR).catch(() => null);
                buffSpineCache.set(sid, p);
            }
            p.then((data) => {
                if (!data || entry.cancelled || closed || !unit.actor || unit.actor.dead) return;
                const anchorPoint = code === 'CURSE' ? 3 : meta.pt;
                const [ax, ay] = buffAnchorOffset(unit, anchorPoint);
                const dir = unit.playerSide ? 1 : -1;
                const ox = ax + (Number(meta.dx) || 0) * dir;
                const oy = ay + (Number(meta.dy) || 0);
                const scale = Number(meta.sc) || HERO_SCALE * 0.88;
                if (code === 'CURSE') {
                    // sbuff_21 là bóng ma dạng khói: phát 3 luồng độc lập, lệch nhịp,
                    // mỗi luồng bắt đầu tại chân và bay xuyên lên vùng đầu.
                    const curseScale = Math.max(scale, 0.24);
                    const riseDistance = Math.max(130, Math.min(220, (unit.h || 160) * 0.9));
                    entry.fx = [-1, 0, 1].map((lane, index) => stage.addEffect(
                        data, 'animation', unit.actor.x + ox, unit.actor.y + oy, {
                            scale: curseScale,
                            flip: !unit.playerSide,
                            z: meta.z,
                            loop: true,
                            follow: unit.actor,
                            ox: ox + lane * 18 * dir,
                            // Bone sbuff_21 đặt ở y=150, scale bone=3; triệt offset bone
                            // để tâm bóng khởi hành đúng tại foot anchor, không phải giữa thân.
                            oy: oy - (450 * curseScale),
                            rise: { duration: 1.05, distance: riseDistance, phase: index / 3 },
                        }),
                    ).filter(Boolean);
                    if (unit._hudHidden) entry.fx.forEach(fx => { fx.hidden = true; });
                } else {
                    entry.fx = stage.addEffect(data, 'animation', unit.actor.x + ox, unit.actor.y + oy, {
                        scale,
                        flip: !unit.playerSide,
                        z: meta.z,
                        loop: true,
                        follow: unit.actor,
                        ox,
                        oy,
                    });
                    if (entry.fx && unit._hudHidden) entry.fx.hidden = true;
                }
            });
        });
    }

    function floatStatus(unit, code) {
        if (!unit || !code || skip) return;
        const meta = STATUS_META[code];
        if (!meta) return;
        floatNum(unit, meta.buff ? `+${meta.name}` : `${meta.name}!`, meta.buff ? 'buff' : 'debuff');
    }

    /** Gom nhóm danh sách trạng thái thành [{ code, count }] như Hero.lua:2218 & UIBuff.lua:226. */
    function groupStatuses(list) {
        const map = new Map();
        (list || []).filter(Boolean).forEach(code => {
            map.set(code, (map.get(code) || 0) + 1);
        });
        return [...map.entries()].map(([code, count]) => ({ code, count }));
    }

    function setStatuses(unit, statuses) {
        if (!unit?.statusEl || !Array.isArray(statuses)) return;
        const rawList = statuses.filter(Boolean);
        const grouped = groupStatuses(rawList);
        const unique = grouped.map(g => g.code);
        unit.activeStatuses = rawList;
        unit.groupedStatuses = grouped;
        // Chuẩn Hero.csb ListView_buff + Hero.lua:2238: hiện tối đa 5 icon buff_*.png sạch + số tầng góc phải dưới
        unit.statusEl.replaceChildren(...grouped.slice(0, 5).map(({ code, count }) => {
            const meta = STATUS_META[code];
            const el = document.createElement('span');
            el.className = 'cb-bf' + (meta ? (meta.buff ? ' is-buff' : ' is-debuff') : '');
            if (meta) {
                el.style.backgroundImage = `url('${BUFF_ICON_DIR}${meta.icon}')`;
                el.title = `${meta.name}${count > 1 ? ` ×${count}` : ''}: ${meta.desc}`;
                el.setAttribute('aria-label', meta.name);
            } else {
                el.textContent = '•';
                el.title = String(code);
            }
            if (count > 1) {
                const lv = document.createElement('em');
                lv.textContent = String(count);
                el.appendChild(lv);
            }
            el.onclick = (ev) => { ev.stopPropagation(); openUnitBuffDetail(unit); };
            return el;
        }));
        unit.statusEl.style.visibility = grouped.length ? 'visible' : 'hidden';
        // Nếu BE đã gỡ SHIELD (hết lượt / bị phá), lập tức đưa giáp ảo về 0 và cập nhật lại thanh HP + giáp ảo đồng bộ
        if ((unit.shield || 0) > 0 && !unique.includes('SHIELD')) {
            unit.shield = 0;
            renderHpAndShield(unit, { hpDropped: false });
        } else {
            if (unit.hpEl) unit.hpEl.classList.toggle('has-shield', (unit.shield || 0) > 0);
        }
        syncBuffSpineEffects(unit, unique);
        if (typeof refreshBuffInspector === 'function') refreshBuffInspector();
    }
    function reviveActor(unit) {
        if (!unit || !unit.actor?.dead) return;
        unit.actor.dead = false;
        unit.actor.alpha = 1;
        if (unit.hudEl) unit.hudEl.style.display = '';
        play(unit, 'holdon', true);
        if (typeof refreshBuffInspector === 'function') refreshBuffInspector();
    }

    // Khởi tạo thanh HP / Khiên / Buff sau khi STATUS_META & buffSpineCache sẵn sàng (tránh TDZ khi có giáp đầu trận)
    units.forEach((unit) => {
        setHp(unit, unit.hp, { instant: true });
        setShieldBar(unit, unit.shield, { syncSpine: false, instant: true });
        const initStatuses = unit.shield > 0
            ? [...new Set([...(unit.initialStatuses || []), 'SHIELD'])]
            : (unit.initialStatuses || []);
        setStatuses(unit, initStatuses);
    });

    // Popup xem toàn bộ Buff/Debuff trong trận chuẩn UIBuff.lua + UIBuffShow.lua (zIndex > .cb-root 1400)
    async function openUnitBuffDetail(unit) {
        if (openBuffDetailUi) { openBuffDetailUi.close(); openBuffDetailUi = null; }
        const detailUi = await openHvbvScreen('UIBuffShow', {
            zIndex: 1520,
            onClose: () => { if (openBuffDetailUi === detailUi) openBuffDetailUi = null; },
        });
        openBuffDetailUi = detailUi;
        const rowTpl = detailUi.el('Panel_item_left');
        if (rowTpl) rowTpl.classList.add('hvu-hide');
        const list = detailUi.el('ListView_atk');
        let filter = 'all';

        const tabs = [
            ['Button_treatment', 'all', 'Tất cả'],
            ['Button_now', 'buff', 'Tăng ích'],
            ['Button_now_0', 'debuff', 'Bất lợi'],
        ];
        const drawList = () => {
            tabs.forEach(([btnName, key, label]) => {
                const b = detailUi.el(btnName);
                if (!b) return;
                const active = filter === key;
                const t = b.querySelector('[data-n^="Text_"]');
                if (t) {
                    t.textContent = label;
                    t.style.left = '6px';
                    t.style.width = '124px';
                    t.style.justifyContent = 'center';
                    t.style.fontSize = '20px';
                    t.style.color = active ? '#ffe873' : '#e2d8c5';
                    t.style.textShadow = '-1.5px 0 #261206,1.5px 0 #261206,0 -1.5px #261206,0 1.5px #261206';
                }
                b.style.filter = active ? 'brightness(1.22) drop-shadow(0 0 6px rgba(255,220,100,.55))' : 'brightness(0.78)';
            });
            if (!list) return;
            list.innerHTML = '';
            list.style.flexDirection = 'column';
            list.style.flexWrap = 'nowrap';
            list.style.gap = '6px';
            const entries = (unit.groupedStatuses || groupStatuses(unit.activeStatuses || [])).filter(({ code }) => {
                const m = STATUS_META[code];
                if (!m) return filter === 'all';
                if (filter === 'buff') return m.buff;
                if (filter === 'debuff') return !m.buff;
                return true;
            });
            if (!entries.length) {
                const empty = document.createElement('div');
                empty.className = 'hvu';
                empty.style.cssText = 'position:relative;width:450px;padding:36px 12px;text-align:center;color:#5e5245;font:700 21px HVBV-UTM,sans-serif;text-shadow:none;';
                empty.textContent = `${unit.name || 'Tướng'} hiện không có hiệu ứng nào.`;
                list.appendChild(empty);
                return;
            }
            entries.forEach(({ code, count }) => {
                const m = STATUS_META[code] || { name: code, cat: 'Trạng thái', icon: 'buff_31.png', buff: true, desc: '' };
                const row = rowTpl ? rowTpl.cloneNode(true) : document.createElement('div');
                row.classList.remove('hvu-hide');
                row.style.position = 'relative';
                row.style.left = '0px';
                row.style.bottom = '0px';
                row.style.width = '454px';
                row.style.height = '94px';
                const ic = row.querySelector('[data-n="Image_buff_icon"]');
                if (ic) {
                    ic.style.backgroundImage = `url('${BUFF_ICON_DIR}${m.icon}')`;
                    ic.style.backgroundSize = 'contain';
                    ic.style.backgroundPosition = 'center';
                    ic.style.width = '34px';
                    ic.style.height = '34px';
                }
                const nm = row.querySelector('[data-n="Text_buff_name"]');
                if (nm) {
                    nm.textContent = `${m.name} ×${count}  [${m.cat || (m.buff ? 'Tăng Ích' : 'Bất Lợi')}]`;
                    nm.style.left = '62px';
                    nm.style.width = '380px';
                    nm.style.fontSize = '19px';
                    nm.style.color = m.buff ? '#166534' : '#b91c1c';
                    nm.style.textShadow = 'none';
                }
                const ds = row.querySelector('[data-n="Text_buff_des"]');
                if (ds) {
                    const shieldSuffix = (code === 'SHIELD' && (unit.shield || 0) > 0)
                        ? ` (Còn ${Math.round(unit.shield).toLocaleString('vi-VN')} giáp ảo)`
                        : '';
                    ds.textContent = `${m.desc}${shieldSuffix}`;
                    ds.style.width = '420px';
                    ds.style.fontSize = '17px';
                    ds.style.lineHeight = '1.3';
                    ds.style.whiteSpace = 'pre-wrap';
                    ds.style.textShadow = 'none';
                }
                const pl = row.querySelector('[data-n="Panel_line"]');
                if (pl) pl.classList.add('hvu-hide');
                list.appendChild(row);
            });
        };
        tabs.forEach(([btnName, key]) => detailUi.click(btnName, () => { filter = key; drawList(); }));
        drawList();
    }

    async function openBattleBuffInspector() {
        if (openBuffUi) { openBuffUi.close(); openBuffUi = null; }
        const [buffUi, itemHeroLayout] = await Promise.all([
            openHvbvScreen('UIBuff', {
                zIndex: 1500,
                onClose: () => {
                    if (openBuffUi === buffUi) {
                        openBuffUi = null;
                        refreshBuffInspector = null;
                    }
                },
            }),
            loadLayout('ItemHero').catch(() => null),
        ]);
        openBuffUi = buffUi;
        ['Panel_item_left', 'Panel_item_right', 'Image_24'].forEach(n => buffUi.hide(n));

        // Chuẩn UIBuff.lua:16-26 — nút Button_lock giữ cố định / tự động cập nhật trạng thái Buff trong trận
        let locked = false;
        const lockBtn = buffUi.el('Button_lock');
        if (lockBtn) {
            buffUi.show(lockBtn, true);
            const syncLock = () => {
                buffUi.img(lockBtn, uiTex(locked ? 'common_187.png' : 'common_260.png'));
                lockBtn.title = locked ? 'Đang khóa cập nhật Buff — bấm để mở khóa' : 'Khóa danh sách Buff hiện tại';
            };
            syncLock();
            buffUi.click(lockBtn, () => {
                locked = !locked;
                syncLock();
                if (!locked) drawAllSides();
            });
        }

        const myCamp = buffUi.el('Text_def_camp');
        if (myCamp) { myCamp.textContent = opts.playerName || 'Phe Ta'; myCamp.style.left = '90px'; myCamp.style.width = '220px'; myCamp.style.justifyContent = 'center'; }
        const foeCamp = buffUi.el('Text_atk_camp');
        if (foeCamp) { foeCamp.textContent = opts.enemyName || 'Phe Địch'; foeCamp.style.left = '410px'; foeCamp.style.width = '220px'; foeCamp.style.justifyContent = 'center'; }
        const title = buffUi.el('Text_title_1');
        if (title) { title.textContent = 'TRẠNG THÁI BUFF / DEBUFF'; title.style.left = '96px'; title.style.width = '528px'; title.style.justifyContent = 'center'; title.style.fontSize = '28px'; }

        const buffIconTpl = buffUi.el('Image_24');
        const fillSide = (listName, tplName, isPlayer) => {
            const list = buffUi.el(listName);
            const tpl = buffUi.el(tplName);
            if (!list || !tpl) return;
            list.innerHTML = '';
            list.style.flexDirection = 'column';
            list.style.flexWrap = 'nowrap';
            list.style.gap = '6px';
            [...units.values()].filter(u => u.playerSide === isPlayer).forEach(u => {
                const row = tpl.cloneNode(true);
                row.classList.remove('hvu-hide');
                row.classList.add('hvu-clickable');
                row.style.position = 'relative';
                row.style.left = '0px';
                row.style.bottom = '0px';
                row.style.width = '276px';
                row.style.height = '116px';
                const dead = Boolean(u.actor?.dead || u.hp <= 0);
                if (dead) row.style.filter = 'grayscale(1) opacity(.68)';
                const modelId = String(u.portraitModelKey || u.model || '').replace(/^sanim_/, '');
                const headHost = row.querySelector('[data-n="Panel_head"]');
                if (headHost) {
                    const cell = itemHeroLayout
                        ? heroItemCell(itemHeroLayout, {
                            icon: modelId ? `/classic-game/res/icon/HeroHead/herohead_${modelId}.png` : '',
                            quality: u.rarity === 'SSR' || u.rarity === 'UR' ? 5 : 4,
                            raceTex: FACTION_RACE_TEX[u.faction],
                            level: u.level || '',
                            stars: u.rarity === 'SSR' || u.rarity === 'UR' ? 5 : 4,
                            size: 92,
                        })
                        : itemCell({
                            icon: modelId ? `/classic-game/res/icon/HeroHead/herohead_${modelId}.png` : '',
                            quality: 4,
                            lv: u.level ? `Lv.${u.level}` : '',
                            size: 92,
                        });
                    mountItem(headHost, cell);
                }
                const grouped = dead ? [] : (u.groupedStatuses || groupStatuses(u.activeStatuses || []));
                const arr = row.querySelector('[data-n="Image_arrow"]');
                if (arr) arr.classList.toggle('hvu-hide', grouped.length <= 4);
                const bList = row.querySelector('[data-n="ListView_buff"]');
                if (bList) {
                    bList.innerHTML = '';
                    bList.style.display = 'flex';
                    bList.style.flexWrap = 'wrap';
                    bList.style.alignItems = 'center';
                    bList.style.gap = '6px';
                    bList.style.height = '76px';
                    bList.style.bottom = '18px';
                    if (!grouped.length) {
                        const none = document.createElement('span');
                        none.style.cssText = 'font:700 15px HVBV-UTM,sans-serif;color:#7a6a58;text-shadow:none;';
                        none.textContent = dead ? 'Đã tử trận' : 'Chưa có buff';
                        bList.appendChild(none);
                    } else {
                        grouped.forEach(({ code, count }) => {
                            const m = STATUS_META[code];
                            if (buffIconTpl) {
                                const ic = buffIconTpl.cloneNode(true);
                                ic.classList.remove('hvu-hide');
                                ic.style.position = 'relative';
                                ic.style.left = '0px';
                                ic.style.bottom = '0px';
                                ic.style.width = '32px';
                                ic.style.height = '32px';
                                ic.style.backgroundImage = `url('${BUFF_ICON_DIR}${m?.icon || 'buff_00.png'}')`;
                                ic.style.backgroundSize = 'contain';
                                ic.style.backgroundPosition = 'center';
                                ic.title = `${m?.name || code} ×${count}`;
                                const numEl = ic.querySelector('[data-n="Text_buff_num"]');
                                if (numEl) numEl.textContent = String(count);
                                bList.appendChild(ic);
                            }
                        });
                    }
                }
                row.onclick = (ev) => { ev.stopPropagation(); openUnitBuffDetail(u); };
                list.appendChild(row);
            });
        };
        const drawAllSides = () => {
            if (locked || !openBuffUi) return;
            fillSide('ListView_my', 'Panel_item_left', true);
            fillSide('ListView_other', 'Panel_item_right', false);
        };
        refreshBuffInspector = drawAllSides;
        drawAllSides();
    }

    function floatNum(unit, text, cls) {
        if (skip || !unit) return;
        const el = document.createElement('div');
        el.className = `cb-num ${cls}`;
        el.textContent = text;
        const a = unit.actor;
        // Giãn tầng rõ rệt để số sát thương và chữ Buff/Debuff không bao giờ chồng lên nhau
        const lane = (unit._floatSeq = ((unit._floatSeq || 0) + 1) % 3);
        let yOff;
        let xOff = (lane - 1) * 18 + (Math.random() * 10 - 5);
        if (cls === 'buff' || cls === 'debuff' || cls === 'shield') {
            yOff = unit.h + 46 + lane * 26;
            xOff = 0;
        } else if (cls === 'counter' || cls === 'dodge' || cls === 'absorb') {
            yOff = unit.h + 18 + (cls === 'absorb' ? lane * 22 : 0);
            xOff = 0;
            el.style.zIndex = '22';
        } else {
            yOff = unit.h * 0.45 + lane * 34;
        }
        place(el, (a ? a.x : unit.x) + xOff, (a ? a.y : unit.y) + yOff);
        overlay.appendChild(el);
        setTimeout(() => el.remove(), 1120);
    }

    function banner(text) {
        if (skip) return;
        const el = document.createElement('div');
        el.className = 'cb-banner';
        el.textContent = text;
        // Đặt phía trên dải UIBigMove (765..915) và Panel_skill_show (805..861) để "Hiệp X" không bao giờ đè tên chiêu
        if (field) { el.style.bottom = '952px'; el.style.width = `${W}px`; } else { el.style.top = '22%'; }
        overlay.appendChild(el);
        setTimeout(() => el.remove(), 1200);
    }

    const wait = (sec) => (skip || closed ? Promise.resolve() : sleep((sec * 1000) / stage.speed));
    // Nhịp nghỉ giữa lượt các tướng (theo thời gian thực, không bị chia nhỏ quá mức khi bật ×2/×3)
    const interTurnPause = () => {
        if (skip || closed) return Promise.resolve();
        const lvl = stage._speedLevel || 1;
        const ms = lvl >= 3 ? 220 : (lvl >= 2 ? 260 : 120);
        return sleep(ms);
    };

    function play(unit, anim, loopAfter = true) {
        const a = unit?.actor;
        if (!a || a.dead || !a.data.findAnimation(anim)) return 0;
        if (anim === 'holdon') { a.st.setAnimation(0, 'holdon', true); return 0; }
        a.st.setAnimation(0, anim, anim === 'move');
        if (loopAfter) a.st.addAnimation(0, 'holdon', true, 0);
        return animDuration(a.data, anim);
    }

    async function moveTo(unit, x, y, sec) {
        const a = unit?.actor;
        if (!a) return;
        const sx = a.x;
        const sy = a.y;
        const steps = Math.max(1, Math.round((sec * 60) / stage.speed));
        for (let i = 1; i <= steps && !skip && !closed; i++) {
            const t = i / steps;
            a.x = sx + (x - sx) * t;
            a.y = sy + (y - sy) * t;
            await sleep(1000 / 60);
        }
        a.x = x;
        a.y = y;
    }

    const dealt = new Map();
    function applyResult(ev, { showHealFx = true } = {}) {
        const t = units.get(ev.targetUnitId);
        if (!t) return;
        const hpBefore = t.hp;
        const shieldBefore = t.shield || 0;
        const hasHpAfter = typeof ev.targetHpAfter === 'number';
        const hasShieldAfter = typeof ev.shieldAfter === 'number';
        const hpAfter = hasHpAfter ? ev.targetHpAfter : hpBefore;
        const shieldAfter = hasShieldAfter ? ev.shieldAfter : shieldBefore;
        const hpDelta = hpAfter - hpBefore;
        const shieldDelta = shieldAfter - shieldBefore;
        const actorUnit = ev.actorUnitId ? units.get(ev.actorUnitId) : null;
        if (ev.type === 'HEAL' && hpAfter > 0 && t.actor?.dead) {
            reviveActor(t);
        }
        // Cập nhật HP & giáp ảo TRƯỚC khi setStatuses để không bao giờ xóa nhầm giáp mới nhận hoặc nháy sbuff_9 hai lần
        if (hasHpAfter) setHp(t, hpAfter);
        if (hasShieldAfter) setShieldBar(t, shieldAfter, { syncSpine: !Array.isArray(ev.targetStatuses) });
        if (Array.isArray(ev.targetStatuses) && !t.actor?.dead) setStatuses(t, ev.targetStatuses);
        if (actorUnit && Array.isArray(ev.actorStatuses) && !actorUnit.actor?.dead) setStatuses(actorUnit, ev.actorStatuses);
        // Chỉ tính sát thương thực hiện lên đối thủ cho MVP; loại DoT tự gây và buff đồng minh.
        if (ev.type !== 'HEAL' && ev.amount > 0 && actorUnit && actorUnit.playerSide !== t.playerSide) {
            dealt.set(ev.actorUnitId, (dealt.get(ev.actorUnitId) || 0) + ev.amount);
        }

        // Combat event amount là lượng tác động; HP/shield delta mới cho biết phần thực tế.
        // Điều này xử lý đúng cả Thần Khí, Duel Disk, passive shield và sát thương bị khiên hấp thụ.
        if (ev.type === 'STUNNED') {
            floatStatus(t, ev.appliedStatus || 'STUN');
        } else if (ev.type === 'DOT_TICK') {
            const dotName = STATUS_META[ev.appliedStatus]?.name || ev.skillName || 'Sát thương duy trì';
            if (hpDelta < 0) {
                floatNum(t, `${dotName} -${Math.abs(hpDelta)}`, 'dot');
                if (shieldDelta < 0) floatNum(t, `Hấp thụ -${Math.abs(shieldDelta)}`, 'absorb');
            } else if (shieldDelta < 0) {
                floatNum(t, `Hấp thụ -${Math.abs(shieldDelta)}`, 'absorb');
            } else if (ev.amount > 0) {
                floatNum(t, `${dotName} -${Math.abs(ev.amount)}`, 'dot');
            }
            playSfx('hit');
            if (t.actor && !t.actor.dead && hpAfter > 0) play(t, 'behit');
        } else if (hpDelta > 0 || ev.type === 'HEAL') {
            const shownHeal = Math.max(0, hpDelta || ev.amount);
            if (shownHeal > 0) {
                floatNum(t, `+${shownHeal}`, 'heal');
                if (showHealFx && !skip && !closed) spawnHealFx(t);
            }
            if (shieldDelta > 0) floatNum(t, `+Khiên ${Math.abs(shieldDelta)}`, 'shield');
            if (ev.appliedStatus && (ev.appliedStatus !== 'SHIELD' || shieldDelta <= 0)) floatStatus(t, ev.appliedStatus);
            playSfx('heal');
        } else if (hpDelta < 0) {
            floatNum(t, ev.crit ? `Bạo -${Math.abs(hpDelta)}` : `-${Math.abs(hpDelta)}`, ev.crit ? 'crit' : 'dmg');
            playSfx(ev.crit ? 'crit' : 'hit');
            if (t.actor && !t.actor.dead && hpAfter > 0) play(t, 'behit');
            if (shieldDelta < 0) {
                floatNum(t, `Hấp thụ -${Math.abs(shieldDelta)}`, 'absorb');
            } else if (shieldDelta > 0) {
                floatNum(t, `+Khiên ${Math.abs(shieldDelta)}`, 'shield');
            }
            if (ev.appliedStatus && (ev.appliedStatus !== 'SHIELD' || shieldDelta <= 0)) floatStatus(t, ev.appliedStatus);
        } else if (shieldDelta > 0) {
            floatNum(t, `+Khiên ${Math.abs(shieldDelta)}`, 'shield');
            if (ev.appliedStatus && ev.appliedStatus !== 'SHIELD') floatStatus(t, ev.appliedStatus);
            playSfx('shield');
        } else if (shieldDelta < 0) {
            floatNum(t, `Hấp thụ -${Math.abs(shieldDelta)}`, 'absorb');
            if (t.actor && !t.actor.dead && hpAfter > 0) play(t, 'behit');
            if (ev.appliedStatus && ev.appliedStatus !== 'SHIELD') floatStatus(t, ev.appliedStatus);
            playSfx('hit');
        } else if (ev.appliedStatus) {
            floatStatus(t, ev.appliedStatus);
            playSfx(STATUS_META[ev.appliedStatus]?.buff ? 'buff' : 'debuff');
        } else if (ev.skillName === 'Né tránh') {
            floatNum(t, 'Né tránh!', 'dodge');
        } else if (ev.skillName && ev.type !== 'BUFF') {
            floatNum(t, ev.skillName, 'info');
        }
    }
    async function die(unit) {
        if (!unit || unit.actor?.dead) return;
        setHp(unit, 0);
        setShieldBar(unit, 0);
        if (unit._transformAuraFx) { unit._transformAuraFx.done = true; unit._transformAuraFx = null; }
        if (!skip) playSfx('death');
        const d = play(unit, 'death', false);
        if (unit.actor) unit.actor.dead = true;
        await wait(Math.min(1.2, d || 0.6));
        if (unit.actor) {
            for (let i = 10; i >= 0; i--) { unit.actor.alpha = i / 10; await sleep(skip ? 0 : 25); }
        }
        if (unit.hudEl) unit.hudEl.style.display = 'none';
        clearBuffEffects(unit);
        unit.activeStatuses = [];
        unit.groupedStatuses = [];
        if (unit.statusEl) {
            unit.statusEl.replaceChildren();
            unit.statusEl.style.visibility = 'hidden';
        }
        if (typeof refreshBuffInspector === 'function') refreshBuffInspector();
    }

    /** Hạ gục đồng loạt toàn bộ đơn vị tử vong cùng 1 lúc sau khi thi triển xong kỹ năng (không chờ chết lần lượt từng người). */
    async function dieAll(deathEvents) {
        if (!Array.isArray(deathEvents) || !deathEvents.length) return;
        const seen = new Set();
        const dying = [];
        for (const d of deathEvents) {
            const uid = d?.targetUnitId;
            if (!uid || seen.has(uid)) continue;
            seen.add(uid);
            const u = units.get(uid);
            if (u && !u.actor?.dead) dying.push(u);
        }
        if (!dying.length) return;
        await Promise.all(dying.map(u => die(u)));
    }


    // ------------------------------------------------ hiệu ứng gốc (TAB_EffectPerfor)
    const sideSign = (u) => (u.playerSide ? 1 : -1);
    const darkEl = ui ? ui.el('Panel_fight_black') : null;
    if (darkEl) { darkEl.style.transition = 'opacity .25s'; darkEl.style.opacity = '0'; }
    function setDark(on) {
        if (!darkEl) return;
        if (on) { ui.show(darkEl); darkEl.style.backgroundColor = 'rgba(0,0,0,.72)'; }
        darkEl.style.opacity = on ? '1' : '0';
    }

    function setCameraZoom(on, actor = null) {
        if (!field) return;
        field.style.transition = 'transform .22s ease-out';
        if (on && !skip && actor) {
            const ox = Math.round(Math.max(20, Math.min(80, ((actor.actor?.x ?? actor.x) / W) * 100)));
            field.style.transformOrigin = `${ox}% 54%`;
            field.style.transform = 'scale(1.06)';
        } else {
            field.style.transform = '';
        }
    }

    function shake(power) {
        if (skip) return;
        const amp = Math.max(3, Math.min(14, power || 6));
        const el = field || root;
        const t0 = performance.now();
        const run = (now) => {
            const k = (now - t0) / 260;
            if (k >= 1 || closed) { el.style.translate = ''; return; }
            const d = amp * (1 - k);
            el.style.translate = `${(Math.random() * 2 - 1) * d}px ${(Math.random() * 2 - 1) * d}px`;
            requestAnimationFrame(run);
        };
        requestAnimationFrame(run);
    }

    /** Cắt cảnh tuyệt kỹ gốc chuẩn UIBigMove.csb + UIBigMove.lua:
     *  1) Panel_effect_down (y=785..935, clip 150px): uieffect_56 ở (340/380, 785) bên DƯỚI tranh tướng
     *  2) Panel_hero_show   (y=765..915, clip 150px): bigmove_<modelId>.png (1080×250 -> 720×167 đúng tỉ lệ 1:1)
     *  3) Panel_effect_up   (y=795..945, clip 150px): uieffect_55 ở (340/380, 795) phủ tia tốc độ TRÊN tranh tướng */
    async function cutIn(unit, skillName) {
        if (skip || closed) return;
        // Ẩn thanh tên chiêu thường nếu đang mở để tránh chồng lên dải cắt cảnh Tuyệt Kỹ
        const skPanel = ui && ui.el('Panel_skill_show');
        if (skPanel) ui.hide(skPanel);
        if (activeSkillBarFx) { activeSkillBarFx.done = true; activeSkillBarFx = null; }
        const mid = unit.portraitModelKey || (unit.model ? unit.model.replace('sanim_', '') : '');
        const isEnemy = !unit.playerSide;
        const fxX = isEnemy ? 380 : 340;
        const hostEl = field || root;
        // Lớp 1 (z=34, trên thanh HP tướng z=4, dưới tranh tướng z=35): uieffect_56 cắt gọn đúng 150px ở độ phân giải sắc nét 1.0×
        if (!bigMoveDownOverlay && !closed) {
            bigMoveDownOverlay = createUiSpineOverlay(hostEl, 34, 1.0);
            if (bigMoveDownOverlay?.stage) bigMoveDownOverlay.stage.speed = stage.speed;
        }
        if (bigMoveDownOverlay && !closed) {
            bigMoveDownOverlay.stage.speed = stage.speed;
            bigMoveDownOverlay.play(56, fxX, 785, {
                anim: 'animation',
                scale: 1.0,
                flip: isEnemy,
                z: 30,
                tag: 'bigmove_down',
                clipRect: [0, 785, W, 150],
            });
        } else {
            const d56 = await bigMoveFx56P;
            if (d56 && !skip && !closed) {
                stage.addEffect(d56, 'animation', fxX, 785, {
                    scale: 1.0,
                    flip: isEnemy,
                    z: 30,
                    clipRect: [0, 785, W, 150],
                });
            }
        }
        if (skip || closed) return;
        const el = document.createElement('div');
        el.className = 'cb-cut' + (isEnemy ? ' enemy' : '');
        if (mid) {
            const img = document.createElement('img');
            img.src = `${BIGMOVE_DIR}bigmove_${mid}.png`;
            img.alt = '';
            img.onerror = () => {
                img.onerror = null;
                img.classList.add('is-mvp');
                img.src = `${MVP_DIR}heromvp_${mid}.png`;
            };
            el.appendChild(img);
        }
        if (skillName) {
            const label = document.createElement('b');
            label.textContent = skillName;
            el.appendChild(label);
        }
        hostEl.appendChild(el);
        if (!bigMoveUpOverlay && !closed) {
            bigMoveUpOverlay = createUiSpineOverlay(hostEl, 37, 1.0);
            if (bigMoveUpOverlay?.stage) bigMoveUpOverlay.stage.speed = stage.speed;
        }
        if (bigMoveUpOverlay && !closed) {
            bigMoveUpOverlay.stage.speed = stage.speed;
            bigMoveUpOverlay.play(55, fxX, 795, {
                anim: 'animation',
                scale: 1.0,
                flip: isEnemy,
                z: 38,
                tag: 'bigmove_up',
                clipRect: [0, 795, W, 150],
            });
        } else {
            const d55 = await bigMoveFx55P;
            if (d55 && !skip && !closed) {
                stage.addEffect(d55, 'animation', fxX, 795, {
                    scale: 1.0,
                    flip: isEnemy,
                    z: 38,
                    clipRect: [0, 795, W, 150],
                });
            }
        }
        await wait(0.82);
        el.remove();
        if (skip) {
            if (bigMoveDownOverlay) bigMoveDownOverlay.clearTag('bigmove_down');
            if (bigMoveUpOverlay) bigMoveUpOverlay.clearTag('bigmove_up');
        }
    }

    function spawnFx(id, idx, x, y, o = {}) {
        const cached = stage.getCachedData ? stage.getCachedData(`seffect_${id}`, FX_DIR) : null;
        if (cached) {
            return Promise.resolve(stage.addEffect(cached, `animation_${idx}`, x, y, o));
        }
        return stage.loadData(`seffect_${id}`, FX_DIR)
            .then(d => stage.addEffect(d, `animation_${idx}`, x, y, o))
            .catch(() => null);
    }

    /** Hiệu ứng Spine hồi máu chuẩn APK (seffect_24510110111 animation_1) cho hồi máu lai/bị động/kỹ năng thiếu HitEffect. */
    function spawnHealFx(unit) {
        if (skip || closed || !stage || !unit?.actor || unit.actor.dead) return Promise.resolve(null);
        const [hx, hy] = hitPoint(unit, 2);
        return spawnFx(24510110111, 1, hx, hy, {
            scale: unit.actor.scale || HERO_SCALE,
            z: 16,
        });
    }

    function collectPerfEffectIds(pfObj, outSet = new Set()) {
        if (!pfObj) return outSet;
        [...(pfObj.start || []), ...(pfObj.aux || []), ...(pfObj.scene || []), ...(pfObj.hit ? [pfObj.hit] : [])].forEach(e => {
            if (Array.isArray(e) && e[0]) outSet.add(e[0]);
        });
        if (pfObj.orbId) outSet.add(pfObj.orbId);
        if (Array.isArray(pfObj.stages)) pfObj.stages.forEach(st => collectPerfEffectIds(st, outSet));
        return outSet;
    }

    async function ensurePerfAssetsLoaded(pfObj) {
        if (skip || closed || !pfObj) return;
        const ids = [...collectPerfEffectIds(pfObj)];
        const tasks = ids.map(id => stage.loadData(`seffect_${id}`, FX_DIR).catch(() => null));
        tasks.push(AudioEngine.ensureSkillAudioLoaded(pfObj).catch(() => null));
        await Promise.race([
            Promise.all(tasks),
            sleep(1200),
        ]);
    }

    /** Ước lượng thời lượng thi triển thực tế ở tốc độ 1× (giây) để đồng bộ nhịp voice hô chiêu với hoạt ảnh tung chiêu. */
    function estimateCastDurationSec(stageList, actor, actionKind, allowBig) {
        const a = actor?.actor;
        let total = 0;
        for (let i = 0; i < stageList.length; i++) {
            const spf = stageList[i];
            let sDur = 0.75;
            if (a?.data) {
                const wantAnim = PERF_ACTION_TYPE[Number(spf.act)] || (i === 0 ? ACTION_ANIM[actionKind] : null) || 'att';
                const animName = a.data.findAnimation(wantAnim)
                    ? wantAnim
                    : (a.data.findAnimation(ACTION_ANIM[actionKind]) ? ACTION_ANIM[actionKind] : 'att');
                sDur = animDuration(a.data, animName) || 0.75;
            }
            // Cộng nhẹ thời gian VFX start/hit nếu chiêu có hiệu ứng lớn
            const hasHeavyFx = Boolean((spf.start && spf.start.length) || (spf.scene && spf.scene.length));
            total += Math.max(sDur, hasHeavyFx ? 1.15 : 0.75);
        }
        if (allowBig) total = Math.max(total, 1.35);
        return Math.max(0.7, Math.min(4.2, total));
    }

    /** Khôi phục u_SceneEffectId theo Hero.lua:startEffect (điểm giữa, tâm đội, tâm sân hoặc trước cột mục tiêu). */
    function spawnSceneEffects(pf, actor, target, onSpawn = null) {
        if (!Array.isArray(pf?.scene) || !pf.scene.length) return;
        const sign = sideSign(actor);
        const offset = (Number(pf.sof) || 0) * sign;
        let x = W / 2;
        let y = H / 2;
        switch (Number(pf.sm) || 0) {
            case 3: { const foe = actor.playerSide ? CENTER_R : CENTER_L; x = foe[0]; y = foe[1]; break; }
            case 4: x = CENTER_MID[0]; y = CENTER_MID[1]; break;
            case 5: x = actor.playerSide ? CENTER_L[0] : CENTER_R[0]; y = CENTER_L[1]; break;
            case 6:
                if (target) {
                    x = (target.actor?.x ?? target.x) - 100 * sign;
                    y = target.actor?.y ?? target.y;
                }
                break;
            default: break;
        }
        // SceneEffectIdOffset luôn dịch ngược theo hướng nhìn của người thi triển.
        if ([3, 4, 5, 6].includes(Number(pf.sm))) x -= offset;
        for (const entry of pf.scene) {
            if (!Array.isArray(entry) || entry.length < 3) continue;
            const [id, z, idx] = entry.map(Number);
            if (!Number.isFinite(id) || !Number.isFinite(idx)) continue;
            const p = spawnFx(id, idx, x, y, {
                scale: HERO_SCALE,
                flip: Number(pf.srev) === 1 && !actor.playerSide,
                z: z < 0 ? (z - 2) : 5,
            });
            if (onSpawn) onSpawn(p);
        }
    }

    /** Chuyển tọa độ Spine cục bộ (animation_config.lua) sang tọa độ sân khấu theo Hero:getToFightUIPos. */
    function localToStage(unit, pt) {
        const a = unit?.actor || unit;
        if (!a) return [0, 0];
        if (!Array.isArray(pt) || pt.length < 2) return [a.x, a.y];
        const sc = a.scale || HERO_SCALE;
        const sign = a.flip ? -1 : 1;
        return [a.x + pt[0] * sc * sign, a.y + pt[1] * sc];
    }

    function hitPoint(unit, hitType) {
        const a = unit?.actor || unit;
        if (!a) return [0, 0];
        const anc = unit.anchor;
        const ht = Number(hitType) || 1;
        if (ht === 2) return anc?.foot ? localToStage(unit, anc.foot) : [a.x, a.y]; // HitEffectType 2: chân
        if (ht === 3) return anc?.head ? localToStage(unit, anc.head) : [a.x, a.y + unit.h * 0.85]; // HitEffectType 3: đầu
        return anc?.body ? localToStage(unit, anc.body) : [a.x, a.y + unit.h * 0.5]; // HitEffectType 1: thân
    }

    /** Điểm khởi phát đạn/chiêu (faqi trong animation_config.lua, giống Hero:getEffectPos). */
    function castPoint(unit, animName, fallbackOffset = false) {
        const a = unit?.actor || unit;
        if (!a) return [0, 0];
        const faqi = unit.anchor?.faqi;
        // Ưu tiên đúng mốc của animName (kể cả [0, 0]) để không bao giờ mượn nhầm faqi của động tác khác (vd: Yhwach 61503 skill vs att)
        if (faqi && Object.prototype.hasOwnProperty.call(faqi, animName)) {
            return localToStage(unit, faqi[animName]);
        }
        if (fallbackOffset) {
            const pt = faqi && (faqi.att || Object.values(faqi)[0]);
            if (pt) return localToStage(unit, pt);
            return [a.x + sideSign(unit) * 36, a.y + unit.h * 0.58];
        }
        return [a.x, a.y];
    }

    function flashScreen(color = 'rgba(255,220,120,.55)') {
        if (skip) return;
        const f = document.createElement('div');
        f.className = 'cb-flash';
        f.style.background = `radial-gradient(circle,${color},transparent 75%)`;
        (field || root).appendChild(f);
        setTimeout(() => f.remove(), 520);
    }

    /** Ẩn/hiện thanh HP, icon trạng thái & hiệu ứng Spine buff của tướng khi di chuyển/tung chiêu (chuẩn 100% Hero.lua:807-826 elementShowOrHide). */
    function setActorHudVisible(unit, visible) {
        if (!unit || unit.actor?.dead) return;
        unit._hudHidden = !visible;
        if (unit.hudEl) unit.hudEl.style.display = visible ? '' : 'none';
        if (unit.buffFxMap) {
            unit.buffFxMap.forEach((entry) => {
                if (entry?.fx) entry.fx.hidden = !visible;
            });
        }
        if (unit._transformAuraFx) unit._transformAuraFx.hidden = !visible;
    }

    /** Làm tối & ẩn HUD/buff các tướng không tham gia đòn đánh khi Dark=1 (chuẩn UIFight.lua:1933-1949 outFightlistBlack). */
    const dimmedOutUnits = new Set();
    function setOutFightBlack(on, activeUnitIds = null) {
        if (on) {
            const keep = activeUnitIds instanceof Set ? activeUnitIds : new Set();
            units.forEach((u) => {
                if (!u?.actor || u.actor.dead || keep.has(u.unitId)) return;
                u._dimmedDark = true;
                dimmedOutUnits.add(u);
                applyUnitStatusTint(u);
                setActorHudVisible(u, false);
            });
        } else {
            dimmedOutUnits.forEach((u) => {
                u._dimmedDark = false;
                if (u?.actor && !u.actor.dead) {
                    applyUnitStatusTint(u);
                    setActorHudVisible(u, true);
                }
            });
            dimmedOutUnits.clear();
        }
    }

    /** Kiểm tra một animation Spine có sự kiện qishou (hoặc faqi/chufa) trong EventTimeline hay không. */
    function animHasEventPrefix(data, animName, prefixRe) {
        const a = data?.findAnimation(animName);
        if (!a || !Array.isArray(a.timelines)) return false;
        for (const tl of a.timelines) {
            if (tl instanceof spine.EventTimeline && Array.isArray(tl.events)) {
                if (tl.events.some(e => prefixRe.test(e?.data?.name || ''))) return true;
            }
        }
        return false;
    }

    /** Đạn gốc OrbType 1 (parabol) / 2 (đường thẳng) / 3 (liên hoàn 3 phát) / 4 (nảy chuỗi giữa mục tiêu). */
    async function flyProjectiles(pf, actor, hits, animName = 'att') {
        const orbType = Number(pf?.orb) || 0;
        const orbId = Number(pf?.orbId) || 0;
        if (!orbId || ![1, 2, 3, 4].includes(orbType) || skip || closed) return;
        const source = actor?.actor;
        if (!source) return;
        let data;
        try { data = await stage.loadData(`seffect_${orbId}`, FX_DIR); } catch { return; }

        const aliveTargets = [...new Set(hits.map(h => h.targetUnitId))]
            .map(id => units.get(id))
            .filter(t => t?.actor && !t.actor.dead);
        if (!aliveTargets.length) return;

        const shootSegment = async (sx, sy, ex, ey, curved = false, frameCount = 12) => {
            const dx = ex - sx;
            const dy = ey - sy;
            const angleDeg = Math.atan2(dy, dx) * (180 / Math.PI);
            // Khi lật ngang (scaleX < 0), hướng mũi tên gốc (-1, 0) xoay góc (angleDeg - 180) sẽ hướng đúng (dx, dy)
            const rot = actor.playerSide ? angleDeg : (angleDeg - 180);
            const projectile = stage.addEffect(data, 'animation', sx, sy, {
                scale: source.scale || HERO_SCALE, flip: !actor.playerSide, z: 12, loop: true, rotation: curved ? 0 : rot,
            });
            if (!projectile) return;
            const frames = Math.max(1, Math.ceil(frameCount / stage.speed));
            const sign = sideSign(actor);
            const cx = (sx + ex) / 2 + sign * Math.abs(dx) * 0.375;
            const cy = (sy + ey) / 2 + Math.abs(dy) * 0.375;
            for (let i = 1; i <= frames && !skip && !closed; i++) {
                const t = i / frames;
                if (curved) {
                    const q = 1 - t;
                    projectile.x = q * q * sx + 2 * q * t * cx + t * t * ex;
                    projectile.y = q * q * sy + 2 * q * t * cy + t * t * ey;
                } else {
                    projectile.x = sx + dx * t;
                    projectile.y = sy + dy * t;
                }
                await sleep(1000 / 60);
            }
            projectile.done = true;
        };

        const [startX, startY] = castPoint(actor, animName, true);
        if (orbType === 4) {
            // Đạn nảy chuỗi (Hero.lua drawTanshe): bay lần lượt qua từng mục tiêu
            let px = startX;
            let py = startY;
            for (const target of aliveTargets) {
                const [ex, ey] = hitPoint(target, pf.ht);
                await shootSegment(px, py, ex, ey, false, 9);
                px = ex;
                py = ey;
            }
            return;
        }
        if (orbType === 3) {
            // Liên hoàn 3 viên tốc độ cao
            for (let b = 0; b < 3 && !skip && !closed; b++) {
                await Promise.all(aliveTargets.map(t => {
                    const [ex, ey] = hitPoint(t, pf.ht);
                    return shootSegment(startX, startY + (b - 1) * 14, ex, ey, false, 8);
                }));
            }
            return;
        }
        await Promise.all(aliveTargets.map(t => {
            const [ex, ey] = hitPoint(t, pf.ht);
            return shootSegment(startX, startY, ex, ey, orbType === 1, 12);
        }));
    }

    /** Vị trí hiệu ứng khởi phát (StartEffectType 1/2/3/8/9/10 như Hero:startEffect). */
    function startPos(pf, unit, target, animName = 'att') {
        const a = unit.actor || unit;
        const sg = sideSign(unit);
        const off = (pf.so || 0) * sg;
        const own = unit.playerSide ? CENTER_L : CENTER_R;
        const foe = unit.playerSide ? CENTER_R : CENTER_L;
        switch (pf.st) {
            case 1: return pf.so ? [own[0] - off, own[1]] : castPoint(unit, animName, false);
            case 2: return [own[0] - off, own[1]];
            case 3: return [foe[0] - off, foe[1]];
            case 8: return [CENTER_MID[0] - off, CENTER_MID[1]];
            case 9: return target ? [target.x - off, target.y] : [a.x, a.y];
            case 10: return [a.x, a.y];
            default: return [a.x, a.y];
        }
    }

    /** Điểm đứng khi ra chiêu (WhetherMove 1..8 theo đúng Hero.lua L879–1017). null = đứng yên. */
    function moveDest(pf, unit, target, hits = []) {
        const sg = sideSign(unit);
        const off = (pf.off || 0) * sg;
        const foe = unit.playerSide ? CENTER_R : CENTER_L;
        const own = unit.playerSide ? CENTER_L : CENTER_R;
        const slotPos = (k) => SLOT_FEET[k];
        switch (pf.move) {
            case 1: return target ? [target.x - 100 * sg - off, target.y] : null;
            case 2: return [CENTER_MID[0] - off, CENTER_MID[1]]; // Panel_enemy_front_1/2 trong UIFight.csb = (355, 583)
            case 3: return [foe[0] - off, foe[1]]; // Panel_enemy_center_1/2
            case 4: return [CENTER_MID[0] - off, CENTER_MID[1]]; // Panel_center
            case 5: return [own[0] - off, own[1]];
            case 6: { // trước cột (cùng hàng ngang) của mục tiêu
                if (!target) return null;
                const lane = target.slotIndex % 3;
                const [cx, cy] = slotPos((target.playerSide ? 1 : 10) + lane);
                return [cx - 100 * sg - off, cy];
            }
            case 7: case 8: { // trước 1 / 2 hàng dọc — lấy vị trí lớn nhất trong toàn bộ mục tiêu (Hero.lua L971)
                const allTargets = hits.map(h => units.get(h.targetUnitId)).filter(Boolean);
                const maxUnit = allTargets.length
                    ? allTargets.reduce((best, u) => (((u.playerSide ? 1 : 10) + u.slotIndex) > ((best.playerSide ? 1 : 10) + best.slotIndex) ? u : best), allTargets[0])
                    : target;
                if (!maxUnit) return null;
                const col = Math.floor(maxUnit.slotIndex / 3);
                const useCol = pf.move === 8 ? Math.max(0, col - 1) : col;
                const [cx, cy] = slotPos((maxUnit.playerSide ? 1 : 10) + useCol * 3 + 1);
                return [cx - 100 * sg - off, cy];
            }
            default: return null;
        }
    }

    /** Một nhịp trúng đòn k/n: chia sát thương theo nhịp chính + nhịp phụ (hit_* của u_HitEffect theo Hero.lua L1999), hỗ trợ chiêu đa giai đoạn & hấp thụ giáp ảo. */
    function makeHitter(pf, actor, hits, onBackCue = null, onFxSpawn = null) {
        const runningHp = new Map();
        const runningShield = new Map();
        const prog = new Map(hits.map(h => {
            const u = units.get(h.targetUnitId);
            const hp0 = runningHp.has(h.targetUnitId) ? runningHp.get(h.targetUnitId) : (u?.hp ?? 0);
            const shield0 = runningShield.has(h.targetUnitId) ? runningShield.get(h.targetUnitId) : (u?.shield ?? 0);
            if (typeof h.targetHpAfter === 'number') runningHp.set(h.targetUnitId, h.targetHpAfter);
            if (typeof h.shieldAfter === 'number') runningShield.set(h.targetUnitId, h.shieldAfter);
            return [h, { frac: 0, shown: 0, hp0, shield0, absorbShown: 0 }];
        }));
        const targets = [...new Set(hits.map(h => h.targetUnitId))].map(id => units.get(id)).filter(Boolean);
        let finished = false;
        const fxScale = actor?.actor?.scale || HERO_SCALE;

        const applyDamageFrac = (targetFrac, isFinal) => {
            if (finished) return;
            const frac = isFinal ? 1 : Math.max(0, Math.min(1, targetFrac));
            hits.forEach(h => {
                const p = prog.get(h);
                if (!isFinal && frac <= p.frac + 1e-6) return;
                p.frac = Math.max(p.frac, frac);
                const t = units.get(h.targetUnitId);
                if (!t) return;
                const source = h.actorUnitId ? units.get(h.actorUnitId) : null;
                if (h.type === 'HEAL') {
                    if (isFinal) {
                        const shieldBefore = t.shield || 0;
                        const sDelta = typeof h.shieldAfter === 'number' ? (h.shieldAfter - shieldBefore) : 0;
                        if (typeof h.targetHpAfter === 'number' && h.targetHpAfter > 0 && t.actor?.dead) {
                            reviveActor(t);
                        }
                        if (typeof h.targetHpAfter === 'number') setHp(t, h.targetHpAfter);
                        if (typeof h.shieldAfter === 'number') setShieldBar(t, h.shieldAfter, { syncSpine: !Array.isArray(h.targetStatuses) });
                        if (Array.isArray(h.targetStatuses) && !t.actor?.dead) setStatuses(t, h.targetStatuses);
                        if (source && Array.isArray(h.actorStatuses) && !source.actor?.dead) setStatuses(source, h.actorStatuses);
                        if (h.amount > 0) {
                            floatNum(t, `+${h.amount}`, 'heal');
                            playSfx('heal');
                        } else if (!h.appliedStatus && sDelta <= 0 && !String(h.message || '').includes('Cấm Hồi')) {
                            floatNum(t, 'HP Đầy', 'heal');
                            playSfx('heal');
                        }
                        if (sDelta > 0) floatNum(t, `+Khiên ${sDelta}`, 'shield');
                        if (h.appliedStatus && (h.appliedStatus !== 'SHIELD' || sDelta <= 0)) floatStatus(t, h.appliedStatus);
                    }
                    return;
                }
                if (h.type === 'BUFF') {
                    if (isFinal) {
                        const shieldBefore = t.shield || 0;
                        if (typeof h.targetHpAfter === 'number') setHp(t, h.targetHpAfter);
                        const sDelta = typeof h.shieldAfter === 'number' ? (h.shieldAfter - shieldBefore) : 0;
                        if (typeof h.shieldAfter === 'number') {
                            setShieldBar(t, h.shieldAfter, { syncSpine: !Array.isArray(h.targetStatuses) });
                        }
                        if (Array.isArray(h.targetStatuses) && !t.actor?.dead) setStatuses(t, h.targetStatuses);
                        if (source && Array.isArray(h.actorStatuses) && !source.actor?.dead) setStatuses(source, h.actorStatuses);
                        if (sDelta > 0) floatNum(t, `+Khiên ${sDelta}`, 'shield');
                        if (h.appliedStatus && (h.appliedStatus !== 'SHIELD' || sDelta <= 0)) {
                            floatStatus(t, h.appliedStatus);
                        } else if (!h.appliedStatus && String(h.skillName || '').includes('Khoảng Trống Vô Tận')) {
                            floatNum(t, `Lĩnh Vực +${h.amount || 15}% ST`, 'buff');
                            playSfx('ult');
                            return;
                        }
                        playSfx('heal');
                    }
                    return;
                }
                if (h.amount > 0) {
                    let share;
                    if (isFinal) {
                        share = h.amount;
                    } else if (Array.isArray(h.hitDamages) && h.hitDamages.length > 1) {
                        const hitIdx = Math.max(1, Math.min(h.hitDamages.length, Math.round(p.frac * h.hitDamages.length)));
                        share = h.hitDamages.slice(0, hitIdx).reduce((s, v) => s + (Number(v) || 0), 0);
                    } else {
                        share = Math.round(h.amount * p.frac);
                    }
                    const delta = Math.max(0, share - p.shown);
                    const isFirstHit = p.shown === 0;
                    p.shown = Math.max(p.shown, share);

                    // Tính phần sát thương bị giáp ảo hấp thụ trước, phần dư mới trừ HP (khớp CombatUnit.applyDamage)
                    const hasHpAfter = typeof h.targetHpAfter === 'number';
                    const hasShieldAfter = typeof h.shieldAfter === 'number';
                    const totalHpLoss = hasHpAfter ? Math.max(0, p.hp0 - h.targetHpAfter) : h.amount;
                    const totalShieldLoss = hasShieldAfter ? Math.max(0, p.shield0 - h.shieldAfter) : 0;
                    const pureAbsorb = totalHpLoss === 0 && totalShieldLoss > 0;

                    if (delta > 0) {
                        if (pureAbsorb) {
                            floatNum(t, `Hấp thụ -${delta}`, 'absorb');
                        } else {
                            floatNum(t, h.crit ? `Bạo -${delta}` : `-${delta}`, h.crit ? 'crit' : 'dmg');
                        }
                        playSfx(h.crit ? 'crit' : 'hit');
                    }
                    if (!pureAbsorb && isFinal && totalShieldLoss > 0 && p.absorbShown === 0) {
                        p.absorbShown = totalShieldLoss;
                        floatNum(t, `Hấp thụ -${totalShieldLoss}`, 'absorb');
                    }
                    if (isFinal && h.appliedStatus) {
                        floatStatus(t, h.appliedStatus);
                    }
                    if (t.actor && !t.actor.dead && (h.targetHpAfter > 0 || !isFinal)) play(t, 'behit');
                    if (hasHpAfter) {
                        const nextHp = isFinal
                            ? h.targetHpAfter
                            : Math.max(h.targetHpAfter, Math.round(p.hp0 - Math.max(0, share - totalShieldLoss)));
                        setHp(t, nextHp);
                    }
                    if (hasShieldAfter) {
                        const nextShield = isFinal
                            ? h.shieldAfter
                            : Math.max(h.shieldAfter, Math.round(p.shield0 - Math.min(totalShieldLoss, share)));
                        // Trong lúc đa hit chưa kết thúc, giữ vòng khiên & cập nhật thanh giáp ảo mượt theo từng nhịp
                        setShieldBar(t, nextShield, { syncSpine: isFinal && !Array.isArray(h.targetStatuses) });
                    }
                    if (isFinal) {
                        if (Array.isArray(h.targetStatuses) && !t.actor?.dead) setStatuses(t, h.targetStatuses);
                        if (source && Array.isArray(h.actorStatuses) && !source.actor?.dead) setStatuses(source, h.actorStatuses);
                        if (h.actorUnitId && source && source.playerSide !== t.playerSide) {
                            dealt.set(h.actorUnitId, (dealt.get(h.actorUnitId) || 0) + h.amount);
                        }
                    }
                } else if (isFinal) {
                    if (typeof h.targetHpAfter === 'number') setHp(t, h.targetHpAfter);
                    if (typeof h.shieldAfter === 'number') setShieldBar(t, h.shieldAfter, { syncSpine: !Array.isArray(h.targetStatuses) });
                    if (Array.isArray(h.targetStatuses) && !t.actor?.dead) setStatuses(t, h.targetStatuses);
                    if (source && Array.isArray(h.actorStatuses) && !source.actor?.dead) setStatuses(source, h.actorStatuses);
                    if (h.appliedStatus) floatStatus(t, h.appliedStatus);
                    else if (h.skillName && h.type !== 'BUFF') floatNum(t, h.skillName, 'info');
                }
            });
            if (isFinal) finished = true;
        };

        const hit = (k, n, forceImmediate = false, stagePf = pf, rangeStart = 0, rangeEnd = 1, allowFinal = true) => {
            if (finished) return;
            const spf = stagePf || pf || {};
            const hitFlip = Number(spf?.sxa) === 1 ? !actor.playerSide : false;
            const auxFlip = Number(spf?.sxa) === 1 ? false : !actor.playerSide;
            k = Math.min(k, n);
            const stageSpan = Math.max(0.01, rangeEnd - rangeStart);
            const waveStart = rangeStart + (stageSpan * (k - 1)) / n;
            const waveSpan = stageSpan / n;
            const waveEnd = rangeStart + (stageSpan * k) / n;
            const isFinalWave = allowFinal && k >= n;
            if (skip || forceImmediate) {
                applyDamageFrac(waveEnd, isFinalWave);
                return;
            }
            const isRevivingUnit = (u) => hits.some(
                h => h.targetUnitId === u.unitId && h.type === 'HEAL'
                    && typeof h.targetHpAfter === 'number' && h.targetHpAfter > 0
            );
            const canShowOnTarget = (u) => Boolean(u?.actor && (!u.actor.dead || isRevivingUnit(u)));
            // 1. Hiệu ứng phụ trợ u_AuxiliaryEffect (Hero.lua L1954: scale = self.heroScale)
            if (Array.isArray(spf.aux) && spf.aux.length) {
                spf.aux.forEach(([id, z, idx]) => {
                    targets.forEach(t => {
                        if (!canShowOnTarget(t)) return;
                        const [ax, ay] = hitPoint(t, spf.at || 1);
                        const p = spawnFx(id, idx, ax, ay, { scale: fxScale, flip: auxFlip, z: z < 0 ? z : 15 });
                        if (onFxSpawn) onFxSpawn(p);
                    });
                });
            }
            // 2. Hiệu ứng trúng đòn chính u_HitEffect (Hero.lua L1990: scale = self.heroScale) — hỗ trợ cả mục tiêu đang Hồi Sinh (dead -> alive)
            if (spf.hit && targets.some(canShowOnTarget)) {
                const [id, z, idx] = spf.hit;
                let driverAssigned = false;
                const spawned = targets.map(t => {
                    if (!canShowOnTarget(t)) return Promise.resolve(null);
                    const isDriver = !driverAssigned;
                    driverAssigned = true;
                    const [hx, hy] = hitPoint(t, spf.ht || 1);
                    const p = spawnFx(id, idx, hx, hy, {
                        scale: fxScale,
                        flip: hitFlip,
                        z: z < 0 ? z : 15,
                        onEvent: isDriver ? (evName) => {
                            if (evName.startsWith('hit')) {
                                const [sk, sn] = parseHit(evName);
                                applyDamageFrac(waveStart + (waveSpan * sk) / sn, isFinalWave && sk >= sn);
                            } else if (evName.startsWith('shakestart')) {
                                shake(+evName.split('_')[1]);
                            } else if (evName.startsWith('back') && onBackCue) {
                                onBackCue();
                            }
                        } : null,
                    });
                    if (onFxSpawn) onFxSpawn(p);
                    return p;
                });
                Promise.all(spawned).then(list => {
                    const anyHitEv = list.some(e => e && animHasEventPrefix(e.data, e.animName, /^hit/));
                    if (!anyHitEv) applyDamageFrac(waveEnd, isFinalWave);
                });
                return;
            }
            // Nếu kỹ năng hồi máu không có u_HitEffect trong TAB_EffectPerfor (vd skin/tướng hỗ trợ), vẫn bật hiệu ứng hồi máu chuẩn APK
            if (hits.some(h => h.type === 'HEAL')) {
                targets.forEach(t => {
                    if (!canShowOnTarget(t)) return;
                    const p = spawnHealFx(t);
                    if (onFxSpawn) onFxSpawn(p);
                });
            }
            applyDamageFrac(waveEnd, isFinalWave);
        };
        return { hit, done: () => finished };
    }

    const parseHit = (name) => { // chufa_<nhóm>_<tổng>_<còn lại>  /  qishou_… → [k, n]
        const p = name.split('_');
        if (p.length >= 4) { const n = Math.max(1, +p[2] || 1); return [n - (+p[3] || 1) + 1, n]; }
        return [1, 1];
    };

    const shownCounterCutIn = new Set();
    let domainAuraEl = null;

    /**
     * Phát chiêu dựa trên EffectPerfor khi tướng không có Spine (vd: Gojo 52517).
     * Vẫn chạy cut-in, SceneEffect, StartEffect và hiệu ứng lĩnh vực; kết quả chiến đấu
     * được áp dụng theo event backend như bình thường.
     */
    async function performDetachedAction(ev, hits, actionKind, actor, target) {
        const isChaseSkill = String(ev.skillName || '') === 'Lục Nhãn' && actor.perf.chase;
        const pf = isChaseSkill
            ? actor.perf.chase
            : (actor.perf[ACTION_PERF[actionKind]] || (actionKind === 'BASIC_ATTACK' ? (fx.basic || {}) : {}));

        setActorHudVisible(actor, false);
        const detachedActiveIds = new Set([actor.unitId, ...hits.map(h => h.targetUnitId).filter(Boolean)]);
        if (pf.dark) { setDark(true); setOutFightBlack(true, detachedActiveIds); }
        if (pf.cam) setCameraZoom(true, actor);
        let cutInP = Promise.resolve();
        // Chuẩn Hero.lua:620-670 + 751-761: phát đồng bộ giọng tướng (BigSound) + StartSound đúng thời điểm khởi phát chiêu thức
        const castAudioP = AudioEngine.playSkillCastAudio({
            heroId: actor.heroId,
            modelId: actor.model,
            templateCode: actor.templateCode,
            perforId: pf.pid,
            actionKind: isChaseSkill ? 'CHASE' : actionKind,
            isBigMove: Boolean(pf.big),
            isFirstStage: true,
            speed: stage.speed,
            expectedDurationSec: pf.big ? 1.55 : 1.05,
        });
        if (actionKind === 'ULTIMATE' || actionKind === 'ACTIVE_SKILL') {
            const heroIc = (actor.portraitModelKey || actor.modelKey) ? `/classic-game/res/icon/HeroHead/herohead_${actor.portraitModelKey || actor.modelKey}.png` : '';
            if (pf.big) {
                cutInP = cutIn(actor, ev.skillName);
            } else if (ev.skillName) {
                showSkillBanner(ev.skillName, { iconUrl: heroIc, isPlayer: Boolean(actor.playerSide) });
            }
        }

        if (String(ev.skillName || '').includes('Khoảng Trống Vô Tận') && !domainAuraEl && field) {
            domainAuraEl = document.createElement('div');
            domainAuraEl.className = 'hvu';
            domainAuraEl.style.cssText = 'left:0;bottom:0;width:720px;height:1280px;pointer-events:none;z-index:1;'
                + 'background:radial-gradient(ellipse at 55% 48%, rgba(88,28,135,.22), rgba(15,23,42,.38) 65%, rgba(2,6,23,.52));'
                + 'box-shadow:inset 0 0 90px rgba(139,92,246,.35)';
            field.insertBefore(domainAuraEl, field.firstChild);
            flashScreen('rgba(139,92,246,.48)');
            shake(5);
        }

        spawnSceneEffects(pf, actor, target);
        if (Array.isArray(pf.start) && pf.start.length) {
            const [sx, sy] = startPos(pf, actor, target);
            await Promise.all(pf.start.map(([id, z, idx]) => spawnFx(id, idx, sx, sy, {
                scale: (HERO_SCALE * (pf.sc || 100)) / 100,
                flip: pf.sf === 0 ? false : !actor.playerSide,
                z: z < 0 ? z : 5,
            })));
        }

        // Hiệu ứng va chạm/aux vẫn có thể neo theo tọa độ đội hình khi mục tiêu không có Spine.
        const visualTargets = [...new Set(hits.map(h => units.get(h.targetUnitId)).filter(Boolean))];
        if (Array.isArray(pf.aux)) {
            for (const [id, z, idx] of pf.aux) {
                for (const t of visualTargets) {
                    const [x, y] = hitPoint(t, pf.at || 1);
                    spawnFx(id, idx, x, y, { scale: HERO_SCALE, flip: Number(pf.sxa) === 1 ? false : !actor.playerSide, z: z < 0 ? z : 5 });
                }
            }
        }
        if (pf.hit) {
            const [id, z, idx] = pf.hit;
            for (const t of visualTargets) {
                const [x, y] = hitPoint(t, pf.ht || 1);
                spawnFx(id, idx, x, y, { scale: HERO_SCALE, flip: Number(pf.sxa) === 1 ? !actor.playerSide : false, z: z < 0 ? z : 5 });
            }
        }

        hits.forEach(applyResult);
        await Promise.all([cutInP, wait(pf.big ? 0.55 : 0.25)]);
        if ((actionKind === 'ULTIMATE' || actionKind === 'ACTIVE_SKILL' || isChaseSkill) && !skip && !closed) {
            await AudioEngine.waitForSkillVoiceFinish(castAudioP, {
                speed: stage.speed,
                isCanceled: () => skip || closed,
            });
        }
        if (pf.dark) { setDark(false); setOutFightBlack(false); }
        if (pf.cam) setCameraZoom(false);
        setActorHudVisible(actor, true);
    }

    async function performAction(ev, group, actionKind = ev.type) {
        const hits = group.filter(g => g.type !== 'DEATH');
        const deaths = group.filter(g => g.type === 'DEATH');
        const actor = units.get(ev.actorUnitId);
        const a = actor?.actor;
        if (skip || !actor || actor.hp <= 0 || a?.dead) {
            hits.forEach(h => applyResult(h, { showHealFx: false }));
            await dieAll(deaths);
            return;
        }
        const target = units.get(ev.targetUnitId);
        if (!a) {
            await performDetachedAction(ev, hits, actionKind, actor, target);
            await dieAll(deaths);
            return;
        }
        // Hỗ trợ hiệu ứng riêng cho chiêu truy kích (vd: Gojo Lục Nhãn 52517310) & chiêu đa giai đoạn (Kirito/Asta/Orihime/Sesshomaru/Dạ Ma Nữ)
        const isChaseSkill = String(ev.skillName || '') === 'Lục Nhãn' && actor.perf.chase;
        const pf = isChaseSkill
            ? actor.perf.chase
            : (actor.perf[ACTION_PERF[actionKind]] || (actionKind === 'BASIC_ATTACK' ? (fx.basic || {}) : {}));
        const stageList = (Array.isArray(pf.stages) && pf.stages.length) ? [pf, ...pf.stages] : [pf];

        // Chờ nạp đủ seffect của chiêu trước khi chạy frame 0 để không bị lệch nhịp mạng ở lượt 1
        await ensurePerfAssetsLoaded(pf);
        if (skip || closed) {
            hits.forEach(h => applyResult(h, { showHealFx: false }));
            await dieAll(deaths);
            return;
        }

        const usedDark = stageList.some(sp => Boolean(sp.dark));
        const usedCam = stageList.some(sp => Boolean(sp.cam));
        const activeParticipantIds = new Set([actor.unitId, ...hits.map(h => h.targetUnitId).filter(Boolean)]);
        setActorHudVisible(actor, false);
        if (pf.dark) { setDark(true); setOutFightBlack(true, activeParticipantIds); }
        if (pf.cam) setCameraZoom(true, actor);
        const isGojoRedCounter = String(ev.skillName || '').includes('Phản Chuyển-Hách');
        const allowBig = (actionKind === 'ULTIMATE' || actionKind === 'ACTIVE_SKILL')
            && pf.big && (!isGojoRedCounter || !shownCounterCutIn.has(actor.unitId));
        if (allowBig && isGojoRedCounter) shownCounterCutIn.add(actor.unitId);
        if (String(ev.skillName || '').includes('Khoảng Trống Vô Tận') && !domainAuraEl && field) {
            domainAuraEl = document.createElement('div');
            domainAuraEl.className = 'hvu';
            domainAuraEl.style.cssText = 'left:0;bottom:0;width:720px;height:1280px;pointer-events:none;z-index:1;'
                + 'background:radial-gradient(ellipse at 55% 48%, rgba(88,28,135,.22), rgba(15,23,42,.38) 65%, rgba(2,6,23,.52));'
                + 'box-shadow:inset 0 0 90px rgba(139,92,246,.35)';
            field.insertBefore(domainAuraEl, field.firstChild);
        }
        // Nâng z-order tướng đang xuất chiêu lên trước mọi tướng khác (giống Hero.lua setLocalZOrder)
        a.z = 10;
        // Chuẩn Hero.lua:581-671: di chuyển tới mục tiêu (linkg -> go -> moveTo) TRƯỚC rồi mới bắt đầu attackAction + UIBigMove + StartSound!
        const dest = moveDest(pf, actor, target, hits);
        if (dest) {
            const linkgDur = a.data.findAnimation('linkg') ? play(actor, 'linkg', false) : 0;
            if (linkgDur > 0) await wait(Math.min(0.14, linkgDur));
            play(actor, a.data.findAnimation('go') ? 'go' : 'move', false);
            await moveTo(actor, dest[0], dest[1], 0.15);
        }

        let movedBack = false;
        let backPromise = Promise.resolve();
        const startReturn = () => {
            if (!dest || movedBack) return;
            movedBack = true;
            backPromise = (async () => {
                play(actor, a.data.findAnimation('back') ? 'back' : 'move', false);
                await moveTo(actor, a.homeX, a.homeY, 0.15);
                const linkbDur = a.data.findAnimation('linkb') ? play(actor, 'linkb', true) : 0;
                if (linkbDur > 0) await wait(Math.min(0.14, linkbDur));
                else play(actor, 'holdon', true);
            })();
        };

        let stageFxWaits = [];
        const actionSceneFxWaits = [];
        const makeFxWait = (fxP) => fxP.then(fxObj => {
            if (!fxObj || fxObj.done || fxObj._loop || skip || closed) return;
            const fxDur = animDuration(fxObj.data, fxObj.animName) || 0.8;
            return new Promise(resolve => {
                let settled = false;
                const done = () => { if (!settled) { settled = true; resolve(); } };
                const prevCb = fxObj._onComplete;
                fxObj._onComplete = (arg) => {
                    if (prevCb) prevCb(arg);
                    done();
                };
                const capMs = Math.max(250, Math.round((Math.min(5.5, fxDur + 0.25) * 1000) / Math.max(0.5, stage.speed)));
                const poll = setInterval(() => {
                    if (skip || closed || fxObj.done) {
                        clearInterval(poll);
                        done();
                    }
                }, 60);
                setTimeout(() => { clearInterval(poll); done(); }, capMs);
            });
        }).catch(() => {});
        const trackFx = (fxP) => {
            if (!fxP) return fxP;
            stageFxWaits.push(makeFxWait(fxP));
            return fxP;
        };
        // Hiệu ứng cảnh nền (u_SceneEffectId, vd: seffect_51519121013 4.2s của Asta Ác Ma) phủ xuyên suốt toàn bộ các stage —
        // KHÔNG chặn chuyển tiếp giữa stage 0 -> stage 1..4, chỉ đợi hoàn tất sau stage cuối cùng!
        const trackActionFx = (fxP) => {
            if (!fxP) return fxP;
            actionSceneFxWaits.push(makeFxWait(fxP));
            return fxP;
        };

        let activeStageIsLast = stageList.length <= 1;
        const onBackCue = () => { if (activeStageIsLast) startReturn(); };
        const hitter = makeHitter(pf, actor, hits, onBackCue, trackFx);
        let cutInP = Promise.resolve();
        let castAudioP = null;
        const expectedCastSec = estimateCastDurationSec(stageList, actor, actionKind, allowBig);

        for (let stageIdx = 0; stageIdx < stageList.length && !skip && !closed; stageIdx++) {
            const spf = stageList[stageIdx];
            const isFirstStage = stageIdx === 0;
            const isLastStage = stageIdx === stageList.length - 1;
            activeStageIsLast = isLastStage;
            const rangeStart = stageIdx / stageList.length;
            const rangeEnd = (stageIdx + 1) / stageList.length;
            stageFxWaits = [];

            if (!isFirstStage && spf.dark) { setDark(true); setOutFightBlack(true, activeParticipantIds); }
            // Ưu tiên ActionType chuẩn TAB_EffectPerfor (1=att, 2=skill, 3=ultimateskill, 4..9=superskill..)
            const wantAnim = PERF_ACTION_TYPE[Number(spf.act)] || (isFirstStage ? ACTION_ANIM[actionKind] : null) || 'att';
            const anim = a.data.findAnimation(wantAnim)
                ? wantAnim
                : (a.data.findAnimation(ACTION_ANIM[actionKind]) ? ACTION_ANIM[actionKind] : 'att');

            let impactQueue = Promise.resolve();
            const triggerHit = (k, n) => {
                impactQueue = impactQueue.then(async () => {
                    await flyProjectiles(spf, actor, hits, anim);
                    hitter.hit(k, n, false, spf, rangeStart, rangeEnd, isLastStage);
                }).catch(() => hitter.hit(k, n, true, spf, rangeStart, rangeEnd, isLastStage));
            };

            let castFxSpawned = false;
            let qishouDriven = false;
            const triggerCastEffects = (k, n) => {
                if (!castFxSpawned) {
                    castFxSpawned = true;
                    spawnSceneEffects(spf, actor, target, trackActionFx);
                    if (spf.start && spf.start.length) {
                        const [sx, sy] = startPos(spf, actor, target, anim);
                        const actorScale = a?.scale || HERO_SCALE;
                        const spawned = spf.start.map(([id, z, idx]) => trackFx(spawnFx(id, idx, sx, sy, {
                            scale: (actorScale * (spf.sc || 100)) / 100,
                            flip: spf.sf === 0 ? false : !actor.playerSide,
                            z: z < 0 ? z : 15,
                            onEvent: (fxName) => {
                                if (fxName.startsWith('qishou')) {
                                    const [k2, n2] = parseHit(fxName);
                                    triggerHit(k2, n2);
                                } else if (fxName.startsWith('shakestart')) {
                                    shake(+fxName.split('_')[1]);
                                } else if (fxName.startsWith('back') && isLastStage) {
                                    startReturn();
                                }
                            },
                        })));
                        // Chỉ fallback triggerHit nếu KHÔNG CÓ lớp start nào chứa mốc qishou (tránh nổ sớm ở chiêu 2-3 lớp như DIO/Kaguya/Luffy/Yhwach)
                        Promise.all(spawned).then(list => {
                            const anyQishou = list.some(e => e && animHasEventPrefix(e.data, e.animName, /^qishou/));
                            qishouDriven = anyQishou;
                            if (!anyQishou) triggerHit(k, n);
                        });
                        return;
                    }
                }
                // Nếu không bị điều khiển bởi qishou (VD: đòn đa hit chufa_1_3_3..1), vẫn phát từng nhịp trúng đòn!
                if (!qishouDriven) triggerHit(k, n);
            };

            actor.onEvent = (name) => {
                if (name.startsWith('shakestart')) { shake(+name.split('_')[1]); return; }
                if (name === 'back') { if (isLastStage) startReturn(); return; }
                if (!/^(faqi|chufa)/.test(name)) return;
                const [k, n] = name.startsWith('chufa') ? parseHit(name) : [1, 1];
                triggerCastEffects(k, n);
            };

            // Chuẩn Hero.lua:617-671: đúng khung hình t=0 của attackAction phát đồng bộ Spine anim + UIBigMove (không chặn) + StartSound!
            const hasCastEvents = animHasEventPrefix(a.data, anim, /^(faqi|chufa)/);
            const dur = play(actor, anim, isLastStage && !dest) || 0.6;
            const stageAudioP = AudioEngine.playSkillCastAudio({
                heroId: actor.heroId,
                modelId: actor.model,
                templateCode: actor.templateCode,
                perforId: spf.pid,
                actionKind: isChaseSkill ? 'CHASE' : actionKind,
                isBigMove: Boolean(isFirstStage && allowBig),
                isFirstStage,
                speed: stage.speed,
                expectedDurationSec: expectedCastSec,
            });
            if (isFirstStage) castAudioP = stageAudioP;
            if (isFirstStage && (actionKind === 'ULTIMATE' || actionKind === 'ACTIVE_SKILL')) {
                const heroIc = (actor.portraitModelKey || actor.modelKey) ? `/classic-game/res/icon/HeroHead/herohead_${actor.portraitModelKey || actor.modelKey}.png` : '';
                if (allowBig) {
                    cutInP = cutIn(actor, ev.skillName);
                } else if (ev.skillName) {
                    showSkillBanner(ev.skillName, { iconUrl: heroIc, isPlayer: Boolean(actor.playerSide) });
                }
            }
            if (!hasCastEvents) {
                await wait(Math.min(0.35, dur * 0.4));
                triggerCastEffects(1, 1);
                await wait(Math.max(0.1, dur - Math.min(0.35, dur * 0.4)));
            } else {
                await wait(dur);
            }
            // Đợi toàn bộ u_StartEffect / u_HitEffect / u_SceneEffectId của giai đoạn này chạy trọn vẹn (không bị cắt sớm ở DIO/Kaguya/Chớp Sáng/Asuka/Lelouch)
            await Promise.all([impactQueue, ...stageFxWaits]);
            // Nếu stage này có phát thêm hit FX từ cuối qishou, đợi nốt nhóm FX mới sinh ra
            if (stageFxWaits.length) await Promise.all(stageFxWaits);
            await impactQueue;
            if (!isLastStage && !skip && !closed) {
                hitter.hit(1, 1, true, spf, rangeStart, rangeEnd, false);
            }
        }
        if (actionSceneFxWaits.length && !skip && !closed) {
            await Promise.all(actionSceneFxWaits);
        }
        await cutInP;
        // Chờ ngắn tối đa 0.6s nếu còn hit event trễ, rồi chốt kết quả
        for (let t = 0; t < 6 && !hitter.done() && !skip && !closed; t++) await wait(0.1);
        actor.onEvent = null;
        if (!hitter.done()) hitter.hit(1, 1, true, stageList[stageList.length - 1], 0, 1, true);
        if (dest && !movedBack) startReturn();
        await backPromise;
        // Đồng bộ kết thúc giọng hô chiêu thức với nhịp dứt chiêu (không để chiêu xong mà voice vẫn còn nói dở sang lượt sau)
        if (castAudioP && (actionKind === 'ULTIMATE' || actionKind === 'ACTIVE_SKILL' || isChaseSkill) && !skip && !closed) {
            await AudioEngine.waitForSkillVoiceFinish(castAudioP, {
                speed: stage.speed,
                isCanceled: () => skip || closed,
            });
        }
        a.z = 0;
        if (!a.dead) play(actor, 'holdon', true);
        if (usedDark) { setDark(false); setOutFightBlack(false); }
        if (usedCam) setCameraZoom(false);
        setActorHudVisible(actor, true);
        await dieAll(deaths);
    }

    /** Nhận diện nhóm sự kiện HEAL/BUFF phát sinh từ chiêu chủ động KN1 (" thi triển [") hoặc KN3 (" tung Tuyệt Kỹ ["). */
    function supportCastKind(ev) {
        if (!ev || (ev.type !== 'HEAL' && ev.type !== 'BUFF') || !ev.actorUnitId) return null;
        // BattleEventDto serializes this field as `message`, not `description`.
        const d = ev.message || '';
        if (d.includes(' tung Tuyệt Kỹ [')) return 'ULTIMATE';
        if (d.includes(' thi triển [')) return 'ACTIVE_SKILL';
        return null;
    }

    // ------------------------------------------------ vòng phát
    const evs = report.events || [];
    // Thor/Belldandy emit DAMAGE_SHARED result records, never attacker actions.
    // Buffer them with the originating active action so recipients take damage on the same impact frame.
    const pendingSharedDamageEvents = [];
    const isSharedDamageEvent = (event) => event?.type === 'DAMAGE_SHARED'
        && ['Kết Giới Linh Hồn', 'Tia Chớp Hiệp Trợ'].includes(String(event.skillName || ''))
        && event.targetUnitId && Number(event.amount) > 0;
    for (let i = 0; i < evs.length && !closed; i++) {
        const ev = evs[i];
        if (ev.type === 'ROUND_START') {
            banner(`Hiệp ${ev.round}`);
            if (ui) ui.text('Text_round_num', `${ev.round}/15`);
            updateDuelRoundBadges(ev.round);
            updateArtifactBar(ev.round);
            updateSupportAnger(ev.round);
            await wait(0.55);
            continue;
        }
        if (ev.type === 'BATTLE_END') break;
        // ---- Chiến Xa khai trận (SUPPORT_VEHICLE_BUFF — chuẩn UIFight.lua: uieffect_241 animation_1..4)
        if (ev.type === 'SUPPORT_VEHICLE_BUFF') {
            const parts = String(ev.actorUnitId || '').split(':');
            const animIdx = Math.max(1, Math.min(4, Number(parts[2] || playerVehicleSpec?.animation || 1)));
            const vName = ev.skillName || playerVehicleSpec?.name || 'Thần Giáp Cơ';
            if (!skip && stage) {
                setDark(true);
                banner(vName);
                if (vehicleBuffFx241Data) {
                    const animName = `animation_${animIdx}`;
                    const picked = vehicleBuffFx241Data.findAnimation(animName)
                        ? animName
                        : (vehicleBuffFx241Data.animations[0]?.name || 'animation_1');
                    stage.addEffect(vehicleBuffFx241Data, picked, W / 2, H * 0.50, { scale: 0.95, loop: false, hold: false, z: 22 });
                }
                if (vehicleFxActor?.st && vehicleFxActor?.data?.findAnimation?.('light')) {
                    vehicleFxActor.st.setAnimation(0, 'light', false);
                    vehicleFxActor.st.addAnimation(0, 'holdon', true, 0);
                }
                await wait(0.95);
                setDark(false);
            }
            continue;
        }
        // ---- Viện Quân (tướng thứ 6) từ Chiến Xa nhảy xuống thế chỗ đồng đội vừa gục ngã (REINFORCEMENT_ENTER)
        if (ev.type === 'REINFORCEMENT_ENTER') {
            const targetSlot = Math.max(0, Math.min(8, Number(ev.amount) || 0));
            const kSlot = 1 + targetSlot;
            const [tx, ty] = SLOT_FEET[kSlot] || [258, 581];
            const snap = reliefSnap || {
                unitId: ev.actorUnitId || 'P_RELIEF',
                playerSide: true,
                slotIndex: targetSlot,
                name: 'Viện Quân',
                level: 1,
                maxHp: Math.max(1, Number(ev.targetHpAfter) || 1),
                currentHp: Math.max(1, Number(ev.targetHpAfter) || 1),
                shield: Number(ev.targetShieldAfter) || 0,
            };
            const unit = {
                ...snap,
                slotIndex: targetSlot,
                hp: Number(ev.targetHpAfter) || snap.currentHp || snap.maxHp,
                shield: Number(ev.targetShieldAfter) || snap.shield || 0,
                max: Math.max(1, snap.maxHp || Number(ev.targetHpAfter) || 1),
                model: reliefUnitMeta?.rawModel || null,
                modelKey: reliefUnitMeta?.modelKey || '',
                portraitModelKey: reliefUnitMeta?.modelKey || '',
                heroId: reliefUnitMeta?.heroId || 0,
                perf: reliefUnitMeta?.perf || {},
                anchor: (reliefUnitMeta?.modelKey && (anchors[reliefUnitMeta.modelKey] || anchors[reliefUnitMeta.modelKey.split('_')[0]])) || null,
                x: tx,
                y: ty,
                h: 150,
            };
            if (vehicleFxActor && vehicleFxActor.st && vehicleFxActor.data?.findAnimation?.('out')) {
                vehicleFxActor.st.setAnimation(0, 'out', false);
            }
            if (vehicleHeroStandActor) {
                vehicleHeroStandActor.done = true;
                vehicleHeroStandActor = null;
            }
            if (stage && reliefPreloadedData) {
                const startX = skip ? tx : VEH_FIGHT_X;
                const startY = skip ? ty : (VEH_FIGHT_Y + 12);
                unit.actor = stage.addActor(reliefPreloadedData, startX, startY, false);
                unit.actor.homeX = tx;
                unit.actor.homeY = ty;
                const headY = unit.anchor?.head?.[1];
                unit.h = (typeof headY === 'number' && headY > 60)
                    ? Math.max(90, Math.min(260, headY * HERO_SCALE))
                    : unit.actor.h;
                unit.actor.st.addListener({ event: (_e, se) => { if (unit.onEvent) unit.onEvent(se.data.name); } });
                if (!skip) {
                    if (reliefPreloadedData.findAnimation('linkb')) {
                        unit.actor.st.setAnimation(0, 'linkb', false);
                        unit.actor.st.addAnimation(0, 'holdon', true, 0);
                    }
                    await moveTo(unit, tx, ty, 0.36);
                    unit.actor.scale = HERO_SCALE;
                    if (reliefPreloadedData.findAnimation('holdon')) unit.actor.st.setAnimation(0, 'holdon', true);
                } else {
                    unit.actor.x = tx;
                    unit.actor.y = ty;
                }
            }
            attachUnitHud(unit, tx, ty, targetSlot);
            units.set(unit.unitId, unit);
            if (!skip) {
                floatNum(unit, 'Viện Quân!', 'buff');
                if (vehicleFxActor) {
                    setTimeout(() => { if (vehicleFxActor) vehicleFxActor.done = true; }, 450);
                }
                await wait(0.32);
            } else if (vehicleFxActor) {
                vehicleFxActor.done = true;
            }
            continue;
        }
        if (isSharedDamageEvent(ev)) {
            // Actor can be null for artifact/Duel Disk damage; source type is carried by the following source event.
            pendingSharedDamageEvents.push(ev);
            continue;
        }
        if (ev.type === 'DEATH') {
            const deathGroup = [ev];
            while (i + 1 < evs.length && evs[i + 1].type === 'DEATH') {
                deathGroup.push(evs[++i]);
            }
            if (pendingSharedDamageEvents.length) {
                pendingSharedDamageEvents.push(...deathGroup);
            } else {
                await dieAll(deathGroup);
            }
            continue;
        }
        if (ev.type === 'TRANSFORM') {
            const tu = units.get(ev.actorUnitId || ev.targetUnitId);
            if (tu) {
                const isRevert = ev.skillName === 'Hồi nguyên dạng' || ev.skillName === 'Trước khi biến hình';
                const targetModel = ev.transformModelKey || tu.model;
                const tpf = tu.perf?.transform || fx[tu.heroId]?.transform || null;
                const isDemon = String(targetModel || '').includes('5151911');
                const isSaiyan = String(targetModel || '').includes('5150211');
                const isOrochi = String(targetModel || '').includes('52513');
                const needModelSwap = Boolean(tu.actor && !tu.actor.dead && targetModel && targetModel !== tu.model);

                const [newData] = await Promise.all([
                    needModelSwap ? stage.loadData(targetModel).catch(() => null) : Promise.resolve(null),
                    (!skip && !isRevert && tpf) ? AudioEngine.ensureSkillAudioLoaded(tpf).catch(() => null) : Promise.resolve(null),
                ]);

                const spawnTransformBurst = () => {
                    if (skip || closed || !tu.actor || tu.actor.dead) return;
                    const burstCol = isRevert
                        ? 'rgba(203,213,225,.88)'
                        : (isDemon ? 'rgba(220,38,38,.95)' : (isSaiyan ? 'rgba(250,204,21,.98)' : (isOrochi ? 'rgba(168,85,247,.95)' : 'rgba(239,68,68,.95)')));
                    const ring = document.createElement('div');
                    ring.style.cssText = `position:absolute;left:${tu.x}px;bottom:${tu.y + 42}px;width:230px;height:230px;margin-left:-115px;margin-bottom:-115px;border-radius:50%;`
                        + `background:radial-gradient(circle, rgba(255,255,255,.92) 0%, ${burstCol} 42%, transparent 74%);`
                        + `pointer-events:none;z-index:26;mix-blend-mode:screen;`;
                    field.appendChild(ring);
                    ring.animate?.([
                        { transform: 'scale(0.18)', opacity: 1 },
                        { transform: 'scale(1.65)', opacity: 0.92 },
                        { transform: 'scale(2.35)', opacity: 0 },
                    ], { duration: 560, easing: 'ease-out' });
                    setTimeout(() => ring.remove(), 600);
                    if (!isRevert) {
                        shake(isDemon || isSaiyan ? 9 : 6);
                        flashScreen(isDemon ? 'rgba(220,38,38,.42)' : (isSaiyan ? 'rgba(250,204,21,.44)' : 'rgba(168,85,247,.36)'));
                    }
                };

                let swapped = false;
                const doSwapModel = () => {
                    if (swapped || closed) return;
                    swapped = true;
                    if (newData && tu.actor && !tu.actor.dead) {
                        stage.swapActorData(tu.actor, newData, {
                            initAnim: 'holdon',
                            onEvent: (evName) => { if (tu.onEvent) tu.onEvent(evName); },
                        });
                        tu.model = targetModel;
                        tu.modelKey = targetModel.replace(/^sanim_/, '');
                        tu.anchor = (anchors[tu.modelKey] || anchors[tu.modelKey.split('_')[0]]) || tu.anchor;
                        tu.perf = fx[tu.modelKey] || fx[tu.heroId] || tu.perf;
                        const headY = tu.anchor?.head?.[1];
                        tu.h = (typeof headY === 'number' && headY > 60)
                            ? Math.max(90, Math.min(260, headY * HERO_SCALE))
                            : tu.actor.h;
                    }
                    // Hào quang biến hình chuẩn TAB_Buffer[51519211].u_BuffEffect = {{50}} (Asta Hình thái Ác Ma)
                    if (isRevert) {
                        if (tu._transformAuraFx) { tu._transformAuraFx.done = true; tu._transformAuraFx = null; }
                    } else if (!skip && tu.actor && !tu.actor.dead && isDemon && !tu._transformAuraFx) {
                        stage.loadData('sbuff_50', BUFF_FX_DIR).then((auraData) => {
                            if (!auraData || closed || !tu.actor || tu.actor.dead || tu._transformAuraFx) return;
                            const [ax, ay] = buffAnchorOffset(tu, 3);
                            tu._transformAuraFx = stage.addEffect(auraData, 'animation', tu.actor.x + ax, tu.actor.y + ay, {
                                scale: HERO_SCALE * 0.92,
                                flip: !tu.playerSide,
                                z: 4,
                                loop: true,
                                follow: tu.actor,
                                ox: ax,
                                oy: ay,
                            });
                        }).catch(() => {});
                    }
                    spawnTransformBurst();
                };

                // Chuẩn Hero.lua:1129-1164 & TAB_EffectPerfor: phát đúng hoạt ảnh biến hình trên skeleton hiện tại
                // (Songoku ultimateskill -> rbody_21, Asta superskill3 -> rbody_51, Orochi superskill -> rbody_31)
                // kèm StartSound/BigSound & Cut-In (BigMove), sau đó đổi mô hình ngay đúng khung `rbody_*`!
                const wantTransformAnim = PERF_ACTION_TYPE[Number(tpf?.act)] || null;
                const canPlayTransformAnim = Boolean(
                    !skip && tu.actor && !tu.actor.dead && wantTransformAnim
                    && tu.actor.data?.findAnimation(wantTransformAnim)
                    && (!isRevert || isOrochi)
                );

                let cutInP = Promise.resolve();
                let usedDark = false;
                if (!skip && !isRevert) {
                    const heroIc = (tu.portraitModelKey || tu.modelKey) ? `/classic-game/res/icon/HeroHead/herohead_${tu.portraitModelKey || tu.modelKey}.png` : '';
                    if (tpf?.dark || tpf?.big) {
                        usedDark = true;
                        setDark(true);
                    }
                    if (tpf?.big) {
                        cutInP = cutIn(tu, ev.skillName || 'Biến Hình');
                    } else {
                        showSkillBanner(`⚡ ${ev.skillName || 'Biến Hình'}`, {
                            iconUrl: heroIc,
                            isPlayer: tu.playerSide,
                            durationMs: 1450,
                        });
                    }
                    if (tpf?.pid) {
                        AudioEngine.playSkillCastAudio({
                            heroId: tu.heroId,
                            modelId: tu.model,
                            templateCode: tu.templateCode,
                            perforId: tpf.pid,
                            actionKind: 'ULTIMATE',
                            isBigMove: Boolean(tpf.big),
                            isFirstStage: true,
                            speed: stage.speed,
                            expectedDurationSec: 1.35,
                        }).then(info => {
                            if (!info?.voicePlaying && !closed) AudioEngine.playHeroVoice(tu.heroId || tu.model);
                        }).catch(() => {});
                    } else {
                        AudioEngine.playHeroVoice(tu.heroId || tu.model);
                    }
                }

                if (canPlayTransformAnim) {
                    tu.actor.z = 12;
                    let resolveBack = null;
                    const backP = new Promise(r => { resolveBack = r; });
                    tu.onEvent = (evName) => {
                        const nm = String(evName || '');
                        if (nm.startsWith('shakestart')) {
                            shake(+nm.split('_')[1] || 7);
                        } else if (nm.includes('rbody')) {
                            doSwapModel();
                        } else if (nm === 'back') {
                            if (resolveBack) resolveBack();
                        }
                    };
                    const tDur = play(tu, wantTransformAnim, false) || 1.0;
                    const capSec = Math.min(2.2, Math.max(0.55, tDur));
                    await Promise.race([backP, wait(capSec)]);
                    tu.onEvent = null;
                    doSwapModel();
                    tu.actor.z = 0;
                    if (!tu.actor.dead) play(tu, 'holdon', true);
                } else {
                    doSwapModel();
                    if (!skip && !isRevert && tu.actor && !tu.actor.dead && !needModelSwap) {
                        // Biến hình không đổi skeleton (vd Asuka Bạo tẩu): vẫn tạo nhịp gầm/bùng nổ rõ nét
                        const burstAnim = tu.actor.data?.findAnimation('skill') ? 'skill' : 'att';
                        play(tu, burstAnim, true);
                    }
                }

                await cutInP;
                if (usedDark) setDark(false);
                if (!skip && tu.actor && !tu.actor.dead) {
                    floatNum(tu, isRevert ? '↩ Hồi nguyên dạng' : `⚡ ${ev.skillName || 'Biến Hình'}!`, 'buff');
                }
            }
            applyResult(ev, { showHealFx: true });
            if (!skip) await wait(0.35);
            continue;
        }
        // Thần Khí (ARTIFACT_SKILL) & Duel Disk (DUEL_DISK_SKILL / DUEL:* / DUEL_CARD:*)
        if (ev.type === 'ARTIFACT_SKILL' || ev.type === 'DUEL_DISK_SKILL'
            || String(ev.actorUnitId || '').startsWith('DUEL:')
            || String(ev.actorUnitId || '').startsWith('DUEL_CARD:')) {
            const group = [...pendingSharedDamageEvents, ev];
            pendingSharedDamageEvents.length = 0;
            while (i + 1 < evs.length) {
                const n = evs[i + 1];
                // Recipient events are interleaved between per-target artifact/Duel Disk result events.
                // Keep the entire cast together so its cast animation and activation count run only once.
                if (isSharedDamageEvent(n) || (n.type === ev.type && n.skillName === ev.skillName) || n.type === 'DEATH') {
                    group.push(n); i++;
                } else break;
            }
            const actorTag = String(ev.actorUnitId || '');
            const isDuel = ev.type === 'DUEL_DISK_SKILL' || actorTag.startsWith('DUEL:') || actorTag.startsWith('DUEL_CARD:');
            if (isDuel && stage && !skip) {
                // Parse DUEL_CARD:<cardId>:<quality>:<slotIndex>
                let cardId = 0;
                let quality = 2;
                let slotIdx = (Math.max(1, Number(ev.round) || 1) - 1) % 4;
                if (actorTag.startsWith('DUEL_CARD:')) {
                    const parts = actorTag.split(':');
                    cardId = Number(parts[1] || 0);
                    quality = Math.max(2, Math.min(5, Number(parts[2] || 2)));
                    if (parts.length >= 4 && parts[3] !== '') slotIdx = Math.max(0, Math.min(3, Number(parts[3])));
                }
                const fxCfg = (duelDiskFxTable.byCardId && duelDiskFxTable.byCardId[String(cardId)])
                    || (duelDiskFxTable.byCardType && duelDiskFxTable.byCardType[String(Math.floor(cardId / 100))])
                    || (duelDiskFxTable.byCardId && duelDiskFxTable.byCardId['1110'])
                    || { dark: 1, quality, startEffects: [[1211110, 5, 1]], hitEffect: [100110111, 5, 0], auxEffects: [[1211110, 5, 3]] };
                const cardQuality = Math.max(2, Math.min(5, Number(fxCfg.quality || quality || 2)));
                const slotCard = duelOverview?.holes?.[slotIdx]?.card || null;
                const activeSlotEl = duelSlotEls[slotIdx];
                if (activeSlotEl) activeSlotEl.classList.add('cb-duel-slot-active');

                const darkLayer = ui && ui.el('Panel_fight_black');
                if (darkLayer && fxCfg.dark) {
                    ui.show(darkLayer);
                    darkLayer.style.opacity = '0.62';
                }

                // Tải trước toàn bộ Spine cần dùng song song trong lúc lá bài thật `Panel_duelcard` đang bay lên
                const startList = Array.isArray(fxCfg.startEffects) && fxCfg.startEffects.length
                    ? fxCfg.startEffects : [[1211110, 5, 1]];
                const auxList = Array.isArray(fxCfg.auxEffects) ? fxCfg.auxEffects : [];
                const hitCfg = Array.isArray(fxCfg.hitEffect) && fxCfg.hitEffect[0] ? fxCfg.hitEffect : null;

                playSfx('dueldisk');
                const duelIconId = fxCfg.itemIcon || slotCard?.icon || cardId || 0;
                showSkillBanner(ev.skillName || fxCfg.name || 'Duel Disk', {
                    iconUrl: duelIconId ? `/classic-game/res/icon/UIDuelCard/duelcard_role_${duelIconId}.png` : '',
                    isPlayer: true,
                });

                const [startDataList, auxDataList, hitData] = await Promise.all([
                    Promise.all(startList.map(([sid]) => stage.loadData(`seffect_${sid}`, FX_DIR).catch(() => null))),
                    Promise.all(auxList.map(([aid]) => stage.loadData(`seffect_${aid}`, FX_DIR).catch(() => null))),
                    hitCfg ? stage.loadData(`seffect_${hitCfg[0]}`, FX_DIR).catch(() => null) : Promise.resolve(null),
                    // Giai đoạn 1 chuẩn UIFight.lua:1418–1503: lá bài thật bay lên phóng to rõ mặt quái thú
                    animateDuelCardLaunch(fxCfg, cardQuality, slotCard),
                ]);

                if (closed) break;

                // Giai đoạn 2 chuẩn Dueldisk.lua:15–82: Spine lật lá bài 3D giữa sân + phát StartSound (nếu có) + chờ đúng frame `faqi` và `back`
                if (fxCfg.perforId) {
                    AudioEngine.playSkillCastAudio({
                        perforId: fxCfg.perforId,
                        actionKind: 'ACTIVE_SKILL',
                        speed: stage.speed,
                        expectedDurationSec: 1.4,
                    });
                }
                let impactFired = false;
                let backFired = false;
                let resolveImpact = null;
                let resolveBack = null;
                const impactPromise = new Promise(r => { resolveImpact = r; });
                const backPromise = new Promise(r => { resolveBack = r; });

                let mainDur = 1.3;
                startList.forEach(([sid, order, animIdx], idx) => {
                    const sData = startDataList[idx];
                    if (!sData) return;
                    const animName = `animation_${animIdx ?? 1}`;
                    mainDur = Math.max(mainDur, animDuration(sData, animName) || 1.3);
                    stage.addEffect(sData, animName, 355, 633, {
                        scale: HERO_SCALE * 3,
                        z: Number(order) < 0 ? -4 : 24,
                        skin: `card_${cardQuality}`,
                        onEvent: (evName) => {
                            const nm = String(evName || '');
                            if (!impactFired && nm.includes('faqi')) {
                                impactFired = true;
                                if (resolveImpact) resolveImpact();
                            } else if (!backFired && nm.includes('back')) {
                                backFired = true;
                                if (resolveBack) resolveBack();
                            }
                        },
                    });
                });

                // Chờ đúng frame `faqi_1` (tại ~0.733s trên seffect_1211110, fallback 0.85s)
                await Promise.race([impactPromise, wait(Math.min(0.85, mainDur * 0.62))]);

                // Phát `u_AuxiliaryEffect` & `u_HitEffect` theo đúng điểm neo animation_config.lua (Hero.lua:1849–1864 & 1913–1921)
                const seenHitTargets = new Set();
                let hasEnemyTarget = false;
                for (const g of group) {
                    if (g.type === 'DEATH' || !g.targetUnitId || seenHitTargets.has(g.targetUnitId)) continue;
                    seenHitTargets.add(g.targetUnitId);
                    const tu = units.get(g.targetUnitId);
                    if (!tu) continue;
                    if (!tu.playerSide) hasEnemyTarget = true;
                    auxList.forEach(([, order, animIdx], idx) => {
                        const aData = auxDataList[idx];
                        if (!aData) return;
                        const [ax, ay] = hitPoint(tu, fxCfg.auxType || 1);
                        stage.addEffect(aData, `animation_${animIdx ?? 3}`, ax, ay, {
                            scale: HERO_SCALE,
                            z: Number(order) < 0 ? -3 : 25,
                            skin: `card_${cardQuality}`,
                            flip: !tu.playerSide,
                        });
                    });
                    if (hitData && !tu.playerSide) {
                        const [hx, hy] = hitPoint(tu, fxCfg.hitType || 1);
                        stage.addEffect(hitData, `animation_${hitCfg[2] ?? 0}`, hx, hy, {
                            scale: HERO_SCALE,
                            z: 26,
                            flip: !tu.playerSide,
                        });
                    }
                }

                flashScreen(hasEnemyTarget ? 'rgba(96,165,250,.46)' : 'rgba(110,255,160,.34)');
                if (hasEnemyTarget) shake(10);
                const duelDeaths = [];
                for (const g of group) {
                    if (g.type === 'DEATH') duelDeaths.push(g);
                    else applyResult(g);
                }

                // Đợi đúng frame `back` (1.30s) để hiệu ứng Spine kết thúc trọn vẹn rồi mới tắt tối nền và hạ gục đồng loạt
                await Promise.race([backPromise, wait(0.58)]);
                if (darkLayer) {
                    darkLayer.style.opacity = '0';
                    ui.hide(darkLayer);
                }
                if (activeSlotEl) activeSlotEl.classList.remove('cb-duel-slot-active');
                await dieAll(duelDeaths);
                continue;
            }
            // Thần Khí (ARTIFACT_SKILL) — chuẩn 100% Weapon.lua:6,165,198,315 (self.heroScale = 0.6, start = 0.6*150/100 = 0.90, hit = 0.60, Dark = 1)
            const artMatch = actorTag.match(/^ARTIFACT:(\d+)$/);
            const artId = artMatch ? Number(artMatch[1]) : (equippedArtId || 1);
            const artFx = ARTIFACT_FX_TABLE[artId] || ARTIFACT_FX_TABLE[1];
            if (!isDuel && stage && !skip) {
                if (artifactPanelEl) artifactPanelEl.classList.add('cb-sup-casting');
                setDark(true);
                updateArtifactBar(ev.round, true);
                playSfx('artifact');
                showSkillBanner(ev.skillName || 'Thần Khí', {
                    iconUrl: `/classic-game/res/icon/Magic/magic_${artFx.icon}.png`,
                    isPlayer: true,
                });
                const [sData, hData] = await Promise.all([
                    stage.loadData(`seffect_${artFx.start[0]}`, FX_DIR).catch(() => null),
                    stage.loadData(`seffect_${artFx.hit[0]}`, FX_DIR).catch(() => null),
                ]);
                let artImpactFired = false;
                let resolveArtImpact = null;
                const artImpactP = new Promise(r => { resolveArtImpact = r; });
                let artDur = 1.1;
                if (sData && !closed) {
                    const artAnim = `animation_${artFx.start[2]}`;
                    artDur = Math.max(0.8, animDuration(sData, artAnim) || 1.1);
                    // Weapon.lua:165 & 198: StartEffectType=3 (tâm đội hình địch 560,633), scale = 0.6 * StartEffectCorrect / 100 = 0.90
                    stage.addEffect(sData, artAnim, 560, 633, {
                        scale: (WEAPON_HERO_SCALE * (artFx.sc || 150)) / 100,
                        z: Number(artFx.start[1]) < 0 ? -3 : 22,
                        onEvent: (evName) => {
                            const nm = String(evName || '');
                            if (nm.startsWith('shakestart')) shake(+nm.split('_')[1] || 8);
                            if (!artImpactFired && nm.includes('qishou')) {
                                artImpactFired = true;
                                if (resolveArtImpact) resolveArtImpact();
                            }
                        },
                    });
                }
                await Promise.race([artImpactP, wait(Math.min(0.65, artDur * 0.45))]);
                if (hData && !closed) {
                    const seenT = new Set();
                    for (const g of group) {
                        if (g.type === 'DEATH' || !g.targetUnitId || seenT.has(g.targetUnitId)) continue;
                        seenT.add(g.targetUnitId);
                        const tu = units.get(g.targetUnitId);
                        if (!tu) continue;
                        const [hx, hy] = hitPoint(tu, artFx.ht || 1);
                        stage.addEffect(hData, `animation_${artFx.hit[2]}`, hx, hy, {
                            scale: WEAPON_HERO_SCALE,
                            z: Number(artFx.hit[1]) < 0 ? -2 : 24,
                        });
                    }
                }
                flashScreen('rgba(251,191,36,.36)');
                shake(8);
                const artDeaths = [];
                for (const g of group) {
                    if (g.type === 'DEATH') artDeaths.push(g);
                    else applyResult(g);
                }
                await wait(Math.max(0.45, Math.min(0.85, artDur * 0.45)));
                setDark(false);
                if (artifactPanelEl) artifactPanelEl.classList.remove('cb-sup-casting');
                await dieAll(artDeaths);
                continue;
            }
            playSfx(isDuel ? 'dueldisk' : 'artifact');
            flashScreen(isDuel ? 'rgba(96,165,250,.55)' : 'rgba(251,191,36,.58)');
            showSkillBanner(ev.skillName || (isDuel ? 'Duel Disk' : 'Thần Khí'), { isPlayer: true });
            shake(8);
            await wait(0.35);
            const fallbackDeaths = [];
            for (const g of group) {
                if (g.type === 'DEATH') fallbackDeaths.push(g);
                else applyResult(g);
            }
            await wait(0.35);
            await dieAll(fallbackDeaths);
            continue;
        }
        // Tiếp Ứng xuất chiến (SUPPORT:<heartenId>:<icon> — chuẩn 100% Hearten.lua:6,23-65 + Hero.lua:1903 + UIFight.lua:41 + TAB_EffectPerfor[70001..70010]):
        // 1) StartEffect (order >= 0) vẽ trên supUpStage (z-index 18, trên thanh HP z=4 & Thần Khí z=5) kèm nền tối supBackdrop (z=15), giữ đúng thứ tự z (Kikyo 70010 z=15 < 70110 z=16).
        // 2) Tại mốc `faqi`: xóa 4 vạch nộ, tắt nền tối để phe ta/địch sáng rõ rồi nổ HitEffect/AuxEffect; chờ đúng sự kiện `hit_*` mới nhảy chữ/buff; chờ cả `back` và phần dư HitEffect để không cắt cụt Albedo/Emilia/Hancock/Hoshino Ai.
        if (String(ev.actorUnitId || '').startsWith('SUPPORT:')) {
            const group = [ev];
            while (i + 1 < evs.length) {
                const n = evs[i + 1];
                if (n.actorUnitId === ev.actorUnitId && n.skillName === ev.skillName && n.round === ev.round) {
                    group.push(n); i++;
                } else break;
            }
            if (!skip) {
                const parts = String(ev.actorUnitId).split(':');
                const supHeartenId = Number(parts[1] || deployedSupport?.id || 101);
                const supIconId = Math.max(1, Math.min(10, Number(parts[2] || deployedSupport?.icon || 1)));
                const isEnemySup = parts[3] === 'E';
                const supFx = SUPPORT_FX_TABLE[supIconId] || SUPPORT_FX_TABLE[1];
                const upSt = ensureSupportUpStage();
                if (upSt) upSt.speed = stage.speed;
                if (supportHelpEl && !isEnemySup) supportHelpEl.classList.add('cb-sup-casting');
                setSupportDark(true);
                AudioEngine.playSupportVoice(supHeartenId, 6);
                showSkillBanner(ev.skillName || 'Tiếp Ứng', {
                    iconUrl: `/classic-game/res/icon/Support/support_head_${supIconId}.png`,
                    isPlayer: !isEnemySup,
                    durationMs: 1650,
                    aboveSupport: true,
                });
                const [sList, hData, auxList] = await Promise.all([
                    Promise.all(supFx.start.map(([sid, ord]) => {
                        const targetSt = (Number(ord) >= 0 && upSt) ? upSt : stage;
                        return targetSt.loadData(`seffect_${sid}`, FX_DIR).catch(() => null);
                    })),
                    stage.loadData(`seffect_${supFx.hit[0]}`, FX_DIR).catch(() => null),
                    Array.isArray(supFx.aux)
                        ? Promise.all(supFx.aux.map(([aid]) => stage.loadData(`seffect_${aid}`, FX_DIR).catch(() => null)))
                        : Promise.resolve([]),
                ]);
                let faqiFired = false;
                let backFired = false;
                let resolveFaqi = null;
                let resolveBack = null;
                const faqiPromise = new Promise(r => { resolveFaqi = r; });
                const backPromise = new Promise(r => { resolveBack = r; });
                let supDur = 2.0;
                const startScale = (HEARTEN_HERO_SCALE * 1.5 * (supFx.sc || 100)) / 100;
                if (!closed && !skip) {
                    supFx.start.forEach(([, order, animIdx], idx) => {
                        const sd = sList[idx];
                        if (!sd) return;
                        const ordNum = Number(order) || 0;
                        const targetSt = (ordNum >= 0 && upSt) ? upSt : stage;
                        const aName = `animation_${animIdx}`;
                        supDur = Math.max(supDur, animDuration(sd, aName) || 2.0);
                        targetSt.addEffect(sd, aName, 355, 633, {
                            scale: startScale,
                            flip: isEnemySup,
                            z: ordNum < 0 ? ordNum : (10 + ordNum),
                            onEvent: (evName) => {
                                const nm = String(evName || '');
                                if (!faqiFired && nm.includes('faqi')) {
                                    faqiFired = true;
                                    if (resolveFaqi) resolveFaqi();
                                } else if (!backFired && nm.includes('back')) {
                                    backFired = true;
                                    if (resolveBack) resolveBack();
                                }
                            },
                        });
                    });
                }
                // Chờ đúng frame `faqi` của Tiếp Ứng (Emilia 1.93s, Albedo 2.23s, Nezuko 1.10s, Hancock 2.07s, Hoshino Ai 0.93s, Kikyo 1.67s)
                if (!skip && !closed) {
                    await Promise.race([faqiPromise, wait(Math.min(3.2, supDur * 0.88))]);
                }
                if (!isEnemySup) updateSupportAnger(ev.round, true); // Hearten.lua:38-40: xóa sạch 4 vạch nộ ngay tại mốc faqi
                setSupportDark(false); // Mở sáng sân khấu ngay tại mốc faqi để HitEffect nổ rõ nét trên mục tiêu trong lúc Tiếp Ứng mờ dần
                const hitAnimName = `animation_${supFx.hit[2]}`;
                const hitDur = hData ? (animDuration(hData, hitAnimName) || 0.8) : 0.6;
                const rawHitTime = hData ? firstSpineEventTime(hData, hitAnimName, 'hit') : -1;
                const hasDelayedHit = rawHitTime > 0.02;
                let hitFired = false;
                let resolveHit = null;
                const hitPromise = new Promise(r => { resolveHit = r; });
                let spawnedMainHit = false;
                if (!closed && !skip) {
                    const seenT = new Set();
                    for (const g of group) {
                        if (!g.targetUnitId || seenT.has(g.targetUnitId)) continue;
                        seenT.add(g.targetUnitId);
                        const tu = units.get(g.targetUnitId);
                        if (!tu) continue;
                        if (Array.isArray(supFx.aux)) {
                            supFx.aux.forEach(([, aOrder, aIdx], ai) => {
                                const ad = auxList[ai];
                                if (!ad) return;
                                const [ax, ay] = hitPoint(tu, supFx.at || 2);
                                const aOrd = Number(aOrder) || 0;
                                stage.addEffect(ad, `animation_${aIdx}`, ax, ay, {
                                    scale: HEARTEN_HERO_SCALE,
                                    z: aOrd < 0 ? aOrd : (20 + aOrd),
                                });
                            });
                        }
                        if (hData) {
                            const [hx, hy] = hitPoint(tu, supFx.ht || 2);
                            const hOrd = Number(supFx.hit[1]) || 0;
                            const attachHitHook = !spawnedMainHit;
                            spawnedMainHit = true;
                            stage.addEffect(hData, hitAnimName, hx, hy, {
                                scale: HEARTEN_HERO_SCALE,
                                z: hOrd < 0 ? hOrd : (20 + hOrd),
                                onEvent: attachHitHook ? (evName) => {
                                    if (!hitFired && String(evName || '').includes('hit')) {
                                        hitFired = true;
                                        if (resolveHit) resolveHit();
                                    }
                                } : null,
                            });
                        }
                    }
                    // Chờ đúng frame `hit_*` của HitEffect (Emilia 0.33s, Albedo 0.40s, Hancock 0.93s, Hoshino Ai 0.47s...) mới nhảy chữ/buff!
                    if (spawnedMainHit && hasDelayedHit) {
                        await Promise.race([hitPromise, wait(Math.min(1.2, Math.max(rawHitTime + 0.12, hitDur * 0.72)))]);
                    }
                }
                const isOffensiveSup = [103, 105, 106].includes(supHeartenId);
                if (!skip && !closed) {
                    playSfx(isOffensiveSup ? 'hit' : 'buff');
                    if (isOffensiveSup) shake(4);
                }
                for (const g of group) applyResult(g);
                // Chờ cả StartEffect kết thúc (`back`) lẫn phần dư của HitEffect (khắc phục lỗi Albedo bị cắt ở 0.067s sau faqi!)
                if (!skip && !closed) {
                    const hitTailSec = Math.max(0.42, Math.min(0.88, Math.max(0.25, hitDur - Math.max(0, rawHitTime)) * 0.72));
                    await Promise.all([
                        backFired ? Promise.resolve() : Promise.race([backPromise, wait(Math.max(0.35, Math.min(1.4, supDur * 0.45)))]),
                        wait(hitTailSec),
                    ]);
                }
                setSupportDark(false);
                if (supportHelpEl) supportHelpEl.classList.remove('cb-sup-casting');
            } else {
                updateSupportAnger(ev.round, true);
                for (const g of group) applyResult(g);
            }
            continue;
        }
        // Linh Sủng phối hợp (SUPPORT_SPRITE:<heartenId>:<icon>:<star> — chuẩn Hearten.lua:66-72 + UIBigMoveNew.lua + TAB_EffectPerfor[700001..700010]):
        // Trượt tranh toàn thân Linh Sủng bigmove_700001..700010.png (không khung nền vuông, z=35 trên thanh HP) + nổ Spine seffect_70000 đồng bộ đúng `hit_1_1_1` (0.333s)!
        if (String(ev.actorUnitId || '').startsWith('SUPPORT_SPRITE:')) {
            const group = [ev];
            while (i + 1 < evs.length) {
                const n = evs[i + 1];
                if (n.actorUnitId === ev.actorUnitId && n.skillName === ev.skillName && n.round === ev.round) {
                    group.push(n); i++;
                } else break;
            }
            if (!skip) {
                const parts = String(ev.actorUnitId).split(':');
                const supIconId = Math.max(1, Math.min(10, Number(parts[2] || deployedSupport?.icon || 1)));
                const spFx = SUPPORT_SPRITE_FX_TABLE[supIconId] || SUPPORT_SPRITE_FX_TABLE[1];
                setSupportDark(true);
                playSfx('buff');
                showSkillBanner(ev.skillName || 'Linh Sủng Phối Hợp', {
                    iconUrl: `/classic-game/res/icon/Support/support_pet_${supIconId}.png`,
                    isPlayer: true,
                    durationMs: 1200,
                    aboveSupport: true,
                });

                // Cut-in Linh Sủng chuẩn UIBigMoveNew.lua (bigmove_700001..700010.png trong suốt trượt ngang ở z=35)
                let cutInEl = null;
                if (field && !closed) {
                    cutInEl = document.createElement('div');
                    cutInEl.className = 'hvu';
                    cutInEl.style.cssText = 'left:0;bottom:440px;width:720px;height:360px;pointer-events:none;z-index:35;'
                        + 'display:flex;align-items:center;justify-content:center;overflow:visible;'
                        + 'transform:translateX(-720px);opacity:0;transition:transform .24s cubic-bezier(.16,1,.3,1),opacity .2s ease;';
                    const img = document.createElement('img');
                    img.src = `/classic-game/res/icon/BigMove/bigmove_${spFx.bigMove}.png`;
                    img.alt = ev.skillName || 'Linh Sủng';
                    img.style.cssText = 'width:720px;height:348px;object-fit:contain;pointer-events:none;'
                        + 'filter:drop-shadow(0 6px 18px rgba(0,0,0,.62));';
                    cutInEl.appendChild(img);
                    field.appendChild(cutInEl);
                    requestAnimationFrame(() => {
                        if (cutInEl) {
                            cutInEl.style.transform = 'translateX(0px)';
                            cutInEl.style.opacity = '1';
                        }
                    });
                }

                const spHitData = await stage.loadData(`seffect_${spFx.hit[0]}`, FX_DIR).catch(() => null);
                if (!skip && !closed) await wait(0.48);
                if (cutInEl) {
                    cutInEl.style.transform = 'translateX(720px)';
                    cutInEl.style.opacity = '0';
                }
                setSupportDark(false);
                const spAnim = `animation_${spFx.hit[2] ?? 0}`;
                let spHitFired = false;
                let resolveSpHit = null;
                const spHitPromise = new Promise(r => { resolveSpHit = r; });
                let spawnedSpHit = false;
                if (!closed && !skip && spHitData) {
                    const seenT = new Set();
                    for (const g of group) {
                        if (!g.targetUnitId || seenT.has(g.targetUnitId)) continue;
                        seenT.add(g.targetUnitId);
                        const tu = units.get(g.targetUnitId);
                        if (!tu) continue;
                        const [hx, hy] = hitPoint(tu, spFx.ht || 2);
                        const spOrd = Number(spFx.hit[1]) || 0;
                        const attachHook = !spawnedSpHit;
                        spawnedSpHit = true;
                        stage.addEffect(spHitData, spAnim, hx, hy, {
                            scale: HEARTEN_HERO_SCALE,
                            z: spOrd < 0 ? spOrd : (20 + spOrd),
                            onEvent: attachHook ? (evName) => {
                                if (!spHitFired && String(evName || '').includes('hit')) {
                                    spHitFired = true;
                                    if (resolveSpHit) resolveSpHit();
                                }
                            } : null,
                        });
                    }
                    if (spawnedSpHit) {
                        await Promise.race([spHitPromise, wait(0.38)]);
                    }
                }
                for (const g of group) applyResult(g);
                if (!skip && !closed) await wait(0.52);
                if (cutInEl) cutInEl.remove();
                setSupportDark(false);
            } else {
                for (const g of group) applyResult(g);
            }
            continue;
        }
        // Chiêu chủ động gây sát thương (BASIC_ATTACK / ACTIVE_SKILL / ULTIMATE)
        if (ACTION_ANIM[ev.type]) {
            const group = [...pendingSharedDamageEvents, ev];
            pendingSharedDamageEvents.length = 0;
            while (i + 1 < evs.length) {
                const n = evs[i + 1];
                if (isSharedDamageEvent(n) || (n.type === ev.type && n.actorUnitId === ev.actorUnitId) || n.type === 'DEATH') { group.push(n); i++; } else break;
            }
            await performAction(ev, group, ev.type);
            await interTurnPause();
            continue;
        }
        // Chiêu chủ động hỗ trợ / hồi máu / buff (Thor KN3, Mikasa KN1, Rem, Orihime, Madoka...) -> chạy đầy đủ animation & hiệu ứng!
        const supKind = supportCastKind(ev);
        if (supKind) {
            const group = [ev];
            while (i + 1 < evs.length) {
                const n = evs[i + 1];
                if (supportCastKind(n) === supKind && n.actorUnitId === ev.actorUnitId && n.skillName === ev.skillName) {
                    group.push(n); i++;
                } else break;
            }
            await performAction(ev, group, supKind);
            await interTurnPause();
            continue;
        }
        // Một DoT tick cũng là một nguồn sát thương: áp dụng recipient events đồng thời với tick gốc.
        if (ev.type === 'DOT_TICK') {
            const group = [...pendingSharedDamageEvents, ev];
            pendingSharedDamageEvents.length = 0;
            while (i + 1 < evs.length && evs[i + 1].type === 'DEATH') group.push(evs[++i]);
            const dotDeaths = group.filter(g => g.type === 'DEATH');
            for (const g of group) if (g.type !== 'DEATH') applyResult(g);
            await dieAll(dotDeaths);
            await wait(0.35);
            continue;
        }
        // Phản kích nội tại / Truy Kích / Bạo Truy có sát thương lên kẻ địch: di chuyển tới mục tiêu nếu cận chiến, đánh trúng đúng nhịp rồi quay về!
        if (ev.type === 'PASSIVE_TRIGGER') {
            const group = [...pendingSharedDamageEvents, ev];
            pendingSharedDamageEvents.length = 0;
            while (i + 1 < evs.length && evs[i + 1].type === 'DEATH') {
                group.push(evs[++i]);
            }
            const passiveDeaths = group.filter(g => g.type === 'DEATH');
            const actU = units.get(ev.actorUnitId);
            const tgtU = units.get(ev.targetUnitId);
            if (!skip && actU?.actor && !actU.actor.dead && tgtU?.actor && !tgtU.actor.dead
                    && actU.playerSide !== tgtU.playerSide && Number(ev.amount) > 0) {
                const counterPf = actU.perf?.att || fx.basic || {};
                const a = actU.actor;
                const dest = moveDest(counterPf, actU, tgtU, [ev]);
                a.z = 10;
                if (ev.skillName === 'Truy Kích' || ev.skillName === 'Bạo Truy') {
                    floatNum(actU, `${ev.skillName}!`, 'counter');
                }
                if (dest) {
                    const linkgDur = a.data.findAnimation('linkg') ? play(actU, 'linkg', false) : 0;
                    if (linkgDur > 0) await wait(Math.min(0.12, linkgDur));
                    play(actU, a.data.findAnimation('go') ? 'go' : 'move', false);
                    await moveTo(actU, dest[0], dest[1], 0.14);
                }
                let hitFired = false;
                const firePassiveHit = () => {
                    if (hitFired || closed) return;
                    hitFired = true;
                    if (counterPf.hit) {
                        const [hid, hz, hidx] = counterPf.hit;
                        const [hx, hy] = hitPoint(tgtU, counterPf.ht || 1);
                        spawnFx(hid, hidx, hx, hy, {
                            scale: actU.actor.scale || HERO_SCALE,
                            flip: Number(counterPf.sxa) === 1 ? !actU.playerSide : false,
                            z: hz < 0 ? hz : 15,
                        });
                    }
                    for (const g of group) if (g.type !== 'DEATH') applyResult(g);
                };
                const hasCastEvents = animHasEventPrefix(a.data, 'att', /^(faqi|chufa)/);
                actU.onEvent = (name) => {
                    if (name.startsWith('shakestart')) { shake(+name.split('_')[1]); return; }
                    if (/^(faqi|chufa)/.test(name)) firePassiveHit();
                };
                const swingDur = play(actU, 'att', false) || 0.45;
                AudioEngine.playSkillCastAudio({
                    heroId: actU.heroId,
                    modelId: actU.model,
                    templateCode: actU.templateCode,
                    perforId: counterPf.pid,
                    actionKind: 'BASIC_ATTACK',
                    isFirstStage: true,
                    speed: stage.speed,
                    expectedDurationSec: swingDur,
                });
                if (!hasCastEvents) {
                    const preWait = Math.min(0.22, swingDur * 0.4);
                    await wait(preWait);
                    firePassiveHit();
                    await wait(Math.max(0.12, swingDur - preWait));
                } else {
                    await wait(Math.min(0.65, Math.max(0.28, swingDur)));
                    firePassiveHit();
                }
                actU.onEvent = null;
                if (dest && !skip && !closed && !a.dead) {
                    play(actU, a.data.findAnimation('back') ? 'back' : 'move', false);
                    await moveTo(actU, a.homeX, a.homeY, 0.14);
                    const linkbDur = a.data.findAnimation('linkb') ? play(actU, 'linkb', true) : 0;
                    if (linkbDur > 0) await wait(Math.min(0.12, linkbDur));
                    else play(actU, 'holdon', true);
                } else if (!a.dead) {
                    play(actU, 'holdon', true);
                }
                a.z = 0;
                await dieAll(passiveDeaths);
                continue;
            }
            for (const g of group) if (g.type !== 'DEATH') applyResult(g);
            await dieAll(passiveDeaths);
            await wait(0.35);
            continue;
        }
        // Gom nhóm các sự kiện hồi máu đồng loạt từ kỹ năng lai/bị động (vd Orihime KN1, Rei KN1, Kaguya KN4) để bật hiệu ứng hồi máu cùng 1 lúc
        if (ev.type === 'HEAL') {
            const healGroup = [ev];
            while (i + 1 < evs.length) {
                const n = evs[i + 1];
                if (n.type === 'HEAL' && n.actorUnitId === ev.actorUnitId && n.skillName === ev.skillName && !supportCastKind(n)) {
                    healGroup.push(n); i++;
                } else break;
            }
            healGroup.forEach(h => applyResult(h, { showHealFx: true }));
            await wait(0.32);
            continue;
        }
        // bị động / sát thương theo lượt / choáng...
        applyResult(ev);
        await wait(ev.type === 'DOT_TICK' || ev.type === 'PASSIVE_TRIGGER' ? 0.35 : 0.25);
    }

    if (closed) return;
    // kết quả: tướng thắng múa, phát win.ogg / lose.ogg thật của APK + thoại MVP khi thắng
    AudioEngine.stopCombatAudio();
    playSfx(report.victory ? 'win' : 'lose');
    if (report.victory) {
        const mineForVo = [...units.values()].filter(u => u.playerSide);
        const mvpVo = mineForVo.sort((p, q) => (dealt.get(q.unitId) || 0) - (dealt.get(p.unitId) || 0))[0];
        if (mvpVo) {
            setTimeout(() => {
                if (!closed) AudioEngine.playHeroVoice(mvpVo.heroId || mvpVo.model);
            }, 520);
        }
    }
    units.forEach(u => { if (u.actor && !u.actor.dead && u.playerSide === report.victory) play(u, 'win', true); });
    skip = false;
    await sleep(900);
    if (closed) return;
    await showResult();

    /** Popup Thống Kê Sát Thương / Trị Liệu chuẩn UIFightData.lua (UIFightData.csb) */
    async function openBattleStatsModal() {
        if (openStatsUi) { openStatsUi.close(); openStatsUi = null; }
        const [dUi, itemHeroLayout] = await Promise.all([
            openHvbvScreen('UIFightData', {
                zIndex: 1530,
                onClose: () => { if (openStatsUi === dUi) openStatsUi = null; },
            }),
            loadLayout('ItemHero').catch(() => null),
        ]);
        openStatsUi = dUi;
        ['Panel_item_left', 'Panel_item_right'].forEach(n => dUi.hide(n));
        const t1 = dUi.el('Text_title_1');
        if (t1) { t1.textContent = 'SỐ LIỆU CHIẾN ĐẤU'; t1.style.left = '90px'; t1.style.width = '300px'; t1.style.justifyContent = 'flex-start'; t1.style.fontSize = '24px'; }
        const leftCamp = dUi.el('Text_def_camp');
        if (leftCamp) { leftCamp.textContent = opts.playerName || 'Phe Ta'; leftCamp.style.width = '240px'; leftCamp.style.left = '48px'; leftCamp.style.justifyContent = 'flex-start'; }
        const rightCamp = dUi.el('Text_atk_camp');
        if (rightCamp) { rightCamp.textContent = opts.enemyName || report.stageTitle || 'Phe Địch'; rightCamp.style.width = '240px'; rightCamp.style.left = '430px'; rightCamp.style.justifyContent = 'flex-end'; }

        const vidBtn = dUi.el('Button_video');
        if (vidBtn) dUi.click(vidBtn, () => { dUi.close(); replay(); });

        // Tổng hợp Sát thương & Trị liệu từ report.events cho toàn bộ 2 phe + Thần Khí / Duel Disk / Tiếp Ứng
        const dmgMap = new Map();
        const healMap = new Map();
        const DMG_EVS = new Set(['BASIC_ATTACK', 'ACTIVE_SKILL', 'ULTIMATE', 'DOT_TICK', 'PASSIVE_TRIGGER', 'ARTIFACT_SKILL', 'DUEL_DISK_SKILL']);
        let artDmg = 0;
        let artHeal = 0;
        let duelDmg = 0;
        let duelHeal = 0;
        let supHeal = 0;
        for (const ev of (report.events || [])) {
            const amt = Number(ev?.amount) || 0;
            if (amt <= 0) continue;
            const actId = String(ev.actorUnitId || '');
            const actU = ev.actorUnitId ? units.get(ev.actorUnitId) : null;
            const tgtU = ev.targetUnitId ? units.get(ev.targetUnitId) : null;
            if (ev.type === 'HEAL') {
                if (actId.startsWith('SUPPORT:')) supHeal += amt;
                else if (actU) healMap.set(actU.unitId, (healMap.get(actU.unitId) || 0) + amt);
            } else if (ev.type === 'ARTIFACT_SKILL' || actId.startsWith('ARTIFACT:')) {
                if (tgtU && !tgtU.playerSide) artDmg += amt;
                else if (tgtU && tgtU.playerSide) artHeal += amt;
            } else if (ev.type === 'DUEL_DISK_SKILL' || actId.startsWith('DUEL:') || actId.startsWith('DUEL_CARD:')) {
                if (tgtU && !tgtU.playerSide) duelDmg += amt;
                else if (tgtU && tgtU.playerSide) duelHeal += amt;
            } else if (DMG_EVS.has(ev.type) && actU && tgtU && actU.playerSide !== tgtU.playerSide) {
                dmgMap.set(actU.unitId, (dmgMap.get(actU.unitId) || 0) + amt);
            }
        }
        const buildEntries = (isPlayer) => {
            const rows = [...units.values()].filter(u => u.playerSide === isPlayer).map(u => ({
                id: u.unitId,
                name: u.name,
                level: u.level || 1,
                faction: u.faction,
                rarity: u.rarity,
                icon: (u.portraitModelKey || u.modelKey) ? `/classic-game/res/icon/HeroHead/herohead_${u.portraitModelKey || u.modelKey}.png` : '/classic-game/res/icon/HeroHead/herohead_0.png',
                damage: dmgMap.get(u.unitId) || 0,
                heal: healMap.get(u.unitId) || 0,
                isHero: true,
            }));
            if (isPlayer && (artDmg > 0 || artHeal > 0)) {
                rows.push({
                    id: 'ARTIFACT', name: equippedArtifact?.name || 'Thần Khí', level: equippedArtifact?.level || 1,
                    icon: `/classic-game/res/icon/Magic/magic_${equippedArtifact?.icon || 60001}.png`,
                    damage: artDmg, heal: artHeal, isHero: false,
                });
            }
            if (isPlayer && (duelDmg > 0 || duelHeal > 0)) {
                rows.push({
                    id: 'DUELDISK', name: 'Duel Disk', level: duelOverview?.level || 1,
                    icon: '/classic-game/res/icon/Item/item_1710100.png',
                    damage: duelDmg, heal: duelHeal, isHero: false,
                });
            }
            if (isPlayer && supHeal > 0) {
                rows.push({
                    id: 'SUPPORT', name: deployedSupport?.name || 'Tiếp Ứng', level: deployedSupport?.lv || 1,
                    icon: `/classic-game/res/icon/Support/support_head_${deployedSupport?.icon || 1}.png`,
                    damage: 0, heal: supHeal, isHero: false,
                });
            }
            return rows;
        };
        const leftRows = buildEntries(true);
        const rightRows = buildEntries(false);
        let metric = 'damage';

        const btnDmg = dUi.el('Button_treatment');
        const btnHeal = dUi.el('Button_now');
        const drawStats = () => {
            const isDmg = metric === 'damage';
            if (btnDmg) {
                const tx = btnDmg.querySelector('[data-n="Text_treatment"]');
                if (tx) { tx.textContent = 'Sát Thương'; tx.style.width = '126px'; tx.style.left = '6px'; tx.style.justifyContent = 'center'; tx.style.fontSize = '18px'; tx.style.color = isDmg ? '#ffe873' : '#e5d9c3'; }
                btnDmg.style.filter = isDmg ? 'brightness(1.22)' : 'brightness(.78)';
            }
            if (btnHeal) {
                const tx = btnHeal.querySelector('[data-n="Text_btn"]');
                if (tx) { tx.textContent = 'Trị Liệu'; tx.style.width = '126px'; tx.style.left = '6px'; tx.style.justifyContent = 'center'; tx.style.fontSize = '18px'; tx.style.color = !isDmg ? '#ffe873' : '#e5d9c3'; }
                btnHeal.style.filter = !isDmg ? 'brightness(1.22)' : 'brightness(.78)';
            }
            const maxVal = Math.max(1, ...[...leftRows, ...rightRows].map(r => r[metric] || 0));
            const renderCol = (listName, tplName, items, isLeft) => {
                const list = dUi.el(listName);
                const tpl = dUi.el(tplName);
                if (!list || !tpl) return;
                list.innerHTML = '';
                list.style.display = 'flex';
                list.style.flexDirection = 'column';
                list.style.gap = '6px';
                list.style.overflowY = 'auto';
                const sorted = [...items].sort((a, b) => (b[metric] || 0) - (a[metric] || 0));
                const topVal = sorted[0]?.[metric] || 0;
                sorted.forEach((it, idx) => {
                    const val = it[metric] || 0;
                    const row = tpl.cloneNode(true);
                    row.classList.remove('hvu-hide');
                    row.style.position = 'relative';
                    row.style.left = '0px';
                    row.style.bottom = '0px';
                    row.style.width = '280px';
                    row.style.height = '116px';
                    const headHost = row.querySelector(isLeft ? '[data-n="Panel_23"]' : '[data-n="Panel_23_0"]');
                    if (headHost) {
                        const cell = (it.isHero && itemHeroLayout)
                            ? heroItemCell(itemHeroLayout, {
                                icon: it.icon, quality: it.rarity === 'SSR' || it.rarity === 'UR' ? 5 : 4,
                                raceTex: FACTION_RACE_TEX[it.faction], level: it.level, stars: it.rarity === 'SSR' || it.rarity === 'UR' ? 5 : 4, size: 88,
                            })
                            : itemCell({ icon: it.icon, quality: 5, lv: `Lv.${it.level}`, size: 88 });
                        mountItem(headHost, cell);
                    }
                    const bar = row.querySelector('[data-n="LoadingBar_treat"]');
                    if (bar) {
                        const pct = Math.max(0, Math.min(100, Math.round((val * 100) / maxVal)));
                        bar.style.width = `${Math.round(88 * pct / 100)}px`;
                        bar.style.backgroundImage = `url('/classic-game/res/icon/UIFight/${isDmg ? 'hp_loadingbar_m.png' : 'hp_loadingbar.png'}')`;
                    }
                    const num = row.querySelector('[data-n="Text_treat_num"]');
                    if (num) {
                        num.textContent = Number(val).toLocaleString('vi-VN');
                        num.style.width = '118px';
                        num.style.left = isLeft ? '144px' : '18px';
                        num.style.fontSize = '18px';
                        num.style.color = '#4a2204';
                        num.style.justifyContent = isLeft ? 'flex-start' : 'flex-end';
                        num.style.textShadow = 'none';
                    }
                    const mvpImg = row.querySelector('[data-n="Image_mvp"]');
                    if (mvpImg) mvpImg.classList.toggle('hvu-hide', !(idx === 0 && topVal > 0));
                    const resImg = row.querySelector('[data-n="Image_result"]');
                    if (resImg) resImg.classList.add('hvu-hide');
                    list.appendChild(row);
                });
            };
            // Lưu ý UIFightData.json: ListView_atk nằm bên trái (x=43.2), ListView_def nằm bên phải (x=393.5)
            renderCol('ListView_atk', 'Panel_item_left', leftRows, true);
            renderCol('ListView_def', 'Panel_item_right', rightRows, false);
        };
        if (btnDmg) dUi.click(btnDmg, () => { metric = 'damage'; drawStats(); });
        if (btnHeal) dUi.click(btnHeal, () => { metric = 'heal'; drawStats(); });
        drawStats();
    }

    async function showResult() {
        closeBuffPopups();
        // Ẩn toàn bộ HUD trận đánh (5/15, Bỏ qua...) để không bị lọt phía sau UIWin/UILose
        if (ui?.root) ui.root.style.display = 'none';
        overlay.style.display = 'none';
        if (report.victory && typeof opts.customWin === 'function') {
            await opts.customWin(close);
            return;
        }
        const end = document.createElement('div');
        end.className = 'cb-end';
        root.appendChild(end);
        let r = null;
        try {
            r = await mountHvbvScreen(report.victory ? 'UIWin' : 'UILose', end);
        } catch {
            r = null;
        }
        if (!r) { // chưa có bố cục: màn chữ đơn giản
            end.innerHTML = `<div class="cb-result${report.victory ? '' : ' lose'}"><div>${report.victory ? 'THẮNG' : 'THUA'}`
                + `<small>${report.totalRounds} hiệp • chạm để thoát</small></div></div>`;
            end.onclick = close;
            return;
        }
        r.hide('Panel_goods');
        r.hide('Text_close_time');
        // Bật nút Số Liệu (Button_data -> UIFightData.csb) chuẩn UIWin.lua:120 & UILose.lua:20
        r.show('Button_data');
        const td = r.el('Text_data');
        if (td) r.text(td, 'Số liệu');
        r.click('Button_data', () => openBattleStatsModal());
        r.text('Text_fight_fun', `Trận: ${report.stageTitle || ''} • ${report.totalRounds} hiệp`);
        r.text('Text_sure', 'Xác nhận');
        r.click('Button_sure', close);

        // Hiệu ứng Spine gốc uieffect_7 (CHIẾN THẮNG animation_2 / THẤT BẠI animation_3) & uieffect_17 (MVP) — hold=true giữ nguyên frame cuối như Cocos2d-x gốc
        resultSpine = createUiSpineOverlay(r.root, 14);
        if (resultSpine) {
            resultSpine.play(7, 360, 825, { anim: report.victory ? 'animation_2' : 'animation_3', loop: false, hold: true, scale: 1.0, z: 10 });
            if (report.victory) {
                resultSpine.play(17, 158, 1102, { anim: 'animation', loop: false, hold: true, scale: 0.92, z: 12 });
            }
        }

        if (report.victory) {
            r.hide('Text_fightend');
            r.hide('Text_next_limit');
            r.hide('Panel_exp');
            r.text('Text_des', opts.isReplay ? 'Phát lại trận đấu' : 'Phần thưởng');
            r.text('Text_next', opts.isReplay ? 'Xem lại' : (opts.nextLabel || 'Đánh lại'));
            r.click('Button_next', () => replay());
            // MVP: tổng hợp sát thương trực tiếp từ report.events để luôn chính xác kể cả khi bỏ qua hoặc kết liễu bằng Duel Disk/Thần Khí
            const dmgByUnit = new Map(dealt);
            const DMG_TYPES = new Set(['BASIC_ATTACK', 'ACTIVE_SKILL', 'ULTIMATE', 'DOT_TICK', 'PASSIVE_TRIGGER']);
            const computed = new Map();
            let supportDmg = 0;
            for (const ev of (report.events || [])) {
                if (!ev || !(Number(ev.amount) > 0)) continue;
                const targetU = ev.targetUnitId ? units.get(ev.targetUnitId) : null;
                const actorU = ev.actorUnitId ? units.get(ev.actorUnitId) : null;
                if (ev.actorUnitId && DMG_TYPES.has(ev.type) && actorU?.playerSide && (!targetU || !targetU.playerSide)) {
                    computed.set(ev.actorUnitId, (computed.get(ev.actorUnitId) || 0) + Number(ev.amount));
                } else if ((!actorU || actorU.playerSide) && targetU && !targetU.playerSide
                        && (ev.type === 'DUEL_DISK_SKILL' || ev.type === 'ARTIFACT_SKILL'
                            || ev.type === 'DUEL_MONSTER' || ev.type === 'ARTIFACT' || ev.type === 'SUPPORT')) {
                    supportDmg += Number(ev.amount);
                }
            }
            for (const [uid, v] of computed.entries()) {
                if (v > (dmgByUnit.get(uid) || 0)) dmgByUnit.set(uid, v);
            }
            const mine = [...units.values()].filter(u => u.playerSide);
            const heroTotal = mine.reduce((a, u) => a + (dmgByUnit.get(u.unitId) || 0), 0);
            const total = heroTotal || supportDmg || 1;
            const mvp = mine.sort((p, q) => (dmgByUnit.get(q.unitId) || 0) - (dmgByUnit.get(p.unitId) || 0))[0];
            if (mvp) {
                const rawDmg = dmgByUnit.get(mvp.unitId) || 0;
                const shownDmg = rawDmg > 0 ? rawDmg : supportDmg;
                const pct = shownDmg > 0 ? Math.min(100, Math.round((shownDmg * 100) / total)) : 0;
                r.text('Text_hero_mvp', mvp.name);
                r.text('Text_mvp_des', rawDmg > 0 ? 'Tổng sát thương' : (supportDmg > 0 ? 'Duel Disk / Thần Khí' : 'Tổng sát thương'));
                r.text('Text_mvp_fight_num', `${shownDmg.toLocaleString('vi-VN')} (${pct}%)`);
                const art = r.el('Image_hero_mvp');
                if (art && (mvp.portraitModelKey || mvp.model)) {
                    const mvpKey = mvp.portraitModelKey || mvp.model.replace('sanim_', '');
                    art.style.backgroundImage = `url('${MVP_DIR}heromvp_${mvpKey}.png')`;
                    // bố cục gốc để ảnh MVP trong suốt rồi chạy hiệu ứng hiện dần
                    art.style.transition = 'opacity .5s, translate .5s';
                    art.style.translate = '-40px 0';
                    requestAnimationFrame(() => { art.style.opacity = '1'; art.style.translate = '0 0'; });
                }
            }
            // Phần thưởng bằng ô itemCell chuẩn khung phẩm chất TAB_Item bên trong ListView_reward (UIWin.lua:197)
            const rwList = r.el('ListView_reward');
            const rw = report.rewards || {};
            const rewardCards = [];
            if (Array.isArray(report.originalAward)) {
                report.originalAward.forEach(a => {
                    const ic = Number(a.icon) || Number(a.itemId) || 8001;
                    const src = (ic >= 100000 && ic <= 999999)
                        ? `/classic-game/res/icon/HeroHead/herohead_${ic}.png`
                        : `/classic-game/res/icon/Item/item_${ic}.png`;
                    rewardCards.push({ icon: src, quality: Number(a.quality) || 4, count: a.count, title: a.name || '' });
                });
            } else {
                const curItems = [
                    [8001, 4, rw.gold, 'Vàng'],
                    [8005, 4, rw.heroExp, 'EXP Anh Hùng'],
                    [1001, 4, rw.breakthroughStones, 'Đá Tiến Bậc'],
                    [8002, 5, rw.gems, 'Kim Cương'],
                    [1003, 5, rw.summonTickets, 'Vé Triệu Hồi'],
                ].filter(([, , v]) => Number(v) > 0);
                curItems.forEach(([ic, q, count, title]) => {
                    rewardCards.push({ icon: `/classic-game/res/icon/Item/item_${ic}.png`, quality: q, count, title });
                });
            }
            if (rwList) {
                rwList.innerHTML = '';
                rwList.style.display = 'flex';
                rwList.style.flexDirection = 'row';
                rwList.style.flexWrap = 'wrap';
                rwList.style.justifyContent = 'center';
                rwList.style.alignContent = 'center';
                rwList.style.gap = '14px';
                if (rewardCards.length) {
                    rewardCards.forEach(rc => {
                        const cell = itemCell({ icon: rc.icon, quality: rc.quality, count: rc.count, size: 92 });
                        cell.style.position = 'relative';
                        if (rc.title) cell.title = rc.title;
                        rwList.appendChild(cell);
                    });
                } else {
                    const empty = document.createElement('div');
                    empty.style.cssText = 'font:700 20px HVBV-UTM,sans-serif;color:#e7d5b5;text-align:center;padding:24px';
                    empty.textContent = opts.isReplay ? 'Phát lại trận đấu' : 'Không có phần thưởng thêm';
                    rwList.appendChild(empty);
                }
            }
        } else {
            r.text('Text_des_1', 'Thất bại, đừng nản lòng!');
            r.text('Text_des_2', 'Có thể tăng sức mạnh bằng các cách sau');
            const FUN_TARGETS = [
                ['Triệu hồi', 'summon'],
                ['Bồi dưỡng', 'heroes'],
                ['Trang bị', 'forge'],
                ['Thần khí', 'magic'],
            ];
            FUN_TARGETS.forEach(([label, target], i) => {
                const b = r.el(`Button_fun_${i + 1}`);
                const tx = b && b.querySelector('[data-n="Text_btn"]');
                if (tx) r.text(tx, label);
                if (b) r.click(b, () => {
                    close();
                    if (battleNavigator) battleNavigator(target);
                });
            });
            r.show('Button_back');
            r.text('Text_back', 'Mạnh hơn');
            r.click('Button_back', () => {
                close();
                if (battleNavigator) battleNavigator('stronger');
            });
            r.hide('Panel_challage');
            if (opts.isReplay || typeof opts.onReplay === 'function') {
                r.show('Button_again');
                const agTxt = r.el('Button_again')?.querySelector('[data-n^="Text_"]');
                if (agTxt) r.text(agTxt, opts.isReplay ? 'Xem lại' : (opts.nextLabel || 'Đánh lại'));
                r.click('Button_again', () => replay());
            } else {
                r.hide('Button_again');
            }
            r.hide('Panel_hp');
        }
    }

    function replay() {
        const again = opts.onReplay;
        const host = opts.host;
        closed = true;
        if (onAudioSettingsSync) {
            document.removeEventListener('classic:audio-settings', onAudioSettingsSync);
            onAudioSettingsSync = null;
        }
        AudioEngine.stopCombatAudio();
        closeBuffPopups();
        if (bigMoveDownOverlay) { bigMoveDownOverlay.dispose(); bigMoveDownOverlay = null; }
        if (bigMoveUpOverlay) { bigMoveUpOverlay.dispose(); bigMoveUpOverlay = null; }
        if (resultSpine) { resultSpine.dispose(); resultSpine = null; }
        stage.dispose();
        root.remove();
        restoreOverlays();
        if (typeof again === 'function') again();
        else playBattle(report, { ...opts, host, _replaying: true });
    }
}

/**
 * Mở bảng Thống Kê Sát Thương / Trị Liệu (UIFightData.csb) trực tiếp từ BattleReportDto
 * mà không cần đang chạy màn UIFight (dùng cho nút Button_data trên UIVideo / UIChat).
 */
export async function openBattleStatsModalFromReport(report, opts = {}) {
    if (!report) return null;
    const [dUi, itemHeroLayout] = await Promise.all([
        openHvbvScreen('UIFightData', { zIndex: 1530 }),
        loadLayout('ItemHero').catch(() => null),
    ]);
    ['Panel_item_left', 'Panel_item_right'].forEach(n => dUi.hide(n));
    const t1 = dUi.el('Text_title_1');
    if (t1) {
        t1.textContent = 'SỐ LIỆU CHIẾN ĐẤU';
        t1.style.left = '90px';
        t1.style.width = '300px';
        t1.style.justifyContent = 'flex-start';
        t1.style.fontSize = '24px';
    }
    const leftCamp = dUi.el('Text_def_camp');
    if (leftCamp) {
        leftCamp.textContent = opts.playerName || 'Phe Ta';
        leftCamp.style.width = '240px';
        leftCamp.style.left = '48px';
        leftCamp.style.justifyContent = 'flex-start';
    }
    const rightCamp = dUi.el('Text_atk_camp');
    if (rightCamp) {
        rightCamp.textContent = opts.enemyName || report.stageTitle || 'Phe Địch';
        rightCamp.style.width = '240px';
        rightCamp.style.left = '430px';
        rightCamp.style.justifyContent = 'flex-end';
    }

    const vidBtn = dUi.el('Button_video');
    if (vidBtn) {
        if (typeof opts.onReplay === 'function') {
            dUi.click(vidBtn, () => { dUi.close(); opts.onReplay(); });
        } else {
            vidBtn.classList.add('hvu-hide');
        }
    }

    const units = new Map();
    for (const u of (report.initialUnits || [])) {
        if (!u) continue;
        const m = String(u.assetKey || u.templateCode || '').match(/(\d{4,7})/);
        units.set(u.unitId, { ...u, modelKey: m ? m[1] : null });
    }
    const dmgMap = new Map();
    const healMap = new Map();
    const DMG_EVS = new Set(['BASIC_ATTACK', 'ACTIVE_SKILL', 'ULTIMATE', 'DOT_TICK', 'PASSIVE_TRIGGER', 'ARTIFACT_SKILL', 'DUEL_DISK_SKILL']);
    let artDmg = 0; let artHeal = 0; let duelDmg = 0; let duelHeal = 0; let supHeal = 0;
    for (const ev of (report.events || [])) {
        const amt = Number(ev?.amount) || 0;
        if (amt <= 0) continue;
        const actId = String(ev.actorUnitId || '');
        const actU = ev.actorUnitId ? units.get(ev.actorUnitId) : null;
        const tgtU = ev.targetUnitId ? units.get(ev.targetUnitId) : null;
        if (ev.type === 'HEAL') {
            if (actId.startsWith('SUPPORT:')) supHeal += amt;
            else if (actU) healMap.set(actU.unitId, (healMap.get(actU.unitId) || 0) + amt);
        } else if (ev.type === 'ARTIFACT_SKILL' || actId.startsWith('ARTIFACT:')) {
            if (tgtU && !tgtU.playerSide) artDmg += amt;
            else if (tgtU && tgtU.playerSide) artHeal += amt;
        } else if (ev.type === 'DUEL_DISK_SKILL' || actId.startsWith('DUEL:') || actId.startsWith('DUEL_CARD:')) {
            if (tgtU && !tgtU.playerSide) duelDmg += amt;
            else if (tgtU && tgtU.playerSide) duelHeal += amt;
        } else if (DMG_EVS.has(ev.type) && actU && tgtU && actU.playerSide !== tgtU.playerSide) {
            dmgMap.set(actU.unitId, (dmgMap.get(actU.unitId) || 0) + amt);
        }
    }
    const buildEntries = (isPlayer) => {
        const rows = [...units.values()].filter(u => u.playerSide === isPlayer).map(u => ({
            id: u.unitId,
            name: u.name,
            level: u.level || 1,
            faction: u.faction,
            rarity: u.rarity,
            icon: u.modelKey ? `/classic-game/res/icon/HeroHead/herohead_${u.modelKey}.png` : '/classic-game/res/icon/HeroHead/herohead_0.png',
            damage: dmgMap.get(u.unitId) || 0,
            heal: healMap.get(u.unitId) || 0,
            isHero: true,
        }));
        if (isPlayer && (artDmg > 0 || artHeal > 0)) {
            rows.push({ id: 'ARTIFACT', name: 'Thần Khí', level: 1, icon: '/classic-game/res/icon/Magic/magic_60001.png', damage: artDmg, heal: artHeal, isHero: false });
        }
        if (isPlayer && (duelDmg > 0 || duelHeal > 0)) {
            rows.push({ id: 'DUELDISK', name: 'Duel Disk', level: 1, icon: '/classic-game/res/icon/Item/item_1710100.png', damage: duelDmg, heal: duelHeal, isHero: false });
        }
        if (isPlayer && supHeal > 0) {
            rows.push({ id: 'SUPPORT', name: 'Tiếp Ứng', level: 1, icon: '/classic-game/res/icon/Support/support_head_1.png', damage: 0, heal: supHeal, isHero: false });
        }
        return rows;
    };
    const leftRows = buildEntries(true);
    const rightRows = buildEntries(false);
    let metric = 'damage';

    const btnDmg = dUi.el('Button_treatment');
    const btnHeal = dUi.el('Button_now');
    const drawStats = () => {
        const isDmg = metric === 'damage';
        if (btnDmg) {
            const tx = btnDmg.querySelector('[data-n="Text_treatment"]');
            if (tx) { tx.textContent = 'Sát Thương'; tx.style.width = '126px'; tx.style.left = '6px'; tx.style.justifyContent = 'center'; tx.style.fontSize = '18px'; tx.style.color = isDmg ? '#ffe873' : '#e5d9c3'; }
            btnDmg.style.filter = isDmg ? 'brightness(1.22)' : 'brightness(.78)';
        }
        if (btnHeal) {
            const tx = btnHeal.querySelector('[data-n="Text_btn"]');
            if (tx) { tx.textContent = 'Trị Liệu'; tx.style.width = '126px'; tx.style.left = '6px'; tx.style.justifyContent = 'center'; tx.style.fontSize = '18px'; tx.style.color = !isDmg ? '#ffe873' : '#e5d9c3'; }
            btnHeal.style.filter = !isDmg ? 'brightness(1.22)' : 'brightness(.78)';
        }
        const maxVal = Math.max(1, ...[...leftRows, ...rightRows].map(r => r[metric] || 0));
        const renderCol = (listName, tplName, items, isLeft) => {
            const list = dUi.el(listName);
            const tpl = dUi.el(tplName);
            if (!list || !tpl) return;
            list.innerHTML = '';
            list.style.display = 'flex';
            list.style.flexDirection = 'column';
            list.style.gap = '6px';
            list.style.overflowY = 'auto';
            const sorted = [...items].sort((a, b) => (b[metric] || 0) - (a[metric] || 0));
            const topVal = sorted[0]?.[metric] || 0;
            sorted.forEach((it, idx) => {
                const val = it[metric] || 0;
                const row = tpl.cloneNode(true);
                row.classList.remove('hvu-hide');
                row.style.position = 'relative';
                row.style.left = '0px';
                row.style.bottom = '0px';
                row.style.width = '280px';
                row.style.height = '116px';
                const headHost = row.querySelector(isLeft ? '[data-n="Panel_23"]' : '[data-n="Panel_23_0"]');
                if (headHost) {
                    const cell = (it.isHero && itemHeroLayout)
                        ? heroItemCell(itemHeroLayout, {
                            icon: it.icon, quality: it.rarity === 'SSR' || it.rarity === 'UR' ? 5 : 4,
                            raceTex: FACTION_RACE_TEX[it.faction], level: it.level, stars: it.rarity === 'SSR' || it.rarity === 'UR' ? 5 : 4, size: 88,
                        })
                        : itemCell({ icon: it.icon, quality: 5, lv: `Lv.${it.level}`, size: 88 });
                    mountItem(headHost, cell);
                }
                const bar = row.querySelector('[data-n="LoadingBar_treat"]');
                if (bar) {
                    const pct = Math.max(0, Math.min(100, Math.round((val * 100) / maxVal)));
                    bar.style.width = `${Math.round(88 * pct / 100)}px`;
                    bar.style.backgroundImage = `url('/classic-game/res/icon/UIFight/${isDmg ? 'hp_loadingbar_m.png' : 'hp_loadingbar.png'}')`;
                }
                const num = row.querySelector('[data-n="Text_treat_num"]');
                if (num) {
                    num.textContent = Number(val).toLocaleString('vi-VN');
                    num.style.width = '118px';
                    num.style.left = isLeft ? '144px' : '18px';
                    num.style.fontSize = '18px';
                    num.style.color = '#4a2204';
                    num.style.justifyContent = isLeft ? 'flex-start' : 'flex-end';
                    num.style.textShadow = 'none';
                }
                const mvpImg = row.querySelector('[data-n="Image_mvp"]');
                if (mvpImg) mvpImg.classList.toggle('hvu-hide', !(idx === 0 && topVal > 0));
                const resImg = row.querySelector('[data-n="Image_result"]');
                if (resImg) resImg.classList.add('hvu-hide');
                list.appendChild(row);
            });
        };
        renderCol('ListView_atk', 'Panel_item_left', leftRows, true);
        renderCol('ListView_def', 'Panel_item_right', rightRows, false);
    };
    if (btnDmg) dUi.click(btnDmg, () => { metric = 'damage'; drawStats(); });
    if (btnHeal) dUi.click(btnHeal, () => { metric = 'heal'; drawStats(); });
    drawStats();
    return dUi;
}
