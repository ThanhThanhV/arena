// Module app/bag-shop.js — Modal Túi đồ tổng, xác nhận dùng vật phẩm, Cửa hàng

import { GameApi } from '../api.js?v=hvbv125';
import { renderItemIcon } from '../item-icons.js?v=hvbv148';
import { assetLoader, escapeHtml, findHero, fmtCompact, fmtNum, refreshState, showToast, state, withActionLock } from './core.js';
import { renderHeroModal } from './hero-modal.js';
import { openChestSelectorForItem } from './pickers.js';
import { openComicConfirmModal } from './awaken-modals.js';
import { renderInventoryEquipmentTab, renderInventorySigilsTab, renderInventoryTalentsTab } from './inventory.js';
import { renderInventoryRelicsTab } from './relics.js';
import { dockScreen } from './shell.js';
import { hasHvbvUi, renderHvbvBag } from './hvbv-bag-ui.js';
import { openCraftSigilPopup } from './inventory.js';
import { openCraftTalentPopup, openQuickMergeTalentModal } from './upgrade-modals.js';


function renderInventoryModal(resetScroll = false) {
    if (!hasHvbvUi()) {
        renderInventoryModalLegacy(resetScroll);
        return;
    }
    // Giao diện gốc HVBV: Túi Đồ (UIBag) phủ lên; nội dung cũ vẫn dựng ẩn bên dưới để chuyển lệnh bấm
    if (state.inventoryTab === 'talents') state.inventoryTab = 'items';
    state.equipSlotFilter = 'ALL';
    state.invRelicGradeFilter = 'ALL';
    renderInventoryModalLegacy(resetScroll);
    renderHvbvBag({
        onSwitchTab: (tab) => { state.inventoryTab = tab; state.selectedInvItemCode = null; renderInventoryModal(true); },
        openQuickMerge: () => openQuickMergeTalentModal('ALL', () => renderInventoryModal()),
        openSkillShop: () => openCraftTalentPopup(),
        openCraftSigil: () => openCraftSigilPopup(),
        rerender: () => renderInventoryModal()
    });
}

function renderInventoryModalLegacy(resetScroll = false) {
    const inv = state.inventoryData;
    const body = document.getElementById('inventoryModalBody');
    const prevBagScroll = resetScroll ? 0 : (body?.querySelector('.hv-bag-frame-scroll')?.scrollTop || 0);
    const itemsList = inv?.items || [];
    const activeShards = (inv?.heroShards || []).filter(s => s.shards > 0);
    const equipList = state.data?.equipments || [];
    const hasShardReady = activeShards.some(s => s.shards >= 50);

    const btnItems = document.getElementById('invTabBtnItems');
    const btnShards = document.getElementById('invTabBtnShards');
    const btnEquip = document.getElementById('invTabBtnEquip');
    const btnTalents = document.getElementById('invTabBtnTalents');
    const btnSigils = document.getElementById('invTabBtnSigils');
    const btnRelics = document.getElementById('invTabBtnRelics');
    const talentItems = state.data?.talentItems || [];
    const hasTalentMerge = talentItems.some(ti => !ti.equippedHeroId && ti.canMerge);
    const sigilItems = state.data?.sigils || [];
    const hasSigilSynth = sigilItems.some(sg => !sg.equippedHeroId && sg.canSynthesize);
    const relicItems = state.data?.relics || [];
    const hasRelicStarUp = relicItems.some(r => !r.equippedHeroId && r.canStarUp);
    if (btnItems) btnItems.innerHTML = `Vật phẩm`;
    if (btnEquip) btnEquip.innerHTML = `Trang bị`;
    if (btnTalents) btnTalents.innerHTML = `Thiên phú${hasTalentMerge ? '<span class="notif-dot"></span>' : ''}`;
    if (btnSigils) btnSigils.innerHTML = `Ấn ký${hasSigilSynth ? '<span class="notif-dot"></span>' : ''}`;
    if (btnRelics) btnRelics.innerHTML = `Bảo khí${hasRelicStarUp ? '<span class="notif-dot"></span>' : ''}`;
    if (btnShards) btnShards.innerHTML = `Mảnh${hasShardReady ? '<span class="notif-dot"></span>' : ''}`;

    document.querySelectorAll('.subtab-btn[data-invtab]').forEach(b => {
        b.classList.toggle('active', b.dataset.invtab === state.inventoryTab);
    });

    if (state.inventoryTab === 'equipment') {
        renderInventoryEquipmentTab(body, resetScroll);
        return;
    }

    if (state.inventoryTab === 'talents') {
        renderInventoryTalentsTab(body, resetScroll);
        return;
    }

    if (state.inventoryTab === 'sigils') {
        renderInventorySigilsTab(body, resetScroll);
        return;
    }

    if (state.inventoryTab === 'relics') {
        renderInventoryRelicsTab(body, resetScroll);
        return;
    }

    if (state.inventoryTab === 'shards') {
        if (activeShards.length === 0) {
            body.innerHTML = `<div class="hv-bag-frame-scroll"><div class="hv-bag-frame"><div class="hv-bag-empty">Chưa có mảnh anh hùng nào. Hãy chiêu mộ hoặc mở Rương Mảnh!</div></div></div>`;
            return;
        }
        body.innerHTML = `
            <div class="hv-bag-frame-scroll">
                <div class="hv-bag-frame">
                    <div class="hv-bag-grid-5col">
                        ${activeShards.map(s => {
                            const h = s.heroId ? findHero(s.heroId) : null;
                            const artImg = h ? assetLoader.getHeroAvatar(h.assetKey) : (s.assetKey ? assetLoader.getHeroAvatar(s.assetKey) : null);
                            const pct = Math.min(100, Math.round((s.shards / 50) * 100));
                            const ready = s.shards >= 50;
                            const isUnownedStash = !s.heroId;
                            return `
                                <button type="button" class="hv-bag-tile inv-shard-tile${ready ? ' shard-ready' : ''}" data-heroid="${s.heroId || ''}" data-tcode="${s.templateCode || ''}" data-shards="${s.shards}" data-hname="${escapeHtml(s.name)}"
                                    style="--tile-tone:${ready ? '#ef4444' : (s.rarityColor || '#a855f7')};"
                                    title="${escapeHtml(s.name)}: ${s.shards}/50 mảnh (${isUnownedStash ? 'Chạm để ghép triệu hồi' : 'Chạm để tăng sao'})">
                                    ${ready ? `<span class="hv-bag-ribbon">${isUnownedStash ? 'Ghép' : 'Sử dụng'}</span>` : ''}
                                    ${artImg
                                        ? `<img class="hv-bag-shard-img" src="${artImg.src}" alt="${escapeHtml(s.name)}">`
                                        : `<span class="hv-bag-ico">🧩</span>`}
                                    <span class="hv-bag-qty">${s.shards}/50</span>
                                    <span class="hv-bag-shard-bar"><span style="width:${pct}%"></span></span>
                                </button>
                            `;
                        }).join('')}
                    </div>
                </div>
            </div>
        `;
        body.querySelectorAll('.inv-shard-tile').forEach(card => {
            card.onclick = async () => {
                const hid = card.dataset.heroid ? Number(card.dataset.heroid) : null;
                const tcode = card.dataset.tcode || '';
                const hname = card.dataset.hname || 'Anh Hùng';
                const shardCount = Number(card.dataset.shards || 0);
                if (!hid && tcode) {
                    if (shardCount < 50) {
                        showToast(`Cần đủ 50 mảnh ${hname} để ghép triệu hồi (hiện có ${shardCount}/50).`, true);
                        return;
                    }
                    const ok = await openComicConfirmModal({
                        ribbonPrefix: 'Ghép Mảnh',
                        ribbonAccent: 'Tướng 5★',
                        sectionTitle: 'Triệu hồi từ Mảnh',
                        icon: '⭐',
                        iconBg: 'linear-gradient(180deg,#fef08a,#dc2626)',
                        title: `Ghép 50 Mảnh → ${hname} (5★)`,
                        desc: `Tiêu hao 50 mảnh ${hname} để triệu hồi ngay bản thể anh hùng 5★ vào Kho Anh Hùng.`,
                        note: 'Tướng nhận được ở cấp Lv.1 (5★) và tự động mở khóa trong Sổ Tay.',
                        cancelLabel: 'Đóng',
                        confirmLabel: '✨ Ghép Tướng 5★',
                        confirmTone: 'yellow'
                    });
                    if (!ok) return;
                    withActionLock(async () => {
                        try {
                            const res = await GameApi.fuseHeroShards(tcode);
                            showToast(res.message);
                            state.inventoryData = await GameApi.getInventory();
                            await refreshState();
                            renderInventoryModal();
                        } catch (e) { showToast(e.message, true); }
                    });
                    return;
                }
                const h = findHero(hid);
                if (!h) return;
                document.getElementById('inventoryModal').style.display = 'none';
                state.selectedCodexCode = null;
                state.selectedHeroId = h.id;
                state.heroModalTab = shardCount >= 50 ? 'upgrade' : 'stats';
                state.pickerSlotType = null;
                renderHeroModal(h);
                document.getElementById('heroModal').style.display = 'flex';
            };
        });
        return;
    }

    const selectedItem = state.selectedInvItemCode
        ? (itemsList.find(it => it.code === state.selectedInvItemCode) || null)
        : null;
    state.selectedInvItemCode = selectedItem ? selectedItem.code : null;

    if (itemsList.length === 0) {
        body.innerHTML = `<div class="hv-bag-frame-scroll"><div class="hv-bag-frame"><div class="hv-bag-empty">Túi vật phẩm đang trống. Hãy vượt Tháp, Săn Boss hoặc mua ở Cửa Hàng!</div></div></div>`;
        return;
    }

    const itemsGridHtml = `
        <div class="hv-bag-grid-5col">
            ${itemsList.map(it => {
                const isSel = selectedItem && it.code === selectedItem.code;
                const kind = it.selectionKind || (it.requiresHeroSelection ? 'OWNED_HERO' : 'NONE');
                const isSelector = kind !== 'NONE';
                const tone = (kind === 'EQUIP_SET' || kind === 'SIGIL_TYPE' || kind === 'RELIC_SET')
                    ? '#dc2626'
                    : (isSelector ? '#f59e0b' : '#e11d48');
                return `
                    <button type="button" class="hv-bag-tile inv-item-tile${isSel ? ' selected' : ''}" data-itemcode="${it.code}"
                        style="--tile-tone:${tone};"
                        title="${escapeHtml(it.name)} (x${it.quantity})">
                        <span class="hv-bag-ribbon">${isSelector ? 'Tự chọn' : 'Sử dụng'}</span>
                        <span class="hv-bag-ico">${renderItemIcon(it.code, 44)}</span>
                        <span class="hv-bag-qty">${it.quantity}</span>
                    </button>
                `;
            }).join('')}
        </div>
    `;

    body.innerHTML = `
        <div class="hv-bag-frame-scroll">
            <div class="hv-bag-frame">${itemsGridHtml}</div>
        </div>
    `;

    body.querySelectorAll('.inv-item-tile[data-itemcode]').forEach(tile => {
        tile.onclick = () => {
            const item = itemsList.find(it => it.code === tile.dataset.itemcode);
            if (!item) return;
            state.selectedInvItemCode = item.code;
            renderInventoryModal();
            openBagItemConfirmModal(item);
        };
    });
    if (prevBagScroll > 0) {
        const sc = body.querySelector('.hv-bag-frame-scroll');
        if (sc) sc.scrollTop = prevBagScroll;
    }
}

async function openBagItemConfirmModal(item) {
    if (!item) return;
    const kind = item.selectionKind || (item.requiresHeroSelection ? 'OWNED_HERO' : 'NONE');
    const isSelector = kind !== 'NONE';
    const ctaMap = {
        EQUIP_SET: '🎁 Chọn Bộ Trang Bị',
        SIGIL_TYPE: '🔮 Chọn Ấn Ký Đỏ',
        RELIC_SET: '👑 Chọn Bộ Bảo Khí',
        HERO_5STAR_TEMPLATE: '⭐ Chọn Tướng 5★',
        OWNED_HERO: '🎁 Chọn Mảnh'
    };
    const noteMap = {
        EQUIP_SET: 'Tiếp theo bạn sẽ chọn 1 bộ Trang Bị phẩm Đỏ và nhận trọn bộ 4 món.',
        SIGIL_TYPE: 'Tiếp theo bạn sẽ chọn 1 loại Ấn Ký phẩm Đỏ (kèm 2 kỹ năng bậc II–III).',
        RELIC_SET: 'Tiếp theo bạn sẽ chọn 1 bộ Bảo Khí phẩm Đỏ (Truyền Thuyết) đủ 4 món.',
        HERO_5STAR_TEMPLATE: 'Tiếp theo bạn sẽ chọn 1 anh hùng 5★ (SSR) bất kỳ để nhận ngay 50 Mảnh.',
        OWNED_HERO: 'Tiếp theo bạn sẽ chọn anh hùng muốn nhận Mảnh từ rương này.'
    };
    const ok = await openComicConfirmModal({
        ribbonPrefix: 'Xác nhận',
        ribbonAccent: isSelector ? 'Mở Túi' : 'Sử dụng',
        sectionTitle: 'Thông tin vật phẩm',
        icon: renderItemIcon(item.code, 44),
        iconBg: (kind === 'EQUIP_SET' || kind === 'SIGIL_TYPE' || kind === 'RELIC_SET')
            ? 'linear-gradient(180deg,#fca5a5,#dc2626)'
            : (isSelector ? 'linear-gradient(180deg,#fef08a,#f59e0b)' : 'linear-gradient(180deg,#fda4af,#e11d48)'),
        title: `${item.name} (x${item.quantity})`,
        desc: item.description,
        note: noteMap[kind] || 'Sử dụng 1 vật phẩm từ Túi Đồ và nhận thưởng ngay lập tức.',
        cancelLabel: 'Đóng',
        confirmLabel: ctaMap[kind] || '✨ Sử Dụng',
        confirmTone: 'yellow'
    });
    if (!ok) return;

    if (openChestSelectorForItem(item)) {
        return;
    }
    withActionLock(async () => {
        try {
            const res = await GameApi.openInventoryItem(item.code, null);
            showToast(res.message);
            state.inventoryData = await GameApi.getInventory();
            await refreshState();
            renderInventoryModal();
        } catch (e) { showToast(e.message, true); }
    });
}

async function openShopModal() {
    state.shopData = await GameApi.getShop();
    renderShopModal();
    dockScreen('shop');
}

// Epic 12 / BL-56 — kệ hàng 3 cột như bản gốc: tag giảm giá, icon, tên, "Hạn mua", giá; hết hàng đóng dấu "Đã bán hết".
function renderShopOfferList(container, offers, btnClass) {
    if (!offers || offers.length === 0) {
        container.innerHTML = '<div class="hv-shop-empty">Hiện chưa có vật phẩm nào. Hãy thử làm mới cửa hàng!</div>';
        return;
    }
    container.innerHTML = `<div class="hv-shelf-grid">${offers.map((o, idx) => {
        const isRedGift = String(o.code || '').includes('_BOX');
        const tone = isRedGift ? '#dc2626' : (idx % 3 === 0 ? '#7c3aed' : (idx % 3 === 1 ? '#0ea5e9' : '#f59e0b'));
        const limit = o.purchaseLimit || 1;
        const bought = o.purchased ? limit : 0;
        return `
            <button type="button" class="hv-shelf-item ${btnClass}${o.purchased ? ' sold-out' : ''}" data-code="${o.code}" ${o.purchased ? 'disabled' : ''}
                    title="${escapeHtml(o.name)} — ${escapeHtml(o.description || '')}">
                ${o.discountPct ? `<span class="hv-shelf-tag">${o.discountPct}%</span>` : ''}
                <span class="hv-shelf-icon" style="--tile-tone:${tone};">${renderItemIcon(o.code, 40)}</span>
                ${o.purchased ? '<span class="hv-shelf-stamp">Đã bán hết</span>' : ''}
                <span class="hv-shelf-limit">Hạn mua <b>${bought}/${limit}</b></span>
                <span class="hv-shelf-name">${escapeHtml(o.name)}</span>
                <span class="hv-shelf-price">${o.currencyIcon} ${fmtCompact(o.price)}</span>
            </button>`;
    }).join('')}</div>`;
}

function renderShopModal() {
    const shop = state.shopData;
    if (!shop) return;

    document.querySelectorAll('[data-shoptab]').forEach(b => {
        b.classList.toggle('active', b.dataset.shoptab === state.shopTab);
    });

    const isSoul = state.shopTab === 'soul';
    const titleEl = document.getElementById('shopBannerTitle');
    const subEl = document.getElementById('shopBannerSub');
    if (titleEl) titleEl.textContent = isSoul ? 'Tiệm Linh Hồn' : 'Tiệm Học Viện';
    if (subEl) subEl.textContent = isSoul
        ? 'Dùng Xu Linh Hồn đổi Mảnh Tướng SSR & vật phẩm hiếm'
        : 'Đang bán vật phẩm ưu đãi giới hạn hôm nay';

    const p = state.data.profile;
    document.getElementById('shopBalanceStrip').innerHTML = `
        <span class="hv-shop-bal-pill" title="Vàng: ${fmtNum(p.gold)}">🪙 <strong>${fmtCompact(p.gold)}</strong></span>
        <span class="hv-shop-bal-pill" title="Kim Cương: ${fmtNum(p.gems)}">💎 <strong>${fmtCompact(p.gems)}</strong></span>
        <span class="hv-shop-bal-pill" title="Xu Linh Hồn: ${fmtNum(p.soulCoins)}">👻 <strong>${fmtCompact(p.soulCoins)}</strong></span>
        <span class="hv-shop-bal-pill" title="Tinh Hoa Thiên Phú: ${fmtNum(p.talentEssence || 0)}">💠 <strong>${fmtCompact(p.talentEssence || 0)}</strong></span>
    `;

    const refreshLbl = document.getElementById('shopRefreshLabel');
    const tokens = shop.freeRefreshTokens ?? 0;
    if (refreshLbl) {
        refreshLbl.textContent = tokens > 0 ? `Miễn phí (${tokens}/${shop.freeRefreshLimit})` : `${shop.paidRefreshGems}💎`;
    }
    if (subEl && !isSoul) {
        const s = Math.max(0, Math.round(shop.secondsToNextFreeRefresh || 0));
        const hms = `${String(Math.floor(s / 3600)).padStart(2, '0')}:${String(Math.floor((s % 3600) / 60)).padStart(2, '0')}:${String(s % 60).padStart(2, '0')}`;
        subEl.textContent = `Lượt đã làm mới: ${shop.refreshesUsedToday}/${shop.maxDailyRefreshes || 100}`
            + (tokens < shop.freeRefreshLimit ? ` • Hồi lượt miễn phí sau ${hms}` : '');
    }

    const offers = isSoul ? shop.soulOffers : shop.generalOffers;
    const body = document.getElementById('shopModalBody');
    const shopScroll = body?.closest('.hv-shop-scroll');
    const prevShopTop = shopScroll ? shopScroll.scrollTop : 0;
    renderShopOfferList(body, offers, 'btn-buy-offer');
    if (shopScroll && prevShopTop > 0) shopScroll.scrollTop = prevShopTop;

    body.querySelectorAll('.btn-buy-offer').forEach(btn => {
        btn.onclick = () => withActionLock(async () => {
            const offer = offers.find(o => o.code === btn.dataset.code);
            if (!offer || offer.purchased) return;
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Xác nhận',
                ribbonAccent: 'Mua Hàng',
                sectionTitle: 'Thông tin giao dịch',
                icon: renderItemIcon(offer.code, 44),
                iconBg: 'linear-gradient(180deg,#fef08a,#f59e0b)',
                title: offer.name,
                desc: offer.description,
                note: `Chi phí: ${fmtNum(offer.price)} ${offer.currencyIcon} — Bạn có chắc muốn mua vật phẩm này?`,
                cancelLabel: 'Hủy',
                confirmLabel: `Mua (${fmtCompact(offer.price)}${offer.currencyIcon})`,
                confirmTone: 'yellow'
            });
            if (!ok) return;
            try {
                const res = await GameApi.buyShopOffer(btn.dataset.code);
                showToast(res.message);
                await refreshState();
                state.shopData = await GameApi.getShop();
                renderShopModal();
            } catch (e) { showToast(e.message, true); }
        });
    });
}

export {
    renderInventoryModal, openShopModal, renderShopOfferList, renderShopModal
};
