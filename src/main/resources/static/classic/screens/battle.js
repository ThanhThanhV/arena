// Classic — màn trận đánh gốc (UIFight) phát lại BattleReport của backend bằng Spine 3.5 tướng gốc.
// Bố cục ô đứng: Panel_hero_1..18 của UIFight.csb (1–9 phe mình, 10–18 phe địch; 1–3 hàng đầu, trên → dưới).
// Thời điểm trúng đòn: sự kiện Spine "faqi_*" / "chufa_*" trong động tác (như Hero.lua gốc), không có thì 50%.
/* global spine */

import { heroItemCell, itemCell, loadLayout, mountHvbvScreen, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
const ROLE_FALLBACK_MODEL = { TANK: 'sanim_131011', DPS: 'sanim_112021', CONTROL: 'sanim_221011', SUPPORT: 'sanim_144041' };
import { packIcon } from '../engine/icon-pack.js';
import {
    BUFF_FX_DIR, FX_DIR, GAME, HERO_SCALE, SpineStage, createUiSpineOverlay, loadEffects, openStageSession, parkBattleStage, suspendLiveStages,
    takeBattleStage, trimBattleStage,
} from '../engine/spine-stage.js';
import { AudioEngine, playSupportVoice } from '../engine/audio.js';
import { LOW_GFX, animateFor, canvasRatio, nextFrame, noteBattleOpen } from '../engine/perf.js';
import { GameApi } from '../core/api.js';
import { openBattleLoading } from './battle-loading.js';
import { loadInOrder, perfEffectIds, planBattleEffects, rememberTeam, unitProfile } from './battle-preload.js';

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
// Ảo Hóa (TAB_ArtifactTrans.EffectPerfor): mid = nổ giữa màn hình (StartEffectType 8), fixed = không lật theo phe (Start_Flip 0),
// more = lớp hiệu ứng thứ hai, scene = u_SceneEffectId. Không có hit thì sát thương nổ theo mốc của hiệu ứng chính.
const ARTIFACT_SKIN_FX_TABLE = {
    60006: { icon: 60006, sc: 150, ht: 1, start: [60006, 5, 0] },
    60007: { icon: 60007, sc: 150, ht: 1, start: [60007, 5, 0], hit: [600007, 5, 0] },
    60008: { icon: 60008, sc: 150, ht: 2, start: [60008, 5, 0], hit: [600008, 5, 0], mid: true, fixed: true },
    60009: { icon: 60009, sc: 150, ht: 1, start: [60009, 5, 0], hit: [600009, 5, 0] },
    60010: { icon: 60010, sc: 150, ht: 1, start: [60010, 5, 0], hit: [600010, 5, 0], mid: true },
    60011: { icon: 60011, sc: 110, ht: 1, start: [60011, 5, 0], hit: [600011, 5, 0], mid: true },
    60012: { icon: 60012, sc: 100, ht: 1, start: [60012, -5, 0], more: [60012, 5, 1], mid: true },
    60013: { icon: 60013, sc: 65, ht: 1, start: [60013, 5, 0], hit: [60013, 5, 1], mid: true },
    60014: { icon: 60014, sc: 100, ht: 1, start: [60014, 5, 0], scene: [60014, 999, 1], mid: true },
};
/** Bộ hiệu ứng theo thẻ nguồn "ARTIFACT:<id>[:<hình dáng>][:E]". */
const artifactFxOf = (tag) => {
    const [, id, shape] = String(tag || '').split(':');
    return ARTIFACT_SKIN_FX_TABLE[shape] || ARTIFACT_FX_TABLE[id] || ARTIFACT_FX_TABLE[1];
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

// ---- Thống kê sát thương / trị liệu của Thần Khí, Duel Disk, Tiếp Ứng cho từng phe (nguồn phe địch có hậu tố ":E")
const newSourceStats = () => ({
    my: { artDmg: 0, artHeal: 0, duelDmg: 0, duelHeal: 0, supHeal: 0 },
    foe: { artDmg: 0, artHeal: 0, duelDmg: 0, duelHeal: 0, supHeal: 0 },
});
/** Cộng sự kiện vào đúng phe; trả về false nếu nguồn là tướng. */
function addSourceStats(stats, ev, target) {
    const tag = String(ev.actorUnitId || '');
    const amt = Number(ev.amount) || 0;
    const isFoe = tag.endsWith(':E');
    const s = isFoe ? stats.foe : stats.my;
    if (ev.type === 'HEAL' && tag.startsWith('SUPPORT:')) { s.supHeal += amt; return true; }
    const isArt = ev.type === 'ARTIFACT_SKILL' || tag.startsWith('ARTIFACT:');
    const isDuel = ev.type === 'DUEL_DISK_SKILL' || tag.startsWith('DUEL:') || tag.startsWith('DUEL_CARD:');
    if (!isArt && !isDuel) return false;
    if (target) {
        const hitsOpponent = target.playerSide === isFoe;
        s[(isArt ? 'art' : 'duel') + (hitsOpponent ? 'Dmg' : 'Heal')] += amt;
    }
    return true;
}
const foeSourceInfo = (report) => {
    const l = report.enemyLoadout || {};
    const artId = Number(String(l.artifactCode || '').match(/^ORIG_ART_(\d+)$/)?.[1] || 0);
    return {
        artName: l.artifactName, artLevel: l.artifactLevel, artIcon: artId > 0 ? l.artifactShape || 60000 + artId : 0,
        duelLevel: l.duelLevel, supName: l.supportName, supLevel: l.supportSkillLv, supIcon: l.supportIcon,
    };
};
function sourceRows(s, info) {
    const rows = [];
    if (s.artDmg > 0 || s.artHeal > 0) {
        rows.push({
            id: 'ARTIFACT', name: info.artName || 'Thần Khí', level: info.artLevel || 1,
            icon: `/classic-game/res/icon/Magic/magic_${info.artIcon || 60001}.png`,
            damage: s.artDmg, heal: s.artHeal, isHero: false,
        });
    }
    if (s.duelDmg > 0 || s.duelHeal > 0) {
        rows.push({
            id: 'DUELDISK', name: 'Duel Disk', level: info.duelLevel || 1,
            icon: '/classic-game/res/icon/Item/item_1710100.png',
            damage: s.duelDmg, heal: s.duelHeal, isHero: false,
        });
    }
    if (s.supHeal > 0) {
        rows.push({
            id: 'SUPPORT', name: info.supName || 'Tiếp Ứng', level: info.supLevel || 1,
            icon: `/classic-game/res/icon/Support/support_head_${info.supIcon || 1}.png`,
            damage: 0, heal: s.supHeal, isHero: false,
        });
    }
    return rows;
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
// Toạ độ chân tướng = Panel_hero_1..18 của UIFight.csb (neo giữa-đáy)
const SLOT_X = [256.8, 155.3, 53.6, 462.4, 565, 667.5];
const SLOT_Y = [712.5, 582.7, 436];
const SLOT_FEET = Object.fromEntries(Array.from({ length: 18 }, (_, i) => [i + 1, [SLOT_X[Math.floor(i / 3)], SLOT_Y[i % 3]]]));
// Bản game đang chạy đặt Thần Khí và Chiến Xa / Viện Quân thấp hơn UIFight.csb trong APK: tọa độ dưới đây đo từ ảnh trận gốc (QUY ƯỚC Q37)
const ARTIFACT_PANEL_POS = { my: [182, 896], foe: [447, 896] };
const RELIEF_POS = { vehY: 784, heroY: 823.5 };
const ROUND_BAR_BOTTOM = 206;
// TAB_FightGround: loại trận → ảnh nền res/images/UIFight/fight_bg_<Ground>.png
const FIGHT_GROUND = {
    100: 106, 1001: 1, 1002: 2, 1003: 3, 1004: 4, 1005: 5, 2000: 101, 2001: 109,
    2011: 120, 2012: 119, 2013: 118, 2014: 121, 2015: 122, 3000: 3, 4000: 104, 4003: 115, 5000: 102, 5006: 144, 6002: 107,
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
/** Đòn phản ứng có diễn hoạt riêng trong TAB_EffectPerfor: Gojo truy kích, DIO phản kích (62504510) và trảm sát (62504415). */
const SPECIAL_PERF = { 'Lục Nhãn': 'chase', 'Quỷ Hút HP': 'counter', 'Tắt thở': 'execute' };
const specialPerf = (unit, ev) => unit?.perf?.[SPECIAL_PERF[String(ev?.skillName || '')]] || null;

/** Nhận diện nhóm sự kiện HEAL/BUFF phát sinh từ chiêu chủ động KN1 (" thi triển [") hoặc KN3 (" tung Tuyệt Kỹ ["). */
function supportCastKind(ev) {
    if (!ev || (ev.type !== 'HEAL' && ev.type !== 'BUFF') || !ev.actorUnitId) return null;
    // BattleEventDto serializes this field as `message`, not `description`.
    const d = ev.message || '';
    if (d.includes(' tung Tuyệt Kỹ [')) return 'ULTIMATE';
    if (d.includes(' thi triển [')) return 'ACTIVE_SKILL';
    return null;
}

const SPEED_STORAGE_KEY = 'hvbv_battle_speed';
const OPENING_CASTS = 3; // số lượt ra chiêu đầu phải có đủ hiệu ứng trước khi mở màn chờ

function playSfx(kind) {
    if (kind === 'win') { AudioEngine.playBattleResultSfx(true); return; }
    if (kind === 'lose') { AudioEngine.playBattleResultSfx(false); return; }
}

const CSS = `
.cb-root{position:absolute;inset:0;z-index:1400;background:#000}
/* Hero.csb Panel_title (100×150, neo giữa-đáy ngay chân tướng): huy hiệu hệ 36×36, nền cấp 50×14, thanh HP 70×8 (ruột 66×4), hàng buff 20×20 */
.cb-unit-hud{position:absolute;width:100px;height:180px;margin-left:-50px;pointer-events:none;z-index:4}
.cb-hud-race{position:absolute;left:-11.6px;bottom:140.1px;width:36px;height:36px;background:center/contain no-repeat;z-index:4}
.cb-hud-lvpill{position:absolute;left:14.3px;bottom:155.1px;width:50px;height:14px;padding-left:12.2px;box-sizing:border-box;display:flex;align-items:center;background:url('/assets/hvbv-pack/ui/tex/common_67.png') center/100% 100% no-repeat;z-index:2}
.cb-hud-lv{font:700 14px/1 'HVBV-UTM',system-ui,sans-serif;color:#fff;text-shadow:-1px 0 #000,1px 0 #000,0 -1px #000,0 1px #000}
.cb-hud-hp{position:absolute;left:15.4px;bottom:147.5px;width:70px;height:8px;padding:2px;box-sizing:border-box;background:url('/classic-game/res/icon/UIFight/hp_bg.png') center/100% 100% no-repeat;z-index:3}
.cb-hud-hp.has-shield{box-shadow:0 0 0 1px rgba(186,230,253,.96),0 0 6px rgba(56,189,248,.85);border-radius:2px}
.cb-hud-hp-track{position:relative;width:66px;height:4px;overflow:hidden;background:rgba(12,10,16,.78)}
.cb-hud-hp b{position:absolute;left:0;top:0;bottom:0;background:url('/classic-game/res/icon/UIFight/hp_sub_loadingbar.png') left center/66px 100% no-repeat;transition:width .48s .14s ease-out;z-index:1}
.cb-hud-hp i{position:absolute;left:0;top:0;bottom:0;background:url('/classic-game/res/icon/UIFight/hp_loadingbar.png') left center/66px 100% no-repeat;transition:width .18s ease-out;z-index:2}
.cb-hud-hp u{position:absolute;left:0;top:0;bottom:0;display:none;background:linear-gradient(180deg,#ffffff 0%,#e0f7ff 45%,#7dd3fc 100%);box-shadow:inset 0 0 0 1px rgba(14,165,233,.45),0 0 4px rgba(186,230,253,.95);border-left:1px solid rgba(12,74,110,.78);box-sizing:border-box;transition:left .18s ease-out,width .18s ease-out;text-decoration:none;z-index:3}
.cb-status{position:absolute;left:15.6px;bottom:128.2px;width:100px;height:20px;display:flex;justify-content:flex-start;align-items:center;pointer-events:auto;white-space:nowrap;z-index:5}
.cb-status .cb-bf{position:relative;display:inline-block;width:20px;height:20px;flex:0 0 20px;background:center/contain no-repeat;filter:drop-shadow(0 1px 1.5px rgba(0,0,0,.9));cursor:pointer}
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
/* UIMainHome.lua needshow: thanh chức năng dưới cùng vẫn hiện trong UIFight */
body.cl-in-battle #clHud{z-index:1405}
@keyframes cbCutBg{0%{opacity:0}12%{opacity:1}82%{opacity:1}100%{opacity:0}}
@keyframes cbCutL{0%{translate:-540px 0;opacity:0}18%{translate:0 0;opacity:1}82%{translate:18px 0;opacity:1}100%{translate:140px 0;opacity:0}}
@keyframes cbCutR{0%{translate:540px 0;opacity:0}18%{translate:0 0;opacity:1}82%{translate:-18px 0;opacity:1}100%{translate:-140px 0;opacity:0}}
@keyframes cbCutT{0%{opacity:0;translate:60px 0}22%{opacity:1;translate:0 0}82%{opacity:1}100%{opacity:0}}
@keyframes cbDuelGlow{0%,100%{opacity:0}50%{opacity:1}}
.cb-duel-slot-active{z-index:12 !important;border-radius:10px;box-shadow:0 0 0 4px #ffe484,0 0 20px rgba(255,212,96,.95);filter:brightness(1.3)}
.cb-duel-slot-active::after{content:'';position:absolute;inset:0;border-radius:10px;box-shadow:0 0 0 7px #fff7c2,0 0 32px rgba(96,165,250,1);animation:cbDuelGlow .48s ease-in-out infinite;pointer-events:none}
.cb-sup-casting{z-index:28 !important;filter:drop-shadow(0 0 14px rgba(255,226,128,1)) brightness(1.28)}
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
    const openedAt = performance.now();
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
    let wakeStages = null; // sân khấu Spine của màn phía sau (Ra Trận...) nghỉ trong lúc đánh
    const restoreOverlays = () => {
        wakeStages?.();
        wakeStages = null;
        hiddenOverlays.forEach(({ el, vis, pe }) => {
            el.style.visibility = vis;
            el.style.pointerEvents = pe;
        });
        setNavVisible(false);
    };
    // UIMainHome.lua: bấm một chức năng ở thanh dưới thì đóng UIFight rồi mới mở màn đó
    const closeByNav = (ev) => { if (ev.target.closest?.('.hvu-btn, .hvu-clickable')) close(); };
    function setNavVisible(on) {
        const nav = document.getElementById('clHud');
        document.body.classList.toggle('cl-in-battle', on);
        if (on) nav?.addEventListener('click', closeByNav, true);
        else nav?.removeEventListener('click', closeByNav, true);
    }
    hiddenOverlays.forEach(({ el }) => {
        el.style.visibility = 'hidden';
        el.style.pointerEvents = 'none';
    });
    opts.host.appendChild(root);
    wakeStages = suspendLiveStages('battle');
    const coverReady = openBattleLoading(root);
    // Lấy sân khấu và nạp tướng ngay sau lưng màn chờ, song song với việc dựng giao diện
    const dpr = canvasRatio();
    const overlayDpr = canvasRatio({ overlay: true });
    let session;
    try {
        session = openStageSession(takeBattleStage(Math.round(W * dpr), Math.round(H * dpr)));
    } catch (e) {
        void coverReady.then(l => l.close());
        root.remove();
        restoreOverlays();
        throw e;
    }
    const { stage } = session;
    const { canvas } = session.core;
    stage.covered = true;
    const headStart = [
        ...[...(report.initialUnits || []), report.playerReinforcement, report.enemyReinforcement].filter(Boolean)
            .map(u => [GAME, unitProfile(u, {}, ROLE_FALLBACK_MODEL).rawModel]),
        ...[report.playerVehicle, report.enemyVehicle].filter(Boolean).map(v => [UI_FX_DIR, `uieffect_${Number(v.modelId || 160)}`]),
    ];
    headStart.forEach(([dir, model]) => { stage.loadData(model, dir).catch(() => {}); });
    const loading = await coverReady;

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
        // Bản gốc ẩn dải tên trận và nút rời trận (dùng "Bỏ qua")
        ui.hide('Image_outpost');
        ui.hide('Button_fight_close');
        const mapEl = ui.el('Image_map');
        const ground = FIGHT_GROUND[opts.ground];
        if (mapEl && ground) mapEl.style.backgroundImage = `url('/classic-game/res/images/UIFight/fight_bg_${ground}.png')`;
        const roundBar = ui.el('Image_round');
        if (roundBar) roundBar.style.bottom = `${ROUND_BAR_BOTTOM}px`;
        // Số Lực Chiến phe địch dừng trước huy hiệu hệ, không chui xuống dưới
        const foeLine = ui.el('Image_foeline');
        ['Image_fight', 'Text_fight_num'].forEach(n => {
            const e = foeLine?.querySelector(`[data-n="${n}"]`);
            if (e) e.style.translate = '-28px 0';
        });
        const roundNumEl = ui.el('Text_round_num');
        const roundDesEl = ui.el('Text_round_des');
        // Nửa đen "Lượt", nửa vàng "1/15"
        [[roundDesEl, 22, 'Lượt'], [roundNumEl, 110, '1/15']].forEach(([e, left, text]) => {
            if (!e) return;
            e.style.left = `${left}px`;
            e.style.width = '100px';
            e.style.justifyContent = 'center';
            e.style.whiteSpace = 'nowrap';
            ui.text(e, text);
        });
        for (let k = 1; k <= 18; k++) ui.all(`Image_hero_line_${k}`).forEach(e => ui.hide(e));
        const t = ui.el('Text_outpost');
        if (t) ui.text(t, opts.title || report.stageTitle || 'Trận đánh');
        // Đồng bộ ngay toàn bộ chữ HUD tĩnh trước khi await API phụ để không nháy placeholder ("999999999", "Xem", "Rời chiến đấu")
        ['Text_skip', 'Text_buff'].forEach(n => { const e = ui.el(n); if (e) ui.text(e, n === 'Text_skip' ? 'Bỏ qua' : 'Xem'); });
        const tc0 = ui.el('Text_fight_close');
        if (tc0) ui.text(tc0, 'Thoát');
        const pwr0 = (side) => (report.initialUnits || []).filter(u => u.playerSide === side)
            .reduce((total, unit) => total + (unit.combatPower != null
                ? Number(unit.combatPower)
                : unit.atk * 5 + unit.def * 3 + Math.round(unit.maxHp / 2)), 0);
        ui.text('Text_myname', opts.playerName || 'Bạn');
        ui.text('Text_foename', opts.enemyName || report.stageTitle || 'Đối thủ');
        const fn0 = ui.all('Text_fight_num');
        if (fn0[0]) { ui.text(fn0[0], String(pwr0(true))); }
        if (fn0[1]) { ui.text(fn0[1], String(pwr0(false))); }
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
    // Trang bị phe địch khi đấu với người chơi khác (So Tài); null khi đánh quái
    const foeLoadout = report.enemyLoadout || null;
    const foeArtId = Number(String(foeLoadout?.artifactCode || '').match(/^ORIG_ART_(\d+)$/)?.[1] || 0);
    const foeSupportIcon = Number(foeLoadout?.supportIcon || 0);
    const foeDuelHoles = (foeLoadout?.duelSlots || []).length > 0
        ? [0, 1, 2, 3].map((idx) => {
            const m = foeLoadout.duelSlots.find(d => Number(d.slotIndex) === idx) || null;
            const info = m ? (duelDiskFxTable?.byCardId?.[String(m.cardId)] || {}) : null;
            return {
                unlocked: Boolean(m) || Number(foeLoadout.duelGrade || 0) >= Number(duelOverview?.holes?.[idx]?.unlockGrade || 0),
                card: m ? {
                    id: m.cardId, quality: m.quality, skillLevel: m.skillLevel, skillIcon: m.skillIcon,
                    name: m.name, icon: info.icon, star: info.star, features: info.features,
                } : null,
            };
        })
        : [];
    /** HUD ngoài tướng của từng phe: thanh Thần Khí, vạch nộ Tiếp Ứng, 4 ô Duel Disk. */
    const sideHud = {
        my: { artPanel: null, artBar: null, supportEl: null, angers: [], duelSlots: [], duelHoles: (duelOverview?.holes || []).slice(0, 4) },
        foe: { artPanel: null, artBar: null, supportEl: null, angers: [], duelSlots: [], duelHoles: foeDuelHoles },
    };
    /** Nguồn phe địch mang hậu tố ":E" (vd SUPPORT:103:3:E). */
    const isFoeSource = (tag) => String(tag || '').endsWith(':E');
    const hudOf = (tag) => (isFoeSource(tag) ? sideHud.foe : sideHud.my);

    const mountArtifactHud = (hud, panelName, icon) => {
        const panel = ui.el(panelName);
        if (!panel) return;
        hud.artPanel = panel;
        ui.show(panel);
        // Vòng nền nằm dưới, vạch nộ nằm trên hình Spine của Thần Khí (canvas z = 2)
        const [px, py] = ARTIFACT_PANEL_POS[hud === sideHud.foe ? 'foe' : 'my'];
        panel.style.left = `${px}px`;
        panel.style.bottom = `${py}px`;
        panel.style.zIndex = 'auto';
        panel.style.pointerEvents = 'none';
        [['Image_48', '1'], ['Image_9', '3'], ['LoadingBar_artifact', '3']].forEach(([n, z]) => {
            const e = panel.querySelector(`[data-n="${n}"]`);
            if (e) e.style.zIndex = z;
        });
        const artFxHost = panel.querySelector('[data-n="Panel_artifact_effect"]');
        const artChangeTxt = panel.querySelector('[data-n="Text_artifact_change"]');
        if (artChangeTxt) ui.hide(artChangeTxt);
        hud.artBar = panel.querySelector('[data-n="LoadingBar_artifact"]');
        hud.artIcon = icon;
        hud.artSpot = [px + 51, py + 49];
        hud.showArtBadge = () => {
            if (!artFxHost) return;
            artFxHost.style.zIndex = '1';
            artFxHost.innerHTML = `<div class="cb-art-badge"><img src="/classic-game/res/icon/Magic/magic_${icon}.png" alt=""></div>`;
        };
        if (hud.artBar) {
            // Thanh xoay 90° quanh tâm: phải giữ nguyên khung 136×54 và cắt hình, đổi width sẽ làm vạch trượt khỏi ô
            hud.artBar.style.clipPath = 'inset(0 66.67% 0 0)';
            hud.artBar.style.transition = 'clip-path .28s ease';
        }
    };
    if (ui && equippedArtifact) mountArtifactHud(sideHud.my, 'Panel_artifact_my', equippedArtifact.shape || equippedArtifact.icon || (60000 + equippedArtId));
    if (ui && foeArtId > 0) mountArtifactHud(sideHud.foe, 'Panel_artifact_enemies', foeLoadout.artifactShape || (60000 + foeArtId));
    const paintArtifactBar = (hud, round, resetZero = false) => {
        if (!hud.artBar) return;
        const pct = resetZero ? 0 : (((Math.max(1, Number(round) || 1) - 1) % 3) + 1) / 3;
        hud.artBar.style.clipPath = `inset(0 ${(100 * (1 - pct)).toFixed(2)}% 0 0)`;
    };
    const paintSupportAnger = (hud, round, resetZero = false) => {
        // Chuẩn UIFight.lua:976-997 & Hearten.lua:38-40: num = {3, 4, 1, 2} theo round % 4;
        // Hiệp 1 sáng 3/4 vạch cong, hiệp 2 sáng 4/4 rồi khi tung chiêu ẩn toàn bộ 4 vạch về 0.
        const seq = [3, 4, 1, 2];
        const filled = resetZero ? 0 : seq[(Math.max(1, Number(round) || 1) - 1) % 4];
        hud.angers.forEach((seg, idx) => {
            if (seg) ui.show(seg, idx < filled);
        });
    };

    // ---- Tiếp Ứng trong trận chuẩn 100% UIFight.json + UIFight.lua:469-499 (`Image_help_my` tại pos=[57.8,161], sc=0.76)
    const firstSupEv = (report.events || []).find(ev => String(ev.actorUnitId || '').startsWith('SUPPORT:') && !isFoeSource(ev.actorUnitId));
    const activeSupportIcon = deployedSupport?.icon
        || (firstSupEv ? Number(String(firstSupEv.actorUnitId).split(':')[2] || 1) : 0);
    const mountSupportHud = (hud, nodeName, shieldName, icon) => {
        const helpMy = ui.el(nodeName);
        if (helpMy) {
            hud.supportEl = helpMy;
            ui.show(helpMy);
            helpMy.style.backgroundImage = 'none'; // bỏ vòng tròn mờ nền phía sau khiên ui_fight_5.png
            helpMy.style.overflow = 'visible';
            helpMy.style.zIndex = '25';
            helpMy.style.pointerEvents = 'none';
            const shieldBg = helpMy.querySelector(`[data-n="${shieldName}"]`);
            const supImg = helpMy.querySelector('[data-n="Image_support"]');
            const gaugeBg = helpMy.querySelector('[data-n="Image_help_bg"]');
            if (shieldBg) { ui.show(shieldBg); shieldBg.style.zIndex = '1'; }
            if (supImg) {
                supImg.style.backgroundImage = `url('/classic-game/res/icon/Support/support_line_${icon}.png')`;
                supImg.style.zIndex = '2';
                ui.show(supImg);
            }
            if (gaugeBg) { ui.show(gaugeBg); gaugeBg.style.zIndex = '3'; }
            hud.angers = [];
            for (let j = 1; j <= 4; j++) {
                const seg = helpMy.querySelector(`[data-n="Image_help_anger_${j}"]`);
                if (seg) seg.style.zIndex = '4';
                hud.angers.push(seg);
            }
            paintSupportAnger(hud, 1);
        }
    };
    if (ui && activeSupportIcon > 0) mountSupportHud(sideHud.my, 'Image_help_my', 'Image_help_my_bg', activeSupportIcon);
    if (ui && foeSupportIcon > 0) mountSupportHud(sideHud.foe, 'Image_help_other', 'Image_help_anger_bg', foeSupportIcon);

    // ---- Duel Disk 4 ô kỹ năng trong trận chuẩn 100% UIFight.json + UIFight.lua:249-311 (`Panel_my_support_duel` -> `Panel_my_duel`)
    const mountDuelHud = (hud, wrapName, panelName) => {
        const supWrap = ui.el(wrapName);
        const myDuelPanel = supWrap ? supWrap.querySelector(`[data-n="${panelName}"]`) : ui.el(panelName);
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
            hud.duelHoles.forEach((hole, idx) => {
                const slot = myDuelPanel.querySelector(`[data-n="Panel_duel_${idx + 1}"]`);
                if (!slot) return;
                hud.duelSlots[idx] = slot;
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
    };
    if (ui && equippedDuelHoles.length > 0) mountDuelHud(sideHud.my, 'Panel_my_support_duel', 'Panel_my_duel');
    if (ui && foeDuelHoles.length > 0) mountDuelHud(sideHud.foe, 'Panel_enemy_support_duel', 'Panel_enemy_duel');
    /** UIFight.lua dueldiskSkilling: 4 hiệp đầu các ô sáng, dùng xong ô nào thì ô đó tối và đếm lùi 3 → 1. */
    const paintDuelRoundBadges = (hud, round, used = false) => {
        const last = Math.max(1, Number(round) || 1) - (used ? 0 : 1); // hiệp gần nhất đã tung bài
        const cur = (last + 3) % 4;
        hud.duelHoles.forEach((hole, idx) => {
            const slot = hud.duelSlots[idx];
            if (!slot) return;
            slot.classList.remove('cb-duel-slot-active');
            const lastNum = slot.querySelector('[data-n="Text_last_num"]');
            const ic = slot.querySelector('[data-n="Image_duel_skill"]');
            if (!lastNum) return;
            if (!hole?.unlocked || !hole.card) {
                lastNum.textContent = '';
                return;
            }
            const rem = last < 1 ? 0 : (cur - idx + 4) % 4 === 0 ? 3 : (idx - cur + 4) % 4 - 1;
            const wait = idx > cur && last <= 4 ? 0 : rem;
            lastNum.textContent = wait === 0 ? '' : String(wait);
            if (ic) ic.style.filter = wait === 0 ? '' : 'brightness(0.45)';
        });
    };

    /**
     * Giai đoạn 1 chuẩn UIFight.lua:1418–1503 (`deldiskPlayer`):
     * Clone lá bài thật `Panel_duelcard` (khung phẩm chất, tranh quái thú `duelcard_role_<icon>.png`, sao, tên, đặc tính)
     * bay từ thanh 4 ô Duel Disk ở đáy trái (228,170) lên (190,750) phóng to 1.0x → lơ lửng (190,700) → thu gọn rồi kích hoạt `Dueldisk:attack()`.
     */
    async function animateDuelCardLaunch(fxCfg, cardQuality, slotCard, isFoe = false) {
        if (!ui || skip || closed) return;
        const duelLayer = ui.el('Panel_dueldisk');
        const myCardAnchor = duelLayer ? duelLayer.querySelector(`[data-n="${isFoe ? 'Panel_enemy_card' : 'Panel_my_card'}"]`) : null;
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
        const otherCardAnchor = duelLayer.querySelector(`[data-n="${isFoe ? 'Panel_my_card' : 'Panel_enemy_card'}"]`);
        if (otherCardAnchor) ui.hide(otherCardAnchor);

        myCardAnchor.innerHTML = '';
        myCardAnchor.style.backgroundColor = 'transparent';
        myCardAnchor.style.background = 'none';
        myCardAnchor.style.opacity = '1';
        myCardAnchor.style.transformOrigin = '50% 50%';
        myCardAnchor.style.left = isFoe ? '401px' : '127px'; // tâm CSB 228.2 / 502.0, rộng 202
        const dirX = isFoe ? 1 : -1; // UIFight.lua:1470 cc.p(-13*flipx, 195)
        myCardAnchor.style.bottom = '23px';
        myCardAnchor.style.zIndex = '30';
        ui.show(myCardAnchor);
        myCardAnchor.appendChild(cardRoot);

        // 4 pha chuẩn UIFight.lua:1465–1500 (24fps: 3f + 5f + 9f + 4f = 21f ≈ 875ms chia stage.speed)
        const durMs = Math.max(260, Math.round(875 / Math.max(0.5, stage?.speed || 1)));
        const anim = myCardAnchor.animate([
            { offset: 0.00, transform: 'translate(0px, 0px) scale(0.12)', opacity: 0 },
            { offset: 0.14, transform: `translate(${13 * dirX}px, -195px) scale(0.42)`, opacity: 0.65 },
            { offset: 0.38, transform: `translate(${38 * dirX}px, -550px) scale(1.0)`, opacity: 1 },
            { offset: 0.81, transform: `translate(${38 * dirX}px, -500px) scale(1.0)`, opacity: 1 },
            { offset: 1.00, transform: `translate(${38 * dirX}px, -500px) scale(0.22)`, opacity: 0 },
        ], { duration: durMs, easing: 'linear', fill: 'forwards' });
        try {
            await anim.finished;
        } catch { /* bỏ qua nếu bị hủy */ }
        myCardAnchor.innerHTML = '';
        ui.hide(duelLayer);
    }

    // canvas Spine nằm trên nền bản đồ, dưới các nút — giữ tối thiểu 1.5× (1080×1920) tới 2× (1440×2560) để chiêu thức sắc nét, không bị mờ khi phóng to/zoom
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

    loading.watchUnits(stage);
    const mustLoad = []; // những thứ phải nạp xong mới mở màn chờ

    // Thần Khí đứng chờ bằng Spine sanim_<RoleShapesID> (Weapon.lua:drawWeapon, heroScale 0.6 × Panel_artifact_effect 0.9)
    Object.values(sideHud).forEach((hud) => {
        if (!hud.artSpot) return;
        mustLoad.push(stage.loadData(`sanim_${hud.artIcon}`).then((data) => {
            if (closed || !data) return;
            hud.artActor = stage.addEffect(data, 'holdon', hud.artSpot[0], hud.artSpot[1], {
                scale: WEAPON_HERO_SCALE * 0.9, flip: hud === sideHud.foe, loop: true, hold: true, z: -3,
            });
        }).catch(() => hud.showArtBadge()));
    });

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
        stage.halfRate = on;
    }
    let supUpCanvas = null;
    let supUpStage = null;
    let supSkillBarFx24P = null;
    let activeSupSkillBarFx = null;
    function ensureSupportUpStage() {
        if (supUpStage) return supUpStage;
        if (closed || typeof spine === 'undefined') return null;
        const c = document.createElement('canvas');
        c.width = Math.round(W * overlayDpr);
        c.height = Math.round(H * overlayDpr);
        c.style.cssText = field
            ? `position:absolute;left:0;bottom:0;width:${W}px;height:${H}px;pointer-events:none;z-index:18`
            : 'position:absolute;inset:0;width:100%;height:100%;pointer-events:none;z-index:18';
        (field || root).appendChild(c);
        try {
            supUpStage = new SpineStage(c, W, H, { overlay: true });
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
    let resolveSkip = null;
    const skipPressed = new Promise(res => { resolveSkip = res; });
    // Gom hiệu ứng: fxHold giữ icon + chữ buff/debuff trong lúc tung chiêu; fxStack xếp tầng chữ khi nhả đồng loạt (releaseEffects)
    let fxHold = null;
    let fxStack = null;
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
    }
    const closeBuffPopups = () => {
        if (openBuffDetailUi) { openBuffDetailUi.close(); openBuffDetailUi = null; }
        if (openBuffUi) { openBuffUi.close(); openBuffUi = null; }
        if (openRestraintUi) { openRestraintUi.close(); openRestraintUi = null; }
        if (openStatsUi) { openStatsUi.close(); openStatsUi = null; }
    };
    /** Trả sân khấu chính lại để trận sau dùng tiếp; khi thiếu chỗ thì giữ đội mình, bỏ phe địch trước. */
    const releaseStage = () => {
        session.end();
        const mine = [...(report.initialUnits || []).filter(u => u.playerSide), report.playerReinforcement].filter(Boolean)
            .map(u => [GAME, unitProfile(u, {}, ROLE_FALLBACK_MODEL).rawModel]);
        if (sideHud.my.artIcon) mine.push([GAME, `sanim_${sideHud.my.artIcon}`]);
        if (report.playerVehicle) mine.push([UI_FX_DIR, `uieffect_${Number(report.playerVehicle.modelId || 160)}`]);
        mine.push([UI_FX_DIR, 'uieffect_24'], ...plan.filter(p => !p.foe && !p.support).map(p => [p.dir, p.model]));
        if (!opts.isReplay) rememberTeam(mine);
        parkBattleStage(session.core, new Set(mine.map(([dir, model]) => dir + model)));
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
        releaseStage();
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
            Object.values(sideHud).forEach(h => h.supportEl?.classList.remove('cb-sup-casting'));
            AudioEngine.stopCombatAudio();
            resolveSkip();
        });
        const ff = ui.el('Text_ff');
        // UIFight.lua:43 playSpeedScale = {1, 1.2, 1.5}
        const speedScaleOf = (lvl) => [1, 1.2, 1.5][lvl - 1] || 1;
        const savedSpeed = Number(localStorage.getItem(SPEED_STORAGE_KEY) || '1');
        let speedLevel = savedSpeed >= 2 ? 3 : 1; // UIFight.lua:ffHandler chỉ có 2 nấc
        stage._speedLevel = speedLevel;
        stage.speed = speedScaleOf(speedLevel);
        const paintSpeed = () => { if (ff) ui.text(ff, speedLevel === 1 ? 'Tăng tốc' : 'Đang tăng tốc'); };
        ui.click('Button_ff', () => {
            speedLevel = speedLevel === 1 ? 3 : 1;
            stage._speedLevel = speedLevel;
            stage.speed = speedScaleOf(speedLevel);
            if (supUpStage) supUpStage.speed = stage.speed;
            if (bigMoveDownOverlay?.stage) bigMoveDownOverlay.stage.speed = stage.speed;
            if (bigMoveUpOverlay?.stage) bigMoveUpOverlay.stage.speed = stage.speed;
            try { localStorage.setItem(SPEED_STORAGE_KEY, String(speedLevel)); } catch { /* bỏ qua */ }
            paintSpeed();
        });
        paintSpeed();
        ['Text_skip', 'Text_buff'].forEach(n => { const e = ui.el(n); if (e) ui.text(e, n === 'Text_skip' ? 'Bỏ qua' : 'Xem'); });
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
        if (fn[0]) { ui.text(fn[0], String(power(true))); }
        if (fn[1]) { ui.text(fn[1], String(power(false))); }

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
    // Chỉ nạp hiệu ứng thật sự có trong biên bản trận: mấy lượt ra chiêu đầu nạp ngay cùng tướng, phần còn lại nạp dần trong lúc đánh
    const plan = planBattleEffects({
        report, fx, duelTable: duelDiskFxTable, fallbackModels: ROLE_FALLBACK_MODEL, actionPerf: ACTION_PERF, specialPerf, supportCastKind,
        artifacts: artifactFxOf, supports: SUPPORT_FX_TABLE, supportSprites: SUPPORT_SPRITE_FX_TABLE,
    });
    const loadPlanned = (p) => ((p.support && ensureSupportUpStage()) || stage).loadData(p.model, p.dir).catch(() => null);
    mustLoad.push(...plan.filter(p => p.cast <= OPENING_CASTS).map(loadPlanned));
    const anchors = fx.anchors || {};
    await Promise.all(report.initialUnits.map(async (u) => {
        const kSlot = (u.playerSide ? 1 : 10) + Math.max(0, Math.min(8, u.slotIndex));
        const [x, y] = SLOT_FEET[kSlot];
        let data = null;
        const { rawModel, modelKey, heroId, perf } = unitProfile(u, fx, ROLE_FALLBACK_MODEL);
        let model = rawModel;
        try {
            data = await stage.loadData(model);
        } catch {
            model = null;
        }
        const unit = { ...u, hp: u.currentHp, shield: u.shield || 0, max: Math.max(1, u.maxHp), model, x, y, h: 150, heroId, perf };
        unit.modelKey = modelKey;
        unit.portraitModelKey = modelKey;
        unit.anchor = (modelKey && (anchors[modelKey] || anchors[modelKey.split('_')[0]])) || null;
        if (data) {
            unit.actor = stage.addActor(data, x, y, !u.playerSide);
            const headY = unit.anchor?.head?.[1];
            unit.h = (typeof headY === 'number' && headY > 60)
                ? Math.max(90, Math.min(260, headY * HERO_SCALE))
                : unit.actor.h;
            unit.actor.st.addListener({ event: (_e, ev) => { if (unit.onEvent) unit.onEvent(ev.data.name); } });
        }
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
        hp.className = 'cb-hud-hp';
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

        place(hudEl, x, y); // Hero.csb Panel_title: gốc ngay chân tướng, cao độ cố định cho mọi tướng
        overlay.appendChild(hudEl);
        unit.hudEl = hudEl;
        unit.hpEl = hp;
        unit.nameEl = null;
        unit.statusEl = statusEl;
        unit._floatSeq = 0;
        units.set(u.unitId, unit);
    }));

    // Nạp trước hình lá bài Duel Disk có trong trận
    new Set((report.events || []).map(e => /^DUEL_CARD:(\d+)/.exec(String(e.actorUnitId || ''))?.[1]).filter(Boolean)).forEach((id) => {
        const card = duelDiskFxTable?.byCardId?.[id] || duelDiskFxTable?.byCardType?.[String(Math.floor(Number(id) / 100))];
        [card?.icon, card?.itemIcon].filter(Boolean).forEach((icon) => {
            new Image().src = `/classic-game/res/icon/UIDuelCard/duelcard_role_${icon}.png`;
        });
    });

    // Tải trước hiệu ứng Spine cắt cảnh Tuyệt Kỹ gốc (UIBigMove.lua: uieffect_55/56) & thanh tên chiêu (UIFight.lua:1107 uieffect_24)
    // (55/56 chỉ nạp vào sân khấu chính khi không tạo được lớp cắt cảnh riêng, tránh giữ hai bản ảnh)
    const bigMoveFallback = (id) => stage.loadData(`uieffect_${id}`, UI_FX_DIR).catch(() => null);
    const skillBarFx24P = stage.loadData('uieffect_24', UI_FX_DIR).catch(() => null);

    // ---- Cụm Chiến Xa & Viện Quân (tướng thứ 6 — chuẩn UIFight.lua:356-465, 920-955, 1526-1616)
    // Hoành độ theo Panel_help_me_effect / Panel_help_me_hero của UIFight.csb, tung độ theo RELIEF_POS.
    // Tỉ lệ: Chiến Xa 0.4 × 0.9, tướng 0.3 × 0.9 (ScaleBy 0.90 trong UIFight.lua:416).
    // Phe địch lật ngang.
    const RELIEF_FIGHT_SCALE = 0.27;
    const mountVehicleSide = async (isFoe) => {
        const spec = (isFoe ? report.enemyVehicle : report.playerVehicle) || null;
        const snap = (isFoe ? report.enemyReinforcement : report.playerReinforcement) || null;
        const side = {
            isFoe, spec, snap, fxActor: null, standActor: null, buffFx: null, data: null, meta: null,
            vehX: isFoe ? 647.8 : 73.4, vehY: RELIEF_POS.vehY,
            heroX: isFoe ? 646.9 : 72.5, heroY: RELIEF_POS.heroY,
        };
        if (!stage || (!spec && !snap)) return side;
        const preloadTasks = [];
        preloadTasks.push(stage.loadData(`uieffect_${Number(spec?.modelId || 160)}`, UI_FX_DIR).then((vData) => {
            // UIFight.lua:436: không có Viện Quân thì Chiến Xa rời sân ngay
            if (!vData || closed || !snap) return;
            const vAnim = vData.findAnimation('holdon')
                ? 'holdon'
                : (vData.findAnimation('light') ? 'light' : vData.animations[0]?.name);
            side.fxActor = stage.addEffect(vData, vAnim, side.vehX, side.vehY, { scale: 0.36, flip: isFoe, loop: true, hold: true, z: -2 });
        }).catch(() => {}));
        if (Number(spec?.reformLevel || 0) >= 1) {
            preloadTasks.push(stage.loadData('uieffect_241', UI_FX_DIR).then((d) => { side.buffFx = d; }).catch(() => {}));
        }
        if (snap) {
            const relief = unitProfile(snap, fx, ROLE_FALLBACK_MODEL);
            preloadTasks.push(stage.loadData(relief.rawModel).then((rData) => {
                side.data = rData;
                if (!rData || closed) return;
                side.standActor = stage.addActor(rData, side.heroX, side.heroY, isFoe);
                side.standActor.scale = RELIEF_FIGHT_SCALE;
                side.standActor.z = -1;
                if (rData.findAnimation('holdon')) side.standActor.st.setAnimation(0, 'holdon', true);
            }).catch(() => {}));
            side.meta = relief;
        }
        await Promise.all(preloadTasks);
        return side;
    };
    const [myVehicle, foeVehicle] = await Promise.all([mountVehicleSide(false), mountVehicleSide(true)]);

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
        hp.className = 'cb-hud-hp';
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
        place(hudEl, x, y);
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
        if (uiBatch) {
            const m = batchOf(unit);
            m.hp = { instant: instant || Boolean(m.hp?.instant), hpDropped: hpDropped || Boolean(m.hp?.hpDropped) };
            return;
        }
        const hp = Math.max(0, Number(unit.hp) || 0);
        const max = Math.max(1, Number(unit.max) || 1);
        const shield = Math.max(0, Number(unit.shield) || 0);
        const denom = Math.max(max, hp + shield);
        const hpPct = Math.max(0, Math.min(100, (hp / denom) * 100));
        const rawShieldPct = (shield / denom) * 100;
        const shieldPct = shield > 0 ? Math.max(hp > 0 ? 4.5 : 6, Math.min(100 - hpPct, rawShieldPct)) : 0;

        const sig = `${hpPct}|${shieldPct}`;
        if (sig === unit._hpSig) return;
        unit._hpSig = sig;

        const nodes = unit._hpNodes || (unit._hpNodes = {
            fill: unit.hpEl.querySelector('i'), trail: unit.hpEl.querySelector('b'), shield: unit.hpEl.querySelector('u'),
        });
        const jumped = [];
        const setBar = (el, noTransition, apply) => {
            if (!el) return;
            el.style.transition = noTransition ? 'none' : '';
            if (noTransition) jumped.push(el);
            apply(el.style);
        };
        setBar(nodes.fill, instant, (st) => { st.width = `${hpPct}%`; });
        setBar(nodes.trail, instant || !hpDropped, (st) => { st.width = `${hpPct}%`; });
        setBar(nodes.shield, instant, (st) => {
            st.display = shield > 0 ? 'block' : 'none';
            st.left = `${hpPct}%`;
            st.width = `${shieldPct}%`;
        });
        // Bật lại transition sau 2 khung (khi trình duyệt đã tính xong kiểu mới) thay vì đọc offsetWidth:
        // mỗi lần đọc ép tính lại bố cục cả trang, đầu hiệp nhiều buff dồn 60 lần vào một khung gây khựng hơn 100 ms.
        if (jumped.length) {
            requestAnimationFrame(() => requestAnimationFrame(() => jumped.forEach(el => { el.style.transition = ''; })));
        }
        unit.hpEl.classList.toggle('has-shield', shield > 0);
    }

    /** Gom cập nhật giao diện khi nhiều buff đổ về cùng khung: số liệu tính ngay từng sự kiện, còn thanh HP / icon / sbuff mỗi tướng chỉ vẽ một lần. */
    let uiBatch = null;
    function batchOf(unit) {
        let m = uiBatch.get(unit);
        if (!m) uiBatch.set(unit, m = {});
        return m;
    }
    function flushUiBatch() {
        const batch = uiBatch;
        uiBatch = null;
        if (!batch) return;
        batch.forEach((m, unit) => {
            if (m.hp) renderHpAndShield(unit, m.hp);
            if (m.statuses) paintStatuses(unit);
            if (m.codes) syncBuffSpineEffects(unit, m.codes);
        });
        if (typeof refreshBuffInspector === 'function') refreshBuffInspector();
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
        CURSE:       { name: 'Lời Nguyền',      cat: 'Dạng Rơi HP',    icon: 'buff_48.png',   sbuff: 21,   pt: 3,   z:  6, sc: 0.238, dx:   0, dy:   0, buff: false, desc: 'Đơn vị kèm trạng thái này sau 2 lượt sẽ tổn thất HP bằng x30% lực công của người thi triển, có thể cộng dồn.' },
        DEF_DOWN:    { name: 'Phá Giáp',        cat: 'Dạng Trạng Thái', icon: 'buff_27.png',  sbuff: null, pt: 2, z:  5, sc: 0.30, dx:   0, dy:   0, buff: false, desc: 'Phòng thủ của đơn vị bị suy giảm, chịu thêm sát thương.' },
        ATK_DOWN:    { name: 'Giảm Công',       cat: 'Dạng Trạng Thái', icon: 'buff_30.png',  sbuff: null, pt: 3, z: -1, sc: 0.30, dx:   0, dy:   0, buff: false, desc: 'Lực tấn công của đơn vị bị giảm trong thời gian duy trì.' },
        SPD_DOWN:    { name: 'Giảm Tốc',        cat: 'Dạng Trạng Thái', icon: 'buff_24.png',  sbuff: null, pt: 3, z: -1, sc: 0.30, dx:   0, dy:   0, buff: false, desc: 'Giảm tốc độ hành động của đơn vị mang trạng thái.' },
        HEAL_BLOCK:  { name: 'Cấm Hồi',         cat: 'Dạng Trạng Thái', icon: 'buff_55.png',  sbuff: 26,   pt: 3, z:  4, sc: 0.17, dx:   0, dy:   6, buff: false, desc: 'Không thể nhận hiệu quả trị liệu hồi phục HP.' },
        PROVOKED:    { name: 'Bị Khiêu Khích',  cat: 'Dạng Khống Chế', icon: 'buff_39.png',   sbuff: 8,    pt: 1, z:  8, sc: 0.18, dx:   4, dy:  -4, buff: false, desc: 'Chỉ có thể dùng đánh thường vào mục tiêu khiêu khích.' },
        HEAL_REDUCE: { name: 'Giảm Trị Liệu',   cat: 'Dạng Trạng Thái', icon: 'buff_54.png',  sbuff: null, pt: 3, z:  4, sc: 0.30, dx:   0, dy:   0, buff: false, desc: 'Giảm mạnh lượng HP hồi phục nhận được từ trị liệu.' },
        CRIT_DOWN:   { name: 'Giảm Bạo Kích',   cat: 'Dạng Trạng Thái', icon: 'buff_41.png',  sbuff: null, pt: 3, z: -1, sc: 0.30, dx:   0, dy:   0, buff: false, desc: 'Giảm tỉ lệ bạo kích đối với đơn vị có trạng thái này.' },
        MAGIC_GUARD_DOWN: { name: 'Giảm Miễn ST Ma Pháp', cat: 'Dạng Trạng Thái', icon: 'buff_27.png', sbuff: null, pt: 3, z: -1, sc: 0.30, dx: 0, dy: 0, buff: false, desc: 'Tăng sát thương ma pháp phải chịu đối với đơn vị có trạng thái này.' },
        BLIND:       { name: 'Mù',              cat: 'Dạng Trạng Thái', icon: 'buff_63.png',  sbuff: null, pt: 3, z: -1, sc: 0.30, dx:   0, dy:   0, buff: false, desc: 'Giảm chính xác cho đơn vị kèm trạng thái này.' },
        // TAB_EffectShow 49 / 9 / 129 / 82 / 122 / 140
        SHOCK: { name: 'Cảm Điện', cat: 'Dạng Trạng Thái', icon: 'buff_116.png', sbuff: 16, pt: 3, z: 5, sc: 0.30, dx: 0, dy: 0, buff: false, desc: 'Lúc đơn vị mang trạng thái này bị tấn công, chịu thêm sát thương bằng 15% tấn công của người thi triển.' },
        SEAL: { name: 'Phong Ấn', cat: 'Dạng Khống Chế', icon: 'buff_70.png', sbuff: 19, pt: 3, z: 5, sc: 0.30, dx: 0, dy: 0, buff: false, desc: 'Đơn vị kèm trạng thái này không thể bạo kích và kỹ năng bị động không có hiệu quả.' },
        ICE_FIELD: { name: 'Kết Giới Hàn Băng', cat: 'Dạng Trạng Thái', icon: 'buff_1024.png', sbuff: null, pt: 3, z: -1, sc: 0.30, dx: 0, dy: 0, buff: false, desc: 'Giảm tốc độ cho đơn vị kèm trạng thái này, không thể thanh tẩy.' },
        CRIT_RES_DRAIN: { name: 'Hấp Thụ Kháng Bạo', cat: 'Dạng Trạng Thái', icon: 'buff_41.png', sbuff: null, pt: 3, z: -1, sc: 0.30, dx: 0, dy: 0, buff: false, desc: 'Đơn vị mang trạng thái này bị hấp thu kháng bạo, không thể thanh tẩy.' },
        REISHI_MARK: { name: 'Ấn Ký Reishi', cat: 'Dạng Trạng Thái', icon: 'buff_122.png', sbuff: 44, pt: 3, z: 5, sc: 0.30, dx: 0, dy: 0, buff: false, desc: 'Đơn vị mang trạng thái này giảm tấn công, còn bị hấp thu kháng bạo, không thể thanh tẩy.' },
        TIME_STOP: { name: 'Dừng Thời Gian', cat: 'Dạng Khống Chế', icon: 'buff_6250431.png', sbuff: 49, pt: 2, z: 7, sc: 0.30, dx: 0, dy: 0, buff: false, desc: 'Thời gian đơn vị mang trạng thái này bị ngừng lại, không thể hành động, không thể thanh tẩy.' },
        // TAB_EffectShow 112 / 113 / 128 / 86 / 81 / 3 (Vũ Khí Độc Quyền)
        ACC_UP: { name: 'Tăng Chính Xác', cat: 'Dạng Trạng Thái', icon: 'buff_40.png', sbuff: null, pt: 3, z: -1, sc: 0.30, dx: 0, dy: 0, buff: true, desc: 'Tăng chính xác đối với đơn vị có trạng thái này.' },
        PHYS_GUARD_UP: { name: 'Tăng Miễn Vật Lý', cat: 'Dạng Trạng Thái', icon: 'buff_49.png', sbuff: null, pt: 3, z: -1, sc: 0.30, dx: 0, dy: 0, buff: true, desc: 'Đơn vị mang trạng thái này tăng miễn vật lý.' },
        PHYS_DMG_UP: { name: 'Tăng ST Vật Lý', cat: 'Dạng Trạng Thái', icon: 'buff_31.png', sbuff: null, pt: 3, z: -1, sc: 0.30, dx: 0, dy: 0, buff: true, desc: 'Tăng sát thương vật lý cho đơn vị có trạng thái này.' },
        GUARD_DOWN: { name: 'Giảm Miễn S.Thương', cat: 'Dạng Trạng Thái', icon: 'buff_27.png', sbuff: null, pt: 3, z: -1, sc: 0.30, dx: 0, dy: 0, buff: false, desc: 'Giảm miễn S.Thương cho đơn vị mang trạng thái này.' },
        PHYS_GUARD_DOWN: { name: 'Tăng Chịu ST Vật Lý', cat: 'Dạng Trạng Thái', icon: 'buff_27.png', sbuff: null, pt: 3, z: -1, sc: 0.30, dx: 0, dy: 0, buff: false, desc: 'Tăng sát thương vật lý phải chịu đối với đơn vị có trạng thái này.' },
        INNER_BLEED: { name: 'Nội Thương Mất HP', cat: 'Dạng Rơi HP', icon: 'buff_23.png', sbuff: 4, pt: 2, z: 6, sc: 0.22, dx: 6, dy: -6, buff: false, desc: 'Mỗi lượt tổn thất HP bằng 7% giới hạn HP của người thi triển, không thể cộng dồn.' },
        DAMAGE_SHARE: { name: 'Kết Giới Linh Hồn', cat: 'Tăng Ích',     icon: 'buff_76.png',  sbuff: 17, pt: 3, z:  5, sc: 0.30, dx:   0, dy:   0, buff: true,  desc: 'Chia đều sát thương tấn công giữa tất cả đồng đội còn sống.' },
        DAMAGE_GUARD: { name: 'Hiệp Trợ',       cat: 'Tăng Ích',        icon: 'buff_49.png',  sbuff: 32, pt: 2, z:  5, sc: 0.30, dx:   0, dy:   0, buff: true,  desc: 'Đồng đội bảo hộ hấp thu 50% sát thương gánh chịu thay cho đơn vị này.' },
        DAMAGE_REDUCTION: { name: 'Miễn Sát Thương', cat: 'Tăng Ích',   icon: 'buff_40.png',  sbuff: null, pt: 3, z:  4, sc: 0.30, dx:   0, dy:   0, buff: true,  desc: 'Giảm phần trăm sát thương phải chịu.' },
        // TAB_Buffer 11512110 (Mikasa — Bình Tĩnh Chống Địch), TAB_EffectShow[77]
        CALM: { name: 'Bình Tĩnh', cat: 'Tăng Ích', icon: 'buff_40.png', sbuff: 35, pt: 3, z: 5, sc: 0.30, dx: 0, dy: 0, buff: true, desc: 'Tăng bạo kích, giảm chịu S.Thương đối với đơn vị có trạng thái này; miễn dịch khống chế.' },
        // Nội tại riêng của tướng (HeroPassiveKit.java) — icon và sbuff theo TAB_Buffer Type 86/25/141/135/83/143/144/124/125/126/127/62
        GUARD_ARMOR: { name: 'Giáp Uy Trang', cat: 'Tăng Ích', icon: 'buff_86.png', sbuff: 39, pt: 3, z: 5, sc: 0.30, dx: 0, dy: 0, buff: true, desc: 'Tăng Miễn S.Thương và Kháng Khống Chế, không thể thanh tẩy.' },
        LIFE_STEAL_UP: { name: 'Tăng Hút HP', cat: 'Tăng Ích', icon: 'buff_6250440.png', sbuff: null, pt: 3, z: -1, sc: 0.30, dx: 0, dy: 0, buff: true, desc: 'Hồi HP theo % sát thương gây ra, không thể thanh tẩy.' },
        HIGH: { name: 'HIGH', cat: 'Tăng Ích', icon: 'buff_6250441.png', sbuff: null, pt: 3, z: -1, sc: 0.30, dx: 0, dy: 0, buff: true, desc: 'Mỗi tầng tăng 2% khống chế và 1% tốc độ, tối đa 10 tầng.' },
        ABN_GUARD_UP: { name: 'Tăng Phòng ST Khác Thường', cat: 'Tăng Ích', icon: 'buff_135.png', sbuff: null, pt: 3, z: -1, sc: 0.30, dx: 0, dy: 0, buff: true, desc: 'Giảm sát thương khác thường phải chịu mỗi lần.' },
        CROWN: { name: 'Vương Miện Lấp Lánh', cat: 'Tăng Ích', icon: 'buff_83.png', sbuff: null, pt: 3, z: -1, sc: 0.30, dx: 0, dy: 0, buff: true, desc: 'Tăng chính xác và bạo thương cho Chiến Binh.' },
        DIVINE_RELEASE: { name: 'Giải Phóng Thần Lực', cat: 'Tăng Ích', icon: 'buff_83.png', sbuff: 37, pt: 3, z: 5, sc: 0.30, dx: 0, dy: 0, buff: true, desc: 'Tăng miễn sát thương, kháng khống, chính xác, bạo thương và hút HP cả trận.' },
        HAKI: { name: 'Haki Vũ Trang', cat: 'Tăng Ích', icon: 'buff_4151842.png', sbuff: null, pt: 3, z: -1, sc: 0.30, dx: 0, dy: 0, buff: true, desc: 'Mỗi đòn phải chịu giảm cố định 1% giới hạn HP bản thân.' },
        PIRATE_KING: { name: 'Vua Hải Tặc', cat: 'Tăng Ích', icon: 'buff_4151841.png', sbuff: null, pt: 3, z: -1, sc: 0.30, dx: 0, dy: 0, buff: true, desc: 'Tăng sát thương gây ra cả trận.' },
        HOLY_SEAL: { name: 'Khắc Ấn Chữ Thánh', cat: 'Tăng Ích', icon: 'buff_124.png', sbuff: null, pt: 3, z: -1, sc: 0.30, dx: 0, dy: 0, buff: true, desc: 'Tăng Miễn S.Thương cho tới khi Yhwach thu hồi linh hồn.' },
        SOUL_TAKEN: { name: 'Thu Hồi Linh Hồn', cat: 'Tăng Ích', icon: 'buff_125.png', sbuff: null, pt: 3, z: -1, sc: 0.30, dx: 0, dy: 0, buff: true, desc: 'Linh hồn đã được Yhwach thu hồi.' },
        HOLY_SLAY: { name: 'Thánh Biệt', cat: 'Tăng Ích', icon: 'buff_126.png', sbuff: 43, pt: 3, z: 5, sc: 0.30, dx: 0, dy: 0, buff: true, desc: 'Yhwach tăng sát thương mỗi khi đồng đội mang ấn tử vong.' },
        MAGIC_DMG_UP: { name: 'Tăng ST Ma Pháp', cat: 'Tăng Ích', icon: 'buff_31.png', sbuff: null, pt: 3, z: -1, sc: 0.30, dx: 0, dy: 0, buff: true, desc: 'Tăng sát thương ma pháp gây ra.' },
        DODGE_UP: { name: 'Tăng Né Tránh', cat: 'Tăng Ích', icon: 'buff_72.png', sbuff: null, pt: 3, z: -1, sc: 0.30, dx: 0, dy: 0, buff: true, desc: 'Tăng tỉ lệ né tránh.' },
        DEATH_DELAY: { name: 'Tử Vong Duyên Trì', cat: 'Tăng Ích', icon: 'buff_114.png', sbuff: null, pt: 3, z: -1, sc: 0.30, dx: 0, dy: 0, buff: true, desc: 'Không thể tử vong trong 1 lượt; hết hiệu quả mà chưa hồi đủ phần HP âm thì tử vong.' },
        GEASS: { name: 'Geass', cat: 'Dạng Trạng Thái', icon: 'buff_119.png', sbuff: 40, pt: 3, z: 5, sc: 0.30, dx: 0, dy: 0, buff: false, desc: 'Tăng sát thương ma pháp phải chịu.' },
        YOKAI_MARK: { name: 'Ấn Ký Yêu Lực', cat: 'Dạng Trạng Thái', icon: 'buff_65.png', sbuff: 24, pt: 2, z: 5, sc: 0.30, dx: 0, dy: 0, buff: false, desc: 'Giảm sát thương vật lý gây ra; tử vong khi mang ấn sẽ hồi HP cho phe đối diện.' },
        MIKASA_MARK: { name: 'Ấn Ký Mikasa', cat: 'Tăng Ích', icon: 'buff_59.png', sbuff: null, pt: 3, z: -1, sc: 0.30, dx: 0, dy: 0, buff: true, desc: 'Mỗi lần bị tấn công thêm 1 tầng, mỗi tầng tăng lực công, tối đa 10 tầng.' },
        GOD_SLAYER_MARK: { name: 'Ấn Ký Diệt Thần', cat: 'Dạng Trạng Thái', icon: 'buff_74.png', sbuff: null, pt: 3, z: -1, sc: 0.30, dx: 0, dy: 0, buff: false, desc: 'Mỗi tầng tăng lực công cho Ayanami Rei; đủ 3 tầng thì chịu thêm sát thương.' },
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
        if (uiBatch && unit) { batchOf(unit).codes = activeCodes; return; }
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
        unit.actor.paused = nextSet.has('FREEZE') || nextSet.has('TIME_STOP');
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
                const [ax, ay] = buffAnchorOffset(unit, meta.pt);
                const dir = unit.playerSide ? 1 : -1;
                const ox = ax + (Number(meta.dx) || 0) * dir;
                const oy = ay + (Number(meta.dy) || 0);
                const scale = Number(meta.sc) || HERO_SCALE * 0.88;
                if (code === 'CURSE') {
                    // sbuff_21 is already animated; keep one native Spine instance at its configured anchor.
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

    /** Vẽ lại dải icon buff dưới thanh HP; bỏ qua nếu danh sách không đổi. */
    function paintStatuses(unit) {
        const grouped = unit.groupedStatuses || [];
        const sig = grouped.map(g => `${g.code}*${g.count}`).join(',');
        if (sig === unit._statusSig) return;
        unit._statusSig = sig;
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
    }

    function setStatuses(unit, statuses) {
        if (!unit?.statusEl || !Array.isArray(statuses)) return;
        if (fxHold) {
            fxHold.statuses.set(unit, statuses);
            // Giáp vỡ giữa chiêu thì gỡ vòng khiên ngay, không đợi tới lúc nhả buff
            if (!(unit.shield > 0) && unit.buffFxMap?.has('SHIELD')) {
                syncBuffSpineEffects(unit, (unit.activeStatuses || []).filter(c => c !== 'SHIELD'));
            }
            return;
        }
        const rawList = statuses.filter(Boolean);
        const grouped = groupStatuses(rawList);
        const unique = grouped.map(g => g.code);
        unit.activeStatuses = rawList;
        unit.groupedStatuses = grouped;
        if (uiBatch) batchOf(unit).statuses = true;
        else paintStatuses(unit);
        // Nếu BE đã gỡ SHIELD (hết lượt / bị phá), lập tức đưa giáp ảo về 0 và cập nhật lại thanh HP + giáp ảo đồng bộ
        if ((unit.shield || 0) > 0 && !unique.includes('SHIELD')) {
            unit.shield = 0;
            renderHpAndShield(unit, { hpDropped: false });
        } else {
            if (unit.hpEl) unit.hpEl.classList.toggle('has-shield', (unit.shield || 0) > 0);
        }
        syncBuffSpineEffects(unit, unique);
        if (!uiBatch && typeof refreshBuffInspector === 'function') refreshBuffInspector();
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
        const isFxText = cls === 'buff' || cls === 'debuff' || cls === 'shield';
        if (fxHold && isFxText) {
            fxHold.floats.push([unit, text, cls]);
            return;
        }
        let stackY = null;
        if (fxStack) {
            const st = fxStack.get(unit) || { y: 0, seen: new Set() };
            fxStack.set(unit, st);
            if ((isFxText || cls === 'info') && st.seen.has(text)) return;
            st.seen.add(text);
            stackY = st.y;
            st.y += isFxText || cls === 'info' ? 28 : 36;
        }
        const el = document.createElement('div');
        el.className = `cb-num ${cls}`;
        el.textContent = text;
        if (stackY !== null && cls === 'info') {
            // Tên thiên phú / nội tại dùng chung nhịp bay với chữ buff để các tầng không đè nhau
            el.className = 'cb-num buff';
            el.style.color = '#9fe0ff';
        }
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
        if (stackY !== null) {
            yOff = unit.h + 30 + stackY;
            const ax = a ? a.x : unit.x;
            xOff = Math.max(84, Math.min(W - 84, ax)) - ax; // không để chữ tràn mép màn hình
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
        await animateFor((sec * 1000) / stage.speed, (t) => {
            a.x = sx + (x - sx) * t;
            a.y = sy + (y - sy) * t;
        }, () => skip || closed);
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
    /** Bắt đầu giữ icon + chữ buff/debuff của chiêu đang tung; nhả bằng releaseEffects. */
    function holdEffects() {
        if (!fxHold) fxHold = { statuses: new Map(), floats: [] };
    }

    /** Hiện đồng loạt trong cùng 1 khung hình: hiệu ứng đang giữ + các sự kiện buff/debuff/hồi máu đi kèm. */
    function releaseEffects(events = []) {
        const hold = fxHold;
        fxHold = null;
        fxStack = new Map();
        uiBatch = new Map();
        try {
            if (hold) {
                hold.statuses.forEach((list, unit) => { if (!unit.actor?.dead) setStatuses(unit, list); });
                hold.floats.forEach(([unit, text, cls]) => { if (unit.hp > 0) floatNum(unit, text, cls); });
            }
            events.forEach(e => applyResult(e));
        } finally {
            fxStack = null;
            flushUiBatch();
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
            unit._statusSig = '';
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
    function prepareCutIn() {
        if (closed) return;
        const hostEl = field || root;
        if (!bigMoveDownOverlay) {
            bigMoveDownOverlay = createUiSpineOverlay(hostEl, 34, 1.0, { overlay: true, band: [785, 150] });
            bigMoveDownOverlay?.stage.loadData('uieffect_56', UI_FX_DIR).catch(() => {});
        }
        if (!bigMoveUpOverlay) {
            bigMoveUpOverlay = createUiSpineOverlay(hostEl, 37, 1.0, { overlay: true, band: [795, 150] });
            bigMoveUpOverlay?.stage.loadData('uieffect_55', UI_FX_DIR).catch(() => {});
        }
    }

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
        prepareCutIn();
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
            const d56 = await bigMoveFallback(56);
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
            const d55 = await bigMoveFallback(55);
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

    async function ensurePerfAssetsLoaded(pfObj) {
        if (skip || closed || !pfObj) return;
        const ids = [...perfEffectIds(pfObj)];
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
            const sign = sideSign(actor);
            const cx = (sx + ex) / 2 + sign * Math.abs(dx) * 0.375;
            const cy = (sy + ey) / 2 + Math.abs(dy) * 0.375;
            await animateFor((frameCount * 1000) / 60 / stage.speed, (t) => {
                if (curved) {
                    const q = 1 - t;
                    projectile.x = q * q * sx + 2 * q * t * cx + t * t * ex;
                    projectile.y = q * q * sy + 2 * q * t * cy + t * t * ey;
                } else {
                    projectile.x = sx + dx * t;
                    projectile.y = sy + dy * t;
                }
            }, () => skip || closed);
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
        const targets = [...new Set(hits.filter(h => !isSplashHit(h)).map(h => h.targetUnitId))].map(id => units.get(id)).filter(Boolean);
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

    /** Đòn lan (TAB_Effect Type 103, mã diễn hoạt 0): thuộc chiêu gốc, không phải một lượt đánh riêng. */
    const isSplashHit = (e) => e?.type === 'PASSIVE_TRIGGER' && String(e.message || '').includes('] bắn lan ');
    /** Sát thương phụ khác có mã diễn hoạt 0 trong TAB_Effect (Type 88 phản thương, 52 kích nổ ấn ký, cảm điện): chỉ hiện số. */
    const NO_PERFORM_HITS = new Set(['Phản Thương', 'Ấn Ký Sứ Đồ', 'Cảm Điện', 'Volumen hydrargyrum', 'Bảo Thạch Ma Thuật']);

    /**
     * Phát chiêu dựa trên EffectPerfor khi tướng không có Spine (vd: Gojo 52517).
     * Vẫn chạy cut-in, SceneEffect, StartEffect và hiệu ứng lĩnh vực; kết quả chiến đấu
     * được áp dụng theo event backend như bình thường.
     */
    async function performDetachedAction(ev, hits, actionKind, actor, target) {
        const isChaseSkill = specialPerf(actor, ev);
        const pf = isChaseSkill
            ? isChaseSkill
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

    async function performAction(ev, group, actionKind = ev.type, trailing = []) {
        const hits = group.filter(g => g.type !== 'DEATH');
        const deaths = group.filter(g => g.type === 'DEATH');
        // Buff/debuff của chiêu và các hiệu ứng phát sinh ngay sau nó (trailing) chỉ hiện khi thi triển xong, tất cả cùng lúc
        holdEffects();
        const settle = async () => {
            const hasFx = trailing.length > 0 || fxHold?.floats.length > 0;
            releaseEffects(trailing);
            await Promise.all([dieAll(deaths), hasFx ? wait(0.45) : null]);
        };
        const actor = units.get(ev.actorUnitId);
        const a = actor?.actor;
        if (skip || !actor || actor.hp <= 0 || a?.dead) {
            hits.forEach(h => applyResult(h, { showHealFx: false }));
            await settle();
            return;
        }
        const target = units.get(ev.targetUnitId);
        if (!a) {
            await performDetachedAction(ev, hits, actionKind, actor, target);
            await settle();
            return;
        }
        // Hỗ trợ hiệu ứng riêng cho chiêu truy kích (vd: Gojo Lục Nhãn 52517310) & chiêu đa giai đoạn (Kirito/Asta/Orihime/Sesshomaru/Dạ Ma Nữ)
        const isChaseSkill = specialPerf(actor, ev);
        const pf = isChaseSkill
            ? isChaseSkill
            : (actor.perf[ACTION_PERF[actionKind]] || (actionKind === 'BASIC_ATTACK' ? (fx.basic || {}) : {}));
        const stageList = (Array.isArray(pf.stages) && pf.stages.length) ? [pf, ...pf.stages] : [pf];

        // Chờ nạp đủ seffect của chiêu trước khi chạy frame 0 để không bị lệch nhịp mạng ở lượt 1
        await ensurePerfAssetsLoaded(pf);
        if (skip || closed) {
            hits.forEach(h => applyResult(h, { showHealFx: false }));
            await settle();
            return;
        }

        const usedDark = stageList.some(sp => Boolean(sp.dark));
        const usedCam = stageList.some(sp => Boolean(sp.cam));
        const activeParticipantIds = new Set([actor.unitId, ...hits.map(h => h.targetUnitId).filter(Boolean)]);
        setActorHudVisible(actor, false);
        if (pf.dark) { setDark(true); setOutFightBlack(true, activeParticipantIds); }
        if (pf.cam) setCameraZoom(true, actor);
        const isGojoRedCounter = String(ev.skillName || '').includes('Phản Chuyển-Hách');
        const allowBig = (actionKind === 'ULTIMATE' || actionKind === 'ACTIVE_SKILL' || isChaseSkill)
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
        const mainHits = hits.filter(h => !isSplashHit(h));
        const dest = moveDest(pf, actor, target, mainHits);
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
                    await flyProjectiles(spf, actor, mainHits, anim);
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
            if (isFirstStage && (actionKind === 'ULTIMATE' || actionKind === 'ACTIVE_SKILL' || isChaseSkill)) {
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
        await settle();
    }

    // Chờ (tối đa 8 giây) đủ hai đội, trang bị và mấy chiêu đầu rồi mới mở màn chờ để tất cả hiện cùng lúc
    prepareCutIn();
    const frontStages = [supUpStage, bigMoveDownOverlay?.stage, bigMoveUpOverlay?.stage].filter(Boolean);
    loading.watchEffects([stage, ...frontStages]);
    mustLoad.push(skillBarFx24P, ...buffSpineCache.values(), ...frontStages.map(s => s.settled()));
    await Promise.race([Promise.all(mustLoad), sleep(8000)]);
    plan.forEach((p) => { if (!p.support) stage.touch(p.dir + p.model); });
    trimBattleStage(session.core);
    stage.covered = false;
    await nextFrame();
    await nextFrame(); // sân đấu đã vẽ đủ ít nhất một khung phía sau màn chờ
    if (!closed) setNavVisible(true);
    await loading.close();
    noteBattleOpen(performance.now() - openedAt);
    // Âm thanh nạp sau hình: điện thoại chỉ mở được 6 kết nối cùng lúc, để trước sẽ chặn đường của ảnh
    AudioEngine.preloadBattleAudio([...(report.initialUnits || []), report.playerReinforcement, report.enemyReinforcement].filter(Boolean), fx);
    let fighting = true;
    void loadInOrder(plan.filter(p => p.cast > OPENING_CASTS).map(p => () => loadPlanned(p)), LOW_GFX ? 1 : 2, () => closed || skip || !fighting);
    await wait(0.3);

    // ------------------------------------------------ vòng phát
    const evs = [...(report.events || [])]; // bản sao: takeSplash rút sự kiện khỏi danh sách phát
    // Thor/Belldandy emit DAMAGE_SHARED result records, never attacker actions.
    // Buffer them with the originating active action so recipients take damage on the same impact frame.
    const pendingSharedDamageEvents = [];
    const isSharedDamageEvent = (event) => event?.type === 'DAMAGE_SHARED'
        && ['Kết Giới Linh Hồn', 'Tia Chớp Hiệp Trợ'].includes(String(event.skillName || ''))
        && event.targetUnitId && Number(event.amount) > 0;
    const isPassiveStrike = (e) => e.type === 'PASSIVE_TRIGGER' && Number(e.amount) > 0
        && !isSplashHit(e) && !NO_PERFORM_HITS.has(e.skillName)
        && units.has(e.actorUnitId) && units.has(e.targetUnitId)
        && units.get(e.actorUnitId).playerSide !== units.get(e.targetUnitId).playerSide;
    // Sự kiện thuộc đầu lượt của tướng kế tiếp, không phải hệ quả của chiêu vừa tung
    const isNextTurnEvent = (e, casterId) => {
        if (e.skillName === 'Né tránh') {
            const caster = units.get(casterId);
            return !caster?.name || !String(e.message || '').includes(`né tránh đòn đánh của ${caster.name}`);
        }
        if (e.actorUnitId === casterId) return false;
        return e.skillName === 'Tịnh Hóa' || (e.skillName === 'Tái Sinh' && e.type === 'HEAL')
            || (e.skillName === 'Vũ Khí Độc Quyền' && e.appliedStatus === 'PHYS_DMG_UP')
            || ['Sức Mạnh Từ Chối', 'Kabala-Malkuth', 'Raphael'].includes(e.skillName)
            || (e.skillName === 'Giác Ngộ Anh Hùng' && e.type === 'PASSIVE_TRIGGER');
    };
    const isEffectEvent = (e, casterId) => (e.type === 'BUFF' || e.type === 'HEAL' || e.type === 'PASSIVE_TRIGGER')
        && !String(e.actorUnitId || '').includes(':')
        && !supportCastKind(e) && !isPassiveStrike(e) && !isNextTurnEvent(e, casterId);
    /** Các buff/debuff/hồi máu liền sau vị trí `from`, để hiện chung một lượt. */
    const effectsAfter = (from, casterId) => {
        const out = [];
        while (from + 1 + out.length < evs.length && isEffectEvent(evs[from + 1 + out.length], casterId)) {
            out.push(evs[from + 1 + out.length]);
        }
        return out;
    };
    /**
     * Rút các đòn lan của chiêu vừa gom (kèm DEATH ngay sau) để trừ HP cùng nhịp trúng đòn, như runChufaEffectById với `byeffectid`.
     * Bỏ qua được buff / hồi máu xen giữa, trừ khi chúng thuộc cùng mục tiêu (giữ đúng thứ tự HP).
     */
    const takeSplash = (from, casterId) => {
        const out = [];
        const skipped = new Set();
        for (let j = from + 1; j < evs.length;) {
            const e = evs[j];
            if (isSplashHit(e) && e.actorUnitId === casterId && !skipped.has(e.targetUnitId)) {
                do { out.push(evs.splice(j, 1)[0]); } while (evs[j]?.type === 'DEATH' && evs[j].targetUnitId === e.targetUnitId);
            } else if (isEffectEvent(e, casterId)) {
                skipped.add(e.targetUnitId);
                j++;
            } else break;
        }
        return out;
    };
    const isDomainOpening = (e) => e.type === 'BUFF' && String(e.skillName || '').startsWith('Triển khai {');
    function playVehicleOpening(ev) {
        const veh = isFoeSource(ev.actorUnitId) ? foeVehicle : myVehicle;
        const animIdx = Math.max(1, Math.min(4, Number(String(ev.actorUnitId || '').split(':')[2] || veh.spec?.animation || 1)));
        if (!veh.buffFx) return;
        const animName = `animation_${animIdx}`;
        const picked = veh.buffFx.findAnimation(animName) ? animName : (veh.buffFx.animations[0]?.name || 'animation_1');
        stage.addEffect(veh.buffFx, picked, W / 2, H * 0.50, { scale: 0.95, flip: veh.isFoe, loop: false, hold: false, z: 22 });
    }
    /** Dữ liệu tướng Viện Quân lúc vào sân (chưa có hình Spine và thanh HP). */
    function buildReliefUnit(ev) {
        const targetSlot = Math.max(0, Math.min(8, Number(ev.amount) || 0));
        const veh = String(ev.actorUnitId || '').startsWith('E_') ? foeVehicle : myVehicle;
        const [tx, ty] = SLOT_FEET[(veh.isFoe ? 10 : 1) + targetSlot] || [258, 581];
        const snap = veh.snap || {
            unitId: ev.actorUnitId || 'P_RELIEF',
            playerSide: !veh.isFoe,
            slotIndex: targetSlot,
            name: 'Viện Quân',
            level: 1,
            maxHp: Math.max(1, Number(ev.targetHpAfter) || 1),
            currentHp: Math.max(1, Number(ev.targetHpAfter) || 1),
            shield: Number(ev.targetShieldAfter) || 0,
        };
        return {
            ...snap,
            slotIndex: targetSlot,
            hp: Number(ev.targetHpAfter) || snap.currentHp || snap.maxHp,
            shield: Number(ev.targetShieldAfter) || snap.shield || 0,
            max: Math.max(1, snap.maxHp || Number(ev.targetHpAfter) || 1),
            model: veh.meta?.rawModel || null,
            modelKey: veh.meta?.modelKey || '',
            portraitModelKey: veh.meta?.modelKey || '',
            heroId: veh.meta?.heroId || 0,
            perf: veh.meta?.perf || {},
            anchor: (veh.meta?.modelKey && (anchors[veh.meta.modelKey] || anchors[veh.meta.modelKey.split('_')[0]])) || null,
            x: tx,
            y: ty,
            h: 150,
        };
    }
    /** Bỏ qua: không diễn nốt, chỉ tổng kết từ báo cáo để màn kết quả (MVP, Số Liệu) đủ Viện Quân và đủ sát thương cả trận. */
    function settleSkippedBattle() {
        dealt.clear();
        for (const e of (report.events || [])) {
            if (e.type === 'REINFORCEMENT_ENTER') {
                const relief = buildReliefUnit(e);
                if (!units.has(relief.unitId)) units.set(relief.unitId, relief);
            }
            const from = units.get(e.actorUnitId);
            const to = units.get(e.targetUnitId);
            if (e.type !== 'HEAL' && e.amount > 0 && from && to && from.playerSide !== to.playerSide) {
                dealt.set(e.actorUnitId, (dealt.get(e.actorUnitId) || 0) + e.amount);
            }
        }
    }
    const playEvents = async () => {
    for (let i = 0; i < evs.length && !closed && !skip; i++) {
        const ev = evs[i];
        if (ev.type === 'ROUND_START') {
            banner(`Hiệp ${ev.round}`);
            if (ui) ui.text('Text_round_num', `${ev.round}/15`);
            for (const hud of Object.values(sideHud)) {
                paintDuelRoundBadges(hud, ev.round);
                paintArtifactBar(hud, ev.round);
                paintSupportAnger(hud, ev.round);
            }
            await wait(0.55);
            // Hiệu quả đầu trận / đầu hiệp của cả hai phe (thiên phú, khiên, nội tại, Chiến Xa) hiện cùng 1 lúc;
            // Lĩnh Vực của Gojo là chiêu có diễn hoạt riêng nên phát ngay sau đó.
            const opening = [];
            const vehicles = [];
            const domains = [];
            while (i + 1 < evs.length) {
                const n = evs[i + 1];
                if (n.type === 'SUPPORT_VEHICLE_BUFF') vehicles.push(n);
                else if (isDomainOpening(n)) domains.push(n);
                else if (isEffectEvent(n, null)) opening.push(n);
                else break;
                i++;
            }
            if (vehicles.length && !skip && stage) {
                setDark(true);
                banner([...new Set(vehicles.map(v => v.skillName || 'Thần Giáp Cơ'))].join(' • '));
                vehicles.forEach(playVehicleOpening);
            }
            if (opening.length) releaseEffects(opening);
            if (opening.length || vehicles.length) await wait(0.95);
            if (vehicles.length) setDark(false);
            for (const casterId of new Set(domains.map(d => d.actorUnitId))) {
                const group = domains.filter(d => d.actorUnitId === casterId);
                await performAction(group[0], group, 'ULTIMATE');
                await interTurnPause();
            }
            continue;
        }
        if (ev.type === 'BATTLE_END') break;
        // ---- Viện Quân (tướng thứ 6) từ Chiến Xa nhảy xuống thế chỗ đồng đội vừa gục ngã (REINFORCEMENT_ENTER)
        if (ev.type === 'REINFORCEMENT_ENTER') {
            const targetSlot = Math.max(0, Math.min(8, Number(ev.amount) || 0));
            const veh = String(ev.actorUnitId || '').startsWith('E_') ? foeVehicle : myVehicle;
            const kSlot = (veh.isFoe ? 10 : 1) + targetSlot;
            const [tx, ty] = SLOT_FEET[kSlot] || [258, 581];
            const unit = buildReliefUnit(ev);
            if (veh.fxActor && veh.fxActor.st && veh.fxActor.data?.findAnimation?.('out')) {
                veh.fxActor.st.setAnimation(0, 'out', false);
            }
            if (veh.standActor) {
                veh.standActor.done = true;
                veh.standActor = null;
            }
            if (stage && veh.data) {
                const startX = skip ? tx : veh.heroX;
                const startY = skip ? ty : veh.heroY;
                unit.actor = stage.addActor(veh.data, startX, startY, veh.isFoe);
                unit.actor.homeX = tx;
                unit.actor.homeY = ty;
                const headY = unit.anchor?.head?.[1];
                unit.h = (typeof headY === 'number' && headY > 60)
                    ? Math.max(90, Math.min(260, headY * HERO_SCALE))
                    : unit.actor.h;
                unit.actor.st.addListener({ event: (_e, se) => { if (unit.onEvent) unit.onEvent(se.data.name); } });
                if (!skip) {
                    if (veh.data.findAnimation('linkb')) {
                        unit.actor.st.setAnimation(0, 'linkb', false);
                        unit.actor.st.addAnimation(0, 'holdon', true, 0);
                    }
                    await moveTo(unit, tx, ty, 0.36);
                    unit.actor.scale = HERO_SCALE;
                    if (veh.data.findAnimation('holdon')) unit.actor.st.setAnimation(0, 'holdon', true);
                } else {
                    unit.actor.x = tx;
                    unit.actor.y = ty;
                }
            }
            attachUnitHud(unit, tx, ty, targetSlot);
            units.set(unit.unitId, unit);
            if (!skip) {
                floatNum(unit, 'Viện Quân!', 'buff');
                if (veh.fxActor) {
                    setTimeout(() => { if (veh.fxActor) veh.fxActor.done = true; }, 450);
                }
                await wait(0.32);
            } else if (veh.fxActor) {
                veh.fxActor.done = true;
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
                if (isSharedDamageEvent(n) || (n.type === ev.type && n.skillName === ev.skillName && n.actorUnitId === ev.actorUnitId) || n.type === 'DEATH') {
                    group.push(n); i++;
                } else break;
            }
            const actorTag = String(ev.actorUnitId || '');
            const isFoeCast = isFoeSource(actorTag);
            const castHud = hudOf(actorTag);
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
                const slotCard = castHud.duelHoles[slotIdx]?.card || null;
                const activeSlotEl = castHud.duelSlots[slotIdx];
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
                    isPlayer: !isFoeCast,
                });

                const [startDataList, auxDataList, hitData] = await Promise.all([
                    Promise.all(startList.map(([sid]) => stage.loadData(`seffect_${sid}`, FX_DIR).catch(() => null))),
                    Promise.all(auxList.map(([aid]) => stage.loadData(`seffect_${aid}`, FX_DIR).catch(() => null))),
                    hitCfg ? stage.loadData(`seffect_${hitCfg[0]}`, FX_DIR).catch(() => null) : Promise.resolve(null),
                    // Giai đoạn 1 chuẩn UIFight.lua:1418–1503: lá bài thật bay lên phóng to rõ mặt quái thú
                    animateDuelCardLaunch(fxCfg, cardQuality, slotCard, isFoeCast),
                ]);

                if (closed || skip) break;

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
                        flip: isFoeCast,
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
                let hasOpponentTarget = false;
                for (const g of group) {
                    if (g.type === 'DEATH' || !g.targetUnitId || seenHitTargets.has(g.targetUnitId)) continue;
                    seenHitTargets.add(g.targetUnitId);
                    const tu = units.get(g.targetUnitId);
                    if (!tu) continue;
                    const isOpponent = tu.playerSide === isFoeCast;
                    if (isOpponent) hasOpponentTarget = true;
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
                    if (hitData && isOpponent) {
                        const [hx, hy] = hitPoint(tu, fxCfg.hitType || 1);
                        stage.addEffect(hitData, `animation_${hitCfg[2] ?? 0}`, hx, hy, {
                            scale: HERO_SCALE,
                            z: 26,
                            flip: !tu.playerSide,
                        });
                    }
                }

                flashScreen(hasOpponentTarget ? 'rgba(96,165,250,.46)' : 'rgba(110,255,160,.34)');
                if (hasOpponentTarget) shake(10);
                const duelDeaths = [];
                holdEffects();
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
                paintDuelRoundBadges(castHud, ev.round, true); // gỡ luôn viền sáng của ô vừa dùng
                releaseEffects();
                await dieAll(duelDeaths);
                continue;
            }
            // Thần Khí (ARTIFACT_SKILL) — chuẩn 100% Weapon.lua:6,165,198,315 (self.heroScale = 0.6, start = 0.6*150/100 = 0.90, hit = 0.60, Dark = 1)
            const artFx = artifactFxOf(actorTag.startsWith('ARTIFACT:') ? actorTag : `ARTIFACT:${equippedArtId || 1}`);
            if (!isDuel && stage && !skip) {
                const artActor = castHud.artActor;
                if (artActor?.data.findAnimation('att')) { // Weapon.lua:att
                    artActor.st.setAnimation(0, 'att', false);
                    artActor.st.addAnimation(0, 'holdon', true, 0);
                }
                setDark(true);
                paintArtifactBar(castHud, ev.round, true);
                playSfx('artifact');
                showSkillBanner(ev.skillName || 'Thần Khí', {
                    iconUrl: `/classic-game/res/icon/Magic/magic_${artFx.icon}.png`,
                    isPlayer: !isFoeCast,
                });
                const [sData, hData] = await Promise.all([
                    stage.loadData(`seffect_${artFx.start[0]}`, FX_DIR).catch(() => null),
                    artFx.hit ? stage.loadData(`seffect_${artFx.hit[0]}`, FX_DIR).catch(() => null) : null,
                ]);
                let artImpactFired = false;
                let resolveArtImpact = null;
                const artImpactP = new Promise(r => { resolveArtImpact = r; });
                let artDur = 1.1;
                // Ảo Hóa có hiệu ứng dài (tới hơn 2 giây): sát thương nổ đúng mốc qishou và chờ hiệu ứng chạy hết
                const isSkin = artFx.icon > 60005;
                let artDone = null;
                const artDoneP = new Promise(r => { artDone = r; });
                if (sData && !closed) {
                    const artAnim = `animation_${artFx.start[2]}`;
                    artDur = Math.max(0.8, animDuration(sData, artAnim) || 1.1);
                    // Weapon.lua:165 & 198: StartEffectType=3 (tâm đội hình địch 560,633), scale = 0.6 * StartEffectCorrect / 100 = 0.90
                    const artX = artFx.mid ? W / 2 : (isFoeCast ? 150 : 560);
                    if (artFx.more) {
                        stage.addEffect(sData, `animation_${artFx.more[2]}`, artX, 633, {
                            flip: isFoeCast, scale: (WEAPON_HERO_SCALE * artFx.sc) / 100, z: 22,
                        });
                    }
                    if (artFx.scene) stage.addEffect(sData, `animation_${artFx.scene[2]}`, W / 2, H / 2, { scale: 0.3, z: 23 }); // Weapon.lua:att
                    stage.addEffect(sData, artAnim, artX, 633, {
                        flip: isFoeCast && !artFx.fixed,
                        scale: (WEAPON_HERO_SCALE * (artFx.sc || 150)) / 100,
                        z: Number(artFx.start[1]) < 0 ? -3 : 22,
                        onComplete: () => artDone(),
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
                await Promise.race([artImpactP, wait(isSkin ? artDur : Math.min(0.65, artDur * 0.45))]);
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
                holdEffects();
                for (const g of group) {
                    if (g.type === 'DEATH') artDeaths.push(g);
                    else applyResult(g);
                }
                await wait(Math.max(0.45, Math.min(0.85, artDur * 0.45)));
                if (isSkin && sData && !closed) await Promise.race([artDoneP, wait(artDur)]);
                setDark(false);
                releaseEffects();
                await dieAll(artDeaths);
                continue;
            }
            playSfx(isDuel ? 'dueldisk' : 'artifact');
            flashScreen(isDuel ? 'rgba(96,165,250,.55)' : 'rgba(251,191,36,.58)');
            showSkillBanner(ev.skillName || (isDuel ? 'Duel Disk' : 'Thần Khí'), { isPlayer: !isFoeCast });
            shake(8);
            await wait(0.35);
            const fallbackDeaths = [];
            holdEffects();
            for (const g of group) {
                if (g.type === 'DEATH') fallbackDeaths.push(g);
                else applyResult(g);
            }
            await wait(0.35);
            releaseEffects();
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
                const castHud = hudOf(ev.actorUnitId);
                castHud.supportEl?.classList.add('cb-sup-casting');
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
                paintSupportAnger(castHud, ev.round, true); // Hearten.lua:38-40: xóa sạch 4 vạch nộ ngay tại mốc faqi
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
                castHud.supportEl?.classList.remove('cb-sup-casting');
            } else {
                paintSupportAnger(hudOf(ev.actorUnitId), ev.round, true);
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
                    isPlayer: !isFoeSource(ev.actorUnitId),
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
                        + `transform:translateX(${isFoeSource(ev.actorUnitId) ? 720 : -720}px);`
                        + 'opacity:0;transition:transform .24s cubic-bezier(.16,1,.3,1),opacity .2s ease;';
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
                    cutInEl.style.transform = `translateX(${isFoeSource(ev.actorUnitId) ? -720 : 720}px)`;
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
            group.push(...takeSplash(i, ev.actorUnitId));
            const trailing = effectsAfter(i, ev.actorUnitId);
            i += trailing.length;
            await performAction(ev, group, ev.type, trailing);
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
            const trailing = effectsAfter(i, ev.actorUnitId);
            i += trailing.length;
            await performAction(ev, group, supKind, trailing);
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
            const trailing = effectsAfter(i, ev.actorUnitId);
            i += trailing.length;
            const actU = units.get(ev.actorUnitId);
            const tgtU = units.get(ev.targetUnitId);
            if (!skip && actU?.actor && !actU.actor.dead && tgtU?.actor && !tgtU.actor.dead && isPassiveStrike(ev)) {
                if (ev.skillName === 'Truy Kích' || ev.skillName === 'Bạo Truy') {
                    floatNum(actU, `${ev.skillName}!`, 'counter');
                }
                // Đòn đánh thêm phát trọn động tác đánh thường (đủ nhịp trúng đòn, đạn bay, quay về), không cắt ngang
                await performAction(ev, group, specialPerf(actU, ev) ? 'PASSIVE_TRIGGER' : 'BASIC_ATTACK', trailing);
                continue;
            }
            releaseEffects([...group.filter(g => g.type !== 'DEATH'), ...trailing]);
            await dieAll(passiveDeaths);
            await wait(trailing.length ? 0.5 : 0.35);
            continue;
        }
        // Hồi máu / buff lẻ: gom cùng các hiệu ứng liền sau để hiện một lượt
        if (isEffectEvent(ev, ev.actorUnitId)) {
            const batch = [ev, ...effectsAfter(i, ev.actorUnitId)];
            i += batch.length - 1;
            releaseEffects(batch);
            await wait(batch.length > 1 ? 0.5 : 0.32);
            continue;
        }
        // bị động / sát thương theo lượt / choáng...
        applyResult(ev);
        await wait(ev.type === 'DOT_TICK' || ev.type === 'PASSIVE_TRIGGER' ? 0.35 : 0.25);
    }
    };
    // Bấm Bỏ qua là sang kết quả ngay (UIFight.lua:closeUI), không chờ chiêu đang tung và các lượt còn lại
    await Promise.race([playEvents(), skipPressed]);

    if (closed) return;
    if (skip) settleSkippedBattle();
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
    fighting = false;
    if (!skip) {
        units.forEach(u => { if (u.actor && !u.actor.dead && u.playerSide === report.victory) play(u, 'win', true); });
        await sleep(900);
    }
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
        const srcStats = newSourceStats();
        for (const ev of (report.events || [])) {
            const amt = Number(ev?.amount) || 0;
            if (amt <= 0) continue;
            const actId = String(ev.actorUnitId || '');
            const actU = ev.actorUnitId ? units.get(ev.actorUnitId) : null;
            const tgtU = ev.targetUnitId ? units.get(ev.targetUnitId) : null;
            if (addSourceStats(srcStats, ev, tgtU)) continue;
            if (ev.type === 'HEAL') {
                if (actU) healMap.set(actU.unitId, (healMap.get(actU.unitId) || 0) + amt);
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
            rows.push(...sourceRows(isPlayer ? srcStats.my : srcStats.foe, isPlayer ? {
                artName: equippedArtifact?.displayName || equippedArtifact?.name, artLevel: equippedArtifact?.skillLv, artIcon: equippedArtifact?.shape || equippedArtifact?.icon,
                duelLevel: duelOverview?.level,
                supName: deployedSupport?.name, supLevel: deployedSupport?.lv, supIcon: deployedSupport?.icon,
            } : foeSourceInfo(report)));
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
        setNavVisible(false);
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
            document.dispatchEvent(new CustomEvent('classic:battle-end', { detail: { victory: Boolean(report.victory) } }));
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
                } else if ((!actorU || actorU.playerSide) && targetU && !targetU.playerSide && !String(ev.actorUnitId || '').endsWith(':E')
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
        if (supUpStage) { supUpStage.dispose(); supUpStage = null; }
        if (resultSpine) { resultSpine.dispose(); resultSpine = null; }
        releaseStage();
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
    const srcStats = newSourceStats();
    for (const ev of (report.events || [])) {
        const amt = Number(ev?.amount) || 0;
        if (amt <= 0) continue;
        const actId = String(ev.actorUnitId || '');
        const actU = ev.actorUnitId ? units.get(ev.actorUnitId) : null;
        const tgtU = ev.targetUnitId ? units.get(ev.targetUnitId) : null;
        if (addSourceStats(srcStats, ev, tgtU)) continue;
        if (ev.type === 'HEAL') {
            if (actU) healMap.set(actU.unitId, (healMap.get(actU.unitId) || 0) + amt);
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
        rows.push(...sourceRows(isPlayer ? srcStats.my : srcStats.foe, isPlayer ? {} : foeSourceInfo(report)));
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
