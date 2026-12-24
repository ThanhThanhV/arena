// Classic — Đơn Ước Nguyện (UIActivityNewYear), Quẻ (UIActivityDivine), Quà Mừng (UIActivityNewTen), Game Quốc Vương (UIActivityChessKing).
// Nối /api/original/events/play.
import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRuleModal } from '../core/confirm.js';
import { ICON, act, addDot, childOf, column, css, gray, itemOf, midText, nowrap, num, rowClone, rowOf, showAward } from '../core/mode-ui.js';
import { refreshState, showToast } from '../core/state.js';
import { openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { DIAMOND, gems, load, openPlay, rule, wait } from './event-play.js';

const inside = (el, it, size = 110) => el.replaceChildren(css(itemOf(it, size), { position: 'absolute', left: '0', bottom: '0' }));
const post = (path, args = {}) => GameApi.eventPlay(path, args);

// =====================================================================
// Đơn Ước Nguyện
// =====================================================================
export async function openWishlist() {
    let data;
    try { data = await post('wishlist'); } catch (e) { showToast(e.message || 'Không tải được sự kiện', true); return null; }
    const ui = await openPlay('UIActivityNewYear', data.endMs, 'Text_residuals');
    const art = kind => `${ICON}UINewYear/newyear_${kind}_${data.skin}.png`;
    ui.img('Image_big_bg', `/classic-game/res/images/UIActivityNewYear/activitynewyear_bg_${data.skin}.png`);
    [['Image_right', 'title'], ['Image_2', 'bg'], ['Image_activity_show', 'hero'], ['Image_tip', 'lbg']].forEach(([n, k]) => ui.img(n, art(k)));
    const bar = ui.el('LoadingBar_1').querySelector('.hvu-bar');
    if (bar) bar.style.backgroundImage = `url('${art('bar')}')`;
    for (let i = 1; i <= 5; i++) {
        ui.img(`Image_frame_${i}`, art('frame'));
        ui.img(`Image_name_${i}`, art('sbg'));
        css(ui.el(`Image_frame_${i}`), { pointerEvents: 'none' });
    }

    function draw() {
        const max = data.slots[data.slots.length - 1].need;
        midText(ui, 'Text_tip', data.locked ? 'Tích đủ điểm ước nguyện để nhận quà đã chọn' : 'Chọn đủ năm món rồi bấm Ước nguyện', 600, { fontSize: '20px' });
        ui.hide('Image_star');
        nowrap(ui.text('Text_star', 'Điểm'), { bottom: '262px', fontSize: '24px', color: '#ffe08a' });
        nowrap(ui.text('Text_star_tip', 'Tác chiến nhanh, đấu trường, tháp, lịch luyện, triệu hồi đều được cộng điểm'), { fontSize: '16px' });
        ui.bar('LoadingBar_1', data.points / max * 100);
        nowrap(ui.text('Text_progress_num', `${num(data.points)}/${num(max)}`));
        data.slots.forEach((s, i) => {
            const n = i + 1;
            const it = s.choices[s.pick];
            const box = ui.el(`Panel_item_${n}`);
            if (it) inside(box, it); else box.replaceChildren();
            ui.show(`Button_puls_${n}`, !it);
            ui.show(`Image_mask_${n}`, s.claimed);
            midText(ui, `Text_item_name_${n}`, `${num(s.need)} điểm`, 100, { fontSize: '18px' });
            addDot(ui.el(`Panel_reword_${n}`), s.claimable, 4, 4);
            const tap = () => (data.locked ? claim(i) : choose(i));
            ui.click(`Button_puls_${n}`, tap);
            ui.click(`Panel_item_${n}`, tap);
        });
        ui.show('Image_over', data.locked);
        ui.show('Button_mission', !data.locked);
        ui.hide('Text_buy');
        gray(ui.el('Button_mission'), data.slots.some(s => s.pick < 0));
        ui.show('Button_loot', data.buyMax > 0);
        midText(ui, childOf(ui.el('Button_loot'), 'Text_1'), 'Mua điểm', 106, { fontSize: '17px' });
    }

    const claim = i => (data.slots[i].claimed ? undefined : act(async () => {
        const r = await post('wishlist/claim', { slot: i });
        data = r.wishlist;
        draw();
        await showAward(r.award, 'ƯỚC NGUYỆN THÀNH THẬT');
        await refreshState();
    }, 'Không nhận được'));

    async function choose(i) {
        const w = await openHvbvScreen('UIActivityNewYearTip', { touchClose: true });
        w.hide('Panel_shards');
        nowrap(w.text('Text_select_num', `Chọn quà cho mốc ${num(data.slots[i].need)} điểm`), { fontSize: '22px' });
        let at = Math.max(0, data.slots[i].pick);
        const list = css(w.el('ListView_hero'), { display: 'flex', justifyContent: 'center', gap: '26px', alignItems: 'center' });
        const paint = () => list.replaceChildren(...data.slots[i].choices.map((it, k) => {
            const c = rowClone(w, 'Panel_shards');
            inside(c.el('Panel_heroitem'), it);
            midText(c, 'Text_heroname', it.name, 110, { fontSize: it.name.length > 16 ? '13px' : '16px' });
            css(c.root, { outline: k === at ? '4px solid #ffb300' : 'none', outlineOffset: '5px', borderRadius: '6px' });
            c.click(c.root, () => { at = k; paint(); });
            return c.root;
        }));
        paint();
        midText(w, 'Text_choose', 'Chọn', 162);
        w.click('Button_choose', () => act(async () => { data = await post('wishlist/pick', { slot: i, choice: at }); w.close(); draw(); }, 'Không chọn được'));
    }

    ui.click('Button_mission', async () => {
        if (data.slots.some(s => s.pick < 0)) { showToast('Hãy chọn đủ năm món.', true); return; }
        const ok = await openComicConfirmModal({ title: 'ƯỚC NGUYỆN', desc: 'Sau khi ước nguyện thì tuần này không đổi quà được nữa. Xác nhận?', confirmLabel: 'Ước nguyện', cancelLabel: 'Hủy' });
        if (ok) await act(async () => { data = await post('wishlist/lock'); draw(); showToast('Đã ước nguyện.'); }, 'Không ước nguyện được');
    });
    ui.click('Button_loot', async () => {
        const next = data.slots.find(s => s.need > data.points);
        if (!next) return;
        const n = next.need - data.points;
        const ok = await openComicConfirmModal({ title: 'MUA ĐIỂM', desc: `Mua ${num(n)} điểm để đạt mốc ${num(next.need)}, tốn ${num(n * data.pointPrice)} Kim Cương?`, confirmLabel: 'Mua', cancelLabel: 'Hủy' });
        if (ok) await act(async () => { data = await post('wishlist/buy', { count: n }); await refreshState(); draw(); }, 'Không mua được');
    });
    rule(ui, 'Button_details', 'Đơn Ước Nguyện', [
        'Mỗi tuần chọn năm món quà, mỗi mốc một món, rồi bấm Ước nguyện để chốt.',
        'Điểm tính từ đầu tuần: vào game 20 điểm mỗi ngày, Tác Chiến Nhanh 5, Đấu Trường, Tháp, Lịch Luyện, phó bản ngày 3, triệu hồi và tặng quà bạn bè 1.',
        `Chủ Nhật mua bù điểm còn thiếu được, ${num(data.pointPrice)} Kim Cương mỗi điểm. Quà đủ điểm mà chưa nhận sẽ mất khi sang tuần.`,
    ]);
    draw();
    return ui;
}

// =====================================================================
// Quẻ
// =====================================================================
const PLATE_NAMES = ['', 'Quẻ Trung Cát', 'Quẻ Đại Cát', 'Quẻ Thượng Thượng', 'Quẻ Cực Phẩm'];

export async function openDivine() {
    let data = await load('divine');
    if (!data) return null;
    let busy = false;
    let fx = null;
    const ui = await openPlay('UIActivityDivine', 0, 'Text_times', () => fx?.dispose());
    fx = createUiSpineOverlay(ui.root, 6, 0.75);
    ui.hide('Text_times');
    ['Button_refresh_cost', 'Button_probability'].forEach(n => ui.hide(n));
    midText(ui, 'Text_title_show', 'Rút quẻ xem vận may hôm nay', 706, { fontSize: '22px' });

    function draw() {
        data.plates.forEach((p, i) => {
            const plate = ui.el(`Panel_plate_${i + 1}`);
            ui.img(childOf(plate, 'Image_plate'), uiTex(`ui_activitydivine_${p.tier}.png`));
            inside(childOf(plate, 'Panel_item_show'), p.item);
            ui.show(childOf(plate, 'Image_high_plate'), p.tier === 4);
            ui.show(childOf(plate, 'Image_done'), p.done);
            css(ui.text(childOf(plate, 'Text_plate_name'), PLATE_NAMES[p.tier]), { whiteSpace: 'nowrap', left: '0', width: '168px', height: '26px', lineHeight: '26px', bottom: '20px', transform: 'none', justifyContent: 'center', fontSize: '18px' });
            ui.show(childOf(plate, 'Text_plate_name'));
        });
        [['one', 1], ['ten', 10]].forEach(([k, n]) => {
            ui.img(`Image_${k}_coin`, DIAMOND);
            nowrap(ui.text(`Text_${k}_coin_cost`, num(data.price * n)), { fontSize: '17px' });
        });
        nowrap(ui.text('Text_one', 'Bói 1 lần'), { left: '286px', transform: 'none' });
        nowrap(ui.text('Text_ten', 'Bói 10 lần'), { left: '436px', transform: 'none' });
        midText(ui, 'Text_must_out_0', `Thêm ${data.sureLeft} lần chắc chắn ra Quẻ Cực Phẩm`, 720, { fontSize: '20px' });
        ui.img('Image_prop', DIAMOND);
        nowrap(ui.text('Text_propnum', num(gems())), { fontSize: '16px' });
        ui.hide('Button_propadd');
        midText(ui, childOf(ui.el('Button_refresh'), 'Text_refresh'), data.freeLeft ? 'Miễn phí' : `Đổi ${data.refreshPrice} KC`, 130, { fontSize: '19px' });
        nowrap(ui.text('Text_refresh_times', `Làm mới (còn ${data.refreshesLeft})`));
    }
    const flash = (i) => {
        const e = childOf(ui.el(`Panel_plate_${i + 1}`), 'Panel_item_show').getBoundingClientRect();
        const r = ui.root.getBoundingClientRect();
        const k = 720 / r.width;
        void fx?.play(264, (e.left + e.width / 2 - r.left) * k, 1280 - (e.top + e.height / 2 - r.top) * k, { scale: 1.6, z: 6 });
    };
    const pull = async (n) => {
        if (busy) return;
        busy = true;
        await act(async () => {
            const r = await post('divine/draw', { count: n });
            for (const i of [...new Set(r.hits)]) { flash(i); await wait(140); }
            await wait(450);
            await refreshState();
            const best = Math.max(...r.hits.map(i => data.plates[i].tier));
            await showAward(r.award, 'NHẬN ĐƯỢC', PLATE_NAMES[best]);
            data = r.divine;
            if (ui.root.isConnected) draw();
        }, 'Không bói được');
        busy = false;
    };
    ui.click('Button_one', () => pull(1));
    ui.click('Button_ten', () => pull(10));
    ui.click('Button_refresh', () => { if (!busy) void act(async () => { data = await post('divine/refresh'); await refreshState(); draw(); }, 'Không làm mới được'); });
    const odds = () => openRuleModal({ title: 'XEM TỈ LỆ', sections: [{ heading: 'Mỗi lượt, khi bàn còn đủ tám quẻ', lines: [4, 3, 2, 1].map(t => `${PLATE_NAMES[t]}: ${data.rates[t].toFixed(1)}%`) }] });
    nowrap(ui.text('Text_reward', 'Xem tỉ lệ'));
    ui.click('Button_reward', odds);
    rule(ui, 'Button_question', 'Xem Bói', [
        `Mỗi lượt ${num(data.price)} Kim Cương, trúng quẻ nào nhận món của quẻ đó.`,
        'Quẻ Thượng Thượng chỉ ra một lần mỗi bàn. Ra Quẻ Cực Phẩm thì xếp bàn mới.',
        'Tối đa 50 lượt chắc chắn ra Quẻ Cực Phẩm; đổi bàn không làm mất số lượt đã tích.',
        `Mỗi ngày làm mới bàn miễn phí 3 lần, sau đó ${num(data.refreshPrice)} Kim Cương mỗi lần.`,
    ]);
    draw();
    return ui;
}

// =====================================================================
// Quà Mừng: mười món xếp tháp, rút không lặp
// =====================================================================
const FLOORS = [[1, [0]], [2, [1, 2]], [3, [3, 4, 5]], [4, [6, 7, 8, 9]]];

export async function openLadder() {
    let data = await load('ladder');
    if (!data) return null;
    let busy = false;
    let cells = [];
    const ui = await openPlay('UIActivityNewTen', data.endMs, 'Text_time');
    ['Button_buy', 'Button_add'].forEach(n => ui.hide(n));

    function draw() {
        nowrap(ui.text('Text_des', 'Thời gian còn:'));
        ui.img('Image_have_coin', DIAMOND);
        nowrap(ui.text('Text_have_des', num(gems())), { fontSize: '16px' });
        const free = data.cost === 0;
        const over = data.cost < 0;
        ui.show('Text_free', free || over);
        ui.show('Image_item', !free && !over);
        ui.show('Text_chou', !free && !over);
        midText(ui, 'Text_free', over ? 'Đã rút hết' : 'Rút miễn phí', 228, { fontSize: '27px' });
        ui.img('Image_item', DIAMOND);
        nowrap(ui.text('Text_item_num', num(data.cost)));
        nowrap(ui.text('Text_chou', 'Rút 1 lần'), { fontSize: '26px' });
        gray(ui.el('Button_chou'), over);
        cells = [];
        FLOORS.forEach(([f, list]) => {
            css(ui.el(`Panel_rolling_${f}`), { display: 'flex', justifyContent: 'center', gap: '5px', overflow: 'visible' }).replaceChildren(...list.map((i) => {
                const c = rowClone(ui, 'Panel_item_show');
                inside(c.el('Panel_item'), data.prizes[i], 100);
                c.hide('Image_select');
                c.show('Image_got', data.got.includes(i));
                cells[i] = c;
                return c.root;
            }));
        });
    }
    async function run(hit) {
        const open = cells.map((_, i) => i).filter(i => !data.got.includes(i));
        if (open.length < 2) return;
        const steps = open.length * 3 + open.indexOf(hit);
        for (let k = 0; k <= steps && ui.root.isConnected; k++) {
            cells.forEach((c, i) => c.show('Image_select', i === open[k % open.length]));
            await wait(55 + Math.max(0, k - steps + 5) * 60);
        }
        await wait(400);
    }
    ui.click('Button_chou', async () => {
        if (busy || data.cost < 0) return;
        busy = true;
        await act(async () => {
            const r = await post('ladder/draw');
            await run(r.index);
            data = r.ladder;
            await refreshState();
            if (ui.root.isConnected) draw();
            await showAward(r.award, 'NHẬN ĐƯỢC');
        }, 'Không rút được');
        busy = false;
    });
    rule(ui, 'Button_question', 'Quà Mừng', [
        'Mười món quà, mỗi lượt rút một món và không rút lại món đã có. Lượt đầu miễn phí, càng về sau càng đắt.',
        'Quà làm mới vào thứ Hai hằng tuần.',
    ]);
    draw();
    return ui;
}

// =====================================================================
// Game Quốc Vương
// =====================================================================
/** Hình quân cờ theo bản gốc: [vị trí chẵn, vị trí lẻ] của từng loại quân. */
const PIECE_ART = [null, [309, 310], [301, 306], [302, 304], [303, 307], [401, 401]];

export async function openChessKing() {
    let data = await load('king');
    if (!data) return null;
    let busy = false;
    let fx = null;
    const ui = await openPlay('UIActivityChessKing', data.endMs, 'Text_last_time', () => fx?.dispose());
    fx = createUiSpineOverlay(ui.root, 6, 0.75);
    ui.hide('Button_item_add');
    const refreshNum = [...ui.root.querySelectorAll('[data-n="Text_free"]')];

    function draw() {
        nowrap(ui.text('Text_time_des', 'Còn lại:'), { fontSize: '20px' });
        nowrap(ui.el('Text_last_time'), { fontSize: '20px', left: '92px', transform: 'none' });
        ui.img('Image_item', DIAMOND);
        nowrap(ui.text('Text_item_num', num(gems())), { fontSize: '16px' });
        const on = data.pieces.length > 0;
        const at = i => (on ? data.pieces[i] : 1);
        for (let i = 0; i < 8; i++) {
            ui.img(`Image_chess_${i + 1}`, `${ICON}UIChess/chess_${PIECE_ART[at(i)][(i + 1) % 2]}.png`);
            ui.img(`Image_chess_bg_${i + 1}`, uiTex(`ui_activitychessking_${at(i) === 5 ? 3 : 2}.png`));
        }
        css(ui.text('Text_title', ''), { whiteSpace: 'nowrap' }).innerHTML = `<span style="color:#fff">Đã có&nbsp;</span><span style="color:#ffdb45">${data.kings}</span><span style="color:#fff">&nbsp;quân thành&nbsp;</span><span style="color:#ffdb45">Quốc Vương</span>`;
        ui.show('Panel_reward', on);
        ui.show('Button_up_chess', !on);
        midText(ui, 'Text_up', 'Bắt đầu', 228, { fontSize: '32px' });
        nowrap(ui.text('Text_up_time', 'Số lần tăng:'));
        nowrap(ui.text('Text_up_time_num', `${data.gamesLeft}/${data.games}`));
        gray(ui.el('Button_up_chess'), data.gamesLeft < 1);
        nowrap(ui.text('Text_reward_tips', data.kings ? 'Thưởng kết quả hiện tại' : 'Chưa có Quốc Vương, hãy làm mới'));
        css(rowOf(ui.el('ListView_reward'), data.kings ? data.awards[data.kings - 1] : [], 110), { justifyContent: 'center' });
        const free = data.freeLeft > 0;
        const button = ui.el('Button_refresh');
        refreshNum.forEach(t => (button.contains(t) ? ui.show(t, free) : nowrap(ui.text(t, 'Số lần miễn phí:'), { fontSize: '20px' })));
        nowrap(ui.text(refreshNum.find(t => button.contains(t)), 'Miễn phí'));
        ui.show('Text_refresh', !free);
        ui.show('Image_icon', !free);
        ui.show('Text_x', !free);
        ui.img('Image_icon', DIAMOND);
        nowrap(ui.text('Text_x', num(data.price)));
        nowrap(ui.text('Text_free_num', `${data.freeLeft}/${data.free}`), { fontSize: '20px' });
        nowrap(ui.text('Text_get', 'Nhận thưởng'));
        gray(ui.el('Button_get'), !data.kings);
        gray(button, data.kings === 8);
    }
    const roll = () => {
        if (busy) return;
        if (data.pieces.length && data.kings === 8) { showToast('Tất cả quân cờ đã là Quốc Vương.', true); return; }
        busy = true;
        void act(async () => {
            const old = data.pieces;
            data = await post('king/roll');
            await refreshState();
            const r = ui.root.getBoundingClientRect();
            const k = 720 / r.width;
            data.pieces.forEach((p, i) => {
                if (old[i] === 5) return;
                const e = ui.el(`Image_chess_${i + 1}`).getBoundingClientRect();
                void fx?.play(216, (e.left + e.width / 2 - r.left) * k, 1280 - (e.top + e.height / 2 - r.top) * k, { scale: 0.5, z: 6 });
            });
            await wait(250);
            draw();
        }, 'Không làm mới được').finally(() => { busy = false; });
    };
    ui.click('Button_up_chess', roll);
    ui.click('Button_refresh', roll);
    ui.click('Button_get', () => {
        if (busy || !data.kings) return;
        void act(async () => {
            const r = await post('king/claim');
            data = r.king;
            draw();
            await showAward(r.award, 'NHẬN ĐƯỢC');
            await refreshState();
        }, 'Không nhận được');
    });
    ui.click('Button_reward', async () => {
        const w = await openHvbvScreen('UIActivityChessKingList', { touchClose: true });
        ['Panel_goods', 'Panel_item'].forEach(n => w.hide(n));
        column(w.el('ListView_goods'), data.awards.map((a, i) => {
            const row = rowClone(w, 'Panel_goods');
            nowrap(row.text('Text_class', `${i + 1} Quốc Vương`));
            rowOf(row.el('ListView_item'), a, 110);
            return row.root;
        }));
    });
    rule(ui, 'Button_ques', 'Game Quốc Vương', [
        'Mỗi lần làm mới, quân chưa thành Quốc Vương được đổi ngẫu nhiên, mỗi quân có 20% thành Quốc Vương. Quốc Vương thì giữ nguyên.',
        'Càng nhiều Quốc Vương thưởng càng lớn. Bấm Nhận thưởng để kết thúc ván.',
        `Mỗi ngày ba ván, mỗi ván làm mới miễn phí hai lần, sau đó ${num(data.price)} Kim Cương mỗi lần.`,
    ]);
    draw();
    return ui;
}
