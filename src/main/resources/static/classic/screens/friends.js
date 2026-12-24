// Classic — Bạn bè (UIFriend + UIFriendFind). Dựng hoàn toàn trên bố cục CSB gốc, nối /api/friends.
import { openHvbvScreen } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { showRewardPopup } from '../core/confirm.js';
import { fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { playBattle } from './battle.js';
import { openPrivateChat } from './chat.js';
import { openPlayerDetail } from './player-detail.js';

const TAB_LABELS = ['Bạn bè', 'Nhận quà', 'Lời mời', 'Danh sách đen'];
const notifyFriendDots = () => {
    window.dispatchEvent(new Event('hvbv:refresh-friend-dot'));
    window.dispatchEvent(new Event('hvbv:refresh-mission-dot'));
};

function tabStyle(btn, active) {
    if (!btn) return;
    btn.style.filter = active ? 'brightness(1.18) drop-shadow(0 0 6px #ffd36b)' : 'brightness(.82)';
    const label = btn.querySelector('[data-n="Text_btn"]');
    if (label) {
        label.style.color = active ? '#ffe873' : '#f2e2b0';
        label.style.textShadow = '0 1px 3px #000';
    }
}

function setRowText(row, name, value) {
    const el = row.querySelector(`[data-n="${name}"]`);
    if (el) el.textContent = value;
    return el;
}

function showRowNode(row, name, visible) {
    const el = row.querySelector(`[data-n="${name}"]`);
    if (el) el.classList.toggle('hvu-hide', !visible);
    return el;
}

function resolveAvatarUrl(code) {
    const raw = String(code || '').trim();
    if (!raw) return '/classic-game/res/icon/HeroHead/herohead_0.png';
    if (raw.startsWith('sanim_')) return `/classic-game/res/icon/HeroHead/herohead_${raw.slice(6)}.png`;
    if (raw.startsWith('herohead_')) return `/classic-game/res/icon/HeroHead/${raw}.png`;
    if (/^\d+$/.test(raw)) return `/classic-game/res/icon/HeroHead/herohead_${raw}.png`;
    return '/classic-game/res/icon/HeroHead/herohead_0.png';
}

function applyAvatar(row, player, onClick = null) {
    const head = row.querySelector('[data-n="Image_head"]');
    if (!head) return;
    const oldBadge = head.querySelector('.cl-friend-initial');
    if (oldBadge) oldBadge.remove();
    head.style.backgroundImage = `url('${resolveAvatarUrl(player?.avatarKey || player?.avatarHeroCode)}')`;
    head.style.backgroundSize = 'cover';
    head.style.backgroundPosition = 'center';
    head.style.borderRadius = '10px';
    if (typeof onClick === 'function') {
        head.style.pointerEvents = 'auto';
        head.style.cursor = 'pointer';
        head.onclick = (ev) => { ev.stopPropagation(); onClick(player); };
    }
}

export async function runSparWithPlayer(target, fallbackName = null) {
    const pid = (typeof target === 'object' && target !== null)
        ? Number(target.playerId ?? target.id ?? target.entityId ?? 0)
        : Number(target || 0);
    const uname = (typeof target === 'object' && target !== null)
        ? (target.username || target.name || fallbackName || `Người chơi #${pid}`)
        : (fallbackName || `Người chơi #${pid}`);
    if (!pid || pid <= 0) {
        showToast('Không xác định được đối thủ để so tài.', true);
        return;
    }
    await withActionLock(async () => {
        try {
            const report = await GameApi.friendSpar(pid);
            await playBattle(report, {
                host: document.getElementById('classicRoot'),
                ground: 100,
                title: `So tài • ${uname}`,
                playerName: state.data?.profile?.username || 'Bạn',
                enemyName: uname,
                nextLabel: 'So tài lại',
                onReplay: () => runSparWithPlayer(pid, uname),
                onClose: () => showToast(report.victory
                    ? `Thắng so tài trước ${uname}! (Đã lưu vào Xem Lại)`
                    : `Thua so tài trước ${uname}. (Đã lưu vào Xem Lại)`),
            });
        } catch (e) {
            showToast(e.message || 'Không thể so tài với người chơi này.', true);
        }
    });
}

async function runSparBattle(p) {
    return runSparWithPlayer(p);
}

export async function openFriendFind(onChanged) {
    const ui = await openHvbvScreen('UIFriendFind', { touchClose: true });
    ui.text('Text_refresh', 'Làm mới');
    ui.text('Text_no_list_des', 'Không tìm thấy người chơi');
    ui.hide('Panel_friend_show');
    ['Panel_myfriend_2', 'Panel_myfriend_3', 'Panel_myfriend_4', 'Image_no_list'].forEach(n => ui.hide(n));

    // Đặt ô input thật đè lên TextField_find của CSB
    const tf = ui.el('TextField_find');
    const input = document.createElement('input');
    input.type = 'text';
    input.maxLength = 40;
    input.placeholder = 'Nhập tên hoặc #ID...';
    input.style.cssText = 'position:absolute;inset:0;width:100%;height:100%;box-sizing:border-box;padding:0 12px;'
        + 'border:none;outline:none;background:transparent;color:#3d1d06;font:700 22px HVBV-UTM,sans-serif;pointer-events:auto';
    if (tf) {
        tf.textContent = '';
        tf.style.pointerEvents = 'auto';
        tf.appendChild(input);
    }

    const tpl = ui.el('Panel_friend_show');
    const list = ui.el('ListView_friend');
    if (list) list.style.gap = '8px';

    async function loadCount() {
        try {
            const ov = await GameApi.getFriends();
            ui.text('Text_friend_num', `Bạn bè: ${(ov.friends || []).length}/${ov.maxFriends || 100}`);
        } catch { /* bỏ qua */ }
    }

    async function runSearch(query = '') {
        try {
            const res = await GameApi.searchFriends(query);
            const items = res?.results || [];
            ui.show('Image_no_list', items.length === 0);
            if (!list || !tpl) return;
            list.innerHTML = '';
            items.forEach(p => {
                const row = tpl.cloneNode(true);
                row.classList.remove('hvu-hide');
                applyAvatar(row, p, () => openPlayerDetail({
                playerId: p.playerId,
                onSpar: () => runSparBattle(p),
            }));
                const lvEl = setRowText(row, 'Text_level', `Lv.${p.level || 1}`);
                if (lvEl) {
                    lvEl.style.left = 'auto';
                    lvEl.style.right = '2px';
                    lvEl.style.bottom = '2px';
                    lvEl.style.width = 'auto';
                    lvEl.style.height = '20px';
                    lvEl.style.padding = '0 5px';
                    lvEl.style.borderRadius = '5px';
                    lvEl.style.background = 'rgba(12,16,30,.82)';
                    lvEl.style.color = '#ffe873';
                    lvEl.style.fontSize = '13px';
                    lvEl.style.zIndex = '4';
                }
                setRowText(row, 'Text_name', `${p.username} (#${p.playerId})`);
                const pwEl = setRowText(row, 'Text_power', fmtCompact(p.power));
                if (pwEl) { pwEl.style.paddingLeft = '10px'; pwEl.style.fontSize = '16px'; }
                const tm = setRowText(row, 'Text_time', p.lastSeen || (p.online ? 'Trực tuyến' : 'Ngoại tuyến'));
                if (tm) {
                    tm.style.left = '272px';
                    tm.style.width = '114px';
                    tm.style.justifyContent = 'flex-end';
                    tm.style.textAlign = 'right';
                    tm.style.fontSize = '14px';
                    tm.style.color = p.online ? '#14cb5d' : '#a09585';
                }

                const addBtn = row.querySelector('[data-n="Button_add_friend"]');
                const addTxt = row.querySelector('[data-n="Text_add_friend"]');
                if (addBtn) {
                    const disabled = p.relation === 'FRIEND' || p.relation === 'OUTGOING';
                    if (addTxt) {
                        addTxt.textContent = p.relation === 'FRIEND' ? 'Đã kết bạn'
                            : p.relation === 'OUTGOING' ? 'Đã gửi'
                                : p.relation === 'INCOMING' ? 'Chấp nhận'
                                    : 'Kết bạn';
                    }
                    addBtn.classList.toggle('hvu-disabled', disabled);
                    if (!disabled) {
                        addBtn.onclick = (ev) => {
                            ev.stopPropagation();
                            withActionLock(async () => {
                                try {
                                    if (p.relation === 'INCOMING') {
                                        await GameApi.friendAccept(p.playerId);
                                        showToast(`Đã trở thành bạn bè với ${p.username}`);
                                    } else {
                                        await GameApi.friendRequest(p.playerId);
                                        showToast(`Đã gửi lời mời kết bạn tới ${p.username}`);
                                    }
                                    await loadCount();
                                    await runSearch(input.value.trim());
                                    if (onChanged) await onChanged();
                                } catch (e) {
                                    showToast(e.message || 'Không gửi được lời mời', true);
                                }
                            });
                        };
                    }
                }
                list.appendChild(row);
            });
        } catch (e) {
            showToast(e.message || 'Không tìm được người chơi', true);
        }
    }

    ui.click('Button_find', () => runSearch(input.value.trim()));
    ui.click('Button_refresh', () => { input.value = ''; runSearch(''); });
    input.addEventListener('keydown', (e) => { if (e.key === 'Enter') runSearch(input.value.trim()); });

    await Promise.all([loadCount(), runSearch('')]);
    return ui;
}

export async function openFriends() {
    const ui = await openHvbvScreen('UIFriend', { touchClose: false });
    let activeTab = 1;
    let deleteMode = false;
    let data = null;
    let blocks = [];

    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));
    ui.click('Panel_touch', () => ui.close());
    ui.hide('Panel_friend_show');
    ['Panel_myfriend_2', 'Panel_myfriend_3', 'Panel_myfriend_4', 'Image_no_list'].forEach(n => ui.hide(n));

    ui.text('Text_friend_delete', 'Xóa bạn');
    ui.text('Text_friend_add', 'Thêm bạn');
    ui.text('Text_giveaway', 'Tặng hết');
    ui.text('Text_getaway', 'Nhận hết');
    ui.text('Text_clickaccept', 'Đồng ý hết');
    ui.text('Text_clickrejection', 'Từ chối hết');

    for (let i = 1; i <= 4; i++) {
        const btn = ui.el(`Button_myfriend_${i}`);
        const lbl = btn && btn.querySelector('[data-n="Text_btn"]');
        if (lbl) lbl.textContent = TAB_LABELS[i - 1];
        ui.click(`Button_myfriend_${i}`, () => {
            activeTab = i;
            deleteMode = false;
            ui.text('Text_friend_delete', 'Xóa bạn');
            render();
        });
    }

    async function load() {
        try {
            [data, blocks] = await Promise.all([GameApi.getFriends(), GameApi.getChatBlocks()]);
            render();
        } catch (e) {
            showToast(e.message || 'Không tải được danh sách bạn bè', true);
        }
    }

    ui.click('Button_friend_add', () => openFriendFind(() => load()));
    ui.click('Button_friend_delete', () => {
        deleteMode = !deleteMode;
        ui.text('Text_friend_delete', deleteMode ? 'Xong' : 'Xóa bạn');
        render();
    });
    ui.click('Button_giveaway', () => withActionLock(async () => {
        try {
            data = await GameApi.friendGiftAll();
            showToast('Đã tặng quà tình bạn cho tất cả bạn bè!');
            await refreshState();
            notifyFriendDots();
            render();
        } catch (e) {
            showToast(e.message || 'Không tặng được quà', true);
        }
    }));
    ui.click('Button_getaway', () => withActionLock(async () => {
        try {
            data = await GameApi.friendClaimGifts();
            showToast('Đã nhận tất cả quà tình bạn!');
            await refreshState();
            notifyFriendDots();
            render();
            await showRewardPopup(data, {
                title: 'QUÀ TÌNH BẠN',
                fallbackItems: [
                    { itemId: 8027, name: 'Điểm Tình Bạn', icon: 8027, quality: 3, count: data?.giftPointsEach || 20 },
                    { itemId: 8001, name: 'Vàng', icon: 8001, quality: 3, count: 10000 },
                ],
            });
        } catch (e) {
            showToast(e.message || 'Không có quà để nhận', true);
        }
    }));
    ui.click('Button_clickaccept', () => withActionLock(async () => {
        const list = data?.incoming || [];
        if (!list.length) return;
        try {
            for (const p of list) {
                data = await GameApi.friendAccept(p.playerId);
            }
            showToast(`Đã chấp nhận ${list.length} lời mời kết bạn`);
            notifyFriendDots();
            render();
        } catch (e) {
            showToast(e.message || 'Không chấp nhận được hết lời mời', true);
            await load();
        }
    }));
    ui.click('Button_clickrejection', () => withActionLock(async () => {
        const list = data?.incoming || [];
        if (!list.length) return;
        try {
            for (const p of list) {
                data = await GameApi.friendDecline(p.playerId);
            }
            showToast(`Đã từ chối ${list.length} lời mời`);
            notifyFriendDots();
            render();
        } catch (e) {
            showToast(e.message || 'Không từ chối được hết lời mời', true);
            await load();
        }
    }));

    const tpl = ui.el('Panel_friend_show');

    function render() {
        if (!data) return;
        for (let i = 1; i <= 4; i++) {
            tabStyle(ui.el(`Button_myfriend_${i}`), i === activeTab);
            ui.show(`Panel_myfriend_${i}`, i === activeTab);
        }

        const friends = data.friends || [];
        const gifts = friends.filter(f => f.giftWaiting);
        const incoming = data.incoming || [];
        const outgoing = data.outgoing || [];

        ui.text('Text_friend_num', `Bạn bè: ${friends.length}/${data.maxFriends || 100}`);
        ui.text('Text_cost_coin', fmtCompact(data.friendshipPoints || 0));
        const giftNumEl = ui.text('Text_gift_num', `Quà chờ: ${gifts.length} (${data.giftsClaimedToday || 0}/${data.dailyGiftClaimLimit || 20})`);
        if (giftNumEl) {
            giftNumEl.style.fontSize = '17px';
            giftNumEl.style.maxWidth = '230px';
            giftNumEl.style.whiteSpace = 'nowrap';
        }
        ui.text('Text_friendly_coin', fmtCompact(data.friendshipPoints || 0));
        ui.text('Text_apply_num', `Lời mời: ${incoming.length}${outgoing.length ? ` • Đã gửi: ${outgoing.length}` : ''}`);
        ui.text('Text_blacklist_num', `Danh sách đen: ${blocks.length}/100`);

        const map = {
            1: { listEl: ui.el('ListView_myfriend'), items: friends, empty: 'Chưa có bạn bè. Bấm "Thêm bạn" để kết bạn!' },
            2: { listEl: ui.el('ListView_gift'), items: gifts, empty: 'Chưa có quà tình bạn chờ nhận.' },
            3: { listEl: ui.el('ListView_apply'), items: [...incoming, ...outgoing.map(p => ({ ...p, sent: true }))], empty: 'Không có lời mời kết bạn nào.' },
            4: { listEl: ui.el('ListView_blacklist'), items: blocks, empty: 'Không có danh sách đen' },
        };
        const cur = map[activeTab];
        ui.show('Image_no_list', cur.items.length === 0);
        ui.text('Text_no_list_des', cur.empty);

        if (!cur.listEl || !tpl) return;
        cur.listEl.style.gap = '8px';
        cur.listEl.innerHTML = '';

        cur.items.forEach(p => {
            const row = tpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            applyAvatar(row, p, () => openPlayerDetail({
                playerId: p.playerId,
                onSpar: () => runSparBattle(p),
            }));
            setRowText(row, 'Text_level', String(p.level || 1));
            setRowText(row, 'Text_name', p.username);
            const pwEl = setRowText(row, 'Text_power', fmtCompact(p.power));
            if (pwEl) pwEl.style.paddingLeft = '22px';
            const tm = setRowText(row, 'Text_time', p.lastSeen || (p.online ? 'Trực tuyến' : 'Ngoại tuyến'));
            if (tm) tm.style.color = p.online ? '#14cb5d' : '#a09585';

            // Ẩn tất cả nút hành động trước rồi bật đúng nút theo tab
            ['Button_heart', 'Button_friendly', 'Button_private', 'Button_favor',
                'Button_delete', 'Button_refuse_apply', 'Button_accept_apply', 'Button_remove']
                .forEach(n => showRowNode(row, n, false));

            if (activeTab === 1) {
                if (deleteMode) {
                    const delBtn = showRowNode(row, 'Button_delete', true);
                    setRowText(row, 'Text_delete', 'Xóa');
                    if (delBtn) delBtn.onclick = (ev) => {
                        ev.stopPropagation();
                        withActionLock(async () => {
                            try {
                                data = await GameApi.friendRemove(p.playerId);
                                showToast(`Đã hủy kết bạn với ${p.username}`);
                                render();
                            } catch (e) { showToast(e.message || 'Không xóa được bạn', true); }
                        });
                    };
                } else {
                    const sparBtn = showRowNode(row, 'Button_friendly', true);
                    if (sparBtn) {
                        const st = sparBtn.querySelector('[data-n^="Text_"]');
                        if (st) st.textContent = 'So tài';
                        sparBtn.title = `So tài giao hữu với ${p.username}`;
                        sparBtn.onclick = (ev) => {
                            ev.stopPropagation();
                            runSparBattle(p);
                        };
                    }
                    const chatBtn = showRowNode(row, 'Button_private', true);
                    setRowText(row, 'Text_private', 'Chat');
                    if (chatBtn) chatBtn.onclick = (ev) => { ev.stopPropagation(); ui.close(); openPrivateChat(p); };
                    const heartBtn = showRowNode(row, 'Button_heart', true);
                    if (heartBtn) {
                        heartBtn.classList.toggle('hvu-disabled', !!p.giftSentToday);
                        heartBtn.onclick = (ev) => {
                            ev.stopPropagation();
                            if (p.giftSentToday) { showToast('Hôm nay đã tặng quà cho bạn này rồi.'); return; }
                            withActionLock(async () => {
                                try {
                                    data = await GameApi.friendGift(p.playerId);
                                    showToast(`Đã tặng quà tình bạn cho ${p.username}`);
                                    await refreshState();
                                    notifyFriendDots();
                                    render();
                                } catch (e) { showToast(e.message || 'Không tặng được quà', true); }
                            });
                        };
                    }
                }
            } else if (activeTab === 2) {
                const favBtn = showRowNode(row, 'Button_favor', true);
                setRowText(row, 'Text_favor', 'Nhận');
                if (favBtn) favBtn.onclick = (ev) => {
                    ev.stopPropagation();
                    withActionLock(async () => {
                        try {
                            data = await GameApi.friendClaimGiftFrom(p.playerId);
                            showToast(`Đã nhận quà từ ${p.username} (+${data.giftPointsEach || 20} điểm & +10K Vàng)`);
                            await refreshState();
                            notifyFriendDots();
                            render();
                            await showRewardPopup(data, {
                                title: 'QUÀ TÌNH BẠN',
                                subtitle: `Từ ${p.username}`,
                                fallbackItems: [
                                    { itemId: 8027, name: 'Điểm Tình Bạn', icon: 8027, quality: 3, count: data?.giftPointsEach || 20 },
                                    { itemId: 8001, name: 'Vàng', icon: 8001, quality: 3, count: 10000 },
                                ],
                            });
                        } catch (e) { showToast(e.message || 'Không nhận được quà', true); }
                    });
                };
            } else if (activeTab === 3 && !p.sent) {
                const accBtn = showRowNode(row, 'Button_accept_apply', true);
                const refBtn = showRowNode(row, 'Button_refuse_apply', true);
                setRowText(row, 'Text_accept_apply', 'Đồng ý');
                setRowText(row, 'Text_refuse_apply', 'Từ chối');
                if (accBtn) accBtn.onclick = (ev) => {
                    ev.stopPropagation();
                    withActionLock(async () => {
                        try {
                            data = await GameApi.friendAccept(p.playerId);
                            showToast(`Đã chấp nhận lời mời của ${p.username}`);
                            notifyFriendDots();
                            render();
                        } catch (e) { showToast(e.message || 'Không chấp nhận được', true); }
                    });
                };
                if (refBtn) refBtn.onclick = (ev) => {
                    ev.stopPropagation();
                    withActionLock(async () => {
                        try {
                            data = await GameApi.friendDecline(p.playerId);
                            showToast(`Đã từ chối lời mời của ${p.username}`);
                            notifyFriendDots();
                            render();
                        } catch (e) { showToast(e.message || 'Không từ chối được', true); }
                    });
                };
            } else if (activeTab === 4) {
                ['Text_power', 'Image_65', 'Text_time'].forEach(n => showRowNode(row, n, false));
                const unBtn = showRowNode(row, 'Button_remove', true);
                setRowText(row, 'Text_remove', 'Xóa');
                if (unBtn) unBtn.onclick = (ev) => {
                    ev.stopPropagation();
                    withActionLock(async () => {
                        try {
                            blocks = await GameApi.removeChatBlock(p.playerId);
                            showToast(`Đã xóa ${p.username} khỏi danh sách đen`);
                            render();
                        } catch (e) { showToast(e.message || 'Không xóa được khỏi danh sách đen', true); }
                    });
                };
            } else if (activeTab === 3) {
                const remBtn = showRowNode(row, 'Button_remove', true);
                setRowText(row, 'Text_remove', 'Hủy');
                if (remBtn) remBtn.onclick = (ev) => {
                    ev.stopPropagation();
                    withActionLock(async () => {
                        try {
                            data = await GameApi.friendRemove(p.playerId);
                            showToast(`Đã hủy lời mời gửi tới ${p.username}`);
                            render();
                        } catch (e) { showToast(e.message || 'Không hủy được lời mời', true); }
                    });
                };
            }
            cur.listEl.appendChild(row);
        });
    }

    await load();
    return ui;
}
