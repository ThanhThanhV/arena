// Classic — G8: Mạnh Hơn (UIStronger / UIStrongerRefer — TAB_Stronger* & TAB_RecommendLineup)
// & Cấp Thế Giới (UIWorldLv — TAB_RoleWorldLv).
import { itemCell, openHvbvScreen, originalStarBadge, uiTex, wrapUi } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { escapeHtml, fmtCompact, showToast } from '../core/state.js';
import { openOriginalCodex } from './original-codex-skin.js';

const HEAD = '/classic-game/res/icon/HeroHead/herohead_';
const REWARD_HEAD = '/classic-game/res/icon/HeroRewardHead/herorewardhead_';
const HERO_QUALITY_DIR = '/classic-game/res/icon/HeroQuality/';
const ITEM_IC = '/classic-game/res/icon/Item/item_';
const RACE_ICONS = { 1: 'common_33.png', 2: 'common_34.png', 3: 'common_35.png', 4: 'common_36.png', 5: 'common_37.png', 7: 'common_382.png' };
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
const heroCardQualityIdx = (q) => (Number(q) >= 17 ? 6 : Number(q) >= 15 ? 5 : Number(q) >= 12 ? 4 : Number(q) >= 8 ? 3 : 2);
const stripColorTags = (s) => String(s || '').replace(/#C\([^)]*\)/g, '').replace(/#N/g, '').trim();

let activeStrongerUi = null;
let navigateHandler = null;

export function setStrongerNavigator(fn) {
    navigateHandler = typeof fn === 'function' ? fn : null;
}

export function jumpTo(target, closeFn) {
    if (closeFn) closeFn();
    if (navigateHandler) navigateHandler(target);
}

function makeHeroMini(u, showRoleTag = false) {
    const wrap = document.createElement('div');
    wrap.style.cssText = 'position:relative;width:104px;display:flex;flex-direction:column;align-items:center;gap:3px;flex:0 0 104px';
    const box = document.createElement('div');
    box.style.cssText = `position:relative;width:90px;height:90px;border-radius:12px;overflow:hidden;border:2.5px solid ${u.owned ? '#22c55e' : '#b8945a'};background:#1a1328`;
    box.innerHTML = `<img src="${HEAD}${u.modelId}.png" onerror="this.onerror=null;this.src='${HEAD}0.png'" alt="" style="width:100%;height:100%;object-fit:cover">`
        + `<img src="${uiTex(RACE_ICONS[u.race] || 'common_33.png')}" alt="" style="position:absolute;left:3px;top:3px;width:24px;height:24px">`
        + (u.owned ? '<span style="position:absolute;right:2px;top:2px;padding:0 5px;border-radius:6px;background:rgba(21,128,61,.92);color:#fff;font:800 11px/1.4 system-ui">✓</span>' : '');
    const stars = originalStarBadge(u.star || 5, { width: 68, height: 15 });
    stars.style.left = '11px';
    stars.style.bottom = '2px';
    box.appendChild(stars);

    const nm = document.createElement('div');
    nm.style.cssText = 'width:104px;text-align:center;font:800 13px HVBV-UTM,sans-serif;color:#4a2204;white-space:nowrap;overflow:hidden;text-overflow:ellipsis';
    nm.textContent = u.name;
    wrap.append(box, nm);

    if (showRoleTag && u.roleTag) {
        const tag = document.createElement('div');
        tag.style.cssText = 'padding:1px 7px;border-radius:999px;background:#fef3c7;border:1px solid #d97706;font:700 11px system-ui;color:#92400e;white-space:nowrap;max-width:102px;overflow:hidden;text-overflow:ellipsis';
        tag.textContent = u.roleTag;
        wrap.appendChild(tag);
    }
    return wrap;
}

// ============================================================================
// 1. Màn Mạnh Hơn 4 Tab (UIStronger.csb)
// ============================================================================
export async function openStronger(initialTab = 2) {
    closeStronger();
    const ui = await openHvbvScreen('UIStronger', { touchClose: false });
    activeStrongerUi = ui;

    const act = ui.el('Panel_aciton');
    if (act) { act.style.left = '0px'; act.style.bottom = '0px'; }

    ['Panel_hero_select', 'Panel_stronger_show', 'Panel_resources_show', 'Panel_unfurl',
        'Panel_resources_go', 'Panel_hero_show', 'Panel_analysis', 'Panel_questions_show', 'Panel_questions']
        .forEach(n => ui.hide(n));

    ui.all('Button_back').forEach(b => ui.click(b, () => closeStronger()));
    ui.click('Panel_touch', () => closeStronger());

    const TAB_DEFS = [
        { idx: 1, btn: 'Button_stronger_1', label: 'Đội Hình' },
        { idx: 2, btn: 'Button_stronger_2', label: 'Mạnh Hơn' },
        { idx: 3, btn: 'Button_stronger_3', label: 'Tài Nguyên' },
        { idx: 4, btn: 'Button_stronger_4', label: 'Hỏi Đáp' },
    ];
    let currentTab = [1, 2, 3, 4].includes(initialTab) ? initialTab : 2;
    let selectedHeroIdx = 0;
    let openFaqId = 1;
    let data = null;

    TAB_DEFS.forEach(t => {
        const b = ui.el(t.btn);
        if (!b) return;
        const txt = b.querySelector('.hvu-text');
        if (txt) {
            txt.textContent = t.label;
            txt.style.left = '0px';
            txt.style.width = '100%';
            txt.style.justifyContent = 'center';
            txt.style.fontSize = '19px';
        }
        ui.click(b, () => { currentTab = t.idx; render(); });
    });

    // Vùng nội dung sạch bên trong khung giấy Image_2
    ui.hide('Panel_stronger_1');
    ui.hide('Panel_stronger_2');
    const body = document.createElement('div');
    body.className = 'hvu';
    body.style.cssText = 'left:34px;bottom:238px;width:652px;height:768px;display:flex;flex-direction:column;gap:10px;overflow-y:auto;overflow-x:hidden;padding:8px 6px 16px;box-sizing:border-box;pointer-events:auto;z-index:10';
    ui.root.appendChild(body);

    function paintTabBtns() {
        TAB_DEFS.forEach(t => {
            const b = ui.el(t.btn);
            if (!b) return;
            const on = t.idx === currentTab;
            b.style.filter = on ? 'brightness(1.22) drop-shadow(0 0 8px #ffd36b)' : 'brightness(.82)';
            const txt = b.querySelector('.hvu-text');
            if (txt) txt.style.color = on ? '#ffe873' : '#f2e2b0';
        });
    }

    function render() {
        paintTabBtns();
        body.innerHTML = '';
        if (!data) {
            body.innerHTML = '<div style="padding:60px 20px;text-align:center;font:800 20px HVBV-UTM,sans-serif;color:#6e3a10">Đang phân tích lực chiến đội hình...</div>';
            return;
        }

        if (currentTab === 2) {
            // TAB 2: Đánh giá Mạnh Hơn từng Anh Hùng ra trận (TAB_Stronger 8 hạng mục)
            const heroes = data.heroScores || [];
            if (!heroes.length) {
                body.innerHTML = '<div style="padding:60px 20px;text-align:center;font:800 20px HVBV-UTM,sans-serif;color:#6e3a10">Hãy triệu hồi và xếp Anh Hùng vào đội hình để đánh giá sức mạnh!</div>';
                return;
            }
            if (selectedHeroIdx >= heroes.length) selectedHeroIdx = 0;
            const cur = heroes[selectedHeroIdx];

            // Thanh chọn tướng ra trận
            const strip = document.createElement('div');
            strip.style.cssText = 'flex:0 0 auto;display:flex;gap:10px;padding:8px 10px;border-radius:12px;background:rgba(70,38,14,.14);border:1.5px solid #c99a56;overflow-x:auto';
            heroes.forEach((h, i) => {
                const on = i === selectedHeroIdx;
                const item = document.createElement('div');
                item.style.cssText = `flex:0 0 92px;display:flex;flex-direction:column;align-items:center;gap:3px;padding:4px;border-radius:10px;cursor:pointer;`
                    + `background:${on ? 'rgba(245,158,11,.28)' : 'transparent'};border:2px solid ${on ? '#d97706' : 'transparent'}`;
                item.innerHTML = `<div style="position:relative;width:74px;height:74px;border-radius:10px;overflow:hidden;border:2px solid ${on ? '#f59e0b' : '#856542'}">`
                    + `<img src="${HEAD}${h.modelId}.png" onerror="this.onerror=null;this.src='${HEAD}0.png'" alt="" style="width:100%;height:100%;object-fit:cover">`
                    + `<span style="position:absolute;right:2px;top:1px;padding:0 4px;border-radius:5px;background:rgba(0,0,0,.78);color:#ffe873;font:800 11px system-ui">Lv.${h.level}</span>`
                    + `</div>`
                    + `<div style="width:88px;text-align:center;font:800 12px HVBV-UTM,sans-serif;color:#4a2204;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${escapeHtml(h.heroName)}</div>`;
                item.onclick = (ev) => { ev.stopPropagation(); selectedHeroIdx = i; render(); };
                strip.appendChild(item);
            });
            body.appendChild(strip);

            // Tổng điểm đánh giá của tướng đang chọn
            const summary = document.createElement('div');
            summary.style.cssText = 'flex:0 0 auto;padding:12px 14px;border-radius:12px;background:linear-gradient(135deg,#3b1d0c,#6e3410);border:2px solid #f59e0b;color:#fff7dc';
            summary.innerHTML = `<div style="display:flex;justify-content:space-between;align-items:center;gap:8px">`
                + `<div style="font:900 19px HVBV-UTM,sans-serif;color:#ffe873">${escapeHtml(cur.heroName)} (${cur.stars}★ • Lv.${cur.level})</div>`
                + `<div style="font:800 15px system-ui;color:#86efac">Điểm: ${fmt(cur.totalScore)} / ${fmt(cur.targetTotalScore)} (${cur.percent}%)</div></div>`
                + `<div style="margin-top:8px;height:14px;border-radius:8px;background:rgba(0,0,0,.45);overflow:hidden"><div style="width:${cur.percent}%;height:100%;background:linear-gradient(90deg,#f59e0b,#22c55e)"></div></div>`;
            body.appendChild(summary);

            // 8 hạng mục TAB_Stronger
            (cur.categories || []).forEach(c => {
                const row = document.createElement('div');
                row.style.cssText = 'flex:0 0 auto;display:flex;align-items:center;gap:12px;padding:10px 12px;border-radius:12px;background:#fff9ec;border:1.5px solid #c99a56';
                const badgeColor = c.percent >= 70 ? '#15803d' : c.percent >= 45 ? '#b45309' : '#b91c1c';
                row.innerHTML = `<div style="flex:1;min-width:0">`
                    + `<div style="display:flex;align-items:center;justify-content:space-between;gap:8px">`
                    + `<span style="font:900 17px HVBV-UTM,sans-serif;color:#4a2204">${escapeHtml(c.name)}</span>`
                    + `<span style="padding:2px 8px;border-radius:999px;background:${badgeColor};color:#fff;font:800 12px system-ui">${escapeHtml(c.rating)} (${c.percent}%)</span></div>`
                    + `<div style="font:600 13px system-ui;color:#78532a;margin-top:2px">${escapeHtml(c.desc)}</div>`
                    + `<div style="margin-top:6px;height:10px;border-radius:6px;background:#e2d1b3;overflow:hidden"><div style="width:${c.percent}%;height:100%;background:${badgeColor}"></div></div>`
                    + `</div>`
                    + `<button type="button" style="flex:0 0 auto;padding:9px 14px;border-radius:9px;border:1.5px solid #fbbf24;background:linear-gradient(180deg,#16a34a,#15803d);color:#fff;font:800 15px HVBV-UTM,sans-serif;cursor:pointer;white-space:nowrap">Đến ngay</button>`;
                row.querySelector('button').onclick = (ev) => {
                    ev.stopPropagation();
                    jumpTo(c.actionTarget, closeStronger);
                };
                body.appendChild(row);
            });
            return;
        }

        if (currentTab === 1) {
            // TAB 1: 9 Đội hình đề xuất (TAB_StrongerHero)
            (data.recommendedTeams || []).forEach(t => {
                const card = document.createElement('div');
                card.style.cssText = 'flex:0 0 auto;padding:12px 14px;border-radius:14px;background:#fff9ec;border:2px solid #c99a56;display:flex;flex-direction:column;gap:8px';
                const top = document.createElement('div');
                top.style.cssText = 'font:900 19px HVBV-UTM,sans-serif;color:#7c2d12;border-bottom:1px dashed rgba(120,76,28,.3);padding-bottom:4px';
                top.textContent = t.name;
                const row = document.createElement('div');
                row.style.cssText = 'display:flex;justify-content:space-between;gap:6px;overflow-x:auto;padding:4px 0';
                (t.members || []).forEach(m => row.appendChild(makeHeroMini(m, false)));
                const meta = document.createElement('div');
                meta.style.cssText = 'font:600 14px/1.4 system-ui;color:#4a2c10;background:rgba(180,120,40,.1);border-radius:8px;padding:8px 10px';
                meta.innerHTML = `<div style="font-weight:800;color:#b45309">${escapeHtml(t.coreDesc)}</div><div style="margin-top:3px">${escapeHtml(t.strategyDesc)}</div>`;
                card.append(top, row, meta);
                body.appendChild(card);
            });
            return;
        }

        if (currentTab === 3) {
            // TAB 3: 9 Nguồn Tài Nguyên (TAB_StrongerItem)
            (data.resourceGuides || []).forEach(r => {
                const row = document.createElement('div');
                row.style.cssText = 'flex:0 0 auto;display:flex;align-items:center;gap:12px;padding:10px 12px;border-radius:12px;background:#fff9ec;border:1.5px solid #c99a56';
                const icWrap = document.createElement('div');
                icWrap.style.cssText = 'flex:0 0 70px;height:70px;position:relative';
                const cell = itemCell({ icon: `${ITEM_IC}${r.icon}.png`, quality: 4, size: 70 });
                cell.style.position = 'relative';
                icWrap.appendChild(cell);

                const info = document.createElement('div');
                info.style.cssText = 'flex:1;min-width:0';
                const tags = (r.sourceLabels || []).map(s => `<span style="padding:2px 8px;border-radius:999px;background:#fef3c7;border:1px solid #d97706;color:#78350f;font:700 12px system-ui">${escapeHtml(s)}</span>`).join('');
                info.innerHTML = `<div style="font:900 18px HVBV-UTM,sans-serif;color:#4a2204">${escapeHtml(r.name)}</div>`
                    + `<div style="font:600 13px system-ui;color:#6e4b26;margin-top:2px">${escapeHtml(r.desc)}</div>`
                    + `<div style="display:flex;flex-wrap:wrap;gap:5px;margin-top:6px">${tags}</div>`;

                const btn = document.createElement('button');
                btn.type = 'button';
                btn.style.cssText = 'flex:0 0 auto;padding:9px 14px;border-radius:9px;border:1.5px solid #fbbf24;background:linear-gradient(180deg,#ea580c,#b45309);color:#fff;font:800 15px HVBV-UTM,sans-serif;cursor:pointer;white-space:nowrap';
                btn.textContent = 'Đi tới';
                btn.onclick = (ev) => { ev.stopPropagation(); jumpTo(r.primaryTarget, closeStronger); };

                row.append(icWrap, info, btn);
                body.appendChild(row);
            });
            return;
        }

        // TAB 4: 8 Mục Hỏi Đáp chiến thuật (TAB_StrongerIntroduction)
        (data.faqs || []).forEach(f => {
            const expanded = openFaqId === f.id;
            const card = document.createElement('div');
            card.style.cssText = 'flex:0 0 auto;border-radius:12px;background:#fff9ec;border:1.5px solid #c99a56;overflow:hidden';
            const hd = document.createElement('button');
            hd.type = 'button';
            hd.style.cssText = 'width:100%;padding:12px 14px;border:none;background:linear-gradient(180deg,#f9e5ba,#edd19a);display:flex;justify-content:space-between;align-items:center;cursor:pointer;text-align:left';
            hd.innerHTML = `<span style="font:900 17px HVBV-UTM,sans-serif;color:#5b2c06">${f.id}. ${escapeHtml(f.title)}</span>`
                + `<span style="font:900 16px system-ui;color:#9a3412">${expanded ? '▲' : '▼'}</span>`;
            hd.onclick = (ev) => { ev.stopPropagation(); openFaqId = expanded ? null : f.id; render(); };
            card.appendChild(hd);
            if (expanded) {
                const content = document.createElement('div');
                content.style.cssText = 'padding:10px 14px;display:flex;flex-direction:column;gap:6px;font:600 14.5px/1.45 system-ui;color:#3d2410';
                (f.lines || []).forEach(line => {
                    const p = document.createElement('div');
                    if (line.startsWith('→')) p.style.cssText = 'font-weight:800;color:#b45309;margin-top:4px';
                    p.textContent = line;
                    content.appendChild(p);
                });
                card.appendChild(content);
            }
            body.appendChild(card);
        });
    }

    render();
    try {
        data = await GameApi.getOriginalStronger();
        if (activeStrongerUi === ui) render();
    } catch (e) {
        showToast(e.message || 'Không tải được dữ liệu Mạnh Hơn.', true);
    }
    return ui;
}

export function closeStronger() {
    if (activeStrongerUi) {
        activeStrongerUi.close();
        activeStrongerUi = null;
    }
}

// ============================================================================
// 2. Popup Đội Hình Tiến Cử / Đề Xuất (UIStrongerRefer.csb — chuẩn UIStrongerRefer.lua)
// ============================================================================
export async function openStrongerRefer() {
    const ui = await openHvbvScreen('UIStrongerRefer', { touchClose: true });
    ui.overlay.style.zIndex = '1435';
    const act = ui.el('Panel_aciton');
    if (act) { act.style.left = '0px'; act.style.bottom = '0px'; }

    // Ẩn toàn bộ node mẫu CSB gốc dùng để clone + xóa chuỗi mẫu tiếng Trung ẩn
    ['Panel_hero_show', 'Panel_analysis', 'Panel_hero', 'Panel_item_1', 'Panel_item_2', 'Panel_item_3', 'Panel_nothing']
        .forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    ['Text_hero_group', 'Text_hero_tips', 'Text_tips'].forEach(n => ui.all(n).forEach(e => { e.textContent = ''; }));
    ui.click('Panel_touch', () => ui.close());

    const back = document.createElement('button');
    back.type = 'button';
    back.className = 'hvu hvu-btn hvu-clickable';
    back.style.cssText = `left:34px;bottom:78px;width:124px;height:66px;border:none;background:transparent url('${uiTex('common_60.png')}') center/100% 100% no-repeat;z-index:20`;
    back.onclick = (ev) => { ev.stopPropagation(); ui.close(); };
    ui.root.appendChild(back);

    const list = ui.el('ListView_team');
    if (list) {
        list.innerHTML = '<div style="padding:56px 20px;text-align:center;font:800 20px HVBV-UTM,sans-serif;color:#6e3a10">Đang tải đội hình tiến cử...</div>';
        list.style.display = 'flex';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        list.style.gap = '6px';
        list.style.overflowY = 'auto';
        list.style.overflowX = 'hidden';
        list.style.paddingBottom = '16px';
        list.style.boxSizing = 'border-box';
    }

    let expandedId = null;
    let lineups = [];

    const buildHeroCard = (m) => {
        const clone = ui.clone('Panel_hero');
        if (!clone) return document.createElement('div');
        const outer = document.createElement('div');
        // UIStrongerRefer.csb: Panel_hero gốc 152x240, co tỉ lệ 0.76 (115x182) để xếp vừa khít 5 tướng trong 606px
        outer.style.cssText = 'position:relative;flex:0 0 115px;width:115px;height:182px;cursor:pointer;pointer-events:auto';
        clone.root.classList.remove('hvu-hide');
        clone.root.style.left = '0px';
        clone.root.style.bottom = '0px';
        clone.root.style.transformOrigin = 'left bottom';
        clone.root.style.transform = 'scale(0.756)';
        clone.root.style.pointerEvents = 'auto';

        const qIdx = heroCardQualityIdx(m.quality);
        const bgEl = clone.el('Image_hero_bg');
        if (bgEl) bgEl.style.backgroundImage = `url('${HERO_QUALITY_DIR}quality_${qIdx}.png')`;
        const heroEl = clone.el('Image_hero');
        if (heroEl) {
            heroEl.style.backgroundImage = `url('${REWARD_HEAD}${m.modelId}.png'), url('${HEAD}${m.modelId}.png')`;
            heroEl.style.backgroundSize = 'cover';
            heroEl.style.backgroundPosition = 'center top';
        }
        const frameEl = clone.el('Image_frame');
        if (frameEl) frameEl.style.backgroundImage = `url('${HERO_QUALITY_DIR}quality_frame_${qIdx}.png')`;
        const typeEl = clone.el('Image_type');
        if (typeEl) typeEl.style.backgroundImage = `url('${uiTex(RACE_ICONS[m.race] || 'common_33.png')}')`;
        const lockEl = clone.el('Image_lock');
        if (lockEl) clone.show(lockEl, !m.owned);
        const tipsEl = clone.el('Text_hero_tips');
        if (tipsEl) {
            tipsEl.textContent = m.roleTag || m.name;
            tipsEl.style.left = '2px';
            tipsEl.style.width = '143px';
            tipsEl.style.justifyContent = 'center';
            tipsEl.style.fontSize = '15px';
            tipsEl.style.whiteSpace = 'nowrap';
            tipsEl.style.overflow = 'hidden';
            tipsEl.style.textOverflow = 'ellipsis';
        }
        outer.title = `${m.name}${m.roleTag ? ` • ${m.roleTag}` : ''}${m.owned ? ' (Đã sở hữu)' : ' (Chưa sở hữu)'} — Chạm xem Đồ Giám`;
        outer.onclick = (ev) => {
            ev.stopPropagation();
            openOriginalCodex(m.heroId).catch(err => showToast(err.message || 'Không mở được Đồ Giám tướng', true));
        };
        outer.appendChild(clone.root);
        return outer;
    };

    const buildAnalysisPanel = (l) => {
        const an = ui.clone('Panel_analysis');
        if (!an) return null;
        an.root.classList.remove('hvu-hide');
        an.root.style.position = 'relative';
        an.root.style.left = '0px';
        an.root.style.bottom = '0px';
        an.root.style.flex = '0 0 195px';
        an.root.style.width = '650px';
        an.root.style.height = '195px';
        an.root.style.marginTop = '-6px';
        an.root.style.pointerEvents = 'auto';

        ['Panel_item_1', 'Panel_item_2', 'Panel_item_3', 'Panel_nothing'].forEach(n => an.all(n).forEach(e => an.hide(e)));
        const desTitle = an.el('Text_analysis_des');
        if (desTitle) {
            desTitle.textContent = 'Phân tích đội hình';
            desTitle.style.width = '300px';
            desTitle.style.left = '175px';
            desTitle.style.justifyContent = 'center';
            desTitle.style.fontSize = '21px';
            desTitle.style.color = '#6e3410';
            desTitle.style.textShadow = 'none';
        }
        const teamLbl = an.el('Text_team_tips');
        if (teamLbl) {
            teamLbl.textContent = 'Chiến thuật:';
            teamLbl.style.left = '28px';
            teamLbl.style.width = '112px';
            teamLbl.style.fontSize = '16px';
            teamLbl.style.color = '#7c2d12';
            teamLbl.style.textShadow = 'none';
        }
        const tipsEl = an.el('Text_tips');
        if (tipsEl) {
            tipsEl.textContent = stripColorTags(l.analysis || '');
            tipsEl.classList.add('hvu-wrap');
            tipsEl.style.left = '140px';
            tipsEl.style.width = '470px';
            tipsEl.style.fontSize = '15.5px';
            tipsEl.style.lineHeight = '1.3';
            tipsEl.style.color = '#3b2410';
            tipsEl.style.textShadow = 'none';
        }
        const members = l.members || [];
        const ownedCount = members.filter(m => m.owned).length;
        const total = Math.max(1, members.length);
        const pct = Math.min(100, Math.round((ownedCount * 100) / total));

        const sjLbl = an.el('Text_shouji');
        if (sjLbl) {
            sjLbl.textContent = 'Thu thập:';
            sjLbl.style.left = '28px';
            sjLbl.style.width = '104px';
            sjLbl.style.fontSize = '16px';
            sjLbl.style.color = '#7c2d12';
            sjLbl.style.textShadow = 'none';
        }
        const sjNum = an.el('Text_shouji_num');
        if (sjNum) {
            sjNum.textContent = `${ownedCount}/${total}`;
            sjNum.style.left = '126px';
            sjNum.style.width = '54px';
            sjNum.style.fontSize = '16px';
            sjNum.style.color = '#15803d';
            sjNum.style.textShadow = 'none';
        }
        an.bar('LoadingBar_ass', pct);

        const itemList = an.el('ListView_items');
        if (itemList) {
            itemList.innerHTML = '';
            itemList.style.left = '496px';
            itemList.style.bottom = '16px';
            itemList.style.width = '124px';
            itemList.style.height = '64px';
            itemList.style.display = 'flex';
            itemList.style.alignItems = 'center';
            itemList.style.justifyContent = 'flex-end';
            const badge = document.createElement('div');
            badge.style.cssText = 'padding:5px 10px;border-radius:999px;font:800 13px HVBV-UTM,sans-serif;white-space:nowrap;'
                + (ownedCount >= total
                    ? 'background:#15803d;color:#fff;border:1.5px solid #86efac'
                    : 'background:#fef3c7;color:#92400e;border:1.5px solid #d97706');
            badge.textContent = ownedCount >= total ? '✓ Đủ đội hình' : `Thiếu ${total - ownedCount} tướng`;
            itemList.appendChild(badge);
        }
        return an.root;
    };

    const renderList = () => {
        if (!list) return;
        list.innerHTML = '';
        lineups.forEach(l => {
            const isOpen = expandedId === l.id;
            const row = ui.clone('Panel_hero_show');
            if (!row) return;
            row.root.classList.remove('hvu-hide');
            row.root.style.position = 'relative';
            row.root.style.left = '0px';
            row.root.style.bottom = '0px';
            row.root.style.flex = '0 0 279px';
            row.root.style.width = '650px';
            row.root.style.height = '279px';
            row.root.style.pointerEvents = 'auto';

            row.hide('Panel_hero');
            row.show('Image_unfurl', isOpen);

            const titleEl = row.el('Text_hero_group');
            if (titleEl) {
                titleEl.textContent = l.name;
                titleEl.style.left = '16px';
                titleEl.style.width = '286px';
                titleEl.style.fontSize = '20px';
                titleEl.style.color = '#fff8dc';
                titleEl.style.whiteSpace = 'nowrap';
                titleEl.style.overflow = 'hidden';
                titleEl.style.textOverflow = 'ellipsis';
            }

            const lookBtn = row.el('Button_look');
            if (lookBtn) {
                lookBtn.style.pointerEvents = 'auto';
                lookBtn.style.zIndex = '10';
                lookBtn.title = isOpen ? 'Thu gọn phân tích' : 'Xem phân tích đội hình';
                lookBtn.onclick = (ev) => {
                    ev.stopPropagation();
                    expandedId = isOpen ? null : l.id;
                    renderList();
                };
            }

            const grp = row.el('ListView_group');
            if (grp) {
                grp.innerHTML = '';
                grp.style.left = '22px';
                grp.style.bottom = '22px';
                grp.style.width = '606px';
                grp.style.height = '196px';
                grp.style.display = 'flex';
                grp.style.flexDirection = 'row';
                grp.style.flexWrap = 'nowrap';
                grp.style.alignItems = 'center';
                grp.style.justifyContent = (l.members || []).length < 5 ? 'center' : 'space-between';
                grp.style.gap = '8px';
                grp.style.overflow = 'hidden';
                (l.members || []).forEach(m => grp.appendChild(buildHeroCard(m)));
            }

            list.appendChild(row.root);
            if (isOpen) {
                const anEl = buildAnalysisPanel(l);
                if (anEl) list.appendChild(anEl);
            }
        });
    };

    try {
        const data = await GameApi.getOriginalStronger();
        lineups = data?.recommendLineups || [];
        if (lineups.length) expandedId = lineups[0].id;
        renderList();
    } catch (e) {
        showToast(e.message || 'Không tải được Đội hình tiến cử.', true);
    }
    return ui;
}

// ============================================================================
// 3. Popup Cấp Thế Giới (UIWorldLv.csb — TAB_RoleWorldLv)
// ============================================================================
export async function openWorldLv() {
    const ui = await openHvbvScreen('UIWorldLv', { touchClose: true });
    ui.overlay.style.zIndex = '1445';
    ui.hide('Panel_tips');

    const share = ui.el('Image_share');
    if (share) {
        share.style.left = '80px';
        share.style.bottom = '420px';
        share.style.width = '560px';
        share.style.height = '430px';
    }
    const list = ui.el('ListView_tips');
    if (list) {
        list.style.left = '0px';
        list.style.bottom = '0px';
        list.style.width = '560px';
        list.style.height = '430px';
        list.style.overflowY = 'auto';
        list.innerHTML = '<div style="padding:48px 20px;text-align:center;font:800 20px HVBV-UTM,sans-serif;color:#5b2c06">Đang tải Cấp Thế Giới...</div>';
    }

    try {
        const wl = await GameApi.getOriginalWorldLevel();
        if (list) {
            list.innerHTML = '';
            const card = document.createElement('div');
            card.style.cssText = 'width:100%;height:100%;box-sizing:border-box;padding:20px 24px 18px;display:flex;flex-direction:column;gap:12px;color:#4a2204;pointer-events:auto';
            card.innerHTML = `
                <div style="display:flex;align-items:center;justify-content:space-between;gap:10px;border-bottom:2px solid rgba(146,64,14,.28);padding-bottom:10px">
                    <span style="font:900 24px HVBV-UTM,sans-serif;color:#5b2c06">🌍 CẤP THẾ GIỚI</span>
                    <div style="display:flex;align-items:center;gap:8px">
                        <span style="padding:4px 14px;border-radius:999px;background:linear-gradient(135deg,#d97706,#92400e);font:900 20px HVBV-UTM,sans-serif;color:#fff;box-shadow:0 2px 5px rgba(0,0,0,.2)">Lv.${wl.worldLevel}</span>
                        <button type="button" data-close="1" aria-label="Đóng" style="width:36px;height:36px;border-radius:999px;border:2px solid #991b1b;background:linear-gradient(180deg,#ef4444,#b91c1c);color:#fff;font:900 18px/1 system-ui;cursor:pointer;display:flex;align-items:center;justify-content:center">✕</button>
                    </div>
                </div>
                <div style="display:grid;grid-template-columns:1fr 1fr;gap:10px">
                    <div style="padding:10px 12px;border-radius:10px;background:rgba(180,120,40,.14);border:1.5px solid #c99a56">
                        <div style="font:700 13px system-ui;color:#78350f">Cấp của bạn</div>
                        <div style="font:900 22px HVBV-UTM,sans-serif;color:#1e3a8a">Lv.${wl.playerLevel}</div>
                    </div>
                    <div style="padding:10px 12px;border-radius:10px;background:rgba(21,128,61,.12);border:1.5px solid #22c55e">
                        <div style="font:700 13px system-ui;color:#166534">Buff EXP Thế Giới</div>
                        <div style="font:900 22px HVBV-UTM,sans-serif;color:#15803d">+${wl.expBonusPct}% EXP</div>
                    </div>
                </div>
                <div style="font:700 15px/1.45 system-ui;color:#4a2204;background:rgba(255,248,225,.9);border:1.5px solid #d4a359;border-radius:10px;padding:10px 12px">${escapeHtml(wl.summary)}</div>
                <div style="display:flex;flex-direction:column;gap:5px;font:600 13.5px/1.4 system-ui;color:#5c3412">
                    ${(wl.rules || []).map(r => `<div>• ${escapeHtml(r)}</div>`).join('')}
                </div>`;
            card.querySelector('[data-close="1"]').onclick = (ev) => { ev.stopPropagation(); ui.close(); };
            list.appendChild(card);
        }
    } catch (e) {
        showToast(e.message || 'Không tải được Cấp Thế Giới.', true);
    }
    return ui;
}
