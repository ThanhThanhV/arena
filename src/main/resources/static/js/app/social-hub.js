// Module app/social-hub.js — Nhóm 3 (1 server): Bạn bè + Quà tình bạn, Chat Thế giới / Bang hội,
// thẻ thông tin người chơi khác, danh sách thành viên Bang hội.

import { GameApi } from '../api.js?v=hvbv125';
import { assetLoader, escapeHtml, fmtNum, refreshState, showToast, state, withActionLock } from './core.js';

const hub = { friends: null, friendTab: 'list', search: null, chatChannel: 'WORLD', chat: { WORLD: [], GUILD: [] },
    chatGuild: { available: false, name: null }, chatTimer: null, stripTimer: null, badgeTimer: null };

// ---------------------------------------------------------------- khung popup chung
function popup(id, ribbonA, ribbonB, inner, actions = '', extraClass = '') {
    let el = document.getElementById(id);
    if (!el) {
        el = document.createElement('div');
        el.id = id;
        el.className = 'hv-upg-backdrop hv-afk-backdrop';
        document.body.appendChild(el);
    }
    el.innerHTML = `
        <div class="hv-upg-shell hv-afk-shell ${extraClass}">
            <div class="hv-upg-yellow-strip"></div>
            <div class="hv-upg-ribbon"><span class="hv-upg-ribbon-text">${ribbonA} <span class="hv-upg-ribbon-accent">${ribbonB}</span></span></div>
            <div class="hv-upg-card"><div class="hv-upg-inner">${inner}</div>${actions ? `<div class="hv-upg-actions">${actions}</div>` : ''}</div>
        </div>
        <div class="hv-upg-close-hint">Nhấp vào chỗ trống để đóng</div>`;
    el.onclick = (e) => { if (e.target === el) closePopup(id); };
    el.style.display = 'flex';
    return el;
}
function closePopup(id) {
    const el = document.getElementById(id);
    if (el) el.style.display = 'none';
    if (id === 'hvChatModal') stopChatPolling();
}

function avatarHtml(key, name) {
    const img = key ? (assetLoader.getHeroAvatar(key) || assetLoader.getHeroImage?.(key)) : null;
    return img ? `<img src="${img.src}" alt="">` : `<span>${escapeHtml((name || '?').slice(0, 1).toUpperCase())}</span>`;
}

function playerRow(p, actionsHtml) {
    return `<div class="hv-fr-row" data-pid="${p.playerId}">
        <button type="button" class="hv-fr-ava${p.online ? ' on' : ''}" data-card="${p.playerId}" title="Xem thông tin">${avatarHtml(p.avatarKey, p.username)}<b>${p.level}</b></button>
        <div class="hv-fr-info">
            <strong>${escapeHtml(p.username)} <i class="hv-fr-id">ID ${p.playerId}</i></strong>
            <small>${escapeHtml(p.titleName || '')} · ⚔️ ${fmtNum(p.power)}</small>
            <em class="${p.online ? 'on' : ''}">${p.online ? '● Trực tuyến' : escapeHtml(p.lastSeen || '')}</em>
        </div>
        <div class="hv-fr-acts">${actionsHtml}</div>
    </div>`;
}

const act = (fn, okMsg) => withActionLock(async () => {
    try {
        const res = await fn();
        if (res && res.friends) hub.friends = res;
        if (okMsg) showToast(okMsg);
        renderFriends();
        updateFriendBadge();
    } catch (e) { showToast(e.message, true); }
});

// ---------------------------------------------------------------- Bạn bè
async function openFriendsPopup(tab) {
    if (tab) hub.friendTab = tab;
    try {
        hub.friends = await GameApi.getFriends();
        if (hub.friendTab === 'search' && !hub.search) hub.search = await GameApi.searchFriends('');
        renderFriends();
        updateFriendBadge();
    } catch (e) { showToast(e.message, true); }
}

function renderFriends() {
    const f = hub.friends;
    if (!f) return;
    const tabs = [
        ['list', `Bạn bè ${f.friends.length}/${f.maxFriends}`, 0],
        ['requests', 'Lời mời', f.incoming.length],
        ['search', 'Tìm bạn', 0]
    ];
    let body = '';
    if (hub.friendTab === 'list') {
        body = `
            <div class="hv-fr-gifthead">
                <span>💗 Điểm Tình Bạn: <b>${fmtNum(f.friendshipPoints)}</b></span>
                <small>Đã nhận hôm nay ${f.giftsClaimedToday}/${f.dailyGiftClaimLimit} quà · mỗi quà +${f.giftPointsEach}</small>
            </div>
            <div class="hv-fr-giftbtns">
                <button type="button" class="hv-upg-btn blue" id="frGiftAll" ${f.friends.some(x => !x.giftSentToday) ? '' : 'disabled'}>🎁 Tặng tất cả</button>
                <button type="button" class="hv-upg-btn yellow" id="frClaim" ${f.giftsWaiting > 0 ? '' : 'disabled'}>🎁 Nhận quà (${f.giftsWaiting})</button>
            </div>
            <div class="hv-fr-list">${f.friends.length ? f.friends.map(p => playerRow(p, `
                ${p.giftWaiting ? '<span class="hv-fr-heart" title="Bạn này đã tặng quà cho bạn">💌</span>' : ''}
                <button type="button" class="hv-fr-btn gift" data-gift="${p.playerId}" ${p.giftSentToday ? 'disabled' : ''}>${p.giftSentToday ? 'Đã tặng' : '🎁 Tặng'}</button>`)).join('')
                : '<div class="hv-fr-empty">Chưa có bạn bè. Qua tab "Tìm bạn" để kết bạn với người chơi khác trên server.</div>'}</div>
            <div class="hv-fr-tip">Điểm Tình Bạn dùng cho banner <b>Triệu hồi Tình bạn</b>.</div>`;
    } else if (hub.friendTab === 'requests') {
        body = `
            <div class="hv-upg-sec-head">Lời mời nhận được</div>
            <div class="hv-fr-list">${f.incoming.length ? f.incoming.map(p => playerRow(p, `
                <button type="button" class="hv-fr-btn ok" data-accept="${p.playerId}">Đồng ý</button>
                <button type="button" class="hv-fr-btn no" data-decline="${p.playerId}">Từ chối</button>`)).join('')
                : '<div class="hv-fr-empty">Không có lời mời nào.</div>'}</div>
            <div class="hv-upg-sec-head">Đã gửi</div>
            <div class="hv-fr-list">${f.outgoing.length ? f.outgoing.map(p => playerRow(p, `
                <button type="button" class="hv-fr-btn no" data-remove="${p.playerId}">Hủy</button>`)).join('')
                : '<div class="hv-fr-empty">Chưa gửi lời mời nào.</div>'}</div>`;
    } else {
        const list = hub.search?.results || [];
        const label = { NONE: '', FRIEND: 'Đã là bạn', OUTGOING: 'Đã gửi', INCOMING: 'Mời bạn' };
        body = `
            <form class="hv-fr-search" id="frSearchForm">
                <input type="text" id="frSearchInput" maxlength="30" placeholder="Nhập tên hoặc ID người chơi" value="${escapeHtml(hub.searchQuery || '')}">
                <button type="submit" class="hv-upg-btn blue">Tìm</button>
            </form>
            <div class="hv-fr-sub">${hub.searchQuery ? 'Kết quả tìm kiếm' : 'Người chơi hoạt động gần đây'}</div>
            <div class="hv-fr-list">${list.length ? list.map(p => playerRow(p,
                p.relation === 'NONE' ? `<button type="button" class="hv-fr-btn ok" data-request="${p.playerId}">➕ Kết bạn</button>`
                    : p.relation === 'INCOMING' ? `<button type="button" class="hv-fr-btn ok" data-accept="${p.playerId}">Đồng ý</button>`
                        : `<span class="hv-fr-state">${label[p.relation] || ''}</span>`)).join('')
                : '<div class="hv-fr-empty">Không tìm thấy người chơi phù hợp.</div>'}</div>`;
    }
    const el = popup('hvFriendsModal', 'Bạn', 'bè', `
        <div class="hv-fr-tabs">${tabs.map(([k, t, n]) => `<button type="button" class="${hub.friendTab === k ? 'on' : ''}" data-frtab="${k}">${t}${n ? `<i>${n}</i>` : ''}</button>`).join('')}</div>
        ${body}`, '', 'hv-fr-shell');

    el.querySelectorAll('[data-frtab]').forEach(b => b.onclick = async () => {
        hub.friendTab = b.dataset.frtab;
        if (hub.friendTab === 'search' && !hub.search) {
            try { hub.search = await GameApi.searchFriends(''); } catch (e) { showToast(e.message, true); }
        }
        renderFriends();
    });
    el.querySelectorAll('[data-card]').forEach(b => b.onclick = () => openPlayerCard(Number(b.dataset.card)));
    el.querySelectorAll('[data-gift]').forEach(b => b.onclick = () => act(() => GameApi.friendGift(b.dataset.gift), 'Đã tặng quà tình bạn!'));
    el.querySelectorAll('[data-accept]').forEach(b => b.onclick = () => act(async () => {
        const r = await GameApi.friendAccept(b.dataset.accept);
        if (hub.search) hub.search = await GameApi.searchFriends(hub.searchQuery || '');
        return r;
    }, 'Đã trở thành bạn bè!'));
    el.querySelectorAll('[data-decline]').forEach(b => b.onclick = () => act(() => GameApi.friendDecline(b.dataset.decline)));
    el.querySelectorAll('[data-remove]').forEach(b => b.onclick = () => act(() => GameApi.friendRemove(b.dataset.remove), 'Đã hủy lời mời.'));
    el.querySelectorAll('[data-request]').forEach(b => b.onclick = () => act(async () => {
        const r = await GameApi.friendRequest(b.dataset.request);
        hub.search = await GameApi.searchFriends(hub.searchQuery || '');
        return r;
    }, 'Đã gửi lời mời kết bạn!'));
    document.getElementById('frGiftAll')?.addEventListener('click', () => act(() => GameApi.friendGiftAll(), 'Đã tặng quà cho tất cả bạn bè!'));
    document.getElementById('frClaim')?.addEventListener('click', () => act(async () => {
        const before = hub.friends?.friendshipPoints || 0;
        const r = await GameApi.friendClaimGifts();
        showToast(`Nhận được +${fmtNum(r.friendshipPoints - before)} Điểm Tình Bạn!`);
        refreshState().catch(() => {});
        return r;
    }));
    document.getElementById('frSearchForm')?.addEventListener('submit', (e) => {
        e.preventDefault();
        hub.searchQuery = document.getElementById('frSearchInput').value.trim();
        withActionLock(async () => {
            try { hub.search = await GameApi.searchFriends(hub.searchQuery); renderFriends(); }
            catch (err) { showToast(err.message, true); }
        });
    });
}

function updateFriendBadge() {
    const f = hub.friends;
    const dot = document.getElementById('badgeFriends');
    if (dot && f) dot.style.display = (f.incoming.length > 0 || f.giftsWaiting > 0) ? '' : 'none';
}

// ---------------------------------------------------------------- Thẻ người chơi khác
async function openPlayerCard(playerId) {
    if (!playerId) return;
    try {
        const c = await GameApi.getPlayerCard(playerId);
        const isMe = c.id === state.data?.profile?.id;
        const isFriend = (hub.friends?.friends || []).some(x => x.playerId === c.id);
        const el = popup('hvPlayerCardModal', 'Thông tin', 'người chơi', `
            <div class="hv-pf-cover"></div>
            <div class="hv-pf-grid">
                <div><span>LV</span><b>${c.level}</b></div>
                <div><span>Guild</span><b>${escapeHtml(c.guildName)}</b></div>
                <div><span>ID</span><b>${c.id}</b></div>
                <div><span>Tôn hiệu</span><b>${escapeHtml(c.titleName)}</b></div>
            </div>
            <div class="hv-pf-name">${escapeHtml(c.username)} <small>VIP ${c.vipLevel}</small></div>
            <div class="hv-upg-sec-head">Hiển thị Anh Hùng</div>
            <div class="hv-pf-heroes">${c.showcase.map(h => `
                <div class="hv-pf-hero" title="${escapeHtml(h.name)}">${avatarHtml(h.assetKey, h.name)}<small>Lv${h.level} • ${h.stars}★</small></div>`).join('')}</div>`,
            isMe ? '' : (isFriend
                ? `<button type="button" class="hv-upg-btn blue" id="pcRemove">Xóa bạn</button>`
                : `<button type="button" class="hv-upg-btn yellow" id="pcAdd">➕ Kết bạn</button>`));
        el.querySelector('#pcAdd')?.addEventListener('click', () => withActionLock(async () => {
            try { hub.friends = await GameApi.friendRequest(c.id); updateFriendBadge(); showToast('Đã gửi lời mời kết bạn!'); closePopup('hvPlayerCardModal'); }
            catch (e) { showToast(e.message, true); }
        }));
        el.querySelector('#pcRemove')?.addEventListener('click', () => withActionLock(async () => {
            try {
                hub.friends = await GameApi.friendRemove(c.id);
                showToast(`Đã xóa ${c.username} khỏi danh sách bạn.`);
                closePopup('hvPlayerCardModal');
                if (document.getElementById('hvFriendsModal')?.style.display === 'flex') renderFriends();
            } catch (e) { showToast(e.message, true); }
        }));
    } catch (e) { showToast(e.message, true); }
}

// ---------------------------------------------------------------- Chat
function fmtTime(ms) {
    const d = new Date(ms);
    return `${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`;
}

function mergeMessages(channel, incoming) {
    const list = hub.chat[channel];
    const lastId = list.length ? list[list.length - 1].id : 0;
    for (const m of incoming || []) if (m.id > lastId) list.push(m);
    if (list.length > 120) list.splice(0, list.length - 120);
}

function lastIdOf(channel) {
    const list = hub.chat[channel];
    return list.length ? list[list.length - 1].id : 0;
}

async function pullChat(channel) {
    const feed = await GameApi.getChat(channel, lastIdOf(channel));
    hub.chatGuild = { available: feed.guildAvailable, name: feed.guildName };
    if (channel === 'GUILD' && !feed.guildAvailable) hub.chat.GUILD = [];
    mergeMessages(channel, feed.messages);
    return feed;
}

function messageHtml(m) {
    return `<div class="hv-chat-msg${m.mine ? ' mine' : ''}">
        <div class="hv-chat-meta"><button type="button" data-card="${m.senderId}">${escapeHtml(m.senderName)}</button><i class="hv-fr-id">ID ${m.senderId}</i>
            <span>Lv.${m.senderLevel}${m.senderTitle ? ` · ${escapeHtml(m.senderTitle)}` : ''}</span><time>${fmtTime(m.epochMillis)}</time></div>
        <div class="hv-chat-bubble">${escapeHtml(m.content)}</div>
    </div>`;
}

function renderChatList(scrollToEnd = true) {
    const box = document.getElementById('hvChatList');
    if (!box) return;
    const ch = hub.chatChannel;
    const nearBottom = box.scrollHeight - box.scrollTop - box.clientHeight < 60;
    if (ch === 'GUILD' && !hub.chatGuild.available) {
        box.innerHTML = '<div class="hv-fr-empty">Bạn chưa vào Bang hội. Vào Bang Hội để trò chuyện cùng thành viên.</div>';
    } else {
        const list = hub.chat[ch];
        box.innerHTML = list.length ? list.map(messageHtml).join('') : '<div class="hv-fr-empty">Chưa có tin nhắn nào. Hãy là người mở lời!</div>';
    }
    box.querySelectorAll('[data-card]').forEach(b => b.onclick = () => openPlayerCard(Number(b.dataset.card)));
    if (scrollToEnd || nearBottom) box.scrollTop = box.scrollHeight;
    const input = document.getElementById('hvChatInput');
    const send = document.getElementById('hvChatSend');
    const off = ch === 'GUILD' && !hub.chatGuild.available;
    if (input) input.disabled = off;
    if (send) send.disabled = off;
}

async function openChat(channel) {
    if (channel) hub.chatChannel = channel;
    const el = popup('hvChatModal', 'Trò', 'chuyện', `
        <div class="hv-fr-tabs" id="hvChatTabs">
            <button type="button" data-chtab="WORLD">🌍 Thế giới</button>
            <button type="button" data-chtab="GUILD">🏰 Bang hội</button>
        </div>
        <div class="hv-chat-list" id="hvChatList"><div class="hv-fr-empty">Đang tải…</div></div>
        <form class="hv-chat-form" id="hvChatForm">
            <input type="text" id="hvChatInput" maxlength="120" placeholder="Nhập tin nhắn (tối đa 120 ký tự)" autocomplete="off">
            <button type="submit" class="hv-upg-btn yellow" id="hvChatSend">Gửi</button>
        </form>`, '', 'hv-chat-shell');
    const syncTabs = () => el.querySelectorAll('[data-chtab]').forEach(b => b.classList.toggle('on', b.dataset.chtab === hub.chatChannel));
    syncTabs();
    el.querySelectorAll('[data-chtab]').forEach(b => b.onclick = async () => {
        hub.chatChannel = b.dataset.chtab;
        syncTabs();
        try { await pullChat(hub.chatChannel); } catch (e) { showToast(e.message, true); }
        renderChatList(true);
    });
    document.getElementById('hvChatForm').addEventListener('submit', (e) => {
        e.preventDefault();
        const input = document.getElementById('hvChatInput');
        const text = input.value.trim();
        if (!text) return;
        const ch = hub.chatChannel;
        withActionLock(async () => {
            try {
                const feed = await GameApi.sendChat(ch, text, lastIdOf(ch));
                mergeMessages(ch, feed.messages);
                input.value = '';
                renderChatList(true);
                if (ch === 'WORLD') renderStrip();
            } catch (err) { showToast(err.message, true); }
        });
    });
    try { await pullChat(hub.chatChannel); } catch (e) { showToast(e.message, true); }
    renderChatList(true);
    stopChatPolling();
    hub.chatTimer = setInterval(async () => {
        if (document.getElementById('hvChatModal')?.style.display !== 'flex') { stopChatPolling(); return; }
        if (document.hidden) return;
        try {
            const before = lastIdOf(hub.chatChannel);
            await pullChat(hub.chatChannel);
            if (lastIdOf(hub.chatChannel) !== before) renderChatList(false);
        } catch { /* bỏ qua */ }
    }, 4000);
}

function stopChatPolling() {
    if (hub.chatTimer) clearInterval(hub.chatTimer);
    hub.chatTimer = null;
}

// Dải chat nhỏ ở Thành Chính: hiện tin Thế giới mới nhất, chạm để mở khung chat.
function ensureStrip() {
    let strip = document.getElementById('hvChatStrip');
    if (strip) return strip;
    const host = document.querySelector('#tab-lobby .hv-city-lower');
    if (!host) return null;
    strip = document.createElement('button');
    strip.type = 'button';
    strip.id = 'hvChatStrip';
    strip.className = 'hv-chat-strip';
    strip.innerHTML = '<span class="ch">Thế giới</span><span class="txt">Chạm để trò chuyện cùng người chơi khác</span><span class="ico">💬</span>';
    strip.onclick = () => openChat('WORLD');
    host.insertBefore(strip, host.firstChild);
    return strip;
}

function renderStrip() {
    const strip = ensureStrip();
    if (!strip) return;
    const last = hub.chat.WORLD[hub.chat.WORLD.length - 1];
    if (last) strip.querySelector('.txt').innerHTML = `<b>${escapeHtml(last.senderName)}:</b> ${escapeHtml(last.content)}`;
}

async function pollStrip() {
    if (document.hidden || state.activeTab !== 'lobby') return;
    try { await pullChat('WORLD'); renderStrip(); } catch { /* bỏ qua */ }
}

// ---------------------------------------------------------------- Thành viên Bang hội
async function openGuildMembers() {
    try {
        const g = await GameApi.getGuildMembers();
        if (!g.inGuild) { showToast('Bạn chưa vào Bang hội nào.', true); return; }
        const el = popup('hvGuildMembersModal', 'Thành viên', escapeHtml(g.guildName), `
            ${g.npcGuild ? '<div class="hv-fr-tip">Bang hệ thống: chỉ hiện người chơi thật đã tham gia.</div>' : ''}
            <div class="hv-fr-list">${g.members.map(m => playerRow(m.player, `
                <span class="hv-gm-role r-${m.roleTitle === 'Hội Trưởng' ? 'lead' : m.roleTitle === 'Hội Phó' ? 'vice' : 'mem'}">${escapeHtml(m.roleTitle)}</span>
                <small class="hv-gm-contrib">🏅 ${fmtNum(m.contribution)}</small>`)).join('')}</div>`,
            '<button type="button" class="hv-upg-btn yellow" id="gmChat">💬 Chat bang</button>');
        el.querySelectorAll('[data-card]').forEach(b => b.onclick = () => openPlayerCard(Number(b.dataset.card)));
        el.querySelector('#gmChat')?.addEventListener('click', () => { closePopup('hvGuildMembersModal'); openChat('GUILD'); });
    } catch (e) { showToast(e.message, true); }
}

// ---------------------------------------------------------------- khởi tạo
async function refreshFriendBadge() {
    if (document.hidden) return;
    try { hub.friends = await GameApi.getFriends(); updateFriendBadge(); } catch { /* bỏ qua */ }
}

function initSocialHub() {
    document.getElementById('btnOpenFriends')?.addEventListener('click', () => openFriendsPopup());
    document.getElementById('btnOpenChat')?.addEventListener('click', () => openChat('WORLD'));
    ensureStrip();
    pollStrip();
    refreshFriendBadge();
    if (!hub.stripTimer) hub.stripTimer = setInterval(pollStrip, 15000);
    if (!hub.badgeTimer) hub.badgeTimer = setInterval(refreshFriendBadge, 60000);
}

export { initSocialHub, openFriendsPopup, openChat, openPlayerCard, openGuildMembers };
