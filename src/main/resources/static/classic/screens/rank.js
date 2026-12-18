// Classic — Bảng Xếp Hạng (UIRank + UIRankShow). Dựng trên CSB gốc, nối /api/ranks.
import { openHvbvScreen } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, showToast } from '../core/state.js';
import { openSpaceProfile } from './account.js';
import { runSparWithPlayer } from './friends.js';

const RANK_COLORS = { 1: '#ffd447', 2: '#d9e7f5', 3: '#f2a467' };

function setElText(root, name, value) {
    const el = root.querySelector(`[data-n="${name}"]`);
    if (el) el.textContent = value;
    return el;
}

function showEl(root, name, visible) {
    const el = root.querySelector(`[data-n="${name}"]`);
    if (el) el.classList.toggle('hvu-hide', !visible);
    return el;
}

function renderAvatarBadge(headEl, name, level, avatarKey = null) {
    if (!headEl) return;
    headEl.innerHTML = '';
    const badge = document.createElement('div');
    const hasHeroHead = typeof avatarKey === 'string' && avatarKey.startsWith('herohead_');
    badge.style.cssText = 'position:absolute;inset:0;display:flex;align-items:center;justify-content:center;'
        + 'font:900 30px HVBV-UTM,sans-serif;color:#fff6d6;text-shadow:0 2px 5px #000;border-radius:10px;'
        + (hasHeroHead
            ? `background:#182242 url('/classic-game/res/icon/HeroHead/${avatarKey}.png') center/cover no-repeat`
            : 'background:radial-gradient(circle at 35% 30%,rgba(125,86,194,.92),rgba(24,34,66,.96))');
    if (!hasHeroHead) badge.textContent = String(name || '?').trim().charAt(0).toUpperCase() || '?';
    headEl.appendChild(badge);
    if (level > 0) {
        const lv = document.createElement('div');
        lv.style.cssText = 'position:absolute;right:2px;bottom:1px;padding:0 4px;border-radius:4px;'
            + 'background:rgba(0,0,0,.7);color:#ffe48a;font:700 15px HVBV-UTM,sans-serif';
        lv.textContent = `Lv.${level}`;
        headEl.appendChild(lv);
    }
}

export async function openRankDetail(type, fallbackTitle = 'Bảng Xếp Hạng') {
    const ui = await openHvbvScreen('UIRankShow', { touchClose: true });
    ui.hide('Panel_rank');
    ui.text('Text_des', `${fallbackTitle} • Đang tải...`);
    const tpl = ui.el('Panel_rank');
    const list = ui.el('ListView_1');
    if (list) list.style.gap = '6px';

    try {
        const detail = await GameApi.getRankBoard(type);
        const myRankText = detail.myRank > 0 ? `Hạng của bạn: #${detail.myRank} (${detail.myScoreLabel})` : `Bạn: ${detail.myScoreLabel}`;
        ui.text('Text_des', `${detail.title || fallbackTitle} • ${myRankText}`);

        if (list && tpl) {
            list.innerHTML = '';
            const entries = detail.entries || [];
            if (!entries.length) {
                const empty = document.createElement('div');
                empty.className = 'hvu hvu-text';
                empty.style.cssText = 'position:relative;width:100%;height:80px;justify-content:center;align-items:center;font-size:22px;color:#7a4414';
                empty.textContent = 'Chưa có dữ liệu xếp hạng.';
                list.appendChild(empty);
                return ui;
            }
            entries.forEach(entry => {
                const row = tpl.cloneNode(true);
                row.classList.remove('hvu-hide');
                if (entry.mine) {
                    row.style.background = 'rgba(255, 215, 92, 0.24)';
                    row.style.borderRadius = '10px';
                }
                showEl(row, 'Image_rank', false);
                const rankTxt = setElText(row, 'Text_rank_all', `#${entry.rank}`);
                if (rankTxt) {
                    rankTxt.classList.remove('hvu-hide');
                    rankTxt.style.color = RANK_COLORS[entry.rank] || '#5a2d0c';
                    rankTxt.style.fontWeight = '900';
                    rankTxt.style.fontSize = entry.rank <= 3 ? '28px' : '22px';
                }
                renderAvatarBadge(row.querySelector('[data-n="Image_head"]'), entry.name, entry.level, entry.avatarKey);
                setElText(row, 'Text_player_name', entry.mine ? `${entry.name} (Bạn)` : entry.name);
                const sub = setElText(row, 'Text_times', `${entry.scoreLabel}${entry.subtitle ? ' • ' + entry.subtitle : ''}`);
                if (sub) {
                    sub.style.display = 'block';
                    sub.style.width = '288px';
                    sub.style.maxWidth = '288px';
                    sub.style.whiteSpace = 'nowrap';
                    sub.style.overflow = 'hidden';
                    sub.style.textOverflow = 'ellipsis';
                    sub.style.fontSize = '13.5px';
                    sub.style.color = '#6e3a10';
                }
                if (type !== 'GUILD' && entry.entityId && !entry.mine) {
                    row.style.cursor = 'pointer';
                    row.style.pointerEvents = 'auto';
                    row.title = `Xem hồ sơ & So tài với ${entry.name}`;
                    row.onclick = (ev) => {
                        ev.stopPropagation();
                        openSpaceProfile({
                            playerId: entry.entityId,
                            onSpar: (card) => runSparWithPlayer(card || entry.entityId, card?.username || entry.name),
                        });
                    };
                }
                list.appendChild(row);
            });
        }
    } catch (e) {
        ui.text('Text_des', fallbackTitle);
        showToast(e.message || 'Không tải được bảng xếp hạng', true);
    }
    return ui;
}

export async function openRank() {
    const ui = await openHvbvScreen('UIRank', { touchClose: false });
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));
    ui.click('Panel_touch', () => ui.close());
    ui.hide('Panel_Tran');
    ui.hide('ListView_rank_0');

    const btnServer = ui.el('Button_rank');
    const btnCross = ui.el('Button_all_rank');
    if (btnServer) {
        const lbl = btnServer.querySelector('[data-n="Text_btn"]');
        if (lbl) { lbl.textContent = 'Bảng Máy Chủ'; lbl.style.color = '#ffe873'; lbl.style.textShadow = '0 1px 3px #000'; }
        btnServer.style.filter = 'brightness(1.16) drop-shadow(0 0 6px #ffd36b)';
    }
    if (btnCross) {
        const lbl = btnCross.querySelector('[data-n="Text_btn"]');
        if (lbl) { lbl.textContent = 'Liên Server'; lbl.style.color = '#f2e2b0'; }
        btnCross.style.filter = 'grayscale(.8) brightness(.75)';
        ui.click(btnCross, () => showToast('Bảng xếp hạng Liên Server sẽ mở ở giai đoạn liên server.'));
    }

    const tpl = ui.el('Panel_Tran');
    const list = ui.el('ListView_rank');
    if (list) {
        list.style.gap = '10px';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
    }

    async function loadRanks() {
        if (list) {
            list.innerHTML = '';
            const loading = document.createElement('div');
            loading.className = 'hvu hvu-text';
            loading.style.cssText = 'position:relative;width:100%;height:100px;justify-content:center;align-items:center;font-size:20px;color:#7a4414;text-shadow:none';
            loading.textContent = 'Đang tải bảng xếp hạng...';
            list.appendChild(loading);
        }
        try {
            const overview = await GameApi.getRanks();
            const boards = overview?.boards || [];
            if (list && tpl) {
                list.innerHTML = '';
                if (!boards.length) {
                    const empty = document.createElement('div');
                    empty.className = 'hvu hvu-text';
                    empty.style.cssText = 'position:relative;width:100%;height:100px;justify-content:center;align-items:center;font-size:22px;color:#7a4414;text-shadow:none';
                    empty.textContent = 'Chưa có dữ liệu xếp hạng.';
                    list.appendChild(empty);
                }
                boards.forEach(board => {
                    const card = tpl.cloneNode(true);
                    card.classList.remove('hvu-hide');
                    card.classList.add('hvu-clickable');
                    card.style.left = '';
                    card.style.bottom = '';
                    card.style.cursor = 'pointer';
                    card.style.pointerEvents = 'auto';

                    const top1 = board.top1;
                    showEl(card, 'Panel_fight', board.type === 'POWER');
                    showEl(card, 'Panel_fight_total', board.type === 'GUILD');
                    showEl(card, 'Panel_arena', board.type === 'ARENA');
                    showEl(card, 'Text_level', board.type === 'CAMPAIGN');
                    showEl(card, 'Text_layers', board.type === 'TOWER');
                    showEl(card, 'Image_guild', board.type === 'GUILD');
                    showEl(card, 'Button_box', false);

                    renderAvatarBadge(card.querySelector('[data-n="Image_head"]'), top1?.name || board.title, top1?.level || 0, top1?.avatarKey);
                    // Phủ thẻ tiêu đề riêng của từng bảng che trọn phần chữ nền "Xếp Hạng Lực Chiến" trên ui_rank_1.png
                    const ribbon = document.createElement('div');
                    ribbon.className = 'hvu hvu-text';
                    ribbon.style.cssText = 'left:12px;bottom:10px;width:348px;height:148px;flex-direction:column;justify-content:center;align-items:flex-start;padding:0 18px;gap:6px;'
                        + 'background:linear-gradient(110deg,#5a1e0a 0%,#8f350d 84%,rgba(143,53,13,0) 100%);border-radius:12px;'
                        + 'z-index:4';
                    ribbon.innerHTML = `<div style="font:900 24px/1.15 HVBV-UTM,sans-serif;color:#ffe996;text-shadow:0 2px 4px #000">${board.title || 'Bảng Xếp Hạng'}</div>`
                        + `<div style="font:700 15px/1.2 HVBV-UTM,sans-serif;color:#f5dfc0;text-shadow:0 1px 2px #000">Chạm để xem Top 50</div>`;
                    card.appendChild(ribbon);

                    const nameEl = setElText(card, 'Text_player_name', `#1 ${top1 ? top1.name : 'Chưa có'}`);
                    if (nameEl) {
                        nameEl.style.display = 'block';
                        nameEl.style.left = '432px';
                        nameEl.style.width = '216px';
                        nameEl.style.maxWidth = '216px';
                        nameEl.style.whiteSpace = 'nowrap';
                        nameEl.style.overflow = 'hidden';
                        nameEl.style.textOverflow = 'ellipsis';
                    }

                    if (board.type === 'POWER') {
                        const fEl = setElText(card, 'Text_fight', top1 ? fmtCompact(top1.score) : '0');
                        if (fEl) { fEl.style.left = '74px'; fEl.style.width = '126px'; }
                    } else if (board.type === 'GUILD') {
                        showEl(card, 'Image_fight_total', false);
                        const ftEl = setElText(card, 'Text_fight_total', top1 ? top1.scoreLabel : 'Chưa có Bang');
                        if (ftEl) { ftEl.style.left = '8px'; ftEl.style.width = '204px'; ftEl.style.fontSize = '17px'; }
                    } else if (board.type === 'ARENA') {
                        setElText(card, 'Text_arena_num', top1 ? top1.scoreLabel : '0 điểm');
                    } else if (board.type === 'CAMPAIGN') {
                        const lvEl = setElText(card, 'Text_level', `Top 1: ${top1 ? top1.scoreLabel : 'Ải 0'}`);
                        if (lvEl) { lvEl.style.width = '220px'; lvEl.style.fontSize = '18px'; }
                    } else if (board.type === 'TOWER') {
                        const laEl = setElText(card, 'Text_layers', `Top 1: ${top1 ? top1.scoreLabel : 'Tầng 0'}`);
                        if (laEl) { laEl.style.width = '220px'; laEl.style.fontSize = '18px'; }
                    }

                    // Hiển thị hạng bản thân ở góc trên-phải thẻ, tách hoàn toàn khỏi dòng chỉ số phía dưới
                    const myTag = document.createElement('div');
                    myTag.className = 'hvu hvu-text';
                    myTag.style.cssText = 'right:20px;bottom:86px;width:auto;height:24px;font-size:15px;color:#6c370b;font-weight:800;text-shadow:none';
                    myTag.textContent = board.myRank > 0 ? `Hạng bạn: #${board.myRank} ›` : 'Xem chi tiết ›';
                    card.appendChild(myTag);

                    card.onclick = (ev) => {
                        ev.stopPropagation();
                        openRankDetail(board.type, board.title);
                    };
                    list.appendChild(card);
                });
            }
        } catch (e) {
            showToast(e.message || 'Không tải được bảng xếp hạng', true);
        }
    }

    if (btnServer) ui.click(btnServer, () => loadRanks());
    await loadRanks();
    return ui;
}
