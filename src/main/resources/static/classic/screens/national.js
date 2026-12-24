// Classic — Đấu Trường Toàn Dân. Dựng theo UIAllHeroFight (tháp bậc), UIAllHeroFightLoading (bắt cặp), UIAllHeroFightNow (đối đầu), UIAllHeroWin, UIAllHeroList,
// UIAllHeroMessage, UIAllHeroReward, UIAllHeroRewardList, UIAllHeroLevel, UIAllHeroVideo, UIAllHeroVideoList. Nối /api/original/national.
import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRuleModal } from '../core/confirm.js';
import { ICON, act, addDot, childOf, column, css, gray, heroCells, itemOf, leaderModel, midText, num, paintTabs, rowClone, rowOf, showAward, standOn } from '../core/mode-ui.js';
import { refreshState, showToast, state } from '../core/state.js';
import { openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { openBattleStatsModalFromReport, playBattle } from './battle.js';
import { openLine, patternCells } from './line.js';
import { openPlayerDetail } from './player-detail.js';
import { paintHead } from './rank.js';

const FIGHT_GROUND = 10002;
const PATTERN = 'APK_RING_WIND';
const SCORE_ICON = `${ICON}Item/item_8042.png`;
const PIC = `${ICON}UIAllHeroFight/allherofight_`;
const TYPE_TEX = [null, 'common_28.png', 'common_29.png', 'common_30.png', 'common_31.png'];
const TOWER_H = 475;
const FACES = [145111, 225131, 315121, 325161, 345091, 445071, 515081, 525101, 525131, 545061];
/** Thời gian tối thiểu của màn bắt cặp (TAB_GlobleValue[10238]). */
const MATCH_MS = 2000;

/** TAB_Rule 78. */
const RULES = [
    { heading: 'Quy tắc cơ bản', lines: ['Đấu Trường Toàn Dân là mô hình thi đấu công bằng: trong cùng 1 bậc, anh hùng ra trận của mọi người chơi có cấp và cấp sao như nhau.',
        'Mỗi anh hùng có thiên phú mặc định, cấp sao tăng thì số lượng và cấp thiên phú cũng tăng.', 'Chỉ có Thần Khí có hiệu lực, cấp và thuộc tính đồng nhất; những Dưỡng khác không có hiệu lực.'] },
    { heading: 'Quy tắc chiến đấu và điểm', lines: ['Mỗi trận có 20 lượt. Đạt bậc cao sẽ mở đội 2 và đội 3, khi đó đổi thành đấu luân phiên (giữ HP và thứ tự kỹ năng của trận trước).',
        'Hết lượt chưa phân thắng bại thì bên có sát thương cao hơn thắng.', 'Thắng cộng điểm, thua trừ điểm; điểm của người chơi được bắt cặp cũng thay đổi tương ứng.', 'Thua liên tiếp 3 trận thì công và thủ tăng 5%.'] },
    { heading: 'Quy tắc thưởng', lines: ['Hoàn thành nhiệm vụ khiêu chiến mỗi ngày được nhận thưởng.', 'Lần đầu đạt bậc chỉ định được nhận thưởng lần đầu đạt.', 'Kết thúc mùa giải, phát thưởng dựa trên tỉ lệ xếp hạng.'] },
];

let mainUi = null;
let data = null;
let heroCell = null;
let fx = null;
let timer = 0;
let endAt = 0;
let busy = false;
let me = null;

export function closeNational() { mainUi?.close(); }

const tierOf = (score) => data.tiers.find(t => score <= t.to) || data.tiers.at(-1);
const oneLine = (el, more = {}) => css(el, { whiteSpace: 'nowrap', ...more });

export async function openNational() {
    closeNational();
    try { [data, heroCell] = await Promise.all([GameApi.getNational(), heroCells()]); } catch (e) { showToast(e.message || 'Không tải được Đấu Trường Toàn Dân', true); return null; }
    if (!data.open) { showToast(data.openText, true); return null; }
    const ui = await openHvbvScreen('UIAllHeroFight', { touchClose: false, onClose: () => { clearInterval(timer); fx?.dispose(); fx = null; me = null; busy = false; if (mainUi === ui) mainUi = null; } });
    mainUi = ui;
    ['Panel_tower_1', 'Panel_tower_2', 'Image_2'].forEach(n => ui.hide(n));
    ui.click('Button_back', () => ui.close());
    ui.click('Button_instr', () => openRuleModal({ title: 'Đấu Trường Toàn Dân', sections: RULES }));
    ui.click('Button_reward', openTasks);
    ui.click('Button_1', openLogs);
    ui.click('Button_2', openTeams);
    ui.click('Button_3', openHeroes);
    ui.click('Button_4', openRewards);
    ui.click('Button_add_last', buy);
    ui.click('Panel_buff', () => showToast('Thua liên tiếp 3 trận: công và thủ của đội mình tăng 5% tới khi thắng'));
    [['Text_1', 'Chiến báo'], ['Text_2', 'Bày trận'], ['Text_3', 'Thư viện'], ['Text_4', 'Xem thưởng']].forEach(([n, t]) => midText(ui, n, t, 144, { fontSize: '20px' }));
    midText(ui, 'Text_reward', 'Thưởng ngày', 84, { fontSize: '15px' });
    ui.img('Image_icon', SCORE_ICON);
    ['Text_last_1', 'Text_last_2'].forEach(n => oneLine(ui.el(n), { justifyContent: 'flex-end', width: '190px', left: '486px', transform: 'none', fontSize: '18px' }));
    css(ui.el('Panel_root1'), { background: 'none' });
    fx = createUiSpineOverlay(ui.root, 2, 1);
    ['Panel_head', 'Panel_left', 'Image_down_bg', 'Button_back'].forEach(n => css(ui.el(n), { zIndex: 4 }));
    ['Panel_head', 'Panel_left'].forEach((n) => {
        css(ui.el(n), { pointerEvents: 'none' });
        ui.el(n).querySelectorAll('.hvu-btn,[data-n="Panel_buff"],[data-n^="Panel_level_"]').forEach(b => css(b, { pointerEvents: 'auto' }));
    });
    drawTower();
    draw();
    timer = setInterval(tick, 1000);
    tick();
    return ui;
}

function tick() {
    if (!mainUi) return;
    const s = Math.max(0, Math.round((endAt - Date.now()) / 1000));
    const d = Math.floor(s / 86400);
    const hms = [Math.floor(s / 3600) % 24, Math.floor(s / 60) % 60, s % 60].map(v => String(v).padStart(2, '0')).join(':');
    oneLine(mainUi.text('Text_time', data.running ? (d ? `${d} ngày ${hms}` : hms) : 'Đã kết thúc sự kiện'), { left: '96px', fontSize: '17px' });
}

// ------------------------------------------------------------------ tháp bậc

function drawTower() {
    const list = css(mainUi.el('ListView_tower'), { display: 'block', overflowY: 'auto', overflowX: 'hidden', scrollbarWidth: 'none' });
    const cap = rowClone(mainUi, 'Panel_tower_2');
    [...cap.root.children].forEach(c => cap.show(c, c.dataset.n === 'Image_tower'));
    cap.img('Image_tower', `${PIC}floor_10.png`);
    css(cap.root, { transform: 'none' });
    const rows = [...data.tiers].reverse().map((t, i) => {
        const row = rowClone(mainUi, i % 2 ? 'Panel_tower_2' : 'Panel_tower_1');
        css(row.root, { transform: 'none' });
        row.root.dataset.tier = t.id;
        row.img('Image_tower', `${PIC}floor_${t.id}.png`);
        row.img('Image_level_icon', `${PIC}side_${t.pic}.png`);
        row.img('Button_enemy', `${PIC}chair_${t.box}.png`);
        row.img('Image_icon_1', SCORE_ICON);
        oneLine(row.text('Text_num_1', t.to > 90000 ? `${t.from}+` : `${t.from}~${t.to}`), { justifyContent: 'center' });
        oneLine(row.text('Text_160', 'Số người:'), { fontSize: '18px' });
        row.click('Button_enemy', () => openPeople(t.id));
        row.click('Button_box', () => openBox(t.id));
        row.click('Panel_box_effect', () => openBox(t.id));
        row.click('Button_fight', fightClick);
        midText(row, 'Text_Status', 'Khiêu chiến', 80, { fontSize: '17px' });
        return row.root;
    });
    list.replaceChildren(cap.root, ...rows);
    list.scrollTop = (data.tiers.length + 1 - data.tier) * TOWER_H - 380;
    list.addEventListener('scroll', slide, { passive: true });
}

/** Vị trí trong khung 720×1280 của một điểm trong tầng (gốc dưới-trái, khung danh sách rộng 1080 đặt lệch trái 180). */
function towerPoint(tier, x, y) {
    const list = mainUi.el('ListView_tower');
    const top = (data.tiers.length + 1 - tier) * TOWER_H - list.scrollTop;
    return { x: x - 180, y: 1280 - top - (TOWER_H - y) };
}

const homeX = (tier) => ((data.tiers.length - tier) % 2 ? [524, 232] : [632, 225]);

function slide() {
    if (!mainUi || !me) return;
    const [x, y] = homeX(me.tier);
    const t = (performance.now() - me.start) / 1000 % 4;
    const dx = t < 1 ? t * 200 : t < 3 ? 200 - (t - 1) * 200 : (t - 3) * 200 - 200;
    if (me.hero) { Object.assign(me.hero, towerPoint(me.tier, x + dx * 0.6, y)); me.hero.flip = t >= 1 && t < 3; }
    if (me.glow) Object.assign(me.glow, towerPoint(me.tier, (data.tiers.length - me.tier) % 2 ? 526.8 : 624.6, (data.tiers.length - me.tier) % 2 ? 153 : 162));
    me.boxes.forEach(b => Object.assign(b.fx, towerPoint(b.tier, b.x, b.y)));
}

function draw() {
    const ui = mainUi;
    if (!ui) return;
    endAt = Date.now() + data.secondsLeft * 1000;
    const tier = data.tiers[data.tier - 1];
    oneLine(ui.text('Text_now', `Giới hạn cao nhất hiện tại: Lv${data.level} ${data.stars} sao`), { justifyContent: 'center', fontSize: '18px' });
    ui.img('Panel_your_level', `${PIC}${tier.pic}.png`);
    oneLine(ui.text('Text_your_level', tier.name), { justifyContent: 'center' });
    ui.text('Text_num', String(data.score));
    ui.text('Text_last_num_1', String(data.tries));
    ui.text('Text_last_num_2', String(data.buys));
    ui.show('Panel_buff', data.loseBuff);
    midText(ui, 'Text_buff_tip', 'Bảo hộ thua', 120, { fontSize: '16px' });
    // thang bậc bên trái: 1200 → 6000 điểm qua 5 nấc
    const marks = [1200, 3000, 4200, 4800, 5400, 6000];
    const i = marks.findIndex(m => data.score < m);
    ui.bar('LoadingBar_level', i < 0 ? 100 : i === 0 ? 0 : 20 * (i - 1) + 20 * (data.score - marks[i - 1]) / (marks[i] - marks[i - 1]));
    for (let k = 1; k <= 6; k++) {
        const box = ui.el(`Panel_level_${k}`);
        const on = tier.pic === k;
        ['Image_level_bg', 'Text_now_level', 'Text_yours'].forEach(n => ui.show(childOf(box, n), on));
        oneLine(ui.text(childOf(box, 'Text_yours'), tier.name), { fontSize: '18px' });
        oneLine(childOf(box, 'Text_now_level'), { fontSize: '18px' });
        ui.click(box, () => showToast(data.tiers.filter(t => t.pic === k).map(t => `${t.name}: ${t.from} điểm`).join(' • ')));
    }
    addDot(ui.el('Button_1'), data.redLog, 14, 20);
    addDot(ui.el('Button_reward'), data.tasks.some(t => !t.claimed && t.have >= t.need));
    me?.boxes.forEach((b) => { b.fx.done = true; });
    const boxes = [];
    data.tiers.forEach((t) => {
        const row = ui.el('ListView_tower').querySelector(`[data-tier="${t.id}"]`);
        const q = n => childOf(row, n);
        ui.text(q('Text_num_2'), String(t.people));
        ui.show(q('Button_fight'), t.id === data.tier && data.running);
        ui.text(q('Text_Status'), data.rival ? 'Tiếp tục' : 'Khiêu chiến');
        const has = t.reward.length > 0;
        const ready = has && t.reached && !t.claimed;
        ui.show(q('Image_stone'), has);
        ui.show(q('Panel_box_effect'), has);
        ui.show(q('Button_box'), has && !ready);
        ui.img(q('Button_box'), `${PIC}${t.claimed ? 'open' : 'box'}_${t.box}.png`);
        if (ready) boxes.push(t);
    });
    placeMe(boxes);
}

function placeMe(boxes) {
    const old = me;
    if (old?.hero) old.hero.done = true;
    if (old?.glow) old.glow.done = true;
    me = { tier: data.tier, start: performance.now(), boxes: [] };
    const mine = me;
    const alive = () => me === mine && Boolean(mainUi);
    leaderModel().then(id => id && standOn(fx, id, 0, 0, 0.3, alive)).then((e) => {
        if (!e) return;
        mine.hero = e;
        if (e.data.findAnimation('move')) e.st.setAnimation(0, 'move', true);
    });
    if (data.running) fx?.play(127, 0, 0, { loop: true, z: 5 }).then((e) => { if (e) { if (alive()) mine.glow = e; else e.done = true; } });
    boxes.forEach((t) => {
        const odd = (data.tiers.length - t.id) % 2;
        fx?.play(172, 0, 0, { anim: `box_${t.box}`, loop: true, z: 3 }).then((e) => {
            if (!e) return;
            if (alive()) mine.boxes.push({ fx: e, tier: t.id, x: odd ? 687.3 : 767.1, y: odd ? 323 : 332 }); else e.done = true;
        });
    });
    const loop = () => { if (!alive()) return; slide(); requestAnimationFrame(loop); };
    loop();
}

function apply(next) {
    const before = data?.tier;
    data = next;
    if (!mainUi) return;
    draw();
    if (before !== data.tier) mainUi.el('ListView_tower').scrollTo({ top: (data.tiers.length + 1 - data.tier) * TOWER_H - 380, behavior: 'smooth' });
}

function openBox(id) {
    const t = data.tiers[id - 1];
    if (t.reached && !t.claimed) {
        act(async () => { const r = await GameApi.nationalBox(id); apply(r.national); refreshState(); showAward(r.award, 'THƯỞNG BẬC', t.name); }, 'Không nhận được');
        return;
    }
    openRewardBox(t);
}

async function openRewardBox(t) {
    const ui = await openHvbvScreen('UIExpedBoxReward');
    ui.hide('Panel_item');
    css(ui.text('Text_tips', t.claimed ? `Đã nhận thưởng ${t.name}` : `Lần đầu đạt ${t.name} được nhận thưởng`), { whiteSpace: 'normal', textAlign: 'center', justifyContent: 'center' });
    css(rowOf(ui.el('ListView_reward'), t.reward, 110), { justifyContent: 'center' });
    midText(ui, 'Text_sure', 'Xác nhận', 162);
    ui.click('Button_Sure', () => ui.close());
}

async function buy() {
    if (data.buys <= 0) { showToast('Lượt mua không đủ', true); return false; }
    if (!await openComicConfirmModal({ title: 'Mua lượt', desc: `Muốn dùng ${data.price} Kim Cương mua 1 lần?`, confirmLabel: 'Xác nhận', cancelLabel: 'Hủy' })) return false;
    return act(async () => { apply(await GameApi.nationalBuy()); refreshState(); }, 'Không mua được');
}

// ------------------------------------------------------------------ đội hình

const mapHero = (h) => ({ id: -h.heroId, originalHeroId: h.heroId, displayName: h.name, modelId: h.modelId, stars: h.stars, level: h.level, quality: h.quality, race: h.race, type: h.type, combatPower: 0 });
let library = { tier: 0, list: [] };
const heroLibrary = async () => {
    if (library.tier !== data.tier) library = { tier: data.tier, list: await GameApi.nationalHeroes() };
    return library.list;
};

async function lineup(index, then) {
    const saved = data.teams[index];
    const count = data.tiers[data.tier - 1].teams;
    try {
        const heroes = await heroLibrary();
        await openLine({
            titleOverride: count > 1 ? `Đội ${index + 1}/${count}` : 'Toàn Dân',
            canUse: () => false,
            reliefOpen: true,
            guests: heroes.map(mapHero),
            initialPattern: saved?.pattern || PATTERN,
            initialSlots: (saved?.slots || []).map(h => (h ? -h : null)),
            initialRelief: saved?.relief ? -saved.relief : 0,
            saveFn: async (slots, pattern, relief) => {
                apply(await GameApi.nationalLineup(index, { pattern, slots: slots.map(id => (id ? -id : 0)), relief: relief ? -relief : 0, artifact: saved?.artifact || data.artifacts[0].id }));
            },
            onSaved: then,
        });
    } catch (e) { showToast(e.message || 'Không mở được đội hình', true); }
}

const artifactOf = (id) => data.artifacts.find(a => a.id === id) || data.artifacts[0];

/** Một hàng đội hình của UIAllHeroFightNow; edit: chạm để xếp lại, chạm Thần Khí để đổi. */
function teamRow(ui, tpl, pic, team, index, edit) {
    const row = rowClone(ui, tpl);
    css(row.root, { transform: 'none' });
    oneLine(row.text('Text_name', `Đội ${index + 1}`));
    row.text('Text_power', num(team?.power || 0));
    css(row.el('Text_power'), { fontSize: '17px', left: '76px', zIndex: 3 });
    row.img(pic, uiTex(`ui_linearray_${team?.formationId || 1}.png`));
    const heroes = (team?.heroes || []).filter(Boolean);
    const cells = heroes.map(h => css(heroCell(h, 110), { position: 'relative', flex: '0 0 auto', left: '0', bottom: '0' }));
    if (team?.relief) cells.push(css(heroCell({ ...team.relief, slot: 5 }, 110), { position: 'relative', flex: '0 0 auto', left: '0', bottom: '0' }));
    css(row.el('ListView_list'), { display: 'flex', flexDirection: 'row', gap: '4px', overflow: 'hidden' }).replaceChildren(...cells);
    const art = artifactOf(team?.artifact || data.artifacts[0].id);
    const icon = css(document.createElement('div'), { position: 'absolute', left: '100px', top: '8px', width: '40px', height: '40px', borderRadius: '50%', background: `url('${ICON}Magic/magic_${art.icon}.png') center/contain no-repeat`, zIndex: 4, cursor: edit ? 'pointer' : '' });
    icon.title = art.name;
    row.root.appendChild(icon);
    if (edit) {
        row.click(row.root, () => edit.line(index));
        icon.onclick = (ev) => { ev.stopPropagation(); edit.artifact(index, team, art); };
    }
    return row.root;
}

async function openTeams() {
    const ui = await openHvbvScreen('UIAllHeroFightNow');
    ['Panel_enemy', 'Panel_enemy_team', 'Panel_vs', 'Panel_mine', 'Panel_my_team', 'Panel_hero', 'Panel_button'].forEach(n => ui.hide(n));
    oneLine(ui.text('Text_time', 'Chạm một đội để bày trận, chạm biểu tượng Thần Khí để đổi Thần Khí'), { justifyContent: 'center', left: '0', width: '720px', transform: 'none', fontSize: '18px' });
    const count = data.tiers[data.tier - 1].teams;
    const edit = {
        line: index => lineup(index, redraw),
        artifact: (index, team, art) => {
            const saved = data.teams[index];
            if (!saved?.slots.some(Boolean)) { lineup(index, redraw); return; }
            const next = data.artifacts[(data.artifacts.indexOf(art) + 1) % data.artifacts.length];
            act(async () => { apply(await GameApi.nationalLineup(index, { ...saved, artifact: next.id })); showToast(`Đội ${index + 1} dùng ${next.name}`); redraw(); }, 'Không đổi được');
        },
    };
    function redraw() {
        const h = count * 100 + 20;
        css(ui.el('Image_bg'), { height: `${h + 20}px`, bottom: `${640 - h / 2 - 10}px` });
        column(ui.el('ListView_fight'), Array.from({ length: count }, (_, i) => teamRow(ui, 'Panel_my_team', 'Image_32', data.mine[i], i, edit)));
        css(ui.el('ListView_fight'), { height: `${h}px`, bottom: `${640 - h / 2}px` });
        css(ui.el('Text_time'), { bottom: `${640 - h / 2 - 60}px` });
    }
    redraw();
}

// ------------------------------------------------------------------ bắt cặp và đối đầu

async function fightClick() {
    if (busy || !data.running) return;
    if (data.rival) { openRival(); return; }
    const count = data.tiers[data.tier - 1].teams;
    const missing = Array.from({ length: count }, (_, i) => i).find(i => !data.teams[i]?.slots.some(Boolean));
    if (missing !== undefined) { showToast('Mọi đội hình ra trận đều cần bố trí anh hùng cho phe ta', true); openTeams(); return; }
    if (data.tries <= 0 && !await buy()) return;
    openMatch();
}

async function openMatch() {
    if (busy) return;
    busy = true;
    let spin = 0;
    const ui = await openHvbvScreen('UIAllHeroFightLoading', { touchClose: false, onClose: () => clearInterval(spin) });
    ui.hide('Image_success');
    const flick = () => {
        const n = FACES[Math.floor(Math.random() * FACES.length)];
        ui.img('Image_hero', `${ICON}HeroCutSee/herocutsee_${n}.png`);
        paintHead(ui.el('Panel_player'), { avatarKey: `herohead_${n}`, level: 0 });
        oneLine(ui.text('Text_player_name', 'Đang tìm đối thủ'), { justifyContent: 'center', fontSize: '20px' });
    };
    const show = (t) => { ui.img('Image_item', `${PIC}${t.pic}.png`); oneLine(ui.text('Text_level_name', t.name), { justifyContent: 'center' }); };
    show(data.tiers[data.tier - 1]);
    flick();
    spin = setInterval(flick, 200);
    let next = null;
    try { [next] = await Promise.all([GameApi.nationalMatch(), new Promise(r => setTimeout(r, MATCH_MS))]); } catch (e) { showToast(e.message || 'Không bắt cặp được', true); }
    clearInterval(spin);
    if (next) {
        apply(next);
        ui.hide('Image_loading');
        ui.show('Image_success');
        const { info, tier } = data.rival;
        oneLine(ui.text('Text_player_name', info.name), { justifyContent: 'center', fontSize: '22px' });
        paintHead(ui.el('Panel_player'), { avatarKey: info.avatarKey, avatarFrameIcon: info.frame, level: info.level });
        show(data.tiers[tier - 1]);
        await new Promise(r => setTimeout(r, 700));
    }
    ui.close();
    busy = false;
    if (next && mainUi) openRival();
}

async function openRival() {
    let tickId = 0;
    let gone = false;
    const until = Date.now() + data.rival.secondsLeft * 1000;
    const ui = await openHvbvScreen('UIAllHeroFightNow', { onClose: () => { gone = true; clearInterval(tickId); } });
    ['Panel_enemy', 'Panel_enemy_team', 'Panel_vs', 'Panel_mine', 'Panel_my_team', 'Panel_hero', 'Panel_button'].forEach(n => ui.hide(n));
    const card = (tpl, head, nameEl, lvImg, lvText, who, tier) => {
        const row = rowClone(ui, tpl);
        css(row.root, { transform: 'none' });
        paintHead(row.el(head), who);
        oneLine(row.text(nameEl, who.name));
        row.text('Text_integral_num', String(who.score));
        oneLine(row.text('Text_power', `Lv. ${who.level}`));
        row.img(lvImg, `${PIC}${tier.pic}.png`);
        oneLine(row.text(lvText, tier.name), { justifyContent: 'center' });
        return row.root;
    };
    const { info, tier, teams, rematches } = data.rival;
    const redraw = () => {
        const vs = rowClone(ui, 'Panel_vs');
        css(vs.root, { transform: 'none' });
        const buttons = rowClone(ui, 'Panel_button');
        buttons.text('Text_last_0', String(rematches));
        ['Text_last', 'Text_last_0'].forEach(n => oneLine(buttons.el(n)));
        midText(buttons, 'Text_again', 'Bắt cặp lại', 162, { fontSize: '22px' });
        midText(buttons, 'Text_change', 'Chỉnh trận', 162, { fontSize: '22px' });
        midText(buttons, 'Text_invitation', 'Khiêu chiến', 162, { fontSize: '22px' });
        gray(buttons.el('Button_again'), rematches <= 0);
        buttons.click('Button_again', () => { if (rematches > 0) { ui.close(); openMatch(); } else showToast('Đã hết lượt bắt cặp lại', true); });
        buttons.click('Button_change', () => { ui.close(); openTeams(); });
        buttons.click('Button_challenge', () => { ui.close(); fight(); });
        const rows = [card('Panel_enemy', 'Panel_enemy_image', 'Text_enemy_team', 'Image_level', 'Text_level', { ...data.self, avatarFrameIcon: data.self.frame }, data.tiers[data.tier - 1]),
            ...data.mine.map((t, i) => teamRow(ui, 'Panel_enemy_team', 'Image_array', t, i)), vs.root,
            card('Panel_mine', 'Panel_enemy', 'Text_my_team', 'Image_your_level', 'Text_27', { ...info, avatarFrameIcon: info.frame }, data.tiers[tier - 1]),
            ...teams.map((t, i) => teamRow(ui, 'Panel_my_team', 'Image_32', t, i)), buttons.root];
        column(ui.el('ListView_fight'), rows);
        const h = 114 * 2 + 54 + 130 + 95 * (data.mine.length + teams.length);
        css(ui.el('Image_bg'), { height: `${h + 24}px`, bottom: `${690 - h / 2 - 12}px` });
        css(ui.el('ListView_fight'), { height: `${h}px`, bottom: `${690 - h / 2}px`, overflow: 'visible' });
        css(ui.el('Text_time'), { bottom: `${690 - h / 2 - 56}px` });
    };
    redraw();
    // hết 180 giây thì tự vào trận
    const count = () => {
        const s = Math.max(0, Math.ceil((until - Date.now()) / 1000));
        oneLine(ui.text('Text_time', `Tự khiêu chiến sau ${s} giây`), { justifyContent: 'center', left: '0', width: '720px', transform: 'none' });
        if (!s && !gone) { ui.close(); fight(); }
    };
    tickId = setInterval(count, 1000);
    count();
}

async function fight() {
    if (busy) return;
    busy = true;
    const foe = data.rival.info.name;
    let r;
    try { r = await GameApi.nationalFight(); } catch (e) { busy = false; showToast(e.message || 'Không thể khiêu chiến', true); return; }
    const next = async (i) => {
        if (i < r.battles.length) {
            const last = i === r.battles.length - 1;
            await playBattle({ ...r.battles[i], originalAward: [] }, {
                host: document.getElementById('classicRoot'), ground: FIGHT_GROUND, title: r.battles.length > 1 ? `Đội ${r.bouts[i].attacker + 1} vs Đội ${r.bouts[i].defender + 1}` : 'Đấu Trường Toàn Dân',
                enemyName: foe, playerName: state.data?.profile?.username || 'Bạn', customWin: last ? close => close() : undefined, customLose: last ? close => close() : undefined, onClose: () => next(i + 1),
            });
            return;
        }
        busy = false;
        await openWin(r);
        if (mainUi) apply(r.national);
        refreshState();
    };
    await next(0);
}

/** UIAllHeroWin: Panel_one khi giữ bậc, Panel_two khi đổi bậc. */
function openWin(r) {
    return new Promise((resolve) => {
        let top = null;
        openHvbvScreen('UIAllHeroWin', { onClose: () => { top?.dispose(); resolve(); } }).then((ui) => {
            const from = tierOf(r.before);
            const to = tierOf(r.after);
            const moved = from.id !== to.id;
            ['Panel_goods', 'Panel_exp', 'Button_next', 'Text_close_time'].forEach(n => ui.hide(n));
            ui.show('Panel_one', !moved);
            ui.show('Panel_two', moved);
            oneLine(ui.text('Text_title', '#C(#FFFFFF)Chiến đấu hiện tại: #C(#FFDC39)Đấu Trường Toàn Dân'), { justifyContent: 'center', left: '0', width: '720px', transform: 'none' });
            const box = ui.el(moved ? 'Panel_two' : 'Panel_one');
            const q = n => childOf(box, n);
            ui.img(q('Image_icon'), `${PIC}${from.pic}.png`);
            oneLine(ui.text(q('Text_level'), from.name), { justifyContent: 'center' });
            if (moved) {
                ui.img(q('Image_icon_0'), `${PIC}${to.pic}.png`);
                oneLine(ui.text(q('Text_level_0'), to.name), { justifyContent: 'center' });
                oneLine(q('Text_surpass'), { justifyContent: 'flex-end' });
                ui.text(q('Text_player_num'), String(r.passed));
            }
            const delta = r.after - r.before;
            ui.text(q('Text_fen'), String(r.after));
            ui.img(q('Image_up'), uiTex(`common_${delta < 0 ? 210 : 209}.png`));
            css(ui.text(q('Text_up'), String(Math.abs(delta))), { color: delta < 0 ? '#ff2c5e' : '#81d318' });
            css(rowOf(ui.el('ListView_reward'), r.award.map(a => ({ ...a, id: a.itemId })), 110, 14), { justifyContent: 'center' });
            css(ui.el('Button_sure'), { left: '279px' });
            midText(ui, 'Text_sure', 'Xác nhận', 162, { fontSize: '22px' });
            ui.click('Button_sure', () => ui.close());
            midText(ui, 'Text_data', 'Thống kê', 84, { fontSize: '16px' });
            ui.click('Button_data', () => openBattleStatsModalFromReport(r.battles.at(-1)));
            top = createUiSpineOverlay(ui.root, 6, 1, { band: [640, 400] });
            top?.play(7, 359, 829, { anim: r.victory ? 'animation_2' : 'animation_3', hold: true });
        }).catch(resolve);
    });
}

// ------------------------------------------------------------------ thư viện anh hùng

async function openHeroes() {
    let all;
    try { all = await heroLibrary(); } catch (e) { showToast(e.message || 'Không tải được thư viện', true); return; }
    const ui = await openHvbvScreen('UIAllHeroList');
    ui.hide('Panel_57');
    // Button_camp_<hệ − 1>; Button_camp_5 là toàn bộ, Button_camp_6 là Hỗn Độn
    const camps = [5, 4, 3, 0, 1, 2, 6];
    css(ui.el('ListView_camp'), { overflowX: 'auto', overflowY: 'hidden', scrollbarWidth: 'none' });
    let race = 6;
    const draw = () => {
        paintTabs(ui, camps.map(c => [`Button_camp_${c}`, 'Text_week', race === c + 1]));
        css(ui.el('ListView_commodity'), { display: 'flex', flexDirection: 'row', flexWrap: 'wrap', gap: '14px 15px', alignContent: 'flex-start', overflowY: 'auto', overflowX: 'hidden' })
            .replaceChildren(...all.filter(h => race === 6 || h.race === race).sort((a, b) => b.heroId - a.heroId).map((h) => {
                const c = css(heroCell(h, 110), { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto', cursor: 'pointer' });
                c.onclick = () => openHero(h.heroId);
                return c;
            }));
    };
    camps.forEach((c) => {
        midText(ui, childOf(ui.el(`Button_camp_${c}`), 'Text_week'), ['Khoa Học', 'Ma Pháp', 'Chiến Đấu', 'Thần Minh', 'Ác Ma', 'Toàn bộ', 'Hỗn Độn'][c], 136, { fontSize: '20px' });
        ui.click(`Button_camp_${c}`, () => { race = c + 1; draw(); });
    });
    draw();
}

async function openHero(id) {
    let h;
    try { h = await GameApi.nationalHero(id); } catch (e) { showToast(e.message || 'Không tải được tướng', true); return; }
    const ui = await openHvbvScreen('UIAllHeroMessage');
    ['Panel_skills', 'Panel_special', 'Button_culture_mark', 'Button_comment'].forEach(n => ui.hide(n));
    [['Text_base', 'Kỹ năng'], ['Text_special', 'Thiên phú']].forEach(([n, t]) => css(ui.text(n, t), { left: '2px', width: '39px', transform: 'none', whiteSpace: 'normal', textAlign: 'center', fontSize: '15px', lineHeight: '1.1' }));
    ui.el('Panel_102').replaceChildren(heroCell(h.hero, 110));
    oneLine(ui.text('Text_hero_name', h.hero.name));
    ui.text('Text_culture_power', num(h.stats.combatPower));
    ui.img('Image_culture_attribute', uiTex(TYPE_TEX[h.hero.type]));
    for (let i = 1; i <= 6; i++) ui.show(`Image_step_${i}`, i <= h.breakthrough);
    const line = (row, icon, name, value, w) => {
        ui.img(childOf(row, w ? 'Image_sp_icon' : 'Image_att_icon'), `${ICON}UIAttribute/attribute_${icon}.png`);
        oneLine(ui.text(childOf(row, w ? 'Text_sp_name' : 'Text_att_name'), name));
        oneLine(ui.text(childOf(row, w ? 'Text_sp_num' : 'Text_att_num'), value), { justifyContent: 'flex-end' });
    };
    [[2, 'HP', h.stats.hp], [3, 'Công', h.stats.atk], [4, 'Thủ', h.stats.def], [5, 'Tốc', h.stats.spd]].forEach(([a, n, v]) => line(ui.el(`Panel_att_${a}`), a, n, num(v)));
    const skills = (list, items) => css(ui.el(list), { display: 'flex', flexDirection: 'row', gap: '6px', overflowX: 'auto', overflowY: 'hidden' }).replaceChildren(...items.map((s) => {
        const c = rowClone(ui, 'Panel_skills');
        c.img('Image_skill_bg', uiTex(`quality_bg_${s.quality}.png`));
        c.img('Image_skill_icon', `${ICON}Skill/skill_${s.icon}.png`);
        c.text('Text_skill_lv', s.level ? String(s.level) : '');
        css(c.el('Text_skill_lv'), { left: '8px', bottom: '48px' });
        gray(c.root, !s.level);
        c.click(c.root, () => openRuleModal({ title: s.name, sections: [{ heading: s.level ? `Cấp ${s.level}` : 'Chưa mở', lines: [s.text.replace(/#C\([^)]*\)/g, '')] }] }));
        return c.root;
    }));
    skills('ListView_skill', h.skills);
    skills('ListView_gifskill', h.talents);
    ui.show('Text_296', !h.talents.length);
    const pct = v => `${(v * 100).toFixed(1).replace(/\.0$/, '')}%`;
    const s = h.stats;
    css(ui.el('ListView_special'), { display: 'flex', flexDirection: 'row', flexWrap: 'wrap', alignContent: 'flex-start', gap: '6px 0', overflowY: 'auto', overflowX: 'hidden' })
        .replaceChildren(...[[102, 'Bạo Kích', s.critRate], [103, 'Kháng Bạo', s.critResist], [106, 'ST Bạo', s.critDamage], [105, 'Chính xác', s.accuracy], [104, 'Né', s.dodge], [109, 'Tăng ST', s.damageBonus],
            [110, 'Giảm ST', s.damageReduction], [107, 'Hiệu quả', s.effectHit], [108, 'Kháng hiệu quả', s.effectResist], [111, 'Hiệu quả hồi', s.healBonus]].map(([a, n, v]) => {
            const c = rowClone(ui, 'Panel_special');
            css(c.root, { transform: 'none' });
            line(c.root, a, n, pct(v), true);
            return c.root;
        }));
}

// ------------------------------------------------------------------ thưởng

async function openTasks() {
    const ui = await openHvbvScreen('UIAllHeroReward');
    ['Panel_goods', 'Panel_get_item'].forEach(n => ui.hide(n));
    const draw = () => {
        const rank = t => (t.claimed ? 2 : t.have >= t.need ? 0 : 1);
        column(ui.el('ListView_chapter_reward'), [...data.tasks].sort((a, b) => rank(a) - rank(b)).map((t) => {
            const row = rowClone(ui, 'Panel_get_item');
            oneLine(row.text('Text_chapter', `${t.type === 1 ? 'Khiêu chiến' : 'Chiến thắng'} Đấu Trường Toàn Dân ${t.need} lần (${t.have}/${t.need})`), { fontSize: '19px' });
            rowOf(row.el('ListView_reward'), t.reward, 110);
            row.show('Button_get', rank(t) === 0);
            row.show('Button_goto', rank(t) === 1);
            row.show('Image_ready_reward', t.claimed);
            midText(row, 'Text_get', 'Nhận', 162);
            midText(row, 'Text_goto', 'Đến', 162);
            midText(row, 'Text_17', 'Đã nhận', 162);
            row.click('Button_goto', () => ui.close());
            row.click('Button_get', () => act(async () => {
                const r = await GameApi.nationalTask(t.index);
                apply(r.national);
                refreshState();
                draw();
                showAward(r.award, 'THƯỞNG NGÀY');
            }, 'Không nhận được'));
            return row.root;
        }));
    };
    draw();
}

async function openRewards() {
    let r;
    try { r = await GameApi.nationalRewards(); } catch (e) { showToast(e.message || 'Không tải được thưởng', true); return; }
    const ui = await openHvbvScreen('UIAllHeroRewardList');
    ['Panel_goods_1', 'Panel_goods_2'].forEach(n => ui.hide(n));
    const [first, last] = [ui.el('Panel_first_reward'), ui.el('Panel_last_reward')];
    [first, last].forEach(p => ui.hide(childOf(p, 'Panel_get_item')));
    const fill = (panel, items, paint) => column(childOf(panel, 'ListView_first'), items.map((it) => {
        const el = childOf(panel, 'Panel_get_item').cloneNode(true);
        css(el, { position: 'relative', left: '0', bottom: '0', top: 'auto', transform: 'none', flex: '0 0 auto' }).classList.remove('hvu-hide');
        rowOf(childOf(el, 'ListView_reward'), it.reward, 110);
        paint(el, it);
        return el;
    }));
    const name = (el, text) => oneLine(ui.text(childOf(el, 'Text_4'), text), { justifyContent: 'center' });
    fill(first, data.tiers.filter(t => t.reward.length), (el, t) => { name(el, t.name); ui.img(childOf(el, 'Image_icon'), `${PIC}${t.pic}.png`); });
    const range = p => (p.from <= 1 ? `${p.to}%` : `${p.from}%~${p.to}%`);
    fill(last, r.rows, (el, p) => name(el, range(p)));
    const mine = r.rows.find(p => r.percent >= p.from && r.percent <= p.to) || r.rows.at(-1);
    oneLine(ui.text('Text_num_1', range(mine)));
    rowOf(ui.el('ListView_mine_reward'), mine.reward, 110);
    ['Text_mine_num', 'Text_tips', 'Text_des_1', 'Text_des_2', 'Text_des_3', 'Text_des_4'].forEach(n => oneLine(ui.el(n)));
    css(ui.el('Text_tips'), { fontSize: '15px' });
    oneLine(ui.el('Text_now'), { justifyContent: 'flex-end' });
    oneLine(ui.text('Text_your_level', data.tiers[data.tier - 1].name));
    let page = 1;
    const draw = () => {
        paintTabs(ui, [['Button_first', 'Text_week', page === 1], ['Button_last', 'Text_week', page === 2]]);
        ui.show(first, page === 1);
        ui.show(last, page === 2);
    };
    midText(ui, childOf(ui.el('Button_first'), 'Text_week'), 'Lần đầu đạt', 136, { fontSize: '19px' });
    midText(ui, childOf(ui.el('Button_last'), 'Text_week'), 'Xếp hạng', 136, { fontSize: '19px' });
    ui.click('Button_first', () => { page = 1; draw(); });
    ui.click('Button_last', () => { page = 2; draw(); });
    draw();
}

async function openPeople(id) {
    let list;
    try { list = await GameApi.nationalPeople(id); } catch (e) { showToast(e.message || 'Không tải được danh sách', true); return; }
    const t = data.tiers[id - 1];
    const ui = await openHvbvScreen('UIAllHeroLevel');
    ui.hide('Panel_hall_item');
    ui.text('Text_num_1', String(list.length));
    oneLine(ui.text('Text_9', t.name), { justifyContent: 'center', fontSize: '26px' });
    ui.img('Image_level_item', `${PIC}${t.pic}.png`);
    ui.img('Image_people', `${PIC}chair_${t.box}.png`);
    ui.img('Image_icon', SCORE_ICON);
    oneLine(ui.text('Text_num_2', t.to > 90000 ? `${t.from}+` : `${t.from}~${t.to}`), { justifyContent: 'center' });
    midText(ui, 'Text_level_num', 'Số người', 209, { fontSize: '18px' });
    ui.show('Image_no_list', !list.length);
    midText(ui, 'Text_no_list_des', 'Chưa có người ở bậc này', 594);
    column(ui.el('ListView_hall_main_item'), list.map((e) => {
        const row = rowClone(ui, 'Panel_hall_item');
        css(row.root, { transform: 'none' });
        paintHead(row.el('Panel_hero'), e);
        oneLine(row.text('Text_name', e.name));
        row.img('Image_2', SCORE_ICON);
        row.text('Text_act_num', String(e.score));
        if (e.entityId) row.click(row.root, () => openPlayerDetail({ playerId: e.entityId }));
        return row.root;
    }));
}

// ------------------------------------------------------------------ chiến báo

const when = (t) => { const d = new Date(t); const p = v => String(v).padStart(2, '0'); return `${p(d.getMonth() + 1)}-${p(d.getDate())} ${p(d.getHours())}:${p(d.getMinutes())}`; };

async function openLogs() {
    let logs;
    try { logs = await GameApi.nationalLogs(); } catch (e) { showToast(e.message || 'Không tải được chiến báo', true); return; }
    data.redLog = false;
    addDot(mainUi?.el('Button_1'), false);
    const ui = await openHvbvScreen('UIAllHeroVideo');
    ui.hide('Panel_video_win');
    ui.show('Image_no_list', !logs.length);
    midText(ui, 'Text_no_list_des', 'Tạm không ghi chép', 640);
    oneLine(ui.el('Text_team_name_enemy'), { fontSize: '20px' });
    column(ui.el('ListView_list'), logs.map((l) => {
        const row = rowClone(ui, 'Panel_video_win');
        row.show('Image_mark_win', l.win);
        row.show('Image_mark_lose', !l.win);
        oneLine(row.text('Text_success', `${l.attack ? 'Tấn công' : 'Phòng thủ'} ${l.win ? 'thành công' : 'thất bại'}`), { fontSize: '24px' });
        oneLine(row.text('Text_fight_time', when(l.time)), { justifyContent: 'flex-end', fontSize: '20px' });
        const side = (panel, who, win) => {
            const q = n => childOf(row.el(panel), n);
            row.show(q('Image_result_win'), win);
            row.show(q('Image_result_lose'), !win);
            row.hide(q('Text_player_fu'));
            oneLine(row.text(q('Text_player_name'), who.name), { justifyContent: panel === 'Panel_other_show' ? 'flex-end' : 'flex-start', fontSize: '18px' });
            paintHead(q('Panel_player'), { avatarKey: who.avatarKey, avatarFrameIcon: who.frame, level: 0 });
            row.text(q('Text_power_number'), num(who.power));
            row.text(q('Text_power_fen'), String(who.score));
            row.text(q('Text_class'), String(who.level));
            row.hide(q('Image_integral_down'));
            row.show(q('Text_no_change_integral'), !who.delta);
            oneLine(q('Text_no_change_integral'), { fontSize: '16px', color: '#4a7a10' });
            row.show(q('Image_integral_up'), Boolean(who.delta));
            row.img(q('Image_integral_up'), uiTex(`common_${who.delta < 0 ? 210 : 209}.png`));
            css(row.text(q('Text_up'), String(who.delta)), { color: who.delta < 0 ? '#ff2c5e' : '#4a9a10' });
        };
        side('Panel_line_show', l.me, l.win);
        side('Panel_other_show', l.foe, !l.win);
        midText(row, 'Text_data', 'Chi tiết', 78, { fontSize: '16px' });
        row.click('Button_data', () => openLog(l));
        return row.root;
    }));
}

async function openLog(l) {
    const ui = await openHvbvScreen('UIAllHeroVideoList');
    ['Panel_video', 'Panel_hero'].forEach(n => ui.hide(n));
    oneLine(ui.text('Text_server_my', l.me.name));
    oneLine(ui.text('Text_server_enemy', l.foe.name), { justifyContent: 'flex-end' });
    const wins = l.bouts.filter(b => b.win === l.attack).length;
    ui.show('Text_num');
    oneLine(ui.text('Text_num', `${wins}/${l.bouts.length}`), { justifyContent: 'center' });
    column(ui.el('ListView_list'), l.bouts.map((b, i) => {
        const row = rowClone(ui, 'Panel_video');
        const won = b.win === l.attack;
        const teams = [[l.mine[l.attack ? b.attacker : b.defender], l.attack ? b.attacker : b.defender, won], [l.foes[l.attack ? b.defender : b.attacker], l.attack ? b.defender : b.attacker, !won]];
        ['Panel_line_show', 'Panel_other_show'].forEach((p, k) => {
            const [team, index, win] = teams[k];
            const q = n => childOf(row.el(p), n);
            row.img(q('Image_result'), uiTex(`common_${win ? 244 : 245}.png`));
            oneLine(row.text(q('Text_player_name'), `Đội ${index + 1}`));
            row.text(q('Text_power_num'), num(team.power));
            css(q('Text_power_num'), { fontSize: '19px' });
            const cells = patternCells(team.pattern);
            team.heroes.forEach((h, s) => { if (h) q(`Panel_hero_line_${cells[s] + 1}`)?.replaceChildren(heroCell(h, 110)); });
            const help = q(k ? 'Panel_other_help' : 'Panel_my_help');
            if (team.relief) help.replaceChildren(heroCell(team.relief, 110));
        });
        oneLine(row.text('Text_round_num', `${b.rounds}/20`), { justifyContent: 'center' });
        oneLine(row.text('Text_fight_time', when(l.time)), { justifyContent: 'center', fontSize: '17px' });
        midText(row, 'Text_round', 'Phát lại', 66, { fontSize: '16px' });
        midText(row, 'Text_data', 'Dữ liệu', 60, { fontSize: '16px' });
        const load = fn => act(async () => { fn(await GameApi.nationalReplay(l.id, i)); }, 'Không mở được ghi hình');
        row.click('Button_round', () => load(r => playBattle({ ...r, originalAward: [] }, {
            host: document.getElementById('classicRoot'), ground: FIGHT_GROUND, title: 'Đấu Trường Toàn Dân', playerName: l.attack ? l.me.name : l.foe.name, enemyName: l.attack ? l.foe.name : l.me.name,
            customWin: close => close(), customLose: close => close(),
        })));
        row.click('Button_data', () => load(r => openBattleStatsModalFromReport(r)));
        return row.root;
    }));
}
