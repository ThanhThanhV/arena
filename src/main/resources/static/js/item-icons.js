// Bespoke Học Viện Bá Vương Comic/Anime Vector Icon Library
// Crisp multi-layered SVGs with unique gradient IDs (zero ID collisions, zero blur at any DPR)

import { packIcon, packItemKey } from './hvbv-icon-pack.js?v=hvbv148';

let _iconUid = 1;
const uid = (prefix) => `${prefix}_${_iconUid++}`;

const GRADE_PALETTE = {
    GREEN:  { bg1: '#86efac', bg2: '#16a34a', rim: '#14532d', hi: '#dcfce7', glow: '#4ade80' },
    BLUE:   { bg1: '#7dd3fc', bg2: '#0284c7', rim: '#0c4a6e', hi: '#e0f2fe', glow: '#38bdf8' },
    PURPLE: { bg1: '#d8b4fe', bg2: '#7e22ce', rim: '#3b0764', hi: '#f3e8ff', glow: '#c084fc' },
    ORANGE: { bg1: '#fde047', bg2: '#ea580c', rim: '#7c2d12', hi: '#fef9c3', glow: '#f97316' },
    RED:    { bg1: '#fda4af', bg2: '#dc2626', rim: '#7f1d1d', hi: '#ffe4e6', glow: '#ef4444' },
    GOLD:   { bg1: '#fef9c3', bg2: '#eab308', rim: '#78350f', hi: '#ffffff', glow: '#facc15' }
};

const TALENT_GRADE_PALETTE = {
    1: { bg1: '#4ade80', bg2: '#15803d', bg3: '#052e16', stroke: '#dcfce7', accent: '#bbf7d0' },
    2: { bg1: '#38bdf8', bg2: '#0369a1', bg3: '#082f49', stroke: '#e0f2fe', accent: '#bae6fd' },
    3: { bg1: '#c084fc', bg2: '#7e22ce', bg3: '#2e1065', stroke: '#f3e8ff', accent: '#e9d5ff' },
    4: { bg1: '#fde047', bg2: '#dc2626', bg3: '#450a0a', stroke: '#fef9c3', accent: '#fef08a' }
};

const SET_ACCENT = {
    VALOR:    { main: '#ef4444', sub: '#facc15', metal: '#f8fafc', dark: '#7f1d1d' },
    GUARDIAN: { main: '#38bdf8', sub: '#94a3b8', metal: '#e2e8f0', dark: '#0c4a6e' },
    TEMPEST:  { main: '#22d3ee', sub: '#fde047', metal: '#cffafe', dark: '#164e63' },
    ARCANE:   { main: '#a855f7', sub: '#f472b6', metal: '#f3e8ff', dark: '#3b0764' }
};

// Biểu tượng loại Ấn Ký hiện ở góc khi dùng gói icon gốc (icon gốc chỉ phân theo bậc).
const SIGIL_BADGE = { LIFE: '❤', ATTACK: '⚔', SPEED: '💨', CRIT: '💥', GUARD: '🛡', CONTROL: '🌀' };

function svgWrap(inner, size = 44, cls = 'hv-svg-ico') {
    return `<svg class="${cls}" viewBox="0 0 64 64" width="${size}" height="${size}" aria-hidden="true">${inner}</svg>`;
}

/**
 * 16 distinct Equipment artworks (4 slots × 4 sets) tinted by 5 grades (GREEN..RED)
 */
export function renderEquipIcon(slotType, setType = 'VALOR', grade = 'GREEN', size = 44) {
    const packed = packIcon(`equip:${slotType}:${setType}:${grade}`, size);
    if (packed) return packed;
    const gp = GRADE_PALETTE[grade] || GRADE_PALETTE.GREEN;
    const sp = SET_ACCENT[setType] || SET_ACCENT.VALOR;
    const gBg = uid('eqbg');
    const gMet = uid('eqmt');
    const gCore = uid('eqcr');

    const bg = `
        <defs>
            <radialGradient id="${gBg}" cx="38%" cy="32%" r="72%">
                <stop offset="0%" stop-color="${gp.hi}"/>
                <stop offset="48%" stop-color="${gp.bg1}"/>
                <stop offset="100%" stop-color="${gp.bg2}"/>
            </radialGradient>
            <linearGradient id="${gMet}" x1="0%" y1="0%" x2="100%" y2="100%">
                <stop offset="0%" stop-color="#ffffff"/>
                <stop offset="45%" stop-color="${sp.metal}"/>
                <stop offset="100%" stop-color="#64748b"/>
            </linearGradient>
            <linearGradient id="${gCore}" x1="0%" y1="0%" x2="100%" y2="100%">
                <stop offset="0%" stop-color="${sp.sub}"/>
                <stop offset="100%" stop-color="${sp.main}"/>
            </linearGradient>
        </defs>
        <rect x="3" y="3" width="58" height="58" rx="10" fill="url(#${gBg})" stroke="#14141f" stroke-width="2.5"/>
        <circle cx="32" cy="32" r="22" fill="${gp.hi}" opacity="0.22"/>
    `;

    let art = '';
    if (slotType === 'WEAPON') {
        if (setType === 'GUARDIAN') {
            // Titan Battle Hammer
            art = `
                <path d="M16 49 L39 26" stroke="#475569" stroke-width="6.5" stroke-linecap="round"/>
                <path d="M16 49 L39 26" stroke="#cbd5e1" stroke-width="2.5" stroke-linecap="round"/>
                <path d="M27 12 L52 37 L44 45 L19 20 Z" fill="url(#${gMet})" stroke="#14141f" stroke-width="2.4" stroke-linejoin="round"/>
                <path d="M31 19 L45 33 L41 37 L27 23 Z" fill="url(#${gCore})" stroke="#14141f" stroke-width="1.6"/>
                <circle cx="15" cy="50" r="4" fill="${sp.sub}" stroke="#14141f" stroke-width="2"/>
            `;
        } else if (setType === 'TEMPEST') {
            // Twin Plasma Cyber Blades
            art = `
                <path d="M12 46 L44 10 L51 15 L23 50 Z" fill="url(#${gMet})" stroke="#14141f" stroke-width="2.2" stroke-linejoin="round"/>
                <path d="M18 44 L45 14" stroke="url(#${gCore})" stroke-width="3.5" stroke-linecap="round"/>
                <path d="M52 46 L20 10 L13 15 L41 50 Z" fill="url(#${gMet})" stroke="#14141f" stroke-width="2.2" stroke-linejoin="round"/>
                <path d="M46 44 L19 14" stroke="url(#${gCore})" stroke-width="3.5" stroke-linecap="round"/>
                <circle cx="32" cy="32" r="5" fill="${sp.sub}" stroke="#14141f" stroke-width="2"/>
            `;
        } else if (setType === 'ARCANE') {
            // Astral Crystal Staff
            art = `
                <path d="M15 53 L41 25" stroke="#581c87" stroke-width="6" stroke-linecap="round"/>
                <path d="M15 53 L41 25" stroke="${sp.sub}" stroke-width="2" stroke-linecap="round"/>
                <path d="M34 11 C46 9 54 18 52 30 C49 21 42 18 35 20 Z" fill="${sp.sub}" stroke="#14141f" stroke-width="2.2" stroke-linejoin="round"/>
                <polygon points="44,14 51,21 44,28 37,21" fill="url(#${gCore})" stroke="#14141f" stroke-width="2"/>
                <circle cx="44" cy="21" r="2.5" fill="#ffffff"/>
            `;
        } else {
            // VALOR Flame Greatsword
            art = `
                <path d="M49 11 L52 15 L28 43 L21 36 Z" fill="url(#${gMet})" stroke="#14141f" stroke-width="2.4" stroke-linejoin="round"/>
                <path d="M48 15 L27 39" stroke="url(#${gCore})" stroke-width="3.2" stroke-linecap="round"/>
                <path d="M16 32 L32 48 L29 51 L13 35 Z" fill="${sp.sub}" stroke="#14141f" stroke-width="2.2" stroke-linejoin="round"/>
                <path d="M21 43 L13 51" stroke="#7f1d1d" stroke-width="5.5" stroke-linecap="round"/>
                <circle cx="24" cy="40" r="3.5" fill="${sp.main}" stroke="#14141f" stroke-width="1.8"/>
            `;
        }
    } else if (slotType === 'ARMOR') {
        if (setType === 'ARCANE') {
            // Mystic Mage Mantle
            art = `
                <path d="M20 14 L32 19 L44 14 L53 26 L46 31 L48 52 L16 52 L18 31 L11 26 Z" fill="url(#${gCore})" stroke="#14141f" stroke-width="2.4" stroke-linejoin="round"/>
                <path d="M25 18 L32 34 L39 18" fill="none" stroke="${sp.sub}" stroke-width="2.8" stroke-linejoin="round"/>
                <polygon points="32,26 36,32 32,38 28,32" fill="#fef08a" stroke="#14141f" stroke-width="1.8"/>
            `;
        } else if (setType === 'TEMPEST') {
            // Cyber Aero Jacket
            art = `
                <path d="M21 13 L32 18 L43 13 L52 24 L47 32 L45 51 L35 51 L32 40 L29 51 L19 51 L17 32 L12 24 Z" fill="${sp.dark}" stroke="#14141f" stroke-width="2.4" stroke-linejoin="round"/>
                <path d="M22 16 L32 29 L42 16" fill="none" stroke="${sp.main}" stroke-width="3"/>
                <path d="M22 36 L42 36" stroke="${sp.sub}" stroke-width="2.5" stroke-linecap="round"/>
            `;
        } else if (setType === 'GUARDIAN') {
            // Fortress Heavy Plate
            art = `
                <path d="M16 15 L26 12 L32 17 L38 12 L48 15 L54 27 L46 33 L45 51 L19 51 L18 33 L10 27 Z" fill="url(#${gMet})" stroke="#14141f" stroke-width="2.5" stroke-linejoin="round"/>
                <polygon points="32,23 41,28 39,41 32,45 25,41 23,28" fill="url(#${gCore})" stroke="#14141f" stroke-width="2"/>
                <circle cx="32" cy="33" r="3.5" fill="#ffffff"/>
            `;
        } else {
            // VALOR Heroic Breastplate
            art = `
                <path d="M17 15 L27 13 L32 19 L37 13 L47 15 L53 25 L45 31 L43 50 L32 54 L21 50 L19 31 L11 25 Z" fill="url(#${gCore})" stroke="#14141f" stroke-width="2.4" stroke-linejoin="round"/>
                <path d="M21 25 L32 34 L43 25" fill="none" stroke="${sp.sub}" stroke-width="3" stroke-linecap="round"/>
                <circle cx="32" cy="30" r="4" fill="#fef08a" stroke="#14141f" stroke-width="1.8"/>
            `;
        }
    } else if (slotType === 'BOOTS') {
        if (setType === 'TEMPEST') {
            // Winged Jet Boots
            art = `
                <path d="M24 14 L38 14 L38 38 L52 43 L52 51 L19 51 L21 36 Z" fill="url(#${gCore})" stroke="#14141f" stroke-width="2.4" stroke-linejoin="round"/>
                <path d="M22 21 L10 15 L14 24 L9 28 L21 29 Z" fill="${sp.sub}" stroke="#14141f" stroke-width="2" stroke-linejoin="round"/>
                <path d="M23 45 L49 45" stroke="#ffffff" stroke-width="2.2" stroke-linecap="round"/>
            `;
        } else {
            // Armored Greaves / Sabatons
            art = `
                <path d="M22 13 L39 13 L38 36 L52 42 L52 51 L17 51 L20 35 Z" fill="url(#${gMet})" stroke="#14141f" stroke-width="2.4" stroke-linejoin="round"/>
                <path d="M21 23 L38 23 L38 31 L20 31 Z" fill="url(#${gCore})" stroke="#14141f" stroke-width="1.8"/>
                <path d="M18 46 L51 46" stroke="${sp.sub}" stroke-width="3" stroke-linecap="round"/>
            `;
        }
    } else {
        // ACCESSORY
        if (setType === 'TEMPEST') {
            // Anime Sci-Fi Tactical Visor (inspired by Thor's blue visor!)
            art = `
                <path d="M10 28 C16 19 48 19 54 28 L50 41 C43 44 36 42 32 37 C28 42 21 44 14 41 Z" fill="url(#${gCore})" stroke="#14141f" stroke-width="2.5" stroke-linejoin="round"/>
                <path d="M16 28 L48 28 L45 36 C39 38 35 36 32 32 C29 36 25 38 19 36 Z" fill="#e0f2fe" opacity="0.85"/>
                <path d="M20 30 L28 30" stroke="#ffffff" stroke-width="2.5" stroke-linecap="round"/>
            `;
        } else if (setType === 'ARCANE') {
            // Floating Arcane Crystal Orb
            art = `
                <ellipse cx="32" cy="33" rx="22" ry="9" fill="none" stroke="${sp.sub}" stroke-width="2.5" transform="rotate(-24 32 33)"/>
                <circle cx="32" cy="33" r="14" fill="url(#${gCore})" stroke="#14141f" stroke-width="2.4"/>
                <circle cx="27" cy="28" r="4" fill="#ffffff" opacity="0.75"/>
                <polygon points="32,10 34,15 39,15 35,18 36,23 32,20 28,23 29,18 25,15 30,15" fill="#fef08a" stroke="#14141f" stroke-width="1.2"/>
            `;
        } else if (setType === 'GUARDIAN') {
            // Guardian Core Amulet
            art = `
                <path d="M20 12 Q32 24 44 12" fill="none" stroke="${sp.sub}" stroke-width="3" stroke-linecap="round"/>
                <polygon points="32,18 48,27 48,43 32,53 16,43 16,27" fill="url(#${gMet})" stroke="#14141f" stroke-width="2.4"/>
                <polygon points="32,24 42,30 42,40 32,46 22,40 22,30" fill="url(#${gCore})" stroke="#14141f" stroke-width="1.8"/>
                <circle cx="32" cy="35" r="3.5" fill="#ffffff"/>
            `;
        } else {
            // VALOR Crowned Signet Ring
            art = `
                <circle cx="32" cy="37" r="15" fill="none" stroke="${sp.sub}" stroke-width="6.5"/>
                <circle cx="32" cy="37" r="15" fill="none" stroke="#14141f" stroke-width="2"/>
                <polygon points="32,12 42,21 32,30 22,21" fill="url(#${gCore})" stroke="#14141f" stroke-width="2.2"/>
                <polygon points="32,15 37,21 32,24 27,21" fill="#ffffff" opacity="0.65"/>
            `;
        }
    }

    return svgWrap(`${bg}${art}`, size, 'hv-svg-ico hv-svg-equip');
}

/**
 * 19 distinct Talent Skill Emblems styled after Học Viện Bá Vương skill badges
 */
/** variant: 'item' = vật phẩm Thiên Phú (chip, túi/tiệm); 'skill' = kỹ năng đã lĩnh hội (ô trên tướng, kỹ năng Ấn Ký). */
export function renderTalentIcon(talentCode, grade = 1, size = 40, variant = 'item') {
    const g = Math.max(1, Math.min(4, Number(grade || 1)));
    const packed = packIcon(variant === 'skill' ? `talentskill:${talentCode}:${g}` : `talent:${talentCode}`, size, variant === 'skill' ? '' : ['', 'I', 'II', 'III', 'IV'][g]);
    if (packed) return packed;
    const p = TALENT_GRADE_PALETTE[g] || TALENT_GRADE_PALETTE[1];
    const gBg = uid('tlbg');
    const gSym = uid('tlsy');

    const bg = `
        <defs>
            <radialGradient id="${gBg}" cx="50%" cy="38%" r="72%">
                <stop offset="0%" stop-color="${p.bg1}"/>
                <stop offset="58%" stop-color="${p.bg2}"/>
                <stop offset="100%" stop-color="${p.bg3}"/>
            </radialGradient>
            <linearGradient id="${gSym}" x1="0%" y1="0%" x2="0%" y2="100%">
                <stop offset="0%" stop-color="#ffffff"/>
                <stop offset="100%" stop-color="${p.accent}"/>
            </linearGradient>
        </defs>
        <rect x="2.5" y="2.5" width="59" height="59" rx="10" fill="url(#${gBg})" stroke="#14141f" stroke-width="2.5"/>
        <rect x="6" y="6" width="52" height="52" rx="7" fill="none" stroke="${p.stroke}" stroke-width="1.2" opacity="0.5"/>
    `;

    let sym = '';
    switch (talentCode) {
        case 'FURY_CRIT': // Exploding Crit Starburst
            sym = `<polygon points="32,9 37,24 53,20 42,32 54,44 38,40 32,55 26,40 10,44 22,32 11,20 27,24" fill="url(#${gSym})" stroke="#14141f" stroke-width="2.2" stroke-linejoin="round"/>
                   <circle cx="32" cy="32" r="6" fill="#facc15" stroke="#14141f" stroke-width="1.8"/>`;
            break;
        case 'BRUTAL_CRIT': // Jagged Lightning Cleave
            sym = `<polygon points="38,9 17,34 30,34 24,55 47,28 34,28" fill="#fef08a" stroke="#14141f" stroke-width="2.4" stroke-linejoin="round"/>`;
            break;
        case 'ARMOR_PIERCE': // Spear piercing cracked shield (Đâm Xuyên IV!)
            sym = `<path d="M20 18 L44 18 L42 38 L32 48 L22 38 Z" fill="#94a3b8" stroke="#14141f" stroke-width="2.2" opacity="0.85"/>
                   <path d="M12 52 L48 16" stroke="#ffffff" stroke-width="4.5" stroke-linecap="round"/>
                   <polygon points="53,11 49,24 40,15" fill="#fef08a" stroke="#14141f" stroke-width="2"/>`;
            break;
        case 'COMBO_STRIKE': // Crossed Twin Velocity Blades
            sym = `<path d="M13 47 L46 14 L51 19 L18 52 Z" fill="url(#${gSym})" stroke="#14141f" stroke-width="2.2"/>
                   <path d="M51 47 L18 14 L13 19 L46 52 Z" fill="#fef08a" stroke="#14141f" stroke-width="2.2"/>`;
            break;
        case 'ULT_RECAST': // Liên Phát — twin circular recast arrows around a star
            sym = `<path d="M14 30 A18 18 0 0 1 46 20" fill="none" stroke="url(#${gSym})" stroke-width="5" stroke-linecap="round"/>
                   <polygon points="50,12 51,27 38,22" fill="#fef08a" stroke="#14141f" stroke-width="2"/>
                   <path d="M50 34 A18 18 0 0 1 18 44" fill="none" stroke="#fef08a" stroke-width="5" stroke-linecap="round"/>
                   <polygon points="14,52 13,37 26,42" fill="url(#${gSym})" stroke="#14141f" stroke-width="2"/>
                   <polygon points="32,23 35,30 42,30 36,35 38,42 32,38 26,42 28,35 22,30 29,30" fill="#facc15" stroke="#14141f" stroke-width="1.6"/>`;
            break;
        case 'LIFE_STEAL': // Crimson Blood Crystal & Swirl
            sym = `<path d="M32 10 C32 10 49 28 49 40 C49 49 41 55 32 55 C23 55 15 49 15 40 C15 28 32 10 32 10 Z" fill="#fb7185" stroke="#14141f" stroke-width="2.4"/>
                   <path d="M25 36 C25 43 30 47 36 46" fill="none" stroke="#ffffff" stroke-width="3" stroke-linecap="round"/>`;
            break;
        case 'DAMAGE_AMP': // Blazing Wrath Flame
            sym = `<path d="M33 9 C42 19 49 26 48 39 C47 49 40 55 31 55 C21 55 15 47 16 37 C17 29 22 25 23 19 C26 23 28 24 29 24 C28 17 30 12 33 9 Z" fill="#fde047" stroke="#14141f" stroke-width="2.4" stroke-linejoin="round"/>
                   <path d="M32 28 C37 33 39 39 36 46 C33 49 28 49 26 45 C24 40 27 34 32 28 Z" fill="#ef4444" stroke="#14141f" stroke-width="1.6"/>`;
            break;
        case 'EAGLE_EYE': // Sniper Target Reticle
            sym = `<circle cx="32" cy="32" r="18" fill="none" stroke="url(#${gSym})" stroke-width="3.5"/>
                   <circle cx="32" cy="32" r="7" fill="#fef08a" stroke="#14141f" stroke-width="2"/>
                   <path d="M32 8 L32 18 M32 46 L32 56 M8 32 L18 32 M46 32 L56 32" stroke="#ffffff" stroke-width="3" stroke-linecap="round"/>`;
            break;
        case 'DIVINE_BODY': // Sacred Winged Heart
            sym = `<path d="M32 51 C15 39 11 28 15 20 C19 13 28 14 32 21 C36 14 45 13 49 20 C53 28 49 39 32 51 Z" fill="#fb7185" stroke="#14141f" stroke-width="2.4"/>
                   <path d="M27 29 L37 29 M32 24 L32 34" stroke="#ffffff" stroke-width="3.2" stroke-linecap="round"/>`;
            break;
        case 'IRON_WALL': // Fortified Tower Shield
            sym = `<path d="M15 14 L32 10 L49 14 L47 36 C46 45 39 51 32 54 C25 51 18 45 17 36 Z" fill="url(#${gSym})" stroke="#14141f" stroke-width="2.5"/>
                   <path d="M32 16 L32 48 M21 28 L43 28" stroke="#14141f" stroke-width="3" stroke-linecap="round"/>`;
            break;
        case 'THORNS_REFLECT': // Spiked Rebound Barrier
            sym = `<polygon points="32,10 40,21 53,21 44,32 53,43 40,43 32,54 24,43 11,43 20,32 11,21 24,21" fill="#fb923c" stroke="#14141f" stroke-width="2.2" stroke-linejoin="round"/>
                   <circle cx="32" cy="32" r="9" fill="#ffffff" stroke="#14141f" stroke-width="2"/>`;
            break;
        case 'RESURRECTION': // Rising Phoenix Crest
            sym = `<path d="M10 26 C18 18 26 24 32 34 C38 24 46 18 54 26 C49 37 42 42 32 45 C22 42 15 37 10 26 Z" fill="#fde047" stroke="#14141f" stroke-width="2.3" stroke-linejoin="round"/>
                   <path d="M32 11 L37 26 L32 52 L27 26 Z" fill="#ffffff" stroke="#14141f" stroke-width="2"/>`;
            break;
        case 'CRIT_WARD': // Dome Deflecting Shattered Star (Kháng Bạo IV!)
            sym = `<circle cx="32" cy="33" r="19" fill="url(#${gSym})" stroke="#14141f" stroke-width="2.4" opacity="0.92"/>
                   <path d="M20 22 L44 44 M44 22 L20 44" stroke="#dc2626" stroke-width="4" stroke-linecap="round"/>
                   <circle cx="32" cy="33" r="11" fill="none" stroke="#14141f" stroke-width="2.2"/>`;
            break;
        case 'PHANTOM_STEP': // Winged Speed Shadow Boot (Nhanh Nhẹn IV!)
            sym = `<path d="M16 40 C24 28 34 22 48 16 L44 27 L52 27 C42 36 33 44 20 49 Z" fill="url(#${gSym})" stroke="#14141f" stroke-width="2.3" stroke-linejoin="round"/>
                   <path d="M11 26 L26 26 M10 34 L22 34" stroke="#fef08a" stroke-width="3" stroke-linecap="round"/>`;
            break;
        case 'IRON_WILL': // Indestructible Diamond Crest
            sym = `<polygon points="32,10 51,26 42,52 22,52 13,26" fill="url(#${gSym})" stroke="#14141f" stroke-width="2.4" stroke-linejoin="round"/>
                   <polygon points="32,18 42,27 37,43 27,43 22,27" fill="#38bdf8" stroke="#14141f" stroke-width="1.8"/>`;
            break;
        case 'SWIFT_WIND': // Triple Aero Wind Blades
            sym = `<path d="M12 22 Q30 14 48 20 Q36 24 22 28 Z" fill="#ffffff" stroke="#14141f" stroke-width="2"/>
                   <path d="M10 34 Q32 25 53 32 Q39 37 20 41 Z" fill="#fef08a" stroke="#14141f" stroke-width="2"/>
                   <path d="M16 46 Q34 39 50 45 Q38 49 24 52 Z" fill="#ffffff" stroke="#14141f" stroke-width="2"/>`;
            break;
        case 'PURIFY_MIND': // Radiant Holy Nova
            sym = `<path d="M32 9 L37 27 L55 32 L37 37 L32 55 L27 37 L9 32 L27 27 Z" fill="#fef9c3" stroke="#14141f" stroke-width="2.3" stroke-linejoin="round"/>
                   <circle cx="32" cy="32" r="5" fill="#38bdf8" stroke="#14141f" stroke-width="1.8"/>`;
            break;
        case 'AEGIS_WARD': // Hexagonal Energy Dome
            sym = `<polygon points="32,10 51,21 51,43 32,54 13,43 13,21" fill="#7dd3fc" stroke="#14141f" stroke-width="2.5"/>
                   <polygon points="32,18 44,25 44,39 32,46 20,39 20,25" fill="#ffffff" opacity="0.7" stroke="#0369a1" stroke-width="1.8"/>`;
            break;
        case 'SOUL_FOCUS': // Mystic Third-Eye Crystal
            sym = `<path d="M9 32 Q32 13 55 32 Q32 51 9 32 Z" fill="url(#${gSym})" stroke="#14141f" stroke-width="2.4"/>
                   <circle cx="32" cy="32" r="9" fill="#a855f7" stroke="#14141f" stroke-width="2"/>
                   <circle cx="32" cy="32" r="3.5" fill="#fef08a"/>`;
            break;
        case 'SACRED_MEND': // Luminous Emerald Healing Cross & Leaves
            sym = `<path d="M26 13 L38 13 L38 26 L51 26 L51 38 L38 38 L38 51 L26 51 L26 38 L13 38 L13 26 L26 26 Z" fill="#bbf7d0" stroke="#14141f" stroke-width="2.4" stroke-linejoin="round"/>
                   <circle cx="32" cy="32" r="5" fill="#22c55e" stroke="#14141f" stroke-width="1.6"/>`;
            break;
        default:
            sym = `<polygon points="32,12 50,32 32,52 14,32" fill="url(#${gSym})" stroke="#14141f" stroke-width="2.4"/>`;
    }

    return svgWrap(`${bg}${sym}`, size, 'hv-svg-ico hv-svg-talent');
}

/**
 * Faceted 3D Hexagonal Energy Crystal Ấn Ký (exact Học Viện Bá Vương crystal core)
 */
export function renderSigilIcon(sigilType = 'ATTACK', grade = 'BLUE', size = 44) {
    const packed = packIcon(`sigil:${grade}`, size, SIGIL_BADGE[sigilType] || '');
    if (packed) return packed;
    const gp = GRADE_PALETTE[grade] || GRADE_PALETTE.BLUE;
    const gShell = uid('sgsh');
    const gCore = uid('sgcr');

    let glyph = '';
    switch (sigilType) {
        case 'LIFE':
            glyph = `<path d="M32 42 C23 35 20 29 22 25 C24 21 29 22 32 26 C35 22 40 21 42 25 C44 29 41 35 32 42 Z" fill="#ffffff" stroke="#14141f" stroke-width="1.8"/>`;
            break;
        case 'ATTACK':
            glyph = `<path d="M22 42 L41 21 L44 24 L25 45 Z" fill="#ffffff" stroke="#14141f" stroke-width="1.8"/><path d="M22 35 L30 43" stroke="#fef08a" stroke-width="3" stroke-linecap="round"/>`;
            break;
        case 'SPEED':
            glyph = `<polygon points="36,19 23,34 31,34 27,45 41,30 33,30" fill="#fef08a" stroke="#14141f" stroke-width="1.8" stroke-linejoin="round"/>`;
            break;
        case 'CRIT':
            glyph = `<polygon points="32,19 35,28 45,27 37,33 41,43 32,37 23,43 27,33 19,27 29,28" fill="#fef08a" stroke="#14141f" stroke-width="1.6" stroke-linejoin="round"/>`;
            break;
        case 'GUARD':
            glyph = `<path d="M23 23 L32 20 L41 23 L40 35 C39 40 36 43 32 45 C28 43 25 40 24 35 Z" fill="#ffffff" stroke="#14141f" stroke-width="1.8"/>`;
            break;
        default: // CONTROL
            glyph = `<circle cx="32" cy="32" r="9" fill="#ffffff" stroke="#14141f" stroke-width="1.8"/><circle cx="32" cy="32" r="4" fill="${gp.bg2}"/>`;
            break;
    }

    const inner = `
        <defs>
            <linearGradient id="${gShell}" x1="0%" y1="0%" x2="100%" y2="100%">
                <stop offset="0%" stop-color="#fef08a"/>
                <stop offset="50%" stop-color="#ca8a04"/>
                <stop offset="100%" stop-color="#713f12"/>
            </linearGradient>
            <radialGradient id="${gCore}" cx="40%" cy="35%" r="65%">
                <stop offset="0%" stop-color="#ffffff"/>
                <stop offset="35%" stop-color="${gp.bg1}"/>
                <stop offset="100%" stop-color="${gp.bg2}"/>
            </radialGradient>
        </defs>
        <polygon points="32,4 56,18 56,46 32,60 8,46 8,18" fill="url(#${gShell})" stroke="#14141f" stroke-width="2.6" stroke-linejoin="round"/>
        <polygon points="32,10 50,21 50,43 32,54 14,43 14,21" fill="url(#${gCore})" stroke="#14141f" stroke-width="2" stroke-linejoin="round"/>
        <path d="M32 10 L32 16 M50 21 L44 24 M50 43 L44 40 M32 54 L32 48 M14 43 L20 40 M14 21 L20 24" stroke="#ffffff" stroke-width="1.6" opacity="0.65"/>
        ${glyph}
        <circle cx="22" cy="21" r="2.2" fill="#ffffff" opacity="0.9"/>
    `;
    return svgWrap(inner, size, 'hv-svg-ico hv-svg-sigil');
}

/**
 * Distinct Bag Items, Shop Offers & Currencies
 */
export function renderItemIcon(code, size = 44) {
    const packKey = packItemKey(code);
    const packed = packKey && packIcon(packKey, size);
    if (packed) return packed;
    const k = String(code || '').toUpperCase();
    const g1 = uid('it1');
    const g2 = uid('it2');

    // Red Equipment Set Selector Chest
    if (k.includes('RED_EQUIP_SET_BOX')) {
        return svgWrap(`
            <defs>
                <linearGradient id="${g1}" x1="0%" y1="0%" x2="0%" y2="100%">
                    <stop offset="0%" stop-color="#f87171"/><stop offset="55%" stop-color="#dc2626"/><stop offset="100%" stop-color="#7f1d1d"/>
                </linearGradient>
                <linearGradient id="${g2}" x1="0%" y1="0%" x2="100%" y2="100%">
                    <stop offset="0%" stop-color="#fef08a"/><stop offset="100%" stop-color="#d97706"/>
                </linearGradient>
            </defs>
            <rect x="7" y="23" width="50" height="31" rx="6" fill="url(#${g1})" stroke="#14141f" stroke-width="2.5"/>
            <path d="M7 25 C7 11 57 11 57 25 Z" fill="#b91c1c" stroke="#14141f" stroke-width="2.5"/>
            <rect x="6" y="22" width="52" height="7" fill="url(#${g2})" stroke="#14141f" stroke-width="2"/>
            <path d="M23 35 L41 47 M41 35 L23 47" stroke="#fef08a" stroke-width="3" stroke-linecap="round"/>
            <polygon points="32,19 39,28 32,37 25,28" fill="#fef08a" stroke="#14141f" stroke-width="2"/>
            <polygon points="32,23 35,28 32,33 29,28" fill="#ef4444"/>
            <path d="M14 13 L17 9 L20 13 M44 13 L47 9 L50 13" stroke="#fef08a" stroke-width="2" fill="none" stroke-linecap="round"/>
        `, size, 'hv-svg-ico hv-svg-item');
    }

    // Red Sigil Selector Chest
    if (k.includes('RED_SIGIL_BOX')) {
        return svgWrap(`
            <defs>
                <radialGradient id="${g1}" cx="45%" cy="40%" r="65%">
                    <stop offset="0%" stop-color="#fecaca"/><stop offset="45%" stop-color="#ef4444"/><stop offset="100%" stop-color="#7f1d1d"/>
                </radialGradient>
                <linearGradient id="${g2}" x1="0%" y1="0%" x2="100%" y2="100%">
                    <stop offset="0%" stop-color="#fef08a"/><stop offset="100%" stop-color="#b45309"/>
                </linearGradient>
            </defs>
            <polygon points="32,7 54,19 54,45 32,57 10,45 10,19" fill="url(#${g2})" stroke="#14141f" stroke-width="2.6" stroke-linejoin="round"/>
            <polygon points="32,13 48,22 48,42 32,51 16,42 16,22" fill="url(#${g1})" stroke="#14141f" stroke-width="2" stroke-linejoin="round"/>
            <polygon points="32,19 41,32 32,45 23,32" fill="#fef08a" stroke="#14141f" stroke-width="2"/>
            <circle cx="32" cy="32" r="4" fill="#dc2626"/>
        `, size, 'hv-svg-ico hv-svg-item');
    }

    // Red Relic Set Selector Chest
    if (k.includes('RED_RELIC_SET_BOX')) {
        return svgWrap(`
            <defs>
                <linearGradient id="${g1}" x1="0%" y1="0%" x2="100%" y2="100%">
                    <stop offset="0%" stop-color="#fb7185"/><stop offset="52%" stop-color="#dc2626"/><stop offset="100%" stop-color="#7f1d1d"/>
                </linearGradient>
                <linearGradient id="${g2}" x1="0%" y1="0%" x2="0%" y2="100%">
                    <stop offset="0%" stop-color="#fef9c3"/><stop offset="55%" stop-color="#facc15"/><stop offset="100%" stop-color="#b45309"/>
                </linearGradient>
            </defs>
            <rect x="8" y="25" width="48" height="29" rx="6" fill="url(#${g1})" stroke="#14141f" stroke-width="2.5"/>
            <path d="M12 25 L16 11 L26 20 L32 9 L38 20 L48 11 L52 25 Z" fill="url(#${g2})" stroke="#14141f" stroke-width="2.3" stroke-linejoin="round"/>
            <rect x="7" y="24" width="50" height="6" fill="url(#${g2})" stroke="#14141f" stroke-width="2"/>
            <circle cx="32" cy="40" r="8" fill="url(#${g2})" stroke="#14141f" stroke-width="2"/>
            <circle cx="32" cy="40" r="3.5" fill="#ef4444"/>
        `, size, 'hv-svg-ico hv-svg-item');
    }

    // 5-Star Hero 50-Shard Selector Chest
    if (k.includes('HERO_5STAR_SHARD_BOX')) {
        return svgWrap(`
            <defs>
                <linearGradient id="${g1}" x1="0%" y1="0%" x2="100%" y2="100%">
                    <stop offset="0%" stop-color="#fef08a"/><stop offset="50%" stop-color="#f59e0b"/><stop offset="100%" stop-color="#b91c1c"/>
                </linearGradient>
                <linearGradient id="${g2}" x1="0%" y1="0%" x2="0%" y2="100%">
                    <stop offset="0%" stop-color="#ffffff"/><stop offset="100%" stop-color="#fde047"/>
                </linearGradient>
            </defs>
            <rect x="9" y="13" width="46" height="42" rx="8" fill="url(#${g1})" stroke="#14141f" stroke-width="2.6"/>
            <path d="M9 24 L55 24" stroke="#7f1d1d" stroke-width="2.4"/>
            <polygon points="32,16 36,27 48,27 38,34 42,46 32,39 22,46 26,34 16,27 28,27" fill="url(#${g2})" stroke="#14141f" stroke-width="2.2" stroke-linejoin="round"/>
            <circle cx="17" cy="18" r="2.2" fill="#fef08a"/>
            <circle cx="47" cy="18" r="2.2" fill="#fef08a"/>
        `, size, 'hv-svg-ico hv-svg-item');
    }

    // Gear Chest
    if (k.includes('GEAR_CHEST')) {
        return svgWrap(`
            <defs>
                <linearGradient id="${g1}" x1="0%" y1="0%" x2="0%" y2="100%">
                    <stop offset="0%" stop-color="#a855f7"/><stop offset="100%" stop-color="#3b0764"/>
                </linearGradient>
                <linearGradient id="${g2}" x1="0%" y1="0%" x2="100%" y2="100%">
                    <stop offset="0%" stop-color="#fef08a"/><stop offset="100%" stop-color="#d97706"/>
                </linearGradient>
            </defs>
            <rect x="8" y="24" width="48" height="30" rx="5" fill="url(#${g1})" stroke="#14141f" stroke-width="2.5"/>
            <path d="M8 26 C8 14 56 14 56 26 Z" fill="#7c3aed" stroke="#14141f" stroke-width="2.5"/>
            <rect x="7" y="23" width="50" height="7" fill="url(#${g2})" stroke="#14141f" stroke-width="2"/>
            <rect x="26" y="21" width="12" height="14" rx="3" fill="url(#${g2})" stroke="#14141f" stroke-width="2"/>
            <circle cx="32" cy="28" r="2.5" fill="#38bdf8"/>
            <path d="M16 14 L19 10 L22 14 M44 12 L47 8 L50 12" stroke="#fef08a" stroke-width="2" fill="none" stroke-linecap="round"/>
        `, size, 'hv-svg-ico hv-svg-item');
    }

    // Shard Selector Crate
    if (k.includes('SHARD')) {
        return svgWrap(`
            <defs>
                <linearGradient id="${g1}" x1="0%" y1="0%" x2="100%" y2="100%">
                    <stop offset="0%" stop-color="#fde047"/><stop offset="100%" stop-color="#ea580c"/>
                </linearGradient>
            </defs>
            <rect x="10" y="14" width="44" height="40" rx="7" fill="url(#${g1})" stroke="#14141f" stroke-width="2.5"/>
            <path d="M10 26 L54 26 M32 14 L32 54" stroke="#7c2d12" stroke-width="2.4"/>
            <polygon points="32,19 42,32 32,45 22,32" fill="#38bdf8" stroke="#14141f" stroke-width="2.2"/>
            <polygon points="32,23 37,32 32,36 27,32" fill="#e0f2fe"/>
        `, size, 'hv-svg-ico hv-svg-item');
    }

    // EXP Book / Grimoire
    if (k.includes('EXP')) {
        return svgWrap(`
            <defs>
                <linearGradient id="${g1}" x1="0%" y1="0%" x2="100%" y2="100%">
                    <stop offset="0%" stop-color="#38bdf8"/><stop offset="100%" stop-color="#1d4ed8"/>
                </linearGradient>
            </defs>
            <path d="M14 11 L48 11 C51 11 53 13 53 16 L53 48 C53 51 51 53 48 53 L14 53 C11 53 10 50 10 47 L10 17 C10 13 11 11 14 11 Z" fill="url(#${g1})" stroke="#14141f" stroke-width="2.5"/>
            <rect x="14" y="12" width="6" height="40" fill="#1e3a8a" stroke="#14141f" stroke-width="1.8"/>
            <polygon points="36,20 39,28 47,28 40,33 43,41 36,36 29,41 32,33 25,28 33,28" fill="#fef08a" stroke="#14141f" stroke-width="1.8"/>
            <rect x="14" y="47" width="38" height="5" fill="#f8fafc" stroke="#14141f" stroke-width="1.6"/>
        `, size, 'hv-svg-ico hv-svg-item');
    }

    // Gold Pouch
    if (k.includes('GOLD_POUCH')) {
        return svgWrap(`
            <defs>
                <radialGradient id="${g1}" cx="38%" cy="35%" r="68%">
                    <stop offset="0%" stop-color="#fef08a"/><stop offset="60%" stop-color="#f59e0b"/><stop offset="100%" stop-color="#92400e"/>
                </radialGradient>
            </defs>
            <path d="M23 11 L41 11 L37 21 L27 21 Z" fill="#d97706" stroke="#14141f" stroke-width="2.3"/>
            <path d="M24 21 C12 28 11 49 20 53 L44 53 C53 49 52 28 40 21 Z" fill="url(#${g1})" stroke="#14141f" stroke-width="2.5"/>
            <rect x="22" y="19" width="20" height="5" rx="2" fill="#ef4444" stroke="#14141f" stroke-width="1.8"/>
            <circle cx="32" cy="38" r="9" fill="#fde047" stroke="#14141f" stroke-width="2"/>
            <text x="32" y="42" text-anchor="middle" font-size="12" font-weight="900" fill="#78350f">G</text>
        `, size, 'hv-svg-ico hv-svg-item');
    }

    // Summon Ticket
    if (k.includes('TICKET')) {
        return svgWrap(`
            <defs>
                <linearGradient id="${g1}" x1="0%" y1="0%" x2="100%" y2="100%">
                    <stop offset="0%" stop-color="#fef08a"/><stop offset="55%" stop-color="#f59e0b"/><stop offset="100%" stop-color="#dc2626"/>
                </linearGradient>
            </defs>
            <path d="M9 21 L55 21 L55 28 A4 4 0 0 0 55 36 L55 43 L9 43 L9 36 A4 4 0 0 0 9 28 Z" fill="url(#${g1})" stroke="#14141f" stroke-width="2.5" stroke-linejoin="round"/>
            <path d="M22 21 L22 43" stroke="#14141f" stroke-width="2" stroke-dasharray="3 3"/>
            <polygon points="38,24 40,29 46,29 41,33 43,39 38,35 33,39 35,33 30,29 36,29" fill="#ffffff" stroke="#14141f" stroke-width="1.5"/>
        `, size, 'hv-svg-ico hv-svg-item');
    }

    // Breakthrough Stones
    if (k.includes('STONE')) {
        return svgWrap(`
            <defs>
                <linearGradient id="${g1}" x1="0%" y1="0%" x2="100%" y2="100%">
                    <stop offset="0%" stop-color="#e9d5ff"/><stop offset="50%" stop-color="#a855f7"/><stop offset="100%" stop-color="#581c87"/>
                </linearGradient>
            </defs>
            <polygon points="32,8 46,26 40,54 24,54 18,26" fill="url(#${g1})" stroke="#14141f" stroke-width="2.5" stroke-linejoin="round"/>
            <polygon points="15,24 24,34 22,52 12,48" fill="#c084fc" stroke="#14141f" stroke-width="2.2" stroke-linejoin="round"/>
            <polygon points="49,24 52,48 42,52 40,34" fill="#9333ea" stroke="#14141f" stroke-width="2.2" stroke-linejoin="round"/>
            <polygon points="32,12 38,26 32,36 26,26" fill="#ffffff" opacity="0.55"/>
        `, size, 'hv-svg-ico hv-svg-item');
    }

    // Talent Essence
    if (k.includes('TALENT_ESSENCE') || k.includes('ESSENCE')) {
        return svgWrap(`
            <defs>
                <radialGradient id="${g1}" cx="40%" cy="35%" r="65%">
                    <stop offset="0%" stop-color="#ffffff"/><stop offset="40%" stop-color="#38bdf8"/><stop offset="100%" stop-color="#1d4ed8"/>
                </radialGradient>
            </defs>
            <polygon points="32,7 53,32 32,57 11,32" fill="url(#${g1})" stroke="#14141f" stroke-width="2.5" stroke-linejoin="round"/>
            <polygon points="32,16 44,32 32,48 20,32" fill="#e0f2fe" opacity="0.6" stroke="#0369a1" stroke-width="1.6"/>
            <circle cx="32" cy="32" r="4" fill="#fef08a"/>
        `, size, 'hv-svg-ico hv-svg-item');
    }

    // Mảnh Ấn Ký (tách Thiên Phú / Ấn Ký)
    if (k.includes('SIGIL_SHARD')) {
        return svgWrap(`
            <defs>
                <linearGradient id="${g1}" x1="0%" y1="0%" x2="100%" y2="100%">
                    <stop offset="0%" stop-color="#fde68a"/><stop offset="55%" stop-color="#d97706"/><stop offset="100%" stop-color="#78350f"/>
                </linearGradient>
            </defs>
            <polygon points="20,10 44,8 54,30 40,56 16,50 10,26" fill="url(#${g1})" stroke="#14141f" stroke-width="2.5" stroke-linejoin="round"/>
            <polygon points="24,18 40,16 46,30 37,46 22,42 18,28" fill="#fef3c7" opacity="0.45"/>
            <path d="M26 30 L32 24 L38 30 L32 38 Z" fill="#7c2d12" stroke="#14141f" stroke-width="1.6"/>
        `, size, 'hv-svg-ico hv-svg-item');
    }

    // Default glowing treasure star
    return svgWrap(`
        <circle cx="32" cy="32" r="24" fill="#facc15" stroke="#14141f" stroke-width="2.5"/>
        <polygon points="32,14 37,26 50,26 40,34 44,47 32,39 20,47 24,34 14,26 27,26" fill="#ffffff" stroke="#14141f" stroke-width="2"/>
    `, size, 'hv-svg-ico hv-svg-item');
}

/**
 * 3 Bespoke Thần Khí (Artifact) Relics
 */
export function renderArtifactIcon(artifactCode, size = 48) {
    const packed = packIcon(`artifact:${artifactCode}`, size);
    if (packed) return packed;
    const g1 = uid('ar1');
    const g2 = uid('ar2');

    if (artifactCode === 'ART_AEGIS_CORE') {
        return svgWrap(`
            <defs>
                <radialGradient id="${g1}" cx="45%" cy="35%" r="65%">
                    <stop offset="0%" stop-color="#e0f2fe"/><stop offset="50%" stop-color="#38bdf8"/><stop offset="100%" stop-color="#0369a1"/>
                </radialGradient>
            </defs>
            <path d="M12 14 L32 7 L52 14 L49 38 C47 48 40 54 32 58 C24 54 17 48 15 38 Z" fill="url(#${g1})" stroke="#14141f" stroke-width="2.6" stroke-linejoin="round"/>
            <polygon points="32,17 43,24 43,37 32,45 21,37 21,24" fill="#fef08a" stroke="#14141f" stroke-width="2"/>
            <circle cx="32" cy="31" r="5" fill="#ffffff"/>
        `, size, 'hv-svg-ico hv-svg-artifact');
    }

    if (artifactCode === 'ART_CHRONO_ORB') {
        return svgWrap(`
            <defs>
                <radialGradient id="${g1}" cx="40%" cy="35%" r="65%">
                    <stop offset="0%" stop-color="#f3e8ff"/><stop offset="50%" stop-color="#c084fc"/><stop offset="100%" stop-color="#581c87"/>
                </radialGradient>
            </defs>
            <circle cx="32" cy="32" r="24" fill="none" stroke="#facc15" stroke-width="3.5"/>
            <circle cx="32" cy="32" r="17" fill="url(#${g1})" stroke="#14141f" stroke-width="2.5"/>
            <path d="M32 20 L32 32 L41 37" fill="none" stroke="#fef08a" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"/>
            <circle cx="32" cy="32" r="3" fill="#ffffff"/>
        `, size, 'hv-svg-ico hv-svg-artifact');
    }

    // Default: ART_SUN_BLADE
    return svgWrap(`
        <defs>
            <linearGradient id="${g1}" x1="0%" y1="0%" x2="100%" y2="100%">
                <stop offset="0%" stop-color="#fef9c3"/><stop offset="50%" stop-color="#f59e0b"/><stop offset="100%" stop-color="#dc2626"/>
            </linearGradient>
            <linearGradient id="${g2}" x1="0%" y1="0%" x2="0%" y2="100%">
                <stop offset="0%" stop-color="#ffffff"/><stop offset="100%" stop-color="#fde047"/>
            </linearGradient>
        </defs>
        <circle cx="32" cy="32" r="24" fill="url(#${g1})" opacity="0.28"/>
        <path d="M51 9 L55 13 L29 44 L20 35 Z" fill="url(#${g2})" stroke="#14141f" stroke-width="2.5" stroke-linejoin="round"/>
        <path d="M49 14 L26 39" stroke="#ea580c" stroke-width="3.5" stroke-linecap="round"/>
        <path d="M13 31 L33 51 L29 54 L10 35 Z" fill="#facc15" stroke="#14141f" stroke-width="2.3" stroke-linejoin="round"/>
        <path d="M19 44 L10 53" stroke="#7c2d12" stroke-width="6" stroke-linecap="round"/>
        <circle cx="23" cy="40" r="4.5" fill="#ef4444" stroke="#14141f" stroke-width="2"/>
    `, size, 'hv-svg-ico hv-svg-artifact');
}

/**
 * Học Viện Bá Vương Bảo Khí (Relic) Vector Illustrations (4 Slots × 4 Sets × 5 Grades)
 */
const RELIC_GRADE_MAP = {
    COMMON:    { bg1: '#86efac', bg2: '#16a34a', rim: '#14532d', gem: '#dcfce7' },
    RARE:      { bg1: '#7dd3fc', bg2: '#0284c7', rim: '#0c4a6e', gem: '#e0f2fe' },
    EPIC:      { bg1: '#d8b4fe', bg2: '#7e22ce', rim: '#3b0764', gem: '#f3e8ff' },
    LEGENDARY: { bg1: '#fda4af', bg2: '#dc2626', rim: '#7f1d1d', gem: '#ffe4e6' },
    PERFECT:   { bg1: '#fef08a', bg2: '#d97706', rim: '#78350f', gem: '#fffbeb' }
};

const RELIC_SET_COLOR = {
    CRIMSON_FLAME:   { primary: '#ef4444', secondary: '#fde047', dark: '#7f1d1d' },
    VOID_AEGIS:      { primary: '#38bdf8', secondary: '#e0f2fe', dark: '#0c4a6e' },
    STORM_TEMPEST:   { primary: '#22d3ee', secondary: '#facc15', dark: '#155e75' },
    CELESTIAL_GRACE: { primary: '#facc15', secondary: '#ffffff', dark: '#854d0e' }
};

export function renderRelicIcon(slotType = 'CROWN', setType = 'CRIMSON_FLAME', grade = 'PERFECT', size = 44) {
    const packed = packIcon(`relic:${slotType}:${setType}`, size);
    if (packed) return packed;
    const gp = RELIC_GRADE_MAP[grade] || RELIC_GRADE_MAP.PERFECT;
    const sp = RELIC_SET_COLOR[setType] || RELIC_SET_COLOR.CRIMSON_FLAME;
    const gBg = uid('rlbg');
    const gMet = uid('rlmt');

    const defs = `
        <defs>
            <radialGradient id="${gBg}" cx="45%" cy="35%" r="72%">
                <stop offset="0%" stop-color="${gp.gem}" stop-opacity="0.95"/>
                <stop offset="52%" stop-color="${gp.bg1}" stop-opacity="0.88"/>
                <stop offset="100%" stop-color="${gp.bg2}"/>
            </radialGradient>
            <linearGradient id="${gMet}" x1="0%" y1="0%" x2="100%" y2="100%">
                <stop offset="0%" stop-color="#fffbeb"/>
                <stop offset="48%" stop-color="#facc15"/>
                <stop offset="100%" stop-color="#b45309"/>
            </linearGradient>
        </defs>
        <rect x="2" y="2" width="60" height="60" rx="8" fill="url(#${gBg})" stroke="${gp.rim}" stroke-width="2.5"/>
    `;

    let art = '';
    if (slotType === 'CROWN') {
        // Jeweled Royal Halo / Circlet (matches Top Bảo Khí slot in reference)
        art = `
            <ellipse cx="32" cy="36" rx="20" ry="12" fill="none" stroke="url(#${gMet})" stroke-width="6"/>
            <ellipse cx="32" cy="36" rx="20" ry="12" fill="none" stroke="#14141f" stroke-width="2"/>
            <path d="M14 31 L19 15 L27 25 L32 10 L37 25 L45 15 L50 31 Z" fill="url(#${gMet})" stroke="#14141f" stroke-width="2.2" stroke-linejoin="round"/>
            <circle cx="32" cy="27" r="6" fill="${sp.primary}" stroke="#14141f" stroke-width="2"/>
            <circle cx="30" cy="25" r="2" fill="#ffffff" opacity="0.85"/>
            <circle cx="21" cy="29" r="2.8" fill="${sp.secondary}" stroke="#14141f" stroke-width="1.4"/>
            <circle cx="43" cy="29" r="2.8" fill="${sp.secondary}" stroke="#14141f" stroke-width="1.4"/>
        `;
    } else if (slotType === 'CHALICE') {
        // Ornate Sacred Vessel / Crown Belt (matches Upper-Right slot in reference)
        art = `
            <path d="M16 17 L48 17 L44 37 C42 44 37 47 32 47 C27 47 22 44 20 37 Z" fill="${sp.dark}" stroke="#14141f" stroke-width="2.4" stroke-linejoin="round"/>
            <rect x="14" y="14" width="36" height="7" rx="3" fill="url(#${gMet})" stroke="#14141f" stroke-width="2.2"/>
            <path d="M19 32 L45 32 L43 38 L21 38 Z" fill="url(#${gMet})" stroke="#14141f" stroke-width="1.8"/>
            <path d="M26 47 L38 47 L42 54 L22 54 Z" fill="url(#${gMet})" stroke="#14141f" stroke-width="2.2" stroke-linejoin="round"/>
            <polygon points="32,20 38,27 32,34 26,27" fill="${sp.primary}" stroke="#14141f" stroke-width="1.8"/>
            <circle cx="32" cy="26" r="2.2" fill="#ffffff" opacity="0.8"/>
        `;
    } else if (slotType === 'TOME') {
        // Arcane Grimoire / Rune Tablet (matches Lower-Right slot in reference)
        art = `
            <path d="M14 14 L48 10 L53 45 L19 52 Z" fill="${sp.dark}" stroke="#14141f" stroke-width="2.4" stroke-linejoin="round"/>
            <path d="M17 17 L45 14 L49 42 L21 48 Z" fill="${sp.primary}" opacity="0.82" stroke="url(#${gMet})" stroke-width="2"/>
            <path d="M11 19 L18 17 L22 49 L14 52 Z" fill="url(#${gMet})" stroke="#14141f" stroke-width="2" stroke-linejoin="round"/>
            <polygon points="33,20 41,30 33,40 25,30" fill="url(#${gMet})" stroke="#14141f" stroke-width="1.8"/>
            <circle cx="33" cy="30" r="3" fill="#ffffff"/>
        `;
    } else {
        // PENDANT: Celestial Winged Relic Collar (matches Bottom slot in reference)
        art = `
            <path d="M9 27 C14 18 23 19 28 28 L36 28 C41 19 50 18 55 27 C52 38 44 43 36 42 L28 42 C20 43 12 38 9 27 Z" fill="url(#${gMet})" stroke="#14141f" stroke-width="2.3" stroke-linejoin="round"/>
            <path d="M13 28 L23 31 M15 34 L24 35 M51 28 L41 31 M49 34 L40 35" stroke="${sp.dark}" stroke-width="2" stroke-linecap="round"/>
            <polygon points="32,20 40,33 32,48 24,33" fill="${sp.primary}" stroke="#14141f" stroke-width="2.2" stroke-linejoin="round"/>
            <polygon points="32,25 36,33 32,41 28,33" fill="${sp.secondary}" opacity="0.85"/>
        `;
    }

    return svgWrap(`${defs}${art}`, size, 'hv-svg-ico hv-svg-relic');
}

/**
 * 8 Bespoke Duel Disk Monster Illustrations (Học Viện Bá Vương)
 */
export function renderDuelMonsterIcon(code = 'RA_PHOENIX', size = 48) {
    const packed = packIcon(`duel:${code}`, size);
    if (packed) return packed;
    const g1 = uid('dm1');
    const g2 = uid('dm2');

    if (code === 'DARK_MAGICIAN') {
        return svgWrap(`
            <defs>
                <radialGradient id="${g1}" cx="45%" cy="35%" r="72%">
                    <stop offset="0%" stop-color="#c084fc"/><stop offset="60%" stop-color="#581c87"/><stop offset="100%" stop-color="#1e1b4b"/>
                </radialGradient>
            </defs>
            <rect x="2" y="2" width="60" height="60" rx="7" fill="url(#${g1})" stroke="#facc15" stroke-width="2.4"/>
            <path d="M12 31 L34 9 L51 28 L41 31 Z" fill="#4c1d95" stroke="#14141f" stroke-width="2.2" stroke-linejoin="round"/>
            <path d="M17 30 L45 27" stroke="#f472b6" stroke-width="3" stroke-linecap="round"/>
            <circle cx="32" cy="39" r="10" fill="#fde68a" stroke="#14141f" stroke-width="2"/>
            <path d="M27 38 L30 39 M34 39 L37 38" stroke="#14141f" stroke-width="2.2" stroke-linecap="round"/>
            <path d="M18 58 C20 47 44 47 46 58 Z" fill="#6d28d9" stroke="#14141f" stroke-width="2"/>
            <circle cx="49" cy="42" r="5" fill="#34d399" stroke="#14141f" stroke-width="2"/>
            <path d="M49 47 L49 59" stroke="#facc15" stroke-width="3" stroke-linecap="round"/>
        `, size, 'hv-svg-ico hv-svg-duel');
    }

    if (code === 'WINGED_KURIBOH') {
        return svgWrap(`
            <defs>
                <radialGradient id="${g1}" cx="45%" cy="35%" r="72%">
                    <stop offset="0%" stop-color="#fef9c3"/><stop offset="55%" stop-color="#4ade80"/><stop offset="100%" stop-color="#14532d"/>
                </radialGradient>
            </defs>
            <rect x="2" y="2" width="60" height="60" rx="7" fill="url(#${g1})" stroke="#facc15" stroke-width="2.4"/>
            <path d="M7 28 C8 16 19 16 24 27 L20 35 C12 36 8 33 7 28 Z" fill="#ffffff" stroke="#14141f" stroke-width="2"/>
            <path d="M57 28 C56 16 45 16 40 27 L44 35 C52 36 56 33 57 28 Z" fill="#ffffff" stroke="#14141f" stroke-width="2"/>
            <circle cx="32" cy="36" r="15" fill="#92400e" stroke="#14141f" stroke-width="2.4"/>
            <ellipse cx="26" cy="34" rx="4" ry="5" fill="#fef08a" stroke="#14141f" stroke-width="1.6"/>
            <ellipse cx="38" cy="34" rx="4" ry="5" fill="#fef08a" stroke="#14141f" stroke-width="1.6"/>
            <circle cx="27" cy="34" r="1.8" fill="#14141f"/><circle cx="37" cy="34" r="1.8" fill="#14141f"/>
            <circle cx="21" cy="48" r="4" fill="#22c55e" stroke="#14141f" stroke-width="1.8"/>
            <circle cx="43" cy="48" r="4" fill="#22c55e" stroke="#14141f" stroke-width="1.8"/>
        `, size, 'hv-svg-ico hv-svg-duel');
    }

    if (code === 'BLUE_EYES_DRAGON') {
        return svgWrap(`
            <defs>
                <radialGradient id="${g1}" cx="45%" cy="35%" r="72%">
                    <stop offset="0%" stop-color="#e0f2fe"/><stop offset="55%" stop-color="#0284c7"/><stop offset="100%" stop-color="#082f49"/>
                </radialGradient>
            </defs>
            <rect x="2" y="2" width="60" height="60" rx="7" fill="url(#${g1})" stroke="#38bdf8" stroke-width="2.4"/>
            <path d="M10 22 L28 16 L40 12 L52 18 L43 32 L54 44 L36 46 L26 54 L16 42 L24 34 Z" fill="#e2e8f0" stroke="#14141f" stroke-width="2.2" stroke-linejoin="round"/>
            <path d="M22 25 L36 22 L42 29 L28 31 Z" fill="#7dd3fc" stroke="#14141f" stroke-width="1.8"/>
            <circle cx="34" cy="25" r="2.5" fill="#0284c7"/>
            <circle cx="46" cy="39" r="7" fill="#ffffff" opacity="0.9"/>
            <circle cx="46" cy="39" r="4" fill="#38bdf8"/>
        `, size, 'hv-svg-ico hv-svg-duel');
    }

    if (code === 'OBELISK_TITAN') {
        return svgWrap(`
            <defs>
                <radialGradient id="${g1}" cx="45%" cy="35%" r="72%">
                    <stop offset="0%" stop-color="#93c5fd"/><stop offset="55%" stop-color="#1d4ed8"/><stop offset="100%" stop-color="#0f172a"/>
                </radialGradient>
            </defs>
            <rect x="2" y="2" width="60" height="60" rx="7" fill="url(#${g1})" stroke="#60a5fa" stroke-width="2.4"/>
            <path d="M12 22 L32 10 L52 22 L48 54 L16 54 Z" fill="#1e40af" stroke="#14141f" stroke-width="2.4" stroke-linejoin="round"/>
            <path d="M22 22 L32 15 L42 22 L38 35 L26 35 Z" fill="#60a5fa" stroke="#14141f" stroke-width="2"/>
            <circle cx="28" cy="26" r="2.2" fill="#fef08a"/><circle cx="36" cy="26" r="2.2" fill="#fef08a"/>
            <rect x="14" y="38" width="12" height="12" rx="3" fill="#93c5fd" stroke="#14141f" stroke-width="2"/>
            <rect x="38" y="38" width="12" height="12" rx="3" fill="#93c5fd" stroke="#14141f" stroke-width="2"/>
        `, size, 'hv-svg-ico hv-svg-duel');
    }

    if (code === 'SLIFER_SKY') {
        return svgWrap(`
            <defs>
                <radialGradient id="${g1}" cx="45%" cy="35%" r="72%">
                    <stop offset="0%" stop-color="#fca5a5"/><stop offset="55%" stop-color="#b91c1c"/><stop offset="100%" stop-color="#450a0a"/>
                </radialGradient>
            </defs>
            <rect x="2" y="2" width="60" height="60" rx="7" fill="url(#${g1})" stroke="#ef4444" stroke-width="2.4"/>
            <path d="M12 46 C14 22 30 12 48 16 L54 26 L40 30 L52 40 L38 48 C28 52 18 52 12 46 Z" fill="#dc2626" stroke="#14141f" stroke-width="2.3" stroke-linejoin="round"/>
            <path d="M22 24 L42 20 L36 28 Z" fill="#fef08a" stroke="#14141f" stroke-width="1.6"/>
            <path d="M26 38 L46 38 L38 44 Z" fill="#fef08a" stroke="#14141f" stroke-width="1.6"/>
            <circle cx="31" cy="23" r="2.4" fill="#ffffff"/>
        `, size, 'hv-svg-ico hv-svg-duel');
    }

    if (code === 'RED_EYES_DRAGON') {
        return svgWrap(`
            <defs>
                <radialGradient id="${g1}" cx="45%" cy="35%" r="72%">
                    <stop offset="0%" stop-color="#475569"/><stop offset="55%" stop-color="#1e1b2e"/><stop offset="100%" stop-color="#090d1a"/>
                </radialGradient>
            </defs>
            <rect x="2" y="2" width="60" height="60" rx="7" fill="url(#${g1})" stroke="#dc2626" stroke-width="2.4"/>
            <path d="M12 20 L30 12 L52 20 L44 36 L52 48 L32 52 L14 44 L22 32 Z" fill="#1f2937" stroke="#000000" stroke-width="2.3" stroke-linejoin="round"/>
            <circle cx="28" cy="28" r="3.5" fill="#ef4444"/>
            <circle cx="40" cy="28" r="3.5" fill="#ef4444"/>
            <path d="M24 40 L32 45 L40 40" fill="none" stroke="#f97316" stroke-width="3" stroke-linecap="round"/>
        `, size, 'hv-svg-ico hv-svg-duel');
    }

    if (code === 'STARDUST_DRAGON') {
        return svgWrap(`
            <defs>
                <radialGradient id="${g1}" cx="45%" cy="35%" r="72%">
                    <stop offset="0%" stop-color="#ffffff"/><stop offset="50%" stop-color="#22d3ee"/><stop offset="100%" stop-color="#164e63"/>
                </radialGradient>
            </defs>
            <rect x="2" y="2" width="60" height="60" rx="7" fill="url(#${g1})" stroke="#67e8f9" stroke-width="2.4"/>
            <polygon points="32,8 37,24 54,24 41,34 46,52 32,41 18,52 23,34 10,24 27,24" fill="#f8fafc" stroke="#14141f" stroke-width="2.2" stroke-linejoin="round"/>
            <circle cx="32" cy="31" r="7" fill="#38bdf8" stroke="#14141f" stroke-width="1.8"/>
            <circle cx="32" cy="31" r="3" fill="#fef08a"/>
        `, size, 'hv-svg-ico hv-svg-duel');
    }

    // Default: RA_PHOENIX (Winged Dragon of Ra)
    return svgWrap(`
        <defs>
            <radialGradient id="${g1}" cx="45%" cy="35%" r="72%">
                <stop offset="0%" stop-color="#fffbeb"/><stop offset="52%" stop-color="#f59e0b"/><stop offset="100%" stop-color="#7c2d12"/>
            </radialGradient>
            <linearGradient id="${g2}" x1="0%" y1="0%" x2="100%" y2="100%">
                <stop offset="0%" stop-color="#fef9c3"/><stop offset="55%" stop-color="#facc15"/><stop offset="100%" stop-color="#b45309"/>
            </linearGradient>
        </defs>
        <rect x="2" y="2" width="60" height="60" rx="7" fill="url(#${g1})" stroke="#facc15" stroke-width="2.4"/>
        <path d="M7 22 L24 28 L32 10 L40 28 L57 22 L46 42 L52 52 L32 45 L12 52 L18 42 Z" fill="url(#${g2})" stroke="#14141f" stroke-width="2.2" stroke-linejoin="round"/>
        <circle cx="32" cy="30" r="6" fill="#ef4444" stroke="#14141f" stroke-width="2"/>
        <circle cx="32" cy="30" r="2.5" fill="#fef08a"/>
    `, size, 'hv-svg-ico hv-svg-duel');
}
