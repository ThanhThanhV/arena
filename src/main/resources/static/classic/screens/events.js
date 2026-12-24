// Classic — sự kiện có đủ số liệu trong APK: Mạnh Hơn (UIActivityGift), Huấn Luyện Cực Hạn (UIActivityTitleTrial), Rút 1000 (UIActivityThousand).
// Nối /api/original/events.
import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRuleModal } from '../core/confirm.js';
import { ICON, RACE_TEX, act, addDot, childOf, clock, column, css, gray, itemOf, midText, nowrap, num, rowClone, rowOf, showAward, standOn } from '../core/mode-ui.js';
import { refreshState, showToast, state } from '../core/state.js';
import { openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { playBattle } from './battle.js';
import { openChessKing, openDivine, openLadder, openWishlist } from './event-board.js';
import { openCards, openEgg, openHeroChange, openTurntable, openWish } from './event-play.js';
import { goToSource } from './get-away.js';
import { openLine } from './line.js';
import { showHeroCards } from './summon.js';

const level = () => Number(state.data?.profile?.playerLevel || 1);
const refreshBar = () => document.dispatchEvent(new CustomEvent('classic:events-changed'));

// =====================================================================
// Bảng sự kiện (UIActivityTitle): một ô cho mỗi sự kiện đang mở
// =====================================================================
const EVENTS = {
    goals: { name: 'Hoạt Động', icon: 12, open: () => openEventGoals() },
    gift: { name: 'Mạnh Hơn', icon: 51, open: () => openEventGifts() },
    training: { name: 'Thí Luyện', icon: 15, open: () => openTraining() },
    thousand: { name: 'Rút 1000', icon: 174, open: () => openThousand() },
    wishlist: { name: 'Ước Nguyện', icon: 200, open: () => openWishlist() },
    ladder: { name: 'Quà Mừng', icon: 170, open: () => openLadder() },
    chessKing: { name: 'Quốc Vương', icon: 212, open: () => openChessKing() },
    divine: { name: 'Rút Quẻ', icon: 65, open: () => openDivine() },
    turntable: { name: 'Xem Bói', icon: 317, open: () => openTurntable() },
    heroChange: { name: 'Luân Hồi', icon: 311, open: () => openHeroChange() },
    wish: { name: 'Cầu Nguyện', icon: 103, open: () => openWish() },
    egg: { name: 'Lật Trứng', icon: 67, open: () => openEgg() },
    cards: { name: 'Lật Thẻ', icon: 85, open: () => openCards() },
    privilege: { name: 'Đặc Quyền', icon: 45, open: () => openPrivileges() },
};

export async function openEvents() {
    let list;
    try { list = (await GameApi.getEvents()).filter(e => e.open && EVENTS[e.id]); } catch (e) { showToast(e.message || 'Không tải được sự kiện', true); return null; }
    if (!list.length) { showToast('Chưa có sự kiện nào đang mở.'); return null; }
    if (list.length === 1) return EVENTS[list[0].id].open();
    const redraw = async () => { try { list = (await GameApi.getEvents()).filter(e => e.open && EVENTS[e.id]); draw(); } catch { /* giữ bảng cũ */ } };
    const ui = await openHvbvScreen('UIActivityTitle', { touchClose: false, onClose: () => document.removeEventListener('classic:events-changed', redraw) });
    document.addEventListener('classic:events-changed', redraw);
    css(ui.root, { background: `url('${uiTex('images_activity_bg.png')}') center/cover no-repeat` });
    ui.hide('Panel_type');
    ui.click('Button_back', () => ui.close());
    const box = css(ui.el('ListView_activity'), { display: 'flex', flexDirection: 'row', flexWrap: 'wrap', alignContent: 'flex-start', gap: '16px 30px', overflowY: 'auto', overflowX: 'hidden',
        left: '30px', bottom: '230px', width: '680px', height: '900px', transform: 'none' });
    function draw() {
        box.replaceChildren(...list.map((e) => {
            const row = rowClone(ui, 'Panel_type');
            row.hide('Image_select');
            row.img('Image_type', `${ICON}UIActivity/activity_${EVENTS[e.id].icon}.png`);
            midText(row, 'Text_type', EVENTS[e.id].name, 111, { fontSize: '19px' });
            addDot(row.root, e.ready, 14, 30);
            row.click('Button_crossing', () => EVENTS[e.id].open());
            return row.root;
        }));
    }
    draw();
    return ui;
}

// =====================================================================
// Hoạt động theo mốc (UIActivityTitle*): các bố cục gốc cùng một khung, chỉ khác ảnh bìa; dải thẻ phía trên chuyển giữa các sự kiện đang mở
// =====================================================================
export async function openEventGoals(id) {
    let list;
    try { list = await GameApi.getEventGoals(); } catch (e) { showToast(e.message || 'Không tải được hoạt động', true); return null; }
    if (!list.length) { showToast('Chưa có hoạt động nào đang mở.'); return null; }
    const at = Date.now();
    let cur = list.find(e => e.id === id) || list.find(e => e.ready) || list[0];
    let scroll = 0;
    let ui = null;
    let timer = 0;
    let swapping = false;

    const claim = r => act(async () => {
        const res = await GameApi.claimEventGoal(cur.id, r.index);
        list = res.events;
        cur = list.find(e => e.id === cur.id) || list[0];
        draw();
        await showAward(res.award, 'NHẬN ĐƯỢC');
        await refreshState();
    }, 'Không nhận được');

    const line = (r) => {
        const row = rowClone(ui, 'Panel_rally');
        nowrap(row.text('Text_mission', cur.trade ? `Đổi (còn ${r.left}/${r.goal} lượt)` : r.text), { fontSize: '21px' });
        nowrap(row.text('Text_progress', cur.trade ? '' : `${num(r.progress)}/${num(r.goal)}`), { fontSize: '20px', left: '480px', width: '204px', transform: 'none', justifyContent: 'flex-end' });
        const box = rowOf(row.el('ListView_item'), cur.trade ? r.cost : r.award, 110);
        if (cur.trade) {
            const arrow = document.createElement('b');
            arrow.textContent = '➜';
            arrow.style.cssText = 'flex:0 0 auto;font-size:44px;color:#b45309;padding:0 6px';
            box.append(arrow, ...r.award.map(it => itemOf(it, 110)));
        }
        const done = r.claimed;
        row.show('Image_get', done);
        const canGo = !cur.trade && !done && !r.claimable;
        row.show('Button_go', canGo);
        row.show('Button_get', !done && !canGo);
        midText(row, childOf(row.el('Image_get'), [...row.el('Image_get').children].find(c => c.dataset.n)?.dataset.n), cur.trade ? 'Hết lượt' : 'Đã nhận', 162, { fontSize: '22px' });
        midText(row, 'Text_get', cur.trade ? 'Đổi' : 'Nhận', 162);
        midText(row, 'Text_go', r.lockedDay ? `Ngày ${r.lockedDay}` : r.jump ? 'Đi ngay' : 'Chưa đạt', 162, { fontSize: r.jump && !r.lockedDay ? '24px' : '21px' });
        gray(row.el('Button_go'), r.lockedDay > 0 || !r.jump);
        gray(row.el('Button_get'), cur.trade && !r.claimable);
        addDot(row.el('Button_get'), !cur.trade && r.claimable);
        row.click('Button_get', () => claim(r));
        row.click('Button_go', () => {
            if (r.lockedDay) { showToast(`Ngày thứ ${r.lockedDay} mới mở.`, true); return; }
            if (!r.jump) return;
            ui.close();
            goToSource(r.jump, r.jump === 'faction' ? 'call' : undefined);
        });
        return row.root;
    };

    function tabs() {
        const strip = document.createElement('div');
        strip.style.cssText = 'position:absolute;left:12px;bottom:1025px;width:698px;height:194px;display:flex;overflow-x:auto;overflow-y:hidden;scrollbar-width:none;z-index:4;pointer-events:auto';
        strip.append(...list.map((e) => {
            const b = document.createElement('div');
            b.style.cssText = 'position:relative;flex:0 0 138px;height:194px;cursor:pointer';
            const part = (tex, x, y, w, h) => `<div style="position:absolute;left:${x - w / 2}px;bottom:${y - h / 2}px;width:${w}px;height:${h}px;background:url('${tex}') center/100% 100% no-repeat"></div>`;
            b.innerHTML = (e.id === cur.id ? part(uiTex('common_286.png'), 69, 97, 124, 192) : '') + part(`${ICON}UIActivity/activity_${e.icon}.png`, 70, 101, 120, 120) + part(uiTex('common_285.png'), 70, 59, 124, 26);
            const t = document.createElement('div');
            t.textContent = e.name;
            t.style.cssText = `position:absolute;left:2px;right:2px;bottom:46px;height:26px;line-height:26px;text-align:center;white-space:nowrap;overflow:hidden;color:#fff;text-shadow:0 1px 3px #000;font:700 ${e.name.length > 15 ? 13 : e.name.length > 11 ? 15 : 18}px/26px 'HVBV-UTM',sans-serif`;
            b.appendChild(t);
            addDot(b, e.ready, 14, 34);
            b.onclick = () => { if (e.id !== cur.id) { cur = e; scroll = strip.scrollLeft; void show(); } };
            return b;
        }));
        ui.root.appendChild(strip);
        strip.scrollLeft = scroll || Math.max(0, list.indexOf(cur) * 138 - 280);
        return strip;
    }

    let strip = null;
    function draw() {
        strip?.remove();
        strip = tabs();
        // đạt mốc lên trước, đã nhận xuống cuối
        const order = r => (r.claimed ? 2 : r.claimable ? 0 : 1);
        column(ui.el('ListView_rally'), [...cur.rows].sort((a, b) => (cur.trade ? a.index - b.index : order(a) - order(b) || a.index - b.index)).map(line));
        tick();
    }
    function tick() {
        const left = cur.endMs - (Date.now() - at);
        nowrap(ui.text('Text_residuals', cur.endMs ? `Còn lại: ${clock(left)}` : 'Mở lâu dài'), { left: '40px', bottom: '903px', width: '400px', justifyContent: 'flex-start', transform: 'none', fontSize: '20px', color: '#7dff8a' });
    }

    async function show() {
        const old = ui;
        swapping = true;
        ui = await openHvbvScreen(cur.layout, { touchClose: false, onClose: () => { if (!swapping) { clearInterval(timer); refreshBar(); } } });
        old?.close();
        swapping = false;
        ['Panel_rally', 'Panel_item', 'Button_rank', 'Button_rewards', 'Text_tip', 'Text_tip_plus', 'Text_16', 'Text_residuals_1', 'Text_residuals_2', 'Image_15', 'Button_4', 'Button_4_0'].forEach(n => ui.el(n) && ui.hide(n));
        ui.img('Image_activity_show', `${ICON}UIActivity/activtiy_pub_${cur.banner}.png`);
        if (!ui.el('Text_residuals')) { // UIActivityTitleHaoCum không có ô thời gian
            const t = document.createElement('div');
            t.className = 'hvu hvu-text';
            t.dataset.n = 'Text_residuals';
            ui.el('Image_activity_show').parentElement.appendChild(t);
        }
        const help = document.createElement('div');
        help.className = 'hvu hvu-btn';
        help.style.cssText = `left:638px;bottom:976px;width:60px;height:60px;background:url('${uiTex('common_64.png')}') center/100% 100% no-repeat;z-index:4`;
        ['Button_tips', 'Button_ques'].forEach(n => ui.el(n) && ui.hide(n));
        ui.root.appendChild(help);
        ui.click(help, () => openRuleModal({ title: cur.name, sections: [{ heading: cur.name, lines: [cur.desc] }] }));
        const back = document.createElement('div');
        back.className = 'hvu hvu-btn';
        back.style.cssText = `left:26px;bottom:110px;width:124px;height:66px;background:url('${uiTex('common_60.png')}') center/100% 100% no-repeat;z-index:5`;
        ui.root.appendChild(back);
        ui.click(back, () => ui.close());
        strip = null;
        draw();
    }
    await show();
    timer = setInterval(tick, 1000);
    return ui;
}

// =====================================================================
// Mạnh Hơn
// =====================================================================
export async function openEventGifts() {
    let data;
    try { data = await GameApi.getEventGifts(); } catch (e) { showToast(e.message || 'Không tải được gói quà', true); return null; }
    if (level() < data.openLevel) { showToast(`Cấp ${data.openLevel} mở.`, true); return null; }
    const ui = await openHvbvScreen('UIActivityGift', { touchClose: false, onClose: refreshBar });
    ui.hide('Panel_type');
    ui.hide('Panel_rally');
    ui.click('Button_back', () => ui.close());
    ui.img('Image_buy_icon', `${ICON}Item/item_8002.png`);
    let type = data.groups[0].type;

    const buy = () => act(async () => {
        const r = await GameApi.buyEventGift(type);
        data = r.gifts;
        draw();
        await showAward(r.award, 'NHẬN ĐƯỢC');
        await refreshState();
    }, 'Không mua được gói quà');

    const tabs = data.groups.map((g) => {
        const row = rowClone(ui, 'Panel_type');
        css(row.root, { width: '142px' });
        row.img('Image_type', `${ICON}UIActivity/activity_${g.icon}.png`);
        midText(row, 'Text_type', g.name, 98, { fontSize: g.name.length > 11 ? '14px' : '18px' });
        gray(row.el('Image_type'), level() < g.openLevel);
        row.click('Button_crossing', () => {
            if (level() < g.openLevel) { showToast(`Cấp ${g.openLevel} mở.`, true); return; }
            type = g.type;
            draw();
        });
        return { row, type: g.type };
    });
    css(ui.el('ListView_activity'), { display: 'flex', flexDirection: 'row', flexWrap: 'nowrap', overflowX: 'auto', overflowY: 'hidden' }).replaceChildren(...tabs.map(t => t.row.root));

    function draw() {
        const g = data.groups.find(x => x.type === type);
        tabs.forEach((t) => {
            const d = data.groups.find(x => x.type === t.type);
            t.row.show('Image_select', t.type === type);
            addDot(t.row.root, d.level === 0 && level() >= d.openLevel, 14, 30);
        });
        ui.img('Image_activity_show', `${ICON}UIActivity/activity_gift_${g.type}.png`);
        column(ui.el('ListView_rally'), g.items.map((it) => {
            const row = rowClone(ui, 'Panel_rally');
            row.el('Panel_item').replaceChildren(itemOf({ ...it, count: 1 }));
            nowrap(row.text('Text_item_name', it.name));
            nowrap(row.text('Text_item_num', `×${num(it.count)}`), { justifyContent: 'flex-end' });
            return row.root;
        }));
        const free = g.level === 0;
        ui.show('Button_free', free);
        ui.show('Button_buy', !free);
        ui.show('Image_red', !free);
        ui.show('Text_original', !free);
        nowrap(ui.text('Text_original', `#C(#FFFFFF)Giá gốc: ${num(g.original)} Kim Cương`), { justifyContent: 'center' });
        nowrap(ui.text('Text_buy_num', num(g.price)), { justifyContent: 'center' });
        const left = `#C(#FFFFFF)Hạn mua ngày: #C(#5caf19)${g.bought}/${g.max}`;
        css(ui.text('Text_limit', free ? '#C(#FFFFFF)Quà miễn phí có lại lúc 0h, 12h và 18h'
            : g.nextRare ? `${left}#C(#FFFFFF) (mua thêm #C(#FFC24A)${g.nextRare} lần#C(#FFFFFF) mở gói #C(#FFC24A)${g.nextRareNames}#C(#FFFFFF))` : left),
        { whiteSpace: 'normal', width: '520px', left: '98px', transform: 'none', justifyContent: 'center', textAlign: 'center' });
        gray(ui.el('Button_buy'), g.soldOut);
    }
    ui.click('Button_free', buy);
    ui.click('Button_buy', () => {
        if (data.groups.find(x => x.type === type).soldOut) { showToast('Hôm nay đã mua hết.', true); return; }
        void buy();
    });
    draw();
    return ui;
}

// =====================================================================
// Đặc quyền và gói quà (UIRechargeTitle): thẻ Button_shop là đặc quyền, thẻ Button_daily là thẻ tháng / tuần và gói quà. Tất cả trả bằng Kim Cương.
// =====================================================================
const LIMIT_TEXT = { WEEK: 'Hạn mua tuần', MONTH: 'Hạn mua tháng', ONCE: 'Mua một lần' };
const daysLeft = ms => (ms >= 86400000 ? `Còn ${Math.floor(ms / 86400000)} ngày` : 'Còn dưới 1 ngày');

export async function openPrivileges(onClose, page = 'shop') {
    let list;
    try { list = await GameApi.getEventStore(); } catch (e) { showToast(e.message || 'Không tải được đặc quyền', true); return null; }
    const ui = await openHvbvScreen('UIRechargeTitle', { touchClose: false, onClose: () => { refreshBar(); onClose?.(); } });
    ['Panel_page_charge', 'Panel_page_vip', 'Panel_item', 'Panel_buy_shop', 'Panel_buy_daily', 'Button_recharge', 'Button_vip', 'Button_daily_gift', 'Panel_onekey', 'Button_daily_shop'].forEach(n => ui.hide(n));
    ui.click('Button_back', () => ui.close());
    const RT = `${ICON}UIRechargeTitle/rechargetitle_`;
    let kind = 'CARD';
    ui.click('Button_shop', () => { page = 'shop'; draw(); });
    ui.click('Button_daily', () => { page = 'daily'; draw(); });
    [['Button_gift_1', 'CARD', 'Thẻ tháng, thẻ tuần'], ['Button_gift_2', 'PACK', 'Gói quà']].forEach(([n, k, label]) => {
        midText(ui, childOf(ui.el(n), 'Text_gift'), label, 326, { fontSize: '24px' });
        ui.click(n, () => { kind = k; draw(); });
    });
    nowrap(ui.text('Text_daily_tip', 'Quà siêu giá trị, trả bằng Kim Cương'), { fontSize: '24px' });

    const send = (call, v, title) => act(async () => {
        const r = await call(v.id);
        list = r.products;
        draw();
        if (r.award.length) await showAward(r.award, title); else showToast(`Đã kích hoạt ${v.name}.`);
        await refreshState();
    }, 'Không thực hiện được');
    const buy = async (v) => {
        if (level() < v.openLevel) { showToast(`Cấp ${v.openLevel} mở.`, true); return; }
        if (v.left === 0) { showToast('Đã hết lượt mua gói này.', true); return; }
        const what = v.kind === 'PACK' ? `mua "${v.name}"` : v.days ? `${v.active ? 'gia hạn' : 'kích hoạt'} "${v.name}" ${v.days} ngày` : `mua vĩnh viễn "${v.name}"`;
        if (await openComicConfirmModal({ title: 'Xác nhận mua', desc: `Dùng ${num(v.price)} Kim Cương ${what}?`, confirmLabel: 'Xác nhận', cancelLabel: 'Hủy' })) await send(GameApi.buyEventProduct, v, 'NHẬN ĐƯỢC');
    };
    const press = v => (v.claimable ? send(GameApi.claimEventProduct, v, 'QUÀ HÔM NAY') : buy(v));

    const privilege = (v) => {
        const row = rowClone(ui, 'Panel_buy_shop');
        row.img('Image_buy_shop', `${RT}bg_${v.forever || !v.days ? 2 : 1}.png`);
        row.img('Text_name_shop', v.days ? `${RT}${22000 + v.icon}.png` : `${RT}else_${v.id}.png`);
        row.show('Image_sign', !v.days);
        row.img('Image_sign', `${RT}limit_${v.icon}.png`);
        css(row.text('Text_describe_shop', v.desc), { whiteSpace: 'normal', fontSize: '20px', lineHeight: '1.25', height: '94px', left: '0', bottom: '0', width: '248px', alignItems: 'flex-start', textShadow: 'none' });
        row.hide('Button_pice');
        row.hide('ListView_list_shop');
        row.show('Text_havedays', v.active && !v.forever);
        css(row.text('Text_havedays', daysLeft(v.leftMs)), { whiteSpace: 'nowrap', left: '0', width: '303px', bottom: '92px', justifyContent: 'center', transform: 'none', color: '#1a7f37', fontSize: '20px', textShadow: 'none' });
        row.show('Image_sellover', v.forever);
        row.show('Button_coin_demon', !v.forever);
        row.show('Image_coin_demon', !v.claimable);
        nowrap(row.text('Text_coin_demon', v.claimable ? 'Nhận quà' : num(v.price)), v.claimable ? { left: '0', width: '162px', justifyContent: 'center', transform: 'none' } : {});
        addDot(row.el('Button_coin_demon'), v.claimable);
        row.click('Button_coin_demon', () => press(v));
        return row.root;
    };
    const pack = (v) => {
        const row = rowClone(ui, 'Panel_buy_daily');
        row.hide('Text_describe');
        nowrap(row.text('Text_name', v.active ? `${v.name} (${daysLeft(v.leftMs).toLowerCase()})` : v.name), { fontSize: '26px' });
        midText(row, 'Text_limit', v.kind === 'CARD' ? `${v.days} ngày` : LIMIT_TEXT[v.limit], 150, { fontSize: '18px', left: '515px' });
        row.show('Image_sell', v.left === 0);
        row.show('Button_pice', v.left !== 0);
        midText(row, 'Text_rice', v.claimable ? 'Nhận quà' : v.active ? 'Gia hạn' : `${num(v.price)} KC`, 162, { fontSize: '24px' });
        addDot(row.el('Button_pice'), v.claimable);
        const box = rowOf(row.el('ListView_list_daily'), [...v.items, ...v.daily], 110);
        if (v.kind === 'CARD') [...box.children].forEach((c, i) => { // phân biệt quà nhận ngay với quà mỗi ngày
            const t = document.createElement('i');
            t.textContent = i < v.items.length ? 'Ngay' : 'Mỗi ngày';
            t.style.cssText = `position:absolute;left:0;top:0;padding:1px 6px;font:700 15px 'HVBV-UTM',sans-serif;color:#fff;background:${i < v.items.length ? '#b45309' : '#15803d'};border-radius:0 0 6px 0;z-index:3`;
            c.appendChild(t);
        });
        row.click('Button_pice', () => press(v));
        return row.root;
    };

    function draw() {
        const shop = page === 'shop';
        ui.show('Panel_page_shop', shop);
        ui.show('Panel_page_daily', !shop);
        const dim = on => ({ filter: on ? '' : 'brightness(.6)' });
        css(ui.el('Button_shop'), dim(shop));
        css(ui.el('Button_daily'), dim(!shop));
        addDot(ui.el('Button_shop'), list.some(v => v.kind === 'PRIVILEGE' && v.claimable), 0, 34);
        addDot(ui.el('Button_daily'), list.some(v => v.kind === 'CARD' && v.claimable), 0, 34);
        if (shop) css(ui.el('ListView_shop'), { display: 'flex', flexDirection: 'row', flexWrap: 'wrap', alignContent: 'flex-start', gap: '10px', overflowY: 'auto', overflowX: 'hidden' })
            .replaceChildren(...list.filter(v => v.kind === 'PRIVILEGE').map(privilege));
        else column(ui.el('ListView_daily'), list.filter(v => v.kind === kind).map(pack));
        ['CARD', 'PACK'].forEach((k, i) => css(ui.el(`Button_gift_${i + 1}`), dim(k === kind)));
    }
    draw();
    return ui;
}

// =====================================================================
// Huấn Luyện Cực Hạn
// =====================================================================
const TRAINING_RULES = [{ heading: 'Huấn Luyện Cực Hạn', lines: [
    'Sự kiện kéo dài 14 ngày, tính từ lần đầu mở màn này. Mỗi ngày mở thêm một ải.',
    'Mỗi ải có ba boss: Thường, Khó, Ác Mộng. Hạ boss trước mới được đánh boss sau.',
    'Mỗi boss nhận thưởng một lần. Hạ đủ ba boss thì sang ải sau.',
    'Hết giờ của ải thì tự chuyển sang ải sau, boss chưa hạ không còn nhận được thưởng.',
] }];

export async function openTraining() {
    let data;
    try { data = await GameApi.getTraining(); } catch (e) { showToast(e.message || 'Không tải được Huấn Luyện Cực Hạn', true); return null; }
    if (!data.open) { showToast(`Cấp ${data.openLevel} mở.`, true); return null; }
    let fx = null;
    let hero = null;
    let timer = 0;
    const ui = await openHvbvScreen('UIActivityTitleTrial', { onClose: () => { clearInterval(timer); fx?.dispose(); refreshBar(); } });
    ui.hide('Panel_item');
    ui.hide('Button_video');
    ui.click('Button_tips', () => openRuleModal({ title: 'Thí Luyện', sections: TRAINING_RULES }));
    fx = createUiSpineOverlay(ui.el('Panel_16'), 3, 1);
    const slots = ['Panel_nomel', 'Panel_hard', 'Panel_nightmare'].map(n => ui.el(n));
    let pick = 0;
    let at = Date.now();
    const load = (d) => { data = d; at = Date.now(); pick = Math.min(3, d.boss) - 1; draw(); };
    const passed = () => Date.now() - at;

    function draw() {
        const b = data.bosses[pick];
        nowrap(ui.text('Text_title_name', data.name), { fontSize: '17px', justifyContent: 'center' });
        nowrap(ui.text('Text_hero_name', b.name), { justifyContent: 'center' });
        ui.text('Text_power', num(b.power));
        slots.forEach((el, i) => {
            ui.img(childOf(el, 'Image_hero_head'), `${ICON}ActivityHeroHead/activityherohead_${data.bosses[i].picture}.png`);
            ui.show(childOf(el, 'Image_kill'), i + 1 < data.boss);
            ui.show(childOf(el, 'Image_select'), i === pick);
            nowrap(childOf(el, 'Text_des'), { fontSize: i === pick ? '24px' : '19px' });
        });
        rowOf(ui.el('ListView_item'), b.reward, 110).style.justifyContent = 'center';
        const key = `${data.chapter}-${pick}`;
        if (hero?.key !== key) {
            if (hero?.fx) hero.fx.done = true;
            const mine = { key };
            hero = mine;
            standOn(fx, b.modelId, 364, 577, 0.8, () => hero === mine && ui.root.isConnected).then((e) => { mine.fx = e; });
        }
        const done = data.boss > 3;
        midText(ui, 'Text_challenge', data.over ? 'Vượt tất cả ải' : done && pick === 2 ? 'Ải sau' : 'Khiêu chiến', 222, { fontSize: data.over ? '24px' : '32px' });
        gray(ui.el('Button_challenge'), data.over || !(done ? pick === 2 : pick + 1 === data.boss));
        tick();
    }

    function tick() {
        const lock = data.lockedMs - passed();
        const end = data.endMs - passed();
        ui.show('Button_challenge', lock <= 0 || data.over);
        ui.show('Image_lock', lock > 0 && !data.over);
        midText(ui, 'Text_1_0', clock(lock), 222);
        nowrap(ui.text('Text_times', data.over ? 'Đã kết thúc sự kiện' : clock(end)), { fontSize: data.over || end > 86400000 ? '17px' : '22px' });
        if (end <= 0 && !data.over && !ui.reloading) {
            ui.reloading = true;
            GameApi.getTraining().then(load).catch(() => {}).finally(() => { ui.reloading = false; });
        }
    }
    slots.forEach((el, i) => ui.click(el, () => { pick = i; draw(); }));

    const fight = async () => {
        let r;
        try { r = await GameApi.trainingFight(); } catch (e) {
            if ((e.message || '').includes('Chưa bày trận')) { void openLine({ onBattle: fight }); return; }
            showToast(e.message || 'Không thể khiêu chiến', true);
            return;
        }
        await playBattle({ ...r.battle, originalAward: r.award }, {
            host: document.getElementById('classicRoot'), ground: 8000, title: r.battle.stageTitle, playerName: state.data?.profile?.username || 'Bạn',
            onClose: async () => { await refreshState(); if (ui.root.isConnected) load(r.training); },
        });
    };
    ui.click('Button_challenge', () => {
        if (data.over) { showToast('Chúc mừng bạn đã vượt qua tất cả các ải'); return; }
        if (data.boss > 3) {
            if (pick < 2) { showToast('BOSS độ khó này đã bị tiêu diệt', true); return; }
            void act(async () => load(await GameApi.trainingNext()), 'Không sang được ải sau');
            return;
        }
        if (pick + 1 > data.boss) { showToast('Hãy đánh bại BOSS ở độ khó trước', true); return; }
        if (pick + 1 < data.boss) { showToast('BOSS độ khó này đã bị tiêu diệt', true); return; }
        openLine({ onBattle: fight }).catch(e => showToast(e.message || 'Không mở được đội hình', true));
    });
    load(data);
    timer = setInterval(tick, 1000);
    return ui;
}

// =====================================================================
// Rút 1000
// =====================================================================
const SKIP_KEY = 'thousand-skip';
const THOUSAND_RULES = [{ heading: 'Rút 1000', lines: [
    'Mỗi vòng có 3 lượt, mỗi lượt rút 10 tướng. Rút đủ 3 lượt rồi chọn một lượt để giữ, hai lượt còn lại bị bỏ.',
    'Trước Lv98, cứ khoảng 10 cấp mở nhận một vòng; từ Lv98, cứ 8 cấp một vòng.',
    'Lượt rút ở đây không tính vào các sự kiện và nhiệm vụ triệu hồi.',
] }];

export async function openThousand() {
    let data;
    try { data = await GameApi.getThousand(); } catch (e) { showToast(e.message || 'Không tải được Rút 1000', true); return null; }
    if (!data.open) { showToast(`Cấp ${data.openLevel} mở.`, true); return null; }
    if (data.over) { showToast('Đã kết thúc sự kiện', true); return null; }
    let fx = null;
    const ui = await openHvbvScreen('UIActivityThousand', { onClose: () => { fx?.dispose(); refreshBar(); } });
    ['Panel_draw', 'Button_probability'].forEach(n => ui.hide(n));
    let skip = false;
    try { skip = localStorage.getItem(SKIP_KEY) === '1'; } catch { /* dùng mặc định */ }
    ui.check('CheckBox_skip', skip);
    nowrap(ui.text('Text_skip', 'Bỏ qua'));
    ui.click('CheckBox_skip', () => {
        skip = !skip;
        ui.check('CheckBox_skip', skip);
        try { localStorage.setItem(SKIP_KEY, skip ? '1' : '0'); } catch { /* chỉ mất ghi nhớ */ }
    });
    ui.click('Button_ques', () => openRuleModal({ title: 'Rút 1000', sections: THOUSAND_RULES }));
    fx = createUiSpineOverlay(ui.el('Panel_action'), 4, 1);
    fx.play(204, 313, 350, { anim: 'animation_2', loop: true, scale: 0.74, z: 1 });

    const pull = i => act(async () => {
        data = await GameApi.thousandDraw(i);
        draw();
        await showHeroCards(data.slots[i], skip);
    }, 'Không rút được');
    const claim = i => act(async () => {
        const r = await GameApi.thousandClaim(i);
        data = r.thousand;
        await showAward(r.award, 'NHẬN ĐƯỢC');
        await refreshState();
        if (data.over) { ui.close(); return; }
        draw();
    }, 'Không nhận được');

    function draw() {
        nowrap(ui.text('Text_tips', `Đạt Lv${data.needLevel} nhận`), { justifyContent: 'center' });
        nowrap(ui.text('Text_tips_1', data.ready ? '(Đã đạt)' : '(Chưa đạt)'), { color: data.ready ? '#00d300' : '#ec634a' });
        css(ui.text('text_lun', String(data.round)), { zIndex: 3, color: '#f06969', justifyContent: 'center', textShadow: '0 0 2px #000' });
        ui.text('text_chou', String(data.left));
        const full = data.slots.every(s => s.length);
        fx.clearPrefix('slot:');
        data.slots.forEach((cards, i) => {
            const host = css(ui.el(`Panel_draw_${i + 1}`), { left: `${54 + i * 211}px`, opacity: '1', pointerEvents: 'auto' });
            const row = rowClone(ui, 'Panel_draw');
            css(row.root, { position: 'absolute' });
            const drawn = cards.length > 0;
            const best = cards.find(c => c.rareFiveStar) || cards.find(c => c.stars === 5);
            row.show('Text_info', drawn);
            row.show('Panel_card', drawn);
            row.show('Button_draw', !drawn);
            row.show('Button_get', !drawn || data.ready);
            row.show('Button_can_draw', drawn && !data.ready);
            midText(row, 'Text_get', drawn ? 'Nhận' : 'Rút 10 lần', 132, { fontSize: '20px' });
            nowrap(row.el('Text_info'), { fontSize: '18px', justifyContent: 'center' });
            if (best) {
                row.img('Image_race_type', uiTex(RACE_TEX[best.race]));
                css(row.el('Image_hero'), { backgroundImage: `url('${ICON}HeroRewardHead/herorewardhead_${best.modelId}.png'), url('${ICON}HeroHead/herohead_${best.modelId}.png')`, backgroundSize: 'cover' });
                midText(row, 'Text_hero_name', best.originalName || best.name, 142, { fontSize: '19px', color: '#1b1d26', textShadow: 'none' });
                row.show('Image_more', best.rareFiveStar);
            }
            addDot(row.el('Button_get'), !drawn || (full && data.ready), -4, -6);
            const go = () => (drawn ? claim(i) : pull(i));
            ['Button_get', 'Button_draw', 'Button_can_draw'].forEach(n => row.click(n, go));
            ['Text_info', 'Panel_card'].forEach(n => row.click(n, () => showHeroCards(cards, true)));
            host.replaceChildren(row.root);
            fx.play(drawn ? (best?.rareFiveStar ? 201 : 3) : 202, 54 + i * 211 + 112, 281 + 164, { anim: 'animation', loop: true, scale: drawn ? 0.7 : 1, z: 3, tag: `slot:${i}` });
        });
    }
    draw();
    return ui;
}
