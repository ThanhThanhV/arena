// Classic — màn trận đánh gốc (UIFight) phát lại BattleReport của backend bằng Spine 3.5 tướng gốc.
// Bố cục ô đứng: Panel_hero_1..18 của UIFight.csb (1–9 phe mình, 10–18 phe địch; 1–3 hàng đầu, trên → dưới).
// Thời điểm trúng đòn: sự kiện Spine "faqi_*" / "chufa_*" trong động tác (như Hero.lua gốc), không có thì 50%.
/* global spine */

import { mountHvbvScreen } from '../engine/csb-ui.js';
import { modelFor } from '../core/hero-map.js';
import { packIcon } from '../engine/icon-pack.js';

const GAME = '/classic-game/res/sanim/';
const W = 720;
const H = 1280;
// Toạ độ chân (Image_hero_line_k) theo UIFight.csb gốc — dùng khi chưa có bố cục trong gói
const SLOT_FEET = {
    1: [258, 712], 2: [258, 581], 3: [258, 436], 4: [156, 712], 5: [156, 581], 6: [156, 436], 7: [55, 712], 8: [55, 581], 9: [55, 436],
    10: [462, 712], 11: [462, 581], 12: [462, 436], 13: [565, 712], 14: [565, 581], 15: [565, 436], 16: [667, 712], 17: [667, 581], 18: [667, 436],
};
const HERO_HEIGHT = 150;   // chiều cao tướng (đơn vị thiết kế) khi đứng
const ACTION_ANIM = { BASIC_ATTACK: 'att', ACTIVE_SKILL: 'skill', ULTIMATE: 'ultimateskill' };

const CSS = `
.cb-root{position:absolute;inset:0;z-index:30;background:#000}
.cb-hud-hp{position:absolute;width:86px;height:9px;margin-left:-43px;background:rgba(0,0,0,.65);border:1px solid #000;border-radius:3px;overflow:hidden;pointer-events:none}
.cb-hud-hp i{position:absolute;left:0;top:0;bottom:0;background:linear-gradient(#7dff6a,#2fae1e);transition:width .25s}
.cb-hud-hp.enemy i{background:linear-gradient(#ff7a6a,#c3261c)}
.cb-hud-hp b{position:absolute;left:0;top:0;bottom:0;background:rgba(255,255,255,.55);transition:width .6s .15s}
.cb-name{position:absolute;width:100px;margin-left:-50px;overflow:hidden;text-overflow:ellipsis;text-align:center;font:700 13px system-ui;color:#fff;text-shadow:0 0 3px #000,0 0 3px #000;pointer-events:none;white-space:nowrap}
.cb-num{position:absolute;width:200px;margin-left:-100px;text-align:center;font:900 34px system-ui;pointer-events:none;
  text-shadow:0 0 3px #000,0 0 4px #000,2px 2px 0 #000;animation:cbUp 1s ease-out forwards}
.cb-num.dmg{color:#ffe14a}.cb-num.crit{color:#ff5b3a;font-size:44px}.cb-num.heal{color:#6dff6d}.cb-num.info{color:#9fe0ff;font-size:24px}
@keyframes cbUp{0%{transform:translateY(0) scale(.6);opacity:0}15%{transform:translateY(-10px) scale(1.15);opacity:1}100%{transform:translateY(-70px) scale(1);opacity:0}}
.cb-banner{position:absolute;left:0;right:0;text-align:center;font:900 52px system-ui;color:#ffe873;text-shadow:0 0 6px #000,3px 3px 0 #7a3a00;pointer-events:none;animation:cbBan 1.1s ease-out forwards}
@keyframes cbBan{0%{transform:scale(2);opacity:0}20%{transform:scale(1);opacity:1}80%{opacity:1}100%{opacity:0}}
.cb-result{position:absolute;inset:0;display:grid;place-items:center;background:rgba(0,0,0,.55);z-index:40}
.cb-result div{font:900 76px system-ui;color:#ffe873;text-shadow:0 0 8px #000,4px 4px 0 #7a3a00;text-align:center}
.cb-result small{display:block;font:700 22px system-ui;color:#fff;margin-top:14px}
.cb-result.lose div{color:#b9c4ff;text-shadow:0 0 8px #000,4px 4px 0 #1a2260}
.cb-end{position:absolute;inset:0;z-index:40;background:rgba(0,0,0,.6);animation:cbFade .3s}
.cb-mvp{position:absolute;inset:0;background-size:100% 100%}
.cb-rew{position:absolute;left:60px;right:60px;bottom:470px;display:flex;flex-wrap:wrap;justify-content:center;gap:18px;font:700 22px system-ui;color:#fff;text-shadow:0 0 3px #000}
.cb-rew span{display:inline-flex;align-items:center;gap:6px}
@keyframes cbFade{from{opacity:0}to{opacity:1}}`;

function ensureCss() {
    if (document.getElementById('cb-css')) return;
    const st = document.createElement('style');
    st.id = 'cb-css';
    st.textContent = CSS;
    document.head.appendChild(st);
}

const sleep = (ms) => new Promise(r => setTimeout(r, ms));

// ------------------------------------------------------------------ Spine

/** Bộ nạp attachment bỏ qua vùng ảnh không có trong atlas (một số mẫu gốc tham chiếu hiệu ứng ở atlas khác). */
function tolerantLoader(atlas) {
    const loader = new spine.AtlasAttachmentLoader(atlas);
    const region = loader.newRegionAttachment.bind(loader);
    const mesh = loader.newMeshAttachment.bind(loader);
    loader.newRegionAttachment = (skin, name, path) => (atlas.findRegion(path) ? region(skin, name, path) : null);
    loader.newMeshAttachment = (skin, name, path) => (atlas.findRegion(path) ? mesh(skin, name, path) : null);
    return loader;
}
class SpineStage {
    constructor(canvas) {
        this.canvas = canvas;
        const gl = canvas.getContext('webgl', { alpha: true, premultipliedAlpha: false });
        if (!gl || typeof spine === 'undefined') throw new Error('WebGL / runtime Spine không khả dụng');
        this.gl = gl;
        this.shader = spine.webgl.Shader.newColoredTextured(gl);
        this.batcher = new spine.webgl.PolygonBatcher(gl);
        this.renderer = new spine.webgl.SkeletonRenderer(gl);
        this.renderer.premultipliedAlpha = false; // texture gốc không nhân sẵn alpha
        this.mvp = new spine.webgl.Matrix4();
        this.mvp.ortho2d(0, 0, W, H);
        this.assets = new spine.webgl.AssetManager(gl);
        this.dataCache = new Map();
        this.actors = [];
        this.speed = 1;
        this.running = true;
        this.last = performance.now();
        requestAnimationFrame((t) => this.frame(t));
    }

    async loadData(model) {
        if (this.dataCache.has(model)) return this.dataCache.get(model);
        const p = new Promise((resolve, reject) => {
            const base = GAME + model;
            this.assets.loadText(base + '.json');
            this.assets.loadText(base + '.atlas');
            const t0 = performance.now();
            const step = () => {
                if (this.assets.hasErrors()) { reject(new Error('Không tải được ' + model)); return; }
                const json = this.assets.get(base + '.json');
                const atlasText = this.assets.get(base + '.atlas');
                if (json === undefined || atlasText === undefined) {
                    if (performance.now() - t0 > 20000) { reject(new Error('Hết thời gian tải ' + model)); return; }
                    requestAnimationFrame(step);
                    return;
                }
                const pages = atlasText.split(/\r?\n/).map(s => s.trim()).filter(s => /\.png$/i.test(s));
                pages.forEach(pg => { if (this.assets.get(GAME + pg) === undefined) this.assets.loadTexture(GAME + pg); });
                const waitPages = () => {
                    if (this.assets.hasErrors()) { reject(new Error('Không tải được ảnh ' + model)); return; }
                    if (!pages.every(pg => this.assets.get(GAME + pg) !== undefined)) { requestAnimationFrame(waitPages); return; }
                    const atlas = new spine.TextureAtlas(atlasText, (path) => this.assets.get(GAME + path));
                    const sj = new spine.SkeletonJson(tolerantLoader(atlas));
                    resolve(sj.readSkeletonData(json));
                };
                waitPages();
            };
            step();
        });
        this.dataCache.set(model, p);
        return p;
    }

    addActor(data, x, y, flip) {
        const sk = new spine.Skeleton(data);
        const st = new spine.AnimationState(new spine.AnimationStateData(data));
        st.data.defaultMix = 0.12;
        // chuẩn hoá chiều cao theo dáng đứng
        st.setAnimation(0, data.findAnimation('holdon') ? 'holdon' : data.animations[0].name, true);
        st.apply(sk);
        sk.updateWorldTransform();
        const off = new spine.Vector2();
        const size = new spine.Vector2();
        sk.getBounds(off, size);
        const scale = size.y > 0 ? Math.min(1.2, HERO_HEIGHT / size.y) : 0.6;
        const a = { sk, st, data, x, y, homeX: x, homeY: y, scale, flip, alpha: 1, dead: false };
        this.actors.push(a);
        return a;
    }

    frame(now) {
        if (!this.running) return;
        const dt = Math.min(0.1, (now - this.last) / 1000) * this.speed;
        this.last = now;
        const gl = this.gl;
        const c = this.canvas;
        gl.viewport(0, 0, c.width, c.height);
        gl.clearColor(0, 0, 0, 0);
        gl.clear(gl.COLOR_BUFFER_BIT);
        this.shader.bind();
        this.shader.setUniformi(spine.webgl.Shader.SAMPLER, 0);
        this.shader.setUniform4x4f(spine.webgl.Shader.MVP_MATRIX, this.mvp.values);
        this.batcher.begin(this.shader);
        // hàng trên vẽ trước (đứng sau)
        [...this.actors].sort((p, q) => q.y - p.y).forEach(a => {
            if (a.alpha <= 0) return;
            a.st.update(dt);
            a.st.apply(a.sk);
            a.sk.x = a.x;
            a.sk.y = a.y;
            a.sk.flipX = a.flip;
            a.sk.getRootBone().scaleX = a.scale;
            a.sk.getRootBone().scaleY = a.scale;
            a.sk.color.a = a.alpha;
            a.sk.updateWorldTransform();
            this.renderer.draw(this.batcher, a.sk);
        });
        this.batcher.end();
        this.shader.unbind();
        requestAnimationFrame((t) => this.frame(t));
    }

    dispose() {
        this.running = false;
        try { this.assets.dispose(); } catch { /* bỏ qua */ }
    }
}

// ------------------------------------------------------------------ phát lại trận
function animDuration(data, name) {
    const a = data.findAnimation(name);
    return a ? a.duration : 0;
}

/** Thời điểm trúng đòn trong động tác: sự kiện faqi_ / chufa_ đầu tiên (Spine gốc), không có thì giữa động tác. */
function hitTime(data, name) {
    const a = data.findAnimation(name);
    if (!a) return 0.3;
    for (const tl of a.timelines) {
        if (tl instanceof spine.EventTimeline) {
            for (let i = 0; i < tl.events.length; i++) {
                const ev = tl.events[i];
                if (/^(faqi|chufa)/.test(ev.data.name)) return tl.frames[i];
            }
        }
    }
    return a.duration * 0.5;
}

/**
 * Mở màn trận đánh và phát lại báo cáo trận.
 * @param {object} report BattleReportDto
 * @param {{host: HTMLElement, title?: string, onClose?: Function}} opts
 */
export async function playBattle(report, opts) {
    ensureCss();
    const root = document.createElement('div');
    root.className = 'cb-root';
    opts.host.appendChild(root);

    let ui = null;
    try {
        ui = await mountHvbvScreen('UIFight', root);
    } catch {
        ui = null; // chưa có bố cục trong gói: vẫn đánh trên nền tối
    }
    // lớp gốc thiết kế 720×1280 của bố cục (toạ độ Cocos: gốc dưới-trái)
    const field = ui ? (ui.el('Panel_heros') || ui.root) : null;
    const layer = field || root;
    if (ui) {
        ['Panel_artifact_enemies_pets', 'Panel_artifact_my_pets', 'Panel_artifact_enemies', 'Panel_artifact_my',
            'Image_help_my', 'Image_help_other', 'Button_buff', 'Panel_skill_show', 'Panel_gift_time', 'Panel_hurt_all',
            'Panel_wave_times', 'Panel_adv_buff', 'Panel_reward_tips', 'Panel_adv_reward', 'Panel_fight_black',
            'Panel_duelcard', 'Panel_dueldisk', 'Panel_my_support_duel', 'Panel_enemy_support_duel'].forEach(n => ui.all(n).forEach(e => ui.hide(e)));
        ui.show('Image_outpost');
        ui.show('Button_fight_close');
        ui.text('Text_round_des', '/15');
        for (let k = 1; k <= 18; k++) ui.all(`Image_hero_line_${k}`).forEach(e => ui.hide(e));
        const t = ui.el('Text_outpost');
        if (t) ui.text(t, opts.title || report.stageTitle || 'Trận đánh');
    }

    // canvas Spine nằm trên nền bản đồ, dưới các nút
    const canvas = document.createElement('canvas');
    const dpr = Math.min(2, window.devicePixelRatio || 1);
    canvas.width = Math.round(W * dpr * 0.75);
    canvas.height = Math.round(H * dpr * 0.75);
    canvas.style.cssText = `position:absolute;left:0;bottom:0;width:${W}px;height:${H}px;pointer-events:none`;
    // chèn ngay sau nhánh chứa nền bản đồ: tướng đứng trên nền, dưới các nút
    let mapTop = ui && ui.el('Image_map');
    while (mapTop && mapTop.parentElement !== field) mapTop = mapTop.parentElement;
    if (field && mapTop) field.insertBefore(canvas, mapTop.nextSibling);
    else if (field) field.insertBefore(canvas, field.firstChild);
    else { canvas.style.cssText = 'position:absolute;inset:0;width:100%;height:100%;pointer-events:none'; layer.appendChild(canvas); }
    const overlay = document.createElement('div');
    overlay.style.cssText = field ? `position:absolute;left:0;bottom:0;width:${W}px;height:${H}px;pointer-events:none`
        : 'position:absolute;inset:0;pointer-events:none';
    layer.appendChild(overlay);
    // toạ độ thiết kế → CSS trong lớp phủ
    const k = field ? 1 : (root.clientHeight / H);
    const place = (el, x, y) => {
        if (field) { el.style.left = `${x}px`; el.style.bottom = `${y}px`; }
        else { el.style.left = `${x * k + (root.clientWidth - W * k) / 2}px`; el.style.bottom = `${y * k}px`; }
    };

    let stage;
    try {
        stage = new SpineStage(canvas);
    } catch (e) {
        root.remove();
        throw e;
    }

    let closed = false;
    let skip = false;
    const close = () => {
        if (closed) return;
        closed = true;
        stage.dispose();
        root.remove();
        if (typeof opts.onClose === 'function') opts.onClose();
    };
    if (ui) {
        ui.click('Button_fight_close', close);
        ui.click('Button_skip', () => { skip = true; });
        const ff = ui.el('Text_ff');
        ui.click('Button_ff', () => {
            stage.speed = stage.speed >= 2 ? 1 : 2;
            if (ff) ui.text(ff, stage.speed >= 2 ? '×1' : '×2');
        });
        if (ff) ui.text(ff, '×2');
        ['Text_skip', 'Text_buff'].forEach(n => { const e = ui.el(n); if (e) ui.text(e, n === 'Text_skip' ? 'Bỏ qua' : 'Xem'); });
        // thanh trên: tên hai bên + lực chiến (ước lượng từ chỉ số khi vào trận)
        const power = (side) => report.initialUnits.filter(u => u.playerSide === side)
            .reduce((a, u) => a + u.atk * 5 + u.def * 3 + Math.round(u.maxHp / 2), 0);
        ui.text('Text_myname', opts.playerName || 'Bạn');
        ui.text('Text_foename', opts.enemyName || report.stageTitle || 'Đối thủ');
        const fn = ui.all('Text_fight_num');
        if (fn[0]) ui.text(fn[0], String(power(true)));
        if (fn[1]) ui.text(fn[1], String(power(false)));
        ['Image_line_num_1', 'Image_line_num_2', 'Image_line_num_3', 'Image_line_num_4',
            'Image_line_other_1', 'Image_line_other_2', 'Image_line_other_3', 'Image_line_other_4'].forEach(n => ui.hide(n));
        const tc = ui.el('Text_fight_close');
        if (tc) ui.text(tc, 'Thoát');
    }

    // ------------------------------------------------ dựng đội hình
    const units = new Map();
    await Promise.all(report.initialUnits.map(async (u) => {
        const kSlot = (u.playerSide ? 1 : 10) + Math.max(0, Math.min(8, u.slotIndex));
        const [x, y] = SLOT_FEET[kSlot];
        let data = null;
        let model = modelFor(u.templateCode, u.role);
        try {
            data = await stage.loadData(model);
        } catch {
            model = null;
        }
        const unit = { ...u, hp: u.currentHp, max: Math.max(1, u.maxHp), model, x, y };
        if (data) unit.actor = stage.addActor(data, x, y, !u.playerSide);
        const name = document.createElement('div');
        name.className = 'cb-name';
        name.textContent = u.name;
        place(name, x, y + HERO_HEIGHT + 22);
        const hp = document.createElement('div');
        hp.className = 'cb-hud-hp' + (u.playerSide ? '' : ' enemy');
        hp.innerHTML = '<b></b><i></i>';
        place(hp, x, y + HERO_HEIGHT + 8);
        overlay.append(name, hp);
        unit.hpEl = hp;
        unit.nameEl = name;
        units.set(u.unitId, unit);
        setHp(unit, unit.hp);
    }));

    function setHp(unit, hp) {
        unit.hp = Math.max(0, hp);
        const pct = `${Math.max(0, Math.min(100, (unit.hp / unit.max) * 100))}%`;
        unit.hpEl.querySelector('i').style.width = pct;
        unit.hpEl.querySelector('b').style.width = pct;
    }

    function floatNum(unit, text, cls) {
        if (skip || !unit) return;
        const el = document.createElement('div');
        el.className = `cb-num ${cls}`;
        el.textContent = text;
        place(el, unit.x + (Math.random() * 30 - 15), unit.y + HERO_HEIGHT * 0.6);
        overlay.appendChild(el);
        setTimeout(() => el.remove(), 1100);
    }

    function banner(text) {
        if (skip) return;
        const el = document.createElement('div');
        el.className = 'cb-banner';
        el.textContent = text;
        if (field) { el.style.bottom = '860px'; el.style.width = `${W}px`; } else { el.style.top = '30%'; }
        overlay.appendChild(el);
        setTimeout(() => el.remove(), 1200);
    }

    const wait = (sec) => (skip || closed ? Promise.resolve() : sleep((sec * 1000) / stage.speed));

    function play(unit, anim, loopAfter = true) {
        const a = unit?.actor;
        if (!a || a.dead || !a.data.findAnimation(anim)) return 0;
        a.st.setAnimation(0, anim, false);
        if (loopAfter) a.st.addAnimation(0, 'holdon', true, 0);
        return animDuration(a.data, anim);
    }

    async function moveTo(unit, x, y, sec) {
        const a = unit?.actor;
        if (!a) return;
        const sx = a.x;
        const sy = a.y;
        const steps = Math.max(1, Math.round((sec * 60) / stage.speed));
        for (let i = 1; i <= steps && !skip && !closed; i++) {
            const t = i / steps;
            a.x = sx + (x - sx) * t;
            a.y = sy + (y - sy) * t;
            await sleep(1000 / 60);
        }
        a.x = x;
        a.y = y;
    }

    const dealt = new Map();
    function applyResult(ev) {
        const t = units.get(ev.targetUnitId);
        if (!t) return;
        if (ev.type !== 'HEAL' && ev.amount > 0 && ev.actorUnitId) dealt.set(ev.actorUnitId, (dealt.get(ev.actorUnitId) || 0) + ev.amount);
        if (ev.type === 'HEAL') {
            setHp(t, ev.targetHpAfter);
            floatNum(t, `+${ev.amount}`, 'heal');
            return;
        }
        if (ev.amount > 0) {
            floatNum(t, `-${ev.amount}`, ev.crit ? 'crit' : 'dmg');
            if (t.actor && !t.actor.dead && ev.targetHpAfter > 0) play(t, 'behit');
        } else if (ev.skillName && ev.type !== 'BUFF') {
            floatNum(t, ev.skillName, 'info');
        }
        if (typeof ev.targetHpAfter === 'number') setHp(t, ev.targetHpAfter);
    }

    async function die(unit) {
        if (!unit || unit.actor?.dead) return;
        setHp(unit, 0);
        const d = play(unit, 'death', false);
        if (unit.actor) unit.actor.dead = true;
        await wait(Math.min(1.2, d || 0.6));
        if (unit.actor) {
            for (let i = 10; i >= 0; i--) { unit.actor.alpha = i / 10; await sleep(skip ? 0 : 25); }
        }
        unit.hpEl.style.display = 'none';
        unit.nameEl.style.display = 'none';
    }

    // ------------------------------------------------ vòng phát
    const evs = report.events || [];
    for (let i = 0; i < evs.length && !closed; i++) {
        const ev = evs[i];
        if (ev.type === 'ROUND_START') {
            banner(`Hiệp ${ev.round}`);
            if (ui) ui.text('Text_round_num', String(ev.round));
            await wait(0.6);
            continue;
        }
        if (ev.type === 'BATTLE_END') break;
        if (ev.type === 'DEATH') {
            await die(units.get(ev.targetUnitId));
            continue;
        }
        const anim = ACTION_ANIM[ev.type];
        if (anim) {
            // gom các sự kiện cùng một lần ra đòn (cùng người, cùng loại) + các cái chết xen giữa
            const group = [ev];
            while (i + 1 < evs.length) {
                const n = evs[i + 1];
                if ((n.type === ev.type && n.actorUnitId === ev.actorUnitId) || n.type === 'DEATH') { group.push(n); i++; } else break;
            }
            const actor = units.get(ev.actorUnitId);
            const target = units.get(ev.targetUnitId);
            const useAnim = actor?.actor?.data.findAnimation(anim) ? anim : 'att';
            if (ev.type === 'ULTIMATE') banner(ev.skillName || 'Tuyệt Kỹ');
            // đánh thường: lướt tới trước mục tiêu như Hero.lua gốc, đánh xong quay về
            const melee = ev.type === 'BASIC_ATTACK' && actor?.actor && target;
            if (melee) await moveTo(actor, target.x + (actor.playerSide ? -95 : 95), target.y, 0.15);
            const dur = play(actor, useAnim) || 0.6;
            const ht = actor?.actor ? hitTime(actor.actor.data, useAnim) : 0.3;
            await wait(ht);
            const deaths = [];
            group.forEach(g => (g.type === 'DEATH' ? deaths.push(g) : applyResult(g)));
            await wait(Math.max(0.15, dur - ht));
            if (melee) await moveTo(actor, actor.actor.homeX, actor.actor.homeY, 0.15);
            for (const d of deaths) await die(units.get(d.targetUnitId));
            continue;
        }
        // hồi máu / buff / bị động / sát thương theo lượt / choáng / thần khí...
        applyResult(ev);
        await wait(ev.type === 'DOT_TICK' || ev.type === 'PASSIVE_TRIGGER' ? 0.35 : 0.25);
    }

    if (closed) return;
    // kết quả: tướng thắng múa, rồi UIWin / UILose gốc
    units.forEach(u => { if (u.actor && !u.actor.dead && u.playerSide === report.victory) play(u, 'win', true); });
    skip = false;
    await sleep(900);
    if (closed) return;
    await showResult();

    async function showResult() {
        const end = document.createElement('div');
        end.className = 'cb-end';
        root.appendChild(end);
        let r = null;
        try {
            r = await mountHvbvScreen(report.victory ? 'UIWin' : 'UILose', end);
        } catch {
            r = null;
        }
        if (!r) { // chưa có bố cục: màn chữ đơn giản
            end.innerHTML = `<div class="cb-result${report.victory ? '' : ' lose'}"><div>${report.victory ? 'THẮNG' : 'THUA'}`
                + `<small>${report.totalRounds} hiệp • chạm để thoát</small></div></div>`;
            end.onclick = close;
            return;
        }
        r.hide('Panel_goods');
        r.hide('Button_data');
        r.hide('Text_close_time');
        r.text('Text_fight_fun', `Trận: ${report.stageTitle || ''} • ${report.totalRounds} hiệp`);
        r.text('Text_sure', 'Xác nhận');
        r.click('Button_sure', close);
        if (report.victory) {
            r.hide('Text_fightend');
            r.hide('Text_next_limit');
            r.hide('Panel_exp');
            r.text('Text_des', 'Phần thưởng');
            r.text('Text_next', 'Đánh lại');
            r.click('Button_next', () => replay());
            // MVP: tướng phe mình gây nhiều sát thương nhất
            const mine = [...units.values()].filter(u => u.playerSide);
            const total = mine.reduce((a, u) => a + (dealt.get(u.unitId) || 0), 0) || 1;
            const mvp = mine.sort((p, q) => (dealt.get(q.unitId) || 0) - (dealt.get(p.unitId) || 0))[0];
            if (mvp) {
                const dmg = dealt.get(mvp.unitId) || 0;
                r.text('Text_hero_mvp', mvp.name);
                r.text('Text_mvp_des', 'Tổng sát thương');
                r.text('Text_mvp_fight_num', `${dmg.toLocaleString('vi-VN')} (${Math.round((dmg * 100) / total)}%)`);
                const art = r.el('Image_hero_mvp');
                if (art && mvp.model) {
                    art.style.backgroundImage = `url('/classic-game/res/icon/HeroMvp/heromvp_${mvp.model.replace('sanim_', '')}.png')`;
                }
            }
            const rw = report.rewards || {};
            const parts = [['cur:GOLD', rw.gold], ['cur:EXP', rw.heroExp], ['cur:STONES', rw.breakthroughStones],
                ['cur:GEMS', rw.gems], ['cur:TICKET', rw.summonTickets]].filter(([, v]) => v > 0);
            const box = document.createElement('div');
            box.className = 'cb-rew';
            box.innerHTML = parts.length
                ? parts.map(([k, v]) => `<span>${packIcon(k, 44) || ''}${Number(v).toLocaleString('vi-VN')}</span>`).join('')
                : '<span style="opacity:.7">Trận thử — không có phần thưởng</span>';
            const holder = r.el('Panel_action1') || r.root;
            holder.appendChild(box);
        } else {
            r.text('Text_des_1', 'Thất bại, đừng nản lòng!');
            r.text('Text_des_2', 'Có thể tăng sức mạnh bằng các cách sau');
            ['Triệu hồi', 'Bồi dưỡng', 'Trang bị', 'Thần khí'].forEach((t, i) => {
                const b = r.el(`Button_fun_${i + 1}`);
                const tx = b && b.querySelector('[data-n="Text_btn"]');
                if (tx) r.text(tx, t);
                if (b) r.click(b, close);
            });
            r.hide('Button_back');
            r.hide('Panel_challage');
            r.text('Text_again', 'Đánh lại');
            r.click('Button_again', () => replay());
            const mine = report.initialUnits.filter(u => u.playerSide);
            const maxHp = mine.reduce((a, u) => a + u.maxHp, 0) || 1;
            const left = [...units.values()].filter(u => u.playerSide).reduce((a, u) => a + u.hp, 0);
            r.text('Text_hp_des', 'Máu còn lại của tướng ra trận: ');
            r.text('Text_hp', `${Math.round((left * 100) / maxHp)}%`);
        }
    }

    function replay() {
        const again = opts.onReplay;
        const host = opts.host;
        closed = true;
        stage.dispose();
        root.remove();
        if (typeof again === 'function') again();
        else playBattle(report, { ...opts, host });
    }
}
