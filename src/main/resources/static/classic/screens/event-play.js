// Classic — sự kiện quay thưởng: Xem Bói (UIActivityTurntable), Luân Hồi (UIActivityHeroChange), Lật Thẻ (UIActivitySupportCard),
// Lật Trứng (UIActivityEgg), Cầu Nguyện (UIActivityWishHero). Nối /api/original/events/play.
import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRuleModal } from '../core/confirm.js';
import { ICON, RACE_TEX, act, addDot, childOf, clock, column, css, gray, heroCells, itemIcon, itemOf, midText, nowrap, num, rowClone, rowOf, showAward } from '../core/mode-ui.js';
import { refreshState, showToast, state } from '../core/state.js';
import { openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { showHeroCards } from './summon.js';

const JOB_TEX = [null, 'common_28.png', 'common_29.png', 'common_30.png', 'common_31.png'];
export const DIAMOND = `${ICON}Item/item_8002.png`;
export const gems = () => Number(state.data?.profile?.gems || 0);
export const wait = ms => new Promise((r) => { setTimeout(r, ms); });

export async function load(path) {
    try { return await GameApi.eventPlay(path); } catch (e) { showToast(e.message || 'Không tải được sự kiện', true); return null; }
}

/** Mở màn sự kiện kèm nút quay lại và đồng hồ đếm hết kỳ ở ô timeNode. */
export async function openPlay(layout, endMs, timeNode, onClose = () => {}) {
    const at = Date.now();
    let timer = 0;
    const ui = await openHvbvScreen(layout, { touchClose: false, onClose: () => { clearInterval(timer); onClose(); document.dispatchEvent(new CustomEvent('classic:events-changed')); } });
    const back = document.createElement('div');
    back.className = 'hvu hvu-btn';
    back.style.cssText = `left:14px;bottom:26px;width:124px;height:66px;background:url('${uiTex('common_60.png')}') center/100% 100% no-repeat;z-index:5`;
    ui.root.appendChild(back);
    ui.click(back, () => ui.close());
    const tick = () => nowrap(ui.text(timeNode, endMs ? clock(endMs - (Date.now() - at)) : 'Mở lâu dài'));
    tick();
    timer = setInterval(tick, 1000);
    return ui;
}

export const rule = (ui, node, title, lines) => ui.click(node, () => openRuleModal({ title, sections: [{ heading: title, lines }] }));

/** Mua món dùng để chơi sự kiện bằng Kim Cương. */
async function buyTicket(shop, want) {
    if (shop.left < 1) { showToast('Hôm nay đã mua hết lượt.', true); return null; }
    const n = Math.min(Math.max(1, want), shop.left);
    const ok = await openComicConfirmModal({ title: 'MUA VẬT PHẨM', desc: `Mua ${num(n)} ${shop.item.name} với ${num(n * shop.price)} Kim Cương? Hôm nay còn mua được ${num(shop.left)}.`, confirmLabel: 'Mua', cancelLabel: 'Hủy' });
    if (!ok) return null;
    let next = null;
    await act(async () => { next = await GameApi.eventPlay('buy', { item: shop.item.itemId, count: n }); await refreshState(); }, 'Không mua được');
    return next;
}

// =====================================================================
// Xem Bói Vận Mệnh
// =====================================================================
const CURSOR_STEP = 45;
const CELLS = 28;
const setting = (k, v) => {
    try {
        if (v === undefined) return localStorage.getItem(`event_${k}`) === '1';
        localStorage.setItem(`event_${k}`, v ? '1' : '0');
    } catch { /* trình duyệt chặn bộ nhớ thì dùng mặc định */ }
    return Boolean(v);
};

export async function openTurntable() {
    let data = await load('turntable');
    if (!data) return null;
    let ten = setting('turntable_ten');
    let skip = setting('turntable_skip');
    let busy = false;
    let fx = null;
    const ui = await openPlay('UIActivityTurntable', 0, 'Text_time', () => fx?.dispose());
    fx = createUiSpineOverlay(ui.root, 6, 1);
    css(ui.text('Text_time_left_over', 'Thời gian còn:'), { whiteSpace: 'nowrap' });
    ['Panel_super', 'Panel_item'].forEach(n => ui.hide(n));
    const marks = data.cells.map((c, i) => {
        const slot = ui.el(`Panel_gift_${i + 1}`);
        const cell = ui.clone(c.type === 3 ? 'Panel_super' : 'Panel_item');
        css(cell.root, { left: '0', bottom: '0', display: '' });
        slot.replaceChildren(cell.root);
        cell.hide('Image_sure');
        if (c.type === 1) {
            cell.hide('Image_question');
            cell.hide('Image_plus');
            cell.hide('Text_num');
            cell.el('Panel_gift').replaceChildren(css(itemOf(c.item, 110), { position: 'absolute', left: '0', bottom: '0' }));
        } else if (c.type === 2) {
            cell.img('Image_question', uiTex(`quality_bg_${c.times}.png`));
            cell.img('Image_plus', uiTex(`ui_activityturntable_${c.times + 1}.png`));
            cell.hide('Text_num');
            cell.root.title = `Thắp thêm ${c.times} ô quà`;
        } else cell.root.title = 'Giải lớn: thắp thêm 10 đến 40 ô quà';
        return cell;
    });
    const light = on => marks.forEach((m, i) => (on.has(i + 1) ? m.show('Image_sure') : m.hide('Image_sure')));
    const flash = (i) => {
        const e = ui.el(`Panel_gift_${i}`).getBoundingClientRect();
        const r = ui.root.getBoundingClientRect();
        const k = 720 / r.width;
        void fx?.play(264, (e.left + e.width / 2 - r.left) * k, 1280 - (e.top + e.height / 2 - r.top) * k, { scale: i === 1 ? 1.5 : 1.1, z: 6 });
    };

    function draw() {
        light(new Set([data.pos]));
        const pct = data.score / data.boxScore * 100;
        ui.bar('LoadingBar_gift', pct);
        nowrap(ui.text('Text_loading', `${num(data.score)}/${num(data.boxScore)}`));
        addDot(ui.el('Image_box'), pct >= 100, 0, 0);
        ui.img('Image_item', itemIcon(data.shop.item.icon));
        nowrap(ui.text(childOf(ui.el('Image_own'), 'Text_num'), num(data.shop.owned)));
        ui.check('CheckBox_times', ten);
        ui.check('CheckBox_skip', skip);
        nowrap(ui.text('Text_times', 'Bói 10 lần'));
        nowrap(ui.text('Text_skip', 'Bỏ qua'));
        midText(ui, 'Text_explore', 'Xem Bói', 162);
    }

    async function run(stops) {
        const end = stops[stops.length - 1][0];
        const steps = CELLS + ((end - data.pos + CELLS) % CELLS);
        for (let i = 1; i <= steps && ui.root.isConnected; i++) {
            light(new Set([(data.pos - 1 + i) % CELLS + 1]));
            await wait(CURSOR_STEP + Math.max(0, i - steps + 8) * 25);
        }
        const hit = new Set();
        const all = [...new Set(stops.flat())];
        for (const i of all) {
            if (!ui.root.isConnected) return;
            hit.add(i);
            light(hit);
            flash(i);
            await wait(Math.min(180, 1600 / all.length));
        }
        await wait(500);
    }

    const buy = async (n) => { const shop = await buyTicket(data.shop, n); if (shop) { data.shop = shop; draw(); } };
    ui.click('Button_plus', () => buy(ten ? 10 : 1));
    ui.click('CheckBox_times', () => { if (!busy) { ten = setting('turntable_ten', !ten); draw(); } });
    ui.click('CheckBox_skip', () => { skip = setting('turntable_skip', !skip); draw(); });
    ui.click('Button_explore', async () => {
        if (busy) return;
        const n = ten ? 10 : 1;
        if (data.shop.owned < n) { await buy(n - data.shop.owned); return; }
        busy = true;
        await act(async () => {
            const r = await GameApi.eventPlay('turntable/spin', { count: n });
            if (!skip) await run(r.stops);
            data = r.turntable;
            if (ui.root.isConnected) draw();
            await showAward(r.award, 'NHẬN ĐƯỢC');
            await refreshState();
        }, 'Không xem bói được');
        busy = false;
    });
    ui.click('Image_box', () => {
        if (data.score < data.boxScore) {
            openRuleModal({ title: 'RƯƠNG MAY MẮN', sections: [{ heading: `Đủ ${num(data.boxScore)} điểm thì mở được`, lines: data.box.map(b => `${b.name} ×${num(b.count)}`) }] });
            return;
        }
        void act(async () => {
            const r = await GameApi.eventPlay('turntable/box', {});
            data = r.turntable;
            draw();
            await showAward(r.award, 'RƯƠNG MAY MẮN');
            await refreshState();
        }, 'Không mở được rương');
    });
    ui.click('Button_giftshow', () => openRuleModal({ title: 'XEM THƯỞNG', sections: [{ heading: 'Quà trên bàn', lines: data.cells.filter(c => c.item).map(c => `${c.item.name} ×${num(c.item.count)}`) }] }));
    rule(ui, 'Button_question', 'Xem Bói Vận Mệnh', [
        `Mỗi lượt tốn 1 ${data.shop.item.name}, mua ${num(data.shop.price)} Kim Cương mỗi viên.`,
        'Dừng ở ô quà thì nhận quà ô đó và 10 điểm. Dừng ở ô ×N thì thắp thêm ô quà và nhận nhiều điểm hơn.',
        'Ô lớn ở giữa hàng dưới thắp thêm từ 10 đến 40 ô quà.',
        `Đủ ${num(data.boxScore)} điểm thì mở rương nhận Thủy Tinh May Mắn, dùng để đổi quà ở mục Đổi Hạn Giờ.`,
    ]);
    draw();
    return ui;
}

// =====================================================================
// Luân Hồi Thứ Nguyên
// =====================================================================
export async function openHeroChange() {
    let data = await load('hero-change');
    if (!data) return null;
    const cellOf = await heroCells();
    let target = 0;
    let pick = null;
    const ui = await openPlay('UIActivityHeroChange', data.endMs, 'Text_star_time');
    nowrap(ui.text('Text_star', 'Thời gian còn:'));
    ['Panel_next', 'Button_hero'].forEach(n => ui.hide(n));
    const cost = () => (pick ? pick.cost[target] : 0);
    const heroCell = (s, size = 110) => cellOf({ ...s.hero, level: s.level, stars: s.stars, quality: 6 }, size);

    function draw() {
        const h = data.targets[target];
        ui.img('Image_big_bg', `${ICON}HeroDraw/herodraw_${h.modelId}.png`);
        const fit = (n, text, size) => { // khung chữ gốc hẹp hơn tên tiếng Việt: nới khung theo chữ, tâm giữ nguyên
            const w = Math.min(560, text.length * size * 0.43 + 8);
            nowrap(ui.text(n, text), { width: `${w}px`, left: `${365 - w / 2}px`, justifyContent: 'center' });
        };
        fit('Text_name', h.name, 50);
        ui.img('Image_faction', uiTex(RACE_TEX[h.race]));
        ui.img('Image_job', uiTex(JOB_TEX[h.type] || JOB_TEX[1]));
        fit('Text_discrib', h.typeInfo, 20);
        nowrap(ui.text('Text_choose', 'Chọn nguyên liệu'));
        nowrap(ui.text('Text_change', 'Đổi tướng'), { fontSize: '17px' });
        const slot = ui.el('Panel_hero');
        slot.replaceChildren();
        if (pick) slot.appendChild(css(heroCell(pick.source), { position: 'absolute', left: '0', bottom: '0' }));
        else slot.innerHTML = `<div style="position:absolute;inset:0;background:url('${uiTex('quality_bg_0.png')}') center/100% 100% no-repeat"></div><div style="position:absolute;inset:16px;background:url('${uiTex('common_5.png')}') center/100% 100% no-repeat"></div>`;
        const it = { ...data.shop.item, count: 1 };
        const box = css(itemOf(it, 110), { position: 'absolute', left: '0', bottom: '0' });
        const t = document.createElement('div');
        t.textContent = `${num(data.shop.owned)}/${pick ? num(cost()) : '?'}`;
        t.style.cssText = `position:absolute;right:5px;bottom:4px;font:700 18px 'HVBV-UTM',sans-serif;color:${pick && data.shop.owned < cost() ? '#ff6b6b' : '#fff'};text-shadow:0 0 3px #000,0 0 3px #000;z-index:3`;
        ui.el('Panel_item').replaceChildren(box, t);
        midText(ui, 'Text_exchange', 'Luân Hồi', 228, { fontSize: '30px' });
        gray(ui.el('Button_exchange'), !pick);
    }

    /** Bảng chọn dùng khung UIActivityHeroCost: cells là các ô, onPick nhận vị trí. */
    async function picker(title, desc, cells, onPick) {
        const w = await openHvbvScreen('UIActivityHeroCost', { touchClose: true });
        w.hide('Panel_shards');
        nowrap(w.text('Text_select_num', title), { fontSize: '22px' });
        css(w.text('Text_des', desc), { fontSize: '19px', lineHeight: '26px', whiteSpace: 'normal' });
        w.img('Image_title', `${ICON}UITitle/title_128.png`);
        let at = 0;
        const list = css(w.el('ListView_hero'), { display: 'flex', flexWrap: 'wrap', gap: '8px 10px', alignContent: 'flex-start', overflowY: 'auto', overflowX: 'hidden' });
        const paint = () => [...list.children].forEach((c, i) => css(c, { outline: i === at ? '4px solid #ffd34d' : 'none', outlineOffset: '0', borderRadius: '6px' }));
        list.replaceChildren(...cells);
        [...list.children].forEach((c, i) => { c.style.cursor = 'pointer'; c.onclick = () => { at = i; paint(); }; });
        paint();
        midText(w, 'Text_choose', 'Chọn', 162);
        w.click('Button_choose', () => { w.close(); onPick(at); });
    }

    ui.click('Button_change', () => picker('Tướng đích của tháng này', 'Mỗi tháng mở một nhóm tướng khác nhau.', data.targets.map(h => cellOf({ ...h, level: 0, stars: 5, quality: 6 }, 90)), (i) => { target = i; if (pick && !pick.cost[i]) pick = null; draw(); }));
    const choose = () => {
        const list = data.sources.filter(s => s.cost[target] > 0);
        if (!list.length) { showToast('Chưa có tướng phù hợp để luân hồi.', true); return; }
        void picker('Tướng dùng để luân hồi', 'Tướng 5★ đến 13★, không khóa, chưa làm Kế Hoạch Hoàn Thiện. Sao càng cao thì tốn càng nhiều.', list.map(s => heroCell(s.source, 90)), (i) => { pick = list[i]; draw(); });
    };
    ui.click('Panel_hero', choose);
    ui.click('Panel_item', async () => {
        const shop = await buyTicket(data.shop, Math.max(1, cost() - data.shop.owned));
        if (shop) { data.shop = shop; draw(); }
    });
    ui.click('Button_exchange', async () => {
        if (!pick) { choose(); return; }
        const need = cost() - data.shop.owned;
        if (need > 0) {
            const shop = await buyTicket(data.shop, need);
            if (shop) { data.shop = shop; draw(); }
            return;
        }
        const to = data.targets[target];
        const s = pick.source;
        const ok = await openComicConfirmModal({ title: 'LUÂN HỒI', desc: `Đổi ${s.hero.name} ${s.stars}★ thành ${to.name}, tốn ${num(cost())} ${data.shop.item.name}? Giữ nguyên sao, cấp và trang bị; không đổi lại được.`, confirmLabel: 'Luân hồi', cancelLabel: 'Hủy' });
        if (!ok) return;
        await act(async () => {
            data = await GameApi.eventPlay('hero-change', { target, instanceId: s.instanceId });
            pick = null;
            draw();
            showToast(`${s.hero.name} đã trở thành ${to.name}.`);
            await refreshState();
        }, 'Không luân hồi được');
    });
    rule(ui, 'Button_details', 'Luân Hồi Thứ Nguyên', [
        'Biến một tướng đang có thành tướng khác, giữ nguyên sao, cấp, tiến bậc và trang bị.',
        'Giá tính theo chênh lệch giá trị hai tướng và số bản thể đã dùng để tăng sao.',
        `${data.shop.item.name} mua ${num(data.shop.price)} Kim Cương, hoặc nhận ở mục Hoạt Động.`,
        'Ngoại hình đang mặc của tướng cũ sẽ được gỡ.',
    ]);
    draw();
    return ui;
}

// =====================================================================
// Lật Thẻ Tiếp Ứng
// =====================================================================
const PRIZE_NAMES = ['', 'Giải đặc biệt', 'Giải nhất', 'Giải nhì', 'Giải ba'];

export async function openCards() {
    let data = await load('cards');
    if (!data) return null;
    let busy = false;
    const ui = await openPlay('UIActivitySupportCard', data.endMs, 'Text_time');
    ui.hide('Button_get');
    const art = (face, kind = 'activity') => `${ICON}Support/support_${kind}_${data.icons[face - 1]}.png`;

    function paintCards(faces, animate) {
        faces.forEach((f, i) => {
            const card = ui.el(`Panel_card_${i + 1}`);
            const cover = childOf(card, 'Image_cardbg');
            const turned = animate && f && cover.style.display !== 'none';
            if (f) childOf(card, 'Image_cardhead').style.backgroundImage = `url('${art(f)}')`;
            cover.style.display = f ? 'none' : '';
            if (turned) card.animate([{ scale: '0 1' }, { scale: '1 1' }], { duration: 220, easing: 'ease-out' });
        });
    }
    /** Đường nối giữa các ô của hàng trúng thưởng. */
    function paintLines(lines) {
        [...ui.el('Panel_line').children].forEach((l) => { const x = childOf(l, 'Image_light_line'); if (x) x.style.display = 'none'; });
        lines.forEach(({ cells: [a, b, c] }) => [[a, b], [b, c]].forEach(([x, y]) => {
            const l = ui.el(`Image_line_${x + 1}_${y + 1}`) || ui.el(`Image_line_${y + 1}_${x + 1}`);
            if (l) childOf(l, 'Image_light_line').style.display = '';
        }));
    }
    function draw() {
        nowrap(ui.text('Text_des', 'Thời gian còn:'));
        ui.img('Image_have_coin', DIAMOND);
        nowrap(ui.text('Text_have_des', 'Kim Cương:'));
        nowrap(ui.text('Text_have_num', num(gems())), { left: '104px', transform: 'none', justifyContent: 'flex-start', width: '120px', fontSize: '17px' });
        ui.img('Image_onekey_coin', DIAMOND);
        const left = data.faces.filter(f => !f).length;
        nowrap(ui.text('Text_onekey_des', `Lật nhanh ${left} thẻ`));
        nowrap(ui.text('Text_onekey_num', num(left * data.price)));
        nowrap(ui.text('Text_refresh_cost', String(data.refreshPrice)));
        nowrap(ui.text('Text_refresh_des', 'Cài lại'));
        nowrap(ui.text('Text_refresh_show_des', 'Lượt cài lại còn:'), { fontSize: '19px' });
        nowrap(ui.text('Text_refresh_num', String(data.refreshesLeft)), { fontSize: '19px' });
        nowrap(ui.text('Text_preview_des', 'Xem thưởng'));
        nowrap(ui.text('Text_special_des', 'Đặc biệt'));
        data.combos[1][0].forEach((f, i) => ui.img(`Image_specialcard_${i + 1}`, art(f)));
        gray(ui.el('Button_onekey'), data.boardsLeft < 1);
        gray(ui.el('Button_refresh'), data.refreshesLeft < 1 || left === 9);
    }

    async function flip(pos) {
        if (busy) return;
        busy = true;
        await act(async () => {
            const r = await GameApi.eventPlay('cards/flip', { pos });
            data = r.cards;
            paintCards(r.faces, true);
            paintLines(r.lines);
            await refreshState();
            await wait(r.lines.length ? 700 : 250);
            if (r.award.length) await showAward(r.award, 'TRÚNG THƯỞNG', r.lines.map(l => PRIZE_NAMES[l.prize]).join(', '));
            else if (r.faces.every(Boolean)) await wait(600);
            if (!ui.root.isConnected) return;
            paintLines([]);
            paintCards(data.faces);
            draw();
        }, 'Không lật được');
        busy = false;
    }
    for (let i = 0; i < 9; i++) ui.click(`Panel_card_${i + 1}`, () => { if (!data.faces[i]) void flip(i); });
    ui.click('Button_onekey', () => flip(-1));
    ui.click('Button_refresh', () => {
        if (busy) return;
        void act(async () => { data = await GameApi.eventPlay('cards/refresh', {}); await refreshState(); paintCards(data.faces); draw(); }, 'Không cài lại được');
    });
    ui.click('Button_preview', async () => {
        const w = await openHvbvScreen('UIActivitySupportPrizes', { touchClose: true });
        ['Panel_award', 'Panel_award_have', 'Panel_goods', 'Image_get'].forEach(n => w.hide(n));
        nowrap(w.text('Text_title', 'Xem thưởng'));
        nowrap(w.text('Text_tips_des', 'Ba thẻ thẳng hàng đúng tổ hợp thì nhận thưởng'));
        nowrap(w.text('Text_special_award', PRIZE_NAMES[1]));
        data.combos[1][0].forEach((f, i) => w.img(`Image_specialcard_${i + 1}`, art(f)));
        rowOf(w.el('ListView_reward'), data.prizes[0], 110);
        const rows = [2, 3, 4].flatMap(p => data.combos[p].map((team) => {
            const row = rowClone(w, 'Panel_award_have');
            css(row.root, { display: '', margin: '4px 0 4px 18px' });
            row.hide('Image_get');
            team.forEach((f, i) => row.img(`Image_specialcard_${i + 1}`, art(f)));
            rowOf(row.el('ListView_award_item'), data.prizes[p - 1], 110);
            return row.root;
        }));
        column(w.el('ListView_chapter_reward'), rows);
    });
    rule(ui, 'Button_question', 'Lật Thẻ Tiếp Ứng', [
        `Lật một thẻ tốn ${num(data.price)} Kim Cương. Ba thẻ thẳng hàng (ngang, dọc, chéo) đúng tổ hợp thì nhận thưởng.`,
        'Lật hết chín thẻ thì tự đổi sang bàn mới. Mỗi ngày tối đa 20 bàn.',
        `Bỏ bàn đang lật để chia lại tốn ${num(data.refreshPrice)} Kim Cương, tối đa 100 lượt mỗi ngày.`,
    ]);
    paintCards(data.faces);
    paintLines([]);
    draw();
    return ui;
}

// =====================================================================
// Lật Trứng
// =====================================================================
export async function openEgg() {
    let data = await load('egg');
    if (!data) return null;
    let busy = false;
    let fx = null;
    const ui = await openPlay('UIActivityEgg', data.endMs, 'Text_rebate_price', () => fx?.dispose());
    fx = createUiSpineOverlay(ui.root, 6, 0.75);
    ['Button_look', 'Panel_cards'].forEach(n => ui.hide(n));
    const skin = kind => `${ICON}UIActivityEgg/activityegg_${kind}_${data.skin}.png`;
    ui.img('Image_big_bg', `/classic-game/res/images/UIActivityEgg/activityegg_bg_${data.skin}.png`);
    ui.img('Image_1', skin('sbg'));
    ui.img('Image_2', skin('bg'));
    ui.img('Image_4', skin('frame'));
    nowrap(ui.text('Text_rebate_time', 'Đổi chủ đề sau:'), { left: '180px', width: '180px', transform: 'none', justifyContent: 'flex-end' });
    midText(ui, 'Text_probability', 'Xem tỉ lệ', 84, { fontSize: '17px' });
    const list = css(ui.el('ListView_draw'), { display: 'flex', flexWrap: 'wrap', gap: '6px', alignContent: 'flex-start', overflow: 'hidden' });

    function draw() {
        nowrap(ui.text('Text_4', `Mỗi ô ${num(data.price)} Kim Cương`));
        nowrap(ui.text('Text_turn', `Vòng ${data.round}`));
        ui.img('Image_prop', DIAMOND);
        nowrap(ui.text('Text_propnum', num(gems())), { fontSize: '16px' });
        ui.hide('Button_propadd');
        ['Image_use', 'Text_num'].forEach(n => ui.hide(n));
        const g = data.grands[data.grand];
        ui.el('Panel_big_item').replaceChildren(...(g ? [css(itemOf(g, 110), { position: 'absolute', left: '0', bottom: '0' })] : []));
        list.replaceChildren(...data.tiles.map((t, i) => {
            const c = rowClone(ui, 'Panel_cards');
            css(c.root, { display: '' });
            c.hide('Image_cover_over');
            c.el('Panel_item_show').replaceChildren(...(t ? [css(itemOf(t, 110), { position: 'absolute', left: '0', bottom: '0' })] : []));
            if (t) c.hide('Image_cover');
            else c.img('Image_cover', skin('lid'));
            c.click(c.root, () => { if (!t) void flip(i); });
            return c.root;
        }));
    }

    async function choose() {
        if (data.tiles.some(Boolean)) { showToast('Vòng sau mới đổi được quà lớn.', true); return; }
        const w = await openHvbvScreen('UIActivityEggReward', { touchClose: true });
        ['Panel_rebate_item_0', 'ListView_choose_item', 'Panel_item_all'].forEach(n => w.hide(n));
        nowrap(w.text('Text_choosetitle', 'Hãy chọn thưởng lớn của vòng này'));
        let at = Math.max(0, data.grand);
        const box = css(w.el('ListView_choose'), { display: 'flex', flexWrap: 'wrap', gap: '4px', alignContent: 'flex-start', overflowY: 'auto', overflowX: 'hidden' });
        const paint = () => box.replaceChildren(...data.grands.map((g, i) => {
            const c = rowClone(w, 'Panel_rebate_item_0');
            css(c.root, { display: '' });
            ['Image_lockback', 'Image_now_select'].forEach(n => c.hide(n));
            c.show('Image_4', i === at);
            c.el('Panel_item').replaceChildren(css(itemOf(g, 110), { position: 'absolute', left: '0', bottom: '0' }));
            midText(c, 'Text_itemname', g.name, 150, { fontSize: g.name.length > 16 ? '13px' : '16px' });
            c.click(c.root, () => { at = i; paint(); });
            return c.root;
        }));
        paint();
        midText(w, 'Text_confirm', 'Xác nhận', 162);
        midText(w, 'Text_cancel', 'Hủy', 162);
        w.click('Button_cancel', () => w.close());
        w.click('Button_confirm', () => act(async () => { data = await GameApi.eventPlay('egg/choose', { index: at }); w.close(); draw(); }, 'Không chọn được'));
    }

    async function flip(pos) {
        if (busy) return;
        if (data.grand < 0) { await choose(); return; }
        busy = true;
        await act(async () => {
            const r = await GameApi.eventPlay('egg/flip', { pos });
            await refreshState();
            if (r.grand) {
                const it = data.grands[data.grand];
                data.tiles[pos] = it;
                draw();
                void fx?.play(66, 44 + 91 * (pos % 7) + 43, 213 + 470 - 91 * Math.floor(pos / 7) - 80, { scale: 0.4, z: 6 });
                await wait(900);
                await showAward(r.award, 'GIẢI LỚN', `Xong vòng ${data.round}`);
            }
            data = r.egg;
            if (!ui.root.isConnected) return;
            draw();
            if (!r.grand) list.children[pos]?.animate([{ scale: '0 1' }, { scale: '1 1' }], { duration: 200, easing: 'ease-out' });
        }, 'Không lật được');
        busy = false;
    }
    ui.click('Panel_choose', choose);
    ui.click('Image_change', choose);
    ui.click('Button_probability', () => {
        const sum = new Map();
        data.pool.forEach((p) => { const k = `${p.name} ×${num(p.count)}`; sum.set(k, (sum.get(k) || 0) + 1); });
        openRuleModal({ title: 'XEM TỈ LỆ', sections: [{ heading: 'Trong 35 ô của mỗi vòng', lines: ['1 ô: quà lớn đã chọn', ...[...sum].map(([k, n]) => `${n} ô: ${k}`)] }] });
    });
    rule(ui, 'Button_question', 'Lật Trứng', [
        'Chọn một quà lớn rồi lật từng ô. Mỗi vòng có 35 ô, quà lớn nằm ở một ô ngẫu nhiên.',
        `Lật một ô tốn ${num(data.price)} Kim Cương. Lật ra quà lớn thì sang vòng mới, ô chưa lật bị bỏ.`,
        'Mỗi ngày tối đa 5 vòng. Chủ đề đổi vào thứ Hai hằng tuần.',
    ]);
    draw();
    return ui;
}

// =====================================================================
// Cầu Nguyện
// =====================================================================
export async function openWish() {
    let data = await load('wish');
    if (!data) return null;
    let busy = false;
    const ui = await openPlay('UIActivityWishHero', data.endMs, 'Text_time');
    ['Button_play', 'Button_hero_preview', 'CheckBox_skip', 'Image_must_bg'].forEach(n => ui.hide(n));
    const small = h => `${ICON}ActivityWishHero/activitywishhero_${h.modelId}.png`;

    function draw() {
        const h = data.hero;
        css(ui.img('Image_hero', `${ICON}HeroSee/herosee_${h.modelId}.png`), { backgroundSize: 'cover', backgroundPosition: 'center' });
        ui.img('Image_small_hero', small(h));
        nowrap(ui.text('Text_time_left_over', 'Thời gian còn:'));
        nowrap(ui.text('Text_earth_hero', h.name), { fontSize: h.name.length > 11 ? '18px' : '23px' });
        nowrap(ui.text('Text_choice', 'Đổi tướng cầu nguyện'));
        nowrap(ui.text('Text_look_reward', 'Tỉ lệ'));
        nowrap(ui.text('Text_must_reward', `Thêm ${data.heroLeft} lần chắc chắn ra ${h.name}, ${data.fiveLeft} lần chắc chắn ra tướng 5★`), { left: '0', width: '720px', transform: 'none', justifyContent: 'center', fontSize: '20px' });
        [['one', 1], ['ten', 10]].forEach(([k, n]) => {
            ui.img(`Image_${k}`, DIAMOND);
            nowrap(ui.text(`Text_${k}_1`, num(data.price * n)), { left: '70px', transform: 'none', width: '60px', justifyContent: 'flex-start', fontSize: '19px' });
            nowrap(ui.text(`Text_${k}`, `Cầu ${n} lần`), { fontSize: '20px' });
        });
        ui.img('Image_item', DIAMOND);
        nowrap(ui.text('Text_score', num(gems())), { fontSize: '16px' });
        ui.hide('Button_add');
    }

    const pull = async (n) => {
        if (busy) return;
        busy = true;
        await act(async () => {
            const r = await GameApi.eventPlay('wish/pull', { count: n });
            data = r.wish;
            await refreshState();
            await showHeroCards(r.pulls);
            if (ui.root.isConnected) draw();
        }, 'Không cầu nguyện được');
        busy = false;
    };

    async function choose() {
        const w = await openHvbvScreen('UIActivityHeroSelect', { touchClose: true });
        ['Panel_hero', 'Button_look_over', 'Button_left', 'Button_right', 'Image_item', 'Text_number'].forEach(n => w.hide(n));
        let at = data.heroes.findIndex(h => h.originalHeroId === data.hero.originalHeroId);
        const list = css(w.el('ListView_heros'), { display: 'flex', overflowX: 'auto', overflowY: 'hidden' });
        const show = css(w.el('Panel_hero_effect'), { left: '110px', bottom: '520px', width: '500px', height: '400px' });
        const paint = () => {
            const h = data.heroes[at];
            show.style.background = `url('${ICON}HeroDraw/herodraw_${h.modelId}.png') center 20%/cover no-repeat`;
            nowrap(w.text('Text_name', h.name));
            list.replaceChildren(...data.heroes.map((x, i) => {
                const c = rowClone(w, 'Panel_hero');
                css(c.root, { display: '' });
                c.show('Image_big', i === at);
                c.show('Image_small', i !== at);
                childOf(c.el('Image_big'), 'Image_hero').style.backgroundImage = `url('${ICON}HeroHead/herohead_${x.modelId}.png')`;
                childOf(c.el('Image_small'), 'Image_hero').style.backgroundImage = `url('${ICON}HeroRoundHead/heroroundhead_${x.modelId}.png')`;
                midText(c, 'Text_hero', x.name, 140, { fontSize: '17px' });
                c.click(c.root, () => { at = i; paint(); });
                return c.root;
            }));
        };
        paint();
        midText(w, 'Text_change', 'Chọn', 246);
        nowrap(w.text('Text_tips', 'Đổi tướng không mất phí và vẫn giữ số lần đã tích.'));
        w.click('Button_change', () => act(async () => { data = await GameApi.eventPlay('wish/choose', { heroId: data.heroes[at].originalHeroId }); w.close(); draw(); }, 'Không đổi được'));
    }
    ui.click('Button_one', () => pull(1));
    ui.click('Button_ten', () => pull(10));
    ['Image_small_hero', 'Button_refresh', 'Image_choice_bg'].forEach(n => ui.click(n, choose));
    const odds = () => openRuleModal({ title: 'TỈ LỆ', sections: [{ heading: 'Mỗi lượt', lines: [`Tướng 5★: ${data.fiveRate}%, trong đó tướng cầu nguyện ${data.heroRate}%`, 'Tướng 4★: 24%', 'Tướng 3★: 70%'] }] });
    ['Text_look_reward', 'Button_look_reward'].forEach(n => ui.click(n, odds));
    rule(ui, 'Button_question', 'Cầu Nguyện', [
        `Mỗi lượt ${num(data.price)} Kim Cương. Cứ 10 lượt chắc chắn có ít nhất một tướng 5★.`,
        'Cứ 100 lượt chưa ra tướng đang chọn thì lượt đó chắc chắn ra; ra sớm thì tính lại từ đầu.',
        'Sáu tướng được chọn thay đổi vào thứ Hai hằng tuần.',
    ]);
    draw();
    return ui;
}
