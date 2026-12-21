// Classic — sân khấu Spine 3.5 dùng chung (trận đánh UIFight, màn treo máy UIHook...).
// Toạ độ thiết kế 720×1280 (gốc dưới-trái như Cocos); tướng & hiệu ứng tỉ lệ 0.3 như Hero.lua gốc.
/* global spine */

export const GAME = '/classic-game/res/sanim/';
export const FX_DIR = '/classic-game/res/seffect/';
export const BUFF_FX_DIR = '/classic-game/res/sbuff/';
export const UI_FX_DIR = '/classic-game/res/uieffect/';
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

/** Đọc kích thước khai báo "size: w,h" của từng trang ảnh trong file .atlas (phòng trường hợp PNG bị thu nhỏ như seffect_52510130111). */
function extractAtlasDeclaredSizes(atlasText) {
    const lines = String(atlasText || '').split(/\r?\n/);
    const map = new Map();
    for (let i = 0; i < lines.length; i++) {
        const cur = lines[i].trim();
        if (!/\.png$/i.test(cur)) continue;
        for (let j = i + 1; j < lines.length; j++) {
            const t = lines[j].trim();
            if (!t) continue;
            const m = /^size\s*:\s*(\d+)\s*,\s*(\d+)/i.exec(t);
            if (m) map.set(cur, { w: Number(m[1]), h: Number(m[2]) });
            break;
        }
    }
    return map;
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
    constructor(canvas, designW = W, designH = H) {
        this.canvas = canvas;
        // Vá lỗi runtime Spine 3.5.51: BlendMode.Screen trả về gl.ONE_MINUS_SRC_ALPHA thay vì gl.ONE_MINUS_SRC_COLOR
        // khiến toàn bộ 235 slot blend="screen" (Duel Disk seffect_1211110, chiêu 1 Sesshomaru sanim_515091, ...) hiện viền/khung hộp vuông!
        if (typeof spine !== 'undefined' && spine.webgl && !spine.webgl.__hvbvScreenBlendPatched) {
            const origDest = spine.webgl.getDestGLBlendMode;
            spine.webgl.getDestGLBlendMode = (glCtx, blendMode) => (
                blendMode === spine.BlendMode.Screen
                    ? glCtx.ONE_MINUS_SRC_COLOR
                    : origDest(glCtx, blendMode)
            );
            spine.webgl.__hvbvScreenBlendPatched = true;
        }
        // Dùng Premultiplied Alpha (PMA = true) giống hệt Cocos2d-x gốc của APK:
        // 1. UNPACK_PREMULTIPLY_ALPHA_WEBGL = true nhân sẵn RGB*A khi nạp PNG → mọi pixel trong suốt mang rác RGB (71,112,76,0)
        //    đều về (0,0,0,0), triệt tiêu hoàn toàn khung xanh/xám trên slot screen/additive và viền xanh khi lọc tuyến tính.
        // 2. Kết hợp blendFuncSeparate giữ alpha canvas = dstA cho additive/screen/multiply để nền đen (0,0,0,255) hòa tan 100% lên nền trang.
        const gl = canvas.getContext('webgl', { alpha: true, premultipliedAlpha: true, antialias: true });
        if (!gl || typeof spine === 'undefined') throw new Error('WebGL / runtime Spine không khả dụng');
        gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, true);
        const rawBlendFunc = gl.blendFunc.bind(gl);
        gl.blendFunc = (src, dst) => {
            if (src === gl.ONE && dst === gl.ONE_MINUS_SRC_ALPHA) {
                gl.blendFuncSeparate(gl.ONE, gl.ONE_MINUS_SRC_ALPHA, gl.ONE, gl.ONE_MINUS_SRC_ALPHA);
            } else if (src === gl.SRC_ALPHA && dst === gl.ONE_MINUS_SRC_ALPHA) {
                gl.blendFuncSeparate(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA, gl.ONE, gl.ONE_MINUS_SRC_ALPHA);
            } else if (dst === gl.ONE && (src === gl.ONE || src === gl.SRC_ALPHA)) {
                gl.blendFuncSeparate(src, gl.ONE, gl.ZERO, gl.ONE);
            } else if (src === gl.ONE && dst === gl.ONE_MINUS_SRC_COLOR) {
                gl.blendFuncSeparate(gl.ONE, gl.ONE_MINUS_SRC_COLOR, gl.ZERO, gl.ONE);
            } else if (src === gl.DST_COLOR && dst === gl.ONE_MINUS_SRC_ALPHA) {
                gl.blendFuncSeparate(gl.DST_COLOR, gl.ONE_MINUS_SRC_ALPHA, gl.ZERO, gl.ONE);
            } else {
                rawBlendFunc(src, dst);
            }
        };
        this.gl = gl;
        this.shader = spine.webgl.Shader.newColoredTextured(gl);
        this.batcher = new spine.webgl.PolygonBatcher(gl);
        this.renderer = new spine.webgl.SkeletonRenderer(gl);
        this.renderer.premultipliedAlpha = true; // khớp UNPACK_PREMULTIPLY_ALPHA_WEBGL & Cocos2d-x gốc
        this.mvp = new spine.webgl.Matrix4();
        this.mvp.ortho2d(0, 0, designW, designH);
        this.designW = designW;
        this.designH = designH;
        this.modelMat = new spine.webgl.Matrix4();
        this.actorMvp = new spine.webgl.Matrix4();
        this.assets = new spine.webgl.AssetManager(gl);
        this.dataCache = new Map();
        this.resolvedDataCache = new Map();
        this.actors = [];
        this.speed = 1;
        this.running = true;
        this._idleCleared = false;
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
                        // spine-webgl-3.5.51 ghi đè page.width/height theo kích thước PNG thật, làm sai UV nếu PNG bị thu nhỏ so với size khai báo trong .atlas (vd: seffect_52510130111 1780 vs 1197).
                        const declared = extractAtlasDeclaredSizes(atlasText);
                        for (const page of (atlas.pages || [])) {
                            const dec = declared.get(page.name);
                            if (dec && dec.w > 0 && dec.h > 0 && (dec.w !== page.width || dec.h !== page.height)) {
                                const rx = page.width / dec.w;
                                const ry = page.height / dec.h;
                                for (const region of (atlas.regions || [])) {
                                    if (region.page !== page) continue;
                                    region.u *= rx;
                                    region.u2 *= rx;
                                    region.v *= ry;
                                    region.v2 *= ry;
                                }
                                page.width = dec.w;
                                page.height = dec.h;
                            }
                        }
                        const sj = new spine.SkeletonJson(tolerantLoader(atlas));
                        const skData = sj.readSkeletonData(json);
                        this.resolvedDataCache.set(key, skData);
                        resolve(skData);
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

    /** Lấy đồng bộ SkeletonData đã nạp sẵn (trả về null nếu chưa xong) để spawn hiệu ứng đúng khung hình t=0 không trễ microtask. */
    getCachedData(model, dir = GAME) {
        return this.resolvedDataCache.get(dir + model) || null;
    }

    /** Thêm một tướng (vòng lặp holdon). Giữ skeleton ở tỷ lệ 1:1 giống Cocos2d-x và áp dụng vị trí/lật/tỷ lệ qua MVP matrix để các bone noScale/onlyTranslation (61/127 tướng) không bị phóng đại 3.33×. */
    addActor(data, x, y, flip) {
        const sk = new spine.Skeleton(data);
        const st = new spine.AnimationState(new spine.AnimationStateData(data));
        // Cocos2d-x Hero.lua không bật defaultMix; kết hợp reset setup pose khi đổi track giúp 96/96 tướng không bị kẹt vũ khí/hiệu ứng kỹ năng sau khi đánh xong.
        st.data.defaultMix = 0;
        const initAnim = data.findAnimation('holdon') ? 'holdon' : data.animations[0].name;
        const entry = st.setAnimation(0, initAnim, true);
        const a = {
            kind: 'hero', z: 0, sk, st, data,
            x, y, homeX: x, homeY: y,
            scale: HERO_SCALE, sx: 1, flip, alpha: 1, dead: false, rot: 0,
            _lastTrackEntry: entry,
        };
        // Chiều cao đứng (tính ở tỷ lệ 1:1 rồi nhân HERO_SCALE)
        sk.setToSetupPose();
        st.apply(sk);
        sk.x = 0;
        sk.y = 0;
        sk.flipX = false;
        sk.updateWorldTransform();
        const off = new spine.Vector2();
        const size = new spine.Vector2();
        sk.getBounds(off, size);
        const rawH = size.y > 0 ? size.y : (data.height || 500);
        a.h = Math.max(90, Math.min(260, rawH * HERO_SCALE));
        this.actors.push(a);
        return a;
    }

    /**
     * Đổi SkeletonData trực tiếp cho tướng đang đứng trên sân đấu (chuẩn Hero.lua:2295-2359 Biến Hình / Hồi Nguyên Dạng).
     * Giữ nguyên vị trí, hướng lật, tỉ lệ, thứ tự z và trạng thái sống/chết của actor.
     */
    swapActorData(actor, newData, { initAnim = 'holdon', onEvent = null } = {}) {
        if (!actor || !newData) return false;
        const sk = new spine.Skeleton(newData);
        const st = new spine.AnimationState(new spine.AnimationStateData(newData));
        st.data.defaultMix = 0;
        const loopAnim = newData.findAnimation('holdon') ? 'holdon' : (newData.animations?.[0]?.name || null);
        let entry = null;
        if (initAnim && initAnim !== loopAnim && newData.findAnimation(initAnim)) {
            entry = st.setAnimation(0, initAnim, false);
            if (loopAnim) st.addAnimation(0, loopAnim, true, 0);
        } else if (loopAnim) {
            entry = st.setAnimation(0, loopAnim, true);
        }
        if (typeof onEvent === 'function') {
            st.addListener({ event: (_e, ev) => onEvent(ev.data.name) });
        }
        actor.sk = sk;
        actor.st = st;
        actor.data = newData;
        actor._lastTrackEntry = entry;
        sk.setToSetupPose();
        st.apply(sk);
        sk.x = 0;
        sk.y = 0;
        sk.flipX = false;
        sk.updateWorldTransform();
        const off = new spine.Vector2();
        const size = new spine.Vector2();
        sk.getBounds(off, size);
        const rawH = size.y > 0 ? size.y : (newData.height || 500);
        actor.h = Math.max(90, Math.min(260, rawH * (actor.scale || HERO_SCALE)));
        return true;
    }

    /**
     * Phát một hiệu ứng (seffect) một lần rồi tự xoá. z < 0: dưới tướng (Panel_down_effect_layer), ngược lại trên tướng.
     * Tự động fallback animation_0 / animation / animation đầu tiên nếu tên animation_<idx> không tồn tại trong file.
     * @returns {object|null}
     */
    addEffect(data, anim, x, y, { scale = HERO_SCALE, flip = false, z = 5, onEvent = null, onComplete = null, loop = false, hold = false, rotation = 0, follow = null, ox = 0, oy = 0, skin = null, clipRect = null, rise = null } = {}) {
        if (!data) return null;
        let resolvedAnim = anim;
        if (!data.findAnimation(resolvedAnim)) {
            if (data.findAnimation('animation_0')) resolvedAnim = 'animation_0';
            else if (data.findAnimation('animation')) resolvedAnim = 'animation';
            else if (data.animations && data.animations.length > 0) resolvedAnim = data.animations[0].name;
            else return null;
        }
        const sk = new spine.Skeleton(data);
        if (skin && data.findSkin && data.findSkin(skin)) {
            sk.setSkinByName(skin);
            sk.setSlotsToSetupPose();
        }
        const st = new spine.AnimationState(new spine.AnimationStateData(data));
        st.data.defaultMix = 0;
        const entry = st.setAnimation(0, resolvedAnim, loop);
        const a = {
            kind: 'fx', z, sk, st, data, animName: resolvedAnim,
            x: follow ? (follow.x + ox) : x,
            y: follow ? (follow.y + oy) : y,
            scale, sx: 1, flip, alpha: 1, rot: rotation || 0,
            follow, ox, oy, clipRect,
            rise: rise ? {
                duration: Math.max(0.2, Number(rise.duration) || 1.05),
                distance: Number(rise.distance) || 140,
                elapsed: (Math.max(0, Number(rise.phase) || 0) % 1) * Math.max(0.2, Number(rise.duration) || 1.05),
            } : null,
            _lastTrackEntry: entry,
            _onComplete: onComplete,
            _loop: loop,
            _hold: hold,
        };
        sk.setToSetupPose();
        st.addListener({
            event: (_e, ev) => { if (onEvent) onEvent(ev.data.name); },
            complete: () => {
                const cb = a._onComplete;
                if (!a._loop) {
                    if (cb) {
                        a._onComplete = null;
                        cb(a);
                    }
                    if (!a._loop && !a._hold) a.done = true;
                } else if (cb) {
                    cb(a);
                }
            },
        });
        this.actors.push(a);
        this._idleCleared = false;
        return a;
    }

    draw(a, dt) {
        if (a.follow) {
            if (a.follow.dead || a.follow.done) { a.done = true; return; }
            a.x = a.follow.x + (a.ox || 0);
            a.y = a.follow.y + (a.oy || 0);
            a.alpha = a.follow.alpha ?? 1;
        }
        // CURSE: mỗi luồng bóng có phase riêng, bay từ chân lên đầu rồi mờ đi trước khi lặp.
        if (a.rise && a.follow) {
            a.rise.elapsed = (a.rise.elapsed + dt) % a.rise.duration;
            const progress = a.rise.elapsed / a.rise.duration;
            a.y += a.rise.distance * progress;
            const fade = Math.max(0, Math.min(1, progress / 0.16, (1 - progress) / 0.2));
            a.alpha *= fade;
        }
        if (a.hidden || a.alpha <= 0) return;
        if (!a.paused) a.st.update(dt);
        // Reset toàn bộ bone/slot/attachment về setup pose ngay khi track 0 chuyển sang động tác mới (tránh kẹt kiếm/hiệu ứng chiêu của 96/96 tướng).
        const curEntry = a.st.tracks[0];
        if (curEntry && curEntry !== a._lastTrackEntry) {
            a._lastTrackEntry = curEntry;
            a.sk.setToSetupPose();
        }
        a.st.apply(a.sk);
        a.sk.x = 0;
        a.sk.y = 0;
        a.sk.flipX = false;
        const tint = a.tint;
        if (Array.isArray(tint) && tint.length >= 3) {
            a.sk.color.r = tint[0];
            a.sk.color.g = tint[1];
            a.sk.color.b = tint[2];
        } else {
            a.sk.color.r = 1;
            a.sk.color.g = 1;
            a.sk.color.b = 1;
        }
        a.sk.color.a = a.alpha;
        a.sk.updateWorldTransform();

        // Ma trận nút Cocos2d-x: Translate(x, y) * RotateZ(rot) * Scale(sx, sy)
        const sx = a.scale * a.sx * (a.flip ? -1 : 1);
        const sy = a.scale;
        const rad = (a.rot || 0) * (Math.PI / 180);
        const cos = Math.cos(rad);
        const sin = Math.sin(rad);
        const m = this.modelMat.values;
        m[0] = cos * sx;  m[1] = sin * sx;  m[2] = 0;  m[3] = 0;
        m[4] = -sin * sy; m[5] = cos * sy;  m[6] = 0;  m[7] = 0;
        m[8] = 0;         m[9] = 0;         m[10] = 1; m[11] = 0;
        m[12] = a.x;      m[13] = a.y;      m[14] = 0; m[15] = 1;
        this.actorMvp.set(this.mvp.values).multiply(this.modelMat);

        this.shader.setUniform4x4f(spine.webgl.Shader.MVP_MATRIX, this.actorMvp.values);
        const gl = this.gl;
        const clip = Array.isArray(a.clipRect) && a.clipRect.length >= 4 ? a.clipRect : null;
        if (clip) {
            const cw = this.canvas.width;
            const ch = this.canvas.height;
            const sx0 = Math.max(0, Math.round((clip[0] / this.designW) * cw));
            const sy0 = Math.max(0, Math.round((clip[1] / this.designH) * ch));
            const sw = Math.max(0, Math.round((clip[2] / this.designW) * cw));
            const sh = Math.max(0, Math.round((clip[3] / this.designH) * ch));
            gl.enable(gl.SCISSOR_TEST);
            gl.scissor(sx0, sy0, sw, sh);
        }
        this.batcher.begin(this.shader);
        this.renderer.draw(this.batcher, a.sk);
        this.batcher.end();
        if (clip) gl.disable(gl.SCISSOR_TEST);
    }

    frame(now) {
        if (!this.running) return;
        const dt = Math.min(0.1, (now - this.last) / 1000) * this.speed;
        this.last = now;
        this.actors = this.actors.filter(a => !a.done);
        if (this.actors.length === 0) {
            if (!this._idleCleared) {
                const gl = this.gl;
                gl.viewport(0, 0, this.canvas.width, this.canvas.height);
                gl.clearColor(0, 0, 0, 0);
                gl.clear(gl.COLOR_BUFFER_BIT);
                this._idleCleared = true;
            }
            requestAnimationFrame((t) => this.frame(t));
            return;
        }
        this._idleCleared = false;
        const gl = this.gl;
        const c = this.canvas;
        gl.viewport(0, 0, c.width, c.height);
        gl.clearColor(0, 0, 0, 0);
        gl.clear(gl.COLOR_BUFFER_BIT);
        this.shader.bind();
        this.shader.setUniformi(spine.webgl.Shader.SAMPLER, 0);
        const fx = this.actors.filter(a => a.kind === 'fx');
        fx.filter(a => a.z < 0).sort((p, q) => p.z - q.z).forEach(a => this.draw(a, dt));
        // Tướng: theo z-order tăng dần (người đang tung chiêu z=10 đứng trước), cùng z thì hàng trên vẽ trước
        this.actors.filter(a => a.kind === 'hero')
            .sort((p, q) => ((p.z || 0) - (q.z || 0)) || (q.y - p.y))
            .forEach(a => this.draw(a, dt));
        fx.filter(a => a.z >= 0).sort((p, q) => p.z - q.z).forEach(a => this.draw(a, dt));
        this.shader.unbind();
        requestAnimationFrame((t) => this.frame(t));
    }

    dispose() {
        this.running = false;
        try { this.assets.dispose(); } catch { /* bỏ qua */ }
    }
}

/** Gắn một lớp canvas Spine UI 720×1280 trong suốt lên màn CSB để phát các uieffect_* gốc của APK. */
export function createUiSpineOverlay(rootEl, zIndex = 18, resScale = 1.0) {
    if (!rootEl || typeof spine === 'undefined') return null;
    const canvas = document.createElement('canvas');
    const dpr = Math.min(2, Math.max(1.5, window.devicePixelRatio || 1));
    canvas.width = Math.round(W * dpr * resScale);
    canvas.height = Math.round(H * dpr * resScale);
    canvas.style.cssText = `position:absolute;left:0;bottom:0;width:${W}px;height:${H}px;pointer-events:none;z-index:${zIndex}`;
    rootEl.appendChild(canvas);
    let stage = null;
    try {
        stage = new SpineStage(canvas, W, H);
    } catch {
        canvas.remove();
        return null;
    }
    const tagged = new Map();
    return {
        stage,
        canvas,
        async play(effectId, x, y, { anim = 'animation', loop = false, hold = false, scale = 1, flip = false, z = 5, tag = null, skin = null, clipRect = null, onComplete = null } = {}) {
            if (!stage || !stage.running) return null;
            if (tag && tagged.has(tag)) {
                const prev = tagged.get(tag);
                if (prev) prev.done = true;
                tagged.delete(tag);
            }
            const token = { cancelled: false };
            if (tag) tagged.set(tag, token);
            try {
                const data = await stage.loadData(`uieffect_${effectId}`, UI_FX_DIR);
                if (!stage.running || token.cancelled) return null;
                const fx = stage.addEffect(data, anim, x, y, { scale, flip, loop, hold, z, skin, clipRect, onComplete });
                if (tag && fx) tagged.set(tag, fx);
                return fx;
            } catch {
                return null;
            }
        },
        setSkin(tag, skinName) {
            const fx = tag ? tagged.get(tag) : null;
            if (!fx || !fx.sk || !fx.data?.findSkin || !fx.data.findSkin(skinName)) return false;
            fx.sk.setSkinByName(skinName);
            fx.sk.setSlotsToSetupPose();
            return true;
        },
        playAnim(tag, animName, loop = false, onComplete = null) {
            const fx = tag ? tagged.get(tag) : null;
            if (!fx || !fx.st || !fx.data?.findAnimation || !fx.data.findAnimation(animName)) return false;
            fx._loop = loop;
            fx._onComplete = onComplete;
            fx.done = false;
            fx._lastTrackEntry = fx.st.setAnimation(0, animName, loop);
            fx.sk.setToSetupPose();
            stage._idleCleared = false;
            return true;
        },
        clearTag(tag) {
            if (!tag || !tagged.has(tag)) return;
            const prev = tagged.get(tag);
            if (prev) { prev.cancelled = true; prev.done = true; }
            tagged.delete(tag);
        },
        clearPrefix(prefix) {
            for (const [k, prev] of [...tagged.entries()]) {
                if (k.startsWith(prefix)) {
                    if (prev) { prev.cancelled = true; prev.done = true; }
                    tagged.delete(k);
                }
            }
        },
        dispose() {
            tagged.forEach(v => { if (v) { v.cancelled = true; v.done = true; } });
            tagged.clear();
            stage.dispose();
            canvas.remove();
        },
    };
}

/** Bảng hiệu ứng chiêu thức gốc (TAB_EffectPerfor) — sinh bởi art-src/tools/hvbv_classic_effects.py. */
let effectsTable = null;
export async function loadEffects() {
    if (effectsTable) return effectsTable;
    try {
        const r = await fetch('/assets/hvbv-pack/classic/effects.json', { cache: 'no-cache' });
        effectsTable = r.ok ? await r.json() : {};
    } catch {
        effectsTable = {};
    }
    return effectsTable;
}

