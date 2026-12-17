// Classic — Triệu Hồi 97 tướng gốc (UICall + UIObtain).
// Bám trực tiếp TAB_WildCatch / TAB_Drop / TAB_WildCatchLv / TAB_WildCatchLucky qua /api/original-heroes/summon/**.

import { openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { packIcon } from '../engine/icon-pack.js';
import { GameApi } from '../core/api.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';

const ICON_BASE = '/classic-game/res/icon/';
const RACE_ICONS = {
    1: 'common_33.png',
    2: 'common_34.png',
    3: 'common_35.png',
    4: 'common_36.png',
    5: 'common_37.png',
    6: 'common_32.png',
    7: 'common_382.png'
};

const BANNERS = [
    { key: 'NORMAL', btn: 'Button_select', text: 'Text_nomel_call', bannerId: 1, label: 'Cơ bản', desc: 'Triệu hồi 1–5★ (1 lượt miễn phí/ngày · +1 điểm/lượt)' },
    { key: 'PREMIUM', btn: 'Button_select_high', text: 'Text_high_call', bannerId: 5, label: 'Cao cấp', desc: 'Triệu hồi 3–5★ (10 lượt chắc chắn 5★ · +20 điểm/lượt)' },
    { key: 'FRIENDSHIP', btn: 'Button_select_friend', text: 'Text_friend_call', bannerId: 3, label: 'Tình bạn', desc: 'Triệu hồi 2–5★ bằng Điểm Tình Bạn (+2 điểm/lượt)' }
];

const fmtHms = (sec) => {
    const s = Math.max(0, Math.floor(sec));
    return [Math.floor(s / 3600), Math.floor((s % 3600) / 60), s % 60]
        .map(v => String(v).padStart(2, '0')).join(':');
};

function tabHighlight(btn, active) {
    if (!btn) return;
    btn.style.filter = active ? 'brightness(1.2) drop-shadow(0 0 8px #ffd36b)' : 'brightness(.82)';
}

function setCardImg(el, modelId) {
    if (!el || !modelId) return;
    const primary = `${ICON_BASE}HeroRewardHead/herorewardhead_${modelId}.png`;
    const fallback = `${ICON_BASE}HeroHead/herohead_${modelId}.png`;
    el.style.backgroundSize = 'cover';
    el.style.backgroundPosition = 'center';
    el.style.backgroundImage = `url('${primary}'), url('${fallback}')`;
}

function renderObtainCard(cardEl, pull, delayMs) {
    if (!cardEl || !pull) return;
    const q = pull.rareFiveStar ? 6 : Math.max(1, Math.min(5, Number(pull.stars || 3)));
    const qBg = cardEl.querySelector('[data-n="Image_quality_bg"]');
    if (qBg) qBg.style.backgroundImage = `url('${ICON_BASE}CallCard/quality_${q}.png')`;

    setCardImg(cardEl.querySelector('[data-n="Image_hero"]'), pull.modelId);

    for (let s = 1; s <= 5; s++) {
        const sp = cardEl.querySelector(`[data-n="Panel_star_${s}"]`);
        if (sp) sp.classList.toggle('hvu-hide', s !== Math.max(1, Math.min(5, Number(pull.stars || 1))));
    }

    const raceEl = cardEl.querySelector('[data-n="Image_race_type"]');
    const raceIcon = RACE_ICONS[pull.race];
    if (raceEl && raceIcon) raceEl.style.backgroundImage = `url('${uiTex(raceIcon)}')`;

    const nameEl = cardEl.querySelector('[data-n="Text_hero_name"]');
    if (nameEl) {
        nameEl.textContent = pull.originalName || pull.name || `#${pull.originalHeroId}`;
        nameEl.style.color = pull.stars >= 5 ? '#ffe36b' : '#ffffff';
        nameEl.style.background = 'rgba(14,10,24,.78)';
        nameEl.style.borderRadius = '6px';
        nameEl.style.padding = '1px 6px';
        nameEl.style.textShadow = '0 1px 2px #000';
    }

    // Ẩn Image_more (texture gốc dịch nhầm "LỖI"), thay bằng huy hiệu NEW chuẩn
    const more = cardEl.querySelector('[data-n="Image_more"]');
    if (more) more.classList.add('hvu-hide');
    cardEl.querySelectorAll('.cl-new-pill').forEach(x => x.remove());
    if (pull.isNew) {
        const pill = document.createElement('div');
        pill.className = 'hvu hvu-text cl-new-pill';
        pill.style.cssText = 'right:4px;top:4px;bottom:auto;width:auto;height:22px;padding:0 7px;border-radius:10px;background:linear-gradient(#ff6a3d,#d62828);border:1px solid #ffe48a;color:#fff;font-size:13px;font-weight:900;z-index:5;text-shadow:0 1px 2px #000';
        pill.textContent = 'NEW';
        cardEl.appendChild(pill);
    }

    if (pull.stars >= 5) {
        cardEl.style.filter = pull.rareFiveStar
            ? 'drop-shadow(0 0 14px #ff5ef0)'
            : 'drop-shadow(0 0 12px #ffd84d)';
    } else {
        cardEl.style.filter = '';
    }

    if (delayMs > 0) {
        cardEl.style.opacity = '0';
        cardEl.style.transform = 'scale(0.82)';
        cardEl.style.transition = 'opacity .22s ease, transform .22s ease';
        setTimeout(() => {
            cardEl.style.opacity = '1';
            cardEl.style.transform = 'scale(1)';
        }, delayMs);
    } else {
        cardEl.style.opacity = '1';
        cardEl.style.transform = 'scale(1)';
    }
}

async function openObtainModal(result, { bannerKey, count, skipAnim, onAgain }) {
    const ui = await openHvbvScreen('UIObtain', { touchClose: false });
    const pulls = result?.pulls || [];
    const isTen = pulls.length > 1;

    ui.show('Panel_ten', isTen);
    ui.show('Panel_one', !isTen);
    ui.hide('Panel_cost');
    ui.hide('Text_tips');

    if (isTen) {
        for (let i = 1; i <= 10; i++) {
            const card = ui.el(`Panel_card_${i}`);
            const p = pulls[i - 1];
            if (!card) continue;
            card.classList.toggle('hvu-hide', !p);
            if (p) renderObtainCard(card, p, skipAnim ? 0 : (i - 1) * 75);
        }
    } else if (pulls[0]) {
        renderObtainCard(ui.el('Panel_card'), pulls[0], 0);
    }

    const againBtn = ui.el('Button_again');
    if (againBtn) {
        const allowAgain = Boolean(onAgain && bannerKey && bannerKey !== 'LUCKY_BOX' && bannerKey !== 'TUTORIAL');
        againBtn.classList.toggle('hvu-hide', !allowAgain);
        ui.text('Text_again', `Thêm ${count} lần`);
        if (allowAgain) {
            ui.click(againBtn, () => {
                ui.close();
                onAgain();
            });
        }
    }

    ui.click('Button_sure', () => ui.close());
    return ui;
}

export async function openSummon() {
    const ui = await openHvbvScreen('UICall', { touchClose: false });

    ['Button_recommend', 'Button_gift', 'Panel_gift_effect', 'ListView_choose',
        'Image_call_title', 'Text_call_num', 'Text_2', 'Imaget_call_one_show', 'Imaget_call_ten_show']
        .forEach(n => ui.all(n).forEach(e => ui.hide(e)));

    let selectedBanner = 'PREMIUM';
    let skipAnim = false;
    let summonState = null;
    let collectionCount = { owned: 0, total: 95 };
    let timer = null;
    let resetEpochSec = 0;

    const closeAll = () => {
        if (timer) { clearInterval(timer); timer = null; }
        ui.close();
    };
    ui.all('Button_back').forEach(b => ui.click(b, closeAll));

    const jumpCb = ui.el('CheckBox_jump');
    if (jumpCb) {
        ui.text('Text_jump', 'Bỏ qua hoạt ảnh');
        jumpCb.style.cursor = 'pointer';
        jumpCb.style.pointerEvents = 'auto';
        jumpCb.onclick = (ev) => {
            ev.stopPropagation();
            skipAnim = !skipAnim;
            jumpCb.style.filter = skipAnim ? 'brightness(1.25) drop-shadow(0 0 6px #ffd36b)' : '';
            showToast(skipAnim ? 'Đã bật bỏ qua hoạt ảnh triệu hồi' : 'Đã tắt bỏ qua hoạt ảnh');
        };
    }

    ui.click('Button_mark', () => {
        showToast('Cao cấp: 5★ 10% (10 lượt chắc chắn 5★, 140 lượt chắc chắn 5★ hiếm) · Thường: 1–5★ · Tình bạn: 2–5★ · 1000 điểm đổi 5★.');
    });

    BANNERS.forEach(b => {
        ui.text(b.text, b.label);
        ui.click(b.btn, () => {
            selectedBanner = b.key;
            draw();
        });
    });

    async function load() {
        const [st, col] = await Promise.all([
            GameApi.getOriginalHeroSummonState(),
            GameApi.getOriginalHeroCollection()
        ]);
        summonState = st;
        const playableTotal = (col?.heroes || []).filter(h => h.source?.playable === true).length || 95;
        collectionCount = { owned: Number(col?.ownedHeroes || 0), total: playableTotal };
        resetEpochSec = Math.floor(Date.now() / 1000) + Number(st?.secondsUntilDailyReset || 0);
        draw();
    }

    function updateCountdown() {
        if (!summonState) return;
        const left = Math.max(0, resetEpochSec - Math.floor(Date.now() / 1000));
        ui.text('Text_times', summonState.normalFreeAvailable ? 'Miễn phí!' : `${fmtHms(left)} miễn phí`);
        ui.text('Text_times_high', summonState.premiumFreeAvailable ? 'Miễn phí!' : `${fmtHms(left)} miễn phí`);
    }

    function setCostBadge(panelName, iconKey, text) {
        const panel = ui.el(panelName);
        if (!panel) return;
        panel.classList.remove('hvu-hide');
        const ic = panel.querySelector('[data-n="Image_expends_icon"]');
        if (ic) {
            const src = iconKey ? packIcon(iconKey, 36) : '';
            ic.style.backgroundImage = '';
            ic.innerHTML = src || '';
        }
        const num = panel.querySelector('[data-n="Text_cost_num"]');
        if (num) num.textContent = text;
    }

    function draw() {
        if (!summonState) return;
        const st = summonState;
        const cur = BANNERS.find(b => b.key === selectedBanner) || BANNERS[1];

        BANNERS.forEach(b => tabHighlight(ui.el(b.btn), b.key === selectedBanner));
        updateCountdown();

        // Số dư chính ở thanh trên
        const expIcon = ui.el('Image_expends_icon');
        if (selectedBanner === 'NORMAL') {
            if (expIcon) { expIcon.style.backgroundImage = ''; expIcon.innerHTML = packIcon('item:NORMAL_SUMMON_TICKET', 38) || ''; }
            ui.text('Text_expends_num', `${fmtCompact(st.normalTickets)} Vé Thường`);
        } else if (selectedBanner === 'FRIENDSHIP') {
            if (expIcon) { expIcon.style.backgroundImage = ''; expIcon.innerHTML = packIcon('cur:FRIENDSHIP', 38) || ''; }
            ui.text('Text_expends_num', `${fmtCompact(st.friendshipPoints)} Tình Bạn`);
        } else {
            if (expIcon) { expIcon.style.backgroundImage = ''; expIcon.innerHTML = packIcon('item:SUMMON_TICKET', 38) || ''; }
            ui.text('Text_expends_num', `${fmtCompact(st.premiumTickets)} Vé · ${fmtCompact(st.gems)} KC`);
        }

        // Pity 5★ & mô tả banner
        const isPremium = selectedBanner === 'PREMIUM';
        ui.show('Panel_first_reward', isPremium);
        if (isPremium) {
            ui.text('Text_first_reward_times', String(st.pullsUntilGuaranteedFiveStar));
            ui.text('Text_first_reward_des_1', 'lượt nữa chắc chắn');
            ui.text('Text_first_hero_star', '5★');
            ui.text('Text_first_reward_des_2', `(Hiếm: ${st.ssPityCounter}/${st.ssPityThreshold})`);
        }
        const descEl = ui.text('Text_1', `${cur.desc} · Sở hữu ${collectionCount.owned}/${collectionCount.total} tướng gốc`);
        if (descEl) {
            descEl.style.left = '24px';
            descEl.style.width = '672px';
            descEl.style.maxWidth = '672px';
            descEl.style.fontSize = '14px';
            descEl.style.whiteSpace = 'normal';
            descEl.style.lineHeight = '1.3';
            descEl.style.textAlign = 'center';
            descEl.style.justifyContent = 'center';
        }

        // Rương điểm triệu hồi (TAB_WildCatchLucky: 1000 điểm → DropID 2053)
        ui.text('Text_rate', `${fmtCompact(st.summonPoints)}/${fmtCompact(st.luckyGoal)}`);
        const boxBtn = ui.el('Button_box');
        if (boxBtn) {
            boxBtn.style.filter = st.canRedeemLucky ? 'brightness(1.22) drop-shadow(0 0 12px #ffd84d)' : '';
        }

        // Nút quay x1 & x10
        if (st.tutorialFirstSummonAvailable) {
            ui.text('Text_friend_recruit10', 'Nhận tướng đầu (Miễn phí)');
            setCostBadge('Imaget_call_one_bg', null, 'Miễn phí');
        } else if (selectedBanner === 'NORMAL') {
            ui.text('Text_friend_recruit10', st.normalFreeAvailable ? 'Triệu hồi miễn phí' : 'Triệu hồi 1 lần');
            setCostBadge('Imaget_call_one_bg', st.normalFreeAvailable ? null : 'item:NORMAL_SUMMON_TICKET',
                st.normalFreeAvailable ? 'Miễn phí' : `${st.normalSingleTickets}`);
            setCostBadge('Imaget_call_ten_bg', 'item:NORMAL_SUMMON_TICKET', `${st.normalTenTickets}`);
        } else if (selectedBanner === 'FRIENDSHIP') {
            ui.text('Text_friend_recruit10', 'Triệu hồi 1 lần');
            setCostBadge('Imaget_call_one_bg', 'cur:FRIENDSHIP', `${st.friendSinglePoints}`);
            setCostBadge('Imaget_call_ten_bg', 'cur:FRIENDSHIP', `${st.friendTenPoints}`);
        } else {
            ui.text('Text_friend_recruit10', st.premiumFreeAvailable ? 'Triệu hồi miễn phí' : 'Triệu hồi 1 lần');
            if (st.premiumFreeAvailable) {
                setCostBadge('Imaget_call_one_bg', null, 'Miễn phí');
            } else if (st.premiumTickets >= st.premiumSingleTickets) {
                setCostBadge('Imaget_call_one_bg', 'item:SUMMON_TICKET', `${st.premiumSingleTickets}`);
            } else {
                setCostBadge('Imaget_call_one_bg', 'cur:GEMS', `${st.premiumSingleGems}`);
            }
            if (st.premiumTickets >= st.premiumTenTickets) {
                setCostBadge('Imaget_call_ten_bg', 'item:SUMMON_TICKET', `${st.premiumTenTickets}`);
            } else {
                const needGems = (st.premiumTenTickets - st.premiumTickets) * st.premiumTenGemsPerTicket;
                setCostBadge('Imaget_call_ten_bg', 'cur:GEMS', st.premiumTickets > 0
                    ? `${st.premiumTickets}V+${fmtCompact(needGems)}`
                    : `${fmtCompact(needGems)}`);
            }
        }
        ui.text('Text_call_ten', 'Triệu hồi 10 lần');
        ui.show('Image_sale', isPremium);
        ui.text('Text_sale', '-10%');
    }

    async function doPull(count) {
        if (!summonState) return;
        const st = summonState;

        // Phần thưởng hướng dẫn đầu tiên cố định (Angewomon 12516) khi chưa có tướng gốc nào
        if (count === 1 && st.tutorialFirstSummonAvailable) {
            await withActionLock(async () => {
                try {
                    const reward = await GameApi.grantOriginalHeroTutorialFirstSummon();
                    document.dispatchEvent(new Event('classic:original-heroes-changed'));
                    await refreshState();
                    await load();
                    await openObtainModal({
                        pulls: [{
                            originalHeroId: reward.originalHeroId,
                            name: reward.name,
                            stars: reward.stars,
                            race: 5,
                            modelId: `${reward.originalHeroId}1`,
                            isNew: true,
                            rareFiveStar: false
                        }]
                    }, { bannerKey: 'TUTORIAL', count: 1, skipAnim: true });
                    showToast(`Đã nhận ${reward.name} — vào Bày Trận để xếp đội hình!`);
                } catch (e) { showToast(e.message || 'Không nhận được tướng đầu tiên', true); }
            });
            return;
        }

        // Xác nhận khi Banner Cao cấp sẽ trừ Kim Cương (giống UICall.lua:247 & 284)
        if (selectedBanner === 'PREMIUM') {
            let needGems = 0;
            if (count === 1 && !st.premiumFreeAvailable && st.premiumTickets < st.premiumSingleTickets) {
                needGems = st.premiumSingleGems;
            } else if (count === 10 && st.premiumTickets < st.premiumTenTickets) {
                needGems = (st.premiumTenTickets - st.premiumTickets) * st.premiumTenGemsPerTicket;
            }
            if (needGems > 0) {
                const ok = await openComicConfirmModal({
                    ribbonPrefix: 'Triệu Hồi', ribbonAccent: 'Cao Cấp',
                    title: `Xác nhận dùng ${fmtCompact(needGems)} Kim Cương?`,
                    desc: count === 10 && st.premiumTickets > 0
                        ? `Dùng ${st.premiumTickets} Vé Cao Cấp + ${fmtCompact(needGems)} Kim Cương để triệu hồi x10 (chắc chắn có ít nhất 1 tướng 5★).`
                        : `Dùng ${fmtCompact(needGems)} Kim Cương để triệu hồi x${count}.`,
                    confirmLabel: 'Triệu hồi', confirmTone: 'yellow'
                });
                if (!ok) return;
            }
        }

        await withActionLock(async () => {
            try {
                const res = await GameApi.pullOriginalHeroSummon(selectedBanner, count);
                summonState = res.state;
                document.dispatchEvent(new Event('classic:original-heroes-changed'));
                await refreshState();
                await load();
                await openObtainModal(res, {
                    bannerKey: selectedBanner,
                    count,
                    skipAnim,
                    onAgain: () => doPull(count)
                });
            } catch (e) {
                showToast(e.message || 'Không thể triệu hồi', true);
            }
        });
    }

    ui.click('Button_call_one', () => doPull(1));
    ui.click('Button_call_ten', () => doPull(10));

    ui.click('Button_box', async () => {
        if (!summonState) return;
        if (!summonState.canRedeemLucky) {
            showToast(`Cần đủ ${summonState.luckyGoal} điểm triệu hồi để đổi rương 5★ (hiện có ${summonState.summonPoints}).`);
            return;
        }
        const ok = await openComicConfirmModal({
            ribbonPrefix: 'Rương Điểm', ribbonAccent: '5★',
            title: `Đổi ${summonState.luckyGoal} điểm lấy 1 anh hùng 5★?`,
            desc: 'Triệu hồi chắc chắn 1 tướng 5★ ngẫu nhiên từ pool DropID 2053 của APK.',
            confirmLabel: 'Đổi ngay', confirmTone: 'yellow'
        });
        if (!ok) return;
        await withActionLock(async () => {
            try {
                const res = await GameApi.redeemOriginalHeroSummonLucky();
                summonState = res.state;
                document.dispatchEvent(new Event('classic:original-heroes-changed'));
                await refreshState();
                await load();
                await openObtainModal(res, { bannerKey: 'LUCKY_BOX', count: 1, skipAnim: false });
            } catch (e) { showToast(e.message || 'Không thể đổi rương điểm', true); }
        });
    });

    await load();
    timer = setInterval(updateCountdown, 1000);
    return ui;
}
