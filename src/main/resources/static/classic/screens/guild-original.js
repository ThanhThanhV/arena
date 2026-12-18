// Classic — C9 Bang Hội gốc (CSB gốc: UIGuildActive, UIGuildRed, UIGuildCopies, UIGuildBoss, UIGuildLog)
// Nối 100% /api/original/guild/** (TAB_GuildActive, TAB_GuildMembersLv, TAB_GuildRedEnvelope, TAB_GuildLevel, TAB_GuildBossLevel/Reward).

import { itemCell, openHvbvScreen } from '../engine/csb-ui.js';
import { HERO_SCALE, SpineStage } from '../engine/spine-stage.js';
import { GameApi } from '../core/api.js';
import { escapeHtml, fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { playBattle } from './battle.js';
import { openLine } from './line.js';

const ITEM_ICON = '/classic-game/res/icon/Item/item_';
const HERO_HEAD = '/classic-game/res/icon/HeroHead/herohead_';
const FALLBACK_BOSS_HEAD = `${HERO_HEAD}645021.png`;
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
const rwText = (items) => (items || []).map(x => `${x.name} ×${fmt(x.count)}`).join(' • ') || '';

function makeTitleRibbon(el, text) {
    if (!el) return;
    el.style.backgroundImage = 'none';
    el.innerHTML = `<div class="hvu hvu-text" style="inset:0;width:100%;height:100%;justify-content:center;align-items:center;font:900 24px HVBV-UTM,sans-serif;color:#fff6d6;text-shadow:0 2px 4px #1f0802;white-space:nowrap">${escapeHtml(text)}</div>`;
}

// =====================================================================
// 1. Sôi Nổi Guild — UIGuildActive.json (TAB_GuildActive + TAB_GuildMembersLv 1..50)
// =====================================================================
export async function openGuildActive(syncHall) {
    let data = await GameApi.getOriginalGuild();
    const ui = await openHvbvScreen('UIGuildActive', { touchClose: true });
    ['Panel_item', 'Panel_magic_ob_att', 'Panel_mission_show', 'Panel_des', 'ListView_magic_ob_att_0',
        'Text_reward_open', 'Text_rewardshow', 'Text_get_reward', 'Text_days'].forEach(n => ui.hide(n));
    makeTitleRibbon(ui.el('Image_title'), 'Sôi Nổi Guild');

    function render() {
        const a = data?.active;
        if (!a) return;
        ui.text('Text_guild_tips_1', 'Sôi nổi Guild');
        const desc = ui.text('Text_acitve_show', 'Hoàn thành nhiệm vụ tăng Sôi Nổi & mở thuộc tính đội');
        if (desc) {
            desc.style.left = '216px';
            desc.style.width = '420px';
            desc.style.fontSize = '16px';
            desc.style.color = '#4a280a';
            desc.style.textShadow = 'none';
        }
        ui.text('Text_guild_now_active', 'Điểm Sôi Nổi:');
        const nowNum = ui.text('Text_guild_now_num', fmt(a.activePoints));
        if (nowNum) nowNum.style.left = '484px';

        ui.text('Text_guild_tips_2', 'Sôi nổi cá nhân');
        ui.text('Text_active_lv', 'Cấp Sôi Nổi:');
        const lvNum = ui.text('Text_active_lv_num', `Lv.${a.memberLevel}/${a.maxLevel}`);
        if (lvNum) {
            lvNum.style.left = '178px';
            lvNum.style.whiteSpace = 'nowrap';
        }
        ui.text('Text_att_add', 'Thuộc tính toàn đội:');
        const lvRw = ui.text('Text_lv_reward', `Rương Lv.${Math.min(a.maxLevel, a.claimedLevel + 1)} (đã nhận ${a.claimedLevel}/${a.maxLevel})`);
        if (lvRw) lvRw.style.whiteSpace = 'nowrap';

        const pct = a.nextLevelPoints > 0 ? Math.min(100, Math.round((a.activePoints * 100) / a.nextLevelPoints)) : 100;
        ui.bar('LoadingBar_active', pct);
        const addNum = ui.text('Text_active_add_num', `${fmt(a.activePoints)} / ${fmt(a.nextLevelPoints)}`);
        if (addNum) {
            addNum.style.color = '#ffffff';
            addNum.style.fontWeight = '900';
            addNum.style.textShadow = '0 1px 3px #000, 0 0 4px #000, -1px 0 2px #000, 1px 0 2px #000';
            addNum.style.whiteSpace = 'nowrap';
        }

        // Thuộc tính cộng thêm (ATK + HP)
        const attList = ui.el('ListView_magic_ob_att');
        if (attList) {
            attList.innerHTML = '';
            attList.style.cssText += ';display:flex;align-items:center;gap:12px;flex-wrap:nowrap;overflow:visible';
            const pill = document.createElement('div');
            pill.style.cssText = 'padding:6px 14px;border-radius:10px;background:rgba(48,25,10,.88);border:1px solid #d4af5a;font:700 17px system-ui;color:#fff6d6;white-space:nowrap';
            pill.innerHTML = `Công <b style="color:#7ef7a0">+${fmt(a.bonusAtk)}</b>  •  HP <b style="color:#7ef7a0">+${fmt(a.bonusHp)}</b>`;
            attList.appendChild(pill);
        }

        // Phần thưởng rương cấp
        const rwList = ui.el('ListView_item_reward');
        if (rwList) {
            rwList.innerHTML = '';
            rwList.style.display = 'flex';
            rwList.style.alignItems = 'center';
            rwList.style.gap = '8px';
            for (const r of (a.nextLevelRewards || [])) {
                const cell = itemCell({ icon: `${ITEM_ICON}${r.icon || r.itemId}.png`, quality: r.quality || 3, count: fmtCompact(r.count), size: 68 });
                cell.style.position = 'relative';
                cell.title = `${r.name} ×${fmt(r.count)}`;
                rwList.appendChild(cell);
            }
        }

        const btnRw = ui.el('Button_get_reward');
        if (btnRw) {
            btnRw.classList.toggle('hvu-disabled', !a.canClaimLevelReward);
            const btnLbl = ui.text('Text_46', a.canClaimLevelReward ? 'Nhận rương' : `Đạt Lv.${a.claimedLevel + 1}`);
            if (btnLbl) {
                btnLbl.style.left = '0px';
                btnLbl.style.width = '230px';
                btnLbl.style.justifyContent = 'center';
                btnLbl.style.fontSize = '21px';
                btnLbl.style.fontWeight = '900';
                btnLbl.style.color = '#4a2204';
                btnLbl.style.textShadow = '0 1px 0 rgba(255,255,255,.55)';
                btnLbl.style.whiteSpace = 'nowrap';
            }
            btnRw.onclick = (ev) => {
                ev.stopPropagation();
                if (!a.canClaimLevelReward) { showToast(`Cần tăng điểm Sôi Nổi lên Lv.${a.claimedLevel + 1} để nhận.`); return; }
                withActionLock(async () => {
                    try {
                        const res = await GameApi.claimOriginalGuildActiveLevel();
                        data = res.overview;
                        render();
                        showToast(`${res.message} (${rwText(res.rewards)})`);
                        await refreshState();
                        if (syncHall) await syncHall();
                    } catch (e) { showToast(e.message || 'Không thể nhận rương.', true); }
                });
            };
        }

        // 8 Nhiệm vụ Sôi Nổi (TAB_GuildActive)
        const mList = ui.el('ListView_mission');
        if (mList) {
            mList.innerHTML = '';
            mList.style.display = 'flex';
            mList.style.flexDirection = 'column';
            mList.style.flexWrap = 'nowrap';
            mList.style.gap = '8px';
            mList.style.padding = '6px 4px';
            mList.style.overflowY = 'auto';
            for (const m of (a.missions || [])) {
                const row = document.createElement('div');
                row.style.cssText = 'flex:0 0 auto;display:flex;align-items:center;justify-content:space-between;gap:10px;padding:10px 14px;border-radius:10px;'
                    + 'background:#f7efe0;border:2px solid #c9a66b;pointer-events:auto';
                const left = document.createElement('div');
                left.innerHTML = `<div style="font:800 18px HVBV-UTM,sans-serif;color:#4a280a">${escapeHtml(m.name)} <span style="color:#b45309">(${m.progress}/${m.target})</span></div>`
                    + `<div style="font:700 15px system-ui;color:#147a32;margin-top:2px">Thưởng: +${m.activeReward} điểm Sôi Nổi</div>`;
                const btn = document.createElement('button');
                btn.type = 'button';
                const canClaim = m.completed && !m.claimed;
                btn.disabled = !canClaim;
                btn.style.cssText = `padding:8px 18px;border-radius:8px;border:none;font:800 16px HVBV-UTM,sans-serif;cursor:${canClaim ? 'pointer' : 'default'};`
                    + `background:${m.claimed ? '#6b7280' : canClaim ? '#16a34a' : '#d6c3a5'};color:${m.claimed || canClaim ? '#fff' : '#5c3c18'};white-space:nowrap`;
                btn.textContent = m.claimed ? 'Đã nhận' : canClaim ? 'Nhận' : 'Chưa xong';
                btn.onclick = (ev) => {
                    ev.stopPropagation();
                    if (!canClaim) return;
                    withActionLock(async () => {
                        try {
                            const res = await GameApi.claimOriginalGuildActiveMission(m.id);
                            data = res.overview;
                            render();
                            showToast(res.message);
                            if (syncHall) await syncHall();
                        } catch (e) { showToast(e.message || 'Không thể nhận điểm.', true); }
                    });
                };
                row.append(left, btn);
                mList.appendChild(row);
            }
        }
    }

    render();
    return ui;
}

// =====================================================================
// 2. Lì Xì Guild — UIGuildRed.json (TAB_GuildRedEnvelope 32/33/34)
// =====================================================================
export async function openGuildRed(syncHall) {
    let data = await GameApi.getOriginalGuild();
    const ui = await openHvbvScreen('UIGuildRed', { touchClose: true });
    let tab = 'issue'; // 'issue' | 'rob'
    [
        'Button_rank', 'Panel_rank', 'Panel_red_show', 'Panel_redpocket', 'Panel_redpocket_get',
        'Panel_item', 'Panel_player', 'Panel_player_rob', 'Panel_get_effect',
        'Image_reward_bg', 'Image_currency_1', 'Image_currency_2', 'Image_wishes_des_bg', 'Image_reward_des_bg',
        'Text_des', 'Text_amount_des', 'Text_currency_num_1', 'Text_currency_num_2',
        'Text_num_des', 'Text_red_num', 'Text_wishes_des', 'Text_wishes', 'Text_reward_des',
        'ListView_reward', 'Button_buy'
    ].forEach(n => ui.hide(n));
    const redBg = ui.el('Image_red_bg');
    if (redBg) redBg.style.opacity = '1';
    ui.text('Text_issue', 'Phát Lì Xì');
    ui.text('Text_rob', 'Cướp Lì Xì');

    function render() {
        ui.show('Panel_issue', tab === 'issue');
        ui.show('Panel_rob', tab === 'rob');
        const bIss = ui.el('Button_issue');
        const bRob = ui.el('Button_rob');
        if (bIss) bIss.style.filter = tab === 'issue' ? 'brightness(1.2) drop-shadow(0 0 6px #ffd36b)' : 'brightness(.82)';
        if (bRob) bRob.style.filter = tab === 'rob' ? 'brightness(1.2) drop-shadow(0 0 6px #ffd36b)' : 'brightness(.82)';

        if (tab === 'issue') {
            const list = ui.el('ListView_red');
            if (list) {
                list.innerHTML = '';
                list.style.cssText = 'position:absolute;left:68px;bottom:259px;width:586px;height:678px;display:flex;flex-direction:column;flex-wrap:nowrap;gap:14px;overflow-y:auto;padding:10px 4px;box-sizing:border-box';
                for (const r of (data?.redTypes || [])) {
                    const card = document.createElement('div');
                    card.style.cssText = 'flex:0 0 auto;display:flex;align-items:center;justify-content:space-between;gap:12px;padding:14px 16px;border-radius:12px;'
                        + 'background:linear-gradient(135deg,#fff4dc,#fde4b8);border:2px solid #d97706;pointer-events:auto';
                    const curName = r.itemId === 8001 ? 'Vàng' : 'Kim Cương';
                    const left = document.createElement('div');
                    left.innerHTML = `<div style="font:900 20px HVBV-UTM,sans-serif;color:#991b1b">🧧 ${escapeHtml(r.name)}</div>`
                        + `<div style="font:700 15px system-ui;color:#5c3310;margin-top:4px">Tổng quỹ: <b>${fmt(r.itemCount)} ${curName}</b> • Chia <b>${r.issued} bao</b></div>`
                        + `<div style="font:700 14px system-ui;color:#147a32;margin-top:2px">Người phát nhận ngay: +${fmt(r.fixedItemCount)} Huy Chương Vinh Dự</div>`;
                    const btn = document.createElement('button');
                    btn.type = 'button';
                    btn.style.cssText = 'padding:10px 18px;border-radius:10px;border:none;background:linear-gradient(180deg,#ef4444,#b91c1c);color:#fff;font:800 17px HVBV-UTM,sans-serif;cursor:pointer;white-space:nowrap;box-shadow:0 2px 6px rgba(0,0,0,.3)';
                    btn.textContent = `Phát (${fmt(r.sendCostGems)} KC)`;
                    btn.onclick = (ev) => {
                        ev.stopPropagation();
                        withActionLock(async () => {
                            const ok = await openComicConfirmModal({
                                title: `Phát ${r.name}`,
                                desc: `Dùng ${fmt(r.sendCostGems)} Kim Cương để phát ${r.name} (${fmt(r.itemCount)} ${curName} chia ${r.issued} bao) cho toàn Bang?`,
                                confirmLabel: 'Phát ngay',
                            });
                            if (!ok) return;
                            try {
                                const res = await GameApi.sendOriginalGuildRed(r.typeId);
                                data = res.overview;
                                tab = 'rob';
                                render();
                                showToast(res.message);
                                await refreshState();
                                if (syncHall) await syncHall();
                            } catch (e) { showToast(e.message || 'Không thể phát Lì xì.', true); }
                        });
                    };
                    card.append(left, btn);
                    list.appendChild(card);
                }
            }
        } else {
            const envs = data?.redEnvelopes || [];
            ui.show('Panel_red_no', envs.length === 0);
            ui.text('Text_red_no', 'Chưa có bao Lì xì nào trong Bang — hãy qua tab Phát Lì Xì!');
            ui.hide('Text_go');
            ui.hide('Text_go_line');
            const list = ui.el('ListView_rob');
            if (list) {
                list.innerHTML = '';
                list.style.display = 'flex';
                list.style.flexDirection = 'column';
                list.style.flexWrap = 'nowrap';
                list.style.gap = '10px';
                list.style.padding = '10px 4px';
                list.style.overflowY = 'auto';
                for (const e of envs) {
                    const row = document.createElement('div');
                    row.style.cssText = 'flex:0 0 auto;display:flex;align-items:center;justify-content:space-between;gap:12px;padding:12px 16px;border-radius:10px;'
                        + 'background:#fff4dc;border:2px solid #dc2626;pointer-events:auto';
                    const curName = e.itemId === 8001 ? 'Vàng' : 'KC';
                    const left = document.createElement('div');
                    left.innerHTML = `<div style="font:800 18px HVBV-UTM,sans-serif;color:#991b1b">🧧 ${escapeHtml(e.name)} • ${escapeHtml(e.senderName)}</div>`
                        + `<div style="font:700 14px system-ui;color:#5c3310;margin-top:3px">Còn ${e.totalSlots - e.claimedCount}/${e.totalSlots} bao • Quỹ ${fmt(e.remainingAmount)}/${fmt(e.totalAmount)} ${curName} (${e.createdAt})</div>`;
                    const exhausted = e.claimedCount >= e.totalSlots || e.remainingAmount <= 0;
                    const canGrab = !e.claimedByMe && !exhausted;
                    const btn = document.createElement('button');
                    btn.type = 'button';
                    btn.disabled = !canGrab;
                    btn.style.cssText = `padding:9px 18px;border-radius:8px;border:none;font:800 16px HVBV-UTM,sans-serif;cursor:${canGrab ? 'pointer' : 'default'};`
                        + `background:${canGrab ? '#d97706' : '#4b5563'};color:#fff;white-space:nowrap`;
                    btn.textContent = e.claimedByMe ? 'Đã mở' : exhausted ? 'Hết bao' : 'Mở ngay';
                    btn.onclick = (ev) => {
                        ev.stopPropagation();
                        if (!canGrab) return;
                        withActionLock(async () => {
                            try {
                                const res = await GameApi.claimOriginalGuildRed(e.id);
                                data = res.overview;
                                render();
                                showToast(res.message);
                                await refreshState();
                                if (syncHall) await syncHall();
                            } catch (err) { showToast(err.message || 'Không thể mở Lì xì.', true); }
                        });
                    };
                    row.append(left, btn);
                    list.appendChild(row);
                }
            }
        }
    }

    ui.click('Button_issue', () => { tab = 'issue'; render(); });
    ui.click('Button_rob', () => { tab = 'rob'; render(); });
    render();
    return ui;
}

// =====================================================================
// 3. Phó Bản Guild — UIGuildCopies.json (TAB_GuildLevel Chương 1..150)
// =====================================================================
export async function openGuildCopies(syncHall) {
    let data = await GameApi.getOriginalGuild();
    const ui = await openHvbvScreen('UIGuildCopies', { touchClose: false });
    ['Panel_item', 'Panel_monster', 'Panel_player_hurt', 'Panel_buy', 'Button_raiding',
        'Button_rewards', 'Button_gather', 'Button_tips', 'ListView_monster'].forEach(n => ui.hide(n));
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));

    async function runCopyBattle(copySnap) {
        try {
            const res = await GameApi.challengeOriginalGuildCopy();
            const report = { ...res.battle, originalAward: res.rewards };
            await playBattle(report, {
                host: document.getElementById('classicRoot'),
                title: `PB Guild • ${copySnap.name}`,
                playerName: state.data?.profile?.username || 'Bạn',
                enemyName: copySnap.bossName,
                onClose: async () => {
                    data = res.overview;
                    render();
                    showToast(`${res.message}${res.rewards?.length ? ' • ' + rwText(res.rewards) : ''}`);
                    await refreshState();
                    if (syncHall) await syncHall();
                },
            });
        } catch (e) {
            showToast(e.message || 'Không thể khiêu chiến PB Guild.', true);
        }
    }

    function render() {
        const c = data?.copy;
        if (!c) return;
        ui.text('Text_chapter', `PB Guild • ${c.name} (${c.chapter}/${c.maxChapter})`);
        ui.text('Text_boss_name', c.bossName);
        const endTime = ui.text('Text_end_time', `Còn ${c.attemptsLeft}/${c.attemptsLimit} lượt hôm nay`);
        if (endTime) endTime.style.left = '226px';
        ui.text('Text_notice', `Sát thương hôm nay: ${fmt(c.myDamageToday)}`);

        const pct = c.bossMaxHp > 0 ? Math.max(0, Math.min(100, Math.round((c.bossRemainingHp * 100) / c.bossMaxHp))) : 0;
        ui.bar('LoadingBar_hp', pct);
        const hpTxt = ui.text('Text_69', `HP: ${fmtCompact(c.bossRemainingHp)}/${fmtCompact(c.bossMaxHp)} (${pct}%)`);
        if (hpTxt) {
            hpTxt.style.color = '#fff6d6';
            hpTxt.style.textShadow = '0 1px 3px #000';
            hpTxt.style.whiteSpace = 'nowrap';
        }
        // Chỉ hiện dấu "Đã đánh bại" khi HP Boss về 0
        ui.show('Image_kill_over', c.bossRemainingHp <= 0);

        const heroBox = ui.el('Panel_hero');
        if (heroBox) {
            heroBox.innerHTML = `<img src="${HERO_HEAD}${c.bossShapeId}.png" onerror="this.onerror=null;this.src='${FALLBACK_BOSS_HEAD}'" alt="" style="width:150px;height:150px;border-radius:16px;border:3px solid #ffd36b;object-fit:cover;box-shadow:0 6px 18px rgba(0,0,0,.6)">`;
            heroBox.style.display = 'flex';
            heroBox.style.alignItems = 'center';
            heroBox.style.justifyContent = 'center';
        }

        ui.text('Text_buff_des', `Buff PB Guild Lv.${c.buffLevel} (+${c.buffLevel * 5}% ST)`);
        const btnAct = ui.el('Button_activate');
        if (btnAct) {
            btnAct.style.width = '126px';
            btnAct.style.left = '80px';
        }
        const txtAct = ui.text('Text_activate', `Buff (${c.buffCostGems} KC)`);
        if (txtAct) {
            txtAct.style.left = '0px';
            txtAct.style.width = '126px';
            txtAct.style.justifyContent = 'center';
            txtAct.style.fontSize = '15px';
            txtAct.style.whiteSpace = 'nowrap';
        }
        ui.click('Button_activate', () => withActionLock(async () => {
            try {
                const res = await GameApi.boostOriginalGuildCopyBuff();
                data = res.overview;
                render();
                showToast(res.message);
                await refreshState();
                if (syncHall) await syncHall();
            } catch (e) { showToast(e.message || 'Không thể tăng Buff.', true); }
        }));

        const paintDrops = (listName, items) => {
            const list = ui.el(listName);
            if (!list) return;
            list.innerHTML = '';
            list.style.display = 'flex';
            list.style.alignItems = 'center';
            list.style.gap = '6px';
            for (const it of (items || []).slice(0, 4)) {
                const cell = itemCell({ icon: `${ITEM_ICON}${it.icon || it.itemId}.png`, quality: it.quality || 3, count: fmtCompact(it.count), size: 68 });
                cell.style.position = 'relative';
                cell.title = `${it.name} ×${fmt(it.count)}`;
                list.appendChild(cell);
            }
        };
        paintDrops('ListView_hurt_reward', c.hitRewards);
        paintDrops('ListView_kill_reward', c.killRewards);

        ui.text('Text_hurt_rank_des', 'Sát thương hôm nay');
        ui.hide('Text_look_hurt');
        ui.hide('Text_no');
        const hList = ui.el('ListView_hurt_rank');
        if (hList) {
            hList.innerHTML = `<div style="padding:10px 12px;font:700 16px system-ui;color:#4a280a">1. ${escapeHtml(state.data?.profile?.username || 'Bạn')}: <b style="color:#b45309">${fmt(c.myDamageToday)}</b> ST</div>`;
        }

        const btnChal = ui.el('Button_challenge');
        if (btnChal) {
            btnChal.classList.toggle('hvu-disabled', c.attemptsLeft <= 0);
            const tc = ui.text('Text_challenge', c.attemptsLeft > 0 ? `Khiêu chiến (${c.attemptsLeft})` : 'Hết lượt');
            if (tc) {
                tc.style.left = '0px';
                tc.style.width = '100%';
                tc.style.justifyContent = 'center';
                tc.style.fontSize = '19px';
                tc.style.whiteSpace = 'nowrap';
            }
            btnChal.onclick = (ev) => {
                ev.stopPropagation();
                if (c.attemptsLeft <= 0) { showToast('Đã hết lượt khiêu chiến PB Guild hôm nay.', true); return; }
                openLine({ onBattle: () => runCopyBattle(c) });
            };
        }
    }

    render();
    return ui;
}

// =====================================================================
// 4. Thủ Lĩnh Guild — UIGuildBoss.json (TAB_GuildBossLevel 1..10 + 50 mốc TAB_GuildBossReward)
// =====================================================================
export async function openGuildWorldBoss(syncHall) {
    let data = await GameApi.getOriginalGuild();
    const ui = await openHvbvScreen('UIGuildBoss', { touchClose: false });
    ['Button_rank', 'Button_rank_reward', 'Button_book', 'Button_auction', 'Button_skill', 'Button_sweep',
        'ListView_skill', 'Panel_item', 'Panel_hero', 'Panel_boss', 'Button_ques', 'Text_last_time',
        'Text_time', 'Text_booked', 'Image_3'].forEach(n => ui.hide(n));

    let bossStage = null;
    const closeSelf = () => {
        if (bossStage) {
            try { bossStage.dispose(); } catch { /* noop */ }
            bossStage = null;
        }
        ui.close();
    };
    ui.all('Button_back').forEach(b => ui.click(b, closeSelf));

    // Dựng Spine sống động của Bahamut (sanim_120001) ngay giữa sân đấu Thủ Lĩnh Guild (fallback ảnh nếu thiếu WebGL)
    let mountedBossModel = null;
    function mountBossVisual(shapeId) {
        if (mountedBossModel === shapeId) return;
        mountedBossModel = shapeId;
        const bossSlot = ui.el('Panel_hero_boss');
        if (!bossSlot) return;
        if (bossStage) {
            try { bossStage.dispose(); } catch { /* noop */ }
            bossStage = null;
        }
        bossSlot.innerHTML = '';
        bossSlot.style.cssText = 'position:absolute;left:0px;bottom:420px;width:720px;height:560px;pointer-events:none;display:flex;align-items:center;justify-content:center;overflow:visible';
        const canvas = document.createElement('canvas');
        canvas.width = 720;
        canvas.height = 560;
        canvas.style.cssText = 'width:720px;height:560px;pointer-events:none';
        bossSlot.appendChild(canvas);
        try {
            const stage = new SpineStage(canvas, 720, 560);
            bossStage = stage;
            stage.loadData(`sanim_${shapeId}`).then((skelData) => {
                if (bossStage !== stage) return;
                const actor = stage.addActor(skelData, 350, 76, true);
                if (actor) actor.scale = HERO_SCALE * 0.56;
            }).catch(() => {
                if (bossStage === stage) {
                    try { stage.dispose(); } catch { /* noop */ }
                    bossStage = null;
                }
                bossSlot.innerHTML = `<img src="${FALLBACK_BOSS_HEAD}" alt="" style="width:168px;height:168px;border-radius:20px;border:3px solid #ff7b54;object-fit:cover;box-shadow:0 8px 24px rgba(0,0,0,.7)">`;
            });
        } catch {
            bossSlot.innerHTML = `<img src="${FALLBACK_BOSS_HEAD}" alt="" style="width:168px;height:168px;border-radius:20px;border:3px solid #ff7b54;object-fit:cover;box-shadow:0 8px 24px rgba(0,0,0,.7)">`;
        }
    }

    async function runBossBattle(bossSnap) {
        try {
            const res = await GameApi.challengeOriginalGuildBoss();
            const report = { ...res.battle, originalAward: res.rewards };
            await playBattle(report, {
                host: document.getElementById('classicRoot'),
                title: `Thủ Lĩnh Guild • ${bossSnap.bossName}`,
                playerName: state.data?.profile?.username || 'Bạn',
                enemyName: bossSnap.bossName,
                onClose: async () => {
                    data = res.overview;
                    render();
                    showToast(`${res.message}${res.rewards?.length ? ' • ' + rwText(res.rewards) : ''}`);
                    await refreshState();
                    if (syncHall) await syncHall();
                },
            });
        } catch (e) {
            showToast(e.message || 'Không thể khiêu chiến Thủ Lĩnh.', true);
        }
    }

    function render() {
        const b = data?.boss;
        if (!b) return;
        const tips1 = ui.text('Text_tips_1', `Thủ Lĩnh Guild Bậc ${b.bracketId} • ${b.bossName}`);
        if (tips1) {
            tips1.style.left = '60px';
            tips1.style.width = '600px';
            tips1.style.justifyContent = 'center';
            tips1.style.whiteSpace = 'nowrap';
        }
        const allNum = ui.text('Text_all_num', `Tổng ST hôm nay: ${fmt(b.myDamageToday)}`);
        if (allNum) {
            allNum.style.left = '110px';
            allNum.style.width = '500px';
            allNum.style.bottom = '-12px';
            allNum.style.justifyContent = 'center';
            allNum.style.color = '#ffe873';
            allNum.style.fontSize = '21px';
            allNum.style.textShadow = '0 2px 4px #000';
            allNum.style.whiteSpace = 'nowrap';
        }
        const bloodNum = ui.text('Text_blood_num', `Bậc ${b.bracketId}`);
        if (bloodNum) {
            bloodNum.style.fontSize = '16px';
            bloodNum.style.bottom = '2px';
        }
        ui.text('Text_last_tips', 'Lượt còn lại:');
        ui.text('Text_last_num', `${b.attemptsLeft}/${b.attemptsLimit}`);

        const rwTab = ui.text('Text_reward', 'Mốc Sát Thương');
        if (rwTab) {
            rwTab.style.fontSize = '16px';
            rwTab.style.whiteSpace = 'nowrap';
        }

        mountBossVisual(b.bossShapeId || 120001);

        const btnFight = ui.el('Button_fight');
        if (btnFight) {
            btnFight.classList.toggle('hvu-disabled', b.attemptsLeft <= 0);
            const tf = ui.text('Text_fight', b.attemptsLeft > 0 ? `Khiêu chiến (${b.attemptsLeft})` : 'Hết lượt');
            if (tf) {
                tf.style.left = '0px';
                tf.style.width = '100%';
                tf.style.justifyContent = 'center';
                tf.style.fontSize = '19px';
                tf.style.whiteSpace = 'nowrap';
            }
            btnFight.onclick = (ev) => {
                ev.stopPropagation();
                if (b.attemptsLeft <= 0) { showToast('Đã hết lượt khiêu chiến Thủ Lĩnh Guild hôm nay.', true); return; }
                openLine({ onBattle: () => runBossBattle(b) });
            };
        }

        const rList = ui.el('ListView_reward');
        if (rList) {
            rList.innerHTML = '';
            rList.style.height = '168px';
            rList.style.bottom = '46px';
            rList.style.display = 'flex';
            rList.style.flexDirection = 'column';
            rList.style.flexWrap = 'nowrap';
            rList.style.gap = '6px';
            rList.style.padding = '6px 4px';
            rList.style.overflowY = 'auto';
            const list = [...(b.milestones || [])].slice(0, 20);
            for (const m of list) {
                const row = document.createElement('div');
                const canClaim = m.reached && !m.claimed;
                row.style.cssText = `flex:0 0 auto;display:flex;align-items:center;justify-content:space-between;gap:10px;padding:6px 12px;border-radius:10px;`
                    + `background:${canClaim ? '#fff3c4' : '#f7efe0'};border:2px solid ${canClaim ? '#d97706' : '#c9a66b'};pointer-events:auto`;
                const left = document.createElement('div');
                left.style.cssText = 'display:flex;align-items:center;gap:10px';
                const label = document.createElement('div');
                label.style.minWidth = '115px';
                label.innerHTML = `<div style="font:800 15px HVBV-UTM,sans-serif;color:#4a280a">Mốc #${m.index}</div>`
                    + `<div style="font:700 13px system-ui;color:${m.reached ? '#147a32' : '#7a4512'}">${fmtCompact(m.damageThreshold)} ST</div>`;
                const icons = document.createElement('div');
                icons.style.cssText = 'display:flex;align-items:center;gap:6px';
                for (const it of (m.rewards || []).slice(0, 3)) {
                    const c = itemCell({ icon: `${ITEM_ICON}${it.icon || it.itemId}.png`, quality: it.quality || 3, count: fmtCompact(it.count), size: 46 });
                    c.style.position = 'relative';
                    c.title = `${it.name} ×${fmt(it.count)}`;
                    icons.appendChild(c);
                }
                left.append(label, icons);

                const btn = document.createElement('button');
                btn.type = 'button';
                btn.disabled = !canClaim;
                btn.style.cssText = `padding:7px 14px;border-radius:8px;border:none;font:800 15px HVBV-UTM,sans-serif;cursor:${canClaim ? 'pointer' : 'default'};`
                    + `background:${m.claimed ? '#6b7280' : canClaim ? '#16a34a' : '#d6c3a5'};color:${m.claimed || canClaim ? '#fff' : '#5c3c18'};white-space:nowrap`;
                btn.textContent = m.claimed ? 'Đã nhận' : canClaim ? 'Nhận' : 'Chưa đạt';
                btn.onclick = (ev) => {
                    ev.stopPropagation();
                    if (!canClaim) return;
                    withActionLock(async () => {
                        try {
                            const res = await GameApi.claimOriginalGuildBossReward(m.index);
                            data = res.overview;
                            render();
                            showToast(`${res.message} (${rwText(res.rewards)})`);
                            await refreshState();
                            if (syncHall) await syncHall();
                        } catch (e) { showToast(e.message || 'Không thể nhận mốc.', true); }
                    });
                };
                row.append(left, btn);
                rList.appendChild(row);
            }
        }
    }

    render();
    return ui;
}

// =====================================================================
// 5. Nhật Ký Bang Hội — UIGuildLog.json
// =====================================================================
export async function openGuildLog() {
    const data = await GameApi.getOriginalGuild();
    const ui = await openHvbvScreen('UIGuildLog', { touchClose: true });
    ['Panel_log', 'Panel_date', 'Text_war', 'Text_build', 'Text_copies',
        'CheckBox_war', 'CheckBox_build', 'CheckBox_copies'].forEach(n => ui.hide(n));
    makeTitleRibbon(ui.el('Image_title'), 'Nhật Ký Bang Hội');
    const logs = data?.logs || [];
    ui.show('Panel_norecord', logs.length === 0);
    ui.text('Text_norecord', 'Chưa có nhật ký Bang Hội.');
    const list = ui.el('ListView_log');
    if (list) {
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        list.style.gap = '8px';
        list.style.padding = '8px 6px';
        list.style.overflowY = 'auto';
        for (const lg of logs) {
            const row = document.createElement('div');
            row.style.cssText = 'flex:0 0 auto;padding:10px 14px;border-radius:10px;background:#f7efe0;border:1.5px solid #c9a66b;pointer-events:auto';
            row.innerHTML = `<div style="font:700 13px system-ui;color:#9a5b13">${escapeHtml(lg.timestamp)}</div>`
                + `<div style="font:700 16px system-ui;color:#4a280a;margin-top:2px">${escapeHtml(lg.text)}</div>`;
            list.appendChild(row);
        }
    }
    return ui;
}
