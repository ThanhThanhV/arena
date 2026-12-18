// Classic — Tháp Vô Tận (UITower CSB gốc) theo tower_pb gốc: TAB_ClimbTower Type 1 (1.500 tầng, quái TAB_Monster),
// khiêu chiến tầng tower_process+1 (FirstDrop), càn quét tầng cao nhất (ResDrop, lượt TAB_Vip 10021/10022),
// thưởng mốc TAB_StageClear Type 2 — API /api/original/tower/**.
import { openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { playBattle } from './battle.js';
import { openLine } from './line.js';
import { openRankDetail } from './rank.js';
import { openStageClearBox } from './stage-clear-box.js';

let activeUi = null;
let overview = null;
let busy = false;
let towerRun = 0;
let towerOnClose = null;

const fmt = (v) => Number(v || 0).toLocaleString('vi-VN');
const HEAD = '/classic-game/res/icon/HeroHead/herohead_';
const RACE_ICONS = { 1: 'common_33.png', 2: 'common_34.png', 3: 'common_35.png', 4: 'common_36.png', 5: 'common_37.png', 7: 'common_382.png' };
const awardText = (award) => (award || []).slice(0, 6).map(a => `${a.name} ×${fmt(a.count)}`).join(' • ') || 'không có vật phẩm';

function renderTower() {
    if (!activeUi) return;
    const ui = activeUi;
    const t = overview;
    const highest = Number(t?.floor || 0);
    ui.text('Text_settle', t && t.freeSweepLeft > 0 ? 'Càn quét miễn phí:' : 'Lượt mua càn quét:');
    ui.text('Text_settle_num', t ? (t.freeSweepLeft > 0 ? String(t.freeSweepLeft) : `${t.buySweepLeft}`) : '');
    const sNum = ui.el('Text_settle_num');
    if (sNum) sNum.style.left = '332px';

    let banner = ui.root.querySelector('.cl-tower-power');
    if (!banner) {
        banner = document.createElement('div');
        banner.className = 'hvu hvu-text cl-tower-power';
        banner.style.cssText = 'left:48px;bottom:1078px;width:624px;height:32px;justify-content:center;border-radius:16px;'
            + 'background:rgba(14,10,28,.92);border:1px solid #d4af5a;font-size:15.5px;color:#ffe9a6;text-shadow:0 1px 3px #000;z-index:25';
        ui.root.appendChild(banner);
    }
    const cur = (t?.floors || []).find(f => f.current);
    const power = Number(state.data?.totalTeamPower || 0);
    banner.textContent = `Tầng ${highest}/${fmt(t?.maxFloor || 0)} • LC: ${fmtCompact(power)} / Đề xuất: ${fmtCompact(cur?.fightValueRecommend || 0)}`;
    banner.style.color = cur && power < cur.fightValueRecommend ? '#ff9f8e' : '#a8ff9f';

    const list = ui.el('ListView_tower');
    const tpl = ui.el('Panel_tower');
    const heroTpl = ui.el('Panel_hero');
    if (!list || !tpl || !t) return;
    list.innerHTML = '';
    list.style.flexDirection = 'column';
    list.style.flexWrap = 'nowrap';
    list.style.gap = '0px';

    [...(t.floors || [])].sort((a, b) => b.floor - a.floor).forEach((f) => {
        const row = tpl.cloneNode(true);
        row.classList.remove('hvu-hide');
        row.style.left = '';
        row.style.bottom = '';
        const q = (n) => row.querySelector(`[data-n="${n}"]`);
        const layerTxt = q('Text_layers');
        if (layerTxt) layerTxt.textContent = f.name;
        const mask = q('Image_mask');
        if (mask) mask.classList.toggle('hvu-hide', !(f.floor > highest + 1));

        const btnChal = q('Button_challenge');
        const btnRaid = q('Button_raiding');
        const btnCost = q('Button_raiding_cost');
        const sweepable = f.floor === highest && highest > 0;
        if (btnRaid) {
            btnRaid.classList.toggle('hvu-hide', !(sweepable && t.freeSweepLeft > 0));
            const rt = btnRaid.querySelector('[data-n="Text_raiding"]'); if (rt) rt.textContent = 'Càn quét';
            btnRaid.onclick = (ev) => { ev.stopPropagation(); sweep(); };
        }
        if (btnCost) {
            btnCost.classList.toggle('hvu-hide', !(sweepable && t.freeSweepLeft <= 0 && t.nextSweepCost > 0));
            const ct = btnCost.querySelector('[data-n="Text_raiding_cost"]'); if (ct) ct.textContent = String(t.nextSweepCost);
            btnCost.onclick = (ev) => { ev.stopPropagation(); sweep(); };
        }
        if (btnChal) {
            btnChal.classList.toggle('hvu-hide', !f.current);
            btnChal.classList.toggle('hvu-disabled', busy);
            const ct = btnChal.querySelector('[data-n="Text_challenge"]');
            if (ct) ct.textContent = busy ? 'Đang vào...' : 'Khiêu chiến';
            btnChal.onclick = (ev) => { ev.stopPropagation(); if (!busy) startBattle(); };
        }
        const msgBtn = q('Button_message');
        if (msgBtn) {
            msgBtn.style.left = '632px';
            msgBtn.style.bottom = '196px';
            msgBtn.style.zIndex = '12';
            const mt = msgBtn.querySelector('[data-n="Text_message"]');
            if (mt) mt.textContent = 'Chi tiết';
            msgBtn.onclick = (ev) => {
                ev.stopPropagation();
                const mons = (f.monsters || []).map(m => `${m.name} Lv${m.level}`).join(', ');
                showToast(`${f.name} • Quái: ${mons} • Lực chiến quái ${fmt(f.fightValue)} • Thưởng lần đầu: ${awardText(f.firstReward)}`);
            };
        }
        const hList = q('ListView_heros');
        if (hList && heroTpl) {
            hList.innerHTML = '';
            hList.style.justifyContent = 'center';
            hList.style.alignItems = 'flex-end';
            hList.style.gap = '10px';
            (f.monsters || []).forEach(m => {
                const hc = heroTpl.cloneNode(true);
                hc.classList.remove('hvu-hide');
                hc.style.position = 'relative';
                hc.style.left = '';
                hc.style.bottom = '';
                hc.style.width = '102px';
                hc.style.height = '180px';
                const lineImg = hc.querySelector('[data-n="Image_line"]');
                if (lineImg) lineImg.classList.add('hvu-hide');
                const tp = hc.querySelector('[data-n="Image_type"]');
                if (tp) {
                    const rTex = RACE_ICONS[Number(m.race || 0)];
                    tp.classList.toggle('hvu-hide', !rTex);
                    if (rTex) tp.style.backgroundImage = `url('${uiTex(rTex)}')`;
                }
                const lv = hc.querySelector('[data-n="Text_hero_lv"]');
                if (lv) lv.textContent = `Lv.${m.level}`;
                const hold = hc.querySelector('[data-n="Panel_hero_hold"]');
                if (hold) {
                    hold.innerHTML = '';
                    hold.style.background = `url('${HEAD}${m.shapeId}.png') center/contain no-repeat`;
                    hold.title = m.name;
                }
                hList.appendChild(hc);
            });
        }
        if (f.cleared) {
            const doneTag = document.createElement('div');
            doneTag.className = 'hvu hvu-text';
            doneTag.style.cssText = 'left:430px;bottom:84px;width:220px;height:40px;justify-content:center;border-radius:12px;'
                + 'background:rgba(20,90,45,.86);border:1px solid #6ee7b7;color:#d1fae5;font-size:20px;font-weight:800';
            doneTag.textContent = '✓ Đã chinh phục';
            row.appendChild(doneTag);
        }
        list.appendChild(row);
    });
}

async function sweep() {
    const t = overview;
    if (!t) return;
    if (t.freeSweepLeft <= 0 && t.nextSweepCost > 0
        && !(await openComicConfirmModal({ title: 'Càn quét', desc: `Tốn ${fmt(t.nextSweepCost)} Kim Cương để càn quét tầng ${t.floor}?` }))) return;
    withActionLock(async () => {
        try {
            const r = await GameApi.sweepOriginalTower();
            showToast(`Càn quét: ${awardText(r.award)}`);
            await refreshState();
            await loadOverview();
        } catch (e) { showToast(e.message || 'Không càn quét được', true); }
    });
}

async function loadOverview() {
    try {
        overview = await GameApi.getOriginalTower();
        renderTower();
    } catch (e) {
        showToast(e.message || 'Không tải được dữ liệu Tháp Vô Tận', true);
    }
}

async function startBattle() {
    if (busy || !activeUi) return;
    busy = true;
    const runId = ++towerRun;
    renderTower();
    try {
        const res = await GameApi.challengeOriginalTower();
        const report = { ...res.battle, originalAward: res.award };
        await playBattle(report, {
            host: document.getElementById('classicRoot'),
            title: report.stageTitle || 'Tháp Vô Tận',
            playerName: state.data?.profile?.username || 'Bạn',
            onClose: async () => {
                await refreshState();
                await loadOverview();
                showToast(report.victory ? 'Đã chinh phục tầng tháp!' : 'Chưa vượt qua tầng này. Bạn có thể nâng cấp đội hình rồi thử lại!');
            },
            onReplay: async () => {
                await refreshState();
                if (runId !== towerRun) return;
                busy = false;
                await startBattle();
            },
        });
    } catch (e) {
        if ((e.message || '').includes('Chưa bày trận')) {
            if (runId === towerRun) busy = false;
            showToast('Hãy xếp tướng gốc vào đội hình trước khi khiêu chiến.', true);
            await openLine({ onBattle: () => startBattle() });
            return;
        }
        showToast(e.message || 'Không thể khiêu chiến Tháp Vô Tận', true);
    } finally {
        if (runId === towerRun) {
            busy = false;
            renderTower();
        }
    }
}

export async function openTower(opts = {}) {
    closeTower();
    towerOnClose = typeof opts.onClose === 'function' ? opts.onClose : null;
    const ui = await openHvbvScreen('UITower', { touchClose: false });
    activeUi = ui;

    ['Image_18add', 'Button_add', 'Button_fund', 'Panel_tower', 'Panel_hero'].forEach(n => ui.hide(n));
    const rewBtn = ui.el('Button_rewards');
    if (rewBtn) [...rewBtn.childNodes].forEach(n => { if (n.nodeType === 3) n.nodeValue = ''; });
    ui.text('Text_rewards', 'Thưởng mốc');
    ui.text('Text_rank', 'Xếp hạng');

    ui.all('Button_back').forEach(b => ui.click(b, () => closeTower()));
    ui.click('Button_rank', () => openRankDetail('TOWER', 'Bảng Tháp Vô Tận'));
    ui.click('Button_rewards', () => {
        openStageClearBox({
            progressPrefix: 'Tầng',
            loadData: async () => {
                await loadOverview();
                return { progress: overview?.floor || 0, items: overview?.stageClear || [] };
            },
            claimNext: () => GameApi.claimOriginalTowerStageClear(),
            onGoto: () => startBattle(),
        });
    });
    ui.click('Button_instr', () => showToast('Tháp Vô Tận: thắng tầng hiện tại nhận thưởng lần đầu; càn quét tầng cao nhất nhận thưởng lặp lại (2 lượt miễn phí/ngày, mua thêm 3 lượt).'));

    overview = null;
    renderTower();
    await loadOverview();
    return ui;
}

export function closeTower() {
    if (activeUi) {
        activeUi.close();
        activeUi = null;
        const cb = towerOnClose;
        towerOnClose = null;
        if (cb) cb();
    }
}
