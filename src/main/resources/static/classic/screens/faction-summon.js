// Classic — Triệu Hồi Hệ (UIHighCall CSB gốc): Triệu Hồi 4 nhóm hệ, Chuyển Đổi tướng & Tiệm Hệ 64 tướng 5★.
import { itemCell, mountItem, openHvbvScreen, originalStarBadge, uiTex } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';

const ICON_BASE = '/classic-game/res/icon/';
const headUrl = (modelId) => (modelId ? `${ICON_BASE}HeroHead/herohead_${modelId}.png` : '');
const drawUrl = (modelId) => (modelId ? `${ICON_BASE}HeroDraw/herodraw_${modelId}.png` : '');
const RACE_ICONS = { 1: 'common_33.png', 2: 'common_34.png', 3: 'common_35.png', 4: 'common_36.png', 5: 'common_37.png', 7: 'common_382.png' };
const CRYSTAL_UI = [
    { id: 1, name: 'Khoa Học', icon: 'common_33.png', color: '#38bdf8' },
    { id: 2, name: 'Ma Pháp', icon: 'common_34.png', color: '#22c55e' },
    { id: 3, name: 'Chiến Đấu', icon: 'common_35.png', color: '#ef4444' },
    { id: 4, name: 'Thần / Ma', icon: 'common_36.png', color: '#facc15' },
];

let activeUi = null;
let data = null;
let tab = 'call'; // 'call' | 'change' | 'exchange'
let crystalId = 1;
let changeFilter = 0; // 0 = all, 1, 2, 3
let shopRace = 0; // 0 = all, 1,2,3,4,5,7
let selectedInstanceId = null;
let lastPulls = [];
let busy = false;

const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');

function renderHighCall() {
    if (!activeUi || !data) return;
    const ui = activeUi;

    // 3 tab gốc trên Panel_three_btn
    const tabMap = [
        ['Button_call', 'call', 'Triệu Hồi'],
        ['Button_change', 'change', 'Chuyển Đổi'],
        ['Button_exchange', 'exchange', 'Tiệm Hệ'],
    ];
    tabMap.forEach(([btnName, key, label]) => {
        const b = ui.el('Panel_three_btn')?.querySelector(`[data-n="${btnName}"]`);
        if (!b) return;
        b.style.filter = tab === key ? 'brightness(1.22) drop-shadow(0 0 8px #ffd36b)' : 'brightness(.75)';
        const t = b.querySelector('[data-n="Text_name"]');
        if (t) { t.textContent = label; t.style.color = tab === key ? '#ffe873' : '#f2e8cf'; t.style.fontSize = '21px'; }
    });

    ui.show('Panel_call', tab === 'call');
    ui.show('Panel_change', tab === 'change');
    ui.show('Panel_exchange', tab === 'exchange');

    // Thanh tài nguyên chung ở phía trên
    let resBar = ui.root.querySelector('.cl-hc-res');
    if (!resBar) {
        resBar = document.createElement('div');
        resBar.className = 'hvu hvu-text cl-hc-res';
        resBar.style.cssText = 'left:40px;bottom:1022px;width:640px;height:36px;justify-content:center;border-radius:16px;'
            + 'background:rgba(14,10,28,.82);border:1px solid #d4af5a;font-size:16px;color:#ffe9a6;z-index:12;white-space:nowrap;overflow:hidden;text-overflow:ellipsis';
        ui.root.appendChild(resBar);
    }
    resBar.textContent = `Bảo Thạch: ${fmtCompact(data.magicCrystals)} • Lệnh Xuyên Không: ${fmtCompact(data.transmuteOrders)} • Thẻ Anh Hùng: ${fmtCompact(data.heroCards)}`;

    if (tab === 'call') renderCallTab(ui);
    else if (tab === 'change') renderChangeTab(ui);
    else renderExchangeTab(ui);
}

function renderCallTab(ui) {
    const host = ui.el('Panel_call');
    if (!host) return;
    let body = host.querySelector('.cl-hc-call-body');
    if (!body) {
        body = document.createElement('div');
        body.className = 'hvu cl-hc-call-body';
        body.style.cssText = 'left:40px;bottom:330px;width:640px;height:660px;pointer-events:auto';
        host.appendChild(body);
    }

    const crystals = data.crystals || [];
    const active = crystals.find(c => c.crystalId === crystalId) || crystals[0];
    if (active) crystalId = active.crystalId;

    const rateTxt = crystalId === 4
        ? 'Tỉ lệ 5★: 7% • 4★: 93% (Nhóm Thần Minh & Ác Ma)'
        : 'Tỉ lệ 5★: 15% • 4★: 85% (Quay ×10 chắc chắn có 5★)';

    body.innerHTML = '';
    // 4 vòng chọn hệ
    const row = document.createElement('div');
    row.style.cssText = 'display:grid;grid-template-columns:repeat(4,1fr);gap:12px;margin-top:20px';
    CRYSTAL_UI.forEach((c) => {
        const meta = crystals.find(x => x.crystalId === c.id);
        const on = c.id === crystalId;
        const btn = document.createElement('div');
        btn.className = 'hvu-btn';
        btn.style.cssText = `position:relative;padding:12px 6px;border-radius:14px;text-align:center;cursor:pointer;`
            + `background:${on ? 'rgba(68,46,96,.92)' : 'rgba(18,16,34,.82)'};`
            + `border:2px solid ${on ? '#ffe36b' : c.color};box-shadow:${on ? '0 0 18px ' + c.color : 'none'}`;
        btn.innerHTML = `<div style="width:58px;height:58px;margin:0 auto 6px;background:url('${uiTex(c.icon)}') center/contain no-repeat"></div>`
            + `<div style="font:800 18px HVBV-UTM,sans-serif;color:${on ? '#ffe873' : '#fff'}">${c.name}</div>`
            + `<div style="font:600 14px HVBV-UTM,sans-serif;color:#d6c7a8;margin-top:2px">${meta?.fiveStarCount || 0} tướng 5★</div>`;
        btn.onclick = (ev) => { ev.stopPropagation(); crystalId = c.id; renderCallTab(ui); };
        row.appendChild(btn);
    });
    body.appendChild(row);

    const info = document.createElement('div');
    info.style.cssText = 'margin-top:16px;padding:12px 16px;border-radius:12px;background:rgba(12,10,26,.78);border:1px solid #a68548;text-align:center;color:#f7ecd5;font:600 18px HVBV-UTM,sans-serif;line-height:1.4';
    info.textContent = `Mỗi lượt tốn 1 Bảo Thạch Ma Lực và nhận +${data.cardsPerSummon} Thẻ Anh Hùng. ${rateTxt}.`;
    body.appendChild(info);

    // Khung kết quả triệu hồi
    if (lastPulls.length) {
        const resWrap = document.createElement('div');
        resWrap.style.cssText = 'margin-top:16px;padding:12px;border-radius:14px;background:rgba(14,12,28,.86);border:2px solid #d4af5a;max-height:360px;overflow-y:auto';
        resWrap.innerHTML = '<div style="text-align:center;font:800 20px HVBV-UTM,sans-serif;color:#ffe873;margin-bottom:10px">KẾT QUẢ TRIỆU HỒI</div>';
        const grid = document.createElement('div');
        grid.style.cssText = 'display:grid;grid-template-columns:repeat(5,1fr);gap:10px;justify-items:center';
        lastPulls.forEach((p) => {
            const box = document.createElement('div');
            box.style.cssText = 'position:relative;width:110px;text-align:center';
            const c = itemCell({ icon: headUrl(p.modelId), quality: p.stars >= 5 ? 5 : 4 });
            c.style.position = 'relative'; c.style.left = ''; c.style.top = '';
            const stars = originalStarBadge(p.stars, { width: 72, height: 17 });
            stars.style.left = '14px'; stars.style.bottom = '1px';
            c.appendChild(stars);
            const nm = document.createElement('div');
            nm.style.cssText = 'font:700 14px HVBV-UTM,sans-serif;color:#fff;margin-top:4px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap';
            nm.textContent = p.originalName || p.name || `#${p.originalHeroId}`;
            box.append(c, nm);
            grid.appendChild(box);
        });
        resWrap.appendChild(grid);
        body.appendChild(resWrap);
    }

    // Nút Triệu Hồi ×1 gốc (Button_call_hero) + nút ×10 cạnh bên
    const callBtn = ui.el('Button_call_hero');
    if (callBtn) {
        callBtn.style.left = '115px';
        callBtn.classList.toggle('hvu-disabled', busy || data.magicCrystals < 1);
        const origLbl = callBtn.querySelector('[data-n="Text_call_hero"]');
        if (origLbl) {
            origLbl.textContent = 'Triệu Hồi ×1';
            origLbl.style.left = '0px'; origLbl.style.bottom = '0px';
            origLbl.style.width = '238px'; origLbl.style.height = '92px';
            origLbl.style.justifyContent = 'center'; origLbl.style.fontSize = '23px';
        }
        ui.click(callBtn, () => runAction(() => GameApi.pullOriginalFactionSummon(crystalId, 1), 'Triệu hồi thành công!'));
    }

    let tenBtn = host.querySelector('.cl-hc-ten');
    if (!tenBtn) {
        tenBtn = document.createElement('div');
        tenBtn.className = 'hvu hvu-btn cl-hc-ten';
        tenBtn.style.cssText = `left:380px;bottom:185px;width:238px;height:92px;background:url('${uiTex('common_318.png')}') center/100% 100% no-repeat;z-index:8`;
        const lbl = document.createElement('div');
        lbl.className = 'hvu hvu-text';
        lbl.style.cssText = 'left:0;bottom:0;width:238px;height:92px;display:flex;align-items:center;justify-content:center;font-size:23px;color:#ffe873;text-shadow:0 2px 3px #000';
        lbl.textContent = 'Triệu Hồi ×10';
        tenBtn.appendChild(lbl);
        host.appendChild(tenBtn);
    }
    tenBtn.classList.toggle('hvu-disabled', busy || data.magicCrystals < 10);
    tenBtn.onclick = (ev) => {
        ev.stopPropagation();
        if (!busy && data.magicCrystals >= 10) runAction(() => GameApi.pullOriginalFactionSummon(crystalId, 10), 'Triệu hồi ×10 thành công!');
    };
}

function renderChangeTab(ui) {
    const allList = data.transmutableHeroes || [];
    const filtered = changeFilter === 0 ? allList : allList.filter(h => Number(h.race) === changeFilter);
    const selected = filtered.find(h => Number(h.instanceId) === Number(selectedInstanceId)) || filtered[0] || null;
    if (selected) selectedInstanceId = selected.instanceId;

    [['Button_type_all', 0], ['Button_type_1', 1], ['Button_type_2', 2], ['Button_type_3', 3]].forEach(([btnName, race]) => {
        const b = ui.el(btnName);
        if (!b) return;
        const sel = b.querySelector('[data-n="Image_select"]');
        if (sel) sel.classList.toggle('hvu-hide', changeFilter !== race);
        ui.click(b, () => { changeFilter = race; renderChangeTab(ui); });
    });

    const list = ui.el('ListView_hero');
    if (list) {
        list.innerHTML = '';
        list.style.flexWrap = 'nowrap';
        list.style.gap = '10px';
        list.style.overflowX = 'auto';
        list.style.overflowY = 'hidden';
        filtered.forEach((h) => {
            const w = document.createElement('div');
            w.className = 'hvu hvu-clickable';
            w.style.cssText = 'position:relative;width:110px;height:110px;flex:0 0 110px;cursor:pointer';
            const c = itemCell({ icon: headUrl(h.modelId), quality: h.stars >= 5 ? 5 : 4, lv: h.level });
            const stars = originalStarBadge(h.stars, { width: 72, height: 17 });
            stars.style.left = '14px'; stars.style.bottom = '1px';
            c.appendChild(stars);
            if (selected && Number(h.instanceId) === Number(selected.instanceId)) {
                c.style.outline = '3px solid #ffe873';
            }
            mountItem(w, c);
            w.title = `${h.name} • ${h.raceName} • ${h.stars}★ Lv.${h.level}`;
            w.onclick = (ev) => { ev.stopPropagation(); selectedInstanceId = h.instanceId; lastPulls = []; renderChangeTab(ui); };
            list.appendChild(w);
        });
    }

    // Chân dung tướng đang chọn (trái) & kết quả chuyển đổi (phải)
    const heroNames = ui.all('Text_hero_name');
    if (heroNames[0]) heroNames[0].textContent = selected ? selected.name : 'Chưa chọn';
    const resultHero = lastPulls[0] || null;
    if (heroNames[1]) heroNames[1].textContent = resultHero ? (resultHero.originalName || resultHero.name) : 'Kết quả mới';
    const lvNodes = ui.el('Panel_change')?.querySelectorAll('[data-n="Text_lv"]') || [];
    if (lvNodes[0]) lvNodes[0].textContent = selected ? `Lv.${selected.level}` : '';
    if (lvNodes[1]) lvNodes[1].textContent = resultHero ? `Lv.${selected?.level || 1}` : '';
    const models = ui.all('Panel_hero_model');
    const leftModel = models[0];
    const rightModel = models[1];
    if (leftModel) {
        leftModel.style.backgroundImage = selected ? `url('${drawUrl(selected.modelId)}'), url('${headUrl(selected.modelId)}')` : '';
        leftModel.style.backgroundSize = 'contain';
        leftModel.style.backgroundPosition = 'center';
        leftModel.style.backgroundRepeat = 'no-repeat';
    }
    if (rightModel) {
        rightModel.style.backgroundImage = resultHero ? `url('${drawUrl(resultHero.modelId)}'), url('${headUrl(resultHero.modelId)}')` : '';
        rightModel.style.backgroundSize = 'contain';
        rightModel.style.backgroundPosition = 'center';
        rightModel.style.backgroundRepeat = 'no-repeat';
    }

    ui.hide('Panel_operation');
    const chBtn = ui.el('Button_change_hero');
    if (chBtn) {
        const cost = selected?.costOrders || 20;
        chBtn.classList.toggle('hvu-disabled', busy || !selected || data.transmuteOrders < cost);
        const placeholderCost = chBtn.querySelector('[data-n="Text_change_hero_0"]');
        if (placeholderCost) placeholderCost.classList.add('hvu-hide');
        const origCh = chBtn.querySelector('[data-n="Text_change_hero"]');
        if (origCh) {
            origCh.textContent = selected ? `Chuyển Đổi (${cost})` : 'Chọn tướng 4–5★';
            origCh.style.left = '0px'; origCh.style.bottom = '0px';
            origCh.style.width = '192px'; origCh.style.height = '68px';
            origCh.style.display = 'flex'; origCh.style.alignItems = 'center';
            origCh.style.justifyContent = 'center'; origCh.style.fontSize = '19px';
        }
        ui.click(chBtn, () => {
            if (!selected) return;
            runAction(() => GameApi.transmuteOriginalHero(selected.instanceId), 'Chuyển đổi tướng thành công!');
        });
    }
}

function renderExchangeTab(ui) {
    // 6 nút lọc hệ trên Panel_camp_btn (Button_1=Tất cả, 2=Khoa Học, 3=Ma Pháp, 4=Chiến Đấu, 5=Thần Minh common_36, 6=Ác Ma common_37)
    const campMap = [['Button_1', 0], ['Button_2', 1], ['Button_3', 2], ['Button_4', 3], ['Button_5', 4], ['Button_6', 5]];
    const campHost = ui.el('Panel_camp_btn');
    campMap.forEach(([name, r]) => {
        const b = campHost?.querySelector(`[data-n="${name}"]`);
        if (!b) return;
        const be = b.querySelector('[data-n="Image_be"]');
        if (be) be.classList.toggle('hvu-hide', shopRace !== r);
        ui.click(b, () => { shopRace = r; renderExchangeTab(ui); });
    });
    if (campHost && !campHost.querySelector('.cl-hc-chaos')) {
        const cb = document.createElement('div');
        cb.className = 'hvu hvu-btn cl-hc-chaos';
        cb.style.cssText = `left:560px;bottom:10px;width:60px;height:60px;background:url('${uiTex('common_382.png')}') center/contain no-repeat`;
        cb.title = 'Hệ Hỗn Loạn';
        cb.onclick = (ev) => { ev.stopPropagation(); shopRace = 7; renderExchangeTab(ui); };
        campHost.appendChild(cb);
    }
    const chaosBtn = campHost?.querySelector('.cl-hc-chaos');
    if (chaosBtn) chaosBtn.style.filter = shopRace === 7 ? 'brightness(1.25) drop-shadow(0 0 8px #ffd36b)' : 'brightness(.8)';

    const allShop = data.shop || [];
    const entries = shopRace === 0 ? allShop : allShop.filter(e => Number(e.race) === shopRace);
    const list = ui.el('ListView_heros');
    const tpl = ui.el('Panel_hero');
    if (!list || !tpl) return;

    list.innerHTML = '';
    list.style.gap = '12px';
    list.style.padding = '8px 18px';
    list.style.justifyContent = 'flex-start';

    entries.forEach((x) => {
        const card = tpl.cloneNode(true);
        card.classList.remove('hvu-hide');
        card.classList.add('hvu-clickable');
        card.style.position = 'relative';
        card.style.left = '';
        card.style.bottom = '';
        card.style.width = '196px';
        card.style.height = '296px';
        card.style.cursor = 'pointer';

        const q = (n) => card.querySelector(`[data-n="${n}"]`);
        const img = q('Image_hero');
        if (img) {
            img.style.backgroundImage = `url('${drawUrl(x.modelId)}'), url('${headUrl(x.modelId)}')`;
            img.style.backgroundSize = 'cover';
            img.style.backgroundPosition = 'center top';
        }
        const camp = q('Image_camp');
        if (camp) camp.style.backgroundImage = `url('${uiTex(RACE_ICONS[x.race] || 'common_33.png')}')`;
        const nm = q('Text_name');
        if (nm) { nm.textContent = x.name; nm.style.fontSize = '17px'; nm.style.color = '#fff'; nm.style.textShadow = '0 1px 3px #000'; }
        const qua = q('Text_qua');
        if (qua) { qua.textContent = `${x.raceName} • 5★`; qua.style.fontSize = '15px'; }
        const num = q('Text_num');
        if (num) {
            num.textContent = `${fmt(x.costCards)}`;
            num.style.color = data.heroCards >= x.costCards ? '#ffe873' : '#ff7b7b';
        }

        card.onclick = async (ev) => {
            ev.stopPropagation();
            if (data.heroCards < x.costCards) {
                showToast(`Cần ${fmt(x.costCards)} Thẻ Anh Hùng (đang có ${fmt(data.heroCards)}).`, true);
                return;
            }
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Đổi', ribbonAccent: 'Tướng 5★',
                title: `Đổi ${x.name} (${x.raceName})?`,
                desc: `Tiêu hao ${fmt(x.costCards)} Thẻ Anh Hùng để nhận ngay ${x.name} 5★ vào kho Anh Hùng.`,
                confirmLabel: 'Đổi ngay', confirmTone: 'yellow',
            });
            if (ok) runAction(() => GameApi.buyOriginalFactionShopHero(x.originalHeroId), `Đã đổi ${x.name} 5★!`);
        };
        list.appendChild(card);
    });
}

async function load() {
    try {
        data = await GameApi.getOriginalFactionSummon();
        renderHighCall();
    } catch (e) {
        showToast(e.message || 'Không tải được Triệu Hồi Hệ', true);
    }
}

async function runAction(fn, fallbackMsg) {
    if (busy) return;
    busy = true;
    renderHighCall();
    try {
        await withActionLock(async () => {
            const res = await fn();
            data = res.state || await GameApi.getOriginalFactionSummon();
            lastPulls = res.pulls || [];
            await refreshState();
            document.dispatchEvent(new Event('classic:original-heroes-changed'));
            showToast(res.message || fallbackMsg);
        });
    } catch (e) {
        showToast(e.message || 'Thao tác Triệu Hồi Hệ thất bại', true);
    } finally {
        busy = false;
        renderHighCall();
    }
}

export async function openFactionSummon(initialTab = 'call') {
    closeFactionSummon();
    const ui = await openHvbvScreen('UIHighCall', { touchClose: false });
    activeUi = ui;
    tab = ['call', 'change', 'exchange'].includes(initialTab) ? initialTab : 'call';
    lastPulls = [];

    ['Panel_two_btn', 'Button_gift', 'Button_gift_1', 'Button_shop', 'Button_item', 'Panel_hero_item_show', 'Panel_hero', 'Image_banner',
        'Image_coin_1', 'Image_coin_2', 'Image_coin_3', 'Text_tips', 'Panel_btn_1', 'Panel_btn_2', 'Panel_btn_3', 'Panel_btn_4']
        .forEach(n => ui.all(n).forEach(e => ui.hide(e)));

    const three = ui.el('Panel_three_btn');
    if (three) {
        const wire = (btnName, key) => {
            const b = three.querySelector(`[data-n="${btnName}"]`);
            if (b) ui.click(b, () => { tab = key; lastPulls = []; renderHighCall(); });
        };
        wire('Button_call', 'call');
        wire('Button_change', 'change');
        wire('Button_exchange', 'exchange');
    }

    ui.click('Button_mark', () => showToast('Triệu Hồi Hệ dùng Bảo Thạch Ma Lực; quay ×10 chắc chắn có 5★ ở 3 hệ cơ bản.'));
    ui.click('Button_mark_1', () => showToast('Chuyển đổi giữ nguyên cấp, đột phá và sao của tướng 4–5★ (3 hệ cơ bản).'));
    ui.all('Button_back').forEach(b => ui.click(b, () => closeFactionSummon()));

    await refreshState();
    await load();
    return ui;
}

export function closeFactionSummon() {
    if (activeUi) {
        activeUi.close();
        activeUi = null;
    }
}
