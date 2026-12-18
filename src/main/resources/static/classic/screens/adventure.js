// Classic — Mạo Hiểm (UIAdventureDaily CSB gốc): Phó Bản Ngày theo TAB_Instance gốc (/api/original/instances/**)
// & Săn Boss gốc — Tấn Công Thứ Nguyên theo TAB_BossLevel / TAB_BossLevelReward (/api/original/boss/**).
import { itemCell, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshState, showToast, state } from '../core/state.js';
import { playBattle } from './battle.js';
import { openLine } from './line.js';
import { openRisks } from './risks.js';

let activeUi = null;
let bossOverview = null;
let activeKey = 1; // TAB_Instance.Type (1..6) hoặc 'BOSS'
let instances = [];
let loaded = false;
const ITEM_ICON = '/classic-game/res/icon/Item/item_';
const HERO_HEAD = '/classic-game/res/icon/HeroHead/herohead_';
const ADV_DAILY_DIR = '/classic-game/res/icon/UIAdventureDaily/';
const INSTANCE_ICON = { 1: '🪙', 2: '📘', 3: '🦸', 4: '🔮', 5: '💠', 6: '🎁' };
const awardText = (award) => (award || []).slice(0, 6).map(a => `${a.name} ×${fmt(a.count)}`).join(' • ') || 'không có vật phẩm';
let busy = false;
let battleRun = 0;

const fmt = (v) => Number(v || 0).toLocaleString('vi-VN');

function renderAdventure() {
    if (!activeUi) return;
    const ui = activeUi;
    const boss = bossOverview;

    const tabs = [
        ...instances.map((d, i) => {
            const idx = Math.min(6, Math.max(1, Number(d.type) || (i + 1)));
            return {
                key: d.type,
                label: d.typeName.replace(/^PB\s*/i, ''),
                icon: INSTANCE_ICON[d.type] || '⚔',
                iconUrl: `${ADV_DAILY_DIR}ui_adventuredaily_icon_${idx}.png`,
                bannerUrl: `${ADV_DAILY_DIR}ui_adventuredaily_${idx}.png`,
            };
        }),
        ...(boss ? [{
            key: 'BOSS',
            label: 'Săn Boss',
            icon: '🐉',
            iconUrl: `${ADV_DAILY_DIR}ui_adventuredaily_icon_3.png`,
            bannerUrl: `${ADV_DAILY_DIR}ui_adventuredaily_3.png`,
        }] : []),
        {
            key: 'RISKS',
            label: 'Phái Cử',
            icon: '🧭',
            iconUrl: `${ADV_DAILY_DIR}ui_adventuredaily_icon_6.png`,
            bannerUrl: `${ADV_DAILY_DIR}ui_adventuredaily_6.png`,
        },
    ];
    const selectableTabs = tabs.filter(t => t.key !== 'RISKS');
    if (selectableTabs.length && !selectableTabs.some(t => t.key === activeKey)) {
        activeKey = selectableTabs[0].key;
    }

    const tabList = ui.el('ListView_40');
    const tabTpl = ui.el('Panel_type');
    if (tabList && tabTpl) {
        tabList.innerHTML = '';
        tabList.style.flexWrap = 'nowrap';
        tabList.style.alignItems = 'center';
        tabList.style.gap = tabs.length > 7 ? '3px' : '5px';
        tabList.style.left = '34px';
        tabList.style.bottom = '1012px';
        tabList.style.width = '652px';
        tabList.style.height = '108px';
        tabList.style.zIndex = '14';
        tabList.style.overflowX = 'auto';
        tabList.style.overflowY = 'hidden';
        tabList.style.justifyContent = tabs.length > 7 ? 'flex-start' : 'center';
        tabList.style.paddingLeft = tabs.length > 7 ? '4px' : '0px';
        const tabW = tabs.length > 7 ? 78 : 86;
        const iconSz = tabs.length > 7 ? 58 : 68;
        const iconLeft = Math.round((tabW - iconSz) / 2);
        tabs.forEach((t) => {
            const c = tabTpl.cloneNode(true);
            c.classList.remove('hvu-hide');
            c.classList.add('hvu-clickable');
            c.style.position = 'relative';
            c.style.left = '';
            c.style.bottom = '';
            c.style.width = `${tabW}px`;
            c.style.height = '106px';
            c.style.flex = `0 0 ${tabW}px`;
            const sel = t.key === activeKey;
            const eff = c.querySelector('[data-n="Panel_select_effect"]');
            if (eff) eff.classList.toggle('hvu-hide', !sel);
            const btn = c.querySelector('[data-n="Button_crossing"]');
            if (btn) {
                btn.style.left = `${iconLeft}px`;
                btn.style.bottom = '32px';
                btn.style.width = `${iconSz}px`;
                btn.style.height = `${iconSz}px`;
                btn.style.transform = 'none';
                btn.style.filter = sel ? 'brightness(1.22) drop-shadow(0 0 8px #ffd36b)' : 'brightness(.82)';
                btn.innerHTML = `<img src="${t.iconUrl}" alt="" style="position:absolute;inset:2px;width:calc(100% - 4px);height:calc(100% - 4px);object-fit:contain;pointer-events:none">`;
                btn.onclick = (ev) => {
                    ev.stopPropagation();
                    if (t.key === 'RISKS') { closeAdventure(); openRisks(); return; }
                    activeKey = t.key;
                    renderAdventure();
                };
            }
            let lbl = c.querySelector('.adv-tab-lbl');
            if (!lbl) {
                lbl = document.createElement('div');
                lbl.className = 'hvu hvu-text adv-tab-lbl';
                lbl.style.cssText = `left:0;bottom:4px;width:${tabW}px;height:24px;justify-content:center;font-size:13px;color:#fff;text-shadow:0 1px 3px #000;white-space:nowrap`;
                c.appendChild(lbl);
            }
            lbl.textContent = t.label;
            lbl.style.color = sel ? '#ffe873' : '#f2e8cf';
            c.onclick = (ev) => {
                ev.stopPropagation();
                if (t.key === 'RISKS') { closeAdventure(); openRisks(); return; }
                activeKey = t.key;
                renderAdventure();
            };
            tabList.appendChild(c);
        });
    }

    const activeTab = selectableTabs.find(t => t.key === activeKey) || selectableTabs[0];
    const bannerEl = ui.el('Image_copies');
    if (bannerEl) {
        bannerEl.querySelector('.cl-adv-boss-banner')?.remove();
        if (activeKey === 'BOSS') {
            ui.img(bannerEl, '');
            const bossOverlay = document.createElement('div');
            bossOverlay.className = 'cl-adv-boss-banner';
            bossOverlay.style.cssText = 'position:absolute;inset:0;display:flex;align-items:center;justify-content:space-between;padding:0 28px;border-radius:10px;'
                + 'background:linear-gradient(120deg,#4a0e1d 0%,#8c1d24 55%,#c75d16 100%);border:2px solid #ffd36b;box-sizing:border-box;pointer-events:none';
            bossOverlay.innerHTML = `<div><div style="font:900 32px/1.1 HVBV-Cafeta,HVBV-UTM,sans-serif;color:#ffe873;text-shadow:0 2px 5px #000">TẤN CÔNG THỨ NGUYÊN</div>`
                + `<div style="font:700 17px/1.3 HVBV-UTM,sans-serif;color:#ffe9cc;margin-top:4px;text-shadow:0 1px 3px #000">Săn Boss Kurumi • Gây sát thương nhận 11 mốc thưởng ngày</div></div>`
                + `<img src="${HERO_HEAD}${boss?.shapeId || 425091}.png" alt="" style="width:92px;height:92px;border-radius:14px;border:2px solid #ffe36b;object-fit:cover;box-shadow:0 4px 12px rgba(0,0,0,.6)">`;
            bannerEl.appendChild(bossOverlay);
        } else if (activeTab) {
            ui.img(bannerEl, activeTab.bannerUrl);
            bannerEl.style.backgroundSize = '100% 100%';
            bannerEl.style.backgroundPosition = 'center';
        }
    }

    const list = ui.el('ListView_copies');
    const rowTpl = ui.el('Panel_copies');
    if (!list || !rowTpl) return;
    list.innerHTML = '';
    list.style.flexDirection = 'column';
    list.style.flexWrap = 'nowrap';
    list.style.gap = '8px';

    if (!loaded) {
        const loading = document.createElement('div');
        loading.className = 'hvu hvu-text';
        loading.style.cssText = 'position:relative;width:100%;height:140px;justify-content:center;align-items:center;font-size:22px;color:#6e3a10;text-shadow:none';
        loading.textContent = 'Đang tải dữ liệu Mạo Hiểm...';
        list.appendChild(loading);
        return;
    }

    const sweepAll = ui.el('Button_onesweep');
    if (activeKey === 'BOSS' && boss) {
        if (sweepAll) sweepAll.classList.add('hvu-hide');
        const attemptsLeft = Math.max(0, Number(boss.attemptsLeft || 0));
        const buyLeft = Math.max(0, Number(boss.buyLimit || 0) - Number(boss.buyUsed || 0));
        const nextBuyCost = Number(boss.nextBuyCost || -1);
        const resEl = ui.text(
            'Text_residuals',
            `Săn Boss • Còn ${attemptsLeft} lượt${buyLeft > 0 ? ` (+${buyLeft} mua)` : ''} • ST: ${fmtCompact(boss.dailyDamage)}`
        );
        if (resEl) {
            resEl.style.left = '38px';
            resEl.style.width = '520px';
            resEl.style.fontSize = '17px';
            resEl.style.whiteSpace = 'nowrap';
            resEl.style.overflow = 'hidden';
            resEl.style.textOverflow = 'ellipsis';
        }
        const tipBtn = ui.el('Button_tips');
        if (tipBtn) { tipBtn.style.left = '602px'; tipBtn.style.bottom = '826px'; }

        // Thẻ Khiêu chiến Boss Thứ Nguyên (Kurumi — TAB_BossLevel)
        const bossRow = rowTpl.cloneNode(true);
        bossRow.classList.remove('hvu-hide');
        bossRow.style.position = 'relative'; bossRow.style.left = ''; bossRow.style.bottom = '';
        const q = (n) => bossRow.querySelector(`[data-n="${n}"]`);
        const diffImg = q('Image_difficulty');
        if (diffImg) diffImg.style.backgroundImage = `url('${uiTex('icon_uiadventuredaily_ui_adventuredaily_level_4.png')}')`;
        const diff = q('Text_difficulty');
        if (diff) {
            diff.textContent = `${boss.bossName || 'Kurumi'} Lv.${boss.boss?.level || 205}`;
            diff.style.fontSize = '15px';
            diff.style.whiteSpace = 'nowrap';
        }
        const fo = q('Text_fight_open');
        if (fo) {
            fo.textContent = `LC: ${fmtCompact(boss.boss?.fightValue)} • Kỷ lục: ${fmtCompact(boss.bestDamage)}`;
            fo.style.color = '#6e3a10';
            fo.style.textShadow = 'none';
        }
        ['Button_raiding', 'Button_notopen', 'Image_forward'].forEach(n => { const e = q(n); if (e) e.classList.add('hvu-hide'); });
        const bList = q('ListView_item');
        if (bList) {
            bList.innerHTML = '';
            bList.style.flexWrap = 'nowrap';
            bList.style.alignItems = 'center';
            bList.style.gap = '6px';
            const bossHead = itemCell({
                icon: `${HERO_HEAD}${boss.shapeId || 425091}.png`,
                quality: 5,
                count: `Bậc ${boss.bracketId || 1}`,
                size: 78,
            });
            bossHead.style.position = 'relative'; bossHead.style.left = ''; bossHead.style.top = '';
            bossHead.title = `${boss.bossName} (Lv.${boss.boss?.level || 205}) • ${boss.description || ''}`;
            bList.appendChild(bossHead);
            (boss.everyReward || []).slice(0, 2).forEach(it => {
                const cell = itemCell({ icon: `${ITEM_ICON}${it.icon}.png`, quality: it.quality, count: fmtCompact(it.count), size: 78 });
                cell.style.position = 'relative'; cell.style.left = ''; cell.style.top = '';
                cell.title = `Thưởng mỗi lượt: ${it.name} ×${fmt(it.count)}`;
                bList.appendChild(cell);
            });
        }
        const btn = q('Button_challenge');
        if (btn) {
            const canFight = attemptsLeft > 0;
            const canBuy = !canFight && buyLeft > 0 && nextBuyCost >= 0;
            btn.classList.remove('hvu-hide');
            btn.classList.toggle('hvu-disabled', busy || (!canFight && !canBuy));
            btn.querySelectorAll('.hvu-text').forEach(x => { x.textContent = ''; });
            const t = btn.querySelector('.hvu-text') || (() => {
                const x = document.createElement('div'); x.className = 'hvu hvu-text';
                x.style.cssText = 'inset:0;width:100%;height:100%;justify-content:center;font-size:21px;color:#fff;text-shadow:0 1px 3px #000';
                btn.appendChild(x); return x;
            })();
            t.style.left = '0px';
            t.style.width = '100%';
            t.style.justifyContent = 'center';
            t.textContent = canFight ? 'Săn Boss' : canBuy ? `Mua (${nextBuyCost} KC)` : 'Hết lượt';
            btn.onclick = (ev) => {
                ev.stopPropagation();
                if (busy) return;
                if (canFight) openBossLine();
                else if (canBuy) buyBossAttempt();
            };
        }
        list.appendChild(bossRow);

        // 11 mốc thưởng sát thương ngày theo TAB_BossLevelReward
        (boss.milestones || []).forEach((m) => {
            const row = rowTpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.style.position = 'relative'; row.style.left = ''; row.style.bottom = '';
            const rq = (n) => row.querySelector(`[data-n="${n}"]`);
            const rImg = rq('Image_difficulty');
            if (rImg) rImg.style.backgroundImage = `url('${uiTex(`icon_uiadventuredaily_ui_adventuredaily_level_${Math.min(4, Math.floor(m.index / 3) + 1)}.png`)}')`;
            const rd = rq('Text_difficulty'); if (rd) rd.textContent = `Mốc ${m.index + 1}`;
            const rf = rq('Text_fight_open');
            if (rf) {
                rf.textContent = `${fmt(m.damageThreshold)} ST`;
                rf.style.color = m.reached ? '#207a2f' : '#6e3a10';
                rf.style.textShadow = 'none';
            }
            ['Button_raiding', 'Button_notopen', 'Image_forward'].forEach(n => { const e = rq(n); if (e) e.classList.add('hvu-hide'); });
            const rl = rq('ListView_item');
            if (rl) {
                rl.innerHTML = '';
                rl.style.flexWrap = 'nowrap';
                rl.style.alignItems = 'center';
                rl.style.gap = '6px';
                (m.rewards || []).slice(0, 3).forEach(it => {
                    const cell = itemCell({ icon: `${ITEM_ICON}${it.icon}.png`, quality: it.quality, count: fmtCompact(it.count), size: 78 });
                    cell.style.position = 'relative'; cell.style.left = ''; cell.style.top = '';
                    cell.title = `${it.name} ×${fmt(it.count)}`;
                    rl.appendChild(cell);
                });
            }
            const cbtn = rq('Button_challenge');
            if (cbtn) {
                const canClaim = !!m.claimable;
                cbtn.classList.remove('hvu-hide');
                cbtn.classList.toggle('hvu-disabled', busy || !canClaim);
                cbtn.querySelectorAll('.hvu-text').forEach(x => { x.textContent = ''; });
                const t = cbtn.querySelector('.hvu-text') || (() => {
                    const x = document.createElement('div'); x.className = 'hvu hvu-text';
                    x.style.cssText = 'inset:0;width:100%;height:100%;justify-content:center;font-size:21px;color:#fff;text-shadow:0 1px 3px #000';
                    cbtn.appendChild(x); return x;
                })();
                t.textContent = m.claimed ? 'Đã nhận' : canClaim ? 'Nhận thưởng' : 'Chưa đạt';
                cbtn.onclick = (ev) => { ev.stopPropagation(); if (!busy && canClaim) claimBossMilestone(m.damageThreshold); };
            }
            list.appendChild(row);
        });
        return;
    }

    const d = instances.find(x => x.type === activeKey) || instances[0];
    if (!d) return;
    const rem = d.freeLeft + d.buyLeft;
    ui.text('Text_residuals', `${d.typeName} • Còn ${d.freeLeft} lượt miễn phí${d.buyLeft ? ` + ${d.buyLeft} lượt mua (${d.nextCost} KC)` : ''}`);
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
            btn.querySelectorAll('[data-n*="coin"],[data-n*="diamond"],[data-n*="icon"],img').forEach(ic => {
                ic.classList.toggle('hvu-hide', d.freeLeft > 0);
            });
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
        const [boss, inst] = await Promise.all([
            GameApi.getOriginalBoss().catch(() => null),
            GameApi.getOriginalInstances(),
        ]);
        bossOverview = boss;
        instances = inst || [];
        loaded = true;
        renderAdventure();
    } catch (e) {
        loaded = true;
        showToast(e.message || 'Không tải được dữ liệu Mạo Hiểm', true);
        renderAdventure();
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
    const runId = ++battleRun;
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
                if (runId !== battleRun) return;
                busy = false;
                await fightDungeon(type, tier);
            },
        });
    } catch (e) {
        if (String(e?.message || '').includes('Chưa bày trận')) {
            showToast('Chưa bày trận — hãy xếp đội hình trước khi chiến đấu.', true);
            await openLine({ onBattle: () => fightDungeon(type, tier) });
        } else {
            showToast(e.message || 'Không thể vào phó bản', true);
        }
    } finally {
        if (runId === battleRun) {
            busy = false;
            renderAdventure();
        }
    }
}

async function openBossLine() {
    if (busy) return;
    try {
        await openLine({ onBattle: () => fightBoss() });
    } catch (e) {
        showToast(e.message || 'Không mở được đội hình Săn Boss', true);
    }
}

async function fightBoss() {
    if (busy) return;
    busy = true;
    const runId = ++battleRun;
    renderAdventure();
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
            title: report.stageTitle || 'Tấn Công Thứ Nguyên',
            playerName: state.data?.profile?.username || 'Bạn',
            onClose: async () => {
                await refreshState();
                await loadOverview();
                showToast(`Gây ${fmt(res.damageDealt)} ST • Thưởng: ${awardText(res.award)}`);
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
            await openLine({ onBattle: () => fightBoss() });
        } else {
            showToast(e.message || 'Không thể săn Boss', true);
        }
    } finally {
        if (runId === battleRun) {
            busy = false;
            renderAdventure();
        }
    }
}

async function buyBossAttempt() {
    if (busy) return;
    busy = true;
    renderAdventure();
    try {
        const res = await GameApi.buyOriginalBossAttempt();
        if (res?.overview) bossOverview = res.overview;
        await refreshState();
        showToast(`Đã mua +1 lượt Săn Boss (-${fmt(res?.gemsSpent)} KC).`);
    } catch (e) {
        showToast(e.message || 'Không thể mua lượt Săn Boss', true);
    } finally {
        busy = false;
        renderAdventure();
    }
}

async function claimBossMilestone(threshold) {
    if (busy) return;
    busy = true;
    renderAdventure();
    try {
        const res = await GameApi.claimOriginalBossMilestone(Number(threshold));
        if (res?.overview) bossOverview = res.overview;
        await refreshState();
        showToast(`Đã nhận mốc ${fmt(threshold)} ST: ${awardText(res?.award)}`);
    } catch (e) {
        showToast(e.message || 'Không nhận được thưởng mốc Boss', true);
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
    ui.click('Button_tips', () => showToast(
        activeKey === 'BOSS'
            ? 'Tấn Công Thứ Nguyên: 2 lượt miễn phí + 2 lượt mua/ngày; gây sát thương lên Kurumi để nhận thưởng mỗi lượt và 11 mốc sát thương.'
            : 'Phó Bản Ngày: mỗi loại 2 lượt miễn phí/ngày; vượt độ khó mới để mở độ khó kế; càn quét độ khó cao nhất đã qua.'
    ));

    bossOverview = null;
    loaded = false;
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
