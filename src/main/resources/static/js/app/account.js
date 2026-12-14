// Module app/account.js — Epic 9: Nhiệm vụ, Phúc lợi/VIP/Giftcode, Tài khoản

import { GameApi } from '../api.js?v=hvbv125';
import { escapeHtml, fmtNum, refreshState, showToast, state, withActionLock } from './core.js';
import { refreshNotificationBadges, updateNotificationBadges } from './shell.js';
import { closeSkillDetailPopup } from './hero-skills.js';
import { closeHeroModal } from './hero-modal.js';
import { battleRenderer, setBattleExpanded } from './battle.js';
import { closeItemSelectModal } from './pickers.js';
import { closeComicConfirmModal, closeComicUpgradeModal } from './awaken-modals.js';


// ============================================================
// Epic 9: Quests, Welfare/VIP/Giftcode & Multi-Account Modals
// ============================================================
async function openQuestsModal() {
    state.questData = await GameApi.getQuestsOverview();
    renderQuestsModal();
    document.getElementById('questModal').style.display = 'flex';
}

function renderQuestsModal() {
    const q = state.questData;
    if (!q) return;
    updateNotificationBadges();
    document.getElementById('questClaimableBadge').textContent = String(q.claimableCount || 0);
    document.querySelectorAll('[data-questtab]').forEach(b => b.classList.toggle('active', b.dataset.questtab === state.questTab));

    const list = state.questTab === 'weekly'
        ? q.weekly
        : (state.questTab === 'achievements' ? q.achievements : q.daily);
    const body = document.getElementById('questModalBody');
    body.innerHTML = list.map(item => {
        const pct = Math.min(100, Math.round((item.progress / Math.max(1, item.target)) * 100));
        const btnLabel = item.claimed ? 'Đã Nhận' : (item.completed ? '🎁 Nhận Thưởng' : `${item.progress}/${item.target}`);
        const btnClass = item.claimed ? 'btn-secondary' : (item.completed ? 'btn-gold' : 'btn-secondary');
        return `
            <div class="quest-card">
                <div class="row-between">
                    <div>
                        <strong style="font-size:13px;">${escapeHtml(item.title)}</strong>
                        <div style="font-size:11px;color:#94a3b8;">${escapeHtml(item.description)}</div>
                    </div>
                    <button class="btn ${btnClass} btn-sm btn-claim-quest" data-code="${item.code}" ${item.claimed || !item.completed ? 'disabled' : ''}>${btnLabel}</button>
                </div>
                <div class="quest-bar-track"><div class="quest-bar-fill" style="width:${pct}%;"></div></div>
                <div style="font-size:11px;color:#38bdf8;">Phần thưởng: <strong>${escapeHtml(item.rewardSummary)}</strong></div>
            </div>
        `;
    }).join('');

    body.querySelectorAll('.btn-claim-quest').forEach(btn => {
        btn.onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.claimQuest(btn.dataset.code);
                showToast(res.message);
                await refreshState();
                state.questData = await GameApi.getQuestsOverview();
                renderQuestsModal();
            } catch (e) { showToast(e.message, true); }
        });
    });
}

async function openWelfareModal() {
    state.welfareData = await GameApi.getWelfareOverview();
    renderWelfareModal();
    document.getElementById('welfareModal').style.display = 'flex';
}

function renderWelfareModal() {
    const w = state.welfareData;
    if (!w) return;
    updateNotificationBadges();
    document.getElementById('welfareVipBadge').textContent = String(w.vipLevel);
    document.querySelectorAll('[data-welfaretab]').forEach(b => b.classList.toggle('active', b.dataset.welfaretab === state.welfareTab));
    const body = document.getElementById('welfareModalBody');

    if (state.welfareTab === 'newbie') {
        body.innerHTML = `
            <div class="sub-label">Điểm Danh 7 Ngày Tân Thủ (${w.loginDaysClaimed}/7 ngày)</div>
            <div class="day-grid">
                ${w.newbieDays.map(d => `
                    <div class="day-card${d.claimed ? ' claimed' : (d.claimableNow ? ' claimable' : '')}">
                        <strong>${escapeHtml(d.title)}</strong>
                        <div style="color:#cbd5e1;margin-top:4px;">${escapeHtml(d.rewardSummary)}</div>
                        <div style="margin-top:4px;font-weight:700;color:${d.claimed ? '#4ade80' : (d.claimableNow ? '#facc15' : '#94a3b8')};">
                            ${d.claimed ? '✅ Đã nhận' : (d.claimableNow ? '🎁 Có thể nhận hôm nay!' : '🔒 Chưa mở')}
                        </div>
                    </div>
                `).join('')}
            </div>
            <button class="btn btn-gold btn-sm" id="btnWelfareCheckIn" style="width:100%;" ${w.canCheckInToday ? '' : 'disabled'}>
                ${w.loginDaysClaimed >= 7 ? '🏆 Đã hoàn tất 7 ngày!' : (w.canCheckInToday ? `🎁 Điểm Danh Ngày ${w.loginDaysClaimed + 1}` : '✅ Hôm nay đã điểm danh')}
            </button>
        `;
        document.getElementById('btnWelfareCheckIn').onclick = () => withActionLock(async () => {
            try {
                const res = await GameApi.welfareCheckIn();
                showToast(res.message);
                await refreshState();
                state.welfareData = await GameApi.getWelfareOverview();
                renderWelfareModal();
            } catch (e) { showToast(e.message, true); }
        });
    } else if (state.welfareTab === 'vip') {
        const pct = w.vipLevel >= w.maxVipLevel ? 100 : Math.min(100, Math.round((w.vipExp / Math.max(1, w.nextVipExp)) * 100));
        body.innerHTML = `
            <div class="quest-card">
                <div class="row-between">
                    <strong>👑 Cấp hiện tại: VIP ${w.vipLevel} / ${w.maxVipLevel}</strong>
                    <span style="font-size:11px;color:#facc15;">${fmtNum(w.vipExp)} / ${fmtNum(w.nextVipExp)} Điểm VIP</span>
                </div>
                <div class="quest-bar-track"><div class="quest-bar-fill" style="width:${pct}%;"></div></div>
                <div style="font-size:11px;color:#cbd5e1;">Đặc quyền đang có: <strong>+${Math.round(w.afkBonusPct * 100)}%</strong> Rương AFK & Tác Chiến Nhanh • <strong>+${w.extraQuickBattles}</strong> lượt Tác Chiến Nhanh/ngày.</div>
                <div style="font-size:10px;color:#94a3b8;margin-top:4px;">Làm nhiệm vụ, điểm danh 7 ngày & nhập Giftcode để cày điểm VIP hoàn toàn miễn phí!</div>
            </div>
            ${w.vipTiers.map(t => `
                <div class="offer-card${t.giftClaimed ? ' purchased' : ''}">
                    <div>
                        <strong style="font-size:13px;">VIP ${t.level} <span style="color:#94a3b8;">(${fmtNum(t.requiredExp)} điểm)</span></strong>
                        <div style="font-size:11px;color:#4ade80;">+${Math.round(t.afkBonusPct * 100)}% AFK • +${t.extraQuickBattles} Tác Chiến Nhanh</div>
                        <div style="font-size:11px;color:#cbd5e1;">Quà mốc: ${escapeHtml(t.giftSummary)}</div>
                    </div>
                    <button class="btn ${t.unlocked && !t.giftClaimed ? 'btn-gold' : 'btn-secondary'} btn-sm btn-claim-vip" data-level="${t.level}" ${!t.unlocked || t.giftClaimed ? 'disabled' : ''}>
                        ${t.giftClaimed ? 'Đã Nhận' : (t.unlocked ? '🎁 Nhận Quà' : '🔒 Khóa')}
                    </button>
                </div>
            `).join('')}
        `;
        body.querySelectorAll('.btn-claim-vip').forEach(btn => {
            btn.onclick = () => withActionLock(async () => {
                try {
                    const res = await GameApi.claimVipGift(Number(btn.dataset.level));
                    showToast(res.message);
                    await refreshState();
                    state.welfareData = await GameApi.getWelfareOverview();
                    renderWelfareModal();
                } catch (e) { showToast(e.message, true); }
            });
        });
    } else if (state.welfareTab === 'giftcode') {
        const redeemedSet = new Set(w.redeemedCodes || []);
        body.innerHTML = `
            <div class="sub-label">Nhập Mã Quà Tặng (Giftcode)</div>
            <div style="display:flex;gap:8px;margin-bottom:10px;">
                <input id="inpGiftcode" class="guild-input" style="margin-bottom:0;" maxlength="30" placeholder="Nhập Giftcode (VD: TANTHU2026)..." />
                <button class="btn btn-gold btn-sm" id="btnRedeemGiftcode">Đổi Quà</button>
            </div>
            <div class="sub-label">Mã Quà Tặng Đang Mở (bấm để điền nhanh)</div>
            <div class="filter-chips" style="margin-bottom:10px;">
                ${(w.sampleGiftcodes || []).map(c => {
                    const used = redeemedSet.has(c);
                    return `<button class="chip btn-sample-code" data-code="${escapeHtml(c)}" ${used ? 'disabled' : ''}>${used ? '✅ ' : '🎟️ '}${escapeHtml(c)}</button>`;
                }).join('')}
            </div>
            <div style="font-size:11px;color:#94a3b8;">Đã đổi: ${w.redeemedCodes?.length ? w.redeemedCodes.map(escapeHtml).join(', ') : 'Chưa có'}</div>
        `;
        body.querySelectorAll('.btn-sample-code').forEach(btn => {
            btn.onclick = () => {
                document.getElementById('inpGiftcode').value = btn.dataset.code;
            };
        });
        document.getElementById('btnRedeemGiftcode').onclick = () => withActionLock(async () => {
            try {
                const code = document.getElementById('inpGiftcode').value;
                const res = await GameApi.redeemGiftcode(code);
                showToast(res.message);
                await refreshState();
                state.welfareData = await GameApi.getWelfareOverview();
                renderWelfareModal();
            } catch (e) { showToast(e.message, true); }
        });
    }
}

async function openAccountModal() {
    state.authStatus = await GameApi.getAuthMe();
    renderAccountModal();
    document.getElementById('accountModal').style.display = 'flex';
}

async function resetClientStateAfterAuth() {
    battleRenderer?.stop();
    document.getElementById('arenaView').style.display = 'none';
    setBattleExpanded(false);
    document.getElementById('campaignListView').style.display = 'block';
    document.getElementById('battleResultModal').style.display = 'none';
    closeHeroModal();
    closeComicUpgradeModal();
    closeComicConfirmModal(false);
    closeSkillDetailPopup();
    ['inventoryModal', 'shopModal', 'pvpModal', 'guildModal', 'questModal', 'welfareModal'].forEach(id => {
        const el = document.getElementById(id);
        if (el) el.style.display = 'none';
    });
    closeItemSelectModal();
    state.battleContext = null;
    state.lastReport = null;
    state.awakenDraft = null;
    state.awakenLabHeroId = null;
    state.awakenLabTab = 'awaken';
    state.awakenLabFaction = 'ALL';
    state.awakenLabHelpOpen = false;
    state.awakenLabReturnIds = [];
    state.selectedTalentItemId = null;
    state.selectedCodexCode = null;
    state.pveData = null;
    state.inventoryData = null;
    state.inventoryTab = 'items';
    state.selectedEquipId = null;
    state.selectedInvItemCode = null;
    state.shopData = null;
    state.pvpData = null;
    state.guildData = null;
    state.questData = null;
    state.welfareData = null;
    state.formationDirty = false;
    state.authStatus = await GameApi.getAuthMe();
    await refreshState();
    await refreshNotificationBadges().catch(() => {});
}

function renderAccountModal() {
    const auth = state.authStatus;
    const body = document.getElementById('accountModalBody');
    if (auth && auth.authenticated) {
        body.innerHTML = `
            <div class="quest-card">
                <div style="font-size:13px;">Đang đăng nhập: <strong>@${escapeHtml(auth.username)}</strong></div>
                <div style="font-size:12px;color:#94a3b8;margin-top:4px;">Tên nhân vật: <strong style="color:#facc15;">${escapeHtml(auth.displayName)}</strong> (Player #${auth.playerId})</div>
            </div>
            <button class="btn btn-secondary btn-sm" id="btnDoLogout" style="width:100%;">🚪 Đăng Xuất (Chuyển về Chế Độ Khách)</button>
        `;
        document.getElementById('btnDoLogout').onclick = () => withActionLock(async () => {
            try {
                await GameApi.logoutAccount();
                await resetClientStateAfterAuth();
                renderAccountModal();
                showToast('Đã đăng xuất về tài khoản Khách.');
            } catch (e) { showToast(e.message, true); }
        });
        return;
    }

    const isReg = state.accountMode === 'register';
    body.innerHTML = `
        <div class="subtab-bar" style="grid-template-columns:1fr 1fr;margin-bottom:10px;">
            <button class="subtab-btn ${!isReg ? 'active' : ''}" id="btnTabAccLogin">🔑 Đăng Nhập</button>
            <button class="subtab-btn ${isReg ? 'active' : ''}" id="btnTabAccRegister">📝 Đăng Ký Mới</button>
        </div>
        <div style="font-size:11px;color:#94a3b8;margin-bottom:8px;">
            ${isReg ? 'Tài khoản mới khởi tạo nhân vật, tướng, bang hội và xếp hạng độc lập!' : `Đang chơi chế độ Khách (${escapeHtml(auth?.displayName || 'Học Viên #01')}).`}
        </div>
        <input id="inpAuthUsername" class="guild-input" maxlength="24" placeholder="Tên đăng nhập (3–24 ký tự, a-z, 0-9, _)..." />
        ${isReg ? `<input id="inpAuthDisplayName" class="guild-input" maxlength="30" placeholder="Tên hiển thị trong game (tùy chọn)..." />` : ''}
        <input id="inpAuthPassword" type="password" class="guild-input" maxlength="72" placeholder="Mật khẩu (ít nhất 6 ký tự)..." />
        ${isReg ? `
            <label style="display:flex;align-items:center;gap:6px;font-size:11px;color:#cbd5e1;margin-bottom:10px;cursor:pointer;">
                <input type="checkbox" id="chkKeepGuest" />
                <span>Giữ lại toàn bộ tiến độ & tướng của phiên Khách hiện tại</span>
            </label>
        ` : ''}
        <button class="btn btn-gold btn-sm" id="btnSubmitAuth" style="width:100%;">
            ${isReg ? '✨ Tạo Tài Khoản & Vào Game' : '🚀 Đăng Nhập'}
        </button>
    `;
    document.getElementById('btnTabAccLogin').onclick = () => {
        state.accountMode = 'login';
        renderAccountModal();
    };
    document.getElementById('btnTabAccRegister').onclick = () => {
        state.accountMode = 'register';
        renderAccountModal();
    };
    document.getElementById('btnSubmitAuth').onclick = () => withActionLock(async () => {
        try {
            const u = document.getElementById('inpAuthUsername').value;
            const pw = document.getElementById('inpAuthPassword').value;
            if (isReg) {
                const dn = document.getElementById('inpAuthDisplayName').value;
                const keepGuest = Boolean(document.getElementById('chkKeepGuest')?.checked);
                await GameApi.registerAccount(u, pw, dn, keepGuest);
                showToast('Đăng ký & đăng nhập thành công!');
            } else {
                await GameApi.loginAccount(u, pw);
                showToast('Đăng nhập thành công!');
            }
            await resetClientStateAfterAuth();
            document.getElementById('accountModal').style.display = 'none';
        } catch (e) { showToast(e.message, true); }
    });
}

export {
    openQuestsModal, renderQuestsModal, openWelfareModal, renderWelfareModal, openAccountModal
};
