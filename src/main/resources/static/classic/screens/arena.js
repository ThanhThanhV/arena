// Classic — C1 Đấu Trường gốc (UIArena + UIArenaInfor CSB gốc, /api/original/arena/**):
// TAB_QualifyingReward (win/lose, 7 Rương mùa 10..120, 12 mốc Thưởng ngày, 12 mốc Thưởng mùa),
// TAB_Thumbsup (Tán dương Top 50, 10 lượt/ngày), TAB_SimpleShop[1007] (Vé Khiêu Chiến 15 KC/vé).

import { openHvbvScreen, itemCell, mountItem, uiTex } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { escapeHtml, fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openRewardModal, openRuleModal, openShopBuyModal, showRewardPopup } from '../core/confirm.js';
import { playBattle } from './battle.js';
import { warmFoes } from './battle-preload.js';
import { openPlayerDetail } from './player-detail.js';
import { openLine } from './line.js';
import { openShopCentre } from './misc.js';
import { playVideoReplayById } from './video.js';

const ITEM_ICON = '/classic-game/res/icon/Item/item_';
const HERO_HEAD = '/classic-game/res/icon/HeroHead/herohead_';
const BOX_ICON = '/classic-game/res/icon/Box/';
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
const hms = (sec) => {
    const s = Math.max(0, Math.floor(sec));
    const d = Math.floor(s / 86400);
    const hh = [Math.floor((s % 86400) / 3600), Math.floor((s % 3600) / 60), s % 60]
        .map(v => String(v).padStart(2, '0')).join(':');
    return d ? `${d} ngày ${hh}` : hh;
};
const headUrl = (modelId) => `${HERO_HEAD}${modelId || '125161'}.png`;
const rewardSummary = (items) => (items || []).map(x => `${x.name} ×${fmt(x.count)}`).join(' • ') || 'không có';

const ARENA_RULE_17 = {
    title: 'Đấu Trường',
    sections: [{
        heading: 'Quy tắc',
        lines: [
            '1. Trong Đấu Trường, những người chơi khác có thể khiêu chiến SV này, có thể tăng điểm Chiến Đấu.',
            '2. Mỗi ngày có 3 cơ hội khiêu chiến miễn phí và có thể tốn Kim Cương mua thêm lượt.',
            '3. 7 ngày là 1 mùa giải, thưởng xếp hạng được tính vào 21:00 ngày thứ 7 của mỗi mùa giải, điểm Chiến Đấu sau khi tổng kết lúc 23:59 là 70% hiện tại, tối thiểu là 1000.',
            '4. Sau khi mùa giải đủ 10 trận, sẽ mở tính năng bỏ qua.',
        ],
    }],
};

const toModalRewards = (items) => (items || []).map(x => ({
    itemId: x.itemId,
    name: x.name,
    count: x.count,
    quality: x.quality || 3,
    icon: `${ITEM_ICON}${x.icon || x.itemId}.png`,
}));

function setTabRedDot(btn, show) {
    if (!btn) return;
    let dot = btn.querySelector('.ar-tab-dot');
    if (!dot) {
        dot = document.createElement('span');
        dot.className = 'ar-tab-dot';
        dot.style.cssText = 'display:none;position:absolute;right:6px;top:4px;width:14px;height:14px;border-radius:50%;'
            + 'background:#ef4444;border:2px solid #fff;box-shadow:0 0 6px rgba(239,68,68,.9);pointer-events:none;z-index:12';
        btn.appendChild(dot);
    }
    dot.style.display = show ? 'block' : 'none';
}

function head(box, url, lv) {
    if (!box) return;
    let img = box.querySelector('.ar-head');
    if (!img) {
        img = document.createElement('div');
        img.className = 'hvu ar-head';
        img.style.cssText = 'left:0;bottom:0;width:100px;height:100px;border-radius:10px;background:#222 center/cover;border:2px solid #c9a64a';
        box.appendChild(img);
    }
    img.style.backgroundImage = url ? `url('${url}')` : '';
    if (lv != null) {
        const t = box.querySelector('[data-n="Text_level"]');
        if (t) t.textContent = String(lv);
    }
}

export async function openArena() {
    const ui = await openHvbvScreen('UIArena', { touchClose: false });
    let tab = 1;
    let ov = null;
    let t0 = 0;
    let skipBattle = false;
    const TABS = [[1, 'Khiêu chiến'], [2, 'Xếp hạng'], [3, 'Thưởng ngày'], [4, 'Thưởng mùa']];

    ui.show('Button_arena_4');
    ['Panel_arena_2', 'Panel_arena_3', 'Panel_arena_4', 'Image_no_list'].forEach(n => ui.hide(n));

    // Nút Quy tắc Đấu Trường (TAB_Rule[17] / TAB_Describe[1252, 1127])
    const actionHost = ui.el('Panel_aciton') || ui.root;
    if (actionHost && !actionHost.querySelector('.ar-rule-btn')) {
        const ruleBtn = document.createElement('div');
        ruleBtn.className = 'hvu hvu-btn hvu-clickable ar-rule-btn';
        ruleBtn.title = 'Quy tắc Đấu Trường';
        ruleBtn.style.cssText = `left:644px;bottom:1096px;width:54px;height:54px;z-index:30;pointer-events:auto;cursor:pointer;`
            + `background:url('${uiTex('common_15.png')}') center/contain no-repeat`;
        ruleBtn.onclick = (ev) => {
            ev.stopPropagation();
            openRuleModal(ARENA_RULE_17);
        };
        actionHost.appendChild(ruleBtn);
    }

    const jumpCb = ui.el('CheckBox_jump');
    if (jumpCb) {
        const syncJump = () => {
            jumpCb.style.backgroundImage = `url('${uiTex(skipBattle ? 'common_42.png' : 'common_43.png')}')`;
        };
        syncJump();
        ui.click(jumpCb, () => {
            if (!ov?.skipUnlocked) {
                showToast(`Đấu đủ ${ov?.skipUnlockBattles || 10} trận Đấu Trường để mở Bỏ qua chiến đấu.`, true);
                return;
            }
            skipBattle = !skipBattle;
            syncJump();
        });
    }

    ui.all('Button_back').forEach(b => ui.click(b, () => { clearInterval(timer); ui.close(); }));
    TABS.forEach(([k, label]) => {
        const b = ui.el(`Button_arena_${k}`);
        const t = b && b.querySelector('[data-n="Text_btn"]');
        if (t) t.textContent = label;
        ui.click(`Button_arena_${k}`, () => { tab = k; draw(); });
    });

    ui.text('Text_refresh', 'Làm mới');
    ui.text('Text_defenline', 'Phòng thủ');
    ui.text('Text_challengerecord', 'Lịch sử');
    ui.text('Text_sportinggoods', 'Cửa hàng');
    const overLbl = ui.text('Text_over', 'Mùa kết thúc:');
    if (overLbl) overLbl.style.left = '415px';
    const overTime = ui.el('Text_over_time');
    if (overTime) { overTime.style.left = '535px'; overTime.style.fontSize = '20px'; }
    ui.text('Text_coll_box', 'Rương mùa');
    ui.text('Text_coll_box_num', '(0 trận)');

    const rivalTpl = ui.el('Panel_rivals_show');
    const playerTpl = ui.el('Panel_player');
    if (rivalTpl) rivalTpl.classList.add('hvu-hide');
    if (playerTpl) playerTpl.classList.add('hvu-hide');

    const jumpLbl = ui.text('Text_jump', 'Bỏ qua chiến đấu');
    if (jumpLbl) {
        jumpLbl.classList.remove('hvu-hide');
        jumpLbl.style.cssText = 'position:absolute;left:42px;bottom:4px;width:180px;height:30px;display:flex;align-items:center;'
            + 'font:800 17px HVBV-UTM,sans-serif;color:#4a2204;text-shadow:0 1px 0 rgba(255,255,255,.75);opacity:1;z-index:20;white-space:nowrap;pointer-events:none';
    }

    const listInit = ui.el('ListView_rivals_show');
    if (listInit) {
        listInit.innerHTML = '<div class="hvu hvu-text" style="position:relative;width:100%;height:120px;justify-content:center;align-items:center;font-size:20px;color:#6e3a10;text-shadow:none">Đang tải Đấu Trường gốc...</div>';
    }

    async function load(fn) {
        try {
            ov = await (fn ? fn() : GameApi.getOriginalArena());
            t0 = performance.now();
            draw();
            window.dispatchEvent(new Event('hvbv:refresh-arena-dot'));
            window.dispatchEvent(new Event('hvbv:refresh-mail-dot'));
        } catch (e) {
            showToast(e.message || 'Không tải được Đấu Trường', true);
        }
    }

    function tick() {
        if (!ov) return;
        const left = hms(ov.seasonEndsInSeconds - (performance.now() - t0) / 1000);
        ui.text('Text_over_time', left);
        ui.text('Text_remaintime', `Còn lại mùa: ${left}`);
    }
    const timer = setInterval(tick, 1000);

    function draw() {
        if (!ov) return;
        const hasClaimableChest = (ov.seasonChests || []).some(c => c.unlocked && !c.claimed);
        TABS.forEach(([k]) => {
            const b = ui.el(`Button_arena_${k}`);
            if (b) b.style.filter = k === tab ? 'brightness(1.2) drop-shadow(0 0 6px #ffd36b)' : 'brightness(.82)';
            ui.show(`Panel_arena_${k}`, k === tab);
            if (k === 1) setTabRedDot(b, hasClaimableChest);
            if (k === 3) setTabRedDot(b, !ov.dailyRewardClaimed);
            if (k === 4) setTabRedDot(b, !ov.seasonRewardClaimed);
        });
        ui.hide('Image_no_list');
        if (tab === 1) drawChallenge();
        if (tab === 2) drawRank();
        if (tab === 3) drawDaily();
        if (tab === 4) drawSeasonReward();
        tick();
    }

    // ------------------------------------------------ Tab 1: Khiêu chiến
    function drawChallenge() {
        ui.text('Text_my_rank', `Hạng: ${ov.rank}`);
        ui.text('Text_my_integral', `Điểm: ${fmt(ov.score)}`);
        ui.text('Text_cost_coin', fmtCompact(ov.ticketsOwned));
        const ci = ui.el('Image_cost_coin');
        if (ci) {
            ci.innerHTML = '';
            ci.style.backgroundImage = `url('${ITEM_ICON}${ov.ticketItemId || 1007}.png')`;
            ci.style.backgroundSize = 'contain';
            ci.style.backgroundPosition = 'center';
            ci.style.backgroundRepeat = 'no-repeat';
        }
        ui.click('Button_add', () => withActionLock(async () => {
            const cost1 = ov.ticketBuyCostGems || 15;
            const gems = Number(state.data?.profile?.gems ?? 0);
            const qty = await openShopBuyModal({
                name: 'Vé Khiêu Chiến',
                icon: `${ITEM_ICON}${ov.ticketItemId || 1007}.png`,
                quality: 4,
                unitPrice: cost1,
                currencyIcon: `${ITEM_ICON}8002.png`,
                balance: gems,
                minQty: 1,
                maxQty: 99,
                defaultQty: 1,
                stockText: `Đang có: ${fmt(ov.ticketsOwned)} vé`,
            });
            if (!qty || qty <= 0) return;
            try {
                const res = await GameApi.buyOriginalArenaTickets(qty);
                ov = res.overview;
                t0 = performance.now();
                draw();
                showToast(res.message || `Đã mua ${qty} Vé Khiêu Chiến!`);
                await refreshState();
                await showRewardPopup(res, {
                    title: 'MUA VÉ KHIÊU CHIẾN',
                    fallbackItems: [{ itemId: 1007, name: 'Vé Khiêu Chiến', icon: 1007, quality: 4, count: qty }],
                });
            } catch (e) {
                showToast(e.message || 'Không mua được vé.', true);
            }
        }));

        const list = ui.el('ListView_rivals_show');
        if (list && rivalTpl) {
            list.style.gap = '6px';
            list.innerHTML = '';
            const freeLeft = Number(ov.freeAttemptsLeft || 0);
            const tickets = Number(ov.ticketsOwned || 0);
            const canFree = freeLeft > 0;
            const canPaid = !canFree && tickets > 0;
            const canFight = canFree || canPaid;

            (ov.rivals || []).forEach(o => {
                const row = rivalTpl.cloneNode(true);
                row.classList.remove('hvu-hide');
                const r = (n) => row.querySelector(`[data-n="${n}"]`);
                head(r('Image_head_bg'), headUrl(o.headModelId), o.level);
                const nm = r('Text_name');
                if (nm) {
                    nm.textContent = `${o.name}${o.title ? ' • ' + o.title : ''}`;
                    nm.style.display = 'block';
                    nm.style.width = '306px';
                    nm.style.maxWidth = '306px';
                    nm.style.whiteSpace = 'nowrap';
                    nm.style.overflow = 'hidden';
                    nm.style.textOverflow = 'ellipsis';
                    nm.style.color = '#4a280a';
                    nm.style.textShadow = 'none';
                }
                const it = r('Text_integral');
                if (it) {
                    it.textContent = `Điểm: ${fmt(o.score)}`;
                    it.style.width = '142px';
                    it.style.fontSize = '16px';
                    it.style.whiteSpace = 'nowrap';
                    it.style.color = '#6e3a10';
                    it.style.textShadow = 'none';
                }
                const pw = r('Text_power');
                if (pw) {
                    pw.textContent = fmtCompact(o.power);
                    pw.style.paddingLeft = '18px';
                    pw.style.color = Number(ov.myPower || 0) >= Number(o.power || 0) ? '#4a280a' : '#c0392b';
                    pw.style.textShadow = 'none';
                }
                const costIcon = r('Image_cost_icon');
                if (costIcon) {
                    costIcon.style.backgroundImage = `url('${ITEM_ICON}${ov.ticketItemId || 1007}.png')`;
                    costIcon.style.backgroundSize = 'contain';
                }
                const free = r('Button_free_challenge');
                const paid = r('Button_cost_challenge');
                if (free) {
                    free.classList.toggle('hvu-hide', !canFree);
                    const t = free.querySelector('.hvu-text');
                    if (t) t.textContent = `Miễn phí (${freeLeft})`;
                    free.onclick = (ev) => { ev.stopPropagation(); fight(o); };
                }
                if (paid) {
                    paid.classList.toggle('hvu-hide', canFree);
                    const t = paid.querySelector('.hvu-text');
                    if (t) t.textContent = canPaid ? 'Khiêu chiến' : 'Hết vé';
                    paid.onclick = (ev) => {
                        ev.stopPropagation();
                        if (canPaid) fight(o);
                        else showToast('Hết lượt miễn phí & Vé Khiêu Chiến — bấm + để mua thêm (15 KC/vé).', true);
                    };
                }
                row.style.cursor = 'pointer';
                row.onclick = () => openOpponentInfoPopup(o, canFight);
                list.appendChild(row);
            });
        }

        // 7 Rương Mùa theo TAB_QualifyingReward[1].u_TimeReward (10..120 trận)
        const chests = ov.seasonChests || [];
        const max = Math.max(120, ...chests.map(c => c.battlesRequired));
        const bar = ui.el('LoadingBar_box');
        const fill = bar && bar.querySelector('.hvu-bar');
        if (fill) fill.style.width = `${Math.min(100, (Number(ov.seasonBattleCount || 0) / max) * 100)}%`;
        ui.text('Text_coll_box_num', `(${ov.seasonBattleCount || 0} trận)`);
        const lv = ui.el('Panel_box_lv');
        if (lv) {
            lv.querySelectorAll('.ar-chest').forEach(e => e.remove());
            chests.forEach((c, idx) => {
                const b = document.createElement('div');
                b.className = 'hvu ar-chest';
                const x = (c.battlesRequired / max) * 548;
                const tierPic = idx < 2 ? 1 : idx < 4 ? 2 : 3;
                const boxUrl = c.claimed ? `${BOX_ICON}box_open_${tierPic}.png` : `${BOX_ICON}box_${tierPic}.png`;
                const claimable = c.unlocked && !c.claimed;
                b.style.cssText = `left:${x - 33}px;bottom:4px;width:66px;height:66px;pointer-events:auto;cursor:pointer;`
                    + `background:url('${boxUrl}') center/contain no-repeat;${c.claimed ? 'filter:grayscale(.6) brightness(.75)' : claimable ? 'filter:drop-shadow(0 0 10px #ffd36b)' : ''}`;
                b.title = `Mốc ${c.battlesRequired} trận: ${rewardSummary(c.rewards)}${c.claimed ? ' (đã nhận)' : ''}`;
                const n = document.createElement('div');
                n.className = 'hvu hvu-text';
                n.style.cssText = 'left:0;bottom:-24px;width:66px;height:22px;justify-content:center;font-size:18px;color:#fff;text-shadow:0 0 3px #000';
                n.textContent = String(c.battlesRequired);
                b.appendChild(n);
                b.onclick = (ev) => {
                    ev.stopPropagation();
                    if (!claimable) { showToast(b.title); return; }
                    withActionLock(async () => {
                        try {
                            const res = await GameApi.claimOriginalArenaSeasonChest(c.index);
                            ov = res.overview;
                            t0 = performance.now();
                            draw();
                            window.dispatchEvent(new Event('hvbv:refresh-arena-dot'));
                            if (res.rewards?.length) {
                                await openRewardModal({
                                    title: `Rương Mùa (${c.battlesRequired} trận)`,
                                    items: toModalRewards(res.rewards),
                                });
                            } else {
                                showToast(`${res.message} (${rewardSummary(res.rewards)})`);
                            }
                            await refreshState();
                        } catch (e) {
                            showToast(e.message || 'Không nhận được rương.', true);
                        }
                    });
                };
                lv.appendChild(b);
            });
        }
        ui.hide('Panel_box_reward');
    }

    async function openOpponentInfoPopup(o, canFight) {
        void warmFoes((o.heroes || []).map(h => h.modelId));
        const pop = await openHvbvScreen('UIArenaInfor', { touchClose: true });
        pop.hide('Panel_hero');
        pop.text('Text_player_name', `${o.name}${o.title ? ' • ' + o.title : ''}`);
        pop.text('Text_integral_num', fmt(o.score));
        pop.text('Text_power', fmtCompact(o.power));
        const headImg = pop.el('Image_head');
        if (headImg) headImg.style.backgroundImage = `url('${headUrl(o.headModelId)}')`;
        const hList = pop.el('ListView_hero');
        if (hList) {
            hList.innerHTML = '';
            hList.style.display = 'flex';
            hList.style.justifyContent = 'center';
            hList.style.gap = '8px';
            (o.heroes || []).slice(0, 5).forEach((h) => {
                const slot = document.createElement('div');
                slot.style.cssText = 'position:relative;width:104px;height:104px';
                mountItem(slot, itemCell({
                    icon: headUrl(h.modelId),
                    quality: h.stars >= 6 ? 5 : 4,
                    lv: h.level,
                    count: `${h.stars}★`,
                    size: 104,
                }));
                slot.title = `${h.name} Lv.${h.level} (${h.stars}★) • LC ${fmtCompact(h.power)}`;
                hList.appendChild(slot);
            });
        }
        pop.text('Text_challenge', canFight ? 'Khiêu chiến' : 'Hết vé');
        pop.click('Button_challenge', () => {
            pop.close();
            if (canFight) fight(o);
            else showToast('Hết lượt miễn phí & Vé Khiêu Chiến — bấm + để mua thêm.', true);
        });
        pop.click('Image_28', () => pop.close());
    }

    async function fight(o) {
        await withActionLock(async () => {
            let res;
            try {
                res = await GameApi.challengeOriginalArena(o.rivalKey, skipBattle && !!ov?.skipUnlocked);
            } catch (e) {
                if (String(e?.message || '').includes('Chưa bày trận')) {
                    showToast('Chưa bày trận — hãy xếp đội hình trước khi khiêu chiến.', true);
                    await openLine({ onBattle: () => fight(o) });
                } else {
                    showToast(e.message || 'Không khiêu chiến được', true);
                }
                return;
            }
            const rwText = rewardSummary(res.rewards);
            if (res.skipped) {
                ov = res.overview;
                t0 = performance.now();
                draw();
                showToast(`${res.message} • ${rwText}`);
                window.dispatchEvent(new Event('hvbv:refresh-arena-dot'));
                window.dispatchEvent(new Event('hvbv:refresh-mission-dot'));
                await refreshState();
                return;
            }
            const report = { ...res.battle, originalAward: res.rewards };
            await playBattle(report, {
                host: document.getElementById('classicRoot'),
                ground: 5000,
                title: `Đấu Trường • ${o.name}`,
                playerName: ov?.myName || state.data?.profile?.username || 'Bạn',
                enemyName: o.name,
                onClose: async () => {
                    ov = res.overview;
                    t0 = performance.now();
                    draw();
                    showToast(`${res.message} • ${rwText}`);
                    window.dispatchEvent(new Event('hvbv:refresh-arena-dot'));
                    window.dispatchEvent(new Event('hvbv:refresh-mission-dot'));
                    await refreshState();
                },
            });
        });
    }

    ui.click('Button_refresh', () => withActionLock(async () => {
        try { await load(() => GameApi.refreshOriginalArena()); } catch (e) { showToast(e.message || 'Không làm mới được', true); }
    }));

    ui.click('Button_defenline', () => {
        openLine({
            lineupType: 6,
            titleOverride: 'Phòng Thủ Đấu Trường',
            initialSlots: ov?.defense?.slotHeroIds || null,
            saveFn: async (slotHeroIds, pattern, reliefHeroId) => {
                await load(() => GameApi.updateOriginalArenaDefense(pattern || ov?.defense?.formationPattern || 'APK_RING_WIND', slotHeroIds, reliefHeroId));
                showToast('Đã lưu đội hình Phòng Thủ Đấu Trường!');
            },
        });
    });

    async function openArenaHistoryModal() {
        const vui = await openHvbvScreen('UIArenaVideo', { touchClose: true });
        vui.hide('Panel_video_near');
        const titleEl = vui.el('Image_title');
        if (titleEl) {
            const lbl = document.createElement('div');
            lbl.className = 'hvu hvu-text';
            lbl.style.cssText = 'inset:0;width:100%;height:100%;justify-content:center;align-items:center;font-size:24px;color:#fff6d0;text-shadow:0 2px 4px #000';
            lbl.textContent = 'CHIẾN BÁO ĐẤU TRƯỜNG';
            titleEl.style.backgroundImage = 'none';
            titleEl.appendChild(lbl);
        }
        const h = ov?.battleLogs || [];
        vui.show('Image_no_list', h.length === 0);
        vui.text('Text_no_list_des', 'Chưa có trận Đấu Trường nào trong mùa này');
        const list = vui.el('ListView_1');
        const tpl = vui.el('Panel_video_near');
        if (list && tpl) {
            list.innerHTML = '';
            list.style.display = 'flex';
            list.style.flexDirection = 'column';
            list.style.gap = '6px';
            list.style.overflowY = 'auto';
            h.forEach(x => {
                const row = tpl.cloneNode(true);
                row.classList.remove('hvu-hide');
                row.style.position = 'relative';
                row.style.left = '0px';
                row.style.bottom = '0px';
                row.style.flex = '0 0 auto';
                const q = (n) => row.querySelector(`[data-n="${n}"]`);

                const myHead = q('Image_head_my');
                if (myHead) {
                    myHead.style.backgroundImage = `url('${headUrl(ov?.myHeadModelId)}')`;
                    myHead.style.backgroundSize = 'cover';
                    myHead.style.borderRadius = '10px';
                }
                const otHead = q('Image_head_other');
                if (otHead) {
                    otHead.style.backgroundImage = `url('${headUrl(x.opponentHead)}')`;
                    otHead.style.backgroundSize = 'cover';
                    otHead.style.borderRadius = '10px';
                }
                const nmMy = q('Text_name_my');
                if (nmMy) {
                    nmMy.textContent = ov?.myName || state.data?.profile?.username || 'Bạn';
                    nmMy.style.width = '120px'; nmMy.style.left = '26px'; nmMy.style.justifyContent = 'center';
                    nmMy.style.color = '#4a2204'; nmMy.style.textShadow = 'none'; nmMy.style.fontSize = '15px';
                }
                const nmOt = q('Text_name_other');
                if (nmOt) {
                    nmOt.textContent = x.opponentName || 'Đối thủ';
                    nmOt.style.width = '120px'; nmOt.style.left = '200px'; nmOt.style.justifyContent = 'center';
                    nmOt.style.color = '#4a2204'; nmOt.style.textShadow = 'none'; nmOt.style.fontSize = '15px';
                }
                const winMy = q('Image_win_my');
                if (winMy) winMy.classList.toggle('hvu-hide', !x.victory);
                const winOt = q('Image_win_other');
                if (winOt) winOt.classList.toggle('hvu-hide', !!x.victory);

                const resTxt = q('Text_result');
                if (resTxt) {
                    resTxt.textContent = `${x.attacker ? 'Công' : 'Thủ'} • ${x.victory ? 'Thắng' : 'Thua'}`;
                    resTxt.style.width = '180px'; resTxt.style.justifyContent = 'flex-start';
                    resTxt.style.color = x.victory ? '#15803d' : '#b91c1c';
                    resTxt.style.textShadow = 'none'; resTxt.style.fontSize = '18px';
                }
                const tmTxt = q('Text_result_time');
                if (tmTxt) {
                    tmTxt.textContent = x.timestamp || '';
                    tmTxt.style.width = '190px'; tmTxt.style.justifyContent = 'flex-start';
                    tmTxt.style.color = '#6b4220'; tmTxt.style.textShadow = 'none'; tmTxt.style.fontSize = '15px';
                }
                const devNum = q('Text_devotion_num');
                if (devNum) {
                    const delta = Number(x.scoreDelta || 0);
                    devNum.textContent = `${delta >= 0 ? '+' : ''}${delta} (${fmt(x.scoreAfter)})`;
                    devNum.style.width = '140px'; devNum.style.justifyContent = 'flex-start';
                    devNum.style.color = delta >= 0 ? '#15803d' : '#b91c1c';
                    devNum.style.textShadow = 'none'; devNum.style.fontSize = '16px';
                }
                const arrow = q('Image_result_arrow');
                if (arrow) {
                    arrow.style.left = '510px';
                    arrow.style.transform = Number(x.scoreDelta || 0) < 0 ? 'rotate(180deg)' : '';
                }
                const lookBtn = q('Button_look');
                if (lookBtn) {
                    lookBtn.style.pointerEvents = 'auto';
                    lookBtn.style.cursor = x.videoId ? 'pointer' : 'default';
                    lookBtn.style.filter = x.videoId ? '' : 'grayscale(1) opacity(.5)';
                    lookBtn.title = x.videoId ? 'Xem lại trận đấu này' : 'Bản ghi cũ chưa có dữ liệu phát lại';
                    lookBtn.onclick = (ev) => {
                        ev.stopPropagation();
                        if (!x.videoId) {
                            showToast('Bản ghi cũ này chưa lưu dữ liệu phát lại.');
                            return;
                        }
                        playVideoReplayById(x.videoId);
                    };
                }
                list.appendChild(row);
            });
        }
    }

    ui.click('Button_challengerecord', () => openArenaHistoryModal());

    ui.click('Button_sportinggoods', () => openShopCentre('arena'));

    // ------------------------------------------------ Tab 2: Xếp hạng + Tán Dương (TAB_Thumbsup[10001])
    function drawRank() {
        const list = ui.el('ListView_player');
        if (list && playerTpl) {
            list.style.gap = '6px';
            list.innerHTML = '';
            (ov.leaderboard || []).forEach(p => {
                const row = playerTpl.cloneNode(true);
                row.classList.remove('hvu-hide');
                const r = (n) => row.querySelector(`[data-n="${n}"]`);
                const top = p.rank <= 3;
                const ri = r('Image_rank_player');
                if (ri) {
                    ri.classList.toggle('hvu-hide', !top);
                    if (top) ri.style.backgroundImage = `url('${uiTex(`number_${p.rank}.png`)}')`;
                }
                const rt = r('Text_rank_player');
                if (rt) { rt.classList.toggle('hvu-hide', top); rt.textContent = String(p.rank); }
                const hb = r('Image_head_bg') || r('Image_head');
                if (hb) head(hb, headUrl(p.headModelId), p.level);
                if (!p.isSelf && p.realPlayer && typeof p.targetKey === 'string' && p.targetKey.startsWith('PLAYER_')) {
                    const pid = Number(p.targetKey.slice('PLAYER_'.length));
                    if (pid > 0) {
                        const openOther = (ev) => { ev.stopPropagation(); openPlayerDetail({ playerId: pid }); };
                        if (hb) { hb.style.pointerEvents = 'auto'; hb.style.cursor = 'pointer'; hb.onclick = openOther; hb.title = `Xem hồ sơ & So tài với ${p.name}`; }
                    }
                }
                const nm = r('Text_other_name');
                if (nm) {
                    nm.textContent = p.name;
                    nm.style.display = 'block';
                    nm.style.width = '220px';
                    nm.style.maxWidth = '220px';
                    nm.style.whiteSpace = 'nowrap';
                    nm.style.overflow = 'hidden';
                    nm.style.textOverflow = 'ellipsis';
                    nm.style.color = p.isSelf ? '#b45309' : '#4a280a';
                    nm.style.textShadow = 'none';
                }
                const pw = r('Text_other_power');
                if (pw) {
                    pw.textContent = fmtCompact(p.power);
                    pw.style.left = '300px';
                    pw.style.width = '106px';
                    pw.style.color = '#fff6d6';
                    pw.style.textShadow = '0 1px 2px #000';
                }
                const sg = r('Text_segment'); if (sg) { sg.textContent = 'Điểm:'; sg.style.color = '#6e3a10'; sg.style.textShadow = 'none'; }
                const sn = r('Text_segment_num'); if (sn) { sn.textContent = fmt(p.score); sn.style.color = '#8a3b00'; sn.style.textShadow = 'none'; }
                const lk = r('Button_likeit');
                if (lk) {
                    lk.classList.toggle('hvu-hide', p.isSelf);
                    lk.classList.toggle('hvu-disabled', !p.canPraise);
                    lk.style.filter = p.praised ? 'grayscale(1) brightness(.85)' : '';
                    const lkTxt = lk.querySelector('.hvu-text');
                    if (lkTxt) {
                        lkTxt.textContent = p.praised ? 'Đã thích' : 'Thích';
                        lkTxt.style.fontSize = '17px';
                    }
                    lk.title = p.praised
                        ? 'Đã tán dương hôm nay'
                        : `Tán dương (+3.000 Vàng • còn ${ov.praiseLeftToday}/${ov.praiseLimitToday} lượt)`;
                    lk.onclick = (ev) => {
                        ev.stopPropagation();
                        if (!p.canPraise) {
                            showToast(p.praised ? 'Đã tán dương người chơi này hôm nay.' : 'Đã hết lượt Tán Dương hôm nay.', true);
                            return;
                        }
                        withActionLock(async () => {
                            try {
                                const res = await GameApi.praiseOriginalArena(p.targetKey);
                                ov = res.overview;
                                t0 = performance.now();
                                draw();
                                showToast(`${res.message} (${rewardSummary(res.rewards)})`);
                                await refreshState();
                            } catch (e) {
                                showToast(e.message || 'Không thể tán dương.', true);
                            }
                        });
                    };
                }
                list.appendChild(row);
            });
        }
        ui.text('Text_my_name', ov.myName || state.data?.profile?.username || '');
        const myPwr = ui.text('Text_my_power', fmtCompact(ov.myPower));
        if (myPwr) { myPwr.style.left = '300px'; myPwr.style.width = '106px'; }
        ui.text('Text_mysegment_max', 'Điểm:');
        ui.text('Text_mysegment_num', fmt(ov.score));
        ui.text('Text_my_rank_player', String(ov.rank));
        ui.hide('Image_my_rank_player');
        ui.hide('Button_my_likeit');
        head(ui.el('Panel_player_my')?.querySelector('[data-n="Image_head_bg"]'), headUrl(ov.myHeadModelId), ov.myLevel);
    }

    function renderRewardPills(rewards) {
        const wrap = document.createElement('div');
        wrap.style.cssText = 'display:flex;align-items:center;gap:8px;flex-wrap:nowrap';
        for (const it of (rewards || [])) {
            const cell = itemCell({
                icon: `${ITEM_ICON}${it.icon || it.itemId}.png`,
                quality: it.quality || 3,
                count: fmtCompact(it.count),
                size: 56,
            });
            cell.style.position = 'relative';
            cell.title = `${it.name} ×${fmt(it.count)}`;
            wrap.appendChild(cell);
        }
        return wrap;
    }

    // ------------------------------------------------ Tab 3: Thưởng ngày (12 mốc TAB_QualifyingReward.u_EveryDayReward)
    function drawDaily() {
        const tiers = ov.everydayRewards || [];
        const myTier = tiers.find(t => t.currentTier) || tiers[tiers.length - 1];
        const dailyList = ui.el('ListView_daily_reward');
        if (dailyList) {
            ui.show(dailyList);
            dailyList.innerHTML = '';
            dailyList.style.display = 'flex';
            dailyList.style.flexDirection = 'column';
            dailyList.style.flexWrap = 'nowrap';
            dailyList.style.gap = '6px';
            dailyList.style.padding = '8px 6px';
            dailyList.style.overflowY = 'auto';
            tiers.forEach((t, idx) => {
                const row = document.createElement('div');
                row.style.cssText = `position:relative;flex:0 0 auto;width:100%;height:70px;display:flex;align-items:center;justify-content:space-between;padding:0 16px;box-sizing:border-box;border-radius:10px;`
                    + `background:${t.currentTier ? 'linear-gradient(90deg,rgba(255,232,140,.92),rgba(255,248,214,.92))' : 'rgba(255,248,232,.88)'};`
                    + `border:2px solid ${t.currentTier ? '#d97706' : '#c9a66b'};font:700 18px HVBV-UTM,sans-serif;color:#4a280a`;
                const left = document.createElement('div');
                left.style.cssText = 'display:flex;align-items:center;gap:8px;white-space:nowrap';
                left.innerHTML = idx < 3
                    ? `<img src="${uiTex(`number_${idx + 1}.png`)}" style="width:32px;height:32px;object-fit:contain"><span>${escapeHtml(t.rankLabel)}</span>`
                    : `<span>${escapeHtml(t.rankLabel)}</span>`;
                row.append(left, renderRewardPills(t.rewards));
                dailyList.appendChild(row);
            });
        }
        ui.text('Text_des_1', 'Hạng');
        ui.text('Text_des_2', 'Thưởng ngày');
        ui.text('Text_rank_reward', 'Hạng của tôi:');
        ui.text('Text_myreward_rank', String(ov.rank));
        ui.text('Text_keep', ov.dailyRewardClaimed ? 'Hôm nay đã nhận' : 'Thưởng hôm nay:');
        const nr = ui.text('Text_no_reward', myTier ? rewardSummary(myTier.rewards) : '');
        if (nr) { nr.style.fontSize = '19px'; nr.style.color = '#7a3d00'; nr.style.textShadow = 'none'; }
        const mr = ui.el('Text_myreward_rank'); if (mr) { mr.style.color = '#c0392b'; mr.style.fontSize = '26px'; mr.style.left = '218px'; }
        ui.text('Text_notice', `Thắng ${ov.wins} • Thua ${ov.losses} • Điểm cao nhất ${fmt(ov.peakScore)} • Danh Vọng: ${fmtCompact(ov.reputationOwned)}`);

        const panel = ui.el('Panel_arena_3');
        let btn = panel && panel.querySelector('.ar-claim');
        if (panel && !btn) {
            btn = document.createElement('div');
            btn.className = 'hvu hvu-btn ar-claim';
            btn.style.cssText = `left:512px;bottom:244px;width:134px;height:44px;background:url('${uiTex('common_9.png')}') center/100% 100% no-repeat;z-index:15`;
            const t = document.createElement('div');
            t.className = 'hvu hvu-text';
            t.style.cssText = 'inset:0;width:100%;height:100%;display:flex;align-items:center;justify-content:center;font-size:19px;color:#fff;text-shadow:0 1px 3px #000';
            btn.appendChild(t);
            panel.appendChild(btn);
        }
        if (btn) {
            btn.querySelector('.hvu-text').textContent = ov.dailyRewardClaimed ? 'Đã nhận' : 'Nhận';
            btn.classList.toggle('hvu-disabled', !!ov.dailyRewardClaimed);
            btn.onclick = (ev) => {
                ev.stopPropagation();
                if (ov.dailyRewardClaimed) return;
                withActionLock(async () => {
                    try {
                        const r = await GameApi.claimOriginalArenaDailyReward();
                        ov = r.overview;
                        t0 = performance.now();
                        draw();
                        window.dispatchEvent(new Event('hvbv:refresh-arena-dot'));
                        if (r.rewards?.length) {
                            await openRewardModal({
                                title: 'Thưởng Hằng Ngày Đấu Trường',
                                items: toModalRewards(r.rewards),
                            });
                        } else {
                            showToast(`${r.message} (${rewardSummary(r.rewards)})`);
                        }
                        await refreshState();
                    } catch (e) {
                        showToast(e.message || 'Không nhận được', true);
                    }
                });
            };
        }
    }

    // ------------------------------------------------ Tab 4: Thưởng kết mùa (12 mốc TAB_QualifyingReward.u_EndReward)
    function drawSeasonReward() {
        const tiers = ov.endRewards || [];
        const myTier = tiers.find(t => t.currentTier) || tiers[tiers.length - 1];
        ui.text('Text_des_4', 'Hạng mùa');
        ui.text('Text_des_3', 'Phần thưởng kết mùa');
        const p4 = ui.el('Panel_arena_4');
        const rt = p4?.querySelector('[data-n="Text_remaintime"]');
        if (rt) { rt.style.left = '340px'; rt.style.width = '330px'; rt.style.fontSize = '19px'; rt.style.color = '#7a3d00'; rt.style.textShadow = 'none'; }
        ui.text('Text_rank_reward_1', 'Hạng hiện tại:');
        ui.text('Text_keep_1', ov.seasonRewardClaimed ? 'Mùa này đã nhận:' : 'Thưởng hạng mùa:');
        const myRankEl = p4?.querySelector('[data-n="Text_myreward_rank"]');
        if (myRankEl) { myRankEl.textContent = String(ov.rank); myRankEl.style.color = '#c0392b'; myRankEl.style.fontSize = '26px'; myRankEl.style.left = '218px'; }
        const noRew = p4?.querySelector('[data-n="Text_no_reward_1"]');
        if (noRew) {
            noRew.textContent = myTier ? rewardSummary(myTier.rewards) : '';
            noRew.style.left = '260px';
            noRew.style.width = '380px';
            noRew.style.fontSize = '17px';
            noRew.style.color = '#7a3d00';
            noRew.style.textShadow = 'none';
        }
        const myList = p4?.querySelector('[data-n="ListView_rank_reward"]');
        if (myList) myList.innerHTML = '';

        // Nút nhận thưởng mùa đặt gọn trong hộp tổng kết phía dưới (không đè danh sách)
        let sBtn = p4 && p4.querySelector('.ar-season-claim');
        if (p4 && !sBtn) {
            sBtn = document.createElement('div');
            sBtn.className = 'hvu hvu-btn ar-season-claim';
            sBtn.style.cssText = `left:512px;bottom:244px;width:134px;height:44px;background:url('${uiTex('common_9.png')}') center/100% 100% no-repeat;z-index:15`;
            const t = document.createElement('div');
            t.className = 'hvu hvu-text';
            t.style.cssText = 'inset:0;width:100%;height:100%;justify-content:center;align-items:center;font-size:19px;color:#fff;text-shadow:0 1px 3px #000';
            sBtn.appendChild(t);
            p4.appendChild(sBtn);
        }
        if (sBtn) {
            sBtn.querySelector('.hvu-text').textContent = ov.seasonRewardClaimed ? 'Đã nhận' : 'Nhận mùa';
            sBtn.classList.toggle('hvu-disabled', !!ov.seasonRewardClaimed);
            sBtn.onclick = (ev) => {
                ev.stopPropagation();
                if (ov.seasonRewardClaimed) return;
                withActionLock(async () => {
                    try {
                        const r = await GameApi.claimOriginalArenaSeasonReward();
                        ov = r.overview;
                        t0 = performance.now();
                        draw();
                        window.dispatchEvent(new Event('hvbv:refresh-arena-dot'));
                        if (r.rewards?.length) {
                            await openRewardModal({
                                title: 'Thưởng Kết Mùa Đấu Trường',
                                items: toModalRewards(r.rewards),
                            });
                        } else {
                            showToast(`${r.message} (${rewardSummary(r.rewards)})`);
                        }
                        await refreshState();
                    } catch (e) {
                        showToast(e.message || 'Không nhận được thưởng mùa.', true);
                    }
                });
            };
        }

        const list = ui.el('ListView_rank_reward_1');
        if (!list) return;
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'column';
        list.style.gap = '6px';
        list.style.padding = '8px 6px';

        tiers.forEach((tier, idx) => {
            const row = document.createElement('div');
            row.style.cssText = `position:relative;flex:0 0 auto;width:100%;height:70px;display:flex;align-items:center;justify-content:space-between;padding:0 16px;box-sizing:border-box;border-radius:10px;`
                + `background:${tier.currentTier ? 'linear-gradient(90deg,rgba(255,232,140,.92),rgba(255,248,214,.92))' : 'rgba(255,248,232,.88)'};`
                + `border:2px solid ${tier.currentTier ? '#d97706' : '#c9a66b'};color:#4a280a;font-family:'HVBV-UTM',sans-serif`;
            const left = document.createElement('div');
            left.style.cssText = 'display:flex;align-items:center;gap:8px;min-width:170px;font:900 20px HVBV-UTM,sans-serif;color:#5c3310';
            left.innerHTML = idx < 3
                ? `<img src="${uiTex(`number_${idx + 1}.png`)}" style="width:34px;height:34px;object-fit:contain"><span>${escapeHtml(tier.rankLabel)}</span>`
                : `<span>${escapeHtml(tier.rankLabel)}</span>`;
            row.append(left, renderRewardPills(tier.rewards));
            list.appendChild(row);
        });
    }

    await load();
    return ui;
}
