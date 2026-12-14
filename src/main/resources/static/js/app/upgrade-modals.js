// Module app/upgrade-modals.js — Modal Thiên phú, nâng cấp trang bị/thần khí, ghép nhanh, chọn đồ cho tướng

import { GameApi } from '../api.js?v=hvbv125';
import { renderArtifactIcon, renderEquipIcon, renderItemIcon, renderTalentIcon } from '../item-icons.js?v=hvbv148';
import { escapeHtml, findHero, fmtCompact, formatEqStats, heroAvatarHtml, refreshState, showToast, state, withActionLock, withPreservedScroll } from './core.js';
import { closeHeroModal } from './hero-modal.js';
import { runAction } from './formation.js';
import { closeItemSelectModal, talentCategoryBg, talentGradeColor, talentRoman } from './pickers.js';
import { closeComicUpgradeModal, openComicUpgradeModal } from './awaken-modals.js';
import { openInventoryModal } from './inventory.js';
import { hasHvbvUi, openHvbvLearnTalent, openHvbvTalentSkillUp } from './hvbv-talent-ui.js';
import { openHvbvSkillShop } from './hvbv-bag-ui.js';


function openEquippedTalentDetailPopup(hero, slot) {
    if (hasHvbvUi()) {
        // Giao diện gốc HVBV: Tăng cấp kỹ năng (UIMyHeroSkillUp)
        openHvbvTalentSkillUp(hero, slot, { simulateQuickUpgradeTarget });
        return;
    }
    const render = () => {
        const latestHero = findHero(hero.id) || hero;
        const latestSlot = (latestHero.talents || []).find(s => s.slotIndex === slot.slotIndex);
        if (!latestSlot || !latestSlot.equipped) {
            closeComicUpgradeModal();
            return;
        }
        const p = state.data?.profile || { gold: 0 };
        const isMax = latestSlot.grade >= latestSlot.maxGrade;
        const haveCopies = latestSlot.availableMergeCopies || 0;
        const needCopies = latestSlot.requiredMergeCopies || 2;
        const goldCost = latestSlot.mergeGoldCost || 0;
        const unequippedBag = (state.data?.talentItems || []).filter(t => !t.equippedHeroId);
        const cascade = isMax
            ? { canUpgrade: false, targetGrade: latestSlot.grade, totalMerges: 0, totalGold: 0 }
            : simulateQuickUpgradeTarget({ id: latestSlot.itemId, talentCode: latestSlot.talentCode, grade: latestSlot.grade, maxGrade: latestSlot.maxGrade }, unequippedBag, p.gold);
        const showCascadeBtn = !isMax && cascade.canUpgrade && (cascade.targetGrade > latestSlot.grade + 1 || !latestSlot.canMerge);

        openComicUpgradeModal({
            ribbonPrefix: 'Tăng cấp',
            ribbonAccent: 'kỹ năng',
            sectionTitle: 'Cấp kỹ năng',
            currentTier: {
                icon: renderTalentIcon(latestSlot.talentCode, latestSlot.grade, 46, 'skill'),
                bg: talentCategoryBg(latestSlot.category, latestSlot.grade),
                borderColor: latestSlot.gradeColor,
                badge: `C.${latestSlot.grade}`,
                title: `${latestSlot.name} ${talentRoman(latestSlot.grade)}`,
                desc: latestSlot.description
            },
            nextTier: !isMax && latestSlot.nextGradeDescription ? {
                icon: renderTalentIcon(latestSlot.talentCode, latestSlot.grade + 1, 46, 'skill'),
                bg: talentCategoryBg(latestSlot.category, latestSlot.grade + 1),
                borderColor: talentGradeColor(latestSlot.grade + 1),
                badge: `C.${latestSlot.grade + 1}`,
                title: `${latestSlot.name} ${talentRoman(latestSlot.grade + 1)}`,
                desc: latestSlot.nextGradeDescription
            } : null,
            matSectionTitle: 'Tăng cấp cần',
            materials: isMax ? [] : [
                {
                    icon: renderTalentIcon(latestSlot.talentCode, latestSlot.grade, 36, 'skill'),
                    bg: talentCategoryBg(latestSlot.category, latestSlot.grade),
                    borderColor: latestSlot.gradeColor,
                    name: `Phôi ${latestSlot.name} ${talentRoman(latestSlot.grade)} (Túi)`,
                    qtyText: `${haveCopies}/${needCopies}`,
                    enough: haveCopies >= needCopies
                },
                {
                    icon: renderItemIcon('GOLD_POUCH', 34),
                    tone: 'gold',
                    name: 'Vàng',
                    qtyText: `${fmtCompact(p.gold)}/${fmtCompact(goldCost)}`,
                    enough: p.gold >= goldCost
                }
            ],
            buttons: [
                {
                    label: 'Tháo kỹ năng',
                    tone: 'green',
                    onClick: () => withActionLock(async () => {
                        try {
                            await GameApi.unequipTalent(latestHero.id, latestSlot.slotIndex);
                            closeComicUpgradeModal();
                            showToast(`Đã tháo [${latestSlot.name}] trả về Túi Đồ!`);
                            await refreshState();
                        } catch (e) { showToast(e.message, true); }
                    })
                },
                {
                    label: 'Đổi',
                    tone: 'blue',
                    onClick: () => {
                        closeComicUpgradeModal();
                        openTalentPickerPopup(latestHero, latestSlot.slotIndex);
                    }
                },
                {
                    label: isMax ? 'Đã tối đa' : (showCascadeBtn ? `⚡ Ghép → ${talentRoman(cascade.targetGrade)}` : 'Tăng cấp'),
                    tone: 'yellow',
                    disabled: isMax || (!latestSlot.canMerge && !cascade.canUpgrade),
                    onClick: () => withActionLock(async () => {
                        try {
                            const res = showCascadeBtn
                                ? await GameApi.quickMergeTalentItem(latestSlot.itemId)
                                : await GameApi.mergeTalentItem(latestSlot.itemId);
                            showToast(res.message);
                            await refreshState();
                            render();
                        } catch (e) { showToast(e.message, true); }
                    })
                }
            ]
        });
    };
    render();
}

// Mảnh Ấn Ký nhận khi tách 1 vật phẩm Thiên Phú (khớp TalentService.getDecomposeShards: giá chip gốc × 3^(cấp-1)).
function talentDecomposeShards(code, grade) {
    const entry = (state.data?.talentCatalog || []).find(c => c.code === code);
    return (entry?.decomposeShards || 2000) * Math.pow(3, Math.max(1, Math.min(4, Number(grade || 1))) - 1);
}

function openBagTalentUpgradeModal(itemId) {
    const openDecompose = (ti, totalInBag) => {
        const p = state.data?.profile || { sigilShards: 0 };
        const per = talentDecomposeShards(ti.talentCode, ti.grade);
        const doDecompose = (count) => withActionLock(async () => {
            try {
                const res = await GameApi.decomposeTalentItems(ti.id, count);
                showToast(res.message);
                await refreshState();
                const nextSame = (state.data?.talentItems || []).find(
                    x => !x.equippedHeroId && x.talentCode === ti.talentCode && x.grade === ti.grade
                );
                if (nextSame) { itemId = nextSame.id; render(); } else { closeComicUpgradeModal(); }
            } catch (e) { showToast(e.message, true); }
        });
        openComicUpgradeModal({
            ribbonPrefix: 'Tách',
            ribbonAccent: 'Thiên Phú',
            sectionTitle: 'Phân giải vật phẩm Thiên Phú thành Mảnh Ấn Ký',
            currentTier: {
                icon: renderTalentIcon(ti.talentCode, ti.grade, 46),
                bg: talentCategoryBg(ti.category, ti.grade),
                borderColor: ti.gradeColor,
                badge: `C.${ti.grade}`,
                title: `${ti.name} ${talentRoman(ti.grade)}`,
                desc: `Trong túi: ${totalInBag} • Mỗi vật phẩm tách được +${fmtCompact(per)} Mảnh Ấn Ký. Vàng đã dùng để ghép không được hoàn lại.`
            },
            nextTier: null,
            matSectionTitle: 'Nhận được',
            materials: [
                {
                    icon: renderItemIcon('SIGIL_SHARD', 34),
                    tone: 'gold',
                    name: 'Mảnh Ấn Ký',
                    qtyText: `+${fmtCompact(per)}/cái (đang có ${fmtCompact(p.sigilShards || 0)})`,
                    enough: true
                }
            ],
            buttons: [
                { label: 'Quay lại', tone: 'green', onClick: () => render() },
                { label: `Tách 1 (+${fmtCompact(per)})`, tone: 'red', onClick: () => doDecompose(1) },
                ...(totalInBag > 1 ? [{
                    label: `Tách hết ×${totalInBag}`,
                    tone: 'yellow',
                    onClick: () => doDecompose(totalInBag)
                }] : [])
            ]
        });
    };

    const render = () => {
        const ti = (state.data?.talentItems || []).find(t => t.id === itemId && !t.equippedHeroId);
        if (!ti) {
            closeComicUpgradeModal();
            return;
        }
        const p = state.data?.profile || { gold: 0 };
        const isMax = ti.grade >= ti.maxGrade;
        const unequippedBag = (state.data?.talentItems || []).filter(t => !t.equippedHeroId);
        const totalInBag = unequippedBag.filter(
            x => x.talentCode === ti.talentCode && x.grade === ti.grade
        ).length;
        const goldCost = ti.mergeGoldCost || 0;
        const cascade = isMax
            ? { canUpgrade: false, targetGrade: ti.grade, totalMerges: 0, totalGold: 0 }
            : simulateQuickUpgradeTarget(ti, unequippedBag, p.gold);
        const sameCodeSim = simulateQuickMergeBag(
            unequippedBag.filter(x => x.talentCode === ti.talentCode),
            p.gold,
            'ALL',
            4
        );
        const canQuickBatch = !isMax && (sameCodeSim.totalMerges >= 1 || cascade.canUpgrade);
        const quickLabel = (cascade.canUpgrade && cascade.targetGrade > ti.grade + 1)
            ? `⚡ Ghép → ${talentRoman(cascade.targetGrade)}`
            : `⚡ Ghép nhanh${sameCodeSim.totalMerges > 1 ? ` (×${sameCodeSim.totalMerges})` : ''}`;

        openComicUpgradeModal({
            ribbonPrefix: 'Tăng cấp',
            ribbonAccent: 'Thiên Phú',
            sectionTitle: 'Ghép 3 vật phẩm cùng cấp',
            currentTier: {
                icon: renderTalentIcon(ti.talentCode, ti.grade, 46),
                bg: talentCategoryBg(ti.category, ti.grade),
                borderColor: ti.gradeColor,
                badge: `C.${ti.grade}`,
                title: `${ti.name} ${talentRoman(ti.grade)}`,
                desc: ti.description
            },
            nextTier: !isMax && ti.nextGradeDescription ? {
                icon: renderTalentIcon(ti.talentCode, ti.grade + 1, 46),
                bg: talentCategoryBg(ti.category, ti.grade + 1),
                borderColor: talentGradeColor(ti.grade + 1),
                badge: `C.${ti.grade + 1}`,
                title: `${ti.name} ${talentRoman(ti.grade + 1)}`,
                desc: ti.nextGradeDescription
            } : null,
            matSectionTitle: 'Tăng cấp cần',
            materials: isMax ? [] : [
                {
                    icon: renderTalentIcon(ti.talentCode, ti.grade, 36),
                    bg: talentCategoryBg(ti.category, ti.grade),
                    borderColor: ti.gradeColor,
                    name: `Phù ${ti.name} ${talentRoman(ti.grade)}`,
                    qtyText: `${totalInBag}/3`,
                    enough: totalInBag >= 3
                },
                {
                    icon: renderItemIcon('GOLD_POUCH', 34),
                    tone: 'gold',
                    name: 'Vàng',
                    qtyText: `${fmtCompact(p.gold)}/${fmtCompact(goldCost)}`,
                    enough: p.gold >= goldCost
                }
            ],
            buttons: [
                {
                    label: 'Đóng',
                    tone: 'green',
                    onClick: closeComicUpgradeModal
                },
                {
                    label: 'Tách',
                    tone: 'red',
                    onClick: () => openDecompose(ti, totalInBag)
                },
                ...(canQuickBatch ? [{
                    label: quickLabel,
                    tone: 'blue',
                    onClick: () => withActionLock(async () => {
                        try {
                            const res = (cascade.canUpgrade && !ti.canMerge)
                                ? await GameApi.quickMergeTalentItem(ti.id)
                                : await GameApi.mergeAllTalents({ talentCode: ti.talentCode, maxTargetGrade: 4 });
                            showToast(res.message);
                            await refreshState();
                            render();
                        } catch (e) { showToast(e.message, true); }
                    })
                }] : []),
                {
                    label: isMax ? 'Đã tối đa' : 'Tăng cấp',
                    tone: 'yellow',
                    disabled: isMax || !ti.canMerge,
                    onClick: () => withActionLock(async () => {
                        try {
                            const res = await GameApi.mergeTalentItem(ti.id);
                            showToast(res.message);
                            await refreshState();
                            render();
                        } catch (e) { showToast(e.message, true); }
                    })
                }
            ]
        });
    };
    render();
}

function openEquipmentUpgradeModal(equipId, ownerHero = null) {
    const GRADE_NEXT = {
        GREEN: { code: 'BLUE', name: 'Lam', color: '#38bdf8', mult: 1.5 },
        BLUE: { code: 'PURPLE', name: 'Tím', color: '#c084fc', mult: 2.2 },
        PURPLE: { code: 'ORANGE', name: 'Cam', color: '#f97316', mult: 3.1 },
        ORANGE: { code: 'RED', name: 'Đỏ', color: '#ef4444', mult: 4.2 },
        RED: null
    };

    const render = () => {
        const eq = (state.data?.equipments || []).find(e => e.id === equipId);
        if (!eq) {
            closeComicUpgradeModal();
            return;
        }
        const p = state.data?.profile || { gold: 0 };
        const hero = eq.equippedHeroId ? findHero(eq.equippedHeroId) : ownerHero;
        const atMaxEnhance = eq.enhanceLevel >= eq.maxEnhanceLevel;
        const nextGradeInfo = GRADE_NEXT[eq.grade] || null;
        const canEnhance = !atMaxEnhance && p.gold >= eq.enhanceGoldCost;

        const nextStatPreview = !atMaxEnhance
            ? `Cường hóa lên +${eq.enhanceLevel + 1}: tăng ~10% chỉ số gốc trang bị (${eq.setName}).`
            : (nextGradeInfo
                ? `Rèn lên phẩm [${nextGradeInfo.name}]: tăng mạnh chỉ số & mở rộng giới hạn cường hóa!`
                : 'Trang bị đã đạt cường hóa và phẩm chất tối đa!');

        const unequippedSameGrade = (state.data?.equipments || []).filter(
            x => !x.equippedHeroId && x.id !== eq.id && x.grade === eq.grade
        ).length;

        const materials = [];
        if (!atMaxEnhance) {
            materials.push({
                icon: renderItemIcon('GOLD_POUCH', 34),
                tone: 'gold',
                name: 'Vàng cường hóa',
                qtyText: `${fmtCompact(p.gold)}/${fmtCompact(eq.enhanceGoldCost)}`,
                enough: p.gold >= eq.enhanceGoldCost
            });
        }
        if (nextGradeInfo) {
            materials.push({
                icon: renderEquipIcon(eq.slotType, eq.setType, eq.grade, 34),
                tone: 'blue',
                name: `Phôi [${eq.gradeName}] rèn`,
                qtyText: `${unequippedSameGrade}/2`,
                enough: unequippedSameGrade >= 2
            });
            if (atMaxEnhance) {
                materials.push({
                    icon: renderItemIcon('GOLD_POUCH', 34),
                    tone: 'gold',
                    name: 'Vàng rèn phẩm',
                    qtyText: `${fmtCompact(p.gold)}/${fmtCompact(eq.forgeGoldCost)}`,
                    enough: p.gold >= eq.forgeGoldCost
                });
            }
        }

        const buttons = [];
        if (hero && eq.equippedHeroId === hero.id) {
            buttons.push({
                label: 'Tháo trang bị',
                tone: 'green',
                onClick: () => withActionLock(async () => {
                    try {
                        await GameApi.unequipGear(eq.id);
                        closeComicUpgradeModal();
                        showToast(`Đã tháo ${eq.slotName} trả về Túi Đồ!`);
                        await refreshState();
                    } catch (e) { showToast(e.message, true); }
                })
            });
            buttons.push({
                label: 'Đổi',
                tone: 'blue',
                onClick: () => {
                    closeComicUpgradeModal();
                    openHeroGearPickerPopup(hero, eq.slotType);
                }
            });
        } else {
            buttons.push({
                label: 'Đóng',
                tone: 'blue',
                onClick: closeComicUpgradeModal
            });
            buttons.push({
                label: 'Mặc lên tướng',
                tone: 'green',
                onClick: () => {
                    closeComicUpgradeModal();
                    openEquipHeroPickerPopup(eq);
                }
            });
        }

        if (!atMaxEnhance) {
            buttons.push({
                label: 'Tăng cấp +1',
                tone: 'yellow',
                disabled: !canEnhance,
                onClick: () => withActionLock(async () => {
                    try {
                        await GameApi.enhanceGear(eq.id, 1);
                        showToast(`Cường hóa ${eq.slotName} lên +${eq.enhanceLevel + 1}!`);
                        await refreshState();
                        render();
                    } catch (e) { showToast(e.message, true); }
                })
            });
        } else if (nextGradeInfo) {
            buttons.push({
                label: `Rèn [${nextGradeInfo.name}]`,
                tone: 'yellow',
                disabled: !eq.canForge,
                onClick: () => withActionLock(async () => {
                    try {
                        await GameApi.forgeGear(eq.id);
                        showToast(`Rèn thành công ${eq.slotName} lên phẩm [${nextGradeInfo.name}]!`);
                        await refreshState();
                        render();
                    } catch (e) { showToast(e.message, true); }
                })
            });
        } else {
            buttons.push({ label: 'Đã tối đa', tone: 'yellow', disabled: true });
        }

        openComicUpgradeModal({
            ribbonPrefix: atMaxEnhance && nextGradeInfo ? 'Rèn' : 'Cường hóa',
            ribbonAccent: atMaxEnhance && nextGradeInfo ? 'phẩm chất' : 'trang bị',
            sectionTitle: 'Cấp trang bị',
            currentTier: {
                icon: renderEquipIcon(eq.slotType, eq.setType, eq.grade, 46),
                bg: `radial-gradient(circle at 50% 42%, #ffffff 0%, ${eq.gradeColor} 65%, #1e1b2e 100%)`,
                borderColor: eq.gradeColor,
                badge: `+${eq.enhanceLevel}`,
                title: `${eq.slotName} [${eq.gradeName}] +${eq.enhanceLevel}/${eq.maxEnhanceLevel}`,
                desc: formatEqStats(eq),
                sub: `Bộ: ${eq.setName}${hero && eq.equippedHeroId ? ` • Đang mặc: ${hero.name}` : ' • Trong Túi Đồ'}`
            },
            nextTier: (!atMaxEnhance || nextGradeInfo) ? {
                icon: renderEquipIcon(eq.slotType, eq.setType, atMaxEnhance && nextGradeInfo ? nextGradeInfo.code : eq.grade, 46),
                bg: `radial-gradient(circle at 50% 42%, #ffffff 0%, ${atMaxEnhance && nextGradeInfo ? nextGradeInfo.color : eq.gradeColor} 65%, #1e1b2e 100%)`,
                borderColor: atMaxEnhance && nextGradeInfo ? nextGradeInfo.color : eq.gradeColor,
                badge: atMaxEnhance && nextGradeInfo ? nextGradeInfo.name : `+${eq.enhanceLevel + 1}`,
                title: atMaxEnhance && nextGradeInfo
                    ? `${eq.slotName} [${nextGradeInfo.name}] +${eq.enhanceLevel}`
                    : `${eq.slotName} [${eq.gradeName}] +${eq.enhanceLevel + 1}/${eq.maxEnhanceLevel}`,
                desc: nextStatPreview
            } : null,
            matSectionTitle: 'Tăng cấp cần',
            materials,
            buttons
        });
    };
    render();
}

function openFormationArtifactPickerModal() {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    if (!modal || !titleEl || !body) return;

    const render = () => withPreservedScroll(body, () => {
        const list = state.data?.artifacts || [];
        titleEl.textContent = 'Chọn Thần Khí Đội Hình';
        body.innerHTML = `
            <div class="hv-talent-replace-note" style="margin-bottom:8px;">
                Thần Khí là <strong>trang bị chung của toàn đội</strong>, tự động triển khai <strong>sau mỗi 3 hiệp</strong> trong trận đấu.
            </div>
            <div class="hv-talent-slot-list" style="margin-bottom:8px;">
                ${list.map(a => `
                    <div class="hv-talent-detail-box" style="border-left-color:${a.equipped ? '#16a34a' : a.colorHex};padding:8px 9px;${a.equipped ? 'background:#f0fdf4;' : ''}">
                        <div class="row-between" style="gap:8px;align-items:center;margin-bottom:4px;">
                            <div style="display:flex;align-items:center;gap:8px;min-width:0;">
                                <div class="hv-art-ico-badge" style="border-color:${a.colorHex};width:40px;height:40px;flex-shrink:0;">${renderArtifactIcon(a.code, 34)}</div>
                                <div style="min-width:0;">
                                    <strong class="hv-comic-title" style="font-size:12.5px;color:${a.colorHex};">${escapeHtml(a.name)}</strong>
                                    <div class="hv-comic-muted" style="font-size:10.5px;">${escapeHtml(a.title)} • ${a.unlocked ? `Cấp ${a.level}/${a.maxLevel}` : 'Chưa mở khóa'}</div>
                                </div>
                            </div>
                            ${a.equipped
                                ? `<span class="tag-pill hv-art-eq-pill" style="margin:0;white-space:nowrap;">✓ Đang dùng</span>`
                                : (a.unlocked
                                    ? `<button type="button" class="btn btn-gold btn-xs btn-form-pick-art" data-artcode="${a.code}">⚔️ Trang bị</button>`
                                    : `<button type="button" class="btn btn-primary btn-xs btn-form-unlock-art" data-artcode="${a.code}">🔓 ${fmtCompact(a.unlockGems)}💎</button>`)}
                        </div>
                        <div class="hv-comic-accent" style="font-size:11px;line-height:1.35;">${escapeHtml(a.description)}</div>
                        <div class="hv-comic-muted" style="font-size:10.5px;margin-top:2px;">✨ ${escapeHtml(a.passiveDesc)}</div>
                    </div>
                `).join('')}
            </div>
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCloseFormArtPick" style="flex:1;">Đóng</button>
            </div>
        `;

        body.querySelectorAll('.btn-form-pick-art').forEach(btn => {
            btn.onclick = () => withActionLock(async () => {
                const code = btn.dataset.artcode;
                const art = list.find(x => x.code === code);
                try {
                    await GameApi.equipArtifact(code);
                    closeItemSelectModal();
                    showToast(`Đã trang bị Thần Khí [${art?.name || code}] cho đội hình!`);
                    await refreshState();
                } catch (e) { showToast(e.message, true); }
            });
        });

        body.querySelectorAll('.btn-form-unlock-art').forEach(btn => {
            btn.onclick = () => withActionLock(async () => {
                const code = btn.dataset.artcode;
                const art = list.find(x => x.code === code);
                try {
                    await GameApi.unlockArtifact(code);
                    showToast(`Đã mở khóa Thần Khí [${art?.name || code}]!`);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        });

        const btnClose = document.getElementById('btnCloseFormArtPick');
        if (btnClose) btnClose.onclick = closeItemSelectModal;
    }, ['.hv-talent-slot-list']);

    render();
    modal.style.display = 'flex';
}

function openArtifactUpgradeModal(artifactCode) {
    const render = () => {
        const a = (state.data?.artifacts || []).find(x => x.code === artifactCode);
        if (!a || !a.unlocked) {
            closeComicUpgradeModal();
            return;
        }
        const p = state.data?.profile || { gold: 0, breakthroughStones: 0 };
        const isMax = a.level >= a.maxLevel;
        const canUp = !isMax && p.gold >= a.upgradeGoldCost && p.breakthroughStones >= a.upgradeStoneCost;

        openComicUpgradeModal({
            ribbonPrefix: 'Nâng cấp',
            ribbonAccent: 'Thần Khí',
            sectionTitle: 'Cấp Thần Khí',
            currentTier: {
                icon: renderArtifactIcon(a.code, 46),
                bg: `radial-gradient(circle at 50% 42%, #fffbeb 0%, ${a.colorHex} 60%, #1e1b2e 100%)`,
                borderColor: a.colorHex,
                badge: `Lv.${a.level}`,
                title: `${a.name} • Cấp ${a.level}/${a.maxLevel}`,
                desc: a.passiveDesc,
                sub: a.description
            },
            nextTier: !isMax ? {
                icon: renderArtifactIcon(a.code, 46),
                bg: `radial-gradient(circle at 50% 42%, #fffbeb 0%, ${a.colorHex} 60%, #0f172a 100%)`,
                borderColor: '#facc15',
                badge: `Lv.${a.level + 1}`,
                title: `${a.name} • Cấp ${a.level + 1}/${a.maxLevel}`,
                desc: `Tăng thêm +8% hiệu quả kỹ năng & chỉ số bị động toàn đội hình!`
            } : null,
            matSectionTitle: 'Tăng cấp cần',
            materials: isMax ? [] : [
                {
                    icon: renderItemIcon('STONES', 34),
                    tone: 'purple',
                    name: 'Đá Tiến Bậc',
                    qtyText: `${fmtCompact(p.breakthroughStones)}/${fmtCompact(a.upgradeStoneCost)}`,
                    enough: p.breakthroughStones >= a.upgradeStoneCost
                },
                {
                    icon: renderItemIcon('GOLD_POUCH', 34),
                    tone: 'gold',
                    name: 'Vàng',
                    qtyText: `${fmtCompact(p.gold)}/${fmtCompact(a.upgradeGoldCost)}`,
                    enough: p.gold >= a.upgradeGoldCost
                }
            ],
            buttons: [
                {
                    label: 'Đóng',
                    tone: 'green',
                    onClick: closeComicUpgradeModal
                },
                {
                    label: isMax ? 'Đã tối đa' : 'Tăng cấp',
                    tone: 'yellow',
                    disabled: !canUp,
                    onClick: () => withActionLock(async () => {
                        try {
                            await GameApi.upgradeArtifact(a.code);
                            showToast(`Đã nâng cấp ${a.name} lên Lv.${a.level + 1}!`);
                            await refreshState();
                            render();
                        } catch (e) { showToast(e.message, true); }
                    })
                }
            ]
        });
    };
    render();
}

function openViewHeroTalentsPopup(hero) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    let viewTab = 'active';
    let catalogCat = 'ALL';

    const render = () => {
        const latestHero = findHero(hero.id) || hero;
        const slots = latestHero.talents || [];
        const equipped = slots.filter(s => s.equipped);
        const allItems = state.data?.talentItems || [];
        const unequipped = allItems.filter(ti => !ti.equippedHeroId);
        const canMergeAll = unequipped.some(ti => ti.canMerge);
        const catalog = state.data?.talentCatalog || [];
        const filteredCat = catalogCat === 'ALL' ? catalog : catalog.filter(t => t.category === catalogCat);
        const gradeTags = ['I', 'II', 'III', 'IV'];

        titleEl.textContent = `Tổng Quan Thiên Phú • ${latestHero.name}`;
        body.innerHTML = `
            <div class="hv-talent-picker-top" style="margin-bottom:8px;">
                <div class="hv-talent-cat-filters">
                    <button type="button" class="hv-tcat-btn${viewTab === 'active' ? ' active' : ''}" data-vtab="active">💠 Đang gắn (${equipped.length}/3)</button>
                    <button type="button" class="hv-tcat-btn${viewTab === 'codex' ? ' active' : ''}" data-vtab="codex">📖 ${catalog.length} Thiên Phú</button>
                </div>
                <span class="hv-comic-muted" style="font-size:10.5px;font-weight:800;">Túi: <strong>${unequipped.length}</strong></span>
            </div>
            ${viewTab === 'active' ? `
                <div class="hv-talent-slot-list" style="margin-bottom:10px;">
                    ${slots.map(s => {
                        if (!s.unlocked) {
                            return `
                                <div class="hv-talent-detail-box" style="border-left-color:#94a3b8;padding:7px 9px;opacity:0.85;">
                                    <div class="row-between" style="gap:6px;">
                                        <strong class="hv-comic-muted" style="font-size:12px;">🔒 ${escapeHtml(s.slotLabel)}</strong>
                                        <span class="hv-comic-muted" style="font-size:10.5px;font-weight:800;">Mở khóa ở ${s.requiredStars}★</span>
                                    </div>
                                </div>
                            `;
                        }
                        if (!s.equipped) {
                            return `
                                <div class="hv-talent-detail-box" style="border-left-color:#f59e0b;padding:7px 9px;">
                                    <div class="row-between" style="gap:6px;">
                                        <div>
                                            <strong class="hv-comic-title" style="font-size:12px;">➕ ${escapeHtml(s.slotLabel)} • Đang trống</strong>
                                            <div class="hv-comic-muted" style="font-size:10.5px;">Đã mở khóa — gắn Thiên Phú từ túi để kích hoạt.</div>
                                        </div>
                                        <button type="button" class="btn btn-gold btn-xs btn-view-equip-slot" data-slot="${s.slotIndex}">Gắn ngay</button>
                                    </div>
                                </div>
                            `;
                        }
                        return `
                            <div class="hv-talent-detail-box" style="border-left-color:${s.gradeColor};padding:7px 9px;">
                                <div class="row-between" style="gap:6px;margin-bottom:2px;">
                                    <strong class="hv-comic-title hv-inline-ico-title" style="font-size:12.5px;">${renderTalentIcon(s.talentCode, s.grade, 22, 'skill')} ${escapeHtml(s.name)} ${talentRoman(s.grade)} (${escapeHtml(s.gradeLabel)})</strong>
                                    <button type="button" class="btn btn-primary btn-xs btn-view-manage-slot" data-slot="${s.slotIndex}">${s.canMerge ? '⬆️ Nâng cấp' : 'Chi tiết'}</button>
                                </div>
                                <div class="hv-comic-accent" style="font-size:11.5px;">${escapeHtml(s.description)}</div>
                            </div>
                        `;
                    }).join('')}
                </div>
            ` : `
                <div class="hv-talent-cat-filters" style="margin-bottom:8px;">
                    <button type="button" class="hv-tcat-btn${catalogCat === 'ALL' ? ' active' : ''}" data-ccat="ALL">Tất cả (${catalog.length})</button>
                    <button type="button" class="hv-tcat-btn${catalogCat === 'OFFENSE' ? ' active' : ''}" data-ccat="OFFENSE">⚔️ Công</button>
                    <button type="button" class="hv-tcat-btn${catalogCat === 'DEFENSE' ? ' active' : ''}" data-ccat="DEFENSE">🛡️ Thủ</button>
                    <button type="button" class="hv-tcat-btn${catalogCat === 'UTILITY' ? ' active' : ''}" data-ccat="UTILITY">✨ Bổ Trợ</button>
                </div>
                <div class="hv-talent-slot-list" style="max-height:290px;overflow-y:auto;margin-bottom:10px;padding-right:2px;">
                    ${filteredCat.map(t => {
                        const bagCnt = unequipped.filter(ti => ti.talentCode === t.code).length;
                        const eqCnt = allItems.filter(ti => ti.equippedHeroId && ti.talentCode === t.code).length;
                        return `
                            <div class="hv-talent-detail-box" style="border-left-color:${t.categoryColor};padding:7px 9px;">
                                <div class="row-between" style="gap:6px;margin-bottom:3px;">
                                    <strong class="hv-comic-title hv-inline-ico-title" style="font-size:12px;">${renderTalentIcon(t.code, 1, 20, 'skill')} ${escapeHtml(t.name)} <span class="hv-comic-muted" style="font-weight:700;">(${escapeHtml(t.categoryName)})</span></strong>
                                    <span class="hv-comic-muted" style="font-size:10px;font-weight:800;">Túi: ${bagCnt}${eqCnt > 0 ? ` • Đang gắn: ${eqCnt}` : ''}</span>
                                </div>
                                <div class="hv-talent-tier-list">
                                    ${(t.gradeDescriptions || []).map((desc, idx) => `
                                        <div class="hv-talent-tier-line">
                                            <span class="hv-talent-tier-tag" style="color:${talentGradeColor(idx + 1)};border-color:${talentGradeColor(idx + 1)};">C.${gradeTags[idx]}</span>
                                            <span>${escapeHtml(desc)}</span>
                                        </div>
                                    `).join('')}
                                </div>
                            </div>
                        `;
                    }).join('')}
                </div>
            `}
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCloseViewTalents">Đóng</button>
                <button type="button" class="btn btn-primary btn-sm" id="btnViewGoBagTalents">🎒 Kho Thiên Phú</button>
                <button type="button" class="btn btn-gold btn-sm" id="btnViewMergeAllTalents" ${canMergeAll ? '' : 'disabled'}>⚡ Ghép Nhanh 3→1</button>
            </div>
        `;

        body.querySelectorAll('[data-vtab]').forEach(b => {
            b.onclick = () => { viewTab = b.dataset.vtab || 'active'; render(); };
        });
        body.querySelectorAll('[data-ccat]').forEach(b => {
            b.onclick = () => { catalogCat = b.dataset.ccat || 'ALL'; render(); };
        });
        body.querySelectorAll('.btn-view-equip-slot').forEach(b => {
            b.onclick = () => openTalentPickerPopup(latestHero, Number(b.dataset.slot));
        });
        body.querySelectorAll('.btn-view-manage-slot').forEach(b => {
            b.onclick = () => {
                const sIdx = Number(b.dataset.slot);
                const slot = (latestHero.talents || []).find(x => x.slotIndex === sIdx);
                if (slot && slot.equipped) {
                    closeItemSelectModal();
                    openEquippedTalentDetailPopup(latestHero, slot);
                }
            };
        });
        document.getElementById('btnCloseViewTalents').onclick = closeItemSelectModal;
        document.getElementById('btnViewGoBagTalents').onclick = () => {
            closeItemSelectModal();
            closeHeroModal();
            openInventoryModal('talents');
        };
        const btnMerge = document.getElementById('btnViewMergeAllTalents');
        if (btnMerge) {
            btnMerge.onclick = () => openQuickMergeTalentModal('ALL', () => openViewHeroTalentsPopup(latestHero));
        }
    };
    render();
    modal.style.display = 'flex';
}

const TALENT_MERGE_GOLD = [0, 3000, 8000, 20000];

function simulateQuickUpgradeTarget(target, unequippedItems, gold) {
    const startGrade = Number(target?.grade || 1);
    const maxGrade = Number(target?.maxGrade || 4);
    if (!target || startGrade >= maxGrade) {
        return { canUpgrade: false, targetGrade: startGrade, totalMerges: 0, totalGold: 0 };
    }
    const counts = { 1: 0, 2: 0, 3: 0, 4: 0 };
    for (const ti of (unequippedItems || [])) {
        if (ti.talentCode === target.talentCode && ti.id !== target.id) {
            const g = Math.max(1, Math.min(4, Number(ti.grade || 1)));
            counts[g]++;
        }
    }
    let goldLeft = Number(gold || 0);
    let curGrade = startGrade;
    let totalMerges = 0;
    let totalGold = 0;

    const takeOrSynth = (g, cMap, gRef, mRef) => {
        if (cMap[g] > 0) {
            cMap[g]--;
            return true;
        }
        if (g <= 1) return false;
        const cost = TALENT_MERGE_GOLD[g - 1] || 0;
        if (gRef.v < cost) return false;
        gRef.v -= cost;
        mRef.v += 1;
        for (let i = 0; i < 3; i++) {
            if (!takeOrSynth(g - 1, cMap, gRef, mRef)) return false;
        }
        return true;
    };

    while (curGrade < maxGrade) {
        const directCost = TALENT_MERGE_GOLD[curGrade] || 0;
        if (goldLeft < directCost) break;
        const trialCounts = { ...counts };
        const trialGold = { v: goldLeft - directCost };
        const trialSub = { v: 0 };
        if (takeOrSynth(curGrade, trialCounts, trialGold, trialSub)
            && takeOrSynth(curGrade, trialCounts, trialGold, trialSub)) {
            Object.assign(counts, trialCounts);
            totalGold += (goldLeft - trialGold.v);
            goldLeft = trialGold.v;
            totalMerges += 1 + trialSub.v;
            curGrade++;
        } else {
            break;
        }
    }
    return { canUpgrade: curGrade > startGrade, targetGrade: curGrade, totalMerges, totalGold };
}

function simulateQuickMergeBag(unequippedItems, gold, category = 'ALL', maxTargetGrade = 4) {
    const cap = Math.max(2, Math.min(4, Number(maxTargetGrade || 4)));
    const catalog = state.data?.talentCatalog || [];
    const byCode = new Map();
    for (const ti of (unequippedItems || [])) {
        if (category !== 'ALL' && ti.category !== category) continue;
        if (!byCode.has(ti.talentCode)) {
            byCode.set(ti.talentCode, { sample: ti, counts: { 1: 0, 2: 0, 3: 0, 4: 0 } });
        }
        const g = Math.max(1, Math.min(4, Number(ti.grade || 1)));
        byCode.get(ti.talentCode).counts[g]++;
    }

    let goldLeft = Number(gold || 0);
    let totalMerges = 0;
    let totalGold = 0;
    const producedMap = new Map();

    const orderedCodes = catalog.length > 0
        ? catalog.map(c => c.code).filter(c => byCode.has(c))
        : Array.from(byCode.keys());

    for (let g = 1; g < cap; g++) {
        const cost = TALENT_MERGE_GOLD[g] || 0;
        for (const code of orderedCodes) {
            const entry = byCode.get(code);
            if (!entry) continue;
            while (entry.counts[g] >= 3 && goldLeft >= cost) {
                entry.counts[g] -= 3;
                entry.counts[g + 1] += 1;
                goldLeft -= cost;
                totalGold += cost;
                totalMerges++;
                const pKey = `${code}_${g + 1}`;
                const cur = producedMap.get(pKey) || {
                    talentCode: code,
                    name: entry.sample.name,
                    icon: entry.sample.icon,
                    category: entry.sample.category,
                    grade: g + 1,
                    gradeColor: talentGradeColor(g + 1),
                    count: 0
                };
                cur.count++;
                producedMap.set(pKey, cur);
            }
        }
    }

    // Net outputs (subtract intermediate items consumed by subsequent cascade steps)
    const results = Array.from(producedMap.values()).sort((a, b) =>
        (b.grade - a.grade) || a.name.localeCompare(b.name)
    );
    return { totalMerges, totalGold, results };
}

function openQuickMergeTalentModal(initialCat = 'ALL', onDone = null) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');

    let activeCat = initialCat || 'ALL';
    let maxTargetGrade = 4;

    const render = () => {
        const p = state.data?.profile || { gold: 0 };
        const unequipped = (state.data?.talentItems || []).filter(ti => !ti.equippedHeroId);
        const sim = simulateQuickMergeBag(unequipped, p.gold, activeCat, maxTargetGrade);
        titleEl.textContent = '⚡ Ghép Nhanh Thiên Phú (3→1)';

        body.innerHTML = `
            <div class="hv-talent-picker-top" style="margin-bottom:6px;">
                <div class="hv-talent-cat-filters">
                    <button type="button" class="hv-tcat-btn${activeCat === 'ALL' ? ' active' : ''}" data-qmcat="ALL">Tất cả</button>
                    <button type="button" class="hv-tcat-btn${activeCat === 'OFFENSE' ? ' active' : ''}" data-qmcat="OFFENSE">⚔️ Công</button>
                    <button type="button" class="hv-tcat-btn${activeCat === 'DEFENSE' ? ' active' : ''}" data-qmcat="DEFENSE">🛡️ Thủ</button>
                    <button type="button" class="hv-tcat-btn${activeCat === 'UTILITY' ? ' active' : ''}" data-qmcat="UTILITY">✨ Bổ Trợ</button>
                </div>
                <span class="hv-talent-bal-pill" title="Vàng hiện có">🪙 <strong>${fmtCompact(p.gold || 0)}</strong></span>
            </div>
            <div class="hv-qm-grade-row">
                <span class="hv-comic-muted" style="font-size:10.5px;font-weight:800;">Ghép tối đa tới:</span>
                <div class="hv-talent-cat-filters">
                    <button type="button" class="hv-tcat-btn${maxTargetGrade === 2 ? ' active' : ''}" data-qmgrade="2">Cấp II</button>
                    <button type="button" class="hv-tcat-btn${maxTargetGrade === 3 ? ' active' : ''}" data-qmgrade="3">Cấp III</button>
                    <button type="button" class="hv-tcat-btn${maxTargetGrade === 4 ? ' active' : ''}" data-qmgrade="4">Cấp IV (Siêu)</button>
                </div>
            </div>
            <div class="hv-talent-detail-box" style="border-left-color:#eab308;margin-bottom:8px;">
                <div class="row-between" style="gap:6px;margin-bottom:4px;">
                    <strong class="hv-comic-title" style="font-size:12px;">📦 Dự kiến kết quả ghép dây chuyền</strong>
                    <span class="hv-comic-next" style="font-size:10.5px;"><strong>${sim.totalMerges}</strong> lượt • <strong>${fmtCompact(sim.totalGold)}🪙</strong></span>
                </div>
                ${sim.totalMerges === 0
                    ? `<div class="hv-comic-muted" style="font-size:11px;padding:10px 2px;text-align:center;">Chưa có bộ 3 Thiên Phú chưa trang bị nào phù hợp để ghép trong phạm vi đã chọn.</div>`
                    : `<div class="hv-talent-grid" style="max-height:200px;margin-bottom:4px;">
                        ${sim.results.map(r => `
                            <div class="hv-talent-tile" style="--tcat-col:${r.gradeColor};cursor:default;">
                                <span class="hv-talent-tile-grade" style="background:${r.gradeColor};">${talentRoman(r.grade)}</span>
                                <span class="hv-talent-tile-qty">+${r.count}</span>
                                <span class="hv-talent-tile-ico">${renderTalentIcon(r.talentCode, r.grade, 38)}</span>
                                <span class="hv-talent-tile-name">${escapeHtml(r.name)}</span>
                            </div>
                        `).join('')}
                    </div>`
                }
                <div class="hv-comic-muted" style="font-size:10px;">Chỉ ghép vật phẩm chưa trang bị trong túi • Tự động ghép dây chuyền 3→1 theo cấp đã chọn.</div>
            </div>
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCancelQuickMerge">${typeof onDone === 'function' ? '← Quay lại' : 'Đóng'}</button>
                <button type="button" class="btn btn-gold btn-sm" id="btnExecQuickMerge" ${sim.totalMerges > 0 ? '' : 'disabled'}>
                    ⚡ Ghép Nhanh (${sim.totalMerges} lượt)
                </button>
            </div>
        `;

        body.querySelectorAll('[data-qmcat]').forEach(b => {
            b.onclick = () => { activeCat = b.dataset.qmcat || 'ALL'; render(); };
        });
        body.querySelectorAll('[data-qmgrade]').forEach(b => {
            b.onclick = () => { maxTargetGrade = Number(b.dataset.qmgrade || 4); render(); };
        });
        const btnCancel = document.getElementById('btnCancelQuickMerge');
        if (btnCancel) btnCancel.onclick = () => {
            if (typeof onDone === 'function') onDone();
            else closeItemSelectModal();
        };
        const btnExec = document.getElementById('btnExecQuickMerge');
        if (btnExec && sim.totalMerges > 0) {
            btnExec.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.mergeAllTalents({
                        category: activeCat,
                        maxTargetGrade
                    });
                    showToast(res.message);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        }
    };

    render();
    modal.style.display = 'flex';
}

function groupTalentItems(items) {
    const map = new Map();
    for (const ti of items) {
        const key = `${ti.talentCode}_${ti.grade}_${ti.equippedHeroId || 0}`;
        let grp = map.get(key);
        if (!grp) {
            grp = { key, sample: ti, count: 0, ids: [] };
            map.set(key, grp);
        }
        grp.count++;
        grp.ids.push(ti.id);
    }
    return Array.from(map.values()).sort((a, b) =>
        (b.sample.grade - a.sample.grade)
        || ((a.sample.equippedHeroId ? 1 : 0) - (b.sample.equippedHeroId ? 1 : 0))
        || a.sample.name.localeCompare(b.sample.name)
    );
}

function openTalentPickerPopup(hero, slotIndex) {
    if (hasHvbvUi()) {
        // Giao diện gốc HVBV: Lĩnh hội Thiên Phú (UIMyHeroGift)
        openHvbvLearnTalent(hero, slotIndex);
        return;
    }
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');

    let activeCat = 'ALL';
    let selectedKey = null;

    const render = () => {
        const prevGrid = body.querySelector('.hv-talent-grid');
        const prevGridScroll = prevGrid ? prevGrid.scrollTop : 0;
        const latestHero = findHero(hero.id) || hero;
        const slots = latestHero.talents || [];
        const targetSlot = slots.find(s => s.slotIndex === slotIndex);
        const usedElsewhere = new Set(
            slots.filter(s => s.equipped && s.slotIndex !== slotIndex).map(s => s.talentCode)
        );
        titleEl.textContent = `Chọn Thiên Phú • Ô ${slotIndex + 1} (${latestHero.name})`;

        const allItems = state.data?.talentItems || [];
        const unequipped = allItems.filter(ti => !ti.equippedHeroId);
        const groups = groupTalentItems(unequipped);
        const filtered = activeCat === 'ALL'
            ? groups
            : groups.filter(g => g.sample.category === activeCat);

        if (!filtered.some(g => g.key === selectedKey)) {
            const firstOk = filtered.find(g => !usedElsewhere.has(g.sample.talentCode)) || filtered[0];
            selectedKey = firstOk?.key || null;
        }
        const selGrp = filtered.find(g => g.key === selectedKey) || null;
        const sel = selGrp?.sample || null;
        const isDuplicate = sel ? usedElsewhere.has(sel.talentCode) : true;

        body.innerHTML = `
            <div class="hv-talent-picker-top">
                <div class="hv-talent-cat-filters">
                    <button type="button" class="hv-tcat-btn${activeCat === 'ALL' ? ' active' : ''}" data-tcat="ALL">Tất cả</button>
                    <button type="button" class="hv-tcat-btn${activeCat === 'OFFENSE' ? ' active' : ''}" data-tcat="OFFENSE">⚔️ Công</button>
                    <button type="button" class="hv-tcat-btn${activeCat === 'DEFENSE' ? ' active' : ''}" data-tcat="DEFENSE">🛡️ Thủ</button>
                    <button type="button" class="hv-tcat-btn${activeCat === 'UTILITY' ? ' active' : ''}" data-tcat="UTILITY">✨ Bổ Trợ</button>
                </div>
            </div>
            ${targetSlot?.equipped ? `
                <div class="hv-talent-replace-note">
                    Ô ${slotIndex + 1} đang gắn: <strong>${targetSlot.icon} ${escapeHtml(targetSlot.name)} ${talentRoman(targetSlot.grade)}</strong> • Thay thế sẽ trả vật phẩm cũ về túi miễn phí.
                </div>
            ` : ''}
            ${filtered.length === 0
                ? `<div class="card hv-comic-muted" style="text-align:center;font-size:11.5px;margin-bottom:8px;">Không có vật phẩm Thiên Phú rảnh nào trong túi thuộc nhóm này.</div>`
                : `<div class="hv-talent-grid">
                    ${filtered.map(g => {
                        const ti = g.sample;
                        const isSel = selGrp && g.key === selGrp.key;
                        const isUsed = usedElsewhere.has(ti.talentCode);
                        return `
                            <button type="button" class="hv-talent-tile${isSel ? ' selected' : ''}${isUsed ? ' used' : ''}"
                                data-gkey="${g.key}" style="--tcat-col:${ti.gradeColor};">
                                <span class="hv-talent-tile-grade" style="background:${ti.gradeColor};">${talentRoman(ti.grade)}</span>
                                <span class="hv-talent-tile-qty">x${g.count}</span>
                                <span class="hv-talent-tile-ico">${renderTalentIcon(ti.talentCode, ti.grade, 38)}</span>
                                <span class="hv-talent-tile-name">${escapeHtml(ti.name)}</span>
                                ${isUsed ? '<span class="hv-talent-tile-badge">Đã gắn</span>' : ''}
                            </button>
                        `;
                    }).join('')}
                </div>`
            }
            ${sel ? `
                <div class="hv-talent-detail-box" style="border-left-color:${sel.gradeColor};">
                    <div class="row-between" style="gap:6px;margin-bottom:4px;">
                        <strong class="hv-comic-title hv-inline-ico-title" style="font-size:13px;">${renderTalentIcon(sel.talentCode, sel.grade, 22)} ${escapeHtml(sel.name)} ${talentRoman(sel.grade)} (${escapeHtml(sel.gradeLabel)})</strong>
                        <span class="hv-comic-muted" style="font-size:10.5px;font-weight:800;">Trong túi: x${selGrp.count}</span>
                    </div>
                    <div class="hv-comic-accent" style="font-size:11.5px;margin-bottom:4px;">${escapeHtml(sel.description)}</div>
                    <div class="picker-footer" style="margin-top:8px;">
                        <button type="button" class="btn btn-secondary btn-sm" id="btnCancelTalentPick">Đóng</button>
                        ${targetSlot?.equipped ? `<button type="button" class="btn btn-danger btn-sm" id="btnUnequipTalentInsidePicker">Tháo</button>` : ''}
                        <button type="button" class="btn btn-gold btn-sm" id="btnConfirmTalentPick" ${isDuplicate ? 'disabled' : ''}>
                            ${isDuplicate ? 'Đã gắn ở ô khác' : `⚔️ Trang bị (${talentRoman(sel.grade)})`}
                        </button>
                    </div>
                </div>
            ` : `
                <div class="picker-footer">
                    <button type="button" class="btn btn-secondary btn-sm" id="btnCancelTalentPick">Đóng</button>
                    ${targetSlot?.equipped ? `<button type="button" class="btn btn-danger btn-sm" id="btnUnequipTalentInsidePicker">Tháo</button>` : ''}
                </div>
            `}
        `;

        body.querySelectorAll('.hv-tcat-btn').forEach(btn => {
            btn.onclick = () => { activeCat = btn.dataset.tcat || 'ALL'; render(); };
        });
        body.querySelectorAll('.hv-talent-tile').forEach(tile => {
            tile.onclick = () => { selectedKey = tile.dataset.gkey; render(); };
        });
        const newGrid = body.querySelector('.hv-talent-grid');
        if (newGrid && prevGridScroll > 0) newGrid.scrollTop = prevGridScroll;
        const btnCancel = document.getElementById('btnCancelTalentPick');
        if (btnCancel) btnCancel.onclick = closeItemSelectModal;
        const btnUnequip = document.getElementById('btnUnequipTalentInsidePicker');
        if (btnUnequip && targetSlot?.equipped) {
            btnUnequip.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.unequipTalent(latestHero.id, slotIndex);
                    closeItemSelectModal();
                    showToast(`Đã tháo [${targetSlot.name}] trả về Túi Đồ!`);
                    await refreshState();
                } catch (e) { showToast(e.message, true); }
            });
        }
        const btnConfirm = document.getElementById('btnConfirmTalentPick');
        if (btnConfirm && sel && !isDuplicate) {
            btnConfirm.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.equipTalent(latestHero.id, slotIndex, sel.id);
                    closeItemSelectModal();
                    showToast(`Đã trang bị [${sel.name} ${talentRoman(sel.grade)}] cho ${latestHero.name}!`);
                    await refreshState();
                } catch (e) { showToast(e.message, true); }
            });
        }
    };

    render();
    modal.style.display = 'flex';
}

function openCraftTalentPopup(onReturn = null) {
    if (hasHvbvUi()) {
        // Giao diện gốc HVBV: Tiệm Kỹ Năng (UIShopCentre › Kỹ năng)
        openHvbvSkillShop(typeof onReturn === 'function' ? onReturn : null);
        return;
    }
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    const catalog = (state.data?.talentCatalog || []).filter(t => t.soldInShop !== false);

    titleEl.textContent = 'Tiệm Thiên Phú (Đổi Phù Cấp I)';
    let activeCat = 'ALL';
    let selectedCode = catalog[0]?.code || null;
    let payMode = 'ESSENCE'; // 'ESSENCE' = Tinh Hoa + Vàng; 'SIGIL_SHARD' = Mảnh Ấn Ký (giá chip gốc)

    const render = () => {
        const prevCraftGrid = body.querySelector('.hv-talent-grid');
        const prevCraftScroll = prevCraftGrid ? prevCraftGrid.scrollTop : 0;
        const p = state.data?.profile || { gold: 0, talentEssence: 0 };
        const filtered = activeCat === 'ALL' ? catalog : catalog.filter(t => t.category === activeCat);
        if (!filtered.some(t => t.code === selectedCode) && filtered.length > 0) {
            selectedCode = filtered[0].code;
        }
        const sel = catalog.find(t => t.code === selectedCode) || null;
        const ownedLv1 = sel ? (state.data?.talentItems || []).filter(ti => !ti.equippedHeroId && ti.talentCode === sel.code && ti.grade === 1).length : 0;
        const byShard = payMode === 'SIGIL_SHARD';
        const canAfford = (n) => sel && (byShard
            ? (p.sigilShards || 0) >= (sel.learnShardCost || 0) * n
            : p.gold >= sel.learnGoldCost * n && p.talentEssence >= sel.learnEssenceCost * n);
        const canCraft1 = canAfford(1);
        const canCraft3 = canAfford(3);
        const shardIco = renderItemIcon('SIGIL_SHARD', 14);
        const gradeLabels = ['Cấp I (Sơ)', 'Cấp II (Trung)', 'Cấp III (Cao)', 'Cấp IV (Siêu)'];
        const gradeColors = ['#4ade80', '#38bdf8', '#c084fc', '#facc15'];

        body.innerHTML = `
            <div class="hv-talent-picker-top">
                <div class="hv-talent-cat-filters">
                    <button type="button" class="hv-tcat-btn${activeCat === 'ALL' ? ' active' : ''}" data-tcat="ALL">Tất cả</button>
                    <button type="button" class="hv-tcat-btn${activeCat === 'OFFENSE' ? ' active' : ''}" data-tcat="OFFENSE">⚔️ Công</button>
                    <button type="button" class="hv-tcat-btn${activeCat === 'DEFENSE' ? ' active' : ''}" data-tcat="DEFENSE">🛡️ Thủ</button>
                    <button type="button" class="hv-tcat-btn${activeCat === 'UTILITY' ? ' active' : ''}" data-tcat="UTILITY">✨ Bổ Trợ</button>
                </div>
                <div style="display:flex;gap:4px;align-items:center;">
                    <span class="hv-talent-bal-pill" title="Tinh Hoa Thiên Phú">💠 <strong>${fmtCompact(p.talentEssence || 0)}</strong></span>
                    <span class="hv-talent-bal-pill" title="Vàng hiện có">🪙 <strong>${fmtCompact(p.gold || 0)}</strong></span>
                    <span class="hv-talent-bal-pill" title="Mảnh Ấn Ký" style="display:inline-flex;align-items:center;gap:3px;">${shardIco} <strong>${fmtCompact(p.sigilShards || 0)}</strong></span>
                </div>
            </div>
            <div class="hv-talent-cat-filters" style="margin:2px 0 6px;">
                <span class="hv-comic-muted" style="font-size:10.5px;font-weight:800;align-self:center;">Trả bằng:</span>
                <button type="button" class="hv-tcat-btn${byShard ? '' : ' active'}" data-paymode="ESSENCE">💠 Tinh Hoa + 🪙</button>
                <button type="button" class="hv-tcat-btn${byShard ? ' active' : ''}" data-paymode="SIGIL_SHARD" style="display:inline-flex;align-items:center;gap:3px;">${shardIco} Mảnh Ấn Ký</button>
            </div>
            <div class="hv-talent-grid">
                ${filtered.map(t => {
                    const isSel = sel && t.code === sel.code;
                    const cnt = (state.data?.talentItems || []).filter(ti => !ti.equippedHeroId && ti.talentCode === t.code).length;
                    return `
                        <button type="button" class="hv-talent-tile${isSel ? ' selected' : ''}" data-tcode="${t.code}" style="--tcat-col:${t.categoryColor};">
                            ${cnt > 0 ? `<span class="hv-talent-tile-qty">Kho:${cnt}</span>` : ''}
                            <span class="hv-talent-tile-ico">${renderTalentIcon(t.code, 1, 38)}</span>
                            <span class="hv-talent-tile-name">${escapeHtml(t.name)}</span>
                        </button>
                    `;
                }).join('')}
            </div>
            ${sel ? `
                <div class="hv-talent-detail-box" style="border-left-color:${sel.categoryColor};">
                    <div class="row-between" style="gap:6px;margin-bottom:4px;">
                        <strong class="hv-comic-title hv-inline-ico-title" style="font-size:13px;">${renderTalentIcon(sel.code, 1, 22)} ${escapeHtml(sel.name)} (Cấp I)</strong>
                        <span class="hv-comic-next" style="font-size:10.5px;">Túi Cấp I: <strong>x${ownedLv1}</strong></span>
                    </div>
                    <div class="hv-talent-tier-list">
                        ${(sel.gradeDescriptions || []).map((desc, idx) => `
                            <div class="hv-talent-tier-line">
                                <span class="hv-talent-tier-tag" style="color:${gradeColors[idx]};border-color:${gradeColors[idx]};">${gradeLabels[idx]}</span>
                                <span>${escapeHtml(desc)}</span>
                            </div>
                        `).join('')}
                    </div>
                    <div class="hv-comic-muted" style="font-size:10.5px;margin-top:5px;">
                        ${byShard
                            ? `Giá mỗi phù Cấp I: <strong>${fmtCompact(sel.learnShardCost || 0)} Mảnh Ấn Ký</strong> (x3: <strong>${fmtCompact((sel.learnShardCost || 0) * 3)}</strong>) — không tốn Vàng`
                            : `Giá mỗi phù Cấp I: <strong>${sel.learnEssenceCost}💠 + ${fmtCompact(sel.learnGoldCost)}🪙</strong> (x3: <strong>${sel.learnEssenceCost * 3}💠 + ${fmtCompact(sel.learnGoldCost * 3)}🪙</strong>)`}
                    </div>
                    <div class="picker-footer" style="margin-top:8px;">
                        <button type="button" class="btn btn-secondary btn-xs" id="btnCloseCraftTalent">${typeof onReturn === 'function' ? '← Quay lại' : 'Đóng'}</button>
                        <button type="button" class="btn btn-primary btn-xs" id="btnCraftQuickMerge">⚡ Ghép Nhanh</button>
                        <button type="button" class="btn btn-primary btn-xs" id="btnCraftTalent1" ${canCraft1 ? '' : 'disabled'}>Đổi x1</button>
                        <button type="button" class="btn btn-gold btn-xs" id="btnCraftTalent3" ${canCraft3 ? '' : 'disabled'}>Đổi x3</button>
                    </div>
                </div>
            ` : ''}
        `;

        body.querySelectorAll('.hv-tcat-btn[data-tcat]').forEach(b => { b.onclick = () => { activeCat = b.dataset.tcat || 'ALL'; render(); }; });
        body.querySelectorAll('.hv-tcat-btn[data-paymode]').forEach(b => { b.onclick = () => { payMode = b.dataset.paymode; render(); }; });
        body.querySelectorAll('.hv-talent-tile').forEach(b => { b.onclick = () => { selectedCode = b.dataset.tcode; render(); }; });
        const newCraftGrid = body.querySelector('.hv-talent-grid');
        if (newCraftGrid && prevCraftScroll > 0) newCraftGrid.scrollTop = prevCraftScroll;
        const btnClose = document.getElementById('btnCloseCraftTalent');
        if (btnClose) btnClose.onclick = () => {
            if (typeof onReturn === 'function') onReturn();
            else closeItemSelectModal();
        };
        const doCraft = (qty) => withActionLock(async () => {
            try {
                await GameApi.craftTalentItems(sel.code, qty, payMode);
                showToast(`Đã đổi x${qty} [${sel.name} - Cấp I] vào kho Thiên Phú!`);
                await refreshState();
                render();
            } catch (e) { showToast(e.message, true); }
        });
        const b1 = document.getElementById('btnCraftTalent1');
        if (b1 && sel) b1.onclick = () => doCraft(1);
        const b3 = document.getElementById('btnCraftTalent3');
        if (b3 && sel) b3.onclick = () => doCraft(3);
        const bQm = document.getElementById('btnCraftQuickMerge');
        if (bQm) bQm.onclick = () => openQuickMergeTalentModal(activeCat, () => openCraftTalentPopup(onReturn));
    };

    render();
    modal.style.display = 'flex';
}

function openHeroGearPickerPopup(hero, slotType) {
    const slotLabels = {
        WEAPON: '⚔️ Vũ Khí',
        ARMOR: '🛡️ Giáp',
        BOOTS: '👢 Giày',
        ACCESSORY: '💍 Phụ Kiện'
    };
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    titleEl.textContent = `Chọn ${slotLabels[slotType] || slotType} • ${hero.name}`;

    const currentInSlot = (hero.equippedItems || []).find(eq => eq.slotType === slotType);
    const candidates = (state.data?.equipments || [])
        .filter(eq => eq.slotType === slotType && !eq.equippedHeroId)
        .sort((a, b) =>
            (b.maxEnhanceLevel - a.maxEnhanceLevel)
            || (b.enhanceLevel - a.enhanceLevel)
            || (a.id - b.id)
        );

    let selectedEqId = candidates[0]?.id ?? null;
    const render = () => {
        const curHtml = currentInSlot ? `
            <div class="row-between hv-talent-replace-note" style="margin-bottom:8px;font-size:11px;">
                <span>Đang mặc: <strong>[${currentInSlot.gradeName}] +${currentInSlot.enhanceLevel}</strong> • ${formatEqStats(currentInSlot)}</span>
                <button type="button" class="btn btn-danger btn-xs" id="btnPopupUnequipSlot">Tháo</button>
            </div>
        ` : '';

        const sel = candidates.find(c => c.id === selectedEqId) || null;
        const gridHtml = candidates.length === 0
            ? '<div class="card hv-comic-muted" style="text-align:center;font-size:12px;">Không còn trang bị chưa mặc cùng loại trong túi.</div>'
            : `<div class="equip-tile-grid">${candidates.map(eq => {
                const isSel = sel && eq.id === sel.id;
                return `
                    <button type="button" class="equip-tile${isSel ? ' selected' : ''}" data-eqid="${eq.id}"
                        style="border-color:${isSel ? '#ea580c' : eq.gradeColor};">
                        <span class="equip-tile-lv">+${eq.enhanceLevel}</span>
                        <span class="equip-tile-ico">${renderEquipIcon(eq.slotType, eq.setType, eq.grade, 40)}</span>
                        <span class="equip-tile-name" style="color:${eq.gradeColor};">${eq.gradeName}</span>
                    </button>
                `;
            }).join('')}</div>`;

        const detailHtml = sel ? `
            <div class="equip-detail-panel" style="border-left-color:${sel.gradeColor};">
                <div class="equip-head">
                    <div>
                        <strong class="hv-comic-title hv-inline-ico-title" style="font-size:12.5px;">${renderEquipIcon(sel.slotType, sel.setType, sel.grade, 24)} ${sel.slotName} [${sel.gradeName}] +${sel.enhanceLevel}/${sel.maxEnhanceLevel}</strong>
                        <div class="hv-comic-accent" style="font-size:11px;margin-top:2px;">${sel.setName} • ${formatEqStats(sel)}</div>
                    </div>
                </div>
                <div class="picker-footer" style="margin-top:6px;">
                    <button type="button" class="btn btn-secondary btn-sm" id="btnCancelGearPick">Đóng</button>
                    <button type="button" class="btn btn-gold btn-sm" id="btnConfirmGearPick">⚔️ Mặc Trang Bị Này</button>
                </div>
            </div>
        ` : `<div class="picker-footer"><button type="button" class="btn btn-secondary btn-sm" id="btnCancelGearPick">Đóng</button></div>`;

        body.innerHTML = `${curHtml}${gridHtml}${detailHtml}`;

        const unBtn = body.querySelector('#btnPopupUnequipSlot');
        if (unBtn && currentInSlot) {
            unBtn.onclick = () => {
                closeItemSelectModal();
                runAction(() => GameApi.unequipGear(currentInSlot.id), 'Đã tháo trang bị!');
            };
        }
        body.querySelectorAll('.equip-tile').forEach(tile => {
            tile.onclick = () => {
                selectedEqId = Number(tile.dataset.eqid);
                render();
            };
        });
        body.querySelector('#btnCancelGearPick').onclick = () => closeItemSelectModal();
        const okBtn = body.querySelector('#btnConfirmGearPick');
        if (okBtn && sel) {
            okBtn.onclick = () => {
                closeItemSelectModal();
                runAction(() => GameApi.equipGear(sel.id, hero.id), 'Đã mặc trang bị!');
            };
        }
    };
    render();
    modal.style.display = 'flex';
}

function openEquipHeroPickerPopup(equip) {
    const heroes = state.data?.heroes || [];
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    titleEl.textContent = `${equip.slotIcon} Mặc ${equip.slotName} +${equip.enhanceLevel}`;

    if (heroes.length === 0) {
        body.innerHTML = '<div class="card" style="text-align:center;font-size:12px;color:#94a3b8;">Bạn chưa có anh hùng nào.</div>';
        modal.style.display = 'flex';
        return;
    }

    let selectedHeroId = equip.equippedHeroId || heroes[0].id;
    const render = () => {
        body.innerHTML = `
            <div class="sub-label" style="margin-bottom:6px;">Chọn tướng trang bị [${equip.gradeName}] ${equip.setName}</div>
            <div class="picker-hero-grid">
                ${heroes.map(h => {
                    const isSel = h.id === selectedHeroId;
                    const isCur = h.id === equip.equippedHeroId;
                    return `
                        <button type="button" class="picker-hero-tile${isSel ? ' selected' : ''}" data-hid="${h.id}">
                            ${heroAvatarHtml(h, 42)}
                            <div style="font-size:11px;font-weight:900;color:#181826;max-width:100%;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${escapeHtml(h.name)}</div>
                            <div style="font-size:10px;font-weight:800;color:${isCur ? '#15803d' : '#b45309'};">${isCur ? 'Đang mặc' : `⚔️ ${fmtCompact(h.stats.combatPower)}`}</div>
                        </button>
                    `;
                }).join('')}
            </div>
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCancelEqHeroPick">Hủy</button>
                <button type="button" class="btn btn-primary btn-sm" id="btnConfirmEqHeroPick">⚔️ Xác Nhận Mặc</button>
            </div>
        `;
        body.querySelectorAll('.picker-hero-tile').forEach(tile => {
            tile.onclick = () => {
                selectedHeroId = Number(tile.dataset.hid);
                render();
            };
        });
        body.querySelector('#btnCancelEqHeroPick').onclick = () => closeItemSelectModal();
        body.querySelector('#btnConfirmEqHeroPick').onclick = () => {
            closeItemSelectModal();
            runAction(() => GameApi.equipGear(equip.id, selectedHeroId), 'Đã trang bị cho tướng!');
        };
    };
    render();
    modal.style.display = 'flex';
}

export {
    openEquippedTalentDetailPopup, openBagTalentUpgradeModal, openEquipmentUpgradeModal, openFormationArtifactPickerModal,
    openArtifactUpgradeModal, openViewHeroTalentsPopup, simulateQuickMergeBag, openQuickMergeTalentModal,
    groupTalentItems, openTalentPickerPopup, openCraftTalentPopup, openHeroGearPickerPopup
};
