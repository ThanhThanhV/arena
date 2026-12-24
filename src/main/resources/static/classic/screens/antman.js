// Classic — Thảo Phạt × Vua Kiến. Dựng theo UIHookAntMan.lua (màn chính), UIHookAntManFight (ba đội đấu ba hộ vệ), UIHookAntManRank.
// Nối /api/original/antman.
import { GameApi } from '../core/api.js';
import { openRuleModal } from '../core/confirm.js';
import { ICON, act, childOf, css, gray, heroCells, midText, num, rowOf } from '../core/mode-ui.js';
import { refreshState, showToast, state } from '../core/state.js';
import { openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { playBattle } from './battle.js';
import { openLevelRank } from './level-rank.js';
import { openLine } from './line.js';

const FIGHT_GROUND = 2004;
const PATTERN = 'BALANCED';
const GUARD_HEADS = [108, 109, 110];
/** TAB_Describe 4326..4328. */
const GUARDS = ['Neferpitou, một trong những thành viên đội hộ vệ Hoàng gia, thích khiêu chiến đối thủ thực lực mạnh mẽ',
    'Shaiapouf, một trong những thành viên đội hộ vệ Hoàng gia, mục đích đều chủ yếu vì nhà Vua, thậm chí hi sinh cả sinh mệnh',
    'Menthuthuyoupi, một trong những thành viên đội hộ vệ Hoàng gia, vô cùng trung thành, từng cam tâm tình nguyện hi sinh thân mình vì nhà vua'];
/** TAB_Rule 110. */
const RULES = [{
    heading: 'Quy tắc',
    lines: ['Vượt đủ số ải Thợ Săn × Thí Luyện mà mỗi ải yêu cầu để mở khiêu chiến Thảo Phạt × Vua Kiến.',
        'Thảo Phạt × Vua Kiến là ải khiêu chiến đa đội hình 3V3, người chơi cần đồng thời ra trận 3 đội mà 3 đội phải toàn thắng mới được vượt ải.',
        '3 đội địch sẽ nhận Buff Vua Kiến 3 Hộ Vệ, ải độ khó càng cao Buff càng cao.',
        'Vượt ải có thể nhận thưởng AVA liên quan Vua Kiến.'],
}];

let mainUi = null;
let fightUi = null;
let data = null;
let heroCell = null;
let busy = false;

const nowrap = (el, o = {}) => css(el, { whiteSpace: 'nowrap', ...o });
const enough = () => data.hunterPassed >= data.need;

export function closeAntMan() { fightUi?.close(); mainUi?.close(); }

export async function openAntMan() {
    closeAntMan();
    try { [data, heroCell] = await Promise.all([GameApi.getAntMan(), heroCells()]); } catch (e) { showToast(e.message || 'Không tải được Thảo Phạt × Vua Kiến', true); return null; }
    const ui = await openHvbvScreen('UIHookAntMan', { touchClose: false, onClose: () => { if (mainUi === ui) mainUi = null; } });
    mainUi = ui;
    busy = false;
    ['Button_rward', 'Panel_item'].forEach(n => ui.hide(n));
    GUARDS.forEach((text, i) => {
        const box = ui.el(`Image_enemy_${i + 1}`);
        css(childOf(box, 'ListView_describe'), { display: 'block', overflowY: 'auto', overflowX: 'hidden', scrollbarWidth: 'none' });
        css(childOf(box, 'Panel_text'), { position: 'relative', left: '0', bottom: '0', height: 'auto', transform: 'none' });
        css(ui.text(childOf(box, 'Text_describe'), text), { position: 'relative', left: '0', bottom: '0', height: 'auto', width: '166px', whiteSpace: 'normal', transform: 'none', textAlign: 'left', fontSize: '16px', lineHeight: '1.3' });
    });
    ui.click('Button_back', () => ui.close());
    ui.click('Button_ques', () => openRuleModal({ title: 'Thảo Phạt × Vua Kiến', sections: RULES }));
    ui.click('Button_rank', () => openLevelRank('UIHookAntManRank', 'ANTMAN', v => `Ải ${num(v)}`, `Ải ${num(data.passed)}`));
    midText(ui, 'Text_rank', 'BXH', 84, { fontSize: '17px' });
    ui.click('Button_fight', () => {
        if (!data.level) return;
        if (!enough()) { showToast(`Cần vượt Thợ Săn × Thí Luyện ải ${data.need}`, true); return; }
        void openTeams();
    });
    draw();
    return ui;
}

function draw() {
    const ui = mainUi;
    if (!ui) return;
    ui.show('Text_clean', !data.level);
    ui.show('ListView_reward', Boolean(data.level));
    nowrap(ui.el('Text_clean'), { justifyContent: 'center' });
    rowOf(ui.el('ListView_reward'), data.reward, 110).style.justifyContent = 'center';
    nowrap(ui.text('Text_fight', data.level ? `Đến ải ${data.level}` : 'Hoàn thành'), { justifyContent: 'center', fontSize: '27px' });
    gray(ui.el('Button_fight'), !data.level || !enough());
    ui.show('Text_tips', Boolean(data.level) && !enough());
    nowrap(ui.text('Text_tips', `Cần vượt Thợ Săn × Thí Luyện ải #C(#00D300)${data.need}#C(#FFFFFF) (Hiện tại: #C(#00D300)${data.hunterPassed}#C(#FFFFFF))`), { justifyContent: 'center' });
    const head = data.heads.find(h => !h.unlocked);
    ui.show('Image_head_bg', Boolean(head));
    if (head) {
        ui.img('Image_head', `${ICON}HeroHead/herohead_${head.icon}.png`);
        ui.img('Image_head_bg_1', uiTex(`quality_bg_${head.quality}.png`));
        css(ui.text('Text_tips_1', `Thông qua ải ${head.level} có thể mở khóa AVA`), { whiteSpace: 'normal', textAlign: 'center', justifyContent: 'center', fontSize: '19px' });
    }
}

// ------------------------------------------------------------------ ba đội

async function openTeams() {
    fightUi?.close();
    const ui = await openHvbvScreen('UIHookAntManFight', { touchClose: false, onClose: () => { if (fightUi === ui) fightUi = null; } });
    fightUi = ui;
    ['Panel_hero', 'CheckBox'].forEach(n => ui.hide(n));
    ui.click('Button_back', () => ui.close());
    ui.click('Button_fight', fight);
    [1, 2, 3].forEach((n) => {
        ui.img(childOf(ui.el(`Image_ant_bg_${n}`), 'Image_ant_head'), `${ICON}HeroHead/herohead_${GUARD_HEADS[n - 1]}.png`);
        ui.click(`Button_${n}`, () => lineup(n - 1));
        ui.click(`Image_4${['', '_1', '_0'][n - 1]}`, () => lineup(n - 1));
        ui.click(`Image_ant_skill_bg_${n}`, () => {
            const g = data.guards[n - 1];
            openRuleModal({ title: g.name, sections: [{ heading: `Cấp ${g.level}`, lines: [g.text] }] });
        });
        if (n < 3) ui.click(`Button_change_${n}`, () => act(async () => { data = await GameApi.antManSwap(n - 1); drawTeams(); }, 'Không đổi được đội'));
    });
    drawTeams();
}

function drawTeams() {
    const ui = fightUi;
    if (!ui) return;
    nowrap(ui.text(childOf(ui.el('Image_vs'), 'Text_1'), `Ải ${data.level}`), { justifyContent: 'center' });
    data.guards.forEach((g, i) => {
        const bg = ui.el(`Image_ant_skill_bg_${i + 1}`);
        ui.img(bg, uiTex(`quality_bg_${g.quality}.png`));
        ui.img(childOf(bg, 'Image_skill'), `${ICON}Skill/skill_${g.icon}.png`);
    });
    const full = data.teams.every(t => t.heroes.length);
    data.teams.forEach((t, i) => {
        nowrap(ui.text(`Text_num_${i + 1}`, num(t.power)), { fontSize: '20px' });
        // lưới 3 cột × 2 hàng, danh sách gốc đã thu 0,6
        const cells = t.heroes.map(h => css(heroCell(h, 110), { position: 'relative', left: '0', bottom: '0' }));
        while (cells.length < 6) cells.push(css(document.createElement('div'), { width: '110px', height: '110px', background: `url('${uiTex('quality_bg_0.png')}') center/contain no-repeat` }));
        css(ui.el(`ListView_${i + 4}`), { display: 'grid', gridTemplateColumns: 'repeat(3, 110px)', gridAutoRows: '110px', gap: '4px 0', overflow: 'hidden', pointerEvents: 'none' }).replaceChildren(...cells);
    });
    ['Button_change_1', 'Button_change_2'].forEach(n => ui.show(n, full));
    gray(ui.el('Button_fight'), !full);
}

async function lineup(index) {
    const saved = data.teams[index].lineup;
    const taken = new Set(data.teams.flatMap((t, i) => (i === index || !t.lineup ? [] : [...t.lineup.slots, t.lineup.relief])).filter(Boolean));
    try {
        await openLine({
            titleOverride: `Đội ${index + 1}/3`,
            canUse: h => !taken.has(h.id),
            initialPattern: saved?.pattern || PATTERN,
            initialSlots: saved?.slots || [],
            initialRelief: saved?.relief || 0,
            saveFn: async (slots, pattern, relief) => { data = await GameApi.antManLineup(index, { pattern, slots, relief }); },
            onSaved: drawTeams,
        });
    } catch (e) { showToast(e.message || 'Không mở được đội hình', true); }
}

async function fight() {
    if (busy) return;
    if (!data.teams.every(t => t.heroes.length)) { showToast('Cần bày trận đủ 3 đội.', true); return; }
    busy = true;
    let r;
    try { r = await GameApi.antManFight(); } catch (e) { busy = false; showToast(e.message || 'Không thể khiêu chiến', true); return; }
    const level = data.level;
    for (const [i, battle] of r.battles.entries()) {
        const last = i === r.battles.length - 1;
        // chỉ trận cuối mới hiện bảng kết quả; các trận thắng trước đó nối thẳng sang đội kế tiếp
        // eslint-disable-next-line no-await-in-loop
        await new Promise((resolve) => {
            playBattle({ ...battle, originalAward: last ? r.award : [] }, {
                host: document.getElementById('classicRoot'), ground: FIGHT_GROUND, title: battle.stageTitle, playerName: state.data?.profile?.username || 'Bạn',
                customWin: last ? undefined : close => close(), onClose: resolve,
            }).catch(resolve);
        });
    }
    busy = false;
    data = r.ant;
    await refreshState();
    draw();
    if (r.victory) {
        fightUi?.close();
        const head = data.heads.find(h => h.level === level);
        if (head) showToast(`Mở khóa AVA ${head.name}`);
    } else drawTeams();
}
