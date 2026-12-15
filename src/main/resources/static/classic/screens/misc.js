// Classic — chức năng cơ bản: Nhiệm vụ (UIDaily: hằng ngày / thành tựu / hằng tuần), Thư (UIMail), Tiệm (UIShop).

import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { emojiIconKey, packIcon, packItemKey } from '../engine/icon-pack.js';
import { GameApi } from '../core/api.js';
import { escapeHtml, fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openComicConfirmModal } from '../core/confirm.js';

const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
const hms = (sec) => {
    const s = Math.max(0, Math.floor(sec));
    return [Math.floor(s / 3600), Math.floor((s % 3600) / 60), s % 60].map(v => String(v).padStart(2, '0')).join(':');
};
const CUR_KEY = { GOLD: 'cur:GOLD', GEMS: 'cur:GEMS', SOUL: 'cur:SOUL', SOUL_COINS: 'cur:SOUL', FRIENDSHIP: 'cur:FRIENDSHIP' };

function tabStyle(btn, on) {
    if (!btn) return;
    btn.style.filter = on ? 'brightness(1.2) drop-shadow(0 0 6px #ffd36b)' : 'brightness(.8)';
}

// ------------------------------------------------------------------ Nhiệm vụ (UIDaily)
export async function openTasks() {
    const ui = await openHvbvScreen('UIDaily', { touchClose: false });
    let tab = 'daily';
    let data = null;
    const TABS = [['Button_daily_1', 'daily', 'Hằng ngày'], ['Button_daily_2', 'achievements', 'Thành tựu'], ['Button_daily_3', 'weekly', 'Hằng tuần']];
    ['Button_daily_4', 'Panel_achievement', 'Panel_break', 'Panel_activity', 'Panel_progress'].forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));
    TABS.forEach(([btn, key, label]) => {
        const b = ui.el(btn);
        const t = b && b.querySelector('[data-n="Text_daily"]');
        if (t) t.textContent = label;
        ui.click(btn, () => { tab = key; draw(); });
    });
    const tpl = ui.el('Panel_daily_list');

    async function load() {
        data = await GameApi.getQuestsOverview();
        draw();
    }

    function draw() {
        if (!data) return;
        TABS.forEach(([btn, key]) => tabStyle(ui.el(btn), key === tab));
        const list = ui.el('ListView_list');
        if (!list || !tpl) return;
        list.style.gap = '6px';
        list.innerHTML = '';
        const rows = [...(data[tab] || [])].sort((a, b) => (Number(b.completed && !b.claimed) - Number(a.completed && !a.claimed)) || (Number(a.claimed) - Number(b.claimed)));
        rows.forEach(q => {
            const row = tpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            const r = (n) => row.querySelector(`[data-n="${n}"]`);
            const t = r('Text_mission');
            if (t) { t.textContent = q.title; t.title = q.description || ''; }
            const rew = r('ListView_daily');
            if (rew) {
                rew.innerHTML = '';
                const d = document.createElement('div');
                d.className = 'hvu hvu-text hvu-wrap';
                d.style.cssText = 'position:relative;display:block;width:440px;height:auto;font-size:19px;color:#7a3d00;line-height:1.35;white-space:normal';
                d.textContent = `${q.description ? q.description + ' • ' : ''}Thưởng: ${q.rewardSummary || ''}`;
                rew.appendChild(d);
            }
            const bar = r('LoadingBar_sp_pro');
            const fill = bar && bar.querySelector('.hvu-bar');
            if (fill) fill.style.width = `${Math.min(100, (q.progress / Math.max(1, q.target)) * 100)}%`;
            const fr = r('Text_frequency'); if (fr) fr.textContent = `${fmtCompact(Math.min(q.progress, q.target))}/${fmtCompact(q.target)}`;
            const sub = r('Button_submit');
            const go = r('Button_go');
            const done = r('Image_complete');
            const ready = q.completed && !q.claimed;
            if (sub) {
                sub.classList.toggle('hvu-hide', !ready);
                const st = sub.querySelector('[data-n="Text_submit"]'); if (st) st.textContent = 'Nhận';
                sub.onclick = (ev) => {
                    ev.stopPropagation();
                    withActionLock(async () => {
                        try {
                            const res = await GameApi.claimQuest(q.code);
                            showToast(res?.message || `Nhận: ${q.rewardSummary}`);
                            await refreshState();
                            await load();
                        } catch (e) { showToast(e.message || 'Không nhận được', true); }
                    });
                };
            }
            if (go) {
                go.classList.toggle('hvu-hide', q.completed);
                const gt = go.querySelector('[data-n="Text_go"]'); if (gt) gt.textContent = 'Chưa xong';
                go.style.filter = 'grayscale(.6)';
                go.onclick = (ev) => { ev.stopPropagation(); showToast(q.description || q.title); };
            }
            if (done) done.classList.toggle('hvu-hide', !q.claimed);
            list.appendChild(row);
        });
    }

    await load();
    return ui;
}

// ------------------------------------------------------------------ Thư (UIMail)
export async function openMail() {
    const ui = await openHvbvScreen('UIMail', { touchClose: false });
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));
    ui.hide('Button_mail_del');
    ui.text('Text_mail_draw', 'Nhận hết');
    ui.text('Text_mail_prompt', 'Chưa có thư');
    const tpl = ui.el('Panel_mail_item');
    let box = null;

    async function load() {
        box = await GameApi.getMail();
        draw();
    }

    function draw() {
        const mails = box?.mails || [];
        ui.show('Panel_have_mail', mails.length > 0);
        ui.show('Panel_no_mail', mails.length === 0);
        const num = ui.el('Text_mail_num');
        if (num) { num.textContent = `${mails.length} thư • ${box?.unread || 0} chưa đọc`; num.style.left = '420px'; num.style.bottom = '1052px'; num.style.width = '240px'; num.style.justifyContent = 'flex-end'; num.style.fontSize = '20px'; num.style.color = '#7a3d00'; }
        const list = ui.el('ListView_mail');
        if (!list || !tpl) return;
        list.style.gap = '6px';
        list.innerHTML = '';
        mails.forEach(m => {
            const row = tpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.style.pointerEvents = 'auto';
            row.style.cursor = 'pointer';
            const r = (n) => row.querySelector(`[data-n="${n}"]`);
            const t = r('Text_mail_title'); if (t) t.textContent = m.title;
            const tm = r('Text_mail_time'); if (tm) tm.textContent = m.attachmentLabel ? `Đính kèm: ${m.attachmentLabel}` : '';
            const fr = r('Text_mail_from'); if (fr) { fr.textContent = m.sender || 'Học Viện'; fr.style.bottom = '58px'; fr.style.left = '470px'; }
            const rd = r('Image_mail_read_icon'); if (rd) rd.classList.toggle('hvu-hide', !m.read);
            const txr = r('Text_read'); if (txr) txr.textContent = m.claimed || !m.attachmentLabel ? 'Đã đọc' : 'Chưa nhận';
            const it = r('Image_mail_have_item'); if (it) it.classList.toggle('hvu-hide', !m.attachmentLabel || m.claimed);
            row.onclick = (ev) => { ev.stopPropagation(); openOne(m); };
            list.appendChild(row);
        });
    }

    async function openOne(m) {
        if (!m.read) { try { await GameApi.readMail(m.id); } catch { /* bỏ qua */ } }
        const canClaim = !!m.attachmentLabel && !m.claimed;
        const ok = await openComicConfirmModal({
            title: m.title,
            desc: m.body,
            sub: m.attachmentLabel ? `Đính kèm: ${m.attachmentLabel}${m.claimed ? ' (đã nhận)' : ''}` : '',
            confirmLabel: canClaim ? 'Nhận' : 'Đóng',
            cancelLabel: 'Đóng',
        });
        if (ok && canClaim) {
            try {
                await GameApi.claimMail(m.id);
                showToast(`Đã nhận: ${m.attachmentLabel}`);
                await refreshState();
            } catch (e) { showToast(e.message || 'Không nhận được', true); }
        }
        await load();
    }

    ui.click('Button_mail_draw', () => withActionLock(async () => {
        try {
            await GameApi.claimAllMail();
            showToast('Đã nhận toàn bộ đính kèm');
            await refreshState();
            await load();
        } catch (e) { showToast(e.message || 'Không nhận được', true); }
    }));
    await load();
    return ui;
}

// ------------------------------------------------------------------ Tiệm (UIShop)
export async function openShop() {
    const ui = await openHvbvScreen('UIShop', { touchClose: false });
    ui.all('Button_back').forEach(b => ui.click(b, () => { clearInterval(timer); ui.close(); }));
    ['Button_automatic', 'CheckBox_automatic'].forEach(n => ui.hide(n));
    ui.text('Text_bubble', 'Xem có món gì hay nào~');
    ui.text('Text_count', 'Làm mới sau');
    ui.text('Text_refresh_0', 'Đã làm mới:');
    const rowTpl = ui.el('Panel_layers_0');
    let shop = null;
    let t0 = 0;

    async function load() {
        shop = await GameApi.getShop();
        t0 = performance.now();
        draw();
    }

    function tick() {
        if (!shop) return;
        const rest = Math.max(0, shop.secondsToNextFreeRefresh - (performance.now() - t0) / 1000);
        ui.text('Text_count_time', hms(rest));
    }
    const timer = setInterval(tick, 1000);

    function fillItem(slot, o) {
        if (!slot) return;
        const q = (n) => slot.querySelector(`[data-n="${n}"]`);
        slot.classList.toggle('hvu-hide', !o);
        if (!o) return;
        const key = packItemKey(o.code) || emojiIconKey(o.icon);
        const icon = key ? packIcon(key, 100) : null;
        const html = icon || `<div style="font-size:64px;line-height:100px;text-align:center">${escapeHtml(o.icon || '🎁')}</div>`;
        mountItem(q('Panel_item'), itemCell({ iconHtml: html, quality: o.discountPct > 0 ? 5 : 4 }));
        const nm = slot.querySelector('[data-n="Text_item_name"]');
        if (nm) { nm.textContent = o.name; nm.style.fontSize = '18px'; nm.style.whiteSpace = 'nowrap'; }
        const ci = q('Image_item_icon');
        if (ci) { ci.style.backgroundImage = ''; ci.innerHTML = packIcon(emojiIconKey(o.currencyIcon) || CUR_KEY[o.currency] || 'cur:GOLD', 40) || ''; }
        const cost = q('Text_cost_num'); if (cost) { cost.textContent = fmtCompact(o.price); cost.style.fontSize = '22px'; }
        const sold = q('Image_soldout'); if (sold) sold.classList.toggle('hvu-hide', !o.purchased);
        const off = q('Image_off'); if (off) off.classList.toggle('hvu-hide', !(o.discountPct > 0));
        const offT = q('Text_off'); if (offT) offT.textContent = `-${o.discountPct}%`;
        const auto = q('Image_auto'); if (auto) auto.classList.add('hvu-hide');
        slot.title = `${o.name} — ${o.description || ''}`;
        slot.style.pointerEvents = 'auto';
        slot.style.cursor = o.purchased ? 'default' : 'pointer';
        slot.onclick = (ev) => {
            ev.stopPropagation();
            if (o.purchased) { showToast('Đã mua.'); return; }
            withActionLock(async () => {
                const ok = await openComicConfirmModal({
                    title: `Mua ${o.name}?`,
                    desc: o.description || '',
                    sub: `Giá: ${fmt(o.price)} ${String(o.currency || '').toLowerCase()}`,
                    confirmLabel: 'Mua',
                    cancelLabel: 'Huỷ',
                });
                if (!ok) return;
                try {
                    const r = await GameApi.buyShopOffer(o.code);
                    showToast(r?.message || `Đã mua ${o.name}`);
                    await refreshState();
                    await load();
                } catch (e) { showToast(e.message || 'Không mua được', true); }
            });
        };
    }

    function draw() {
        if (!shop) return;
        const list = ui.el('ListView_shop');
        if (!list || !rowTpl) return;
        list.style.gap = '8px';
        list.innerHTML = '';
        const offers = shop.generalOffers || [];
        for (let i = 0; i < offers.length; i += 3) {
            const row = rowTpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            [4, 5, 6].forEach((k, j) => fillItem(row.querySelector(`[data-n="Panel_shop_item_${k}"]`), offers[i + j]));
            list.appendChild(row);
        }
        rowTpl.classList.add('hvu-hide');
        ui.hide('Panel_layers');
        // làm mới: lượt miễn phí tích theo giờ, hết thì tốn kim cương
        const free = shop.freeRefreshTokens > 0;
        ui.show('Button_refresh_free', free);
        ui.show('Button_refresh', !free);
        ui.text('Text_refresh_free', `Làm mới (${shop.freeRefreshTokens}/${shop.freeRefreshLimit})`);
        ui.text('Text_refresh', 'Làm mới');
        ui.text('Text_refresh_cost', fmt(shop.paidRefreshGems));
        const coin = ui.el('Image_coin'); if (coin) { coin.style.backgroundImage = ''; coin.innerHTML = packIcon('cur:GEMS', 40) || ''; }
        ui.text('Text_refresh_times', `${shop.refreshesUsedToday}/${shop.maxDailyRefreshes}`);
        tick();
    }

    const refresh = () => withActionLock(async () => {
        try {
            await GameApi.refreshShop();
            await refreshState();
            await load();
        } catch (e) { showToast(e.message || 'Không làm mới được', true); }
    });
    ui.click('Button_refresh_free', refresh);
    ui.click('Button_refresh', refresh);
    await load();
    return ui;
}


// ------------------------------------------------------------------ Phúc lợi: điểm danh tân thủ (UIWelfareTitleSign) + Giftcode
export async function openWelfare() {
    const ui = await openHvbvScreen('UIWelfareTitleSign', { touchClose: false });
    ['Text_residuals', 'Button_tips'].forEach(n => ui.hide(n));
    const tpl = ui.el('Panel_item_show');
    // nút quay lại (màn gốc nằm trong UIWelfareTitle) + Giftcode
    const mkBtn = (tex, x, y, w, h, label, fn) => {
        const b = document.createElement('div');
        b.className = 'hvu hvu-btn';
        b.style.cssText = `left:${x}px;bottom:${y}px;width:${w}px;height:${h}px;background:url('${uiTex(tex)}') center/100% 100% no-repeat`;
        if (label) {
            const t = document.createElement('div');
            t.className = 'hvu hvu-text';
            t.style.cssText = `left:0;bottom:0;width:${w}px;height:${h}px;justify-content:center;font-size:24px;color:#fff;text-shadow:0 0 3px #000,0 0 3px #000`;
            t.textContent = label;
            b.appendChild(t);
        }
        b.onclick = (ev) => { ev.stopPropagation(); fn(); };
        ui.root.appendChild(b);
        return b;
    };
    mkBtn('common_60.png', 26, 128, 124, 66, '', () => ui.close());
    mkBtn('common_9.png', 520, 128, 170, 68, 'Giftcode', () => giftcode());
    const info = document.createElement('div');
    info.className = 'hvu';
    info.style.cssText = 'left:40px;bottom:1062px;width:640px;height:64px;color:#fff;font:800 28px system-ui;text-shadow:0 0 4px #000,0 0 4px #000;pointer-events:none';
    ui.root.appendChild(info);

    async function load() {
        const w = await GameApi.getWelfareOverview();
        info.innerHTML = `Điểm danh tân thủ • đã nhận ${w.loginDaysClaimed}/${(w.newbieDays || []).length} ngày`
            + `<div style="font:600 20px system-ui;margin-top:4px">VIP ${w.vipLevel} • EXP ${fmt(w.vipExp)}/${fmt(w.nextVipExp)} • treo máy +${Math.round((w.afkBonusPct || 0) * 100)}%</div>`;
        const list = ui.el('ListView_days');
        if (!list || !tpl) return;
        list.style.gap = '14px';
        list.style.padding = '10px';
        list.innerHTML = '';
        (w.newbieDays || []).forEach(d => {
            const c = tpl.cloneNode(true);
            c.classList.remove('hvu-hide');
            const q = (n) => c.querySelector(`[data-n="${n}"]`);
            const emo = (String(d.rewardSummary || '').match(/\p{Extended_Pictographic}/u) || [])[0];
            const key = emojiIconKey(emo);
            const html = (key && packIcon(key, 100)) || `<div style="font-size:60px;line-height:100px;text-align:center">${escapeHtml(emo || '🎁')}</div>`;
            mountItem(q('Panel_item'), itemCell({ iconHtml: html, quality: d.day >= 7 ? 5 : 4 }));
            const t6 = q('Text_6'); if (t6) t6.textContent = `Ngày ${d.day}`;
            const now = q('Image_nowday'); if (now) now.classList.toggle('hvu-hide', !d.claimableNow);
            const nt = q('Text_nowdays'); if (nt) nt.textContent = `Ngày ${d.day}`;
            const got = q('Image_gets'); if (got) got.classList.toggle('hvu-hide', !d.claimed);
            const re = q('Image_reclaim'); if (re) re.classList.add('hvu-hide');
            c.title = `${d.title}: ${d.rewardSummary}`;
            c.style.pointerEvents = 'auto';
            c.style.cursor = d.claimableNow ? 'pointer' : 'default';
            c.onclick = (ev) => {
                ev.stopPropagation();
                if (!d.claimableNow) { showToast(`Ngày ${d.day}: ${d.rewardSummary}${d.claimed ? ' (đã nhận)' : ''}`); return; }
                withActionLock(async () => {
                    try {
                        const r = await GameApi.welfareCheckIn();
                        showToast(r?.message || `Đã nhận ngày ${d.day}: ${d.rewardSummary}`);
                        await refreshState();
                        await load();
                    } catch (e) { showToast(e.message || 'Không điểm danh được', true); }
                });
            };
            list.appendChild(c);
        });
    }

    async function giftcode() {
        const code = window.prompt('Nhập Giftcode');
        if (!code) return;
        try {
            const r = await GameApi.redeemGiftcode(code.trim());
            showToast(r?.message || 'Đổi Giftcode thành công');
            await refreshState();
            await load();
        } catch (e) { showToast(e.message || 'Giftcode không hợp lệ', true); }
    }

    await load();
    return ui;
}
