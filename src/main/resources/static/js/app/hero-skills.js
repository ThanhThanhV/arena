// Module app/hero-skills.js — Nhãn mục tiêu, sao/lửa bậc, bảng thuật ngữ hiệu ứng, popup chi tiết kỹ năng

import { escapeHtml } from './core.js';


const SKILL_TARGET_LABELS = {
    FRONT_SINGLE: 'Đơn Mục Tiêu Hàng Trước',
    BACK_SINGLE: 'Đơn Mục Tiêu Hàng Sau',
    FRONT_ROW: 'Toàn Bộ Hàng Trước',
    BACK_ROW: 'Toàn Bộ Hàng Sau',
    FRONT_AND_MID: 'Hàng Trước & Giữa',
    MID_AND_BACK: 'Hàng Giữa & Sau',
    LANE_PIERCE: 'Xuyên 1 Hàng Dọc',
    HIGHEST_ATK_ENEMY: 'Chủ Lực Công Cao Nhất',
    RANDOM_2: '2 Mục Tiêu Ngẫu Nhiên',
    RANDOM_3: '3 Mục Tiêu Ngẫu Nhiên',
    ALL_ENEMIES: 'Toàn Bộ Đội Địch',
    LOWEST_HP_ENEMY: 'Địch Ít Máu Nhất',
    LOWEST_HP_ALLY: 'Đồng Minh Ít Máu Nhất',
    LOWEST_HP_ALLIES_2: '2 Đồng Minh Ít Máu',
    HIGHEST_ATK_ALLY: 'Đồng Minh Công Cao Nhất',
    ALL_ALLIES: 'Toàn Bộ Đồng Minh'
};

function targetTypeLabel(type) {
    return SKILL_TARGET_LABELS[type] || type || 'Đơn Mục Tiêu';
}

function renderHeroStarsHtml(stars) {
    const count = Math.max(1, Number(stars || 1));
    if (count <= 5) {
        return `<span class="hv-stars-gold">${'★'.repeat(count)}</span>`;
    }
    if (count <= 10) {
        const redStars = count - 5;
        return `<span class="hv-wing">🪶</span><span class="hv-stars-crimson">${'★'.repeat(redStars)}</span><span class="hv-stars-num">${count}★</span><span class="hv-wing flip">🪶</span>`;
    }
    if (count <= 15) {
        const moons = count - 10;
        return `<span class="hv-stars-moon">${'🌙'.repeat(moons)}</span><span class="hv-stars-moon-badge">Trăng ${moons}</span>`;
    }
    const suns = Math.min(5, count - 15);
    return `<span class="hv-stars-sun">${'☀️'.repeat(suns)}</span><span class="hv-stars-sun-badge">Mặt Trời ${suns}</span>`;
}

function renderMiniHeroStarsHtml(stars) {
    const count = Math.max(1, Number(stars || 1));
    if (count <= 5) return `<span class="ms-gold">${'★'.repeat(count)}</span>`;
    if (count <= 10) return `<span class="ms-purple">${'★'.repeat(count - 5)}</span>`;
    if (count <= 15) return `<span class="ms-moon">${'🌙'.repeat(count - 10)}</span>`;
    return `<span class="ms-sun">${'☀️'.repeat(Math.min(5, count - 15))}</span>`;
}

function renderTierFlamesHtml(tier) {
    const cur = Math.max(0, Math.min(6, Number(tier || 0)));
    let html = '';
    for (let i = 1; i <= 6; i++) {
        html += `<span class="hv-flame-pip${i <= cur ? ' lit' : ''}">🔥</span>`;
    }
    return html;
}

const SKILL_EFFECT_GLOSSARY = {
    BURN: {
        title: 'Thiêu Đốt',
        desc: (sk) => `Đơn vị kèm trạng thái này mỗi đầu lượt tổn thất HP bằng ${Math.round((sk.effectPower || 0.3) * 100)}% lực Công của người thi triển trong ${sk.effectDuration || 2} lượt, có thể cộng dồn tối đa 3 tầng.`
    },
    BLEED: {
        title: 'Chảy Máu',
        desc: (sk) => `Đơn vị bị xuất huyết mỗi đầu lượt tổn thất HP bằng ${Math.round((sk.effectPower || 0.32) * 100)}% lực Công của người thi triển trong ${sk.effectDuration || 2} lượt, có thể cộng dồn tối đa 3 tầng.`
    },
    POISON: {
        title: 'Trúng Độc',
        desc: (sk) => `Đơn vị nhiễm độc mỗi đầu lượt tổn thất HP bằng ${Math.round((sk.effectPower || 0.32) * 100)}% lực Công của người thi triển trong ${sk.effectDuration || 2} lượt, có thể cộng dồn tối đa 3 tầng.`
    },
    STUN: {
        title: 'Choáng',
        desc: (sk) => `Đơn vị bị choáng không thể hành động và tự động bỏ qua lượt trong ${sk.effectDuration || 1} lượt.`
    },
    FREEZE: {
        title: 'Đóng Băng',
        desc: (sk) => `Đơn vị bị đóng băng không thể hành động trong ${sk.effectDuration || 1} lượt, đồng thời chịu thêm +15% sát thương từ mọi nguồn.`
    },
    SILENCE: {
        title: 'Câm Lặng',
        desc: (sk) => `Đơn vị bị phong ấn kỹ năng chủ động, chỉ có thể sử dụng đòn đánh thường trong ${sk.effectDuration || 2} lượt.`
    },
    DEF_DOWN: {
        title: 'Phá Giáp',
        desc: (sk) => `Giảm ${Math.round((sk.effectPower || 0.2) * 100)}% Phòng Thủ của mục tiêu trong ${sk.effectDuration || 2} lượt.`
    },
    ATK_DOWN: {
        title: 'Giảm Công',
        desc: (sk) => `Giảm ${Math.round((sk.effectPower || 0.2) * 100)}% Lực Công của mục tiêu trong ${sk.effectDuration || 2} lượt.`
    },
    SPD_DOWN: {
        title: 'Giảm Tốc',
        desc: (sk) => `Giảm ${Math.round((sk.effectPower || 0.25) * 100)}% Tốc Độ hành động của mục tiêu trong ${sk.effectDuration || 2} lượt.`
    },
    HEAL_BLOCK: {
        title: 'Cấm Hồi',
        desc: (sk) => `Mục tiêu không thể nhận bất kỳ hiệu ứng hồi phục HP nào trong ${sk.effectDuration || 2} lượt.`
    },
    ATK_UP: {
        title: 'Tăng Công',
        desc: (sk) => `Tăng thêm +${Math.round((sk.effectPower || 0.2) * 100)}% Lực Công cho đơn vị mang hiệu ứng trong ${sk.effectDuration || 2} lượt.`
    },
    DEF_UP: {
        title: 'Tăng Thủ',
        desc: (sk) => `Tăng thêm +${Math.round((sk.effectPower || 0.25) * 100)}% Phòng Thủ cho đơn vị mang hiệu ứng trong ${sk.effectDuration || 2} lượt.`
    },
    SPD_UP: {
        title: 'Tăng Tốc',
        desc: (sk) => `Tăng thêm +${Math.round((sk.effectPower || 0.18) * 100)}% Tốc Độ ra đòn trong ${sk.effectDuration || 2} lượt.`
    },
    CRIT_UP: {
        title: 'Tăng Bạo Kích',
        desc: (sk) => `Tăng thêm +${Math.round((sk.effectPower || 0.2) * 100)}% Tỉ lệ Bạo kích cho đơn vị mang hiệu ứng trong ${sk.effectDuration || 2} lượt.`
    },
    SHIELD: {
        title: 'Khiên Năng Lượng',
        desc: (sk) => `Tạo lớp khiên hấp thụ sát thương tương đương ${Math.round((sk.effectPower || 1.4) * 100)}% lực Công của người thi triển trong ${sk.effectDuration || 2} lượt.`
    },
    TAUNT: {
        title: 'Khiêu Khích',
        desc: (sk) => `Thu hút toàn bộ đòn đánh đơn và kỹ năng xuyên hàng dọc của phe địch nhắm vào bản thân trong ${sk.effectDuration || 2} lượt.`
    },
    IMMUNITY: {
        title: 'Miễn Nhiễm',
        desc: (sk) => `Kháng hoàn toàn mọi hiệu ứng bất lợi và khống chế từ kẻ địch trong ${sk.effectDuration || 2} lượt.`
    }
};

function closeSkillDetailPopup() {
    const pop = document.getElementById('skillDetailPopup');
    if (pop) {
        pop.style.display = 'none';
        pop.innerHTML = '';
    }
}

function openSkillDetailPopup(h, skillIdx, forceUnlocked = false) {
    const pop = document.getElementById('skillDetailPopup');
    if (!pop || !h) return;

    const p1Unlocked = forceUnlocked || h.passiveUnlocked;
    const p2Unlocked = forceUnlocked || h.passive2Unlocked;
    const skillLv = forceUnlocked ? 4 : Math.max(1, h.awakening?.currentSkillLevel || 1);
    const nextSkillStar = skillLv === 1 ? 6 : (skillLv === 2 ? 8 : (skillLv === 3 ? 10 : null));
    const skillBonusPct = skillLv === 1 ? 0 : (skillLv === 2 ? 12 : (skillLv === 3 ? 25 : 40));

    let name = '';
    let typeLabel = 'Kỹ năng chủ động';
    let icon = '⚡';
    let iconCls = 'sk-active1';
    let desc = '';
    let metaLineHtml = '';
    let glossaryBlocks = [];
    let footerText = nextSkillStar
        ? `Thức Tỉnh lên ${nextSkillStar}★ để nâng toàn bộ kỹ năng lên Lv ${skillLv + 1}`
        : `Kỹ năng đã đạt cấp tối đa (Lv 4 • +40% hiệu quả)`;
    if (skillBonusPct > 0 && nextSkillStar) {
        footerText = `Đang cộng +${skillBonusPct}% hiệu quả • Thức Tỉnh ${nextSkillStar}★ lên Lv ${skillLv + 1}`;
    }

    const buildActiveDetails = (sk, fallbackIcon, cls) => {
        name = sk.name;
        typeLabel = 'Kỹ năng chủ động';
        icon = fallbackIcon;
        iconCls = cls;
        desc = sk.description;
        const hitsNote = (sk.hitCount || 1) > 1 ? ` • ${sk.hitCount} đòn liên kích` : '';
        metaLineHtml = `
            <div class="hv-skp-meta-line">
                Hồi <span class="hv-skp-green">${sk.cooldown}</span> lượt, lượt thứ <span class="hv-skp-green">${sk.firstCastRound}</span> thi triển
            </div>
            <div class="hv-skp-target-line">
                Mục tiêu: <strong>${escapeHtml(targetTypeLabel(sk.targetType))}</strong>${escapeHtml(hitsNote)}
            </div>
        `;
        if (sk.effectType && SKILL_EFFECT_GLOSSARY[sk.effectType]) {
            const g = SKILL_EFFECT_GLOSSARY[sk.effectType];
            glossaryBlocks.push({ title: g.title, text: g.desc(sk) });
        }
        if (sk.selfShieldMult > 0 && sk.effectType !== 'SHIELD') {
            glossaryBlocks.push({
                title: 'Khiên Tự Thân',
                text: `Tự tạo lớp khiên hấp thụ sát thương bằng ${Math.round(sk.selfShieldMult * 100)}% HP tối đa của bản thân trong ${Math.max(2, sk.effectDuration || 2)} lượt.`
            });
        }
        if (sk.grantsTeamShield && sk.effectType !== 'SHIELD') {
            glossaryBlocks.push({
                title: 'Khiên Toàn Đội',
                text: `Ban lớp khiên hấp thụ sát thương bằng ${Math.round((sk.teamShieldMult || 1.2) * 100)}% lực Công cho toàn bộ đồng minh trong ${Math.max(2, sk.effectDuration || 2)} lượt.`
            });
        }
        if (sk.cleansesAllies) {
            glossaryBlocks.push({
                title: 'Thanh Tẩy',
                text: `Xóa bỏ hiệu ứng bất lợi trên mục tiêu đồng minh (ưu tiên giải hiệu ứng khống chế trước).`
            });
        }
        if (sk.dispelsEnemies) {
            glossaryBlocks.push({
                title: 'Giải Buff',
                text: `Xóa bỏ 1 hiệu ứng có lợi ngẫu nhiên (bao gồm Khiên, Tăng Công, Miễn Nhiễm...) đang tồn tại trên mục tiêu địch.`
            });
        }
    };

    if (skillIdx === 1 && h.activeSkill1) {
        buildActiveDetails(h.activeSkill1, '⚡', 'sk-active1');
    } else if (skillIdx === 3 && h.ultimateSkill) {
        buildActiveDetails(h.ultimateSkill, '🔥', 'sk-ult');
    } else if (skillIdx === 2) {
        name = h.passiveName || 'Nội Tại 1';
        typeLabel = 'Kỹ năng bị động';
        icon = '🛡️';
        iconCls = 'sk-passive1';
        desc = h.passiveDesc || '';
        metaLineHtml = p1Unlocked
            ? `<div class="hv-skp-meta-line">Trạng thái: <span class="hv-skp-green">Đã kích hoạt vĩnh viễn</span></div>`
            : `<div class="hv-skp-meta-line">Mở khóa khi Đột phá <span class="hv-skp-green">Bậc 2</span></div>`;
        glossaryBlocks.push({
            title: 'Cơ chế Nội tại Chỉ số',
            text: 'Cộng trực tiếp vào bảng thuộc tính cơ bản của anh hùng trước khi tính Hào Quang Hệ, Trận Pháp và Thần Khí.'
        });
        footerText = p1Unlocked
            ? (skillLv >= 4 ? 'Kỹ năng đã đạt cấp tối đa' : 'Nội tại đang có hiệu lực trong mọi trận đấu')
            : 'Chưa mở khóa — Cần Đột phá lên Bậc 2';
    } else if (skillIdx === 4) {
        name = h.passive2Name || 'Nội Tại 2';
        typeLabel = 'Kỹ năng bị động';
        icon = '✨';
        iconCls = 'sk-passive2';
        desc = h.passive2Desc || '';
        metaLineHtml = p2Unlocked
            ? `<div class="hv-skp-meta-line">Trạng thái: <span class="hv-skp-green">Đã kích hoạt trong chiến đấu</span></div>`
            : `<div class="hv-skp-meta-line">Mở khóa khi Đột phá <span class="hv-skp-green">Bậc 2</span></div>`;
        if (h.normalSkillName) {
            glossaryBlocks.push({
                title: `Đánh thường: ${h.normalSkillName}`,
                text: 'Khi cả Kỹ năng 1 và Tuyệt kỹ đang hồi chiêu, tướng đánh thường gây 100% Công vào địch hàng trước cùng làn ngang.'
            });
        }
        footerText = p2Unlocked
            ? (skillLv >= 4 ? 'Kỹ năng đã đạt cấp tối đa' : 'Tự động kích hoạt khi đạt điều kiện trong trận')
            : 'Chưa mở khóa — Cần Đột phá lên Bậc 2';
    } else {
        return;
    }

    const glossaryHtml = glossaryBlocks.map(b => `
        <div class="hv-skp-glossary">
            <div class="hv-skp-glossary-head">[${escapeHtml(b.title)}]</div>
            <div class="hv-skp-glossary-body">${escapeHtml(b.text)}</div>
        </div>
    `).join('');

    pop.innerHTML = `
        <div class="hv-skill-popup-card" role="dialog" aria-label="Chi tiết kỹ năng">
            <button type="button" class="hv-skp-close" id="btnCloseSkillPop" title="Đóng">✕</button>
            <div class="hv-skp-header">
                <div class="hv-skp-icon-frame ${iconCls}">
                    <span class="hv-skp-icon-glyph">${icon}</span>
                </div>
                <div class="hv-skp-head-meta">
                    <div class="hv-skp-title">${escapeHtml(name)} <span class="hv-skp-lv">Lv ${skillLv}</span></div>
                    <div class="hv-skp-type">Loại: ${escapeHtml(typeLabel)}</div>
                </div>
            </div>
            <div class="hv-skp-divider"></div>
            <div class="hv-skp-desc">${escapeHtml(desc)}</div>
            ${metaLineHtml}
            ${glossaryHtml}
            <div class="hv-skp-footer">${escapeHtml(footerText)}</div>
        </div>
    `;
    pop.style.display = 'flex';
    const closeBtn = document.getElementById('btnCloseSkillPop');
    if (closeBtn) closeBtn.onclick = closeSkillDetailPopup;
    pop.onclick = (e) => {
        if (e.target === pop) closeSkillDetailPopup();
    };
}

function renderSkillQuickStripHtml(h, forceUnlocked = false) {
    const p1Unlocked = forceUnlocked || h.passiveUnlocked;
    const p2Unlocked = forceUnlocked || h.passive2Unlocked;
    const items = [
        h.activeSkill1 ? {
            idx: 1, badge: '1', icon: '⚡', cls: 'sk-active1', unlocked: true,
            name: h.activeSkill1.name
        } : null,
        {
            idx: 2, badge: p1Unlocked ? '2' : '🔒', icon: '🛡️', cls: 'sk-passive1', unlocked: p1Unlocked,
            name: h.passiveName
        },
        h.ultimateSkill ? {
            idx: 3, badge: '3', icon: '🔥', cls: 'sk-ult', unlocked: true,
            name: h.ultimateSkill.name
        } : null,
        h.passive2Name ? {
            idx: 4, badge: p2Unlocked ? '4' : '🔒', icon: '✨', cls: 'sk-passive2', unlocked: p2Unlocked,
            name: h.passive2Name
        } : null
    ].filter(Boolean);

    return `
        <div class="hv-skill-grid-2x2">
            ${items.map(sk => `
                <button type="button" class="hv-sk-sq ${sk.cls}${sk.unlocked ? '' : ' locked'}" data-jump-skill="${sk.idx}" title="${escapeHtml(sk.name)}">
                    <span class="hv-sk-sq-badge">${sk.badge}</span>
                    <span class="hv-sk-sq-ico">${sk.icon}</span>
                    <span class="hv-sk-sq-lbl">${escapeHtml(sk.name)}</span>
                </button>
            `).join('')}
        </div>
    `;
}

function renderHeroSkillsListHtml(h, forceUnlocked = false) {
    const p1Unlocked = forceUnlocked || h.passiveUnlocked;
    const p2Unlocked = forceUnlocked || h.passive2Unlocked;
    return `
        ${h.activeSkill1 ? `
        <div class="skill-box hv-skill-card sk-active1" data-open-skill-idx="1" style="cursor:pointer;">
            <div class="hv-skill-emblem"><span>KN1</span><strong>⚡</strong></div>
            <div class="hv-skill-copy">
                <div class="hv-skill-title-row">
                    <strong>${escapeHtml(h.activeSkill1.name)}</strong>
                    <span class="hv-skill-pill pill-cyan">Chủ động • L1 • CD ${h.activeSkill1.cooldown}</span>
                </div>
                <div class="hv-skill-target">🎯 ${targetTypeLabel(h.activeSkill1.targetType)}${(h.activeSkill1.hitCount || 1) > 1 ? ` • 💥 ${h.activeSkill1.hitCount} đòn` : ''}</div>
                <div class="hv-skill-desc">${escapeHtml(h.activeSkill1.description)}</div>
            </div>
        </div>` : ''}
        <div class="skill-box hv-skill-card sk-passive1 ${p1Unlocked ? '' : 'locked'}" data-open-skill-idx="2" style="cursor:pointer;">
            <div class="hv-skill-emblem"><span>KN2</span><strong>🛡️</strong></div>
            <div class="hv-skill-copy">
                <div class="hv-skill-title-row">
                    <strong>${escapeHtml(h.passiveName)}</strong>
                    <span class="hv-skill-pill ${p1Unlocked ? 'pill-green' : 'pill-lock'}">${forceUnlocked ? 'Bị động 1 • Bậc 2' : (p1Unlocked ? 'Bị động 1 • Đã mở' : '🔒 Cần Bậc 2')}</span>
                </div>
                <div class="hv-skill-desc">${escapeHtml(h.passiveDesc)}</div>
            </div>
        </div>
        <div class="skill-box hv-skill-card sk-ult" data-open-skill-idx="3" style="cursor:pointer;">
            <div class="hv-skill-emblem"><span>KN3</span><strong>🔥</strong></div>
            <div class="hv-skill-copy">
                <div class="hv-skill-title-row">
                    <strong>${escapeHtml(h.ultimateSkill.name)}</strong>
                    <span class="hv-skill-pill pill-gold">Tuyệt kỹ • L${h.ultimateSkill.firstCastRound} • CD ${h.ultimateSkill.cooldown}</span>
                </div>
                <div class="hv-skill-target" style="color:#fde047;">🎯 ${targetTypeLabel(h.ultimateSkill.targetType)}${(h.ultimateSkill.hitCount || 1) > 1 ? ` • 💥 ${h.ultimateSkill.hitCount} đòn` : ''}</div>
                <div class="hv-skill-desc">${escapeHtml(h.ultimateSkill.description)}</div>
            </div>
        </div>
        ${h.passive2Name ? `
        <div class="skill-box hv-skill-card sk-passive2 ${p2Unlocked ? '' : 'locked'}" data-open-skill-idx="4" style="cursor:pointer;">
            <div class="hv-skill-emblem"><span>KN4</span><strong>✨</strong></div>
            <div class="hv-skill-copy">
                <div class="hv-skill-title-row">
                    <strong>${escapeHtml(h.passive2Name)}</strong>
                    <span class="hv-skill-pill ${p2Unlocked ? 'pill-purple' : 'pill-lock'}">${forceUnlocked ? 'Nội tại • Bậc 2' : (p2Unlocked ? 'Nội tại • Đã mở' : '🔒 Cần Bậc 2')}</span>
                </div>
                <div class="hv-skill-desc">${escapeHtml(h.passive2Desc)}</div>
            </div>
        </div>` : ''}
        <div class="hv-normal-atk-note">
            ⚔️ <strong>Đánh thường (${escapeHtml(h.normalSkillName)}):</strong> Ưu tiên địch hàng trước cùng làn ngang (100% Công) khi cả 2 KN đang hồi chiêu.
        </div>
    `;
}

export {
    renderHeroStarsHtml, renderMiniHeroStarsHtml, renderTierFlamesHtml, closeSkillDetailPopup, openSkillDetailPopup,
    renderSkillQuickStripHtml, renderHeroSkillsListHtml
};
