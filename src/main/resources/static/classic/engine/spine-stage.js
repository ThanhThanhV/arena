// Classic — sân khấu Spine 3.5 dùng chung (trận đánh UIFight, màn treo máy UIHook...).
// Toạ độ thiết kế 720×1280 (gốc dưới-trái như Cocos); tướng & hiệu ứng tỉ lệ 0.3 như Hero.lua gốc.
/* global spine */

export const GAME = '/classic-game/res/sanim/';
export const FX_DIR = '/classic-game/res/seffect/';
export const HERO_SCALE = 0.3;
const W = 720;
const H = 1280;

// APK gốc đổi tên file texture của Gojo Satoru (sanim_525171.atlas trỏ sanim_525171.png nhưng file thật là gojo.png)
const TEXTURE_ALIASES = {
    'sanim_525171.png': 'gojo.png',
};

/** Trích đúng danh sách trang ảnh của file .atlas (chỉ lấy dòng *.png ngay trước dòng "size:"), tránh nhầm tên vùng ảnh kết thúc bằng .png. */
export function extractAtlasPages(atlasText) {
    const lines = String(atlasText || '').split(/\r?\n/);
    const pages = [];
    for (let i = 0; i < lines.length; i++) {
        const cur = lines[i].trim();
        if (!/\.png$/i.test(cur)) continue;
        let next = '';
        for (let j = i + 1; j < lines.length; j++) {
            const t = lines[j].trim();
            if (t) { next = t; break; }
        }
        if (/^size\s*:/i.test(next)) pages.push(cur);
    }
    return pages;
}

function resolveAtlasTexture(pg) {
    return TEXTURE_ALIASES[pg] || pg;
}

/** Bộ nạp attachment bỏ qua vùng ảnh không có trong atlas (một số mẫu gốc tham chiếu hiệu ứng ở atlas khác). */
export function tolerantLoader(atlas) {
    const loader = new spine.AtlasAttachmentLoader(atlas);
    const region = loader.newRegionAttachment.bind(loader);
    const mesh = loader.newMeshAttachment.bind(loader);
    loader.newRegionAttachment = (skin, name, path) => (atlas.findRegion(path) ? region(skin, name, path) : null);
    loader.newMeshAttachment = (skin, name, path) => (atlas.findRegion(path) ? mesh(skin, name, path) : null);
    return loader;
}
export class SpineStage {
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
                const pages = extractAtlasPages(atlasText);
                const resolvedPages = pages.map(pg => resolveAtlasTexture(pg));
                resolvedPages.forEach(pg => { if (this.assets.get(dir + pg) === undefined && !failed(dir + pg)) this.assets.loadTexture(dir + pg); });
                const waitPages = () => {
                    if (resolvedPages.some(pg => failed(dir + pg))) { reject(new Error('Không tải được ảnh ' + model)); return; }
                    if (!resolvedPages.every(pg => this.assets.get(dir + pg) !== undefined)) { requestAnimationFrame(waitPages); return; }
                    try {
                        const atlas = new spine.TextureAtlas(atlasText, (path) => this.assets.get(dir + resolveAtlasTexture(path)));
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
    addActor(data, x, y, flip, boneScaleCorrections = {}) {
        const sk = new spine.Skeleton(data);
        const st = new spine.AnimationState(new spine.AnimationStateData(data));
        st.data.defaultMix = 0.12;
        st.setAnimation(0, data.findAnimation('holdon') ? 'holdon' : data.animations[0].name, true);
        const boneScaleFixes = Object.entries(boneScaleCorrections)
            .map(([name, factor]) => ({
                bone: sk.bones.find(bone => bone.data?.name === name),
                factor: Number(factor),
                applied: false,
            }))
            .filter(fix => fix.bone && Number.isFinite(fix.factor) && fix.factor > 0 && fix.factor !== 1);
        const a = { kind: 'hero', z: 0, sk, st, data, x, y, homeX: x, homeY: y, scale: HERO_SCALE, sx: 1, flip, alpha: 1, dead: false, boneScaleFixes };
        // chiều cao đứng (để đặt thanh máu / số sát thương)
        st.apply(sk);
        for (const fix of boneScaleFixes) {
            fix.bone.scaleX *= fix.factor;
            fix.bone.scaleY *= fix.factor;
            fix.applied = true;
        }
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
     * Tự động fallback animation_0 / animation / animation đầu tiên nếu tên animation_<idx> không tồn tại trong file.
     * @returns {object|null}
     */
    addEffect(data, anim, x, y, { scale = HERO_SCALE, flip = false, z = 5, onEvent = null, loop = false, rotation = 0 } = {}) {
        if (!data) return null;
        let resolvedAnim = anim;
        if (!data.findAnimation(resolvedAnim)) {
            if (data.findAnimation('animation_0')) resolvedAnim = 'animation_0';
            else if (data.findAnimation('animation')) resolvedAnim = 'animation';
            else if (data.animations && data.animations.length > 0) resolvedAnim = data.animations[0].name;
            else return null;
        }
        const sk = new spine.Skeleton(data);
        const st = new spine.AnimationState(new spine.AnimationStateData(data));
        const a = { kind: 'fx', z, sk, st, data, animName: resolvedAnim, x, y, scale, sx: 1, flip, alpha: 1, rot: rotation || 0 };
        st.setAnimation(0, resolvedAnim, loop);
        st.addListener({
            event: (_e, ev) => { if (onEvent) onEvent(ev.data.name); },
            complete: () => { if (!loop) a.done = true; },
        });
        this.actors.push(a);
        return a;
    }

    draw(a, dt) {
        if (a.alpha <= 0) return;
        // Hoàn tác hiệu chỉnh của frame trước trước khi Spine áp animation mới.
        // Scale timeline của Spine là hệ số trên setup pose; nhân lại correction sau apply
        // giúp giữ đúng tỷ lệ kiếm mà không làm thay đổi thân Hades hay các animation khác.
        for (const fix of a.boneScaleFixes || []) {
            if (!fix.applied) continue;
            fix.bone.scaleX /= fix.factor;
            fix.bone.scaleY /= fix.factor;
            fix.applied = false;
        }
        a.st.update(dt);
        a.st.apply(a.sk);
        for (const fix of a.boneScaleFixes || []) {
            fix.bone.scaleX *= fix.factor;
            fix.bone.scaleY *= fix.factor;
            fix.applied = true;
        }
        a.sk.x = a.x;
        a.sk.y = a.y;
        a.sk.flipX = a.flip;
        const root = a.sk.getRootBone();
        root.scaleX = a.scale * a.sx;
        root.scaleY = a.scale;
        if (a.rot) root.rotation = a.rot;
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

/** Bảng hiệu ứng chiêu thức gốc (TAB_EffectPerfor) — sinh bởi art-src/tools/hvbv_classic_effects.py. */
let effectsTable = null;
export async function loadEffects() {
    if (effectsTable) return effectsTable;
    try {
        const r = await fetch('/assets/hvbv-pack/classic/effects.json');
        effectsTable = r.ok ? await r.json() : {};
    } catch {
        effectsTable = {};
    }
    return effectsTable;
}

