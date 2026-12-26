// Classic — chức năng cơ bản: Nhiệm vụ (UIDaily: hằng ngày / thành tựu / hằng tuần), Thư (UIMail), Tiệm (UIShop).

import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { emojiIconKey, packIcon, packItemKey } from '../engine/icon-pack.js';
import { GameApi } from '../core/api.js';
import { escapeHtml, fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openClassicInputModal, openComicConfirmModal, openItemDetailModal, openShopBuyModal, showRewardPopup } from '../core/confirm.js';
import { heroHeadUrl } from './heroes.js';

const HERO_REWARD_MODELS = new Set(['444031', '144061']);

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

// ------------------------------------------------------------------ Nhiệm vụ gốc (UIDaily — GĐ 6.0c mission_pb)
export async function openTasks() {
    const ui = await openHvbvScreen('UIDaily', { touchClose: false });
    let tab = 'daily';
    let data = null;
    const TABS = [
        ['Button_daily_1', 'daily', 'Hằng ngày'],
        ['Button_daily_2', 'achievements', 'Thành tựu'],
        ['Button_daily_3', 'mainTasks', 'Chính tuyến']
    ];
    ['Button_daily_4', 'Panel_achievement', 'Panel_break', 'Panel_activity', 'Panel_daily_list',
        'Panel_break_list', 'Panel_daily_box_reaword', 'Panel_gods', 'Panel_exp']
        .forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));
    TABS.forEach(([btn, key, label]) => {
        const b = ui.el(btn);
        const t = b && b.querySelector('[data-n="Text_daily"]');
        if (t) t.textContent = label;
        ui.click(btn, () => { tab = key; draw(); });
    });
    const tpl = ui.el('Panel_daily_list');

    async function load() {
        try {
            data = await GameApi.getOriginalMissions();
            draw();
        } catch (e) {
            showToast(e.message || 'Không tải được nhiệm vụ gốc', true);
        }
    }

    function drawDailyActiveBar() {
        const progPanel = ui.el('Panel_progress');
        if (!progPanel) return;
        const showBar = tab === 'daily';
        ui.show(progPanel, showBar);
        const list = ui.el('ListView_list');
        if (list) {
            list.style.height = showBar ? '670px' : '760px';
        }
        if (!showBar) return;

        const maxEnl = Math.max(100, Number(data.maxDailyEnliven || 100));
        const curEnl = Number(data.dailyEnliven || 0);
        const bar = progPanel.querySelector('[data-n="LoadingBar_progress"]');
        const fill = bar && bar.querySelector('.hvu-bar');
        if (fill) fill.style.width = `${Math.min(100, (curEnl / maxEnl) * 100)}%`;

        let wrap = progPanel.querySelector('.dm-active-wrap');
        if (!wrap) {
            wrap = document.createElement('div');
            wrap.className = 'hvu dm-active-wrap';
            wrap.style.cssText = 'left:0;bottom:0;width:620px;height:84px;pointer-events:none';
            progPanel.appendChild(wrap);
        }
        wrap.innerHTML = '';

        const badge = document.createElement('div');
        badge.className = 'hvu hvu-text';
        badge.style.cssText = 'left:8px;bottom:34px;width:52px;height:52px;justify-content:center;align-items:center;font-size:21px;font-weight:900;color:#ffe873;background:radial-gradient(circle,#382252,#160c26);border:2px solid #f59e0b;border-radius:50%;z-index:6';
        badge.textContent = String(curEnl);
        badge.title = `Điểm sôi nổi hôm nay: ${curEnl}/${maxEnl}`;
        wrap.appendChild(badge);

        (data.dailyActive || []).forEach(c => {
            const x = Math.round((c.enlivenRequired / maxEnl) * 510);
            const box = document.createElement('div');
            box.className = 'hvu hvu-clickable';
            box.style.cssText = `left:${x - 24}px;bottom:24px;width:56px;height:56px;pointer-events:auto;cursor:pointer;`
                + `background:url('${uiTex('icon_box_box_1.png')}') center/contain no-repeat;`
                + `${c.claimed ? 'filter:grayscale(1) brightness(.65)' : c.claimable ? 'filter:drop-shadow(0 0 8px #ffd36b)' : 'filter:brightness(.88)'}`;
            box.title = `Mốc ${c.enlivenRequired} sôi nổi: ${c.rewardSummary}${c.claimed ? ' (Đã nhận)' : ''}`;
            const lbl = document.createElement('div');
            lbl.className = 'hvu hvu-text';
            lbl.style.cssText = 'left:0;bottom:-12px;width:56px;height:18px;justify-content:center;font-size:15px;color:#fff;text-shadow:0 1px 3px #000';
            lbl.textContent = c.claimed ? '✓' : String(c.enlivenRequired);
            box.appendChild(lbl);
            box.onclick = (ev) => {
                ev.stopPropagation();
                if (!c.claimable) { showToast(box.title); return; }
                withActionLock(async () => {
                    try {
                        const r = await GameApi.claimOriginalDailyActive(c.id);
                        showToast(r?.message || `Đã mở rương mốc ${c.enlivenRequired}!`);
                        await refreshState();
                        await load();
                        await showRewardPopup(r, { title: 'RƯƠNG SÔI NỔI', subtitle: `Mốc ${c.enlivenRequired} điểm sôi nổi`, fallbackItems: c.rewards });
                    } catch (err) { showToast(err.message || 'Không mở được rương sôi nổi', true); }
                });
            };
            wrap.appendChild(box);
        });
    }

    function draw() {
        if (!data) return;
        TABS.forEach(([btn, key]) => tabStyle(ui.el(btn), key === tab));
        drawDailyActiveBar();

        const list = ui.el('ListView_list');
        if (!list || !tpl) return;
        list.style.gap = '6px';
        list.innerHTML = '';
        const rows = [...(data[tab] || [])].sort(
            (a, b) => (Number(b.claimable) - Number(a.claimable)) || (Number(a.claimed) - Number(b.claimed))
        );
        if (!rows.length) {
            const empty = document.createElement('div');
            empty.className = 'hvu hvu-text';
            empty.style.cssText = 'position:relative;width:100%;height:120px;justify-content:center;align-items:center;font-size:22px;color:#7a4414;text-shadow:none';
            empty.textContent = 'Chưa có nhiệm vụ trong mục này.';
            list.appendChild(empty);
            return;
        }
        rows.forEach(q => {
            const row = tpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.style.left = '';
            row.style.bottom = '';
            const r = (n) => row.querySelector(`[data-n="${n}"]`);
            const t = r('Text_mission');
            if (t) {
                t.textContent = q.enliven > 0 ? `${q.title} (+${q.enliven} sôi nổi)` : q.title;
                t.title = q.title;
            }
            const rew = r('ListView_daily');
            if (rew) {
                rew.innerHTML = '';
                rew.style.flexWrap = 'nowrap';
                rew.style.alignItems = 'center';
                rew.style.gap = '6px';
                const rList = Array.isArray(q.rewards) && q.rewards.length ? q.rewards : [];
                if (rList.length) {
                    rList.slice(0, 4).forEach(it => {
                        const iconId = Number(it.icon || it.itemId || 0);
                        const iconUrl = (iconId >= 100000 && iconId < 1000000)
                            ? heroHeadUrl(iconId)
                            : `/classic-game/res/icon/Item/item_${iconId}.png`;
                        const cell = itemCell({
                            icon: iconUrl,
                            quality: Math.max(1, Math.min(6, Number(it.quality || 2))),
                            count: fmtCompact(it.count),
                            size: 66,
                        });
                        cell.style.position = 'relative';
                        cell.style.left = '';
                        cell.style.top = '';
                        cell.style.cursor = 'pointer';
                        cell.style.pointerEvents = 'auto';
                        cell.title = `${it.name} ×${fmt(it.count)} — Nhấp xem chi tiết`;
                        cell.onclick = (ev) => {
                            ev.stopPropagation();
                            openItemDetailModal({ ...it, icon: iconUrl });
                        };
                        rew.appendChild(cell);
                    });
                } else {
                    const d = document.createElement('div');
                    d.className = 'hvu hvu-text hvu-wrap';
                    d.style.cssText = 'position:relative;display:block;width:440px;height:auto;font-size:18px;color:#7a3d00;line-height:1.35;white-space:normal';
                    d.textContent = `Thưởng: ${q.rewardSummary || 'Quà nhiệm vụ'}`;
                    rew.appendChild(d);
                }
            }
            const bar = r('LoadingBar_sp_pro');
            const fill = bar && bar.querySelector('.hvu-bar');
            if (fill) fill.style.width = `${Math.min(100, (q.progress / Math.max(1, q.target)) * 100)}%`;
            const fr = r('Text_frequency'); if (fr) fr.textContent = `${fmtCompact(Math.min(q.progress, q.target))}/${fmtCompact(q.target)}`;
            const sub = r('Button_submit');
            const go = r('Button_go');
            const done = r('Image_complete');
            const ready = Boolean(q.claimable);
            if (sub) {
                sub.classList.toggle('hvu-hide', !ready);
                const st = sub.querySelector('[data-n="Text_submit"]'); if (st) st.textContent = 'Nhận';
                sub.onclick = (ev) => {
                    ev.stopPropagation();
                    withActionLock(async () => {
                        try {
                            const res = q.category === 'daily'
                                ? await GameApi.claimOriginalDailyMission(q.id)
                                : q.category === 'achievement'
                                    ? await GameApi.claimOriginalAchievement(q.id)
                                    : await GameApi.claimOriginalMainTask(q.id);
                            showToast(res?.message || `Nhận: ${q.rewardSummary}`);
                            await refreshState();
                            await load();
                            await showRewardPopup(res, { title: 'NHẬN THƯỞNG NHIỆM VỤ', subtitle: q.title, fallbackItems: q.rewards });
                        } catch (e) { showToast(e.message || 'Không nhận được', true); }
                    });
                };
            }
            if (go) {
                go.classList.toggle('hvu-hide', q.completed);
                const gt = go.querySelector('[data-n="Text_go"]'); if (gt) gt.textContent = 'Chưa xong';
                go.style.filter = 'grayscale(.6)';
                go.onclick = (ev) => { ev.stopPropagation(); showToast(`${q.title} (${q.progress}/${q.target})`); };
            }
            if (done) done.classList.toggle('hvu-hide', !q.claimed);
            list.appendChild(row);
        });
    }

    await load();
    return ui;
}

// ------------------------------------------------------------------ Thư gốc (UIMail + UIMailReward — mail_pb / TAB_Mail)
function mailAttachmentIcon(a) {
    if (!a) return '/classic-game/res/icon/Item/item_8001.png';
    if (a.itemType === 5001 || a.itemType === 6001) {
        return heroHeadUrl(a.icon || a.itemId);
    }
    return `/classic-game/res/icon/Item/item_${a.icon || a.itemId}.png`;
}

function formatMailTimeLabel(m, maxDays = 30) {
    const nowSec = Math.floor(Date.now() / 1000);
    const createdSec = Number(m?.createTimeEpochSec || nowSec);
    const passDays = Math.max(0, Math.floor((nowSec - createdSec) / 86400));
    const leaveDays = Number.isFinite(Number(m?.daysRemaining)) ? Number(m.daysRemaining) : Math.max(0, maxDays - passDays);
    // Khớp UIMail.lua:formatMailDay — TAB_Describe 842..845
    if (leaveDays <= 3) {
        return {
            text: leaveDays > 0 ? `${leaveDays} ngày sau hết hạn` : 'Hôm nay hết hạn',
            urgent: true,
        };
    }
    if (passDays === 0) return { text: 'Hôm nay', urgent: false };
    if (passDays <= 3) return { text: `${passDays} ngày trước`, urgent: false };
    const d = new Date(createdSec * 1000);
    return {
        text: `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`,
        urgent: false,
    };
}

export async function openMail() {
    const ui = await openHvbvScreen('UIMail', { touchClose: false });
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));
    ui.show('Button_mail_del', true);
    ui.text('Text_mail_del', 'Xóa đã đọc');
    ui.text('Text_mail_draw', 'Nhận hết');
    ui.text('Text_mail_prompt', 'Chưa có thư');
    const tpl = ui.el('Panel_mail_item');
    if (tpl) tpl.querySelectorAll('.hvu-text').forEach(el => { if (/[\u4e00-\u9fff]/.test(el.textContent || '')) el.textContent = 'Đã đọc'; });
    let box = null;

    async function load() {
        try {
            box = await GameApi.getOriginalMail();
            draw();
        } catch (e) {
            showToast(e.message || 'Không tải được hộp thư', true);
        }
    }

    function draw() {
        window.dispatchEvent(new Event('hvbv:refresh-mail-dot'));
        const mails = box?.mails || [];
        const maxCount = Number(box?.maxCount || 40);
        const expireDays = Number(box?.expireDays || 30);
        ui.show('Panel_have_mail', mails.length > 0);
        ui.show('Panel_no_mail', mails.length === 0);
        const num = ui.el('Text_mail_num');
        if (num) {
            num.textContent = `${mails.length}/${maxCount} • ${box?.unreadCount || 0} chưa đọc`;
            num.style.left = '396px';
            num.style.bottom = '1052px';
            num.style.width = '264px';
            num.style.justifyContent = 'flex-end';
            num.style.fontSize = '19px';
            num.style.color = '#7a3d00';
            num.style.textShadow = 'none';
        }
        const list = ui.el('ListView_mail');
        if (!list || !tpl) return;
        list.style.gap = '6px';
        list.innerHTML = '';
        mails.forEach(m => {
            const row = tpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.classList.add('hvu-clickable');
            row.style.left = '';
            row.style.bottom = '';
            row.style.pointerEvents = 'auto';
            row.style.cursor = 'pointer';
            const r = (n) => row.querySelector(`[data-n="${n}"]`);
            const t = r('Text_mail_title');
            if (t) {
                t.textContent = m.title;
                t.style.display = 'block';
                t.style.left = '72px';
                t.style.width = '352px';
                t.style.maxWidth = '352px';
                t.style.height = '28px';
                t.style.fontSize = '16px';
                t.style.lineHeight = '28px';
                t.style.whiteSpace = 'nowrap';
                t.style.color = '#4a280a';
                t.style.textShadow = 'none';
                t.style.overflow = 'hidden';
                t.style.textOverflow = 'ellipsis';
            }
            const tm = r('Text_mail_time');
            const timeInfo = formatMailTimeLabel(m, expireDays);
            if (tm) {
                const sub = m.hasAttachment && m.attachmentSummary
                    ? `${timeInfo.text} • ${m.attachmentSummary}`
                    : `${timeInfo.text} • Thư thông báo`;
                tm.textContent = sub;
                tm.style.display = 'block';
                tm.style.color = timeInfo.urgent ? '#d84b83' : '#7a4414';
                tm.style.textShadow = 'none';
                tm.style.left = '72px';
                tm.style.width = '352px';
                tm.style.maxWidth = '352px';
                tm.style.height = '24px';
                tm.style.fontSize = '13px';
                tm.style.lineHeight = '24px';
                tm.style.whiteSpace = 'nowrap';
                tm.style.overflow = 'hidden';
                tm.style.textOverflow = 'ellipsis';
            }
            const fr = r('Text_mail_from');
            if (fr) {
                fr.textContent = m.sender || 'Hệ thống';
                fr.style.bottom = '30px';
                fr.style.left = '412px';
                fr.style.width = '112px';
                fr.style.maxWidth = '112px';
                fr.style.fontSize = '13px';
                fr.style.whiteSpace = 'nowrap';
                fr.style.overflow = 'hidden';
                fr.style.textOverflow = 'ellipsis';
                fr.style.justifyContent = 'flex-end';
                fr.style.color = '#5c3310';
                fr.style.textShadow = 'none';
            }
            const rd = r('Image_mail_read_icon'); if (rd) rd.classList.toggle('hvu-hide', !m.readed);
            const txr = r('Text_read');
            if (txr) {
                txr.textContent = m.hasAttachment && m.claimed ? 'Đã nhận' : (m.readed ? 'Đã đọc' : 'Chưa nhận');
                txr.style.color = '#6e3a10';
                txr.style.textShadow = 'none';
            }
            row.querySelectorAll('.hvu-text').forEach(el => { if (/[\u4e00-\u9fff]/.test(el.textContent || '')) el.textContent = 'Đã đọc'; });
            const it = r('Image_mail_have_item'); if (it) it.classList.toggle('hvu-hide', !m.hasAttachment || m.claimed);
            row.onclick = (ev) => { ev.stopPropagation(); openMailDetail(m); };
            list.appendChild(row);
        });
    }

    async function openMailDetail(m) {
        // Khớp UIMailReward.lua: thư không có đính kèm tự gửi MSG_MAIL_READ_REQ ngay khi mở
        if (!m.hasAttachment && !m.readed) {
            try {
                const res = await GameApi.readOriginalMail(m.id);
                if (res?.mailbox) {
                    box = res.mailbox;
                    const updated = (box.mails || []).find(x => x.id === m.id);
                    if (updated) m = updated;
                    draw();
                }
            } catch { /* bỏ qua */ }
        }

        const dlg = await openHvbvScreen('UIMailReward', { touchClose: true });
        dlg.overlay.style.zIndex = '1360';
        dlg.root.querySelectorAll('.hvu-text').forEach(el => {
            if (!el.children.length && /[\u4e00-\u9fff]/.test(el.textContent || '')) el.textContent = '';
        });
        dlg.hide('Panel_item');
        dlg.hide('Text_sent');
        dlg.hide('Text_sent_name');

        const titleEl = dlg.el('Text_title_des');
        if (titleEl) {
            titleEl.textContent = m.title || 'Thư hệ thống';
            titleEl.style.display = 'block';
            titleEl.style.left = '150px';
            titleEl.style.width = '490px';
            titleEl.style.maxWidth = '490px';
            titleEl.style.fontSize = '22px';
            titleEl.style.color = '#4a280a';
            titleEl.style.textShadow = 'none';
            titleEl.style.whiteSpace = 'nowrap';
            titleEl.style.overflow = 'hidden';
            titleEl.style.textOverflow = 'ellipsis';
        }

        const timeEl = dlg.el('Text_mail_time');
        const tInfo = formatMailTimeLabel(m, Number(box?.expireDays || 30));
        if (timeEl) {
            timeEl.textContent = `Người gửi: ${m.sender || 'Hệ thống'} • ${tInfo.text}`;
            timeEl.style.display = 'block';
            timeEl.style.left = '150px';
            timeEl.style.bottom = '756px';
            timeEl.style.width = '490px';
            timeEl.style.height = '24px';
            timeEl.style.fontSize = '15px';
            timeEl.style.color = tInfo.urgent ? '#d84b83' : '#7a4414';
            timeEl.style.textShadow = 'none';
        }

        const contentEl = dlg.el('Text_content');
        if (contentEl) {
            contentEl.textContent = m.content || '';
            contentEl.style.display = 'block';
            contentEl.style.left = '76px';
            contentEl.style.bottom = '618px';
            contentEl.style.width = '568px';
            contentEl.style.height = '126px';
            contentEl.style.fontSize = '18px';
            contentEl.style.lineHeight = '1.45';
            contentEl.style.color = '#4a280a';
            contentEl.style.textShadow = 'none';
            contentEl.style.whiteSpace = 'pre-wrap';
            contentEl.style.overflowY = 'auto';
        }

        const canClaim = m.hasAttachment && !m.claimed;
        dlg.show('Image_is_read', Boolean(m.readed && !canClaim));
        dlg.show('Image_no_open', Boolean(!m.readed || canClaim));

        const rewardPanel = dlg.el('Panel_reward_mall');
        const rewardList = dlg.el('ListView_mail_reward');
        const rewardDes = dlg.el('Text_reward_des');
        if (rewardDes) {
            rewardDes.textContent = m.hasAttachment ? (m.claimed ? 'Đính kèm (đã nhận)' : 'Đính kèm') : '';
            rewardDes.style.color = '#7a3d00';
            rewardDes.style.textShadow = 'none';
            rewardDes.style.width = '240px';
            rewardDes.style.left = '176px';
            rewardDes.style.justifyContent = 'center';
        }
        if (rewardPanel) rewardPanel.classList.toggle('hvu-hide', !m.hasAttachment);
        if (rewardList) {
            rewardList.innerHTML = '';
            rewardList.style.display = 'flex';
            rewardList.style.flexDirection = 'row';
            rewardList.style.alignItems = 'center';
            rewardList.style.justifyContent = (m.attachments || []).length <= 4 ? 'center' : 'flex-start';
            rewardList.style.gap = '14px';
            rewardList.style.overflowX = 'auto';
            (m.attachments || []).forEach(a => {
                const holder = document.createElement('div');
                holder.style.cssText = 'position:relative;width:104px;height:104px;flex:0 0 auto;cursor:pointer';
                holder.title = `${a.name} ×${fmt(a.count)}`;
                mountItem(holder, itemCell({
                    icon: mailAttachmentIcon(a),
                    quality: Math.max(2, Math.min(6, a.quality || 3)),
                    count: a.count,
                }));
                if (m.claimed) {
                    const mark = document.createElement('div');
                    mark.style.cssText = 'position:absolute;inset:0;display:flex;align-items:center;justify-content:center;'
                        + 'background:rgba(0,0,0,.45);color:#ffe873;font-size:16px;font-weight:800;border-radius:10px';
                    mark.textContent = 'Đã nhận';
                    holder.appendChild(mark);
                }
                holder.onclick = (ev) => {
                    ev.stopPropagation();
                    openItemDetailModal({ ...a, icon: mailAttachmentIcon(a) });
                };
                rewardList.appendChild(holder);
            });
        }

        const btnClaim = dlg.el('Button_sure_get');
        const btnDel = dlg.el('Button_back');
        if (btnClaim) {
            dlg.text('Text_sure_get', canClaim ? 'Nhận' : 'Đã nhận');
            btnClaim.style.left = '279px';
            btnClaim.classList.toggle('hvu-hide', !canClaim);
            dlg.click(btnClaim, () => withActionLock(async () => {
                try {
                    const res = await GameApi.readOriginalMail(m.id);
                    showToast(res?.message || 'Đã nhận thưởng đính kèm!');
                    if (res?.mailbox) box = res.mailbox;
                    dlg.close();
                    await refreshState();
                    draw();
                    await showRewardPopup(res, { title: 'NHẬN ĐÍNH KÈM THƯ', subtitle: m.title, fallbackItems: m.attachments });
                } catch (e) { showToast(e.message || 'Không nhận được', true); }
            }));
        }
        if (btnDel) {
            dlg.text('Text_back', 'Xóa');
            btnDel.style.left = '279px';
            btnDel.classList.toggle('hvu-hide', canClaim);
            dlg.click(btnDel, () => withActionLock(async () => {
                try {
                    const res = await GameApi.deleteOriginalMail([m.id]);
                    showToast(res?.message || 'Xóa thành công');
                    if (res?.mailbox) box = res.mailbox;
                    dlg.close();
                    draw();
                } catch (e) { showToast(e.message || 'Không xóa được', true); }
            }));
        }
    }

    ui.click('Button_mail_draw', () => withActionLock(async () => {
        try {
            const res = await GameApi.claimAllOriginalMail();
            showToast(res?.message || 'Đã nhận toàn bộ đính kèm');
            if (res?.mailbox) box = res.mailbox;
            await refreshState();
            draw();
            await showRewardPopup(res, { title: 'NHẬN TOÀN BỘ THƯ', subtitle: res?.message || '' });
        } catch (e) { showToast(e.message || 'Không nhận được', true); }
    }));

    ui.click('Button_mail_del', () => withActionLock(async () => {
        try {
            const res = await GameApi.deleteOriginalMail(null);
            showToast(res?.message || 'Xóa thành công');
            if (res?.mailbox) box = res.mailbox;
            draw();
        } catch (e) { showToast(e.message || 'Không xóa được thư đã đọc', true); }
    }));

    await load();
    return ui;
}

// ------------------------------------------------------------------ Tiệm (UIShop)
export async function openShop() {
    const ui = await openHvbvScreen('UIShop', { touchClose: false });
    ui.all('Button_back').forEach(b => ui.click(b, () => { clearInterval(timer); ui.close(); }));
    ['Button_automatic', 'CheckBox_automatic', 'Panel_layers', 'Panel_layers_0'].forEach(n => ui.hide(n));
    const bub = ui.text('Text_bubble', 'Hôm nay có gì hay nào~');
    if (bub) { bub.style.fontSize = '18px'; bub.style.maxWidth = '185px'; bub.classList.add('hvu-wrap'); }
    ui.text('Text_count', 'Làm mới sau');
    ui.text('Text_refresh_0', 'Đã làm mới:');
    ui.text('Text_refresh_free', 'Làm mới');
    ui.text('Text_refresh', 'Làm mới');
    ui.text('Text_refresh_times', '0/0');
    const rowTpl = ui.el('Panel_layers_0');
    let shop = null;
    let t0 = 0;

    async function load() {
        try {
            shop = await GameApi.getShop();
            t0 = performance.now();
            draw();
        } catch (e) {
            showToast(e.message || 'Không tải được dữ liệu Tiệm', true);
        }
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
        if (nm) {
            nm.textContent = o.name;
            nm.style.display = 'block';
                    Object.assign(nm.style, { left: '-10px', bottom: '3px', height: '24px', lineHeight: '24px' }); // CSB để cao 0 nên tên bị cắt
            nm.style.width = '166px';
            nm.style.maxWidth = '166px';
            nm.style.fontSize = '16px';
            nm.style.whiteSpace = 'nowrap';
            nm.style.overflow = 'hidden';
            nm.style.textOverflow = 'ellipsis';
            nm.style.textAlign = 'center';
        }
        const ci = q('Image_item_icon');
        if (ci) { ci.style.backgroundImage = ''; ci.innerHTML = packIcon(emojiIconKey(o.currencyIcon) || CUR_KEY[o.currency] || 'cur:GOLD', 40) || ''; }
        const cost = q('Text_cost_num'); if (cost) { cost.textContent = fmtCompact(o.price); cost.style.fontSize = '22px'; }
        const sold = q('Image_soldout'); if (sold) sold.classList.toggle('hvu-hide', !o.purchased);
        const off = q('Image_off'); if (off) off.classList.toggle('hvu-hide', !(o.discountPct > 0));
        const offT = q('Text_off'); if (offT) offT.textContent = `-${o.discountPct}%`;
        const auto = q('Image_auto'); if (auto) auto.classList.add('hvu-hide');
        slot.title = `${o.name} — ${o.description || ''}`;
        slot.classList.add('hvu-clickable');
        slot.style.pointerEvents = 'auto';
        slot.style.cursor = o.purchased ? 'default' : 'pointer';
        slot.onclick = (ev) => {
            ev.stopPropagation();
            if (o.purchased) { showToast('Đã mua.'); return; }
            withActionLock(async () => {
                const p = state.data?.profile || {};
                const curKey = String(o.currency || '').toUpperCase();
                const curBal = curKey.includes('GOLD') || curKey.includes('VÀNG') ? p.gold
                    : curKey.includes('GEM') || curKey.includes('KIM') ? p.gems
                        : curKey.includes('SOUL') || curKey.includes('HỒN') ? p.soulCoins : null;
                const curIcon = curKey.includes('GOLD') || curKey.includes('VÀNG') ? '/classic-game/res/icon/Item/item_8001.png'
                    : curKey.includes('SOUL') || curKey.includes('HỒN') ? '/classic-game/res/icon/Item/item_8015.png'
                        : '/classic-game/res/icon/Item/item_8002.png';
                const qty = await openShopBuyModal({
                    itemCellOpts: {
                        iconHtml: packIcon(packItemKey(o.code) || emojiIconKey(o.icon), 100) || '',
                        quality: 4,
                    },
                    name: o.name,
                    currencyIcon: curIcon,
                    currencyName: String(o.currency || ''),
                    unitPrice: o.price,
                    balance: curBal,
                    maxQty: 1,
                    confirmLabel: 'Mua',
                });
                if (!qty) return;
                try {
                    const r = await GameApi.buyShopOffer(o.code);
                    showToast(r?.message || `Đã mua ${o.name}`);
                    await refreshState();
                    await load();
                    await showRewardPopup(r, {
                        title: 'MUA HÀNG THÀNH CÔNG',
                        fallbackItems: [{ name: o.name, iconHtml: html, quality: o.discountPct > 0 ? 5 : 4, count: 1, desc: o.description }],
                    });
                } catch (e) { showToast(e.message || 'Không mua được', true); }
            });
        };
    }

    function draw() {
        if (!shop) return;
        const list = ui.el('ListView_shop');
        if (!list || !rowTpl) return;
        list.style.gap = '8px';
        list.style.height = '620px';
        list.style.overflowX = 'hidden';
        list.style.overflowY = 'auto';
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
        const r0 = ui.el('Text_refresh_0');
        if (r0) { r0.style.bottom = '232px'; r0.style.left = '96px'; r0.style.color = '#ffe9a6'; r0.style.textShadow = '0 1px 3px #000'; r0.style.zIndex = '12'; }
        const rt = ui.el('Text_refresh_times');
        if (rt) { rt.textContent = `${shop.refreshesUsedToday}/${shop.maxDailyRefreshes}`; rt.style.bottom = '232px'; rt.style.left = '212px'; rt.style.color = '#ffe9a6'; rt.style.textShadow = '0 1px 3px #000'; rt.style.zIndex = '12'; }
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
export async function openWelfare(initialTab = 'sign') {
    const ui = await openHvbvScreen('UIWelfareTitleSign', { touchClose: false });
    ['Text_residuals', 'Button_tips'].forEach(n => ui.hide(n));
    ui.root.querySelectorAll('.hvu-text').forEach(el => {
        if (!el.children.length && /FHUISDFBI|[\u4e00-\u9fff]/.test(el.textContent || '')) el.textContent = '';
    });
    const tpl = ui.el('Panel_item_show');
    if (tpl) tpl.querySelectorAll('.hvu-text').forEach(el => { if (/[\u4e00-\u9fff]/.test(el.textContent || '')) el.textContent = ''; });
    // nút quay lại (màn gốc nằm trong UIWelfareTitle) + Giftcode
    const mkBtn = (tex, x, y, w, h, label, fn) => {
        const b = document.createElement('div');
        b.className = 'hvu hvu-btn';
        b.style.cssText = `left:${x}px;bottom:${y}px;width:${w}px;height:${h}px;background:url('${uiTex(tex)}') center/100% 100% no-repeat`;
        if (label) {
            const t = document.createElement('div');
            t.className = 'hvu hvu-text';
            t.style.cssText = `left:0;bottom:0;width:${w}px;height:${h}px;display:flex;align-items:center;justify-content:center;box-sizing:border-box;padding-top:3px;font-size:18px;line-height:1;color:#fff7d6;text-shadow:-1.5px 0 #2a1204,1.5px 0 #2a1204,0 -1.5px #2a1204,0 1.5px #2a1204`;
            t.textContent = label;
            b.appendChild(t);
        }
        b.onclick = (ev) => { ev.stopPropagation(); fn(); };
        ui.root.appendChild(b);
        return b;
    };
    mkBtn('common_60.png', 26, 128, 124, 66, '', () => ui.close());
    let wTab = (initialTab === 'vip' || initialTab === 'online') ? initialTab : 'sign'; // 'sign' | 'vip' | 'online'
    if (initialTab === 'giftcode') setTimeout(() => giftcode(), 80);
    const btnSign = mkBtn('common_9.png', 158, 128, 126, 68, 'Điểm danh', () => { wTab = 'sign'; renderWelfare(); });
    const btnOnline = mkBtn('common_10.png', 292, 128, 134, 68, 'Quà Online', () => { wTab = 'online'; renderWelfare(); });
    const btnVip = mkBtn('common_10.png', 434, 128, 124, 68, 'Quà VIP', () => { wTab = 'vip'; renderWelfare(); });
    mkBtn('common_9.png', 566, 128, 132, 68, 'Giftcode', () => giftcode());
    [btnSign, btnOnline, btnVip].forEach(b => {
        const t = b && b.querySelector('.hvu-text');
        if (t) t.style.fontSize = '18px';
    });
    const info = document.createElement('div');
    info.className = 'hvu';
    info.style.cssText = 'left:40px;bottom:1078px;width:640px;height:64px;color:#fff;font:800 24px HVBV-UTM,sans-serif;text-shadow:0 2px 4px #000;pointer-events:none';
    ui.root.appendChild(info);

    let lastW = null;
    let lastSignin = null;
    let lastOnline = null;
    let lastVip = null;
    async function load() {
        try {
            const [w, sg, on, vip] = await Promise.all([
                GameApi.getWelfareOverview().catch(() => null),
                GameApi.getOriginalSignin().catch(() => null),
                GameApi.getOriginalOnline().catch(() => null),
                GameApi.getOriginalVip().catch(() => null),
            ]);
            lastW = w || { vipLevel: 0, vipExp: 0, nextVipExp: 60, afkBonusPct: 0, loginDaysClaimed: 0, newbieDays: [] };
            lastSignin = sg;
            lastOnline = on;
            lastVip = vip;
            renderWelfare();
            window.dispatchEvent(new Event('hvbv:refresh-welfare-dot'));
        } catch (e) {
            showToast(e.message || 'Không tải được Phúc lợi', true);
        }
    }

    function renderWelfare() {
        const w = lastW;
        if (!w) return;
        const vipCur = lastVip || {
            vipLevel: w.vipLevel || 0,
            displayLabel: `VIP ${w.vipLevel || 0}`,
            vipExp: w.vipExp || 0,
            nextVipExp: w.nextVipExp || 60,
            hangUpHours: 12,
            hangUpPlayerExpBonusPct: Math.round((w.afkBonusPct || 0) * 100),
            hangUpHeroExpBonusPct: 0,
            instanceBuyLimit: 0,
            tiers: [],
        };
        btnSign.style.filter = wTab === 'sign' ? 'brightness(1.22) drop-shadow(0 0 8px #ffd36b)' : 'brightness(.8)';
        btnOnline.style.filter = wTab === 'online' ? 'brightness(1.22) drop-shadow(0 0 8px #ffd36b)' : 'brightness(.8)';
        btnVip.style.filter = wTab === 'vip' ? 'brightness(1.22) drop-shadow(0 0 8px #ffd36b)' : 'brightness(.8)';
        ui.show('Image_activity_show', wTab === 'sign');
        ui.all('Image_6').forEach(el => {
            if ((el.style.backgroundImage || '').includes('common_109') || parseFloat(el.style.width || '0') > 500) {
                el.classList.toggle('hvu-hide', wTab !== 'sign');
            }
        });
        let wBanner = ui.root.querySelector('.cl-welfare-subbanner');
        if (!wBanner) {
            wBanner = document.createElement('div');
            wBanner.className = 'hvu hvu-text cl-welfare-subbanner';
            wBanner.style.cssText = 'left:48px;bottom:850px;width:624px;height:148px;border-radius:16px;'
                + 'background:linear-gradient(135deg,#2a1647 0%,#63291b 55%,#b86b11 100%);border:2px solid #ffd36b;'
                + 'display:flex;flex-direction:column;justify-content:center;align-items:center;gap:8px;padding:12px 20px;'
                + 'text-align:center;box-shadow:0 6px 18px rgba(0,0,0,.45);z-index:4';
            ui.root.appendChild(wBanner);
        }
        wBanner.classList.toggle('hvu-hide', wTab === 'sign');
        if (wTab === 'vip') {
            wBanner.innerHTML = `<div style="font:900 28px HVBV-UTM,sans-serif;color:#ffe873;text-shadow:0 2px 4px #000">ĐẶC QUYỀN ${vipCur.displayLabel}</div>`
                + `<div style="font:700 18px HVBV-UTM,sans-serif;color:#fff4d4">Treo máy ${vipCur.hangUpHours}h (+${vipCur.hangUpPlayerExpBonusPct}% EXP) • +${vipCur.instanceBuyLimit} lượt mua PB • EXP ${fmt(vipCur.vipExp)}/${fmt(vipCur.nextVipExp)}</div>`;
        } else if (wTab === 'online') {
            wBanner.innerHTML = `<div style="font:900 28px HVBV-UTM,sans-serif;color:#7ef0ff;text-shadow:0 2px 4px #000">QUÀ TRỰC TUYẾN HẰNG NGÀY</div>`
                + `<div style="font:700 18px HVBV-UTM,sans-serif;color:#fff4d4">Thời gian trực tuyến hôm nay: ${hms(lastOnline?.onlineSeconds || 0)} • Chạm thẻ bên dưới để nhận thưởng</div>`;
        }
        info.innerHTML = (wTab === 'sign'
            ? (lastSignin
                ? `Điểm danh hằng ngày • đã nhận ${lastSignin.daysClaimed}/${lastSignin.totalDays} ngày (+${lastSignin.vipExpBonusPerCheckIn || 40} VIP/ngày)`
                : `Điểm danh tân thủ • đã nhận ${w.loginDaysClaimed}/${(w.newbieDays || []).length} ngày`)
            : wTab === 'online'
                ? `Quà Online gốc • Đã trực tuyến: ${hms(lastOnline?.onlineSeconds || 0)}`
                : `Quà đặc quyền ${vipCur.displayLabel} • EXP ${fmt(vipCur.vipExp)}/${fmt(vipCur.nextVipExp)}`)
            + `<div style="font:600 18px HVBV-UTM,sans-serif;margin-top:4px;color:#ffe9a6">${vipCur.displayLabel} • Treo máy ${vipCur.hangUpHours}h (+${vipCur.hangUpPlayerExpBonusPct}% EXP) • +${vipCur.instanceBuyLimit} mua PB</div>`;
        const list = ui.el('ListView_days');
        if (!list || !tpl) return;
        ui.show(list);
        list.style.left = '34px';
        list.style.bottom = '218px';
        list.style.width = '652px';
        list.style.height = '586px';
        list.style.display = 'flex';
        list.style.flexDirection = 'row';
        list.style.flexWrap = 'wrap';
        list.style.alignItems = 'flex-start';
        list.style.alignContent = 'flex-start';
        list.style.justifyContent = 'center';
        list.style.overflowX = 'hidden';
        list.style.overflowY = 'auto';
        list.style.gap = '14px 12px';
        list.style.padding = '16px 10px 24px';
        list.style.boxSizing = 'border-box';
        list.innerHTML = '';

        if (wTab === 'online') {
            (lastOnline?.milestones || []).forEach(m => {
                const c = tpl.cloneNode(true);
                c.classList.remove('hvu-hide');
                c.classList.add('hvu-clickable');
                c.style.position = 'relative';
                c.style.left = '';
                c.style.bottom = '';
                c.style.flex = '0 0 auto';
                const q = (n) => c.querySelector(`[data-n="${n}"]`);
                // API có thể trả icon dạng số, "item_123.png" hoặc model đầu tướng.
                // Chuẩn hóa về ID số trước khi chọn thư mục tài nguyên.
                const rawIcon = String(m.icon ?? m.itemId ?? '');
                const iconId = rawIcon.match(/(\d{4,})/)?.[1] || '';
                const iconUrl = HERO_REWARD_MODELS.has(iconId)
                    ? heroHeadUrl({ modelId: iconId })
                    : iconId
                        ? `/classic-game/res/icon/Item/item_${iconId}.png`
                        : '';
                mountItem(q('Panel_item'), itemCell({ icon: iconUrl, quality: Math.max(2, Math.min(6, m.quality || 3)), count: m.count }));
                const mins = m.secondsRequired < 60 ? `${m.secondsRequired}s` : `${Math.round(m.secondsRequired / 60)} phút`;
                const t6 = q('Text_6');
                if (t6) { t6.textContent = mins; t6.classList.toggle('hvu-hide', !!m.claimable); }
                const now = q('Image_nowday');
                if (now) {
                    now.classList.toggle('hvu-hide', !m.claimable);
                    now.style.left = '18px';
                    now.style.bottom = '128px';
                    now.style.width = '88px';
                    now.style.height = '40px';
                    const bubble = now.querySelector('[data-n="Image_now"]');
                    if (bubble) bubble.classList.add('hvu-hide');
                }
                const nt = q('Text_nowdays');
                if (nt) { nt.textContent = 'Nhận ngay'; nt.style.left = '2px'; nt.style.bottom = '7px'; nt.style.width = '84px'; nt.style.height = '24px'; nt.style.fontSize = '13px'; nt.style.color = '#5b310e'; nt.style.textShadow = 'none'; }
                const got = q('Image_gets'); if (got) got.classList.toggle('hvu-hide', !m.claimed);
                const re = q('Image_reclaim'); if (re) re.classList.add('hvu-hide');
                c.title = `Online ${mins}: ${m.itemName} ×${fmt(m.count)}`;
                c.style.pointerEvents = 'auto';
                c.style.cursor = m.claimable ? 'pointer' : 'default';
                c.onclick = (ev) => {
                    ev.stopPropagation();
                    if (!m.claimable) { showToast(`${c.title}${m.claimed ? ' (đã nhận)' : ' (chưa đủ thời gian)'}`); return; }
                    withActionLock(async () => {
                        try {
                            const r = await GameApi.claimOriginalOnline(m.id);
                            showToast(r?.message || `Đã nhận ${m.itemName}!`);
                            await refreshState();
                            await load();
                            await showRewardPopup(r, {
                                title: 'QUÀ ONLINE',
                                fallbackItems: [{ itemId: m.itemId, name: m.itemName, icon: m.icon || m.itemId, quality: m.quality || 4, count: m.count }],
                            });
                        } catch (e) { showToast(e.message || 'Không nhận được Quà Online', true); }
                    });
                };
                list.appendChild(c);
            });
            return;
        }

        if (wTab === 'vip') {
            (vipCur.tiers || []).forEach(v => {
                const c = tpl.cloneNode(true);
                c.classList.remove('hvu-hide');
                c.classList.add('hvu-clickable');
                c.style.position = 'relative';
                c.style.left = '';
                c.style.bottom = '';
                c.style.flex = '0 0 auto';
                const q = (n) => c.querySelector(`[data-n="${n}"]`);
                const lv = Number(v.vip ?? 0);
                const firstReward = (v.rewards || [])[0];
                const claimable = Boolean(v.unlocked && !v.claimed);
                const itemHost = q('Panel_item');
                if (itemHost) {
                    itemHost.style.bottom = '46px';
                    mountItem(itemHost, itemCell({
                        icon: firstReward ? mailAttachmentIcon(firstReward) : '/classic-game/res/icon/Item/item_8002.png',
                        quality: Math.max(3, Math.min(6, firstReward?.quality || (lv >= 5 ? 5 : 4))),
                        count: v.displayLabel || `VIP ${lv}`,
                        size: 96,
                    }));
                }
                const t6 = q('Text_6');
                if (t6) {
                    const priceText = v.costAmount > 0 ? `${fmt(v.costAmount)} KC` : 'Miễn phí';
                    t6.textContent = v.title ? `${v.title}\n${priceText}` : priceText;
                    t6.classList.remove('hvu-hide');
                    t6.style.left = '0px';
                    t6.style.bottom = '0px';
                    t6.style.width = '124px';
                    t6.style.height = '42px';
                    t6.style.fontSize = '12px';
                    t6.style.lineHeight = '1.2';
                    t6.style.whiteSpace = 'pre-line';
                    t6.style.overflow = 'hidden';
                    t6.style.textAlign = 'center';
                    t6.style.justifyContent = 'center';
                    t6.style.alignItems = 'center';
                    t6.style.color = '#fff3d1';
                    t6.style.textShadow = '0 1px 3px #000';
                }
                const now = q('Image_nowday');
                if (now) {
                    now.classList.toggle('hvu-hide', !claimable);
                    now.style.left = '18px';
                    now.style.bottom = '128px';
                    now.style.width = '88px';
                    now.style.height = '40px';
                    const bubble = now.querySelector('[data-n="Image_now"]');
                    if (bubble) bubble.classList.add('hvu-hide');
                }
                const nt = q('Text_nowdays');
                if (nt) {
                    nt.textContent = v.costAmount > 0 ? 'Mua gói' : 'Nhận ngay';
                    nt.style.left = '2px';
                    nt.style.bottom = '7px';
                    nt.style.width = '84px';
                    nt.style.height = '24px';
                    nt.style.fontSize = '13px';
                    nt.style.color = '#5b310e';
                    nt.style.textShadow = 'none';
                }
                const got = q('Image_gets');
                if (got) {
                    got.classList.toggle('hvu-hide', !v.claimed);
                    got.style.bottom = '46px';
                }
                const re = q('Image_reclaim'); if (re) re.classList.add('hvu-hide');
                c.title = `${v.displayLabel}${v.title ? ` (${v.title})` : ''}: ${v.rewardSummary || ''}`;
                c.style.pointerEvents = 'auto';
                c.style.cursor = 'pointer';
                c.onclick = (ev) => {
                    ev.stopPropagation();
                    const privLines = (v.privileges || []).slice(0, 4).map(p => `• ${p.text}`).join('\n');
                    const descParts = [
                        `Phần thưởng: ${v.rewardSummary || 'Quà VIP'}`,
                        `Treo máy tối đa ${v.hangUpHours}h (+${v.hangUpPlayerExpBonusPct}% EXP người chơi, +${v.hangUpHeroExpBonusPct}% EXP anh hùng)`,
                        privLines,
                    ].filter(Boolean).join('\n');
                    const priceSub = v.claimed
                        ? 'Trạng thái: Đã nhận gói quà này'
                        : !v.unlocked
                            ? `Cần ${fmt(v.requiredExp)} EXP VIP để mở khóa (hiện có ${fmt(vipCur.vipExp)})`
                            : v.costAmount > 0
                                ? `Giá ưu đãi: ${fmt(v.costAmount)} Kim Cương (giá gốc ${fmt(v.originalCost)} KC)`
                                : 'Miễn phí nhận ngay!';
                    withActionLock(async () => {
                        const ok = await openComicConfirmModal({
                            ribbonPrefix: v.displayLabel || `VIP ${lv}`,
                            ribbonAccent: v.title || 'Đặc quyền VIP',
                            title: `Gói quà ${v.displayLabel}${v.title ? ` — ${v.title}` : ''}`,
                            desc: descParts,
                            sub: priceSub,
                            confirmLabel: claimable ? (v.costAmount > 0 ? `Mua ${fmt(v.costAmount)} KC` : 'Nhận miễn phí') : 'Đóng',
                            cancelLabel: 'Để sau',
                            hideCancel: !claimable,
                        });
                        if (!ok || !claimable) return;
                        try {
                            const r = await GameApi.claimOriginalVipGift(lv);
                            showToast(r?.message || `Đã nhận quà ${v.displayLabel}!`);
                            if (r?.overview) lastVip = r.overview;
                            await refreshState();
                            await load();
                            await showRewardPopup(r, {
                                title: `QUÀ ${v.displayLabel || `VIP ${lv}`}`,
                                subtitle: v.title || '',
                                fallbackItems: v.rewards,
                            });
                        } catch (e) { showToast(e.message || 'Không nhận được quà VIP', true); }
                    });
                };
                list.appendChild(c);
            });
            return;
        }
        // Tab Điểm danh chuẩn TAB_SigninReward 30 ngày + 7 rương tích lũy (3/7/12/17/22/27/30 ngày)
        if (lastSignin && Array.isArray(lastSignin.days) && lastSignin.days.length) {
            if (Array.isArray(lastSignin.sumMilestones) && lastSignin.sumMilestones.length) {
                const sumBar = document.createElement('div');
                sumBar.style.cssText = 'width:100%;display:flex;align-items:center;gap:8px;overflow-x:auto;padding:4px 6px 8px;box-sizing:border-box;'
                    + 'background:rgba(46,20,6,.55);border:1.5px solid rgba(255,211,107,.55);border-radius:12px;flex:0 0 auto';
                const lbl = document.createElement('div');
                lbl.style.cssText = 'flex:0 0 auto;font:800 13px/1.2 HVBV-UTM,sans-serif;color:#ffe873;padding:0 4px;white-space:nowrap';
                lbl.textContent = `Tích lũy\n(${lastSignin.daysClaimed}/30)`;
                lbl.style.whiteSpace = 'pre-line';
                sumBar.appendChild(lbl);
                lastSignin.sumMilestones.forEach(sm => {
                    const chip = document.createElement('button');
                    chip.type = 'button';
                    chip.className = 'hvu-clickable';
                    const summary = (sm.items || []).map(x => `${x.itemName} ×${fmt(x.count)}`).join(' + ');
                    chip.style.cssText = `flex:0 0 auto;padding:6px 10px;border-radius:10px;cursor:pointer;font:800 13px/1.2 HVBV-UTM,sans-serif;white-space:nowrap;`
                        + `border:1.5px solid ${sm.claimable ? '#fde047' : (sm.claimed ? '#4ade80' : '#9ca3af')};`
                        + `background:${sm.claimable ? 'linear-gradient(180deg,#d97706,#92400e)' : (sm.claimed ? 'rgba(20,83,45,.7)' : 'rgba(30,41,59,.75)')};`
                        + `color:${sm.claimable ? '#fffbeb' : (sm.claimed ? '#bbf7d0' : '#e5e7eb')}`;
                    chip.textContent = sm.claimed ? `✓ ${sm.day} ngày` : (sm.claimable ? `🎁 ${sm.day} ngày` : `🔒 ${sm.day} ngày`);
                    chip.title = `Rương tích lũy ${sm.day} ngày: ${summary}`;
                    chip.onclick = (ev) => {
                        ev.stopPropagation();
                        if (!sm.claimable) {
                            showToast(`Rương tích lũy ${sm.day} ngày: ${summary}${sm.claimed ? ' (đã nhận)' : ` (cần ${sm.day} ngày)`}`);
                            return;
                        }
                        withActionLock(async () => {
                            try {
                                const r = await GameApi.claimOriginalSigninSum(sm.day);
                                showToast(r?.message || `Đã nhận rương tích lũy ${sm.day} ngày!`);
                                if (r?.overview) lastSignin = r.overview;
                                await refreshState();
                                await load();
                                await showRewardPopup(r, {
                                    title: `RƯƠNG TÍCH LŨY ${sm.day} NGÀY`,
                                    fallbackItems: sm.items,
                                });
                            } catch (e) { showToast(e.message || 'Không nhận được rương tích lũy', true); }
                        });
                    };
                    sumBar.appendChild(chip);
                });
                list.appendChild(sumBar);
            }

            lastSignin.days.forEach(d => {
                const c = tpl.cloneNode(true);
                c.classList.remove('hvu-hide');
                c.classList.add('hvu-clickable');
                c.style.position = 'relative';
                c.style.left = '';
                c.style.bottom = '';
                c.style.flex = '0 0 auto';
                const q = (n) => c.querySelector(`[data-n="${n}"]`);
                const iconId = Number(d.icon || d.itemId || 8001);
                const iconUrl = (iconId >= 100000 && iconId <= 999999 && HERO_REWARD_MODELS.has(String(iconId)))
                    ? heroHeadUrl({ modelId: iconId })
                    : `/classic-game/res/icon/Item/item_${iconId}.png`;
                mountItem(q('Panel_item'), itemCell({
                    icon: iconUrl,
                    quality: Math.max(2, Math.min(6, d.quality || 3)),
                    count: d.count,
                }));
                const t6 = q('Text_6');
                if (t6) {
                    t6.textContent = `Ngày ${d.day}`;
                    t6.classList.toggle('hvu-hide', !!d.claimableNow);
                }
                const now = q('Image_nowday');
                if (now) {
                    now.classList.toggle('hvu-hide', !d.claimableNow);
                    now.style.left = '18px';
                    now.style.bottom = '128px';
                    now.style.width = '88px';
                    now.style.height = '40px';
                    const bubble = now.querySelector('[data-n="Image_now"]');
                    if (bubble) bubble.classList.add('hvu-hide');
                }
                const nt = q('Text_nowdays');
                if (nt) {
                    nt.textContent = 'Nhận ngay';
                    nt.style.left = '0px';
                    nt.style.bottom = '7px';
                    nt.style.width = '88px';
                    nt.style.height = '24px';
                    nt.style.fontSize = '15px';
                    nt.style.fontWeight = '900';
                    nt.style.color = '#4a1d04';
                    nt.style.textShadow = '0 1px 0 rgba(255,255,255,.75)';
                }
                const got = q('Image_gets');
                if (got) got.classList.toggle('hvu-hide', !d.claimed);
                const re = q('Image_reclaim');
                if (re) re.classList.add('hvu-hide');
                c.title = `Ngày ${d.day}: ${d.itemName} ×${fmt(d.count)}`;
                c.style.pointerEvents = 'auto';
                c.style.cursor = d.claimableNow ? 'pointer' : 'default';
                c.onclick = (ev) => {
                    ev.stopPropagation();
                    if (!d.claimableNow) {
                        showToast(`Ngày ${d.day}: ${d.itemName} ×${fmt(d.count)}${d.claimed ? ' (đã nhận)' : ''}`);
                        return;
                    }
                    withActionLock(async () => {
                        try {
                            const r = await GameApi.claimOriginalSignin();
                            showToast(r?.message || `Điểm danh Ngày ${d.day}: ${d.itemName} ×${fmt(d.count)}`);
                            if (r?.overview) lastSignin = r.overview;
                            await refreshState();
                            await load();
                            await showRewardPopup(r, {
                                title: `ĐIỂM DANH NGÀY ${d.day}`,
                                fallbackItems: [{ itemId: d.itemId, name: d.itemName, icon: iconUrl, quality: d.quality || 3, count: d.count }],
                            });
                        } catch (e) { showToast(e.message || 'Không điểm danh được', true); }
                    });
                };
                list.appendChild(c);
            });
            return;
        }
        (w.newbieDays || []).forEach(d => {
            const c = tpl.cloneNode(true);
            c.classList.remove('hvu-hide');
            c.classList.add('hvu-clickable');
            c.style.position = 'relative';
            c.style.left = '';
            c.style.bottom = '';
            c.style.flex = '0 0 auto';
            const q = (n) => c.querySelector(`[data-n="${n}"]`);
            const emo = (String(d.rewardSummary || '').match(/\p{Extended_Pictographic}/u) || [])[0];
            const key = emojiIconKey(emo);
            const html = (key && packIcon(key, 100)) || `<div style="font-size:60px;line-height:100px;text-align:center">${escapeHtml(emo || '🎁')}</div>`;
            mountItem(q('Panel_item'), itemCell({ iconHtml: html, quality: d.day >= 7 ? 5 : 4 }));
            const t6 = q('Text_6');
            if (t6) { t6.textContent = `Ngày ${d.day}`; t6.classList.toggle('hvu-hide', !!d.claimableNow); }
            const now = q('Image_nowday');
            if (now) {
                now.classList.toggle('hvu-hide', !d.claimableNow);
                now.style.left = '18px';
                now.style.bottom = '128px';
                now.style.width = '88px';
                now.style.height = '40px';
                const bubble = now.querySelector('[data-n="Image_now"]');
                if (bubble) bubble.classList.add('hvu-hide');
            }
            const nt = q('Text_nowdays');
            if (nt) { nt.textContent = 'Nhận ngay'; nt.style.left = '0px'; nt.style.bottom = '7px'; nt.style.width = '88px'; nt.style.height = '24px'; nt.style.fontSize = '15px'; nt.style.fontWeight = '900'; nt.style.color = '#4a1d04'; nt.style.textShadow = '0 1px 0 rgba(255,255,255,.75)'; }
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
                        await showRewardPopup(r, {
                            title: `ĐIỂM DANH NGÀY ${d.day}`,
                            fallbackItems: [{ name: d.title, iconHtml: html, quality: d.day >= 7 ? 5 : 4, count: 1, desc: d.rewardSummary }],
                        });
                    } catch (e) { showToast(e.message || 'Không điểm danh được', true); }
                });
            };
            list.appendChild(c);
        });
    }

    async function giftcode() {
        const code = await openClassicInputModal({
            title: 'Đổi Giftcode',
            desc: 'Nhập mã quà tặng Học Viện để nhận phần thưởng vào tài khoản.',
            placeholder: 'VD: HVBV2026',
            confirmLabel: 'Đổi quà'
        });
        if (!code) return;
        try {
            const r = await GameApi.redeemGiftcode(code.trim());
            showToast(r?.message || 'Đổi Giftcode thành công');
            await refreshState();
            await load();
            await showRewardPopup(r, { title: 'QUÀ GIFTCODE', subtitle: r?.message || code.trim() });
        } catch (e) { showToast(e.message || 'Giftcode không hợp lệ', true); }
    }

    await load();
    return ui;
}

// ------------------------------------------------------------------ Mua Vàng gốc (UIGold — GĐ 6.0f TAB_Gold)
export async function openGoldBuy() {
    const ui = await openHvbvScreen('UIGold', { touchClose: false });
    ui.click('Panel_touch', () => ui.close());
    ui.click('Button_tips', () => showToast('Mua Vàng theo sản lượng treo máy hiện tại (TAB_Gold): Miễn phí 3 lần/ngày (60 phút), 20 KC (120 phút), 50 KC (300 phút).'));

    let data = null;
    const PANELS = ['Panel_base', 'Panel_high', 'Panel_super'];

    async function load() {
        try {
            data = await GameApi.getOriginalGoldBuy();
            draw();
        } catch (e) {
            showToast(e.message || 'Không tải được Mua Vàng', true);
        }
    }

    function draw() {
        if (!data) return;
        const rt = ui.el('Text_refresh_time');
        if (rt) {
            rt.textContent = `Sản lượng: ${fmt(data.goldPerMinute)} Vàng/phút • Đang có: ${fmtCompact(data.playerGold)}`;
            rt.style.left = '44px';
            rt.style.width = '350px';
            rt.style.maxWidth = '350px';
            rt.style.height = '34px';
            rt.style.padding = '0 8px';
            rt.style.boxSizing = 'border-box';
            rt.style.borderRadius = '8px';
            rt.style.background = 'rgba(255,245,220,.94)';
            rt.style.fontSize = '14px';
            rt.style.whiteSpace = 'nowrap';
            rt.style.overflow = 'hidden';
            rt.style.textOverflow = 'ellipsis';
            rt.style.justifyContent = 'flex-start';
            rt.style.color = '#43240d';
            rt.style.fontWeight = '800';
            rt.style.textShadow = 'none';
        }
        (data.tiers || []).slice(0, 3).forEach((t, idx) => {
            const p = ui.el(PANELS[idx]);
            if (!p) return;
            const q = (n) => p.querySelector(`[data-n="${n}"]`);
            const coin = q('Text_get_coin');
            if (coin) { coin.textContent = fmtCompact(t.goldReward); coin.style.fontSize = '22px'; }
            const res = q('Text_residuals');
            if (res) {
                const centers = [139.5, 119.5, 97.5];
                const w = 112;
                res.textContent = `Còn: ${t.remainingToday}/${t.dailyLimit}`;
                res.style.left = `${(centers[idx] ?? 120) - w / 2}px`;
                res.style.width = `${w}px`;
                res.style.maxWidth = `${w}px`;
                res.style.fontSize = '15px';
                res.style.lineHeight = '1';
                res.style.whiteSpace = 'nowrap';
                res.style.overflow = 'hidden';
                res.style.textOverflow = 'ellipsis';
                res.style.justifyContent = 'center';
                res.style.color = '#5b310e';
                res.style.fontWeight = '800';
                res.style.textShadow = 'none';
            }

            const btnFree = q('Button_free');
            const btnCost = q('Button_cost');
            const imgGet = q('Image_get');
            const exhausted = t.remainingToday <= 0;
            const isFree = t.costAmount <= 0;

            if (btnFree) {
                btnFree.classList.toggle('hvu-hide', exhausted || !isFree);
                const tf = btnFree.querySelector('[data-n="Text_free_des_1"]');
                if (tf) { tf.textContent = 'Nhận Free'; tf.style.fontSize = '22px'; }
                btnFree.onclick = (ev) => { ev.stopPropagation(); doBuy(t); };
            }
            if (btnCost) {
                btnCost.classList.toggle('hvu-hide', exhausted || isFree);
                const tc = btnCost.querySelector('[data-n="Text_cost_coin"]');
                const td = btnCost.querySelector('[data-n="Text_des_1"]');
                if (tc) tc.textContent = String(t.costAmount);
                if (td) td.textContent = 'Đổi';
                btnCost.onclick = (ev) => { ev.stopPropagation(); doBuy(t); };
            }
            if (imgGet) {
                imgGet.classList.toggle('hvu-hide', !exhausted);
                imgGet.querySelectorAll('.hvu-text').forEach(x => { x.textContent = 'Hết lượt'; x.style.fontSize = '20px'; });
            }
        });
    }

    function doBuy(t) {
        withActionLock(async () => {
            try {
                const r = await GameApi.buyOriginalGold(t.id);
                showToast(r?.message || `Đã nhận +${fmt(r.goldGained)} Vàng!`);
                await refreshState();
                await load();
                await showRewardPopup(r, {
                    title: 'MUA VÀNG THÀNH CÔNG',
                    fallbackItems: [{ itemId: 8001, name: 'Vàng', icon: 8001, quality: 3, count: r?.goldGained || t.goldReward }],
                });
            } catch (e) { showToast(e.message || 'Không mua được Vàng', true); }
        });
    }

    await load();
    return ui;
}

/** Nút Làm mới và dòng "Lượt đã làm mới" của UIShopCentre. view: {used, limit, cost}, null thì ẩn. */
export function paintShopRefresh(ui, view, onRefresh) {
    const btn = ui.el('Button_refresh');
    const labels = ui.all('Text_refresh').filter(e => !btn.contains(e));
    const times = ui.el('Text_refresh_times');
    [btn, times, ...labels].forEach(e => ui.show(e, Boolean(view)));
    // Dòng đếm lượt nằm trong Panel_skill_show, chỉ mượn hai ô chữ của khung này
    const panel = ui.el('Panel_skill_show');
    ui.show(panel, Boolean(view));
    [...panel.children].forEach(e => { if (e !== times && !labels.includes(e)) ui.hide(e); });
    panel.style.pointerEvents = 'none';
    ui.all('Text_refresh_free').forEach(e => ui.hide(e));
    if (!view) return;
    const left = view.limit - view.used;
    labels.forEach((e) => { e.textContent = 'Lượt đã làm mới:'; e.style.whiteSpace = 'nowrap'; });
    times.textContent = `${view.used}/${view.limit}`;
    times.style.whiteSpace = 'nowrap';
    const cost = btn.querySelector('[data-n="Text_refresh_cost"]');
    cost.textContent = String(view.cost);
    Object.assign(cost.style, { left: '50px', width: '42px', justifyContent: 'flex-start', fontSize: '17px' });
    const text = btn.querySelector('[data-n="Text_refresh"]');
    text.textContent = 'Làm mới';
    Object.assign(text.style, { left: '90px', width: '92px', justifyContent: 'center', fontSize: '17px' });
    const icon = btn.querySelector('[data-n="Image_coin"], [data-n="Image_refresh_icon"], [data-n="Image_diamond"]');
    if (icon) Object.assign(icon.style, { backgroundImage: "url('/classic-game/res/icon/Item/item_8002.png')", backgroundSize: 'contain', left: '12px' });
    btn.style.filter = left > 0 ? '' : 'grayscale(1)';
    ui.click(btn, () => withActionLock(async () => {
        if (left <= 0) { showToast(`Hôm nay đã làm mới đủ ${view.limit} lượt.`, true); return; }
        try {
            await onRefresh();
            showToast('Đã làm mới cửa hàng!');
            await refreshState();
        } catch (e) { showToast(e.message || 'Không làm mới được', true); }
    }));
}

// ------------------------------------------------------------------ Cửa Hàng trung tâm (UIShopCentre): Tiệm Đấu Trường, Bang Hội & Tiệm Gốc TAB_Shop
export async function openShopCentre(initialTab = 'daily', opts = {}) {
    const ui = await openHvbvScreen('UIShopCentre', { touchClose: false });
    const closeSelf = () => { ui.close(); if (opts?.onClose) opts.onClose(); };
    ui.all('Button_back').forEach(b => ui.click(b, closeSelf));
    ['ListView_wide', 'ListView_shop', 'Panel_skin', 'Panel_hero_show', 'Panel_skin_show', 'Panel_prop_show',
        'Panel_skill_show', 'Panel_item_show', 'Image_cost_coin_2_bg',
        'Button_refresh_free', 'Text_refresh_time', 'Text_time', 'Text_des10', 'Panel_layers']
        .forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    ui.root.querySelectorAll('.hvu-text').forEach(el => {
        if (!el.children.length && /[\u4e00-\u9fff]|%s/.test(el.textContent || '')) el.textContent = '';
    });

    /** Tiệm gốc mở theo thẻ, chỉ tải khi bấm vào: Vật Phẩm (#2), Guild (#6, trả bằng Cống Hiến), Bậc (#8), Võ Đạo (#14), Xeno (#4), Bàn Cờ (#39), Quyết Đấu (#38), Suton Oshan (#42), SAO (#44), Vật Liệu Hiếm (Q49). */
    const LAZY_SHOPS = { item: 2, rare: 9001, contrib: 6, rank: 8, sever: 14, xeno: 4, chess: 39, duel: 38, ocean: 42, sao: 44 };
    const lazy = {};
    let tab = ['daily', 'spirit', 'hero', 'summon', 'arena', 'guild', 'lucky', 'boss'].includes(initialTab) || LAZY_SHOPS[initialTab] ? initialTab : 'daily'; // 'daily' (Tiệm ngày) | 'spirit' (#1) | ...
    let dailyShop = null;
    let spiritShop = null;
    let heroShop = null;
    let summonShop = null;
    let arenaShop = null;
    let luckyShop = null;
    let bossShop = null;
    let arenaData = null;
    let guildData = null;
    let loaded = false;

    async function load() {
        // Gọi tuần tự các OriginalShop (1/3/19/5/7/23) để tránh xung đột @Version trên cùng bản ghi OriginalShopExtrasState
        const ds = await GameApi.getShop().catch(() => null);
        const sp = await GameApi.getOriginalShop(1).catch(() => null);
        const hr = await GameApi.getOriginalShop(3).catch(() => null);
        const sm = await GameApi.getOriginalShop(19).catch(() => null);
        const arShop = await GameApi.getOriginalShop(5).catch(() => null);
        const lkShop = await GameApi.getOriginalShop(7).catch(() => null);
        const bsShop = await GameApi.getOriginalShop(23).catch(() => null);
        const [arOv, g] = await Promise.all([
            GameApi.getOriginalArena().catch(() => null),
            GameApi.getGuildOverview().catch(() => null),
        ]);
        dailyShop = ds;
        spiritShop = sp;
        heroShop = hr;
        summonShop = sm;
        arenaShop = arShop;
        luckyShop = lkShop;
        bossShop = bsShop;
        arenaData = arOv;
        guildData = g;
        if (LAZY_SHOPS[tab]) await loadLazy(tab);
        loaded = true;
        if (tab === 'daily' && !(dailyShop?.generalOffers?.length)) {
            tab = spiritShop?.goods?.length ? 'spirit' : (heroShop?.goods?.length ? 'hero' : 'arena');
        } else if (tab === 'spirit' && !(spiritShop?.goods?.length)) {
            if (heroShop?.goods?.length) tab = 'hero';
            else tab = 'arena';
        }
        draw();
    }

    async function loadLazy(key) {
        lazy[key] = await GameApi.getOriginalShop(LAZY_SHOPS[key]).catch(() => null);
    }

    function draw() {
        const btn6 = ui.el('Image_btn_6') || ui.el('Image_btn_5');
        const strip = btn6?.parentElement;
        for (let i = 6; strip && i <= 18; i++) {
            if (ui.el(`Image_btn_${i}`)) continue;
            const b = btn6.cloneNode(true);
            b.setAttribute('data-n', `Image_btn_${i}`);
            strip.appendChild(b);
        }
        const tabDefs = [
            ['Image_btn_1', 'Tiệm Ngày', 'daily'],
            ['Image_btn_2', 'Tinh Linh', 'spirit'],
            ['Image_btn_3', 'Vật Phẩm', 'item'],
            ['Image_btn_4', 'Hiếm', 'rare'],
            ['Image_btn_5', 'Điều Trả', 'hero'],
            ['Image_btn_6', 'Triệu Hồi', 'summon'],
            ['Image_btn_7', 'Đấu Trường', 'arena'],
            ['Image_btn_8', 'Guild', 'contrib'],
            ['Image_btn_9', 'Xu Bang', 'guild'],
            ['Image_btn_10', 'Tầm Bảo', 'lucky'],
            ['Image_btn_11', 'Tấn Công', 'boss'],
            ['Image_btn_12', 'Xeno', 'xeno'],
            ['Image_btn_13', 'Võ Đạo', 'sever'],
            ['Image_btn_14', 'Bậc', 'rank'],
            ['Image_btn_15', 'Bàn Cờ', 'chess'],
            ['Image_btn_16', 'Quyết Đấu', 'duel'],
            ['Image_btn_17', 'Suton', 'ocean'],
            ['Image_btn_18', 'SAO', 'sao'],
        ];
        tabDefs.forEach(([n, label, key], idx) => {
            const b = ui.el(n);
            if (!b) return;
            b.classList.remove('hvu-hide');
            b.style.width = '80px';
            b.style.left = `${4 + idx * 83}px`;
            b.style.backgroundImage = `url('${uiTex(key === tab ? 'ui_shopcentre_4.png' : 'ui_shopcentre_5.png')}')`;
            b.style.cursor = 'pointer';
            b.classList.add('hvu-clickable');
            b.style.pointerEvents = 'auto';
            b.setAttribute('role', 'button');
            const t = b.querySelector('[data-n="Text_btn"]');
            if (t) {
                t.textContent = label;
                t.style.width = '80px';
                t.style.left = '0px';
                t.style.justifyContent = 'center';
                t.style.color = key === tab ? '#4a2204' : '#f7edd4';
                t.style.textShadow = key === tab ? '0 1px 0 rgba(255,255,255,.6)' : '0 1px 3px #000';
                t.style.fontWeight = '800';
                t.style.fontSize = '13px';
            }
            b.onclick = async (ev) => {
                ev.stopPropagation();
                tab = key;
                if (LAZY_SHOPS[key] && !lazy[key]) await loadLazy(key);
                draw();
            };
        });
        if (strip && !strip.dataset.scroll) { // 17 thẻ: dải thẻ cuộn ngang, luôn thấy thẻ đang chọn
            strip.dataset.scroll = '1';
            Object.assign(strip.style, { left: '48px', width: '628px', overflowX: 'auto', overflowY: 'hidden', scrollbarWidth: 'none', pointerEvents: 'auto' });
            strip.addEventListener('wheel', (e) => { strip.scrollLeft += e.deltaY || e.deltaX; }, { passive: true });
        }
        if (strip) strip.scrollLeft = Math.max(0, tabDefs.findIndex(t => t[2] === tab) * 83 - 270);

        const origView = LAZY_SHOPS[tab] ? lazy[tab] : tab === 'spirit' ? spiritShop
            : (tab === 'hero' ? heroShop
                : (tab === 'summon' ? summonShop
                    : (tab === 'lucky' ? luckyShop
                        : (tab === 'boss' ? bossShop
                            : (tab === 'arena' && arenaShop?.goods?.length ? arenaShop : null)))));
        const currencyLabelOf = (itemId, fallback = '') => ({
            8001: 'Vàng',
            8002: 'KC',
            8015: 'Xu Hồn',
            8017: 'Điểm TB',
            8009: 'Danh Vọng',
            8037: 'Điểm TC',
            1009: 'Lệnh Xuyên Không',
            8020: 'Thẻ Anh Hùng',
            8036: 'Điểm VĐ',
            8011: 'Huy Chương',
            8010: 'HC Xeno',
            1120: 'Điểm BC',
            1118: 'Điểm QĐ',
            8048: 'Điểm Suton',
            1198: 'Xu SAO',
            8007: 'Cống Hiến',
        }[Number(itemId)] || fallback || 'Xu');

        const store = (updated) => {
            if (LAZY_SHOPS[tab]) lazy[tab] = updated;
            else if (tab === 'spirit') spiritShop = updated;
            else if (tab === 'hero') heroShop = updated;
            else if (tab === 'summon') summonShop = updated;
            else if (tab === 'arena') arenaShop = updated;
            else if (tab === 'lucky') luckyShop = updated;
            else if (tab === 'boss') bossShop = updated;
        };
        const dailyRefresh = tab === 'daily' && dailyShop
            ? { used: dailyShop.refreshesUsedToday || 0, limit: dailyShop.maxDailyRefreshes || 0, cost: (dailyShop.freeRefreshTokens || 0) > 0 ? 0 : (dailyShop.paidRefreshGems || 20) } : null;
        const guildRefresh = tab === 'guild' && guildData?.inGuild
            ? { used: guildData.shopRefreshesToday, limit: guildData.shopRefreshLimit, cost: guildData.shopRefreshCost } : null;
        paintShopRefresh(ui, dailyRefresh || (origView?.canRefresh ? { used: origView.refreshesToday, limit: origView.refreshLimit, cost: origView.refreshCostAmount } : guildRefresh), async () => {
            if (tab === 'daily') {
                await GameApi.refreshShop();
                await refreshState();
                dailyShop = await GameApi.getShop().catch(() => dailyShop);
            } else if (origView) {
                store(await GameApi.refreshOriginalShop(origView.shopId));
            } else {
                guildData = await GameApi.refreshGuildShop();
            }
            draw();
        });

        const isDaily = tab === 'daily';
        const isArena = tab === 'arena';
        const isGuild = tab === 'guild';
        const prof = state.data?.profile || {};
        const balance = origView
            ? (tab === 'arena'
                ? (arenaData?.reputationOwned ?? origView.currencyBalance ?? 0)
                : (tab === 'hero'
                    ? origView.playerSoulCoins
                    : (origView.currencyBalance ?? origView.playerGems)))
            : (isArena ? (arenaData?.reputationOwned || 0) : (guildData?.guildCoins || 0));
        const unit = tab === 'arena'
            ? 'Danh Vọng'
            : (origView
                ? (tab === 'hero' ? 'Xu Hồn' : tab === 'summon' ? 'Lệnh Xuyên Không' : tab === 'lucky' ? 'Điểm TB' : tab === 'boss' ? 'Điểm TC' : currencyLabelOf(origView.currencyItemId, 'Kim Cương'))
                : 'Xu Bang');
        const balText = isDaily
            ? `${fmtCompact(prof.gold)} Vàng · ${fmtCompact(prof.gems)} KC`
            : `${fmtCompact(balance)} ${unit}`;
        ui.text('Text_cost_coin_1', balText);
        let balPill = ui.root.querySelector('.cl-sc-bal');
        if (!balPill) {
            balPill = document.createElement('div');
            balPill.className = 'hvu hvu-text cl-sc-bal';
            balPill.style.cssText = 'left:410px;bottom:1028px;width:256px;height:36px;justify-content:center;border-radius:14px;'
                + 'background:rgba(16,12,28,.82);border:1px solid #d4af5a;color:#ffe873;font-size:17px;z-index:10;white-space:nowrap';
            ui.root.appendChild(balPill);
        }
        balPill.textContent = balText;

        const list = ui.el('ListView_shop_integral');
        if (!list) return;
        list.innerHTML = '';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';

        if (!loaded) {
            const loading = document.createElement('div');
            loading.className = 'hvu hvu-text';
            loading.style.cssText = 'position:relative;width:620px;height:120px;justify-content:center;align-items:center;font-size:22px;color:#ffe7a8';
            loading.textContent = 'Đang tải cửa hàng...';
            list.appendChild(loading);
            return;
        }
        if (isDaily) {
            const offers = dailyShop?.generalOffers || [];
            if (!offers.length) {
                const empty = document.createElement('div');
                empty.className = 'hvu hvu-text';
                empty.style.cssText = 'position:relative;width:620px;height:120px;justify-content:center;align-items:center;font-size:22px;color:#ffe7a8';
                empty.textContent = 'Tiệm Ngày đang trống.';
                list.appendChild(empty);
                return;
            }
            for (let i = 0; i < offers.length; i += 3) {
                const row = ui.clone('Panel_layers');
                [1, 2, 3].forEach((n, j) => {
                    const o = offers[i + j];
                    const cell = row.el(`Panel_shop_item_${n}`);
                    if (!o) { row.hide(cell); return; }
                    const q = (x) => cell.querySelector(`[data-n="${x}"]`);
                    ['Image_grasp', 'Image_exclusive', 'Text_purchase'].forEach(x => { const e = q(x); if (e) e.classList.add('hvu-hide'); });
                    const off = q('Image_off');
                    if (off) off.classList.toggle('hvu-hide', !(o.discountPct > 0));
                    const offT = q('Text_off');
                    if (offT && o.discountPct > 0) offT.textContent = `-${o.discountPct}%`;
                    const sold = q('Image_soldout');
                    if (sold) sold.classList.toggle('hvu-hide', !o.purchased);
                    const key = packItemKey(o.code) || emojiIconKey(o.icon);
                    const icon = key ? packIcon(key, 100) : null;
                    const html = icon || `<div style="font-size:64px;line-height:100px;text-align:center">${escapeHtml(o.icon || '🎁')}</div>`;
                    mountItem(q('Panel_item'), itemCell({ iconHtml: html, quality: o.discountPct > 0 ? 5 : 4 }));
                    const nm = q('Text_item_name');
                    if (nm) {
                        nm.textContent = o.name;
                        nm.style.display = 'block';
                        Object.assign(nm.style, { left: '-10px', bottom: '3px', height: '24px', lineHeight: '24px', width: '160px', maxWidth: '160px', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis', textAlign: 'center', fontSize: '16px', color: '#fff' });
                    }
                    const curKey = String(o.currency || '').toUpperCase();
                    const curIcon = curKey.includes('GOLD') || curKey.includes('VÀNG') ? '/classic-game/res/icon/Item/item_8001.png'
                        : curKey.includes('SOUL') || curKey.includes('HỒN') ? '/classic-game/res/icon/Item/item_8015.png'
                            : '/classic-game/res/icon/Item/item_8002.png';
                    const priceIconEl = q('Image_item_icon') || q('Image_cost_coin');
                    if (priceIconEl) {
                        priceIconEl.style.backgroundImage = `url('${curIcon}')`;
                        priceIconEl.style.backgroundSize = 'contain';
                        priceIconEl.innerHTML = '';
                    }
                    const cost = q('Text_cost_num');
                    if (cost) { cost.textContent = fmtCompact(o.price); cost.style.color = '#fff'; cost.style.fontSize = '15px'; }
                    cell.classList.add('hvu-clickable');
                    cell.style.pointerEvents = 'auto';
                    cell.style.cursor = o.purchased ? 'default' : 'pointer';
                    cell.onclick = async (ev) => {
                        ev.stopPropagation();
                        if (o.purchased) { showToast('Đã mua.'); return; }
                        const curBal = curKey.includes('GOLD') || curKey.includes('VÀNG') ? prof.gold
                            : curKey.includes('GEM') || curKey.includes('KIM') ? prof.gems
                                : curKey.includes('SOUL') || curKey.includes('HỒN') ? prof.soulCoins : null;
                        const qty = await openShopBuyModal({
                            itemCellOpts: { iconHtml: html, quality: o.discountPct > 0 ? 5 : 4 },
                            name: o.name,
                            currencyIcon: curIcon,
                            currencyName: String(o.currency || ''),
                            unitPrice: o.price,
                            balance: curBal,
                            maxQty: 1,
                            confirmLabel: 'Mua',
                        });
                        if (!qty) return;
                        withActionLock(async () => {
                            try {
                                const r = await GameApi.buyShopOffer(o.code);
                                showToast(r?.message || `Đã mua ${o.name}`);
                                await refreshState();
                                await load();
                                await showRewardPopup(r, {
                                    title: 'MUA HÀNG THÀNH CÔNG',
                                    fallbackItems: [{ name: o.name, iconHtml: html, quality: o.discountPct > 0 ? 5 : 4, count: 1, desc: o.description }],
                                });
                            } catch (e) { showToast(e.message || 'Không mua được', true); }
                        });
                    };
                });
                list.appendChild(row.root);
            }
            return;
        }
        if (origView) {
            const goods = origView.goods || [];
            if (!goods.length) {
                const empty = document.createElement('div');
                empty.className = 'hvu hvu-text';
                empty.style.cssText = 'position:relative;width:620px;height:120px;justify-content:center;align-items:center;font-size:22px;color:#ffe7a8';
                empty.textContent = 'Cửa hàng đang trống.';
                list.appendChild(empty);
                return;
            }
            for (let i = 0; i < goods.length; i += 3) {
                const row = ui.clone('Panel_layers');
                [1, 2, 3].forEach((n, j) => {
                    const g = goods[i + j];
                    const cell = row.el(`Panel_shop_item_${n}`);
                    if (!g) { row.hide(cell); return; }
                    const q = (x) => cell.querySelector(`[data-n="${x}"]`);
                    ['Image_grasp', 'Image_exclusive', 'Image_off'].forEach(x => { const e = q(x); if (e) e.classList.add('hvu-hide'); });
                    const purchEl = q('Text_purchase');
                    const remaining = g.buyLimit > 0 ? Math.max(0, g.buyLimit - (g.boughtCount || 0)) : 99;
                    if (purchEl) {
                        const showLimit = g.buyLimit > 0;
                        purchEl.classList.toggle('hvu-hide', !showLimit);
                        if (showLimit) {
                            purchEl.textContent = g.starUnlocked === false ? `Cần ${g.buyStarMin} sao` : `Còn ${remaining}/${g.buyLimit}`;
                            purchEl.style.fontSize = '13px';
                            purchEl.style.color = remaining > 0 ? '#fde68a' : '#f87171';
                            purchEl.style.whiteSpace = 'nowrap';
                        }
                    }
                    const sold = q('Image_soldout');
                    if (sold) sold.classList.toggle('hvu-hide', !g.soldOut);
                    const iconId = Number(g.icon || g.itemId || 0);
                    const isHeroShard = Number(g.itemId || 0) >= 1610000;
                    const isHeroIcon = isHeroShard || (iconId >= 100000 && iconId <= 999999 && Number(g.itemId || 0) !== 1600046 && Number(g.itemId || 0) !== 1600056);
                    const iconUrl = isHeroIcon
                        ? `/classic-game/res/icon/HeroHead/herohead_${iconId}.png`
                        : `/classic-game/res/icon/Item/item_${iconId}.png`;
                    const cellEl = itemCell({ icon: iconUrl, quality: Math.max(2, Math.min(6, g.quality || 3)), count: g.num });
                    if (isHeroShard) {
                        const shTag = document.createElement('div');
                        shTag.style.cssText = 'position:absolute;top:2px;left:2px;padding:1px 5px;border-radius:5px;background:rgba(124,45,18,.92);border:1px solid #fbbf24;color:#fef08a;font:700 11px/1.2 HVBV-UTM,sans-serif;pointer-events:none;z-index:5';
                        shTag.textContent = 'Mảnh';
                        cellEl.appendChild(shTag);
                    }
                    mountItem(q('Panel_item'), cellEl);
                    const nm = q('Text_item_name');
                    if (nm) {
                        nm.textContent = g.itemName;
                        nm.style.display = 'block';
                        // CSB để cao 0 nên tên bị cắt mất: trả lại chiều cao và canh giữa bảng giá
                        Object.assign(nm.style, { left: '-10px', bottom: '3px', height: '24px', lineHeight: '24px' });
                        nm.style.width = '160px';
                        nm.style.maxWidth = '160px';
                        nm.style.whiteSpace = 'nowrap';
                        nm.style.overflow = 'hidden';
                        nm.style.textOverflow = 'ellipsis';
                        nm.style.textAlign = 'center';
                        nm.style.fontSize = '16px';
                        nm.style.color = '#fff';
                    }
                    const priceIconEl = q('Image_item_icon') || q('Image_cost_coin');
                    if (priceIconEl) {
                        priceIconEl.style.backgroundImage = `url('/classic-game/res/icon/Item/item_${g.priceItemId || 8002}.png')`;
                        priceIconEl.style.backgroundSize = 'contain';
                        priceIconEl.innerHTML = '';
                    }
                    const cost = q('Text_cost_num');
                    const curLbl = currencyLabelOf(g.priceItemId, g.priceItemName);
                    if (cost) { cost.textContent = `${fmtCompact(g.priceAmount)} ${curLbl}`; cost.style.color = '#fff'; cost.style.fontSize = '15px'; }
                    cell.classList.add('hvu-clickable');
                    cell.style.pointerEvents = 'auto';
                    cell.style.cursor = g.soldOut ? 'default' : 'pointer';
                    cell.onclick = async (ev) => {
                        ev.stopPropagation();
                        if (g.soldOut) { showToast('Mặt hàng này đã hết lượt mua.'); return; }
                        const curIcon = `/classic-game/res/icon/Item/item_${g.priceItemId || 8002}.png`;
                        const itemBal = g.priceItemId === 8001 ? origView.playerGold
                            : g.priceItemId === 8002 ? origView.playerGems
                                : g.priceItemId === 8015 ? origView.playerSoulCoins
                                    : origView.currencyBalance;
                        const qty = await openShopBuyModal({
                            itemCellOpts: { icon: iconUrl, quality: Math.max(2, Math.min(6, g.quality || 3)), count: g.num },
                            name: `${g.itemName}${g.num > 1 ? ` ×${g.num}` : ''}`,
                            currencyIcon: curIcon,
                            currencyName: curLbl,
                            unitPrice: g.priceAmount,
                            balance: itemBal,
                            maxQty: Math.max(1, remaining),
                            confirmLabel: 'Mua ngay',
                        });
                        if (!qty) return;
                        withActionLock(async () => {
                            try {
                                const r = await GameApi.buyOriginalShopGoods(origView.shopId, g.goodsId, qty);
                                showToast(r?.message || `Đã mua ${g.itemName}!`);
                                await refreshState();
                                await load();
                                await showRewardPopup(r, {
                                    title: 'MUA HÀNG THÀNH CÔNG',
                                    fallbackItems: [{ itemId: g.itemId, name: g.itemName, icon: iconUrl, quality: g.quality || 3, count: Number(g.num || 1) * qty }],
                                });
                            } catch (e) { showToast(e.message || 'Không mua được vật phẩm', true); }
                        });
                    };
                });
                list.appendChild(row.root);
            }
            return;
        }

        const offers = isArena ? (arenaData?.shopOffers || []) : (isGuild && guildData?.inGuild ? (guildData.shopOffers || []) : []);

        if (!offers.length) {
            const empty = document.createElement('div');
            empty.className = 'hvu hvu-text';
            empty.style.cssText = 'position:relative;width:620px;height:120px;justify-content:center;align-items:center;font-size:22px;color:#ffe7a8';
            empty.textContent = isArena ? 'Chưa có vật phẩm trong Tiệm Đấu Trường.' : 'Hãy gia nhập Bang Hội để mở Tiệm Bang.';
            list.appendChild(empty);
            return;
        }

        for (let i = 0; i < offers.length; i += 3) {
            const row = ui.clone('Panel_layers');
            [1, 2, 3].forEach((n, j) => {
                const o = offers[i + j];
                const cell = row.el(`Panel_shop_item_${n}`);
                if (!o) { row.hide(cell); return; }
                const q = (x) => cell.querySelector(`[data-n="${x}"]`);
                ['Image_grasp', 'Image_exclusive', 'Image_off', 'Text_purchase'].forEach(x => { const e = q(x); if (e) e.classList.add('hvu-hide'); });
                const sold = q('Image_soldout');
                if (sold) sold.classList.toggle('hvu-hide', !o.purchased);
                const key = emojiIconKey(o.icon);
                const imgHtml = key ? packIcon(key, 88) : null;
                mountItem(q('Panel_item'), itemCell({
                    iconHtml: imgHtml || `<div style="display:flex;align-items:center;justify-content:center;width:100%;height:100%;font-size:44px">${escapeHtml(o.icon || '🎁')}</div>`,
                    quality: 4
                }));
                const nm = q('Text_item_name');
                if (nm) {
                    nm.textContent = o.name;
                    nm.style.display = 'block';
                    nm.style.width = '164px';
                    nm.style.maxWidth = '164px';
                    nm.style.whiteSpace = 'nowrap';
                    nm.style.overflow = 'hidden';
                    nm.style.textOverflow = 'ellipsis';
                    nm.style.textAlign = 'center';
                    nm.style.fontSize = '16px';
                    nm.style.color = '#fff';
                }
                const priceIconEl = q('Image_item_icon') || q('Image_cost_coin');
                if (priceIconEl) {
                    const cid = isArena ? 8008 : 8007;
                    priceIconEl.style.backgroundImage = `url('/classic-game/res/icon/Item/item_${cid}.png')`;
                    priceIconEl.style.backgroundSize = 'contain';
                    priceIconEl.innerHTML = '';
                }
                const cost = q('Text_cost_num');
                if (cost) { cost.textContent = `${fmtCompact(o.price)} ${unit}`; cost.style.color = balance >= o.price ? '#fff' : '#ff6b6b'; }
                cell.classList.add('hvu-clickable');
                cell.style.pointerEvents = 'auto';
                cell.style.cursor = o.purchased ? 'default' : 'pointer';
                cell.onclick = async (ev) => {
                    ev.stopPropagation();
                    if (o.purchased) { showToast('Vật phẩm này đã mua hôm nay.'); return; }
                    if (balance < o.price) { showToast(`Không đủ ${unit}.`, true); return; }
                    const qty = await openShopBuyModal({
                        itemCellOpts: {
                            iconHtml: imgHtml || `<div style="display:flex;align-items:center;justify-content:center;width:100%;height:100%;font-size:44px">${escapeHtml(o.icon || '🎁')}</div>`,
                            quality: 4,
                        },
                        name: o.name,
                        currencyIcon: isArena ? '/classic-game/res/icon/Item/item_8008.png' : '/classic-game/res/icon/Item/item_8007.png',
                        currencyName: unit,
                        unitPrice: o.price,
                        balance,
                        maxQty: 1,
                        confirmLabel: 'Đổi ngay',
                    });
                    if (!qty) return;
                    withActionLock(async () => {
                        try {
                            const r = isArena ? await GameApi.buyArenaShopOffer(o.code) : await GameApi.buyGuildShopOffer(o.code);
                            showToast(r?.message || `Đã đổi ${o.name}`);
                            await refreshState();
                            await load();
                            await showRewardPopup(r, {
                                title: 'ĐỔI QUÀ THÀNH CÔNG',
                                fallbackItems: [{ name: o.name, iconHtml: imgHtml || '', quality: 4, count: 1, desc: o.description }],
                            });
                        } catch (e) { showToast(e.message || 'Không thể đổi vật phẩm', true); }
                    });
                };
            });
            list.appendChild(row.root);
        }
    }

    draw();
    await load();
    return ui;
}
