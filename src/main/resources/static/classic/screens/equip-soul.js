// Classic — A13: Phụ Linh / Đúc Hồn gốc (UIEquipSoul, UIEquipSoulTip, UIEquilSoulSelect, UIEquipSoulUp)
// Khớp 100% UIEquipSoul.lua + TAB_ForgeOpen_1.lua + TAB_ForgeLevel_1.lua.
import { GameApi } from '../core/api.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { escapeHtml, fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';
import { itemCell, mountItem, openHvbvScreen, originalStarBadge, qualityFrame, setOriginalStars, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay, SpineStage } from '../engine/spine-stage.js';
import { renderEquipIcon } from '../engine/icons.js';
import { playLevelUpSfx } from '../engine/audio.js';

const ICON = '/classic-game/res/icon/';
const RACE_ICONS = { 1: 'common_33.png', 2: 'common_34.png', 3: 'common_35.png', 4: 'common_36.png', 5: 'common_37.png', 7: 'common_382.png' };
const RACE_NAMES = { 1: 'Khoa Học', 2: 'Ma Pháp', 3: 'Chiến Đấu', 4: 'Thần Minh', 5: 'Ác Ma', 7: 'Hỗn Loạn' };
const POS_SLOT_TYPE = { 1: 'WEAPON', 2: 'ACCESSORY', 3: 'ARMOR', 4: 'BOOTS' };
const QUALITY_NAMES = { 1: 'Lục', 2: 'Lam', 3: 'Tím', 4: 'Cam', 5: 'Đỏ', 6: 'Thần' };
const setBg = (el, url) => { if (el) el.style.backgroundImage = url ? `url('${url}')` : ''; };
const headUrl = (modelId) => modelId ? `${ICON}HeroHead/herohead_${modelId}.png` : '';
const itemUrl = (icon) => `${ICON}Item/item_${icon}.png`;
const skillUrl = (icon) => icon ? `${ICON}Skill/skill_${icon}.png` : '';

function qualityToGrade(q) {
    if (q >= 6) return 'GOLD';
    if (q >= 5) return 'RED';
    if (q >= 4) return 'PURPLE';
    if (q >= 3) return 'BLUE';
    return 'GREEN';
}

function buildEquipCell(eq, pos) {
    const slotType = POS_SLOT_TYPE[pos] || 'WEAPON';
    return itemCell({
        iconHtml: renderEquipIcon(slotType, 'VALOR', qualityToGrade(eq.quality || 2), 100),
        quality: Math.max(1, Math.min(6, Number(eq.quality || 2))),
        lv: eq.enhanceLevel > 0 ? `+${eq.enhanceLevel}` : '',
        count: eq.star > 0 ? `${eq.star}★` : '',
        size: 100,
    });
}

function buildSkillCell(icon, lv, locked = false) {
    const cell = document.createElement('div');
    cell.className = 'hvu';
    cell.style.cssText = 'position:relative;left:5px;bottom:5px;width:100px;height:100px;border-radius:10px;'
        + `background:url('${qualityFrame(5)}') center/100% 100% no-repeat;overflow:hidden;`
        + (locked ? 'filter:grayscale(1) brightness(.72)' : '');
    const img = document.createElement('div');
    img.style.cssText = `position:absolute;inset:6px;border-radius:8px;background:url('${skillUrl(icon)}') center/cover no-repeat`;
    const badge = document.createElement('div');
    badge.style.cssText = 'position:absolute;left:5px;top:4px;min-width:24px;height:22px;padding:0 5px;border-radius:6px;'
        + 'background:rgba(10,14,28,.85);border:1px solid rgba(255,216,120,.65);color:#ffe873;'
        + 'font:800 15px/20px HVBV-UTM,sans-serif;text-align:center;text-shadow:0 1px 2px #000';
    badge.textContent = String(lv || 1);
    cell.append(img, badge);
    return cell;
}

/** Mở popup UIEquipSoul gốc cho 1 bản thể tướng (≥10★). */
export async function openOriginalEquipSoul(instanceId, hero, onChanged) {
    let data;
    try {
        data = await GameApi.getOriginalHeroSoul(instanceId);
    } catch (e) {
        showToast(e.message || 'Không tải được dữ liệu Phụ Linh', true);
        return null;
    }

    const ui = await openHvbvScreen('UIEquipSoul', { touchClose: true });
    const fxOverlay = createUiSpineOverlay(ui.root, 24);
    let drawStage = null;
    const origClose = ui.close;
    ui.close = () => {
        if (fxOverlay) fxOverlay.dispose();
        if (drawStage) { drawStage.dispose(); drawStage = null; }
        origClose();
    };

    // Tiêu đề gốc title_92.png & ẩn chữ mẫu Hoa
    ui.img('Image_title', `${ICON}UITitle/title_92.png`);
    ui.hide('Image_draw');
    ui.text('Text_name', data.heroName || hero?.originalName || 'Anh Hùng');
    const nameEl = ui.el('Text_name');
    if (nameEl) {
        nameEl.style.left = '36px';
        nameEl.style.width = '148px';
        nameEl.style.justifyContent = 'center';
        nameEl.style.textAlign = 'center';
        nameEl.style.fontSize = '21px';
    }
    ui.img('Image_race', uiTex(RACE_ICONS[data.heroRace] || 'common_33.png'));
    setOriginalStars(ui.el('Panel_main_star'), ui.el('Panel_star_high'), data.stars || 10);

    // Dựng hoạt ảnh Spine holdon của tướng trong Panel_draw (khớp UIEquipSoul.lua:114-118)
    const drawHost = ui.el('Panel_draw');
    const modelId = data.modelId || hero?.selectedModelId || hero?.modelId;
    if (drawHost && modelId && typeof spine !== 'undefined') {
        drawHost.innerHTML = '';
        drawHost.style.overflow = 'visible';
        const cv = document.createElement('canvas');
        const dpr = Math.min(2, window.devicePixelRatio || 1);
        cv.width = Math.round(280 * dpr);
        cv.height = Math.round(320 * dpr);
        cv.style.cssText = 'position:absolute;left:-90px;bottom:-30px;width:280px;height:320px;pointer-events:none';
        drawHost.appendChild(cv);
        try {
            drawStage = new SpineStage(cv, 280, 320);
            drawStage.loadData(`sanim_${modelId}`).then(sd => {
                if (!drawStage || !drawStage.running) return;
                const a = drawStage.addActor(sd, 140, 44, false);
                a.scale = 0.56;
                if (sd.findAnimation('holdon')) a.st.setAnimation(0, 'holdon', true);
            }).catch(() => {
                if (drawHost) {
                    const img = ui.el('Image_draw');
                    if (img) {
                        ui.show(img);
                        setBg(img, `${ICON}HeroDraw/herodraw_${modelId}.png`);
                        img.style.backgroundSize = 'contain';
                    }
                }
            });
        } catch {
            cv.remove();
        }
    }

    let selectedPos = 1;
    let chosenFodder = null; // { kind: 'hero'|'doll', id, name, iconUrl, stars, race }

    const render = () => {
        const holes = data.holes || [];
        const hole = holes.find(h => h.position === selectedPos) || holes[0];
        if (!hole) return;

        // 1. 4 ô trang bị Phụ Linh: Panel_equip_1..4
        holes.forEach((h) => {
            const p = ui.el(`Panel_equip_${h.position}`);
            if (!p) return;
            const q = (n) => p.querySelector(`[data-n="${n}"]`);
            const eqHost = q('Panel_equip');
            const addBtn = q('Button_add');
            const selImg = q('Image_select');
            const soulBg = q('Image_soul_bg');
            const soulLvTxt = q('Text_soul_lv');

            if (selImg) selImg.classList.toggle('hvu-hide', h.position !== selectedPos);
            if (eqHost) {
                eqHost.innerHTML = '';
                if (h.equipped) {
                    const c = buildEquipCell(h.equipped, h.position);
                    c.style.left = '5px';
                    c.style.top = '5px';
                    eqHost.appendChild(c);
                }
            }
            if (addBtn) {
                addBtn.classList.toggle('hvu-hide', !!h.equipped);
                addBtn.style.pointerEvents = 'none';
            }
            if (soulBg && soulLvTxt) {
                const showBadge = h.opened && h.soulLevel >= 0;
                soulBg.classList.toggle('hvu-hide', !showBadge);
                soulLvTxt.textContent = h.soulLevel > 0 ? `Phụ Linh Lv.${h.soulLevel}` : 'Đã mở';
                soulLvTxt.style.fontSize = '15px';
                soulLvTxt.style.width = '88px';
                soulLvTxt.style.left = '2px';
                soulLvTxt.style.justifyContent = 'center';
            }
            p.classList.add('hv-click', 'hvu-clickable');
            p.style.pointerEvents = 'auto';
            p.onclick = (ev) => {
                ev.stopPropagation();
                if (selectedPos !== h.position) {
                    selectedPos = h.position;
                    chosenFodder = null;
                    render();
                } else if (!h.equipped) {
                    showToast('Hãy mặc trang bị phẩm Đỏ (5★+) tại tab Trang Bị trước khi Phụ Linh.', true);
                }
            };
        });

        // 2. Khu kỹ năng Panel_skill
        const lvTxt = ui.el('Text_lv');
        const lockTxt = ui.el('Text_lock');
        const castTxt = ui.el('Text_casting');
        const curTxt = ui.el('Text_caste_skill');
        const nxtTxt = ui.el('Text_next_skill');
        const nowBox = ui.el('Panel_now_skill');
        const nxtBox = ui.el('Panel_next_skill');
        const maxBox = ui.el('Panel_max_skill');
        const tipsTxt = ui.el('Text_tips');

        const styleLine = (el, left, width) => {
            if (!el) return;
            el.style.left = `${left}px`;
            el.style.width = `${width}px`;
            el.style.fontSize = '17px';
            el.style.color = '#3d374f';
            el.style.textShadow = 'none';
            el.style.whiteSpace = 'nowrap';
            el.style.overflow = 'hidden';
            el.style.textOverflow = 'ellipsis';
        };
        if (lvTxt) {
            lvTxt.style.left = '20px';
            lvTxt.style.width = '200px';
            lvTxt.style.fontSize = '20px';
            lvTxt.style.color = '#5a2804';
            lvTxt.style.textShadow = 'none';
        }
        if (lockTxt) {
            lockTxt.style.left = '20px';
            lockTxt.style.bottom = '166px';
            lockTxt.style.width = '540px';
            lockTxt.style.fontSize = '15px';
            lockTxt.style.color = '#b91c1c';
            lockTxt.style.textShadow = 'none';
            lockTxt.style.justifyContent = 'flex-start';
        }
        styleLine(curTxt, 20, 540);
        styleLine(nxtTxt, 20, 540);
        styleLine(castTxt, 20, 540);

        if (nowBox) nowBox.innerHTML = '';
        if (nxtBox) nxtBox.innerHTML = '';
        if (maxBox) maxBox.innerHTML = '';

        const prevBtn = ui.el('Button_preview');
        if (prevBtn) {
            prevBtn.style.pointerEvents = 'auto';
            prevBtn.onclick = (ev) => {
                ev.stopPropagation();
                openSoulSkillPreview(hole);
            };
        }
        ui.click('Button_details', () => showToast(
            'Phụ Linh (≥10★): Mở ô tốn 1 tướng 5★ đúng hệ (hoặc Búp Bê 5★) và cộng +500 HP, +200 Công, +1% Công/HP. Tăng cấp Phụ Linh (0→5) tăng thẳng cấp kỹ năng tương ứng; Trùng phụ tốn 50 KC và hoàn 100% nguyên liệu!'
        ));

        const resonating = Boolean(data.resonating);
        const notEligible = !data.eligible;

        if (hole.maxed) {
            ui.hide('Panel_locked');
            ui.hide('Panel_cost');
            ui.hide('Panel_skill_up');
            ui.show('Panel_max_skill');
            ui.show('Text_max');
            if (maxBox) maxBox.appendChild(buildSkillCell(hole.skillIcon, hole.effectiveSkillLevel, false));
            if (lvTxt) lvTxt.textContent = `Phụ Linh cấp ${hole.soulLevel}`;
            ui.show('Text_casting');
            ui.hide('Text_caste_skill');
            ui.hide('Text_next_skill');
            if (castTxt) castTxt.innerHTML = `Hiệu quả Phụ Linh: <b style="color:#2563eb">${escapeHtml(hole.skillName)}</b> đạt cấp <b style="color:#16a34a">${hole.effectiveSkillLevel}</b>`;
            ui.show('Text_lock', !hole.equipmentMeetsActive);
            if (lockTxt && !hole.equipmentMeetsActive) {
                lockTxt.textContent = `(Cần mặc trang bị Đỏ ${Math.max(1, hole.nextEffStar)}★ trở lên để kích hoạt hiệu lực)`;
            }
        } else if (!hole.opened) {
            ui.show('Panel_locked', !resonating && !notEligible);
            ui.hide('Panel_cost');
            ui.hide('Panel_skill_up');
            ui.show('Panel_max_skill');
            ui.hide('Text_max');
            ui.hide('Text_lock');
            ui.hide('Text_caste_skill');
            ui.hide('Text_next_skill');
            ui.show('Text_casting');
            if (maxBox) maxBox.appendChild(buildSkillCell(hole.skillIcon, hole.baseSkillLevel, true));
            if (lvTxt) lvTxt.textContent = 'Chưa mở khóa';
            if (castTxt) {
                const statTxt = hole.position % 2 === 1 ? '+500 HP, +200 Công, +1% Công' : '+500 HP, +200 Công, +1% HP';
                castTxt.innerHTML = `Mở ô tăng <b style="color:#d97706">${statTxt}</b> & mở nâng cấp <b style="color:#2563eb">${escapeHtml(hole.skillName)}</b>`;
            }

            // Khu chọn phôi 5★ Panel_locked
            const addBg = ui.el('Panel_addbg');
            const heroSlot = ui.el('Panel_heroitem');
            const raceIcon = ui.el('Image_race_type');
            if (raceIcon) setBg(raceIcon, uiTex(RACE_ICONS[hole.requiredRace] || 'common_33.png'));
            setOriginalStars(addBg?.querySelector('[data-n="Panel_star"]'), addBg?.querySelector('[data-n="Panel_star_high"]'), hole.requiredStars || 5);
            if (heroSlot) heroSlot.innerHTML = '';
            if (chosenFodder) {
                if (addBg) addBg.classList.add('hvu-hide');
                if (heroSlot) {
                    const c = itemCell({ icon: chosenFodder.iconUrl, quality: 5, size: 100 });
                    c.style.left = '5px';
                    c.style.top = '5px';
                    heroSlot.appendChild(c);
                    const sb = originalStarBadge(chosenFodder.stars || 5, { width: 82, height: 17 });
                    sb.style.left = '14px';
                    sb.style.bottom = '6px';
                    heroSlot.appendChild(sb);
                }
            } else if (addBg) {
                addBg.classList.remove('hvu-hide');
                const ic = addBg.querySelector('[data-n="Image_icon"]');
                if (ic) {
                    setBg(ic, `${ICON}HeroHead/herohead_0.png`);
                    ic.style.filter = 'grayscale(1)';
                }
            }
            const pickFodder = (ev) => {
                if (ev) ev.stopPropagation();
                openSoulFodderPicker(hole, data.fodderHeroes || [], data.fodderDolls || [], chosenFodder, (picked) => {
                    chosenFodder = picked;
                    render();
                });
            };
            const shardsPanel = ui.el('Panel_shards');
            if (shardsPanel) { shardsPanel.classList.add('hv-click', 'hvu-clickable'); shardsPanel.style.pointerEvents = 'auto'; shardsPanel.onclick = pickFodder; }
            if (addBg) { addBg.classList.add('hv-click', 'hvu-clickable'); addBg.style.pointerEvents = 'auto'; addBg.onclick = pickFodder; }
            if (heroSlot) { heroSlot.classList.add('hv-click', 'hvu-clickable'); heroSlot.style.pointerEvents = 'auto'; heroSlot.onclick = pickFodder; }

            const btnLock = ui.el('Button_lock');
            if (btnLock) {
                btnLock.style.filter = hole.equipmentMeetsOpen ? '' : 'grayscale(.85) brightness(.78)';
                ui.click(btnLock, () => withActionLock(async () => {
                    if (!chosenFodder) {
                        showToast(`Vui lòng chọn 1 tướng ${RACE_NAMES[hole.requiredRace] || ''} 5★ hoặc Búp Bê 5★ trước!`, true);
                        return;
                    }
                    if (!hole.equipmentMeetsOpen) {
                        showToast('Cần mặc trang bị phẩm Đỏ (5★+) tại vị trí này mới mở khóa được Phụ Linh!', true);
                        return;
                    }
                    try {
                        data = await GameApi.openOriginalHeroSoul(
                            instanceId,
                            hole.position,
                            chosenFodder.kind === 'hero' ? chosenFodder.id : null,
                            chosenFodder.kind === 'doll' ? chosenFodder.id : null
                        );
                        chosenFodder = null;
                        playLevelUpSfx(true);
                        fxOverlay?.play(19, 360, 740, { anim: 'animation', scale: 1.1, z: 10 });
                        await refreshState();
                        if (onChanged) await onChanged();
                        showToast(data.message || 'Đã mở khóa Phụ Linh!');
                        render();
                    } catch (err) {
                        showToast(err.message || 'Không mở khóa được Phụ Linh', true);
                    }
                }));
            }
        } else {
            // Đã mở khóa, có thể tăng cấp 0..4 → 1..5
            ui.hide('Panel_locked');
            ui.show('Panel_cost', !resonating && !notEligible);
            ui.show('Panel_skill_up');
            ui.hide('Panel_max_skill');
            ui.hide('Text_max');
            const nextLv = Math.min(hole.maxSkillLevel, hole.baseSkillLevel + hole.soulLevel + 1);
            if (nowBox) nowBox.appendChild(buildSkillCell(hole.skillIcon, hole.effectiveSkillLevel, false));
            if (nxtBox) nxtBox.appendChild(buildSkillCell(hole.skillIcon, nextLv, false));
            if (lvTxt) lvTxt.textContent = hole.soulLevel === 0 ? 'Phụ Linh cấp 0' : `Phụ Linh cấp ${hole.soulLevel}`;
            ui.hide('Text_casting');
            ui.show('Text_caste_skill');
            ui.show('Text_next_skill');
            if (curTxt) curTxt.innerHTML = `Hiệu quả Phụ Linh: <b style="color:#2563eb">${escapeHtml(hole.skillName)}</b> cấp <b style="color:#16a34a">${hole.effectiveSkillLevel}</b>`;
            if (nxtTxt) nxtTxt.innerHTML = `Hiệu quả cấp sau: <b style="color:#2563eb">${escapeHtml(hole.skillName)}</b> tăng đến cấp <b style="color:#d97706">${nextLv}</b>`;

            const needEquipWarning = !hole.equipmentMeetsNext;
            ui.show('Text_lock', needEquipWarning);
            if (lockTxt && needEquipWarning) {
                const qName = QUALITY_NAMES[hole.nextEffQuality] || 'Đỏ';
                lockTxt.textContent = `(Cần mặc trang bị ${qName} ${Math.max(1, hole.nextEffStar)}★ trở lên để nâng cấp)`;
            }
            if (tipsTxt) {
                tipsTxt.classList.toggle('hvu-hide', !needEquipWarning);
                tipsTxt.style.left = '0px';
                tipsTxt.style.width = '400px';
                tipsTxt.style.justifyContent = 'center';
                tipsTxt.style.fontSize = '15px';
                tipsTxt.style.color = '#b91c1c';
                tipsTxt.textContent = !hole.equipped || hole.equipped.quality < 5
                    ? 'Mang trang bị phẩm Đỏ trở lên để Phụ Linh'
                    : `Mang trang bị Đỏ ${Math.max(1, hole.nextEffStar)}★ trở lên để tăng cấp`;
            }

            // Nguyên liệu 1018 (Ma Tinh Phụ Linh) & 1019 (Đá Phụ Linh)
            const costs = hole.nextUpgradeCosts || [];
            const bindCost = (imgName, txtName, entry) => {
                const img = ui.el(imgName);
                const txt = ui.el(txtName);
                if (!entry) return;
                if (img) {
                    setBg(img, itemUrl(entry.icon || entry.itemId));
                    img.title = entry.name;
                }
                if (txt) {
                    txt.textContent = `${fmtCompact(entry.owned)}/${fmtCompact(entry.required)}`;
                    txt.style.fontSize = '17px';
                    txt.style.color = entry.owned >= entry.required ? '#16a34a' : '#dc2626';
                    txt.style.textShadow = '0 1px 2px rgba(0,0,0,.6)';
                }
            };
            bindCost('Image_diamond', 'Text_diamond', costs[0]);
            bindCost('Image_coin', 'Text_coin', costs[1]);

            const btnLv = ui.el('Button_level');
            if (btnLv) {
                btnLv.style.filter = hole.equipmentMeetsNext ? '' : 'grayscale(.85) brightness(.78)';
                ui.click(btnLv, () => withActionLock(async () => {
                    try {
                        const prevLv = hole.effectiveSkillLevel;
                        data = await GameApi.upgradeOriginalHeroSoul(instanceId, hole.position);
                        playLevelUpSfx(true);
                        fxOverlay?.play(41, 360, 740, { anim: 'animation_1', scale: 0.95, z: 10 });
                        await refreshState();
                        if (onChanged) await onChanged();
                        const updatedHole = (data.holes || []).find(h => h.position === hole.position);
                        render();
                        if (updatedHole) openSoulUpCelebration(updatedHole, prevLv);
                    } catch (err) {
                        showToast(err.message || 'Không thể tăng cấp Phụ Linh', true);
                    }
                }));
            }
        }

        // 3. Nút Trùng phụ (Button_reset) & trạng thái Cộng Hưởng / < 10★
        const showReset = hole.opened && !resonating && !notEligible;
        ui.show('Button_reset', showReset);
        if (showReset) {
            ui.click('Button_reset', () => withActionLock(async () => {
                const rc = hole.recastCost || { required: 50, owned: 0 };
                const ok = await openComicConfirmModal({
                    ribbonPrefix: 'Trùng Phụ',
                    ribbonAccent: `Vị trí ${hole.position}`,
                    title: `Trùng phụ ô trang bị ${hole.position}?`,
                    desc: `Tiêu hao ${rc.required} Kim Cương.\nHoàn trả 100% Búp Bê 5★ và toàn bộ Ma Tinh / Đá Phụ Linh đã nâng cấp.`,
                    confirmLabel: 'Xác nhận',
                    confirmTone: 'gold',
                });
                if (!ok) return;
                try {
                    data = await GameApi.recastOriginalHeroSoul(instanceId, hole.position);
                    chosenFodder = null;
                    await refreshState();
                    if (onChanged) await onChanged();
                    showToast(data.message || 'Đã Trùng phụ và hoàn trả 100% nguyên liệu!');
                    render();
                } catch (err) {
                    showToast(err.message || 'Không thể Trùng phụ', true);
                }
            }));
        }

        const resonBox = ui.el('Panel_reson');
        if (resonBox) {
            ui.show(resonBox, resonating || notEligible);
            const rt = resonBox.querySelector('[data-n="Text_reson"]');
            if (rt) {
                rt.style.left = '0px';
                rt.style.width = '400px';
                rt.style.justifyContent = 'center';
                rt.style.fontSize = '18px';
                rt.textContent = resonating
                    ? 'Đang kế thừa Cộng Hưởng, không thể thao tác'
                    : 'Tướng cần đạt tối thiểu 10★ mới mở Phụ Linh';
            }
        }
    };

    render();
    return ui;
}

/** Popup UIEquipSoulTip gốc: xem toàn bộ các cấp kỹ năng Phụ Linh (Lv.4..Lv.8). */
async function openSoulSkillPreview(hole) {
    const ui = await openHvbvScreen('UIEquipSoulTip', { touchClose: true });
    ui.hide('Panel_skill_att');
    ui.hide('Panel_skill_des');
    const list = ui.el('ListView_skill');
    if (!list) return;
    list.innerHTML = '';
    list.style.display = 'flex';
    list.style.flexDirection = 'column';
    list.style.gap = '10px';
    list.style.overflowY = 'auto';
    list.style.overflowX = 'hidden';
    list.style.padding = '6px 4px';

    const rows = hole.skillPreview || [];
    if (!rows.length) {
        const empty = document.createElement('div');
        empty.style.cssText = 'padding:24px;text-align:center;color:#5c3d1e;font:700 18px HVBV-UTM,sans-serif';
        empty.textContent = 'Kỹ năng này không có cấp mở rộng Phụ Linh.';
        list.appendChild(empty);
        return;
    }

    rows.forEach((row) => {
        const card = ui.clone('Panel_skill_att');
        if (!card) return;
        card.root.classList.remove('hvu-hide');
        card.root.style.cssText = 'position:relative;left:auto;bottom:auto;flex:0 0 auto;width:518px;height:160px';
        const sel = card.el('Image_select');
        if (sel) sel.classList.toggle('hvu-hide', hole.soulLevel !== row.soulLevel);
        const lv = card.el('Text_skill_lv');
        if (lv) {
            lv.textContent = `Phụ Linh Lv.${row.soulLevel}`;
            lv.style.fontSize = '17px';
            lv.style.width = '140px';
        }
        const nm = card.el('Text_skill_name');
        if (nm) {
            nm.textContent = `${row.name} (Lv.${row.level})`;
            nm.style.left = '166px';
            nm.style.width = '336px';
            nm.style.fontSize = '18px';
        }
        const skHost = card.el('Panel_skill');
        if (skHost) {
            skHost.innerHTML = '';
            skHost.appendChild(buildSkillCell(row.icon || hole.skillIcon, row.level, false));
        }
        const desList = card.el('ListView_1');
        if (desList) {
            desList.innerHTML = '';
            desList.style.left = '136px';
            desList.style.bottom = '8px';
            desList.style.width = '372px';
            desList.style.height = '104px';
            desList.style.overflowY = 'auto';
            const des = document.createElement('div');
            des.style.cssText = 'padding:4px 8px;color:#3d374f;font:600 16px/1.35 system-ui,sans-serif;white-space:normal';
            des.textContent = row.description || 'Tăng cường uy lực kỹ năng.';
            desList.appendChild(des);
        }
        list.appendChild(card.root);
    });
}

/** Popup UIEquilSoulSelect gốc: chọn 1 Búp Bê 5★ hoặc 1 tướng 5★ đúng hệ làm phôi mở ô Phụ Linh. */
async function openSoulFodderPicker(hole, allHeroes, allDolls, currentPicked, onPick) {
    const ui = await openHvbvScreen('UIEquilSoulSelect', { touchClose: true });
    ui.hide('Panel_shards');
    const reqRace = hole.requiredRace;
    const reqStars = hole.requiredStars || 5;

    const matchingDolls = allDolls
        .filter(d => Number(d.race) === Number(reqRace) && Number(d.star) === reqStars && Number(d.owned) > 0)
        .map(d => ({
            kind: 'doll',
            id: d.itemId,
            name: d.name,
            iconUrl: itemUrl(d.icon || d.itemId),
            stars: d.star,
            race: d.race,
            badge: `×${d.owned}`,
            locked: false,
            deployed: false,
        }));
    const matchingHeroes = allHeroes
        .filter(h => Number(h.race) === Number(reqRace) && Number(h.stars) === reqStars)
        .sort((a, b) => Number(a.locked) - Number(b.locked) || a.level - b.level)
        .map(h => ({
            kind: 'hero',
            id: h.instanceId,
            name: h.name,
            iconUrl: headUrl(h.modelId),
            stars: h.stars,
            race: h.race,
            badge: `Lv.${h.level}`,
            locked: !!h.locked,
            deployed: !!h.deployed,
        }));
    const items = [...matchingDolls, ...matchingHeroes];
    let selected = currentPicked ? items.find(x => x.kind === currentPicked.kind && x.id === currentPicked.id) || null : null;

    const numTxt = ui.el('Text_select_num');
    const list = ui.el('ListView_hero');
    const renderPicker = () => {
        if (numTxt) {
            numTxt.style.left = '54px';
            numTxt.style.width = '540px';
            numTxt.style.fontSize = '19px';
            numTxt.textContent = `Đã chọn: ${selected ? 1 : 0}/1  •  Cần ${RACE_NAMES[reqRace] || ''} ${reqStars}★`;
        }
        if (!list) return;
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexWrap = 'wrap';
        list.style.alignContent = 'flex-start';
        list.style.gap = '12px';
        list.style.padding = '10px';
        list.style.overflowY = 'auto';

        if (!items.length) {
            const empty = document.createElement('div');
            empty.style.cssText = 'width:100%;padding:48px 16px;text-align:center;color:#5c3d1e;font:700 18px HVBV-UTM,sans-serif';
            empty.textContent = `Không có tướng ${RACE_NAMES[reqRace] || ''} ${reqStars}★ hoặc Búp Bê ${reqStars}★ phù hợp.`;
            list.appendChild(empty);
            return;
        }

        items.forEach((it) => {
            const isSel = selected && selected.kind === it.kind && selected.id === it.id;
            const wrap = document.createElement('div');
            wrap.className = 'hvu hv-click';
            wrap.style.cssText = 'position:relative;flex:0 0 100px;width:100px;height:126px;cursor:pointer;pointer-events:auto';
            const c = itemCell({
                icon: it.iconUrl,
                quality: 5,
                lv: it.badge,
                size: 98,
            });
            c.style.left = '1px';
            c.style.top = '0px';
            if (it.locked) c.style.filter = 'grayscale(.85) brightness(.72)';
            if (isSel) c.style.outline = '3px solid #22c55e';
            wrap.appendChild(c);
            const sb = originalStarBadge(it.stars, { width: 78, height: 16 });
            sb.style.left = '11px';
            sb.style.bottom = '30px';
            wrap.appendChild(sb);
            if (isSel) {
                const tick = document.createElement('div');
                tick.style.cssText = 'position:absolute;right:4px;top:4px;width:26px;height:26px;border-radius:50%;background:#16a34a;color:#fff;font:900 16px/26px sans-serif;text-align:center;box-shadow:0 1px 4px #000';
                tick.textContent = '✓';
                wrap.appendChild(tick);
            } else if (it.locked) {
                const lk = document.createElement('div');
                lk.style.cssText = 'position:absolute;right:4px;top:4px;padding:1px 5px;border-radius:6px;background:rgba(0,0,0,.78);color:#fde047;font:700 13px sans-serif';
                lk.textContent = '🔒';
                wrap.appendChild(lk);
            }
            const nm = document.createElement('div');
            nm.style.cssText = 'position:absolute;left:0;bottom:0;width:100px;height:24px;color:#3d2409;font:700 13px/24px HVBV-UTM,sans-serif;text-align:center;white-space:nowrap;overflow:hidden;text-overflow:ellipsis';
            nm.textContent = it.name;
            wrap.appendChild(nm);
            wrap.onclick = (ev) => {
                ev.stopPropagation();
                if (it.locked) {
                    showToast('Tướng đang bị khóa, không thể chọn làm phôi Phụ Linh!', true);
                    return;
                }
                selected = isSel ? null : it;
                renderPicker();
            };
            list.appendChild(wrap);
        });
    };

    ui.text('Text_choose', 'Chọn');
    ui.click('Button_choose', () => {
        ui.close();
        if (onPick) onPick(selected);
    });
    renderPicker();
}

/** Popup UIEquipSoulUp gốc: chúc mừng tăng cấp Phụ Linh thành công. */
async function openSoulUpCelebration(hole, prevSkillLv) {
    const ui = await openHvbvScreen('UIEquipSoulUp', { touchClose: true });
    const equipHost = ui.el('Panel_equip');
    if (equipHost && hole.equipped) {
        const inner = equipHost.querySelector('[data-n="Panel_equip"]') || equipHost;
        inner.innerHTML = '';
        const c = buildEquipCell(hole.equipped, hole.position);
        c.style.left = '5px';
        c.style.top = '5px';
        inner.appendChild(c);
    }
    const lvBadge = ui.el('Text_soul_lv');
    if (lvBadge) {
        lvBadge.textContent = `Phụ Linh Lv.${hole.soulLevel}`;
        lvBadge.style.fontSize = '15px';
        lvBadge.style.width = '88px';
        lvBadge.style.left = '2px';
        lvBadge.style.justifyContent = 'center';
    }
    const skIcon = ui.el('Panel_skill_icon');
    if (skIcon) {
        skIcon.innerHTML = '';
        skIcon.appendChild(buildSkillCell(hole.skillIcon, hole.effectiveSkillLevel, false));
    }
    const skName = ui.el('Text_skill_name');
    if (skName) {
        skName.style.width = '420px';
        skName.style.fontSize = '21px';
        skName.textContent = `${hole.skillName}  Lv.${prevSkillLv} → Lv.${hole.effectiveSkillLevel}`;
    }
    ui.hide('Text_skill_des');
    ui.hide('Text_no_skill');
    const desList = ui.el('ListView_1');
    if (desList) {
        desList.innerHTML = '';
        const row = (hole.skillPreview || []).find(r => r.level === hole.effectiveSkillLevel);
        const des = document.createElement('div');
        des.style.cssText = 'padding:6px 8px;color:#fff7e6;font:600 17px/1.35 system-ui,sans-serif;white-space:normal';
        des.textContent = row?.description || `Kỹ năng ${hole.skillName} đã tăng lên cấp ${hole.effectiveSkillLevel}!`;
        desList.appendChild(des);
    }
}
