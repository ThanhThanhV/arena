// Classic — Trò chuyện Thế giới / Bang hội / Chat riêng / Hệ thống chuẩn CSB gốc (UIChat.json + /api/chat).
import { openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { act, addDot, css, rowClone } from '../core/mode-ui.js';
import { crossServerSoon, showToast, state } from '../core/state.js';
import { openPlayerDetail } from './player-detail.js';
import { runSparWithPlayer } from './friends.js';
import { openVideoStatsById, playVideoReplayById } from './video.js';

const ICON_HEAD = '/classic-game/res/icon/HeroHead/herohead_';

let activeUi = null;
let pollTimer = null;
let activeChannel = 'WORLD'; // WORLD | GUILD | PRIVATE | SYSTEM
let feedCache = { WORLD: [], GUILD: [], PRIVATE: [] };
let lastIds = { WORLD: 0, GUILD: 0 };
let inbox = { peers: [], unread: 0 };
let peer = null; // người đang trò chuyện riêng
let peerNote = '';
let hasGuild = false;
let guildName = '';
let sending = false;

export function closeChat() {
    if (pollTimer) {
        clearInterval(pollTimer);
        pollTimer = null;
    }
    if (activeUi) {
        const ui = activeUi;
        activeUi = null;
        ui.close();
    }
}

function fmtClock(epochMs) {
    if (!epochMs) return '';
    const d = new Date(Number(epochMs));
    const pad = (n) => String(n).padStart(2, '0');
    return `${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

function systemNotices() {
    const p = state.data?.profile || {};
    const uname = p.username || 'Học viên';
    const lv = p.playerLevel || 1;
    const vip = p.vipLevel || 0;
    const now = Date.now();
    return [
        { id: -1, tag: 'Hệ thống', text: `Chào mừng ${uname} (Lv.${lv} • VIP ${vip}) đến với Học Viện Bá Vương!`, ts: now },
        { id: -2, tag: 'Gợi ý', text: 'Bấm vào tên người chơi ở kênh Thế giới hoặc Bang hội để xem Hồ sơ & So tài trực tiếp.', ts: now },
        { id: -3, tag: 'Thám Hiểm', text: 'Hoàn thành nhiệm vụ Phái Cử (Thám Hiểm) mỗi ngày để nhận Ấn Ký, Mảnh Anh Hùng và Kim Cương.', ts: now },
        { id: -4, tag: 'Quy tắc', text: 'Tin nhắn tối đa 120 ký tự, giãn cách 3 giây/tin để giữ kênh trò chuyện văn minh.', ts: now },
    ];
}

function renderChatList(ui) {
    const listMap = {
        WORLD: ui.el('ListView_world'),
        GUILD: ui.el('ListView_sociaty'),
        PRIVATE: ui.el('ListView_private'),
        SYSTEM: ui.el('ListView_system'),
    };
    ui.show('Panel_private', activeChannel === 'PRIVATE');
    if (activeChannel === 'PRIVATE') drawPeers(ui);
    Object.entries(listMap).forEach(([ch, el]) => {
        if (el) ui.show(el, ch === activeChannel);
    });

    const activeList = listMap[activeChannel];
    if (!activeList) return;
    activeList.innerHTML = '';
    activeList.style.left = '38px';
    activeList.style.bottom = '322px';
    activeList.style.width = '644px';
    activeList.style.height = activeChannel === 'PRIVATE' ? '496px' : '650px';
    activeList.style.flexDirection = 'column';
    activeList.style.flexWrap = 'nowrap';
    activeList.style.gap = '10px';
    activeList.style.padding = '8px 6px';

    // Cập nhật khung nhập liệu (Panel_input vs Image_can_not_say)
    const canSend = activeChannel === 'WORLD' || (activeChannel === 'GUILD' && hasGuild) || (activeChannel === 'PRIVATE' && peer && !peerNote);
    ui.show('Panel_input', canSend);
    ui.show('Image_can_not_say', !canSend);
    if (!canSend) {
        const msg = activeChannel === 'SYSTEM'
            ? 'Kênh Hệ thống chỉ nhận thông báo từ Học Viện'
            : activeChannel === 'PRIVATE' ? (peerNote || 'Chọn một người bạn để bắt đầu trò chuyện')
            : 'Bạn chưa gia nhập Bang hội nào — hãy vào Bang hội để trò chuyện';
        ui.text('Text_can_say', msg);
        const csEl = ui.el('Text_can_say');
        if (csEl) {
            csEl.style.left = '24px';
            csEl.style.width = '616px';
            csEl.style.justifyContent = 'center';
            csEl.style.fontSize = '19px';
        }
    }

    if (activeChannel === 'SYSTEM') {
        ui.hide('Image_no_list');
        for (const n of systemNotices()) {
            const row = document.createElement('div');
            row.className = 'hvu';
            row.style.cssText = 'position:relative;width:100%;padding:12px 14px;border-radius:12px;'
                + 'background:rgba(46,28,16,.78);border:1px solid rgba(255,211,107,.45);display:flex;flex-direction:column;gap:4px';
            row.innerHTML = `<div style="display:flex;align-items:center;gap:8px">`
                + `<span style="padding:2px 8px;border-radius:6px;background:#b94a1c;color:#fff7d6;font-size:14px;font-weight:700">${n.tag}</span>`
                + `<span style="font-size:14px;color:#d6bfa0">${fmtClock(n.ts)}</span>`
                + `</div>`
                + `<div style="font-size:19px;line-height:1.35;color:#fff6e5;white-space:pre-wrap;word-break:break-word">${n.text}</div>`;
            activeList.appendChild(row);
        }
        return;
    }

    const rows = feedCache[activeChannel] || [];
    ui.show('Image_no_list', rows.length === 0);
    if (rows.length === 0) {
        const emptyText = activeChannel === 'PRIVATE' ? (peer ? `Chưa có tin nhắn với ${peer.username}` : inbox.peers.length ? 'Chọn một người để xem tin nhắn' : 'Chưa có cuộc trò chuyện riêng nào')
            : activeChannel === 'GUILD' && !hasGuild
            ? 'Chưa gia nhập Bang hội'
            : (activeChannel === 'GUILD'
                ? `Bang ${guildName || ''} chưa có tin nhắn — hãy gửi lời chào đầu tiên!`
                : 'Chưa có tin nhắn nào — hãy gửi lời chào lên Kênh Thế giới!');
        ui.text('Text_no_list_des', emptyText);
        const noEl = ui.el('Text_no_list_des');
        if (noEl) {
            noEl.style.left = '24px';
            noEl.style.width = '546px';
            noEl.style.justifyContent = 'center';
            noEl.style.fontSize = '19px';
        }
        return;
    }

    for (const m of rows) {
        const isSelf = Boolean(m.mine ?? m.self);
        const row = document.createElement('div');
        row.className = 'hvu';
        row.style.cssText = `position:relative;width:100%;display:flex;flex-direction:${isSelf ? 'row-reverse' : 'row'};`
            + 'align-items:flex-start;gap:12px;padding:6px 4px;box-sizing:border-box';

        const avatar = document.createElement('div');
        avatar.className = isSelf ? '' : 'hvu-clickable';
        const titleHeadBg = isSelf
            ? (document.querySelector('#clTitle [data-n="Image_head"]')?.style.backgroundImage || '')
            : '';
        const senderAvatarBg = m.senderAvatar
            ? `url('/classic-game/res/icon/HeroHead/${m.senderAvatar.startsWith('herohead_') ? m.senderAvatar : ('herohead_' + m.senderAvatar)}.png')`
            : '';
        const fallbackAvatarBg = `url('${uiTex('common_239.png')}')`;
        avatar.style.cssText = 'position:relative;width:54px;height:54px;border-radius:50%;flex:0 0 54px;overflow:hidden;margin-top:2px;'
            + `border:2px solid ${isSelf ? '#6be8ff' : '#ffd36b'};background-color:#20162d;`
            + `background-image:${senderAvatarBg || titleHeadBg || fallbackAvatarBg};background-size:cover;background-position:center;pointer-events:auto`;

        const body = document.createElement('div');
        body.style.cssText = `position:relative;flex:1;min-width:0;max-width:520px;display:flex;flex-direction:column;align-items:${isSelf ? 'flex-end' : 'flex-start'};gap:4px`;

        const meta = document.createElement('div');
        meta.style.cssText = `display:flex;align-items:center;gap:6px;flex-wrap:wrap;justify-content:${isSelf ? 'flex-end' : 'flex-start'}`;

        const nameSpan = document.createElement('span');
        nameSpan.textContent = m.senderName || 'Học viên';
        nameSpan.style.cssText = `font-size:17px;font-weight:800;color:${isSelf ? '#0b5a78' : '#5e2c06'};cursor:${isSelf ? 'default' : 'pointer'};pointer-events:auto`;
        const lvBadge = document.createElement('span');
        lvBadge.textContent = `Lv.${m.senderLevel || 1}`;
        lvBadge.style.cssText = 'padding:1px 6px;border-radius:6px;background:rgba(0,0,0,.45);color:#f3dfc1;font-size:13px;font-weight:700';
        const timeSpan = document.createElement('span');
        timeSpan.textContent = fmtClock(m.epochMillis ?? m.createdAt);
        timeSpan.style.cssText = 'font-size:13px;color:#c7b296';

        meta.appendChild(nameSpan);
        meta.appendChild(lvBadge);
        if (m.senderTitle) {
            const titleBadge = document.createElement('span');
            titleBadge.textContent = m.senderTitle;
            titleBadge.style.cssText = 'padding:1px 6px;border-radius:6px;background:rgba(166,74,21,.75);color:#fff2c6;font-size:13px;font-weight:700';
            meta.appendChild(titleBadge);
        }
        meta.appendChild(timeSpan);

        const bubble = document.createElement('div');
        const rawText = String(m.content || '');
        const replayMatch = rawText.match(/^\[REPLAY:(\d+)\]\s*(.*)$/i);
        bubble.style.cssText = `padding:10px 14px;border-radius:14px;font-size:19px;line-height:1.32;`
            + `white-space:pre-wrap;word-break:break-word;max-width:100%;`
            + (isSelf
                ? 'background:rgba(28,104,138,.9);border:1px solid #72dbff;color:#fff'
                : 'background:rgba(58,36,20,.88);border:1px solid #d5a662;color:#fff8ea');
        if (replayMatch) {
            const vid = Number(replayMatch[1]);
            const desc = replayMatch[2] || `Bản phát lại #${vid}`;
            const titleEl = document.createElement('div');
            titleEl.style.cssText = 'font-weight:800;color:#ffe680;margin-bottom:6px';
            titleEl.textContent = `Chia sẻ chiến báo • ${desc}`;
            const actions = document.createElement('div');
            actions.style.cssText = 'display:flex;gap:8px;flex-wrap:wrap;pointer-events:auto';
            const btnPlay = document.createElement('button');
            btnPlay.type = 'button';
            btnPlay.textContent = 'Xem lại';
            btnPlay.style.cssText = `height:36px;padding:0 14px;border:0;border-radius:8px;cursor:pointer;color:#fff6d6;font:800 16px HVBV-UTM,sans-serif;text-shadow:0 1px 2px #000;`
                + `background:url('${uiTex('common_124.png')}') center/100% 100% no-repeat`;
            btnPlay.onclick = (ev) => { ev.stopPropagation(); playVideoReplayById(vid); };
            const btnStats = document.createElement('button');
            btnStats.type = 'button';
            btnStats.textContent = 'Số liệu';
            btnStats.style.cssText = `height:36px;padding:0 14px;border:0;border-radius:8px;cursor:pointer;color:#fff6d6;font:800 16px HVBV-UTM,sans-serif;text-shadow:0 1px 2px #000;`
                + `background:url('${uiTex('common_9.png')}') center/100% 100% no-repeat`;
            btnStats.onclick = (ev) => { ev.stopPropagation(); openVideoStatsById(vid); };
            actions.append(btnPlay, btnStats);
            bubble.append(titleEl, actions);
        } else {
            bubble.textContent = rawText;
        }

        if (!isSelf && m.senderId) {
            const openSender = (ev) => {
                ev.stopPropagation();
                openPlayerDetail({
                    playerId: m.senderId,
                    onSpar: (card) => runSparWithPlayer(card || m.senderId, m.senderName),
                });
            };
            avatar.onclick = openSender;
            nameSpan.onclick = openSender;
            nameSpan.title = 'Xem hồ sơ & So tài';
        }

        body.appendChild(meta);
        body.appendChild(bubble);
        row.appendChild(avatar);
        row.appendChild(body);
        activeList.appendChild(row);
    }

    activeList.scrollTop = activeList.scrollHeight;
}

async function fetchPrivate() {
    if (peer) {
        const thread = await GameApi.getPrivateChat(peer.playerId);
        applyThread(thread);
    } else feedCache.PRIVATE = [];
    inbox = await GameApi.getPrivateInbox();
    if (!inbox.open) peerNote = inbox.note;
    window.dispatchEvent(new CustomEvent('hvbv:chat-unread', { detail: inbox.unread }));
}

function applyThread(thread) {
    if (Number(thread.peer.playerId) !== Number(peer?.playerId)) return;
    peer = thread.peer;
    peerNote = thread.note || '';
    feedCache.PRIVATE = thread.messages || [];
}

/** ListView_private_list: hàng đầu người đã nhắn, ô cuối là nút chọn bạn. */
function drawPeers(ui) {
    const list = css(ui.el('ListView_private_list'), { display: 'flex', flexDirection: 'row', overflowX: 'auto', overflowY: 'hidden', gap: '4px' });
    const peers = [...inbox.peers];
    if (peer && !peers.some(p => p.playerId === peer.playerId)) peers.unshift({ ...peer, unread: 0 });
    list.replaceChildren(...peers.map((p) => {
        const row = rowClone(ui, 'Panel_chat_private_item');
        row.hide('Button_add_chat');
        row.show('Image_mask', p.playerId !== peer?.playerId);
        css(row.img('Image_head', `/classic-game/res/icon/HeroHead/${p.avatarKey}.png`) || row.el('Image_head'), { backgroundSize: 'cover' });
        row.text('Text_friend_lv', String(p.level));
        css(row.text('Text_chat_form', p.username), { whiteSpace: 'nowrap', justifyContent: 'center', fontSize: '16px' });
        addDot(row.root, p.unread > 0, 14, 4);
        row.root.title = p.last || p.username;
        row.click('Button_del', async () => {
            if (!await openComicConfirmModal({ title: 'Xóa trò chuyện', desc: `Xóa cuộc trò chuyện với ${p.username} ở phía bạn?` })) return;
            act(async () => {
                await GameApi.deletePrivateChat(p.playerId);
                if (peer?.playerId === p.playerId) { peer = null; peerNote = ''; }
                await fetchPrivate();
                renderChatList(ui);
            }, 'Không xóa được cuộc trò chuyện');
        });
        row.click(row.root, () => pickPeer(ui, p));
        return row.root;
    }), addPeerCell(ui));
}

function addPeerCell(ui) {
    const row = rowClone(ui, 'Panel_chat_private_item');
    ['Image_head', 'Text_friend_lv', 'Text_chat_form', 'Image_mask', 'Button_del'].forEach(n => row.hide(n));
    row.click('Button_add_chat', async () => (await import('./friends.js')).openFriends());
    return row.root;
}

function pickPeer(ui, p) {
    peer = p;
    peerNote = '';
    act(async () => { await fetchPrivate(); if (activeUi === ui) renderChatList(ui); }, 'Không mở được cuộc trò chuyện');
}

/** Mở thẳng cuộc trò chuyện với một người (UIChat:selectPrivatePlayer). */
export function openPrivateChat(target) {
    peer = { playerId: Number(target.playerId), username: target.username, level: target.level || 1, avatarKey: target.avatarKey || 'herohead_0' };
    peerNote = '';
    return openChat('PRIVATE');
}

async function fetchChannel(channel, incremental = false) {
    if (channel === 'SYSTEM') return;
    if (channel === 'PRIVATE') { await fetchPrivate(); return; }
    const afterId = incremental ? (lastIds[channel] || 0) : 0;
    const feed = await GameApi.getChat(channel, afterId);
    hasGuild = Boolean(feed?.guildAvailable ?? feed?.hasGuild);
    guildName = feed?.guildName || '';
    const incoming = Array.isArray(feed?.messages) ? feed.messages : [];
    if (!incremental) {
        feedCache[channel] = incoming;
    } else if (incoming.length) {
        const seen = new Set(feedCache[channel].map(m => m.id));
        for (const msg of incoming) {
            if (!seen.has(msg.id)) feedCache[channel].push(msg);
        }
        if (feedCache[channel].length > 80) {
            feedCache[channel] = feedCache[channel].slice(-80);
        }
    }
    const list = feedCache[channel];
    if (list.length) {
        lastIds[channel] = Math.max(...list.map(m => Number(m.id || 0)));
    }
}

export async function openChat(initialChannel = 'WORLD') {
    closeChat();
    activeChannel = ['WORLD', 'GUILD', 'PRIVATE', 'SYSTEM'].includes(initialChannel) ? initialChannel : 'WORLD';

    const ui = await openHvbvScreen('UIChat', { touchClose: false });
    activeUi = ui;

    const action = ui.el('Panel_aciton');
    if (action) {
        action.style.left = '0px';
        action.style.bottom = '0px';
    }
    const chatTitle = document.createElement('div');
    chatTitle.className = 'hvu hvu-text';
    chatTitle.style.cssText = 'left:160px;bottom:1092px;width:400px;height:40px;justify-content:center;align-items:center;'
        + 'font:900 22px HVBV-UTM,sans-serif;color:#5b2c06;text-shadow:0 1px 0 rgba(255,255,255,.75);pointer-events:none;z-index:12';
    chatTitle.textContent = 'TRÒ CHUYỆN HỌC VIỆN';
    ui.root.appendChild(chatTitle);

    // Ẩn các node template & kênh chưa mở (liên server / khu vực / emoji)
    [
        'Panel_chat_info', 'Panel_chat_info_self', 'Panel_share_info', 'Panel_share_info_self',
        'Panel_guild_log', 'Panel_chat_private_item', 'Panel_system_info', 'Panel_guild_pack',
        'Panel_item', 'Panel_face_img', 'Panel_private', 'Panel_cut',
        'Button_province',
        'ListView_crossing', 'ListView_province', 'Image_no_list', 'Image_can_not_say',
    ].forEach(n => ui.hide(n));

    const doClose = () => {
        closeChat();
        document.dispatchEvent(new CustomEvent('classic:all-overlays-closed'));
    };
    ui.click('Button_back', doClose);
    const touch = ui.el('Panel_touth');
    if (touch) touch.onclick = (ev) => { if (ev.target === touch) doClose(); };

    const tabs = [
        { btn: 'Button_crossing', label: 'Liên SV' },
        { btn: 'Button_world', ch: 'WORLD', label: 'Thế giới' },
        { btn: 'Button_sociaty', ch: 'GUILD', label: 'Bang hội' },
        { btn: 'Button_private', ch: 'PRIVATE', label: 'Chat riêng' },
        { btn: 'Button_system', ch: 'SYSTEM', label: 'Hệ thống' },
    ].map((t, i) => ({ ...t, left: 42 + i * 128 }));

    const syncTabs = () => {
        for (const t of tabs) {
            const b = ui.el(t.btn);
            if (!b) continue;
            const active = t.ch === activeChannel;
            b.style.left = `${t.left}px`;
            b.style.bottom = '1020px';
            b.style.width = '124px';
            b.style.height = '62px';
            b.style.filter = !t.ch ? 'grayscale(1) brightness(.7)' : active ? 'brightness(1.18) drop-shadow(0 0 8px rgba(255,215,96,.8))' : 'brightness(.82)';
            const lk = b.querySelector('[data-n="Image_lock"]');
            if (lk) lk.classList.add('hvu-hide');
            const tx = b.querySelector('[data-n="Text_btn"]');
            if (tx) {
                tx.textContent = t.label;
                tx.style.left = '0px';
                tx.style.bottom = '0px';
                tx.style.width = '124px';
                tx.style.height = '62px';
                tx.style.justifyContent = 'center';
                tx.style.alignItems = 'center';
                tx.style.fontSize = '20px';
                tx.style.whiteSpace = 'nowrap';
                tx.style.fontWeight = '700';
                tx.style.color = active ? '#ffe873' : '#e6d8c3';
                tx.style.textShadow = '0 1px 3px rgba(0,0,0,.85)';
            }
        }
    };

    for (const t of tabs) {
        ui.click(t.btn, async () => {
            if (!t.ch) { crossServerSoon('Kênh trò chuyện'); return; }
            if (activeChannel === t.ch) return;
            activeChannel = t.ch;
            syncTabs();
            try {
                await fetchChannel(activeChannel, false);
            } catch (e) {
                showToast('Không tải được kênh trò chuyện: ' + e.message, true);
            }
            if (activeUi === ui) renderChatList(ui);
        });
    }
    syncTabs();

    // Khung nhập liệu thật trong TextField_content
    const inputHost = ui.el('TextField_content');
    const inputEl = document.createElement('input');
    inputEl.type = 'text';
    inputEl.maxLength = 120;
    inputEl.placeholder = 'Nhập tin nhắn (tối đa 120 ký tự)...';
    inputEl.dataset.n = 'Chat_input';
    inputEl.style.cssText = 'width:100%;height:100%;box-sizing:border-box;border:none;outline:none;background:transparent;'
        + "color:#2a190a;font:700 20px/1.2 'HVBV-UTM',system-ui,sans-serif;padding:0 12px;pointer-events:auto";

    if (inputHost) {
        inputHost.innerHTML = '';
        inputHost.style.left = '44px';
        inputHost.style.bottom = '24px';
        inputHost.style.width = '396px';
        inputHost.style.height = '48px';
        inputHost.style.pointerEvents = 'auto';
        inputHost.appendChild(inputEl);
    }
    const bg241 = ui.el('Image_241');
    if (bg241) {
        bg241.style.left = '36px';
        bg241.style.width = '412px';
    }
    const lookBtn = ui.el('Button_look');
    if (lookBtn) {
        lookBtn.style.left = '454px';
        lookBtn.style.bottom = '18px';
        lookBtn.style.zIndex = '15';
    }

    ui.text('Text_send_chat', 'Gửi');
    const sendTxt = ui.el('Text_send_chat');
    if (sendTxt) {
        sendTxt.style.left = '0px';
        sendTxt.style.width = '162px';
        sendTxt.style.justifyContent = 'center';
        sendTxt.style.fontSize = '24px';
        sendTxt.style.textShadow = '0 2px 3px rgba(0,0,0,.6)';
    }

    const doSend = async () => {
        if (sending || activeChannel === 'SYSTEM') return;
        const text = (inputEl.value || '').trim();
        if (!text) {
            showToast('Hãy nhập nội dung tin nhắn.', true);
            return;
        }
        sending = true;
        try {
            if (activeChannel === 'PRIVATE') {
                if (!peer) return;
                applyThread(await GameApi.sendPrivateChat(peer.playerId, text));
                inputEl.value = '';
                inbox = await GameApi.getPrivateInbox();
                if (activeUi === ui) renderChatList(ui);
                return;
            }
            const feed = await GameApi.sendChat(activeChannel, text, 0);
            inputEl.value = '';
            hasGuild = Boolean(feed?.guildAvailable ?? feed?.hasGuild);
            guildName = feed?.guildName || '';
            feedCache[activeChannel] = Array.isArray(feed?.messages) ? feed.messages : [];
            if (feedCache[activeChannel].length) {
                lastIds[activeChannel] = Math.max(...feedCache[activeChannel].map(m => Number(m.id || 0)));
            }
            if (activeChannel === 'WORLD') {
                window.dispatchEvent(new Event('hvbv:refresh-mission-dot'));
                window.dispatchEvent(new Event('hvbv:refresh-activity-dot'));
            }
            if (activeUi === ui) renderChatList(ui);
        } catch (e) {
            showToast(e.message || 'Không gửi được tin nhắn.', true);
        } finally {
            sending = false;
        }
    };

    ui.click('Button_send_chat', doSend);
    // Nút biểu cảm / câu chào nhanh (Button_look)
    const quickBar = document.createElement('div');
    quickBar.className = 'hvu hvu-hide';
    quickBar.dataset.n = 'Panel_quick_phrases';
    quickBar.style.cssText = 'left:38px;bottom:294px;width:644px;padding:8px 10px;border-radius:12px;'
        + 'background:rgba(46,28,16,.95);border:2px solid #ffd36b;display:flex;flex-wrap:wrap;gap:8px;z-index:25;pointer-events:auto';
    ['Xin chào mọi người!', 'Kết bạn tặng quà nhé!', 'Giao lưu so tài nào!', 'Chiêu mộ thành viên Bang!', 'Chúc cả nhà triệu hồi nổ vàng!'].forEach(phrase => {
        const chip = document.createElement('button');
        chip.type = 'button';
        chip.textContent = phrase;
        chip.style.cssText = 'padding:6px 12px;border-radius:8px;border:1px solid #d97706;background:#f7efe0;color:#4a280a;font:700 15px HVBV-UTM,sans-serif;cursor:pointer';
        chip.onclick = (ev) => {
            ev.stopPropagation();
            inputEl.value = phrase;
            quickBar.classList.add('hvu-hide');
            inputEl.focus();
        };
        quickBar.appendChild(chip);
    });
    ui.root.appendChild(quickBar);
    ui.click('Button_look', () => {
        if (activeChannel === 'SYSTEM') return;
        quickBar.classList.toggle('hvu-hide');
    });
    inputEl.addEventListener('keydown', (ev) => {
        if (ev.key === 'Enter') {
            ev.preventDefault();
            doSend();
        }
    });

    // Tải lần đầu
    try {
        await fetchChannel(activeChannel, false);
    } catch (e) {
        showToast('Không tải được lịch sử trò chuyện: ' + e.message, true);
    }
    if (activeUi === ui) renderChatList(ui);

    // Polling tin mới mỗi 4 giây khi đang mở
    pollTimer = setInterval(async () => {
        if (activeUi !== ui || activeChannel === 'SYSTEM') return;
        try {
            const mark = () => `${feedCache[activeChannel]?.length}|${feedCache[activeChannel]?.at(-1)?.id}|${activeChannel === 'PRIVATE' ? inbox.unread + inbox.peers.length : ''}`;
            const before = mark();
            await fetchChannel(activeChannel, true);
            if (activeUi === ui && mark() !== before) {
                renderChatList(ui);
            }
        } catch { /* bỏ qua lỗi mạng tạm thời */ }
    }, 4000);
}
