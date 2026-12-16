// Classic — màn Ra Trận / treo máy gốc (UIHook): nền chạy ngang, đội hình chạy + đánh quái liên tục,
// thanh tích luỹ treo máy, nhận thưởng treo máy (UIHookReward), chiến đấu nhanh (UIFastFighting),
// khiêu chiến ải tiếp theo → trận đánh thật (POST /api/campaign/battle/{n}).
/* global spine */

import { itemCell, mountHvbvScreen, mountItem, openHvbvScreen } from '../engine/csb-ui.js';
import { FX_DIR, SpineStage, loadEffects } from '../engine/spine-stage.js';
import { packIcon } from '../engine/icon-pack.js';
import { modelFor } from '../core/hero-map.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshState, showToast, state } from '../core/state.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { playBattle } from './battle.js';
import { openLine } from './line.js';
import { openMap } from './map.js';

const W = 720;
const H = 1280;
const SCROLL_W = 2180;
// Panel_hero_1..18 của UIHook.csb (chân tướng): 1–9 phe mình (cột trước → sau, hàng trên → dưới), 10–18 quái
const HOOK_SLOTS = {
    1: [257, 706], 2: [257, 604], 3: [257, 502], 4: [155, 706], 5: [155, 604], 6: [155, 502], 7: [54, 706], 8: [54, 604], 9: [54, 502],
    10: [462, 706], 11: [462, 604], 12: [462, 502], 13: [565, 706], 14: [565, 604], 15: [565, 502], 16: [668, 706], 17: [668, 604], 18: [668, 502],
};     // bề rộng một ô nền (Image_fight_down_1 → _2)
const CSS = `
#clHook{z-index:2}
#clHook .hvu{pointer-events:none}
#clHook .hvu-btn{pointer-events:auto}
#clHook [data-n="Panel_down"],#clHook [data-n="Panel_up"]{animation:hkScroll 26s linear infinite}
#clHook [data-n="Panel_up"]{animation-duration:40s}
#clHook.hk-stop [data-n="Panel_down"],#clHook.hk-stop [data-n="Panel_up"]{animation-play-state:paused}
@keyframes hkScroll{from{translate:0 0}to{translate:-${SCROLL_W}px 0}}
.hk-stage{position:absolute;left:160px;right:160px;top:118px;text-align:center;pointer-events:none;z-index:3}
.hk-stage b{display:inline-block;padding:6px 22px;border-radius:18px;background:rgba(10,8,30,.72);border:1px solid #c9a64a;
  font:800 26px 'HVBV-UTM',system-ui,sans-serif;color:#ffe9a6;text-shadow:0 0 3px #000}
.hk-stage small{display:block;margin-top:6px;font:600 19px system-ui;color:#fff;text-shadow:0 0 3px #000,0 0 3px #000}
.hk-stage small.low{color:#ff9a8a}
.hk-tap{position:absolute;pointer-events:auto;cursor:pointer}
.hk-dmg{position:absolute;width:120px;margin-left:-60px;text-align:center;font:900 26px system-ui;color:#ffe14a;pointer-events:none;
  text-shadow:0 0 3px #000,2px 2px 0 #000;animation:hkUp .9s ease-out forwards}
@keyframes hkUp{0%{transform:translateY(0) scale(.6);opacity:0}20%{transform:translateY(-8px) scale(1.1);opacity:1}100%{transform:translateY(-60px);opacity:0}}
.hk-goods{display:flex;flex-wrap:wrap;gap:14px;padding:10px;justify-content:center}
.hk-goods > div{position:relative !important;width:110px;height:110px}`;

function ensureCss() {
    if (document.getElementById('hk-css')) return;
    const st = document.createElement('style');
    st.id = 'hk-css';
    st.textContent = CSS;
    document.head.appendChild(st);
}

const sleep = (ms) => new Promise(r => setTimeout(r, ms));
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
const hms = (sec) => {
    const s = Math.max(0, Math.floor(sec));
    return [Math.floor(s / 3600), Math.floor((s % 3600) / 60), s % 60].map(v => String(v).padStart(2, '0')).join(':');
};

/** Ải kế tiếp cần đánh: ải mở khoá đầu tiên chưa qua; qua hết thì ải cuối. */
export function nextStage() {
    const st = state.data?.stages || [];
    return st.find(s => s.unlocked && !s.cleared) || st.filter(s => s.unlocked).pop() || st[0] || null;
}

let hook = null;

/** Mở màn treo máy trong khung #classicRoot (nằm trên Thành Chính, dưới thanh HUD). */
export async function openHook() {
    ensureCss();
    if (hook) { hook.host.style.display = ''; hook.resume(); renderControls(); return; }
    const host = document.createElement('div');
    host.id = 'clHook';
    host.className = 'cl-layer';
    document.getElementById('classicRoot').appendChild(host);
    const ui = await mountHvbvScreen('UIHook', host);
    hook = { host, ui, running: true };
    hook.pause = () => { hook.running = false; host.classList.add('hk-stop'); if (hook.stage) hook.stage.speed = 0; };
    hook.resume = () => { hook.running = true; host.classList.remove('hk-stop'); if (hook.stage) hook.stage.speed = 1; };
    ['Image_18add', 'Image_item_action', 'Image_bubble_1', 'Image_bubble_2', 'Image_bubble_3', 'Image_fight_countdown',
        'Button_challenge_next', 'Button_wait', 'Button_challenge_lv'].forEach(n => ui.hide(n));

    // nhãn ải
    const label = document.createElement('div');
    label.className = 'hk-stage';
    (ui.el('Panel_root_1') || ui.root).appendChild(label);
    hook.label = label;
    // chạm nhãn ải → bản đồ chương (UIMap)
    label.style.pointerEvents = 'auto';
    label.style.cursor = 'pointer';
    label.title = 'Mở bản đồ chương';
    label.onclick = (ev) => { ev.stopPropagation(); openMap({ onFight: (n) => challenge(n) }); };

    ui.text('Text_fast', 'Đánh nhanh');
    ui.text('Text_lineup', 'Đội hình');
    ui.click('Button_fast', () => openFastFight());
    ui.click('Button_lineup', () => openLine({ onSaved: async () => { await loadTeam(); renderControls(); } }));
    ui.click('Button_challenge', () => challenge());
    // vùng bấm nhận thưởng treo máy (rương + thanh tích luỹ)
    const fb = ui.el('Panel_fight_begin');
    const tap = document.createElement('div');
    tap.className = 'hk-tap';
    tap.style.cssText += 'left:200px;width:320px;bottom:300px;height:200px';
    tap.title = 'Nhận thưởng treo máy';
    tap.onclick = (ev) => { ev.stopPropagation(); openHookReward(); };
    if (fb) fb.appendChild(tap);

    await buildRun();
    renderControls();
    hook.tick = setInterval(renderAfk, 1000);
}

export function closeHook() {
    if (!hook) return;
    hook.host.style.display = 'none';
    hook.pause();
}

export function isHookOpen() {
    return !!hook && hook.host.style.display !== 'none';
}

// ------------------------------------------------------------------ thanh điều khiển dưới
let afkBase = null;
function renderAfk() {
    if (!hook) return;
    const a = state.data?.afkStatus;
    if (!a) return;
    if (!afkBase || afkBase.src !== a) afkBase = { src: a, t0: performance.now() };
    const el = Math.min(a.maxSeconds, a.elapsedSeconds + (performance.now() - afkBase.t0) / 1000);
    hook.ui.text('Text_offline_time', hms(el));
    const bar = hook.ui.el('LoadingBar_offline');
    const fill = bar && bar.querySelector('.hvu-bar');
    if (fill) fill.style.width = `${Math.min(100, (el / Math.max(1, a.maxSeconds)) * 100)}%`;
}

function renderControls() {
    if (!hook) return;
    const s = nextStage();
    const power = state.data?.totalTeamPower || 0;
    if (s) {
        const low = power < s.recommendedPower;
        hook.label.innerHTML = `<b>Chương ${s.chapter} • Ải ${s.stageCode}${s.bossStage ? ' • BOSS' : ''}</b>`
            + `<small class="${low ? 'low' : ''}">Lực chiến ${fmt(power)} / đề xuất ${fmt(s.recommendedPower)} • Bản đồ ›</small>`;
    }
    const allClear = s && s.cleared;
    hook.ui.show('Button_challenge', !allClear);
    renderAfk();
}

// ------------------------------------------------------------------ khiêu chiến ải
async function challenge(stageNumber = null) {
    const s = stageNumber ? (state.data?.stages || []).find(x => x.stageNumber === stageNumber) : nextStage();
    if (!s) return;
    if (!stageNumber && s.cleared) { showToast('Đã qua toàn bộ ải đang mở.'); return; }
    let report;
    try {
        report = await GameApi.battleStage(s.stageNumber);
    } catch (e) {
        showToast(e.message || 'Không khiêu chiến được', true);
        return;
    }
    hook.pause();
    await playBattle(report, {
        host: document.getElementById('classicRoot'),
        title: report.stageTitle,
        playerName: state.data?.profile?.username || 'Bạn',
        onClose: async () => {
            await refreshState();
            renderControls();
            hook.resume();
        },
        nextLabel: 'Ải tiếp',
        onReplay: async () => {
            await refreshState();
            renderControls();
            challenge(report.victory ? null : s.stageNumber);
        },
    });
}

// ------------------------------------------------------------------ nhận thưởng treo máy (UIHookReward)
function rewardCells(list) {
    const box = document.createElement('div');
    box.className = 'hk-goods';
    list.filter(([, v]) => v > 0).forEach(([key, v, q]) => {
        const w = document.createElement('div');
        w.className = 'hvu';
        w.style.height = '110px';
        const cell = itemCell({ iconHtml: packIcon(key, 100) || '', quality: q ?? 4, count: fmtCompact(v) });
        cell.style.left = '0px'; cell.style.top = '0px';
        w.title = fmt(v);
        w.appendChild(cell);
        box.appendChild(w);
    });
    return box;
}

async function openHookReward() {
    await refreshState();
    const a = state.data?.afkStatus;
    if (!a) return;
    const ui = await openHvbvScreen('UIHookReward');
    ui.text('Text_reward_time_des', 'Thời gian tích luỹ: ');
    ui.text('Text_reward_time', `${hms(a.elapsedSeconds)} / ${hms(a.maxSeconds)}`);
    ui.text('Text_reward_des2', 'Đã tích luỹ');
    ui.text('Text_get', 'Nhận');
    ui.hide('Button_drop_show');
    const rates = [['cur:GOLD', `${fmt(a.goldPerMin)}/p`], ['cur:EXP', `${fmt(a.expPerMin)}/p`], ['cur:STONES', `${a.stonesPerMin}/p`], ['cur:NORMAL_TICKET', 'ngẫu nhiên']];
    rates.forEach(([k, t], i) => {
        ui.text(`Text_drop_${i + 1}`, t);
        const ic = ui.el(`Image_icon_${i + 1}`);
        if (ic) { ic.style.backgroundImage = ''; ic.innerHTML = packIcon(k, 60) || ''; }
    });
    const goods = [['cur:GOLD', a.accruedGold], ['cur:EXP', a.accruedExp], ['cur:STONES', a.accruedStones],
        ['cur:NORMAL_TICKET', a.accruedNormalTickets], ['cur:FRIENDSHIP', a.accruedFriendshipPoints]];
    const lv = ui.el('ListView_goods');
    const empty = goods.every(([, v]) => !(v > 0));
    if (lv) { lv.innerHTML = ''; if (!empty) lv.appendChild(rewardCells(goods)); }
    ui.show('Image_no_list', empty);
    ui.text('Text_no_list_des', 'Chưa có thu nhập');
    ui.click('Button_get', async () => {
        try {
            const r = await GameApi.claimAfk();
            ui.close();
            showToast(`Nhận: ${fmt(r.goldGained)} vàng • ${fmt(r.expGained)} EXP • ${fmt(r.stonesGained)} đá`
                + (r.normalTicketsGained ? ` • ${r.normalTicketsGained} vé` : ''));
            await refreshState();
            afkBase = null;
            renderControls();
        } catch (e) {
            showToast(e.message || 'Không nhận được', true);
        }
    });
}

// ------------------------------------------------------------------ chiến đấu nhanh (UIFastFighting)
async function openFastFight() {
    await refreshState();
    const a = state.data?.afkStatus || {};
    const ui = await openHvbvScreen('UIFastFighting');
    const left = Math.max(0, (a.quickBattleMaxDaily || 0) - (a.quickBattleUsedToday || 0));
    const cost = a.nextQuickBattleGemCost || 0;
    ui.text('Text_des1', 'Đánh nhanh nhận ngay thu nhập 2 giờ treo máy');
    ui.text('Text_card_des', `Mỗi ngày ${a.quickBattleMaxDaily || 0} lượt`);
    ['Text_not_active', 'Text_activate', 'Text_vip_activated', 'Image_1', 'Button_question', 'Text_today_fight_free'].forEach(n => ui.hide(n));
    ui.text('Text_1', 'Có thể nhận được');
    ui.all('Text_fast_fight').forEach(t => {
        if (t.closest('[data-n="Button_fast_fight"]')) ui.text(t, 'Đánh nhanh'); else ui.text(t, 'Còn hôm nay:');
    });
    ui.all('Text_fast_fight_0').forEach(t => { if (t.closest('[data-n="Button_fast_fight"]')) ui.hide(t); else ui.text(t, 'lượt'); });
    ui.text('Text_today_fight_num', String(left));
    const money = ui.el('Panel_money');
    if (cost > 0) {
        const ic = ui.el('Image_money');
        if (ic) { ic.style.backgroundImage = ''; ic.innerHTML = packIcon('cur:GEMS', 60) || ''; }
        ui.text('Text_cost_num', fmt(cost));
    } else if (money) {
        ui.text('Text_cost_num', 'Miễn phí');
        ui.hide('Image_money');
    }
    const lv = ui.el('ListView_goods');
    if (lv) {
        lv.innerHTML = '';
        lv.appendChild(rewardCells([['cur:GOLD', a.goldPerMin * 120], ['cur:EXP', a.expPerMin * 120], ['cur:STONES', Math.round(a.stonesPerMin * 120)]]));
    }
    ui.click('Button_fast_fight', async () => {
        if (left <= 0) { showToast('Hết lượt đánh nhanh hôm nay.', true); return; }
        if (cost > 0 && !(await openComicConfirmModal({ title: 'Đánh nhanh', desc: `Tốn ${fmt(cost)} kim cương cho lượt đánh nhanh này?` }))) return;
        try {
            const r = await GameApi.quickBattle();
            ui.close();
            showToast(`Đánh nhanh: ${fmt(r.goldGained)} vàng • ${fmt(r.expGained)} EXP • ${fmt(r.stonesGained)} đá`);
            await refreshState();
            renderControls();
        } catch (e) {
            showToast(e.message || 'Không đánh nhanh được', true);
        }
    });
}

// ------------------------------------------------------------------ đội hình chạy + đánh quái (Panel_run)
async function buildRun() {
    const run = hook.ui.el('Panel_run');
    if (!run || typeof spine === 'undefined') return;
    const canvas = document.createElement('canvas');
    const dpr = Math.min(2, window.devicePixelRatio || 1);
    canvas.width = Math.round(W * dpr * 0.75);
    canvas.height = Math.round(H * dpr * 0.75);
    canvas.style.cssText = `position:absolute;left:0;bottom:0;width:${W}px;height:${H}px;pointer-events:none`;
    run.insertBefore(canvas, run.firstChild);
    const fxLayer = document.createElement('div');
    fxLayer.style.cssText = `position:absolute;left:0;bottom:0;width:${W}px;height:${H}px;pointer-events:none`;
    run.appendChild(fxLayer);
    let stage;
    try {
        stage = new SpineStage(canvas);
    } catch {
        return;
    }
    hook.stage = stage;
    const slotPos = (k) => HOOK_SLOTS[k] || [360, 600];
    hook.slotPos = slotPos;
    await loadTeam();
    // quái: lấy đội địch của trận treo máy để có mẫu
    let foes = [];
    try {
        const idle = await GameApi.getIdleBattle();
        foes = (idle.initialUnits || []).filter(u => !u.playerSide).map(u =>
            typeof u.assetKey === 'string' && u.assetKey.startsWith('sanim_') ? u.assetKey : modelFor(u.templateCode, u.role));
    } catch { /* bỏ qua */ }
    if (!foes.length) foes = ['sanim_131011'];
    hook.foes = foes;
    hook.fxLayer = fxLayer;
    loop();
}

/** (Nạp lại) đội hình đang lưu lên sân chạy. */
async function loadTeam() {
    const stage = hook.stage;
    if (!stage) return;
    (hook.heroes || []).forEach(({ a }) => { a.done = true; });
    const [collection, formation] = await Promise.all([
        GameApi.getOriginalHeroCollection(), GameApi.getOriginalHeroFormation()
    ]);
    const fx = await loadEffects();
    const byInstanceId = new Map();
    (collection.heroes || []).forEach(entry => {
        (entry.instances || []).forEach(instance => {
            const id = Number(instance.instanceId ?? instance.id);
            if (Number.isSafeInteger(id) && id > 0) {
                byInstanceId.set(id, { ...entry.source, originalHeroId: entry.originalHeroId });
            }
        });
    });
    const team = (formation.slots || [])
        .filter(slot => slot.originalHeroInstanceId && byInstanceId.has(Number(slot.originalHeroInstanceId)))
        .map(slot => ({
            cell: slot.gridCell ?? slot.slotIndex,
            hero: byInstanceId.get(Number(slot.originalHeroInstanceId))
        }));
    const heroes = [];
    await Promise.all(team.map(async ({ cell, hero }) => {
        const model = `sanim_${hero.modelId}`;
        try {
            const data = await stage.loadData(model);
            const [x, y] = hook.slotPos(Math.max(0, Math.min(8, cell)) + 1);
            const a = stage.addActor(data, x, y, false);
            a.st.setAnimation(0, data.findAnimation('move') ? 'move' : 'holdon', true);
            const heroId = Math.floor(Number(hero.modelId) / 10);
            heroes.push({ a, perf: (fx[heroId] || {}).att || fx.basic || {} });
        } catch { /* thiếu mẫu: bỏ qua */ }
    }));
    hook.heroes = heroes;
}
async function loop() {
    const h = hook;
    const waitRun = async (ms) => { const t = performance.now(); while (performance.now() - t < ms || !h.running) await sleep(100); };
    for (;;) {
        // chạy
        h.host.classList.remove('hk-stop');
        h.heroes.forEach(({ a }) => a.st.setAnimation(0, a.data.findAnimation('move') ? 'move' : 'holdon', true));
        await waitRun(5000);
        // gặp quái: quái chạy vào từ phải
        const n = Math.min(3, Math.max(1, h.foes.length));
        const enemies = [];
        for (let i = 0; i < n; i++) {
            try {
                const data = await h.stage.loadData(h.foes[i % h.foes.length]);
                const [x, y] = h.slotPos(10 + i);
                const e = h.stage.addActor(data, x + 320, y, true);
                e.st.setAnimation(0, data.findAnimation('move') ? 'move' : 'holdon', true);
                e.hp = 3;
                enemies.push(e);
            } catch { /* bỏ qua */ }
        }
        for (let t = 0; t <= 20; t++) {
            enemies.forEach(e => { e.x = e.homeX - 320 * (t / 20); });
            await waitRun(35);
        }
        h.host.classList.add('hk-stop');
        enemies.forEach(e => { e.st.setAnimation(0, 'holdon', true); });
        h.heroes.forEach(({ a }) => a.st.setAnimation(0, 'holdon', true));
        // đánh: mỗi tướng ra đòn, trúng đòn ở sự kiện faqi/chufa gốc
        for (let round = 0; round < 2 && enemies.some(e => !e.dead); round++) {
            for (const hero of h.heroes) {
                const alive = enemies.filter(e => !e.dead);
                if (!alive.length) break;
                const target = alive[Math.floor(Math.random() * alive.length)];
                hit(h, hero, target);
                await waitRun(650);
            }
        }
        enemies.filter(e => !e.dead).forEach(e => kill(h, e));
        h.heroes.forEach(({ a }) => { if (a.data.findAnimation('win')) { a.st.setAnimation(0, 'win', false); a.st.addAnimation(0, 'holdon', true, 0); } });
        await waitRun(1600);
        enemies.forEach(e => { e.done = true; });
        if (!hook || hook !== h) return;
    }
}

function hit(h, hero, target) {
    const a = hero.a;
    if (!a.data.findAnimation('att')) return;
    a.st.setAnimation(0, 'att', false);
    a.st.addAnimation(0, 'holdon', true, 0);
    let done = false;
    const land = () => {
        if (done) return;
        done = true;
        const pf = hero.perf;
        if (pf && pf.hit) {
            const [id, z, idx] = pf.hit;
            h.stage.loadData(`seffect_${id}`, FX_DIR).then(d => h.stage.addEffect(d, `animation_${idx}`, target.x, target.y, { flip: true, z: z < 0 ? -1 : 5 })).catch(() => {});
        }
        if (target.dead) return;
        target.st.setAnimation(0, 'behit', false);
        target.st.addAnimation(0, 'holdon', true, 0);
        const num = document.createElement('div');
        num.className = 'hk-dmg';
        num.textContent = `-${Math.round(300 + Math.random() * 900)}`;
        num.style.left = `${target.x}px`;
        num.style.bottom = `${target.y + 120}px`;
        h.fxLayer.appendChild(num);
        setTimeout(() => num.remove(), 950);
        target.hp -= 1;
        if (target.hp <= 0) kill(h, target);
    };
    const listener = { event: (_e, ev) => { if (/^(faqi|chufa)/.test(ev.data.name)) land(); } };
    a.st.addListener(listener);
    setTimeout(() => { land(); a.st.removeListener(listener); }, 900);
}

function kill(h, e) {
    if (e.dead) return;
    e.dead = true;
    if (e.data.findAnimation('death')) e.st.setAnimation(0, 'death', false);
    (async () => { await sleep(600); for (let i = 10; i >= 0; i--) { e.alpha = i / 10; await sleep(30); } })();
}

