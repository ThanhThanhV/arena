// Classic — Trò chuyện Thế giới / Bang hội / Chat riêng / Hệ thống chuẩn CSB gốc (UIChat.json + /api/chat).
import { openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { act, addDot, column, css, rowClone } from '../core/mode-ui.js';
import { markChatRead, paintUnread, setPrivateUnread, unreadOf } from './chat-bubble.js';
import { crossServerSoon, showToast, state } from '../core/state.js';
import { openPlayerDetail } from './player-detail.js';
import { runSparWithPlayer } from './friends.js';
import { paintHead } from './rank.js';
import { openVideoStatsById, playVideoReplayById } from './video.js';

const FACE_DIR = '/classic-game/res/icon/UIChat/chat_img_';
const FACE_COUNT = 24;
const FACE_RE = /#0?([1-9]|1\d|2[0-4])#/; // cả tin thành một biểu cảm (UIChat:createChatInfo)
const COOLDOWN_SECONDS = 3; // ChatService.COOLDOWN_SECONDS
const EMPTY_TEXT = 'Chưa có người trò chuyện'; // TAB_Describe[313]
const CLOSED_TEXT = 'Kênh này không thể trò chuyện'; // TAB_Describe[328]

let activeUi = null;
let pollTimer = null;
let activeChannel = 'WORLD'; // WORLD | GUILD | PRIVATE | SYSTEM
let feedCache = { WORLD: [], GUILD: [], PRIVATE: [] };
let lastIds = { WORLD: 0, GUILD: 0 };
let inbox = { peers: [], unread: 0 };
let peer = null; // người đang trò chuyện riêng
let peerNote = '';
let hasGuild = false;
let sending = false;
let sentAt = 0;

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

/** "[MM-dd HH:mm]" như UIChat:createChatInfo. */
function fmtClock(epochMs) {
    const d = new Date(Number(epochMs) || Date.now());
    const pad = (n) => String(n).padStart(2, '0');
    return `[${pad(d.getMonth() + 1)}-${pad(d.getDate())} ${pad(d.getHours())}:${pad(d.getMinutes())}]`;
}

function systemNotices() {
    const p = state.data?.profile || {};
    const uname = p.username || 'Học viên';
    const lv = p.playerLevel || 1;
    const vip = p.vipLevel || 0;
    const now = Date.now();
    return [
        { id: -1, tag: 'Hệ thống', text: `Chào mừng ${uname} (Lv.${lv} • VIP ${vip}) đến với Học Viện Bá Vương!`, ts: now },
        { id: -2, tag: 'Gợi ý', text: 'Bấm vào ảnh đại diện ở kênh Thế giới hoặc Guild để xem Hồ sơ & So tài trực tiếp.', ts: now },
        { id: -3, tag: 'Thám Hiểm', text: 'Hoàn thành nhiệm vụ Phái Cử (Thám Hiểm) mỗi ngày để nhận Ấn Ký, Mảnh Anh Hùng và Kim Cương.', ts: now },
        { id: -4, tag: 'Quy tắc', text: 'Tin nhắn tối đa 120 ký tự, giãn cách 3 giây/tin để giữ kênh trò chuyện văn minh.', ts: now },
    ];
}

const LISTS = { WORLD: 'ListView_world', GUILD: 'ListView_sociaty', PRIVATE: 'ListView_private', SYSTEM: 'ListView_system' };

/** Hàng mẫu cao theo chữ: khung chữ và nền nở xuống dưới, đầu tướng và tên giữ ở mép trên. */
function stretch(row, bg, extra) {
    if (extra <= 0) return;
    row.style.height = `${parseFloat(row.style.height) + extra}px`;
    [...row.children].forEach((e) => { if (e !== bg) e.style.bottom = `${parseFloat(e.style.bottom) + extra}px`; });
}

function chatRow(ui, list, m) {
    const mine = Boolean(m.mine);
    const row = rowClone(ui, mine ? 'Panel_chat_info_self' : 'Panel_chat_info');
    ['Image_sex', 'Image_family_pos', 'Text_family_pos', 'BitmapFontLabel_vip'].forEach(n => row.hide(n));
    paintHead(row.el('Image_head'), { avatarKey: m.senderAvatar, avatarFrameIcon: m.senderFrame });
    row.text('Text_chat_info_name', m.senderName || 'Học viên');
    row.text('Text_chat_info_time', fmtClock(m.epochMillis));
    if (!mine && m.senderId) {
        row.click('Image_head', () => openPlayerDetail({
            playerId: m.senderId,
            onSpar: (card) => runSparWithPlayer(card || m.senderId, m.senderName),
        }));
    }
    const bg = row.el('Image_bg');
    const text = row.el('Text_chat_info_content');
    const content = String(m.content || '');
    const face = content.match(FACE_RE);
    const replay = content.match(/^\[REPLAY:(\d+)\]\s*(.*)$/i);
    text.replaceChildren();
    css(text, { display: 'block', width: 'max-content', maxWidth: '346px', height: 'auto', whiteSpace: 'pre-wrap', wordBreak: 'break-word', textAlign: 'left', lineHeight: '25px' });
    if (face) {
        css(text, { width: '64px', height: '64px', background: `url('${FACE_DIR}${face[1]}.png') center/contain no-repeat` });
    } else if (replay) {
        text.append(`Chia sẻ chiến báo • ${replay[2] || `Bản phát lại #${replay[1]}`}\n`);
        [['Xem lại', () => playVideoReplayById(Number(replay[1]))], ['Số liệu', () => openVideoStatsById(Number(replay[1]))]].forEach(([label, fn], i) => {
            const link = document.createElement('span');
            link.textContent = label;
            link.style.cssText = `color:#1fa84e;text-decoration:underline;cursor:pointer;pointer-events:auto;margin-left:${i ? 22 : 0}px`;
            link.onclick = (ev) => { ev.stopPropagation(); fn(); };
            text.appendChild(link);
        });
    } else text.textContent = content;
    list.appendChild(row.root);

    // Nền ôm chữ, dư 10 điểm mỗi phía; mép trên của nền đứng yên
    const w = text.offsetWidth;
    const h = text.offsetHeight;
    const top = parseFloat(bg.style.bottom) + parseFloat(bg.style.height);
    const extra = h + 20 - parseFloat(bg.style.height);
    const right = parseFloat(bg.style.left) + parseFloat(bg.style.width);
    stretch(row.root, bg, extra);
    const bottom = top + Math.max(0, extra) - (h + 20);
    css(bg, { width: `${w + 20}px`, height: `${h + 20}px`, bottom: `${bottom}px`, ...(mine ? { left: `${right - w - 20}px` } : {}) });
    css(text, { left: `${parseFloat(bg.style.left) + 10}px`, bottom: `${bottom + 10}px` });
    if (face) row.hide('Image_bg');
    return row.root;
}

function systemRow(ui, list, n) {
    const row = rowClone(ui, 'Panel_system_info');
    const bg = row.el('Image_bg');
    const text = row.el('Text_chat_info_content');
    row.text('Text_system_info', n.tag);
    css(text, { display: 'block', width: '500px', height: 'auto', whiteSpace: 'pre-wrap', lineHeight: '25px', textAlign: 'left' });
    text.textContent = n.text;
    list.appendChild(row.root);
    const extra = text.offsetHeight - 25;
    stretch(row.root, bg, extra);
    css(bg, { width: '628px', height: `${58 + extra}px` });
    css(text, { bottom: `${64 + extra - 20 - text.offsetHeight}px` });
    css(row.el('Image_system_info'), { bottom: `${(64 + extra - 52) / 2}px` });
}

function renderChatList(ui) {
    ui.show('Panel_private', activeChannel === 'PRIVATE');
    if (activeChannel === 'PRIVATE') drawPeers(ui);
    Object.entries(LISTS).forEach(([ch, n]) => ui.show(n, ch === activeChannel));

    const canSend = activeChannel === 'WORLD' || (activeChannel === 'GUILD' && hasGuild) || (activeChannel === 'PRIVATE' && peer && !peerNote);
    ui.show('Panel_input', canSend);
    ui.show('Image_can_not_say', !canSend);
    if (!canSend) {
        ui.hide('Panel_images');
        ui.text('Text_can_say', activeChannel === 'PRIVATE' ? (peerNote || 'Chọn một người bạn để bắt đầu trò chuyện')
            : activeChannel === 'GUILD' ? 'Chưa gia nhập Guild' : CLOSED_TEXT); // 324, 328
    }

    const list = column(ui.el(LISTS[activeChannel]), []);
    list.style.gap = '6px';
    const rows = activeChannel === 'SYSTEM' ? systemNotices() : feedCache[activeChannel] || [];
    ui.show('Image_no_list', rows.length === 0);
    ui.text('Text_no_list_des', EMPTY_TEXT);
    rows.forEach(m => (activeChannel === 'SYSTEM' ? systemRow(ui, list, m) : chatRow(ui, list, m)));
    list.scrollTop = list.scrollHeight;
    if (activeChannel === 'WORLD' || activeChannel === 'GUILD') markChatRead(activeChannel, lastIds[activeChannel]);
}

async function fetchPrivate() {
    if (peer) {
        const thread = await GameApi.getPrivateChat(peer.playerId);
        applyThread(thread);
    } else feedCache.PRIVATE = [];
    inbox = await GameApi.getPrivateInbox();
    if (!inbox.open) peerNote = inbox.note;
    setPrivateUnread(inbox.unread);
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

/** Không chỉ định kênh thì mở kênh đầu tiên có tin chưa đọc (UIChat:onInit). */
export async function openChat(initialChannel = null) {
    closeChat();
    activeChannel = LISTS[initialChannel] ? initialChannel : ['WORLD', 'GUILD', 'PRIVATE'].find(ch => unreadOf(ch) > 0) || 'WORLD';

    const ui = await openHvbvScreen('UIChat', {
        touchClose: false, animate: false,
        onClose: () => {
            if (activeUi === ui) { activeUi = null; clearInterval(pollTimer); pollTimer = null; }
            window.dispatchEvent(new CustomEvent('hvbv:chat-toggle', { detail: false }));
        },
    });
    activeUi = ui;
    window.dispatchEvent(new CustomEvent('hvbv:chat-toggle', { detail: true }));
    const action = css(ui.el('Panel_aciton'), { left: '0px', bottom: '0px' });
    action.animate([{ transform: 'translateX(-540px)' }, { transform: 'none' }], { duration: 100, easing: 'ease-out' }); // windows_action

    // Hàng mẫu nằm ngoài khung và phần chưa có: chia sẻ vật phẩm, Lì Xì, kênh Cùng tỉnh
    ['Panel_chat_info', 'Panel_chat_info_self', 'Panel_share_info', 'Panel_share_info_self', 'Panel_guild_log', 'Panel_guild_pack',
        'Panel_chat_private_item', 'Panel_system_info', 'Panel_item', 'Panel_face_img', 'Panel_private', 'Panel_images',
        'Button_province', 'ListView_crossing', 'ListView_province', 'Image_no_list', 'Image_can_not_say',
        'ListView_item', 'ListView_equip', 'ListView_other', 'Button_item', 'Button_equip', 'Button_other',
    ].forEach(n => ui.hide(n));
    ui.all('Image_lock').forEach(e => ui.hide(e));

    const doClose = () => {
        closeChat();
        document.dispatchEvent(new CustomEvent('classic:all-overlays-closed'));
    };
    ui.click('Button_back', doClose);
    const touch = ui.el('Panel_touth');
    if (touch) {
        touch.style.pointerEvents = 'auto';
        touch.onclick = (ev) => { if (ev.target === touch) doClose(); };
    }

    const tabs = [
        { btn: 'Button_crossing' },
        { btn: 'Button_world', ch: 'WORLD' },
        { btn: 'Button_sociaty', ch: 'GUILD' },
        { btn: 'Button_private', ch: 'PRIVATE' },
        { btn: 'Button_system', ch: 'SYSTEM' },
    ];
    const syncTabs = () => tabs.forEach((t) => {
        const b = ui.el(t.btn);
        const on = t.ch === activeChannel;
        ui.img(b, uiTex(on ? 'common_103.png' : 'common_104.png'));
        b.querySelector('[data-n="Text_btn"]').style.color = on ? '#71310b' : '#f2e2b0';
        paintUnread(b, on ? 0 : unreadOf(t.ch));
    });
    const onUnread = () => { if (activeUi === ui) syncTabs(); else window.removeEventListener('hvbv:chat-unread', onUnread); };
    window.addEventListener('hvbv:chat-unread', onUnread);
    tabs.forEach(t => ui.click(t.btn, async () => {
        if (!t.ch) { crossServerSoon('Kênh trò chuyện'); return; }
        if (activeChannel === t.ch) return;
        activeChannel = t.ch;
        ui.hide('Panel_images');
        syncTabs();
        try {
            await fetchChannel(t.ch, false);
        } catch (e) {
            showToast('Không tải được kênh trò chuyện: ' + e.message, true);
        }
        if (activeUi === ui && activeChannel === t.ch) renderChatList(ui);
    }));
    syncTabs();

    const inputEl = document.createElement('input');
    inputEl.type = 'text';
    inputEl.maxLength = 120;
    inputEl.placeholder = 'Vui lòng nhập nội dung trò chuyện'; // TAB_Describe[323]
    inputEl.dataset.n = 'Chat_input';
    inputEl.style.cssText = 'width:100%;height:100%;box-sizing:border-box;border:none;outline:none;background:transparent;'
        + "color:#555756;font:22px/1.2 'HVBV-UTM',system-ui,sans-serif;padding:0 6px;pointer-events:auto";
    css(ui.el('TextField_content'), { pointerEvents: 'auto' }).replaceChildren(inputEl);

    // Nút Gửi đếm lùi thời gian chờ giữa hai tin (UIChat:update)
    let shown = null;
    const tick = () => {
        const left = Math.ceil((sentAt + COOLDOWN_SECONDS * 1000 - Date.now()) / 1000);
        const wait = left > 0 ? left : 0;
        if (wait === shown) return;
        shown = wait;
        ui.img('Button_send_chat', uiTex(wait ? 'common_11.png' : 'common_10.png'));
        ui.text('Text_send_chat', wait ? `${wait}s` : 'Gửi'); // 314
    };
    tick();
    const ticker = setInterval(() => { if (activeUi === ui) tick(); else clearInterval(ticker); }, 200);

    const doSend = async () => {
        if (sending || activeChannel === 'SYSTEM') return;
        const channel = activeChannel;
        const text = inputEl.value.trim();
        if (!text) { showToast('Vui lòng nhập nội dung trò chuyện', true); return; }
        if (Date.now() - sentAt < COOLDOWN_SECONDS * 1000) { showToast('Tốc độ trò chuyện quá nhanh', true); return; } // 325
        ui.hide('Panel_images');
        sending = true;
        try {
            if (channel === 'PRIVATE') {
                if (!peer) return;
                applyThread(await GameApi.sendPrivateChat(peer.playerId, text));
                sentAt = Date.now();
                inputEl.value = '';
                inbox = await GameApi.getPrivateInbox();
            } else {
                const feed = await GameApi.sendChat(channel, text, 0);
                sentAt = Date.now();
                inputEl.value = '';
                hasGuild = Boolean(feed?.guildAvailable);
                feedCache[channel] = feed?.messages || [];
                lastIds[channel] = Math.max(0, ...feedCache[channel].map(m => Number(m.id || 0)));
                if (channel === 'WORLD') {
                    window.dispatchEvent(new Event('hvbv:refresh-mission-dot'));
                    window.dispatchEvent(new Event('hvbv:refresh-activity-dot'));
                }
            }
            if (activeUi === ui && activeChannel === channel) renderChatList(ui);
        } catch (e) {
            showToast(e.message || 'Không gửi được tin nhắn.', true);
        } finally {
            sending = false;
        }
    };
    ui.click('Button_send_chat', doSend);
    inputEl.addEventListener('keydown', (ev) => { if (ev.key === 'Enter') { ev.preventDefault(); doSend(); } });

    // Bảng biểu cảm trượt lên từ dưới (Panel_images trong khung cắt Panel_cut)
    css(ui.el('Panel_cut'), { overflow: 'hidden', zIndex: '6' });
    const faces = css(ui.el('Panel_images'), { bottom: '14px', pointerEvents: 'auto' });
    ui.img('Button_face', uiTex('ui_chat_16.png'));
    ui.img(ui.el('Button_face').querySelector('[data-n="Image_btn"]'), uiTex('ui_chat_18.png'));
    ui.el('Button_face').querySelector('[data-n="Text_item"]').style.color = '#71310b';
    const slide = [{ transform: 'translateY(428px)' }, { transform: 'none' }];
    ui.click('Button_look', () => {
        if (!faces.classList.contains('hvu-hide')) return;
        ui.show(faces);
        faces.animate(slide, { duration: 200 });
    });
    ui.click('Button_retracted', () => faces.animate([...slide].reverse(), { duration: 200 }).finished.then(() => ui.hide(faces)).catch(() => {}));
    const grid = css(ui.el('ListView_face'), { display: 'flex', flexFlow: 'row wrap', alignContent: 'flex-start', overflowY: 'auto' });
    grid.replaceChildren(...Array.from({ length: FACE_COUNT }, (_, i) => {
        const cell = rowClone(ui, 'Panel_face_img');
        css(cell.root, { background: `url('${FACE_DIR}${i + 1}.png') center/64px 64px no-repeat`, width: '97px' });
        cell.click(cell.root, () => { inputEl.value = `#${String(i + 1).padStart(2, '0')}#`; });
        return cell.root;
    }));

    await document.fonts?.load("20px 'HVBV-UTM'").catch(() => {}); // đo chữ sau khi có phông, nếu không nền chữ sai cỡ
    try {
        await fetchChannel(activeChannel, false);
    } catch (e) {
        showToast('Không tải được lịch sử trò chuyện: ' + e.message, true);
    }
    if (activeUi === ui) renderChatList(ui);

    // Tin mới mỗi 4 giây khi đang mở
    pollTimer = setInterval(async () => {
        if (activeUi !== ui || activeChannel === 'SYSTEM') return;
        const channel = activeChannel;
        const mark = () => `${feedCache[channel]?.length}|${feedCache[channel]?.at(-1)?.id}|${channel === 'PRIVATE' ? inbox.unread + inbox.peers.length : ''}`;
        try {
            const before = mark();
            await fetchChannel(channel, true);
            if (activeUi === ui && activeChannel === channel && mark() !== before) renderChatList(ui);
        } catch { /* lỗi mạng tạm thời: lần sau hỏi lại */ }
    }, 4000);
}
