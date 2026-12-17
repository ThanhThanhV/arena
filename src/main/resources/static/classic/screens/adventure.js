// Classic — Mạo Hiểm (UIAdventureDaily CSB gốc): Phó Bản Ngày theo TAB_Instance gốc (/api/original/instances/**)
// & Săn Boss Thế Giới (tạm dùng /api/pve/boss/** cho tới khi có Tấn Công Thứ Nguyên gốc).
import { itemCell, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshState, showToast, state } from '../core/state.js';
import { playBattle } from './battle.js';
import { openLine } from './line.js';

let activeUi = null;
let overview = null;
let activeKey = 1; // TAB_Instance.Type (1..6) hoặc 'BOSS'
let instances = [];
const ITEM_ICON = '/classic-game/res/icon/Item/item_';
const INSTANCE_ICON = { 1: '🪙', 2: '📘', 3: '🦸', 4: '🔮', 5: '💠', 6: '🎁' };
const awardText = (award) => (award || []).slice(0, 6).map(a => `${a.name} ×${fmt(a.count)}`).join(' • ') || 'không có vật phẩm';
let busy = false;
let dungeonRun = 0;

const fmt = (v) => Number(v || 0).toLocaleString('vi-VN');

function renderAdventure() {
    if (!activeUi) return;
    const ui = activeUi;
    const boss = overview?.boss || null;

    const tabs = [
        ...instances.map((d, i) => ({ key: d.type, label: d.typeName.replace(/^PB\s*/i, ''), icon: INSTANCE_ICON[d.type] || '⚔', banner: `icon_uiadventuredaily_ui_adventuredaily_${(i % 4) + 1}.png` })),
        ...(boss ? [{ key: 'BOSS', label: 'Săn Boss', icon: '🐉', banner: 'icon_uiadventuredaily_ui_adventuredaily_1.png' }] : []),
    ];
    if (tabs.length && !tabs.some(t => t.key === activeKey)) activeKey = tabs[0].key;

    const tabList = ui.el('ListView_40');
    const tabTpl = ui.el('Panel_type');
    if (tabList && tabTpl) {
        tabList.innerHTML = '';
        tabList.style.flexWrap = 'nowrap';
        tabList.style.alignItems = 'center';
        tabList.style.gap = '6px';
        tabList.style.left = '36px';
        tabList.style.bottom = '976px';
        tabList.style.width = '648px';
        tabList.style.height = '112px';
        tabList.style.overflowX = 'auto';
        tabList.style.overflowY = 'hidden';
        tabList.style.justifyContent = 'flex-start';
        tabs.forEach((t) => {
            const c = tabTpl.cloneNode(true);
            c.classList.remove('hvu-hide');
            c.classList.add('hvu-clickable');
            c.style.position = 'relative';
            c.style.left = '';
            c.style.bottom = '';
            c.style.width = '86px';
            c.style.height = '106px';
            c.style.flex = '0 0 86px';
            const sel = t.key === activeKey;
            const eff = c.querySelector('[data-n="Panel_select_effect"]');
            if (eff) eff.classList.toggle('hvu-hide', !sel);
            const btn = c.querySelector('[data-n="Button_crossing"]');
            if (btn) {
                btn.style.left = '9px';
                btn.style.bottom = '30px';
                btn.style.width = '68px';
                btn.style.height = '68px';
                btn.style.transform = 'none';
                btn.style.filter = sel ? 'brightness(1.22) drop-shadow(0 0 8px #ffd36b)' : 'brightness(.82)';
                btn.innerHTML = `<div style="position:absolute;inset:0;display:flex;align-items:center;justify-content:center;font-size:30px">${t.icon}</div>`;
                btn.onclick = (ev) => { ev.stopPropagation(); activeKey = t.key; renderAdventure(); };
            }
            let lbl = c.querySelector('.adv-tab-lbl');
            if (!lbl) {
                lbl = document.createElement('div');
                lbl.className = 'hvu hvu-text adv-tab-lbl';
                lbl.style.cssText = 'left:0;bottom:2px;width:86px;height:24px;justify-content:center;font-size:14px;color:#fff;text-shadow:0 1px 3px #000';
                c.appendChild(lbl);
            }
            lbl.textContent = t.label;
            lbl.style.color = sel ? '#ffe873' : '#f2e8cf';
            c.onclick = (ev) => { ev.stopPropagation(); activeKey = t.key; renderAdventure(); };
            tabList.appendChild(c);
        });
    }

    const activeTab = tabs.find(t => t.key === activeKey);
    const bannerEl = ui.el('Image_copies');
    if (bannerEl && activeTab) {
        bannerEl.style.backgroundImage = `url('${uiTex(activeTab.banner)}')`;
    }

    const list = ui.el('ListView_copies');
    const rowTpl = ui.el('Panel_copies');
    if (!list || !rowTpl) return;
    list.innerHTML = '';
    list.style.flexDirection = 'column';
    list.style.flexWrap = 'nowrap';
    list.style.gap = '8px';

    if (!overview) {
        const loading = document.createElement('div');
        loading.className = 'hvu hvu-text';
        loading.style.cssText = 'position:relative;width:100%;height:140px;justify-content:center;align-items:center;font-size:22px;color:#6e3a10;text-shadow:none';
        loading.textContent = 'Đang tải dữ liệu Mạo Hiểm...';
        list.appendChild(loading);
        return;
    }

    if (activeKey === 'BOSS' && boss) {
        const leftAttempts = Math.max(0, Number(boss.maxDailyAttempts || 0) - Number(boss.attemptsUsed || 0));
        ui.text('Text_residuals', `Săn Boss • Còn ${leftAttempts}/${boss.maxDailyAttempts || 0} lượt • ST: ${fmtCompact(boss.dailyDamage)}`);

        // Thẻ Khiêu chiến Boss Thế Giới
        const bossRow = rowTpl.cloneNode(true);
        bossRow.classList.remove('hvu-hide');
        bossRow.style.position = 'relative'; bossRow.style.left = ''; bossRow.style.bottom = '';
        const q = (n) => bossRow.querySelector(`[data-n="${n}"]`);
        const diff = q('Text_difficulty'); if (diff) diff.textContent = 'BOSS';
        const fo = q('Text_fight_open'); if (fo) { fo.textContent = `Kỷ lục: ${fmtCompact(boss.bestDamage)}`; fo.style.color = '#6e3a10'; fo.style.textShadow = 'none'; }
        ['Button_raiding', 'Button_notopen', 'Image_forward'].forEach(n => { const e = q(n); if (e) e.classList.add('hvu-hide'); });
        const bList = q('ListView_item');
        if (bList) {
            bList.innerHTML = '';
            const info = document.createElement('div');
            info.className = 'hvu hvu-text hvu-wrap';
            info.style.cssText = 'position:relative;width:300px;height:96px;padding:8px 6px;font-size:18px;color:#4a280a;text-shadow:none;line-height:1.35';
            info.textContent = `${boss.name || 'Boss Thế Giới'} • Tổng ST ngày: ${fmtCompact(boss.dailyDamage)} / ${fmtCompact(boss.bossHp)}`;
            bList.appendChild(info);
        }
        const btn = q('Button_challenge');
        if (btn) {
            btn.classList.remove('hvu-hide');
            btn.classList.toggle('hvu-disabled', busy || leftAttempts <= 0);
            btn.querySelectorAll('.hvu-text').forEach(x => { x.textContent = ''; });
            const t = btn.querySelector('.hvu-text') || (() => {
                const x = document.createElement('div'); x.className = 'hvu hvu-text';
                x.style.cssText = 'inset:0;width:100%;height:100%;justify-content:center;font-size:22px;color:#fff;text-shadow:0 1px 3px #000';
                btn.appendChild(x); return x;
            })();
            t.textContent = leftAttempts > 0 ? 'Săn Boss' : 'Hết lượt';
            btn.onclick = (ev) => { ev.stopPropagation(); if (!busy && leftAttempts > 0) fightBoss(); };
        }
        list.appendChild(bossRow);

        // Các mốc thưởng sát thương Boss
        (boss.milestones || []).forEach((m) => {
            const row = rowTpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.style.position = 'relative'; row.style.left = ''; row.style.bottom = '';
            const rq = (n) => row.querySelector(`[data-n="${n}"]`);
            const rd = rq('Text_difficulty'); if (rd) rd.textContent = `Mốc ${m.index + 1}`;
            const rf = rq('Text_fight_open'); if (rf) { rf.textContent = `${fmtCompact(m.damageThreshold)} ST`; rf.style.color = '#6e3a10'; rf.style.textShadow = 'none'; }
            ['Button_raiding', 'Button_notopen', 'Image_forward'].forEach(n => { const e = rq(n); if (e) e.classList.add('hvu-hide'); });
            const rl = rq('ListView_item');
            if (rl) {
                rl.innerHTML = '';
                const rew = [m.gold ? `${fmtCompact(m.gold)} Vàng` : null, m.gems ? `${fmtCompact(m.gems)} KC` : null, m.tickets ? `${m.tickets} Vé` : null, m.bonusItemName].filter(Boolean).join(' • ');
                const txt = document.createElement('div');
                txt.className = 'hvu hvu-text hvu-wrap';
                txt.style.cssText = 'position:relative;width:300px;height:96px;padding:12px 6px;font-size:18px;color:#4a280a;text-shadow:none;line-height:1.35';
                txt.textContent = `Thưởng: ${rew}`;
                rl.appendChild(txt);
            }
            const cbtn = rq('Button_challenge');
            if (cbtn) {
                const canClaim = m.reached && !m.claimed;
                cbtn.classList.toggle('hvu-disabled', busy || !canClaim);
                cbtn.querySelectorAll('.hvu-text').forEach(x => { x.textContent = ''; });
                const t = cbtn.querySelector('.hvu-text') || (() => {
                    const x = document.createElement('div'); x.className = 'hvu hvu-text';
                    x.style.cssText = 'inset:0;width:100%;height:100%;justify-content:center;font-size:21px;color:#fff;text-shadow:0 1px 3px #000';
                    cbtn.appendChild(x); return x;
                })();
                t.textContent = m.claimed ? 'Đã nhận' : canClaim ? 'Nhận thưởng' : 'Chưa đạt';
                cbtn.onclick = (ev) => { ev.stopPropagation(); if (!busy && canClaim) claim(m.index); };
            }
            list.appendChild(row);
        });
        return;
    }

    const d = instances.find(x => x.type === activeKey) || instances[0];
    if (!d) return;
    const rem = d.freeLeft + d.buyLeft;
    ui.text('Text_residuals', `${d.typeName} • Còn ${d.freeLeft} lượt miễn phí${d.buyLeft ? ` + ${d.buyLeft} lượt mua (${d.nextCost} KC)` : ''}`);
    const sweepAll = ui.el('Button_onesweep');
    if (sweepAll) {
        sweepAll.classList.toggle('hvu-hide', !instances.some(x => x.maxDifficulty > 0 && x.freeLeft > 0));
        sweepAll.onclick = (ev) => { ev.stopPropagation(); if (!busy) sweep(d.type, true); };
    }

    (d.levels || []).forEach((t) => {
        const row = rowTpl.cloneNode(true);
        row.classList.remove('hvu-hide');
        row.style.position = 'relative'; row.style.left = ''; row.style.bottom = '';
        const q = (n) => row.querySelector(`[data-n="${n}"]`);
        const diffImg = q('Image_difficulty');
        if (diffImg) diffImg.style.backgroundImage = `url('${uiTex(`icon_uiadventuredaily_ui_adventuredaily_level_${Math.min(4, Math.max(1, t.difficultyIcon))}.png`)}')`;
        const diffTxt = q('Text_difficulty');
        if (diffTxt) diffTxt.textContent = t.name;
        const fo = q('Text_fight_open');
        if (fo) { fo.textContent = `Đề xuất LC: ${fmtCompact(t.fightValueRecommend)}`; fo.style.color = '#6e3a10'; fo.style.textShadow = 'none'; }
        ['Button_notopen', 'Image_forward'].forEach(n => { const e = q(n); if (e) e.classList.add('hvu-hide'); });

        const itemList = q('ListView_item');
        if (itemList) {
            itemList.innerHTML = '';
            itemList.style.flexWrap = 'nowrap';
            itemList.style.alignItems = 'center';
            itemList.style.gap = '6px';
            (t.reward || []).slice(0, 3).forEach(it => {
                const cell = itemCell({ icon: `${ITEM_ICON}${it.icon}.png`, quality: it.quality, count: fmtCompact(it.count), size: 78 });
                cell.style.position = 'relative'; cell.style.left = ''; cell.style.top = '';
                cell.title = `${it.name} ×${fmt(it.count)}`;
                itemList.appendChild(cell);
            });
        }

        const setTxt = (n, v) => { const e = q(n); if (e) e.textContent = v; };
        setTxt('Text_notopen', 'Chưa mở');
        setTxt('Text_raiding_des', 'Càn quét');
        setTxt('Text_raiding_num', d.freeLeft > 0 ? `Miễn phí ${d.freeLeft}` : (d.nextCost > 0 ? `${d.nextCost} KC` : ''));
        setTxt('Text_challenge_num', '');
        const isTop = t.difficulty === d.maxDifficulty && d.maxDifficulty > 0;
        const raid = q('Button_raiding');
        if (raid) {
            raid.classList.toggle('hvu-hide', !isTop || rem <= 0);
            raid.onclick = (ev) => { ev.stopPropagation(); if (!busy) sweep(d.type, false); };
        }
        const btn = q('Button_challenge');
        if (btn) {
            btn.classList.toggle('hvu-hide', !t.unlocked || isTop);
            btn.classList.toggle('hvu-disabled', busy || rem <= 0);
            btn.querySelectorAll('.hvu-text').forEach(x => { x.textContent = ''; });
            const lbl = btn.querySelector('.hvu-text') || (() => {
                const x = document.createElement('div'); x.className = 'hvu hvu-text';
                x.style.cssText = 'inset:0;width:100%;height:100%;justify-content:center;font-size:22px;color:#fff;text-shadow:0 1px 3px #000';
                btn.appendChild(x); return x;
            })();
            lbl.textContent = rem > 0 ? (t.cleared ? 'Đánh lại' : 'Khiêu chiến') : 'Hết lượt';
            btn.onclick = (ev) => { ev.stopPropagation(); if (!busy && rem > 0) openDungeonLine(d.type, t.difficulty); };
        }
        if (!t.unlocked) {
            const nop = q('Button_notopen'); if (nop) nop.classList.remove('hvu-hide');
            row.style.filter = 'grayscale(.7)';
        }
        list.appendChild(row);
        if (t.difficulty === Math.max(1, d.maxDifficulty)) requestAnimationFrame(() => row.scrollIntoView({ block: 'center' }));
    });
}

async function sweep(type, all) {
    if (busy) return;
    busy = true;
    try {
        const r = await GameApi.sweepOriginalInstance(type, all);
        showToast(`Càn quét${all ? ' tất cả' : ''}: ${awardText(r.award)}`);
        await refreshState();
        await loadOverview();
    } catch (e) {
        showToast(e.message || 'Không càn quét được', true);
    } finally {
        busy = false;
        renderAdventure();
    }
}

async function loadOverview() {
    try {
        const [ov, inst] = await Promise.all([GameApi.getPveOverview().catch(() => null), GameApi.getOriginalInstances()]);
        overview = ov || {};
        instances = inst || [];
        renderAdventure();
    } catch (e) {
        showToast(e.message || 'Không tải được dữ liệu Mạo Hiểm', true);
    }
}

async function openDungeonLine(type, tier) {
    if (busy) return;
    try {
        // Bản gốc mở UILine trước: người chơi xác nhận/xếp đội hình rồi mới gửi MSG_INSTANCE_CHALLENGE_REQ.
        await openLine({ onBattle: () => fightDungeon(type, tier) });
    } catch (e) {
        showToast(e.message || 'Không mở được đội hình Phó Bản', true);
    }
}

async function fightDungeon(type, tier) {
    if (busy) return;
    busy = true;
    const runId = ++dungeonRun;
    renderAdventure();
    try {
        const res = await GameApi.challengeOriginalInstance(type, tier);
        const battle = res?.battle;
        if (!battle || !Array.isArray(battle.initialUnits) || !Array.isArray(battle.events)) {
            throw new Error('Dữ liệu trận Phó bản không hợp lệ, không thể mở màn chiến đấu.');
        }
        const report = { ...battle, originalAward: res.award };
        await playBattle(report, {
            host: document.getElementById('classicRoot'),
            title: report.stageTitle || 'Phó Bản Ngày',
            playerName: state.data?.profile?.username || 'Bạn',
            onClose: async () => {
                await refreshState();
                await loadOverview();
                showToast(report.victory ? `Vượt phó bản: ${awardText(res.award)}` : 'Phó bản thất bại (không mất lượt).');
            },
            onReplay: async () => {
                await refreshState();
                // playBattle gọi callback trước khi promise của trận cũ kết thúc.
                // Mở khóa trước khi khởi chạy trận mới; runId ngăn finally của trận cũ
                // ghi đè trạng thái busy của trận vừa được mở.
                if (runId !== dungeonRun) return;
                busy = false;
                await fightDungeon(type, tier);
            },
        });
    } catch (e) {
        showToast(e.message || 'Không thể vào phó bản', true);
    } finally {
        if (runId === dungeonRun) {
            busy = false;
            renderAdventure();
        }
    }
}

async function fightBoss() {
    if (busy) return;
    busy = true;
    renderAdventure();
    try {
        const result = await GameApi.battleWorldBoss();
        await playBattle(result.report, {
            host: document.getElementById('classicRoot'),
            title: result.report.stageTitle || 'Săn Boss Thế Giới',
            playerName: state.data?.profile?.username || 'Bạn',
            onClose: async () => {
                await refreshState();
                await loadOverview();
                showToast(`Lượt này gây ${fmt(result.damageDealt)} sát thương Boss!`);
            },
            onReplay: async () => {
                await refreshState();
                await fightBoss();
            },
        });
    } catch (e) {
        showToast(e.message || 'Không thể săn Boss', true);
    } finally {
        busy = false;
        renderAdventure();
    }
}

async function claim(index) {
    if (busy) return;
    busy = true;
    renderAdventure();
    try {
        await GameApi.claimBossMilestone(Number(index));
        await refreshState();
        await loadOverview();
        showToast('Đã nhận mốc thưởng Boss!');
    } catch (e) {
        showToast(e.message || 'Không nhận được thưởng', true);
    } finally {
        busy = false;
        renderAdventure();
    }
}

export async function openAdventure() {
    closeAdventure();
    const ui = await openHvbvScreen('UIAdventureDaily', { touchClose: false });
    activeUi = ui;
    // Căn Image_2 gốc (đặt lệch ở 3481,1973 trong CSB) vào chính giữa khung 720×1280
    const bg2 = ui.el('Image_2');
    if (bg2 && parseFloat(bg2.style.left || '0') > 1000) {
        bg2.style.left = '4px';
        bg2.style.bottom = '132px';
    }
    ['Panel_type', 'Panel_copies', 'Panel_item', 'Button_free', 'Button_hero_favor']
        .forEach(n => ui.hide(n));
    ui.all('Button_back').forEach(b => ui.click(b, () => closeAdventure()));
    ui.click('Button_tips', () => showToast('Phó Bản Ngày: mỗi loại 2 lượt miễn phí/ngày; vượt độ khó mới để mở độ khó kế; càn quét độ khó cao nhất đã qua.'));

    overview = null;
    renderAdventure();
    await loadOverview();
    return ui;
}

export function closeAdventure() {
    if (activeUi) {
        activeUi.close();
        activeUi = null;
    }
}
