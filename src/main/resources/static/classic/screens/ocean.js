// Classic — Suton Oshan. Dựng theo UIThreeWays.lua (bản đồ 3 đường), UIThreeWaysFight, UIThreeWaysBoss, UIThreeWaysChoose (chọn buff Boss),
// UIThreeWaysSkill, UIThreeWaysStar, UIThreeWaysReward, UIThreeWaysLevelRank, UIThreeWaysWin, UIGuideFirst (lời thoại mở đầu). Nối /api/original/ocean.
import { GameApi } from '../core/api.js';
import { openRuleModal } from '../core/confirm.js';
import { ICON, RACE_TEX, childOf, column, css, gray, heroCells, itemOf, leaderModel, midText, num, rowClone, rowOf, standOn } from '../core/mode-ui.js';
import { refreshState, showToast, state } from '../core/state.js';
import { openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { playBattle } from './battle.js';
import { openLevelRank } from './level-rank.js';
import { openLine } from './line.js';
import { openShopCentre } from './misc.js';
import { openStory } from './story.js';

const FIGHT_GROUND = 19000;
const PATTERN = 'BALANCED';
const GUEST = -1;
const MAP_H = 2036;
const VIEW_H = 1280;
const MIDDLE = 2;
const LEVELS = 4;
const ROAD = { 1: 'l', 2: 'm', 3: 'r' };
/** TAB_Describe 4591..4596. */
const TALK = ['Nhanh ra đây Kujo Jotaro, ta nhìn thấy rồi!', 'Ngươi gọi Kujo Jotaro cùng lên nào.', 'Đánh đổ ngươi và Kujo Jotaro, cơ bản chưa đến 1 giây',
    'Kujo Jotaro, bỏ mạng tiếp theo là ngươi rồi', 'Ngươi xác định muốn về phía Kujo Jotaro, đối đầu với ta?', 'Mùi vị khiến người ta hăng hái, Kujo Jotaro là ngươi sao?'];

/** TAB_Rule 112. */
const RULES = [{
    heading: 'Quy tắc',
    lines: ['Đạt cấp 160 mở Suton Oshan, nhận thế thân hoặc vật liệu dưỡng của nó.',
        'Ngày 1 mỗi tháng dựa vào lực chiến để quyết định cấp độ khó; độ khó càng cao thưởng càng lớn.',
        'Mỗi tầng có 3 tuyến đường và 1 ải BOSS. Vượt đường giữa mới mở BOSS và hai đường bên; hạ BOSS thì vào tầng tiếp theo.',
        'Ải thường có giới hạn đội hình; anh hùng Hỗn Độn không bị giới hạn hệ nhưng không quá 2. Vượt ải lần đầu tốn 1 lượt, mỗi ngày nhận 5 lượt, tối đa 15. 3 ngày cuối tháng không giới hạn lượt.',
        'Ải BOSS không tốn lượt. Chọn thêm kỹ năng cho BOSS để tăng cấp sao, mỗi cấp sao nhận thưởng 1 lần. Có thể dùng JOJO làm anh hùng hỗ trợ.',
        'Sau khi kết thúc chiến đấu, tất cả anh hùng ra trận còn sống mới được vượt ải.',
        'Đạt 10 sao trở lên mới vào BXH, xếp theo độ khó rồi tới số sao. Ngày 1 mỗi tháng cài lại toàn bộ.'],
}];

let mainUi = null;
let data = null;
let heroCell = null;
let fx = null;
let no = 1;
let timer = 0;
let endAt = 0;
let busy = false;
let mapKey = '';
let actors = [];

const mod = () => data.modules[no - 1];

export function closeOcean() { mainUi?.close(); }

export async function openOcean() {
    closeOcean();
    let d;
    try { [d, heroCell] = await Promise.all([GameApi.getOcean(), heroCells()]); } catch (e) { showToast(e.message || 'Không tải được Suton Oshan', true); return null; }
    if (!d.open) { showToast(d.openText, true); return null; }
    const ui = await openHvbvScreen('UIThreeWays', { touchClose: false, onClose: () => { clearInterval(timer); fx?.dispose(); fx = null; if (mainUi === ui) mainUi = null; } });
    mainUi = ui;
    busy = false;
    mapKey = '';
    actors = [];
    ['Button_fund', 'Panel_myself', 'Panel_moster', 'Image_star'].forEach(n => ui.hide(n));
    ui.click('Button_back', () => ui.close());
    ui.click('Button_ques', () => openRuleModal({ title: 'Suton Oshan', sections: RULES }));
    ui.click('Button_left', () => go(no - 1));
    ui.click('Button_right', () => go(no + 1));
    ui.click('Button_rank', openRank);
    ui.click('Button_shop', () => openShopCentre('ocean'));
    ui.click('Button_reward', openRewards);
    ui.click('Button_level', openStars);
    [['Text_level', 'Tiến độ ải', 'Button_level'], ['Text_reward', 'Xem thưởng', 'Button_reward'], ['Text_shop', 'Tiệm Đổi', 'Button_shop']]
        .forEach(([n, t, b]) => midText(ui, childOf(ui.el(b), n), t, 144, { fontSize: '21px' }));
    // bản đồ cao 2036 cuộn dọc; lớp nhân vật phủ khung nhìn và trượt theo
    const list = css(ui.el('ListView_map'), { overflowX: 'hidden', overflowY: 'auto', display: 'block', scrollbarWidth: 'none' });
    css(ui.el('Panel_map'), { position: 'relative', left: '0', bottom: '0', top: '0', transform: 'none', height: `${MAP_H}px` });
    fx = createUiSpineOverlay(ui.root, 2, 1);
    ['Panel_normal', 'Panel_top', 'Button_back'].forEach(n => css(ui.el(n), { zIndex: 4 }));
    css(ui.el('Panel_normal'), { pointerEvents: 'none' });
    ui.el('Panel_normal').querySelectorAll('.hvu-btn').forEach(b => css(b, { pointerEvents: 'auto' }));
    list.addEventListener('scroll', slide, { passive: true });
    ui.click('Panel_boss_effect', () => openBoss());
    ui.click('Panel_next_effect', () => go(no + 1));
    apply(d, d.modules.filter(m => m.open).length);
    timer = setInterval(tick, 1000);
    if (firstTime()) openStory(d.story.map(l => ({ ...l, left: false })));
    return ui;
}

function firstTime() {
    const key = `ocean-story-${state.data?.profile?.id || 0}`;
    const month = new Date().toISOString().slice(0, 7);
    try {
        if (localStorage.getItem(key) === month) return false;
        localStorage.setItem(key, month);
    } catch { return false; }
    return true;
}

function go(n) {
    if (n < 1 || n > data.modules.length) return;
    if (!data.modules[n - 1].open) { showToast('Hạ BOSS của tầng này để vào tầng tiếp theo', true); return; }
    apply(data, n);
}

// ------------------------------------------------------------------ bản đồ

/** Điểm trong Panel_map (gốc dưới-trái) → khung 720×1280. ListView rộng 1080 đặt lệch trái 180. */
const at = (x, y) => ({ x: x - 180, y: y - (MAP_H - VIEW_H - (mainUi.el('ListView_map').scrollTop || 0)) });

function slide() {
    if (!mainUi) return;
    actors.forEach((a) => { if (a.fx) Object.assign(a.fx, at(a.x, a.y)); });
}

const put = (promise, x, y, key) => promise.then((e) => {
    if (!e) return;
    if (key !== mapKey || !mainUi) { e.done = true; return; }
    actors.push({ fx: e, x, y });
    slide();
});

function apply(next, n = no) {
    data = next;
    no = n;
    const ui = mainUi;
    if (!ui) return;
    const m = mod();
    endAt = Date.now() + data.secondsLeft * 1000;
    css(ui.text(childOf(ui.el('Panel_top'), 'Text_level'), m.name), { whiteSpace: 'nowrap', justifyContent: 'center' });
    ui.show('Button_left', no > 1);
    ui.show('Button_right', no < data.modules.length);
    gray(ui.el('Button_right'), !data.modules[no]?.open);
    ui.text('Text_moon_num', String(data.difficulty));
    ['Text_last_time', 'Text_moon'].forEach(x => css(ui.el(x), { whiteSpace: 'nowrap', justifyContent: 'flex-end' }));
    css(ui.text('Text_num', `Số sao vượt ải tầng này: #C(#00D300)${m.stars}/${m.maxStars}`), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '18px' });
    css(ui.text('Text_tips_1', 'Lượt vượt ải lần đầu còn:'), { whiteSpace: 'nowrap', justifyContent: 'flex-end' });
    css(ui.text('Text_tips_2', data.unlimited ? 'Vô hạn' : `${data.tries}/${data.maxTries}`), { whiteSpace: 'nowrap' });
    css(ui.text('Text_tips_3', data.modules.at(-1).open ? 'Đã mở khóa toàn bộ các tầng, ngày 1 tháng sau cài lại' : ''), { whiteSpace: 'nowrap', justifyContent: 'flex-end', fontSize: '18px' });
    const key = JSON.stringify([data.difficulty, no, m.cells.map(c => c.state), m.stars, m.bossWon]);
    if (key !== mapKey) { mapKey = key; drawMap(m); }
    tick();
}

function drawMap(m) {
    const ui = mainUi;
    const key = mapKey;
    actors.forEach((a) => { if (a.fx) a.fx.done = true; });
    actors = [];
    const passed = [1, 2, 3].map(r => m.cells.filter(c => c.road === r && c.state === 2).length);
    const list = ui.el('ListView_map');
    const deepest = Math.max(...passed);
    list.scrollTop = (MAP_H - VIEW_H) * [0.7, 0.5, 0.4, 0, 0][deepest];
    const pointed = new Set();
    m.cells.forEach((c) => {
        const box = ui.el(`Panel_${ROAD[c.road]}_${c.level}`);
        const hero = childOf(box, 'Panel_hero_effect');
        ui.img(childOf(box, 'Image_cell_bg'), uiTex(`ui_threeways_${c.state === 2 ? (c.road === MIDDLE ? 14 : 13) : c.road === MIDDLE ? 7 : 5}.png`));
        ui.click(box, () => openCell(c));
        ui.click(hero, () => openCell(c));
        if (c.state === 2) return;
        const x = parseFloat(box.style.left) + parseFloat(hero.style.left) + 50;
        const y = parseFloat(box.style.bottom) + parseFloat(hero.style.bottom);
        const p = at(x, y);
        const open = c.road === MIDDLE || m.bossOpen;
        put(standOn(fx, c.modelId, p.x, p.y, 0.3, () => Boolean(mainUi)).then((e) => { if (e && !open) e.alpha = 0.35; return e; }), x, y, key);
        if (open && !pointed.has(c.road)) { pointed.add(c.road); put(fx.play(72, p.x, p.y + 150, { loop: true, scale: 0.7, z: 6 }), x, y + 150, key); }
    });
    // đứng ở ải cao nhất vừa vượt, chưa vượt ải nào thì ở điểm xuất phát
    const road = passed[MIDDLE - 1] < LEVELS || !(passed[0] + passed[2]) ? MIDDLE : passed[2] ? 3 : 1;
    const last = passed[road - 1];
    const spot = last ? [ui.el(`Panel_${ROAD[road]}_${last}`), childOf(ui.el(`Panel_${ROAD[road]}_${last}`), 'Panel_hero_effect'), 50] : [ui.el('Panel_origin'), ui.el('Panel_myhero_effect'), 75];
    const mx = parseFloat(spot[0].style.left) + parseFloat(spot[1].style.left) + spot[2];
    const my = parseFloat(spot[0].style.bottom) + parseFloat(spot[1].style.bottom);
    leaderModel().then(id => id && mapKey === key && put(standOn(fx, id, 0, 0, 0.3, () => Boolean(mainUi)), mx, my, key));

    const done = m.stars >= m.maxStars && m.bossWon;
    ui.hide('Image_chair');
    ui.show('Panel_boss_effect', !done);
    ui.show('Image_card', done);
    css(ui.text('BitmapFontLabel_1', String(m.maxStars)), { whiteSpace: 'nowrap', justifyContent: 'flex-end' });
    const bx = 302.8 + 244;
    const by = 1388.3 + 113;
    if (!done) put(fx.play(269, 0, 0, { anim: m.bossOpen ? 'animation' : 'animation1', loop: true, scale: 0.5, z: 3 }), bx, by, key);
    ui.show('Image_talk', !done && m.bossOpen);
    css(ui.text('Text_talk', TALK[Math.floor(Math.random() * TALK.length)]), { whiteSpace: 'normal', textAlign: 'center', justifyContent: 'center', fontSize: '14px', lineHeight: '1.15' });
    const next = m.bossWon && no < data.modules.length;
    ui.show('Panel_next_effect', next);
    if (next) put(fx.play(256, 0, 0, { loop: true, z: 3 }), 302.8 + 240, 1388.3 + 305, key);
}

function tick() {
    if (!mainUi) return;
    const s = Math.max(0, Math.round((endAt - Date.now()) / 1000));
    const days = Math.floor(s / 86400);
    const time = [Math.floor(s / 3600) % 24, Math.floor(s / 60) % 60, s % 60].map(v => String(v).padStart(2, '0')).join(':');
    css(mainUi.text('Text_time_num', days ? `${days} ngày ${time}` : time), { whiteSpace: 'nowrap' });
    if (!s && !busy) { clearInterval(timer); showToast('Lối chơi này đã được cập nhật.'); mainUi.close(); }
}

// ------------------------------------------------------------------ ải thường

async function openCell(c) {
    if (c.state === 2) return;
    if (c.state === 0) { showToast(c.road === MIDDLE || mod().bossOpen ? 'Hãy khiêu chiến với ải cài trước' : 'Phải bắt đầu khiêu chiến từ giữa đường', true); return; }
    let s;
    try { s = await GameApi.oceanStage(no, c.road, c.level); } catch (e) { showToast(e.message || 'Không mở được ải', true); return; }
    const ui = await openHvbvScreen('UIThreeWaysFight');
    ['Panel_hero', 'Panel_item', 'CheckBox_1'].forEach(n => ui.hide(n));
    css(ui.text('Text_tips', s.name), { whiteSpace: 'nowrap' });
    css(ui.el('Text_limit'), { whiteSpace: 'nowrap' });
    css(ui.text('Text_limit_des', s.limit), { whiteSpace: 'nowrap', fontSize: s.limit.length > 52 ? '16px' : '19px' });
    css(ui.text('Text_enemy_num', num(s.power)), { whiteSpace: 'nowrap' });
    css(ui.el('Text_attention'), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '17px' });
    css(ui.el('Text_reward'), { whiteSpace: 'normal', textAlign: 'center', fontSize: '20px' });
    css(ui.el('ListView_hero'), { display: 'flex', flexDirection: 'row', gap: '10px' }).replaceChildren(...s.foes.map((h) => {
        const row = rowClone(ui, 'Panel_hero');
        row.show('Panel_item');
        row.el('Panel_item').replaceChildren(heroCell(h, 110));
        row.bar('LoadingBar_hp', 100);
        return row.root;
    }));
    rowOf(ui.el('ListView_reward'), s.reward, 110);
    ui.click('Button_team', () => lineup(false, s, null));
    midText(ui, 'Text_team', 'Bày trận', 106, { fontSize: '20px' });
    ui.click('Button_fight', () => {
        if (!data.unlimited && data.tries <= 0) { showToast('Chưa đủ lượt khiêu chiến', true); return; }
        lineup(false, s, () => { ui.close(); return fight(s.name, () => GameApi.oceanFight(no, c.road, c.level)); });
    });
}

/** Bày trận rồi đánh; then trống thì chỉ lưu đội. */
async function lineup(boss, s, then) {
    const g = s.guest;
    const saved = s.lineup;
    try {
        await openLine({
            titleOverride: s.name,
            guests: boss && g ? [{ id: GUEST, originalHeroId: g.heroId, displayName: `${g.name} (Hỗ trợ)`, modelId: g.modelId, stars: g.stars, level: g.level, quality: g.quality, race: g.race, type: g.type, combatPower: 0 }] : [],
            initialPattern: saved?.pattern || PATTERN,
            initialSlots: saved?.slots || undefined,
            initialRelief: saved?.relief || 0,
            saveFn: async (slots, pattern, relief) => {
                if (relief < 0) throw new Error('JOJO chỉ xếp được vào đội chính.');
                s.lineup = { pattern, slots, relief: relief || null };
                apply(await GameApi.oceanLineup(boss, s.lineup));
            },
            onSaved: then || undefined,
        });
    } catch (e) { showToast(e.message || 'Không mở được đội hình', true); }
}

async function fight(title, send) {
    if (busy) return;
    busy = true;
    let r;
    try { r = await send(); } catch (e) { busy = false; showToast(e.message || 'Không thể khiêu chiến', true); return; }
    await playBattle({ ...r.battle, originalAward: r.award }, {
        host: document.getElementById('classicRoot'), ground: FIGHT_GROUND, title, playerName: state.data?.profile?.username || 'Bạn',
        customWin: r.battle.victory ? close => close() : undefined,
        onClose: async () => {
            busy = false;
            if (mainUi) apply(r.ocean);
            await refreshState();
            if (r.passed) await openWin(title, r);
            else if (r.battle.victory) showToast('Có anh hùng tử vong nên chưa vượt được ải.', true);
        },
    });
}

function openWin(title, r) {
    return new Promise((resolve) => {
        let top = null;
        openHvbvScreen('UIThreeWaysWin', { onClose: () => { top?.dispose(); resolve(); } }).then((ui) => {
            ['Panel_item', 'Button_data', 'Button_back'].forEach(n => ui.hide(n));
            css(ui.text('Text_fight_fun', `Chiến đấu hiện tại: ${title}`), { whiteSpace: 'nowrap', justifyContent: 'center' });
            css(rowOf(ui.el('ListView_reward'), r.award.map(a => ({ ...a, id: a.itemId })), 110, 14), { justifyContent: 'center' });
            css(ui.el('Button_sure'), { left: '279px' });
            midText(ui, 'Text_sure', 'Xác nhận', 162, { fontSize: '22px' });
            ui.click('Button_sure', () => ui.close());
            top = createUiSpineOverlay(ui.root, 6, 1, { band: [640, 400] });
            top?.play(7, 351, 829, { anim: 'animation_2', hold: true });
        }).catch(resolve);
    });
}

// ------------------------------------------------------------------ Boss

async function openBoss() {
    const m = mod();
    if (!m.bossOpen) { showToast('Hãy khiêu chiến với ải cài trước', true); return; }
    let s;
    try { s = await GameApi.oceanBoss(no); } catch (e) { showToast(e.message || 'Không mở được ải BOSS', true); return; }
    let stage = null;
    const ui = await openHvbvScreen('UIThreeWaysBoss', { onClose: () => stage?.dispose() });
    const king = s.foes[0];
    ['Panel_item_rward', 'CheckBox_skip', 'Text_jump', 'Panel_skill'].forEach(n => ui.hide(n));
    stage = createUiSpineOverlay(ui.el('Panel_action'), 2, 1);
    standOn(stage, king.modelId, 370, 845, 0.45, () => ui.root.isConnected);
    ['Image_hero_name_bg', 'Image_zhanli_bg', 'Text_hero_level'].forEach(n => css(ui.el(n), { zIndex: 3 }));
    ui.img('Image_camp', uiTex(RACE_TEX[king.race] || 'common_32.png'));
    css(ui.text('Text_hero_name', king.name), { whiteSpace: 'nowrap' });
    css(ui.text('Text_hero_level', `Lv.${king.level}`), { whiteSpace: 'nowrap', justifyContent: 'center' });
    css(ui.text('Text_zhanli_num', num(s.power)), { whiteSpace: 'nowrap' });
    css(ui.text('Text_star_num', `${m.stars}/${m.maxStars}`), { whiteSpace: 'nowrap' });
    ['Text_star', 'Text_tips_1', 'Text_attention'].forEach(n => css(ui.el(n), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: n === 'Text_attention' ? '17px' : '20px' }));
    css(ui.el('Text_star'), { fontSize: '17px', transform: 'translate(-24px, 0)' });
    midText(ui, 'Text_skill', 'Kỹ năng', 84, { fontSize: '17px' });
    css(ui.text('Text_tips_2', `Chọn tối đa: ${s.maxBuffs}`), { whiteSpace: 'nowrap', justifyContent: 'center' });
    rowOf(ui.el('ListView_reward_1'), m.bossWon ? [] : s.reward, 110);
    ui.click('Button_skill', () => openSkills(s.bossSkills));
    let picks = s.chosen.filter(id => s.buffs.some(b => b.skills.some(k => k.id === id)));
    const skillOf = (id) => s.buffs.flatMap(b => b.skills).find(k => k.id === id);
    const stars = () => picks.reduce((n, id) => n + skillOf(id).star, 0);
    const choose = () => openChoose(s, picks, (list) => { picks = list; draw(); });
    const draw = () => {
        const total = stars();
        const gain = new Map();
        s.starRewards.slice(m.stars, total).flat().forEach((it) => { const old = gain.get(it.itemId); gain.set(it.itemId, old ? { ...old, count: Number(old.count) + Number(it.count) } : { ...it }); });
        ui.show('Text_no_reward', !gain.size);
        css(ui.text('Text_no_reward', 'Số sao chọn không có thưởng thêm'), { whiteSpace: 'nowrap', justifyContent: 'center' });
        rowOf(ui.el('ListView_reward_2'), [...gain.values()], 110);
        css(ui.el('ListView_buff'), { display: 'flex', flexDirection: 'row', gap: '14px' }).replaceChildren(...(picks.length ? picks : [0]).map((id) => {
            const row = rowClone(ui, 'Panel_skill');
            const k = id && skillOf(id);
            row.show('Button_add_skill', !k);
            row.show('Image_skill', Boolean(k));
            if (k) { row.img('Image_skill', `${ICON}Skill/skill_${k.icon}.png`); row.img('Image_item_bg', uiTex(`quality_bg_${k.quality}.png`)); }
            for (let i = 1; i <= 4; i++) { row.show(`Image_star_${i}`, Boolean(k) && i <= k.star); css(row.el(`Image_star_${i}`), { left: `${40 - (k?.star || 0) * 8 + (i - 1) * 16 - 7}px` }); }
            midText(row, 'Text_skill', k ? k.name : 'Nhấp chọn', 88, { fontSize: '15px' });
            row.click(row.root, choose);
            row.click('Button_add_skill', choose);
            return row.root;
        }));
        gray(ui.el('Button_fight'), m.bossWon && total <= m.stars);
    };
    midText(ui, 'Text_choose', 'Chọn', 106);
    ui.click('Button_choose', choose);
    ui.click('Button_fight', () => {
        if (m.bossWon && stars() <= m.stars) { showToast(`Bạn đã vượt qua độ khó ${m.stars} sao, hãy chọn cấp sao cao hơn để tiến hành khiêu chiến`, true); return; }
        lineup(true, s, () => { ui.close(); return fight(`BOSS ${s.name}`, () => GameApi.oceanFightBoss(no, picks)); });
    });
    draw();
}

/** UIThreeWaysChoose: mỗi trang chọn 1 thuộc tính, số sao là cấp của thuộc tính. */
async function openChoose(s, picks, done) {
    const ui = await openHvbvScreen('UIThreeWaysChoose');
    ['Panel_button', 'Panel_list', 'Panel_star', 'Text_describe', 'Panel_describe'].forEach(n => ui.hide(n));
    const types = [...new Set(s.buffs.map(b => b.type))];
    const chosen = new Map(picks.map(id => [s.buffs.find(b => b.skills.some(k => k.id === id)).type, id]));
    let page = 0;
    ['Text_last', 'Text_last_tips', 'Text_star'].forEach(n => css(ui.el(n), { whiteSpace: 'nowrap', fontSize: '18px' }));
    css(ui.el('Text_star'), { justifyContent: 'flex-end' });
    const maxStars = mod().maxStars;
    const draw = () => {
        css(ui.el('ListView_btn'), { display: 'flex', flexDirection: 'row' }).replaceChildren(...types.map((type, i) => {
            const row = rowClone(ui, 'Panel_button');
            row.img('Image_buff_icon', uiTex(`ui_threewayschoose_${6 + i * 2 + (i === page ? 1 : 0)}.png`));
            const group = s.buffs.find(b => b.type === type).group;
            css(row.text('Text_btn_buff', group), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: group.length > 8 ? '16px' : '22px' });
            row.show('Image_choose', i === page);
            row.show('Image_choose_sure', chosen.has(type));
            row.click(row.root, () => { page = i; draw(); });
            row.click('Button_buff', () => { page = i; draw(); });
            return row.root;
        }));
        const type = types[page];
        column(ui.el('ListView_skill'), s.buffs.filter(b => b.type === type).map((b) => {
            const row = rowClone(ui, 'Panel_list');
            const on = b.skills.find(k => k.id === chosen.get(type));
            const k = on || b.skills[0];
            row.img('Image_buff_bg', uiTex(`quality_bg_${k.quality}.png`));
            row.img('Image_buff_icon_1', `${ICON}Skill/skill_${k.icon}.png`);
            midText(row, 'Text_buff', k.name, 154, { fontSize: '17px' });
            const des = css(row.el('ListView_describe'), { color: '#2d2d2b', fontSize: '16px', lineHeight: '1.2', whiteSpace: 'normal', overflow: 'hidden', padding: '4px 8px', boxSizing: 'border-box' });
            des.textContent = on ? on.text : b.desc;
            css(row.el('ListView_starchoose'), { display: 'flex', flexDirection: 'row', overflow: 'visible' }).replaceChildren(...b.skills.map((sk) => {
                const st = rowClone(ui, 'Panel_star');
                css(st.text('Text_1', `×${sk.star}`), { whiteSpace: 'nowrap', fontSize: '17px' });
                st.show('CheckBox_rune', on?.id === sk.id);
                const pick = () => {
                    if (chosen.get(type) === sk.id) chosen.delete(type);
                    else if (!chosen.has(type) && chosen.size >= s.maxBuffs) { showToast('Số lượng thuộc tính có thể chọn đã đạt giới hạn', true); return; } else chosen.set(type, sk.id);
                    draw();
                };
                st.click(st.root, pick);
                st.click('CheckBox_star_3', pick);
                return st.root;
            }));
            return row.root;
        }));
        const total = [...chosen.values()].reduce((n, id) => n + s.buffs.flatMap(b => b.skills).find(k => k.id === id).star, 0);
        ui.text('Text_last_num', String(s.maxBuffs - chosen.size));
        css(ui.text('Text_star_num', `×${total}/${maxStars}`), { whiteSpace: 'nowrap', fontSize: '18px' });
    };
    ui.click('Button_sure', () => { done(types.filter(t => chosen.has(t)).map(t => chosen.get(t))); ui.close(); });
    draw();
}

async function openSkills(list) {
    const ui = await openHvbvScreen('UIThreeWaysSkill');
    ['Panel_skill', 'Text_skill_des'].forEach(n => ui.hide(n));
    column(ui.el('ListView_skill'), list.map((k) => {
        const row = rowClone(ui, 'Panel_skill');
        const icon = itemOf({ icon: 0, quality: k.quality, count: 1, name: k.name });
        icon.style.backgroundImage = `url('${ICON}Skill/skill_${k.icon}.png'), url('${uiTex(`quality_bg_${k.quality}.png`)}')`;
        css(icon, { backgroundSize: '88% 88%, 100% 100%', backgroundPosition: 'center', backgroundRepeat: 'no-repeat' }).replaceChildren();
        row.el('Panel_icon').replaceChildren(icon);
        css(row.text('Text_skill_name', `${k.name} Lv.${k.star}`), { whiteSpace: 'nowrap' });
        const des = css(row.el('ListView_skill_des'), { color: '#2d2d20', fontSize: '16px', lineHeight: '1.2', whiteSpace: 'normal', overflowY: 'auto', overflowX: 'hidden' });
        des.textContent = k.text.replace(/#C\([^)]*\)/g, '');
        return row.root;
    }));
}

// ------------------------------------------------------------------ tiến độ, thưởng, xếp hạng

async function openStars() {
    const ui = await openHvbvScreen('UIThreeWaysStar');
    ui.hide('Panel_record');
    column(ui.el('ListView_list'), data.modules.map((m) => {
        const row = rowClone(ui, 'Panel_record');
        css(row.text('Text_time', m.name), { whiteSpace: 'nowrap', justifyContent: 'center' });
        css(row.el('Text_goods'), { whiteSpace: 'nowrap' });
        css(row.text('Text_num', `${m.stars}/${m.maxStars}`), { whiteSpace: 'nowrap', justifyContent: 'center' });
        row.bar('LoadingBar_star', (m.stars / m.maxStars) * 100);
        row.hide('Text_gang');
        row.hide('Image_gang');
        row.show('Image_lock', !m.open);
        row.show('Button_go', m.open && !m.done);
        row.show('Text_go', m.open);
        css(row.text('Text_go', m.done ? 'Hoàn thành' : 'Đến'), { whiteSpace: 'nowrap', justifyContent: 'center', color: m.done ? '#4d4d4d' : '#008000', fontSize: '19px' });
        const jump = () => { if (m.open) { ui.close(); go(m.module); } };
        row.click('Button_go', jump);
        row.click('Text_go', jump);
        return row.root;
    }));
}

async function openRewards() {
    let all;
    try { all = await GameApi.oceanRewards(); } catch (e) { showToast(e.message || 'Không tải được thưởng', true); return; }
    const ui = await openHvbvScreen('UIThreeWaysReward');
    ['Panel_get_item', 'Panel_goods'].forEach(n => ui.hide(n));
    ['Text_des_1', 'Text_des_2'].forEach(n => css(ui.el(n), { whiteSpace: 'nowrap', justifyContent: 'center' }));
    column(ui.el('ListView_first'), Object.entries(all).map(([name, items]) => {
        const row = rowClone(ui, 'Panel_get_item');
        css(row.text('Text_4', name), { whiteSpace: 'nowrap', justifyContent: 'center' });
        rowOf(row.el('ListView_reward'), items, 110);
        return row.root;
    }));
    const last = data.modules.flatMap(m => m.cells).filter(c => c.state === 2).at(-1);
    ['Text_tips_1', 'Text_tips_2'].forEach(n => css(ui.el(n), { whiteSpace: 'nowrap', justifyContent: 'flex-end', fontSize: '19px' }));
    css(ui.el('Text_tips_2'), { transform: 'none', left: '0', width: '545px' });
    css(ui.text('Text_tips_num_1', String(data.difficulty)), { whiteSpace: 'nowrap', justifyContent: 'flex-end' });
    css(ui.text('Text_tips_num_2', last?.name || 'Chưa có'), { whiteSpace: 'nowrap', justifyContent: 'flex-end', fontSize: '18px' });
}

const openRank = () => openLevelRank('UIThreeWaysLevelRank', 'OCEAN', v => `Độ khó cấp ${Math.floor(v / 1000)} • ${v % 1000} sao`, `Độ khó cấp ${data.difficulty} • ${data.totalStars} sao`);

// ------------------------------------------------------------------ lời thoại mở đầu (TAB_StoneOceanStory)

