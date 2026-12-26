// Classic — Tấn Công Thứ Nguyên (UIReverse.csb + UIReverseHurtReward.csb gốc):
// Săn Boss gốc theo TAB_BossLevel / TAB_BossLevelReward (/api/original/boss/**).
import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRewardModal, openRuleModal } from '../core/confirm.js';
import { ICON, addDot, column, css, gray, itemOf, num, rowClone, standOn } from '../core/mode-ui.js';
import { fmtCompact, refreshState, showToast, state } from '../core/state.js';
import { itemCell, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { playBattle } from './battle.js';
import { openInfoTips } from './itemtips.js';
import { openLine } from './line.js';
import { openShopCentre } from './misc.js';
import { openRankDetail } from './rank.js';
import { openVideo } from './video.js';

// Luật 33 — Tấn Công Thứ Nguyên (TAB_Rule[33] -> TAB_Describe[1252, 1546])
const BOSS_RULE_SECTIONS = [
    {
        heading: 'Quy tắc Tấn Công Thứ Nguyên (Luật 33)',
        lines: [
            '1. Từ ngày 7 mở server, người chơi cấp 60 trở lên có thể tham gia thí luyện Tấn Công Thứ Nguyên (bản chơi đơn mở tự do để trải nghiệm).',
            '2. Sau khi làm mới BOSS, mỗi người mỗi ngày được miễn phí khiêu chiến 2 lần Tấn Công Thứ Nguyên và có thể dùng Kim Cương mua thêm 2 lượt (100 / 200 KC).',
            '3. Tổng sát thương tạo thành với BOSS trong ngày sẽ tính gộp ở BXH; tổng kết ngày sẽ gửi thưởng xếp hạng qua Thư hệ thống (TAB_Mail[26]).',
            '4. Sau khi qua ngày mới (00:00), lượt đánh, sát thương ngày và 11 mốc thưởng sát thương sẽ làm mới.',
            '5. Điểm Tấn Công (8037) nhận được có thể đổi các vật phẩm quý ở Tiệm Tấn Công Thứ Nguyên (Shop #23).',
            '6. Đạt các mốc sát thương tích lũy trong ngày sẽ mở khóa 11 rương thưởng ngày theo TAB_BossLevelReward.',
        ],
    },
];

const ITEM_ICON = `${ICON}Item/item_`;
const awardText = (award) => (award || []).slice(0, 6).map(a => `${a.name} ×${num(a.count)}`).join(' • ') || 'không có vật phẩm';

let activeUi = null;
let rewardUi = null;
let fx = null;
let bossOverview = null;
let rankBoard = null;
let bossCatalogPromise = null;
let bossCatalog = null;
let mountedModelId = 0;
let busy = false;
let battleRun = 0;

function loadBossCatalog() {
    bossCatalogPromise ||= fetch('/classic/data/original-boss.json')
        .then(r => (r.ok ? r.json() : null))
        .then(d => { bossCatalog = d; return d; })
        .catch(() => null);
    return bossCatalogPromise;
}

function getBossSkills(bracketId) {
    const levels = bossCatalog?.levels || [];
    const lv = levels.find(x => Number(x.id) === Number(bracketId)) || levels[0];
    const skillsMap = bossCatalog?.skills || {};
    return (lv?.showSkills || []).map((sid) => {
        const raw = skillsMap[String(sid)];
        if (!Array.isArray(raw)) return null;
        return {
            id: sid,
            icon: raw[3],
            name: raw[18] || `Kỹ năng #${sid}`,
            desc: String(raw[14] || '').replace(/[{}]/g, ''),
        };
    }).filter(Boolean);
}

function renderBoss() {
    if (!activeUi) return;
    const ui = activeUi;
    const boss = bossOverview;

    if (!boss) {
        css(ui.text('Text_boss_name', 'Đang tải Boss...'), { whiteSpace: 'nowrap', justifyContent: 'center' });
        css(ui.text('Text_times', 'Đang tải dữ liệu Tấn Công Thứ Nguyên...'), { whiteSpace: 'nowrap', justifyContent: 'center' });
        css(ui.text('Text_blood', '...'), { whiteSpace: 'nowrap', justifyContent: 'center' });
        css(ui.text('Text_frequency', '0/0'), { whiteSpace: 'nowrap' });
        css(ui.text('Text_cost', 'Lượt mua còn: 0'), { whiteSpace: 'nowrap' });
        return;
    }

    const attemptsLeft = Math.max(0, Number(boss.attemptsLeft || 0));
    const freeTotal = Math.max(1, Number(boss.freeAttemptsTotal || 2));
    const buyLeft = Math.max(0, Number(boss.buyLimit || 0) - Number(boss.buyUsed || 0));
    const nextBuyCost = Number(boss.nextBuyCost ?? -1);
    const dailyDamage = Math.max(0, Number(boss.dailyDamage || 0));
    const milestones = boss.milestones || [];
    const claimableCount = milestones.filter(m => m.claimable).length;

    // Tiêu đề, tên Boss, trạng thái
    const bossTitle = `${boss.bossName || 'Kurumi'} Lv.${boss.boss?.level || 205}`;
    css(ui.text('Text_boss_name', bossTitle), { whiteSpace: 'nowrap', justifyContent: 'center' });
    css(ui.text('Text_times', `LC: ${fmtCompact(boss.boss?.fightValue)} • Kỷ lục: ${fmtCompact(boss.bestDamage)} ST`), {
        whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '18px',
    });

    // Chữ các nút trái
    css(ui.text('Text_rank', 'BXH Boss'), { whiteSpace: 'nowrap', justifyContent: 'center' });
    css(ui.text('Text_shop', 'Tiệm TC'), { whiteSpace: 'nowrap', justifyContent: 'center' });

    // Mô hình Spine của Boss
    const modelId = Number(boss.shapeId || boss.boss?.shapeId || 425091);
    if (fx && modelId && mountedModelId !== modelId) {
        mountedModelId = modelId;
        standOn(fx, modelId, 368, 668, 0.56, () => activeUi === ui);
    }

    // Kỹ năng Boss (ListView_skill)
    const skillList = ui.el('ListView_skill');
    const skills = getBossSkills(boss.bracketId);
    if (skillList) {
        css(skillList, {
            display: 'flex', flexDirection: 'row', flexWrap: 'nowrap',
            justifyContent: 'center', alignItems: 'center', gap: '14px', overflow: 'visible',
        });
        skillList.replaceChildren(...skills.map((sk) => {
            const c = ui.clone('Panel_skill');
            css(c.root, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto', width: '96px', height: '96px' });
            const frame = c.el('Image_38');
            if (frame) {
                css(frame, { left: '0', bottom: '0', width: '96px', height: '96px', transform: 'none' });
                const img = document.createElement('img');
                img.src = `${ICON}Skill/skill_${sk.icon}.png`;
                img.alt = sk.name;
                img.style.cssText = 'position:absolute;inset:7px;width:calc(100% - 14px);height:calc(100% - 14px);border-radius:10px;object-fit:cover;pointer-events:none';
                frame.replaceChildren(img);
            }
            c.click(c.root, () => openInfoTips({
                cell: itemCell({ icon: `${ICON}Skill/skill_${sk.icon}.png`, quality: 5, count: '', size: 110 }),
                name: sk.name,
                sub: 'Kỹ năng Boss Thứ Nguyên',
                blocks: [['Mô tả', sk.desc || 'Kỹ năng đặc trưng của Boss Thứ Nguyên.']],
            }));
            return c.root;
        }));
    }

    // Bảng xếp hạng mini góc phải (Top 3)
    const rankList = ui.el('ListView_level_rank');
    const entries = (rankBoard?.entries || []).slice(0, 3);
    ui.show('Text_no', entries.length === 0);
    if (entries.length === 0) {
        css(ui.text('Text_no', 'Chưa có hạng'), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '18px' });
    }
    if (rankList) {
        const rows = entries.map((e, i) => {
            const r = rowClone(ui, 'Panel_player_rank');
            r.img('Image_rank_num', uiTex(`number_${Math.min(3, i + 1)}.png`));
            css(r.text('Text_player_name', e.name || 'Người chơi'), {
                whiteSpace: 'nowrap', width: '118px', overflow: 'hidden', textOverflow: 'ellipsis', fontSize: '16px',
            });
            css(r.text('Text_hurt_num', `${fmtCompact(e.score)} ST`), {
                whiteSpace: 'nowrap', width: '118px', fontSize: '15px',
            });
            return r.root;
        });
        column(rankList, rows);
    }

    // Thanh tiến độ mốc sát thương ngày
    css(ui.text('Text_all_hurt', 'Sát Thương Tích Lũy Ngày'), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '26px' });
    css(ui.text('Text_des', 'Đạt mốc sát thương ngày nhận 11 rương thưởng'), {
        whiteSpace: 'nowrap', fontSize: '18px', left: '46px', width: '496px',
    });

    const nextMs = milestones.find(m => dailyDamage < Number(m.damageThreshold || 0)) || milestones[milestones.length - 1];
    const targetDmg = Math.max(1, Number(nextMs?.damageThreshold || 1));
    const pct = Math.min(100, Math.max(0, (dailyDamage / targetDmg) * 100));
    const bar = ui.el('LoadingBar_blood');
    if (bar) {
        const fill = bar.firstElementChild || bar;
        fill.style.width = `${pct.toFixed(1)}%`;
    }
    css(ui.text('Text_blood', `${fmtCompact(dailyDamage)} / ${fmtCompact(targetDmg)} ST`), {
        whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '19px',
    });

    // Nút Chi tiết thưởng / Nhận thưởng mốc ST
    const rewardBtn = ui.el('Button_reward_show');
    if (rewardBtn) {
        css(ui.text('Text_reward_show', claimableCount > 0 ? `Nhận (${claimableCount})` : 'Mốc thưởng'), {
            whiteSpace: 'nowrap', left: '0', width: '98px', justifyContent: 'flex-end', transform: 'none', fontSize: '18px',
            color: claimableCount > 0 ? '#b91c1c' : '#169d42',
        });
        addDot(rewardBtn, claimableCount > 0, -2, -2);
    }

    // Nút Săn Boss (Button_fight)
    const fightBtn = ui.el('Button_fight');
    if (fightBtn) {
        const canFight = attemptsLeft > 0;
        const canBuy = !canFight && buyLeft > 0 && nextBuyCost >= 0;
        fightBtn.classList.toggle('hvu-disabled', busy || (!canFight && !canBuy));
        gray(fightBtn, !canFight && !canBuy);
        css(ui.text('Text_fight', canFight ? 'Săn Boss' : canBuy ? `Mua (${nextBuyCost} KC)` : 'Hết lượt'), {
            whiteSpace: 'nowrap', left: '0', width: '162px', justifyContent: 'center', transform: 'none',
            fontSize: canBuy ? '20px' : '24px',
        });
    }

    // Nút phụ (Button_raiding) -> Xem Video Săn Boss
    const videoBtn = ui.el('Button_raiding');
    if (videoBtn) {
        gray(videoBtn, false);
        css(ui.text('Text_raiding', 'Xem Video'), {
            whiteSpace: 'nowrap', left: '0', width: '162px', justifyContent: 'center', transform: 'none', fontSize: '22px',
        });
    }

    // Lượt khiêu chiến & mua lượt (Panel_cost)
    css(ui.text('Text_challenge', 'Lượt săn Boss: '), { whiteSpace: 'nowrap', fontSize: '18px' });
    css(ui.text('Text_frequency', `${attemptsLeft}/${freeTotal}`), { whiteSpace: 'nowrap', fontSize: '19px' });
    css(ui.text('Text_cost', `Lượt mua còn: ${buyLeft}`), {
        whiteSpace: 'nowrap', fontSize: '17px', color: buyLeft > 0 ? '#169d42' : '#6b7280',
    });
    const buyBtn = ui.el('Button_buy');
    if (buyBtn) {
        const canBuyMore = buyLeft > 0 && nextBuyCost >= 0;
        buyBtn.classList.toggle('hvu-disabled', busy || !canBuyMore);
        gray(buyBtn, !canBuyMore);
    }

    renderMilestonesModal();
}

function renderMilestonesModal() {
    if (!rewardUi || !bossOverview) return;
    const ui = rewardUi;
    const milestones = bossOverview.milestones || [];
    const list = ui.el('ListView_chapter_reward');
    if (!list) return;

    const rows = milestones.map((m) => {
        const r = rowClone(ui, 'Panel_get_item');
        css(r.text('BitmapFontLabel_hurt', `${fmtCompact(m.damageThreshold)}`), {
            whiteSpace: 'nowrap', fontSize: '26px', left: '94px', justifyContent: 'center',
        });

        const badge = r.el('Image_now_hurt');
        if (badge) {
            ui.show(badge, Boolean(m.claimable));
            if (m.claimable) {
                css(r.text('Text_now_hurt', 'Có thể nhận'), { whiteSpace: 'nowrap', fontSize: '15px' });
            }
        }

        const itemList = r.el('ListView_reward');
        if (itemList) {
            css(itemList, {
                display: 'flex', flexDirection: 'row', flexWrap: 'nowrap', alignItems: 'center',
                gap: '8px', width: '360px', overflow: 'visible',
            });
            itemList.replaceChildren(...(m.rewards || []).slice(0, 3).map(it => itemOf(it, 96)));
        }

        // Nút Nhận thưởng / Đã nhận / Chưa đạt bên phải mỗi mốc
        let btn = r.root.querySelector('.rev-claim-btn');
        if (!btn) {
            btn = document.createElement('button');
            btn.type = 'button';
            btn.className = 'rev-claim-btn hvu-clickable';
            r.root.appendChild(btn);
        }
        const canClaim = Boolean(m.claimable);
        btn.disabled = busy || !canClaim;
        btn.textContent = m.claimed ? 'Đã nhận' : canClaim ? 'Nhận' : 'Chưa đạt';
        btn.style.cssText = 'position:absolute;right:18px;bottom:29px;width:118px;height:48px;border-radius:10px;'
            + 'font:800 18px/1 HVBV-UTM,sans-serif;cursor:pointer;pointer-events:auto;box-sizing:border-box;'
            + (canClaim
                ? 'background:linear-gradient(180deg,#22c55e,#15803d);border:2px solid #fef08a;color:#fff;text-shadow:0 1px 2px #000;'
                : 'background:#64748b;border:2px solid #94a3b8;color:#e2e8f0;opacity:.75;cursor:default;');
        btn.onclick = (ev) => {
            ev.stopPropagation();
            if (!busy && canClaim) claimBossMilestone(m.damageThreshold);
        };

        return r.root;
    });

    column(list, rows);
}

async function openMilestonesModal() {
    if (!bossOverview) return;
    closeMilestonesModal();
    const ui = await openHvbvScreen('UIReverseHurtReward', {
        touchClose: true,
        onClose: () => { if (rewardUi === ui) rewardUi = null; },
    });
    rewardUi = ui;
    ['Panel_goods', 'Panel_get_item'].forEach(n => ui.hide(n));
    ui.click('Panel_touch', closeMilestonesModal);
    css(ui.text('Text_des_1', 'Mốc S.Thương'), { whiteSpace: 'nowrap', justifyContent: 'center' });
    css(ui.text('Text_des_2', 'Phần thưởng'), { whiteSpace: 'nowrap', justifyContent: 'center' });
    renderMilestonesModal();
}

function closeMilestonesModal() {
    rewardUi?.close();
    rewardUi = null;
}

function openBossInfoModal() {
    const boss = bossOverview;
    if (!boss) return;
    const everyLines = (boss.everyReward || []).map(it => `• ${it.name} ×${num(it.count)}`);
    openRuleModal({
        title: `${boss.bossName || 'Kurumi'} • Bậc ${boss.bracketId || 1}`,
        sections: [
            {
                heading: 'Thông tin Boss',
                lines: [
                    `Cấp độ: Lv.${boss.boss?.level || 205} • Lực chiến: ${fmtCompact(boss.boss?.fightValue)}`,
                    boss.description || 'Boss Tấn Công Thứ Nguyên. Gây sát thương tích lũy trong ngày để nhận thưởng.',
                ],
            },
            {
                heading: 'Thưởng mỗi lượt khiêu chiến',
                lines: everyLines.length ? everyLines : ['Không có vật phẩm.'],
            },
        ],
    });
}

async function loadOverview() {
    try {
        const [boss, rank] = await Promise.all([
            GameApi.getOriginalBoss(),
            GameApi.getRankBoard('BOSS').catch(() => null),
            loadBossCatalog(),
        ]);
        bossOverview = boss;
        rankBoard = rank;
        renderBoss();
        window.dispatchEvent(new Event('hvbv:refresh-adventure-dot'));
        window.dispatchEvent(new Event('hvbv:refresh-mail-dot'));
    } catch (e) {
        showToast(e.message || 'Không tải được dữ liệu Tấn Công Thứ Nguyên', true);
        renderBoss();
    }
}

async function openBossLine() {
    if (busy) return;
    try {
        await openLine({
            lineupType: 10,
            titleOverride: 'Đội Hình Săn Boss Thứ Nguyên',
            onBattle: () => fightBoss(),
        });
    } catch (e) {
        showToast(e.message || 'Không mở được đội hình Săn Boss', true);
    }
}

async function fightBoss() {
    if (busy) return;
    busy = true;
    const runId = ++battleRun;
    renderBoss();
    try {
        const res = await GameApi.challengeOriginalBoss();
        const battle = res?.battle;
        if (!battle || !Array.isArray(battle.initialUnits) || !Array.isArray(battle.events)) {
            throw new Error('Dữ liệu trận Săn Boss không hợp lệ.');
        }
        if (res.overview) bossOverview = res.overview;
        const report = { ...battle, originalAward: res.award };
        await playBattle(report, {
            host: document.getElementById('classicRoot'),
            ground: 6002,
            title: report.stageTitle || 'Tấn Công Thứ Nguyên',
            playerName: state.data?.profile?.username || 'Bạn',
            onClose: async () => {
                await refreshState();
                await loadOverview();
                window.dispatchEvent(new Event('hvbv:refresh-adventure-dot'));
                window.dispatchEvent(new Event('hvbv:refresh-mission-dot'));
                showToast(`Gây ${num(res.damageDealt)} ST • Thưởng: ${awardText(res.award)}`);
            },
            onReplay: async () => {
                await refreshState();
                if (runId !== battleRun) return;
                busy = false;
                await fightBoss();
            },
        });
    } catch (e) {
        if (String(e?.message || '').includes('Chưa bày trận')) {
            showToast('Chưa bày trận — hãy xếp đội hình trước khi săn Boss.', true);
            await openLine({ lineupType: 10, titleOverride: 'Đội Hình Săn Boss Thứ Nguyên', onBattle: () => fightBoss() });
        } else {
            showToast(e.message || 'Không thể săn Boss', true);
        }
    } finally {
        if (runId === battleRun) {
            busy = false;
            renderBoss();
        }
    }
}

async function buyBossAttempt() {
    if (busy || !bossOverview) return;
    const cost = Number(bossOverview.nextBuyCost ?? -1);
    const buyLeft = Math.max(0, Number(bossOverview.buyLimit || 0) - Number(bossOverview.buyUsed || 0));
    if (buyLeft <= 0 || cost < 0) {
        showToast('Đã hết lượt mua Săn Boss hôm nay.', true);
        return;
    }
    const ok = await openComicConfirmModal({
        title: 'Mua lượt Săn Boss',
        desc: `Tốn ${num(cost)} Kim Cương để mua thêm 1 lượt khiêu chiến Tấn Công Thứ Nguyên? (Còn ${buyLeft} lượt mua hôm nay)`,
        confirmLabel: `Mua (${num(cost)} KC)`,
        cancelLabel: 'Huỷ',
    });
    if (!ok) return;
    busy = true;
    renderBoss();
    try {
        const res = await GameApi.buyOriginalBossAttempt();
        if (res?.overview) bossOverview = res.overview;
        await refreshState();
        window.dispatchEvent(new Event('hvbv:refresh-adventure-dot'));
        showToast(`Đã mua +1 lượt Săn Boss (-${num(res?.gemsSpent)} KC).`);
    } catch (e) {
        showToast(e.message || 'Không thể mua lượt Săn Boss', true);
    } finally {
        busy = false;
        renderBoss();
    }
}

async function claimBossMilestone(threshold) {
    if (busy) return;
    busy = true;
    renderBoss();
    try {
        const res = await GameApi.claimOriginalBossMilestone(Number(threshold));
        if (res?.overview) bossOverview = res.overview;
        await refreshState();
        window.dispatchEvent(new Event('hvbv:refresh-adventure-dot'));
        if (res?.award?.length) {
            await openRewardModal({
                title: `Thưởng Mốc ${num(threshold)} Sát Thương`,
                items: res.award.map(a => ({
                    itemId: a.itemId,
                    name: a.name,
                    count: a.count,
                    quality: a.quality || 3,
                    icon: `${ITEM_ICON}${a.icon || a.itemId}.png`,
                })),
            });
        } else {
            showToast(`Đã nhận mốc ${num(threshold)} ST: ${awardText(res?.award)}`);
        }
    } catch (e) {
        showToast(e.message || 'Không nhận được thưởng mốc Boss', true);
    } finally {
        busy = false;
        renderBoss();
    }
}

export async function openReverse() {
    closeReverse();
    mountedModelId = 0;
    const ui = await openHvbvScreen('UIReverse', {
        touchClose: false,
        onClose: () => {
            closeMilestonesModal();
            fx?.dispose();
            fx = null;
            mountedModelId = 0;
            if (activeUi === ui) activeUi = null;
        },
    });
    activeUi = ui;

    ['Panel_skill', 'Panel_player_rank'].forEach(n => ui.hide(n));

    // Lớp Spine hiển thị Boss nằm dưới các panel UI
    fx = createUiSpineOverlay(ui.root, 1, 1);
    [
        'Image_reverse_title', 'Image_times', 'Text_boss_name', 'Button_bosstips',
        'Button_rank', 'Button_shop', 'Panel_level_rank', 'Button_explain',
        'Panel_equip', 'Panel_cost',
    ].forEach(n => css(ui.el(n), { zIndex: 3 }));

    ui.click('Button_back', closeReverse);
    ui.click('Button_explain', () => openRuleModal({ title: 'Luật Săn Boss Thứ Nguyên', sections: BOSS_RULE_SECTIONS }));
    ui.click('Button_bosstips', openBossInfoModal);
    ui.click('Button_rank', () => openRankDetail('BOSS', 'BXH Tấn Công Thứ Nguyên'));
    ui.click('Text_look_hurt', () => openRankDetail('BOSS', 'BXH Tấn Công Thứ Nguyên'));
    ui.click('Button_shop', () => openShopCentre('boss'));
    ui.click('Button_reward_show', openMilestonesModal);
    ui.click('Button_buy', buyBossAttempt);
    ui.click('Button_raiding', () => openVideo('BOSS'));
    ui.click('Button_fight', () => {
        if (busy || !bossOverview) return;
        const attemptsLeft = Math.max(0, Number(bossOverview.attemptsLeft || 0));
        const buyLeft = Math.max(0, Number(bossOverview.buyLimit || 0) - Number(bossOverview.buyUsed || 0));
        if (attemptsLeft > 0) openBossLine();
        else if (buyLeft > 0 && Number(bossOverview.nextBuyCost ?? -1) >= 0) buyBossAttempt();
    });

    bossOverview = null;
    rankBoard = null;
    renderBoss();
    await loadOverview();
    return ui;
}

export function closeReverse() {
    closeMilestonesModal();
    activeUi?.close();
    activeUi = null;
}
