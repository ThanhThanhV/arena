// Classic — Dẫn đường tân thủ theo Nhiệm Vụ Chính: thanh nhiệm vụ ở Thành Chính (UICity.lua:drawTask),
// lời thoại Emi (UIGuide.csb) và bàn tay chỉ nút (UIWeakGuide.lua, uieffect_61).
import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { GameApi } from './api.js';
import { openRewardModal } from './confirm.js';
import { createGuideOffBox, isGuideActive, isGuideCompleted, isGuideEnabled, loadGuideState, markGuideCompleted, setGuideGate } from './guide.js';
import { loadTeam, pickGrowth } from './journey-growth.js';
import { EXTRA_LESSONS, LOSE_TALK, TASK_TALK, named, routeFor, shown } from './journey-routes.js';
import { fmtCompact, refreshState, showToast, withActionLock } from './state.js';

const FX_SHEET = '/classic-game/res/uieffect/uieffect_61.png';
const SKIP_IMG = '/classic-game/res/icon/UIMain/guide_jump.png';
const LAST_AUTO_STAGE = 30; // chỉ tự dẫn người chưa qua ải 30; sau đó bấm thanh nhiệm vụ mới dẫn
const SKIP_AFTER_MS = 4000; // gốc hiện nút bỏ qua sau 10 giây
const UPGRADES_AFTER_LOSE = 6;
const POWER_TASK = 27;
/** Không tự làm được ngay hoặc chưa có trong game: có bạn, đăng nhập 2 ngày, Khiêu Chiến Giới Hạn. */
const WAITING_TYPES = new Set([80, 81, 8]);
const CLOSERS = ['Button_sure', 'Button_Sure', 'Button_1', 'Image_close', 'Button_close', 'Panel_guide_close', 'Image_28', 'Button_back', 'Panel_touch'];

const CSS = `
.jr-root{position:fixed;z-index:9100;pointer-events:none;overflow:hidden;font-family:'HVBV-UTM',system-ui,sans-serif}
.jr-mask{position:absolute;background:rgba(0,0,0,.42);pointer-events:auto}
.jr-hand{position:absolute;width:0;height:0}
.jr-hand i{position:absolute;background:url('${FX_SHEET}') no-repeat}
.jr-ring{left:-53px;top:-53px;width:106px;height:106px;background-position:0 0 !important;animation:jrRing .9s linear infinite}
.jr-finger{left:-8px;top:-4px;width:97px;height:97px;background-position:-108px -9px !important;transform-origin:20% 20%;animation:jrFinger .9s ease-in-out infinite}
@keyframes jrRing{0%,18%{opacity:0;transform:scale(.2)}22%{opacity:1;transform:scale(.3)}70%{opacity:1;transform:scale(.85)}100%{opacity:0;transform:scale(1.05)}}
@keyframes jrFinger{0%,30%,100%{transform:translate(8px,10px) rotate(0)}15%{transform:translate(0,0) rotate(-12deg)}}
.jr-bubble{position:absolute;display:flex;align-items:center;justify-content:center;box-sizing:border-box;width:250px;min-height:78px;padding:10px 20px 14px;
  font-size:19px;line-height:1.25;font-weight:700;color:#1d2a3a;text-align:center;background:#a9dcf8;border:4px solid #0c0c0c;border-radius:4px;box-shadow:4px 5px 0 rgba(0,0,0,.35);transform:skewX(-4deg)}
.jr-bubble img{position:absolute;left:-58px;bottom:-6px;width:92px;height:auto;transform:skewX(4deg)}
.jr-skip{position:absolute;right:14px;top:96px;width:200px;height:52px;background:url('${SKIP_IMG}') center/contain no-repeat;pointer-events:auto;cursor:pointer}
.jr-root .hvg-off,.jr-talk-off{position:absolute;font-size:22px;color:#fff;background:rgba(12,14,28,.82);border:2px solid #ffd36b}
#clCity [data-n="Panel_task"]{z-index:15}
#clCity [data-n="Panel_task"] .jr-ready{animation:jrReady 1s ease-in-out infinite}
@keyframes jrReady{50%{filter:brightness(1.35) drop-shadow(0 0 8px #ffe27a)}}
`;

let city = null; // { ui, reveal(el) }
let tasks = [];
let lesson = null; // { id, title, progress, target, claimable, rewards, task?, extra? }
let mode = 'off'; // off | auto (khóa màn, chỉ bấm được nút đang chỉ) | manual (chỉ tay, không khóa)
let detour = 0; // số việc nâng cấp còn lại sau khi thua ải
let growth = null; // { key, route }: việc nâng cấp đang dẫn (thua ải hoặc nhiệm vụ lực chiến)
const dead = new Set(); // việc nâng cấp đã thử mà hết tài nguyên
let talking = false;
let skipped = '';
let talked = '';
let root = null;
let current = null; // { el, step }
let shownAt = 0;
let refreshTimer = 0;
let refreshing = null;
let refreshAgain = false;
const clicked = new WeakMap(); // màn → Set tên nút đã bấm

const taskRoute = () => {
    if (detour > 0 || lesson?.task?.type === POWER_TASK) return growth?.route || [];
    return lesson?.extra ? lesson.extra.route(lesson) : lesson ? routeFor(lesson.task, { slot: lesson.slot, heroId: lesson.heroId }) : [];
};

// ------------------------------------------------------------------ tìm nút đang bấm được
const topOverlay = () => {
    const list = [...document.querySelectorAll('.hvu-overlay')].filter(shown);
    return list.sort((a, b) => Number(b.style.zIndex || 0) - Number(a.style.zIndex || 0))[0] || null;
};
const battleRoot = () => document.querySelector('.cb-root');

function scopeRoot(name, overlay) {
    if (name === '*') return overlay;
    if (name === 'hud') return document.getElementById('clHud');
    if (name === 'city') return document.getElementById('clCity');
    if (name === 'act') return document.getElementById('clCityAct');
    if (name === 'hook') return document.getElementById('clHook');
    if (name === 'heroes') return document.getElementById('clHeroes');
    return overlay?.dataset.screen === name ? overlay : null;
}

/** Nút phải nằm trong khung và không bị màn khác che (bỏ qua lớp hướng dẫn). */
function reachable(el) {
    if (!shown(el) || el.closest('.hvu-disabled')) return false;
    const r = el.getBoundingClientRect();
    const s = shellRect();
    const x = Math.min(s.right - 3, Math.max(s.left + 3, r.left + r.width / 2));
    const y = Math.min(s.bottom - 3, Math.max(s.top + 3, r.top + r.height / 2));
    if (x < r.left || x > r.right || y < r.top || y > r.bottom) return false;
    const hit = document.elementsFromPoint(x, y).find(e => !e.closest('.jr-root'));
    return Boolean(hit && (el === hit || el.contains(hit) || hit.contains(el)));
}

function findStep(route, overlay) {
    const heroId = growth?.heroId || lesson?.heroId || 0;
    for (let i = route.length - 1; i >= 0; i -= 1) {
        const step = route[i];
        const scope = scopeRoot(step.in, overlay);
        if (!scope || !shown(scope)) continue;
        if (step.in === 'UIMyHero' && heroId && Number(scope.dataset.instanceId) !== heroId) continue; // đang xem tướng khác: quay ra chọn đúng tướng
        if (typeof step.after === 'function' ? !step.after(scope) : step.after && !clicked.get(scope)?.has(step.after)) continue;
        const el = typeof step.el === 'function' ? step.el(scope) : named(scope, step.el);
        if (!el) continue;
        if (reachable(el)) return { el, step };
        if (step.in === 'city' && !overlay && cityOpen()) city.reveal(el); // công trình nằm ngoài khung: kéo bản đồ tới
        else if (step.in === 'heroes' || overlay) el.scrollIntoView({ block: 'nearest' });
    }
    return null;
}

const cityOpen = () => {
    const c = document.getElementById('clCity');
    const hidden = ['clHook', 'clHeroes', 'inventoryModal'].every(id => !shown(document.getElementById(id)));
    return Boolean(shown(c) && hidden && !topOverlay() && !battleRoot());
};

function closerOf(overlay) {
    for (const n of CLOSERS) {
        const el = named(overlay, n);
        if (el && reachable(el)) return { el, step: { in: overlay.dataset.screen, el: n } };
    }
    // màn đặt tên nút quay lại riêng: nhận theo tên hoặc ảnh mũi tên gốc common_60
    const back = [...overlay.querySelectorAll('.hvu-btn')].find(e => (/back/i.test(e.dataset.n || '') || /common_60\.png/.test(e.style.backgroundImage)) && reachable(e));
    return back ? { el: back, step: { in: overlay.dataset.screen, el: 'back' } } : null;
}

function resolve() {
    const battle = battleRoot();
    if (battle) {
        const end = battle.querySelector('.cb-end');
        const el = end && (named(end, 'Button_sure') || end);
        return el && reachable(el) ? { el, step: { in: 'battle', el: 'Button_sure' } } : null; // đang đánh thì không chỉ
    }
    const overlay = topOverlay();
    if (overlay?.dataset.screen === 'UIGuide' || isGuideActive()) return null;
    const route = lesson?.claimable && detour <= 0 ? [] : taskRoute();
    const hit = route.length ? findStep(route, overlay) : null;
    // nút ở thanh dưới chỉ đúng khi không có popup nào của kịch bản đang mở
    if (hit && !(overlay && hit.step.in === 'hud')) return hit;
    if (overlay) return closerOf(overlay) || hit;
    if (hit) return hit;
    if (cityOpen()) {
        const bar = lesson?.claimable ? named(city.ui.root, 'Button_task') : null;
        return bar ? { el: bar, step: { in: 'city', el: 'Button_task', say: 'Xong rồi, nhận thưởng nào!' } } : null;
    }
    const home = named(document.getElementById('clHud'), 'Button_btn_func6');
    return home && reachable(home) ? { el: home, step: { in: 'hud', el: 'Button_btn_func6', say: 'Về Thành Chính' } } : null;
}

// ------------------------------------------------------------------ lớp chỉ tay
function shellRect() {
    return (document.querySelector('.phone-shell') || document.documentElement).getBoundingClientRect();
}

function ensureCss() {
    if (document.getElementById('jr-css')) return;
    const st = document.createElement('style');
    st.id = 'jr-css';
    st.textContent = CSS;
    document.head.appendChild(st);
}

function ensureRoot() {
    if (root) return;
    ensureCss();
    root = document.createElement('div');
    root.className = 'jr-root';
    root.innerHTML = '<div class="jr-mask"></div><div class="jr-mask"></div><div class="jr-mask"></div><div class="jr-mask"></div>'
        + '<div class="jr-hand"><i class="jr-ring"></i><i class="jr-finger"></i></div>'
        + '<div class="jr-bubble"><img alt=""><span></span></div><div class="jr-skip" title="Bỏ qua hướng dẫn"></div>';
    root.querySelector('.jr-bubble img').src = uiTex('bubbletext_2.png');
    root.querySelector('.jr-skip').onclick = skip;
    root.appendChild(createGuideOffBox());
    document.body.appendChild(root);
}

function hidePointer() {
    current = null;
    if (root) root.style.display = 'none';
}

function drawPointer(hit) {
    ensureRoot();
    if (hit.el !== current?.el) shownAt = performance.now();
    current = hit;
    const s = shellRect();
    const k = s.width / 720;
    const r = hit.el.getBoundingClientRect();
    const W = s.width / k;
    const H = s.height / k;
    const box = {
        l: Math.max(0, (r.left - s.left) / k - 6), t: Math.max(0, (r.top - s.top) / k - 6),
        r: Math.min(W, (r.right - s.left) / k + 6), b: Math.min(H, (r.bottom - s.top) / k + 6),
    };
    Object.assign(root.style, { display: 'block', left: `${s.left}px`, top: `${s.top}px`, width: `${W}px`, height: `${H}px`, transform: `scale(${k})`, transformOrigin: '0 0' });
    const masks = root.querySelectorAll('.jr-mask');
    const rects = [[0, 0, W, box.t], [0, box.b, W, H - box.b], [0, box.t, box.l, box.b - box.t], [box.r, box.t, W - box.r, box.b - box.t]];
    // màn kết quả / nhận thưởng: vẫn chặn bấm nhầm nhưng không làm tối phần thưởng
    masks.forEach((m, i) => {
        const [x, y, w, h] = rects[i];
        Object.assign(m.style, { display: mode === 'auto' ? 'block' : 'none', background: hit.step.say ? '' : 'transparent', left: `${x}px`, top: `${y}px`, width: `${Math.max(0, w)}px`, height: `${Math.max(0, h)}px` });
    });
    const cx = (box.l + box.r) / 2;
    const cy = (box.t + box.b) / 2;
    const hand = root.querySelector('.jr-hand');
    Object.assign(hand.style, { left: `${cx}px`, top: `${cy}px`, transform: cx > W - 100 ? 'scaleX(-1)' : '' });
    const bubble = root.querySelector('.jr-bubble');
    bubble.style.display = hit.step.say ? 'flex' : 'none';
    if (hit.step.say) {
        bubble.querySelector('span').textContent = hit.step.say;
        const above = box.t > 150;
        bubble.style.left = `${Math.min(W - 262, Math.max(70, cx - 125))}px`;
        bubble.style.top = above ? `${box.t - 104}px` : `${Math.min(H - 100, Math.max(box.b, cy + 92) + 8)}px`;
    }
    // ô "Bỏ qua tất cả hướng dẫn": đặt ở góc không che nút đang chỉ và lời nhắc
    const off = root.querySelector('.hvg-off');
    off.style.display = mode === 'auto' ? '' : 'none';
    if (mode === 'auto') {
        const w = off.offsetWidth;
        const h = off.offsetHeight;
        const bt = hit.step.say ? parseFloat(bubble.style.top) : -999;
        const bl = hit.step.say ? parseFloat(bubble.style.left) - 60 : -999;
        const hits = (x, y, l, t, r2, b2) => x < r2 && x + w > l && y < b2 && y + h > t;
        const y = [96, H * 0.3, H * 0.55, H - 190].find(v => !hits(14, v, box.l, box.t, box.r + 90, box.b + 90) && !hits(14, v, bl, bt, bl + 320, bt + 100)) ?? 96;
        Object.assign(off.style, { left: '14px', top: `${y}px` });
    }
    root.querySelector('.jr-skip').style.display = mode === 'auto' && performance.now() - shownAt > SKIP_AFTER_MS ? 'block' : 'none';
}

/** Bấm mãi một nút mà không tiến triển (thiếu tài nguyên, đã hết lượt…): thả màn cho người chơi tự xử lý. */
const MAX_REPEAT = 4;
const MAX_IDLE_TAPS = 16; // tổng số lần bấm theo tay chỉ mà máy chủ không ghi nhận gì
let idleTaps = 0;
let repeatEl = null;
let repeatCount = 0;
function countRepeat(el) {
    if (!current || !current.el.contains(el)) return;
    repeatCount = repeatEl === current.el ? repeatCount + 1 : 1;
    repeatEl = current.el;
    idleTaps += 1;
    if (repeatCount < MAX_REPEAT && idleTaps < MAX_IDLE_TAPS) return;
    repeatEl = null;
    idleTaps = 0;
    if (growth) { // hết tài nguyên cho việc này: thử cách nâng cấp khác
        dead.add(growth.key);
        growth = null;
        scheduleRefresh(0);
        return;
    }
    if (lesson?.task) postpone(lesson.task);
    else skipped = lesson?.id || '';
    mode = 'off';
    hidePointer();
    scheduleRefresh();
}

let lastHitEl = null;
let lastHitAt = 0;
function tick() {
    if (mode === 'off' || !lesson || talking || document.hidden) {
        if (root && root.style.display !== 'none') hidePointer();
        return;
    }
    const hit = resolve();
    if (!hit) { lastHitEl = null; hidePointer(); return; }
    // đợi màn vừa mở ổn định rồi mới chỉ, tránh tay nhảy qua lại
    if (hit.el !== lastHitEl) { lastHitEl = hit.el; lastHitAt = performance.now(); if (current?.el !== hit.el) hidePointer(); return; }
    if (performance.now() - lastHitAt < 250) return;
    drawPointer(hit);
}

function onAnyClick(ev) {
    if (ev.target?.closest?.('.jr-root')) return;
    countRepeat(ev.target);
    const el = ev.target?.closest?.('[data-n]');
    if (!el) return;
    const scope = el.closest('.hvu-overlay') || el.closest('#clHook,#clHeroes,#clCity,#clHud');
    if (!scope) return;
    const set = clicked.get(scope) || new Set();
    for (let e = el; e && e !== scope; e = e.parentElement) if (e.dataset?.n) set.add(e.dataset.n);
    clicked.set(scope, set);
}

function skip() {
    skipped = lesson?.id || '';
    mode = 'off';
    detour = 0;
    hidePointer();
    showToast('Khi cần dẫn tiếp, hãy bấm thanh Nhiệm vụ ở Thành Chính.');
}

// ------------------------------------------------------------------ lời thoại Emi (UIGuide.csb)
async function talk(text) {
    talking = true;
    hidePointer();
    try {
        const ui = await openHvbvScreen('UIGuide', { touchClose: true });
        ui.hide('Panel_main_history');
        ui.hide('ListView_history');
        const main = ui.el('Panel_main');
        ui.text(main?.querySelector('[data-n="Text_guide_name"]'), 'Emi');
        ui.text(main?.querySelector('[data-n="Text_guide_des"]'), text);
        ensureCss();
        const off = createGuideOffBox(() => { if (ui.overlay.isConnected) ui.close(); });
        off.classList.add('jr-talk-off');
        Object.assign(off.style, { left: '24px', bottom: '84px', zIndex: '50', fontSize: '26px' });
        ui.root.appendChild(off);
        await new Promise((done) => {
            const close = ui.close;
            ui.close = () => { close(); done(); };
            ui.click('Panel_touch_2', () => ui.close());
            ui.overlay.addEventListener('click', () => { if (ui.overlay.isConnected) ui.close(); });
        });
    } catch { /* thiếu bố cục: bỏ lời thoại, vẫn chỉ tay */ } finally {
        talking = false;
    }
}

async function start(nextMode) {
    if (!lesson || talking) return;
    mode = nextMode;
    const text = lesson.extra ? lesson.extra.talk : TASK_TALK[lesson.task.id];
    if (text && talked !== lesson.id && !lesson.claimable) {
        talked = lesson.id;
        await talk(text);
    }
    tick();
}

// ------------------------------------------------------------------ nhiệm vụ hiện tại
const postponed = new Map(); // việc đang kẹt → số nhiệm vụ phải nhận thưởng xong mới thử lại
const postponeKey = t => (t.type === 68 ? 'stage' : t.id);
const postpone = t => postponed.set(postponeKey(t), tasks.filter(x => x.claimed).length + 2);

/** Cổng vào (nút Thành Chính / Hub / thanh dưới) của kịch bản đã đủ cấp mở chưa. */
const routeOpen = route => !route.length
    || ((typeof route[0].el !== 'string' || city.isOpen(route[0].el))
        && (route[1]?.in !== 'UICityHub' || typeof route[1].el !== 'string' || city.isOpen(route[1].el)));

async function pickLesson() {
    const open = tasks.filter(t => !t.claimed).sort((a, b) => a.id - b.id);
    // gốc: nhiệm vụ chưa nhận có mã nhỏ nhất; việc phải chờ thì nhường chỗ cho việc làm được ngay
    const claimed = tasks.length - open.length;
    let task = null;
    let slot = 0;
    let heroId = 0;
    for (const t of open) {
        if (!t.claimable && (WAITING_TYPES.has(t.type) || claimed < (postponed.get(postponeKey(t)) || 0))) continue;
        if (!t.claimable && !routeOpen(routeFor(t, {}))) continue; // chức năng chưa đủ cấp mở
        if (!t.claimable && t.type === 9) { // Phái Cử: phải có ô mà đội tướng hiện tại đủ sao, đủ hệ
            slot = await import('../screens/risks.js').then(m => m.findDispatchableSlot()).catch(() => 0);
            if (!slot) continue;
        }
        task = t;
        break;
    }
    task = task || open[0] || null;
    if (task?.type === 14 && !task.claimable) { // Lv N: tướng chưa đạt nhưng gần nhất, ưu tiên tướng ra trận
        const need = Number((/Lv\s*(\d+)/i.exec(task.title) || [])[1] || 0);
        heroId = (await loadTeam()).owned.filter(h => h.level < need).sort((a, b) => (b.deployed - a.deployed) || b.level - a.level || b.stars - a.stars)[0]?.id || 0;
    }
    // đang được dẫn dở một nhiệm vụ thì không chen bài khác vào
    const busy = mode !== 'off' && lesson?.task && lesson.task.id === task?.id;
    const extra = task?.claimable || busy ? null : await pickExtra(task ? task.id - 1 : 999);
    if (extra) return extra;
    return task ? { id: `t${task.id}`, title: task.title, progress: task.progress, target: task.target, claimable: task.claimable, rewards: task.rewards || [], task, slot, heroId } : null;
}

/** Bài nâng cấp thêm đầu tiên làm được ngay với tướng mạnh nhất đang ra trận. */
async function pickExtra(doneTask) {
    const todo = EXTRA_LESSONS.filter(x => doneTask >= x.afterTask && skipped !== x.key && routeOpen(x.route({})) && (x.team ? !dead.has('line') : !isGuideCompleted(x.key)));
    if (!todo.length) return null;
    const make = (extra, more = {}) => ({ id: extra.key, title: extra.title, progress: 0, target: 1, claimable: false, rewards: [], extra, ...more });
    const team = await loadTeam();
    const hero = team.deployed[0];
    let loadout;
    for (const extra of todo) {
        if (extra.team) { if (team.canAdd) return make(extra); continue; }
        if (!extra.slot) return make(extra);
        if (!hero || hero.stars < (extra.minStar || 0)) continue;
        if (loadout === undefined) loadout = await GameApi.getOriginalHeroLoadout(hero.id).catch(() => null);
        if (!loadout) return null;
        if (extra.worn(loadout)) { await markGuideCompleted(extra.key); continue; }
        const slot = extra.slot(loadout);
        if (slot) return make(extra, { heroId: hero.id, slot });
    }
    return null;
}

function renderBar() {
    const ui = city?.ui;
    if (!ui) return;
    const panel = ui.show('Panel_task', Boolean(lesson));
    if (!panel || !lesson) return;
    ui.show('Image_task_get', lesson.claimable);
    ui.el('Button_task')?.classList.toggle('jr-ready', lesson.claimable);
    const text = ui.text('Text_task', lesson.title);
    if (text) Object.assign(text.style, { width: '146px', height: '52px', bottom: '42px', whiteSpace: 'normal', fontSize: lesson.title.length > 26 ? '16px' : '18px', lineHeight: '1.15', justifyContent: 'flex-start', textAlign: 'left' });
    ui.text('Text_task_num', `${fmtCompact(Math.min(lesson.progress, lesson.target))}/${fmtCompact(lesson.target)}`);
    ui.bar('LoadingBar_task', (lesson.progress / Math.max(1, lesson.target)) * 100);
    const slot = ui.el('Panel_task_item');
    const gift = lesson.rewards[0];
    if (slot) {
        slot.replaceChildren();
        if (gift) mountItem(slot, itemCell({ icon: `/classic-game/res/icon/Item/item_${gift.icon}.png`, quality: gift.quality, count: fmtCompact(gift.count) }));
    }
}

function onBarClick() {
    if (!lesson) return;
    if (!lesson.claimable) {
        skipped = '';
        start('manual');
        if (lesson.task?.type === POWER_TASK) refresh();
        return;
    }
    const { task } = lesson;
    withActionLock(async () => {
        try {
            hidePointer();
            const res = await GameApi.claimOriginalMainTask(task.id);
            dead.clear();
            await openRewardModal({
                title: 'NHẬN THƯỞNG NHIỆM VỤ',
                subtitle: task.title,
                items: (task.rewards || []).map(r => ({ icon: `/classic-game/res/icon/Item/item_${r.icon}.png`, quality: r.quality, count: fmtCompact(r.count), name: r.name })),
            });
            if (res) await refreshState();
            window.dispatchEvent(new Event('hvbv:refresh-mission-dot'));
        } catch (e) { showToast(e.message || 'Không nhận được', true); }
        await refresh();
    });
}

/** Người mới được dẫn tự động từng nhiệm vụ; người đã đi xa chỉ được dẫn khi bấm thanh nhiệm vụ. */
function shouldAuto() {
    if (!isGuideEnabled() || !lesson || skipped === lesson.id) return false;
    const stage = Math.max(0, ...tasks.filter(t => t.type === 68).map(t => t.progress));
    return stage < LAST_AUTO_STAGE;
}

async function refresh() {
    if (refreshing) { refreshAgain = true; return refreshing; }
    refreshing = (async () => {
        const ov = await GameApi.getOriginalMissions().catch(() => null);
        if (!ov) return;
        tasks = ov.mainTasks || [];
        const next = await pickLesson();
        const changed = next?.id !== lesson?.id;
        lesson = next;
        if (changed) {
            detour = 0;
            idleTaps = 0;
            if (mode === 'manual') mode = 'off';
        }
        const needGrowth = detour > 0 || (lesson?.task?.type === POWER_TASK && !lesson.claimable);
        growth = needGrowth && mode !== 'off' ? await pickGrowth(dead, growth) : null;
        if (needGrowth && mode !== 'off' && !growth) { // không còn gì nâng được: trả lại nhiệm vụ
            detour = 0;
            if (lesson.task.type === POWER_TASK) { postpone(lesson.task); mode = 'off'; scheduleRefresh(0); }
        }
        renderBar();
        if (!lesson) mode = 'off';
        else if (changed || mode === 'off') maybeAuto();
    })().catch(() => {}).finally(() => {
        refreshing = null;
        if (refreshAgain) { refreshAgain = false; scheduleRefresh(50); }
    });
    return refreshing;
}

function maybeAuto() {
    if (!shouldAuto()) { if (mode === 'auto') mode = 'off'; return; }
    if (mode === 'auto' && talked === lesson.id) return;
    if (cityOpen()) start('auto');
}

const scheduleRefresh = (ms = 250) => {
    clearTimeout(refreshTimer);
    refreshTimer = setTimeout(refresh, ms);
};

function onApiWrite(ev) {
    const url = ev.detail?.url || '';
    if (/\/api\/(guide|auth)/.test(url)) return;
    idleTaps = 0;
    repeatEl = null; // có thao tác thành công: không phải đang kẹt
    if (detour > 0 && !/preview/.test(url) && /level|breakthrough|advance|formation|equip|summon/i.test(url)) detour -= 1;
    if (lesson?.extra?.apiDone?.test(url)) {
        if (lesson.extra.team) dead.add('line'); // vừa xếp xong: không nhắc lại tới khi có thêm tướng
        else markGuideCompleted(lesson.extra.key);
    }
    if (/summon/i.test(url)) {
        dead.delete('line');
        if (growth?.key === 'summon') dead.add('summon'); // mỗi lượt chỉ gợi ý triệu hồi 1 lần, không đốt hết vé
    }
    if (mode !== 'off' || cityOpen()) scheduleRefresh();
}

function onBattleEnd(ev) {
    if (mode === 'off' || lesson?.task?.type !== 68 || ev.detail?.victory) return;
    detour = UPGRADES_AFTER_LOSE;
    refresh();
    const wait = setInterval(() => {
        if (battleRoot()) return;
        clearInterval(wait);
        if (mode !== 'off' && detour > 0) talk(LOSE_TALK).then(tick);
    }, 300);
}

export function isJourneyGuiding() {
    return mode !== 'off' && Boolean(lesson);
}

/** @param {{ui: object, reveal: (el: HTMLElement) => void}} host  Thành Chính đã dựng và hàm kéo bản đồ tới một công trình. */
export async function initJourney(host) {
    city = host;
    setGuideGate(() => !isJourneyGuiding() && !talking);
    city.ui.click('Button_task', onBarClick);
    document.addEventListener('click', onAnyClick, true);
    document.addEventListener('classic:api-write', onApiWrite);
    document.addEventListener('classic:battle-end', onBattleEnd);
    document.addEventListener('classic:auth-changed', () => { lesson = null; mode = 'off'; skipped = ''; talked = ''; loadGuideState(true).then(refresh); });
    document.addEventListener('classic:guide-changed', () => {
        if (!isGuideEnabled()) {
            skipped = ''; // tắt rồi bật lại trong Cài đặt thì dẫn lại từ nhiệm vụ hiện tại
            if (mode === 'auto') { mode = 'off'; detour = 0; hidePointer(); }
        }
    });
    setInterval(() => {
        const extra = lesson?.extra;
        if (extra?.opens) { // bài chỉ cần tới nơi: mở màn cho xem tự do, đóng lại mới sang việc kế
            const seen = Boolean(document.querySelector(`.hvu-overlay[data-screen="${extra.opens}"]`));
            if (seen) { lesson.opened = true; mode = 'manual'; } else if (lesson.opened) {
                lesson = null;
                mode = 'off';
                markGuideCompleted(extra.key).then(refresh);
            }
        }
        if (mode === 'off' && lesson && shouldAuto() && cityOpen() && !talking && !isGuideActive()) start('auto');
        tick();
    }, 120);
    await loadGuideState();
    await refresh();
}
