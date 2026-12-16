// Classic — Bày trận gốc (UILine): sân 9 ô phe mình (Spine tướng gốc), trận hình (6 kiểu của backend),
// danh sách tướng phía dưới lọc theo hệ, Tự xếp, Lưu → PUT /api/formation.
/* global spine */

import { itemCell, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { SpineStage } from '../engine/spine-stage.js';
import { GameApi } from '../core/api.js';
import { refreshState, showToast, state, withActionLock } from '../core/state.js';
import { heroHeadUrl } from './heroes.js';

const W = 720;
const H = 1280;
// chân tướng theo Panel_hero_1..9 của UILine.csb: ô lưới c (0..8) → Panel_hero_(c+1); cột = c/3 (0 trước), làn = c%3 (0 trên)
const CELL_FEET = [[257, 712], [257, 583], [257, 436], [155, 712], [155, 583], [155, 436], [54, 712], [54, 583], [54, 436]];
const RARITY_QUALITY = { R: 2, SR: 3, SSR: 4, UR: 5 };
const RACE_BTN = { Button_type_1: 1, Button_type_2: 2, Button_type_3: 3, Button_type_4: 4, Button_type_5: 5, Button_type_6: 6 };
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');

/**
 * Mở Bày trận.
 * @param {{onSaved?:Function}} opts
 */
export async function openLine(opts = {}) {
    await refreshState();
    const [collection, savedFormation] = await Promise.all([
        GameApi.getOriginalHeroCollection(), GameApi.getOriginalHeroFormation()
    ]);
    const ownedHeroes = (collection.heroes || []).filter(entry => entry.owned && entry.source?.playable !== false)
        .flatMap(entry => (entry.instances || []).map(instance => ({
            ...entry.source,
            id: Number(instance.instanceId ?? instance.id),
            originalHeroId: Number(entry.originalHeroId),
            stars: Number(entry.source.initialStar || 1),
            level: 1,
            faction: Number(entry.source.race || 0),
            stats: { combatPower: 0 },
        })))
        .filter(hero => Number.isSafeInteger(hero.id) && hero.id > 0);
    const ui = await openHvbvScreen('UILine', { touchClose: false });
    const patterns = state.data?.formationPatterns || [];
    let pattern = patterns.find(p => p.code === savedFormation.pattern)
        || patterns.find(p => p.code === state.data?.profile?.formationPattern) || patterns[0];
    // slot i (0..4) → originalHeroInstanceId; tuyệt đối không dùng ID prototype.
    const slots = [null, null, null, null, null];
    (savedFormation.slots || []).forEach(s => {
        if (s.slotIndex >= 0 && s.slotIndex < 5) slots[s.slotIndex] = s.originalHeroInstanceId || null;
    });
    let filter = null;
    const heroes = () => ownedHeroes;
    const byId = (id) => heroes().find(h => h.id === id);

    ['Panel_my_support_duel', 'Panel_enemy_support_duel', 'Panel_dueldisk', 'Panel_duelcard', 'Panel_fight_btn', 'Panel_sort',
        'Panel_change', 'Panel_skill_show', 'Panel_artifact_my', 'Panel_artifact_enemies', 'Panel_artifact_my_pets', 'Panel_artifact_enemies_pets',
        'Panel_help_other_effect', 'Panel_help_other_hero', 'Panel_help_me_effect', 'Panel_help_me_hero', 'Button_help_tips', 'Panel_help_activie',
        'Image_three_way', 'Button_type_7', 'Image_round', 'Image_vs', 'Image_foeline', 'Image_player_bg_2', 'Image_center_formation',
        'Panel_wave_times', 'Panel_adv_reward', 'Panel_reward_tips', 'Panel_adv_buff', 'Panel_hero_item', 'Image_fight_num',
        'Panel_message', 'Panel_show', 'Button_update', 'Button_update_2']
        .forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    for (let k = 10; k <= 18; k++) ui.all(`Image_hero_line_${k}`).forEach(e => ui.hide(e));
    const line = ui.el('Panel_line');
    if (line) { line.style.bottom = '0px'; line.style.opacity = '1'; }
    ui.text('Text_challenge', 'Lưu');
    ui.text('Text_battle', 'Tự xếp');
    ui.show('Button_formation');
    ui.all('Button_back').forEach(b => ui.click(b, () => close()));

    // ------------------------------------------------ sân: Spine + vùng chạm
    const field = ui.el('Panel_heros');
    // bảng chọn tướng chiếm phần dưới → đẩy sân lên như bản gốc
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
    const taps = CELL_FEET.map(([x, y], cell) => {
        const t = document.createElement('div');
        t.className = 'hvu';
        t.style.cssText = `left:${x - 55}px;bottom:${y - 20}px;width:110px;height:180px;pointer-events:auto;cursor:pointer`;
        t.onclick = (ev) => {
            ev.stopPropagation();
            const i = pattern.activeCells.indexOf(cell);
            if (i < 0) return;
            if (slots[i]) { slots[i] = null; draw(); }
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
                stage.addActor(data, x, y, false);
            } catch { /* thiếu mẫu */ }
        }));
    }

    function draw() {
        // ô hoạt động theo trận hình
        for (let c = 0; c < 9; c++) {
            const on = pattern.activeCells.includes(c);
            ui.all(`Image_hero_line_${c + 1}`).forEach(e => { ui.show(e, on); e.style.filter = on ? '' : 'grayscale(1)'; });
            taps[c].style.display = on ? '' : 'none';
            const i = pattern.activeCells.indexOf(c);
            taps[c].title = i >= 0 && slots[i] ? `${byId(slots[i])?.name || ''} — chạm để rút khỏi đội` : '';
        }
        ui.text('Text_formation', pattern.displayName);
        const team = slots.filter(Boolean).map(byId).filter(Boolean);
        info.innerHTML = `Trận hình <span style="color:#ffe873">${pattern.displayName} (${pattern.shapeCode})</span> • Tướng gốc sở hữu <span style="color:#ffe873">${heroes().length}</span>`
            + `<div style="font:600 18px system-ui;margin-top:6px;color:#d8e6ff">${pattern.description}</div>`;
        ui.text('Text_des10', `Đã chọn ${team.length}/5 • chạm tướng để thêm/rút`);
        drawList();
        drawField();
    }

    function drawList() {
        const list = ui.el('ListView_hero');
        if (!list) return;
        list.style.width = '640px';
        list.style.gap = '10px';
        list.style.padding = '6px';
        list.innerHTML = '';
        Object.entries(RACE_BTN).forEach(([btn, fac]) => {
            const b = ui.el(btn);
            if (b) b.style.filter = filter && filter !== fac ? 'grayscale(1) brightness(.7)' : '';
            const sel = b && b.querySelector('[data-n="Image_select"]');
            if (sel) sel.classList.toggle('hvu-hide', filter !== fac);
        });
        [...heroes()].filter(h => !filter || h.race === filter)
            .sort((a, b) => (b.quality || 0) - (a.quality || 0) || a.originalHeroId - b.originalHeroId)
            .forEach(h => {
                const w = document.createElement('div');
                w.className = 'hvu';
                w.style.cssText = 'position:relative;width:110px;height:110px;pointer-events:auto;cursor:pointer';
                const on = slots.includes(h.id);
                const c = itemCell({ icon: heroHeadUrl(h), quality: h.quality >= 16 ? 4 : h.quality >= 12 ? 3 : 2, lv: h.level, count: `${h.stars}★` });
                c.style.left = '0px'; c.style.top = '0px';
                w.appendChild(c);
                if (on) {
                    const m = document.createElement('div');
                    m.style.cssText = `position:absolute;inset:0;background:rgba(0,0,0,.2) url('${uiTex('common_233.png')}') right 2px top 2px/40px no-repeat`;
                    w.appendChild(m);
                }
                w.title = `${h.name} • ID gốc ${h.originalHeroId}`;
                w.onclick = (ev) => {
                    ev.stopPropagation();
                    const i = slots.indexOf(h.id);
                    if (i >= 0) { slots[i] = null; draw(); return; }
                    const free = slots.indexOf(null);
                    if (free < 0) { showToast('Đội hình đã đủ 5 tướng — chạm tướng trên sân để rút.', true); return; }
                    slots[free] = h.id;
                    draw();
                };
                list.appendChild(w);
            });
    }

    Object.entries(RACE_BTN).forEach(([btn, fac]) => ui.click(btn, () => { filter = filter === fac ? null : fac; drawList(); }));
    ui.click('Button_formation', () => {
        const i = patterns.indexOf(pattern);
        pattern = patterns[(i + 1) % patterns.length];
        draw();
    });
    ui.click('Button_battle', () => {
        const best = [...heroes()].sort((a, b) => (b.quality || 0) - (a.quality || 0)).slice(0, 5);
        // đỡ đòn (TANK) đứng hàng trước: xếp tank lên các ô cột 0 trước
        const order = pattern.activeCells.map((c, i) => ({ i, col: Math.floor(c / 3) })).sort((a, b) => a.col - b.col);
        const tanks = best.filter(h => h.role === 'TANK');
        const rest = best.filter(h => h.role !== 'TANK');
        const queue = [...tanks, ...rest];
        slots.fill(null);
        order.forEach(({ i }, k) => { slots[i] = queue[k] ? queue[k].id : null; });
        draw();
    });
    ui.click('Button_challenge', () => withActionLock(async () => {
        if (!slots.some(Boolean)) { showToast('Đội hình phải có ít nhất 1 tướng.', true); return; }
        try {
            await GameApi.updateOriginalHeroFormation({ pattern: pattern.code, slots: slots.map((id, i) => ({ slotIndex: i, originalHeroInstanceId: id })) });
            await refreshState();
            showToast('Đã lưu đội hình tướng gốc');
            close();
            if (typeof opts.onSaved === 'function') opts.onSaved();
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

