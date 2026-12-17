// Classic — Đấu trường gốc (UIArena): Khiêu chiến (đối thủ, vé, làm mới, rương mùa), Xếp hạng, Thưởng ngày.
// Trận đấu dùng màn trận đánh gốc (battle.js) với BattleReport của backend.

import { openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { packIcon } from '../engine/icon-pack.js';
import { GameApi } from '../core/api.js';
import { escapeHtml, fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openComicConfirmModal, openRuleModal } from '../core/confirm.js';
import { playBattle } from './battle.js';
import { heroHeadUrl } from './heroes.js';

const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
const hms = (sec) => {
    const s = Math.max(0, Math.floor(sec));
    const d = Math.floor(s / 86400);
    const hh = [Math.floor((s % 86400) / 3600), Math.floor((s % 3600) / 60), s % 60].map(v => String(v).padStart(2, '0')).join(':');
    return d ? `${d} ngày ${hh}` : hh;
};
const headOf = (assetKey) => {
    const raw = String(assetKey || '').trim();
    if (/^sanim_(\d+)/i.test(raw)) return `/classic-game/res/icon/HeroHead/herohead_${raw.match(/^sanim_(\d+)/i)[1]}.png`;
    if (/^herohead_(\d+)/i.test(raw)) return `/classic-game/res/icon/HeroHead/${raw}.png`;
    if (/^\d+$/.test(raw)) return `/classic-game/res/icon/HeroHead/herohead_${raw}.png`;
    return heroHeadUrl({ templateCode: raw.toUpperCase() });
};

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
    const TABS = [[1, 'Khiêu chiến'], [2, 'Xếp hạng'], [3, 'Thưởng ngày'], [4, 'Thưởng mùa']];
    ui.show('Button_arena_4');
    ['Panel_arena_2', 'Panel_arena_3', 'Panel_arena_4', 'Image_no_list'].forEach(n => ui.hide(n));
    ui.hide('CheckBox_jump');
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
    let myLeadHeadUrl = '';

    async function loadMyLeadHead() {
        try {
            const col = await GameApi.getOriginalHeroCollection();
            const form = await GameApi.getOriginalHeroFormation();
            const byInst = new Map();
            let fallbackModel = null;
            for (const entry of (col?.heroes || [])) {
                const defModel = entry?.source?.modelId || null;
                for (const inst of (entry?.instances || [])) {
                    const mid = inst?.selectedModelId || defModel;
                    if (mid) {
                        byInst.set(Number(inst.instanceId ?? inst.id), mid);
                        if (!fallbackModel) fallbackModel = mid;
                    }
                }
            }
            let leadModel = null;
            for (const s of (form?.slots || [])) {
                const mid = byInst.get(Number(s?.originalHeroInstanceId));
                if (mid) { leadModel = mid; break; }
            }
            const mid = leadModel || fallbackModel;
            if (mid) myLeadHeadUrl = `/classic-game/res/icon/HeroHead/herohead_${mid}.png`;
        } catch { /* ignore */ }
    }

    async function load(fn) {
        try {
            if (!myLeadHeadUrl) await loadMyLeadHead();
            ov = await (fn ? fn() : GameApi.getArenaOverview());
            t0 = performance.now();
            draw();
        } catch (e) {
            showToast(e.message || 'Không tải được Đấu trường', true);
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
        TABS.forEach(([k]) => {
            const b = ui.el(`Button_arena_${k}`);
            if (b) b.style.filter = k === tab ? 'brightness(1.2) drop-shadow(0 0 6px #ffd36b)' : 'brightness(.8)';
            ui.show(`Panel_arena_${k}`, k === tab);
        });
        ui.hide('Image_no_list');
        if (tab === 1) drawChallenge();
        if (tab === 2) drawRank();
        if (tab === 3) drawDaily();
        if (tab === 4) drawSeasonReward();
        tick();
    }

    // ------------------------------------------------ Khiêu chiến
    function drawChallenge() {
        ui.text('Text_my_rank', `Hạng: ${ov.playerRank}`);
        ui.text('Text_my_integral', `Điểm: ${fmt(ov.rating)}`);
        ui.text('Text_cost_coin', String(ov.challengeTickets));
        const ci = ui.el('Image_cost_coin'); if (ci) { ci.style.backgroundImage = ''; ci.innerHTML = packIcon('cur:PVP_COIN', 60) || ''; }
        ui.click('Button_add', () => withActionLock(async () => {
            const ok = await openComicConfirmModal({ title: 'Mua 1 vé khiêu chiến?', desc: `Giá ${fmt(ov.challengeTicketGemCost)} kim cương`, confirmLabel: 'Mua', cancelLabel: 'Huỷ' });
            if (!ok) return;
            try { await load(() => GameApi.buyArenaTickets(1)); await refreshState(); } catch (e) { showToast(e.message || 'Không mua được', true); }
        }));
        const list = ui.el('ListView_rivals_show');
        if (list && rivalTpl) {
            list.style.gap = '6px';
            list.innerHTML = '';
            (ov.opponents || []).forEach(o => {
                const row = rivalTpl.cloneNode(true);
                row.classList.remove('hvu-hide');
                const r = (n) => row.querySelector(`[data-n="${n}"]`);
                head(r('Image_head_bg'), headOf((o.heroAssetKeys || [])[0]));
                const nm = r('Text_name');
                if (nm) {
                    nm.textContent = `${o.name}${o.title ? ' • ' + o.title : ''}`;
                    nm.style.display = 'block';
                    nm.style.maxWidth = '290px';
                    nm.style.whiteSpace = 'nowrap';
                    nm.style.overflow = 'hidden';
                    nm.style.textOverflow = 'ellipsis';
                    nm.style.color = '#4a280a';
                    nm.style.textShadow = 'none';
                }
                const it = r('Text_integral');
                if (it) { it.textContent = `Điểm: ${fmt(o.rating)}`; it.style.color = '#6e3a10'; it.style.textShadow = 'none'; }
                const pw = r('Text_power');
                if (pw) { pw.textContent = fmtCompact(o.combatPower); pw.style.paddingLeft = '18px'; pw.style.color = '#4a280a'; pw.style.textShadow = 'none'; }
                const free = r('Button_free_challenge');
                const paid = r('Button_cost_challenge');
                const has = ov.challengeTickets > 0;
                [free, paid].forEach(b => { if (b) { const t = b.querySelector('.hvu-text'); if (t) t.textContent = has ? 'Khiêu chiến' : 'Hết vé'; } });
                if (free) free.classList.toggle('hvu-hide', !has);
                if (paid) paid.classList.toggle('hvu-hide', has);
                const go = (ev) => { ev.stopPropagation(); fight(o); };
                if (free) free.onclick = go;
                if (paid) paid.onclick = (ev) => { ev.stopPropagation(); showToast('Hết vé khiêu chiến — bấm + để mua thêm.', true); };
                row.title = `${(o.heroNames || []).join(', ')}${o.auraName ? ' • ' + o.auraName : ''}`;
                list.appendChild(row);
            });
        }
        // rương mùa theo số trận
        const chests = ov.seasonChests || [];
        const max = Math.max(1, ...chests.map(c => c.battlesRequired));
        const bar = ui.el('LoadingBar_box');
        const fill = bar && bar.querySelector('.hvu-bar');
        if (fill) fill.style.width = `${Math.min(100, (ov.seasonBattles / max) * 100)}%`;
        ui.text('Text_coll_box_num', `(${ov.seasonBattles} trận)`);
        const lv = ui.el('Panel_box_lv');
        if (lv) {
            lv.querySelectorAll('.ar-chest').forEach(e => e.remove());
            chests.forEach(c => {
                const b = document.createElement('div');
                b.className = 'hvu ar-chest';
                const x = (c.battlesRequired / max) * 548;
                b.style.cssText = `left:${x - 33}px;bottom:4px;width:66px;height:66px;pointer-events:auto;cursor:pointer;`
                    + `background:url('${uiTex('icon_box_box_1.png')}') center/contain no-repeat;${c.claimed ? 'filter:grayscale(1) brightness(.6)' : c.claimable ? 'filter:drop-shadow(0 0 8px #ffd36b)' : ''}`;
                b.title = `${c.battlesRequired} trận: ${fmt(c.gems)} kim cương • ${fmt(c.arenaCoins)} xu đấu trường${c.claimed ? ' (đã nhận)' : ''}`;
                const n = document.createElement('div');
                n.className = 'hvu hvu-text';
                n.style.cssText = 'left:0;bottom:-24px;width:66px;height:22px;justify-content:center;font-size:18px;color:#fff;text-shadow:0 0 3px #000';
                n.textContent = String(c.battlesRequired);
                b.appendChild(n);
                b.onclick = (ev) => {
                    ev.stopPropagation();
                    if (!c.claimable) { showToast(b.title); return; }
                    withActionLock(async () => {
                        try { await load(() => GameApi.claimArenaSeasonChest(c.index)); showToast('Đã nhận rương mùa'); await refreshState(); } catch (e) { showToast(e.message || 'Không nhận được', true); }
                    });
                };
                lv.appendChild(b);
            });
        }
        ui.hide('Panel_box_reward');
    }

    async function fight(o) {
        await withActionLock(async () => {
            let res;
            try { res = await GameApi.challengeArenaOpponent(o.index); } catch (e) { showToast(e.message || 'Không khiêu chiến được', true); return; }
            await playBattle(res.report, {
                host: document.getElementById('classicRoot'),
                title: `Đấu trường • ${o.name}`,
                playerName: state.data?.profile?.username || 'Bạn',
                enemyName: o.name,
                onClose: async () => {
                    showToast(`${res.ratingDelta >= 0 ? '+' : ''}${res.ratingDelta} điểm (${res.oldRating} → ${res.newRating}) • +${fmt(res.arenaCoinsGained)} xu`);
                    await refreshState();
                    await load();
                },
            });
        });
    }

    ui.click('Button_refresh', () => withActionLock(async () => {
        try { await load(() => GameApi.refreshArenaOpponents()); } catch (e) { showToast(e.message || 'Không làm mới được', true); }
    }));
    ui.click('Button_defenline', () => withActionLock(async () => {
        const ids = (state.data?.formationSlots || []).map(s => s.heroInstanceId).filter(Boolean);
        const ok = await openComicConfirmModal({ title: 'Đội phòng thủ', desc: `Đặt đội hình hiện tại (${ids.length} tướng) làm đội phòng thủ Đấu trường?`, confirmLabel: 'Đặt', cancelLabel: 'Huỷ' });
        if (!ok) return;
        try { await load(() => GameApi.updateArenaDefense(ids)); showToast('Đã đặt đội phòng thủ'); } catch (e) { showToast(e.message || 'Không đặt được', true); }
    }));
    ui.click('Button_challengerecord', () => {
        const h = ov?.history || [];
        openRuleModal({
            title: 'Lịch sử khiêu chiến',
            sections: [{
                heading: 'Lịch sử 10 trận gần nhất',
                lines: h.length
                    ? h.slice(0, 10).map((x, idx) => `${idx + 1}. ${x.victory ? 'Thắng' : 'Thua'} ${x.opponentName} (${x.ratingDelta >= 0 ? '+' : ''}${x.ratingDelta} điểm)`)
                    : ['Chưa có trận khiêu chiến nào trong mùa này.'],
            }],
        });
    });
    ui.click('Button_sportinggoods', () => openArenaShop());

    async function openArenaShop() {
        const offers = ov?.shopOffers || [];
        if (!offers.length) { showToast('Cửa hàng đấu trường trống.'); return; }
        const pick = offers.find(o => !o.purchased);
        const ok = await openComicConfirmModal({
            title: `Cửa hàng đấu trường (xu: ${fmt(ov.arenaCoins)})`,
            desc: offers.map(o => `${o.name} — ${fmt(o.price)}${o.purchased ? ' (đã mua)' : ''}`).join(' • '),
            sub: pick ? `Mua ${pick.name}?` : 'Đã mua hết',
            confirmLabel: pick ? 'Mua' : 'Đóng',
            cancelLabel: 'Đóng',
        });
        if (!ok || !pick) return;
        try { await GameApi.buyArenaShopOffer(pick.code); showToast(`Đã mua ${pick.name}`); await refreshState(); await load(); } catch (e) { showToast(e.message || 'Không mua được', true); }
    }

    // ------------------------------------------------ Xếp hạng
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
                const ri = r('Image_rank_player'); if (ri) { ri.classList.toggle('hvu-hide', !top); if (top) ri.style.backgroundImage = `url('${uiTex(`number_${p.rank}.png`)}')`; }
                const rt = r('Text_rank_player'); if (rt) { rt.classList.toggle('hvu-hide', top); rt.textContent = String(p.rank); }
                const hb = r('Image_head_bg') || r('Image_head');
                if (hb) head(hb, headOf((p.heroAssetKeys || [])[0] || p.avatarHeroCode));
                const nm = r('Text_other_name');
                if (nm) {
                    nm.textContent = p.name;
                    nm.style.display = 'block';
                    nm.style.maxWidth = '240px';
                    nm.style.overflow = 'hidden';
                    nm.style.textOverflow = 'ellipsis';
                    nm.style.color = p.isPlayer ? '#b45309' : '#4a280a';
                    nm.style.textShadow = 'none';
                }
                const pw = r('Text_other_power');
                if (pw) { pw.textContent = fmtCompact(p.combatPower); pw.style.color = '#4a280a'; pw.style.textShadow = 'none'; }
                const sg = r('Text_segment'); if (sg) { sg.textContent = 'Điểm:'; sg.style.color = '#6e3a10'; sg.style.textShadow = 'none'; }
                const sn = r('Text_segment_num'); if (sn) { sn.textContent = fmt(p.rating); sn.style.color = '#8a3b00'; sn.style.textShadow = 'none'; }
                const lk = r('Button_likeit'); if (lk) lk.classList.add('hvu-hide');
                list.appendChild(row);
            });
        }
        ui.text('Text_my_name', state.data?.profile?.username || '');
        ui.text('Text_my_power', fmtCompact(ov.defensePower));
        ui.text('Text_mysegment_max', 'Điểm:');
        ui.text('Text_mysegment_num', fmt(ov.rating));
        ui.text('Text_my_rank_player', String(ov.playerRank));
        ui.hide('Image_my_rank_player');
        ui.hide('Button_my_likeit');
        head(ui.el('Panel_player_my')?.querySelector('[data-n="Image_head_bg"]'), myLeadHeadUrl, state.data?.profile?.playerLevel);
    }

    // ------------------------------------------------ Thưởng ngày
    function drawDaily() {
        ui.hide('ListView_daily_reward');
        ui.text('Text_des_1', 'Hạng');
        ui.text('Text_des_2', 'Thưởng');
        ui.text('Text_rank_reward', 'Hạng của tôi:');
        ui.text('Text_myreward_rank', String(ov.playerRank));
        ui.text('Text_keep', ov.dailyRewardClaimed ? 'Hôm nay đã nhận' : 'Thưởng hôm nay:');
        const nr = ui.text('Text_no_reward', `${fmt(ov.dailyRewardCoins)} xu • ${fmt(ov.dailyRewardGems)} kim cương`);
        if (nr) { nr.style.fontSize = '24px'; nr.style.color = '#7a3d00'; nr.style.textShadow = 'none'; }
        const mr = ui.el('Text_myreward_rank'); if (mr) { mr.style.color = '#c0392b'; mr.style.fontSize = '26px'; mr.style.left = '218px'; }
        ui.text('Text_notice', `Thắng ${ov.wins} • Thua ${ov.losses} • Điểm cao nhất ${fmt(ov.peakRating)}`);
        const panel = ui.el('Panel_arena_3');
        let btn = panel && panel.querySelector('.ar-claim');
        if (panel && !btn) {
            btn = document.createElement('div');
            btn.className = 'hvu hvu-btn ar-claim';
            btn.style.cssText = `left:270px;bottom:440px;width:180px;height:68px;background:url('${uiTex('common_9.png')}') center/100% 100% no-repeat`;
            const t = document.createElement('div');
            t.className = 'hvu hvu-text';
            t.style.cssText = 'left:0;bottom:0;width:180px;height:68px;display:flex;align-items:center;justify-content:center;font-size:26px;color:#fff;text-shadow:0 0 3px #000';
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
                    try { const r = await GameApi.claimArenaDaily(); showToast(r?.message || 'Đã nhận thưởng ngày'); await refreshState(); await load(); } catch (e) { showToast(e.message || 'Không nhận được', true); }
                });
            };
        }
    }

    // ------------------------------------------------ Thưởng xếp hạng mùa (Panel_arena_4)
    const SEASON_TIERS = [
        { min: 1, max: 1, label: 'Hạng 1', gems: 2500, coins: 15000, title: 'Bá Chủ Học Viện' },
        { min: 2, max: 2, label: 'Hạng 2', gems: 2000, coins: 12000, title: 'Á Quân Học Viện' },
        { min: 3, max: 3, label: 'Hạng 3', gems: 1600, coins: 10000, title: 'Quý Quân Học Viện' },
        { min: 4, max: 10, label: 'Hạng 4 - 10', gems: 1200, coins: 8000, title: 'Top 10 Đấu Trường' },
        { min: 11, max: 50, label: 'Hạng 11 - 50', gems: 800, coins: 5000, title: 'Tinh Anh Học Viện' },
        { min: 51, max: 100, label: 'Hạng 51 - 100', gems: 500, coins: 3000, title: 'Chiến Binh Đấu Trường' },
        { min: 101, max: 999999, label: 'Ngoài Top 100', gems: 300, coins: 1500, title: '' },
    ];

    function drawSeasonReward() {
        ui.text('Text_des_4', 'Hạng mùa');
        ui.text('Text_des_3', 'Phần thưởng kết mùa');
        const p4 = ui.el('Panel_arena_4');
        const rt = p4?.querySelector('[data-n="Text_remaintime"]');
        if (rt) { rt.style.left = '340px'; rt.style.width = '330px'; rt.style.fontSize = '19px'; rt.style.color = '#7a3d00'; rt.style.textShadow = 'none'; }
        ui.text('Text_rank_reward_1', 'Hạng hiện tại:');
        ui.text('Text_keep_1', 'Giữ hạng cuối mùa nhận:');
        const myRankEl = p4?.querySelector('[data-n="Text_myreward_rank"]');
        if (myRankEl) { myRankEl.textContent = String(ov.playerRank); myRankEl.style.color = '#c0392b'; myRankEl.style.fontSize = '26px'; myRankEl.style.left = '218px'; }
        const myTier = SEASON_TIERS.find(t => ov.playerRank >= t.min && ov.playerRank <= t.max) || SEASON_TIERS[SEASON_TIERS.length - 1];
        const noRew = p4?.querySelector('[data-n="Text_no_reward_1"]');
        if (noRew) {
            noRew.textContent = `${fmt(myTier.gems)} 💎  •  ${fmt(myTier.coins)} Xu Đấu Trường`;
            noRew.style.left = '276px';
            noRew.style.width = '360px';
            noRew.style.fontSize = '21px';
            noRew.style.color = '#7a3d00';
            noRew.style.textShadow = 'none';
        }
        const myList = p4?.querySelector('[data-n="ListView_rank_reward"]');
        if (myList) myList.innerHTML = '';

        const list = ui.el('ListView_rank_reward_1');
        if (!list) return;
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'column';
        list.style.gap = '8px';
        list.style.padding = '8px 6px';

        SEASON_TIERS.forEach((tier, idx) => {
            const isMine = ov.playerRank >= tier.min && ov.playerRank <= tier.max;
            const row = document.createElement('div');
            row.style.cssText = `position:relative;flex:0 0 auto;width:100%;height:74px;display:flex;align-items:center;justify-content:space-between;padding:0 18px;box-sizing:border-box;border-radius:10px;`
                + `background:${isMine ? 'linear-gradient(90deg,rgba(255,232,140,.92),rgba(255,248,214,.92))' : 'rgba(255,248,232,.88)'};`
                + `border:2px solid ${isMine ? '#d97706' : '#c9a66b'};color:#4a280a;font-family:'HVBV-UTM',sans-serif`;
            const rankBadge = idx < 3
                ? `<span style="display:inline-flex;align-items:center;gap:8px;font:900 22px HVBV-UTM,sans-serif;color:${idx === 0 ? '#b45309' : idx === 1 ? '#475569' : '#9a3412'}"><img src="${uiTex(`number_${idx + 1}.png`)}" style="width:36px;height:36px;object-fit:contain"> ${tier.label}</span>`
                : `<span style="font:900 20px HVBV-UTM,sans-serif;color:#5c3310">${tier.label}</span>`;
            const titleTag = tier.title ? `<div style="font:700 14px HVBV-UTM,sans-serif;color:#9a3412">Danh hiệu: ${tier.title}</div>` : '';
            row.innerHTML = `
                <div style="min-width:190px">${rankBadge}${titleTag}</div>
                <div style="display:flex;align-items:center;gap:16px;font:800 19px HVBV-UTM,sans-serif;color:#5c3310">
                    <span>💎 ${fmt(tier.gems)}</span>
                    <span>🏅 ${fmt(tier.coins)} Xu</span>
                </div>
            `;
            list.appendChild(row);
        });
    }

    await load();
    return ui;
}
