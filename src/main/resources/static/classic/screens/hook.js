// Classic — màn Ra Trận / treo máy gốc (UIHook): nền chạy ngang, đội hình chạy + đánh quái liên tục,
// thanh tích luỹ treo máy, nhận thưởng treo máy (UIHookReward), chiến đấu nhanh (UIFastFighting),
// khiêu chiến ải tiếp theo → trận đánh thật theo TAB_Level gốc (POST /api/original/chapter/challenge/{levelId}).
/* global spine */

import { itemCell, mountHvbvScreen, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { FX_DIR, SpineStage, loadEffects } from '../engine/spine-stage.js';
import { playBgm, playButtonClick, playUiSfx } from '../engine/audio.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshState, showToast, state } from '../core/state.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { playBattle } from './battle.js';
import { openLine } from './line.js';
import { openMap } from './map.js';
import { openStageClearBox } from './stage-clear-box.js';
import { openStronger, openWorldLv } from './stronger.js';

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
#clHook .hvu-btn,#clHook .hvu-clickable,#clHook .hk-tap{pointer-events:auto}
#clHook [data-n="Panel_down"],#clHook [data-n="Panel_up"]{animation:hkScroll 26s linear infinite}
#clHook [data-n="Panel_up"]{animation-duration:40s}
#clHook.hk-stop [data-n="Panel_down"],#clHook.hk-stop [data-n="Panel_up"]{animation-play-state:paused}
@keyframes hkScroll{from{translate:0 0}to{translate:-${SCROLL_W}px 0}}
.hk-stage{position:absolute;left:160px;right:160px;top:118px;text-align:center;pointer-events:none;z-index:3}
.hk-stage b{display:inline-block;padding:6px 22px;border-radius:18px;background:rgba(10,8,30,.72);border:1px solid #c9a64a;
  font:800 26px 'HVBV-UTM',system-ui,sans-serif;color:#ffe9a6;text-shadow:0 0 3px #000}
.hk-stage small{display:inline-block;margin-top:6px;padding:3px 14px;border-radius:12px;background:rgba(10,8,30,.78);font:700 18px system-ui;color:#d6ffcf;text-shadow:0 1px 3px #000}
.hk-stage small.low{color:#ffb4a2}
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

/** Trạng thái Chinh chiến gốc (GET /api/original/chapter) — TAB_Level/TAB_Vip/TAB_StageClear. */
let chapter = null;
let chapterAt = 0;
export async function loadChapter() {
    try {
        chapter = await GameApi.getChapter();
        chapterAt = performance.now();
    } catch (e) {
        showToast(e.message || 'Không tải được Chinh chiến', true);
    }
    return chapter;
}
export function chapterState() {
    return chapter;
}
const ITEM_ICON = '/classic-game/res/icon/Item/item_';
const HEAD_ICON = '/classic-game/res/icon/HeroHead/herohead_';
/** Ô vật phẩm gốc TAB_Item (thẻ/mảnh tướng icon ≥ 100000 dùng HeroHead, vật phẩm thường dùng Item). */
export function originalItemCell(it, size = 100) {
    const iconId = Number(it.icon || it.itemId || 0);
    const isHero = Number(it.itemType) === 5001 || Number(it.itemType) === 5002 || iconId >= 100000;
    const url = isHero ? `${HEAD_ICON}${iconId}.png` : `${ITEM_ICON}${iconId}.png`;
    const cell = itemCell({ icon: url, quality: it.quality ?? 0, count: fmtCompact(it.count ?? it.perMinute ?? 0), size });
    cell.title = `${it.name} ×${fmt(it.count ?? 0)}`;
    return cell;
}
function itemRow(list) {
    const box = document.createElement('div');
    box.className = 'hk-goods';
    (list || []).filter(it => (it.count ?? 0) > 0).forEach(it => {
        const w = document.createElement('div');
        w.className = 'hvu';
        w.style.height = '110px';
        const cell = originalItemCell(it);
        cell.style.left = '0px'; cell.style.top = '0px';
        w.appendChild(cell);
        box.appendChild(w);
    });
    return box;
}
function awardToast(prefix, award) {
    const parts = (award || []).slice(0, 6).map(a => `${a.name} ×${fmt(a.count)}`);
    showToast(`${prefix}: ${parts.join(' • ') || 'không có vật phẩm'}${(award || []).length > 6 ? ' …' : ''}`);
}

let hook = null;

/** Mở màn treo máy trong khung #classicRoot (nằm trên Thành Chính, dưới thanh HUD). */
export async function openHook() {
    ensureCss();
    playBgm('afk');
    if (hook) {
        hook.host.style.display = '';
        hook.resume();
        if (!hook.tick) hook.tick = setInterval(renderAfk, 1000);
        renderControls();
        loadChapter().then(() => {
            if (hook && hook.host.style.display !== 'none') renderControls();
        }).catch(() => {});
        return;
    }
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
    label.onclick = (ev) => { ev.stopPropagation(); playButtonClick(); openMap({ onFight: () => challenge() }); };

    ui.text('Text_fast', 'Đánh nhanh');
    ui.text('Text_lineup', 'Đội hình');
    // Nâng cụm nút đáy UIHook lên trên thanh điều hướng dưới (UIMainHome) để không bị che khuất
    const fb = ui.el('Panel_fight_begin');
    if (fb) fb.style.bottom = '16px';
    ['Button_fast', 'Button_lineup', 'Button_challenge'].forEach(n => {
        const b = ui.el(n);
        if (b) { b.style.zIndex = '12'; b.style.pointerEvents = 'auto'; }
    });
    ui.click('Button_fast', () => openFastFight());
    ui.click('Button_lineup', () => openLine({ onSaved: async () => { await loadTeam(); renderControls(); } }));
    ui.click('Button_challenge', () => { playUiSfx('ui_invasion'); challenge(); });

    // G8 — Nút Mạnh Hơn (UIStronger) & Cấp Thế Giới (UIWorldLv) gọn góc phải màn Ra Trận
    const g8Rail = document.createElement('div');
    g8Rail.className = 'hvu';
    g8Rail.style.cssText = 'right:16px;top:164px;display:flex;flex-direction:column;gap:8px;z-index:16;pointer-events:auto';
    const mkG8Pill = (label, bg, fn) => {
        const b = document.createElement('button');
        b.type = 'button';
        b.className = 'hvu-clickable';
        b.style.cssText = `padding:7px 14px;border-radius:14px;border:1.5px solid #ffd46b;background:${bg};color:#fff7dc;`
            + 'font:800 16px HVBV-UTM,sans-serif;text-shadow:0 1px 3px #000;cursor:pointer;box-shadow:0 3px 10px rgba(0,0,0,.45);white-space:nowrap';
        b.textContent = label;
        b.onclick = (ev) => { ev.stopPropagation(); playButtonClick(); fn(); };
        return b;
    };
    g8Rail.append(
        mkG8Pill('💪 Mạnh Hơn', 'linear-gradient(180deg,rgba(180,83,9,.94),rgba(124,45,18,.96))', () => openStronger(2)),
        mkG8Pill('🌍 Cấp Thế Giới', 'linear-gradient(180deg,rgba(29,78,216,.92),rgba(30,58,138,.96))', () => openWorldLv()),
    );
    (ui.el('Panel_root_1') || ui.root).appendChild(g8Rail);
    // vùng bấm nhận thưởng treo máy (rương gốc đặt trên thanh đồng hồ, không chồng chữ)
    const tap = document.createElement('div');
    tap.className = 'hk-tap';
    tap.style.cssText += 'left:265px;width:190px;bottom:356px;height:126px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:4px';
    tap.innerHTML = `<div style="width:82px;height:82px;background:url('${uiTex('icon_box_box_1.png')}') center/contain no-repeat;filter:drop-shadow(0 4px 10px rgba(255,212,96,.85))"></div>`
        + `<div style="padding:2px 10px;border-radius:12px;background:rgba(16,10,28,.82);border:1px solid #ffd46b;color:#ffe9a6;font:800 16px 'HVBV-UTM',sans-serif;text-shadow:0 1px 3px #000">Rương Treo Máy</div>`;
    tap.title = 'Nhận thưởng treo máy';
    tap.onclick = (ev) => { ev.stopPropagation(); playButtonClick(); openHookReward(); };
    if (fb) fb.appendChild(tap);

    // Nút Rương Chương (TAB_StageClear Type 1 → UIChapterRewardBox gốc)
    const chBox = document.createElement('div');
    chBox.className = 'hk-tap';
    chBox.style.cssText += 'left:572px;width:132px;bottom:340px;height:112px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:4px';
    chBox.innerHTML = `<div style="position:relative;width:72px;height:72px;background:url('${uiTex('icon_box_box_1.png')}') center/contain no-repeat;filter:hue-rotate(18deg) drop-shadow(0 4px 10px rgba(255,190,80,.85))">`
        + `<span class="hk-ch-dot" style="display:none;position:absolute;right:0;top:0;width:18px;height:18px;border-radius:50%;background:#ef4444;border:2px solid #fff"></span></div>`
        + `<div style="padding:2px 8px;border-radius:10px;background:rgba(16,10,28,.82);border:1px solid #ffd46b;color:#ffe9a6;font:800 15px 'HVBV-UTM',sans-serif;text-shadow:0 1px 3px #000">Rương Chương</div>`;
    chBox.title = 'Thưởng mốc vượt ải (Rương Chương)';
    chBox.onclick = (ev) => {
        ev.stopPropagation();
        playButtonClick();
        openStageClearBox({
            progressPrefix: 'Ải',
            loadData: async () => {
                await loadChapter();
                renderControls();
                return { progress: chapter?.levelId || 0, items: chapter?.stageClear || [] };
            },
            claimNext: async () => {
                const r = await GameApi.claimStageClear();
                await loadChapter();
                renderControls();
                return r;
            },
            onGoto: () => challenge(),
        });
    };
    if (fb) fb.appendChild(chBox);
    hook.chDot = chBox.querySelector('.hk-ch-dot');

    await loadChapter();
    await buildRun();
    renderControls();
    hook.tick = setInterval(renderAfk, 1000);
}

export function closeHook() {
    if (!hook) return;
    if (hook.tick) {
        clearInterval(hook.tick);
        hook.tick = null;
    }
    hook.host.style.display = 'none';
    hook.pause();
    playBgm('pick');
}

export function isHookOpen() {
    return !!hook && hook.host.style.display !== 'none';
}

// ------------------------------------------------------------------ thanh điều khiển dưới
function renderAfk() {
    if (!hook || !chapter) return;
    const h = chapter.hangup;
    const el = Math.min(h.maxSeconds, h.elapsedSeconds + (performance.now() - chapterAt) / 1000);
    hook.ui.text('Text_offline_time', hms(el));
    const bar = hook.ui.el('LoadingBar_offline');
    const fill = bar && bar.querySelector('.hvu-bar');
    if (fill) fill.style.width = `${Math.min(100, (el / Math.max(1, h.maxSeconds)) * 100)}%`;
}

function renderControls() {
    if (!hook || !chapter) return;
    const n = chapter.nextLevel;
    const ch = chapter.currentChapter;
    if (n) {
        const low = chapter.playerLevel < n.openLevel;
        hook.label.innerHTML = `<b>${ch ? `${ch.name} • ` : ''}${n.name}${n.bossShow ? ' • BOSS' : ''}</b>`
            + `<small class="${low ? 'low' : ''}" style="white-space:nowrap;font-size:15px">Đã qua ${chapter.levelId}/${chapter.maxLevelId} • LC quái ${fmt(n.fightValue)}`
            + `${low ? ` • cần Lv${n.openLevel}` : ''} • Bản đồ ›</small>`;
    } else {
        hook.label.innerHTML = `<b>Đã vượt toàn bộ ${chapter.maxLevelId} ải</b>`;
    }
    hook.ui.show('Button_challenge', !!n);
    if (hook.chDot) {
        const hasClaimable = (chapter.stageClear || []).some(x => x.claimable);
        hook.chDot.style.display = hasClaimable ? 'block' : 'none';
    }
    renderAfk();
}

// ------------------------------------------------------------------ khiêu chiến ải (MSG_CHAPTER_CHALLENGE)
async function challenge() {
    if (!chapter) await loadChapter();
    const n = chapter && chapter.nextLevel;
    if (!n) { showToast('Đã qua toàn bộ ải.'); return; }
    if (chapter.playerLevel < n.openLevel) { showToast(`Cần cấp nhân vật ${n.openLevel} để khiêu chiến ${n.name}.`, true); return; }
    let res;
    try {
        res = await GameApi.challengeLevel(n.id);
    } catch (e) {
        if ((e.message || '').includes('Chưa bày trận')) {
            showToast('Hãy xếp tướng gốc vào đội hình trước khi khiêu chiến.', true);
            await openLine({ onBattle: () => challenge() });
            return;
        }
        showToast(e.message || 'Không khiêu chiến được', true);
        return;
    }
    const report = { ...res.battle, originalAward: res.award };
    hook.pause();
    await playBattle(report, {
        host: document.getElementById('classicRoot'),
        title: report.stageTitle,
        playerName: state.data?.profile?.username || 'Bạn',
        onClose: async () => {
            await Promise.all([refreshState(), loadChapter()]);
            await refreshFoes();
            renderControls();
            hook.resume();
        },
        nextLabel: 'Ải tiếp',
        onReplay: async () => {
            await Promise.all([refreshState(), loadChapter()]);
            renderControls();
            challenge();
        },
    });
    if (res.victory && res.playerLevelAfter > res.playerLevelBefore) {
        showToast(`Lên cấp nhân vật ${res.playerLevelAfter}!`);
    }
}

// ------------------------------------------------------------------ nhận thưởng treo máy (UIHookReward)
async function openHookReward() {
    await loadChapter();
    if (!chapter) return;
    const h = chapter.hangup;
    const ui = await openHvbvScreen('UIHookReward');
    ui.text('Text_reward_time_des', 'Thời gian tích luỹ: ');
    ui.text('Text_reward_time', `${hms(h.elapsedSeconds)} / ${hms(h.maxSeconds)}`);
    ui.text('Text_reward_des2', 'Đã tích luỹ');
    ui.text('Text_get', 'Nhận');
    ui.hide('Button_drop_show');
    // UIHookReward gốc: 4 ô 8001/8003/8004/8005 hiện "MinDropNum/m" của TAB_Level.HangUpReward
    const order = [8001, 8003, 8004, 8005];
    order.forEach((id, i) => {
        const r = (h.rates || []).find(x => x.itemId === id);
        ui.text(`Text_drop_${i + 1}`, `${r ? fmt(r.perMinute) : 0}/m`);
        const ic = ui.el(`Image_icon_${i + 1}`);
        if (ic) ic.style.backgroundImage = `url('${ITEM_ICON}${id}.png')`;
    });
    const minutes = Math.floor(h.elapsedSeconds / 60);
    const est = (h.rates || []).map(r => ({ ...r, count: r.perMinute * minutes }));
    const lv = ui.el('ListView_goods');
    const empty = minutes < 1;
    if (lv) { lv.innerHTML = ''; if (!empty) lv.appendChild(itemRow(est)); }
    ui.show('Image_no_list', empty);
    ui.text('Text_no_list_des', 'Chưa có thu nhập (tích luỹ tối thiểu 1 phút)');
    ui.enable('Button_get', !empty);
    ui.click('Button_get', async () => {
        if (empty) {
            showToast('Chưa tích luỹ đủ 1 phút treo máy.');
            return;
        }
        try {
            const r = await GameApi.claimHangup();
            ui.close();
            awardToast('Thu hoạch treo máy', r.award);
            await Promise.all([refreshState(), loadChapter()]);
            renderControls();
        } catch (e) {
            showToast(e.message || 'Không nhận được', true);
        }
    });
}

// ------------------------------------------------------------------ Tốc chiến (UIFastFighting / MSG_CHAPTER_FAST)
async function openFastFight() {
    await loadChapter();
    if (!chapter) return;
    const f = chapter.fast;
    const ui = await openHvbvScreen('UIFastFighting');
    const left = f.freeLeft + f.buyLeft;
    const cost = f.nextCost;
    ui.text('Text_des1', `Tốc Chiến có thể nhận ${f.minutes} phút lợi ích chiến đấu`);
    ui.text('Text_card_des', `Mỗi ngày miễn phí ${f.freeTotal} lần, mua thêm ${f.buyTotal} lần`);
    ['Text_not_active', 'Text_activate', 'Text_vip_activated', 'Image_1', 'Button_question', 'Text_today_fight_free'].forEach(n => ui.hide(n));
    ui.text('Text_1', 'Có thể nhận được');
    ui.all('Text_fast_fight').forEach(t => {
        if (t.closest('[data-n="Button_fast_fight"]')) ui.text(t, cost > 0 ? 'Tốc chiến' : 'Tốc Chiến miễn phí'); else ui.text(t, 'Còn hôm nay:');
    });
    ui.all('Text_fast_fight_0').forEach(t => { if (t.closest('[data-n="Button_fast_fight"]')) ui.hide(t); else ui.text(t, 'lượt'); });
    ui.text('Text_today_fight_num', String(left));
    const money = ui.el('Panel_money');
    if (cost > 0) {
        if (money) { money.classList.remove('hvu-hide'); money.style.left = '250px'; money.style.bottom = '368px'; }
        const ic = ui.el('Image_money');
        if (ic) { ic.innerHTML = ''; ic.style.backgroundImage = `url('${ITEM_ICON}8002.png')`; }
        ui.text('Text_cost_num', fmt(cost));
    } else if (money) {
        money.classList.add('hvu-hide');
    }
    const lv = ui.el('ListView_goods');
    if (lv) { lv.innerHTML = ''; lv.appendChild(itemRow(f.preview)); }
    ui.click('Button_fast_fight', async () => {
        if (left <= 0 || cost < 0) { showToast('Đã dùng hết lượt', true); return; }
        if (cost > 0 && !(await openComicConfirmModal({ title: 'Tốc chiến', desc: `Tốn ${fmt(cost)} Kim Cương cho lượt Tốc chiến này?` }))) return;
        try {
            const r = await GameApi.fastFight();
            ui.close();
            awardToast('Tốc chiến', r.award);
            await Promise.all([refreshState(), loadChapter()]);
            renderControls();
        } catch (e) {
            showToast(e.message || 'Không Tốc chiến được', true);
        }
    });
}

// ------------------------------------------------------------------ đội hình chạy + đánh quái (Panel_run)
async function buildRun() {
    const run = hook.ui.el('Panel_run');
    if (!run || typeof spine === 'undefined') return;
    const canvas = document.createElement('canvas');
    const dpr = Math.min(2, Math.max(1.5, window.devicePixelRatio || 1));
    canvas.width = Math.round(W * dpr);
    canvas.height = Math.round(H * dpr);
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
    // quái: lấy đúng quái TAB_Level của ải kế tiếp (RoleShapesID gốc)
    await refreshFoes();
    const foes = hook.foes;
    hook.fxLayer = fxLayer;
    loop();
}

async function refreshFoes() {
    if (!hook) return;
    const lvl = chapter && (chapter.nextLevel || null);
    const foes = (lvl?.monsters || []).map(m => `sanim_${m.shapeId}`);
    hook.foes = foes.length ? foes : (hook.foes || ['sanim_131011']);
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
                byInstanceId.set(id, {
                    ...entry.source,
                    originalHeroId: entry.originalHeroId,
                    activeModelId: instance.selectedModelId || entry.source?.modelId,
                });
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
        const activeModel = hero.activeModelId || hero.modelId;
        const model = `sanim_${activeModel}`;
        try {
            const data = await stage.loadData(model);
            const [x, y] = hook.slotPos(Math.max(0, Math.min(8, cell)) + 1);
            const a = stage.addActor(data, x, y, false);
            a.st.setAnimation(0, data.findAnimation('move') ? 'move' : 'holdon', true);
            const heroId = Math.floor(Number(String(activeModel).split('_')[0]) / 10);
            heroes.push({ a, perf: (fx[activeModel] || fx[heroId] || {}).att || fx.basic || {} });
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
            const hy = pf.ht === 2 ? target.y : (pf.ht === 3 ? target.y + (target.h || 140) * 0.85 : target.y + (target.h || 140) * 0.5);
            h.stage.loadData(`seffect_${id}`, FX_DIR)
                .then(d => h.stage.addEffect(d, `animation_${idx}`, target.x, hy, { scale: a.scale || 0.3, flip: false, z: z < 0 ? z : 15 }))
                .catch(() => {});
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

