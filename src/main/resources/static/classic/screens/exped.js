// Classic — Viễn Chinh Bụi Sao. Dựng theo UIExpedList (danh sách bản đồ), UIExpedCity, UIExpedition (bản đồ lục giác), UIExpedFight, UIExpedUseBuild,
// UIExpedSelectHero, UIExpedMonsterReward, UIExpedMonsterBox, UIExpedHeroList, UIExpedBoxReward, UIExpedGuide, UIExpedWin, UIChampionOver. Nối /api/original/exped.
import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRuleModal } from '../core/confirm.js';
import { ICON, RACE_TEX, act, childOf, column, css, gray, heroCells, itemOf, leaderModel, midText, num, rowClone, rowOf, showAward, standOn } from '../core/mode-ui.js';
import { refreshState, showToast, state } from '../core/state.js';
import { openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { BUFF_FX_DIR, createUiSpineOverlay } from '../engine/spine-stage.js';
import { openBattleStatsModalFromReport, playBattle } from './battle.js';
import { openLine } from './line.js';

const RES = '/classic-game/res/';
const EX = `${ICON}UIExped/exped_`;
const TYPE = { HOSPITAL: 1, FOUNTAIN: 2, BUTTON: 3, BARRIER: 4, NINJA: 5, DEVICE: 6, PORTAL: 7, TRAP: 8, CHEST: 11, PHONE: 12 };
const FIGHTS = [9, 13, 14, 15, 16];
/** Lưới của UIExpedition:getCocosWolrdPos: gạch 164×189, hàng cách 3/4 chiều cao, hàng chẵn lệch nửa ô. */
const TW = 164;
const TH = 189;
const STEP = TH * 0.75;
const PAD_TOP = 330;
const PAD_BOTTOM = 330;
const STEP_MS = 340;
/** Đáy của ScrollView_1 trong khung 720×1280. */
const VIEW_BOTTOM = 97;
const VIEW_H = 1183;

/** TAB_Rule 87. */
const RULES = [{
    heading: 'Quy tắc',
    lines: ['Ải Viễn Chinh có nhiều yếu tố bản đồ, khám phá bản đồ có thể nhận lợi ích tương ứng.',
        'Ải Viễn Chinh có thể có nhiều tuyến đường, tìm thấy tuyến đường tốt nhất có thể nhận được rương cuối cùng dễ dàng hơn.',
        'Viễn chinh có thể rút lui mở lại hoặc đổi ải bất cứ lúc nào; sau đó sẽ cài lại toàn bộ yếu tố bản đồ trừ rương, vào lại không tốn gì.',
        'Sau khi đánh bại địch được nhận chiến lợi phẩm, chỉ có hiệu lực trong lần viễn chinh này.',
        'Rương trong mỗi ải chỉ được nhận 1 lần.', 'Quân địch đã chiến thắng, sau khi rút lui mở lại có thể bỏ qua chiến đấu.',
        'Chú ý: Phân Thân Bất Tử Ám Ảnh không thể trực tiếp đánh bại, cần hạ Bản Thể Ám Ảnh trước.'],
}];

let listUi = null;
let mapUi = null;
let data = null;
let board = null;
let heroCell = null;
let fx = null;
let page = 0;
let busy = false;
let actors = new Map();
let me = null;
let world = null;

export function closeExped() { mapUi?.close(); listUi?.close(); }

const levelOf = (id) => data.levels.find(l => l.id === id);

// =====================================================================
// UIExpedList
// =====================================================================
export async function openExped() {
    closeExped();
    try { [data, heroCell] = await Promise.all([GameApi.getExped(), heroCells()]); } catch (e) { showToast(e.message || 'Không tải được Viễn Chinh', true); return null; }
    if (!data.open) { showToast(data.openText, true); return null; }
    const ui = await openHvbvScreen('UIExpedList', { touchClose: false, onClose: () => { ui.fx?.dispose(); if (listUi === ui) listUi = null; } });
    listUi = ui;
    ui.hide('Panel_city');
    ui.click('Button_back', () => ui.close());
    ui.click('Panel_touch', () => ui.close());
    page = data.level ? levelOf(data.level).type : page || 1;
    ['Button_hero', 'Button_support_equip', 'Button_exped'].forEach((n, i) => ui.click(n, () => { page = i + 1; drawList(); }));
    drawList();
    return ui;
}

function drawList() {
    const ui = listUi;
    if (!ui) return;
    ui.img('Image_big_bg', `${RES}images/UIExpedList/expedlist_bg_${page}.png`);
    ui.img('Image_title', `${EX}page_${page}.png`);
    [['Button_hero', 'Text_hero', 'Quyển Anh Hùng'], ['Button_support_equip', 'Text_support_equip', 'Quyển Linh Thú'], ['Button_exped', 'Text_exped', 'Quyển Tarot']].forEach(([b, t, name], i) => {
        midText(ui, t, name, 140, { fontSize: '18px', color: page === i + 1 ? '#ffe873' : '#fff' });
        css(ui.el(b), { filter: page === i + 1 ? 'brightness(1.25) saturate(1.3)' : '' });
    });
    let here = null;
    column(ui.el('ListView_city'), data.levels.filter(l => l.type === page).map((l) => {
        const row = rowClone(ui, 'Panel_city');
        const now = l.id === data.level;
        const done = l.progress === 100;
        row.img('Image_city_bg', `${RES}images/UIExpedCity/expedcity_banner_${l.banner}.png`);
        css(row.text('Text_name', l.name), { whiteSpace: 'nowrap', justifyContent: 'center' });
        row.show('Image_fighting', now);
        row.show('Image_fight', done && !now && !l.locked);
        row.hide('Panel_no');
        row.show('Panel_lock', l.locked);
        row.show('Image_item_lock', l.locked);
        row.show('Image_got', done);
        css(row.text('Text_lock', `Mở khóa khi vượt ải chính ${l.clear}`), { whiteSpace: 'nowrap', justifyContent: 'center' });
        row.show('LoadingBar_2', !l.locked);
        row.show('Text_num', !l.locked);
        row.bar('LoadingBar_2', l.progress);
        css(row.text('Text_num', `${l.progress}%`), { whiteSpace: 'nowrap', justifyContent: 'center' });
        row.el('Panel_item').replaceChildren(itemOf(l.treasure, 110));
        row.click(row.root, () => { if (l.locked) showToast(`Mở khóa khi vượt ải chính ${l.clear}`, true); else openCity(l.id); });
        if (now) here = row.root;
        return row.root;
    }));
    here?.scrollIntoView({ block: 'center' });
}

// =====================================================================
// UIExpedCity
// =====================================================================
async function openCity(id) {
    const l = levelOf(id);
    const now = id === data.level;
    const ui = await openHvbvScreen('UIExpedCity');
    ui.img(ui.el('Text_city_name').previousElementSibling, `${RES}images/UIExpedCity/expedcity_bg_${l.bg}.png`);
    css(ui.text('Text_city_name', l.name), { whiteSpace: 'nowrap', justifyContent: 'center' });
    ui.el('Panel_big_reward').replaceChildren(itemOf(l.treasure, 110));
    css(ui.el('Text_big_reward'), { whiteSpace: 'nowrap', justifyContent: 'center' });
    ['Text_des', 'Text_tips_1'].forEach(n => css(ui.el(n), { whiteSpace: 'nowrap', justifyContent: 'center' }));
    css(ui.text('Text_num', `${l.boxes}/${l.boxTotal}`), { whiteSpace: 'nowrap', justifyContent: 'center' });
    ui.bar('LoadingBar_2', l.progress);
    ui.show('Button_go', !now);
    ui.show('Button_back', now);
    ui.show('Button_goon', now);
    midText(ui, childOf(ui.el('Button_goon'), 'Text_get'), 'Tiếp tục', 162);
    midText(ui, childOf(ui.el('Button_back'), 'Text_get'), 'Rút lui', 162);
    midText(ui, 'Text_go', 'Bắt đầu', 162);
    ui.click('Button_box', () => openBoxes(l));
    ui.click('Button_goon', () => { ui.close(); if (!mapUi) enter(id); });
    ui.click('Button_go', async () => {
        if (data.level && !await openComicConfirmModal({
            title: 'Đổi bản đồ', desc: `Đang viễn chinh ở ${levelOf(data.level).name}. Vào ${l.name} sẽ cài lại tiến trình bản đồ cũ (trừ rương), xác nhận?`, confirmLabel: 'Xác nhận', cancelLabel: 'Hủy',
        })) return;
        if (data.level && !await act(async () => { data = await GameApi.expedRetreat(); }, 'Không rút lui được')) return;
        ui.close();
        await enter(id);
    });
    ui.click('Button_back', async () => {
        if (l.progress < 100 && !await openComicConfirmModal({
            title: 'Rút lui', desc: 'Rút lui sẽ cài lại mọi yếu tố bản đồ và chiến lợi phẩm, trừ rương đã mở. Xác nhận?', confirmLabel: 'Xác nhận', cancelLabel: 'Hủy',
        })) return;
        if (await act(async () => { data = await GameApi.expedRetreat(); }, 'Không rút lui được')) {
            showToast('Đã thành công rút khỏi ải');
            ui.close();
            mapUi?.close();
            if (listUi) drawList(); else openExped();
        }
    });
}

async function openBoxes(l) {
    let items;
    try { items = await GameApi.expedBoxes(l.id); } catch (e) { showToast(e.message || 'Không tải được thưởng', true); return; }
    const ui = await openHvbvScreen('UIExpedBoxReward');
    ui.hide('Panel_item');
    css(ui.el('Text_tips'), { whiteSpace: 'normal', textAlign: 'center', justifyContent: 'center' });
    rowOf(ui.el('ListView_reward'), items, 110);
    midText(ui, 'Text_sure', 'Xác nhận', 162);
    ui.click('Button_Sure', () => ui.close());
}

// =====================================================================
// UIExpedition
// =====================================================================
async function enter(id) {
    let r;
    try { r = await GameApi.expedEnter(id); } catch (e) { showToast(e.message || 'Không vào được bản đồ', true); return; }
    data = r.exped;
    board = r.board;
    const ui = await openHvbvScreen('UIExpedition', {
        touchClose: false,
        onClose: () => { fx?.dispose(); fx = null; me = null; world = null; actors = new Map(); busy = false; if (mapUi === ui) mapUi = null; if (listUi) drawList(); },
    });
    mapUi = ui;
    listUi?.close();
    ['Panel_land', 'Panel_build', 'Image_me', 'Image_edge', 'Panel_add'].forEach(n => ui.hide(n));
    ui.click('Button_back', () => { ui.close(); openExped(); });
    ui.click('Button_ques', () => openRuleModal({ title: 'Viễn Chinh Bụi Sao', sections: RULES }));
    ui.click('Button_hero', openHeroes);
    ui.click('Button_box', openSpoils);
    ui.click('Button_menu', () => openCity(data.level));
    ui.click('Button_location', () => centre(true));
    [['Button_hero', 'Anh Hùng'], ['Button_box', 'Chiến lợi phẩm'], ['Button_menu', 'Tiến độ']].forEach(([b, t]) => midText(ui, childOf(ui.el(b), 'Text_1'), t, 144, { fontSize: '20px' }));
    midText(ui, 'Text_location', 'Định vị', 60, { fontSize: '16px' });
    css(ui.text('Text_city', levelOf(id).name), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '24px', left: '0', width: '273px', transform: 'none' });
    fx = createUiSpineOverlay(ui.root, 2, 1);
    css(ui.el('Panel_btn'), { zIndex: 4, pointerEvents: 'none' });
    ui.el('Panel_btn').querySelectorAll('.hvu-btn').forEach(b => css(b, { pointerEvents: 'auto' }));
    buildWorld(ui);
    paint();
    centre(false);
    placeMe();
    if (r.story.length) await openStory(r.story);
}

const colOf = (b) => (b - 1) % board.w + 1;
const rowNo = (b) => Math.floor((b - 1) / board.w) + 1;
/** Góc trên-trái của ô trong bản đồ cuộn. */
const boxOf = (b) => ({ x: TW * (colOf(b) - 1) + (rowNo(b) % 2 === 0 ? TW / 2 : 0), y: PAD_TOP + STEP * (rowNo(b) - 1) });
/** Chỗ đứng của nhân vật: cách đáy ô 49. */
const footOf = (b) => { const p = boxOf(b); return { x: p.x + TW / 2, y: p.y + TH - 49 }; };

function buildWorld(ui) {
    const view = css(ui.el('ScrollView_1'), { overflow: 'auto', scrollbarWidth: 'none', touchAction: 'pan-x pan-y', cursor: 'grab' });
    const div = (style) => css(document.createElement('div'), { position: 'absolute', pointerEvents: 'none', ...style });
    const root = div({ left: '0', top: '0', width: `${TW * board.w + TW / 2}px`, height: `${PAD_TOP + STEP * (board.h - 1) + TH + PAD_BOTTOM}px`, pointerEvents: 'auto' });
    const layers = [0, 1, 2].map(() => root.appendChild(div({ inset: '0' })));
    board.tiles.forEach((gid, i) => {
        if (!gid) return;
        const p = boxOf(i + 1);
        // đế dưới gạch: chỉ 6 bản đồ đầu có hình exped_base
        if (data.level <= 6) layers[0].appendChild(div({ left: `${p.x}px`, top: `${p.y + TH / 2 + 46}px`, width: '164px', height: '96px', background: `url('${EX}base_${data.level}.png') center/100% 100% no-repeat` }));
        const set = board.tilesets.filter(t => t.first <= gid).at(-1);
        const n = gid - set.first;
        layers[1].appendChild(div({ left: `${p.x}px`, top: `${p.y}px`, width: `${set.width}px`, height: `${set.height}px`,
            background: `url('${RES}maps/${set.image}') -${(n % set.columns) * set.width}px -${Math.floor(n / set.columns) * set.height}px no-repeat` }));
    });
    view.replaceChildren(root);
    world = { view, root, build: layers[2], cells: new Map(), ring: root.appendChild(div({ width: '80px', height: '80px', background: `url('${uiTex('ui_expedition_6.png')}') center/contain no-repeat`, zIndex: 3 })) };
    // chuột kéo bản đồ như ScrollView; chạm thì để trình duyệt tự cuộn
    let drag = null;
    let moved = 0;
    view.addEventListener('pointerdown', (e) => { moved = 0; drag = e.pointerType === 'mouse' ? { x: e.clientX, y: e.clientY, l: view.scrollLeft, t: view.scrollTop } : null; });
    view.addEventListener('pointermove', (e) => {
        if (!drag) return;
        const k = view.offsetWidth / view.getBoundingClientRect().width;
        moved = Math.max(moved, Math.hypot(e.clientX - drag.x, e.clientY - drag.y));
        if (moved > 6) { view.scrollLeft = drag.l - (e.clientX - drag.x) * k; view.scrollTop = drag.t - (e.clientY - drag.y) * k; }
    });
    ['pointerup', 'pointerleave', 'pointercancel'].forEach(n => view.addEventListener(n, () => { drag = null; }));
    view.addEventListener('scroll', slide, { passive: true });
    root.addEventListener('click', (e) => {
        if (moved > 6) return;
        const r = root.getBoundingClientRect();
        const k = root.offsetWidth / r.width;
        const x = (e.clientX - r.left) * k;
        const y = (e.clientY - r.top) * k;
        // ô lục giác có tâm gần điểm chạm nhất
        let best = 0;
        let near = Infinity;
        const row = Math.round((y - PAD_TOP - TH / 2) / STEP) + 1;
        for (let rr = Math.max(1, row - 1); rr <= Math.min(board.h, row + 1); rr++) {
            for (let c = 1; c <= board.w; c++) {
                const b = (rr - 1) * board.w + c;
                const p = boxOf(b);
                const d = Math.hypot(p.x + TW / 2 - x, p.y + TH / 2 - y);
                if (d < near) { near = d; best = b; }
            }
        }
        if (near < TH / 2 && board.tiles[best - 1]) touch(best);
    });
}

const toScreen = (p) => ({ x: p.x - world.view.scrollLeft, y: VIEW_BOTTOM + VIEW_H - (p.y - world.view.scrollTop) });

function slide() {
    if (!world) return;
    actors.forEach((a) => { if (a.fx) Object.assign(a.fx, toScreen(a.at)); });
    if (me?.fx) Object.assign(me.fx, toScreen(me.at));
    clearTimeout(world.lazy);
    world.lazy = setTimeout(wake, 60);
}

/** Vòng sáng dưới chân thủ vệ (TAB_ExpeditionMonster.ModelAdd → res/sbuff). */
async function footEffect(id, p) {
    const data = await fx.stage.loadData(`sbuff_${id}`, BUFF_FX_DIR).catch(() => null);
    return data && world && fx?.stage.running ? fx.stage.addEffect(data, 'animation', p.x, p.y, { scale: 0.33, loop: true, hold: true, z: 3 }) : null;
}

/** Chỉ nạp hình nhân vật ở gần khung nhìn. */
function wake() {
    if (!world || !fx) return;
    actors.forEach((a) => {
        const p = toScreen(a.at);
        if (a.loading || a.fx || p.x < -120 || p.x > 840 || p.y < -160 || p.y > 1380) return;
        a.loading = true;
        const load = a.effect ? fx.play(a.effect, p.x, p.y, { loop: true, z: 2 })
            : a.foot ? footEffect(a.foot, p)
            : standOn(fx, a.model, p.x, p.y, 0.33, () => Boolean(world));
        load.then((e) => {
            a.loading = false;
            if (!e) return;
            if (a.dead || !world) { e.done = true; return; }
            a.fx = Object.assign(e, toScreen(a.at));
        });
    });
}

function centre(smooth) {
    const p = footOf(data.map.stand);
    world.view.scrollTo({ left: p.x - 360, top: p.y - VIEW_H / 2 - 40, behavior: smooth ? 'smooth' : 'auto' });
    slide();
}

const PROP = {
    [TYPE.HOSPITAL]: b => !b.opened && '1', [TYPE.FOUNTAIN]: b => !b.opened && '2', [TYPE.BUTTON]: b => (b.opened ? '3_1' : '3'), [TYPE.BARRIER]: b => !b.opened && '4',
    [TYPE.NINJA]: b => !b.opened && '5', [TYPE.DEVICE]: b => (b.sub === 1 ? (b.opened ? '6_1' : '6') : b.opened ? '6_21' : '6_20'), [TYPE.PORTAL]: b => b.opened && `7_${b.sub}`,
    [TYPE.TRAP]: b => !b.opened && `8_${b.sub === 2 ? 1 : 2}`, [TYPE.CHEST]: b => !b.opened && { 1: '11', 2: '11_1', 3: '11_2' }[b.sub], [TYPE.PHONE]: b => !b.opened && '12',
};

function paint() {
    const ui = mapUi;
    if (!ui || !data.map) return;
    const l = levelOf(data.level);
    css(ui.text('Text_box_num', `${l.boxes}/${l.boxTotal}`), { whiteSpace: 'nowrap', justifyContent: 'center' });
    ui.bar('LoadingBar_box', l.progress);
    const { guardHp, guardAtk } = data.map;
    ui.show('Panel_add', guardHp + guardAtk > 0);
    ui.hide('Text_attack');
    css(ui.text('Text_life', `#C(#FFFFFF)Thủ Vệ Cuối #C(#5EFF5E)${[guardHp && `HP +${guardHp}%`, guardAtk && `Công +${guardAtk}%`].filter(Boolean).join(' ')}`),
        { whiteSpace: 'nowrap', left: '0', width: '482px', justifyContent: 'center', transform: 'none' });
    board.land.forEach(b => setActor(`land${b}`, { effect: board.landEffect, at: { x: footOf(b).x, y: footOf(b).y - 40 } }));
    data.map.blocks.forEach((b) => {
        const fight = FIGHTS.includes(b.type);
        const pic = fight ? b.canPick && `${b.type}_1` : PROP[b.type]?.(b);
        const model = fight && !b.opened && !b.hidden ? b.modelId : '';
        const key = `${pic}|${model}|${b.title}`;
        const old = world.cells.get(b.block);
        if (old?.key === key) return;
        old?.el?.remove();
        const p = boxOf(b.block);
        let el = null;
        if (pic || (model && b.title)) {
            el = css(document.createElement('div'), { position: 'absolute', left: `${p.x}px`, top: `${p.y}px`, width: '164px', height: '189px', pointerEvents: 'none', zIndex: rowNo(b.block) });
            if (pic) el.appendChild(css(document.createElement('div'), { position: 'absolute', left: '8.6px', bottom: '0.5px', width: '150px', height: '150px', background: `url('${EX}prop_${pic}.png') center/contain no-repeat` }));
            if (model && b.title) {
                const t = css(document.createElement('div'), { position: 'absolute', left: '50%', bottom: '196px', transform: 'translateX(-50%)', padding: '5px 14px', whiteSpace: 'nowrap', color: '#fff',
                    font: "700 18px 'HVBV-UTM',sans-serif", textShadow: '0 1px 2px #000', background: `url('${uiTex('ui_expedition_2.png')}') center/100% 100% no-repeat` });
                t.textContent = b.title;
                el.appendChild(t);
            }
            world.build.appendChild(el);
        }
        world.cells.set(b.block, { key, el });
        setActor(`foot${b.block}`, model && b.footEffect ? { foot: b.footEffect, at: { x: p.x + 80, y: p.y + TH - 24 } } : null);
        setActor(`b${b.block}`, model ? { model, at: { x: p.x + 80, y: p.y + TH - 48 } } : null);
    });
    wake();
}

function setActor(key, next) {
    const old = actors.get(key);
    if (old && next && old.model === next.model && old.effect === next.effect && old.foot === next.foot) return;
    if (old) { old.dead = true; if (old.fx) old.fx.done = true; actors.delete(key); }
    if (next) actors.set(key, next);
}

function placeMe() {
    const at = footOf(data.map.stand);
    if (!me) {
        me = { at };
        const mine = me;
        leaderModel().then(id => id && fx && standOn(fx, id, 0, 0, 0.33, () => me === mine)).then((e) => { if (e) { mine.fx = Object.assign(e, toScreen(mine.at)); mine.fx.z = 6; } });
    } else me.at = at;
    ring();
    slide();
}

const ring = () => css(world.ring, { left: `${me.at.x - 40}px`, top: `${me.at.y - 225}px` });

/** Đi qua từng ô, bản đồ trượt theo nhân vật. */
async function walk(path) {
    if (!path.length || !me) return;
    if (me.fx?.data.findAnimation('move')) me.fx.st.setAnimation(0, 'move', true);
    for (const b of path) {
        const from = me.at;
        const to = footOf(b);
        if (me.fx) me.fx.flip = to.x <= from.x;
        const start = performance.now();
        await new Promise((done) => {
            const step = (now) => {
                const k = Math.min(1, (now - start) / STEP_MS);
                if (!world || !me) { done(); return; }
                me.at = { x: from.x + (to.x - from.x) * k, y: from.y + (to.y - from.y) * k };
                ring();
                world.view.scrollLeft = me.at.x - 360;
                world.view.scrollTop = me.at.y - VIEW_H / 2 - 40;
                slide();
                if (k < 1) requestAnimationFrame(step); else done();
            };
            requestAnimationFrame(step);
        });
        if (!world) return;
    }
    if (me?.fx) me.fx.st.setAnimation(0, 'holdon', true);
}

async function touch(b) {
    if (busy) return;
    busy = true;
    let r = null;
    try { r = await GameApi.expedGo(b); } catch (e) { showToast(e.message || 'Chưa thể đến', true); }
    if (r) await walk(r.path);
    busy = false;
    if (!r || !mapUi) return;
    await after(r);
    if (r.act && mapUi) openBlock(r.act);
}

/** Áp kết quả một bước: vẽ lại bản đồ, thông báo, thưởng, lời thoại, hoàn thành. */
async function after(r) {
    const from = data.map?.stand;
    data = r.exped;
    paint();
    placeMe();
    if (data.map.stand !== from && !r.path.includes(data.map.stand) && r.path.length) centre(true);
    r.notes.forEach(n => showToast(n));
    if (r.award.length) { refreshState(); await showAward(r.award, 'RƯƠNG VIỄN CHINH'); if (!mapUi) return; }
    if (r.story.length) await openStory(r.story);
    if (r.complete) await openOver();
}

const blockOf = (no) => data.map.blocks.find(b => b.block === no);

function openBlock(no) {
    const b = blockOf(no);
    if (!b) return;
    if (FIGHTS.includes(b.type)) { if (b.canPick) openLoot(no); else openFight(no); return; }
    if (b.type === TYPE.PHONE) openPhone(no); else openBuild(b);
}

const step = (send, fallback) => act(async () => { await after(await send()); }, fallback);

// ------------------------------------------------------------------ công trình

async function openBuild(b) {
    const ui = await openHvbvScreen('UIExpedUseBuild');
    ui.img('Image_title', `${ICON}UITitle/title_93.png`);
    ui.img('Image_build', `${EX}prop_${PROP[b.type](b) || b.type}.png`);
    css(ui.text('Text_player_name', b.name), { whiteSpace: 'nowrap' });
    css(ui.text('Text_integral', b.desc), { whiteSpace: 'normal', alignItems: 'flex-start', fontSize: '20px' });
    midText(ui, 'Text_challenge', b.opened ? 'Đã sử dụng' : 'Sử dụng', 162);
    gray(ui.el('Button_challenge'), b.opened);
    ui.click('Button_challenge', () => { if (!b.opened) { ui.close(); step(() => GameApi.expedUse(b.block), 'Không dùng được'); } });
}

async function openPhone(no) {
    let list;
    try { list = await GameApi.expedOffers(no); } catch (e) { showToast(e.message || 'Không gọi được', true); return; }
    const ui = await openHvbvScreen('UIExpedSelectHero');
    ['Panel_hero', 'Panel_goods'].forEach(n => ui.hide(n));
    ui.img('Image_title', `${ICON}UITitle/title_169.png`);
    css(ui.el('Text_tips'), { whiteSpace: 'nowrap', justifyContent: 'center', left: '0', width: '720px', transform: 'none', fontSize: '21px' });
    column(ui.el('ListView_reward'), list.map((h, i) => {
        const row = rowClone(ui, 'Panel_hero');
        row.show('Panel_item');
        row.el('Panel_item').replaceChildren(heroCell(h, 110));
        row.img('Image_camp', uiTex(RACE_TEX[h.race]));
        css(row.text('Text_name', h.name), { whiteSpace: 'nowrap' });
        css(row.text('Text_num', num(h.power)), { whiteSpace: 'nowrap', left: '228px' });
        midText(row, 'Text_1', 'Chọn', 162);
        row.click('Button_choose', () => { ui.close(); step(() => GameApi.expedHire(no, i), 'Không mời được'); });
        return row.root;
    }));
}

function spoil(ui, b) {
    const row = rowClone(ui, 'Panel_box');
    row.img('Image_item', `${EX}icon_${b.icon}.png`);
    row.img('Image_camp', b.typeIcon > 10 ? uiTex(`common_${b.typeIcon}.png`) : `${ICON}Race/race_${b.typeIcon}.png`);
    row.img('Image_item_bg', uiTex(`quality_bg_${b.quality}.png`));
    css(row.text('Text_name', b.name), { whiteSpace: 'nowrap', color: '#a8320c', textShadow: 'none' });
    css(row.text('Text_name_0', b.text), { whiteSpace: 'normal', fontSize: '18px', alignItems: 'flex-start' });
    return row;
}

async function openLoot(no) {
    let list;
    try { list = await GameApi.expedLoot(no); } catch (e) { showToast(e.message || 'Không tải được chiến lợi phẩm', true); return; }
    const ui = await openHvbvScreen('UIExpedMonsterReward');
    ui.hide('Panel_box');
    ui.img('Image_title', `${ICON}UITitle/title_170.png`);
    css(ui.el('Text_1'), { whiteSpace: 'normal', textAlign: 'center' });
    column(ui.el('ListView_commodity'), list.map((b) => {
        const row = spoil(ui, b);
        midText(row, 'Text_1', 'Chọn', 162);
        row.click('Button_choose', () => { ui.close(); step(() => GameApi.expedPick(no, b.id), 'Không chọn được'); });
        return row.root;
    }));
}

async function openSpoils() {
    const ui = await openHvbvScreen('UIExpedMonsterBox');
    ui.hide('Panel_box');
    ui.img('Image_title', `${ICON}UITitle/title_170.png`);
    css(ui.el('Text_1'), { whiteSpace: 'normal', textAlign: 'center' });
    ui.show('Image_1', !data.map.buffs.length);
    column(ui.el('ListView_commodity'), data.map.buffs.map(b => spoil(ui, b).root));
}

function heroBox(ui, h) {
    const cell = rowClone(ui, 'Panel_hero_fight');
    cell.bar('LoadingBar_hp', h.hpPercent);
    // ItemHero cũng có node Image_dead nên chỉnh trước khi gắn thẻ tướng vào
    css(cell.show('Image_dead', h.dead), { zIndex: 3 });
    cell.el('Panel_heroicon').replaceChildren(heroCell(h, 110));
    if (h.help) {
        const tag = css(document.createElement('div'), { position: 'absolute', left: '4px', bottom: '34px', padding: '1px 8px', borderRadius: '8px', background: '#c2410c', color: '#fff', font: "700 15px 'HVBV-UTM',sans-serif", zIndex: 4 });
        tag.textContent = 'Hỗ trợ';
        cell.root.appendChild(tag);
    }
    return cell.root;
}

async function openHeroes() {
    const ui = await openHvbvScreen('UIExpedHeroList');
    ui.hide('Panel_hero_fight');
    ui.img('Image_title', `${ICON}UITitle/title_154.png`);
    let race = 6;
    const draw = () => {
        for (let i = 1; i <= 7; i++) ui.show(childOf(ui.el(`Button_${i}`), 'Image_be'), i === race);
        css(ui.el('ListView_commodity'), { display: 'flex', flexDirection: 'row', flexWrap: 'wrap', gap: '8px 14px', alignContent: 'flex-start', overflowY: 'auto', overflowX: 'hidden' })
            .replaceChildren(...data.map.heroes.filter(h => race === 6 || h.race === race).map(h => heroBox(ui, h)));
    };
    for (let i = 1; i <= 7; i++) ui.click(`Button_${i}`, () => { race = i; draw(); });
    draw();
}

// ------------------------------------------------------------------ chiến đấu

async function openFight(no) {
    let s;
    try { s = await GameApi.expedStage(no); } catch (e) { showToast(e.message || 'Không mở được trận', true); return; }
    const ui = await openHvbvScreen('UIExpedFight');
    ui.hide('Panel_hero_fight');
    ui.img('Image_title', `${ICON}UITitle/title_64.png`);
    css(ui.el('Text_tips'), { whiteSpace: 'normal', textAlign: 'center' });
    midText(ui, 'Text_team', 'Bày trận', 106, { fontSize: '20px' });
    ['ListView_enemy', 'ListView_mine'].forEach(n => css(ui.el(n), { display: 'flex', flexDirection: 'row', gap: '14px', overflow: 'visible' }));
    ui.el('ListView_enemy').replaceChildren(...s.foes.map(f => heroBox(ui, f)));
    const mine = () => {
        const { slots, relief } = data.map.lineup;
        const team = [...slots, relief].map(id => data.map.heroes.find(h => h.id === id)).filter(h => h && !h.dead);
        ui.el('ListView_mine').replaceChildren(...team.map(h => heroBox(ui, h)));
        ui.show('Text_no', !team.length);
        return team.length;
    };
    mine();
    let skip = s.canJump;
    ui.show('CheckBox_1', s.canJump);
    ui.show('Text_jump', s.canJump);
    css(ui.el('Text_jump'), { whiteSpace: 'nowrap', fontSize: '16px' });
    ui.check('CheckBox_1', skip);
    ui.click('CheckBox_1', () => { skip = !skip; ui.check('CheckBox_1', skip); });
    ui.click('Button_team', () => lineup(s, mine));
    midText(ui, 'Text_fight', 'Khiêu chiến', 162);
    ui.click('Button_fight', () => {
        const go = () => { ui.close(); return fight(no, s.name, s.ground, skip); };
        if (skip && mine()) go(); else lineup(s, go);
    });
}

async function lineup(s, then) {
    const heroes = new Map(data.map.heroes.map(h => [h.id, h]));
    try {
        await openLine({
            titleOverride: s.name,
            guests: data.map.heroes.filter(h => h.help).map(h => ({ id: h.id, originalHeroId: h.originalHeroId, displayName: `${h.name} (Hỗ trợ)`, modelId: h.modelId, stars: h.stars, level: h.level,
                quality: h.quality, race: h.race, type: h.type, combatPower: h.power })),
            hpOf: id => heroes.get(id)?.hpPercent ?? 100,
            initialPattern: data.map.lineup.pattern, initialSlots: data.map.lineup.slots, initialRelief: data.map.lineup.relief || 0,
            saveFn: async (slots, pattern, relief) => {
                if (relief < 0) throw new Error('Tướng hỗ trợ chỉ xếp được vào đội chính.');
                data = await GameApi.expedLineup({ pattern, slots, relief: relief || null });
            },
            onSaved: then,
        });
    } catch (e) { showToast(e.message || 'Không mở được đội hình', true); }
}

async function fight(no, title, ground, skip) {
    if (busy) return;
    busy = true;
    let r;
    try { r = await GameApi.expedFight(no); } catch (e) { busy = false; showToast(e.message || 'Không thể khiêu chiến', true); return; }
    const finish = async () => {
        busy = false;
        if (r.victory) await openWin(r.battle);
        if (mapUi) await after(r);
        if (r.victory && mapUi && blockOf(no)?.canPick) openLoot(no);
    };
    if (skip) {
        if (!r.victory) showToast('Thất bại. HP còn lại của địch được giữ nguyên.', true);
        await finish();
        return;
    }
    await playBattle(r.battle, {
        host: document.getElementById('classicRoot'), ground, title,
        playerName: state.data?.profile?.username || 'Bạn', customWin: r.victory ? close => close() : undefined, onClose: finish,
    });
}

function openWin(battle) {
    return new Promise((resolve) => {
        let top = null;
        openHvbvScreen('UIExpedWin', { onClose: () => { top?.dispose(); resolve(); } }).then((ui) => {
            ui.hide('Button_back');
            midText(ui, 'Text_data', 'Thống kê sát thương', 190, { fontSize: '18px' });
            ui.click('Button_data', () => openBattleStatsModalFromReport(battle));
            top = createUiSpineOverlay(ui.root, 6, 1, { band: [500, 500] });
            top?.play(7, 358, 670, { anim: 'animation_2', hold: true });
        }).catch(resolve);
    });
}

/** UIChampionOver: mở đủ rương thì bản đồ được cài lại và trở về danh sách. */
function openOver() {
    return new Promise((resolve) => {
        let top = null;
        openHvbvScreen('UIChampionOver', {
            onClose: async () => {
                top?.dispose();
                await act(async () => { data = await GameApi.expedRetreat(); }, 'Không rút lui được');
                mapUi?.close();
                openExped();
                resolve();
            },
        }).then((ui) => {
            css(ui.el('Text_des'), { whiteSpace: 'nowrap', justifyContent: 'center' });
            midText(ui, 'Text_over', 'Kết thúc', 162);
            ui.click('Button_over', () => ui.close());
            top = createUiSpineOverlay(ui.root, 6, 1, { band: [600, 400] });
            top?.play(59, 351, 823, { anim: 'animation_1', hold: true });
        }).catch(resolve);
    });
}

function openStory(lines) {
    return new Promise((resolve) => {
        openHvbvScreen('UIExpedGuide', { touchClose: false, onClose: resolve }).then((ui) => {
            ui.hide('Panel_main_history');
            css(ui.el('Text_next'), { left: '-90px', whiteSpace: 'nowrap', textShadow: '0 1px 2px #000' });
            css(ui.el('Image_next'), { zIndex: 5 });
            const main = ui.el('Panel_main');
            const past = [];
            let i = 0;
            const show = () => {
                const l = lines[i];
                if (!l) { ui.close(); return; }
                ui.img('Image_2', `${ICON}HeroSee/herosee_${l.drawing}.png`);
                css(ui.text(childOf(main, 'Text_guide_name'), l.name), { whiteSpace: 'nowrap' });
                css(ui.text(childOf(main, 'Text_guide_des'), l.text), { whiteSpace: 'normal', alignItems: 'flex-start' });
                column(ui.el('ListView_history'), past.slice(-1).map((h) => {
                    const row = rowClone(ui, 'Panel_main_history');
                    css(row.text('Text_guide_name', h.name), { whiteSpace: 'nowrap' });
                    css(row.text('Text_guide_des', h.text), { whiteSpace: 'normal', alignItems: 'flex-start' });
                    return row.root;
                }));
                past.push(l);
                i += 1;
            };
            ui.click('Panel_touch_2', show);
            show();
        }).catch(resolve);
    });
}
