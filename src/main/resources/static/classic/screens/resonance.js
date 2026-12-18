// Classic — Tháp Cộng Hưởng gốc (UIResonance + UIResonanceSelectHero — GĐ 6.1).
// 6 tướng cấp cao nhất tự động làm Trụ Cộng Hưởng; Cấp Cộng Hưởng = cấp thấp nhất trong 6 trụ.
// Đặt tướng vào ô Cộng Hưởng để đồng bộ cấp ngay lập tức; tháo ra hoàn trả cấp gốc.

import { openHvbvScreen, originalStarBadge, qualityFrame, uiTex } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { escapeHtml, refreshState, showToast, withActionLock } from '../core/state.js';

const ICON = '/classic-game/res/icon/';
const RACE_ICONS = { 1: 'common_33.png', 2: 'common_34.png', 3: 'common_35.png', 4: 'common_36.png', 5: 'common_37.png', 7: 'common_382.png' };
const headUrl = (modelId) => modelId ? `${ICON}HeroHead/herohead_${modelId}.png` : '';
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');

function renderMiniHeroCard(hero, levelText, highlight = false) {
    const q = Math.max(2, Math.min(6, (hero.stars || 5) >= 10 ? 6 : (hero.stars || 5) >= 6 ? 5 : 4));
    const el = document.createElement('div');
    el.style.cssText = `position:relative;width:100px;height:100px;border-radius:10px;background:url('${qualityFrame(q)}') center/100% 100% no-repeat;overflow:hidden;box-shadow:${highlight ? '0 0 12px #38bdf8' : '0 2px 6px rgba(0,0,0,.6)'}`;
    el.innerHTML = `
        <div style="position:absolute;inset:5px;border-radius:7px;background:#1a1d2b url('${headUrl(hero.modelId)}') center/cover no-repeat"></div>
        <div style="position:absolute;left:4px;top:4px;width:24px;height:24px;background:url('${uiTex(RACE_ICONS[hero.race] || 'common_33.png')}') center/contain no-repeat"></div>
        <div style="position:absolute;right:4px;top:3px;padding:1px 5px;border-radius:6px;background:rgba(10,16,30,.85);color:${highlight ? '#7dd3fc' : '#ffe873'};font:900 14px/1.2 HVBV-UTM,sans-serif;text-shadow:0 1px 2px #000">${escapeHtml(levelText)}</div>
    `;
    const stars = originalStarBadge(hero.stars || 5, { width: 70, height: 17 });
    stars.style.left = '15px';
    stars.style.bottom = '2px';
    el.appendChild(stars);
    return el;
}

async function openSelectHeroPopup(candidates, resonanceLevel, onPick) {
    const pop = await openHvbvScreen('UIResonanceSelectHero', { touchClose: false });
    pop.hide('Panel_shards');
    // Ẩn đúng ảnh tiêu đề "Chọn tiêu hao" (icon_uititle_title_12.png — có 2 node cùng tên Image_2) và thay bằng nhãn Việt chuẩn
    pop.all('Image_2').forEach(el => {
        if ((el.style.backgroundImage || '').includes('title_12')) el.classList.add('hvu-hide');
    });
    const bgBox = pop.el('Image_show_bg');
    if (bgBox) {
        const hdr = document.createElement('div');
        hdr.className = 'hvu hvu-text';
        hdr.style.cssText = 'left:154px;bottom:496px;width:360px;height:44px;justify-content:center;font-size:24px;color:#fff7d6;text-shadow:0 2px 4px #000';
        hdr.textContent = 'Chọn Tướng Cộng Hưởng';
        bgBox.appendChild(hdr);
    }
    let picked = null;

    pop.text('Text_select_num', 'Đã chọn: 0/1');
    const des = pop.el('Text_des');
    if (des) {
        des.textContent = `Chọn tướng gốc để đồng bộ lên Cấp ${resonanceLevel}. Tháo khỏi ô sẽ khôi phục cấp ban đầu.`;
        des.style.fontSize = '19px';
    }
    const chooseTxt = pop.el('Text_choose');
    if (chooseTxt) {
        chooseTxt.textContent = 'Đồng Bộ';
        chooseTxt.style.fontSize = '22px';
        chooseTxt.style.left = '0px';
        chooseTxt.style.width = '162px';
        chooseTxt.style.justifyContent = 'center';
    }

    const list = pop.el('ListView_hero');
    if (list) {
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexWrap = 'wrap';
        list.style.alignContent = 'flex-start';
        list.style.gap = '8px 10px';
        list.style.padding = '4px 6px 14px';
        list.style.overflowY = 'auto';
        if (!candidates.length) {
            const empty = document.createElement('div');
            empty.style.cssText = 'width:100%;padding:48px 16px;text-align:center;color:#5c3a18;font:700 20px/1.4 HVBV-UTM,sans-serif';
            empty.textContent = 'Không có tướng dự bị khả dụng (cần sở hữu nhiều hơn 6 tướng gốc).';
            list.appendChild(empty);
        } else {
            const refreshSel = () => {
                pop.text('Text_select_num', `Đã chọn: ${picked ? 1 : 0}/1`);
                list.querySelectorAll('[data-res-cand]').forEach(n => {
                    const active = picked && Number(n.dataset.resCand) === picked.instanceId;
                    n.style.outline = active ? '3px solid #f59e0b' : 'none';
                    n.style.transform = active ? 'scale(1.04)' : '';
                });
            };
            candidates.forEach(c => {
                const wrap = document.createElement('div');
                wrap.dataset.resCand = String(c.instanceId);
                wrap.className = 'hvu-clickable';
                wrap.style.cssText = 'position:relative;width:96px;display:flex;flex-direction:column;align-items:center;gap:2px;cursor:pointer;border-radius:10px;padding:2px';
                const cardBox = document.createElement('div');
                cardBox.style.cssText = 'position:relative;width:86px;height:86px;overflow:hidden;border-radius:9px';
                const mini = renderMiniHeroCard(c, `Lv.${c.level}`, false);
                mini.style.transform = 'scale(0.86)';
                mini.style.transformOrigin = 'top left';
                cardBox.appendChild(mini);
                wrap.appendChild(cardBox);
                const nm = document.createElement('div');
                nm.style.cssText = 'width:94px;text-align:center;color:#3d220a;font:700 13px/1.2 HVBV-UTM,sans-serif;white-space:nowrap;overflow:hidden;text-overflow:ellipsis';
                nm.textContent = c.name;
                wrap.appendChild(nm);
                wrap.onclick = (ev) => {
                    ev.stopPropagation();
                    picked = c;
                    refreshSel();
                };
                list.appendChild(wrap);
            });
        }
    }

    pop.click('Button_choose', () => {
        if (!picked) {
            showToast('Hãy chọn 1 tướng trước khi xác nhận.', true);
            return;
        }
        const chosen = picked;
        pop.close();
        onPick(chosen);
    });
    pop.click('Panel_touch', () => pop.close());
}

export async function openResonance() {
    const ui = await openHvbvScreen('UIResonance', { touchClose: false });
    let data = null;

    // Ẩn các node phụ chưa dùng / tab kế thừa trang bị cũ & mẫu ngoài khung
    ['Panel_root2', 'Panel_tip_1', 'Button_max', 'Button_activation', 'Panel_hero_show',
        'Panel_hero_show_1', 'Panel_hero_show_2', 'Panel_hero_show_3',
        'Panel_hero_show_4', 'Panel_hero_show_5', 'Panel_hero_show_6', 'Image_2']
        .forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    ui.text('Text_28', 'Cấp: Lv.1');

    const btnLv = ui.el('Button_level');
    const btnEq = ui.el('Button_equip');
    const lvTabTxt = ui.el('Text_level');
    if (lvTabTxt) {
        lvTabTxt.textContent = 'Cấp Cộng Hưởng';
        lvTabTxt.style.fontSize = '16px';
        lvTabTxt.style.left = '24px';
        lvTabTxt.style.width = '156px';
        lvTabTxt.style.justifyContent = 'center';
        lvTabTxt.style.color = '#ffe873';
        lvTabTxt.style.fontWeight = '900';
        lvTabTxt.style.textShadow = '-1.5px 0 #1f0e04,1.5px 0 #1f0e04,0 -1.5px #1f0e04,0 1.5px #1f0e04';
    }
    const eqTabTxt = ui.el('Text_equip');
    if (eqTabTxt) {
        eqTabTxt.textContent = 'Quy Tắc';
        eqTabTxt.style.fontSize = '16px';
        eqTabTxt.style.left = '14px';
        eqTabTxt.style.width = '156px';
        eqTabTxt.style.justifyContent = 'center';
        eqTabTxt.style.color = '#f8f0dc';
        eqTabTxt.style.fontWeight = '800';
        eqTabTxt.style.textShadow = '-1.5px 0 #1f0e04,1.5px 0 #1f0e04,0 -1.5px #1f0e04,0 1.5px #1f0e04';
    }
    if (btnLv) btnLv.style.filter = 'brightness(1.22) drop-shadow(0 0 8px rgba(255,216,102,.65))';
    if (btnEq) btnEq.style.filter = 'brightness(.82)';
    ui.click('Button_level', () => render());
    ui.click('Button_equip', () => showToast('6 tướng cấp cao nhất tự động làm Trụ Cộng Hưởng. Tướng đặt vào ô sẽ đồng bộ theo cấp thấp nhất trong 6 trụ!'));
    ui.click('Button_instr', () => showToast('Tháp Cộng Hưởng: 6 trụ cao nhất quyết định cấp đồng bộ. Mở thêm ô bằng 500 Kim Cương (tối đa 12 ô).'));
    ui.all('Button_back').forEach(b => {
        b.style.left = '18px';
        b.style.bottom = '112px';
        b.style.width = '106px';
        b.style.height = '54px';
        b.style.zIndex = '25';
        ui.click(b, () => ui.close());
    });

    async function load(fn) {
        try {
            data = await (fn ? fn() : GameApi.getResonance());
            render();
        } catch (err) {
            showToast(err.message || 'Không tải được Tháp Cộng Hưởng', true);
        }
    }

    function render() {
        if (!data) return;
        const t28 = ui.el('Text_28');
        if (t28) {
            t28.textContent = `Cấp: Lv.${data.resonanceLevel}`;
            t28.style.color = '#fff8e0';
            t28.style.textShadow = '0 1px 3px #000';
        }
        const t29 = ui.el('Text_29');
        if (t29) {
            t29.textContent = `Cấp Cộng Hưởng: Lv.${data.resonanceLevel} (${data.pillarCount}/6 trụ)`;
            t29.style.left = '26px';
            t29.style.fontSize = '16px';
            t29.style.fontWeight = '800';
            t29.style.color = '#3b1c04';
            t29.style.textShadow = 'none';
            t29.style.whiteSpace = 'nowrap';
        }
        const diam = ui.el('Text_diamond_num');
        if (diam) {
            diam.textContent = `${data.usedSlots}/${data.unlockedSlots}`;
            diam.style.fontSize = '22px';
        }

        // 6 Trụ Cộng Hưởng trên bệ đá: Panel_hero_1..6
        const pillars = data.pillars || [];
        for (let i = 1; i <= 6; i++) {
            const p = ui.el(`Panel_hero_${i}`);
            if (!p) continue;
            const hold = p.querySelector('[data-n="Panel_hero_hold"]');
            const lvTxt = p.querySelector('[data-n="Text_hero_lv"]');
            const h = pillars[i - 1];
            if (hold) {
                hold.innerHTML = '';
                hold.style.display = 'flex';
                hold.style.alignItems = 'center';
                hold.style.justifyContent = 'center';
                if (h) {
                    const card = renderMiniHeroCard(h, `Lv.${h.level}`, false);
                    card.style.transform = 'scale(.88)';
                    hold.appendChild(card);
                } else {
                    const empty = document.createElement('div');
                    empty.style.cssText = 'width:82px;height:82px;border-radius:10px;border:2px dashed rgba(255,255,255,.35);background:rgba(12,18,32,.55);display:flex;align-items:center;justify-content:center;color:rgba(255,255,255,.55);font:700 14px HVBV-UTM,sans-serif';
                    empty.textContent = 'Trống';
                    hold.appendChild(empty);
                }
            }
            if (lvTxt) {
                lvTxt.textContent = h ? `${h.name} Lv.${h.level}` : `Trụ #${i}`;
                lvTxt.style.display = 'block';
                lvTxt.style.left = '13px';
                lvTxt.style.fontSize = '13px';
                lvTxt.style.width = '94px';
                lvTxt.style.maxWidth = '94px';
                lvTxt.style.whiteSpace = 'nowrap';
                lvTxt.style.overflow = 'hidden';
                lvTxt.style.textOverflow = 'ellipsis';
                lvTxt.style.textAlign = 'center';
            }
        }

        // Danh sách ô Cộng Hưởng trong ListView_5
        const list = ui.el('ListView_5');
        if (!list) return;
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexWrap = 'wrap';
        list.style.alignContent = 'flex-start';
        list.style.gap = '10px';
        list.style.padding = '6px 8px 16px';
        list.style.overflowY = 'auto';

        const slots = data.slots || [];
        slots.forEach(s => {
            // Hiện các ô đã mở + đúng 1 ô khóa kế tiếp để mở bằng Kim Cương
            if (!s.unlocked && s.slotIndex > data.unlockedSlots) return;
            const cell = document.createElement('div');
            cell.className = 'hvu-clickable';
            cell.style.cssText = `position:relative;width:90px;height:90px;border-radius:10px;cursor:pointer;display:flex;align-items:center;justify-content:center;overflow:hidden;background:url('${uiTex('quality_bg_0.png')}') center/100% 100% no-repeat`;
            if (s.instanceId) {
                const mini = renderMiniHeroCard({
                    modelId: s.modelId, race: s.race, stars: s.stars
                }, `Lv.${s.effectiveLevel}`, true);
                mini.style.transform = 'scale(0.9)';
                cell.appendChild(mini);
                const badge = document.createElement('div');
                badge.style.cssText = 'position:absolute;left:4px;bottom:4px;padding:1px 5px;border-radius:5px;background:rgba(14,116,144,.9);color:#e0f2fe;font:800 11px/1.15 HVBV-UTM,sans-serif';
                badge.textContent = 'Cộng hưởng';
                cell.appendChild(badge);
                cell.title = `${s.heroName} • Đồng bộ Lv.${s.effectiveLevel} (Gốc Lv.${s.baseLevel}) — Bấm để tháo`;
                cell.onclick = (ev) => {
                    ev.stopPropagation();
                    withActionLock(async () => {
                        const ok = await openComicConfirmModal({
                            ribbonPrefix: 'Cộng Hưởng',
                            ribbonAccent: s.heroName,
                            title: `Tháo ${s.heroName} khỏi ô Cộng Hưởng?`,
                            desc: `Tướng sẽ trở về cấp gốc ban đầu (Lv.${s.baseLevel}).`,
                            confirmLabel: 'Tháo',
                            confirmTone: 'red'
                        });
                        if (!ok) return;
                        try {
                            data = await GameApi.removeResonanceSlot(s.slotIndex);
                            render();
                            document.dispatchEvent(new Event('classic:original-heroes-changed'));
                            await refreshState();
                            showToast(data.message || 'Đã tháo tướng khỏi ô Cộng Hưởng');
                        } catch (err) {
                            showToast(err.message || 'Không thể tháo khỏi ô Cộng Hưởng', true);
                        }
                    });
                };
            } else if (s.unlocked) {
                cell.innerHTML = `<div style="width:52px;height:52px;background:url('${uiTex('common_5.png')}') center/contain no-repeat"></div>`;
                cell.title = `Ô Cộng Hưởng #${s.slotIndex + 1} (trống) — Bấm để chọn tướng`;
                cell.onclick = (ev) => {
                    ev.stopPropagation();
                    openSelectHeroPopup(data.candidates || [], data.resonanceLevel, (picked) => {
                        withActionLock(async () => {
                            try {
                                data = await GameApi.assignResonanceSlot(s.slotIndex, picked.instanceId);
                                render();
                                document.dispatchEvent(new Event('classic:original-heroes-changed'));
                                await refreshState();
                                showToast(data.message || `Đã đồng bộ ${picked.name}!`);
                            } catch (err) {
                                showToast(err.message || 'Không đặt được tướng vào ô Cộng Hưởng', true);
                            }
                        });
                    });
                };
            } else {
                cell.style.filter = 'brightness(.82)';
                cell.innerHTML = `
                    <div style="display:flex;flex-direction:column;align-items:center;gap:4px">
                        <div style="width:36px;height:36px;background:url('${uiTex('common_194.png')}') center/contain no-repeat"></div>
                        <div style="padding:1px 6px;border-radius:6px;background:rgba(15,23,42,.85);color:#fde047;font:800 13px HVBV-UTM,sans-serif">${fmt(data.nextSlotGemCost)}💎</div>
                    </div>
                `;
                cell.title = `Mở khóa ô Cộng Hưởng #${s.slotIndex + 1} bằng ${fmt(data.nextSlotGemCost)} Kim Cương`;
                cell.onclick = (ev) => {
                    ev.stopPropagation();
                    withActionLock(async () => {
                        const ok = await openComicConfirmModal({
                            ribbonPrefix: 'Mở Ô Cộng Hưởng',
                            ribbonAccent: `Ô #${s.slotIndex + 1}`,
                            title: `Mở khóa thêm 1 ô Cộng Hưởng?`,
                            desc: `Chi phí: ${fmt(data.nextSlotGemCost)} Kim Cương (hiện có ${fmt(data.playerGems)}).`,
                            confirmLabel: 'Mở Khóa',
                            confirmTone: 'gold'
                        });
                        if (!ok) return;
                        try {
                            data = await GameApi.unlockResonanceSlot();
                            render();
                            await refreshState();
                            showToast(data.message || 'Đã mở khóa thêm ô Cộng Hưởng!');
                        } catch (err) {
                            showToast(err.message || 'Không thể mở khóa ô Cộng Hưởng', true);
                        }
                    });
                };
            }
            list.appendChild(cell);
        });
    }

    await load();
    return ui;
}
