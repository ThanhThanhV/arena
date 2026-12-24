// Classic — lập danh sách hiệu ứng Spine một trận thật sự dùng tới, theo đúng thứ tự xuất hiện trong BattleReport.
// Biên bản trận đã biết trước ai tung chiêu gì ở hiệp mấy, nên chỉ cần chờ phần của hiệp 1, còn lại nạp dần trong lúc đánh.
// Thiếu sót (nếu có) không làm mất hiệu ứng: battle.js vẫn tự nạp khi tung chiêu.
import { BUFF_FX_DIR, FX_DIR, GAME, loadEffects, warmBattleStage } from '../engine/spine-stage.js';

const HEAL_FX = 24510110111;
/** TAB_EffectPerfor[1091110] "Hồi sinh thường". */
export const REBIRTH_FX = 100180111;

/** Mô hình, heroId và bảng hiệu ứng của một tướng trong trận. */
export function unitProfile(u, fx, fallbackModels) {
    const rawModel = typeof u.assetKey === 'string' && u.assetKey.startsWith('sanim_')
        ? u.assetKey : (fallbackModels[u.role] || fallbackModels.DPS);
    const modelKey = rawModel.replace('sanim_', '');
    const templateId = Number(String(u.templateCode || '').match(/\d{5,}/)?.[0] || 0);
    // Giữ nguyên modelKey gốc (vd Gojo 525171) ngay cả khi chưa có PNG Spine để banner, ảnh đại diện & âm thanh kỹ năng luôn chuẩn xác.
    const heroId = (templateId && fx[templateId]) ? templateId : (Math.floor(Number(modelKey.split('_')[0]) / 10) || templateId);
    // Ưu tiên hiệu ứng riêng theo skin (TAB_Skin.u_EffectPerforID) rồi mới rơi về heroId gốc.
    return { rawModel, modelKey, heroId, perf: fx[modelKey] || fx[heroId] || {} };
}

export function perfEffectIds(pf, out = new Set()) {
    if (!pf) return out;
    [...(pf.start || []), ...(pf.aux || []), ...(pf.scene || []), ...(pf.hit ? [pf.hit] : [])].forEach((e) => {
        if (Array.isArray(e) && e[0]) out.add(e[0]);
    });
    if (pf.orbId) out.add(pf.orbId);
    if (Array.isArray(pf.stages)) pf.stages.forEach(st => perfEffectIds(st, out));
    return out;
}

/** Hiệu ứng của một lá bài Duel Disk (cùng quy tắc chọn với lúc tung bài). */
function duelEffectIds(cardId, table) {
    const card = table?.byCardId?.[String(cardId)] || table?.byCardType?.[String(Math.floor(cardId / 100))] || table?.byCardId?.['1110'] || null;
    const starts = card?.startEffects?.length ? card.startEffects : [[1211110]];
    return [...starts.map(([id]) => id), ...(card?.auxEffects || []).map(([id]) => id), card?.hitEffect?.[0] || 0];
}

/**
 * @returns {{model: string, dir: string, cast: number, foe: boolean, support: boolean}[]} không trùng, xếp theo lần dùng đầu tiên.
 *   cast: lượt ra chiêu thứ mấy của trận (từ 1) thì dùng tới;
 *   foe: chỉ phe địch dùng (dọn trước khi cần bớt bộ nhớ); support: vẽ trên lớp Tiếp Ứng phía trước.
 */
export function planBattleEffects({ report, fx, duelTable, fallbackModels, actionPerf, specialPerf, supportCastKind, artifacts, supports, supportSprites }) {
    const plan = new Map();
    const units = new Map();
    const enlist = (u, id = u?.unitId) => { if (u && id) units.set(id, { ...unitProfile(u, fx, fallbackModels), foe: !u.playerSide }); };
    (report.initialUnits || []).forEach(u => enlist(u));
    // Rimuru tung chiêu ngay từ ô Viện Quân, trước khi vào sân
    [report.playerReinforcement, report.enemyReinforcement].forEach((u, i) => { if (u) enlist({ ...u, playerSide: i === 0 }); });

    let cast = 0;
    let lastCast = '';
    const add = (model, dir, foe, support = false) => {
        const key = `${support ? 'S' : ''}${dir}${model}`;
        const known = plan.get(key);
        if (known) known.foe = known.foe && foe;
        else plan.set(key, { model, dir, cast, foe, support });
    };
    const addFx = (ids, foe, support = false) => { for (const id of ids) if (id) add(`seffect_${id}`, FX_DIR, foe, support); };

    for (const ev of (report.events || [])) {
        const tag = String(ev.actorUnitId || '');
        const parts = tag.split(':');
        const foeTag = tag.endsWith(':E');
        const unit = units.get(tag);
        if (ev.type === 'ROUND_START') continue;
        const casting = ev.type === 'HEAL' || ev.type === 'BUFF' ? supportCastKind(ev) : ev.type;
        const castId = `${ev.round}|${tag}|${casting}|${ev.skillName}`;
        if (casting && ev.type !== 'DEATH' && castId !== lastCast) { cast += 1; lastCast = castId; }
        if (ev.type === 'REINFORCEMENT_ENTER') {
            const foe = tag.startsWith('E_');
            const snap = foe ? report.enemyReinforcement : report.playerReinforcement;
            if (snap) enlist({ ...snap, playerSide: !foe }, tag || snap.unitId);
            continue;
        }
        if (ev.type === 'HEAL') {
            const reborn = !supportCastKind(ev) && /hồi sinh|\[Bảo Hộ\]/.test(ev.message || '');
            addFx([reborn ? REBIRTH_FX : HEAL_FX], Boolean(unit?.foe));
        }
        if (tag.startsWith('SUPPORT:')) {
            const s = supports[Math.max(1, Math.min(10, Number(parts[2] || 1)))] || supports[1];
            s.start.forEach(([id, order]) => addFx([id], foeTag, Number(order) >= 0));
            addFx([s.hit?.[0], ...(s.aux || []).map(([id]) => id)], foeTag);
        } else if (tag.startsWith('SUPPORT_SPRITE:')) {
            const s = supportSprites[Math.max(1, Math.min(10, Number(parts[2] || 1)))] || supportSprites[1];
            addFx([s.hit[0]], foeTag);
        } else if (ev.type === 'DUEL_DISK_SKILL' || tag.startsWith('DUEL:') || tag.startsWith('DUEL_CARD:')) {
            addFx(duelEffectIds(tag.startsWith('DUEL_CARD:') ? Number(parts[1] || 0) : 0, duelTable), foeTag);
        } else if (ev.type === 'ARTIFACT_SKILL') {
            const a = artifacts(tag);
            addFx([a.start[0], a.hit?.[0]], foeTag);
        } else if (ev.type === 'TRANSFORM') {
            const tu = units.get(ev.actorUnitId || ev.targetUnitId);
            const model = String(ev.transformModelKey || '');
            if (tu && model) {
                addFx(perfEffectIds(tu.perf.transform || fx[tu.heroId]?.transform), tu.foe);
                if (model !== tu.rawModel) add(model, GAME, tu.foe);
                if (model.includes('5151911')) add('sbuff_50', BUFF_FX_DIR, tu.foe); // hào quang Hình thái Ác Ma của Asta
                tu.modelKey = model.replace(/^sanim_/, '');
                tu.perf = fx[tu.modelKey] || fx[tu.heroId] || tu.perf;
            }
        } else if (unit) {
            const kind = actionPerf[ev.type] ? ev.type : supportCastKind(ev);
            const passive = ev.type === 'PASSIVE_TRIGGER' && Number(ev.amount) > 0;
            const special = specialPerf(unit, ev);
            if (special) addFx(perfEffectIds(special), unit.foe);
            else if (kind || passive) {
                const key = actionPerf[kind || 'BASIC_ATTACK'];
                addFx(perfEffectIds(unit.perf[key] || (key === 'att' ? fx.basic : null)), unit.foe);
            }
        }
    }
    return [...plan.values()];
}

/** Chạy lần lượt các việc nạp, tối đa `lanes` việc cùng lúc, để điện thoại không phải giải nén dồn dập giữa trận. */
export async function loadInOrder(jobs, lanes, stopped) {
    const queue = [...jobs];
    const lane = async () => {
        while (queue.length && !stopped()) {
            try { await queue.shift()(); } catch { /* lúc tung chiêu sẽ tự nạp lại */ }
        }
    };
    await Promise.all(Array.from({ length: lanes }, lane));
}

// ---------------------------------------------------------------- nạp trước khi bấm đánh
const TEAM_KEY = 'hvbv_battle_team';

/** Nhớ những mẫu đội mình vừa dùng để lần mở game sau nạp sẵn ngay ở sảnh. */
export function rememberTeam(items) {
    try { localStorage.setItem(TEAM_KEY, JSON.stringify(items.slice(0, 60))); } catch { /* bộ nhớ trình duyệt bị chặn: lần sau nạp như thường */ }
}

export function warmTeam() {
    let items = [];
    try { items = JSON.parse(localStorage.getItem(TEAM_KEY) || '[]'); } catch { /* dữ liệu hỏng: bỏ qua */ }
    items = Array.isArray(items) ? items.filter(i => Array.isArray(i) && typeof i[0] === 'string' && typeof i[1] === 'string') : [];
    void warmBattleStage(items, { team: true });
}

/** Người chơi đang xem đối thủ: nạp sẵn tướng, rồi đánh thường và chiêu 1, cuối cùng là tuyệt kỹ của họ. modelIds: mã hình tướng (herohead_<id>). */
export async function warmFoes(modelIds) {
    const ids = [...new Set((modelIds || []).filter(Boolean).map(String))];
    if (!ids.length) return;
    const fx = await loadEffects();
    const effects = new Set();
    const perfs = ids.map(id => unitProfile({ assetKey: `sanim_${id}` }, fx, {}).perf);
    perfs.forEach((perf) => { perfEffectIds(perf.att || fx.basic, effects); perfEffectIds(perf.skill, effects); });
    perfs.forEach((perf) => { perfEffectIds(perf.ult, effects); });
    void warmBattleStage([...ids.map(id => [GAME, `sanim_${id}`]), ...[...effects].map(id => [FX_DIR, `seffect_${id}`])]);
}
