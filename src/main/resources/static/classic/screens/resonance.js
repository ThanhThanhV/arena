// Classic — F20: Tháp Cộng Hưởng chuẩn APK gốc (UIResonance, UIResonanceSelectHero,
// UIResonanceUnloads, UIResonanceIncrease, UIResonanceShow — TAB_Resonance*, Luật 21 & 108).

import { heroItemCell, loadLayout, openHvbvScreen, originalStarBadge, qualityFrame, uiTex } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRuleModal } from '../core/confirm.js';
import { escapeHtml, fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';

const ICON = '/classic-game/res/icon/';
const RACE_ICONS = { 1: 'common_33.png', 2: 'common_34.png', 3: 'common_35.png', 4: 'common_36.png', 5: 'common_37.png', 7: 'common_382.png' };
const headUrl = (modelId) => modelId ? `${ICON}HeroHead/herohead_${modelId}.png` : '';
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
let cachedItemHeroLayout = null;

// Nguyên văn APK TAB_Rule[21] (TAB_Describe[1507, 3967..3971])
const RESONANCE_RULE_21_SECTIONS = [
    {
        heading: 'Quy tắc Cộng Hưởng (Luật 21)',
        lines: [
            '1. 6 anh hùng cấp cao nhất tự động trở thành anh hùng dịch chuyển năng nguyên; khi cấp bằng nhau ưu tiên anh hùng lực chiến cao nhất.',
            '2. Anh hùng đặt vào ô sẽ đồng bộ theo cấp Tháp Cộng Hưởng, cấp sao không đổi; cấp đồng bộ vẫn chịu giới hạn phẩm chất của anh hùng.',
            '3. Anh hùng đặt vào ô có thể thức tỉnh bình thường và ra trận trong các lối chơi, nhưng không thể tăng cấp trực tiếp, điều trả hay quay lại.',
            '4. Khi chủ động tháo anh hùng khỏi ô, ô bắt đầu 24 giờ thời gian CD; hết CD mới đặt lại được hoặc dùng 100 Kim Cương làm mới ngay.',
            '5. Khi anh hùng bị động rời khỏi ô (tiêu hao/giải ước), ô không vào thời gian CD.',
            '6. Ô Tháp Cộng Hưởng tốn Đá Cộng Hưởng (1014) nhận từ treo máy PB Cốt Truyện (hoặc 500 Kim Cương) để mở rộng (tối đa 35 ô).',
        ],
    },
    {
        heading: 'Cấp Tăng (Tăng Biên Độ 340 → 440)',
        lines: [
            '• Giới hạn cấp anh hùng là 340; để đột phá cấp này cần kích hoạt Tăng Biên Độ trong Tháp Cộng Hưởng.',
            '• Điều kiện kích hoạt: Cấp nhân vật đạt 140 và có đủ 6 Chủ Tháp đạt 13★ cấp 340.',
            '• Sau khi kích hoạt Tăng Biên Độ, Tháp tự động đạt cấp 340 và 6 Chủ Tháp hiện tại trở về cấp 1.',
            '• Sau khi kích hoạt, tiêu hao Đá Tiến Bậc (1001), EXP Anh Hùng (8005) và Vàng (8001) để nâng cấp Tháp Cộng Hưởng.',
            '• Sở hữu càng nhiều anh hùng 12★ trở lên thì giới hạn cấp Tăng Biên Độ càng cao: 12★ (+2), 13★–17★ (+4), 18★–22★ (+5), 23★ (+7), tối đa Lv.440.',
        ],
    },
];

// Nguyên văn APK TAB_Rule[108] (TAB_Describe[4197..4201])
const RESONANCE_RULE_108_SECTIONS = [
    {
        heading: 'Quy tắc Kế Thừa Trang Bị (Luật 108)',
        lines: [
            '1. Kế thừa trang bị cho phép cộng hưởng phần dưỡng của một anh hùng (Trang bị, Phụ Linh, Ấn Ký, Thiên Phú, Bảo Khí) sang anh hùng khác. Các anh hùng trong cùng chuỗi kế thừa không thể đồng thời ra trận ở lối chơi đội hình đơn.',
            '2. Anh hùng đạt 13★ trở lên có thể làm nguồn kế thừa (cha); anh hùng đạt 11★ trở lên có thể nhận kế thừa (con). Vị trí con 2/3 mở khóa bằng cấp nhân vật & Thủy Tinh Kế Thừa (1171).',
            '3. Yêu cầu phẩm chất tối thiểu để kế thừa: Trang bị Đỏ 3★ trở lên, Bảo Khí Hoàn Mỹ 3★ trở lên, Ấn Ký V (Đỏ) trở lên, Thiên Phú Cao Cấp (Lv.4).',
            '4. Khi khác nhóm nghề (Vật lý ↔ Phép), thuộc tính Công Vật Lý/Công Phép và kỹ năng Bảo Khí sẽ tự động chuyển đổi phù hợp nghề của tướng nhận kế thừa.',
            '5. Với Ấn Ký, Thiên Phú và Bảo Khí, có thể bật/tắt kế thừa riêng cho từng mục; nếu tắt thì dùng trang bị tương ứng của chính tướng đó.',
        ],
    },
];

function fmtCountdown(sec) {
    const s = Math.max(0, Math.floor(Number(sec || 0)));
    const h = Math.floor(s / 3600);
    const m = Math.floor((s % 3600) / 60);
    const r = s % 60;
    return `${String(h).padStart(2, '0')}:${String(m).padStart(2, '0')}:${String(r).padStart(2, '0')}`;
}

function renderMiniHeroCard(hero, levelText, highlight = false) {
    const q = Math.max(2, Math.min(6, (hero.stars || 5) >= 10 ? 6 : (hero.stars || 5) >= 6 ? 5 : 4));
    if (cachedItemHeroLayout) {
        const lvNum = String(levelText || hero.level || '').replace(/^Lv\./i, '');
        const cell = heroItemCell(cachedItemHeroLayout, {
            size: 100,
            icon: headUrl(hero.modelId),
            quality: q,
            raceTex: RACE_ICONS[hero.race] || 'common_33.png',
            level: lvNum,
            stars: hero.stars || 5,
        });
        cell.style.position = 'relative';
        cell.style.left = '';
        cell.style.bottom = '';
        if (highlight) cell.style.boxShadow = '0 0 12px #38bdf8';
        return cell;
    }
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

async function openSelectHeroPopup(candidates, titleText, descText, confirmLabel, onPick) {
    const pop = await openHvbvScreen('UIResonanceSelectHero', { touchClose: false });
    pop.hide('Panel_shards');
    pop.all('Image_2').forEach(el => {
        if ((el.style.backgroundImage || '').includes('title_12')) el.classList.add('hvu-hide');
    });
    const bgBox = pop.el('Image_show_bg');
    if (bgBox) {
        const hdr = document.createElement('div');
        hdr.className = 'hvu hvu-text';
        hdr.style.cssText = 'left:134px;bottom:496px;width:400px;height:44px;justify-content:center;font-size:23px;color:#fff7d6;text-shadow:0 2px 4px #000';
        hdr.textContent = titleText || 'Chọn Tướng Cộng Hưởng';
        bgBox.appendChild(hdr);
    }
    let picked = null;

    pop.text('Text_select_num', 'Đã chọn: 0/1');
    const des = pop.el('Text_des');
    if (des) {
        des.textContent = descText || '';
        des.style.fontSize = '18px';
    }
    const chooseTxt = pop.el('Text_choose');
    if (chooseTxt) {
        chooseTxt.textContent = confirmLabel || 'Xác Nhận';
        chooseTxt.style.fontSize = '21px';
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
            empty.style.cssText = 'width:100%;padding:48px 16px;text-align:center;color:#5c3a18;font:700 19px/1.4 HVBV-UTM,sans-serif';
            empty.textContent = 'Không có tướng dự bị đủ điều kiện.';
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

/** Popup gốc UIResonanceUnloads (RESONATE_PRE_DEATTACH / DEATTACH) */
async function openUnloadPreviewPopup(slot, cleanCdCost, onConfirmed) {
    let preview = null;
    try {
        preview = await GameApi.previewRemoveResonanceSlot(slot.slotIndex);
    } catch {
        preview = {
            slotIndex: slot.slotIndex,
            heroName: slot.heroName,
            currentLevel: slot.effectiveLevel,
            restoredBaseLevel: slot.baseLevel,
            cooldownSeconds: 86400,
            cleanCdGemCost: cleanCdCost || 100,
        };
    }
    const baseLv = preview.restoredBaseLevel ?? preview.baseLevel ?? slot.baseLevel ?? 1;
    const cdCost = preview.cleanCdGemCost ?? preview.clearCdGemCost ?? cleanCdCost ?? 100;
    const heroCardData = { modelId: slot.modelId, race: slot.race, stars: slot.stars };

    const pop = await openHvbvScreen('UIResonanceUnloads', { touchClose: true });
    pop.img('Image_title', '/classic-game/res/icon/UITitle/title_4.png');
    pop.hide('Button_look');
    pop.text('Text_des_1', 'Hoàn nguyên về cấp gốc');
    pop.text('Text_des_2', `Tháo ${preview.heroName || slot.heroName} sẽ hoàn trả về Lv.${baseLv}.`);
    const tt = pop.el('Text_times');
    if (tt) {
        tt.textContent = `Sau khi tháo, ô vào CD ${fmtCountdown(preview.cooldownSeconds)} (làm mới ngay: ${cdCost} KC)`;
        tt.style.width = '560px';
        tt.style.left = '80px';
        tt.style.fontSize = '16px';
        tt.style.color = '#7c2d12';
        tt.style.justifyContent = 'center';
    }

    const curPanel = pop.el('Panel_hero');
    if (curPanel) {
        const box = curPanel.querySelector('[data-n="Panel_hero_item"]') || curPanel;
        box.innerHTML = '';
        box.appendChild(renderMiniHeroCard(heroCardData, `Lv.${preview.currentLevel}`, true));
        const lv = curPanel.querySelector('[data-n="Text_hero_lv"]');
        if (lv) lv.textContent = `Lv.${preview.currentLevel}`;
    }
    const backPanel = pop.el('Panel_hero_back');
    if (backPanel) {
        const box = backPanel.querySelector('[data-n="Panel_hero_item"]') || backPanel;
        box.innerHTML = '';
        box.appendChild(renderMiniHeroCard(heroCardData, `Lv.${baseLv}`, false));
        const lv = backPanel.querySelector('[data-n="Text_hero_lv"]');
        if (lv) lv.textContent = `Lv.${baseLv}`;
    }

    const closeBtn = pop.el('Button_Close');
    if (closeBtn) {
        const ct = closeBtn.querySelector('.hvu-text');
        if (ct) ct.textContent = 'Hủy';
    }
    const sureBtn = pop.el('Button_Sure');
    if (sureBtn) {
        const st = sureBtn.querySelector('.hvu-text');
        if (st) st.textContent = 'Tháo';
    }
    pop.click('Button_Close', () => pop.close());
    pop.click('Panel_touch', () => pop.close());
    pop.click('Button_Sure', () => {
        pop.close();
        if (typeof onConfirmed === 'function') onConfirmed();
    });
}

/** Popup gốc UIResonanceIncrease (RESONATE_HISTORY — danh sách anh hùng ≥12★ tăng giới hạn cấp biên độ) */
async function openBoostHistoryPopup() {
    let hist = null;
    try {
        hist = await GameApi.getResonanceBoostHistory();
    } catch (err) {
        showToast(err.message || 'Không tải được chi tiết tăng biên độ', true);
        return;
    }
    const pop = await openHvbvScreen('UIResonanceIncrease', { touchClose: true });
    pop.hide('Panel_heroitem');
    pop.click('Panel_touch', () => pop.close());

    const d1 = pop.el('Text_des_1');
    if (d1) {
        d1.textContent = 'Mỗi anh hùng ≥12★ tăng trần cấp biên độ: 12★ (+2), 13★–17★ (+4), 18★–22★ (+5), 23★ (+7).';
        d1.style.fontSize = '16px';
        d1.style.color = '#3b1c04';
    }
    const d2 = pop.el('Text_des_2');
    if (d2) {
        const maxLv = hist.maxAmplifiedLevel ?? hist.maxLevel ?? 340;
        const absCap = hist.absoluteMaxLevel ?? hist.absoluteCap ?? 440;
        const bonus = hist.totalBonusLevels ?? hist.totalStarBonus ?? 0;
        d2.textContent = `Hiện tại: Lv.${hist.currentLevel || 0} / Trần: Lv.${maxLv} (Tối đa: Lv.${absCap} • +${bonus} từ sao)`;
        d2.style.fontSize = '17px';
        d2.style.color = '#ffe873';
        d2.style.width = '580px';
        d2.style.justifyContent = 'center';
    }

    const list = pop.el('ListView_1');
    if (list) {
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexWrap = 'wrap';
        list.style.alignContent = 'flex-start';
        list.style.gap = '10px';
        list.style.padding = '8px';
        list.style.overflowY = 'auto';
        const rows = hist.heroes || hist.contributors || [];
        if (!rows.length) {
            const empty = document.createElement('div');
            empty.style.cssText = 'width:100%;padding:56px 16px;text-align:center;color:#5c3a18;font:700 18px/1.4 HVBV-UTM,sans-serif';
            empty.textContent = 'Chưa có anh hùng đạt 12★ trở lên để tăng trần cấp biên độ.';
            list.appendChild(empty);
        } else {
            rows.forEach(h => {
                const wrap = document.createElement('div');
                wrap.style.cssText = 'width:104px;display:flex;flex-direction:column;align-items:center;gap:3px';
                const card = renderMiniHeroCard(h, `Lv.${h.level}`, false);
                wrap.appendChild(card);
                const badge = document.createElement('div');
                badge.style.cssText = 'padding:2px 8px;border-radius:8px;background:#1e3a8a;color:#fde047;font:800 13px HVBV-UTM,sans-serif';
                badge.textContent = `+${h.capBonus ?? h.levelBonus ?? 0} cấp`;
                wrap.appendChild(badge);
                list.appendChild(wrap);
            });
        }
    }
}

/** Popup gốc UIResonanceShow (Luật 108 — Chi tiết Kế Thừa & bật/tắt Ấn Ký / Thiên Phú / Bảo Khí) */
async function openInheritDetailPopup(groupIndex, childPos, onChanged) {
    let detail = null;
    try {
        detail = await GameApi.getResonanceInheritDetail(groupIndex, childPos);
    } catch (err) {
        showToast(err.message || 'Không tải được chi tiết kế thừa', true);
        return;
    }

    const pop = await openHvbvScreen('UIResonanceShow', { touchClose: true });
    pop.hide('Panel_icon');
    pop.click('Panel_touch', () => pop.close());
    const tt = pop.el('Text_title');
    if (tt) {
        tt.textContent = 'Cài Kế Thừa Trang Bị';
        tt.style.width = '400px';
        tt.style.left = '160px';
        tt.style.justifyContent = 'center';
        tt.style.fontSize = '24px';
    }

    const slide = pop.el('ListView_slide');
    const renderDetail = () => {
        if (!slide || !detail) return;
        slide.innerHTML = '';
        slide.style.display = 'flex';
        slide.style.flexDirection = 'column';
        slide.style.gap = '12px';
        slide.style.padding = '12px';
        slide.style.overflowY = 'auto';

        const header = document.createElement('div');
        header.style.cssText = 'background:rgba(28,18,10,.9);border:2px solid #d4af5a;border-radius:12px;padding:12px 14px;color:#fff5d6;font:700 16px/1.45 HVBV-UTM,sans-serif';
        header.innerHTML = `
            <div style="font-size:18px;color:#ffe873">Nguồn: ${escapeHtml(detail.parentName)} → Nhận: ${escapeHtml(detail.childName)}</div>
            <div style="margin-top:4px;font-size:14px;color:${detail.crossClassConverted ? '#7dd3fc' : '#cbd5e1'}">
                ${detail.crossClassConverted
                    ? 'Khác nhóm nghề (Vật lý ↔ Phép): Tự động chuyển đổi thuộc tính Công & kỹ năng Bảo Khí (Luật 108 #4).'
                    : 'Cùng nhóm nghề: Kế thừa trực tiếp thuộc tính & kỹ năng.'}
            </div>
        `;
        slide.appendChild(header);

        // 3 công tắc bật/tắt độc lập (Luật 108 #5)
        const toggleBox = document.createElement('div');
        toggleBox.style.cssText = 'display:flex;gap:8px;flex-wrap:wrap';
        const toggleDefs = [
            { key: 'inheritRune', label: 'Ấn Ký', on: detail.inheritRune },
            { key: 'inheritTalent', label: 'Thiên Phú', on: detail.inheritTalent },
            { key: 'inheritTreasure', label: 'Bảo Khí', on: detail.inheritTreasure ?? detail.inheritRelic },
        ];
        toggleDefs.forEach(td => {
            const btn = document.createElement('button');
            btn.type = 'button';
            btn.className = 'hvu-clickable';
            btn.style.cssText = `flex:1;min-width:160px;padding:10px 12px;border-radius:10px;border:2px solid ${td.on ? '#4ade80' : '#64748b'};`
                + `background:${td.on ? 'linear-gradient(180deg,#15803d,#14532d)' : 'linear-gradient(180deg,#334155,#1e293b)'};`
                + 'color:#fff;font:800 16px HVBV-UTM,sans-serif;cursor:pointer';
            btn.textContent = `${td.label}: ${td.on ? 'ĐANG KẾ THỪA' : 'DÙNG CỦA MÌNH'}`;
            btn.onclick = (ev) => {
                ev.stopPropagation();
                withActionLock(async () => {
                    try {
                        await GameApi.updateResonanceInheritToggles(groupIndex, childPos, { [td.key]: !td.on });
                        detail = await GameApi.getResonanceInheritDetail(groupIndex, childPos);
                        renderDetail();
                        if (typeof onChanged === 'function') await onChanged();
                        showToast(`Đã ${!td.on ? 'bật' : 'tắt'} kế thừa ${td.label}!`);
                    } catch (err) {
                        showToast(err.message || 'Không đổi được cài đặt kế thừa', true);
                    }
                });
            };
            toggleBox.appendChild(btn);
        });
        slide.appendChild(toggleBox);

        const sections = [
            { title: 'Trang bị (Đỏ 3★+)', items: detail.equips || [] },
            { title: 'Ấn Ký (Ấn Ký V / Đỏ+)', items: detail.runes || [] },
            { title: 'Thiên Phú (Cao Cấp Lv.4)', items: detail.talents || [] },
            { title: 'Bảo Khí (Hoàn Mỹ 3★+)', items: detail.relics || [] },
        ];
        sections.forEach(sec => {
            const card = document.createElement('div');
            card.style.cssText = 'background:rgba(255,248,231,.94);border:2px solid #c69a55;border-radius:12px;padding:10px 12px;color:#3b1c04';
            const h = document.createElement('div');
            h.style.cssText = 'font:900 17px HVBV-UTM,sans-serif;color:#78350f;margin-bottom:6px';
            h.textContent = `${sec.title} (${sec.items.length})`;
            card.appendChild(h);
            if (!sec.items.length) {
                const em = document.createElement('div');
                em.style.cssText = 'font:700 14px HVBV-UTM,sans-serif;color:#78716c';
                em.textContent = 'Tướng nguồn chưa trang bị mục này.';
                card.appendChild(em);
            } else {
                sec.items.forEach(it => {
                    const row = document.createElement('div');
                    row.style.cssText = 'display:flex;justify-content:space-between;align-items:center;padding:5px 8px;margin-top:4px;border-radius:8px;background:rgba(120,53,15,.08);font:700 14px HVBV-UTM,sans-serif';
                    row.innerHTML = `<span>${escapeHtml(it.name)}</span><span style="color:${it.inherited ? '#15803d' : '#9a3412'}">${escapeHtml(it.note)}</span>`;
                    card.appendChild(row);
                });
            }
            slide.appendChild(card);
        });
    };

    renderDetail();
}

export async function openResonance() {
    if (!cachedItemHeroLayout) cachedItemHeroLayout = await loadLayout('ItemHero').catch(() => null);
    const ui = await openHvbvScreen('UIResonance', { touchClose: false });
    let data = null;
    let inheritData = null;
    let activeTab = 1; // 1 = Cấp Cộng Hưởng, 2 = Kế Thừa Trang Bị
    let cdTimer = null;

    // Ẩn các node mẫu / hiệu ứng ngoài khung
    ['Panel_tip_1', 'Panel_hero_show', 'Panel_hero_show_1', 'Panel_hero_show_2', 'Panel_hero_show_3',
        'Panel_hero_show_4', 'Panel_hero_show_5', 'Panel_hero_show_6', 'Image_2', 'Panel_equip',
        'Panel_lucency', 'Panel_black', 'Image_activate', 'Button_level_up']
        .forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    ui.hide('Panel_root2');

    // Khung Tăng Biên Độ gọn trên Tab 1 (hiện khi đã kích hoạt Tăng Biên Độ)
    const boostBar = document.createElement('div');
    boostBar.className = 'hvu cl-res-boost-bar';
    boostBar.style.cssText = 'left:46px;bottom:484px;width:628px;min-height:84px;padding:8px 12px;border-radius:14px;'
        + 'background:rgba(15,23,42,.92);border:2px solid #f59e0b;display:none;flex-direction:column;gap:6px;z-index:18;box-sizing:border-box';
    ui.root.appendChild(boostBar);

    const btnLv = ui.el('Button_level');
    const btnEq = ui.el('Button_equip');
    const lvTabTxt = ui.el('Text_level');
    if (lvTabTxt) {
        lvTabTxt.textContent = 'Cấp Cộng Hưởng';
        lvTabTxt.style.fontSize = '16px';
        lvTabTxt.style.left = '24px';
        lvTabTxt.style.width = '156px';
        lvTabTxt.style.justifyContent = 'center';
        lvTabTxt.style.fontWeight = '900';
        lvTabTxt.style.textShadow = '-1.5px 0 #1f0e04,1.5px 0 #1f0e04,0 -1.5px #1f0e04,0 1.5px #1f0e04';
    }
    const eqTabTxt = ui.el('Text_equip');
    if (eqTabTxt) {
        eqTabTxt.textContent = 'Kế Thừa Trang Bị';
        eqTabTxt.style.fontSize = '15px';
        eqTabTxt.style.left = '14px';
        eqTabTxt.style.width = '162px';
        eqTabTxt.style.justifyContent = 'center';
        eqTabTxt.style.fontWeight = '800';
        eqTabTxt.style.textShadow = '-1.5px 0 #1f0e04,1.5px 0 #1f0e04,0 -1.5px #1f0e04,0 1.5px #1f0e04';
    }

    const updateTabChrome = () => {
        const isLv = activeTab === 1;
        if (btnLv) btnLv.style.filter = isLv ? 'brightness(1.22) drop-shadow(0 0 8px rgba(255,216,102,.65))' : 'brightness(.82)';
        if (btnEq) btnEq.style.filter = !isLv ? 'brightness(1.22) drop-shadow(0 0 8px rgba(255,216,102,.65))' : 'brightness(.82)';
        if (lvTabTxt) lvTabTxt.style.color = isLv ? '#ffe873' : '#f8f0dc';
        if (eqTabTxt) eqTabTxt.style.color = !isLv ? '#ffe873' : '#f8f0dc';
        ui.show('Panel_root1', isLv);
        ui.show('Image_37', isLv);
        ui.show('Panel_root2', !isLv);
        boostBar.style.display = (isLv && data && data.amplified) ? 'flex' : 'none';
    };

    ui.click('Button_level', () => {
        activeTab = 1;
        updateTabChrome();
        render();
    });
    ui.click('Button_equip', async () => {
        activeTab = 2;
        updateTabChrome();
        await loadInherit();
    });

    // Nút ? mở chuẩn UIRule Luật 21 (Tab 1) hoặc Luật 108 (Tab 2)
    ui.click('Button_instr', () => {
        openRuleModal({
            title: activeTab === 2 ? 'Quy Tắc Kế Thừa Trang Bị' : 'Quy Tắc Tháp Cộng Hưởng',
            sections: activeTab === 2 ? RESONANCE_RULE_108_SECTIONS : RESONANCE_RULE_21_SECTIONS,
        });
    });

    // Nút Button_max mở UIResonanceIncrease (Trần cấp biên độ theo tướng ≥12★)
    const btnMax = ui.el('Button_max');
    if (btnMax) {
        btnMax.style.display = '';
        btnMax.classList.remove('hvu-hide');
        const tm = btnMax.querySelector('[data-n="Text_max"]');
        if (tm) {
            tm.textContent = 'Trần Biên Độ';
            tm.style.fontSize = '15px';
            tm.style.width = '144px';
            tm.style.justifyContent = 'center';
        }
        ui.click(btnMax, () => openBoostHistoryPopup());
    }

    // Nút Button_activation (Kích Hoạt Tăng Biên Độ — Luật 21)
    const btnAct = ui.el('Button_activation');
    if (btnAct) {
        btnAct.classList.remove('hvu-hide');
        btnAct.title = 'Kích hoạt Tăng Biên Độ (Cần Lv.140 & 6 Chủ Tháp 13★ Lv.340)';
        ui.click(btnAct, () => withActionLock(async () => {
            if (!data) return;
            if (!data.canAmplify) {
                showToast(data.amplifyRequirementText || `Cần cấp nhân vật ≥140 (hiện Lv.${data.playerLevel}) và đủ 6 Chủ Tháp ≥13★ Lv.340.`, true);
                return;
            }
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Tăng Biên Độ',
                ribbonAccent: 'Lv.340 → 440',
                title: 'Kích hoạt Tăng Biên Độ Tháp Cộng Hưởng?',
                desc: 'Tháp sẽ đạt cấp 340 (nâng tiếp bằng tài nguyên tới tối đa Lv.440) và 6 Chủ Tháp hiện tại sẽ trở về cấp 1 theo Luật 21.',
                confirmLabel: 'Kích Hoạt',
                confirmTone: 'gold',
            });
            if (!ok) return;
            try {
                data = await GameApi.activateResonanceBoost();
                render();
                document.dispatchEvent(new Event('classic:original-heroes-changed'));
                window.dispatchEvent(new Event('hvbv:refresh-resonance-dot'));
                await refreshState();
                showToast(data.message || 'Đã kích hoạt Tăng Biên Độ!');
            } catch (err) {
                showToast(err.message || 'Chưa đủ điều kiện kích hoạt Tăng Biên Độ', true);
            }
        }));
    }

    const origClose = ui.close.bind(ui);
    ui.close = () => {
        if (cdTimer) { clearInterval(cdTimer); cdTimer = null; }
        origClose();
    };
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

    async function loadInherit(fn) {
        try {
            inheritData = await (fn ? fn() : GameApi.getResonanceInherit());
            renderInherit();
        } catch (err) {
            showToast(err.message || 'Không tải được Kế Thừa Trang Bị', true);
        }
    }

    function renderBoostBar() {
        if (!data || !data.amplified || activeTab !== 1) {
            boostBar.style.display = 'none';
            return;
        }
        boostBar.style.display = 'flex';
        const nc = data.nextLevelCost;
        const costParts = [];
        if (nc) {
            if (nc.breakthroughStones > 0) costParts.push(`Đá Tiến Bậc: ${fmtCompact(nc.playerBreakthroughStones)}/${fmtCompact(nc.breakthroughStones)}`);
            if (nc.heroExp > 0) costParts.push(`EXP: ${fmtCompact(nc.playerHeroExp)}/${fmtCompact(nc.heroExp)}`);
            if (nc.gold > 0) costParts.push(`Vàng: ${fmtCompact(nc.playerGold)}/${fmtCompact(nc.gold)}`);
        }
        const costText = costParts.join(' • ');
        const atMax = data.amplifiedLevel >= data.maxAmplifiedLevel;
        const canAfford = !atMax && Boolean(nc?.canAfford);
        boostBar.innerHTML = `
            <div style="display:flex;justify-content:space-between;align-items:center;gap:8px">
                <div style="color:#ffe873;font:900 17px HVBV-UTM,sans-serif">
                    Biên Độ: Lv.${data.amplifiedLevel} / ${data.maxAmplifiedLevel} (Tối đa ${data.absoluteMaxLevel})
                </div>
                <button type="button" class="cl-res-uplv-btn hvu-clickable" style="padding:6px 14px;border-radius:10px;border:2px solid #fde047;background:${canAfford ? 'linear-gradient(180deg,#eab308,#a16207)' : '#475569'};color:#fff;font:800 15px HVBV-UTM,sans-serif;cursor:pointer">
                    ${atMax ? 'Đạt Trần' : 'Nâng +1 Cấp'}
                </button>
            </div>
            <div style="color:#e2e8f0;font:700 13px/1.3 HVBV-UTM,sans-serif">
                ${atMax
                    ? 'Sở hữu thêm anh hùng ≥12★ để mở rộng trần cấp (bấm "Trần Biên Độ" xem chi tiết).'
                    : escapeHtml(costText || 'Đã đạt giới hạn biên độ tối đa.')}
            </div>
        `;
        const upBtn = boostBar.querySelector('.cl-res-uplv-btn');
        if (upBtn) {
            upBtn.onclick = (ev) => {
                ev.stopPropagation();
                withActionLock(async () => {
                    try {
                        data = await GameApi.upgradeResonanceBoost();
                        render();
                        document.dispatchEvent(new Event('classic:original-heroes-changed'));
                        window.dispatchEvent(new Event('hvbv:refresh-resonance-dot'));
                        await refreshState();
                        showToast(data.message || 'Đã tăng cấp Tháp Cộng Hưởng!');
                    } catch (err) {
                        showToast(err.message || 'Không thể nâng cấp Biên Độ', true);
                    }
                });
            };
        }
    }

    function render() {
        if (!data) return;
        updateTabChrome();

        const t28 = ui.el('Text_28');
        if (t28) {
            t28.textContent = data.amplified
                ? `Biên Độ: Lv.${data.amplifiedLevel}/${data.maxAmplifiedLevel}`
                : `Cấp: Lv.${data.resonanceLevel}`;
            t28.style.width = '210px';
            t28.style.left = '8px';
            t28.style.justifyContent = 'center';
            t28.style.fontSize = '18px';
            t28.style.color = '#fff8e0';
            t28.style.textShadow = '0 1px 3px #000';
        }
        const t29 = ui.el('Text_29');
        if (t29) {
            t29.textContent = data.amplified
                ? `Tăng Biên Độ: Lv.${data.amplifiedLevel} (Đá 1014: ${fmtCompact(data.playerResonanceStones)})`
                : `Cộng Hưởng: Lv.${data.resonanceLevel} (${data.pillarCount}/6 trụ) • Đá: ${fmtCompact(data.playerResonanceStones)}`;
            t29.style.left = '192px';
            t29.style.width = '344px';
            t29.style.fontSize = '14px';
            t29.style.fontWeight = '800';
            t29.style.color = '#3b1c04';
            t29.style.textShadow = 'none';
            t29.style.justifyContent = 'center';
            t29.style.whiteSpace = 'nowrap';
        }
        const diam = ui.el('Text_diamond_num');
        if (diam) {
            diam.textContent = `${data.usedSlots}/${data.unlockedSlots}`;
            diam.style.fontSize = '21px';
            diam.style.color = '#fff8e0';
        }

        if (btnAct) {
            if (data.amplified) {
                ui.hide(btnAct);
            } else {
                btnAct.classList.remove('hvu-hide');
                btnAct.style.filter = data.canAmplify
                    ? 'brightness(1.25) drop-shadow(0 0 12px #fde047)'
                    : 'grayscale(0.35) brightness(0.85)';
            }
        }
        renderBoostBar();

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

        // Danh sách 35 ô Cộng Hưởng trong ListView_5
        const list = ui.el('ListView_5');
        if (!list) return;
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexWrap = 'wrap';
        list.style.alignContent = 'flex-start';
        list.style.gap = '10px';
        list.style.padding = '6px 8px 16px';
        list.style.overflowY = 'auto';

        const cdNodes = [];
        const cleanCdGemCost = Number(data.cleanCdGemCost || 100);
        const allSlots = [
            ...((data.amplified && Array.isArray(data.amplifiedBonusSlots)) ? data.amplifiedBonusSlots : []),
            ...(data.slots || []),
        ];
        allSlots.forEach(s => {
            if (!s.unlocked && !s.amplifiedBonusSlot && s.slotIndex > data.unlockedSlots) return;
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
                badge.textContent = s.amplifiedBonusSlot ? 'Biên độ' : 'Cộng hưởng';
                cell.appendChild(badge);
                cell.title = `${s.heroName} • Đồng bộ Lv.${s.effectiveLevel} (Gốc Lv.${s.baseLevel}) — Bấm để tháo`;
                cell.onclick = (ev) => {
                    ev.stopPropagation();
                    openUnloadPreviewPopup(s, cleanCdGemCost, () => withActionLock(async () => {
                        try {
                            data = await GameApi.removeResonanceSlot(s.slotIndex);
                            render();
                            document.dispatchEvent(new Event('classic:original-heroes-changed'));
                            window.dispatchEvent(new Event('hvbv:refresh-resonance-dot'));
                            await refreshState();
                            showToast(data.message || 'Đã tháo tướng khỏi ô Cộng Hưởng');
                        } catch (err) {
                            showToast(err.message || 'Không thể tháo khỏi ô Cộng Hưởng', true);
                        }
                    }));
                };
            } else if (s.unlocked && Number(s.cooldownRemainingSeconds || 0) > 0) {
                // Ô đang hồi chiêu 24h (Luật 21 #4)
                const cdEndMs = Date.now() + Number(s.cooldownRemainingSeconds) * 1000;
                const cdLbl = document.createElement('div');
                cdLbl.style.cssText = 'display:flex;flex-direction:column;align-items:center;gap:3px;text-align:center;color:#fde047;font:800 13px HVBV-UTM,sans-serif;text-shadow:0 1px 2px #000';
                cdLbl.innerHTML = `<span style="color:#fca5a5;font-size:11px">Hồi chiêu</span><span class="cl-res-cd-t">${fmtCountdown(s.cooldownRemainingSeconds)}</span><span style="font-size:11px;color:#7dd3fc">${cleanCdGemCost} KC</span>`;
                cell.appendChild(cdLbl);
                cdNodes.push({ el: cdLbl.querySelector('.cl-res-cd-t'), endMs: cdEndMs });
                cell.title = `Ô #${s.slotIndex + 1} đang CD — Bấm để dùng ${cleanCdGemCost} Kim Cương làm mới ngay`;
                cell.onclick = (ev) => {
                    ev.stopPropagation();
                    withActionLock(async () => {
                        const cost = cleanCdGemCost;
                        const ok = await openComicConfirmModal({
                            ribbonPrefix: 'Làm Mới CD',
                            ribbonAccent: `Ô #${s.slotIndex + 1}`,
                            title: 'Làm mới thời gian hồi chiêu ngay?',
                            desc: `Tiêu hao ${cost} Kim Cương (hiện có ${fmt(data.playerGems)}) để xóa CD 24 giờ cho ô Cộng Hưởng #${s.slotIndex + 1}.`,
                            confirmLabel: `Dùng ${cost} KC`,
                            confirmTone: 'gold',
                        });
                        if (!ok) return;
                        try {
                            data = await GameApi.cleanResonanceSlotCd(s.slotIndex);
                            render();
                            window.dispatchEvent(new Event('hvbv:refresh-resonance-dot'));
                            await refreshState();
                            showToast(data.message || 'Đã làm mới CD ô Cộng Hưởng!');
                        } catch (err) {
                            showToast(err.message || 'Không đủ Kim Cương để làm mới CD', true);
                        }
                    });
                };
            } else if (s.unlocked) {
                cell.innerHTML = `<div style="width:52px;height:52px;background:url('${uiTex('common_5.png')}') center/contain no-repeat"></div>`;
                cell.title = `Ô Cộng Hưởng #${s.slotIndex + 1} (trống) — Bấm để chọn tướng`;
                cell.onclick = (ev) => {
                    ev.stopPropagation();
                    const syncLv = data.amplified ? data.amplifiedLevel : data.resonanceLevel;
                    openSelectHeroPopup(
                        data.candidates || [],
                        'Chọn Tướng Cộng Hưởng',
                        `Chọn tướng gốc để đồng bộ lên Lv.${syncLv}. Tháo khỏi ô sẽ khôi phục cấp gốc và vào CD 24 giờ.`,
                        'Đồng Bộ',
                        (picked) => withActionLock(async () => {
                            try {
                                data = await GameApi.assignResonanceSlot(s.slotIndex, picked.instanceId);
                                render();
                                document.dispatchEvent(new Event('classic:original-heroes-changed'));
                                window.dispatchEvent(new Event('hvbv:refresh-resonance-dot'));
                                await refreshState();
                                showToast(data.message || `Đã đồng bộ ${picked.name}!`);
                            } catch (err) {
                                showToast(err.message || 'Không đặt được tướng vào ô Cộng Hưởng', true);
                            }
                        })
                    );
                };
            } else {
                const stoneNeed = Number(data.nextSlotStoneCost || 0);
                const hasStones = stoneNeed > 0 && Number(data.playerResonanceStones || 0) >= stoneNeed;
                cell.style.filter = 'brightness(.88)';
                cell.innerHTML = `
                    <div style="display:flex;flex-direction:column;align-items:center;gap:3px">
                        <div style="width:32px;height:32px;background:url('${uiTex('common_194.png')}') center/contain no-repeat"></div>
                        <div style="padding:1px 5px;border-radius:6px;background:rgba(15,23,42,.88);color:${hasStones ? '#4ade80' : '#fde047'};font:800 12px HVBV-UTM,sans-serif">
                            ${hasStones ? `${fmtCompact(stoneNeed)} Đá` : `${fmt(data.nextSlotGemCost)} KC`}
                        </div>
                    </div>
                `;
                cell.title = `Mở khóa ô #${s.slotIndex + 1}: ${fmt(stoneNeed)} Đá Cộng Hưởng (có ${fmt(data.playerResonanceStones)}) hoặc ${fmt(data.nextSlotGemCost)} Kim Cương`;
                cell.onclick = (ev) => {
                    ev.stopPropagation();
                    withActionLock(async () => {
                        const modeDesc = hasStones
                            ? `Ưu tiên tiêu ${fmt(stoneNeed)} Đá Cộng Hưởng (hiện có ${fmt(data.playerResonanceStones)}).`
                            : `Chưa đủ ${fmt(stoneNeed)} Đá Cộng Hưởng (có ${fmt(data.playerResonanceStones)}). Mở nhanh bằng ${fmt(data.nextSlotGemCost)} Kim Cương (có ${fmt(data.playerGems)})?`;
                        const ok = await openComicConfirmModal({
                            ribbonPrefix: 'Mở Ô Cộng Hưởng',
                            ribbonAccent: `Ô #${s.slotIndex + 1}`,
                            title: `Mở khóa ô Cộng Hưởng #${s.slotIndex + 1}?`,
                            desc: modeDesc,
                            confirmLabel: hasStones ? 'Dùng Đá' : `Dùng ${fmt(data.nextSlotGemCost)} KC`,
                            confirmTone: 'gold',
                        });
                        if (!ok) return;
                        try {
                            data = await GameApi.unlockResonanceSlot(!hasStones);
                            render();
                            window.dispatchEvent(new Event('hvbv:refresh-resonance-dot'));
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

        if (cdTimer) { clearInterval(cdTimer); cdTimer = null; }
        if (cdNodes.length) {
            cdTimer = setInterval(() => {
                const now = Date.now();
                let expired = false;
                cdNodes.forEach(item => {
                    const rem = Math.max(0, Math.ceil((item.endMs - now) / 1000));
                    if (item.el) item.el.textContent = fmtCountdown(rem);
                    if (rem <= 0) expired = true;
                });
                if (expired) {
                    clearInterval(cdTimer);
                    cdTimer = null;
                    load();
                }
            }, 1000);
        }
    }

    function renderInherit() {
        if (!inheritData) return;
        const crystalCount = Number(inheritData.playerInheritCrystals ?? inheritData.crystalCount ?? 0);
        const activeCount = Number(inheritData.activeChildCount ?? inheritData.activeInheritCount ?? 0);
        const tips = ui.el('Text_equip_tips');
        if (tips) {
            tips.textContent = `Vị trí kế thừa đang kích hoạt: ${activeCount} • Thủy Tinh Kế Thừa (1171): ${fmtCompact(crystalCount)}`;
            tips.style.left = '136px';
            tips.style.width = '540px';
            tips.style.fontSize = '15px';
            tips.style.color = '#ffe873';
            tips.style.justifyContent = 'flex-start';
        }

        const list = ui.el('ListView_equip');
        if (!list) return;
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'column';
        list.style.gap = '12px';
        list.style.padding = '8px 6px 24px';
        list.style.overflowY = 'auto';

        (inheritData.groups || []).forEach(g => {
            const gPos = g.position ?? g.groupIndex;
            const gUnlocked = Boolean(g.levelMet ?? g.unlocked);
            const pHero = g.parentHero || null;
            const row = document.createElement('div');
            row.style.cssText = 'position:relative;flex:0 0 auto;border-radius:14px;padding:10px 12px;'
                + 'background:linear-gradient(180deg,rgba(30,27,54,.94),rgba(17,15,34,.96));border:2px solid '
                + (gUnlocked ? '#d4af5a' : '#475569') + ';display:flex;flex-direction:column;gap:8px';

            const head = document.createElement('div');
            head.style.cssText = 'display:flex;justify-content:space-between;align-items:center;font:800 15px HVBV-UTM,sans-serif;color:#ffe873';
            head.innerHTML = `<span>Chuỗi Kế Thừa #${gPos}</span><span style="font-size:13px;color:${gUnlocked ? '#86efac' : '#fca5a5'}">${gUnlocked ? 'Đã mở khóa' : `Mở ở Lv.${g.openLv} (hiện Lv.${inheritData.playerLevel})`}</span>`;
            row.appendChild(head);

            const body = document.createElement('div');
            body.style.cssText = 'display:flex;align-items:center;gap:10px';

            // Ô Cha (≥13★)
            const parentCol = document.createElement('div');
            parentCol.style.cssText = 'display:flex;flex-direction:column;align-items:center;gap:4px;width:110px;flex:0 0 110px';
            const parentBox = document.createElement('div');
            parentBox.className = 'hvu-clickable';
            parentBox.style.cssText = `width:96px;height:96px;border-radius:10px;display:flex;align-items:center;justify-content:center;cursor:pointer;background:url('${uiTex('quality_bg_0.png')}') center/100% 100% no-repeat;overflow:hidden`;
            if (pHero) {
                const c = renderMiniHeroCard({ modelId: pHero.modelId, race: pHero.race, stars: pHero.stars }, `Lv.${pHero.level}`, false);
                c.style.transform = 'scale(0.95)';
                parentBox.appendChild(c);
                parentBox.title = `Nguồn kế thừa: ${pHero.name} — Bấm để gỡ chuỗi`;
                parentBox.onclick = (ev) => {
                    ev.stopPropagation();
                    withActionLock(async () => {
                        const ok = await openComicConfirmModal({
                            ribbonPrefix: 'Kế Thừa',
                            ribbonAccent: pHero.name,
                            title: `Gỡ nguồn kế thừa ${pHero.name}?`,
                            desc: 'Toàn bộ tướng con trong nhóm kế thừa này cũng sẽ được gỡ ra.',
                            confirmLabel: 'Gỡ',
                            confirmTone: 'red',
                        });
                        if (!ok) return;
                        try {
                            inheritData = await GameApi.removeResonanceInheritParent(gPos);
                            renderInherit();
                            showToast(inheritData.message || 'Đã gỡ nguồn kế thừa');
                        } catch (err) {
                            showToast(err.message || 'Không gỡ được nguồn kế thừa', true);
                        }
                    });
                };
            } else {
                parentBox.innerHTML = gUnlocked
                    ? `<div style="width:46px;height:46px;background:url('${uiTex('common_5.png')}') center/contain no-repeat"></div>`
                    : `<div style="color:#94a3b8;font:800 13px HVBV-UTM,sans-serif">Lv.${g.openLv}</div>`;
                parentBox.onclick = (ev) => {
                    ev.stopPropagation();
                    if (!gUnlocked) {
                        showToast(`Nhóm kế thừa #${gPos} mở khóa ở cấp nhân vật ${g.openLv}.`, true);
                        return;
                    }
                    openSelectHeroPopup(
                        inheritData.parentCandidates || [],
                        `Chọn Nguồn Kế Thừa #${gPos}`,
                        `Chọn tướng đạt ${inheritData.parentMinStar}★ trở lên làm nguồn kế thừa trang bị.`,
                        'Chọn Nguồn',
                        (picked) => withActionLock(async () => {
                            try {
                                inheritData = await GameApi.assignResonanceInheritParent(gPos, picked.instanceId);
                                renderInherit();
                                showToast(inheritData.message || 'Đã chọn nguồn kế thừa!');
                            } catch (err) {
                                showToast(err.message || 'Không thể chọn nguồn kế thừa', true);
                            }
                        })
                    );
                };
            }
            const pLbl = document.createElement('div');
            pLbl.style.cssText = 'font:800 12px HVBV-UTM,sans-serif;color:#fde68a;text-align:center;max-width:108px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis';
            pLbl.textContent = pHero?.name || `Nguồn (${inheritData.parentMinStar}★+)`;
            parentCol.appendChild(parentBox);
            parentCol.appendChild(pLbl);
            body.appendChild(parentCol);

            // Mũi tên kế thừa
            const arrow = document.createElement('div');
            arrow.style.cssText = 'font:900 24px HVBV-UTM,sans-serif;color:#fbbf24';
            arrow.textContent = '➜';
            body.appendChild(arrow);

            // 3 vị trí con (≥11★)
            const childrenWrap = document.createElement('div');
            childrenWrap.style.cssText = 'flex:1;display:flex;justify-content:space-around;gap:8px';
            (g.children || []).forEach(ch => {
                const cIdx = ch.childIndex ?? ch.position;
                const cHero = ch.childHero || null;
                const cLevelMet = Boolean(ch.levelMet ?? ch.levelReached);
                const cCost = Number(ch.unlockCostAmount ?? ch.unlockItemNeed ?? 0);
                const cCol = document.createElement('div');
                cCol.style.cssText = 'display:flex;flex-direction:column;align-items:center;gap:4px;width:118px';
                const cBox = document.createElement('div');
                cBox.className = 'hvu-clickable';
                cBox.style.cssText = `width:88px;height:88px;border-radius:10px;display:flex;align-items:center;justify-content:center;cursor:pointer;background:url('${uiTex('quality_bg_0.png')}') center/100% 100% no-repeat;overflow:hidden`;
                if (cHero) {
                    const mc = renderMiniHeroCard({ modelId: cHero.modelId, race: cHero.race, stars: cHero.stars }, `Lv.${cHero.level}`, true);
                    mc.style.transform = 'scale(0.88)';
                    cBox.appendChild(mc);
                    cBox.title = `${cHero.name} — Bấm xem chi tiết & bật/tắt Ấn Ký/Thiên Phú/Bảo Khí`;
                    cBox.onclick = (ev) => {
                        ev.stopPropagation();
                        openInheritDetailPopup(gPos, cIdx, () => loadInherit());
                    };
                } else if (ch.unlocked) {
                    cBox.innerHTML = `<div style="width:42px;height:42px;background:url('${uiTex('common_5.png')}') center/contain no-repeat"></div>`;
                    cBox.onclick = (ev) => {
                        ev.stopPropagation();
                        if (!pHero) {
                            showToast('Hãy đặt tướng nguồn (cha ≥13★) trước.', true);
                            return;
                        }
                        openSelectHeroPopup(
                            inheritData.childCandidates || [],
                            `Chọn Tướng Kế Thừa (#${gPos}-${cIdx})`,
                            `Chọn tướng đạt ${inheritData.childMinStar}★ trở lên nhận kế thừa trang bị.`,
                            'Kế Thừa',
                            (picked) => withActionLock(async () => {
                                try {
                                    inheritData = await GameApi.assignResonanceInheritChild(gPos, cIdx, picked.instanceId);
                                    renderInherit();
                                    document.dispatchEvent(new Event('classic:original-heroes-changed'));
                                    showToast(inheritData.message || 'Đã gắn tướng kế thừa!');
                                } catch (err) {
                                    showToast(err.message || 'Không gắn được tướng kế thừa', true);
                                }
                            })
                        );
                    };
                } else if (cLevelMet && cCost > 0) {
                    cBox.innerHTML = `<div style="text-align:center;color:#fde047;font:800 12px/1.25 HVBV-UTM,sans-serif">Mở vị trí<br>${cCost} Thủy Tinh</div>`;
                    cBox.onclick = (ev) => {
                        ev.stopPropagation();
                        withActionLock(async () => {
                            const ok = await openComicConfirmModal({
                                ribbonPrefix: 'Mở Vị Trí Kế Thừa',
                                ribbonAccent: `Nhóm #${gPos}`,
                                title: `Mở khóa vị trí kế thừa #${cIdx}?`,
                                desc: `Tiêu hao ${cCost} Thủy Tinh Kế Thừa (1171, hiện có ${fmt(crystalCount)}).`,
                                confirmLabel: 'Mở Khóa',
                                confirmTone: 'gold',
                            });
                            if (!ok) return;
                            try {
                                inheritData = await GameApi.unlockResonanceInheritChild(gPos, cIdx);
                                renderInherit();
                                showToast(inheritData.message || 'Đã mở khóa vị trí kế thừa!');
                            } catch (err) {
                                showToast(err.message || 'Chưa đủ Thủy Tinh Kế Thừa', true);
                            }
                        });
                    };
                } else {
                    cBox.innerHTML = `<div style="text-align:center;color:#94a3b8;font:800 12px HVBV-UTM,sans-serif">Lv.${ch.openLv}</div>`;
                    cBox.onclick = (ev) => {
                        ev.stopPropagation();
                        showToast(`Vị trí kế thừa #${cIdx} mở ở cấp nhân vật ${ch.openLv}.`, true);
                    };
                }
                cCol.appendChild(cBox);

                const actRow = document.createElement('div');
                actRow.style.cssText = 'display:flex;gap:4px;align-items:center';
                if (cHero) {
                    const rmBtn = document.createElement('button');
                    rmBtn.type = 'button';
                    rmBtn.className = 'hvu-clickable';
                    rmBtn.style.cssText = 'padding:2px 8px;border-radius:6px;border:1px solid #f87171;background:#7f1d1d;color:#fecaca;font:800 11px HVBV-UTM,sans-serif;cursor:pointer';
                    rmBtn.textContent = 'Gỡ';
                    rmBtn.onclick = (ev) => {
                        ev.stopPropagation();
                        withActionLock(async () => {
                            try {
                                inheritData = await GameApi.removeResonanceInheritChild(gPos, cIdx);
                                renderInherit();
                                document.dispatchEvent(new Event('classic:original-heroes-changed'));
                                showToast(inheritData.message || 'Đã gỡ tướng kế thừa');
                            } catch (err) {
                                showToast(err.message || 'Không gỡ được tướng kế thừa', true);
                            }
                        });
                    };
                    const cfgBtn = document.createElement('button');
                    cfgBtn.type = 'button';
                    cfgBtn.className = 'hvu-clickable';
                    cfgBtn.style.cssText = 'padding:2px 8px;border-radius:6px;border:1px solid #38bdf8;background:#0c4a6e;color:#e0f2fe;font:800 11px HVBV-UTM,sans-serif;cursor:pointer';
                    cfgBtn.textContent = 'Cài đặt';
                    cfgBtn.onclick = (ev) => {
                        ev.stopPropagation();
                        openInheritDetailPopup(gPos, cIdx, () => loadInherit());
                    };
                    actRow.appendChild(cfgBtn);
                    actRow.appendChild(rmBtn);
                } else {
                    const lbl = document.createElement('span');
                    lbl.style.cssText = 'font:700 12px HVBV-UTM,sans-serif;color:#cbd5e1';
                    lbl.textContent = `Vị trí #${cIdx}`;
                    actRow.appendChild(lbl);
                }
                cCol.appendChild(actRow);
                childrenWrap.appendChild(cCol);
            });
            body.appendChild(childrenWrap);
            row.appendChild(body);
            list.appendChild(row);
        });
    }

    await load();
    return ui;
}
