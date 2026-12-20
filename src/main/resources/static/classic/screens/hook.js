// Classic — màn Ra Trận / treo máy gốc (UIHook): nền chạy ngang, đội hình chạy + đánh quái liên tục,
// thanh tích luỹ treo máy, nhận thưởng treo máy (UIHookReward), chiến đấu nhanh (UIFastFighting),
// khiêu chiến ải tiếp theo → trận đánh thật theo TAB_Level gốc (POST /api/original/chapter/challenge/{levelId}).
/* global spine */

import { itemCell, mountHvbvScreen, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { FX_DIR, SpineStage, loadEffects } from '../engine/spine-stage.js';
import { playBgm, playButtonClick, playUiSfx } from '../engine/audio.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshState, showToast, state } from '../core/state.js';
import { openComicConfirmModal, openItemDetailModal, showRewardPopup } from '../core/confirm.js';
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
    const isHero = Number(it.itemType) === 5001 || Number(it.itemType) === 5002 || (iconId >= 100000 && iconId < 1000000);
    const url = isHero ? `${HEAD_ICON}${iconId}.png` : `${ITEM_ICON}${iconId}.png`;
    const cell = itemCell({ icon: url, quality: it.quality ?? 0, count: fmtCompact(it.count ?? it.perMinute ?? 0), size });
    cell.title = `${it.name} ×${fmt(it.count ?? 0)} — Nhấp xem chi tiết`;
    cell.style.cursor = 'pointer';
    cell.style.pointerEvents = 'auto';
    cell.onclick = (ev) => {
        ev.stopPropagation();
        openItemDetailModal({ ...it, icon: url });
    };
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
    if (Array.isArray(award) && award.length) {
        showRewardPopup(award, { title: String(prefix || 'NHẬN THƯỞNG').toUpperCase() });
    }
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
        mkG8Pill('🏆 Xếp Hạng Ải', 'linear-gradient(180deg,rgba(146,64,14,.94),rgba(92,38,10,.96))', () => openLevelRankPopup()),
        mkG8Pill('🎁 Quà Online', 'linear-gradient(180deg,rgba(15,118,110,.94),rgba(17,94,89,.96))', () => openLineRewardPopup()),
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

    // Nút Quà Vượt Ải (MSG_CHAPTER_EXTRAWARD — TAB_Level.ExtraDropid / TAB_LevelPrice, đối xứng góc trái với Rương Chương)
    const exBox = document.createElement('div');
    exBox.className = 'hk-tap';
    exBox.style.cssText += 'left:16px;width:136px;bottom:340px;height:112px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:4px';
    exBox.innerHTML = `<div style="position:relative;width:70px;height:70px;background:url('${uiTex('icon_box_box_1.png')}') center/contain no-repeat;filter:hue-rotate(-28deg) drop-shadow(0 4px 10px rgba(96,165,250,.85))">`
        + `<span class="hk-ex-dot" style="display:none;position:absolute;right:0;top:0;width:18px;height:18px;border-radius:50%;background:#ef4444;border:2px solid #fff"></span></div>`
        + `<div class="hk-ex-lbl" style="padding:2px 8px;border-radius:10px;background:rgba(16,10,28,.82);border:1px solid #7dd3fc;color:#e0f2fe;font:800 15px 'HVBV-UTM',sans-serif;text-shadow:0 1px 3px #000">Quà Vượt Ải</div>`;
    exBox.title = 'Quà mốc vượt ải';
    exBox.onclick = (ev) => { ev.stopPropagation(); playButtonClick(); openExtraAwardPopup(); };
    if (fb) fb.appendChild(exBox);
    hook.exBox = exBox;
    hook.exDot = exBox.querySelector('.hk-ex-dot');
    hook.exLbl = exBox.querySelector('.hk-ex-lbl');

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
    if (hook.exBox) {
        const ex = chapter.extraAward;
        hook.exBox.style.display = ex ? 'flex' : 'none';
        if (hook.exDot) hook.exDot.style.display = ex?.claimable ? 'block' : 'none';
        if (hook.exLbl && ex) hook.exLbl.textContent = ex.claimable ? 'Nhận Quà Ải!' : `Quà ${ex.levelName || 'Ải ' + ex.levelId}`;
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
    // Bật nút xem tỷ lệ rơi treo máy gốc (Button_drop_show) thay vì ẩn đi
    ui.show('Button_drop_show', true);
    ui.click('Button_drop_show', () => openDropPreviewPopup(h, chapter.extraAward));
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

// ------------------------------------------------------------------ Quà Vượt Ải chuẩn CSB gốc (UIHookPassReward — MSG_CHAPTER_EXTRAWARD)
async function openExtraAwardPopup() {
    await loadChapter();
    if (!chapter) return;
    const allMilestones = Array.isArray(chapter.extraAwards) && chapter.extraAwards.length
        ? chapter.extraAwards
        : (chapter.extraAward ? [{ ...chapter.extraAward, index: 1, claimed: false }] : []);
    if (!allMilestones.length) {
        showToast('Bạn đã nhận hết toàn bộ Quà Vượt Ải!', false);
        return;
    }
    const ui = await openHvbvScreen('UIHookPassReward', { touchClose: true });
    ui.click('Panel_touch', () => ui.close());

    const renderPass = () => {
        const list = Array.isArray(chapter?.extraAwards) && chapter.extraAwards.length
            ? chapter.extraAwards
            : (chapter?.extraAward ? [{ ...chapter.extraAward, index: 1, claimed: false }] : []);
        const wave1 = list.slice(0, 5);
        const wave2 = list.slice(5, 10);
        const firstMaxId = wave1.length ? wave1[wave1.length - 1].levelId : 0;
        const claimedUpTo = Number(chapter?.extraAwardLevelId || 0);
        const useWave2 = wave2.length > 0 && claimedUpTo >= firstMaxId;
        const wave = useWave2 ? wave2 : wave1;

        const titleEl = ui.el('Image_title');
        if (titleEl) {
            titleEl.style.backgroundImage = `url('/classic-game/res/icon/UIHookPassReward/passreward_${useWave2 ? 2 : 1}.png')`;
            titleEl.style.backgroundSize = 'contain';
            titleEl.style.backgroundPosition = 'center';
            titleEl.style.backgroundRepeat = 'no-repeat';
        }
        const heroEl = ui.el('Image_hero');
        const fifthItem = wave[wave.length - 1]?.items?.[0];
        if (heroEl && fifthItem) {
            const heroIconId = Number(fifthItem.icon || fifthItem.itemId || 0);
            if (heroIconId >= 100000) {
                heroEl.style.backgroundImage = `url('/classic-game/res/icon/HeroMvp/heromvp_${heroIconId}.png')`;
                heroEl.style.backgroundSize = 'contain';
                heroEl.style.backgroundPosition = 'center bottom';
                heroEl.style.backgroundRepeat = 'no-repeat';
            }
        }

        const progressMarks = [10, 30, 50, 75, 100];
        let reachedIdx = 0;
        const curLevel = Number(chapter?.levelId || 0);

        for (let i = 1; i <= 5; i++) {
            const m = wave[i - 1];
            const panel = ui.el(`Panel_item_${i}`);
            const gotImg = ui.el(`Image_got_${i}`);
            const passTxt = ui.el(`Text_pass_${i}`);
            const lightImg = ui.el(`Image_light_${i}`);
            if (!m) {
                if (panel) ui.hide(panel);
                if (gotImg) ui.hide(gotImg);
                if (passTxt) ui.hide(passTxt);
                if (lightImg) ui.hide(lightImg);
                continue;
            }
            if (panel) {
                ui.show(panel);
                const it = (m.items || [])[0] || { itemId: 8002, icon: 8002, quality: 4, count: 0, name: 'Quà Ải' };
                const iconId = Number(it.icon || it.itemId || 8002);
                const isHero = iconId >= 100000;
                const imgBg = panel.querySelector('[data-n="Image_item_bg"]');
                const imgItem = panel.querySelector('[data-n="Image_item"]');
                const imgBlack = panel.querySelector('[data-n="Image_black"]');
                const txtNum = panel.querySelector('[data-n="Text_num"]');
                if (imgBg) {
                    const q = Math.max(1, Math.min(6, Number(it.quality || 4)));
                    imgBg.style.backgroundImage = `url('/assets/hvbv-pack/ui/extra/quality_bg_${q}.png')`;
                    imgBg.style.backgroundSize = '100% 100%';
                }
                if (imgItem) {
                    imgItem.style.backgroundImage = `url('${isHero ? HEAD_ICON : ITEM_ICON}${iconId}.png')`;
                    imgItem.style.backgroundSize = 'contain';
                    imgItem.style.backgroundPosition = 'center';
                    imgItem.style.backgroundRepeat = 'no-repeat';
                }
                if (txtNum) txtNum.textContent = fmtCompact(it.count || 0);
                if (imgBlack) ui.show(imgBlack, !!m.claimed);
                panel.title = `${m.levelName || ('Ải ' + m.levelId)}: ${(m.items || []).map(x => `${x.name} ×${fmt(x.count)}`).join(', ')}`;
                panel.style.filter = m.claimable ? 'drop-shadow(0 0 10px #fde047)' : '';
            }
            if (gotImg) ui.show(gotImg, !!m.claimed);
            if (passTxt) {
                ui.show(passTxt);
                passTxt.textContent = `Ải ${m.levelId}`;
            }
            const reached = curLevel >= m.levelId;
            if (reached) reachedIdx = i;
            if (lightImg) ui.show(lightImg, reached);
        }

        let pct = 0;
        if (reachedIdx >= wave.length) {
            pct = progressMarks[Math.max(0, wave.length - 1)] || 100;
        } else {
            const prevLv = reachedIdx > 0 ? wave[reachedIdx - 1].levelId : 0;
            const nextLv = wave[reachedIdx]?.levelId || Math.max(1, prevLv + 1);
            const prevPct = reachedIdx > 0 ? progressMarks[reachedIdx - 1] : 0;
            const nextPct = progressMarks[reachedIdx] || 100;
            const ratio = Math.max(0, Math.min(1, (curLevel - prevLv) / Math.max(1, nextLv - prevLv)));
            pct = prevPct + ratio * (nextPct - prevPct);
        }
        ui.bar('LoadingBar_1', Math.round(pct));

        const claimableNow = !!chapter?.extraAward?.claimable;
        const btnGet = ui.el('Button_get');
        if (btnGet) {
            ui.show(btnGet);
            btnGet.classList.toggle('hvu-disabled', !claimableNow);
            btnGet.style.filter = claimableNow ? '' : 'grayscale(1) brightness(.75)';
            const lbl = btnGet.querySelector('[data-n="Text_19"]');
            if (lbl) lbl.textContent = claimableNow ? 'Nhận thưởng' : `Ải ${curLevel}/${chapter?.extraAward?.levelId || firstMaxId}`;
            btnGet.onclick = async (ev) => {
                ev.stopPropagation();
                if (!claimableNow) {
                    showToast(`Cần vượt ${chapter?.extraAward?.levelName || ('Ải ' + chapter?.extraAward?.levelId)} để nhận quà.`, true);
                    return;
                }
                try {
                    const r = await GameApi.claimExtraAward();
                    awardToast('Quà Vượt Ải', r.award);
                    await Promise.all([refreshState(), loadChapter()]);
                    renderControls();
                    if (!chapter?.extraAward) {
                        ui.close();
                        return;
                    }
                    renderPass();
                } catch (e) {
                    showToast(e.message || 'Không thể nhận Quà Vượt Ải', true);
                }
            };
        }
    };

    renderPass();
}

// ------------------------------------------------------------------ Xem Tỷ Lệ Rơi Treo Máy chuẩn CSB gốc (UIHookDropShow)
async function openDropPreviewPopup(hangup, extraAward) {
    const ui = await openHvbvScreen('UIHookDropShow', { touchClose: true });
    ui.click('Panel_touch', () => ui.close());
    ['Button_all', 'Button_now', 'Panel_chapter', 'Panel_stanza', 'Panel_item', 'ListView_goods'].forEach(n => ui.hide(n));
    const titleImg = ui.el('Image_8');
    if (titleImg) {
        titleImg.style.backgroundImage = `url('/classic-game/res/icon/UITitle/title_16.png')`;
        titleImg.style.backgroundSize = 'contain';
        titleImg.style.backgroundPosition = 'center';
        titleImg.style.backgroundRepeat = 'no-repeat';
    }

    const nowPanel = ui.el('Panel_stanza_now');
    if (nowPanel) {
        ui.show(nowPanel);
        const nowTxt = nowPanel.querySelector('[data-n="Text_stanza"]');
        if (nowTxt) {
            nowTxt.textContent = `Rơi treo máy hiện tại • Ải ${chapter?.levelId || 1} (tối đa ${Math.round((hangup?.maxSeconds || 43200) / 3600)}h)`;
            nowTxt.style.width = '540px';
            nowTxt.style.fontSize = '18px';
        }
        const nowList = nowPanel.querySelector('[data-n="ListView_stanza"]');
        if (nowList) {
            nowList.innerHTML = '';
            nowList.style.display = 'flex';
            nowList.style.flexDirection = 'row';
            nowList.style.flexWrap = 'nowrap';
            nowList.style.alignItems = 'center';
            nowList.style.gap = '10px';
            nowList.style.overflowX = 'auto';
            nowList.style.padding = '4px 8px';
            const merged = [
                ...(hangup?.rates || []).map(r => ({ ...r, count: `${fmtCompact(r.perMinute)}/m`, tip: `${r.name}: ${fmt(r.perMinute)}/phút (${fmt(r.perMinute * 60)}/giờ)` })),
                ...(hangup?.randomDrops || []).slice(0, 6).map(d => ({ ...d, tip: `Rơi ngẫu nhiên mỗi ${hangup?.randomDropIntervalMinutes || 5}p: ${d.name}` })),
            ];
            for (const it of merged) {
                const iconId = Number(it.icon || it.itemId || 8001);
                const isHero = iconId >= 100000;
                const cell = itemCell({
                    icon: `${isHero ? HEAD_ICON : ITEM_ICON}${iconId}.png`,
                    quality: it.quality ?? 0,
                    count: typeof it.count === 'string' ? it.count : fmtCompact(it.count ?? 1),
                    size: 86,
                });
                const w = document.createElement('div');
                w.style.cssText = 'position:relative;width:88px;height:88px;flex:0 0 88px';
                cell.style.left = '0px';
                cell.style.top = '0px';
                cell.title = it.tip || it.name || '';
                w.appendChild(cell);
                nowList.appendChild(w);
            }
        }
    }

    const upcomingList = ui.el('ListView_goods_now');
    const rowTpl = ui.el('Panel_stanza');
    if (upcomingList && rowTpl) {
        ui.show(upcomingList);
        upcomingList.innerHTML = '';
        upcomingList.style.display = 'flex';
        upcomingList.style.flexDirection = 'column';
        upcomingList.style.gap = '10px';
        upcomingList.style.overflowY = 'auto';
        const upcoming = (chapter?.extraAwards || []).filter(m => !m.claimed).slice(0, 4);
        if (!upcoming.length && extraAward) upcoming.push(extraAward);
        for (const m of upcoming) {
            const row = rowTpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.style.position = 'relative';
            row.style.left = '';
            row.style.bottom = '';
            row.style.flex = '0 0 auto';
            const stTxt = row.querySelector('[data-n="Text_stanza"]');
            if (stTxt) {
                stTxt.textContent = `Mốc ${m.levelName || ('Ải ' + m.levelId)}${m.claimable ? ' • Sẵn sàng nhận!' : ''}`;
                stTxt.style.width = '520px';
                stTxt.style.fontSize = '18px';
            }
            const lv = row.querySelector('[data-n="ListView_stanza"]');
            if (lv) {
                lv.innerHTML = '';
                lv.style.display = 'flex';
                lv.style.flexDirection = 'row';
                lv.style.alignItems = 'center';
                lv.style.gap = '10px';
                lv.style.overflowX = 'auto';
                lv.style.padding = '4px 8px';
                for (const it of (m.items || [])) {
                    const w = document.createElement('div');
                    w.style.cssText = 'position:relative;width:86px;height:86px;flex:0 0 86px';
                    const cell = originalItemCell(it, 84);
                    cell.style.left = '0px';
                    cell.style.top = '0px';
                    w.appendChild(cell);
                    lv.appendChild(w);
                }
            }
            upcomingList.appendChild(row);
        }
    }
}

// ------------------------------------------------------------------ Quà Online chuẩn CSB gốc (UILineReward — TAB_HangupTime)
async function openLineRewardPopup() {
    let online = await GameApi.getOriginalOnline().catch(() => null);
    if (!online) {
        showToast('Không tải được dữ liệu Quà Online.', true);
        return;
    }
    const ui = await openHvbvScreen('UILineReward', { touchClose: true });
    ui.click('Panel_touch', () => {
        if (timer) clearInterval(timer);
        ui.close();
    });
    ui.hide('Panel_item');
    const titleImg = ui.el('Image_22');
    if (titleImg) {
        titleImg.style.backgroundImage = `url('/classic-game/res/icon/UITitle/title_14.png')`;
        titleImg.style.backgroundSize = 'contain';
        titleImg.style.backgroundPosition = 'center';
        titleImg.style.backgroundRepeat = 'no-repeat';
    }

    let loadedAt = performance.now();
    let timer = null;

    const updateClock = () => {
        const elapsed = Number(online?.onlineSeconds || 0) + Math.floor((performance.now() - loadedAt) / 1000);
        const nextM = (online?.milestones || []).find(m => !m.claimed && elapsed < Number(m.requiredSeconds || 0));
        if (!nextM) {
            ui.text('Text_today_fight_des', 'Đã trực tuyến:');
            ui.text('Text_today_fight_num', hms(elapsed));
            return;
        }
        const rem = Math.max(0, Number(nextM.requiredSeconds || 0) - elapsed);
        ui.text('Text_today_fight_des', 'Mốc kế tiếp sau:');
        ui.text('Text_today_fight_num', hms(rem));
    };

    const renderGrid = () => {
        const list = ui.el('ListView_goods');
        const tpl = ui.el('Panel_item');
        if (!list || !tpl) return;
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexWrap = 'wrap';
        list.style.alignContent = 'flex-start';
        list.style.justifyContent = 'center';
        list.style.gap = '12px';
        list.style.overflowY = 'auto';
        list.style.padding = '10px 6px';

        const elapsed = Number(online?.onlineSeconds || 0) + Math.floor((performance.now() - loadedAt) / 1000);
        for (const m of (online?.milestones || [])) {
            const cell = tpl.cloneNode(true);
            cell.classList.remove('hvu-hide');
            cell.classList.add('hvu-clickable');
            cell.style.position = 'relative';
            cell.style.left = '';
            cell.style.bottom = '';
            cell.style.width = '112px';
            cell.style.height = '130px';
            cell.style.flex = '0 0 112px';
            cell.style.pointerEvents = 'auto';
            cell.style.cursor = 'pointer';

            const canClaim = !m.claimed && (m.claimable || elapsed >= Number(m.requiredSeconds || 0));
            const slot = cell.querySelector('[data-n="Panel_item_1"]');
            if (slot) {
                slot.innerHTML = '';
                const ic = originalItemCell({
                    itemId: m.itemId,
                    icon: m.icon || m.itemId,
                    name: m.itemName || `Vật phẩm #${m.itemId}`,
                    quality: m.quality ?? 3,
                    count: m.count ?? 1,
                }, 98);
                ic.style.left = '0px';
                ic.style.top = '0px';
                if (m.claimed) ic.style.filter = 'grayscale(1) brightness(.72)';
                else if (canClaim) ic.style.filter = 'drop-shadow(0 0 10px #fde047)';
                slot.appendChild(ic);
            }
            const got = cell.querySelector('[data-n="Image_get"]');
            if (got) ui.show(got, !!m.claimed);

            const mins = Math.max(1, Math.round(Number(m.requiredSeconds || 0) / 60));
            const cap = document.createElement('div');
            cap.className = 'hvu hvu-text';
            cap.style.cssText = `left:0;bottom:2px;width:112px;height:22px;justify-content:center;font-size:13px;color:${canClaim ? '#fde047' : (m.claimed ? '#9ca3af' : '#f5e6c8')};text-shadow:0 1px 3px #000;pointer-events:none`;
            cap.textContent = m.claimed ? 'Đã nhận' : (canClaim ? 'Nhận ngay!' : `${mins} phút`);
            cell.appendChild(cap);

            cell.onclick = async (ev) => {
                ev.stopPropagation();
                if (m.claimed) return;
                if (!canClaim) {
                    showToast(`Cần trực tuyến đủ ${mins} phút để nhận ${m.itemName || 'quà'}.`, false);
                    return;
                }
                try {
                    const r = await GameApi.claimOriginalOnline(m.id);
                    awardToast('Quà Online', r?.award || [{ name: m.itemName || 'Quà', count: m.count || 1 }]);
                    online = await GameApi.getOriginalOnline().catch(() => online);
                    loadedAt = performance.now();
                    await refreshState();
                    renderGrid();
                    updateClock();
                } catch (e) {
                    showToast(e.message || 'Không nhận được Quà Online', true);
                }
            };
            list.appendChild(cell);
        }
    };

    renderGrid();
    updateClock();
    timer = setInterval(updateClock, 1000);
}

// ------------------------------------------------------------------ Xếp Hạng Ải chuẩn CSB gốc (UILevelRank — GET /api/ranks/CAMPAIGN)
async function openLevelRankPopup() {
    let board;
    try {
        board = await GameApi.getRankBoard('CAMPAIGN');
    } catch (e) {
        showToast(e.message || 'Không tải được Bảng Xếp Hạng Ải.', true);
        return;
    }
    const ui = await openHvbvScreen('UILevelRank', { touchClose: true });
    ui.click('Panel_touch', () => ui.close());
    ui.hide('Panel_level_show');

    const titleImg = ui.el('Image_title');
    if (titleImg) {
        titleImg.style.backgroundImage = `url('/classic-game/res/icon/UITitle/title_90.png')`;
        titleImg.style.backgroundSize = 'contain';
        titleImg.style.backgroundPosition = 'center';
        titleImg.style.backgroundRepeat = 'no-repeat';
    }
    ui.text('Text_des_1', 'Hạng');
    ui.text('Text_des_2', 'Người chơi');
    ui.text('Text_des_3', 'Ải đã qua');

    const entries = board?.entries || [];
    ui.show('Image_no_list', entries.length === 0);
    ui.text('Text_no_list_des', 'Chưa có dữ liệu xếp hạng');

    const avatarUrl = (key) => {
        const m = String(key || '').match(/(\d{5,6})/);
        return `${HEAD_ICON}${m ? m[1] : '125161'}.png`;
    };

    for (let i = 1; i <= 3; i++) {
        const pod = ui.el(`Panel_hero_${i}`);
        if (!pod) continue;
        const entry = entries[i - 1];
        const nm = pod.querySelector('[data-n="Text_player_name"]');
        if (nm) nm.textContent = entry ? `${entry.username} (${entry.scoreLabel || ('Ải ' + entry.score)})` : 'Chưa có';
        const heroSlot = pod.querySelector('[data-n="Panel_hero"]');
        if (heroSlot) {
            heroSlot.innerHTML = entry
                ? `<img src="${avatarUrl(entry.avatarKey)}" onerror="this.onerror=null;this.src='${HEAD_ICON}125161.png'" alt="" style="position:absolute;left:50%;bottom:14px;transform:translateX(-50%);width:88px;height:88px;border-radius:50%;border:3px solid #ffe873;object-fit:cover;box-shadow:0 4px 12px rgba(0,0,0,.6)">`
                : '';
        }
    }

    const list = ui.el('ListView_level_rank');
    const rowTpl = ui.el('Panel_level_show');
    if (list && rowTpl) {
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'column';
        list.style.gap = '6px';
        list.style.overflowY = 'auto';
        for (const e of entries) {
            const row = rowTpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.style.position = 'relative';
            row.style.left = '';
            row.style.bottom = '';
            row.style.flex = '0 0 auto';
            const rImg = row.querySelector('[data-n="Image_rank_all"]');
            const rTxt = row.querySelector('[data-n="Text_rank_all"]');
            if (e.rank <= 3) {
                if (rImg) {
                    ui.show(rImg);
                    rImg.style.backgroundImage = `url('${uiTex(`number_${e.rank}.png`)}')`;
                }
                if (rTxt) ui.hide(rTxt);
            } else {
                if (rImg) ui.hide(rImg);
                if (rTxt) { ui.show(rTxt); rTxt.textContent = String(e.rank); }
            }
            const head = row.querySelector('[data-n="Image_player_head"]');
            if (head) {
                head.style.backgroundImage = `url('${avatarUrl(e.avatarKey)}')`;
                head.style.backgroundSize = 'cover';
                head.style.borderRadius = '10px';
            }
            const nm = row.querySelector('[data-n="Text_all_name"]');
            if (nm) nm.textContent = `${e.username} (Lv.${e.playerLevel || 1})`;
            const lv = row.querySelector('[data-n="Text_level"]');
            if (lv) lv.textContent = e.scoreLabel || `Ải ${e.score}`;
            list.appendChild(row);
        }
    }

    const myRank = Number(board?.myRank || 0);
    const myRankImg = ui.el('Image_rank_my');
    const myRankTxt = ui.el('Text_rank_my');
    if (myRank >= 1 && myRank <= 3) {
        if (myRankImg) { ui.show(myRankImg); myRankImg.style.backgroundImage = `url('${uiTex(`number_${myRank}.png`)}')`; }
        if (myRankTxt) ui.hide(myRankTxt);
    } else {
        if (myRankImg) ui.hide(myRankImg);
        if (myRankTxt) { ui.show(myRankTxt); myRankTxt.textContent = myRank > 0 ? String(myRank) : 'Ngoài hạng'; }
    }
    const myHead = ui.el('Image_my_head');
    if (myHead) {
        const myEntry = entries.find(x => x.mine);
        myHead.style.backgroundImage = `url('${avatarUrl(myEntry?.avatarKey)}')`;
        myHead.style.backgroundSize = 'cover';
        myHead.style.borderRadius = '10px';
    }
    ui.text('Text_my_name', state.data?.profile?.username || 'Bạn');
    ui.text('Text_mylevel', board?.myScoreLabel || `Ải ${chapter?.levelId || 0}`);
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

