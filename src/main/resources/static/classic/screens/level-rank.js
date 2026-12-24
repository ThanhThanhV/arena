// Bảng xếp hạng theo số ải dùng chung khung UIThreeWaysLevelRank / UIHookHunterRank / UIHookAntManRank (ba CSB cùng tên nút).
import { GameApi } from '../core/api.js';
import { ICON, childOf, column, css, midText, rowClone, standOn } from '../core/mode-ui.js';
import { showToast } from '../core/state.js';
import { openHvbvScreen } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { openPlayerDetail } from './player-detail.js';
import { paintHead, paintRank } from './rank.js';

/** textOf(điểm) → chữ cột tiến độ; mine là chữ ở hàng của mình. */
export async function openLevelRank(layout, type, textOf, mine) {
    let board;
    try { board = await GameApi.getRankBoard(type); } catch (e) { showToast(e.message || 'Không tải được bảng xếp hạng', true); return; }
    let stage = null;
    const ui = await openHvbvScreen(layout, { onClose: () => stage?.dispose() });
    ui.hide('Panel_level_show');
    column(ui.el('ListView_level_rank'), board.entries.map((e) => {
        const row = rowClone(ui, 'Panel_level_show');
        row.img('Image_1', `${ICON}UIRank/rank_black_${Math.min(e.rank, 4)}.png`);
        paintRank(row, childOf(row.root, 'Image_rank_all'), childOf(row.root, 'Text_rank_all'), e.rank);
        paintHead(childOf(row.root, 'Panel_1'), e);
        css(row.text('Text_all_name', e.name), { whiteSpace: 'nowrap' });
        css(row.text('Text_level', textOf(Number(e.valueText || 0))), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '18px' });
        if (e.entityId) row.click(row.root, () => openPlayerDetail({ playerId: e.entityId }));
        return row.root;
    }));
    const my = ui.el('Panel_level_my');
    paintRank({ root: my, show: ui.show, img: ui.img, text: ui.text }, childOf(my, 'Image_rank_my'), childOf(my, 'Text_rank_my'), board.myRank);
    paintHead(childOf(my, 'Panel_2'), board.me);
    css(ui.text('Text_my_name', board.me?.name || ''), { whiteSpace: 'nowrap' });
    css(ui.text('Text_mylevel', mine), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '18px' });
    ui.show('Image_no_list', !board.entries.length);
    midText(ui, 'Text_no_list_des', 'Không có xếp hạng', 594);
    stage = createUiSpineOverlay(ui.root, 6, 0.8, { band: [780, 260] });
    [[1, 360, 859], [2, 177, 869], [3, 542, 869]].forEach(([r, x, y]) => {
        const e = board.entries[r - 1];
        css(ui.text(childOf(ui.el(`Panel_hero_${r}`), 'Text_player_name'), e?.name || 'Chưa có'), { whiteSpace: 'nowrap', left: '-30px', width: '160px', transform: 'none', justifyContent: 'center', zIndex: 8 });
        if (e?.modelId) standOn(stage, e.modelId, x, y, 0.3, () => ui.root.isConnected);
    });
}
