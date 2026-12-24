// Classic — C13 (Huy Hiệu Thợ Săn UIActivityHunter + UIActivityHunterUp & Chiến Lệnh UIActivityFund)
// và C11 (Quà Đăng Nhập 8 Ngày UIActivityEight) nối 100% /api/original/activity/**.

import { itemCell, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { goToSource } from './get-away.js';
import { escapeHtml, fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';
import { openComicConfirmModal, openRewardModal, openRuleModal } from '../core/confirm.js';

const ITEM_ICON = '/classic-game/res/icon/Item/item_';
const HERO_HEAD = '/classic-game/res/icon/HeroHead/herohead_';
const HUNTER_ICON = '/classic-game/res/icon/UIActivityHunter/';
const ACT_ICON = '/classic-game/res/icon/UIActivity/';
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
const rwText = (items) => (items || []).map(x => `${x.name} ×${fmt(x.count)}`).join(' • ') || '';

const WAR_PASS_RULES = {
    title: 'Luật Chiến Lệnh',
    sections: [
        {
            heading: 'Chiến Lệnh Anh Linh (Luật 59)',
            lines: [
                '1. Thời gian sự kiện, người chơi có thể hoàn thành nhiệm vụ nhận điểm EXP, từ đó tăng cấp Chiến Lệnh, khi đạt cấp nhất định có thể nhận thưởng.',
                '2. Cấp Chiến Lệnh có 2 loại thưởng tương ứng là "Thường (Anh Hùng)" và "Cao Cấp (Vương Hầu)". Người chơi mở Chiến Lệnh Cao Cấp mới được nhận thưởng Cao Cấp.',
                '3. Trong thời gian mở sự kiện người chơi có thể mở khóa Chiến Lệnh Cao Cấp bất cứ lúc nào và nhận toàn bộ thưởng Cao Cấp các bậc trước đó.'
            ]
        },
        {
            heading: 'Chiến Lệnh Chính Tuyến / Leo Tháp / Lệnh Bài Hades (Luật 55)',
            lines: [
                '1. Đạt yêu cầu vượt ải Chính tuyến, tầng Tháp Vô Tận hoặc tầng Cung Hades có thể nhận thưởng mốc tương ứng.',
                '2. Mỗi tuyến Chiến Lệnh gồm phần thưởng Thường (miễn phí) và Cao Cấp (mở khóa bằng Kim Cương để nhận trọn gói thưởng tích lũy).'
            ]
        }
    ]
};

function notifyActivityRefresh() {
    window.dispatchEvent(new Event('hvbv:refresh-activity-dot'));
    window.dispatchEvent(new Event('hvbv:refresh-mission-dot'));
}

function showGrantedRewards(title, subtitle, rewards) {
    if (!rewards || !rewards.length) return;
    openRewardModal({
        title: title || 'NHẬN THƯỞNG',
        subtitle: subtitle || '',
        items: rewards.map(r => ({
            icon: itemIconUrl(r),
            name: r.name,
            quality: r.quality || 3,
            count: r.count
        }))
    });
}

function jumpTargetForHunter(mission) {
    const j = Number(mission?.jumpId || 0);
    const t = Number(mission?.type || 0);
    const mode = { 13: 'maze', 22: 'trial', 51: 'temple', 165: 'exped', 257: 'hunter' }[j];
    if (mode) return mode;
    if (j === 2 || t === 46) return 'tower';
    if (j === 12 || t === 115) return 'magic';
    if (j === 16 || t === 14 || t === 18 || t === 89) return 'heroes';
    if (j === 18 || t === 114) return 'gold';
    if (j === 21 || t === 57 || t === 106) return 'shop';
    if (j === 35 || t === 80) return 'friends';
    if (j === 37 || t === 108) return 'tasks';
    if (j === 47 || t === 107) return 'adventure';
    if (j === 74 || t === 104) return 'chat';
    if (t === 9) return 'risks';
    return 'hook';
}

function itemIconUrl(it) {
    const icon = Number(it?.icon || it?.itemId || 0);
    const itemId = Number(it?.itemId || 0);
    // Mảnh anh hùng cụ thể (vd 1631514 Mảnh Asuna có icon 6 chữ số 315141) dùng HeroHead chuẩn G_ItemAll:icon
    if (itemId >= 1610000 && icon >= 100000 && icon < 1000000) {
        return `${HERO_HEAD}${icon}.png`;
    }
    return `${ITEM_ICON}${icon}.png`;
}

// =====================================================================
// 1. Huy Hiệu Thợ Săn — UIActivityHunter.json + UIActivityHunterUp.json
//    (TAB_MainQuest 1..32 + TAB_MainQuestAdv 125 nhiệm vụ)
// =====================================================================
export async function openHunterLicense() {
    let data = await GameApi.getOriginalActivity();
    const ui = await openHvbvScreen('UIActivityHunter', { touchClose: true });
    ['Panel_daily', 'Panel_listview', 'Panel_reward', 'Panel_end', 'Image_load'].forEach(n => ui.hide(n));

    function render() {
        const h = data?.hunter;
        if (!h) return;

        // Đầu avatar mốc Thợ Săn giống UIActivityHunter.lua:21-38 (TAB_RoleHead 104/105/106)
        const headId = h.level < 11 ? 104 : (h.level < 21 ? 105 : 106);
        const headStar = h.level < 11 ? 1 : (h.level < 21 ? 2 : 3);
        const unlockedHeads = data?.unlockedHunterHeads || [];
        const headUnlocked = unlockedHeads.includes(headId);
        const headTxt = ui.text('Text_head', headUnlocked ? `${headStar}★ đã mở` : `${headStar}★ mở avatar`);
        if (headTxt) {
            headTxt.style.fontSize = '17px';
            headTxt.style.color = '#ffe873';
            headTxt.style.textShadow = '0 1px 3px #000';
            headTxt.style.whiteSpace = 'nowrap';
        }
        const imgHead = ui.el('Image_head');
        if (imgHead) {
            imgHead.style.backgroundImage = `url('${HERO_HEAD}${headId}.png')`;
            imgHead.style.backgroundSize = 'cover';
            imgHead.style.borderRadius = '12px';
        }

        // Huy hiệu cấp Thợ Săn (activityhunter_1..4.png)
        const stage = Math.max(1, Math.min(4, Number(h.badgeStage || 1)));
        const imgLv = ui.el('Image_level');
        if (imgLv) {
            imgLv.style.backgroundImage = `url('${HUNTER_ICON}activityhunter_${stage}.png')`;
            imgLv.style.backgroundSize = 'contain';
            imgLv.style.backgroundPosition = 'center';
            imgLv.style.backgroundRepeat = 'no-repeat';
        }
        const txtLv = ui.text('Text_level', h.title || `Bậc ${h.level}`);
        if (txtLv) {
            txtLv.style.left = '250px';
            txtLv.style.width = '240px';
            txtLv.style.justifyContent = 'center';
            txtLv.style.fontSize = '18px';
            txtLv.style.color = '#fff6d6';
            txtLv.style.textShadow = '0 1px 3px #000';
            txtLv.style.whiteSpace = 'nowrap';
        }

        // Nút Tăng cấp Huy Hiệu (Button_up)
        const btnUp = ui.el('Button_up');
        if (btnUp) {
            btnUp.classList.toggle('hvu-disabled', !h.canLevelUp);
            const tUp = ui.text('Text_up', h.graduated ? 'Đã tốt nghiệp' : (h.canLevelUp ? 'Tăng cấp!' : `Tiến độ ${h.completedMissions}/${h.totalMissions}`));
            if (tUp) {
                tUp.style.left = '0px';
                tUp.style.width = '163px';
                tUp.style.justifyContent = 'center';
                tUp.style.fontSize = '17px';
                tUp.style.color = '#4a2204';
                tUp.style.whiteSpace = 'nowrap';
            }
            btnUp.onclick = (ev) => {
                ev.stopPropagation();
                if (h.graduated) { showToast('Bạn đã tốt nghiệp Huy Hiệu Thợ Săn cấp tối đa!'); return; }
                if (!h.canLevelUp) {
                    showToast(`Hãy hoàn thành và nhận đủ ${h.totalMissions} nhiệm vụ bậc hiện tại (${h.completedMissions}/${h.totalMissions}).`, true);
                    return;
                }
                const oldStage = stage;
                const oldTitle = h.title;
                withActionLock(async () => {
                    try {
                        const res = await GameApi.levelUpOriginalHunter();
                        data = res.overview;
                        render();
                        showToast(`${res.message}${res.rewards?.length ? ' • ' + rwText(res.rewards) : ''}`);
                        await refreshState();
                        notifyActivityRefresh();
                        await openHunterLevelUpPopup(oldStage, oldTitle, data?.hunter, res.rewards);
                    } catch (e) { showToast(e.message || 'Không thể tăng cấp Huy Hiệu.', true); }
                });
            };
        }

        // Dải ngang phần thưởng 31 bậc Huy Hiệu (ListView_reward_list)
        const rList = ui.el('ListView_reward_list');
        if (rList) {
            rList.innerHTML = '';
            rList.style.display = 'flex';
            rList.style.flexDirection = 'row';
            rList.style.flexWrap = 'nowrap';
            rList.style.alignItems = 'center';
            rList.style.gap = '10px';
            rList.style.padding = '8px 6px';
            rList.style.overflowX = 'auto';
            rList.style.overflowY = 'hidden';

            let currentCard = null;
            for (const t of (h.tiers || [])) {
                const card = document.createElement('div');
                card.style.cssText = `flex:0 0 96px;height:122px;border-radius:10px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:4px;padding:4px;box-sizing:border-box;`
                    + `background:${t.current ? '#fff3c4' : t.unlocked ? '#e7f7ea' : '#f4ead8'};`
                    + `border:2px solid ${t.current ? '#d97706' : t.unlocked ? '#16a34a' : '#c9a66b'};position:relative`;
                const rw = (t.levelUpRewards || [])[0];
                if (rw) {
                    const cell = itemCell({ icon: itemIconUrl(rw), quality: rw.quality || 3, count: fmtCompact(rw.count), size: 68 });
                    cell.style.position = 'relative';
                    cell.title = `${t.title}: ${rw.name} ×${fmt(rw.count)}`;
                    card.appendChild(cell);
                }
                const lbl = document.createElement('div');
                lbl.style.cssText = `font:800 13px system-ui;color:${t.current ? '#b45309' : t.unlocked ? '#15803d' : '#5c3c18'};white-space:nowrap`;
                lbl.textContent = t.unlocked ? `Bậc ${t.id} ✓` : `Bậc ${t.id}`;
                card.appendChild(lbl);
                rList.appendChild(card);
                if (t.current) currentCard = card;
            }
            if (currentCard) {
                requestAnimationFrame(() => {
                    rList.scrollLeft = Math.max(0, currentCard.offsetLeft - 180);
                });
            }
        }

        // Danh sách nhiệm vụ bậc hiện tại (ListView_daily_list)
        const dList = ui.el('ListView_daily_list');
        if (dList) {
            dList.innerHTML = '';
            dList.style.display = 'flex';
            dList.style.flexDirection = 'column';
            dList.style.flexWrap = 'nowrap';
            dList.style.gap = '10px';
            dList.style.padding = '8px 4px';
            dList.style.overflowY = 'auto';

            if (h.graduated) {
                dList.innerHTML = '<div style="padding:36px 20px;text-align:center;font:900 22px HVBV-UTM,sans-serif;color:#15803d">Chúc mừng bạn đã hoàn thành toàn bộ 31 bậc Huy Hiệu Thợ Săn!</div>';
                return;
            }

            for (const m of (h.currentMissions || [])) {
                const canClaim = m.completed && !m.claimed;
                const row = document.createElement('div');
                row.style.cssText = `flex:0 0 auto;display:flex;align-items:center;gap:12px;padding:10px 12px;border-radius:12px;`
                    + `background:${canClaim ? '#fff4d4' : '#f7efe0'};border:2px solid ${canClaim ? '#d97706' : '#c9a66b'};pointer-events:auto`;

                const rw = (m.rewards || [])[0];
                const iconWrap = document.createElement('div');
                iconWrap.style.cssText = 'flex:0 0 64px;height:64px;position:relative';
                if (rw) {
                    const ic = itemCell({ icon: itemIconUrl(rw), quality: rw.quality || 3, count: fmtCompact(rw.count), size: 64 });
                    ic.style.position = 'relative';
                    ic.title = `${rw.name} ×${fmt(rw.count)}`;
                    iconWrap.appendChild(ic);
                }

                const pct = Math.min(100, Math.round((m.progress * 100) / Math.max(1, m.target)));
                const info = document.createElement('div');
                info.style.cssText = 'flex:1;min-width:0';
                info.innerHTML = `<div style="font:800 17px HVBV-UTM,sans-serif;color:#4a280a;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${escapeHtml(m.name)}</div>`
                    + `<div style="margin-top:6px;height:18px;border-radius:9px;background:#3a2718;overflow:hidden;position:relative">`
                    + `<div style="width:${pct}%;height:100%;background:linear-gradient(90deg,#f59e0b,#22c55e)"></div>`
                    + `<div style="position:absolute;inset:0;display:flex;align-items:center;justify-content:center;font:800 13px system-ui;color:#fff;text-shadow:0 1px 2px #000">${fmt(m.progress)} / ${fmt(m.target)}</div>`
                    + `</div>`;

                const btn = document.createElement('button');
                btn.type = 'button';
                const canJump = !m.completed && !m.claimed;
                btn.disabled = m.claimed;
                btn.style.cssText = `flex:0 0 auto;padding:9px 16px;border-radius:9px;border:none;font:800 16px HVBV-UTM,sans-serif;cursor:${(canClaim || canJump) ? 'pointer' : 'default'};`
                    + `background:${m.claimed ? '#4b5563' : canClaim ? '#16a34a' : '#d97706'};color:#fff;white-space:nowrap`;
                btn.textContent = m.claimed ? 'Đã nhận' : canClaim ? 'Nhận' : 'Đi ngay';
                btn.onclick = (ev) => {
                    ev.stopPropagation();
                    if (m.claimed) return;
                    if (canJump) {
                        const target = jumpTargetForHunter(m);
                        ui.close();
                        goToSource(target);
                        return;
                    }
                    withActionLock(async () => {
                        try {
                            const res = await GameApi.claimOriginalHunterMission(m.id);
                            data = res.overview;
                            render();
                            showToast(res.message);
                            showGrantedRewards('NHIỆM VỤ THỢ SĂN', m.name, res.rewards);
                            await refreshState();
                            notifyActivityRefresh();
                        } catch (e) { showToast(e.message || 'Không thể nhận thưởng nhiệm vụ.', true); }
                    });
                };

                row.append(iconWrap, info, btn);
                dList.appendChild(row);
            }
        }
    }

    render();
    return ui;
}

async function openHunterLevelUpPopup(oldStage, oldTitle, newHunter, rewards) {
    const ui = await openHvbvScreen('UIActivityHunterUp', { touchClose: true });
    ui.hide('Panel_goods');
    ui.text('Text_des', 'Chúc mừng thăng cấp Huy Hiệu Thợ Săn!');
    const img1 = ui.el('Image_level_1');
    if (img1) {
        img1.style.backgroundImage = `url('${HUNTER_ICON}activityhunter_${oldStage}.png')`;
        img1.style.backgroundSize = 'contain';
        img1.style.backgroundRepeat = 'no-repeat';
        const t1 = img1.querySelector('[data-n="Text_level"]');
        if (t1) t1.textContent = oldTitle || '';
    }
    const newStage = Math.max(1, Math.min(4, Number(newHunter?.badgeStage || oldStage)));
    const img2 = ui.el('Image_level_2');
    if (img2) {
        img2.style.backgroundImage = `url('${HUNTER_ICON}activityhunter_${newStage}.png')`;
        img2.style.backgroundSize = 'contain';
        img2.style.backgroundRepeat = 'no-repeat';
        const t2 = img2.querySelector('[data-n="Text_level"]');
        if (t2) t2.textContent = newHunter?.title || '';
    }
    const list = ui.el('ListView_reward');
    if (list) {
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.justifyContent = 'center';
        list.style.alignItems = 'center';
        list.style.gap = '14px';
        for (const r of (rewards || [])) {
            const c = itemCell({ icon: itemIconUrl(r), quality: r.quality || 4, count: fmtCompact(r.count), size: 88 });
            c.style.position = 'relative';
            c.title = `${r.name} ×${fmt(r.count)}`;
            list.appendChild(c);
        }
    }
    return ui;
}

// =====================================================================
// 2. Quà Đăng Nhập 8 Ngày — UIActivityEight.json (TAB_ActivityEightdays)
// =====================================================================
export async function openEightDays() {
    let data = await GameApi.getOriginalActivity();
    const ui = await openHvbvScreen('UIActivityEight', { touchClose: true });
    ['Panel_goods', 'Panel_hero', 'Image_days_hero', 'Text_type', 'Button_details'].forEach(n => ui.hide(n));

    // Tiêu đề sự kiện Quà 8 Ngày rõ nét trên dải Image_3 + banner giới thiệu Asuna 5★ & Rem 5★
    ui.all('Image_title').forEach(e => ui.hide(e));
    const hdr = ui.el('Image_3');
    if (hdr) {
        hdr.style.backgroundImage = 'none';
        hdr.style.left = '86px';
        hdr.style.width = '562px';
        hdr.style.zIndex = '15';
        hdr.innerHTML = '<div style="width:100%;height:100%;display:flex;align-items:center;justify-content:center;border-radius:14px;'
            + 'background:linear-gradient(135deg,#b91c1c,#d97706);border:2px solid #fde047;box-shadow:0 4px 12px rgba(0,0,0,.45);'
            + 'font:900 24px HVBV-UTM,sans-serif;color:#fff6d6;text-shadow:0 2px 4px #1f0802;white-space:nowrap">QUÀ ĐĂNG NHẬP 8 NGÀY • TẶNG 5★</div>';
    }
    const actionRoot = ui.el('Panel_action') || ui.root;
    const showcase = document.createElement('div');
    showcase.style.cssText = 'position:absolute;left:86px;bottom:716px;width:562px;height:310px;border-radius:16px;padding:18px 18px;box-sizing:border-box;'
        + 'background:linear-gradient(135deg,#3b1548 0%,#7c1d2e 55%,#b45309 100%);border:2.5px solid #fde047;'
        + 'display:flex;flex-direction:column;justify-content:center;gap:12px;box-shadow:0 6px 18px rgba(0,0,0,.45);pointer-events:none;z-index:14';
    showcase.innerHTML = `<div style="text-align:center;font:800 15px system-ui;color:#fef08a;letter-spacing:.3px">ĐĂNG NHẬP ĐỦ NGÀY NHẬN MIỄN PHÍ 2 ANH HÙNG 5 SAO</div>`
        + `<div style="display:flex;align-items:center;justify-content:space-between;gap:12px">`
        + `<div style="display:flex;align-items:center;gap:10px">`
        + `<img src="${ACT_ICON}activity_head_315141.png" alt="Asuna" style="width:104px;height:104px;border-radius:16px;border:3px solid #fde047;object-fit:cover;background:#240c1a">`
        + `<div><div style="font:900 19px HVBV-UTM,sans-serif;color:#fde047;text-shadow:0 1px 3px #000">Ngày 2 • Asuna</div>`
        + `<div style="font:700 14px system-ui;color:#fff4d6;margin-top:3px">Chiến Binh 5★ Hệ Hỏa</div></div></div>`
        + `<div style="display:flex;align-items:center;gap:10px">`
        + `<div style="text-align:right"><div style="font:900 19px HVBV-UTM,sans-serif;color:#93c5fd;text-shadow:0 1px 3px #000">Ngày 8 • Rem</div>`
        + `<div style="font:700 14px system-ui;color:#fff4d6;margin-top:3px">Hỗ Trợ 5★ Hệ Thủy</div></div>`
        + `<img src="${ACT_ICON}activity_head_245111.png" alt="Rem" style="width:104px;height:104px;border-radius:16px;border:3px solid #93c5fd;object-fit:cover;background:#101c30"></div></div>`;
    actionRoot.appendChild(showcase);

    function render() {
        const ed = data?.eightDays;
        if (!ed) return;
        for (const d of (ed.days || [])) {
            const slot = ui.el(`Panel_days_${d.day}`);
            if (!slot) continue;
            slot.innerHTML = '';
            slot.style.pointerEvents = 'auto';
            slot.style.overflow = 'visible';

            const card = document.createElement('div');
            card.style.cssText = `position:absolute;inset:0;border-radius:12px;display:flex;flex-direction:column;align-items:center;justify-content:space-between;padding:8px 6px;box-sizing:border-box;`
                + `background:${d.highlight ? 'linear-gradient(180deg,#fff3c4,#fcd34d)' : 'linear-gradient(180deg,#fff9ed,#f3e2c3)'};`
                + `border:2.5px solid ${d.claimable ? '#16a34a' : d.highlight ? '#d97706' : '#c09c68'};`
                + `box-shadow:${d.claimable ? '0 0 12px rgba(34,197,94,.75)' : '0 2px 6px rgba(0,0,0,.22)'};cursor:${d.claimable ? 'pointer' : 'default'}`;

            const dayBar = document.createElement('div');
            dayBar.style.cssText = `font:900 15px HVBV-UTM,sans-serif;color:${d.highlight ? '#991b1b' : '#4a280a'};text-align:center;line-height:1.15`;
            dayBar.textContent = d.heroName ? `Ngày ${d.day} • ${d.heroName}` : `Ngày ${d.day}`;

            const body = document.createElement('div');
            body.style.cssText = 'display:flex;flex-direction:column;align-items:center;justify-content:center;gap:2px';
            if (d.heroHead) {
                body.innerHTML = `<img src="${ACT_ICON}${d.heroHead}" alt="${escapeHtml(d.heroName)}" style="width:82px;height:82px;border-radius:12px;border:2px solid #b91c1c;object-fit:cover;background:#2a170c">`
                    + `<div style="font:800 12px system-ui;color:#b45309">★★★★★ 5 Sao</div>`;
            } else {
                const rw = (d.rewards || [])[0];
                if (rw) {
                    const ic = itemCell({ icon: itemIconUrl(rw), quality: rw.quality || 4, count: fmtCompact(rw.count), size: 68 });
                    ic.style.position = 'relative';
                    ic.title = rwText(d.rewards);
                    body.appendChild(ic);
                    const mainLbl = document.createElement('div');
                    mainLbl.style.cssText = 'font:800 11.5px system-ui;color:#4a2204;white-space:nowrap;max-width:124px;overflow:hidden;text-overflow:ellipsis;text-align:center';
                    mainLbl.textContent = rw.name || '';
                    mainLbl.title = rwText(d.rewards);
                    body.appendChild(mainLbl);
                }
                if ((d.rewards || []).length > 1) {
                    const extra = document.createElement('div');
                    extra.style.cssText = 'font:700 10.5px system-ui;color:#92400e;white-space:nowrap;max-width:124px;overflow:hidden;text-overflow:ellipsis;text-align:center';
                    extra.textContent = `+ ${d.rewards.length - 1} quà kèm`;
                    extra.title = rwText(d.rewards);
                    body.appendChild(extra);
                }
            }

            const btn = document.createElement('button');
            btn.type = 'button';
            btn.disabled = !d.claimable;
            btn.style.cssText = `width:100%;padding:5px 4px;border-radius:8px;border:none;font:800 14px HVBV-UTM,sans-serif;cursor:${d.claimable ? 'pointer' : 'default'};`
                + `background:${d.claimed ? '#4b5563' : d.claimable ? '#16a34a' : '#cbb694'};color:${d.claimed || d.claimable ? '#fff' : '#5c3c18'}`;
            btn.textContent = d.claimed ? 'Đã nhận' : d.claimable ? 'Nhận ngay' : `Ngày ${d.day}`;

            const onClaim = (ev) => {
                ev.stopPropagation();
                if (!d.claimable) {
                    if (!d.unlocked) showToast(`Đăng nhập đủ ${d.day} ngày để mở khóa Quà Ngày ${d.day} (hiện ngày ${ed.daysUnlocked}).`);
                    return;
                }
                withActionLock(async () => {
                    try {
                        const res = await GameApi.claimOriginalEightDay(d.day);
                        data = res.overview;
                        render();
                        showToast(res.message);
                        showGrantedRewards(`QUÀ ĐĂNG NHẬP NGÀY ${d.day}`, res.grantedHeroName ? `Nhận tướng 5★ ${res.grantedHeroName}` : '', res.rewards);
                        await refreshState();
                        notifyActivityRefresh();
                    } catch (e) { showToast(e.message || 'Không thể nhận quà.', true); }
                });
            };
            btn.onclick = onClaim;
            card.onclick = onClaim;

            card.append(dayBar, body, btn);
            slot.appendChild(card);
        }
    }

    render();
    return ui;
}

// =====================================================================
// 3. Chiến Lệnh Gốc — UIActivityFund.json (Anh Linh 30 bậc + Chính Tuyến / Leo Tháp / Lệnh Bài Hades)
// =====================================================================
export async function openWarPass(initialTab = 'WARPASS') {
    let data = await GameApi.getOriginalActivity();
    let activeTab = initialTab || 'WARPASS'; // 'WARPASS' | 'CAMPAIGN' | 'TOWER' | 'HADES'
    const ui = await openHvbvScreen('UIActivityFund', { touchClose: false });
    [
        'Panel_select_item', 'Panel_time', 'Panel_list_select', 'Panel_listview', 'Panel_active',
        'Panel_reward', 'Panel_dot', 'Panel_duel_dot', 'Panel_good', 'Panel_no_honor', 'Panel_honor',
        'Panel_coin_add', 'Image_process_duel_bg', 'Button_go', 'Image_buy_lock'
    ].forEach(n => ui.hide(n));
    ui.root.querySelectorAll('.hvu-text').forEach(el => {
        if (!el.children.length && /FHUISDFBI|[\u4e00-\u9fff]/.test(el.textContent || '')) el.textContent = '';
    });

    // Nút ? Luật 55 & Luật 59 chuẩn APK (Button_des trên UIActivityFund)
    const btnDes = ui.el('Button_des');
    if (btnDes) {
        btnDes.classList.remove('hvu-hide');
        btnDes.style.zIndex = '40';
        ui.click(btnDes, () => openRuleModal(WAR_PASS_RULES));
    }

    // Đưa Panel_buy lên trên cùng để nút Mở Cao Cấp & thanh EXP không bao giờ bị ListView_reward che
    const panelBuy = ui.el('Panel_buy');
    if (panelBuy) panelBuy.style.zIndex = '25';

    // Thanh chọn 4 tuyến Chiến Lệnh (Anh Linh / Chính Tuyến / Leo Tháp / Hades — đặt gọn dưới Panel_buy y=751)
    const tabBar = document.createElement('div');
    tabBar.style.cssText = 'position:absolute;left:18px;bottom:706px;width:684px;height:42px;display:flex;align-items:center;gap:8px;z-index:30;pointer-events:auto';
    ui.root.appendChild(tabBar);

    // Nút quay lại góc dưới-trái chuẩn APK
    const backBtn = document.createElement('button');
    backBtn.type = 'button';
    backBtn.className = 'hvu hvu-btn hvu-clickable';
    backBtn.title = 'Quay lại';
    backBtn.style.cssText = `left:24px;bottom:118px;width:124px;height:66px;border:none;background:transparent url('${uiTex('common_60.png')}') center/100% 100% no-repeat;z-index:40`;
    backBtn.onclick = (ev) => { ev.stopPropagation(); ui.close(); };
    ui.root.appendChild(backBtn);

    // Thanh hành động nhanh dưới cùng (Mua +1 bậc + Nhận nhanh)
    const footer = document.createElement('div');
    footer.style.cssText = 'position:absolute;left:164px;bottom:118px;width:532px;height:66px;display:flex;align-items:center;justify-content:flex-end;gap:12px;z-index:35;pointer-events:auto';
    ui.root.appendChild(footer);

    function renderTabBar() {
        const wp = data?.warPass;
        const funds = data?.funds || [];
        const byCode = new Map(funds.map(f => [f.code, f]));
        const tabs = [
            { code: 'WARPASS', label: 'Anh Linh', dot: Number(wp?.claimableCount || 0) > 0 },
            { code: 'CAMPAIGN', label: 'Chính Tuyến', dot: Number(byCode.get('CAMPAIGN')?.claimableCount || 0) > 0 },
            { code: 'TOWER', label: 'Leo Tháp', dot: Number(byCode.get('TOWER')?.claimableCount || 0) > 0 },
            { code: 'HADES', label: 'Hades', dot: Number(byCode.get('HADES')?.claimableCount || 0) > 0 },
        ];
        tabBar.innerHTML = '';
        for (const t of tabs) {
            const active = activeTab === t.code;
            const btn = document.createElement('button');
            btn.type = 'button';
            btn.style.cssText = `flex:1;height:40px;position:relative;border-radius:10px;border:2px solid ${active ? '#fde047' : '#8b6a3e'};`
                + `background:${active ? 'linear-gradient(180deg,#d97706,#92400e)' : 'rgba(30,22,48,.86)'};`
                + `color:${active ? '#fffbeb' : '#e5d4b3'};font:800 16px HVBV-UTM,sans-serif;cursor:pointer;white-space:nowrap`;
            btn.textContent = t.label;
            if (t.dot) {
                const dot = document.createElement('span');
                dot.style.cssText = 'position:absolute;right:6px;top:4px;width:11px;height:11px;border-radius:50%;background:#ef4444;border:1.5px solid #fff';
                btn.appendChild(dot);
            }
            btn.onclick = (ev) => {
                ev.stopPropagation();
                activeTab = t.code;
                render();
            };
            tabBar.appendChild(btn);
        }
    }

    function render() {
        const wp = data?.warPass;
        if (!wp) return;
        renderTabBar();

        const funds = data?.funds || [];
        const curFund = activeTab === 'WARPASS' ? null : funds.find(f => f.code === activeTab) || null;
        const isFund = Boolean(curFund);

        if (!isFund) {
            ui.text('Text_now', 'Bậc hiện tại');
            ui.text('Text_process_num', `Lv.${wp.level}/${wp.maxLevel}`);
            const tips = ui.text('Text_tips', `EXP: ${fmt(wp.exp)}/${fmt(wp.maxLevel * wp.expPerLevel)} • Làm Nhiệm vụ & Thợ Săn`);
            if (tips) {
                tips.style.left = '20px';
                tips.style.width = '430px';
                tips.style.fontSize = '14px';
                tips.style.whiteSpace = 'nowrap';
                tips.style.overflow = 'hidden';
                tips.style.textOverflow = 'ellipsis';
            }
        } else {
            ui.text('Text_now', curFund.metricLabel);
            ui.text('Text_process_num', `${fmt(curFund.currentProgress)}`);
            const tips = ui.text('Text_tips', `${curFund.name} • Vượt mốc nhận quà Thường & Cao Cấp`);
            if (tips) {
                tips.style.left = '20px';
                tips.style.width = '430px';
                tips.style.fontSize = '14px';
                tips.style.whiteSpace = 'nowrap';
                tips.style.overflow = 'hidden';
                tips.style.textOverflow = 'ellipsis';
            }
        }

        const eliteUnlocked = isFund ? curFund.eliteUnlocked : wp.eliteUnlocked;
        const eliteCost = isFund ? curFund.eliteUnlockGemCost : wp.eliteUnlockGemCost;
        const eliteTitle = isFund ? `${curFund.name} Cao Cấp` : 'Chiến Lệnh Cao Cấp';

        // Nút mở khóa Cao Cấp (Button_buy)
        ui.show('Text_buy_0', eliteUnlocked);
        ui.show('Button_buy', !eliteUnlocked);
        ui.text('Text_buy_0', `★ Đã kích hoạt ${eliteTitle} ★`);
        const buyBtn = ui.el('Button_buy');
        if (buyBtn) {
            buyBtn.style.bottom = '38px';
        }
        const buyTxt = ui.text('Text_buy', `Mở Cao Cấp (${fmt(eliteCost)} KC)`);
        if (buyTxt) {
            buyTxt.style.left = '0px';
            buyTxt.style.width = '100%';
            buyTxt.style.justifyContent = 'center';
            buyTxt.style.fontSize = '17px';
            buyTxt.style.whiteSpace = 'nowrap';
        }
        ui.click('Button_buy', () => withActionLock(async () => {
            const ok = await openComicConfirmModal({
                title: `Kích hoạt ${eliteTitle}`,
                desc: isFund
                    ? `Dùng ${fmt(eliteCost)} Kim Cương để mở khóa toàn bộ 10 mốc thưởng Cao Cấp của ${curFund.name}?`
                    : `Dùng ${fmt(eliteCost)} Kim Cương để mở khóa toàn bộ 30 mốc thưởng Cao Cấp và nhận ngay +200 EXP (+2 bậc)?`,
                confirmLabel: 'Kích hoạt ngay',
            });
            if (!ok) return;
            try {
                const res = isFund
                    ? await GameApi.unlockOriginalFundElite(curFund.code)
                    : await GameApi.unlockOriginalWarPassElite();
                data = res.overview;
                render();
                showToast(res.message);
                await refreshState();
                notifyActivityRefresh();
            } catch (e) { showToast(e.message || 'Không thể mở khóa Cao Cấp.', true); }
        }));

        // Footer buttons: (Mua +1 bậc cho Anh Linh) + Nhận nhanh
        footer.innerHTML = '';
        if (!isFund) {
            const btnBuyLv = document.createElement('button');
            btnBuyLv.type = 'button';
            btnBuyLv.disabled = wp.level >= wp.maxLevel;
            btnBuyLv.style.cssText = `padding:12px 18px;border-radius:10px;border:2px solid #fbbf24;font:800 17px HVBV-UTM,sans-serif;cursor:${wp.level >= wp.maxLevel ? 'default' : 'pointer'};`
                + `background:${wp.level >= wp.maxLevel ? '#4b5563' : 'linear-gradient(180deg,#3b82f6,#1d4ed8)'};color:#fff;white-space:nowrap`;
            btnBuyLv.textContent = wp.level >= wp.maxLevel ? 'Đã tối đa' : `Mua +1 bậc (${wp.buyLevelGemCost} KC)`;
            btnBuyLv.onclick = (ev) => {
                ev.stopPropagation();
                if (wp.level >= wp.maxLevel) return;
                withActionLock(async () => {
                    try {
                        const res = await GameApi.buyOriginalWarPassLevel();
                        data = res.overview;
                        render();
                        showToast(res.message);
                        await refreshState();
                        notifyActivityRefresh();
                    } catch (e) { showToast(e.message || 'Không thể mua bậc.', true); }
                });
            };
            footer.appendChild(btnBuyLv);
        }

        const claimableCount = isFund ? curFund.claimableCount : wp.claimableCount;
        const btnClaimAll = document.createElement('button');
        btnClaimAll.type = 'button';
        btnClaimAll.disabled = claimableCount <= 0;
        btnClaimAll.style.cssText = `padding:12px 22px;border-radius:10px;border:2px solid #fde047;font:800 18px HVBV-UTM,sans-serif;cursor:${claimableCount > 0 ? 'pointer' : 'default'};`
            + `background:${claimableCount > 0 ? 'linear-gradient(180deg,#22c55e,#15803d)' : '#4b5563'};color:#fff;white-space:nowrap`;
        btnClaimAll.textContent = claimableCount > 0 ? `Nhận nhanh (${claimableCount})` : 'Đã nhận hết';
        btnClaimAll.onclick = (ev) => {
            ev.stopPropagation();
            if (claimableCount <= 0) return;
            withActionLock(async () => {
                try {
                    const res = isFund
                        ? await GameApi.claimAllOriginalFund(curFund.code)
                        : await GameApi.claimAllOriginalWarPass();
                    data = res.overview;
                    render();
                    showToast(res.message);
                    showGrantedRewards(isFund ? curFund.name.toUpperCase() : 'CHIẾN LỆNH ANH LINH', res.message, res.rewards);
                    await refreshState();
                    notifyActivityRefresh();
                } catch (e) { showToast(e.message || 'Không thể nhận nhanh.', true); }
            });
        };
        footer.appendChild(btnClaimAll);

        // Danh sách mốc thưởng (ListView_reward — nằm gọn dưới tabBar)
        const list = ui.el('ListView_reward');
        if (list) {
            list.innerHTML = '';
            list.style.cssText = 'position:absolute;left:18px;bottom:196px;width:684px;height:504px;display:flex;flex-direction:column;flex-wrap:nowrap;gap:8px;overflow-y:auto;padding:8px 6px;box-sizing:border-box;z-index:10';

            const colHdr = document.createElement('div');
            colHdr.style.cssText = 'flex:0 0 auto;display:grid;grid-template-columns:96px 1fr 1.35fr;gap:8px;padding:8px 12px;border-radius:10px;background:rgba(30,22,48,.88);border:1px solid #d4af5a;font:800 16px HVBV-UTM,sans-serif;color:#ffe873;text-align:center';
            colHdr.innerHTML = `<div>${isFund ? escapeHtml(curFund.metricLabel) : 'Bậc'}</div><div>Thường (Miễn phí)</div><div>★ Cao Cấp ★</div>`;
            list.appendChild(colHdr);

            const rows = isFund ? (curFund.milestones || []) : (wp.tiers || []);
            for (const t of rows) {
                const row = document.createElement('div');
                row.style.cssText = `flex:0 0 auto;display:grid;grid-template-columns:96px 1fr 1.35fr;align-items:center;gap:8px;padding:8px 10px;border-radius:12px;`
                    + `background:${t.reached ? '#fff7e6' : '#ede4d3'};border:2px solid ${(t.canClaimFree || t.canClaimElite) ? '#16a34a' : t.reached ? '#d97706' : '#b89f78'};pointer-events:auto`;

                const lvCol = document.createElement('div');
                lvCol.style.cssText = 'text-align:center';
                if (isFund) {
                    lvCol.innerHTML = `<div style="font:900 19px HVBV-UTM,sans-serif;color:${t.reached ? '#b45309' : '#6b5742'}">${fmt(t.target)}</div>`
                        + `<div style="font:700 12px system-ui;color:${t.reached ? '#15803d' : '#7a634b'}">${t.reached ? 'Đạt mốc' : `Mốc #${t.index}`}</div>`;
                } else {
                    lvCol.innerHTML = `<div style="font:900 20px HVBV-UTM,sans-serif;color:${t.reached ? '#b45309' : '#6b5742'}">Lv.${t.level}</div>`
                        + `<div style="font:700 12px system-ui;color:${t.reached ? '#15803d' : '#7a634b'}">${t.reached ? 'Đạt mốc' : `${t.needExp} EXP`}</div>`;
                }

                const buildTrackCol = (rewards, claimed, canClaim, locked, track) => {
                    const col = document.createElement('div');
                    col.style.cssText = 'display:flex;align-items:center;justify-content:space-between;gap:6px;padding:4px 6px;border-radius:9px;background:rgba(255,255,255,.55)';
                    const icons = document.createElement('div');
                    icons.style.cssText = 'display:flex;align-items:center;gap:5px';
                    for (const r of (rewards || [])) {
                        const c = itemCell({ icon: itemIconUrl(r), quality: r.quality || 3, count: fmtCompact(r.count), size: 54 });
                        c.style.position = 'relative';
                        c.title = `${r.name} ×${fmt(r.count)}`;
                        if (locked) c.style.filter = 'grayscale(.5) brightness(.82)';
                        icons.appendChild(c);
                    }
                    const btn = document.createElement('button');
                    btn.type = 'button';
                    btn.disabled = !canClaim;
                    btn.style.cssText = `padding:7px 11px;border-radius:8px;border:none;font:800 14px HVBV-UTM,sans-serif;cursor:${canClaim ? 'pointer' : 'default'};`
                        + `background:${claimed ? '#4b5563' : canClaim ? '#16a34a' : locked ? '#a16207' : '#d6c3a5'};color:${claimed || canClaim || locked ? '#fff' : '#5c3c18'};white-space:nowrap`;
                    btn.textContent = claimed ? 'Đã nhận' : canClaim ? 'Nhận' : locked ? 'Khóa' : 'Chưa đạt';
                    btn.onclick = (ev) => {
                        ev.stopPropagation();
                        if (!canClaim) return;
                        withActionLock(async () => {
                            try {
                                const res = isFund
                                    ? await GameApi.claimOriginalFundMilestone(curFund.code, t.index, track)
                                    : await GameApi.claimOriginalWarPassTier(t.level, track);
                                data = res.overview;
                                render();
                                showToast(res.message);
                                showGrantedRewards(isFund ? curFund.name.toUpperCase() : 'CHIẾN LỆNH ANH LINH', res.message, res.rewards);
                                await refreshState();
                                notifyActivityRefresh();
                            } catch (e) { showToast(e.message || 'Không thể nhận thưởng.', true); }
                        });
                    };
                    col.append(icons, btn);
                    return col;
                };

                row.append(
                    lvCol,
                    buildTrackCol(t.freeRewards, t.freeClaimed, t.canClaimFree, false, 'free'),
                    buildTrackCol(t.eliteRewards, t.eliteClaimed, t.canClaimElite, !eliteUnlocked, 'elite')
                );
                list.appendChild(row);
            }
        }
    }

    render();
    return ui;
}
