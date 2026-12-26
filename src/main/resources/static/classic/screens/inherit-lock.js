// Dấu ô đang Kế Thừa Trang Bị ở màn chi tiết tướng: khung Image_reson, ô trống Image_unlock như UIMyHero.lua,
// thêm ổ khóa common_194 ở góc theo yêu cầu chủ dự án (Q86).

import { uiTex, wrapUi } from '../engine/csb-ui.js';

const layer = (css, img) => {
    const el = document.createElement('div');
    el.className = 'hvu';
    el.style.cssText = css;
    if (img) el.style.backgroundImage = `url('${uiTex(img)}')`;
    return el;
};

/** @param {HTMLElement} panel ô trong CSB @param {boolean} on đang kế thừa @param {boolean} filled ô có đồ */
export function markInherited(panel, on, filled) {
    if (!panel) return;
    const w = parseFloat(panel.style.width) || 96;
    let frame = panel.querySelector('[data-n="Image_reson"]');
    let empty = panel.querySelector('[data-n="Image_unlock"]');
    if (!frame && on) { // Panel_force, Panel_card không có sẵn hai nút này trong CSB
        frame = layer(`left:${w / 2 - 57}px;bottom:${w / 2 - 58}px;width:114px;height:119px`, 'common_394.png');
        frame.dataset.n = 'Image_reson';
        empty = layer(`left:${w / 2 - 55}px;bottom:${w / 2 - 55}px;width:110px;height:110px`, 'common_38.png');
        empty.dataset.n = 'Image_unlock';
        empty.appendChild(layer('left:34px;bottom:34px;width:41px;height:41px', 'common_396.png'));
        panel.append(frame, empty);
    }
    frame?.classList.toggle('hvu-hide', !on);
    empty?.classList.toggle('hvu-hide', !on || filled);
    let lock = panel.querySelector('.hv-inherit-lock');
    if (on && !lock) {
        lock = layer(`left:${w - 27}px;bottom:-6px;width:31px;height:30px;z-index:4`, 'common_194.png');
        lock.classList.add('hv-inherit-lock');
        panel.appendChild(lock);
    }
    lock?.classList.toggle('hvu-hide', !on);
}

/** Dòng "Đang kế thừa trang bị không thể thao tác" thay cho hàng nút trong các bảng UITips*. */
export function inheritedNotice(ui) {
    const row = ui.el('Panel_reson').cloneNode(true);
    row.classList.remove('hvu-hide');
    row.dataset.clone = '1';
    Object.assign(row.style, { position: 'relative', left: '0px', bottom: '0px' });
    const text = wrapUi(row).el('Text_reson');
    if (text) Object.assign(text.style, { color: '#1f6fc4', textShadow: 'none', whiteSpace: 'nowrap' });
    return row;
}
