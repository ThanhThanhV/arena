// Classic — Xâm Lược Xeno. Dựng theo UIChampion.lua (bản đồ), UIChampionFight, UIChampionSelect (chọn chip), UIChampionHelp (đánh thuê),
// UIChampionRecover, UIChampionShop, UIChampionBag, UIChampionSpriteBag, UIChampionRevive (Đá HP), UIChampionSkip, UIChampionTips,
// UIChampionOverElse. Nối /api/original/conquer.
import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRuleModal } from '../core/confirm.js';
import { ICON, RACE_TEX, act, childOf, css, gray, heroCells, itemIcon, itemOf, num, rowOf, showAward, standOn } from '../core/mode-ui.js';
import { fmtCompact, refreshState, showToast, state } from '../core/state.js';
import { openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { playBattle } from './battle.js';
import { openLine } from './line.js';
import { openShopCentre } from './misc.js';

const LINEUP = 29; // lineup_pb CONQUER
const FIGHT_GROUND = 3002;
const CH = `${ICON}UIChampion/`;
const TYPE = { EMPTY: 0, RIVAL: 1, HIRE: 2, FOUNTAIN: 3, REVIVE: 4, CHIP: 5, SHOP: 6, CAVE: 7 };
const STATE = { SHOWN: 0, BROKEN: 1, SELECTABLE: 2, OCCUPIED: 3 };
const TYPE_ICON = { 2: 3, 3: 7, 4: 5, 5: 1, 6: 6 };
const TYPE_NAME = { 2: 'Đánh thuê', 3: 'Thuốc Trị Thương', 4: 'Hộp Trị Liệu', 6: 'Máy Bán Hàng Xuyên Không' };
const MAP_H = 2000;

/** TAB_Rule 19 và 44. */
const RULES = [{
    heading: 'Quy tắc',
    lines: [
        '1. Xâm Lược Xeno mở vào 00:00, cứ 48 giờ cài lại 1 lần.',
        '2. Sau khi cài lại mọi sự kiện sẽ sản sinh lại, Chip tích lũy sẽ biến mất.',
        '3. Có thể đến ô gần với ô hiện tại để tìm; cứ đạt 1 ô, các ô khác cùng hàng sẽ bị hủy, hãy chọn cẩn thận.',
        '4. Huy Chương Xeno nhận được khi đánh bại Thủ Vệ dùng để đổi thương phẩm trong Tiệm Xeno.',
        '5. Chip là vật phẩm đặc thù, chỉ trong không gian Xeno mới có hiệu lực và xem được.',
        '6. Càng nhiều thưởng nghĩa là rủi ro càng cao, có thể thuê anh hùng để khiêu chiến thông suốt hơn.',
    ],
}, {
    heading: 'Độ khó ải',
    lines: [
        '1. Có 8 mức đánh giá độ khó: D, C, B, A, S, SS, SSS, ACE.',
        '2. Lúc đầu độ khó là D; vượt cả 3 tầng thì lần mở sau tăng 1 mốc, cao nhất là ACE.',
        '3. Có tham gia mà chưa vượt tầng 1 thì lần mở sau giảm 1 mốc.',
        '4. Đạt VIP 8 thì mỗi vòng có thể tốn Kim Cương để càn quét, chỉ khi chưa bắt đầu khám phá.',
        '5. Càn quét nhận toàn bộ thưởng 3 tầng, vòng sau độ khó không đổi.',
    ],
}, {
    heading: 'Đá HP',
    lines: [
        '1. Đá HP hồi đầy HP cho tất cả Anh Hùng, gồm cả Anh Hùng đánh thuê và Anh Hùng tử trận.',
        '2. Đá HP chưa dùng không bị mất khi Xeno cài lại.',
    ],
}];

let mainUi = null;
let fightUi = null;
let data = null;
let heroCell = null;
let mapFx = null;
let me = null;
let avatar = '';
let busy = false;
let clock = 0;
let endAt = 0;

export function closeXeno() { fightUi?.close(); mainUi?.close(); }

export async function openXeno() {
    closeXeno();
    let d;
    try { [d, heroCell, avatar] = await Promise.all([GameApi.getConquer(), heroCells(),
            GameApi.getProfileCard().then(c => c.avatarModelId || '').catch(() => '')]); } catch (e) { showToast(e.message || 'Không tải được Xâm Lược Xeno', true); return null; }
    if (!d.open) { showToast(d.openText, true); return null; }
    const ui = await openHvbvScreen('UIChampion', { touchClose: false, onClose: () => { clearInterval(clock); mapFx?.dispose(); mapFx = null; me = null; if (mainUi === ui) mainUi = null; } });
    mainUi = ui;
    ['Panel_pos', 'Image_18add'].forEach(n => ui.hide(n));
    ui.click('Button_back', () => ui.close());
    ui.click('Button_help', () => openRuleModal({ title: 'Xâm Lược Xeno', sections: RULES }));
    ui.click('Button_shop', () => openShopCentre('xeno'));
    ui.click('Button_equip', openBag);
    ui.click('Button_hero', openHeroes);
    ui.click('Button_revive', openStone);
    ui.click('Button_skip', openSweep);
    [['Text_shop', 'Tiệm Xeno'], ['Text_equip', 'Chip Khuếch Đại'], ['Text_hero', 'DS Anh Hùng'], ['Text_revive', 'Đá HP']]
        .forEach(([n, t]) => css(ui.text(n, t), { whiteSpace: 'nowrap', fontSize: '19px', left: '0', width: '150px', justifyContent: 'center' }));
    css(ui.text('Text_skip', 'Càn quét'), { whiteSpace: 'nowrap', left: '0', width: '130px', justifyContent: 'center' });
    css(ui.el('Text_title_name'), { whiteSpace: 'nowrap' });
    css(ui.text('Text_level_tips', 'Đánh giá độ khó'), { whiteSpace: 'nowrap', left: '0', width: '218px', justifyContent: 'center', fontSize: '19px' });
    css(ui.text('Text_epicycles', 'Đã nhận vòng này'), { whiteSpace: 'nowrap', left: '0', width: '194px', justifyContent: 'center', fontSize: '18px' });
    ui.img('Image_wargold', itemIcon(8001));
    ui.img('Image_coin', itemIcon(8010));
    // bản đồ cuộn dọc, canvas hiệu ứng nằm trong bản đồ nên cuộn theo
    css(ui.el('ListView_road'), { overflowY: 'auto', overflowX: 'hidden', scrollbarWidth: 'none', isolation: 'isolate', zIndex: '0' });
    css(ui.el('Panel_sliding'), { position: 'relative', left: '0', bottom: 'auto', height: `${MAP_H}px` });
    mapFx = createUiSpineOverlay(ui.el('Panel_sliding'), 12, 0.7, { band: [0, MAP_H] });
    for (let i = 1; i <= 19; i++) ui.click(`Panel_lattice${i}`, () => touchCell(i));
    ui.click('Panel_over2', touchGoal);
    css(ui.el('Panel_over2'), { zIndex: 13 });
    apply(d);
    scrollToMe();
    clock = setInterval(tick, 1000);
    if (tipKey() !== d.periodKey && !d.chips.length && here() === 1 && d.floor % 100 === 1) openTips();
    return ui;
}

const tipStore = () => `xeno-tip-${state.data?.profile?.id || 0}`;
function tipKey() { try { return Number(localStorage.getItem(tipStore())); } catch { return 0; } }

const myModel = () => avatar || data.heroes.find(h => !h.leased)?.modelId || '';

const here = () => data.cells.find(c => c.state === STATE.OCCUPIED)?.id || 0;

function tick() {
    const s = Math.max(0, Math.round((endAt - Date.now()) / 1000));
    const t = [Math.floor(s / 3600), Math.floor(s / 60) % 60, s % 60].map(v => String(v).padStart(2, '0')).join(':');
    css(mainUi?.text('Text_time', `Cài lại lối chơi: ${t}`), { whiteSpace: 'nowrap', justifyContent: 'center' });
    if (!s && mainUi && !busy) { clearInterval(clock); openXeno(); }
}

function scrollToMe() {
    const list = mainUi.el('ListView_road');
    const box = mainUi.el(`Panel_lattice${here() || 1}`);
    list.scrollTop = MAP_H - parseFloat(box.style.bottom) - 114 - list.clientHeight * 0.55;
}

/** Tọa độ trên canvas bản đồ: gốc ở góc dưới trái Panel_sliding. */
const spot = (id, x, y) => {
    const box = mainUi.el(`Panel_lattice${id}`);
    return [parseFloat(box.style.left) + x, parseFloat(box.style.bottom) + y];
};

function apply(next) {
    const before = data;
    data = next;
    const ui = mainUi;
    if (!ui) return;
    endAt = Date.now() + data.secondsLeft * 1000;
    const layer = data.floor % 100;
    ui.text('Text_title_name', `Ải ${layer}`);
    ui.img('Image_level', `${CH}ui_champion_level_${data.difficultyLevel}.png`);
    ui.text('Text_wargold', fmtCompact(data.gold));
    ui.text('Text_coin', fmtCompact(data.medal));
    ui.show('Button_skip', data.canSweep);
    tick();
    const sameFloor = before?.floor === data.floor && before?.periodKey === data.periodKey;
    data.cells.forEach(c => drawCell(ui, c, sameFloor ? before.cells[c.id - 1] : null));
    drawGoal(ui, layer);
    if (!sameFloor) scrollToMe();
}

function drawCell(ui, c, old) {
    const box = css(ui.el(`Panel_lattice${c.id}`), { zIndex: String(11 - Math.ceil(c.id / 2)), overflow: 'visible' });
    mapFx?.clearPrefix(`c${c.id}-`);
    box.replaceChildren();
    if (c.state === STATE.BROKEN) {
        if (old && old.state !== STATE.BROKEN) mapFx?.play(74, ...spot(c.id, 101, 96), { anim: 'animation' });
        return;
    }
    const cell = ui.clone('Panel_pos');
    css(cell.root, { position: 'absolute', left: '0', bottom: '0', overflow: 'visible', pointerEvents: 'none' });
    box.appendChild(cell.root);
    const tile = (a, b) => cell.img('Image_lattice', `${CH}champion_${a}_${b}.png`);
    ['Panel_power', 'Text_fun_item_name', 'Image_type'].forEach(n => cell.hide(n));
    if (c.state === STATE.OCCUPIED) {
        tile(2, 1);
        if (me?.cell !== c.id) {
            if (me?.fx) me.fx.done = true;
            const now = me = { cell: c.id, fx: null };
            standOn(mapFx, myModel(), ...spot(c.id, 100.7, 138.7), 0.3, () => mainUi === ui && me === now).then((fx) => { now.fx = fx; });
        }
        return;
    }
    const icon = c.type === TYPE.RIVAL || c.type === TYPE.CAVE ? c.icon : TYPE_ICON[c.type];
    if (c.state === STATE.SHOWN) {
        tile(c.type ? 3 : 1, 2);
        if (icon) { cell.show('Image_type'); cell.img('Image_type', `${CH}ui_champion_dark_${icon}.png`); }
        return;
    }
    tile(c.type ? 3 : 2, 1);
    mapFx?.play(72, ...spot(c.id, 101.8, 246), { loop: true, tag: `c${c.id}-arrow` });
    if (c.type === TYPE.RIVAL || c.type === TYPE.CAVE) {
        cell.show('Panel_power');
        cell.text('Text_power', num(c.power));
    } else {
        cell.show('Text_fun_item_name');
        css(cell.text('Text_fun_item_name', c.type === TYPE.CHIP ? (c.chipKind === 1 ? 'Chip Thường' : 'Chip Cao Cấp') : TYPE_NAME[c.type]),
            { whiteSpace: 'nowrap', left: '-20px', width: '238px', justifyContent: 'center' });
    }
    if (c.type === TYPE.CHIP) {
        mapFx?.play(c.chipKind === 1 ? 73 : 77, ...spot(c.id, 100, 94.7), { loop: true, tag: `c${c.id}-item` });
        return;
    }
    if (c.type === TYPE.FOUNTAIN) mapFx?.play(75, ...spot(c.id, 100, 158), { loop: true, tag: `c${c.id}-item` });
    if (c.type === TYPE.REVIVE) mapFx?.play(76, ...spot(c.id, 100, 158), { loop: true, tag: `c${c.id}-item` });
    cell.show('Image_type');
    cell.img('Image_type', `${CH}ui_champion_${icon}.png`);
}

/** Rương cuối tầng hoặc cổng sang tầng sau. */
function drawGoal(ui, layer) {
    const at = here() === 19;
    const d = data.difficultyLevel;
    ui.show('Panel_over', !at || (data.boxOpen && layer < 3));
    ui.show('Image_28', false);
    ui.img(ui.el('Panel_over').querySelector('[data-n="Image_lattice"]'), `${CH}ui_champion_box_${d <= 4 ? d : d <= 7 ? 5 : 6}.png`);
    ui.show(ui.el('Panel_over').querySelector('[data-n="Image_lattice"]'), !at);
    ui.show('Panel_over2', at && (!data.boxOpen || layer < 3));
    mapFx?.clearPrefix('goal');
    if (!at) return;
    if (!data.boxOpen) mapFx?.play(69, 360, 1542, { anim: d <= 4 ? `animation_${d}` : d <= 7 ? 'animation' : 'animation_6', loop: true, tag: 'goal' });
    else if (layer < 3) mapFx?.play(71, 360, 1542, { loop: true, tag: 'goal' });
}

async function touchGoal() {
    if (here() !== 19 || busy) return;
    if (data.boxOpen) {
        if (data.floor % 100 < 3) await act(async () => apply(await GameApi.conquerNext()), 'Không sang được tầng sau');
        return;
    }
    await act(async () => {
        const r = await GameApi.conquerBox();
        apply(r.conquer);
        await refreshState();
        if (data.floor % 100 === 3) openOver(r.award, false);
        else showAward(r.award, 'MỞ RƯƠNG', `Vượt tầng ${data.floor % 100}`);
    }, 'Không mở được rương');
}

function touchCell(id) {
    const c = data.cells[id - 1];
    if (busy || (c.state !== STATE.SELECTABLE && c.state !== STATE.SHOWN)) return;
    if (c.type === TYPE.RIVAL || c.type === TYPE.CAVE) openFight(id);
    else if (c.type === TYPE.HIRE) openHire(c);
    else if (c.type === TYPE.FOUNTAIN || c.type === TYPE.REVIVE) openRecover(c);
    else if (c.type === TYPE.CHIP) openChips(c);
    else if (c.type === TYPE.SHOP) openCellShop(id);
}

// =====================================================================
// UIChampionFight
// =====================================================================
/** Thẻ tướng nhỏ có thanh HP: Panel_hero_show của UIChampionFight. */
function fightHero(ui, h, relief = false) {
    const card = ui.clone('Panel_hero_show');
    css(card.root, { left: '0', bottom: '0' });
    card.el('Panel_hero_item').replaceChildren(heroCell(relief ? { ...h, slot: 5 } : h));
    card.bar('LoadingBar_1', h.hpPercent);
    if (h.dead) gray(card.root, true);
    return card.root;
}

/** Ô trận pháp → ô 0..8 trên lưới (theo TAB_Arrangment, trùng line.js). */
const PATTERN_CELLS = {
    APK_RING_WIND: [1, 3, 5, 6, 8], APK_LINH_DU: [0, 2, 3, 5, 7], APK_LUU_TINH: [0, 1, 2, 4, 7],
    APK_GAI: [1, 4, 6, 7, 8], APK_THAN_DAO: [0, 2, 4, 6, 8], APK_THIEN_KHAI: [1, 3, 4, 5, 7],
};

async function openFight(id) {
    const ui = await openHvbvScreen('UIChampionFight', { onClose: () => { if (fightUi === ui) fightUi = null; } });
    fightUi = ui;
    ['Panel_item', 'Panel_hero_show'].forEach(n => ui.hide(n));
    ui.img('Image_title', `${ICON}UITitle/title_85.png`);
    css(ui.text('Text_tips', 'Thắng Thủ Vệ có thể nhận Chip Khuếch Đại'), { whiteSpace: 'nowrap', justifyContent: 'center' });
    css(ui.el('Text_reward'), { whiteSpace: 'nowrap', justifyContent: 'center' });
    css(ui.el('Text_challenge'), { whiteSpace: 'nowrap', left: '0', width: '180px', justifyContent: 'center' });
    ui.hide('CheckBox_jump');
    ui.click('Button_form', () => lineup(() => { drawFight(ui, id); }));
    ui.click('Button_challenge', () => challenge(id));
    drawFight(ui, id);
}

function drawFight(ui, id) {
    if (!ui.root.isConnected) return;
    const c = data.cells[id - 1];
    const mine = ui.el('Panel_hero_info');
    const foe = ui.el('Panel_hero_enemies');
    const profile = state.data?.profile || {};
    const byId = new Map(data.heroes.map(h => [h.id, h]));
    const cells = PATTERN_CELLS[data.lineup.pattern] || PATTERN_CELLS.APK_RING_WIND;
    const team = data.lineup.slots.map((hid, i) => ({ h: byId.get(hid), cell: cells[i] })).filter(x => x.h);
    ui.img(childOf(mine, 'Image_my_head'), `${ICON}HeroHead/herohead_${myModel()}.png`);
    css(ui.text(childOf(mine, 'Text_my_name'), profile.username || 'Bạn'), { whiteSpace: 'nowrap' });
    ui.text(childOf(mine, 'Text_power_num'), '…');
    const saved = { pattern: data.lineup.pattern, slots: data.lineup.slots.map((hid, i) => ({ slotIndex: i, originalHeroInstanceId: hid > 0 && !byId.get(hid)?.dead ? hid : null })) };
    const leased = team.filter(x => x.h.leased && !x.h.dead).reduce((n, x) => n + x.h.power, 0);
    (saved.slots.some(s => s.originalHeroInstanceId) ? GameApi.previewOriginalFormationPower(saved) : Promise.resolve({ totalPower: 0 }))
        .then(p => ui.text(childOf(mine, 'Text_power_num'), num(Number(p.totalPower || 0) + leased))).catch(() => {});
    [2, 3, 4].forEach((q, i) => {
        ui.text(childOf(childOf(mine, `Image_gain_${i + 1}`), 'Text_have_gain'), String(data.chips.filter(x => x.quality === q).length));
        ui.hide(childOf(foe, `Image_gain_${i + 1}`));
    });
    css(ui.text(childOf(mine, 'Text_combat_value'), `Nhận Chip +${data.chips.length}`), { whiteSpace: 'nowrap', left: 'auto', right: '6px' });
    ui.img(childOf(foe, 'Image_my_head'), `${ICON}HeroHead/herohead_${c.headModel}.png`);
    css(ui.text(childOf(foe, 'Text_my_name'), c.name), { whiteSpace: 'nowrap' });
    ui.text(childOf(foe, 'Text_power_num'), num(c.power));
    css(ui.text(childOf(foe, 'Text_combat_value'), `Tính theo lực chiến phe ta: ${c.ratio}%`), { whiteSpace: 'normal', width: '226px' });
    for (let i = 1; i <= 18; i++) ui.el(`Panel_hero_line_${i}`).replaceChildren();
    team.forEach(({ h, cell }) => ui.el(`Panel_hero_line_${cell + 1}`).replaceChildren(fightHero(ui, h)));
    c.heroes.forEach(h => ui.el(`Panel_hero_line_${h.cell + 10}`).replaceChildren(fightHero(ui, h)));
    const relief = byId.get(data.lineup.relief);
    const help = ui.el('Panel_my_help');
    ui.show(childOf(help, 'Image_no_hero'), !relief);
    childOf(help, 'Panel_help_hero').replaceChildren(...(relief ? [fightHero(ui, relief, true)] : []));
    rowOf(ui.el('ListView_reward'), c.reward, 100);
    const can = c.state === STATE.SELECTABLE;
    ui.show('Button_form', can);
    ui.show('Button_challenge', can);
}

async function lineup(after) {
    const guests = data.heroes.filter(h => h.leased).map(h => ({
        id: h.id, originalHeroId: h.originalHeroId, displayName: `${h.name} (Thuê)`, modelId: h.modelId, stars: h.stars, level: h.level,
        quality: h.quality, race: h.race, type: h.type, combatPower: h.power,
    }));
    const byId = new Map(data.heroes.map(h => [h.id, h]));
    try {
        await openLine({
            lineupType: LINEUP,
            titleOverride: 'Đội hình Xeno',
            guests,
            hpOf: hid => byId.get(hid)?.hpPercent ?? 100,
            canUse: h => byId.has(h.id),
            initialPattern: data.lineup.pattern,
            initialSlots: data.lineup.slots,
            initialRelief: data.lineup.relief,
            saveFn: async (slots, pattern, relief) => {
                if (relief < 0) throw new Error('Tướng thuê chỉ xếp được vào đội chính.');
                apply(await GameApi.saveConquerLineup({ pattern, slots: slots.map((hid, i) => ({ slotIndex: i, originalHeroInstanceId: hid })), reliefOriginalHeroInstanceId: relief }));
            },
            onSaved: after,
        });
    } catch (e) { showToast(e.message || 'Không mở được đội hình', true); }
}

async function challenge(id) {
    if (busy) return;
    const alive = data.lineup.slots.map(hid => data.heroes.find(h => h.id === hid)).filter(h => h && !h.dead).length;
    if (!alive) { showToast('Cần ít nhất 1 Anh Hùng ra trận', true); return; }
    if (alive < 5 && data.heroes.filter(h => !h.dead).length > alive && !await openComicConfirmModal({
        title: 'Khiêu chiến', desc: 'Hiện không đủ 5 Anh Hùng chiến đấu, vẫn muốn tiếp tục khiêu chiến?', confirmLabel: 'Xác nhận', cancelLabel: 'Hủy',
    })) return;
    busy = true;
    let res;
    try { res = await GameApi.conquerChallenge(id); } catch (e) { busy = false; showToast(e.message || 'Không thể khiêu chiến', true); return; }
    fightUi?.close();
    await playBattle({ ...res.battle, originalAward: res.award }, {
        host: document.getElementById('classicRoot'),
        ground: FIGHT_GROUND,
        title: data.cells[id - 1].name,
        playerName: state.data?.profile?.username || 'Bạn',
        onClose: async () => {
            busy = false;
            apply(res.conquer);
            await refreshState();
            const c = data.cells[id - 1];
            if (res.victory && c.type === TYPE.CHIP && c.state === STATE.SELECTABLE) openChips(c);
        },
    });
}

// =====================================================================
// Chip: UIChampionSelect, UIChampionBag
// =====================================================================
function fillChip(card, chip) {
    card.img('Image_quality_item', `${CH}champion_pro_bg_${chip.quality}.png`);
    card.img('Image_bg', `${CH}champion_sacred_${chip.pic}.png`);
    const [kind, value] = chip.nature;
    card.img('Image_nature', kind === 1 ? uiTex(RACE_TEX[value]) : `${CH}champion_state_${kind === 2 ? value : 5}.png`);
    css(card.text('Text_name', chip.name), { whiteSpace: 'nowrap', left: '-30px', width: '190px', justifyContent: 'center', fontSize: chip.name.length > 16 ? '15px' : '18px' });
    css(card.text('Text_des', chip.desc), { whiteSpace: 'normal', alignItems: 'flex-start', fontSize: '16px', lineHeight: '1.25' });
}

async function openChips(c) {
    const ui = await openHvbvScreen('UIChampionSelect');
    ui.hide('Panel_info');
    ui.text('Text_sure', 'Xác nhận');
    ui.hide('Button_sure');
    let chosen = null;
    const cards = c.chips.map((chip) => {
        const card = ui.clone('Panel_info');
        css(card.root, { position: 'relative', left: '0', flex: '0 0 auto', cursor: 'pointer' });
        card.hide('Image_bg_select');
        fillChip(card, chip);
        ui.click(card.root, () => {
            chosen = chip.id;
            cards.forEach(x => x.show('Image_bg_select', x === card));
            ui.show('Button_sure');
            css(ui.el('Button_sure'), { left: `${card.root.offsetLeft + 39}px` });
        });
        return card;
    });
    css(ui.el('ListView_sys'), { display: 'flex', flexDirection: 'row', justifyContent: 'center' }).replaceChildren(...cards.map(x => x.root));
    ui.click('Button_sure', () => act(async () => { apply(await GameApi.conquerChip(c.id, chosen)); ui.close(); }, 'Không chọn được Chip'));
}

async function openBag() {
    const ui = await openHvbvScreen('UIChampionBag');
    ui.hide('Panel_info');
    ui.img('Image_title', `${ICON}UITitle/title_86.png`);
    css(ui.text('Text_1_0', 'Chip chỉ có hiệu lực trong Xâm Lược Xeno, mất khi cài lại.'), { justifyContent: 'center' });
    css(ui.text('Text_no_list_des', 'Chưa có Chip'), { whiteSpace: 'nowrap', justifyContent: 'center' });
    ui.show('Image_no_list', !data.chips.length);
    css(ui.el('ListView_sys'), { display: 'flex', flexDirection: 'row', flexWrap: 'wrap', alignContent: 'flex-start', overflowY: 'auto', overflowX: 'hidden' })
        .replaceChildren(...[...data.chips].sort((a, b) => b.quality - a.quality).map((chip) => {
            const card = ui.clone('Panel_info');
            css(card.root, { position: 'relative', left: '0', flex: '0 0 auto' });
            fillChip(card, chip);
            css(card.el('Text_name'), { left: '-28px', width: '186px' });
            return card.root;
        }));
}

// =====================================================================
// Tướng: danh sách, đánh thuê, hồi phục, Đá HP
// =====================================================================
function hpGrid(ui, list) {
    ui.hide('Panel_myhero');
    css(ui.el(list), { display: 'flex', flexDirection: 'row', flexWrap: 'wrap', alignContent: 'flex-start', overflowY: 'auto', overflowX: 'hidden' })
        .replaceChildren(...[...data.heroes].sort((a, b) => b.stars - a.stars || b.level - a.level).map((h) => {
            const cell = ui.clone('Panel_myhero');
            css(cell.root, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto', width: '19.8%' }); // 5 cột như bản gốc
            cell.el('Panel_myhero_item').replaceChildren(heroCell({ ...h, name: h.leased ? `${h.name} (Thuê)` : h.name }));
            cell.bar('LoadingBar_blood', h.hpPercent);
            if (h.dead) gray(cell.root, true);
            if (h.leased) {
                const tag = document.createElement('div');
                tag.textContent = 'Thuê';
                tag.style.cssText = 'position:absolute;right:6px;top:4px;padding:1px 6px;border-radius:6px;background:#1a954a;color:#fff;font:700 14px system-ui;z-index:7';
                cell.root.appendChild(tag);
            }
            return cell.root;
        }));
}

async function openHeroes() {
    const ui = await openHvbvScreen('UIChampionSpriteBag');
    ui.img('Image_title', `${ICON}UITitle/title_83.png`);
    css(ui.text('Text_des', 'Anh hùng ra trận phải từ cấp 20, anh hùng thuê chỉ dùng được trong Xâm Lược Xeno.'), { fontSize: '18px', justifyContent: 'center' });
    hpGrid(ui, 'ListView_hero');
}

async function openHire(c) {
    const ui = await openHvbvScreen('UIChampionHelp');
    ui.hide('Panel_myhero');
    ui.img('Image_title', `${ICON}UITitle/title_82.png`);
    css(ui.el('Text_des'), { whiteSpace: 'nowrap', fontSize: '19px' });
    ui.show('Button_sure', c.state === STATE.SELECTABLE);
    let chosen = null;
    const rows = c.offers.map((o) => {
        const row = ui.clone('Panel_myhero');
        css(row.root, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto', cursor: 'pointer' });
        row.hide('Button_look');
        row.el('Panel_myhero_item').replaceChildren(heroCell(o.hero));
        css(row.text('Text_hero_name', o.hero.name), { whiteSpace: 'nowrap' });
        row.text('Text_power_num', num(o.power));
        const box = row.el('CheckBox_find');
        const paint = () => row.check('CheckBox_find', chosen === o.id);
        ui.click(row.root, () => { chosen = o.id; rows.forEach(r => r.paint()); });
        ui.click(box, () => { chosen = o.id; rows.forEach(r => r.paint()); });
        paint();
        return { root: row.root, paint };
    });
    css(ui.el('ListView_help_hero'), { display: 'flex', flexDirection: 'column' }).replaceChildren(...rows.map(r => r.root));
    ui.click('Button_sure', () => {
        if (!chosen) { showToast('Hãy chọn 1 Anh Hùng.', true); return; }
        act(async () => { apply(await GameApi.conquerHire(c.id, chosen)); ui.close(); showToast('Thuê thành công'); }, 'Không thuê được');
    });
}

async function openRecover(c) {
    const fountain = c.type === TYPE.FOUNTAIN;
    const ui = await openHvbvScreen('UIChampionRecover');
    ui.img('Image_title', `${ICON}UITitle/title_80.png`);
    ui.img('Image_item', `${CH}champion_recover_${fountain ? 2 : 1}.png`);
    css(ui.text('Text_title', TYPE_NAME[c.type]), { whiteSpace: 'nowrap', justifyContent: 'center' });
    css(ui.text('Text_des', fountain ? 'Dùng Thuốc Trị Thương khiến mọi anh hùng còn sống hồi phục 50% HP.'
        : 'Hồi sinh ngẫu nhiên 1 anh hùng đã tử vong với 70% HP; nếu không có anh hùng tử vong thì hồi đầy HP cho anh hùng có HP thấp nhất.'), { whiteSpace: 'normal', fontSize: '19px' });
    hpGrid(ui, 'ListView_hero');
    ui.show('Button_sure', c.state === STATE.SELECTABLE);
    ui.click('Button_sure', async () => {
        const hurt = data.heroes.some(h => !h.dead && h.hpPercent < 100) || (!fountain && data.heroes.some(h => h.dead));
        if (!hurt && !await openComicConfirmModal({ title: 'Xác nhận', desc: 'Không có Anh Hùng bị thương, xác nhận dùng?', confirmLabel: 'Xác nhận', cancelLabel: 'Hủy' })) return;
        await act(async () => {
            apply(await (fountain ? GameApi.conquerFountain(c.id) : GameApi.conquerRevive(c.id)));
            ui.close();
            showToast(fountain ? 'HP của Anh Hùng đã hồi phục' : 'Hộp Trị Liệu đã có hiệu lực');
        }, 'Không dùng được');
    });
}

async function openStone() {
    const ui = await openHvbvScreen('UIChampionRevive');
    ui.img('Image_title', `${ICON}UITitle/title_46.png`);
    ui.img('Image_need_money', itemIcon(1016));
    css(ui.el('Text_des_1'), { whiteSpace: 'normal' });
    css(ui.el('Text_des_2'), { whiteSpace: 'nowrap', justifyContent: 'center' });
    ui.click('Button_help', () => openRuleModal({ title: 'Đá HP', sections: RULES.slice(2) }));
    ui.click('Button_close', () => ui.close());
    const draw = () => { ui.text('Text_need_money', num(data.stones)); hpGrid(ui, 'ListView_goods'); };
    ui.click('Button_sure', async () => {
        if (!data.stones) { showToast('Đá HP không đủ', true); return; }
        const hurt = data.heroes.some(h => h.hpPercent < 100);
        if (!await openComicConfirmModal({
            title: 'Đá HP',
            desc: hurt ? 'Tốn 1 Đá HP để hồi đầy HP và hồi sinh tất cả Anh Hùng, trận sau lực công của tất cả Anh Hùng tăng 30%?' : 'Không có Anh Hùng bị thương, xác nhận dùng?',
            confirmLabel: 'Xác nhận', cancelLabel: 'Hủy',
        })) return;
        await act(async () => {
            apply(await GameApi.conquerStone());
            draw();
            showToast('Hồi phục trạng thái toàn đội, trận tiếp theo tăng 30% lực công');
        }, 'Không dùng được Đá HP');
    });
    draw();
}

// =====================================================================
// Cửa hàng trong bản đồ, càn quét, tổng kết
// =====================================================================
async function openCellShop(id) {
    const ui = await openHvbvScreen('UIChampionShop');
    ['Panel_myhero', 'Button_go'].forEach(n => ui.hide(n));
    ui.img('Image_title', `${ICON}UITitle/title_84.png`);
    css(ui.text('Text_des', 'Mua bất cứ vật phẩm nào thì không thể chọn đường khác'), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '18px' });
    ui.text('Text_relinquish', 'Đi qua');
    ui.click('Button_relinquish', () => act(async () => { apply(await GameApi.conquerLeaveShop(id)); ui.close(); }, 'Không đi qua được'));
    const draw = () => {
        const c = data.cells[id - 1];
        const can = c.state === STATE.SELECTABLE;
        ui.show('Button_relinquish', can);
        css(ui.el('ListView_item'), { display: 'flex', flexDirection: 'row', flexWrap: 'wrap', alignContent: 'flex-start' }).replaceChildren(...c.goods.map((g) => {
            const row = ui.clone('Panel_myhero');
            css(row.root, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto' });
            row.el('Panel_myhero_item').replaceChildren(itemOf(g.item));
            css(row.text('Text_item_name', g.item.name), { whiteSpace: 'nowrap', fontSize: g.item.name.length > 16 ? '15px' : '18px' });
            row.show('Image_discount', g.discount < 10000);
            css(row.text('Text_discount', `-${Math.round(100 - g.discount / 100)}%`), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '15px' });
            row.show('Image_soldout', g.soldOut);
            row.show('Button_costbuy', !g.soldOut);
            row.img('Image_coin', itemIcon(g.costIcon));
            row.text('Text_costbuy', fmtCompact(g.price));
            gray(row.el('Button_costbuy'), !can);
            row.click('Button_costbuy', async () => {
                if (!can) { showToast('Chưa đi tới ô này.', true); return; }
                if (!await openComicConfirmModal({ title: 'Mua vật phẩm', desc: `Mua ${g.item.name} ×${num(g.item.count)} với ${num(g.price)} Kim Cương?`, confirmLabel: 'Mua', cancelLabel: 'Hủy' })) return;
                await act(async () => {
                    const r = await GameApi.conquerBuy(id, g.index);
                    apply(r.conquer);
                    await refreshState();
                    draw();
                    showAward(r.award, 'MUA THÀNH CÔNG');
                }, 'Không mua được');
            });
            return row.root;
        }));
    };
    draw();
}

async function openTips() {
    try { localStorage.setItem(tipStore(), String(data.periodKey)); } catch { /* chế độ riêng tư */ }
    const ui = await openHvbvScreen('UIChampionTips');
    ui.img('Image_level', `${CH}ui_champion_level_${data.difficultyLevel}.png`);
    const last = data.lastDifficulty;
    css(ui.text('Text_des', !last ? 'Độ khó lần trước: Không'
        : data.lastAuto ? `Độ khó lần trước: ${last}, càn quét vượt ải` : `Độ khó lần trước: ${last}, vượt ải tầng ${data.lastLayer}`), { whiteSpace: 'nowrap', justifyContent: 'center' });
    css(ui.el('Text_des_0'), { whiteSpace: 'nowrap', justifyContent: 'center' });
}

async function openSweep() {
    let fx = null;
    const ui = await openHvbvScreen('UIChampionSkip', { onClose: () => fx?.dispose() });
    ui.img('Image_item', itemIcon(8002));
    ui.text('Text_cost_num', num(data.sweepCost));
    ui.click('Button_back', () => ui.close());
    ui.click('Button_sure', () => act(async () => {
        const r = await GameApi.conquerSweep();
        apply(r.conquer);
        await refreshState();
        ui.close();
        openOver(r.award, true);
    }, 'Không càn quét được'));
}

async function openOver(award, swept) {
    let fx = null;
    const ui = await openHvbvScreen('UIChampionOverElse', { onClose: () => fx?.dispose() });
    ui.hide('Panel_goods');
    ui.click('Button_over', () => ui.close());
    css(ui.el('Text_over'), { whiteSpace: 'nowrap', left: '0', width: '162px', justifyContent: 'center', fontSize: '19px' });
    css(ui.text('Text_des', data.difficultyLevel === 8 ? 'Chúc mừng vượt qua toàn bộ độ khó ải, bạn chính là Vương Bài' : 'Lần sau sẽ khiêu chiến độ khó cao hơn'),
        { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '20px' });
    ui.show('Text_des', !swept);
    css(ui.el('ListView_reward'), { display: 'flex', flexDirection: 'row', flexWrap: 'wrap', justifyContent: 'center', gap: '10px 14px', overflowY: 'auto' })
        .replaceChildren(...award.map(it => itemOf(it)));
    fx = createUiSpineOverlay(ui.root, 6, 1, { band: [700, 260] });
    fx?.play(59, 351, 823, { anim: 'animation_1', hold: true });
}
