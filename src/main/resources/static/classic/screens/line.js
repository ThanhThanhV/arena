// Classic — Bày trận chuẩn APK (UILine + UILineArray): sân 9 ô Spine tướng gốc, 6 trận pháp TAB_Arrangment,
// lọc 7 hệ HeroRace, chạm thêm/rút, chạm hoán đổi vị trí, Tự xếp, Lưu → PUT /api/original-heroes/formation.
/* global spine */

import { itemCell, openHvbvScreen, originalStarBadge, uiTex } from '../engine/csb-ui.js';
import { SpineStage } from '../engine/spine-stage.js';
import { GameApi } from '../core/api.js';
import { refreshState, showToast, withActionLock } from '../core/state.js';

const W = 720;
const H = 1280;
const ICON = '/classic-game/res/icon/';
const headUrl = (h) => `${ICON}HeroHead/herohead_${h.modelId}.png`;
const setBg = (el, url) => { if (el) el.style.backgroundImage = url ? `url('${url}')` : ''; };

// Chân tướng theo Panel_hero_1..9 của UILine.csb: ô lưới c (0..8) → cột = c/3 (0 trước), làn = c%3 (0 trên)
const CELL_FEET = [[257, 712], [257, 583], [257, 436], [155, 712], [155, 583], [155, 436], [54, 712], [54, 583], [54, 436]];

// 6 trận pháp chuẩn TAB_Arrangment của APK gốc (khớp 1-1 với FormationPattern.isOriginalApkArrangement())
const APK_PATTERNS = [
    { code: 'APK_RING_WIND', displayName: 'Nhẫn Phong', shapeCode: '1-2-2', needLevel: 0, icon: 1, background: 7, activeCells: [1, 3, 5, 6, 8], description: 'Trận pháp Nhẫn Phong • Mở từ cấp 1' },
    { code: 'APK_LINH_DU', displayName: 'Linh Du', shapeCode: '2-2-1', needLevel: 20, icon: 2, background: 8, activeCells: [0, 2, 3, 5, 7], description: 'Trận pháp Linh Du • Mở ở cấp 20' },
    { code: 'APK_LUU_TINH', displayName: 'Lưu Tinh', shapeCode: '3-1-1', needLevel: 30, icon: 3, background: 9, activeCells: [0, 1, 2, 4, 7], description: 'Trận pháp Lưu Tinh • Mở ở cấp 30' },
    { code: 'APK_GAI', displayName: 'Gai', shapeCode: '1-1-3', needLevel: 40, icon: 4, background: 10, activeCells: [1, 4, 6, 7, 8], description: 'Trận pháp Gai • Mở ở cấp 40' },
    { code: 'APK_THAN_DAO', displayName: 'Thần Đạo', shapeCode: '2-1-2', needLevel: 50, icon: 5, background: 11, activeCells: [0, 2, 4, 6, 8], description: 'Trận pháp Thần Đạo • Mở ở cấp 50' },
    { code: 'APK_THIEN_KHAI', displayName: 'Thiên Khải', shapeCode: '1-3-1', needLevel: 60, icon: 6, background: 12, activeCells: [1, 3, 4, 5, 7], description: 'Trận pháp Thiên Khải • Mở ở cấp 60' },
];

// Button_type_6 = Tất cả (null), 1..3 = Khoa Học/Ma Pháp/Chiến Đấu, Button_type_4 (common_36 Thần Minh) = 4, Button_type_5 (common_37 Ác Ma) = 5, 7 = Hỗn Loạn
const RACE_BTN = {
    Button_type_6: null,
    Button_type_1: 1,
    Button_type_2: 2,
    Button_type_3: 3,
    Button_type_4: 4,
    Button_type_5: 5,
    Button_type_7: 7,
};

async function openPatternPicker(selectedCode, playerLevel, onChoose) {
    const picker = await openHvbvScreen('UILineArray', { touchClose: false });
    const list = picker.el('ListView_array');
    if (!list) {
        picker.close();
        return;
    }
    picker.hide('Panel_array');
    picker.text('Text_tips', 'Chạm biểu tượng để chọn trận pháp');
    picker.text('Text_sure', 'Xác nhận');
    list.innerHTML = '';
    list.style.display = 'flex';
    list.style.flexDirection = 'row';
    list.style.flexWrap = 'nowrap';
    list.style.overflowX = 'auto';
    list.style.overflowY = 'hidden';
    list.style.gap = '10px';
    let selected = APK_PATTERNS.find(item => item.code === selectedCode) || APK_PATTERNS[0];

    const refreshSelection = () => {
        list.querySelectorAll('[data-apk-pattern]').forEach(node => {
            const active = node.dataset.apkPattern === selected.code;
            const select = node.querySelector('[data-n="Image_select"]');
            const current = node.querySelector('[data-n="Image_now_select"]');
            if (select) select.classList.toggle('hvu-hide', !active);
            if (current) current.classList.toggle('hvu-hide', !active);
        });
    };

    APK_PATTERNS.forEach(item => {
        const row = picker.clone('Panel_array');
        if (!row) return;
        row.root.classList.remove('hvu-hide');
        row.root.classList.add('hvu-clickable');
        row.root.dataset.apkPattern = item.code;
        row.root.style.cssText = 'position:relative;left:auto;right:auto;top:auto;bottom:auto;flex:0 0 110px;width:110px;height:188px;cursor:pointer;pointer-events:auto';
        setBg(row.el('Image_array_show'), uiTex(`ui_linearray_${item.icon}.png`));
        setBg(row.el('Image_array_bg'), uiTex(`ui_linearray_${item.background}.png`));
        row.text('Text_line_name', item.displayName);
        row.show('Image_select', item.code === selected.code);
        row.show('Image_now_select', item.code === selected.code);
        row.show('Image_lock', playerLevel < item.needLevel);
        row.text('Text_lock', item.needLevel > 0 ? `Mở ở cấp ${item.needLevel}` : '');
        row.root.onclick = () => {
            if (playerLevel < item.needLevel) {
                showToast(`Trận pháp ${item.displayName} mở ở cấp ${item.needLevel}.`, true);
                return;
            }
            selected = item;
            refreshSelection();
        };
        list.appendChild(row.root);
    });

    picker.click('Button_Sure', () => {
        if (playerLevel < selected.needLevel) {
            showToast(`Trận pháp ${selected.displayName} mở ở cấp ${selected.needLevel}.`, true);
            return;
        }
        picker.close();
        onChoose(selected);
    });
    picker.click('Panel_touch', () => picker.close());
}

/**
 * Mở Bày trận chuẩn APK (dùng chung cho cả Anh Hùng & Đi Ải).
 * @param {{onSaved?:Function}} opts
 */
export async function openLine(opts = {}) {
    // Collection có thể cấp phần thưởng hướng dẫn 12516; chỉ tải đội hình sau khi đã hoàn tất bước này.
    const collection = await GameApi.getOriginalHeroCollection();
    const savedFormation = await GameApi.getOriginalHeroFormation();
    const playerLevel = Number(savedFormation?.playerLevel || 1);

    const ownedHeroes = (collection.heroes || [])
        .filter(entry => entry.owned && entry.source?.playable === true)
        .flatMap(entry => (entry.instances || []).map(instance => ({
            ...entry.source,
            id: Number(instance.instanceId ?? instance.id),
            originalHeroId: Number(entry.originalHeroId),
            displayName: entry.source.originalName || entry.source.name || `#${entry.originalHeroId}`,
            modelId: instance.selectedModelId || entry.source.modelId,
            stars: Number(instance.stars || entry.source.initialStar || 1),
            level: Number(instance.level || 1),
            race: Number(entry.source.race || 0),
        })))
        .filter(hero => Number.isSafeInteger(hero.id) && hero.id > 0);

    if (!ownedHeroes.length) {
        showToast('Chưa có tướng gốc sở hữu. Hãy vào Triệu Hồi để nhận tướng đầu tiên!', true);
        return null;
    }

    const ui = await openHvbvScreen('UILine', { touchClose: false });
    let pattern = APK_PATTERNS.find(p => p.code === savedFormation?.pattern) || APK_PATTERNS[0];
    if (playerLevel < pattern.needLevel) pattern = APK_PATTERNS[0];

    // slot i (0..4) → originalHeroInstanceId; chống trùng và lọc bản thể không còn tồn tại
    const ownedIdSet = new Set(ownedHeroes.map(h => h.id));
    const slots = [null, null, null, null, null];
    const seen = new Set();
    (savedFormation?.slots || []).forEach(s => {
        const id = Number(s.originalHeroInstanceId);
        if (s.slotIndex >= 0 && s.slotIndex < 5 && ownedIdSet.has(id) && !seen.has(id)) {
            slots[s.slotIndex] = id;
            seen.add(id);
        }
    });
    if (!slots.some(Boolean)) {
        const tutorialHero = ownedHeroes.find(hero => hero.originalHeroId === 12516)
            || ownedHeroes[0];
        if (tutorialHero) slots[2] = tutorialHero.id;
    }

    let filter = null;
    let selectedSlotForSwap = null;
    const byId = (id) => ownedHeroes.find(h => h.id === id);

    ['Panel_my_support_duel', 'Panel_enemy_support_duel', 'Panel_dueldisk', 'Panel_duelcard', 'Panel_fight_btn', 'Panel_sort',
        'Panel_change', 'Panel_skill_show', 'Panel_artifact_my', 'Panel_artifact_enemies', 'Panel_artifact_my_pets', 'Panel_artifact_enemies_pets',
        'Panel_help_other_effect', 'Panel_help_other_hero', 'Panel_help_me_effect', 'Panel_help_me_hero', 'Button_help_tips', 'Panel_help_activie',
        'Image_three_way', 'Image_round', 'Image_vs', 'Image_foeline', 'Image_player_bg_2', 'Image_center_formation',
        'Panel_wave_times', 'Panel_adv_reward', 'Panel_reward_tips', 'Panel_adv_buff', 'Panel_hero_item', 'Image_fight_num',
        'Panel_message', 'Panel_show', 'Button_update', 'Button_update_2']
        .forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    for (let k = 10; k <= 18; k++) ui.all(`Image_hero_line_${k}`).forEach(e => ui.hide(e));

    const line = ui.el('Panel_line');
    if (line) {
        line.style.left = '0px';
        line.style.right = '0px';
        line.style.width = '720px';
        line.style.maxWidth = '100%';
        line.style.boxSizing = 'border-box';
        line.style.overflow = 'hidden';
        line.style.bottom = '0px';
        line.style.opacity = '1';
    }
    ui.show('Button_type_7');
    ui.text('Text_challenge', typeof opts.onBattle === 'function' ? 'Khiêu chiến' : 'Lưu');
    ui.text('Text_battle', 'Tự xếp');
    ui.show('Button_formation');
    const formBtn = ui.el('Button_formation');
    if (formBtn) { formBtn.style.zIndex = '25'; formBtn.style.pointerEvents = 'auto'; }
    ui.show('Button_challenge');
    ui.show('Button_battle');
    ui.all('Button_back').forEach(b => ui.click(b, () => close()));

    // ------------------------------------------------ sân: Spine + vùng chạm + hoán đổi
    const field = ui.el('Panel_heros');
    if (field) field.style.translate = '0 -190px';
    let stage = null;
    if (field && typeof spine !== 'undefined') {
        const canvas = document.createElement('canvas');
        const dpr = Math.min(2, window.devicePixelRatio || 1);
        canvas.width = Math.round(W * dpr * 0.75);
        canvas.height = Math.round(H * dpr * 0.75);
        canvas.style.cssText = `position:absolute;left:0;bottom:0;width:${W}px;height:${H}px;pointer-events:none`;
        const anchor = ui.el('Panel_down_effect_layer');
        field.insertBefore(canvas, anchor ? anchor.nextSibling : null);
        try { stage = new SpineStage(canvas); } catch { stage = null; }
    }

    let lastTapSlot = null;
    let lastTapTime = 0;
    const taps = CELL_FEET.map(([x, y], cell) => {
        const t = document.createElement('div');
        t.className = 'hvu';
        t.style.cssText = `left:${x - 55}px;bottom:${y - 20}px;width:110px;height:180px;pointer-events:auto;cursor:pointer;border-radius:12px`;
        t.onclick = (ev) => {
            ev.stopPropagation();
            const i = pattern.activeCells.indexOf(cell);
            if (i < 0) return;
            const now = Date.now();
            // Chạm đúp cùng ô có tướng → rút khỏi đội hình
            if (lastTapSlot === i && (now - lastTapTime) < 420 && slots[i]) {
                slots[i] = null;
                selectedSlotForSwap = null;
                lastTapSlot = null;
                draw();
                return;
            }
            lastTapSlot = i;
            lastTapTime = now;
            // Chạm 2 ô khác nhau → hoán đổi vị trí
            if (selectedSlotForSwap != null && selectedSlotForSwap !== i) {
                const tmp = slots[selectedSlotForSwap];
                slots[selectedSlotForSwap] = slots[i];
                slots[i] = tmp;
                selectedSlotForSwap = null;
                draw();
                return;
            }
            if (selectedSlotForSwap === i) {
                // Bấm lần 2 vào ô đang chọn có tướng → rút luôn cho tiện
                if (slots[i]) slots[i] = null;
                selectedSlotForSwap = null;
            } else if (slots[i]) {
                selectedSlotForSwap = i;
            }
            draw();
        };
        if (field) field.appendChild(t);
        return t;
    });

    const info = document.createElement('div');
    info.className = 'hvu';
    info.style.cssText = 'left:0;right:0;width:720px;bottom:930px;height:90px;text-align:center;color:#fff;font:700 24px system-ui;text-shadow:0 0 3px #000,0 0 3px #000;pointer-events:none';
    if (field) field.appendChild(info);

    let drawn = '';
    async function drawField() {
        const key = pattern.code + '|' + slots.join(',');
        if (!stage || key === drawn) return;
        drawn = key;
        stage.actors.forEach(a => { a.done = true; });
        await Promise.all(slots.map(async (id, i) => {
            const h = id && byId(id);
            if (!h) return;
            try {
                const data = await stage.loadData(`sanim_${h.modelId}`);
                if (drawn !== key) return;
                const [x, y] = CELL_FEET[pattern.activeCells[i]];
                const actor = stage.addActor(data, x, y, false);
                if (data.findAnimation('holdon')) actor.st.setAnimation(0, 'holdon', true);
            } catch { /* thiếu mẫu Spine */ }
        }));
    }

    function draw() {
        for (let c = 0; c < 9; c++) {
            const on = pattern.activeCells.includes(c);
            ui.all(`Image_hero_line_${c + 1}`).forEach(e => {
                ui.show(e, on);
                e.style.filter = on ? '' : 'grayscale(1)';
            });
            taps[c].style.display = on ? '' : 'none';
            const i = pattern.activeCells.indexOf(c);
            const selected = i >= 0 && selectedSlotForSwap === i;
            taps[c].style.outline = selected ? '3px solid #ffe873' : '';
            taps[c].style.background = selected ? 'rgba(255,232,115,.14)' : '';
            taps[c].title = i >= 0 && slots[i]
                ? `${byId(slots[i])?.displayName || ''} — chạm ô khác để đổi chỗ, chạm lần nữa để rút`
                : 'Ô trống — chạm tướng bên dưới để xếp vào';
        }
        ui.text('Text_formation', pattern.displayName);
        setBg(ui.el('Image_formation'), uiTex(`ui_linearray_${pattern.icon}.png`));
        setBg(ui.el('Image_formation_1'), uiTex(`ui_linearray_${pattern.icon}.png`));
        setBg(ui.el('Button_formation'), uiTex(`ui_lineshow_${pattern.background}.png`));
        const team = slots.filter(Boolean).map(byId).filter(Boolean);
        info.innerHTML = `Trận pháp <span style="color:#ffe873">${pattern.displayName} (${pattern.shapeCode})</span> • Đã xếp <span style="color:#ffe873">${team.length}/5</span>`
            + `<div style="font:600 18px system-ui;margin-top:6px;color:#d8e6ff">${pattern.description}</div>`;
        ui.text('Text_des10', selectedSlotForSwap != null
            ? 'Chạm ô khác để đổi chỗ • chạm lại ô đang chọn để rút tướng'
            : `Đã chọn ${team.length}/5 • chạm tướng bên dưới để thêm/rút`);
        drawList();
        drawField();
    }

    function drawList() {
        const list = ui.el('ListView_hero');
        if (!list) return;
        // CSB gốc khai báo ListView_hero rộng 780px trong màn 720px; khóa lại
        // theo vùng an toàn 48..672 để danh sách không tràn khỏi khung điện thoại.
        list.style.width = '640px';
        list.style.maxWidth = 'calc(100% - 96px)';
        list.style.boxSizing = 'border-box';
        list.style.overflowX = 'hidden';
        list.style.overflowY = 'auto';
        list.style.display = 'flex';
        list.style.flexWrap = 'wrap';
        list.style.alignContent = 'flex-start';
        list.style.justifyContent = 'flex-start';
        list.style.gap = '10px';
        list.style.padding = '6px';
        list.innerHTML = '';
        Object.entries(RACE_BTN).forEach(([btn, race]) => {
            const b = ui.el(btn);
            const active = filter === race;
            if (b) b.style.filter = (filter != null && !active) ? 'grayscale(1) brightness(.7)' : '';
            const sel = b && b.querySelector('[data-n="Image_select"]');
            if (sel) sel.classList.toggle('hvu-hide', !active);
        });
        [...ownedHeroes]
            .filter(h => filter == null || h.race === filter)
            .sort((a, b) => (b.stars - a.stars) || (b.level - a.level) || (b.quality || 0) - (a.quality || 0) || a.originalHeroId - b.originalHeroId)
            .forEach(h => {
                const w = document.createElement('div');
                w.className = 'hvu';
                w.style.cssText = 'position:relative;width:110px;height:110px;pointer-events:auto;cursor:pointer';
                const on = slots.includes(h.id);
                const c = itemCell({
                    icon: headUrl(h),
                    quality: h.quality >= 16 ? 4 : h.quality >= 12 ? 3 : 2,
                    lv: h.level,
                });
                const starBadge = originalStarBadge(h.stars, { width: 82, height: 18 });
                starBadge.style.left = '14px';
                starBadge.style.bottom = '1px';
                w.appendChild(starBadge);
                c.style.left = '0px';
                c.style.top = '0px';
                w.appendChild(c);
                if (on) {
                    const m = document.createElement('div');
                    m.style.cssText = `position:absolute;inset:0;background:rgba(0,0,0,.22) url('${uiTex('common_233.png')}') right 2px top 2px/40px no-repeat`;
                    w.appendChild(m);
                }
                w.title = `${h.displayName} • Lv.${h.level} • ${h.stars}★`;
                w.onclick = (ev) => {
                    ev.stopPropagation();
                    selectedSlotForSwap = null;
                    const idx = slots.indexOf(h.id);
                    if (idx >= 0) {
                        slots[idx] = null;
                        draw();
                        return;
                    }
                    const free = slots.indexOf(null);
                    if (free < 0) {
                        showToast('Đội hình đã đủ 5 tướng — chạm tướng trên sân để rút bớt.', true);
                        return;
                    }
                    slots[free] = h.id;
                    draw();
                };
                list.appendChild(w);
            });
    }

    Object.entries(RACE_BTN).forEach(([btn, race]) => {
        ui.click(btn, () => {
            filter = race;
            drawList();
        });
    });

    ui.click('Button_formation', () => {
        openPatternPicker(pattern.code, playerLevel, (chosen) => {
            pattern = chosen;
            selectedSlotForSwap = null;
            draw();
        });
    });

    ui.click('Button_battle', () => {
        const best = [...ownedHeroes]
            .sort((a, b) => (b.stars - a.stars) || (b.level - a.level) || ((b.quality || 0) - (a.quality || 0)))
            .slice(0, 5);
        // Đỡ đòn (HeroType == 3) ưu tiên đứng cột hàng trước (col == 0)
        const order = pattern.activeCells.map((c, i) => ({ i, col: Math.floor(c / 3) })).sort((a, b) => a.col - b.col);
        const tanks = best.filter(h => Number(h.type) === 3);
        const rest = best.filter(h => Number(h.type) !== 3);
        const queue = [...tanks, ...rest];
        slots.fill(null);
        selectedSlotForSwap = null;
        order.forEach(({ i }, k) => { slots[i] = queue[k] ? queue[k].id : null; });
        draw();
    });

    ui.click('Button_challenge', () => withActionLock(async () => {
        if (!slots.some(Boolean)) {
            showToast('Đội hình phải có ít nhất 1 tướng.', true);
            return;
        }
        try {
            await GameApi.updateOriginalHeroFormation({
                pattern: pattern.code,
                slots: slots.map((id, i) => ({ slotIndex: i, originalHeroInstanceId: id })),
            });
            await refreshState();
            close();
            if (typeof opts.onBattle === 'function') {
                // Không giữ action lock trong suốt trận; fightDungeon tự quản lý khóa Phó Bản.
                void opts.onBattle();
                return;
            }
            showToast('Đã lưu đội hình tướng gốc!');
            if (typeof opts.onSaved === 'function') await opts.onSaved();
        } catch (e) {
            showToast(e.message || 'Không lưu được đội hình', true);
        }
    }));

    function close() {
        if (stage) stage.dispose();
        ui.close();
    }

    draw();
    return ui;
}
