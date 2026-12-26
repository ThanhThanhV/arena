// Classic — sân khấu Spine 3.5 dùng chung (trận đánh UIFight, màn treo máy UIHook...).
// Toạ độ thiết kế 720×1280 (gốc dưới-trái như Cocos); tướng & hiệu ứng tỉ lệ 0.3 như Hero.lua gốc.
/* global spine */

import { LOW_GFX, MAX_GFX, canvasRatio, isEco, queueLoad, shouldRender, textureScaleFor } from './perf.js';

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
/**
 * Nạp ảnh: giải nén + thu nhỏ ở luồng phụ, không giữ bản giải nén trong RAM (createImageBitmap) rồi đẩy lên GPU qua hàng đợi chia đều theo khung.
 * page.width vẫn được loadData() chỉnh về cỡ khai báo trong .atlas nên UV và kích thước hình không đổi.
 */
function installTextureLoader(assets, gl, isRunning) {
    const loadWithImage = assets.loadTexture.bind(assets);
    if (typeof createImageBitmap !== 'function') return;
    assets.loadTexture = (path) => {
        (async () => {
            const res = await fetch(path);
            if (!res.ok) throw new Error(`HTTP ${res.status}`);
            const blob = await res.blob();
            const head = new DataView(await blob.slice(0, 24).arrayBuffer());
            const w = head.getUint32(16);
            const h = head.getUint32(20);
            const scale = textureScaleFor(path);
            const opts = { premultiplyAlpha: 'premultiply' };
            if (scale < 1) Object.assign(opts, { resizeWidth: Math.round(w * scale), resizeHeight: Math.round(h * scale), resizeQuality: 'high' });
            const bitmap = await createImageBitmap(blob, opts);
            if (!isRunning()) { bitmap.close(); return; }
            queueLoad(() => {
                if (!isRunning()) { bitmap.close(); return; }
                const texture = new spine.webgl.GLTexture(gl, bitmap);
                texture._image = { width: bitmap.width, height: bitmap.height }; // runtime chỉ còn đọc kích thước
                bitmap.close();
                assets.assets[path] = texture;
            });
        })().catch(() => { if (isRunning()) loadWithImage(path); });
    };
}

const liveStages = new Set();

// ---- Một vòng vẽ chung cho mọi sân khấu. Không sân khấu nào cần vẽ thì ngừng hẳn requestAnimationFrame để máy được nghỉ;
// có tướng / hiệu ứng mới thì kick() chạy lại ngay, việc hiện lại sau khi bị ẩn do nhịp kiểm tra 250 ms lo.
let pumpId = 0;
let coveredAt = 0;
let topOverlay = null;

function pump(now) {
    pumpId = 0;
    const due = shouldRender(now);
    let active = false;
    for (const s of [...liveStages]) {
        if (!s.wantsFrame(now)) continue;
        active = true;
        if (!due) continue;
        try { s.frame(now); } catch (e) {
            if (!s._warned) console.warn('Sân khấu Spine lỗi', e);
            s._warned = true;
        }
    }
    if (active) kick();
}

function kick() { if (!pumpId) pumpId = requestAnimationFrame(pump); }

/** Tiết kiệm pin: sân khấu nằm sau một popup khác chỉ vẽ 1/3 số khung. */
function isBehindPopup(canvas, now) {
    const over = canvas.closest('.cb-root')?.querySelector('.cb-end');
    if (over && !over.contains(canvas)) return true; // màn kết quả che kín sân đấu
    if (now - coveredAt > 250) {
        coveredAt = now;
        topOverlay = [...document.querySelectorAll('.hvu-overlay')]
            .reduce((top, o) => (!top || Number(o.style.zIndex || 0) >= Number(top.style.zIndex || 0) ? o : top), null);
    }
    if (!topOverlay?.isConnected || topOverlay.contains(canvas)) return false;
    const own = canvas.closest('.hvu-overlay, .cb-root');
    return !own || Number(getComputedStyle(own).zIndex || 0) <= Number(topOverlay.style.zIndex || 0);
}

setInterval(() => {
    if (document.hidden) return;
    const now = performance.now();
    let active = false;
    for (const s of [...liveStages]) {
        if (s.closeBy && (now > s.closeBy || !s.isBusy())) { s.dispose(); continue; }
        if (s.wantsFrame(now)) active = true;
    }
    if (active) kick();
}, 250);

/** Dọn mọi sân khấu nằm trong một màn vừa đóng, dù màn đó đóng bằng cách nào. Hiệu ứng còn đang được chờ thì cho chạy nốt (tối đa 10 giây). */
export function disposeStagesIn(el) {
    for (const s of [...liveStages]) {
        if (!el.contains(s.canvas)) continue;
        if (s.isBusy()) s.closeBy = performance.now() + 10000;
        else s.dispose();
    }
}

/** Tạm nghỉ mọi sân khấu đang mở (màn bị trận đánh che kín): ngừng vẽ và trả bộ đệm canvas. Trả về hàm đánh thức lại. */
export function suspendLiveStages(reason) {
    const list = [...liveStages];
    list.forEach(s => s.suspend(reason));
    return () => list.forEach(s => s.wake(reason));
}

export class SpineStage {
    /**
     * antialias mặc định tắt: viền tướng nằm sẵn trong kênh alpha của ảnh nên MSAA không làm đẹp hơn, mà tốn 4–8 ms mỗi khung trên card tích hợp.
     * @param {{antialias?: boolean, originY?: number, overlay?: boolean}} opts originY: đáy của dải thiết kế mà canvas phủ; overlay: lớp phủ, rảnh thì ẩn
     */
    constructor(canvas, designW = W, designH = H, { antialias = false, originY = 0, overlay = false } = {}) {
        this.canvas = canvas;
        // Vá lỗi runtime Spine 3.5.51:
        // 1. BlendMode.Screen trả về gl.ONE_MINUS_SRC_ALPHA thay vì gl.ONE_MINUS_SRC_COLOR
        //    khiến toàn bộ 235 slot blend="screen" (Duel Disk seffect_1211110, chiêu 1 Sesshomaru sanim_515091, ...) hiện viền/khung hộp vuông!
        // 2. SkeletonRenderer.draw vẫn skinning & đẩy đỉnh của slot có alpha = 0 lên GPU; bỏ qua slot ẩn giúp giảm mạnh tải CPU/GPU ở chiêu nhiều mesh (Kaguya/Yhwach).
        if (typeof spine !== 'undefined' && spine.webgl && !spine.webgl.__hvbvScreenBlendPatched) {
            const origDest = spine.webgl.getDestGLBlendMode;
            spine.webgl.getDestGLBlendMode = (glCtx, blendMode) => (
                blendMode === spine.BlendMode.Screen
                    ? glCtx.ONE_MINUS_SRC_COLOR
                    : origDest(glCtx, blendMode)
            );
            const SR = spine.webgl.SkeletonRenderer;
            if (SR?.prototype?.draw) {
                SR.prototype.draw = function drawSkippingInvisible(batcher, skeleton) {
                    const skAlpha = skeleton.color.a;
                    if (skAlpha <= 0.001) return;
                    const pma = this.premultipliedAlpha;
                    let blendMode = null;
                    const drawOrder = skeleton.drawOrder;
                    for (let i = 0, n = drawOrder.length; i < n; i++) {
                        const slot = drawOrder[i];
                        if (slot.color.a <= 0.001) continue;
                        const att = slot.getAttachment();
                        if (!att) continue;
                        if (att.color && att.color.a <= 0.001) continue;
                        let vertices = null;
                        let triangles = null;
                        let texture = null;
                        if (att instanceof spine.RegionAttachment) {
                            vertices = att.updateWorldVertices(slot, pma);
                            triangles = SR.QUAD_TRIANGLES;
                            texture = att.region?.renderObject?.texture || null;
                        } else if (att instanceof spine.MeshAttachment) {
                            vertices = att.updateWorldVertices(slot, pma);
                            triangles = att.triangles;
                            texture = att.region?.renderObject?.texture || null;
                        } else {
                            continue;
                        }
                        if (texture != null) {
                            const slotBlend = slot.data.blendMode;
                            if (slotBlend !== blendMode) {
                                blendMode = slotBlend;
                                batcher.setBlendMode(
                                    spine.webgl.getSourceGLBlendMode(this.gl, blendMode, pma),
                                    spine.webgl.getDestGLBlendMode(this.gl, blendMode),
                                );
                            }
                            batcher.draw(texture, vertices, triangles);
                        }
                    }
                };
            }
            spine.webgl.__hvbvScreenBlendPatched = true;
        }
        // Dùng Premultiplied Alpha (PMA = true) giống hệt Cocos2d-x gốc của APK:
        // 1. UNPACK_PREMULTIPLY_ALPHA_WEBGL = true nhân sẵn RGB*A khi nạp PNG → mọi pixel trong suốt mang rác RGB (71,112,76,0)
        //    đều về (0,0,0,0), triệt tiêu hoàn toàn khung xanh/xám trên slot screen/additive và viền xanh khi lọc tuyến tính.
        // 2. Kết hợp blendFuncSeparate giữ alpha canvas = dstA cho additive/screen/multiply để nền đen (0,0,0,255) hòa tan 100% lên nền trang.
        const gl = canvas.getContext('webgl', { alpha: true, premultipliedAlpha: true, antialias, depth: false });
        if (!gl || typeof spine === 'undefined') throw new Error('WebGL / runtime Spine không khả dụng');
        gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, true);
        // Runtime Spine 3.5.51 gửi đỉnh với cờ STATIC_DRAW dù dữ liệu đổi mỗi khung; trên Direct3D (card Intel) mỗi tướng mất khoảng 0,5 ms chỉ để tạo lại bộ đệm.
        const rawBufferData = gl.bufferData.bind(gl);
        gl.bufferData = (target, data) => rawBufferData(target, data, gl.STREAM_DRAW);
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
        this.mvp.ortho2d(0, originY, designW, designH);
        this.originY = originY;

        this.designW = designW;
        this.designH = designH;
        this.modelMat = new spine.webgl.Matrix4();
        this.actorMvp = new spine.webgl.Matrix4();
        this.assets = new spine.webgl.AssetManager(gl);
        if (!MAX_GFX) installTextureLoader(this.assets, gl, () => this.running);
        this.dataCache = new Map();
        this.resolvedDataCache = new Map();
        this.settledKeys = new Set(); // mẫu đã nạp xong (kể cả lỗi)
        this.failedKeys = new Set();
        this.wantedKeys = new Set(); // mẫu lượt dùng hiện tại (một trận) đã yêu cầu
        this.keyPages = new Map(); // mẫu → các ảnh của nó trên card đồ họa
        this.lastUse = new Map(); // mẫu → lượt dùng gần nhất
        this.useTurn = 0;
        this.actors = [];
        this.speed = 1;
        this.running = true;
        this._idleCleared = false;
        this.halfRate = false;
        this.skipTurn = false;
        this.covered = false; // màn chờ đang che kín: chỉ đẩy ảnh lên card đồ họa, không vẽ tướng
        this.onScreenFilled = null; // báo khi hiệu ứng che kín / thôi che kín sân (trận đấu ẩn thanh máu)
        this.screenFilled = false;
        this.coldTextures = [];
        this.hideWhenIdle = overlay; // lớp phủ rảnh thì ẩn (không trả bộ đệm) để trình duyệt khỏi ghép thêm một lớp toàn màn
        this.last = performance.now();
        this.sleepReasons = new Set();
        this.sleepSize = null;
        this.closeBy = 0;
        this.shownAt = -1000;
        this.shown = true;
        this.lazyTurn = 0;
        liveStages.add(this);
        kick();
    }

    /** Đổi dải thiết kế mà canvas phủ (điện thoại dài: trận đánh vẽ cao hơn mốc 1280). */
    setView(originY, designH) {
        this.mvp.ortho2d(0, originY, this.designW, designH);
        this.originY = originY;
        this.designH = designH;
    }

    /** Còn việc mà màn hình đang chờ: hiệu ứng chạy một lần có báo xong, hoặc mẫu đang nạp dở. */
    isBusy() {
        if (this.actors.some(a => !a.done && !a._loop && a._onComplete)) return true;
        const { loaded, total } = this.loadProgress();
        return loaded < total;
    }

    /** Có gì cần vẽ không: đang nghỉ, trống, hoặc nằm trong phần đang ẩn / đã gỡ khỏi trang thì không. */
    wantsFrame(now) {
        if (!this.running || this.sleepSize) return false;
        if (this.covered) return this.coldTextures.length > 0;
        if (!this.actors.length && !this.coldTextures.length && this._idleCleared) return false;
        if (now - this.shownAt > 200) {
            this.shownAt = now;
            this.shown = this.canvas.isConnected && (!this.canvas.checkVisibility || this.canvas.checkVisibility());
        }
        return this.shown || this.actors.some(a => !a.done && !a._loop && a._onComplete);
    }

    /** Ngừng vẽ và thu canvas về 1×1 để trả bộ đệm hình; ảnh đã nạp vẫn giữ nên thức dậy không phải tải lại. */
    suspend(reason) {
        if (!this.running) return;
        this.sleepReasons.add(reason);
        if (this.sleepSize) return;
        this.sleepSize = [this.canvas.width, this.canvas.height];
        this.canvas.width = 1;
        this.canvas.height = 1;
    }

    wake(reason) {
        this.sleepReasons.delete(reason);
        if (!this.running || !this.sleepSize || this.sleepReasons.size) return;
        [this.canvas.width, this.canvas.height] = this.sleepSize;
        this.sleepSize = null;
        this._idleCleared = false;
        this.last = performance.now();
        kick();
    }

    /** Nạp SkeletonData của dir+model (.json/.atlas/.png) — dùng cho cả tướng (sanim) và hiệu ứng (seffect). */
    async loadData(model, dir = GAME) {
        const key = dir + model;
        this.wantedKeys.add(key);
        this.lastUse.set(key, this.useTurn);
        if (this.dataCache.has(key)) return this.dataCache.get(key);
        const p = new Promise((resolve, reject) => {
            const base = key;
            this.assets.loadText(base + '.json');
            this.assets.loadText(base + '.atlas');
            const t0 = performance.now();
            const failed = (path) => { const e = this.assets.getErrors ? this.assets.getErrors() : null; return e && e[path]; };
            const step = () => {
                if (!this.running) return; // sân khấu đã đóng: dừng vòng chờ để GC thu hồi được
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
                this.keyPages.set(key, resolvedPages.map(pg => dir + pg));
                resolvedPages.forEach(pg => { if (this.assets.get(dir + pg) === undefined && !failed(dir + pg)) this.assets.loadTexture(dir + pg); });
                const waitPages = () => {
                    if (!this.running) return;
                    if (resolvedPages.some(pg => failed(dir + pg))) { reject(new Error('Không tải được ảnh ' + model)); return; }
                    if (!resolvedPages.every(pg => this.assets.get(dir + pg) !== undefined)) { requestAnimationFrame(waitPages); return; }
                    queueLoad(build); // dựng xương tốn 5–100 ms: chia qua các khung, không dồn nhiều mẫu vào một khung
                };
                const build = () => {
                    if (!this.running) return;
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
                        // Spine 3.5.51 lưu độ dài clip ở float32 nhưng mốc sự kiện ở float64: mốc trùng khung cuối thành "quá giờ" và bị bỏ
                        // (qishou của {Banned} Iori, back của 72 clip khác)
                        for (const an of skData.animations) {
                            for (const tl of an.timelines) {
                                if (tl instanceof spine.EventTimeline) tl.events.forEach((e) => { if (e) e.time = Math.fround(e.time); });
                            }
                        }
                        this.resolvedDataCache.set(key, skData);
                        for (const page of (atlas.pages || [])) if (page.texture) this.coldTextures.push(page.texture);
                        kick();
                        delete this.assets.assets[base + '.json']; // đã dựng xong, không giữ văn bản gốc trong RAM
                        delete this.assets.assets[base + '.atlas'];
                        resolve(skData);
                    } catch (e) {
                        reject(e);
                    }
                };
                waitPages();
            };
            step();
        });
        p.catch(() => { this.failedKeys.add(key); }).then(() => { this.settledKeys.add(key); });
        this.dataCache.set(key, p);
        return p;
    }

    /** Số mẫu đã nạp xong (kể cả mẫu lỗi) trên tổng số mẫu lượt dùng này đã yêu cầu. */
    loadProgress() {
        let loaded = 0;
        this.wantedKeys.forEach((k) => { if (this.settledKeys.has(k)) loaded += 1; });
        return { loaded, total: this.wantedKeys.size };
    }

    /** Bắt đầu lượt dùng mới trên cùng sân khấu: sân trống, tốc độ mặc định; mẫu đã nạp giữ nguyên, mẫu từng lỗi được thử lại. */
    beginTurn() {
        this.actors = [];
        this.speed = 1;
        this.halfRate = false;
        this.skipTurn = false;
        this.covered = false;
        this.onScreenFilled = null;
        this.screenFilled = false;
        this._idleCleared = false;
        this.useTurn += 1;
        this.wantedKeys.clear();
        this.failedKeys.forEach((k) => this.forget(k));
        this.failedKeys.clear();
        this.assets.errors = {};
    }

    /** Bỏ một mẫu đã nạp; ảnh dùng chung với mẫu khác thì giữ lại. */
    forget(key) {
        const pages = this.keyPages.get(key) || [];
        this.keyPages.delete(key);
        this.dataCache.delete(key);
        this.resolvedDataCache.delete(key);
        this.settledKeys.delete(key);
        this.lastUse.delete(key);
        const shared = new Set([...this.keyPages.values()].flat());
        pages.filter(path => !shared.has(path)).forEach((path) => {
            const texture = this.assets.assets[path];
            if (texture?.dispose) {
                this.coldTextures = this.coldTextures.filter(t => t !== texture);
                texture.dispose();
            }
            delete this.assets.assets[path];
        });
    }

    /** Đánh dấu mẫu còn cần cho lượt này dù chưa tới lúc dùng, để trim() không bỏ. */
    touch(key) {
        if (this.dataCache.has(key)) this.lastUse.set(key, this.useTurn);
    }

    textureBytes() {
        let bytes = 0;
        new Set([...this.keyPages.values()].flat()).forEach((path) => {
            const image = this.assets.assets[path]?._image;
            if (image) bytes += image.width * image.height * 4;
        });
        return bytes;
    }

    /** Dọn bớt mẫu cho tới khi ảnh trên card đồ họa ≤ limit byte: lâu không dùng bỏ trước; canDrop(key, turn) = false thì không đụng tới. */
    trim(limit, canDrop = () => true, dropFirst = () => false) {
        const keys = [...this.settledKeys]
            .filter(k => canDrop(k, this.lastUse.get(k)))
            .sort((a, b) => (Number(dropFirst(b)) - Number(dropFirst(a))) || (this.lastUse.get(a) - this.lastUse.get(b)));
        let bytes = this.textureBytes();
        while (bytes > limit && keys.length) {
            this.forget(keys.shift());
            bytes = this.textureBytes();
        }
        return bytes;
    }

    /** Chờ mọi mẫu đang nạp xong (kể cả mẫu lỗi). */
    settled() {
        return Promise.allSettled([...this.dataCache.values()]);
    }

    /** Vẽ một tam giác trong suốt cực nhỏ bằng ảnh vừa nạp: card đồ họa nhận ảnh ngay lúc này chứ không đợi tới lúc ra chiêu. */
    warmTexture() {
        const texture = this.coldTextures.shift();
        if (!texture) return;
        const y = this.originY;
        this.batcher.begin(this.shader);
        this.batcher.draw(texture, [0, y, 0, 0, 0, 0, 0, 0, 1, y, 0, 0, 0, 0, 1, 0, 0, y + 1, 0, 0, 0, 0, 0, 1], [0, 1, 2]);
        this.batcher.end();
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
        this.enlist(a);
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
    addEffect(data, anim, x, y, { scale = HERO_SCALE, flip = false, z = 5, onEvent = null, onComplete = null, loop = false, hold = false, rotation = 0, follow = null, ox = 0, oy = 0, skin = null, clipRect = null, rise = null, attach = false, copies = 1, points = null } = {}) {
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
            attach: attach && Boolean(follow), // vẽ sát tướng (z < 0: ngay sau lưng), tướng đứng trước che được
            copies, // số bản chồng khít nhau
            points: Array.isArray(points) && points.length > 1 ? points : null, // vẽ cùng 1 skeleton tại nhiều tọa độ (hit FX đa mục tiêu)
            rise: rise ? { duration: Math.max(0.2, Number(rise.duration) || 1), distance: Number(rise.distance) || 140, elapsed: 0 } : null,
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
        this.enlist(a);
        this._idleCleared = false;
        if (this.hideWhenIdle) this.canvas.style.visibility = '';
        return a;
    }

    /** Sân đang trống thì đồng hồ đã đứng: đặt lại để diễn hoạt mới bắt đầu đúng khung đầu. */
    enlist(a) {
        if (!this.actors.length) this.last = performance.now();
        this.actors.push(a);
        kick();
    }

    draw(a, dt) {
        if (a.follow) {
            if (a.follow.dead || a.follow.done) { a.done = true; return; }
            a.x = a.follow.x + (a.ox || 0);
            a.y = a.follow.y + (a.oy || 0);
            a.alpha = a.follow.alpha ?? 1;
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

        const gl = this.gl;
        const clip = Array.isArray(a.clipRect) && a.clipRect.length >= 4 ? a.clipRect : null;
        if (clip) {
            const cw = this.canvas.width;
            const ch = this.canvas.height;
            const sx0 = Math.max(0, Math.round((clip[0] / this.designW) * cw));
            const sy0 = Math.max(0, Math.round(((clip[1] - this.originY) / this.designH) * ch));
            const sw = Math.max(0, Math.round((clip[2] / this.designW) * cw));
            const sh = Math.max(0, Math.round((clip[3] / this.designH) * ch));
            gl.enable(gl.SCISSOR_TEST);
            gl.scissor(sx0, sy0, sw, sh);
        }
        if (a.points && a.points.length > 1) {
            // Tính đỉnh thế giới 1 lần duy nhất rồi vẽ lại ở từng tọa độ mục tiêu (tránh skinning lặp 5–6× ở Yhwach seffect_61503111015)
            const cmds = this._recCmds || (this._recCmds = []);
            const seenVerts = this._recSeen || (this._recSeen = new Set());
            cmds.length = 0;
            seenVerts.clear();
            const recorder = this._recorder || (this._recorder = {
                src: gl.SRC_ALPHA,
                dst: gl.ONE_MINUS_SRC_ALPHA,
                setBlendMode(src, dst) { this.src = src; this.dst = dst; },
                draw(texture, vertices, triangles) {
                    const verts = seenVerts.has(vertices) ? new Float32Array(vertices) : vertices;
                    seenVerts.add(vertices);
                    cmds.push({ texture, vertices: verts, triangles, src: this.src, dst: this.dst });
                },
            });
            recorder.src = gl.SRC_ALPHA;
            recorder.dst = gl.ONE_MINUS_SRC_ALPHA;
            this.renderer.draw(recorder, a.sk);
            if (cmds.length) {
                const copies = a.copies || 1;
                for (let p = 0; p < a.points.length; p++) {
                    m[12] = a.points[p][0];
                    m[13] = a.points[p][1];
                    this.actorMvp.set(this.mvp.values).multiply(this.modelMat);
                    this.shader.setUniform4x4f(spine.webgl.Shader.MVP_MATRIX, this.actorMvp.values);
                    this.batcher.begin(this.shader);
                    for (let c = copies; c > 0; c--) {
                        let lastSrc = -1;
                        let lastDst = -1;
                        for (let i = 0; i < cmds.length; i++) {
                            const cmd = cmds[i];
                            if (cmd.src !== lastSrc || cmd.dst !== lastDst) {
                                lastSrc = cmd.src;
                                lastDst = cmd.dst;
                                this.batcher.setBlendMode(lastSrc, lastDst);
                            }
                            this.batcher.draw(cmd.texture, cmd.vertices, cmd.triangles);
                        }
                    }
                    this.batcher.end();
                }
            }
            cmds.length = 0;
            seenVerts.clear();
        } else {
            this.shader.setUniform4x4f(spine.webgl.Shader.MVP_MATRIX, this.actorMvp.values);
            this.batcher.begin(this.shader);
            for (let i = a.copies || 1; i > 0; i--) this.renderer.draw(this.batcher, a.sk);
            this.batcher.end();
        }
        if (clip) gl.disable(gl.SCISSOR_TEST);
    }

    frame(now) {
        // Đang bị nền tối che (Tiếp Ứng tung chiêu): vẽ cách khung, nhường card đồ họa cho lớp trên. dt vẫn tính theo thời gian thật.
        this.skipTurn = this.halfRate && !this.skipTurn;
        if (this.skipTurn) return;
        if (isEco() && !this.covered && isBehindPopup(this.canvas, now)) {
            this.lazyTurn = (this.lazyTurn + 1) % 3;
            if (this.lazyTurn) return;
        }
        const dt = Math.max(0, Math.min(0.1, (now - this.last) / 1000)) * this.speed;
        this.last = now;
        if (this.covered) {
            if (this.coldTextures.length) {
                this.shader.bind();
                this.shader.setUniformi(spine.webgl.Shader.SAMPLER, 0);
                this.shader.setUniform4x4f(spine.webgl.Shader.MVP_MATRIX, this.mvp.values);
                while (this.coldTextures.length) this.warmTexture();
                this.shader.unbind();
            }
            return;
        }
        this.actors = this.actors.filter(a => !a.done);
        if (this.actors.length === 0 && this.screenFilled) this.setScreenFilled(false);
        if (this.actors.length === 0 && !this.coldTextures.length) {
            if (!this._idleCleared) {
                const gl = this.gl;
                gl.viewport(0, 0, this.canvas.width, this.canvas.height);
                gl.clearColor(0, 0, 0, 0);
                gl.clear(gl.COLOR_BUFFER_BIT);
                this._idleCleared = true;
                if (this.hideWhenIdle) this.canvas.style.visibility = 'hidden';
            }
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
        if (this.coldTextures.length) {
            this.shader.setUniform4x4f(spine.webgl.Shader.MVP_MATRIX, this.mvp.values);
            this.warmTexture();
        }
        const worn = new Map();
        const fx = this.actors.filter((a) => {
            if (a.kind !== 'fx') return false;
            if (!a.attach) return true;
            if (!worn.has(a.follow)) worn.set(a.follow, []);
            worn.get(a.follow).push(a);
            return false;
        });
        fx.filter(a => a.z < 0).sort((p, q) => p.z - q.z).forEach(a => this.draw(a, dt));
        // Tướng: theo z-order tăng dần (người đang tung chiêu z=10 đứng trước), cùng z thì hàng trên vẽ trước
        this.actors.filter(a => a.kind === 'hero')
            .sort((p, q) => ((p.z || 0) - (q.z || 0)) || (q.y - p.y))
            .forEach((a) => {
                const own = worn.get(a);
                if (!own) { this.draw(a, dt); return; }
                worn.delete(a);
                own.sort((p, q) => p.z - q.z);
                own.forEach((e) => { if (e.z < 0) this.draw(e, dt); });
                this.draw(a, dt);
                own.forEach((e) => { if (e.z >= 0) this.draw(e, dt); });
            });
        worn.forEach(list => list.forEach((e) => { e.done = true; })); // tướng đã rời sân
        fx.filter(a => a.z >= 0).sort((p, q) => p.z - q.z).forEach(a => this.draw(a, dt));
        this.shader.unbind();
        if (this.onScreenFilled) this.setScreenFilled(fx.some(a => a.z >= 0 && this.isCoveringScreen(a)));
    }

    setScreenFilled(on) {
        if (on === this.screenFilled) return;
        this.screenFilled = on;
        this.onScreenFilled?.(on);
    }

    /** Kiểm tra thuần CPU xem hiệu ứng có slot bình thường, không trong suốt đang phủ kín sân không (không gọi gl.readPixels gây nghẽn GPU). */
    isCoveringScreen(a) {
        if (a.done || a.hidden || a.alpha < 0.95 || a._loop) return false;
        const drawOrder = a.sk?.drawOrder;
        if (!drawOrder) return false;
        const skAlpha = a.sk.color.a;
        if (skAlpha < 0.95) return false;
        const sx = a.scale * a.sx * (a.flip ? -1 : 1);
        const sy = a.scale;
        const ax = a.x;
        const ay = a.y;
        const minCoverW = this.designW * 0.92;
        const minCoverH = this.designH * 0.65;
        for (let i = 0, n = drawOrder.length; i < n; i++) {
            const slot = drawOrder[i];
            if (slot.data.blendMode !== spine.BlendMode.Normal) continue;
            if (slot.color.a * skAlpha < 0.92) continue;
            const att = slot.getAttachment();
            if (!att) continue;
            if (att.color && att.color.a * slot.color.a * skAlpha < 0.92) continue;
            let verts = null;
            if (att instanceof spine.RegionAttachment) verts = att.vertices;
            else if (att instanceof spine.MeshAttachment) verts = att.worldVertices;
            if (!verts || verts.length < 32) continue;
            let minX = Infinity;
            let maxX = -Infinity;
            let minY = Infinity;
            let maxY = -Infinity;
            for (let v = 0; v < verts.length; v += 8) {
                const vx = ax + verts[v] * sx;
                const vy = ay + verts[v + 1] * sy;
                if (vx < minX) minX = vx;
                if (vx > maxX) maxX = vx;
                if (vy < minY) minY = vy;
                if (vy > maxY) maxY = vy;
            }
            if ((maxX - minX) >= minCoverW && (maxY - minY) >= minCoverH
                && minX <= 40 && maxX >= this.designW - 40 && minY <= 350 && maxY >= 980) {
                return true;
            }
        }
        return false;
    }

    dispose() {
        if (!this.running) return;
        this.running = false;
        liveStages.delete(this);
        try { this.assets.dispose(); } catch { /* bỏ qua */ }
        this.actors = [];
        this.coldTextures = [];
        this.dataCache.clear();
        this.resolvedDataCache.clear();
        // Trả bộ nhớ GPU ngay thay vì chờ GC: mỗi context 1080×1920 giữ hàng trăm MB nếu trận sau mở trước khi GC chạy.
        // Mọi màn đều tạo canvas mới cho sân khấu mới, không dùng lại canvas đã dispose.
        try { this.gl.getExtension('WEBGL_lose_context')?.loseContext(); } catch { /* bỏ qua */ }
        this.canvas.width = 1;
        this.canvas.height = 1;
    }
}

// ---- Giữ sân khấu trận đấu giữa các trận (như SkeletonCache / TextureCache của bản gốc): đội của bạn không phải nạp lại từ đầu.
// Bản gốc dọn khi ảnh vượt khoảng 2 GB; trình duyệt trên điện thoại chịu ít hơn nhiều nên đặt mức thấp.
const KEEP_BYTES = (LOW_GFX ? 160 : 384) * 1024 * 1024;
// Đang xem đối thủ: cho giữ thêm đội địch, vì vào trận cũng cần đúng chừng đó. Đánh xong lại dọn về KEEP_BYTES.
const WARM_BYTES = (LOW_GFX ? 256 : 512) * 1024 * 1024;
const KEEP_MS = 30 * 60 * 1000;
let parked = null;
let parkedTimer = 0;
let inBattle = false;
let teamKeys = new Set(); // mẫu của đội mình: bỏ sau cùng khi thiếu chỗ

function dropParked() {
    clearTimeout(parkedTimer);
    parked?.dispose();
    parked = null;
}

/** Lấy sân khấu cho một trận: dùng lại sân khấu đang giữ nếu còn sống, không thì tạo mới. */
export function takeBattleStage(width, height) {
    clearTimeout(parkedTimer);
    inBattle = true;
    const old = parked;
    parked = null;
    // Android có thể thu hồi WebGL khi app nằm nền lâu: bỏ và tạo lại
    if (old?.running && !old.gl.isContextLost()) {
        old.beginTurn();
        old.sleepReasons.clear();
        old.sleepSize = [width, height];
        old.wake('parked');
        return old;
    }
    old?.dispose();
    const canvas = document.createElement('canvas');
    canvas.width = width;
    canvas.height = height;
    return new SpineStage(canvas);
}

/**
 * Mượn sân khấu cho đúng một trận. Sau end(), việc còn dở của trận cũ (hiệu ứng đang chờ nạp…) không chạm được vào sân khấu nữa,
 * nếu không chúng sẽ hiện lạc sang trận sau.
 */
export function openStageSession(core) {
    let ended = false;
    const afterEnd = {
        loadData: () => new Promise(() => {}), // như sân khấu đã đóng: không bao giờ xong
        addEffect: () => null,
        getCachedData: () => null,
        swapActorData: () => false,
        addActor: (...args) => {
            const actor = core.addActor(...args);
            core.actors = core.actors.filter(a => a !== actor);
            return actor;
        },
    };
    const stage = new Proxy(core, {
        get(target, name) {
            if (ended && afterEnd[name]) return afterEnd[name];
            const value = target[name];
            return typeof value === 'function' ? value.bind(target) : value;
        },
        set(target, name, value) {
            if (!ended) target[name] = value;
            return true;
        },
    });
    return { stage, core, end() { ended = true; } };
}

/** Bỏ mẫu của các trận trước nếu cộng với trận này vượt mức giữ. Mẫu trận này đang dùng không bị đụng tới. */
export function trimBattleStage(stage) {
    stage.trim(KEEP_BYTES, (key, turn) => turn !== stage.useTurn);
}

function park(stage) {
    dropParked();
    stage.suspend('parked');
    stage.canvas.remove();
    parked = stage;
    parkedTimer = setTimeout(dropParked, KEEP_MS);
}

/** Cất sân khấu sau trận: gỡ khỏi màn hình, ngừng vẽ, chỉ giữ ảnh trong mức cho phép (bỏ mẫu không thuộc đội mình trước). */
export function parkBattleStage(stage, ownKeys) {
    inBattle = false;
    if (!stage.running) return;
    if (stage.gl.isContextLost()) { stage.dispose(); return; }
    teamKeys = ownKeys;
    stage.actors = [];
    stage.trim(KEEP_BYTES, () => true, k => !teamKeys.has(k));
    park(stage);
}

/**
 * Nạp trước vào sân khấu đang cất, lúc người chơi còn ở sảnh hoặc đang xem đối thủ. Dừng ngay khi trận bắt đầu (trận tự nạp nốt).
 * @param {[string, string][]} items [thư mục, mẫu] theo thứ tự ưu tiên
 */
export async function warmBattleStage(items, { team = false } = {}) {
    if (inBattle || !items.length || typeof spine === 'undefined') return;
    if (parked && (!parked.running || parked.gl.isContextLost())) dropParked();
    if (!parked) {
        const canvas = document.createElement('canvas');
        canvas.width = 1;
        canvas.height = 1;
        try { park(new SpineStage(canvas)); } catch { return; }
    }
    const stage = parked;
    if (team) teamKeys = new Set(items.map(([dir, model]) => dir + model));
    stage.useTurn += 1;
    const queue = [...items];
    const wanted = new Set(items.map(([dir, model]) => dir + model));
    const lane = async () => {
        while (queue.length && parked === stage) {
            if (stage.textureBytes() > WARM_BYTES * 0.9
                && stage.trim(WARM_BYTES * 0.6, k => !teamKeys.has(k) && !wanted.has(k)) > WARM_BYTES * 0.9) return; // hết chỗ: phần còn lại để trận tự nạp
            const [dir, model] = queue.shift();
            await stage.loadData(model, dir).catch(() => null);
        }
    };
    await Promise.all(Array.from({ length: LOW_GFX && team ? 2 : 4 }, lane));
}

/** Gắn một lớp canvas Spine UI 720×1280 trong suốt lên màn CSB để phát các uieffect_* gốc của APK. */
export function createUiSpineOverlay(rootEl, zIndex = 18, resScale = 1.0, stageOpts = {}) {
    if (!rootEl || typeof spine === 'undefined') return null;
    const canvas = document.createElement('canvas');
    const dpr = canvasRatio({ overlay: Boolean(stageOpts.overlay) });
    // band = [đáy, cao]: chỉ phủ một dải ngang của khung 720×1280 (cắt cảnh tuyệt kỹ), đỡ hai canvas toàn màn
    const [bandY, bandH] = stageOpts.band || [0, H];
    canvas.width = Math.round(W * dpr * resScale);
    canvas.height = Math.round(bandH * dpr * resScale);
    canvas.style.cssText = `position:absolute;left:0;bottom:${bandY}px;width:${W}px;height:${bandH}px;pointer-events:none;z-index:${zIndex}`;
    rootEl.appendChild(canvas);
    let stage = null;
    try {
        stage = new SpineStage(canvas, W, bandH, { ...stageOpts, originY: bandY });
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
            kick();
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

