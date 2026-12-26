// Classic — Xếp hạng Grand của Tùy Tùng: UIMyHeroFollowerRank.lua (mỗi tướng một người mạnh nhất, lọc theo hệ)
// và UIMyHeroFollowerRankList.lua (danh sách một tướng). Dữ liệu: GET /api/original/follower-rank.

import { heroItemCell, loadLayout, mountItem, openHvbvScreen, wrapUi } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { GameApi } from '../core/api.js';
import { showToast } from '../core/state.js';
import { openPlayerHero } from './player-hero.js';
import { fitText } from './rank.js';

const ICON = '/classic-game/res/icon/';
const BODY_DIR = '/classic-game/res/sbody/';
const EMPTY_NAME = 'Chờ cập nhật'; // TAB_Describe[620]
const TOP_LABEL = 'Chủ tháp hiện tại'; // TAB_Describe[4080]
const BACKUP_LABEL = 'Dự khuyết'; // TAB_Describe[4081], theo sau là thứ hạng
const SHADOW_MODEL = 100000; // bóng đen cho ô chưa có ai
const LABEL_LIMIT = 10; // TAB_GlobleValue[10418]
const MAX_SHOWN = 60;
const ROW_H = 481;
const RACE_TEX = { 1: 'common_33.png', 2: 'common_34.png', 3: 'common_35.png', 4: 'common_36.png', 5: 'common_37.png', 7: 'common_382.png' };

/** TAB_Describe[4473..4482]; '' = không có nhãn. */
export function followerRankLabel(rank) {
    return rank >= 1 && rank <= LABEL_LIMIT ? `Hạng ${rank} Toàn SV` : '';
}

const labelOf = (rank) => (rank === 1 ? TOP_LABEL : `${BACKUP_LABEL} ${rank}`);
const px = (el, key) => parseFloat(el?.style[key] || '0');

export async function openFollowerRank() {
    let fx = null;
    let closed = false;
    const ui = await openHvbvScreen('UIMyHeroFollowerRank', { touchClose: false, onClose: () => { closed = true; fx?.dispose(); } });
    ui.click('Button_back', () => ui.close());
    ui.hide('Panel_list_follow');

    // Hình tướng vẽ trên một canvas đứng yên trong khung cuộn: đè lên bục, nằm dưới tên và lực chiến
    const scroll = ui.el('ScrollView_follow_hero');
    const viewH = px(scroll, 'height');
    Object.assign(scroll.style, { display: 'block', overflowX: 'hidden', overflowY: 'auto', zIndex: '1' });
    const holder = document.createElement('div');
    holder.style.cssText = `position:sticky;top:0;width:720px;height:${viewH}px;margin-bottom:-${viewH}px;pointer-events:none;z-index:2`;
    const content = document.createElement('div');
    content.style.cssText = 'position:relative;width:720px';
    scroll.replaceChildren(holder, content);
    fx = createUiSpineOverlay(holder, 2, 1, { band: [0, viewH] });

    let entries = [];
    let slots = []; // { x, top, model, actor, loading }
    let turn = 0;

    const place = () => {
        if (closed || !fx) return;
        slots.forEach((s) => {
            const y = viewH - (s.top - scroll.scrollTop);
            const visible = y > -230 && y < viewH + 20;
            if (s.actor) { s.actor.y = y; s.actor.hidden = !visible; return; }
            if (!visible || s.loading) return;
            s.loading = true;
            const mine = turn;
            fx.stage.loadData(`sbody_${s.model}`, BODY_DIR)
                .catch(() => fx.stage.loadData(`sanim_${s.model}`))
                .then((data) => {
                    if (closed || mine !== turn) return;
                    s.actor = fx.stage.addEffect(data, 'holdon', s.x, y, { scale: 0.4, loop: true, hold: true, z: 4 });
                    place();
                })
                .catch(() => { /* thiếu file Spine: chỉ còn bục và tên */ });
        });
    };
    scroll.addEventListener('scroll', place, { passive: true });

    const drawSlot = (panel, entry, index, rowTop) => {
        const cell = wrapUi(panel);
        cell.text('Text_rank_num', String(index));
        cell.img('Image_platform', `${ICON}UIMyHeroFollower/myherofollower_${Math.min(4, index)}.png`);
        fitText(cell, 'Text_name', entry ? entry.playerName : EMPTY_NAME, 190);
        ['Image_zhanli_bg', 'Image_zhanli', 'Text_zhanli'].forEach(n => cell.show(n, Boolean(entry)));
        if (entry) cell.text('Text_zhanli', String(entry.power));
        ['Image_name_bg', 'Text_name', 'Image_zhanli_bg', 'Image_zhanli', 'Text_zhanli'].forEach((n) => { const e = cell.el(n); if (e) e.style.zIndex = '3'; });
        const body = cell.el('Panel_hero_effect');
        if (entry) cell.click(body, () => openPlayerHero(entry.playerId, entry.heroInstanceId));
        cell.click('Button_hurt', () => openFollowerRankList(entry ? entries.filter(e => e.originalHeroId === entry.originalHeroId) : []));
        slots.push({
            x: px(panel, 'left') + px(body, 'left') + px(body, 'width') / 2,
            top: rowTop + ROW_H - px(panel, 'bottom') - px(body, 'bottom'),
            model: entry?.modelId || SHADOW_MODEL, actor: null, loading: false,
        });
    };

    const select = (type) => {
        turn += 1;
        slots.forEach((s) => { if (s.actor) s.actor.done = true; });
        slots = [];
        for (let i = 1; i <= 7; i++) ui.el(`Button_type_${i}`)?.querySelector('[data-n="Image_select"]')?.classList.toggle('hvu-hide', i !== type);
        const tops = entries.filter(e => e.rank === 1 && (type === 6 || e.race === type));
        const groups = Math.max(1, Math.min(MAX_SHOWN, Math.ceil(tops.length / 3) * 3) / 3);
        content.replaceChildren();
        // hàng cuối tụt xuống 206 vì bục thứ ba thấp hơn bục đầu
        content.style.height = `${40 + groups * ROW_H + 206}px`;
        for (let g = 0; g < groups; g++) {
            const row = ui.clone('Panel_list_follow').root;
            row.classList.remove('hvu-hide');
            const top = 40 + g * ROW_H;
            Object.assign(row.style, { left: '0px', top: `${top}px`, bottom: 'auto' });
            content.appendChild(row);
            for (let k = 0; k < 3; k++) {
                const index = g * 3 + k + 1;
                drawSlot(row.querySelector(`[data-n="Panel_follower_${k + 1}"]`), tops[index - 1], index, top);
            }
        }
        scroll.scrollTop = 0;
        place();
    };
    for (let i = 1; i <= 7; i++) ui.click(`Button_type_${i}`, () => select(i));
    select(6);

    try {
        entries = (await GameApi.getFollowerRank()).entries || [];
    } catch (e) {
        if (!closed) showToast(e?.message || 'Không tải được bảng xếp hạng', true);
        return ui;
    }
    if (!closed && entries.length) select(6);
    return ui;
}

/** list: mọi người có cùng một tướng Grand, đã sắp theo lực chiến giảm dần. */
export async function openFollowerRankList(list) {
    const [ui, itemLayout] = await Promise.all([openHvbvScreen('UIMyHeroFollowerRankList', { touchClose: true }), loadLayout('Item')]);
    ui.hide('Panel_rank_show');
    ui.show('Image_no_list', !list.length);
    const headCell = (e) => heroItemCell(itemLayout, {
        size: 100, icon: `${ICON}HeroHead/herohead_${e.modelId}.png`, stars: e.stars, level: e.level,
        quality: e.stars >= 10 ? 6 : e.stars >= 6 ? 5 : Math.max(2, Math.min(6, Math.ceil(e.quality / 2))),
        raceTex: RACE_TEX[e.race],
    });
    const box = ui.el('ListView_rank');
    box.replaceChildren();
    Object.assign(box.style, { flexDirection: 'column', flexWrap: 'nowrap' });
    list.forEach((e) => {
        const row = ui.clone('Panel_rank_show');
        row.root.classList.remove('hvu-hide');
        fitText(row, 'Text_rank_all', labelOf(e.rank), 140);
        fitText(row, 'Text_rank_name', e.playerName, 200);
        fitText(row, 'Text_hero_name', e.heroName, 200);
        row.text('Text_rankpower_num', String(e.power));
        const head = row.el('Image_rankhead');
        head.style.backgroundImage = 'none';
        mountItem(head, headCell(e));
        row.click(head, () => openPlayerHero(e.playerId, e.heroInstanceId));
        box.appendChild(row.root);
    });

    const mine = list.find(e => e.mine);
    ui.show('Text_no_my', !mine);
    ['Text_rank_hero_name', 'Text_rankpower_my_num', 'Text_rank_my_name', 'Image_rankpower_my', 'Image_rankhead_my'].forEach(n => ui.show(n, Boolean(mine)));
    if (mine) {
        fitText(ui, 'Text_rank_all_my', labelOf(mine.rank), 140);
        fitText(ui, 'Text_rank_hero_name', mine.heroName, 200);
        fitText(ui, 'Text_rank_my_name', mine.playerName, 200);
        ui.text('Text_rankpower_my_num', String(mine.power));
        const head = ui.el('Image_rankhead_my');
        head.style.backgroundImage = 'none';
        mountItem(head, headCell(mine));
    }
    return ui;
}
