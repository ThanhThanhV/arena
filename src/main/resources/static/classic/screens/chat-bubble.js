// Classic — Nút trò chuyện nổi (UIMainHomeChat.csb / UIMainHomeChat.lua): kéo đi chỗ khác được, nhớ vị trí,
// số đỏ đếm tin chưa đọc (ChatCahe.reddotUnreadAllNum). Tin Thế giới / Guild đã đọc tới đâu lưu ở máy người chơi như bản gốc,
// tin riêng do server giữ. Dữ liệu: GET /api/chat/unread.

import { GameApi } from '../core/api.js';
import { state } from '../core/state.js';
import { loadLayout, uiTex } from '../engine/csb-ui.js';
import { playButtonClick } from '../engine/audio.js';

const W = 720;
const H = 1280;
const OPEN_LEVEL = 10; // TAB_Source[74].NeedPlayerLv
const POLL_MS = 8000;
const DRAG_START = 5; // lệch dưới 5 điểm vẫn tính là bấm
const EDGE_Y = 100; // chừa thanh trên và thanh dưới

const counts = { WORLD: 0, GUILD: 0, PRIVATE: 0 };
let seen = null; // { WORLD, GUILD }: id tin cuối đã đọc, -1 = chưa có mốc
let seenOf = 0;
let bubble = null;

const playerId = () => Number(state.data?.profile?.id || 0);
const read = (key) => { try { return localStorage.getItem(key); } catch { return null; } };
const write = (key, value) => { try { localStorage.setItem(key, value); } catch { /* trình duyệt chặn lưu trữ: chỉ nhớ trong phiên */ } };

function marks() {
    const id = playerId();
    if (!seen || seenOf !== id) {
        seenOf = id;
        seen = { WORLD: -1, GUILD: -1 };
        try { Object.assign(seen, JSON.parse(read(`${id}_chat_seen`) || '{}')); } catch { /* dữ liệu hỏng thì đặt mốc lại */ }
    }
    return seen;
}

function setMark(channel, id) {
    if (id <= marks()[channel]) return;
    seen[channel] = id;
    write(`${seenOf}_chat_seen`, JSON.stringify(seen));
}

/** Số đỏ PushManager loại 5: nền push_image_num, quá 99 thì hiện "...". */
export function paintUnread(host, count, right = 10, top = 6) {
    host.querySelector(':scope > .hv-unread')?.remove();
    if (!(count > 0)) return;
    const dot = document.createElement('div');
    dot.className = 'hv-unread';
    dot.style.cssText = `position:absolute;right:${right - 17.5}px;top:${top - 11.5}px;width:35px;height:23px;display:flex;align-items:center;justify-content:center;`
        + "background:url('/classic-game/res/icon/UIMain/push_image_num.png') center/100% 100% no-repeat;"
        + "color:#fff;font:16px/1 'HVBV-Cafeta','HVBV-UTM',sans-serif;pointer-events:none;z-index:5";
    dot.textContent = count > 99 ? '...' : String(count);
    host.appendChild(dot);
}

export const unreadOf = (channel) => counts[channel] || 0;

function changed() {
    if (bubble) paintUnread(bubble.button, counts.WORLD + counts.GUILD + counts.PRIVATE);
    window.dispatchEvent(new Event('hvbv:chat-unread'));
}

/** Đang xem kênh nào thì kênh đó không còn tin chưa đọc. */
export function markChatRead(channel, latestId = 0) {
    if (channel === 'WORLD' || channel === 'GUILD') setMark(channel, Number(latestId) || 0);
    if (!counts[channel]) return;
    counts[channel] = 0;
    changed();
}

export function setPrivateUnread(count) {
    if (counts.PRIVATE === count) return;
    counts.PRIVATE = count;
    changed();
}

export async function refreshUnread() {
    if (document.hidden || !playerId()) return;
    const at = { ...marks() };
    const owner = seenOf;
    let d;
    try { d = await GameApi.getChatUnread(at.WORLD, at.GUILD); } catch { return; /* lỗi mạng tạm thời: lần sau hỏi lại */ }
    if (owner !== playerId()) return;
    [['WORLD', d.world, d.worldLatest], ['GUILD', d.guild, d.guildLatest]].forEach(([channel, count, latest]) => {
        if (marks()[channel] !== at[channel]) return; // vừa đọc trong lúc chờ
        if (at[channel] < 0) setMark(channel, latest); // lần đầu: tin cũ coi như đã đọc
        else counts[channel] = count;
    });
    counts.PRIVATE = d.privateUnread;
    changed();
}

export async function mountChatBubble(onOpen) {
    if (bubble) return;
    const shell = document.querySelector('.phone-shell');
    const layout = await loadLayout('UIMainHomeChat');
    const node = layout.ch?.find(c => c.n === 'Button_chat') || { w: 70, h: 70, img: 'common_98.png' };
    const [w, h] = [node.w, node.h];
    const layer = document.createElement('div');
    layer.id = 'clChat';
    layer.style.cssText = 'position:absolute;inset:0;pointer-events:none;z-index:1310;overflow:clip';
    const stage = document.createElement('div');
    stage.style.cssText = `position:absolute;left:0;top:0;width:${W}px;height:${H}px;transform-origin:0 0;pointer-events:none`;
    const button = document.createElement('div');
    button.dataset.n = 'Button_chat';
    button.setAttribute('role', 'button');
    button.setAttribute('aria-label', 'Trò chuyện');
    button.style.cssText = `position:absolute;width:${w}px;height:${h}px;background:url('${uiTex(node.img)}') center/100% 100% no-repeat;`
        + 'pointer-events:auto;cursor:pointer;touch-action:none;user-select:none;-webkit-user-select:none;-webkit-touch-callout:none';
    stage.appendChild(button);
    layer.appendChild(stage);
    shell.appendChild(layer);
    bubble = { layer, button };

    let scale = 1;
    const fit = () => {
        scale = Math.min(shell.clientWidth / W, shell.clientHeight / H) || 1;
        stage.style.transform = `translate(${(shell.clientWidth - W * scale) / 2}px, ${(shell.clientHeight - H * scale) / 2}px) scale(${scale})`;
    };
    new ResizeObserver(fit).observe(shell);
    fit();

    // Tọa độ tâm nút, gốc ở góc trái dưới như Cocos
    let x;
    let y;
    const clamp = (v, lo, hi) => Math.min(hi, Math.max(lo, v));
    const place = (nx, ny) => {
        x = clamp(nx, w / 2, W - w / 2);
        y = clamp(ny, h / 2 + EDGE_Y, H - h / 2 - EDGE_Y);
        button.style.left = `${x - w / 2}px`;
        button.style.bottom = `${y - h / 2}px`;
    };
    let placedFor = null;
    const restore = () => {
        placedFor = playerId();
        const [sx, sy] = [Number(read(`${placedFor}_chat_x`)), Number(read(`${placedFor}_chat_y`))];
        if (sx || sy) place(sx, sy); else place(h / 2 + 100, H / 2);
    };
    restore();

    let hold = null;
    button.addEventListener('pointerdown', (ev) => {
        if (hold || ev.button > 0) return;
        ev.stopPropagation();
        button.setPointerCapture(ev.pointerId);
        playButtonClick();
        hold = { id: ev.pointerId, px: ev.clientX, py: ev.clientY, x, y, moved: false };
    });
    button.addEventListener('pointermove', (ev) => {
        if (hold?.id !== ev.pointerId) return;
        const dx = (ev.clientX - hold.px) / scale;
        const dy = (ev.clientY - hold.py) / scale;
        if (!hold.moved && Math.abs(dx) < DRAG_START && Math.abs(dy) < DRAG_START) return;
        hold.moved = true;
        place(hold.x + dx, hold.y - dy);
    });
    const finish = (ev, open) => {
        if (hold?.id !== ev.pointerId) return;
        const { moved } = hold;
        hold = null;
        if (moved) {
            write(`${placedFor}_chat_x`, String(Math.round(x)));
            write(`${placedFor}_chat_y`, String(Math.round(y)));
        } else if (open) onOpen();
    };
    button.addEventListener('pointerup', ev => finish(ev, true));
    button.addEventListener('pointercancel', ev => finish(ev, false));
    button.addEventListener('click', ev => ev.stopPropagation());

    let chatOpen = false;
    const sync = () => {
        if (placedFor !== playerId()) { restore(); Object.assign(counts, { WORLD: 0, GUILD: 0, PRIVATE: 0 }); changed(); refreshUnread(); }
        layer.style.display = chatOpen || Number(state.data?.profile?.playerLevel || 1) < OPEN_LEVEL ? 'none' : '';
    };
    window.addEventListener('hvbv:chat-toggle', (ev) => { chatOpen = ev.detail; sync(); });
    document.addEventListener('classic:state', sync);
    document.addEventListener('visibilitychange', refreshUnread);
    sync();
    refreshUnread();
    setInterval(refreshUnread, POLL_MS);
}
