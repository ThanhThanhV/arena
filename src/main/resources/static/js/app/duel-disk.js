// Module app/duel-disk.js — Hệ thống Duel Disk (Đĩa Đấu) và các modal của nó

import { GameApi } from '../api.js?v=hvbv125';
import { renderDuelMonsterIcon } from '../item-icons.js?v=hvbv148';
import { escapeHtml, fmtCompact, fmtNum, refreshState, showToast, state, withActionLock } from './core.js';
import { closeItemSelectModal } from './pickers.js';


// ============================================================
// Duel Disk System (Học Viện Bá Vương Exact Reference)
// ============================================================
function renderDuelDisk() {
    const host = document.getElementById('subtab-dueldisk');
    const dd = state.data?.duelDisk;
    if (!host || !dd) return;

    const sub = state.duelDiskSubTab || 'disk';
    const p = state.data?.profile || { gold: 0, gems: 0, breakthroughStones: 0 };
    const hasMonsterUpgrade = (dd.monsters || []).some(m => m.canUpgrade);
    const starsHtml = (n) => '★'.repeat(Math.max(1, Math.min(5, Number(n || 1))));

    let innerHtml = '';
    if (sub === 'appraise') {
        const drops = state.duelAppraiseDrops || [];
        const can1 = p.gold >= 12000 && p.gems >= 40;
        const can5 = p.gold >= 60000 && p.gems >= 200;
        innerHtml = `
            <div class="hv-duel-subcard">
                <div class="hv-duel-appraise-stage">
                    <div class="hv-duel-altar-ring">
                        <div class="hv-duel-altar-core">🎴</div>
                    </div>
                    <div class="hv-duel-altar-title">Giám Định Quái Thú Quyết Đấu</div>
                    <div class="hv-duel-altar-sub">Giám định thẻ bài cổ nhận mảnh Quái Thú SSR/SR • Đủ 30 mảnh tự động kích hoạt!</div>
                    <div class="hv-duel-appraise-btns">
                        <button type="button" class="btn btn-primary btn-sm" id="btnDuelAppraise1" ${can1 ? '' : 'disabled'}>
                            🔍 Giám định x1 (12K🪙+40💎)
                        </button>
                        <button type="button" class="btn btn-gold btn-sm" id="btnDuelAppraise5" ${can5 ? '' : 'disabled'}>
                            ✨ Giám định x5 (60K🪙+200💎)
                        </button>
                    </div>
                </div>
                ${drops.length > 0 ? `
                    <div class="hv-upg-sec-head" style="margin:8px 0 6px;">Kết quả giám định vừa nhận</div>
                    <div class="hv-duel-drop-grid">
                        ${drops.map(d => `
                            <div class="hv-duel-drop-tile" style="border-color:${d.colorHex};">
                                <span class="hv-duel-drop-rar" style="background:${d.colorHex};">${d.rarity}</span>
                                ${renderDuelMonsterIcon(d.code, 44)}
                                <div class="hv-duel-drop-name">${escapeHtml(d.name)}</div>
                                <div class="hv-duel-drop-qty">${d.newlyUnlocked ? '✨ MỞ KHÓA!' : `+${d.shardsGained} Mảnh`}</div>
                            </div>
                        `).join('')}
                    </div>
                ` : ''}
            </div>
        `;
    } else if (sub === 'codex') {
        innerHtml = `
            <div class="hv-duel-subcard">
                <div class="hv-duel-codex-list">
                    ${(dd.monsters || []).map(m => {
                        const pct = m.nextShardsCost > 0 ? Math.min(100, Math.round((m.shards / m.nextShardsCost) * 100)) : 100;
                        const isMax = m.unlocked && m.stars >= m.maxStars;
                        return `
                            <div class="hv-duel-codex-card${m.unlocked ? '' : ' locked'}" style="border-left-color:${m.colorHex};">
                                <div class="hv-duel-codex-ico">${renderDuelMonsterIcon(m.code, 52)}</div>
                                <div class="hv-duel-codex-info">
                                    <div class="row-between" style="gap:6px;">
                                        <strong class="hv-comic-title" style="font-size:12.5px;">${escapeHtml(m.name)}</strong>
                                        <span style="font-size:10.5px;font-weight:900;color:${m.colorHex};">${m.unlocked ? starsHtml(m.stars) : 'Chưa mở'}</span>
                                    </div>
                                    <div class="hv-comic-accent" style="font-size:10.5px;margin-top:2px;">⚡ ${escapeHtml(m.skillName)} (Lv.${m.skillLevel})</div>
                                    <div class="hv-comic-muted" style="font-size:9.8px;margin-top:1px;">${escapeHtml(m.skillDesc)}</div>
                                    <div class="row-between" style="gap:6px;margin-top:5px;align-items:center;">
                                        <div style="flex:1;min-width:0;">
                                            <div class="hv-duel-shard-bar"><span style="width:${pct}%;background:${m.colorHex};"></span></div>
                                            <div style="font-size:9.5px;font-weight:800;color:#475569;margin-top:2px;">${isMax ? '🏆 Đã tối đa 5★' : `Mảnh: ${m.shards}/${m.nextShardsCost} • ${fmtCompact(m.nextGoldCost)}🪙`}</div>
                                        </div>
                                        <button type="button" class="btn ${m.unlocked ? 'btn-gold' : 'btn-primary'} btn-xs btn-duel-up-mon" data-mcode="${m.code}" ${m.canUpgrade ? '' : 'disabled'}>
                                            ${isMax ? 'Max' : (m.unlocked ? '⬆ Tăng ★' : '✨ Kích hoạt')}
                                        </button>
                                    </div>
                                </div>
                            </div>
                        `;
                    }).join('')}
                </div>
            </div>
        `;
    } else {
        // MAIN DUEL DISK STAGE (Exact Học Viện Bá Vương Screenshot Layout!)
        const slots = dd.slots || [];
        const badgeCoreText = dd.isMaxed ? 'MAX' : `B.${dd.tier}`;
        innerHtml = `
            <div class="hv-duel-arena-stage">
                <!-- Iconic Cyber-Metallic Duel Disk Wing SVG Backdrop -->
                <svg class="hv-duel-disk-svg" viewBox="0 0 390 178" preserveAspectRatio="xMidYMid meet" aria-hidden="true">
                    <defs>
                        <linearGradient id="ddMetal" x1="0%" y1="0%" x2="0%" y2="100%">
                            <stop offset="0%" stop-color="#e2e8f0"/><stop offset="55%" stop-color="#94a3b8"/><stop offset="100%" stop-color="#475569"/>
                        </linearGradient>
                        <radialGradient id="ddPadGlow" cx="50%" cy="50%" r="50%">
                            <stop offset="0%" stop-color="#ffffff"/><stop offset="50%" stop-color="#38bdf8"/><stop offset="100%" stop-color="#0284c7" stop-opacity="0"/>
                        </radialGradient>
                    </defs>
                    <!-- Center Core Disc -->
                    <ellipse cx="195" cy="48" rx="64" ry="30" fill="#64748b" stroke="#0f172a" stroke-width="3"/>
                    <ellipse cx="195" cy="43" rx="52" ry="23" fill="url(#ddMetal)" stroke="#0f172a" stroke-width="2.5"/>
                    <path d="M168 38 L222 38 L215 92 L175 92 Z" fill="#b91c1c" stroke="#0f172a" stroke-width="2.5"/>
                    <rect x="171" y="29" width="48" height="17" rx="4" fill="#1e1b4b" stroke="#93c5fd" stroke-width="2"/>
                    <text x="195" y="41" text-anchor="middle" font-size="11" font-weight="900" fill="#e0f2fe">${badgeCoreText}</text>
                    <!-- Duel Disk Wing Blade -->
                    <polygon points="16,92 140,86 195,96 250,86 374,92 332,162 195,170 58,162" fill="url(#ddMetal)" stroke="#0f172a" stroke-width="3.2" stroke-linejoin="round"/>
                    <polygon points="28,96 142,91 195,100 248,91 362,96 326,154 195,161 64,154" fill="#cbd5e1" opacity="0.65"/>
                    <!-- 4 Glowing Cyan Holographic Pads -->
                    <ellipse cx="78" cy="118" rx="28" ry="12" fill="url(#ddPadGlow)"/>
                    <ellipse cx="152" cy="130" rx="28" ry="12" fill="url(#ddPadGlow)"/>
                    <ellipse cx="238" cy="130" rx="28" ry="12" fill="url(#ddPadGlow)"/>
                    <ellipse cx="312" cy="118" rx="28" ry="12" fill="url(#ddPadGlow)"/>
                </svg>

                <!-- 4 Interactive Monster Slots Floating Over the 4 Cyan Pads -->
                <div class="hv-duel-pads-row">
                    ${slots.map(sl => {
                        const m = sl.monster;
                        return `
                            <button type="button" class="hv-duel-pad-card pad-${sl.slotIndex}${m ? ' filled' : ' empty'}" data-dslot="${sl.slotIndex}"
                                title="${m ? `${escapeHtml(m.name)} (${m.stars}★) — Chạm để đổi Quái Thú` : 'Chạm để xuất trận Quái Thú'}">
                                <div class="hv-duel-mon-frame" style="border-color:${m ? m.colorHex : '#64748b'};">
                                    ${m ? `
                                        ${renderDuelMonsterIcon(m.code, 46)}
                                        <span class="hv-duel-mon-stars">${starsHtml(m.stars)}</span>
                                    ` : `<span class="hv-duel-mon-plus">+</span>`}
                                </div>
                                <span class="hv-duel-pad-arrow">▾</span>
                            </button>
                        `;
                    }).join('')}
                </div>

                <!-- Slanted White Nameplate & Fiery Combat Power -->
                <div class="hv-duel-nameplate"><span>Duel Disk</span></div>
                <div class="hv-duel-power-line">
                    <span class="hv-duel-pwr-lbl">Lực Chiến Quyết Đấu</span>
                    <strong class="hv-duel-pwr-val">${fmtNum(dd.duelPower)}</strong>
                </div>
            </div>

            <!-- Lower Cream Comic Card (Exact Học Viện Bá Vương Bottom Half) -->
            <div class="hv-duel-lower-card">
                <div class="hv-duel-skill-sec">
                    <div class="hv-duel-skill-left">
                        <div class="hv-duel-skill-lbl">Điều chỉnh kỹ năng</div>
                        <button type="button" class="hv-duel-rotate-btn" id="btnDuelRotateSkills" title="Xoay thứ tự thi triển kỹ năng">🔄</button>
                    </div>
                    <div class="hv-duel-skill-strip">
                        ${slots.map(sl => {
                            const m = sl.monster;
                            if (!m) {
                                return `<div class="hv-duel-sk-box empty" data-dslot="${sl.slotIndex}"><span>Trống</span></div>`;
                            }
                            return `
                                <button type="button" class="hv-duel-sk-box" data-dskcode="${m.code}" style="border-color:${m.colorHex};" title="${escapeHtml(m.skillName)}: ${escapeHtml(m.skillDesc)}">
                                    <span class="hv-duel-sk-lv">${m.skillLevel}</span>
                                    ${renderDuelMonsterIcon(m.code, 42)}
                                    <span class="hv-duel-sk-nm">${escapeHtml(m.skillName)}</span>
                                </button>
                            `;
                        }).join('')}
                    </div>
                </div>

                <div class="hv-duel-lv-strip">
                    <span>Cấp quyết đấu: <strong style="color:#15803d;">${dd.level}/${dd.maxLevelForTier}</strong></span>
                    <span>Bậc quyết đấu: <strong style="color:#15803d;">Bậc ${dd.tier}</strong></span>
                    <button type="button" class="hv-duel-tier-link" id="btnDuelTierPreview">Xem tổng tiến bậc &gt;&gt;</button>
                </div>

                <div class="hv-duel-stat-box">
                    <div class="hv-duel-stat-title">Thuộc tính quyết đấu:</div>
                    <div class="hv-duel-stat-grid">
                        <div class="hv-duel-stat-item"><span class="hv-duel-hex">❤️</span><span>HP</span><strong>${fmtNum(dd.hp)}</strong></div>
                        <div class="hv-duel-stat-item"><span class="hv-duel-hex">⚔️</span><span>Công</span><strong>${fmtNum(dd.atk)}</strong></div>
                        <div class="hv-duel-stat-item"><span class="hv-duel-hex">🛡️</span><span>Thủ</span><strong>${fmtNum(dd.def)}</strong></div>
                        <div class="hv-duel-stat-item"><span class="hv-duel-hex">⚡</span><span>Tốc Độ</span><strong>${fmtNum(dd.spd)}</strong></div>
                    </div>
                </div>

                <div class="hv-duel-inh-row">
                    <strong class="hv-duel-inh-pct">Hệ số kế thừa: ${dd.inheritancePct}%</strong>
                    <span class="hv-duel-inh-note">(Thuộc tính kế thừa = Tổng các thuộc tính cơ bản của anh hùng ra trận / 5 × Hệ số kế thừa)</span>
                </div>

                <div class="hv-duel-upgrade-footer">
                    ${dd.isMaxed ? `
                        <div class="hv-duel-max-banner">Đã đủ cấp (Bậc ${dd.maxTier} • Lv.${dd.maxLevel})</div>
                    ` : (dd.needsBreakthrough ? `
                        <div class="hv-duel-cost-txt">Tiến Bậc ${dd.tier + 1}: <strong>${fmtCompact(dd.breakthroughGoldCost)}🪙</strong> • <strong>${fmtCompact(dd.breakthroughStoneCost)}🔮</strong></div>
                        <button type="button" class="btn btn-gold btn-sm" id="btnDuelBreakthrough" ${dd.canBreakthrough ? '' : 'disabled'} style="width:100%;">
                            🔥 Tiến Bậc Quyết Đấu (→ Bậc ${dd.tier + 1})
                        </button>
                    ` : `
                        <div class="hv-duel-cost-txt">Tăng cấp: <strong>${fmtCompact(dd.nextLevelGoldCost)}🪙</strong> • <strong>${fmtCompact(dd.nextLevelStoneCost)}🔮</strong></div>
                        <div style="display:grid;grid-template-columns:1fr 1fr;gap:8px;width:100%;">
                            <button type="button" class="btn btn-primary btn-sm" id="btnDuelLv1" ${dd.canLevelUp ? '' : 'disabled'}>⬆ Tăng cấp</button>
                            <button type="button" class="btn btn-gold btn-sm" id="btnDuelLv5" ${dd.canLevelUp ? '' : 'disabled'}>⚡ +5 Cấp</button>
                        </div>
                    `)}
                </div>
            </div>
        `;
    }

    host.innerHTML = `
        <div class="hv-duel-shell">
            <div class="hv-duel-topbar">
                <div class="hv-duel-subtabs">
                    <button type="button" class="hv-duel-stab${sub === 'appraise' ? ' active' : ''}" data-dsub="appraise">Giám định</button>
                    <button type="button" class="hv-duel-stab${sub === 'disk' ? ' active' : ''}" data-dsub="disk">Duel Disk</button>
                    <button type="button" class="hv-duel-stab${sub === 'codex' ? ' active' : ''}" data-dsub="codex">Sổ Tay${hasMonsterUpgrade ? '<span class="notif-dot"></span>' : ''}</button>
                </div>
                <button type="button" class="hv-duel-help-btn" id="btnDuelHelp" title="Quy tắc Duel Disk">?</button>
            </div>
            ${state.duelHelpOpen ? `
                <div class="hv-duel-help-pop">
                    <strong>🎴 Hệ Thống Duel Disk</strong><br>
                    • Xuất trận tối đa <strong>4 Quái Thú Quyết Đấu</strong> trên bàn Duel Disk để tăng chỉ số &amp; hào quang chiến đấu toàn đội.<br>
                    • Tăng <strong>Cấp quyết đấu (1→210)</strong> &amp; <strong>Tiến Bậc (Bậc 1→7)</strong> để tăng <strong>Hệ số kế thừa (10%→40%)</strong> từ đội hình ra trận.<br>
                    • Vào <strong>Giám định</strong> săn mảnh &amp; vào <strong>Sổ Tay</strong> kích hoạt / tăng sao (1★→5★) nâng cấp kỹ năng Quái Thú!
                </div>
            ` : ''}
            <div class="hv-duel-scroll">${innerHtml}</div>
        </div>
    `;

    host.querySelectorAll('[data-dsub]').forEach(b => {
        b.onclick = () => {
            state.duelDiskSubTab = b.dataset.dsub || 'disk';
            renderDuelDisk();
        };
    });
    const btnHelp = document.getElementById('btnDuelHelp');
    if (btnHelp) btnHelp.onclick = () => { state.duelHelpOpen = !state.duelHelpOpen; renderDuelDisk(); };

    host.querySelectorAll('[data-dslot]').forEach(b => {
        b.onclick = () => openDuelSlotPickerModal(Number(b.dataset.dslot));
    });
    host.querySelectorAll('[data-dskcode]').forEach(b => {
        b.onclick = () => {
            const m = (dd.monsters || []).find(x => x.code === b.dataset.dskcode);
            if (m) openDuelMonsterDetailModal(m);
        };
    });
    const btnRotate = document.getElementById('btnDuelRotateSkills');
    if (btnRotate) {
        btnRotate.onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.rotateDuelSkills();
                showToast(res.message);
                await refreshState();
            } catch (e) { showToast(e.message, true); }
        });
    }
    const btnTierPrev = document.getElementById('btnDuelTierPreview');
    if (btnTierPrev) btnTierPrev.onclick = () => openDuelTierPreviewModal(dd);

    const btnLv1 = document.getElementById('btnDuelLv1');
    if (btnLv1) btnLv1.onclick = () => withActionLock(async () => {
        try {
            const res = await GameApi.duelDiskLevelUp(1);
            showToast(res.message);
            await refreshState();
        } catch (e) { showToast(e.message, true); }
    });
    const btnLv5 = document.getElementById('btnDuelLv5');
    if (btnLv5) btnLv5.onclick = () => withActionLock(async () => {
        try {
            const res = await GameApi.duelDiskLevelUp(5);
            showToast(res.message);
            await refreshState();
        } catch (e) { showToast(e.message, true); }
    });
    const btnBt = document.getElementById('btnDuelBreakthrough');
    if (btnBt) btnBt.onclick = () => withActionLock(async () => {
        try {
            const res = await GameApi.duelDiskBreakthrough();
            showToast(res.message);
            await refreshState();
        } catch (e) { showToast(e.message, true); }
    });

    const btnApp1 = document.getElementById('btnDuelAppraise1');
    if (btnApp1) btnApp1.onclick = () => withActionLock(async () => {
        try {
            const res = await GameApi.appraiseDuelMonsters(1);
            state.duelAppraiseDrops = res.drops || [];
            showToast(res.message);
            await refreshState();
        } catch (e) { showToast(e.message, true); }
    });
    const btnApp5 = document.getElementById('btnDuelAppraise5');
    if (btnApp5) btnApp5.onclick = () => withActionLock(async () => {
        try {
            const res = await GameApi.appraiseDuelMonsters(5);
            state.duelAppraiseDrops = res.drops || [];
            showToast(res.message);
            await refreshState();
        } catch (e) { showToast(e.message, true); }
    });
    host.querySelectorAll('.btn-duel-up-mon').forEach(btn => {
        btn.onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.upgradeDuelMonster(btn.dataset.mcode);
                showToast(res.message);
                await refreshState();
            } catch (e) { showToast(e.message, true); }
        });
    });
}

function openDuelSlotPickerModal(slotIndex) {
    const dd = state.data?.duelDisk;
    if (!dd) return;
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    const unlocked = (dd.monsters || []).filter(m => m.unlocked);
    const current = (dd.slots || []).find(s => s.slotIndex === slotIndex)?.monster || null;

    titleEl.textContent = `Chọn Quái Thú • Ô số ${slotIndex + 1}`;
    body.innerHTML = `
        <div style="display:flex;flex-direction:column;gap:7px;max-height:340px;overflow-y:auto;margin-bottom:8px;">
            ${unlocked.map(m => {
                const isHere = current && current.code === m.code;
                const onOther = m.deployedSlotIndex !== null && m.deployedSlotIndex !== slotIndex;
                return `
                    <div class="hv-talent-detail-box" style="border-left-color:${m.colorHex};margin-bottom:0;display:flex;align-items:center;gap:8px;">
                        ${renderDuelMonsterIcon(m.code, 42)}
                        <div style="flex:1;min-width:0;">
                            <strong class="hv-comic-title" style="font-size:12.5px;">${escapeHtml(m.name)} (${'★'.repeat(m.stars)})</strong>
                            <div class="hv-comic-accent" style="font-size:10.5px;">⚡ ${escapeHtml(m.skillName)}</div>
                            <div class="hv-comic-muted" style="font-size:9.8px;">${onOther ? `Đang ở ô ${m.deployedSlotIndex + 1} (chạm để hoán đổi)` : (isHere ? 'Đang ở ô này' : 'Sẵn sàng xuất trận')}</div>
                        </div>
                        <button type="button" class="btn ${isHere ? 'btn-danger' : 'btn-gold'} btn-xs btn-pick-duel-mon" data-mcode="${isHere ? '' : m.code}">
                            ${isHere ? 'Gỡ' : (onOther ? 'Đổi chỗ' : 'Ra trận')}
                        </button>
                    </div>
                `;
            }).join('')}
        </div>
        <div class="picker-footer">
            <button type="button" class="btn btn-secondary btn-sm" id="btnCloseDuelPick">Đóng</button>
        </div>
    `;
    body.querySelectorAll('.btn-pick-duel-mon').forEach(btn => {
        btn.onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.deployDuelSlot(slotIndex, btn.dataset.mcode || null);
                closeItemSelectModal();
                showToast(res.message);
                await refreshState();
            } catch (e) { showToast(e.message, true); }
        });
    });
    document.getElementById('btnCloseDuelPick').onclick = closeItemSelectModal;
    modal.style.display = 'flex';
}

function openDuelMonsterDetailModal(m) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    titleEl.textContent = `${m.name}`;
    body.innerHTML = `
        <div class="hv-talent-detail-box" style="border-left-color:${m.colorHex};margin-bottom:8px;">
            <div style="display:flex;align-items:center;gap:10px;">
                ${renderDuelMonsterIcon(m.code, 52)}
                <div style="flex:1;min-width:0;">
                    <strong class="hv-comic-title" style="font-size:13.5px;">${escapeHtml(m.name)} (${'★'.repeat(m.stars)})</strong>
                    <div class="hv-comic-accent" style="font-size:11.5px;margin-top:2px;">⚡ ${escapeHtml(m.skillName)} • Lv.${m.skillLevel}</div>
                    <div class="hv-comic-muted" style="font-size:10.5px;margin-top:2px;">HP +${fmtNum(m.hpBonus)} • Công +${fmtNum(m.atkBonus)} • Thủ +${fmtNum(m.defBonus)} • Tốc +${m.spdBonus}</div>
                </div>
            </div>
        </div>
        <div class="hv-sigil-skill-card" style="border-left-color:${m.colorHex};margin-bottom:8px;">
            <div class="hv-sigil-skill-desc">${escapeHtml(m.skillDesc)}</div>
        </div>
        <div class="picker-footer">
            <button type="button" class="btn btn-secondary btn-sm" id="btnCloseDuelMonDet">Đóng</button>
        </div>
    `;
    document.getElementById('btnCloseDuelMonDet').onclick = closeItemSelectModal;
    modal.style.display = 'flex';
}

function openDuelTierPreviewModal(dd) {
    const modal = document.getElementById('itemSelectModal');
    const titleEl = document.getElementById('itemSelectTitle');
    const body = document.getElementById('itemSelectBody');
    titleEl.textContent = 'Tổng Tiến Bậc Duel Disk';
    body.innerHTML = `
        <div style="display:flex;flex-direction:column;gap:6px;margin-bottom:8px;">
            ${(dd.tierPreviews || []).map(tp => `
                <div class="hv-talent-detail-box" style="border-left-color:${tp.reached ? '#22c55e' : '#94a3b8'};margin-bottom:0;opacity:${tp.reached ? '1' : '0.78'};">
                    <div class="row-between">
                        <strong class="hv-comic-title" style="font-size:12px;">Bậc ${tp.tier} ${tp.reached ? '✅' : '🔒'}</strong>
                        <span class="hv-comic-next" style="font-size:11px;">Kế thừa: <strong>${tp.inheritancePct}%</strong> • Max Lv.${tp.maxLevel}</span>
                    </div>
                </div>
            `).join('')}
        </div>
        <div class="picker-footer">
            <button type="button" class="btn btn-secondary btn-sm" id="btnCloseDuelTiers">Đóng</button>
        </div>
    `;
    document.getElementById('btnCloseDuelTiers').onclick = closeItemSelectModal;
    modal.style.display = 'flex';
}

export {
    renderDuelDisk, openDuelSlotPickerModal, openDuelMonsterDetailModal
};
