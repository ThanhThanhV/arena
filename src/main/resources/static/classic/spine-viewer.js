// Classic HVBV — trình xem Spine 3.5 của tướng gốc (giai đoạn 1: nền PixiJS/Spine).
// Dữ liệu tướng: /assets/hvbv-pack/classic/heroes.json (sinh bằng art-src/tools/hvbv_classic_data.py)
// Tài nguyên gốc: /classic-game/res/sanim/* (Spring map tới thư mục APK đã giải nén, xem academy.classic.game-dir)
/* global spine */

const GAME = '/classic-game/res/sanim/';
const RACE = { 1: 'Phong', 2: 'Lôi', 3: 'Hỏa', 4: 'Thủy', 5: 'Quang', 6: 'Ám' };

const listEl = document.getElementById('list');
const barEl = document.getElementById('bar');
const infoEl = document.getElementById('info');
const msgEl = document.getElementById('msg');
const qEl = document.getElementById('q');
const canvas = document.getElementById('cv');

const gl = canvas.getContext('webgl', { alpha: false, premultipliedAlpha: false });
if (!gl || typeof spine === 'undefined') {
    msgEl.textContent = !gl ? 'Trình duyệt không hỗ trợ WebGL.' : 'Thiếu runtime Spine (hvbv-pack/vendor/spine-webgl-3.5.51.js).';
    throw new Error('spine/webgl unavailable');
}

const shader = spine.webgl.Shader.newColoredTextured(gl);
const batcher = new spine.webgl.PolygonBatcher(gl);
const renderer = new spine.webgl.SkeletonRenderer(gl);
const mvp = new spine.webgl.Matrix4();
const assets = new spine.webgl.AssetManager(gl);

const cur = { hero: null, model: null, skeleton: null, state: null, bounds: null, anim: null, speed: 1, pma: false, lastEntry: null }; // texture gốc KHÔNG nhân sẵn alpha (bật sẽ viền xanh)
let heroes = [];
let last = performance.now();

function setMsg(text) {
    msgEl.textContent = text || '';
    msgEl.style.display = text ? 'grid' : 'none';
}

/** Bộ nạp attachment bỏ qua vùng ảnh không có trong atlas (một số mẫu gốc tham chiếu hiệu ứng ở atlas khác). */
function tolerantLoader(atlas) {
    const loader = new spine.AtlasAttachmentLoader(atlas);
    const region = loader.newRegionAttachment.bind(loader);
    const mesh = loader.newMeshAttachment.bind(loader);
    loader.newRegionAttachment = (skin, name, path) => (atlas.findRegion(path) ? region(skin, name, path) : null);
    loader.newMeshAttachment = (skin, name, path) => (atlas.findRegion(path) ? mesh(skin, name, path) : null);
    return loader;
}

const TEXTURE_ALIASES = { 'sanim_525171.png': 'gojo.png' };
function extractAtlasPages(atlasText) {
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

function loadModel(model) {
    return new Promise((resolve, reject) => {
        const base = GAME + model;
        const files = [base + '.json', base + '.atlas'];
        if (assets.get(base + '.json') === undefined) {
            assets.loadText(base + '.json');
            assets.loadText(base + '.atlas');
        }
        const started = performance.now();
        const wait = () => {
            if (assets.hasErrors()) {
                reject(new Error(JSON.stringify(assets.getErrors())));
                return;
            }
            if (!files.every(f => assets.get(f) !== undefined)) {
                if (performance.now() - started > 20000) { reject(new Error('Hết thời gian tải ' + model)); return; }
                requestAnimationFrame(wait);
                return;
            }
            // Atlas: tải đúng các trang ảnh (trước dòng size:) và ánh xạ alias tên file (vd: sanim_525171.png → gojo.png)
            const atlasText = assets.get(base + '.atlas');
            const pages = extractAtlasPages(atlasText).map(p => TEXTURE_ALIASES[p] || p);
            pages.forEach(p => { if (assets.get(GAME + p) === undefined) assets.loadTexture(GAME + p); });
            const waitPages = () => {
                if (assets.hasErrors()) { reject(new Error(JSON.stringify(assets.getErrors()))); return; }
                if (!pages.every(p => assets.get(GAME + p) !== undefined)) { requestAnimationFrame(waitPages); return; }
                const atlas = new spine.TextureAtlas(atlasText, (path) => assets.get(GAME + (TEXTURE_ALIASES[path] || path)));
                const json = new spine.SkeletonJson(tolerantLoader(atlas));
                resolve(json.readSkeletonData(assets.get(base + '.json')));
            };
            waitPages();
        };
        wait();
    });
}

function computeBounds(skeleton, data) {
    // Gộp khung bao qua vài thời điểm của mọi động tác để camera không cắt mất vũ khí / hiệu ứng
    const offset = new spine.Vector2();
    const size = new spine.Vector2();
    let minX = Infinity, minY = Infinity, maxX = -Infinity, maxY = -Infinity;
    const st = new spine.AnimationState(new spine.AnimationStateData(data));
    const idle = data.findAnimation('holdon') || data.animations[0] || null;
    const anims = [idle];
    for (const a of anims) {
        const steps = a ? 6 : 1;
        for (let i = 0; i < steps; i++) {
            skeleton.setToSetupPose();
            if (a) {
                st.setAnimation(0, a.name, false);
                st.update(a.duration * i / steps);
                st.apply(skeleton);
            }
            skeleton.updateWorldTransform();
            skeleton.getBounds(offset, size);
            if (!isFinite(offset.x) || size.x <= 0) continue;
            minX = Math.min(minX, offset.x); minY = Math.min(minY, offset.y);
            maxX = Math.max(maxX, offset.x + size.x); maxY = Math.max(maxY, offset.y + size.y);
        }
    }
    skeleton.setToSetupPose();
    if (!isFinite(minX)) return { x: -200, y: -50, w: 400, h: 500 };
    return { x: minX, y: minY, w: maxX - minX, h: maxY - minY };
}

async function showModel(hero, model) {
    cur.hero = hero;
    cur.model = model;
    cur.skeleton = null;
    setMsg('Đang tải ' + model + '…');
    renderBar();
    try {
        const data = await loadModel(model);
        if (cur.model !== model) return;
        const skeleton = new spine.Skeleton(data);
        cur.bounds = computeBounds(skeleton, data);
        cur.state = new spine.AnimationState(new spine.AnimationStateData(data));
        cur.state.data.defaultMix = 0;
        cur.skeleton = skeleton;
        cur.lastEntry = null;
        const names = data.animations.map(a => a.name);
        cur.anim = names.includes('holdon') ? 'holdon' : (names[0] || null);
        if (cur.anim) {
            skeleton.setToSetupPose();
            cur.lastEntry = cur.state.setAnimation(0, cur.anim, true);
        }
        setMsg('');
        renderBar();
    } catch (e) {
        setMsg('Không tải được ' + model + ': ' + e.message);
    }
}

function play(name) {
    if (!cur.state) return;
    cur.anim = name;
    const loop = name === 'holdon' || name === 'move';
    cur.state.setAnimation(0, name, loop);
    if (!loop) cur.state.addAnimation(0, 'holdon', true, 0);
    renderBar();
}

function renderBar() {
    const h = cur.hero;
    barEl.innerHTML = '';
    if (!h) return;
    if (h.models.length > 1) {
        const lab = document.createElement('label');
        lab.textContent = 'Skin';
        const sel = document.createElement('select');
        h.models.forEach(m => {
            const o = document.createElement('option');
            o.value = m;
            o.textContent = m;
            o.selected = m === cur.model;
            sel.appendChild(o);
        });
        sel.onchange = () => showModel(h, sel.value);
        lab.appendChild(sel);
        barEl.appendChild(lab);
    }
    if (cur.skeleton) {
        cur.skeleton.data.animations.forEach(a => {
            const b = document.createElement('button');
            b.textContent = a.name;
            b.className = a.name === cur.anim ? 'on' : '';
            b.onclick = () => play(a.name);
            barEl.appendChild(b);
        });
    }
    const sp = document.createElement('label');
    sp.innerHTML = 'Tốc độ <select><option>0.25</option><option>0.5</option><option selected>1</option><option>2</option></select>';
    sp.querySelector('select').value = String(cur.speed);
    sp.querySelector('select').onchange = (e) => { cur.speed = Number(e.target.value); };
    barEl.appendChild(sp);
    const pm = document.createElement('label');
    pm.innerHTML = `<input type="checkbox" ${cur.pma ? 'checked' : ''}> Alpha nhân sẵn`;
    pm.querySelector('input').onchange = (e) => { cur.pma = e.target.checked; };
    barEl.appendChild(pm);
    infoEl.textContent = `${h.name} • #${h.id} • ${h.star}★ • ${RACE[h.race] || 'Hệ ' + h.race} • ${h.typeShow || ''}`
        + (cur.skeleton ? ` • ${cur.skeleton.data.animations.length} động tác` : '');
}

function renderList() {
    const q = qEl.value.trim().toLowerCase();
    listEl.innerHTML = '';
    heroes.filter(h => !q || String(h.id).includes(q) || (h.name || '').toLowerCase().includes(q)).forEach(h => {
        const el = document.createElement('div');
        el.className = 'hero' + (cur.hero === h ? ' active' : '');
        el.innerHTML = `<span>${h.name}</span><small>${h.star}★ · ${RACE[h.race] || h.race} · ${h.models.length} mẫu</small>`;
        el.onclick = () => { showModel(h, h.models[0]); renderList(); };
        listEl.appendChild(el);
    });
}

function resize() {
    const dpr = Math.min(2, window.devicePixelRatio || 1);
    const w = Math.round(canvas.clientWidth * dpr);
    const hgt = Math.round(canvas.clientHeight * dpr);
    if (canvas.width !== w || canvas.height !== hgt) {
        canvas.width = w;
        canvas.height = hgt;
    }
}

function frame(now) {
    const dt = Math.min(0.1, (now - last) / 1000);
    last = now;
    resize();
    gl.viewport(0, 0, canvas.width, canvas.height);
    gl.clearColor(0.08, 0.086, 0.145, 1);
    gl.clear(gl.COLOR_BUFFER_BIT);
    const sk = cur.skeleton;
    if (sk) {
        cur.state.update(dt * cur.speed);
        const tr = cur.state.tracks[0];
        if (tr && tr !== cur.lastEntry) {
            cur.lastEntry = tr;
            sk.setToSetupPose();
        }
        cur.state.apply(sk);
        sk.updateWorldTransform();
        const b = cur.bounds;
        const pad = 1.9; // chừa chỗ cho hiệu ứng kỹ năng tràn ra ngoài thân
        const scale = Math.min(canvas.width / (b.w * pad), canvas.height / (b.h * pad));
        const cx = b.x + b.w / 2;
        const cy = b.y + b.h / 2;
        const vw = canvas.width / scale;
        const vh = canvas.height / scale;
        mvp.ortho2d(cx - vw / 2, cy - vh / 2, vw, vh);
        shader.bind();
        shader.setUniformi(spine.webgl.Shader.SAMPLER, 0);
        shader.setUniform4x4f(spine.webgl.Shader.MVP_MATRIX, mvp.values);
        batcher.begin(shader);
        renderer.premultipliedAlpha = cur.pma;
        renderer.draw(batcher, sk);
        batcher.end();
        shader.unbind();
    }
    requestAnimationFrame(frame);
}

qEl.oninput = renderList;
window.addEventListener('resize', resize);

(async () => {
    try {
        const res = await fetch('/assets/hvbv-pack/classic/heroes.json', { cache: 'no-cache' });
        if (!res.ok) throw new Error('HTTP ' + res.status);
        heroes = (await res.json()).heroes || [];
    } catch (e) {
        setMsg('Chưa có dữ liệu tướng gốc (/assets/hvbv-pack/classic/heroes.json). Chạy art-src/tools/hvbv_classic_data.py.');
        return;
    }
    const first = heroes.find(h => h.id === 42502) || heroes[0];
    const probe = first ? await fetch(GAME + first.models[0] + '.atlas', { method: 'HEAD' }).catch(() => null) : null;
    if (!probe || !probe.ok) {
        setMsg('Server chưa trỏ tới thư mục game gốc. Đặt ACADEMY_CLASSIC_GAME_DIR (run-local.ps1) rồi khởi động lại.');
        renderList();
        return;
    }
    renderList();
    if (first) { showModel(first, first.models[0]); renderList(); }
    requestAnimationFrame(frame);
})();
