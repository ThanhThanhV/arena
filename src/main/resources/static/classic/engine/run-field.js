// Sân treo máy: nền chạy ngang, đội hình chạy và đánh quái liên tục. Dùng cho Ra Trận (UIHook) và Thợ Săn × Thí Luyện (UIHookHunter),
// hai màn có cùng Panel_hero_1..18. field: { host (có lớp "rf"), running, foes: ['sanim_…'], stage, heroes, fxLayer, closed }.
/* global spine */
import { GameApi } from '../core/api.js';
import { canvasRatio, nextFrame } from './perf.js';
import { FX_DIR, SpineStage, loadEffects } from './spine-stage.js';

const W = 720;
const H = 1280;
const SCROLL_W = 2180;
// Panel_hero_1..18 của UIHook.csb (chân tướng): 1–9 phe mình (cột trước → sau, hàng trên → dưới), 10–18 quái
const SLOTS = {
    1: [257, 706], 2: [257, 604], 3: [257, 502], 4: [155, 706], 5: [155, 604], 6: [155, 502], 7: [54, 706], 8: [54, 604], 9: [54, 502],
    10: [462, 706], 11: [462, 604], 12: [462, 502], 13: [565, 706], 14: [565, 604], 15: [565, 502], 16: [668, 706], 17: [668, 604], 18: [668, 502],
};
const CSS = `
.rf [data-n="Panel_down"],.rf [data-n="Panel_up"]{animation:hkScroll 26s linear infinite}
.rf [data-n="Panel_up"]{animation-duration:40s}
.rf.hk-stop [data-n="Panel_down"],.rf.hk-stop [data-n="Panel_up"]{animation-play-state:paused}
@keyframes hkScroll{from{translate:0 0}to{translate:-${SCROLL_W}px 0}}
.hk-dmg{position:absolute;width:120px;margin-left:-60px;text-align:center;font:900 26px system-ui;color:#ffe14a;pointer-events:none;
  text-shadow:0 0 3px #000,2px 2px 0 #000;animation:hkUp .9s ease-out forwards}
@keyframes hkUp{0%{transform:translateY(0) scale(.6);opacity:0}20%{transform:translateY(-8px) scale(1.1);opacity:1}100%{transform:translateY(-60px);opacity:0}}`;

const sleep = (ms) => new Promise(r => setTimeout(r, ms));

/** Dựng canvas và lớp số sát thương vào Panel_run. */
export function createField(field, run) {
    if (typeof spine === 'undefined') return false;
    if (!document.getElementById('rf-css')) {
        const st = document.createElement('style');
        st.id = 'rf-css';
        st.textContent = CSS;
        document.head.appendChild(st);
    }
    const canvas = document.createElement('canvas');
    const dpr = canvasRatio();
    canvas.width = Math.round(W * dpr);
    canvas.height = Math.round(H * dpr);
    canvas.style.cssText = `position:absolute;left:0;bottom:0;width:${W}px;height:${H}px;pointer-events:none`;
    run.insertBefore(canvas, run.firstChild);
    const fxLayer = document.createElement('div');
    fxLayer.style.cssText = `position:absolute;left:0;bottom:0;width:${W}px;height:${H}px;pointer-events:none`;
    run.appendChild(fxLayer);
    field.fxLayer = fxLayer;
    try { field.stage = new SpineStage(canvas); } catch { return false; }
    return true;
}

/** (Nạp lại) đội hình đang lưu lên sân chạy. */
export async function loadTeam(field) {
    const stage = field.stage;
    if (!stage) return;
    (field.heroes || []).forEach(({ a }) => { a.done = true; });
    const [collection, formation] = await Promise.all([
        GameApi.getOriginalHeroCollection(), GameApi.getOriginalHeroFormation()
    ]);
    const fx = await loadEffects();
    const byInstanceId = new Map();
    (collection.heroes || []).forEach(entry => {
        (entry.instances || []).forEach(instance => {
            const id = Number(instance.instanceId ?? instance.id);
            if (Number.isSafeInteger(id) && id > 0) {
                byInstanceId.set(id, {
                    ...entry.source,
                    originalHeroId: entry.originalHeroId,
                    activeModelId: instance.selectedModelId || entry.source?.modelId,
                });
            }
        });
    });
    const team = (formation.slots || [])
        .filter(slot => slot.originalHeroInstanceId && byInstanceId.has(Number(slot.originalHeroInstanceId)))
        .map(slot => ({
            cell: slot.gridCell ?? slot.slotIndex,
            hero: byInstanceId.get(Number(slot.originalHeroInstanceId))
        }));
    const heroes = [];
    await Promise.all(team.map(async ({ cell, hero }) => {
        const activeModel = hero.activeModelId || hero.modelId;
        const model = `sanim_${activeModel}`;
        try {
            const data = await stage.loadData(model);
            const [x, y] = SLOTS[Math.max(0, Math.min(8, cell)) + 1];
            const a = stage.addActor(data, x, y, false);
            a.st.setAnimation(0, data.findAnimation('move') ? 'move' : 'holdon', true);
            const heroId = Math.floor(Number(String(activeModel).split('_')[0]) / 10);
            heroes.push({ a, perf: (fx[activeModel] || fx[heroId] || {}).att || fx.basic || {} });
        } catch { /* thiếu mẫu: bỏ qua */ }
    }));
    if (field.closed) return;
    field.heroes = heroes;
}

/** Vòng treo máy: chạy → quái vào → đánh → chạy tiếp, tới khi field.closed. */
export async function runField(h) {
    const waitRun = async (ms) => { const t = performance.now(); while (!h.closed && (performance.now() - t < ms || !h.running)) await sleep(100); };
    for (;;) {
        // chạy
        h.host.classList.remove('hk-stop');
        h.heroes.forEach(({ a }) => a.st.setAnimation(0, a.data.findAnimation('move') ? 'move' : 'holdon', true));
        await waitRun(5000);
        // gặp quái: quái chạy vào từ phải
        const n = Math.min(3, Math.max(1, h.foes.length));
        const enemies = [];
        if (h.closed) return;
        for (let i = 0; i < n; i++) {
            try {
                const data = await h.stage.loadData(h.foes[i % h.foes.length]);
                const [x, y] = SLOTS[10 + i];
                const e = h.stage.addActor(data, x + 320, y, true);
                e.st.setAnimation(0, data.findAnimation('move') ? 'move' : 'holdon', true);
                e.hp = 3;
                enemies.push(e);
            } catch { /* bỏ qua */ }
        }
        // Quái chạy vào trong 2,1 giây như trước, cập nhật mỗi khung; tạm dừng khi rời màn (h.running = false)
        for (let done = 0, last = performance.now(); done < 2100 && !h.closed;) {
            await nextFrame();
            const now = performance.now();
            if (h.running) done = Math.min(2100, done + Math.min(100, now - last));
            last = now;
            enemies.forEach(e => { e.x = e.homeX - 320 * (done / 2100); });
        }
        h.host.classList.add('hk-stop');
        enemies.forEach(e => { e.st.setAnimation(0, 'holdon', true); });
        h.heroes.forEach(({ a }) => a.st.setAnimation(0, 'holdon', true));
        // đánh: mỗi tướng ra đòn, trúng đòn ở sự kiện faqi/chufa gốc
        for (let round = 0; round < 2 && enemies.some(e => !e.dead); round++) {
            for (const hero of h.heroes) {
                const alive = enemies.filter(e => !e.dead);
                if (!alive.length) break;
                const target = alive[Math.floor(Math.random() * alive.length)];
                hit(h, hero, target);
                await waitRun(650);
            }
        }
        enemies.filter(e => !e.dead).forEach(e => kill(h, e));
        h.heroes.forEach(({ a }) => { if (a.data.findAnimation('win')) { a.st.setAnimation(0, 'win', false); a.st.addAnimation(0, 'holdon', true, 0); } });
        await waitRun(1600);
        enemies.forEach(e => { e.done = true; });
        if (h.closed) return;
    }
}

function hit(h, hero, target) {
    const a = hero.a;
    if (!a.data.findAnimation('att')) return;
    a.st.setAnimation(0, 'att', false);
    a.st.addAnimation(0, 'holdon', true, 0);
    let done = false;
    const land = () => {
        if (done) return;
        done = true;
        const pf = hero.perf;
        if (pf && pf.hit) {
            const [id, z, idx] = pf.hit;
            const hy = pf.ht === 2 ? target.y : (pf.ht === 3 ? target.y + (target.h || 140) * 0.85 : target.y + (target.h || 140) * 0.5);
            h.stage.loadData(`seffect_${id}`, FX_DIR)
                .then(d => h.stage.addEffect(d, `animation_${idx}`, target.x, hy, { scale: a.scale || 0.3, flip: false, z: z < 0 ? z : 15 }))
                .catch(() => {});
        }
        if (target.dead) return;
        target.st.setAnimation(0, 'behit', false);
        target.st.addAnimation(0, 'holdon', true, 0);
        const num = document.createElement('div');
        num.className = 'hk-dmg';
        num.textContent = `-${Math.round(300 + Math.random() * 900)}`;
        num.style.left = `${target.x}px`;
        num.style.bottom = `${target.y + 120}px`;
        h.fxLayer.appendChild(num);
        setTimeout(() => num.remove(), 950);
        target.hp -= 1;
        if (target.hp <= 0) kill(h, target);
    };
    const listener = { event: (_e, ev) => { if (/^(faqi|chufa)/.test(ev.data.name)) land(); } };
    a.st.addListener(listener);
    setTimeout(() => { land(); a.st.removeListener(listener); }, 900);
}

function kill(h, e) {
    if (e.dead) return;
    e.dead = true;
    if (e.data.findAnimation('death')) e.st.setAnimation(0, 'death', false);
    (async () => { await sleep(600); for (let i = 10; i >= 0; i--) { e.alpha = i / 10; await sleep(30); } })();
}
