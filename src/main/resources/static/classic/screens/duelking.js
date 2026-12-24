// Classic — Vương Quốc Quyết Đấu. Dựng theo UIDuelKingdom.lua (bản đồ 5 thủ vệ), UIDuelKingdomFight, UIDuelKingdomChoose (chọn thẻ), UIDuelKingdomHelp
// (trợ chiến), UIDuelKingWin, UIDuelKingdomWin, UIDuelKingdomRank, UIDuelKingdomDetail, UIDuelKingdomReward, UIDuelKingdomTips. Nối /api/original/duelking.
import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRuleModal } from '../core/confirm.js';
import { ICON, RACE_TEX, act, childOf, column, css, gray, heroCells, midText, num, paintTabs, rowClone, rowOf, showAward } from '../core/mode-ui.js';
import { refreshState, showToast, state } from '../core/state.js';
import { openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { playBattle } from './battle.js';
import { openLine } from './line.js';
import { openShopCentre } from './misc.js';
import { openPlayerDetail } from './player-detail.js';
import { paintHead, paintRank } from './rank.js';

const FIGHT_GROUND = 17000;
const HELPER = -1;
const LEVELS = 5;
const PATTERN = 'BALANCED';
/** Ảnh vùng đất: đang chọn và thường (UIDuelKingdom.selectimag, nomalimag). */
const mapTex = (i, on) => uiTex(`ui_duelkingdom_${i * 3 + (on ? 3 : 2)}.png`);
/** Panel_win_effect của từng vùng, tính theo khung 720×1280 (Panel_map rộng 1080×1920 đặt giữa). */
const FX_AT = [[202, 865], [355, 819], [278, 635], [554, 412], [100, 464]];

/** TAB_Rule 93. */
const RULES = [{
    heading: 'Quy tắc',
    lines: ['Đạt Lv120 mở, khiêu chiến từ 5:00 thứ Hai đến 23:00 Chủ Nhật.',
        'Có 11 tầng, mỗi tầng 5 thủ vệ. Tướng ra trận chỉ tính thuộc tính theo cấp sao, sao tối đa theo tầng; dưỡng thành khác không có hiệu lực.',
        'Từ tầng 4 thủ vệ có nhiều đội. Mỗi tầng được chọn 1 anh hùng hệ thống trợ chiến.',
        'Thắng thủ vệ thì được chọn 1 trong 2 Thẻ Quyết Đấu trợ chiến, chỉ dùng ở tầng đó; thủ vệ còn lại của tầng mạnh lên.',
        'Điểm vượt ải tính theo số lượt đã dùng và số anh hùng tử vong. 23:00 Chủ Nhật phát thưởng theo xếp hạng tổng điểm.',
        'Có thể cài lại tầng bất cứ lúc nào, không ảnh hưởng điểm cao nhất tuần này.'],
}];

let mainUi = null;
let data = null;
let heroCell = null;
let fx = null;
let floorNo = 1;
let picked = 0;
let busy = false;
let timer = 0;
let endAt = 0;

const floor = () => data.floors[floorNo - 1];

export function closeDuelKing() { mainUi?.close(); }

export async function openDuelKing() {
    closeDuelKing();
    let d;
    try { [d, heroCell] = await Promise.all([GameApi.getDuelKing(), heroCells()]); } catch (e) { showToast(e.message || 'Không tải được Vương Quốc Quyết Đấu', true); return null; }
    if (!d.open) { showToast(d.openText, true); return null; }
    const ui = await openHvbvScreen('UIDuelKingdom', { touchClose: false, onClose: () => { clearInterval(timer); fx?.dispose(); fx = null; if (mainUi === ui) mainUi = null; } });
    mainUi = ui;
    busy = false;
    ['Panel_item', 'Button_fund'].forEach(n => ui.hide(n));
    ui.click('Button_back', () => ui.close());
    ui.click('Button_ques', () => openRuleModal({ title: 'Vương Quốc Quyết Đấu', sections: RULES }));
    ui.click('Button_left', () => go(floorNo - 1));
    ui.click('Button_right', () => go(floorNo + 1));
    ui.click('Button_rank', openRank);
    ui.click('Button_preview', openRewards);
    ui.click('Button_reward', () => openShopCentre('duel'));
    ui.click('Button_help', openHelp);
    ui.click('Button_look', reset);
    ui.click('Button_fight', forward);
    [['Button_rank', 'Text_rank', 'Xếp hạng'], ['Button_preview', 'Text_preview', 'Thưởng'], ['Button_reward', 'Text_reward', 'Shop']]
        .forEach(([b, n, t]) => midText(ui, childOf(ui.el(b), n), t, 84));
    midText(ui, 'Text_help', 'Trợ chiến', 162, { fontSize: '22px' });
    midText(ui, 'Text_look', 'Cài lại tầng', 162, { fontSize: '22px' });
    // vùng bấm của bản gốc nằm trong từng nút bản đồ; đưa lên trên để ảnh to không che nhau
    for (let i = 1; i <= LEVELS; i++) {
        const b = css(ui.el(`Button_map_${i}`), { pointerEvents: 'none' });
        ['Panel_click', 'Panel_click_0'].forEach((n) => { const e = childOf(b, n); if (e) { css(e, { pointerEvents: 'auto', zIndex: 2 }); ui.click(e, () => pick(i - 1)); } });
        css(ui.el(`Image_level_${i}`), { zIndex: 3 });
        css(ui.el(`Image_win_${i}`), { zIndex: 3 });
        ui.click(`Image_level_${i}`, () => pick(i - 1));
    }
    css(ui.el('Panel_normal'), { zIndex: 4, pointerEvents: 'none' });
    css(ui.el('Panel_top'), { zIndex: 4 });
    css(ui.el('Button_back'), { zIndex: 5 });
    ui.el('Panel_normal').querySelectorAll('.hvu-btn').forEach(b => css(b, { pointerEvents: 'auto' }));
    css(ui.el('ListView_first_reward'), { pointerEvents: 'auto' });
    fx = createUiSpineOverlay(ui.root, 3, 1);
    apply(d, d.floors.length);
    timer = setInterval(tick, 1000);
    if (d.autoTo > 0) openAuto();
    return ui;
}

function go(n) {
    if (n < 1 || n > data.floors.length) return;
    apply(data, n);
}

function pick(i) {
    if (floor().rolls.length) { openChoose(); return; }
    if (floor().levels[i].done) { showToast('Thủ vệ ải này đã bị đánh bại, cài lại tầng này mới được khiêu chiến lại', true); return; }
    picked = i;
    paintMap();
}

function paintMap() {
    const ui = mainUi;
    floor().levels.forEach((l, i) => ui.img(`Button_map_${i + 1}`, mapTex(i, i === picked && !l.done)));
}

function apply(next, no = floorNo) {
    data = next;
    floorNo = Math.min(no, data.floors.length);
    const ui = mainUi;
    if (!ui) return;
    endAt = Date.now() + data.secondsLeft * 1000;
    const f = floor();
    const left = f.levels.findIndex(l => !l.done);
    if (left >= 0 && (f.levels[picked]?.done ?? true)) picked = left;
    css(ui.text('Text_level', `Tầng ${floorNo}`), { whiteSpace: 'nowrap', justifyContent: 'center' });
    ui.show('Button_left', floorNo > 1);
    ui.show('Button_right', floorNo < data.floors.length);
    fx?.clearPrefix('l');
    f.levels.forEach((l, i) => {
        const box = ui.el(`Image_level_${i + 1}`);
        ui.show(box, !l.done);
        ui.show(`Image_win_${i + 1}`, l.done);
        ui.img(childOf(box, 'Image_camp'), uiTex(RACE_TEX[l.race] || 'common_32.png'));
        css(ui.text(childOf(box, 'Text_level_name'), l.name), { whiteSpace: 'nowrap', justifyContent: 'center', left: '64px', width: '165px', transform: 'none', fontSize: l.name.length > 16 ? '16px' : '19px' });
        if (l.done) fx?.play(121, ...FX_AT[i], { loop: true, tag: `l${i}` });
    });
    paintMap();
    for (let i = 1; i <= 4; i++) drawCard(ui, ui.el(`Panel_duel_${i}`), f.cards[i - 1]);
    ui.show('Panel_left_btn', f.cleared);
    ui.show('Panel_left_btn_1', !f.cleared);
    const l1 = ui.el('Panel_left_btn');
    [['Text_rank', 'Hạng điểm tầng này:'], ['Text_now', 'Điểm vượt ải hiện tại:'], ['Text_history', 'Điểm cao nhất tuần này:'], ['Text_rank_num', f.rank || 'Chưa có'],
        ['Text_now_num', num(f.score)], ['Text_history_num', num(f.best)]].forEach(([n, t]) => css(ui.text(childOf(l1, n), String(t)), { whiteSpace: 'nowrap', fontSize: '18px' }));
    css(ui.text(childOf(l1, 'Text_rank_num'), f.rank ? String(f.rank) : 'Chưa có'), { left: '172px' });
    css(childOf(l1, 'Text_rank'), { left: '6px', transform: 'none', justifyContent: 'flex-start' });
    const l2 = ui.el('Panel_left_btn_1');
    [['Text_rank', 'Chưa vượt ải tầng này'], ['Text_now', 'Lần đầu vượt ải được nhận:']].forEach(([n, t]) => css(ui.text(childOf(l2, n), t), { whiteSpace: 'nowrap', fontSize: '16px' }));
    rowOf(ui.el('ListView_first_reward'), f.reward, 110);
    const all = left < 0;
    const waiting = f.rolls.length > 0;
    const last = all && floorNo >= data.lastFloor;
    midText(ui, 'Text_fight', !data.running ? 'Chưa mở' : waiting ? 'Chọn thẻ' : last ? 'Vượt tất cả' : all ? 'Tầng sau' : 'Khiêu chiến', 228, { fontSize: '30px' });
    gray(ui.el('Button_fight'), last || !data.running);
    ['Button_help', 'Button_look', 'Button_fight'].forEach(n => ui.show(n, data.running));
    tick();
}

function drawCard(ui, box, c) {
    const q = (n) => childOf(box, n);
    ui.img(q('Image_duel_bg'), uiTex(`quality_bg_${c?.quality || 0}.png`));
    ui.show(q('Image_duel_skill'), Boolean(c));
    ui.show(q('Image_black'), !c);
    ui.show(q('Image_class'), Boolean(c));
    if (c) {
        ui.img(q('Image_duel_skill'), `${ICON}Skill/skill_${c.skillIcon}.png`);
        ui.text(q('Text_class_num'), String(c.star));
        box.title = `${c.name}: ${c.text}`;
        ui.click(box, () => showToast(`${c.name}: ${c.text}`));
    } else { box.title = ''; ui.click(box, () => {}); }
}

function tick() {
    if (!mainUi) return;
    const s = Math.max(0, Math.round((endAt - Date.now()) / 1000));
    const time = [Math.floor(s / 3600), Math.floor(s / 60) % 60, s % 60].map(v => String(v).padStart(2, '0')).join(':');
    css(mainUi.text('Text_tips_1', data.running ? 'Có thể khiêu chiến địa điểm bất kỳ' : `Sắp mở lại: ${time}`), { whiteSpace: 'nowrap', justifyContent: 'center' });
    if (!s && !busy) { clearInterval(timer); showToast('Lối chơi này đã được cập nhật.'); mainUi.close(); }
}

async function openAuto() {
    const ui = await openHvbvScreen('UIDuelKingdomTips', { touchClose: false });
    css(ui.text('Text_des', `Tiến độ vượt ải lần trước: Tầng #C(#008000)${data.lastReached}#C(#2D2D2B), #C(#008000)${data.autoTo}#C(#2D2D2B) tầng đầu lần này được càn quét vượt ải ngay (điểm tính theo lần trước).`),
        { whiteSpace: 'normal', textAlign: 'center' });
    ui.click('Button_sure', async () => {
        await act(async () => { const r = await GameApi.duelKingAuto(); apply(r.duelKing, r.duelKing.floors.length); showAward(r.award, 'CÀN QUÉT'); await refreshState(); }, 'Không càn quét được');
        ui.close();
    });
}

async function reset() {
    if (!await openComicConfirmModal({ title: 'Cài lại tầng', desc: 'Cài lại tầng này không? Địch ta đều về trạng thái ban đầu.', confirmLabel: 'Xác nhận', cancelLabel: 'Hủy' })) return;
    await act(async () => { apply(await GameApi.duelKingReset(floorNo)); showToast('Đã cài lại tầng này'); }, 'Không cài lại được');
}

function forward() {
    if (!data.running) { showToast('Chưa mở', true); return; }
    if (floor().rolls.length) { openChoose(); return; }
    if (floor().levels.every(l => l.done)) { if (floorNo < data.floors.length) go(floorNo + 1); else showToast('Vượt tất cả ải'); return; }
    openFight();
}

// ------------------------------------------------------------------ UIDuelKingdomFight

async function openFight() {
    const lv = floor().levels[picked];
    const ui = await openHvbvScreen('UIDuelKingdomFight');
    ['Panel_team', 'Panel_data', 'Panel_hero'].forEach(n => ui.hide(n));
    ui.img('Image_bg_1', uiTex('ui_duelkingdomfight_1.png'));
    css(ui.text('Text_17', lv.name), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '26px' });
    const rows = lv.teams.map((t, i) => {
        const row = rowClone(ui, 'Panel_team');
        css(row.text('Text_team', `Đội ${i + 1}`), { whiteSpace: 'nowrap' });
        css(row.text('Text_zhanli', num(t.power)), { whiteSpace: 'nowrap' });
        css(row.el('ListView_hero'), { display: 'flex', flexDirection: 'row', gap: '8px' }).replaceChildren(...t.heroes.map(h => heroCell(h, 110)));
        return row.root;
    });
    const info = rowClone(ui, 'Panel_data');
    paintBuffs(info, floor().buffs, 'ui_duelkingdomfight_', 108);
    css(info.el('Text_tips'), { whiteSpace: 'nowrap', fontSize: '18px' });
    column(ui.el('ListView_team_data'), [...rows, info.root]);
    [['Button_change', 'Điều chỉnh'], ['Button_fight', 'Khiêu chiến']].forEach(([b, t]) => midText(ui, childOf(ui.el(b), 'Text_1'), t, 162, { fontSize: '22px' }));
    ui.click('Button_change', () => lineup(lv.teams.length));
    ui.click('Button_fight', async () => {
        if (lv.teams.some((_, i) => !data.teams[i]?.slots.some(Boolean))) { await lineup(lv.teams.length); return; }
        fight(ui);
    });
}

/** Hiệu quả tăng thêm của địch: ô 1 cố định, các ô sau thêm dần theo số thủ vệ đã hạ. */
function paintBuffs(row, buffs, tex, w) {
    for (let i = 0; i < 5; i++) {
        const bg = row.el(i ? `Image_random_bg_${i}` : 'Image_base_bg');
        const has = i < buffs.length;
        row.img(bg, uiTex(`${tex}${!has ? 5 : i ? 4 : 3}.png`));
        midText(row, childOf(bg, i ? 'Text_random' : 'Text_base'), !has ? 'Ngẫu nhiên' : i ? 'Kèm thêm' : 'Cố định', w, { fontSize: w < 80 ? '11px' : '17px' });
        css(row.text(`Text_data_${i + 1}`, has ? buffs[i] : 'Hạ thủ vệ khác, địch còn lại nhận thêm Buff'), { whiteSpace: 'nowrap', fontSize: '17px', color: has ? '#bb5103' : '#686868' });
    }
}

/** Xếp lần lượt từng đội; tướng chỉ ra trận ở một đội. */
async function lineup(count, index = 0) {
    const f = floor();
    const cap = f.levels[picked].maxStars;
    const saved = data.teams[index];
    const guests = f.helper ? [{ id: HELPER, originalHeroId: f.helper.heroId, displayName: `${f.helper.name} (Trợ chiến)`, modelId: f.helper.modelId, stars: f.helper.stars, level: f.helper.level,
        quality: f.helper.quality, race: f.helper.race, type: f.helper.type, combatPower: 0 }] : [];
    try {
        await openLine({
            titleOverride: count > 1 ? `Đội ${index + 1}/${count} (tính tối đa ${cap}★)` : `Tính tối đa ${cap}★`,
            guests,
            initialPattern: saved?.pattern || PATTERN,
            initialSlots: saved?.slots || [],
            initialRelief: 0,
            saveFn: async (slots, pattern) => { apply(await GameApi.duelKingLineup(index, { pattern, slots })); },
            onSaved: () => { if (index + 1 < count) lineup(count, index + 1); },
        });
    } catch (e) { showToast(e.message || 'Không mở được đội hình', true); }
}

async function fight(ui) {
    if (busy) return;
    busy = true;
    const lv = floor().levels[picked];
    let r;
    try { r = await GameApi.duelKingFight(floorNo, picked); } catch (e) { busy = false; showToast(e.message || 'Không thể khiêu chiến', true); return; }
    ui.close();
    const next = async (i) => {
        if (i < r.battles.length) {
            await playBattle({ ...r.battles[i], originalAward: [] }, {
                host: document.getElementById('classicRoot'), ground: FIGHT_GROUND, title: r.battles.length > 1 ? `${lv.name} - Đội ${i + 1}` : lv.name,
                playerName: state.data?.profile?.username || 'Bạn', onClose: () => next(i + 1),
                // trận cuối thắng thì hiện UIDuelKingWin thay cho bảng thắng chung
                customWin: r.victory && i === r.battles.length - 1 ? close => close() : undefined,
            });
            return;
        }
        busy = false;
        const no = floorNo;
        if (mainUi) apply(r.duelKing, no);
        await refreshState();
        if (!r.victory) return;
        await openWin(r);
        if (r.floorCleared) await openFloorWin(r, no);
        if (mainUi && floor().rolls.length) await openChoose();
    };
    await next(0);
}

const closed = (name, setup, opts = {}) => new Promise((resolve) => {
    let overlay = null;
    openHvbvScreen(name, { ...opts, onClose: () => { overlay?.dispose(); resolve(); } }).then((ui) => { overlay = setup(ui) || null; }).catch(resolve);
});

/** UIDuelKingWin: điểm của lần khiêu chiến. */
const openWin = (r) => closed('UIDuelKingWin', (ui) => {
    [['Text_round_num', r.rounds], ['Text_hero_num', r.deaths], ['Text_score_num', num(r.points)]].forEach(([n, v]) => ui.text(n, String(v)));
    ['Text_round', 'Text_hero', 'Text_score'].forEach(n => css(ui.el(n), { whiteSpace: 'nowrap', justifyContent: 'flex-end' }));
    css(ui.text('Text_fight_fun', state.data?.profile?.username || 'Bạn'), { whiteSpace: 'nowrap', justifyContent: 'center' });
    ['Button_data', 'Text_close_time', 'Panel_exp'].forEach(n => ui.hide(n));
    ui.click('Button_sure', () => ui.close());
    const top = createUiSpineOverlay(ui.root, 6, 1, { band: [640, 400] });
    top?.play(7, 351, 829, { anim: 'animation_2', hold: true });
    return top;
});

/** UIDuelKingdomWin: vượt cả tầng. */
const openFloorWin = (r, no) => closed('UIDuelKingdomWin', (ui) => {
    const f = r.duelKing.floors[no - 1];
    [['Text_now_level_num', no], ['Text_now_num', num(f.score)], ['Text_history_num', num(f.best)]].forEach(([n, v]) => css(ui.text(n, String(v)), { whiteSpace: 'nowrap' }));
    ['Text_now_level', 'Text_now', 'Text_history'].forEach(n => css(ui.el(n), { whiteSpace: 'nowrap', justifyContent: 'flex-end' }));
    ['Text_no_reward', 'Text_close_time', 'Panel_goods'].forEach(n => ui.hide(n));
    css(ui.el('Text_des'), { whiteSpace: 'nowrap', justifyContent: 'center' });
    css(rowOf(ui.el('ListView_reward'), r.award.map(a => ({ ...a, id: a.itemId })), 116, 24), { justifyContent: 'center' });
    ui.click('Button_sure', () => ui.close());
    const top = createUiSpineOverlay(ui.root, 6, 1, { band: [640, 400] });
    top?.play(7, 355, 829, { anim: 'animation_2', hold: true });
    return top;
});

// ------------------------------------------------------------------ thẻ, trợ chiến

const openChoose = () => closed('UIDuelKingdomChoose', (ui) => {
    let at = 0;
    const rolls = floor().rolls;
    ui.hide('Panel_des');
    css(ui.el('Text_choose'), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '40px' });
    css(ui.text('Text_tips', 'Thuộc tính của Duel Disk là điểm bình quân của các anh hùng ra trận'), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '19px' });
    midText(ui, 'Text_40', 'Chọn', 228);
    const draw = () => rolls.forEach((_, i) => ui.show(childOf(ui.el(`Panel_card_${i + 1}`), 'Image_choose'), i === at));
    rolls.forEach((c, i) => {
        const box = ui.el(`Panel_card_${i + 1}`);
        const q = (n) => childOf(box, n);
        css(ui.text(q('Text_card_name'), c.name), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: c.name.length > 18 ? '13px' : c.name.length > 13 ? '16px' : '20px' });
        ui.img(q('Image_rate'), `${ICON}UIDuelCard/duelcard_rank_${c.quality}.png`);
        ui.img(q('Image_role'), `${ICON}UIDuelCard/duelcard_role_${c.icon}.png`);
        ui.img(q('Image_card_bg'), `${ICON}UIDuelCard/duelcard_long_${c.quality}.png`);
        for (let s = 1; s <= 5; s++) ui.show(q(`Image_star_${s}`), s <= c.star);
        const des = css(q('ListView_des'), { overflowY: 'auto', overflowX: 'hidden', color: '#1a1a1a', fontSize: '14px', lineHeight: '1.15', whiteSpace: 'normal', pointerEvents: 'auto' });
        des.textContent = c.text.replace(/[{}]/g, '');
        ui.click(box, () => { at = i; draw(); });
    });
    draw();
    ui.click('Button_sure', async () => { if (await act(async () => { apply(await GameApi.duelKingCard(floorNo, at)); }, 'Không chọn được thẻ')) ui.close(); });
}, { touchClose: false });

/** UIDuelKingdomHelp: mỗi tầng chọn 1 anh hùng hệ thống, cài lại tầng mới được đổi. */
async function openHelp() {
    let list;
    try { list = await GameApi.duelKingHelpers(floorNo); } catch (e) { showToast(e.message || 'Không tải được Anh Hùng', true); return; }
    const ui = await openHvbvScreen('UIDuelKingdomHelp');
    ui.hide('Panel_hero');
    css(ui.el('Text_tips'), { whiteSpace: 'normal', textAlign: 'center', justifyContent: 'center', fontSize: '20px' });
    const chosen = floor().helper?.heroId || 0;
    let at = chosen;
    let race = 6;
    gray(ui.el('Button_choose'), Boolean(chosen));
    const draw = () => {
        for (let i = 1; i <= 6; i++) ui.show(childOf(ui.el(`Button_${i}`), 'Image_be'), i === race);
        const box = css(ui.el('ListView_commodity'), { display: 'flex', flexDirection: 'row', flexWrap: 'wrap', gap: '10px 12px', alignContent: 'flex-start', overflowY: 'auto', overflowX: 'hidden', paddingLeft: '6px', boxSizing: 'border-box' });
        const top = box.scrollTop;
        box.replaceChildren(...list.filter(h => race === 6 || h.race === race).map((h) => {
            const row = rowClone(ui, 'Panel_hero');
            row.el('Panel_hero_icon').replaceChildren(heroCell(h, 110));
            row.show('Image_choose', at === h.heroId && !chosen);
            row.show('Image_chose', chosen === h.heroId);
            css(row.el('Text_23'), { whiteSpace: 'nowrap', justifyContent: 'center' });
            row.click(row.root, () => { if (chosen) return; at = h.heroId; draw(); });
            return row.root;
        }));
        box.scrollTop = top;
    };
    for (let i = 1; i <= 6; i++) ui.click(`Button_${i}`, () => { race = i; draw(); });
    ui.click('Button_choose', async () => {
        if (chosen) { showToast('Cài lại tầng này mới được chọn lại', true); return; }
        if (!at) { showToast('Hãy chọn Anh Hùng.', true); return; }
        if (await act(async () => { apply(await GameApi.duelKingHelper(floorNo, at)); showToast('Vào Điều chỉnh trận để xếp anh hùng trợ chiến'); }, 'Không chọn được')) ui.close();
    });
    draw();
}

// ------------------------------------------------------------------ xếp hạng, thưởng

async function openRank() {
    let all;
    let now;
    try { [all, now] = await Promise.all([GameApi.getRankBoard('DUELKING'), GameApi.duelKingFloorRank(floorNo)]); } catch (e) { showToast(e.message || 'Không tải được bảng xếp hạng', true); return; }
    const ui = await openHvbvScreen('UIDuelKingdomRank');
    ['Panel_now_show', 'Panel_all_show'].forEach(n => ui.hide(n));
    ui.click('Button_ques', () => openRuleModal({ title: 'Vương Quốc Quyết Đấu', sections: RULES }));
    midText(ui, childOf(ui.el('Button_now'), 'Text_now'), 'Tầng này', 136, { fontSize: '22px' });
    const parts = (e) => [Math.floor(Number(e?.valueText || 0) / 100), Number(e?.valueText || 0) % 100];
    const right = (el, t) => css(ui.text(el, t), { whiteSpace: 'nowrap', justifyContent: 'flex-end', fontSize: '18px' });
    const head = (row, e) => {
        row.img('Image_1', `${ICON}UIRank/rank_black_${Math.min(e.rank, 4)}.png`);
        paintRank(row, childOf(row.root, 'Image_rank_all'), childOf(row.root, 'Text_rank_all'), e.rank);
        paintHead(childOf(row.root, 'Panel_player_head'), e);
        css(row.text('Text_play_name', e.name), { whiteSpace: 'nowrap', fontSize: '20px' });
        if (e.entityId) row.click('Panel_player_head', () => openPlayerDetail({ playerId: e.entityId }));
    };
    const my = ui.el('Panel_guild_my');
    paintHead(childOf(my, 'Panel_my_head'), all.me);
    css(ui.text(childOf(my, 'Text_no_guild'), all.me?.name || ''), { whiteSpace: 'nowrap' });
    [['Text_level_name', 'Chi tiết ải'], ['Text_player_name', 'Tên người chơi'], ['Text_rank_name', 'Xếp hạng']].forEach(([n, t]) => css(ui.text(childOf(my, n), t), { whiteSpace: 'nowrap', justifyContent: 'center' }));
    const show = (isAll) => {
        paintTabs(ui, [['Button_all', 'Text_all', isAll], ['Button_now', 'Text_now', !isAll]]);
        column(ui.el('ListView_rank'), isAll ? all.entries.map((e) => {
            const row = rowClone(ui, 'Panel_all_show');
            head(row, e);
            right(row.el('Text_level'), `#C(#2B2B34)Số ải vượt tuần này: #C(#008000)${parts(e)[1]}`);
            right(row.el('Text_mark'), `#C(#2B2B34)Tổng điểm: #C(#008000)${num(parts(e)[0])}`);
            return row.root;
        }) : now.map((r) => {
            const row = rowClone(ui, 'Panel_now_show');
            head(row, r.player);
            css(row.text('Text_now_level', `#C(#2B2B34)Điểm tầng này: #C(#008000)${num(r.player.valueText)}`), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '18px' });
            css(row.el('Text_25'), { whiteSpace: 'nowrap' });
            row.click('Button_data', () => openDetail(r));
            return row.root;
        }));
        const mine = isAll ? all.me : now.find(r => r.player.mine)?.player;
        paintRank({ root: my, show: ui.show, img: ui.img, text: ui.text }, childOf(my, 'Image_rank_my'), childOf(my, 'Text_rank_my'), isAll ? all.myRank : mine?.rank || 0);
        ui.show(childOf(my, 'Text_level'), isAll);
        ui.show(childOf(my, 'Text_mark'), isAll);
        ui.show('Text_all_mark', !isAll);
        right(childOf(my, 'Text_level'), `#C(#FFFFFF)Số ải vượt tuần này: #C(#00D300)${parts(mine)[1]}`);
        right(childOf(my, 'Text_mark'), `#C(#FFFFFF)Tổng điểm: #C(#00D300)${num(parts(mine)[0])}`);
        right('Text_all_mark', `#C(#FFFFFF)Điểm tầng này: #C(#00D300)${num(mine?.valueText)}`);
        ui.show('Image_no_list', !(isAll ? all.entries : now).length);
    };
    midText(ui, 'Text_no_list_des', 'Không có xếp hạng', 594);
    ui.click('Button_all', () => show(true));
    ui.click('Button_now', () => show(false));
    show(true);
}

/** UIDuelKingdomDetail: đội hình và buff địch của lần đạt điểm cao nhất. */
async function openDetail(r) {
    const ui = await openHvbvScreen('UIDuelKingdomDetail');
    ['Panel_team', 'Panel_hero'].forEach(n => ui.hide(n));
    paintBuffs(ui, r.buffs, 'ui_duelkingdomdetail_', 63);
    ['Text_title', 'Text_title_1'].forEach(n => css(ui.el(n), { whiteSpace: 'nowrap', justifyContent: 'center' }));
    css(ui.el('ListView_att'), { display: 'flex', flexDirection: 'row', flexWrap: 'wrap', gap: '12px', alignContent: 'flex-start', padding: '12px', boxSizing: 'border-box', overflowY: 'auto' })
        .replaceChildren(...r.heroes.map(h => heroCell({ ...h, slot: h.helper ? 5 : 0 }, 110)));
}

async function openRewards() {
    let d;
    let board;
    try { [d, board] = await Promise.all([GameApi.duelKingRewards(), GameApi.getRankBoard('DUELKING')]); } catch (e) { showToast(e.message || 'Không tải được thưởng', true); return; }
    const ui = await openHvbvScreen('UIDuelKingdomReward');
    ['Panel_goods', 'Panel_goods_2'].forEach(n => ui.hide(n));
    ui.root.querySelectorAll('[data-n="Panel_get_item"]').forEach(e => ui.hide(e));
    ui.click('Button_ques', () => openRuleModal({ title: 'Vương Quốc Quyết Đấu', sections: RULES }));
    const rankBox = ui.el('Panel_rank_reward');
    const firstBox = ui.el('Panel_first_reward');
    const row = (box) => { // hai mẫu dòng cùng tên nằm ở hai khung
        const e = childOf(box, 'Panel_get_item').cloneNode(true);
        e.classList.remove('hvu-hide');
        return css(e, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto', transform: 'none' });
    };
    column(childOf(rankBox, 'ListView_first'), d.ranks.map((r) => {
        const e = row(rankBox);
        const top = r.from <= 3;
        ui.show(childOf(e, 'Image_top'), top);
        ui.show(childOf(e, 'Text_rank_num'), !top);
        if (top) ui.img(childOf(e, 'Image_top'), uiTex(`number_${r.from}.png`));
        else css(ui.text(childOf(e, 'Text_rank_num'), `${r.from}~${r.to}`), { whiteSpace: 'nowrap', justifyContent: 'center' });
        rowOf(childOf(e, 'ListView_reward'), r.reward, 110);
        return e;
    }));
    column(childOf(firstBox, 'ListView_first'), d.floors.map((items, i) => {
        const e = row(firstBox);
        css(ui.text(childOf(e, 'Text_4'), `Tầng ${i + 1}`), { whiteSpace: 'nowrap', justifyContent: 'center' });
        rowOf(childOf(e, 'ListView_reward'), items, 110);
        return e;
    }));
    const mine = d.ranks.find(r => board.myRank >= r.from && board.myRank <= r.to);
    ui.text('Text_num_1', board.myRank ? String(board.myRank) : 'Chưa vào bảng');
    css(ui.el('Text_tips'), { whiteSpace: 'nowrap' });
    rowOf(ui.el('ListView_mine_reward'), mine?.reward || [], 110);
    const show = (first) => {
        const text = (b) => childOf(ui.el(b), 'Text_week');
        paintTabs(ui, [['Button_rank', text('Button_rank'), !first], ['Button_first', text('Button_first'), first]]);
        midText(ui, text('Button_rank'), 'Xếp hạng', 136, { fontSize: '21px' });
        midText(ui, text('Button_first'), 'Lần đầu', 136, { fontSize: '21px' });
        ui.show(rankBox, !first);
        ui.show(firstBox, first);
    };
    ui.click('Button_rank', () => show(false));
    ui.click('Button_first', () => show(true));
    show(false);
}
