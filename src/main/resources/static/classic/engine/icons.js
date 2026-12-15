// Classic — icon vật phẩm chỉ lấy từ gói icon gốc (không dùng SVG vẽ tay của giao diện cũ).
// Thiếu icon trong gói thì hiện ô chữ tạm để dễ nhận ra chỗ cần bổ sung.

import { packIcon, packItemKey } from './icon-pack.js';

const ROMAN = ['', 'I', 'II', 'III', 'IV'];
const SIGIL_BADGE = { LIFE: '❤', ATTACK: '⚔', SPEED: '💨', CRIT: '💥', GUARD: '🛡', CONTROL: '🌀' };

function placeholder(label, size) {
    const s = Math.max(16, Number(size) || 44);
    return `<span class="cl-ico-missing" title="${label}" style="display:inline-grid;place-items:center;width:${s}px;height:${s}px;`
        + `border-radius:8px;background:#3a3550;color:#cfc8ff;font:700 ${Math.round(s * 0.22)}px system-ui;text-align:center;`
        + `overflow:hidden">${String(label).slice(0, 10)}</span>`;
}

export function renderTalentIcon(talentCode, grade = 1, size = 40, variant = 'item') {
    const g = Math.max(1, Math.min(4, Number(grade || 1)));
    return packIcon(variant === 'skill' ? `talentskill:${talentCode}:${g}` : `talent:${talentCode}`, size, variant === 'skill' ? '' : ROMAN[g])
        || placeholder(`${talentCode} ${ROMAN[g]}`, size);
}

export function renderSigilIcon(sigilType = 'ATTACK', grade = 'BLUE', size = 44) {
    return packIcon(`sigil:${grade}`, size, SIGIL_BADGE[sigilType] || '') || placeholder(`Ấn ${grade}`, size);
}

export function renderEquipIcon(slotType, setType = 'VALOR', grade = 'GREEN', size = 44) {
    return packIcon(`equip:${slotType}:${setType}:${grade}`, size) || placeholder(slotType, size);
}

export function renderRelicIcon(slotType = 'CROWN', setType = 'CRIMSON_FLAME', grade = 'PERFECT', size = 44) {
    return packIcon(`relic:${slotType}:${setType}`, size) || placeholder(slotType, size);
}

export function renderItemIcon(code, size = 44) {
    const key = packItemKey(code);
    return (key && packIcon(key, size)) || placeholder(code, size);
}

export function renderArtifactIcon(code, size = 48) {
    return packIcon(`artifact:${code}`, size) || placeholder(code, size);
}

export function renderDuelMonsterIcon(code, size = 48) {
    return packIcon(`duel:${code}`, size) || placeholder(code, size);
}
