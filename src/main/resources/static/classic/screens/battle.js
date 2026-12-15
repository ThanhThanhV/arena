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
const HERO_SCALE = 0.3;    // tỉ lệ tướng & hiệu ứng như Hero.lua gốc (heroScale = 0.3)
const FX_DIR = '/classic-game/res/seffect/';
const MVP_DIR = '/classic-game/res/icon/HeroMvp/';
// Mốc đội hình của UIFight gốc (Panel_enemy_center_1/2, Panel_center) — y đã trừ nửa ô (50) như Hero.lua
const CENTER_L = [150, 583];
const CENTER_R = [560, 583];
const CENTER_MID = [355, 583];
const ACTION_ANIM = { BASIC_ATTACK: 'att', ACTIVE_SKILL: 'skill', ULTIMATE: 'ultimateskill' };
const ACTION_PERF = { BASIC_ATTACK: 'att', ACTIVE_SKILL: 'skill', ULTIMATE: 'ult' };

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
@keyframes cbFade{from{opacity:0}to{opacity:1}}
.cb-cut{position:absolute;left:0;right:0;top:24%;height:34%;z-index:35;pointer-events:none;overflow:hidden;
  background:linear-gradient(90deg,rgba(0,0,0,0),rgba(20,10,40,.85) 20%,rgba(20,10,40,.85) 80%,rgba(0,0,0,0));animation:cbCutBg .9s ease-out forwards}
.cb-cut i{position:absolute;left:0;top:-18%;width:72%;height:136%;background:center/contain no-repeat;animation:cbCutL .9s ease-out forwards}
.cb-cut.enemy i{left:auto;right:0;animation-name:cbCutR;transform:scaleX(-1)}
.cb-cut b{position:absolute;right:6%;bottom:12%;max-width:60%;text-align:right;font:900 clamp(20px,6vw,40px) system-ui;color:#ffe873;text-shadow:0 0 6px #000,3px 3px 0 #7a3a00;animation:cbCutT .9s ease-out forwards}
.cb-cut.enemy b{right:auto;left:6%;text-align:left}
@keyframes cbCutBg{0%{opacity:0;transform:scaleY(.2)}15%{opacity:1;transform:scaleY(1)}85%{opacity:1}100%{opacity:0}}
@keyframes cbCutL{0%{translate:-120% 0}25%{translate:0 0}80%{translate:6% 0}100%{translate:40% 0;opacity:0}}
@keyframes cbCutR{0%{translate:120% 0}25%{translate:0 0}80%{translate:-6% 0}100%{translate:-40% 0;opacity:0}}
@keyframes cbCutT{0%{opacity:0;translate:0 30px}30%{opacity:1;translate:0 0}85%{opacity:1}100%{opacity:0}}`;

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

    /** Nạp SkeletonData của dir+model (.json/.atlas/.png) — dùng cho cả tướng (sanim) và hiệu ứng (seffect). */
    async loadData(model, dir = GAME) {
        const key = dir + model;
        if (this.dataCache.has(key)) return this.dataCache.get(key);
        const p = new Promise((resolve, reject) => {
            const base = key;
            this.assets.loadText(base + '.json');
            this.assets.loadText(base + '.atlas');
            const t0 = performance.now();
            const failed = (path) => { const e = this.assets.getErrors ? this.assets.getErrors() : null; return e && e[path]; };
            const step = () => {
                if (failed(base + '.json') || failed(base + '.atlas')) { reject(new Error('Không tải được ' + model)); return; }
                const json = this.assets.get(base + '.json');
                const atlasText = this.assets.get(base + '.atlas');
                if (json === undefined || atlasText === undefined) {
                    if (performance.now() - t0 > 20000) { reject(new Error('Hết thời gian tải ' + model)); return; }
                    requestAnimationFrame(step);
                    return;
                }
                const pages = atlasText.split(/\r?\n/).map(x => x.trim()).filter(x => /\.png$/i.test(x));
                pages.forEach(pg => { if (this.assets.get(dir + pg) === undefined && !failed(dir + pg)) this.assets.loadTexture(dir + pg); });
                const waitPages = () => {
                    if (pages.some(pg => failed(dir + pg))) { reject(new Error('Không tải được ảnh ' + model)); return; }
                    if (!pages.every(pg => this.assets.get(dir + pg) !== undefined)) { requestAnimationFrame(waitPages); return; }
                    try {
                        const atlas = new spine.TextureAtlas(atlasText, (path) => this.assets.get(dir + path));
                        const sj = new spine.SkeletonJson(tolerantLoader(atlas));
                        resolve(sj.readSkeletonData(json));
                    } catch (e) {
                        reject(e);
                    }
                };
                waitPages();
            };
            step();
        });
        p.catch(() => {});
        this.dataCache.set(key, p);
        return p;
    }

    /** Thêm một tướng (vòng lặp holdon). */
    addActor(data, x, y, flip) {
        const sk = new spine.Skeleton(data);
        const st = new spine.AnimationState(new spine.AnimationStateData(data));
        st.data.defaultMix = 0.12;
        st.setAnimation(0, data.findAnimation('holdon') ? 'holdon' : data.animations[0].name, true);
        const a = { kind: 'hero', z: 0, sk, st, data, x, y, homeX: x, homeY: y, scale: HERO_SCALE, sx: 1, flip, alpha: 1, dead: false };
        // chiều cao đứng (để đặt thanh máu / số sát thương)
        st.apply(sk);
        sk.getRootBone().scaleX = sk.getRootBone().scaleY = HERO_SCALE;
        sk.updateWorldTransform();
        const off = new spine.Vector2();
        const size = new spine.Vector2();
        sk.getBounds(off, size);
        a.h = Math.max(90, Math.min(260, size.y || (data.height || 500) * HERO_SCALE));
        this.actors.push(a);
        return a;
    }

    /**
     * Phát một hiệu ứng (seffect) một lần rồi tự xoá. z < 0: dưới tướng (Panel_down_effect_layer), ngược lại trên tướng.
     * @returns {object|null}
     */
    addEffect(data, anim, x, y, { scale = HERO_SCALE, flip = false, z = 5, onEvent = null } = {}) {
        if (!data || !data.findAnimation(anim)) return null;
        const sk = new spine.Skeleton(data);
        const st = new spine.AnimationState(new spine.AnimationStateData(data));
        const a = { kind: 'fx', z, sk, st, data, x, y, scale, sx: 1, flip, alpha: 1 };
        st.setAnimation(0, anim, false);
        st.addListener({
            event: (_e, ev) => { if (onEvent) onEvent(ev.data.name); },
            complete: () => { a.done = true; },
        });
        this.actors.push(a);
        return a;
    }

    draw(a, dt) {
        if (a.alpha <= 0) return;
        a.st.update(dt);
        a.st.apply(a.sk);
        a.sk.x = a.x;
        a.sk.y = a.y;
        a.sk.flipX = a.flip;
        a.sk.getRootBone().scaleX = a.scale * a.sx;
        a.sk.getRootBone().scaleY = a.scale;
        a.sk.color.a = a.alpha;
        a.sk.updateWorldTransform();
        this.renderer.draw(this.batcher, a.sk);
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
        this.actors = this.actors.filter(a => !a.done);
        const fx = this.actors.filter(a => a.kind === 'fx');
        fx.filter(a => a.z < 0).forEach(a => this.draw(a, dt));
        // tướng: hàng trên vẽ trước (đứng sau)
        this.actors.filter(a => a.kind === 'hero').sort((p, q) => q.y - p.y).forEach(a => this.draw(a, dt));
        fx.filter(a => a.z >= 0).forEach(a => this.draw(a, dt));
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

/** Bảng hiệu ứng chiêu thức gốc (TAB_EffectPerfor) — sinh bởi art-src/tools/hvbv_classic_effects.py. */
let effectsTable = null;
async function loadEffects() {
    if (effectsTable) return effectsTable;
    try {
        const r = await fetch('/assets/hvbv-pack/classic/effects.json');
        effectsTable = r.ok ? await r.json() : {};
    } catch {
        effectsTable = {};
    }
    return effectsTable;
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
    // (sau cả Panel_fight_black: màn tối của tuyệt kỹ chỉ phủ nền, tướng vẫn sáng như bản gốc)
    let mapTop = ui && (ui.el('Panel_fight_black') || ui.el('Image_map'));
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
    const fx = await loadEffects();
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
        const unit = { ...u, hp: u.currentHp, max: Math.max(1, u.maxHp), model, x, y, h: 150 };
        unit.heroId = model ? Math.floor(Number(model.replace('sanim_', '').split('_')[0]) / 10) : 0;
        unit.perf = (fx[unit.heroId]) || {};
        if (data) {
            unit.actor = stage.addActor(data, x, y, !u.playerSide);
            unit.h = unit.actor.h;
            unit.actor.st.addListener({ event: (_e, ev) => { if (unit.onEvent) unit.onEvent(ev.data.name); } });
        }
        // nạp sẵn hiệu ứng chiêu của tướng
        Object.values(unit.perf).forEach(pf => {
            [...(pf.start || []), ...(pf.hit ? [pf.hit] : [])].forEach(e => { stage.loadData(`seffect_${e[0]}`, FX_DIR).catch(() => {}); });
        });
        const name = document.createElement('div');
        name.className = 'cb-name';
        name.textContent = u.name;
        place(name, x, y + unit.h + 22);
        const hp = document.createElement('div');
        hp.className = 'cb-hud-hp' + (u.playerSide ? '' : ' enemy');
        hp.innerHTML = '<b></b><i></i>';
        place(hp, x, y + unit.h + 8);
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
        const a = unit.actor;
        place(el, (a ? a.x : unit.x) + (Math.random() * 30 - 15), (a ? a.y : unit.y) + unit.h * 0.6);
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
        if (anim === 'holdon') { a.st.setAnimation(0, 'holdon', true); return 0; }
        a.st.setAnimation(0, anim, anim === 'move');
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


    // ------------------------------------------------ hiệu ứng gốc (TAB_EffectPerfor)
    const sideSign = (u) => (u.playerSide ? 1 : -1);
    const darkEl = ui ? ui.el('Panel_fight_black') : null;
    if (darkEl) { darkEl.style.transition = 'opacity .25s'; darkEl.style.opacity = '0'; }
    function setDark(on) {
        if (!darkEl) return;
        if (on) { ui.show(darkEl); darkEl.style.backgroundColor = 'rgba(0,0,0,.72)'; }
        darkEl.style.opacity = on ? '1' : '0';
    }

    function shake(power) {
        if (skip) return;
        const amp = Math.max(3, Math.min(14, power || 6));
        const el = field || root;
        const t0 = performance.now();
        const run = (now) => {
            const k = (now - t0) / 260;
            if (k >= 1 || closed) { el.style.translate = ''; return; }
            const d = amp * (1 - k);
            el.style.translate = `${(Math.random() * 2 - 1) * d}px ${(Math.random() * 2 - 1) * d}px`;
            requestAnimationFrame(run);
        };
        requestAnimationFrame(run);
    }

    /** Cắt cảnh tuyệt kỹ (BigMove): ảnh tướng lướt ngang + tên chiêu. */
    async function cutIn(unit, skillName) {
        if (skip) return;
        const el = document.createElement('div');
        el.className = 'cb-cut' + (unit.playerSide ? '' : ' enemy');
        const art = unit.model ? `${MVP_DIR}heromvp_${unit.model.replace('sanim_', '')}.png` : '';
        el.innerHTML = `<i style="background-image:url('${art}')"></i><b>${skillName || 'Tuyệt Kỹ'}</b>`;
        root.appendChild(el);
        await wait(0.9);
        el.remove();
    }

    function spawnFx(id, idx, x, y, o = {}) {
        return stage.loadData(`seffect_${id}`, FX_DIR)
            .then(d => stage.addEffect(d, `animation_${idx}`, x, y, o))
            .catch(() => null);
    }

    /** Vị trí hiệu ứng khởi phát (StartEffectType 1/2/3/8/9 như Hero:startEffect). */
    function startPos(pf, unit, target) {
        const a = unit.actor;
        const sg = sideSign(unit);
        const off = (pf.so || 0) * sg;
        const own = unit.playerSide ? CENTER_L : CENTER_R;
        const foe = unit.playerSide ? CENTER_R : CENTER_L;
        switch (pf.st) {
            case 1: return pf.so ? [own[0] - off, own[1]] : [a.x, a.y];
            case 2: return [own[0] - off, own[1]];
            case 3: return [foe[0] - off, foe[1]];
            case 8: return [CENTER_MID[0] - off, CENTER_MID[1]];
            case 9: return target ? [target.x - off, target.y] : [a.x, a.y];
            default: return [a.x, a.y];
        }
    }

    /** Điểm đứng khi ra chiêu (WhetherMove 1..8 như Hero.lua). null = đứng yên. */
    function moveDest(pf, unit, target) {
        const sg = sideSign(unit);
        const off = (pf.off || 0) * sg;
        const foe = unit.playerSide ? CENTER_R : CENTER_L;
        const own = unit.playerSide ? CENTER_L : CENTER_R;
        const slotPos = (k) => SLOT_FEET[k];
        const tSlot = target ? (target.playerSide ? 1 : 10) + target.slotIndex : 0;
        switch (pf.move) {
            case 1: return target ? [target.x - 100 * sg - off, target.y] : null;
            case 2: case 3: return [foe[0] - off, foe[1]];
            case 4: return [CENTER_MID[0] - off, CENTER_MID[1]];
            case 5: return [own[0] - off, own[1]];
            case 6: { // trước cột (cùng hàng ngang) của mục tiêu
                if (!target) return null;
                const lane = target.slotIndex % 3;
                const [cx, cy] = slotPos((target.playerSide ? 1 : 10) + lane);
                return [cx - 100 * sg - off, cy];
            }
            case 7: case 8: { // trước 1 / 2 hàng dọc
                if (!target) return null;
                const col = Math.floor((tSlot - (target.playerSide ? 1 : 10)) / 3);
                const useCol = pf.move === 8 ? Math.max(0, col - 1) : col;
                const [cx, cy] = slotPos((target.playerSide ? 1 : 10) + useCol * 3 + 1);
                return [cx - 100 * sg - off, cy];
            }
            default: return null;
        }
    }

    /** Một nhịp trúng đòn k/n: chia sát thương, máu giảm dần, hiệu ứng trúng đòn. */
    function makeHitter(pf, actor, hits) {
        const prog = new Map(hits.map(h => [h, { k: 0, shown: 0, hp0: units.get(h.targetUnitId)?.hp ?? 0 }]));
        const targets = [...new Set(hits.map(h => h.targetUnitId))].map(id => units.get(id)).filter(Boolean);
        let finished = false;
        const hit = (k, n) => {
            if (finished) return;
            k = Math.min(k, n);
            if (pf.hit && !skip) {
                const [id, z, idx] = pf.hit;
                targets.forEach(t => {
                    if (!t.actor || t.actor.dead) return;
                    const y = pf.ht === 2 ? t.actor.y + t.h * 0.85 : pf.ht === 3 ? t.actor.y + t.h * 0.5 : t.actor.y;
                    spawnFx(id, idx, t.actor.x, y, { flip: !t.playerSide, z: z < 0 ? -1 : 5 });
                });
            }
            hits.forEach(h => {
                const p = prog.get(h);
                if (k <= p.k) return;
                p.k = k;
                const t = units.get(h.targetUnitId);
                if (!t) return;
                const last = k >= n;
                if (h.type === 'HEAL') {
                    if (last) { setHp(t, h.targetHpAfter); floatNum(t, `+${h.amount}`, 'heal'); }
                    return;
                }
                if (h.amount > 0) {
                    const share = Math.round((h.amount * k) / n);
                    const delta = share - p.shown;
                    p.shown = share;
                    if (delta > 0) floatNum(t, `-${delta}`, h.crit ? 'crit' : 'dmg');
                    if (t.actor && !t.actor.dead && (h.targetHpAfter > 0 || !last)) play(t, 'behit');
                    if (typeof h.targetHpAfter === 'number') setHp(t, last ? h.targetHpAfter : p.hp0 + ((h.targetHpAfter - p.hp0) * k) / n);
                    if (last && h.actorUnitId) dealt.set(h.actorUnitId, (dealt.get(h.actorUnitId) || 0) + h.amount);
                } else if (last) {
                    if (h.skillName && h.type !== 'BUFF') floatNum(t, h.skillName, 'info');
                    if (typeof h.targetHpAfter === 'number') setHp(t, h.targetHpAfter);
                }
            });
            if (k >= n) finished = true;
        };
        return { hit, done: () => finished };
    }

    const parseHit = (name) => { // chufa_<nhóm>_<tổng>_<còn lại>  /  qishou_… → [k, n]
        const p = name.split('_');
        if (p.length >= 4) { const n = Math.max(1, +p[2] || 1); return [n - (+p[3] || 1) + 1, n]; }
        return [1, 1];
    };

    async function performAction(ev, group) {
        const hits = group.filter(g => g.type !== 'DEATH');
        const deaths = group.filter(g => g.type === 'DEATH');
        const actor = units.get(ev.actorUnitId);
        const a = actor?.actor;
        if (skip || !a || a.dead) {
            hits.forEach(applyResult);
            for (const d of deaths) await die(units.get(d.targetUnitId));
            return;
        }
        const target = units.get(ev.targetUnitId);
        const anim = a.data.findAnimation(ACTION_ANIM[ev.type]) ? ACTION_ANIM[ev.type] : 'att';
        const pf = actor.perf[ACTION_PERF[ev.type]] || (ev.type === 'BASIC_ATTACK' ? (fx.basic || {}) : {});
        if (pf.dark) setDark(true);
        if (ev.type === 'ULTIMATE') {
            if (pf.big) await cutIn(actor, ev.skillName);
            else banner(ev.skillName || 'Tuyệt Kỹ');
        }
        const dest = moveDest(pf, actor, target);
        if (dest) { play(actor, 'move', false); await moveTo(actor, dest[0], dest[1], 0.15); }
        const hitter = makeHitter(pf, actor, hits);
        let started = false;
        actor.onEvent = (name) => {
            if (name.startsWith('shakestart')) { shake(+name.split('_')[1]); return; }
            if (!/^(faqi|chufa)/.test(name)) return;
            const [k, n] = name.startsWith('chufa') ? parseHit(name) : [1, 1];
            if (pf.start && pf.start.length) {
                if (started) return;
                started = true;
                const [sx, sy] = startPos(pf, actor, target);
                pf.start.forEach(([id, z, idx]) => {
                    spawnFx(id, idx, sx, sy, {
                        scale: (HERO_SCALE * (pf.sc || 100)) / 100, flip: pf.sf === 0 ? false : !actor.playerSide, z: z < 0 ? -1 : 5,
                        onEvent: (fxName) => {
                            if (fxName.startsWith('qishou')) { const [k2, n2] = parseHit(fxName); hitter.hit(k2, n2); }
                            else if (fxName.startsWith('shakestart')) shake(+fxName.split('_')[1]);
                        },
                    }).then(e => {
                        // hiệu ứng không có mốc qishou → trúng đòn ngay khi phát
                        if (!e || !e.data.findAnimation(`animation_${idx}`).timelines.some(tl => tl instanceof spine.EventTimeline)) hitter.hit(k, n);
                    });
                });
            } else {
                hitter.hit(k, n);
            }
        };
        const dur = play(actor, anim) || 0.6;
        await wait(dur);
        // chờ hiệu ứng trúng đòn chạy nốt (tối đa 1.5s), sau đó chốt kết quả
        for (let t = 0; t < 15 && !hitter.done() && !skip && !closed; t++) await wait(0.1);
        actor.onEvent = null;
        if (!hitter.done()) hitter.hit(1, 1);
        if (dest) { play(actor, 'move', false); await moveTo(actor, a.homeX, a.homeY, 0.15); play(actor, 'holdon', true); }
        if (pf.dark) setDark(false);
        for (const d of deaths) await die(units.get(d.targetUnitId));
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
        if (ACTION_ANIM[ev.type]) {
            // gom các sự kiện cùng một lần ra đòn (cùng người, cùng loại) + các cái chết xen giữa
            const group = [ev];
            while (i + 1 < evs.length) {
                const n = evs[i + 1];
                if ((n.type === ev.type && n.actorUnitId === ev.actorUnitId) || n.type === 'DEATH') { group.push(n); i++; } else break;
            }
            await performAction(ev, group);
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
                    art.style.backgroundImage = `url('${MVP_DIR}heromvp_${mvp.model.replace('sanim_', '')}.png')`;
                    // bố cục gốc để ảnh MVP trong suốt rồi chạy hiệu ứng hiện dần
                    art.style.transition = 'opacity .5s, translate .5s';
                    art.style.translate = '-40px 0';
                    requestAnimationFrame(() => { art.style.opacity = '1'; art.style.translate = '0 0'; });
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
