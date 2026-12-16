// Classic — UICall giữ nguyên giao diện APK nhưng khóa các pool chưa xác minh.
// Không gọi SummonService prototype để tránh cấp nhầm 19 tướng cũ vào roster gốc.

import { openHvbvScreen } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { showToast } from '../core/state.js';

const BANNERS = [
    { btn: 'Button_select', text: 'Text_nomel_call', bannerId: 1, label: 'Cơ bản' },
    { btn: 'Button_select_high', text: 'Text_high_call', bannerId: 5, label: 'Cao cấp' },
    { btn: 'Button_select_friend', text: 'Text_friend_call', bannerId: 3, label: 'Tình bạn' },
];

function poolHeroCount(catalog, dropIds = []) {
    const ids = new Set();
    for (const dropId of dropIds) {
        for (const row of catalog.dropPools?.[String(dropId)] || []) {
            if (Number(row.type) === 1) ids.add(Number(row.itemId));
        }
    }
    return ids.size;
}

function costLabel(cost) {
    if (!cost) return 'Miễn phí';
    const itemNames = {
        1002: 'Vé triệu hồi thường',
        1003: 'Vé triệu hồi cao cấp',
        8027: 'Điểm tình bạn',
        8002: 'Kim cương'
    };
    return `${cost.count} ${itemNames[cost.itemId] || `vật phẩm #${cost.itemId}`}`;
}

export async function openSummon() {
    const ui = await openHvbvScreen('UICall', { touchClose: false });

    [
        'Button_recommend', 'Button_mark', 'Button_gift', 'Panel_gift_effect',
        'ListView_choose', 'CheckBox_jump', 'Image_call_title', 'Text_call_num',
        'Text_2', 'Imaget_call_one_show', 'Imaget_call_ten_show', 'Image_sale',
        'Panel_first_reward', 'Image_expends', 'Imaget_call_one_bg',
        'Imaget_call_ten_bg', 'Image_boxfull', 'Button_box'
    ].forEach(name => ui.all(name).forEach(element => ui.hide(element)));

    ui.all('Button_back').forEach(button => ui.click(button, () => ui.close()));

    BANNERS.forEach(banner => {
        ui.text(banner.text, banner.label);
        ui.all(banner.btn).forEach(button => {
            button.style.filter = 'grayscale(1) brightness(.65)';
            button.style.pointerEvents = 'none';
        });
    });

    ['Button_call_one', 'Button_call_ten'].forEach(name => {
        ui.all(name).forEach(button => {
            button.style.filter = 'grayscale(1) brightness(.65)';
            button.style.pointerEvents = 'none';
        });
    });

    ui.text('Text_call_ten', 'Chưa khả dụng');
    ui.text('Text_friend_recruit10', 'Chưa khả dụng');
    ui.text('Text_1',
        'Các lượt triệu hồi ngẫu nhiên đang được xác minh theo APK. Phần thưởng triệu hồi đầu tiên cố định vẫn khả dụng.');

    try {
        const [collection, catalog] = await Promise.all([
            GameApi.getOriginalHeroCollection(),
            GameApi.getOriginalHeroSummonCatalog()
        ]);
        const bannerById = new Map(catalog.banners.map(banner => [Number(banner.id), banner]));
        const normal = bannerById.get(1);
        const normalTen = bannerById.get(2);
        const premium = bannerById.get(5);
        const premiumTen = bannerById.get(6);
        const friend = bannerById.get(3);
        const friendTen = bannerById.get(4);

        BANNERS.forEach(entry => {
            const banner = bannerById.get(entry.bannerId);
            const count = poolHeroCount(catalog, banner?.dropIds || []);
            ui.text(entry.text, `${entry.label} · ${count} tướng trong pool`);
        });
        ui.text('Text_call_ten', `Thường x10: ${costLabel(normalTen?.itemCost)}`);
        ui.text('Text_friend_recruit10', `Tình bạn x10: ${costLabel(friendTen?.itemCost)}`);
        ui.text('Text_rate', `Đã sở hữu ${collection.ownedHeroes}/${collection.totalHeroes} tướng gốc`);
        ui.text('Text_1',
            `Pool APK: Thường ${poolHeroCount(catalog, normal?.dropIds || [])}, ` +
            `Cao cấp ${poolHeroCount(catalog, premium?.dropIds || [])}, ` +
            `Tình bạn ${poolHeroCount(catalog, friend?.dropIds || [])} tướng. ` +
            `Chi phí: Thường ${costLabel(normal?.itemCost)}/${costLabel(normalTen?.itemCost)}; ` +
            `Cao cấp ${costLabel(premium?.itemCost)} hoặc ${costLabel(premium?.alternativeCost)} ` +
            `(x10: ${costLabel(premiumTen?.itemCost)} hoặc ${costLabel(premiumTen?.alternativeCost)}); ` +
            `Tình bạn ${costLabel(friend?.itemCost)}/${costLabel(friendTen?.itemCost)}. ` +
            'Tạm khóa lượt quay để xác minh thuật toán bảo hiểm và các lượt thưởng đặc biệt.');

        // TAB_Guide xác nhận lượt đầu là phần thưởng cố định: chỉ cấp đúng một lần,
        // không mở nhầm pool ngẫu nhiên hoặc cấp tướng prototype.
        if (Number(collection.ownedHeroes) === 0) {
            ui.text('Text_call_one', 'Nhận tướng đầu tiên · Miễn phí');
            ui.all('Button_call_one').forEach(button => {
                button.style.filter = '';
                button.style.pointerEvents = 'auto';
                button.disabled = false;
            });
            let claimingFirstSummon = false;
            ui.click('Button_call_one', async () => {
                if (claimingFirstSummon) return;
                claimingFirstSummon = true;
                ui.all('Button_call_one').forEach(button => { button.disabled = true; button.style.pointerEvents = 'none'; });
                try {
                    const reward = await GameApi.grantOriginalHeroTutorialFirstSummon();
                    const refreshed = await GameApi.getOriginalHeroCollection();
                    ui.text('Text_rate', `Đã sở hữu ${refreshed.ownedHeroes}/${refreshed.totalHeroes} tướng gốc`);
                    ui.text('Text_1', `Đã nhận ${reward.name} theo phần thưởng hướng dẫn gốc (tướng ID ${reward.originalHeroId}). Vào Bày Trận để xếp tướng.`);
                    ui.text('Text_call_one', 'Đã nhận tướng đầu tiên');
                    showToast(`Đã nhận ${reward.name}. Hãy vào Bày Trận để xếp đội hình.`);
                } catch (error) {
                    showToast(error.message || 'Không nhận được tướng đầu tiên', true);
                    ui.all('Button_call_one').forEach(button => { button.disabled = false; button.style.pointerEvents = 'auto'; });
                } finally {
                    claimingFirstSummon = false;
                }
            });
        }
    } catch (error) {
        ui.text('Text_rate', 'Không tải được dữ liệu kho tướng gốc');
        showToast(error.message || 'Không tải được kho tướng', true);
    }

    return ui;
}
