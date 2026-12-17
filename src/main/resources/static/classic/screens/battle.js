// Classic — màn trận đánh gốc (UIFight) phát lại BattleReport của backend bằng Spine 3.5 tướng gốc.
// Bố cục ô đứng: Panel_hero_1..18 của UIFight.csb (1–9 phe mình, 10–18 phe địch; 1–3 hàng đầu, trên → dưới).
// Thời điểm trúng đòn: sự kiện Spine "faqi_*" / "chufa_*" trong động tác (như Hero.lua gốc), không có thì 50%.
/* global spine */

import { mountHvbvScreen } from '../engine/csb-ui.js';
import { modelFor } from '../core/hero-map.js';
import { packIcon } from '../engine/icon-pack.js';
import { FX_DIR, HERO_SCALE, SpineStage, loadEffects } from '../engine/spine-stage.js';

const W = 720;
const H = 1280;
// Toạ độ chân (Image_hero_line_k) theo UIFight.csb gốc — dùng khi chưa có bố cục trong gói
const SLOT_FEET = {
    1: [258, 712], 2: [258, 581], 3: [258, 436], 4: [156, 712], 5: [156, 581], 6: [156, 436], 7: [55, 712], 8: [55, 581], 9: [55, 436],
    10: [462, 712], 11: [462, 581], 12: [462, 436], 13: [565, 712], 14: [565, 581], 15: [565, 436], 16: [667, 712], 17: [667, 581], 18: [667, 436],
};
const MVP_DIR = '/classic-game/res/icon/HeroMvp/';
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
const MUTE_STORAGE_KEY = 'hvbv_battle_muted';

// Bộ âm thanh chiến đấu tổng hợp WebAudio nhẹ (không cần file mp3 ngoài)
let _audioCtx = null;
function playSfx(kind) {
    try {
        if (localStorage.getItem(MUTE_STORAGE_KEY) === '1') return;
        const AC = window.AudioContext || window.webkitAudioContext;
        if (!AC) return;
        if (!_audioCtx) _audioCtx = new AC();
        if (_audioCtx.state === 'suspended') _audioCtx.resume().catch(() => {});
        const now = _audioCtx.currentTime;
        const osc = _audioCtx.createOscillator();
        const gain = _audioCtx.createGain();
        osc.connect(gain);
        gain.connect(_audioCtx.destination);
        const presets = {
            hit: { type: 'triangle', f0: 210, f1: 75, dur: 0.09, vol: 0.14 },
            crit: { type: 'sawtooth', f0: 390, f1: 110, dur: 0.16, vol: 0.18 },
            heal: { type: 'sine', f0: 460, f1: 780, dur: 0.18, vol: 0.12 },
            ult: { type: 'sawtooth', f0: 150, f1: 520, dur: 0.24, vol: 0.16 },
            artifact: { type: 'sine', f0: 320, f1: 880, dur: 0.28, vol: 0.18 },
            win: { type: 'triangle', f0: 440, f1: 880, dur: 0.35, vol: 0.16 },
            lose: { type: 'sawtooth', f0: 240, f1: 90, dur: 0.35, vol: 0.14 },
        };
        const p = presets[kind] || presets.hit;
        osc.type = p.type;
        osc.frequency.setValueAtTime(p.f0, now);
        osc.frequency.exponentialRampToValueAtTime(Math.max(20, p.f1), now + p.dur);
        gain.gain.setValueAtTime(p.vol, now);
        gain.gain.exponentialRampToValueAtTime(0.001, now + p.dur);
        osc.start(now);
        osc.stop(now + p.dur + 0.01);
    } catch { /* bỏ qua nếu trình duyệt chặn audio */ }
}

const CSS = `
.cb-root{position:absolute;inset:0;z-index:1400;background:#000}
.cb-hud-hp{position:absolute;width:86px;height:9px;margin-left:-43px;background:rgba(0,0,0,.65);border:1px solid #000;border-radius:3px;overflow:hidden;pointer-events:none}
.cb-hud-hp i{position:absolute;left:0;top:0;bottom:0;background:linear-gradient(#7dff6a,#2fae1e);transition:width .25s}
.cb-hud-hp.enemy i{background:linear-gradient(#ff7a6a,#c3261c)}
.cb-hud-hp b{position:absolute;left:0;top:0;bottom:0;background:rgba(255,255,255,.55);transition:width .6s .15s}
.cb-status{position:absolute;display:flex;justify-content:center;gap:2px;max-width:126px;transform:translateX(-50%);pointer-events:none;white-space:nowrap;z-index:3}
.cb-status i{display:grid;place-items:center;min-width:17px;height:17px;padding:0 2px;border:1px solid rgba(255,255,255,.72);border-radius:4px;background:rgba(10,12,20,.82);font:11px/1 system-ui;font-style:normal;text-shadow:0 1px 2px #000;box-shadow:0 1px 3px #000}
.cb-name{position:absolute;width:100px;margin-left:-50px;overflow:hidden;text-overflow:ellipsis;text-align:center;font:700 13px system-ui;color:#fff;text-shadow:0 0 3px #000,0 0 3px #000;pointer-events:none;white-space:nowrap}
.cb-num{position:absolute;width:200px;margin-left:-100px;text-align:center;font:900 34px system-ui;pointer-events:none;
  text-shadow:0 0 3px #000,0 0 4px #000,2px 2px 0 #000;animation:cbUp 1s ease-out forwards}
.cb-num.dmg{color:#ffe14a}.cb-num.crit{color:#ff5b3a;font-size:44px}.cb-num.heal{color:#6dff6d}.cb-num.info{color:#9fe0ff;font-size:24px}
@keyframes cbUp{0%{transform:translateY(0) scale(.6);opacity:0}15%{transform:translateY(-10px) scale(1.15);opacity:1}100%{transform:translateY(-70px) scale(1);opacity:0}}
.cb-banner{position:absolute;left:0;right:0;text-align:center;font:900 52px system-ui;color:#ffe873;text-shadow:0 0 6px #000,3px 3px 0 #7a3a00;pointer-events:none;animation:cbBan 1.1s ease-out forwards}
@keyframes cbBan{0%{transform:scale(2);opacity:0}20%{transform:scale(1);opacity:1}80%{opacity:1}100%{opacity:0}}
.cb-result{position:absolute;inset:0;display:grid;place-items:center;background:rgba(0,0,0,.55);z-index:40}
.cb-result div{font:900 76px system-ui;color:#ffe873;text-shadow:0 0 8px #000,4px 4px 0 #7a3a00;text-align:center}
.cb-result small{display:block;font:700 22px system-ui;color:#fff;margin-top:14px}
.cb-result.lose div{color:#b9c4ff;text-shadow:0 0 8px #000,4px 4px 0 #1a2260}
.cb-end{position:absolute;inset:0;z-index:40;background:rgba(0,0,0,.6);animation:cbFade .3s}
.cb-mvp{position:absolute;inset:0;background-size:100% 100%}
.cb-rew{position:absolute;left:60px;right:60px;bottom:470px;display:flex;flex-wrap:wrap;justify-content:center;gap:18px;font:700 22px system-ui;color:#fff;text-shadow:0 0 3px #000}
.cb-rew span{display:inline-flex;align-items:center;gap:6px}
@keyframes cbFade{from{opacity:0}to{opacity:1}}
.cb-cut{position:absolute;left:0;right:0;top:24%;height:34%;z-index:35;pointer-events:none;overflow:hidden;
  background:linear-gradient(90deg,rgba(0,0,0,0),rgba(20,10,40,.85) 20%,rgba(20,10,40,.85) 80%,rgba(0,0,0,0));animation:cbCutBg .9s ease-out forwards}
.cb-cut i{position:absolute;left:0;top:-18%;width:72%;height:136%;background:center/contain no-repeat;animation:cbCutL .9s ease-out forwards}
.cb-cut.enemy i{left:auto;right:0;animation-name:cbCutR;transform:scaleX(-1)}
.cb-cut b{position:absolute;right:6%;bottom:12%;max-width:60%;text-align:right;font:900 clamp(20px,6vw,40px) system-ui;color:#ffe873;text-shadow:0 0 6px #000,3px 3px 0 #7a3a00;animation:cbCutT .9s ease-out forwards}
.cb-cut.enemy b{right:auto;left:6%;text-align:left}
.cb-flash{position:absolute;inset:0;z-index:34;pointer-events:none;animation:cbFlash .48s ease-out forwards}
@keyframes cbFlash{0%{opacity:.78}100%{opacity:0}}
.cb-mute{position:absolute;right:18px;bottom:1080px;z-index:36;width:44px;height:44px;border-radius:50%;border:2px solid #ffd36b;
  background:rgba(16,12,28,.82);color:#ffe873;font:700 20px/1 system-ui;display:grid;place-items:center;cursor:pointer;pointer-events:auto}
@keyframes cbCutBg{0%{opacity:0;transform:scaleY(.2)}15%{opacity:1;transform:scaleY(1)}85%{opacity:1}100%{opacity:0}}
@keyframes cbCutL{0%{translate:-120% 0}25%{translate:0 0}80%{translate:6% 0}100%{translate:40% 0;opacity:0}}
@keyframes cbCutR{0%{translate:120% 0}25%{translate:0 0}80%{translate:-6% 0}100%{translate:-40% 0;opacity:0}}
@keyframes cbCutT{0%{opacity:0;translate:0 30px}30%{opacity:1;translate:0 0}85%{opacity:1}100%{opacity:0}}`;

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
            'Image_help_my', 'Image_help_other', 'Button_buff', 'Panel_skill_show', 'Panel_gift_time', 'Panel_hurt_all',
            'Panel_wave_times', 'Panel_adv_buff', 'Panel_reward_tips', 'Panel_adv_reward', 'Panel_fight_black',
            'Panel_duelcard', 'Panel_dueldisk', 'Panel_my_support_duel', 'Panel_enemy_support_duel'].forEach(n => ui.all(n).forEach(e => ui.hide(e)));
        ui.show('Image_outpost');
        ui.show('Button_fight_close');
        ui.text('Text_round_des', '/15');
        for (let k = 1; k <= 18; k++) ui.all(`Image_hero_line_${k}`).forEach(e => ui.hide(e));
        const t = ui.el('Text_outpost');
        if (t) ui.text(t, opts.title || report.stageTitle || 'Trận đánh');
    }

    // canvas Spine nằm trên nền bản đồ, dưới các nút
    const canvas = document.createElement('canvas');
    const dpr = Math.min(2, window.devicePixelRatio || 1);
    canvas.width = Math.round(W * dpr * 0.75);
    canvas.height = Math.round(H * dpr * 0.75);
    canvas.style.cssText = `position:absolute;left:0;bottom:0;width:${W}px;height:${H}px;pointer-events:none`;
    // chèn ngay sau nhánh chứa nền bản đồ: tướng đứng trên nền, dưới các nút
    // (sau cả Panel_fight_black: màn tối của tuyệt kỹ chỉ phủ nền, tướng vẫn sáng như bản gốc)
    let mapTop = ui && (ui.el('Panel_fight_black') || ui.el('Image_map'));
    while (mapTop && mapTop.parentElement !== field) mapTop = mapTop.parentElement;
    if (field && mapTop) field.insertBefore(canvas, mapTop.nextSibling);
    else if (field) field.insertBefore(canvas, field.firstChild);
    else { canvas.style.cssText = 'position:absolute;inset:0;width:100%;height:100%;pointer-events:none'; layer.appendChild(canvas); }
    const overlay = document.createElement('div');
    overlay.style.cssText = field ? `position:absolute;left:0;bottom:0;width:${W}px;height:${H}px;pointer-events:none`
        : 'position:absolute;inset:0;pointer-events:none';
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

    let closed = false;
    let skip = false;
    const close = () => {
        if (closed) return;
        closed = true;
        stage.dispose();
        root.remove();
        restoreOverlays();
        if (typeof opts.onClose === 'function') opts.onClose();
    };
    if (ui) {
        ui.click('Button_fight_close', close);
        ui.click('Button_skip', () => { skip = true; });
        const ff = ui.el('Text_ff');
        const savedSpeed = Number(localStorage.getItem(SPEED_STORAGE_KEY) || '1');
        stage.speed = savedSpeed >= 2 ? 2 : 1;
        ui.click('Button_ff', () => {
            stage.speed = stage.speed >= 2 ? 1 : 2;
            try { localStorage.setItem(SPEED_STORAGE_KEY, String(stage.speed)); } catch { /* bỏ qua */ }
            if (ff) ui.text(ff, stage.speed >= 2 ? '×2' : '×1');
        });
        if (ff) ui.text(ff, stage.speed >= 2 ? '×2' : '×1');
        const muteBtn = document.createElement('button');
        muteBtn.type = 'button';
        muteBtn.className = 'cb-mute';
        const syncMute = () => {
            const muted = localStorage.getItem(MUTE_STORAGE_KEY) === '1';
            muteBtn.textContent = muted ? '🔇' : '🔊';
            muteBtn.title = muted ? 'Bật âm thanh trận đánh' : 'Tắt âm thanh trận đánh';
        };
        syncMute();
        muteBtn.onclick = (ev) => {
            ev.stopPropagation();
            const next = localStorage.getItem(MUTE_STORAGE_KEY) === '1' ? '0' : '1';
            try { localStorage.setItem(MUTE_STORAGE_KEY, next); } catch { /* bỏ qua */ }
            syncMute();
        };
        (field || root).appendChild(muteBtn);
        ['Text_skip', 'Text_buff'].forEach(n => { const e = ui.el(n); if (e) ui.text(e, n === 'Text_skip' ? 'Bỏ qua' : 'Xem'); });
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
        ['Image_line_num_1', 'Image_line_num_2', 'Image_line_num_3', 'Image_line_num_4',
            'Image_line_other_1', 'Image_line_other_2', 'Image_line_other_3', 'Image_line_other_4'].forEach(n => ui.hide(n));
        const tc = ui.el('Text_fight_close');
        if (tc) ui.text(tc, 'Thoát');
    }

    // ------------------------------------------------ dựng đội hình
    const units = new Map();
    const fx = await loadEffects();
    await Promise.all(report.initialUnits.map(async (u) => {
        const kSlot = (u.playerSide ? 1 : 10) + Math.max(0, Math.min(8, u.slotIndex));
        const [x, y] = SLOT_FEET[kSlot];
        let data = null;
        let model = typeof u.assetKey === 'string' && u.assetKey.startsWith('sanim_')
            ? u.assetKey : modelFor(u.templateCode, u.role);
        try {
            data = await stage.loadData(model);
        } catch {
            model = null;
        }
        const unit = { ...u, hp: u.currentHp, shield: u.shield || 0, max: Math.max(1, u.maxHp), model, x, y, h: 150 };
        const modelKey = model ? model.replace('sanim_', '') : '';
        // Một số tướng gốc (vd: Gojo 52517) không có Spine nhưng vẫn có EffectPerfor riêng.
        // Không được suy heroId từ modelKey khi modelKey rỗng, nếu không sẽ mất toàn bộ VFX.
        const templateId = String(u.templateCode || '').match(/\d{5,}/)?.[0];
        const heroIdFromTemplate = Number(templateId || 0);
        unit.heroId = modelKey
            ? Math.floor(Number(modelKey.split('_')[0]) / 10)
            : heroIdFromTemplate;
        // Ưu tiên hiệu ứng riêng theo skin (TAB_Skin.u_EffectPerforID) rồi mới rơi về heroId gốc.
        // Fallback heroId vẫn phải hoạt động kể cả khi thiếu Spine model.
        unit.perf = (modelKey && fx[modelKey]) || fx[unit.heroId] || {};
        if (data) {
            // Rig Hades mặc định có nhiều slot vũ khí: zc_wuqi/zc_wuqi2 và các slot jianqiao.
            // Chúng gắn lần lượt vào 5 bone độc lập; attachment gốc đều có scale 2.
            // Skin _1 dùng rig khác, bone zc_jianqiao2 có setup scale 4.
            const boneScaleCorrections = model === 'sanim_515071'
                ? {
                    zc_jianqiao: 0.5,
                    zc_jianqiao2: 0.5,
                    zc_jianqiao3: 0.5,
                    zc_jianqiao4: 0.5,
                    zc_jianqiao5: 0.5,
                }
                : model === 'sanim_515071_1'
                    ? { zc_jianqiao2: 0.25 }
                    : {};
            unit.actor = stage.addActor(data, x, y, !u.playerSide, boneScaleCorrections);
            unit.h = unit.actor.h;
            unit.actor.st.addListener({ event: (_e, ev) => { if (unit.onEvent) unit.onEvent(ev.data.name); } });
        }
        // Nạp sẵn TOÀN BỘ hiệu ứng chiêu của tướng (start, hit, aux, scene, orb) để tránh trễ mạng khi tung chiêu
        const preloadIds = new Set();
        Object.values(unit.perf).forEach(pf => {
            if (!pf) return;
            [...(pf.start || []), ...(pf.aux || []), ...(pf.scene || []), ...(pf.hit ? [pf.hit] : [])].forEach(e => {
                if (Array.isArray(e) && e[0]) preloadIds.add(e[0]);
            });
            if (pf.orbId) preloadIds.add(pf.orbId);
        });
        preloadIds.forEach(id => { stage.loadData(`seffect_${id}`, FX_DIR).catch(() => {}); });
        const name = document.createElement('div');
        name.className = 'cb-name';
        name.textContent = u.name;
        place(name, x, y + unit.h + 22);
        const hp = document.createElement('div');
        hp.className = 'cb-hud-hp' + (u.playerSide ? '' : ' enemy');
        hp.innerHTML = '<b></b><i></i>';
        place(hp, x, y + unit.h + 8);
        overlay.append(name, hp);
        unit.hpEl = hp;
        unit.nameEl = name;
        unit.statusEl = document.createElement('div');
        unit.statusEl.className = 'cb-status';
        place(unit.statusEl, x, y + unit.h + 43);
        overlay.append(unit.statusEl);
        units.set(u.unitId, unit);
        setHp(unit, unit.hp);
        setStatuses(unit, []);
    }));

    function setHp(unit, hp) {
        unit.hp = Math.max(0, hp);
        const pct = `${Math.max(0, Math.min(100, (unit.hp / unit.max) * 100))}%`;
        unit.hpEl.querySelector('i').style.width = pct;
        unit.hpEl.querySelector('b').style.width = pct;
    }

    const STATUS_BADGES = {
        ATK_UP: ['⬆', 'Tăng Công'], DEF_UP: ['🛡', 'Tăng Thủ'], SPD_UP: ['💨', 'Tăng Tốc'],
        CRIT_UP: ['💥', 'Tăng Bạo'], SHIELD: ['🔰', 'Khiên'], TAUNT: ['🎯', 'Khiêu Khích'],
        IMMUNITY: ['✨', 'Miễn Nhiễm'], STUN: ['⚡', 'Choáng'], FREEZE: ['❄', 'Đóng Băng'],
        SILENCE: ['🔇', 'Câm Lặng'], BURN: ['🔥', 'Thiêu Đốt'], BLEED: ['🩸', 'Chảy Máu'],
        POISON: ['☠', 'Trúng Độc'], DEF_DOWN: ['💔', 'Phá Giáp'], ATK_DOWN: ['⬇', 'Giảm Công'],
        SPD_DOWN: ['🐌', 'Giảm Tốc'], HEAL_BLOCK: ['🚫', 'Cấm Hồi'], PROVOKED: ['📢', 'Bị Khiêu Khích'],
        HEAL_REDUCE: ['🥀', 'Giảm Trị Liệu'],
    };
    function setStatuses(unit, statuses) {
        if (!unit?.statusEl || !Array.isArray(statuses)) return;
        const unique = [...new Set(statuses.filter(Boolean))];
        unit.statusEl.replaceChildren(...unique.map(code => {
            const [icon, label] = STATUS_BADGES[code] || ['•', String(code)];
            const badge = document.createElement('i');
            badge.textContent = icon;
            badge.title = label;
            badge.setAttribute('aria-label', label);
            return badge;
        }));
        unit.statusEl.hidden = unique.length === 0;
    }

    function floatNum(unit, text, cls) {
        if (skip || !unit) return;
        const el = document.createElement('div');
        el.className = `cb-num ${cls}`;
        el.textContent = text;
        const a = unit.actor;
        place(el, (a ? a.x : unit.x) + (Math.random() * 30 - 15), (a ? a.y : unit.y) + unit.h * 0.6);
        overlay.appendChild(el);
        setTimeout(() => el.remove(), 1100);
    }

    function banner(text) {
        if (skip) return;
        const el = document.createElement('div');
        el.className = 'cb-banner';
        el.textContent = text;
        if (field) { el.style.bottom = '860px'; el.style.width = `${W}px`; } else { el.style.top = '30%'; }
        overlay.appendChild(el);
        setTimeout(() => el.remove(), 1200);
    }

    const wait = (sec) => (skip || closed ? Promise.resolve() : sleep((sec * 1000) / stage.speed));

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
    function applyResult(ev) {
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
        if (Array.isArray(ev.targetStatuses) && !t.actor?.dead) setStatuses(t, ev.targetStatuses);
        if (actorUnit && Array.isArray(ev.actorStatuses) && !actorUnit.actor?.dead) setStatuses(actorUnit, ev.actorStatuses);
        // Chỉ tính sát thương thực hiện lên đối thủ cho MVP; loại DoT tự gây và buff đồng minh.
        if (ev.type !== 'HEAL' && ev.amount > 0 && actorUnit && actorUnit.playerSide !== t.playerSide) {
            dealt.set(ev.actorUnitId, (dealt.get(ev.actorUnitId) || 0) + ev.amount);
        }

        // Combat event amount là lượng tác động; HP/shield delta mới cho biết phần thực tế.
        // Điều này xử lý đúng cả Thần Khí, Duel Disk, passive shield và sát thương bị khiên hấp thụ.
        if (hpDelta > 0 || ev.type === 'HEAL') {
            if (hasHpAfter) setHp(t, hpAfter);
            floatNum(t, `+${Math.max(0, hpDelta || ev.amount)}`, 'heal');
            playSfx('heal');
        } else if (hpDelta < 0) {
            floatNum(t, `-${Math.abs(hpDelta)}`, ev.crit ? 'crit' : 'dmg');
            playSfx(ev.crit ? 'crit' : 'hit');
            if (t.actor && !t.actor.dead && hpAfter > 0) play(t, 'behit');
            if (shieldDelta !== 0) {
                floatNum(t, `${shieldDelta > 0 ? '+' : '-'}${Math.abs(shieldDelta)} 🛡`, 'info');
            }
        } else if (shieldDelta !== 0) {
            floatNum(t, `${shieldDelta > 0 ? '+' : '-'}${Math.abs(shieldDelta)} 🛡`, 'info');
            playSfx('heal');
        } else if (ev.skillName && ev.type !== 'BUFF') {
            floatNum(t, ev.skillName, 'info');
        }

        if (hasHpAfter) setHp(t, hpAfter);
        if (hasShieldAfter) t.shield = shieldAfter;
    }
    async function die(unit) {
        if (!unit || unit.actor?.dead) return;
        setHp(unit, 0);
        const d = play(unit, 'death', false);
        if (unit.actor) unit.actor.dead = true;
        await wait(Math.min(1.2, d || 0.6));
        if (unit.actor) {
            for (let i = 10; i >= 0; i--) { unit.actor.alpha = i / 10; await sleep(skip ? 0 : 25); }
        }
        unit.hpEl.style.display = 'none';
        unit.nameEl.style.display = 'none';
        if (unit.statusEl) {
            unit.statusEl.replaceChildren();
            unit.statusEl.hidden = true;
            unit.statusEl.style.display = 'none';
        }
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

    /** Cắt cảnh tuyệt kỹ (BigMove): ảnh tướng lướt ngang + tên chiêu. */
    async function cutIn(unit, skillName) {
        if (skip) return;
        const el = document.createElement('div');
        el.className = 'cb-cut' + (unit.playerSide ? '' : ' enemy');
        const art = unit.model ? `${MVP_DIR}heromvp_${unit.model.replace('sanim_', '')}.png` : '';
        el.innerHTML = `<i style="background-image:url('${art}')"></i><b>${skillName || 'Tuyệt Kỹ'}</b>`;
        root.appendChild(el);
        await wait(0.9);
        el.remove();
    }

    function spawnFx(id, idx, x, y, o = {}) {
        return stage.loadData(`seffect_${id}`, FX_DIR)
            .then(d => stage.addEffect(d, `animation_${idx}`, x, y, o))
            .catch(() => null);
    }

    /** Khôi phục u_SceneEffectId theo Hero.lua:startEffect (điểm giữa, tâm đội, tâm sân hoặc trước cột mục tiêu). */
    function spawnSceneEffects(pf, actor, target) {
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
            spawnFx(id, idx, x, y, {
                scale: HERO_SCALE,
                flip: Number(pf.srev) === 1 && !actor.playerSide,
                z: z < 0 ? z : 5,
            });
        }
    }

    function hitPoint(unit, hitType) {
        const a = unit?.actor;
        if (!a) return [unit?.x || 0, unit?.y || 0];
        if (Number(hitType) === 2) return [a.x, a.y]; // HitEffectType 2: chân
        if (Number(hitType) === 3) return [a.x, a.y + unit.h * 0.85]; // HitEffectType 3: đầu
        return [a.x, a.y + unit.h * 0.5]; // HitEffectType 1: thân / mặc định: điểm nổ
    }

    function flashScreen(color = 'rgba(255,220,120,.55)') {
        if (skip) return;
        const f = document.createElement('div');
        f.className = 'cb-flash';
        f.style.background = `radial-gradient(circle,${color},transparent 75%)`;
        (field || root).appendChild(f);
        setTimeout(() => f.remove(), 520);
    }

    /** Ẩn/hiện thanh HP, tên & icon trạng thái của tướng đang di chuyển/tung chiêu (Hero:elementShowOrHide). */
    function setActorHudVisible(unit, visible) {
        if (!unit || unit.actor?.dead) return;
        const disp = visible ? '' : 'none';
        if (unit.hpEl) unit.hpEl.style.display = disp;
        if (unit.nameEl) unit.nameEl.style.display = disp;
        if (unit.statusEl) unit.statusEl.style.display = disp;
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
    async function flyProjectiles(pf, actor, hits) {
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
            const rot = actor.playerSide ? angleDeg : (180 - angleDeg);
            const projectile = stage.addEffect(data, 'animation', sx, sy, {
                scale: HERO_SCALE, flip: !actor.playerSide, z: 5, loop: true, rotation: curved ? 0 : rot,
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

        const startX = source.x + sideSign(actor) * 36;
        const startY = source.y + actor.h * 0.58;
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

    /** Vị trí hiệu ứng khởi phát (StartEffectType 1/2/3/8/9 như Hero:startEffect). */
    function startPos(pf, unit, target) {
        // Tọa độ của unit vẫn tồn tại ngay cả khi không có Spine actor.
        const a = unit.actor || unit;
        const sg = sideSign(unit);
        const off = (pf.so || 0) * sg;
        const own = unit.playerSide ? CENTER_L : CENTER_R;
        const foe = unit.playerSide ? CENTER_R : CENTER_L;
        switch (pf.st) {
            case 1: return pf.so ? [own[0] - off, own[1]] : [a.x, a.y];
            case 2: return [own[0] - off, own[1]];
            case 3: return [foe[0] - off, foe[1]];
            case 8: return [CENTER_MID[0] - off, CENTER_MID[1]];
            case 9: return target ? [target.x - off, target.y] : [a.x, a.y];
            default: return [a.x, a.y];
        }
    }

    /** Điểm đứng khi ra chiêu (WhetherMove 1..8 như Hero.lua). null = đứng yên. */
    function moveDest(pf, unit, target) {
        const sg = sideSign(unit);
        const off = (pf.off || 0) * sg;
        const foe = unit.playerSide ? CENTER_R : CENTER_L;
        const own = unit.playerSide ? CENTER_L : CENTER_R;
        const slotPos = (k) => SLOT_FEET[k];
        const tSlot = target ? (target.playerSide ? 1 : 10) + target.slotIndex : 0;
        switch (pf.move) {
            case 1: return target ? [target.x - 100 * sg - off, target.y] : null;
            case 2: case 3: return [foe[0] - off, foe[1]];
            case 4: return [CENTER_MID[0] - off, CENTER_MID[1]];
            case 5: return [own[0] - off, own[1]];
            case 6: { // trước cột (cùng hàng ngang) của mục tiêu
                if (!target) return null;
                const lane = target.slotIndex % 3;
                const [cx, cy] = slotPos((target.playerSide ? 1 : 10) + lane);
                return [cx - 100 * sg - off, cy];
            }
            case 7: case 8: { // trước 1 / 2 hàng dọc
                if (!target) return null;
                const col = Math.floor((tSlot - (target.playerSide ? 1 : 10)) / 3);
                const useCol = pf.move === 8 ? Math.max(0, col - 1) : col;
                const [cx, cy] = slotPos((target.playerSide ? 1 : 10) + useCol * 3 + 1);
                return [cx - 100 * sg - off, cy];
            }
            default: return null;
        }
    }

    /** Một nhịp trúng đòn k/n: chia sát thương, máu giảm dần, hiệu ứng trúng đòn chính + phụ trợ (u_AuxiliaryEffect). */
    function makeHitter(pf, actor, hits) {
        const prog = new Map(hits.map(h => [h, { k: 0, shown: 0, hp0: units.get(h.targetUnitId)?.hp ?? 0 }]));
        const targets = [...new Set(hits.map(h => h.targetUnitId))].map(id => units.get(id)).filter(Boolean);
        let finished = false;
        const hitFlip = Number(pf?.sxa) === 1 ? !actor.playerSide : false;
        const auxFlip = Number(pf?.sxa) === 1 ? false : !actor.playerSide;
        const hit = (k, n) => {
            if (finished) return;
            k = Math.min(k, n);
            if (!skip) {
                // 1. Hiệu ứng phụ trợ u_AuxiliaryEffect (Hero.lua L1954)
                if (Array.isArray(pf.aux) && pf.aux.length) {
                    pf.aux.forEach(([id, z, idx]) => {
                        targets.forEach(t => {
                            if (!t.actor || t.actor.dead) return;
                            const [ax, ay] = hitPoint(t, pf.at || 1);
                            spawnFx(id, idx, ax, ay, { flip: auxFlip, z: z < 0 ? z : 5 });
                        });
                    });
                }
                // 2. Hiệu ứng trúng đòn chính u_HitEffect (Hero.lua L1990)
                if (pf.hit) {
                    const [id, z, idx] = pf.hit;
                    targets.forEach(t => {
                        if (!t.actor || t.actor.dead) return;
                        const [hx, hy] = hitPoint(t, pf.ht || 1);
                        spawnFx(id, idx, hx, hy, { flip: hitFlip, z: z < 0 ? z : 5 });
                    });
                }
            }
            hits.forEach(h => {
                const p = prog.get(h);
                if (k <= p.k) return;
                p.k = k;
                const t = units.get(h.targetUnitId);
                if (!t) return;
                if (Array.isArray(h.targetStatuses)) setStatuses(t, h.targetStatuses);
                const source = h.actorUnitId ? units.get(h.actorUnitId) : null;
                if (source && Array.isArray(h.actorStatuses)) setStatuses(source, h.actorStatuses);
                const last = k >= n;
                if (h.type === 'HEAL') {
                    if (last) {
                        if (typeof h.targetHpAfter === 'number') setHp(t, h.targetHpAfter);
                        if (typeof h.shieldAfter === 'number') t.shield = h.shieldAfter;
                        if (h.amount > 0) { floatNum(t, `+${h.amount}`, 'heal'); playSfx('heal'); }
                    }
                    return;
                }
                if (h.type === 'BUFF') {
                    if (last) {
                        const shieldBefore = t.shield || 0;
                        if (typeof h.targetHpAfter === 'number') setHp(t, h.targetHpAfter);
                        if (typeof h.shieldAfter === 'number') {
                            const sDelta = h.shieldAfter - shieldBefore;
                            t.shield = h.shieldAfter;
                            if (sDelta > 0) floatNum(t, `+${sDelta} 🛡`, 'info');
                        }
                        if (h.appliedStatus) {
                            const lbl = STATUS_BADGES[h.appliedStatus]?.[1] || h.appliedStatus;
                            floatNum(t, `+${lbl}`, 'info');
                        } else if (String(h.skillName || '').includes('Khoảng Trống Vô Tận')) {
                            floatNum(t, `Lĩnh Vực +${h.amount || 15}% ST`, 'info');
                            playSfx('ult');
                            return;
                        }
                        playSfx('heal');
                    }
                    return;
                }
                if (h.amount > 0) {
                    const share = Math.round((h.amount * k) / n);
                    const delta = share - p.shown;
                    p.shown = share;
                    if (delta > 0) {
                        floatNum(t, `-${delta}`, h.crit ? 'crit' : 'dmg');
                        playSfx(h.crit ? 'crit' : 'hit');
                    }
                    if (t.actor && !t.actor.dead && (h.targetHpAfter > 0 || !last)) play(t, 'behit');
                    if (typeof h.targetHpAfter === 'number') setHp(t, last ? h.targetHpAfter : p.hp0 + ((h.targetHpAfter - p.hp0) * k) / n);
                    if (typeof h.shieldAfter === 'number' && last) t.shield = h.shieldAfter;
                    if (last && h.actorUnitId && source && source.playerSide !== t.playerSide) {
                        dealt.set(h.actorUnitId, (dealt.get(h.actorUnitId) || 0) + h.amount);
                    }
                } else if (last) {
                    if (h.skillName && h.type !== 'BUFF') floatNum(t, h.skillName, 'info');
                    if (typeof h.targetHpAfter === 'number') setHp(t, h.targetHpAfter);
                }
            });
            if (k >= n) finished = true;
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
        if (pf.dark) setDark(true);
        if (actionKind === 'ULTIMATE' || actionKind === 'ACTIVE_SKILL') {
            if (pf.big) {
                playSfx('ult');
                await cutIn(actor, ev.skillName);
            } else if (ev.skillName) {
                if (actionKind === 'ULTIMATE') playSfx('ult');
                banner(ev.skillName);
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
                    spawnFx(id, idx, x, y, { flip: Number(pf.sxa) === 1 ? false : !actor.playerSide, z: z < 0 ? z : 5 });
                }
            }
        }
        if (pf.hit) {
            const [id, z, idx] = pf.hit;
            for (const t of visualTargets) {
                const [x, y] = hitPoint(t, pf.ht || 1);
                spawnFx(id, idx, x, y, { flip: Number(pf.sxa) === 1 ? !actor.playerSide : false, z: z < 0 ? z : 5 });
            }
        }

        hits.forEach(applyResult);
        await wait(pf.big ? 0.55 : 0.25);
        if (pf.dark) setDark(false);
        setActorHudVisible(actor, true);
    }

    async function performAction(ev, group, actionKind = ev.type) {
        const hits = group.filter(g => g.type !== 'DEATH');
        const deaths = group.filter(g => g.type === 'DEATH');
        const actor = units.get(ev.actorUnitId);
        const a = actor?.actor;
        if (skip || !actor || actor.hp <= 0 || a?.dead) {
            hits.forEach(applyResult);
            for (const d of deaths) await die(units.get(d.targetUnitId));
            return;
        }
        const target = units.get(ev.targetUnitId);
        if (!a) {
            await performDetachedAction(ev, hits, actionKind, actor, target);
            for (const d of deaths) await die(units.get(d.targetUnitId));
            return;
        }
        // Hỗ trợ hiệu ứng riêng cho chiêu truy kích (vd: Gojo Lục Nhãn 52517310)
        const isChaseSkill = String(ev.skillName || '') === 'Lục Nhãn' && actor.perf.chase;
        const pf = isChaseSkill
            ? actor.perf.chase
            : (actor.perf[ACTION_PERF[actionKind]] || (actionKind === 'BASIC_ATTACK' ? (fx.basic || {}) : {}));
        // Ưu tiên ActionType chuẩn TAB_EffectPerfor (1=att, 2=skill, 3=ultimateskill, 4..9=superskill..)
        const wantAnim = PERF_ACTION_TYPE[Number(pf.act)] || ACTION_ANIM[actionKind] || 'att';
        const anim = a.data.findAnimation(wantAnim)
            ? wantAnim
            : (a.data.findAnimation(ACTION_ANIM[actionKind]) ? ACTION_ANIM[actionKind] : 'att');

        setActorHudVisible(actor, false);
        if (pf.dark) setDark(true);
        if (actionKind === 'ULTIMATE' || actionKind === 'ACTIVE_SKILL') {
            const isGojoRedCounter = String(ev.skillName || '').includes('Phản Chuyển-Hách');
            const allowBig = pf.big && (!isGojoRedCounter || !shownCounterCutIn.has(actor.unitId));
            if (allowBig) {
                if (isGojoRedCounter) shownCounterCutIn.add(actor.unitId);
                playSfx('ult');
                await cutIn(actor, ev.skillName);
            } else if (ev.skillName) {
                if (actionKind === 'ULTIMATE') playSfx('ult');
                banner(ev.skillName);
            }
        }
        if (String(ev.skillName || '').includes('Khoảng Trống Vô Tận') && !domainAuraEl && field) {
            domainAuraEl = document.createElement('div');
            domainAuraEl.className = 'hvu';
            domainAuraEl.style.cssText = 'left:0;bottom:0;width:720px;height:1280px;pointer-events:none;z-index:1;'
                + 'background:radial-gradient(ellipse at 55% 48%, rgba(88,28,135,.22), rgba(15,23,42,.38) 65%, rgba(2,6,23,.52));'
                + 'box-shadow:inset 0 0 90px rgba(139,92,246,.35)';
            field.insertBefore(domainAuraEl, field.firstChild);
        }
        const dest = moveDest(pf, actor, target);
        if (dest) { play(actor, 'move', false); await moveTo(actor, dest[0], dest[1], 0.15); }

        const hitter = makeHitter(pf, actor, hits);
        let impactQueue = Promise.resolve();
        const triggerHit = (k, n) => {
            impactQueue = impactQueue.then(async () => {
                await flyProjectiles(pf, actor, hits);
                hitter.hit(k, n);
            }).catch(() => hitter.hit(k, n));
        };

        let castFxSpawned = false;
        let qishouDriven = false;
        const triggerCastEffects = (k, n) => {
            if (!castFxSpawned) {
                castFxSpawned = true;
                spawnSceneEffects(pf, actor, target);
                if (pf.start && pf.start.length) {
                    const [sx, sy] = startPos(pf, actor, target);
                    const spawned = pf.start.map(([id, z, idx]) => spawnFx(id, idx, sx, sy, {
                        scale: (HERO_SCALE * (pf.sc || 100)) / 100,
                        flip: pf.sf === 0 ? false : !actor.playerSide,
                        z: z < 0 ? z : 5,
                        onEvent: (fxName) => {
                            if (fxName.startsWith('qishou')) {
                                const [k2, n2] = parseHit(fxName);
                                triggerHit(k2, n2);
                            } else if (fxName.startsWith('shakestart')) {
                                shake(+fxName.split('_')[1]);
                            }
                        },
                    }));
                    // Chỉ fallback triggerHit nếu KHÔNG CÓ lớp start nào chứa mốc qishou (tránh nổ sớm ở chiêu 2 lớp như DIO/Luffy)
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
            if (!/^(faqi|chufa)/.test(name)) return;
            const [k, n] = name.startsWith('chufa') ? parseHit(name) : [1, 1];
            triggerCastEffects(k, n);
        };

        const hasCastEvents = animHasEventPrefix(a.data, anim, /^(faqi|chufa)/);
        const dur = play(actor, anim) || 0.6;
        if (!hasCastEvents) {
            await wait(Math.min(0.35, dur * 0.4));
            triggerCastEffects(1, 1);
            await wait(Math.max(0.1, dur - Math.min(0.35, dur * 0.4)));
        } else {
            await wait(dur);
        }
        await impactQueue;
        // chờ hiệu ứng trúng đòn chạy nốt (tối đa 1.5s), sau đó chốt kết quả
        for (let t = 0; t < 15 && !hitter.done() && !skip && !closed; t++) await wait(0.1);
        actor.onEvent = null;
        if (!hitter.done()) hitter.hit(1, 1);
        if (dest) { play(actor, 'move', false); await moveTo(actor, a.homeX, a.homeY, 0.15); play(actor, 'holdon', true); }
        if (pf.dark) setDark(false);
        setActorHudVisible(actor, true);
        for (const d of deaths) await die(units.get(d.targetUnitId));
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
    for (let i = 0; i < evs.length && !closed; i++) {
        const ev = evs[i];
        if (ev.type === 'ROUND_START') {
            banner(`Hiệp ${ev.round}`);
            if (ui) ui.text('Text_round_num', String(ev.round));
            await wait(0.6);
            continue;
        }
        if (ev.type === 'BATTLE_END') break;
        if (ev.type === 'DEATH') {
            await die(units.get(ev.targetUnitId));
            continue;
        }
        // Thần Khí (ARTIFACT_SKILL) & Duel Disk (DUEL_DISK_SKILL / DUEL:*)
        if (ev.type === 'ARTIFACT_SKILL' || ev.type === 'DUEL_DISK_SKILL' || String(ev.actorUnitId || '').startsWith('DUEL:')) {
            const group = [ev];
            while (i + 1 < evs.length) {
                const n = evs[i + 1];
                if ((n.type === ev.type && n.skillName === ev.skillName) || n.type === 'DEATH') { group.push(n); i++; } else break;
            }
            const isDuel = ev.type === 'DUEL_DISK_SKILL' || String(ev.actorUnitId || '').startsWith('DUEL:');
            playSfx('artifact');
            flashScreen(isDuel ? 'rgba(96,165,250,.55)' : 'rgba(251,191,36,.58)');
            banner(`${isDuel ? '⚡ Duel Disk • ' : '✦ Thần Khí • '}${ev.skillName || ''}`);
            shake(8);
            await wait(0.35);
            for (const g of group) {
                if (g.type === 'DEATH') await die(units.get(g.targetUnitId));
                else applyResult(g);
            }
            await wait(0.35);
            continue;
        }
        // Chiêu chủ động gây sát thương (BASIC_ATTACK / ACTIVE_SKILL / ULTIMATE)
        if (ACTION_ANIM[ev.type]) {
            const group = [ev];
            while (i + 1 < evs.length) {
                const n = evs[i + 1];
                if ((n.type === ev.type && n.actorUnitId === ev.actorUnitId) || n.type === 'DEATH') { group.push(n); i++; } else break;
            }
            await performAction(ev, group, ev.type);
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
            continue;
        }
        // bị động / sát thương theo lượt / choáng...
        applyResult(ev);
        await wait(ev.type === 'DOT_TICK' || ev.type === 'PASSIVE_TRIGGER' ? 0.35 : 0.25);
    }

    if (closed) return;
    // kết quả: tướng thắng múa, rồi UIWin / UILose gốc
    playSfx(report.victory ? 'win' : 'lose');
    units.forEach(u => { if (u.actor && !u.actor.dead && u.playerSide === report.victory) play(u, 'win', true); });
    skip = false;
    await sleep(900);
    if (closed) return;
    await showResult();

    async function showResult() {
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
        r.hide('Button_data');
        r.hide('Text_close_time');
        r.text('Text_fight_fun', `Trận: ${report.stageTitle || ''} • ${report.totalRounds} hiệp`);
        r.text('Text_sure', 'Xác nhận');
        r.click('Button_sure', close);
        if (report.victory) {
            r.hide('Text_fightend');
            r.hide('Text_next_limit');
            r.hide('Panel_exp');
            r.text('Text_des', 'Phần thưởng');
            r.text('Text_next', opts.nextLabel || 'Đánh lại');
            r.click('Button_next', () => replay());
            const winBanner = document.createElement('div');
            winBanner.className = 'hvu hvu-text';
            winBanner.style.cssText = 'left:0;bottom:1010px;width:720px;height:72px;justify-content:center;font:900 46px HVBV-Cafeta,HVBV-UTM,sans-serif;color:#ffe675;letter-spacing:3px;text-shadow:0 4px 0 #7a2d00,0 0 18px rgba(255,204,64,.85);z-index:10';
            winBanner.textContent = 'CHIẾN THẮNG';
            (r.el('Panel_action1') || r.root).appendChild(winBanner);
            // MVP: tướng phe mình gây nhiều sát thương nhất
            const mine = [...units.values()].filter(u => u.playerSide);
            const total = mine.reduce((a, u) => a + (dealt.get(u.unitId) || 0), 0) || 1;
            const mvp = mine.sort((p, q) => (dealt.get(q.unitId) || 0) - (dealt.get(p.unitId) || 0))[0];
            if (mvp) {
                const dmg = dealt.get(mvp.unitId) || 0;
                r.text('Text_hero_mvp', mvp.name);
                r.text('Text_mvp_des', 'Tổng sát thương');
                r.text('Text_mvp_fight_num', `${dmg.toLocaleString('vi-VN')} (${Math.round((dmg * 100) / total)}%)`);
                const art = r.el('Image_hero_mvp');
                if (art && mvp.model) {
                    art.style.backgroundImage = `url('${MVP_DIR}heromvp_${mvp.model.replace('sanim_', '')}.png')`;
                    // bố cục gốc để ảnh MVP trong suốt rồi chạy hiệu ứng hiện dần
                    art.style.transition = 'opacity .5s, translate .5s';
                    art.style.translate = '-40px 0';
                    requestAnimationFrame(() => { art.style.opacity = '1'; art.style.translate = '0 0'; });
                }
            }
            const rw = report.rewards || {};
            const parts = [['cur:GOLD', rw.gold], ['cur:EXP', rw.heroExp], ['cur:STONES', rw.breakthroughStones],
                ['cur:GEMS', rw.gems], ['cur:TICKET', rw.summonTickets]].filter(([, v]) => v > 0);
            const box = document.createElement('div');
            box.className = 'cb-rew';
            if (Array.isArray(report.originalAward)) {
                // Chinh chiến gốc: vật phẩm TAB_Item thật từ TAB_Level.FirstClearReward
                box.innerHTML = report.originalAward.length
                    ? report.originalAward.map(a => `<span title="${String(a.name || '').replace(/"/g, '')}"><img src="/classic-game/res/icon/Item/item_${Number(a.icon) || a.itemId}.png" alt="" style="width:44px;height:44px;object-fit:contain">${Number(a.count).toLocaleString('vi-VN')}</span>`).join('')
                    : '<span style="opacity:.7">Không có phần thưởng</span>';
            } else box.innerHTML = parts.length
                ? parts.map(([k, v]) => `<span>${packIcon(k, 44) || ''}${Number(v).toLocaleString('vi-VN')}</span>`).join('')
                : '<span style="opacity:.7">Trận thử — không có phần thưởng</span>';
            const holder = r.el('Panel_action1') || r.root;
            holder.appendChild(box);
        } else {
            r.text('Text_des_1', 'Thất bại, đừng nản lòng!');
            r.text('Text_des_2', 'Có thể tăng sức mạnh bằng các cách sau');
            ['Triệu hồi', 'Bồi dưỡng', 'Trang bị', 'Thần khí'].forEach((t, i) => {
                const b = r.el(`Button_fun_${i + 1}`);
                const tx = b && b.querySelector('[data-n="Text_btn"]');
                if (tx) r.text(tx, t);
                if (b) r.click(b, close);
            });
            r.hide('Button_back');
            r.hide('Panel_challage');
            r.text('Text_again', 'Đánh lại');
            r.click('Button_again', () => replay());
            const mine = report.initialUnits.filter(u => u.playerSide);
            const maxHp = mine.reduce((a, u) => a + u.maxHp, 0) || 1;
            const left = [...units.values()].filter(u => u.playerSide).reduce((a, u) => a + u.hp, 0);
            r.text('Text_hp_des', 'Máu còn lại của tướng ra trận: ');
            r.text('Text_hp', `${Math.round((left * 100) / maxHp)}%`);
        }
    }

    function replay() {
        const again = opts.onReplay;
        const host = opts.host;
        closed = true;
        stage.dispose();
        root.remove();
        if (typeof again === 'function') again();
        else playBattle(report, { ...opts, host });
    }
}
