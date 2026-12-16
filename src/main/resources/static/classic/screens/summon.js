// Classic — UICall giữ nguyên giao diện APK nhưng khóa các pool chưa xác minh.
// Không gọi SummonService prototype để tránh cấp nhầm 19 tướng cũ vào roster gốc.

import { openHvbvScreen } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { showToast } from '../core/state.js';

const BANNERS = [
    { btn: 'Button_select', text: 'Text_nomel_call', label: 'Cơ bản · tạm khóa' },
    { btn: 'Button_select_high', text: 'Text_high_call', label: 'Cao cấp · tạm khóa' },
    { btn: 'Button_select_friend', text: 'Text_friend_call', label: 'Tình bạn · tạm khóa' },
];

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
        'Tạm khóa triệu hồi: pool và tỷ lệ DropID chưa được xác minh đầy đủ theo APK. ' +
        'Không sử dụng dữ liệu của 19 tướng prototype để cấp tướng gốc.');

    try {
        const collection = await GameApi.getOriginalHeroCollection();
        ui.text('Text_rate', `Đã sở hữu ${collection.ownedHeroes}/${collection.totalHeroes} tướng gốc`);
    } catch (error) {
        ui.text('Text_rate', 'Không tải được dữ liệu kho tướng gốc');
        showToast(error.message || 'Không tải được kho tướng', true);
    }

    return ui;
}
