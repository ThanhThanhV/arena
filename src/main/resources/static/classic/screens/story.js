// Classic — lời thoại (UIGuideFirst), cốt truyện Đi Ải (TAB_MainStory) và trận mở đầu cho người mới (UITheFirst, TAB_FirstFight*).
import { ICON, css } from '../core/mode-ui.js';
import { markGuideCompleted, shouldShowGuide } from '../core/guide.js';
import { state } from '../core/state.js';
import { playStoryVoice, stopVoice } from '../engine/audio.js';
import { openHvbvScreen } from '../engine/csb-ui.js';
import { playBattle } from './battle.js';

const PROLOGUE_KEY = 'prologue';
const PROLOGUE_GROUND = 1;
const ACTION = { 1: 'BASIC_ATTACK', 2: 'ACTIVE_SKILL', 3: 'ULTIMATE' };
/** Chiêu Super Saiyan của trận mở đầu chỉ đổi hình, không gây sát thương. */
const SAIYAN = { skill: 'Super Saiyan', model: 'sanim_5150211' };
const FACTIONS = [null, 'SCIENCE', 'MAGIC', 'COMBAT', 'DIVINE', 'DEMON', 'CHAOS', 'CHAOS'];

let story = null;
const loadStory = () => (story ||= fetch('/classic/data/original-story.json').then(r => r.json()).catch((e) => { story = null; throw e; }));

/** lines: [{name, text, drawing, left, voice}]. Chạm để sang câu, hết thì đóng. canSkip: hiện nút bỏ qua, bấm thì trả về 'skip'. */
export function openStory(lines, { canSkip = false, onMount = null } = {}) {
    return new Promise((resolve) => {
        let result = '';
        let closed = false;
        openHvbvScreen('UIGuideFirst', { touchClose: false, onClose: () => { closed = true; stopVoice(); resolve(result); } }).then((ui) => {
            // nằm trên màn chiến đấu (.cb-root z-index 1400)
            ui.overlay.style.zIndex = String(Math.max(1500, Number(ui.overlay.style.zIndex)));
            ['ListView_history', 'Panel_main_history', 'Panel_anim'].forEach(n => ui.hide(n));
            onMount?.(() => { if (!closed) { stopVoice(); result = 'skip'; ui.close(); } });
            let i = 0;
            const show = () => {
                if (closed) return;
                const l = lines[i];
                if (!l) { stopVoice(); ui.close(); return; }
                ui.show('Image_left', Boolean(l.left));
                ui.show('Image_right', !l.left);
                ui.img(l.left ? 'Image_left' : 'Image_right', `${ICON}HeroMvp/heromvp_${l.drawing}.png`);
                css(ui.text('Text_guide_name', l.name), { whiteSpace: 'nowrap', justifyContent: 'center' });
                css(ui.text('Text_guide_des', l.text), { whiteSpace: 'normal', alignItems: 'flex-start' });
                stopVoice();
                if (l.voice) playStoryVoice(l.voice);
                i += 1;
            };
            ui.click('Panel_touch_2', show);
            if (canSkip) {
                const b = css(document.createElement('div'), { position: 'absolute', right: '30px', top: '60px', width: '150px', height: '60px', zIndex: 20, cursor: 'pointer', pointerEvents: 'auto',
                    background: `url('${ICON}UIMain/first_jump.png') center/contain no-repeat` });
                b.title = 'Bỏ qua';
                b.onclick = (ev) => { ev.stopPropagation(); stopVoice(); result = 'skip'; ui.close(); };
                ui.root.appendChild(b);
            }
            show();
        }).catch(() => { stopVoice(); resolve(result); });
    });
}

// ------------------------------------------------------------------ cốt truyện Đi Ải

/** Chèn lời thoại của ải vào báo cáo trận: nhóm 1 trước đòn đầu, nhóm 2 sau khi thắng. Trả về opts cho playBattle. */
export async function withMainStory(report, levelId) {
    const main = (await loadStory().catch(() => null))?.main || {};
    const before = main[`${levelId}-1`];
    const after = report.victory && main[`${levelId}-2`];
    if (!before && !after) return {};
    const events = [...report.events];
    if (after) events.splice(events.findIndex(e => e.type === 'BATTLE_END'), 0, { type: 'STORY', lines: after });
    if (before) events.unshift({ type: 'STORY', lines: before });
    report.events = events;
    return { onStory: (ev, ctx) => openStory(ev.lines, { canSkip: true, onMount: ctx?.registerStoryClose }).then(() => '') };
}

// ------------------------------------------------------------------ trận mở đầu

function unitOf(h) {
    const mine = h.pos < 10;
    return {
        unitId: `${mine ? 'P' : 'E'}_${h.pos}`, playerSide: mine, slotIndex: mine ? h.pos - 1 : h.pos - 10, templateCode: `ORIGINAL_${h.id}`, name: h.name, faction: FACTIONS[h.race], factionColor: '#38bdf8',
        role: 'DPS', rarity: 'SSR', level: h.level, boss: false, maxHp: h.hp, currentHp: h.hp, combatPower: h.hp, atk: 0, def: 0, spd: 0, skill1Cd: 0, skill2Cd: 0, shield: 0,
        assetKey: `sanim_${h.id}1`, primaryColor: '#38bdf8', accentColor: '#facc15',
    };
}

/** Dựng báo cáo trận từ kịch bản: mỗi bước cho sẵn HP còn lại của cả sân. */
function reportOf(fight, first) {
    const units = fight.heroes.map(h => unitOf(h));
    const hp = units.map(u => u.maxHp);
    const events = [];
    const push = (type, step, extra) => events.push({
        type, round: step.round, actorUnitId: null, targetUnitId: null, skillName: null, amount: 0, shieldAfter: 0, targetHpAfter: 0, actorSkill1Cd: 0, actorSkill2Cd: 0, crit: false, factionCounter: false,
        appliedStatus: null, targetStatuses: [], actorStatuses: [], message: '', hitDamages: [], transformModelKey: null, ...extra,
    });
    let round = 0;
    fight.steps.forEach((s) => {
        if (s.story) push('STORY', s, { lines: first[s.story] });
        if (s.round !== round) { round = s.round; push('ROUND_START', s, { unitStates: {} }); }
        if (!s.skill) return;
        const actor = s.pos ? units.find(u => u.unitId.endsWith(`_${s.pos}`)).unitId : `ARTIFACT:${fight.artifact}`;
        if (s.bubble) push('STORY', s, { bubble: s.bubble, actorUnitId: actor });
        if (s.skill === SAIYAN.skill) { push('TRANSFORM', s, { actorUnitId: actor, targetUnitId: actor, skillName: s.skill, transformModelKey: SAIYAN.model }); return; }
        const dead = [];
        units.forEach((u, i) => {
            const left = Math.max(0, s.hp[i]);
            if (left >= hp[i]) return;
            push(s.pos ? ACTION[s.action] : 'ARTIFACT_SKILL', s, { actorUnitId: actor, targetUnitId: u.unitId, skillName: s.skill, amount: hp[i] - s.hp[i], targetHpAfter: left, crit: Boolean(s.crit[i]) });
            hp[i] = left;
            if (!left) dead.push(u.unitId);
        });
        dead.forEach(id => push('DEATH', s, { actorUnitId: id, targetUnitId: id }));
    });
    push('BATTLE_END', { round }, {});
    return { stageNumber: 0, stageCode: 'PROLOGUE', stageTitle: 'Khởi đầu', victory: true, totalRounds: round, maxRounds: round, playerAura: null, enemyAura: null, initialUnits: units, events, rewards: null };
}

function showBubble(text, unit, field) {
    const box = css(document.createElement('div'), { position: 'absolute', left: `${Math.min(530, Math.max(10, unit.x - (unit.playerSide ? 20 : 160)))}px`, bottom: `${unit.y + 160}px`, width: '180px', height: '90px', zIndex: 40,
        display: 'flex', alignItems: 'center', justifyContent: 'center', padding: '2px 12px 26px', boxSizing: 'border-box', pointerEvents: 'none', textAlign: 'center',
        font: `700 ${text.length > 30 ? 13 : 16}px/1.15 'HVBV-UTM',system-ui,sans-serif`, color: '#fff', textShadow: '0 0 3px #000,0 1px 2px #000' });
    const bg = css(document.createElement('div'), { position: 'absolute', inset: '0', zIndex: -1, background: `url('${ICON}UIMain/first_fight.png') center/100% 100% no-repeat`, transform: unit.playerSide ? '' : 'scaleX(-1)' });
    box.append(bg, document.createTextNode(text));
    field.appendChild(box);
    box.animate?.([{ transform: 'scale(.3)' }, { transform: 'scale(1)' }], { duration: 100 });
    return new Promise(done => setTimeout(() => { box.remove(); done(); }, 1100));
}

const artifactsOf = id => (id ? { equippedArtifactId: id, artifacts: [{ id, unlocked: true, shape: 60000 + id, icon: 60000 + id, name: '', level: 1 }] } : null);

/** Diễn đủ 3 trận mở đầu; bỏ qua được ở bất kỳ lúc nào. */
export async function playPrologue() {
    const data = await loadStory();
    let skipped = false;
    for (const fight of data.fights) {
        if (skipped) break;
        const report = reportOf(fight, data.first);
        // eslint-disable-next-line no-await-in-loop
        await new Promise((resolve) => {
            playBattle(report, {
                host: document.getElementById('classicRoot'), ground: PROLOGUE_GROUND, title: report.stageTitle, enemyName: 'Đại Lăng Tẩm Nazarick', playerName: state.data?.profile?.username || 'Bạn', scripted: { artifacts: artifactsOf(fight.artifact) },
                customWin: close => close(), onClose: resolve, onSkip: () => { skipped = true; },
                onStory: (ev, ctx) => (ev.lines ? openStory(ev.lines, { canSkip: true, onMount: ctx?.registerStoryClose }) : ctx?.unit && showBubble(ev.bubble, ctx.unit, ctx.field)),
            }).catch(resolve);
        });
    }
}

/** Người mới tinh (chưa qua ải nào, chưa xem hướng dẫn Thành Chính) xem trận mở đầu đúng một lần. */
export async function maybePrologue() {
    const p = state.data?.profile;
    if (!p || Number(p.highestClearedStage || 0) > 0 || !shouldShowGuide(PROLOGUE_KEY) || !shouldShowGuide('city')) return;
    await markGuideCompleted(PROLOGUE_KEY).catch(() => {});
    await playPrologue();
}
