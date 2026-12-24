// Classic — Thánh Điện Dũng Sĩ. Dựng theo UITemple.lua (6 thần vị), UITempleBoss, UITempleRecords, UITempleReward.
// Nối /api/original/temple.
import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRuleModal } from '../core/confirm.js';
import { ICON, act, childOf, css, heroCells, num, standOn } from '../core/mode-ui.js';
import { refreshState, showToast, state } from '../core/state.js';
import { itemCell, openHvbvScreen } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { openArena } from './arena.js';
import { playBattle } from './battle.js';
import { openInfoTips } from './itemtips.js';
import { openLine } from './line.js';
import { openPlayerDetail } from './player-detail.js';
import { playVideoReplayById } from './video.js';

const FIGHT_GROUND = 3003;

/** TAB_Rule 16. */
const RULES = [{
    heading: 'Quy tắc',
    lines: [
        '1. Xếp hạng Đấu Trường đạt yêu cầu mới được khiêu chiến BOSS Thần Vị tương ứng.',
        '2. Khiêu chiến BOSS Thần Vị thành công sẽ chiếm Thần Vị này và nhận tôn hiệu Dũng Sĩ; đeo tôn hiệu được cộng thuộc tính, đồng thời BOSS này sẽ mạnh thêm.',
        '3. Thần Vị bị người khác khiêu chiến thành công thì người chơi trước sẽ mất tôn hiệu.',
        '4. Mỗi người chỉ được chiếm 1 vị trí; chiếm Thần Vị khác sẽ mất vị trí ban đầu.',
        '5. Khiêu chiến thất bại phải chờ 20 phút, thời gian này không thể khiêu chiến bất kỳ BOSS Thần Vị nào.',
    ],
}];

let mainUi = null;
let bossUi = null;
let temple = null;
let redraw = null;

export function closeTemple() { bossUi?.close(); mainUi?.close(); }

export async function openTemple() {
    closeTemple();
    let data;
    try { data = await GameApi.getTemple(); } catch (e) { showToast(e.message || 'Không tải được Thánh Điện', true); return null; }
    if (!data.open) { showToast(data.openText, true); return null; }
    let fx = null;
    const ui = await openHvbvScreen('UITemple', { touchClose: false, onClose: () => { fx?.dispose(); if (mainUi === ui) mainUi = null; } });
    mainUi = ui;
    ['Panel_133', 'Image_18add'].forEach(n => ui.hide(n));
    ui.click('Button_back', () => ui.close());
    ui.click('Button_instr', () => openRuleModal({ title: 'Quy tắc', sections: RULES }));
    const draw = () => {
        fx?.dispose();
        fx = createUiSpineOverlay(ui.root, 1, 1);
        fx?.play(116, 360, 963, { anim: 'animation', loop: true, z: 1 });
        temple.seats.forEach((s) => {
            const p = ui.el(`Panel_hero_${s.pos}`);
            const q = (n) => childOf(p, n);
            ['Image_hero_bg', 'Text_hero_lv', 'Image_titles'].forEach(n => css(q(n), { zIndex: 3 }));
            ui.img(q('Image_titles'), `${ICON}Honor/honor_${s.titleIcon}.png`);
            css(ui.text(q('Text_hero_lv'), s.holder ? s.holder.name : 'Thủ Vệ'), {
                whiteSpace: 'nowrap', left: '-14px', width: '160px', height: '24px', bottom: '6px', justifyContent: 'center',
                color: !s.holder ? '#f2f2f2' : s.holder.me ? '#1bf436' : '#f7dc41',
            });
            const px = (e, k) => parseFloat(e.style[k] || '0');
            const hold = q('Panel_hero_hold');
            standOn(fx, s.holder ? s.holder.headModelId : s.modelId, px(p, 'left') + px(hold, 'left') + 35, px(p, 'bottom') + px(hold, 'bottom'), 0.4,
                () => mainUi === ui);
            ui.click(p, () => openBoss(s.pos));
        });
    };
    redraw = draw;
    // mỗi tôn hiệu một dòng điều kiện, lấy theo thần vị đầu tiên của tôn hiệu đó
    const seen = new Map();
    data.seats.forEach(s => { if (!seen.has(s.titleName)) seen.set(s.titleName, s.needArena); });
    css(ui.el('ListView_16'), { display: 'flex', flexDirection: 'column' }).replaceChildren(...[...seen].map(([name, need]) => {
        const row = ui.clone('Panel_133');
        css(row.root, { position: 'relative', flex: '0 0 auto' });
        css(row.text('Text_164', `#C(#FFFFFF)${name}: Hạng Đấu Trường #C(#16E03A)top ${need}`), { whiteSpace: 'nowrap', left: '4px', bottom: '0', height: '26px', fontSize: '17px' });
        return row.root;
    }));
    temple = data;
    draw();
    return ui;
}

async function openBoss(pos) {
    let d;
    try { d = await GameApi.getTempleBoss(pos); } catch (e) { showToast(e.message || 'Không tải được Boss', true); return; }
    let fx = null;
    const ui = await openHvbvScreen('UITempleBoss', { touchClose: false, onClose: () => { fx?.dispose(); if (bossUi === ui) bossUi = null; } });
    bossUi = ui;
    const s = d.seat;
    ['Panel_titles_att', 'Panel_skill', 'Text_no'].forEach(n => ui.hide(n));
    ui.click('Button_back', () => ui.close());
    ui.click('Button_tips', () => openRecords(d.logs));
    ui.click('Button_goto', () => { ui.close(); openArena(); });
    css(ui.text('Text_boss_name', `#C(#FFFFFF)Đã tiến hóa #C(#43F643)${s.evolution}#C(#FFFFFF) lần`), { whiteSpace: 'nowrap', justifyContent: 'center' });
    ui.img('Image_7', `${ICON}Honor/honor_${s.titleIcon}.png`);
    ui.show('Text_now_have', Boolean(s.holder));
    ui.show('Panel_player', Boolean(s.holder));
    if (s.holder) {
        ui.img('Image_player_hero', `${ICON}HeroHead/herohead_${s.holder.headModelId}.png`);
        ui.text('Text_player_lv', String(s.holder.level));
        css(ui.text('Text_player_name', s.holder.name), { whiteSpace: 'nowrap', justifyContent: 'center' });
        ui.click('Image_player_hero', () => openPlayerDetail({ playerId: s.holder.playerId }));
    }
    const skillRow = (list, skills) => css(ui.el(list), { display: 'flex', flexDirection: 'row', overflowX: 'auto' }).replaceChildren(...skills.map((k) => {
        const c = ui.clone('Panel_skill');
        css(c.root, { position: 'relative', flex: '0 0 auto' });
        c.img('Image_star_skill_icon', `${ICON}Skill/skill_${k.icon}.png`);
        c.text('Text_star_skill_lv', String(k.level));
        c.click(c.root, () => openInfoTips({
            cell: itemCell({ icon: `${ICON}Skill/skill_${k.icon}.png`, quality: k.quality, count: '', size: 110 }), name: k.name, sub: `Cấp ${k.level}`, blocks: [['Mô tả', k.desc.replace(/[{}]/g, '')]],
        }));
        return c.root;
    }));
    skillRow('ListView_initiative_skill', d.active);
    skillRow('ListView_passivity_skill', d.passive);
    css(ui.el('ListView_att_add'), { display: 'flex', flexDirection: 'row', flexWrap: 'wrap' }).replaceChildren(...d.attributes.map((a) => {
        const c = ui.clone('Panel_titles_att');
        css(c.root, { position: 'relative', flex: '0 0 auto' });
        c.img('Image_rank_num', `${ICON}UIAttribute/attribute_${a.icon}.png`);
        css(c.text('Text_player_name', `${a.name} +${a.value / 100}%`), { whiteSpace: 'nowrap' });
        return c.root;
    }));
    let pick = 0;
    const boxes = ['CheckBox_one', 'CheckBox_five', 'CheckBox_ten'];
    const drawPick = () => boxes.forEach((b, i) => ui.check(b, i === pick));
    ['Text_one', 'Text_five', 'Text_ten'].forEach((t, i) => css(ui.text(t, `Tiến hóa ${d.choices[i]} lần`), { whiteSpace: 'nowrap' }));
    const showPower = () => css(ui.text('Text_ten_tips', `Lực chiến Boss: ${num(d.power[pick])}`), { whiteSpace: 'nowrap', justifyContent: 'flex-end' });
    boxes.forEach((b, i) => ui.click(b, () => { pick = i; drawPick(); showPower(); }));
    drawPick();
    showPower();
    const mine = Boolean(s.holder?.me);
    ui.show('Button_challenge', !mine);
    ui.show('Text_occupation', mine);
    css(ui.text('Text_notice', s.needArena >= 99999 ? `Điều kiện: có hạng Đấu Trường (Xếp hạng: ${temple.arenaRank})`
        : `Điều kiện: Thuộc top ${s.needArena} đấu trường (Xếp hạng: ${temple.arenaRank})`), { whiteSpace: 'nowrap', justifyContent: 'center' });
    ui.click('Button_challenge', async () => {
        if (temple.arenaRank > s.needArena) { showToast(`Đấu Trường cần đạt Top ${s.needArena} xếp hạng`, true); return; }
        if (temple.waitSeconds > 0) { showToast(`Sau ${Math.ceil(temple.waitSeconds / 60)} phút có thể khiêu chiến`, true); return; }
        if (temple.holding && !await openComicConfirmModal({
            title: 'Đổi Thần Vị', desc: 'Hiện bạn đã chiếm 1 Thần Vị, nếu khiêu chiến Thần Vị khác thành công sẽ mất Thần Vị đã có. Tiếp tục khiêu chiến?',
            confirmLabel: 'Xác nhận', cancelLabel: 'Hủy',
        })) return;
        const evolve = d.choices[pick];
        ui.close();
        try { await openLine({ onBattle: () => fight(pos, evolve) }); } catch (e) { showToast(e.message || 'Không mở được đội hình', true); }
    });
    fx = createUiSpineOverlay(ui.root, 1, 1);
    ['Panel_title', 'Panel_player', 'Button_tips'].forEach(n => css(ui.el(n), { zIndex: 3 }));
    standOn(fx, s.modelId, 363.9, 725, 0.5, 'boss', () => bossUi === ui);
}

async function fight(pos, evolve) {
    let res;
    try { res = await GameApi.challengeTemple(pos, evolve); } catch (e) {
        if (String(e?.message || '').includes('Chưa bày trận')) {
            showToast('Chưa bày trận — hãy xếp đội hình trước khi chiến đấu.', true);
            await openLine({ onBattle: () => fight(pos, evolve) });
        } else showToast(e.message || 'Không thể khiêu chiến', true);
        return;
    }
    await playBattle(res.battle, {
        host: document.getElementById('classicRoot'),
        ground: FIGHT_GROUND,
        title: res.battle.stageTitle,
        playerName: state.data?.profile?.username || 'Bạn',
        customWin: async (close) => { await openReward(res); close(); },
        onClose: async () => {
            temple = res.temple;
            if (mainUi) redraw?.();
            await refreshState();
        },
    });
}

/** UITempleReward: tôn hiệu vừa nhận. */
async function openReward(res) {
    let done;
    let fx = null;
    const closed = new Promise((r) => { done = r; });
    const ui = await openHvbvScreen('UITempleReward', { zIndex: 1500, onClose: () => { fx?.dispose(); done(); } });
    ['Panel_att', 'Button_data'].forEach(n => ui.hide(n));
    ui.img('Image_titles', `${ICON}Honor/honor_${res.title.icon}.png`);
    css(ui.el('ListView_att'), { display: 'flex', flexDirection: 'column' }).replaceChildren(...res.title.attributes.map((a) => {
        const c = ui.clone('Panel_att');
        css(c.root, { position: 'relative', flex: '0 0 auto' });
        c.img('Image_att_icon', `${ICON}UIAttribute/attribute_${a.icon}.png`);
        css(c.text('Text_att', a.name), { whiteSpace: 'nowrap' });
        css(c.text('Text_att_next', a.id >= 10 ? `+${a.value / 100}%` : `+${num(a.value)}`), { whiteSpace: 'nowrap' });
        return c.root;
    }));
    css(ui.text('Text_go', 'Đeo ngay'), { whiteSpace: 'nowrap', left: '0', width: '162px', justifyContent: 'center' });
    ui.click('Button_sure', () => ui.close());
    ui.click('Button_go', async () => {
        if (await act(async () => { await GameApi.setProfileTitle(res.titleCode); }, 'Không đeo được tôn hiệu')) { showToast(`Đã đeo tôn hiệu "${res.title.name}"`); ui.close(); }
    });
    fx = createUiSpineOverlay(ui.root, 6, 1, { band: [740, 240] });
    fx?.play(6, 351, 854, { anim: 'animation_1', hold: true });
    await closed;
}

async function openRecords(logs) {
    const [ui, heroCell] = await Promise.all([openHvbvScreen('UITempleRecords'), heroCells()]);
    ['Panel_hero', 'Panel_get_item', 'Text_array'].forEach(n => ui.hide(n));
    ui.img('Image_title', `${ICON}UITitle/title_61.png`);
    ui.show('Image_no_list', !logs.length);
    css(ui.text('Text_no_list_des', 'Chưa có ai khiêu chiến'), { whiteSpace: 'nowrap', justifyContent: 'center' });
    css(ui.el('ListView_chapter_reward'), { display: 'flex', flexDirection: 'column', overflowY: 'auto' }).replaceChildren(...logs.map((l) => {
        const row = ui.clone('Panel_get_item');
        css(row.root, { position: 'relative', flex: '0 0 auto' });
        row.hide('Text_array');
        css(row.text('Text_player_name', `Người khiêu chiến: ${l.name}`), { whiteSpace: 'nowrap' });
        css(row.text('Text_power', `Lực chiến: ${num(l.power)}`), { whiteSpace: 'nowrap' });
        css(row.text('Text_times', new Date(l.at).toLocaleString('vi-VN')), { whiteSpace: 'nowrap', justifyContent: 'flex-end' });
        css(row.text('Text_result', `Khiêu chiến tiến hóa ${l.evolve} lần ${l.win ? 'thành công' : 'thất bại'}`), { whiteSpace: 'nowrap', justifyContent: 'flex-end' });
        css(row.el('ListView_hero'), { display: 'flex', gap: '6px' }).replaceChildren(...l.heroes.map(h => heroCell({ ...h, name: '', quality: 8, stars: null }, 104)));
        row.show('Button_video', Boolean(l.videoId));
        row.show('Image_45', Boolean(l.videoId));
        row.click('Button_video', () => playVideoReplayById(l.videoId));
        return row.root;
    }));
}
