// Classic — Shop Đặc Biệt chuẩn UI hệ thống CSB gốc:
//  - Danh sách dọc chuẩn Shop Sự Kiện (UIActivityExchange.csb — Panel_list 1 cột dọc)
//  - Hộp quà tự chọn chuẩn hệ thống (UITipsSelect.csb — openTipsSelectModal)
//  - Mua Ấn Ký Vàng ngẫu nhiên chuẩn hệ thống (UIShopBuy.csb — openShopBuyModal)
//  - Popup nhận thưởng chuẩn hệ thống (UIReward.csb — openRewardModal)

import { GameApi } from '../core/api.js';
import { openRewardModal, openShopBuyModal, openTipsSelectModal } from '../core/confirm.js';
import { fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';
import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { playButtonClick, playRewardSfx } from '../engine/audio.js';

const ICON_ITEM = '/classic-game/res/icon/Item/item_';

let activeSpecialShopUi = null;

export function closeSpecialShop() {
    if (activeSpecialShopUi) {
        const ref = activeSpecialShopUi;
        activeSpecialShopUi = null;
        ref.close();
    }
}

/** Mở Shop Đặc Biệt chuẩn danh sách dọc UIActivityExchange.csb từ Topmenu sảnh. */
export async function openSpecialShop() {
    closeSpecialShop();
    let data;
    try {
        data = await GameApi.getSpecialShop();
    } catch (e) {
        showToast(e.message || 'Không tải được Shop Đặc Biệt', true);
        return null;
    }

    const ui = await openHvbvScreen('UIActivityExchange', { touchClose: false, zIndex: 1320 });
    activeSpecialShopUi = ui;

    ui.hide('Panel_list');
    ui.hide('Panel_item');

    // Nút Quay lại chuẩn HVBV (common_60.png ở góc dưới trái giống UIForceMain / UIActivity)
    const backBtn = document.createElement('button');
    backBtn.type = 'button';
    backBtn.className = 'hvu hvu-btn hvu-clickable';
    backBtn.dataset.n = 'Button_back';
    backBtn.title = 'Quay lại';
    backBtn.style.cssText = `left:12px;bottom:112px;width:124px;height:66px;background:url('${uiTex('common_60.png')}') center/contain no-repeat;z-index:40`;
    backBtn.onclick = (ev) => {
        ev.stopPropagation();
        playButtonClick();
        closeSpecialShop();
    };
    (ui.el('Panel_root1') || ui.root).appendChild(backBtn);

    // Thanh hiển thị số dư Kim Cương góc dưới phải dùng khung common_320.png chuẩn hệ thống
    const balWrap = document.createElement('div');
    balWrap.className = 'hvu';
    balWrap.style.cssText = `right:20px;bottom:122px;width:230px;height:46px;display:flex;align-items:center;justify-content:center;gap:8px;`
        + `background:url('${uiTex('common_320.png')}') center/100% 100% no-repeat;z-index:40;pointer-events:none`;
    balWrap.innerHTML = `<img src="${ICON_ITEM}8002.png" alt="" style="width:32px;height:32px;object-fit:contain">`
        + `<span data-bal style="font:900 22px/1 'HVBV-UTM',sans-serif;color:#fef08a;text-shadow:-1.5px 0 #1f0e04,1.5px 0 #1f0e04,0 -1.5px #1f0e04,0 1.5px #1f0e04">0</span>`;
    (ui.el('Panel_root1') || ui.root).appendChild(balWrap);

    // Chỉnh tiêu đề banner trên cùng rõ ràng (không lộ text đếm ngược 99:99:99 mẫu)
    const lastLbl = ui.el('Text_last_time');
    const lastNum = ui.el('Text_last_time_num');
    if (lastLbl) {
        ui.text(lastLbl, 'SHOP ĐẶC BIỆT');
        lastLbl.style.left = '48px';
        lastLbl.style.bottom = '18px';
        lastLbl.style.width = '220px';
        lastLbl.style.transform = 'none';
        lastLbl.style.textAlign = 'left';
        lastLbl.style.justifyContent = 'flex-start';
        lastLbl.style.color = '#fff7d6';
        lastLbl.style.fontSize = '22px';
        lastLbl.style.textShadow = '-2px 0 #4a2204,2px 0 #4a2204,0 -2px #4a2204,0 2px #4a2204';
    }
    if (lastNum) {
        ui.text(lastNum, `· ${data.products.length} Gói Cao Cấp Tự Chọn`);
        lastNum.style.left = '246px';
        lastNum.style.bottom = '18px';
        lastNum.style.width = '300px';
        lastNum.style.transform = 'none';
        lastNum.style.textAlign = 'left';
        lastNum.style.justifyContent = 'flex-start';
        lastNum.style.color = '#fffbeb';
        lastNum.style.fontSize = '19px';
        lastNum.style.textShadow = '-1.5px 0 #4a2204,1.5px 0 #4a2204,0 -1.5px #4a2204,0 1.5px #4a2204';
    }

    const executePurchase = async (product, choiceId, qty) => {
        let ok = false;
        await withActionLock(async () => {
            try {
                const res = await GameApi.buySpecialShop({
                    categoryId: product.categoryId,
                    choiceId,
                    quantity: qty,
                });
                playRewardSfx();
                showToast(res.message || 'Mua hàng thành công!');
                if (res.overview) data = res.overview;
                render();
                await refreshState({ force: true });
                ok = true;

                const rewardItems = (res.rewards || []).map((r) => ({
                    itemId: r.itemId,
                    name: r.name,
                    icon: `${ICON_ITEM}${r.icon}.png`,
                    quality: r.quality,
                    count: r.count,
                }));
                if (rewardItems.length > 0) {
                    const sigilSub = Array.isArray(res.mintedSigils) && res.mintedSigils.length > 0
                        ? res.mintedSigils.map((s) => `${s.typeName}: ${s.skill1Name}${s.skill2Name ? ' + ' + s.skill2Name : ''}`).slice(0, 3).join(' · ')
                        : (res.message || 'Đã nhận vật phẩm vào túi đồ');
                    await openRewardModal({
                        title: 'SHOP ĐẶC BIỆT',
                        subtitle: sigilSub,
                        items: rewardItems,
                    });
                }
            } catch (e) {
                showToast(e.message || 'Không thể mua vật phẩm', true);
                ok = false;
            }
        });
        return ok;
    };

    const openBuyForProduct = async (product) => {
        const gems = Number(data?.gems || 0);
        if (product.mode === 'RANDOM_SIGIL' || product.mode === 'FIXED_PACK') {
            await openShopBuyModal({
                name: product.name,
                icon: `${ICON_ITEM}${product.icon}.png`,
                quality: product.quality,
                unitPrice: product.priceGems,
                currencyIcon: `${ICON_ITEM}8002.png`,
                currencyName: 'Kim Cương',
                balance: gems,
                minLimit: 1,
                maxLimit: 99,
                confirmLabel: 'Mua',
                onBuy: async (qty) => {
                    await executePurchase(product, null, qty);
                },
            });
            return;
        }

        const picked = await openTipsSelectModal({
            choices: (product.choices || []).map((c) => ({
                choiceId: c.choiceId,
                itemId: c.itemId,
                name: c.name,
                desc: `${c.subtitle}${c.desc ? ' — ' + c.desc : ''}`,
                iconUrl: `${ICON_ITEM}${c.icon}.png`,
                quality: c.quality,
                packCount: c.packCount,
                owned: c.owned,
            })),
            maxQty: 99,
            allowQty: true,
            unitPrice: product.priceGems,
            currencyLabel: 'KC',
            balance: gems,
            confirmLabel: 'Mua',
        });
        if (picked?.choice) {
            await executePurchase(product, picked.choice.choiceId, picked.quantity);
        }
    };

    const render = () => {
        const gems = Number(data?.gems || 0);
        const balNum = balWrap.querySelector('[data-bal]');
        if (balNum) balNum.textContent = fmtCompact(gems);

        const lv = ui.el('ListView_list');
        if (!lv) return;
        lv.innerHTML = '';
        lv.style.display = 'flex';
        lv.style.flexDirection = 'column';
        lv.style.alignItems = 'center';
        lv.style.gap = '6px';
        lv.style.left = '0px';
        lv.style.width = '720px';
        lv.style.bottom = '192px';
        lv.style.height = '696px';
        lv.style.padding = '6px 0 14px';
        lv.style.overflowY = 'auto';

        (data?.products || []).forEach((p) => {
            const cell = ui.clone('Panel_list');
            if (!cell) return;
            const row = cell.root;
            row.dataset.category = p.categoryId;
            row.style.position = 'relative';
            row.style.left = '0px';
            row.style.bottom = 'auto';
            row.style.top = 'auto';
            row.style.width = '720px';
            row.style.height = '166px';
            row.style.flex = '0 0 auto';
            row.style.pointerEvents = 'auto';

            // Tiêu đề hàng trên dải ui_activityexchange_2.png
            const titleEl = cell.el('Text_title');
            if (titleEl) {
                cell.text(titleEl, p.name);
                titleEl.style.width = '340px';
                titleEl.style.textAlign = 'left';
                titleEl.style.justifyContent = 'flex-start';
                titleEl.style.color = '#fff8dc';
            }

            // Cột trái (ListView_front): Giá Kim Cương chuẩn icon item_8002.png
            const frontLv = cell.el('ListView_front');
            if (frontLv) {
                frontLv.innerHTML = '';
                frontLv.style.display = 'flex';
                frontLv.style.alignItems = 'center';
                frontLv.style.justifyContent = 'center';
                frontLv.style.overflow = 'visible';
                const costSlot = document.createElement('div');
                costSlot.style.cssText = 'position:relative;width:110px;height:110px;flex:0 0 auto';
                mountItem(costSlot, itemCell({
                    icon: `${ICON_ITEM}8002.png`,
                    quality: 5,
                    count: fmtCompact(p.priceGems),
                    size: 110,
                }));
                frontLv.appendChild(costSlot);
            }

            // Cột giữa (ListView_later): Hộp quà / vật phẩm đặc biệt
            const laterLv = cell.el('ListView_later');
            if (laterLv) {
                laterLv.innerHTML = '';
                laterLv.style.display = 'flex';
                laterLv.style.alignItems = 'center';
                laterLv.style.justifyContent = 'center';
                laterLv.style.overflow = 'visible';
                const itemSlot = document.createElement('div');
                itemSlot.style.cssText = 'position:relative;width:110px;height:110px;flex:0 0 auto;cursor:pointer';
                mountItem(itemSlot, itemCell({
                    icon: `${ICON_ITEM}${p.icon}.png`,
                    quality: p.quality,
                    count: p.mode === 'RANDOM_SIGIL' ? '1' : (p.mode === 'FIXED_PACK' ? (p.choices?.[0] ? fmtCompact(p.choices[0].packCount) : '1 bộ') : 'Chọn'),
                    size: 110,
                }));
                itemSlot.onclick = (ev) => {
                    ev.stopPropagation();
                    playButtonClick();
                    openBuyForProduct(p);
                };
                laterLv.appendChild(itemSlot);
            }

            // Nhãn bên trên nút Đổi (Text_limit)
            const limEl = cell.el('Text_limit');
            if (limEl) {
                cell.text(limEl, p.badge || 'Tự chọn');
                limEl.style.left = '496px';
                limEl.style.width = '176px';
                limEl.style.transform = 'none';
                limEl.style.justifyContent = 'center';
                limEl.style.textAlign = 'center';
                limEl.style.fontSize = '18px';
                limEl.style.color = '#fef08a';
            }

            cell.hide('Image_none');

            // Nút hành động chuẩn CSB Button_exchange (common_9.png)
            const exBtn = cell.el('Button_exchange');
            if (exBtn) {
                const tx = exBtn.querySelector('.hvu-text');
                const label = p.mode === 'RANDOM_SIGIL' ? 'Mở ngay' : (p.mode === 'FIXED_PACK' ? 'Mua ngay' : 'Chọn mua');
                if (tx) cell.text(tx, label);
                else exBtn.textContent = label;
                exBtn.onclick = (ev) => {
                    ev.stopPropagation();
                    playButtonClick();
                    openBuyForProduct(p);
                };
            }

            lv.appendChild(row);
        });
    };

    render();
    return ui;
}
