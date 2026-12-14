// Module app/extras.js — Epic 13 phần B (BL-63, một phần BL-64): các chi tiết "khung" của bản gốc Học Viện Bá Vương.
//  • Dòng thông báo chạy (marquee) dưới HUD + nút loa bật/tắt
//  • Nhãn "18+ Chơi game quá 180 phút một ngày…" (Sảnh, Ra Trận)
//  • Thưởng online (heartbeat mỗi 60s, mốc 5/15/30/60/120 phút)
//  • Thông tin cá nhân khi bấm avatar: Cấp, ID, Guild, Bậc, Đổi quà, Tôn hiệu, Cài đặt, 5 anh hùng hiển thị
//  • Hộp thư hệ thống, Nhiệm vụ chính (thanh ở màn Ra Trận)
//  • Mở khóa tính năng theo cấp (data-unlock); test-mode mở hết

import { GameApi } from '../api.js?v=hvbv125';
import { assetLoader, escapeHtml, refreshState, showToast, state, withActionLock } from './core.js';
import { fmtHms } from './screens.js';

const LS_KEY = 'hv-settings';
const ex = { config: null, online: null, onlineAt: 0, mail: null, main: null };
const MARQUEE_TIPS = [
    'Chào mừng đến Học Viện Bá Vương! Vượt ải để mở khóa thêm tính năng.',
    'Mỗi ngày có 1 lượt Triệu hồi Thường và 1 lượt Cao cấp miễn phí.',
    'Tầm Bảo làm mới miễn phí mỗi 3 giờ — đủ 1000 May mắn nhận rương lớn!',
    'Lịch Luyện: cử anh hùng làm nhiệm vụ để nhận Bảo Thạch Ma Lực.',
    'Khắc hệ: +25% sát thương, +20% chính xác. Đủ 5 hệ kích hoạt Hòa Hợp.'
];

function settings() {
    try { return JSON.parse(localStorage.getItem(LS_KEY) || '{}'); } catch { return {}; }
}
function saveSettings(s) {
    try { localStorage.setItem(LS_KEY, JSON.stringify(s)); } catch { /* bỏ qua */ }
}

// ---------------- Popup chung ----------------
function popup(id, ribbonA, ribbonB, inner, actions = '') {
    let el = document.getElementById(id);
    if (!el) {
        el = document.createElement('div');
        el.id = id;
        el.className = 'hv-upg-backdrop hv-afk-backdrop';
        document.body.appendChild(el);
    }
    el.innerHTML = `
        <div class="hv-upg-shell hv-afk-shell">
            <div class="hv-upg-yellow-strip"></div>
            <div class="hv-upg-ribbon"><span class="hv-upg-ribbon-text">${ribbonA} <span class="hv-upg-ribbon-accent">${ribbonB}</span></span></div>
            <div class="hv-upg-card"><div class="hv-upg-inner">${inner}</div>${actions ? `<div class="hv-upg-actions">${actions}</div>` : ''}</div>
        </div>
        <div class="hv-upg-close-hint">Nhấp vào chỗ trống để đóng</div>`;
    el.onclick = (e) => { if (e.target === el) el.style.display = 'none'; };
    el.style.display = 'flex';
    return el;
}

// ---------------- Mở khóa theo cấp ----------------
function unlockLevel(feature) {
    const u = (ex.config?.unlocks || []).find(x => x.feature === feature);
    return u ? u.level : 1;
}
function isUnlocked(feature) {
    if (!ex.config || ex.config.testMode) return true;
    return (state.data?.profile?.playerLevel || 1) >= unlockLevel(feature);
}
function applyLocks() {
    document.querySelectorAll('[data-unlock]').forEach(el => {
        const f = el.dataset.unlock;
        const locked = !isUnlocked(f);
        el.classList.toggle('hv-locked', locked);
        if (locked) el.dataset.lockLabel = `🔒 Lv${unlockLevel(f)}`;
    });
}
function bindLockGuard() {
    document.addEventListener('click', (e) => {
        const el = e.target.closest?.('[data-unlock]');
        if (!el || isUnlocked(el.dataset.unlock)) return;
        e.preventDefault();
        e.stopImmediatePropagation();
        const u = (ex.config.unlocks || []).find(x => x.feature === el.dataset.unlock);
        showToast(`🔒 ${u ? u.name : 'Tính năng'} mở ở cấp ${unlockLevel(el.dataset.unlock)} (vượt thêm ải để lên cấp).`, true);
    }, true);
}
function markUnlockTargets() {
    const tag = (sel, f) => document.querySelectorAll(sel).forEach(el => { el.dataset.unlock = f; });
    tag('#btnGoPveModes', 'tower');
    tag('.hv-signboard.sign-awaken', 'awaken');
    tag('#btnOpenPvp, [data-open-pvp-rank]', 'arena');
    tag('#btnOpenTreasure', 'treasure');
    tag('#btnIdleBounty', 'bounty');
    tag('#btnOpenGuild, #btnNavGuild', 'guild');
    tag('#btnNavAdventure', 'adventure');
    tag('#btnOpenFactionSummon', 'fsummon');
}

// ---------------- Marquee & 18+ ----------------
function mountMarquee() {
    if (document.getElementById('hvMarquee')) return;
    const hud = document.querySelector('.top-bar');
    if (!hud) return;
    const bar = document.createElement('div');
    bar.id = 'hvMarquee';
    bar.className = 'hv-marquee';
    bar.innerHTML = '<div class="hv-marquee-track"><span id="hvMarqueeText"></span></div><button type="button" class="hv-marquee-mute" id="hvMarqueeMute" title="Ẩn/hiện thông báo">🔊</button>';
    hud.appendChild(bar);
    const s = settings();
    if (s.hideMarquee) bar.classList.add('muted');
    bar.querySelector('#hvMarqueeMute').onclick = () => {
        const st = settings();
        st.hideMarquee = !st.hideMarquee;
        saveSettings(st);
        bar.classList.toggle('muted', st.hideMarquee);
    };
    let i = 0;
    const next = () => {
        const queue = state.marqueeQueue || [];
        const msg = queue.length ? queue.shift() : MARQUEE_TIPS[i++ % MARQUEE_TIPS.length];
        const t = document.getElementById('hvMarqueeText');
        if (!t) return;
        t.innerHTML = msg;
        t.classList.remove('run');
        void t.offsetWidth;
        t.classList.add('run');
    };
    next();
    setInterval(next, 14000);
}
/** Gọi khi người chơi nhận tướng 5★ / phần thưởng hiếm → hiện trên dòng thông báo như bản gốc. */
function announce(html) {
    state.marqueeQueue = state.marqueeQueue || [];
    state.marqueeQueue.push(html);
}
function mountAgeBadges() {
    const html = '<span class="hv-18-num">18+</span><span>Chơi game quá 180 phút một ngày sẽ ảnh hưởng xấu đến sức khỏe</span>';
    for (const host of [document.getElementById('tab-lobby'), document.getElementById('idleView')]) {
        if (!host || host.querySelector('.hv-18-badge')) continue;
        const b = document.createElement('div');
        b.className = 'hv-18-badge';
        b.innerHTML = html;
        host.appendChild(b);
    }
}

// ---------------- Thưởng online ----------------
function onlineSecondsNow() {
    if (!ex.online) return 0;
    return ex.online.onlineSeconds + Math.min(150, (Date.now() - ex.onlineAt) / 1000);
}
function updateOnlineBadge() {
    const dot = document.getElementById('badgeOnline');
    const lbl = document.getElementById('onlineMiniLabel');
    if (!ex.online) return;
    const secs = onlineSecondsNow();
    const ready = ex.online.tiers.some(t => !t.claimed && secs >= t.minutes * 60);
    if (dot) dot.style.display = ready ? 'block' : 'none';
    const nextTier = ex.online.tiers.find(t => !t.claimed && secs < t.minutes * 60);
    if (lbl) lbl.textContent = ready ? 'Nhận!' : (nextTier ? fmtHms(nextTier.minutes * 60 - secs).replace(/^00:/, '') : 'Online');
}
async function beat() {
    try {
        ex.online = await GameApi.onlineHeartbeat();
        ex.onlineAt = Date.now();
        updateOnlineBadge();
    } catch { /* offline: bỏ qua */ }
}
function openOnlinePopup() {
    if (!ex.online) return;
    const secs = onlineSecondsNow();
    popup('hvOnlineModal', 'Thưởng', 'online', `
        <div class="hv-afk-time">Thời gian online hôm nay: <strong>${fmtHms(secs)}</strong></div>
        <div class="hv-online-list">
            ${ex.online.tiers.map(t => {
                const ready = !t.claimed && secs >= t.minutes * 60;
                return `<div class="hv-online-row ${t.claimed ? 'claimed' : ''}">
                    <span class="hv-online-min">${t.minutes} phút</span>
                    <span class="hv-online-rw">${escapeHtml(t.rewardLabel)}</span>
                    ${t.claimed ? '<span class="hv-bt-done">Đã nhận ✅</span>'
                        : `<button type="button" class="hv-pvp-fight ${ready ? 'gold' : ''}" data-online="${t.index}" ${ready ? '' : 'disabled'}>${ready ? 'Nhận' : fmtHms(t.minutes * 60 - secs)}</button>`}
                </div>`;
            }).join('')}
        </div>`);
    document.querySelectorAll('[data-online]').forEach(b => b.onclick = () => withActionLock(async () => {
        try {
            await beat();
            ex.online = await GameApi.claimOnline(Number(b.dataset.online));
            ex.onlineAt = Date.now();
            await refreshState();
            openOnlinePopup();
            updateOnlineBadge();
            showToast('Đã nhận thưởng online!');
        } catch (e) { showToast(e.message, true); }
    }));
}

// ---------------- Hộp thư ----------------
async function loadMail() {
    try {
        ex.mail = await GameApi.getMail();
        const dot = document.getElementById('badgeMail');
        if (dot) dot.style.display = ex.mail.unclaimed > 0 || ex.mail.unread > 0 ? 'block' : 'none';
    } catch { /* bỏ qua */ }
}
function openMailPopup(openId = null) {
    if (!ex.mail) return;
    const m = openId ? ex.mail.mails.find(x => x.id === openId) : null;
    const inner = m ? `
        <div class="hv-mail-head"><b>${escapeHtml(m.title)}</b><small>Từ: ${escapeHtml(m.sender)}</small></div>
        <div class="hv-mail-body">${escapeHtml(m.body)}</div>
        <div class="hv-upg-sec-head">Đính kèm</div>
        <div class="hv-mail-attach">${escapeHtml(m.attachmentLabel)}</div>`
        : `<div class="hv-mail-list">
            ${ex.mail.mails.map(x => `
                <button type="button" class="hv-mail-row ${x.read ? 'read' : ''} ${x.claimed ? 'claimed' : ''}" data-mail="${x.id}">
                    <span class="hv-mail-ico">${x.claimed ? '📭' : '📩'}</span>
                    <span class="hv-mail-title"><b>${escapeHtml(x.title)}</b><small>${escapeHtml(x.attachmentLabel)}</small></span>
                    ${x.claimed ? '' : '<span class="notif-dot" style="position:static;display:inline-block;"></span>'}
                </button>`).join('')}
        </div>`;
    const actions = m
        ? `<button type="button" class="hv-upg-btn blue" id="mailBack">Quay lại</button>
           <button type="button" class="hv-upg-btn yellow" id="mailClaim" ${m.claimed ? 'disabled' : ''}>${m.claimed ? 'Đã nhận' : 'Nhận quà'}</button>`
        : `<button type="button" class="hv-upg-btn yellow" id="mailClaimAll" ${ex.mail.unclaimed ? '' : 'disabled'}>Nhận tất cả</button>`;
    popup('hvMailModal', 'Hộp', 'thư', inner, actions);
    document.querySelectorAll('[data-mail]').forEach(b => b.onclick = () => withActionLock(async () => {
        try { ex.mail = await GameApi.readMail(b.dataset.mail); openMailPopup(b.dataset.mail); loadMail(); }
        catch (e) { showToast(e.message, true); }
    }));
    const claim = async (fn) => withActionLock(async () => {
        try { ex.mail = await fn(); await refreshState(); await loadMail(); openMailPopup(m ? m.id : null); showToast('Đã nhận quà đính kèm!'); }
        catch (e) { showToast(e.message, true); }
    });
    document.getElementById('mailBack')?.addEventListener('click', () => openMailPopup());
    document.getElementById('mailClaim')?.addEventListener('click', () => claim(() => GameApi.claimMail(m.id)));
    document.getElementById('mailClaimAll')?.addEventListener('click', () => claim(() => GameApi.claimAllMail()));
}

// ---------------- Nhiệm vụ chính ----------------
async function loadMainQuest() {
    try {
        ex.main = await GameApi.getMainQuest();
        renderMainQuest();
    } catch { /* bỏ qua */ }
}
function renderMainQuest() {
    const pill = document.getElementById('mainQuestPill');
    const q = ex.main;
    if (!pill || !q) return;
    pill.style.display = q.allDone ? 'none' : 'block';
    pill.classList.toggle('ready', q.claimable);
    pill.innerHTML = `📜 <b>Nhiệm vụ chính:</b> ${escapeHtml(q.description)} <span>(${q.progress}/${q.target})</span> ${q.claimable ? '<em>Nhận</em>' : ''}`;
    pill.title = `${q.title} — Thưởng: ${q.rewardLabel}`;
}
function bindMainQuest() {
    document.getElementById('mainQuestPill')?.addEventListener('click', () => {
        const q = ex.main;
        if (!q) return;
        if (!q.claimable) { showToast(`📜 ${q.title}: ${q.description} — Thưởng ${q.rewardLabel}`); return; }
        withActionLock(async () => {
            try {
                ex.main = await GameApi.claimMainQuest();
                renderMainQuest();
                await refreshState();
                showToast(`Hoàn thành Nhiệm vụ chính! Nhận ${q.rewardLabel}`);
            } catch (e) { showToast(e.message, true); }
        });
    });
}

// ---------------- Thông tin cá nhân ----------------
async function openProfileCard() {
    try {
        const c = await GameApi.getProfileCard();
        const s = settings();
        const avatar = (key) => {
            const img = key ? (assetLoader.getHeroAvatar(key) || assetLoader.getHeroImage(key)) : null;
            return img ? `<img src="${img.src}" alt="">` : '👤';
        };
        popup('hvProfileModal', 'Thông tin', 'cá nhân', `
            <div class="hv-pf-cover"></div>
            <div class="hv-pf-grid">
                <div><span>LV</span><b>${c.level}</b></div>
                <div><span>Guild</span><b>${escapeHtml(c.guildName)}</b></div>
                <div><span>ID</span><b>${c.id}</b></div>
                <div><span>Tôn hiệu</span><b>${escapeHtml(c.titleName)}</b></div>
            </div>
            <div class="hv-pf-name">${escapeHtml(c.username)} <small>VIP ${c.vipLevel}</small></div>
            <div class="hv-pf-btns">
                <button type="button" class="hv-pf-btn" id="pfGift"><span>🎁</span><small>Đổi quà</small></button>
                <button type="button" class="hv-pf-btn" id="pfTitle"><span>👑</span><small>Tôn hiệu</small></button>
                <button type="button" class="hv-pf-btn" id="pfSettings"><span>⚙️</span><small>Cài đặt</small></button>
            </div>
            <div id="pfPanel"></div>
            <div class="hv-upg-sec-head">Hiển thị Anh Hùng</div>
            <div class="hv-pf-heroes">${c.showcase.map(h => `
                <div class="hv-pf-hero" title="${escapeHtml(h.name)}">${avatar(h.assetKey)}<small>Lv${h.level} • ${h.stars}★</small></div>`).join('')}</div>`);
        const panel = document.getElementById('pfPanel');
        document.getElementById('pfGift').onclick = () => {
            document.getElementById('hvProfileModal').style.display = 'none';
            document.querySelector('[data-open-welfare]')?.click();
            showToast('Mở tab Giftcode trong Phúc Lợi để nhập mã đổi quà.');
        };
        document.getElementById('pfTitle').onclick = () => {
            panel.innerHTML = `<div class="hv-pf-titles">${c.titles.map(t => `
                <button type="button" class="hv-pf-title ${t.code === c.titleCode ? 'sel' : ''}" data-title="${t.code}" ${t.unlocked ? '' : 'disabled'}>
                    <b>${escapeHtml(t.name)}</b><small>${t.unlocked ? 'Đã mở' : escapeHtml(t.condition)}</small></button>`).join('')}</div>`;
            panel.querySelectorAll('[data-title]').forEach(b => b.onclick = () => withActionLock(async () => {
                try { await GameApi.setProfileTitle(b.dataset.title); showToast('Đã đổi tôn hiệu!'); openProfileCard(); }
                catch (e) { showToast(e.message, true); }
            }));
        };
        document.getElementById('pfSettings').onclick = () => {
            const row = (key, label) => `<label class="hv-pf-set"><input type="checkbox" data-set="${key}" ${s[key] ? 'checked' : ''}> ${label}</label>`;
            panel.innerHTML = `<div class="hv-pf-settings">
                ${row('hideMarquee', 'Ẩn dòng thông báo chạy')}
                ${row('skipSummonAnim', 'Mặc định bỏ qua hoạt ảnh Triệu hồi')}
                ${row('skipVsIntro', 'Vào thẳng trận (bỏ màn chuẩn bị VS)')}
                ${row('muteSound', 'Tắt âm thanh (khi có âm thanh — BL-49)')}
                <button type="button" class="hv-upg-btn blue" id="pfAccount">Tài khoản & Đăng nhập</button></div>`;
            panel.querySelectorAll('[data-set]').forEach(cb => cb.onchange = () => {
                const st = settings();
                st[cb.dataset.set] = cb.checked;
                saveSettings(st);
                document.getElementById('hvMarquee')?.classList.toggle('muted', !!st.hideMarquee);
                const skip = document.getElementById('chkSummonSkip');
                if (skip && cb.dataset.set === 'skipSummonAnim') skip.checked = cb.checked;
            });
            document.getElementById('pfAccount').onclick = () => {
                document.getElementById('hvProfileModal').style.display = 'none';
                document.getElementById('btnOpenAccount')?.click();
            };
        };
    } catch (e) {
        showToast(e.message, true);
    }
}

/** Gọi 1 lần sau khi tải state lần đầu. */
async function initExtras() {
    try { ex.config = await GameApi.getClientConfig(); } catch { ex.config = { testMode: true, unlocks: [] }; }
    markUnlockTargets();
    bindLockGuard();
    applyLocks();
    mountMarquee();
    mountAgeBadges();
    bindMainQuest();
    document.getElementById('topAvatarRing')?.addEventListener('click', () => openProfileCard());
    document.getElementById('btnOpenMail')?.addEventListener('click', () => loadMail().then(() => openMailPopup()));
    document.getElementById('btnOpenOnline')?.addEventListener('click', () => openOnlinePopup());
    const skip = document.getElementById('chkSummonSkip');
    if (skip && settings().skipSummonAnim) skip.checked = true;
    await beat();
    setInterval(beat, 60000);
    setInterval(updateOnlineBadge, 1000);
    loadMail();
    loadMainQuest();
    document.addEventListener('hv:state-refreshed', () => { applyLocks(); loadMainQuest(); });
}

/** Server đang chạy test-mode (mở mọi tính năng, có công cụ demo). */
function isTestMode() {
    return Boolean(ex.config?.testMode);
}

export { initExtras, announce, applyLocks, isUnlocked, isTestMode };
