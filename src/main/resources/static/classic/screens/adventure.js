// Classic — Mạo Hiểm (UIAdventureDaily CSB gốc): Phó Bản Ngày theo TAB_Instance gốc (/api/original/instances/**)
// & Săn Boss gốc — Tấn Công Thứ Nguyên theo TAB_BossLevel / TAB_BossLevelReward (/api/original/boss/**).
import { itemCell, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshState, showToast, state } from '../core/state.js';
import { openComicConfirmModal, openRewardModal, openRuleModal, showRewardPopup } from '../core/confirm.js';
import { playBattle } from './battle.js';
import { openLine } from './line.js';
import { openRisks } from './risks.js';
import { openRankDetail } from './rank.js';
import { openVideo } from './video.js';
import { openShopCentre } from './misc.js';
import { closeGrail, openWar } from './grail.js';

// Luật 5 — Phó Bản Ngày (TAB_Rule[5] -> TAB_Describe[1252, 782])
const DAILY_INSTANCE_RULE_5_SECTIONS = [
    {
        heading: 'Quy tắc Phó Bản Ngày (Luật 5)',
        lines: [
            '1. Mỗi loại Phó Bản Ngày có 2 lượt khiêu chiến/càn quét miễn phí mỗi ngày (làm mới lúc 00:00).',
            '2. Tăng cấp VIP có thể dùng Kim Cương mua thêm lượt mỗi ngày.',
            '3. Vượt qua một độ khó sẽ mở khóa độ khó tiếp theo (9 độ khó từ Dễ đến Vực Sâu 2); khiêu chiến thất bại không bị trừ lượt.',
            '4. Độ khó đã vượt có thể càn quét trực tiếp hoặc bấm "Quét nhanh" để càn quét tất cả lượt miễn phí của các phó bản đã qua.',
        ],
    },
];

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

let activeUi = null;
let bossOverview = null;
let risksOverview = null;
let warOverview = null;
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
                badgeCount: Number(d.freeLeft || 0),
            };
        }),
        ...(boss ? [{
            key: 'BOSS',
            label: 'Săn Boss',
            icon: '🐉',
            iconUrl: `${ADV_DAILY_DIR}ui_adventuredaily_icon_3.png`,
            bannerUrl: `${ADV_DAILY_DIR}ui_adventuredaily_3.png`,
            badgeCount: Number(boss.attemptsLeft || 0) + (boss.milestones || []).filter(m => m.claimable).length,
        }] : []),
        {
            key: 'RISKS',
            label: 'Phái Cử',
            icon: '🧭',
            iconUrl: `${ADV_DAILY_DIR}ui_adventuredaily_icon_6.png`,
            bannerUrl: `${ADV_DAILY_DIR}ui_adventuredaily_6.png`,
            badgeCount: Number(risksOverview?.claimableCount || 0),
        },
    ];
    // Trận Chiến Chén Thánh (TAB_Adventure[9]) mở màn riêng
    tabs.push({
        key: 'WAR',
        label: 'Chén Thánh',
        icon: '🏆',
        iconUrl: `${ITEM_ICON}101111.png`,
        badgeCount: Number(warOverview?.open ? warOverview.count : 0),
    });
    const selectableTabs = tabs.filter(t => t.key !== 'RISKS' && t.key !== 'WAR');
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
                    if (t.key === 'WAR') { openWar(); return; }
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
            c.querySelector('.adv-tab-dot')?.remove();
            if (t.badgeCount > 0) {
                const dot = document.createElement('div');
                dot.className = 'hvu hvu-text adv-tab-dot';
                dot.style.cssText = 'right:2px;top:4px;min-width:20px;height:20px;padding:0 4px;border-radius:10px;'
                    + 'justify-content:center;background:#e11d48;border:2px solid #fff;font-size:12px;font-weight:800;color:#fff;z-index:16;pointer-events:none';
                dot.textContent = t.badgeCount > 9 ? '9+' : String(t.badgeCount);
                c.appendChild(dot);
            }
            c.onclick = (ev) => {
                ev.stopPropagation();
                if (t.key === 'RISKS') { closeAdventure(); openRisks(); return; }
                    if (t.key === 'WAR') { openWar(); return; }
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
            bannerEl.style.pointerEvents = 'auto';
            const bossOverlay = document.createElement('div');
            bossOverlay.className = 'cl-adv-boss-banner';
            bossOverlay.style.cssText = 'position:absolute;inset:0;display:flex;align-items:center;justify-content:space-between;padding:0 22px;border-radius:10px;'
                + 'background:linear-gradient(120deg,#4a0e1d 0%,#8c1d24 55%,#c75d16 100%);border:2px solid #ffd36b;box-sizing:border-box;pointer-events:auto';
            bossOverlay.innerHTML = `<div style="display:flex;flex-direction:column;gap:6px">`
                + `<div style="font:900 28px/1.05 HVBV-Cafeta,HVBV-UTM,sans-serif;color:#ffe873;text-shadow:0 2px 5px #000">TẤN CÔNG THỨ NGUYÊN</div>`
                + `<div style="font:700 15px/1.25 HVBV-UTM,sans-serif;color:#ffe9cc;text-shadow:0 1px 3px #000">Săn Boss Kurumi • Gây sát thương nhận 11 mốc thưởng ngày</div>`
                + `<div style="display:flex;gap:8px;margin-top:2px">`
                + `<button type="button" class="cl-boss-act-btn" data-act="rank" style="padding:4px 12px;border-radius:8px;border:1.5px solid #ffd36b;background:rgba(45,14,18,.82);color:#ffe873;font:800 14px HVBV-UTM,sans-serif;cursor:pointer">🏆 BXH Boss</button>`
                + `<button type="button" class="cl-boss-act-btn" data-act="video" style="padding:4px 12px;border-radius:8px;border:1.5px solid #ffd36b;background:rgba(45,14,18,.82);color:#fff2cc;font:800 14px HVBV-UTM,sans-serif;cursor:pointer">🎬 Video</button>`
                + `<button type="button" class="cl-boss-act-btn" data-act="shop" style="padding:4px 12px;border-radius:8px;border:1.5px solid #ffd36b;background:rgba(124,45,18,.92);color:#fef08a;font:800 14px HVBV-UTM,sans-serif;cursor:pointer">🛒 Tiệm TC</button>`
                + `</div></div>`
                + `<img src="${HERO_HEAD}${boss?.shapeId || 425091}.png" alt="" style="width:92px;height:92px;border-radius:14px;border:2px solid #ffe36b;object-fit:cover;box-shadow:0 4px 12px rgba(0,0,0,.6);pointer-events:none">`;
            bossOverlay.querySelector('[data-act="rank"]').onclick = (ev) => {
                ev.stopPropagation();
                openRankDetail('BOSS', 'BXH Tấn Công Thứ Nguyên');
            };
            bossOverlay.querySelector('[data-act="video"]').onclick = (ev) => {
                ev.stopPropagation();
                openVideo('BOSS');
            };
            bossOverlay.querySelector('[data-act="shop"]').onclick = (ev) => {
                ev.stopPropagation();
                openShopCentre('boss');
            };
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
    const resEl = ui.text(
        'Text_residuals',
        `${d.typeName} • Miễn phí: ${d.freeLeft}${d.buyLeft > 0 ? ` • Mua thêm: ${d.buyLeft} (${fmt(d.nextCost)} KC)` : ''}`
    );
    if (resEl) {
        resEl.style.left = '38px';
        resEl.style.width = '540px';
        resEl.style.fontSize = '18px';
        resEl.style.whiteSpace = 'nowrap';
        resEl.style.overflow = 'hidden';
        resEl.style.textOverflow = 'ellipsis';
    }
    const tipBtn = ui.el('Button_tips');
    if (tipBtn) { tipBtn.style.left = '602px'; tipBtn.style.bottom = '826px'; }

    const totalFreeSweepable = instances
        .filter(x => Number(x.maxDifficulty || 0) > 0 && Number(x.freeLeft || 0) > 0)
        .reduce((acc, x) => acc + Number(x.freeLeft || 0), 0);
    if (sweepAll) {
        const swTxt = sweepAll.querySelector('[data-n="Text_onesweep"]');
        if (swTxt) {
            swTxt.textContent = totalFreeSweepable > 0 ? `Quét nhanh (${totalFreeSweepable})` : 'Quét nhanh';
            swTxt.style.left = '0px';
            swTxt.style.width = '100%';
            swTxt.style.justifyContent = 'center';
            swTxt.style.fontSize = '18px';
        }
        sweepAll.classList.toggle('hvu-hide', totalFreeSweepable <= 0);
        sweepAll.classList.toggle('hvu-disabled', busy || totalFreeSweepable <= 0);
        sweepAll.onclick = async (ev) => {
            ev.stopPropagation();
            if (busy || totalFreeSweepable <= 0) return;
            const ok = await openComicConfirmModal({
                title: 'Càn quét nhanh Phó Bản Ngày',
                desc: `Dùng toàn bộ ${totalFreeSweepable} lượt miễn phí để càn quét độ khó cao nhất của các Phó Bản Ngày đã vượt?`,
            });
            if (ok) await sweep(d.type, true);
        };
    }

    const playerPower = Number(state.data?.totalTeamPower || 0);
    const nextUnlocked = (d.levels || []).find(lv => lv.difficulty === d.maxDifficulty + 1);
    const recommendDiff = (nextUnlocked && playerPower >= Number(nextUnlocked.fightValueRecommend || 0))
        ? nextUnlocked.difficulty
        : (d.maxDifficulty > 0 ? d.maxDifficulty : 1);

    (d.levels || []).forEach((t) => {
        const row = rowTpl.cloneNode(true);
        row.classList.remove('hvu-hide');
        row.style.position = 'relative'; row.style.left = ''; row.style.bottom = '';
        const q = (n) => row.querySelector(`[data-n="${n}"]`);
        const diffImg = q('Image_difficulty');
        if (diffImg) diffImg.style.backgroundImage = `url('${uiTex(`icon_uiadventuredaily_ui_adventuredaily_level_${Math.min(4, Math.max(1, t.difficultyIcon))}.png`)}')`;
        const diffTxt = q('Text_difficulty');
        if (diffTxt) {
            diffTxt.textContent = t.name;
            diffTxt.style.width = '120px';
            diffTxt.style.left = '6px';
            diffTxt.style.justifyContent = 'center';
            diffTxt.style.fontSize = '16px';
        }
        const fo = q('Text_fight_open');
        if (fo) {
            fo.textContent = `Đề xuất LC: ${fmtCompact(t.fightValueRecommend)}`;
            fo.style.left = '432px';
            fo.style.width = '192px';
            fo.style.justifyContent = 'center';
            fo.style.fontSize = '14px';
            fo.style.color = playerPower >= Number(t.fightValueRecommend || 0) ? '#207a2f' : '#6e3a10';
            fo.style.textShadow = 'none';
        }
        const fwd = q('Image_forward');
        if (fwd) fwd.classList.toggle('hvu-hide', t.difficulty !== recommendDiff);
        const nop = q('Button_notopen');
        if (nop) nop.classList.add('hvu-hide');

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

        const isPaidTurn = d.freeLeft <= 0 && d.buyLeft > 0 && d.nextCost > 0;
        const raid = q('Button_raiding');
        if (raid) {
            raid.classList.toggle('hvu-hide', !t.cleared);
            raid.classList.toggle('hvu-disabled', busy || rem <= 0);
            const coinIc = raid.querySelector('[data-n="Image_coin_icon"]');
            const rDes = raid.querySelector('[data-n="Text_raiding_des"]');
            const rNum = raid.querySelector('[data-n="Text_raiding_num"]');
            if (coinIc) coinIc.classList.toggle('hvu-hide', !isPaidTurn);
            if (isPaidTurn) {
                if (rDes) { rDes.textContent = 'Càn quét'; rDes.style.left = '86px'; rDes.style.width = '92px'; rDes.style.fontSize = '19px'; }
                if (rNum) { rNum.textContent = String(d.nextCost); rNum.style.left = '28px'; rNum.style.width = '56px'; rNum.style.fontSize = '16px'; }
            } else {
                if (rDes) {
                    rDes.textContent = rem > 0 ? 'Càn quét' : 'Hết lượt';
                    rDes.style.left = '0px';
                    rDes.style.width = '100%';
                    rDes.style.justifyContent = 'center';
                    rDes.style.fontSize = '21px';
                }
                if (rNum) rNum.textContent = '';
            }
            raid.onclick = async (ev) => {
                ev.stopPropagation();
                if (busy) return;
                if (rem <= 0) {
                    showToast('Đã hết lượt Phó bản này hôm nay (tăng VIP để mua thêm lượt).', true);
                    return;
                }
                if (isPaidTurn) {
                    const ok = await openComicConfirmModal({
                        title: `Mua lượt & Càn quét ${d.typeName}`,
                        desc: `Tốn ${fmt(d.nextCost)} Kim Cương để mua 1 lượt và càn quét ${d.typeName} (${t.name})? (Còn ${d.buyLeft} lượt mua hôm nay)`,
                    });
                    if (!ok) return;
                }
                await sweep(d.type, false, t.difficulty);
            };
        }

        const btn = q('Button_challenge');
        if (btn) {
            btn.classList.toggle('hvu-hide', !t.unlocked || t.cleared);
            btn.classList.toggle('hvu-disabled', busy || rem <= 0);
            const chIc = btn.querySelector('[data-n="Image_challenge_icon"]');
            const chTxt = btn.querySelector('[data-n="Text_challenge"]');
            const chNum = btn.querySelector('[data-n="Text_challenge_num"]');
            if (chIc) chIc.classList.toggle('hvu-hide', !isPaidTurn);
            if (isPaidTurn) {
                if (chTxt) { chTxt.textContent = 'Khiêu chiến'; chTxt.style.left = '76px'; chTxt.style.width = '106px'; chTxt.style.fontSize = '18px'; }
                if (chNum) { chNum.textContent = String(d.nextCost); chNum.style.left = '28px'; chNum.style.width = '48px'; chNum.style.fontSize = '16px'; }
            } else {
                if (chTxt) {
                    chTxt.textContent = rem > 0 ? 'Khiêu chiến' : 'Hết lượt';
                    chTxt.style.left = '0px';
                    chTxt.style.width = '100%';
                    chTxt.style.justifyContent = 'center';
                    chTxt.style.fontSize = '21px';
                }
                if (chNum) chNum.textContent = '';
            }
            btn.onclick = async (ev) => {
                ev.stopPropagation();
                if (busy) return;
                if (rem <= 0) {
                    showToast('Đã hết lượt Phó bản này hôm nay (tăng VIP để mua thêm lượt).', true);
                    return;
                }
                if (isPaidTurn) {
                    const ok = await openComicConfirmModal({
                        title: `Mua lượt & Khiêu chiến ${d.typeName}`,
                        desc: `Tốn ${fmt(d.nextCost)} Kim Cương nếu chiến thắng ${d.typeName} (${t.name})? (Thua không mất lượt & không trừ Kim Cương)`,
                    });
                    if (!ok) return;
                }
                await openDungeonLine(d.type, t.difficulty);
            };
        }

        if (!t.unlocked) {
            if (nop) {
                nop.classList.remove('hvu-hide');
                nop.onclick = (ev) => {
                    ev.stopPropagation();
                    showToast(`Cần vượt độ khó trước của ${d.typeName} để mở ${t.name}.`, true);
                };
            }
            row.style.filter = 'grayscale(.7)';
        }
        list.appendChild(row);
        if (t.difficulty === recommendDiff) requestAnimationFrame(() => row.scrollIntoView({ block: 'center' }));
    });
}

async function sweep(type, all, difficulty = null) {
    if (busy) return;
    busy = true;
    try {
        const r = await GameApi.sweepOriginalInstance(type, all, difficulty);
        showToast(`Càn quét${all ? ' tất cả' : ''}: ${awardText(r.award)}`);
        await refreshState();
        await loadOverview();
        window.dispatchEvent(new Event('hvbv:refresh-adventure-dot'));
        window.dispatchEvent(new Event('hvbv:refresh-mission-dot'));
        await showRewardPopup(r, { title: 'CÀN QUÉT PHÓ BẢN', subtitle: all ? 'Nhận thưởng càn quét tất cả' : '' });
    } catch (e) {
        showToast(e.message || 'Không càn quét được', true);
    } finally {
        busy = false;
        renderAdventure();
    }
}

async function loadOverview() {
    try {
        const [boss, inst, risks, war] = await Promise.all([
            GameApi.getOriginalBoss().catch(() => null),
            GameApi.getOriginalInstances(),
            GameApi.getOriginalRisks().catch(() => null),
            GameApi.getGrailWar().catch(() => null),
        ]);
        bossOverview = boss;
        instances = inst || [];
        risksOverview = risks;
        warOverview = war;
        loaded = true;
        renderAdventure();
        window.dispatchEvent(new Event('hvbv:refresh-adventure-dot'));
        window.dispatchEvent(new Event('hvbv:refresh-mail-dot'));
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
            ground: 3000,
            title: report.stageTitle || 'Phó Bản Ngày',
            playerName: state.data?.profile?.username || 'Bạn',
            onClose: async () => {
                await refreshState();
                await loadOverview();
                window.dispatchEvent(new Event('hvbv:refresh-adventure-dot'));
                window.dispatchEvent(new Event('hvbv:refresh-mission-dot'));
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
            ground: 6002,
            title: report.stageTitle || 'Tấn Công Thứ Nguyên',
            playerName: state.data?.profile?.username || 'Bạn',
            onClose: async () => {
                await refreshState();
                await loadOverview();
                window.dispatchEvent(new Event('hvbv:refresh-adventure-dot'));
                window.dispatchEvent(new Event('hvbv:refresh-mission-dot'));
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
    const cost = Number(bossOverview?.nextBuyCost || 0);
    const buyLeft = Math.max(0, Number(bossOverview?.buyLimit || 0) - Number(bossOverview?.buyUsed || 0));
    const ok = await openComicConfirmModal({
        title: 'Mua lượt Săn Boss',
        desc: `Tốn ${fmt(cost)} Kim Cương để mua thêm 1 lượt khiêu chiến Tấn Công Thứ Nguyên? (Còn ${buyLeft} lượt mua hôm nay)`,
        confirmLabel: `Mua (${fmt(cost)} KC)`,
        cancelLabel: 'Huỷ',
    });
    if (!ok) return;
    busy = true;
    renderAdventure();
    try {
        const res = await GameApi.buyOriginalBossAttempt();
        if (res?.overview) bossOverview = res.overview;
        await refreshState();
        window.dispatchEvent(new Event('hvbv:refresh-adventure-dot'));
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
        window.dispatchEvent(new Event('hvbv:refresh-adventure-dot'));
        if (res?.award?.length) {
            await openRewardModal({
                title: `Thưởng Mốc ${fmt(threshold)} Sát Thương`,
                items: res.award.map(a => ({
                    itemId: a.itemId,
                    name: a.name,
                    count: a.count,
                    quality: a.quality || 3,
                    icon: `${ITEM_ICON}${a.icon || a.itemId}.png`,
                })),
            });
        } else {
            showToast(`Đã nhận mốc ${fmt(threshold)} ST: ${awardText(res?.award)}`);
        }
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
    ui.click('Button_tips', () => openRuleModal(
        activeKey === 'BOSS'
            ? { title: 'Luật Săn Boss Thứ Nguyên', sections: BOSS_RULE_SECTIONS }
            : { title: 'Luật Phó Bản Ngày', sections: DAILY_INSTANCE_RULE_5_SECTIONS }
    ));

    bossOverview = null;
    loaded = false;
    renderAdventure();
    await loadOverview();
    return ui;
}

export function closeAdventure() {
    closeGrail();
    if (activeUi) {
        activeUi.close();
        activeUi = null;
    }
}
