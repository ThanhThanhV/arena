// Module app/inventory.js — Túi đồ: tab trang bị, thiên phú, Ấn (sigil)

import { GameApi } from '../api.js?v=hvbv125';
import { renderEquipIcon, renderItemIcon, renderSigilIcon, renderTalentIcon } from '../item-icons.js?v=hvbv148';
import { escapeHtml, findHero, fmtCompact, refreshState, showToast, state, withActionLock } from './core.js';
import { closeItemSelectModal, talentRoman } from './pickers.js';
import { closeComicUpgradeModal, openComicConfirmModal } from './awaken-modals.js';
import { groupTalentItems, openBagTalentUpgradeModal, openCraftTalentPopup, openEquipmentUpgradeModal, openQuickMergeTalentModal, simulateQuickMergeBag } from './upgrade-modals.js';
import { renderInventoryModal } from './bag-shop.js';
import { hasHvbvUi, openHvbvRuneCompose, openHvbvRuneList, openHvbvRuneRecast } from './hvbv-sigil-ui.js';
import { openHvbvRuneTips } from './hvbv-bag-ui.js';
import { dockScreen } from './shell.js';


async function openInventoryModal(initialTab = null) {
    if (initialTab) {
        state.inventoryTab = initialTab;
    }
    state.selectedInvItemCode = null;
    state.inventoryData = await GameApi.getInventory();
    renderInventoryModal();
    dockScreen('bag'); // Epic 11 / BL-53: Túi là màn có thanh trên + thanh dưới như bản gốc
}

function renderInventoryEquipmentTab(body, resetScroll = false) {
    const prevScroll = resetScroll ? 0 : (body.querySelector('.hv-bag-frame-scroll')?.scrollTop || 0);
    // Chỉ hiển thị trang bị CHƯA trang bị trong Túi Đồ (tháo khỏi tướng mới trở về túi)
    const all = (state.data?.equipments || []).filter(eq => !eq.equippedHeroId);
    const sorted = [...all].sort((a, b) =>
        (b.maxEnhanceLevel - a.maxEnhanceLevel)
        || (b.enhanceLevel - a.enhanceLevel)
        || (a.id - b.id)
    );
    const items = sorted.filter(eq => state.equipSlotFilter === 'ALL' || eq.slotType === state.equipSlotFilter);
    if (!items.some(eq => eq.id === state.selectedEquipId)) {
        state.selectedEquipId = null;
    }

    const filterChips = [
        { slot: 'ALL', label: 'Tất cả' },
        { slot: 'WEAPON', label: '⚔️ Vũ Khí' },
        { slot: 'ARMOR', label: '🛡️ Giáp' },
        { slot: 'BOOTS', label: '👢 Giày' },
        { slot: 'ACCESSORY', label: '💍 Phụ Kiện' }
    ].map(c => `<button type="button" class="chip hv-bag-chip${state.equipSlotFilter === c.slot ? ' active' : ''}" data-slot="${c.slot}">${c.label}</button>`).join('');

    const gridHtml = items.length === 0
        ? '<div class="hv-bag-empty">Không có trang bị chưa mặc nào trong túi. Tháo trang bị từ tướng hoặc vượt ải để nhận thêm!</div>'
        : `<div class="hv-bag-grid-5col">${items.map(eq => {
            const isSel = state.selectedEquipId === eq.id;
            return `
                <button type="button" class="hv-bag-tile equip-tile${isSel ? ' selected' : ''}" data-eqid="${eq.id}"
                    style="--tile-tone:${eq.gradeColor};"
                    title="${eq.slotName} [${eq.gradeName}] +${eq.enhanceLevel}">
                    <span class="hv-bag-lv">+${eq.enhanceLevel}</span>
                    ${eq.canForge ? '<span class="hv-bag-forge" title="Đủ phôi Rèn nâng phẩm">🔨</span>' : ''}
                    <span class="hv-bag-ico">${renderEquipIcon(eq.slotType, eq.setType, eq.grade, 44)}</span>
                    <span class="hv-bag-qty">${eq.gradeName}</span>
                </button>
            `;
        }).join('')}</div>`;

    body.innerHTML = `
        <div class="hv-bag-filter-row" id="invEquipSlotFilters">${filterChips}</div>
        <div class="hv-bag-frame-scroll">
            <div class="hv-bag-frame">${gridHtml}</div>
        </div>
    `;

    body.querySelectorAll('#invEquipSlotFilters .chip').forEach(chip => {
        chip.onclick = () => {
            state.equipSlotFilter = chip.dataset.slot;
            renderInventoryEquipmentTab(body, true);
        };
    });

    body.querySelectorAll('.equip-tile').forEach(tile => {
        tile.onclick = () => {
            const eqId = Number(tile.dataset.eqid);
            state.selectedEquipId = eqId;
            renderInventoryEquipmentTab(body);
            openEquipmentUpgradeModal(eqId, null);
        };
    });
    if (prevScroll > 0) {
        const sc = body.querySelector('.hv-bag-frame-scroll');
        if (sc) sc.scrollTop = prevScroll;
    }
}

function renderInventoryTalentsTab(body, resetScroll = false) {
    const prevScroll = resetScroll ? 0 : (body.querySelector('.hv-bag-frame-scroll')?.scrollTop || 0);
    // Chỉ hiển thị vật phẩm Thiên Phú CHƯA trang bị trong Túi Đồ (tháo khỏi tướng mới trở về túi)
    const allItems = (state.data?.talentItems || []).filter(ti => !ti.equippedHeroId);
    const p = state.data?.profile || { gold: 0, talentEssence: 0 };
    const filter = state.invTalentCatFilter || 'ALL';
    const groups = groupTalentItems(allItems);
    const filtered = filter === 'ALL' ? groups : groups.filter(g => g.sample.category === filter);
    const quickSim = simulateQuickMergeBag(allItems, p.gold || 0, filter, 4);

    if (!filtered.some(g => g.key === state.selectedInvTalentKey)) {
        state.selectedInvTalentKey = null;
    }

    body.innerHTML = `
        <div class="hv-bag-filter-row" style="justify-content:space-between;align-items:center;gap:5px;">
            <div style="display:flex;gap:4px;flex-wrap:wrap;">
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'ALL' ? ' active' : ''}" data-tinvcat="ALL">Tất cả</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'OFFENSE' ? ' active' : ''}" data-tinvcat="OFFENSE">⚔️ Công</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'DEFENSE' ? ' active' : ''}" data-tinvcat="DEFENSE">🛡️ Thủ</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'UTILITY' ? ' active' : ''}" data-tinvcat="UTILITY">✨ Bổ Trợ</button>
                ${sigilShardPill(p)}
            </div>
            <div style="display:flex;gap:4px;align-items:center;width:100%;">
                <button type="button" class="btn btn-gold btn-xs" id="btnBagMergeAllTalents" style="flex:1;">⚡ Ghép Nhanh${quickSim.totalMerges > 0 ? ` (${quickSim.totalMerges} lượt)` : ''}</button>
                <button type="button" class="btn btn-primary btn-xs" id="btnBagCraftTalent" style="flex:1;">✨ Tiệm B.1 (${fmtCompact(p.talentEssence || 0)}💠)</button>
            </div>
        </div>
        <div class="hv-bag-frame-scroll">
            <div class="hv-bag-frame">
                ${filtered.length === 0
                    ? '<div class="hv-bag-empty">Không có vật phẩm Thiên Phú chưa trang bị nào trong nhóm này.</div>'
                    : `<div class="hv-bag-grid-5col">
                        ${filtered.map(g => {
                            const ti = g.sample;
                            const isSel = state.selectedInvTalentKey === g.key;
                            return `
                                <button type="button" class="hv-bag-tile inv-talent-tile${isSel ? ' selected' : ''}" data-tgkey="${g.key}" data-tid="${ti.id}"
                                    style="--tile-tone:${ti.gradeColor};"
                                    title="${escapeHtml(ti.name)} ${talentRoman(ti.grade)} • x${g.count}">
                                    ${ti.canMerge ? '<span class="hv-bag-ribbon" style="background:#eab308;color:#1f0d00;">Ghép!</span>' : ''}
                                    <span class="hv-bag-tl-badge" style="background:${ti.gradeColor};">${talentRoman(ti.grade)}</span>
                                    <span class="hv-bag-ico">${renderTalentIcon(ti.talentCode, ti.grade, 44)}</span>
                                    <span class="hv-bag-qty">x${g.count}</span>
                                </button>
                            `;
                        }).join('')}
                    </div>`
                }
            </div>
        </div>
    `;

    body.querySelectorAll('[data-tinvcat]').forEach(btn => {
        btn.onclick = () => {
            state.invTalentCatFilter = btn.dataset.tinvcat || 'ALL';
            renderInventoryTalentsTab(body, true);
        };
    });
    body.querySelectorAll('.inv-talent-tile').forEach(tile => {
        tile.onclick = () => {
            state.selectedInvTalentKey = tile.dataset.tgkey;
            const tid = Number(tile.dataset.tid);
            renderInventoryTalentsTab(body);
            openBagTalentUpgradeModal(tid);
        };
    });
    if (prevScroll > 0) {
        const sc = body.querySelector('.hv-bag-frame-scroll');
        if (sc) sc.scrollTop = prevScroll;
    }
    const btnMergeAll = document.getElementById('btnBagMergeAllTalents');
    if (btnMergeAll) {
        btnMergeAll.onclick = () => openQuickMergeTalentModal(filter, () => {
            closeItemSelectModal();
            renderInventoryModal();
        });
    }
    const btnCraft = document.getElementById('btnBagCraftTalent');
    if (btnCraft) btnCraft.onclick = () => openCraftTalentPopup();
}

const SIGIL_TYPE_CATALOG = [
    { code: 'LIFE', name: 'Ấn Sinh Mệnh', icon: '❤️', color: '#22c55e', desc: 'Tăng mạnh HP% & HP cố định' },
    { code: 'ATTACK', name: 'Ấn Công Kích', icon: '⚔️', color: '#ef4444', desc: 'Tăng mạnh Công% & Công cố định' },
    { code: 'SPEED', name: 'Ấn Tốc Độ', icon: '⚡', color: '#38bdf8', desc: 'Tăng Tốc Độ & HP%' },
    { code: 'CRIT', name: 'Ấn Bạo Kích', icon: '💥', color: '#f59e0b', desc: 'Tăng Bạo kích% & ST Bạo kích%' },
    { code: 'GUARD', name: 'Ấn Thủ Hộ', icon: '🛡️', color: '#60a5fa', desc: 'Tăng Thủ% & Miễn Thương%' },
    { code: 'CONTROL', name: 'Ấn Khống Chế', icon: '🔮', color: '#a855f7', desc: 'Tăng CX Hiệu ứng & Kháng Hiệu ứng' }
];

const SIGIL_CRAFT_GRADES = [
    { code: 'GREEN', label: 'Lục', color: '#4ade80', gold: 3000, essence: 30, desc: '1 kỹ năng Cấp I' },
    { code: 'BLUE', label: 'Lam', color: '#38bdf8', gold: 8000, essence: 80, desc: '1 kỹ năng Cấp I–II' },
    { code: 'PURPLE', label: 'Tím', color: '#c084fc', gold: 20000, essence: 200, desc: '1 kỹ năng Cấp II' }
];

// Mảnh Ấn Ký nhận khi tách 1 Ấn Ký (khớp SigilService.getDecomposeShards — bảng phân giải Ấn Ký II..VI game gốc).
const SIGIL_DECOMPOSE_SHARDS = { GREEN: 300, BLUE: 1500, PURPLE: 7500, RED: 50000, GOLD: 50000 };

function sigilShardPill(p) {
    return `<span class="hv-talent-bal-pill" title="Mảnh Ấn Ký — nhận khi Tách Thiên Phú / Ấn Ký" style="display:inline-flex;align-items:center;gap:3px;">${renderItemIcon('SIGIL_SHARD', 16)} <strong>${fmtCompact(p.sigilShards || 0)}</strong></span>`;
}

function openSigilDetailModal(sigilId, ownerHero = null, slotIndex = null) {
    if (hasHvbvUi()) {
        // Giao diện gốc HVBV: popup Ấn Ký (UITipsRunes)
        openHvbvRuneTips(sigilId, ownerHero ? { hero: ownerHero, slotIndex } : {});
        return;
    }
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');

    const render = () => {
        const sg = (state.data?.sigils || []).find(x => x.id === sigilId);
        if (!sg) {
            closeItemSelectModal();
            return;
        }
        const p = state.data?.profile || { gold: 0, talentEssence: 0 };
        const latestHero = ownerHero ? (findHero(ownerHero.id) || ownerHero) : null;
        const isHeroEquipContext = Boolean(latestHero && slotIndex !== null);
        const isMaxGrade = !sg.nextGradeName;

        titleEl.textContent = sg.typeName;
        body.innerHTML = `
            <div class="hv-talent-detail-box" style="border-left-color:${sg.gradeColor};margin-bottom:8px;">
                <div style="display:flex;align-items:center;gap:10px;">
                    <span class="hv-rune-hex" style="--sigil-col:${sg.gradeColor};width:46px;height:46px;flex-shrink:0;">${renderSigilIcon(sg.sigilType, sg.grade, 46)}</span>
                    <div style="min-width:0;">
                        <strong class="hv-comic-title" style="font-size:14px;">${escapeHtml(sg.typeName)}</strong>
                        <div class="hv-comic-accent" style="font-size:12px;font-weight:900;margin-top:2px;">${escapeHtml(sg.statSummary)}</div>
                    </div>
                </div>
            </div>

            <div class="hv-upg-sec-head" style="margin:6px 0 5px;">Kỹ năng Ấn Ký</div>
            <div class="hv-sigil-skill-card" style="border-left-color:${sg.skill1GradeColor};">
                <div class="hv-sigil-skill-head">
                    <span class="hv-inline-ico-title">${renderTalentIcon(sg.skill1Code, sg.skill1Grade, 26, 'skill')} ${escapeHtml(sg.skill1Name)} ${talentRoman(sg.skill1Grade)}</span>
                </div>
                <div class="hv-sigil-skill-desc">${escapeHtml(sg.skill1Desc)}</div>
            </div>
            ${sg.skill2Code ? `
                <div class="hv-sigil-skill-card" style="border-left-color:${sg.skill2GradeColor};">
                    <div class="hv-sigil-skill-head">
                        <span class="hv-inline-ico-title">${renderTalentIcon(sg.skill2Code, sg.skill2Grade, 26, 'skill')} ${escapeHtml(sg.skill2Name)} ${talentRoman(sg.skill2Grade)}</span>
                    </div>
                    <div class="hv-sigil-skill-desc">${escapeHtml(sg.skill2Desc)}</div>
                </div>
            ` : ''}

            ${!isHeroEquipContext && !isMaxGrade ? `
                <div class="hv-talent-detail-box" style="border-left-color:#eab308;margin-bottom:8px;">
                    <div class="row-between" style="gap:6px;">
                        <strong class="hv-comic-title" style="font-size:11.5px;">⬆️ Hợp Thành → ${escapeHtml(sg.nextGradeName)}</strong>
                        <span class="hv-comic-next" style="font-size:10.5px;">Phôi cùng loại: ${sg.availableFodderCount}/${sg.requiredFodderCount} • ${fmtCompact(sg.synthesizeGoldCost)}🪙</span>
                    </div>
                </div>
            ` : ''}

            <div class="picker-footer">
                ${isHeroEquipContext ? `
                    <button type="button" class="btn btn-secondary btn-sm" id="btnSigilClose">Đóng</button>
                    <button type="button" class="btn btn-danger btn-sm" id="btnSigilUnequip">Tháo</button>
                    <button type="button" class="btn btn-gold btn-sm" id="btnSigilSwap">🔄 Thay đổi</button>
                ` : `
                    <button type="button" class="btn btn-secondary btn-sm" id="btnSigilClose">Đóng</button>
                    <button type="button" class="btn btn-danger btn-sm" id="btnSigilDecompose">Tách</button>
                    <button type="button" class="btn btn-primary btn-sm" id="btnSigilReforge">Đúc Lại${sg.pendingReforge ? ' •' : ''}</button>
                    <button type="button" class="btn btn-gold btn-sm" id="btnSigilSynth" ${sg.canSynthesize || (hasHvbvUi() && !isMaxGrade) ? '' : 'disabled'}>${isMaxGrade ? 'Tối đa' : `Hợp (${sg.nextGradeName})`}</button>
                `}
            </div>
        `;

        const btnClose = document.getElementById('btnSigilClose');
        if (btnClose) btnClose.onclick = closeItemSelectModal;
        const btnUnequip = document.getElementById('btnSigilUnequip');
        if (btnUnequip && latestHero) {
            btnUnequip.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.unequipSigil(latestHero.id, slotIndex);
                    closeItemSelectModal();
                    showToast(`Đã tháo [${sg.typeName}] trả về Túi Đồ!`);
                    await refreshState();
                } catch (e) { showToast(e.message, true); }
            });
        }
        const btnSwap = document.getElementById('btnSigilSwap');
        if (btnSwap && latestHero) {
            btnSwap.onclick = () => openSigilPickerPopup(latestHero, slotIndex);
        }
        const btnReforge = document.getElementById('btnSigilReforge');
        if (btnReforge) {
            btnReforge.onclick = () => {
                closeItemSelectModal();
                openSigilReforgeModal(sg.id);
            };
        }
        const btnDecompose = document.getElementById('btnSigilDecompose');
        if (btnDecompose) {
            btnDecompose.onclick = async () => {
                const gain = SIGIL_DECOMPOSE_SHARDS[sg.grade] || 0;
                const skills = [sg.skill1Name && `${sg.skill1Name} ${talentRoman(sg.skill1Grade)}`,
                    sg.skill2Name && `${sg.skill2Name} ${talentRoman(sg.skill2Grade)}`].filter(Boolean).join(' + ');
                const ok = await openComicConfirmModal({
                    ribbonPrefix: 'Tách',
                    ribbonAccent: 'Ấn Ký',
                    sectionTitle: 'Phân giải Ấn Ký thành Mảnh Ấn Ký',
                    avatarHtml: renderSigilIcon(sg.sigilType, sg.grade, 46),
                    title: `${sg.typeName} (${sg.gradeName})`,
                    desc: `Nhận +${fmtCompact(gain)} Mảnh Ấn Ký (đang có ${fmtCompact(p.sigilShards || 0)}).`,
                    sub: skills ? `Kỹ năng sẽ mất: ${skills}` : '',
                    note: 'Không thể hoàn tác. Vàng đã dùng để Hợp Thành / Đúc Lại không được hoàn.',
                    confirmLabel: `Tách (+${fmtCompact(gain)})`,
                    confirmTone: 'red'
                });
                if (!ok) return;
                withActionLock(async () => {
                    try {
                        const res = await GameApi.decomposeSigil(sg.id);
                        closeItemSelectModal();
                        showToast(res.message);
                        await refreshState();
                    } catch (e) { showToast(e.message, true); }
                });
            };
        }
        const btnSynth = document.getElementById('btnSigilSynth');
        if (btnSynth && hasHvbvUi() && !isMaxGrade) {
            // Giao diện gốc HVBV: màn Hợp Thành Ấn Ký (UIEquip › Panel_runes)
            btnSynth.onclick = () => { closeItemSelectModal(); openHvbvRuneCompose(sg.id); };
        } else if (btnSynth && sg.canSynthesize) {
            btnSynth.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.synthesizeSigil(sg.id);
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

function sigilGradeRoman(tier) {
    return ['I', 'II', 'III', 'IV', 'V'][Math.max(0, Math.min(4, Number(tier || 1) - 1))];
}

function openSigilReforgeModal(sigilId) {
    if (hasHvbvUi()) {
        // Giao diện gốc HVBV: Đúc Lại Ấn Ký (UIRuneRecast)
        openHvbvRuneRecast(sigilId);
        return;
    }
    const backdrop = document.getElementById('hvUpgradeModal');
    if (!backdrop) return;

    let luckyMode = false;
    let showHelp = false;
    let showLuckyHelp = false;
    let showSkillCodex = false;

    const renderSkillRow = (skillCode, name, grade, desc) => `
        <div class="hv-sref-skill-item">
            <div class="hv-sref-skill-ico">${renderTalentIcon(skillCode, grade, 34, 'skill')}</div>
            <div class="hv-sref-skill-txt">
                <div class="hv-sref-skill-name">${escapeHtml(name)} ${talentRoman(grade)}</div>
                <div class="hv-sref-skill-desc">${escapeHtml(desc)}</div>
            </div>
        </div>
    `;

    const renderStatRows = (lines) => (lines || []).map(st => `
        <div class="hv-sref-stat-row">
            <span class="hv-sref-stat-badge">${st.icon}</span>
            <span>${escapeHtml(st.label)}: ${escapeHtml(st.value)}</span>
        </div>
    `).join('');

    const render = () => {
        const sg = (state.data?.sigils || []).find(x => x.id === sigilId);
        if (!sg) {
            closeComicUpgradeModal();
            return;
        }
        const p = state.data?.profile || { gold: 0, talentEssence: 0 };
        const mult = luckyMode ? 2 : 1;
        const essNeed = (sg.reforgeShardCost || 0) * mult; // Mảnh Ấn Ký
        const goldNeed = (sg.reforgeGoldCost || 0) * mult;
        const enoughEss = (p.sigilShards || 0) >= essNeed;
        const enoughGold = (p.gold || 0) >= goldNeed;
        const canRoll = enoughEss && enoughGold;
        const pity = sg.reforgePity || 0;
        const pityMax = sg.reforgePityMax || 25;
        const pityRemain = Math.max(1, pityMax - pity);
        const pityPct = Math.min(100, Math.round((pity / pityMax) * 100));
        const pend = sg.pendingReforge || null;
        const catalog = state.data?.talentCatalog || [];

        backdrop.innerHTML = `
            <div class="hv-upg-wrap">
                <div class="hv-upg-card hv-sref-card">
                    <div class="hv-upg-ribbon">
                        <span class="hv-upg-ribbon-pre">Đúc Lại</span>
                        <span class="hv-upg-ribbon-acc">Ấn Ký</span>
                    </div>
                    <div class="hv-upg-yellow-strip"></div>
                    <button type="button" class="hv-sref-help-btn" id="btnSrefHelp" title="Quy tắc Đúc Lại Ấn Ký">?</button>

                    <div class="hv-upg-body" style="padding:18px 10px 12px;">
                        ${showHelp ? `
                            <div class="hv-sref-help-pop">
                                <strong>🔮 Quy tắc Đúc Lại Ấn Ký:</strong> Đúc lại sẽ lắc ngẫu nhiên <strong>Thuộc tính cơ bản</strong> và <strong>Kỹ năng Ấn Ký</strong> sang cột <em>Sau khi đúc lại</em>. Thuộc tính cũ vẫn được giữ nguyên cho đến khi bạn bấm <strong>Lưu</strong>. Đạt đủ <strong>${pityMax} lần</strong> chắc chắn xuất hiện kỹ năng bậc cao nhất!
                            </div>
                        ` : ''}

                        <div class="hv-sref-hero-area">
                            <div class="hv-sref-diamonds" aria-hidden="true">
                                <span></span><span class="mid"></span><span></span>
                            </div>
                            <div class="hv-sref-emblem-box" style="border-color:${sg.gradeColor};">
                                <span class="hv-rune-hex" style="--sigil-col:${sg.gradeColor};width:50px;height:50px;">${renderSigilIcon(sg.sigilType, sg.grade, 48)}</span>
                            </div>
                            <div class="hv-sref-plate">
                                <span>Ấn Ký ${sigilGradeRoman(sg.gradeTier)}</span>
                            </div>
                        </div>

                        <div class="hv-sref-col-labels">
                            <span>Trước khi đúc lại</span>
                            <span></span>
                            <span>Sau khi đúc lại</span>
                        </div>

                        <div class="hv-sref-compare">
                            <div class="hv-sref-col">
                                <div class="hv-sref-sec-hdr">Thuộc tính cơ bản</div>
                                <div class="hv-sref-stat-list">${renderStatRows(sg.statLines)}</div>
                                <div class="hv-sref-sec-hdr">Kỹ năng Ấn Ký</div>
                                <div class="hv-sref-skill-list">
                                    ${renderSkillRow(sg.skill1Code, sg.skill1Name, sg.skill1Grade, sg.skill1Desc)}
                                    ${sg.skill2Code ? renderSkillRow(sg.skill2Code, sg.skill2Name, sg.skill2Grade, sg.skill2Desc) : ''}
                                </div>
                            </div>

                            <div class="hv-sref-arrow-mid" aria-hidden="true">»</div>

                            <div class="hv-sref-col">
                                ${pend ? `
                                    <div class="hv-sref-sec-hdr">Thuộc tính cơ bản</div>
                                    <div class="hv-sref-stat-list">${renderStatRows(pend.statLines)}</div>
                                    <div class="hv-sref-sec-hdr">Kỹ năng Ấn Ký</div>
                                    <div class="hv-sref-skill-list">
                                        ${renderSkillRow(pend.skill1Code, pend.skill1Name, pend.skill1Grade, pend.skill1Desc)}
                                        ${pend.skill2Code ? renderSkillRow(pend.skill2Code, pend.skill2Name, pend.skill2Grade, pend.skill2Desc) : ''}
                                    </div>
                                ` : `
                                    <div class="hv-sref-sec-hdr">Thuộc tính cơ bản</div>
                                    <div class="hv-sref-empty-right">
                                        <span style="font-size:22px;">🔮</span>
                                        <span>Chạm <strong>Đúc lại</strong> để xem trước thuộc tính &amp; kỹ năng mới</span>
                                    </div>
                                `}
                            </div>
                        </div>

                        <div class="hv-sref-footer-zone">
                            <div class="hv-sref-pity-text">
                                Đúc lại ${pityRemain} lần sẽ xuất hiện kỹ năng hiếm
                                <button type="button" class="hv-sref-view-link" id="btnSrefViewSkills">Xem kỹ năng</button>
                            </div>

                            ${showSkillCodex ? `
                                <div class="hv-sref-codex-box">
                                    ${catalog.map(t => `
                                        <div class="hv-sref-codex-item">
                                            ${t.icon} <strong>${escapeHtml(t.name)}</strong>: ${escapeHtml((t.gradeDescriptions || [])[Math.max(0, Math.min(3, (sg.gradeTier >= 5 ? 3 : sg.gradeTier - 1)))] || t.summary)}
                                        </div>
                                    `).join('')}
                                </div>
                            ` : ''}

                            <div class="hv-sref-cost-row">
                                <div class="hv-sref-cost-pill${enoughEss ? '' : ' lack'}" title="Mảnh Ấn Ký: hiện có / yêu cầu">
                                    <span style="display:inline-flex;">${renderItemIcon('SIGIL_SHARD', 16)}</span>
                                    <span>${fmtCompact(p.sigilShards || 0)}/${fmtCompact(essNeed)}</span>
                                </div>
                                <div class="hv-sref-cost-pill${enoughGold ? '' : ' lack'}" title="Vàng: hiện có / yêu cầu">
                                    <span>🪙</span>
                                    <span>${fmtCompact(p.gold || 0)}/${fmtCompact(goldNeed)}</span>
                                </div>
                            </div>

                            <div class="hv-sref-pity-bar" title="Tiến độ bảo hiểm kỹ năng hiếm: ${pity}/${pityMax}">
                                <div class="hv-sref-pity-fill" style="width:${pityPct}%;"></div>
                                <span class="hv-sref-pity-num">${pity}/${pityMax}</span>
                            </div>

                            <div class="hv-sref-btn-row">
                                <button type="button" class="hv-upg-btn green" id="btnSrefRoll" ${canRoll ? '' : 'disabled'}>Đúc lại</button>
                                <button type="button" class="hv-upg-btn green" id="btnSrefSave" ${pend ? '' : 'disabled'}>Lưu</button>
                            </div>

                            <div class="hv-sref-lucky-row">
                                <label style="display:inline-flex;align-items:center;gap:6px;cursor:pointer;">
                                    <input type="checkbox" id="chkSrefLucky" ${luckyMode ? 'checked' : ''}>
                                    <span>Đúc Lại May Mắn</span>
                                </label>
                                <button type="button" class="hv-sref-lucky-q" id="btnSrefLuckyHelp" title="Thông tin Đúc Lại May Mắn">?</button>
                            </div>

                            ${showLuckyHelp ? `
                                <div class="hv-sref-help-pop" style="margin-top:6px;margin-bottom:0;">
                                    <strong>🍀 Đúc Lại May Mắn:</strong> Tốn <strong>×2</strong> Tinh Hoa &amp; Vàng nhưng tăng mạnh tỷ lệ xuất hiện kỹ năng bậc cao nhất (<strong>80%</strong>) và cộng <strong>+2 điểm</strong> tiến độ bảo hiểm mỗi lần đúc!
                                </div>
                            ` : ''}
                        </div>
                    </div>
                </div>
                <div class="hv-upg-hint">Nhấp vào chỗ trống để đóng</div>
            </div>
        `;

        backdrop.onclick = (e) => {
            if (e.target === backdrop || e.target.classList.contains('hv-upg-wrap') || e.target.classList.contains('hv-upg-hint')) {
                closeComicUpgradeModal();
            }
        };
        document.getElementById('btnSrefHelp').onclick = () => { showHelp = !showHelp; render(); };
        document.getElementById('btnSrefLuckyHelp').onclick = () => { showLuckyHelp = !showLuckyHelp; render(); };
        document.getElementById('btnSrefViewSkills').onclick = () => { showSkillCodex = !showSkillCodex; render(); };
        document.getElementById('chkSrefLucky').onchange = (e) => { luckyMode = Boolean(e.target.checked); render(); };

        const btnRoll = document.getElementById('btnSrefRoll');
        if (btnRoll && canRoll) {
            btnRoll.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.reforgeSigil(sg.id, luckyMode);
                    showToast(res.message);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        }
        const btnSave = document.getElementById('btnSrefSave');
        if (btnSave && pend) {
            btnSave.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.saveSigilReforge(sg.id);
                    showToast(res.message);
                    await refreshState();
                    render();
                } catch (e) { showToast(e.message, true); }
            });
        }
    };

    render();
    backdrop.style.display = 'flex';
}

function openSigilPickerPopup(hero, slotIndex) {
    if (hasHvbvUi()) {
        // Giao diện gốc HVBV: Danh sách Ấn Ký (UIMyHeroRune)
        openHvbvRuneList(hero, slotIndex, {
            onGetMore: () => openCraftSigilPopup(),
            onOpenDetail: (id) => openSigilDetailModal(id, hero, slotIndex)
        });
        return;
    }
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');

    let gradeFilter = 'ALL';
    let selectedId = null;

    const render = () => {
        const prevGrid = body.querySelector('.hv-talent-grid');
        const prevScroll = prevGrid ? prevGrid.scrollTop : 0;
        const latestHero = findHero(hero.id) || hero;
        const equippedSigil = (latestHero.sigils || []).find(s => s.slotIndex === slotIndex) || null;
        const unequipped = (state.data?.sigils || [])
            .filter(sg => !sg.equippedHeroId)
            .sort((a, b) => (b.gradeTier - a.gradeTier) || a.typeName.localeCompare(b.typeName));
        const filtered = gradeFilter === 'ALL' ? unequipped : unequipped.filter(sg => sg.grade === gradeFilter);
        if (!filtered.some(sg => sg.id === selectedId)) {
            selectedId = filtered[0]?.id || null;
        }
        const sel = filtered.find(sg => sg.id === selectedId) || null;
        titleEl.textContent = `Chọn Ấn Ký • Ô ${slotIndex + 1} (${latestHero.name})`;

        body.innerHTML = `
            <div class="hv-talent-picker-top">
                <div class="hv-talent-cat-filters">
                    <button type="button" class="hv-tcat-btn${gradeFilter === 'ALL' ? ' active' : ''}" data-sgf="ALL">Tất cả</button>
                    <button type="button" class="hv-tcat-btn${gradeFilter === 'GOLD' ? ' active' : ''}" data-sgf="GOLD">Vàng</button>
                    <button type="button" class="hv-tcat-btn${gradeFilter === 'RED' ? ' active' : ''}" data-sgf="RED">Đỏ</button>
                    <button type="button" class="hv-tcat-btn${gradeFilter === 'PURPLE' ? ' active' : ''}" data-sgf="PURPLE">Tím</button>
                    <button type="button" class="hv-tcat-btn${gradeFilter === 'BLUE' ? ' active' : ''}" data-sgf="BLUE">Lam</button>
                    <button type="button" class="hv-tcat-btn${gradeFilter === 'GREEN' ? ' active' : ''}" data-sgf="GREEN">Lục</button>
                </div>
            </div>
            ${filtered.length === 0
                ? `<div class="card hv-comic-muted" style="text-align:center;font-size:11.5px;margin-bottom:8px;">Không có Ấn Ký rảnh nào trong túi.</div>`
                : `<div class="hv-talent-grid">
                    ${filtered.map(sg => `
                        <button type="button" class="hv-talent-tile${sel && sg.id === sel.id ? ' selected' : ''}" data-sgid="${sg.id}" style="--tcat-col:${sg.gradeColor};">
                            <span class="hv-talent-tile-ico">${renderSigilIcon(sg.sigilType, sg.grade, 42)}</span>
                            <span class="hv-talent-tile-name">${escapeHtml(sg.typeName.replace('Ấn ', ''))}</span>
                        </button>
                    `).join('')}
                </div>`
            }
            ${sel ? `
                <div class="hv-talent-detail-box" style="border-left-color:${sel.gradeColor};">
                    <div class="row-between" style="gap:6px;margin-bottom:4px;">
                        <strong class="hv-comic-title hv-inline-ico-title" style="font-size:12.5px;">${renderSigilIcon(sel.sigilType, sel.grade, 24)} ${escapeHtml(sel.typeName)}</strong>
                        <span class="hv-comic-next" style="font-size:10.5px;">${escapeHtml(sel.statSummary)}</span>
                    </div>
                    <div class="hv-comic-accent hv-inline-ico-title" style="font-size:11px;margin-top:2px;">${renderTalentIcon(sel.skill1Code, sel.skill1Grade, 18, 'skill')} <span><strong>${escapeHtml(sel.skill1Name)} ${talentRoman(sel.skill1Grade)}:</strong> ${escapeHtml(sel.skill1Desc)}</span></div>
                    ${sel.skill2Code ? `<div class="hv-comic-accent hv-inline-ico-title" style="font-size:11px;margin-top:3px;">${renderTalentIcon(sel.skill2Code, sel.skill2Grade, 18, 'skill')} <span><strong>${escapeHtml(sel.skill2Name)} ${talentRoman(sel.skill2Grade)}:</strong> ${escapeHtml(sel.skill2Desc)}</span></div>` : ''}
                    <div class="picker-footer" style="margin-top:8px;">
                        <button type="button" class="btn btn-secondary btn-sm" id="btnCancelSigilPick">Đóng</button>
                        ${equippedSigil ? `<button type="button" class="btn btn-danger btn-sm" id="btnUnequipSigilInsidePicker">Tháo</button>` : ''}
                        <button type="button" class="btn btn-gold btn-sm" id="btnConfirmSigilPick">${equippedSigil ? '🔄 Thay đổi' : '⚔️ Trang bị'}</button>
                    </div>
                </div>
            ` : `
                <div class="picker-footer">
                    <button type="button" class="btn btn-secondary btn-sm" id="btnCancelSigilPick">Đóng</button>
                    ${equippedSigil ? `<button type="button" class="btn btn-danger btn-sm" id="btnUnequipSigilInsidePicker">Tháo</button>` : ''}
                </div>
            `}
        `;

        body.querySelectorAll('[data-sgf]').forEach(b => { b.onclick = () => { gradeFilter = b.dataset.sgf || 'ALL'; render(); }; });
        body.querySelectorAll('[data-sgid]').forEach(b => { b.onclick = () => { selectedId = Number(b.dataset.sgid); render(); }; });
        const newGrid = body.querySelector('.hv-talent-grid');
        if (newGrid && prevScroll > 0) newGrid.scrollTop = prevScroll;

        const btnCancel = document.getElementById('btnCancelSigilPick');
        if (btnCancel) btnCancel.onclick = closeItemSelectModal;
        const btnUnequip = document.getElementById('btnUnequipSigilInsidePicker');
        if (btnUnequip && equippedSigil) {
            btnUnequip.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.unequipSigil(latestHero.id, slotIndex);
                    closeItemSelectModal();
                    showToast(`Đã tháo [${equippedSigil.typeName}] trả về Túi Đồ!`);
                    await refreshState();
                } catch (e) { showToast(e.message, true); }
            });
        }
        const btnConfirm = document.getElementById('btnConfirmSigilPick');
        if (btnConfirm && sel) {
            btnConfirm.onclick = () => withActionLock(async () => {
                try {
                    await GameApi.equipSigil(latestHero.id, slotIndex, sel.id);
                    closeItemSelectModal();
                    showToast(`Đã trang bị [${sel.typeName} - ${sel.gradeName}] cho ${latestHero.name}!`);
                    await refreshState();
                } catch (e) { showToast(e.message, true); }
            });
        }
    };

    render();
    modal.style.display = 'flex';
}

function openCraftSigilPopup(onReturn = null) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');

    let selectedType = 'ATTACK';
    let selectedGrade = 'BLUE';

    const render = () => {
        const p = state.data?.profile || { gold: 0, talentEssence: 0 };
        const typeObj = SIGIL_TYPE_CATALOG.find(t => t.code === selectedType) || SIGIL_TYPE_CATALOG[0];
        const gradeObj = SIGIL_CRAFT_GRADES.find(g => g.code === selectedGrade) || SIGIL_CRAFT_GRADES[1];
        const canCraft = p.gold >= gradeObj.gold && p.talentEssence >= gradeObj.essence;

        titleEl.textContent = '🔮 Tiệm Đúc Ấn Ký';
        body.innerHTML = `
            <div class="hv-talent-picker-top" style="margin-bottom:6px;">
                <span class="hv-comic-muted" style="font-size:11px;font-weight:800;">Chọn Loại Ấn Ký:</span>
                <div style="display:flex;gap:4px;">
                    <span class="hv-talent-bal-pill">💠 <strong>${fmtCompact(p.talentEssence || 0)}</strong></span>
                    <span class="hv-talent-bal-pill">🪙 <strong>${fmtCompact(p.gold || 0)}</strong></span>
                </div>
            </div>
            <div class="hv-talent-grid" style="grid-template-columns:repeat(3,1fr);max-height:160px;">
                ${SIGIL_TYPE_CATALOG.map(t => `
                    <button type="button" class="hv-talent-tile${t.code === selectedType ? ' selected' : ''}" data-cstype="${t.code}" style="--tcat-col:${t.color};">
                        <span class="hv-talent-tile-ico">${renderSigilIcon(t.code, selectedGrade, 40)}</span>
                        <span class="hv-talent-tile-name">${escapeHtml(t.name)}</span>
                    </button>
                `).join('')}
            </div>
            <div class="hv-qm-grade-row">
                <span class="hv-comic-muted" style="font-size:10.5px;font-weight:800;">Phẩm chất đúc:</span>
                <div class="hv-talent-cat-filters">
                    ${SIGIL_CRAFT_GRADES.map(g => `
                        <button type="button" class="hv-tcat-btn${g.code === selectedGrade ? ' active' : ''}" data-csgrade="${g.code}">${g.label}</button>
                    `).join('')}
                </div>
            </div>
            <div class="hv-talent-detail-box" style="border-left-color:${gradeObj.color};margin-bottom:8px;">
                <div class="row-between" style="gap:6px;margin-bottom:3px;">
                    <strong class="hv-comic-title hv-inline-ico-title" style="font-size:12.5px;">${renderSigilIcon(typeObj.code, selectedGrade, 24)} ${escapeHtml(typeObj.name)} [${gradeObj.label}]</strong>
                    <span class="hv-comic-next" style="font-size:10.5px;">${gradeObj.essence}💠 + ${fmtCompact(gradeObj.gold)}🪙</span>
                </div>
                <div class="hv-comic-accent" style="font-size:11px;">• ${escapeHtml(typeObj.desc)} • Ngẫu nhiên ${escapeHtml(gradeObj.desc)}</div>
                <div class="hv-comic-muted" style="font-size:10px;margin-top:3px;">Ghép 3 Ấn Ký cùng phẩm để Hợp Thành lên Đỏ / Vàng (mở khóa Kỹ năng 2).</div>
            </div>
            <div class="picker-footer">
                <button type="button" class="btn btn-secondary btn-sm" id="btnCloseCraftSigil">${typeof onReturn === 'function' ? '← Quay lại' : 'Đóng'}</button>
                <button type="button" class="btn btn-gold btn-sm" id="btnExecCraftSigil" ${canCraft ? '' : 'disabled'}>🔮 Đúc Ấn Ký (${gradeObj.essence}💠)</button>
            </div>
        `;

        body.querySelectorAll('[data-cstype]').forEach(b => { b.onclick = () => { selectedType = b.dataset.cstype; render(); }; });
        body.querySelectorAll('[data-csgrade]').forEach(b => { b.onclick = () => { selectedGrade = b.dataset.csgrade; render(); }; });
        const btnClose = document.getElementById('btnCloseCraftSigil');
        if (btnClose) btnClose.onclick = () => {
            if (typeof onReturn === 'function') onReturn();
            else closeItemSelectModal();
        };
        const btnExec = document.getElementById('btnExecCraftSigil');
        if (btnExec && canCraft) {
            btnExec.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.craftSigil(selectedType, selectedGrade);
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

function renderInventorySigilsTab(body, resetScroll = false) {
    const prevScroll = resetScroll ? 0 : (body.querySelector('.hv-bag-frame-scroll')?.scrollTop || 0);
    // Chỉ hiển thị Ấn Ký CHƯA trang bị trong Túi Đồ (tháo khỏi tướng mới trở về túi)
    const allSigils = (state.data?.sigils || [])
        .filter(sg => !sg.equippedHeroId)
        .sort((a, b) => (b.gradeTier - a.gradeTier) || a.typeName.localeCompare(b.typeName));
    const filter = state.invSigilGradeFilter || 'ALL';
    const filtered = filter === 'ALL' ? allSigils : allSigils.filter(sg => sg.grade === filter);
    const p = state.data?.profile || { talentEssence: 0 };

    body.innerHTML = `
        <div class="hv-bag-filter-row" style="justify-content:space-between;align-items:center;">
            <div style="display:flex;gap:3px;flex-wrap:wrap;">
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'ALL' ? ' active' : ''}" data-sinvgr="ALL">Tất cả</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'GOLD' ? ' active' : ''}" data-sinvgr="GOLD">Vàng</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'RED' ? ' active' : ''}" data-sinvgr="RED">Đỏ</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'PURPLE' ? ' active' : ''}" data-sinvgr="PURPLE">Tím</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'BLUE' ? ' active' : ''}" data-sinvgr="BLUE">Lam</button>
                <button type="button" class="btn btn-xs hv-bag-chip${filter === 'GREEN' ? ' active' : ''}" data-sinvgr="GREEN">Lục</button>
                ${sigilShardPill(p)}
            </div>
            <button type="button" class="btn btn-gold btn-xs" id="btnBagCraftSigil">🔮 Đúc (${fmtCompact(p.talentEssence || 0)}💠)</button>
        </div>
        <div class="hv-bag-frame-scroll">
            <div class="hv-bag-frame">
                ${filtered.length === 0
                    ? '<div class="hv-bag-empty">Không có Ấn Ký chưa trang bị nào trong nhóm này. Bấm <strong>🔮 Đúc</strong> để chế tạo thêm!</div>'
                    : `<div class="hv-bag-grid-5col">
                        ${filtered.map(sg => `
                            <button type="button" class="hv-bag-tile inv-sigil-tile" data-sigilid="${sg.id}"
                                style="--tile-tone:${sg.gradeColor};"
                                title="${escapeHtml(sg.typeName)} • ${escapeHtml(sg.statSummary)}">
                                ${sg.canSynthesize ? '<span class="hv-bag-ribbon" style="background:#eab308;color:#1f0d00;">Hợp!</span>' : ''}
                                <span class="hv-bag-ico">${renderSigilIcon(sg.sigilType, sg.grade, 46)}</span>
                                <span class="hv-bag-qty" style="font-size:9.5px;left:2px;right:2px;text-align:center;">${escapeHtml(sg.typeName.replace('Ấn ', ''))}</span>
                            </button>
                        `).join('')}
                    </div>`
                }
            </div>
        </div>
    `;

    body.querySelectorAll('[data-sinvgr]').forEach(btn => {
        btn.onclick = () => {
            state.invSigilGradeFilter = btn.dataset.sinvgr || 'ALL';
            renderInventorySigilsTab(body, true);
        };
    });
    body.querySelectorAll('.inv-sigil-tile').forEach(tile => {
        tile.onclick = () => {
            openSigilDetailModal(Number(tile.dataset.sigilid), null, null);
        };
    });
    if (prevScroll > 0) {
        const sc = body.querySelector('.hv-bag-frame-scroll');
        if (sc) sc.scrollTop = prevScroll;
    }
    const btnCraft = document.getElementById('btnBagCraftSigil');
    if (btnCraft) btnCraft.onclick = () => openCraftSigilPopup(() => {
        closeItemSelectModal();
        renderInventoryModal();
    });
}

export {
    openInventoryModal, renderInventoryEquipmentTab, renderInventoryTalentsTab, openSigilDetailModal,
    openSigilPickerPopup, openCraftSigilPopup, renderInventorySigilsTab
};
