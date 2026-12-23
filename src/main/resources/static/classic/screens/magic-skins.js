// Classic — Thần Khí Ảo Hóa theo bản gốc (UIMagicMagically.lua, UIMagicActivate.lua, TAB_ArtifactTrans).
// Mở khóa là cộng thuộc tính cho toàn đội; mang vào một Thần Khí thì đổi hình dáng và hiệu ứng ra chiêu trong trận.

import { GameApi } from '../core/api.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';
import { openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';

const ICON = '/classic-game/res/icon/';
const css = (el, o) => { if (el) Object.assign(el.style, o); return el; };
const attrIcon = (a) => `${ICON}UIAttribute/attribute_${a.icon}.png`;
/** TAB_Attribute.Percent = 2 là phần vạn. */
export const attrText = (a) => (a.percent === 2 ? `${a.value / 100}%` : Number(a.value).toLocaleString('vi-VN'));

/** Vẽ Thần Khí bằng Spine sanim_<hình dáng>; thiếu Spine thì dùng icon. Trả về đối tượng đổi được x / y / done. */
export async function addArtifactModel(fx, shape, x, y, { scale = 1, locked = false, z = 5 } = {}) {
    if (!fx) return null;
    try {
        const data = await fx.stage.loadData(`sanim_${shape}`);
        const anim = locked && data.findAnimation('black') ? 'black' : 'holdon';
        return fx.stage.addEffect(data, anim, x, y, { scale, loop: true, hold: true, z });
    } catch { return null; }
}

/** UIMagicActivate: hiệu ứng 112 khi mở Ảo Hóa, 99 khi mở Thần Khí. */
export async function openMagicActivate({ name, shape, attrs, skin = true }) {
    let fx = null;
    const ui = await openHvbvScreen('UIMagicActivate', { onClose: () => fx?.dispose() });
    css(ui.text('Text_name', name), { left: '160px', width: '400px', justifyContent: 'center', fontSize: '24px', whiteSpace: 'nowrap' });
    ui.hide('Panel_property');
    css(ui.el('ListView_att'), { display: 'flex', flexDirection: 'row', justifyContent: 'center', gap: '18px', left: '60px', width: '600px' })
        .replaceChildren(...attrs.map((a) => {
            const row = ui.clone('Panel_property');
            css(row.root, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto', width: 'auto', minWidth: '180px' });
            row.img('Image_attribute', attrIcon(a));
            css(row.text('Text_valu', `${a.name}: ${attrText(a)}`), { position: 'relative', left: '38px', whiteSpace: 'nowrap', width: 'auto' });
            return row.root;
        }));
    fx = createUiSpineOverlay(ui.root, 6, 1, { band: [600, 480] });
    fx?.play(skin ? 112 : 99, 360, 905, { anim: 'animation_1', hold: true, z: 6 });
    addArtifactModel(fx, shape, 360, 710, { scale: 0.8, z: 5 });
}

const ROW_H = 330;
const VIEW = { left: 35, bottom: 608, width: 650, height: 640 };
const TOP = 34; // chừa chỗ cho biểu tượng Thần Khí đang mang ở đỉnh vòng đầu tiên

/**
 * @param artifact Thần Khí đang xem ({id, name}); ảo hóa sẽ gắn vào Thần Khí này
 * @param artifacts toàn bộ Thần Khí, để ghi tên cái đang mang
 */
export async function openArtifactSkins(artifact, artifacts, { onChanged, openSmelt }) {
    let data;
    try {
        data = await GameApi.getArtifactSkins();
    } catch (e) {
        showToast(e.message || 'Không tải được Ảo Hóa', true);
        return;
    }
    let fx = null;
    const ui = await openHvbvScreen('UIMagicMagically', { touchClose: false, onClose: () => fx?.dispose() });
    const nameOf = (id) => artifacts.find(a => a.id === id)?.name || '';
    let selected = (data.skins.find(s => s.wornBy === artifact.id) || data.skins.find(s => s.owned) || data.skins[0]).type;
    let costIndex = 0;
    let converting = false; // đang dùng thử nhưng mở khung kích hoạt vĩnh viễn

    ui.img('Image_title', `${ICON}UITitle/title_40.png`);
    ['Panel_left', 'Panel_right', 'Panel_magic_ob_att', 'Panel_get_change', 'Button_left', 'Button_right', 'Panel_task'].forEach(n => ui.hide(n));
    ui.click('Button_back', () => ui.close());
    ui.click('Button_fuse', () => openSmelt(async () => { data = await GameApi.getArtifactSkins(); draw(); }));

    // ---- danh sách hai cột so le
    const list = css(ui.el('ListView_magically'), {
        left: `${VIEW.left}px`, bottom: `${VIEW.bottom}px`, width: `${VIEW.width}px`, height: `${VIEW.height}px`, overflowY: 'auto', overflowX: 'hidden', display: 'block', paddingTop: `${TOP}px`, boxSizing: 'border-box',
    });
    fx = createUiSpineOverlay(ui.el('Panel_action'), 3, 1, { band: [VIEW.bottom, VIEW.height] });
    const rows = data.skins.map((s, i) => {
        const right = i % 2 === 1;
        const box = document.createElement('div');
        box.style.cssText = `position:relative;width:645px;height:${ROW_H}px;flex:0 0 auto`;
        const c = ui.clone(right ? 'Panel_right' : 'Panel_left');
        css(c.root, { left: '0', bottom: '-575px', pointerEvents: 'none' });
        css(c.text('Text_name', s.name), { fontSize: '20px', whiteSpace: 'nowrap', justifyContent: 'center', zIndex: 4 });
        box.appendChild(c.root);
        c.click('Panel_magically', () => { selected = s.type; converting = false; draw(); });
        return { type: s.type, box, c, x: VIEW.left + (right ? 473 : 173), model: null, loading: false };
    });
    list.replaceChildren(...rows.map(r => r.box));
    const place = () => {
        rows.forEach((r, i) => {
            // tâm hình = giữa Panel_magically, đổi từ tọa độ cuộn sang tọa độ khung 720×1280
            const y = VIEW.bottom + VIEW.height - (TOP + i * ROW_H - list.scrollTop) - 183;
            const visible = y > VIEW.bottom - 200 && y < VIEW.bottom + VIEW.height + 200;
            if (r.model) { r.model.y = y; r.model.alpha = visible ? 1 : 0; return; }
            if (!visible || r.loading) return;
            r.loading = true;
            const s = data.skins[i];
            addArtifactModel(fx, s.shape, r.x, y, { scale: 0.8 }).then((m) => {
                r.model = m;
                if (!m) r.c.img('Panel_magically', `${ICON}Magic/magic_${s.shape}.png`);
                place();
            });
        });
    };
    list.addEventListener('scroll', place, { passive: true });

    const run = (fn) => withActionLock(async () => {
        try {
            data = await fn();
            converting = false;
            draw();
            await refreshState();
            await onChanged?.();
            return true;
        } catch (e) {
            showToast(e.message || 'Không thực hiện được', true);
            return false;
        }
    });

    function draw() {
        const s = data.skins.find(x => x.type === selected);
        rows.forEach((r) => {
            const it = data.skins.find(x => x.type === r.type);
            const on = r.type === selected;
            r.c.img('Image_bg', uiTex(`ui_magicmagically_${on ? (it.owned ? 4 : 7) : (it.owned ? 3 : 2)}.png`));
            r.c.show('Image_magic_bg', it.wornBy > 0);
            r.c.show('Image_magic', it.wornBy > 0);
            css(r.c.el('Image_magic_bg'), { zIndex: 4 });
            css(r.c.el('Image_magic'), { zIndex: 5, backgroundSize: 'contain', backgroundRepeat: 'no-repeat' });
            if (it.wornBy > 0) {
                r.c.img('Image_magic_bg', uiTex(`ui_magicmagically_${on ? 6 : 5}.png`));
                r.c.img('Image_magic', `${ICON}Magic/magic_${60000 + it.wornBy}.png`);
            }
        });
        const line = s.attrs.map(a => `${a.name}${a.percent === 2 ? ' ' : ' +'}${attrText(a)}`).join(', ');
        css(ui.text('Text_magic_skill_des', s.desc.replace('%s', line)), {
            fontSize: '15px', lineHeight: '1.25', whiteSpace: 'pre-line', alignItems: 'flex-start', textAlign: 'left', justifyContent: 'flex-start', width: '340px', height: '102px', left: '215px', bottom: '14px',
        });
        css(ui.text('Text_magic_time', !s.owned ? 'Không có' : s.expiresAt ? new Date(s.expiresAt).toLocaleString('vi-VN') : 'Vĩnh viễn'), { left: '215px', whiteSpace: 'nowrap', justifyContent: 'flex-start' });
        const showActivate = !s.owned || converting;
        ui.show('Panel_get_activate', showActivate);
        ui.show('Panel_level_up', !showActivate);
        if (showActivate) drawActivate(s); else drawOwned(s);
        place();
    }

    function drawActivate(s) {
        const cost = s.activateCost;
        ui.bar('LoadingBar_activate', Math.min(100, cost.owned / cost.required * 100));
        css(ui.text('Text_activate_num', `(${fmtCompact(cost.owned)}/${fmtCompact(cost.required)})`), { left: '206px', width: '200px', justifyContent: 'center' });
        const trial = !converting && s.trialItem?.owned > 0;
        const both = converting || trial;
        css(ui.el('Button_get_activate'), { left: both ? '377px' : '225px' });
        css(ui.show('Button_back_activate', both), { left: '77px', bottom: '-5px' });
        css(ui.text('Text_back_activate', converting ? 'Trở về' : 'Dùng 7 ngày'), { whiteSpace: 'nowrap', justifyContent: 'center', left: '0', width: '162px' });
        ui.click('Button_back_activate', async () => {
            if (converting) { converting = false; draw(); return; }
            const ok = await openComicConfirmModal({
                title: s.trialItem.name, desc: `Dùng 1 ${s.trialItem.name} để mở Ảo Hóa trong 7 ngày? Hết hạn được trả lại Huyễn Hồn Thần.`, confirmLabel: 'Dùng', cancelLabel: 'Hủy',
            });
            if (ok) opened(s.type, () => GameApi.trialArtifactSkin(s.type));
        });
        ui.click('Button_get_activate', () => {
            if (cost.owned < cost.required) { showToast(`${cost.name} không đủ`, true); return; }
            opened(s.type, () => GameApi.activateArtifactSkin(s.type));
        });
    }

    async function opened(type, call) {
        let ok = false;
        await run(async () => { const r = await call(); ok = true; return r; });
        const s = data.skins.find(x => x.type === type);
        if (ok) openMagicActivate({ name: s.name, shape: s.shape, attrs: s.attrs });
    }

    function drawOwned(s) {
        css(ui.text('Text_now_level', `Cấp hiện tại: ${s.level}`), { whiteSpace: 'nowrap' });
        css(ui.el('ListView_magic_all_ob'), { display: 'flex', flexDirection: 'row', justifyContent: 'center', gap: '20px' })
            .replaceChildren(...s.attrs.map((a) => {
                const row = ui.clone('Panel_magic_ob_att');
                css(row.root, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto' });
                row.img('Image_magic_att_icon', attrIcon(a));
                css(row.el('Image_magic_att_icon'), { backgroundSize: 'contain', backgroundRepeat: 'no-repeat' });
                css(row.text('Text_magic_att', `${a.name}: ${attrText(a)}`), { whiteSpace: 'nowrap', fontSize: '19px' });
                return row.root;
            }));
        const forever = !s.expiresAt;
        const canLevel = forever && s.level < s.maxLevel;
        const cost = canLevel ? s.upgradeCosts[Math.min(costIndex, s.upgradeCosts.length - 1)] : null;
        ['Text_level_coin_num_2', 'Image_level_up_coin_2', 'Image_3_0', 'Button_change_item'].forEach(n => ui.show(n, canLevel));
        ui.show('Button_click_lvup', canLevel || !forever);
        css(ui.el('Button_magically'), { left: canLevel || !forever ? '77px' : '226px' });
        if (cost) {
            css(ui.text('Text_level_coin_num_2', `${fmtCompact(cost.owned)}/${fmtCompact(cost.required)}`), { color: cost.owned < cost.required ? '#ff3b3b' : '#fff', whiteSpace: 'nowrap', justifyContent: 'center' });
            ui.img('Image_level_up_coin_2', `${ICON}Item/item_${cost.icon}.png`);
            css(ui.el('Image_level_up_coin_2'), { backgroundSize: 'contain', backgroundRepeat: 'no-repeat' }).title = cost.name;
            ui.click('Button_change_item', () => { costIndex = 1 - costIndex; draw(); });
        }
        css(ui.text('Text_click_lvup', forever ? 'Tăng cấp' : 'Chuyển hóa'), { whiteSpace: 'nowrap', left: '0', width: '162px', justifyContent: 'center' });
        ui.click('Button_click_lvup', () => {
            if (!forever) { converting = true; draw(); return; }
            if (cost.owned < cost.required) { showToast(`${cost.name} không đủ`, true); return; }
            const index = s.upgradeCosts.indexOf(cost);
            run(() => GameApi.levelUpArtifactSkin(s.type, index)).then(() => showToast(data.message));
        });
        const here = s.wornBy === artifact.id;
        css(ui.text('Text_magically', here ? 'Hủy ảo hóa' : 'Ảo hóa'), { whiteSpace: 'nowrap', left: '0', width: '162px', justifyContent: 'center' });
        ui.show('Text_over_magically', s.wornBy > 0);
        if (s.wornBy > 0) css(ui.text('Text_over_magically', `Đã ảo hóa: ${nameOf(s.wornBy)}`), { left: '300px', bottom: '192px', width: '290px', whiteSpace: 'nowrap', justifyContent: 'flex-end', fontSize: '18px' });
        ui.click('Button_magically', async () => {
            if (!here && s.wornBy > 0) {
                const ok = await openComicConfirmModal({
                    title: 'Ảo hóa', desc: `Ảo hóa này đã được dùng, xác nhận hủy ảo hóa gốc, và đổi ảo hóa ${artifact.name} thành ${s.name}?`, confirmLabel: 'Xác nhận', cancelLabel: 'Hủy',
                });
                if (!ok) return;
            }
            run(() => GameApi.wearArtifactSkin(artifact.id, here ? 0 : s.type)).then(() => showToast(data.message));
        });
    }

    draw();
    const at = rows.findIndex(r => r.type === selected);
    list.scrollTop = Math.max(0, at * ROW_H - 150);
    place();
}
