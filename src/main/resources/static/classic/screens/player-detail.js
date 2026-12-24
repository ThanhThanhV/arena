// Classic — "Chi tiết người chơi" gốc (UIChatAdd.csb / UIChatAdd.lua): xem người chơi khác từ Bảng Xếp Hạng, Chat, Bạn bè, Guild, Đấu Trường.
// Dữ liệu: GET /api/original/players/{id}/view. Nút Profile mở UISpace như bản gốc.

import { heroItemCell, itemCell, loadLayout, openHvbvScreen, originalStarBadge, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { GameApi } from '../core/api.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { showToast, withActionLock } from '../core/state.js';
import { openSpaceProfile } from './account.js';
import { openPrivateChat } from './chat.js';
import { runSparWithPlayer } from './friends.js';
import { warmFoes } from './battle-preload.js';
import { openNativeSkillTips } from './original-hero-popups.js';
import { openPlayerHero } from './player-hero.js';

const ICON = '/classic-game/res/icon/';
const BODY_DIR = '/classic-game/res/sbody/';
const RACE_TEX = { 1: 'common_33.png', 2: 'common_34.png', 3: 'common_35.png', 4: 'common_36.png', 5: 'common_37.png', 6: 'common_32.png', 7: 'common_382.png' };
const LIST_GAP = '9.6px';
const setBg = (el, url) => { if (el) el.style.backgroundImage = url ? `url('${url}')` : 'none'; };
// Cùng công thức khung với originalHeroCell (screens/heroes.js)
const heroQuality = (h) => (h.stars >= 10 ? 6 : h.stars >= 6 ? 5 : Math.max(2, Math.min(6, Math.ceil((h.quality || h.stars * 2) / 2))));

/** g_setLabelScale: chữ dài hơn ô thì chạy ngang qua lại trong ô, ngắn thì đứng yên giữa ô. */
function slideText(ui, name, text) {
    const el = ui.text(name, text);
    if (!el) return;
    el.getAnimations().forEach(a => a.cancel());
    Object.assign(el.style, { whiteSpace: 'nowrap', width: 'max-content', left: '0px', fontSize: '18px' });
    const box = el.parentElement;
    box.style.overflow = 'hidden';
    const over = el.offsetWidth - box.offsetWidth;
    if (over <= 0) {
        el.style.left = `${-over / 2}px`;
        return;
    }
    el.animate([
        { transform: 'translateX(0)' }, { transform: 'translateX(0)', offset: 0.2 },
        { transform: `translateX(${-over}px)`, offset: 0.8 }, { transform: `translateX(${-over}px)` },
    ], { duration: 1600 + over * 40, iterations: Infinity, direction: 'alternate' });
}

/** @param {{playerId:number|string, onSpar?:Function}} opts onSpar(card) ghi đè hành động So tài mặc định */
export async function openPlayerDetail({ playerId, onSpar = null } = {}) {
    let view;
    let heroLayout;
    try {
        [view, heroLayout] = await Promise.all([
            GameApi.getPlayerView(playerId),
            loadLayout('ItemHero').catch(() => null),
        ]);
    } catch (e) {
        showToast(e?.message || 'Không thể tải thông tin người chơi này.', true);
        return null;
    }
    let fx = null;
    let closed = false;
    const ui = await openHvbvScreen('UIChatAdd', {
        touchClose: true,
        onClose: () => { closed = true; fx?.dispose(); },
    });
    ['Panel_province_show', 'Panel_province_list', 'Panel_hero_show', 'Panel_item', 'Image_title', 'Image_honor', 'vip',
        'Button_reporting', 'Image_help_skill', 'Text_segment', 'Text_segment_des', 'Text_guild', 'Panel_28', 'Panel_28_0',
        'Panel_petskill_1', 'Panel_petskill_2', 'Panel_petskill_3', 'Panel_petskill_4'].forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    ui.click('Button_back', () => ui.close());

    // Bảng tên treo: title_176 nằm giữa tấm biển vàng
    const sign = ui.el('Image_title_1');
    if (sign) {
        const t = document.createElement('div');
        t.className = 'hvu';
        t.style.cssText = `left:51px;bottom:12px;width:172px;height:52.5px;background:url('${ICON}UITitle/title_176.png') center/100% 100% no-repeat`;
        sign.appendChild(t);
    }

    // ---- khung trên: tên, guild, đầu tướng, hình tượng, Chiến Xa
    ui.text('Text_player_name', view.username);
    ui.text('Text_guild_des', view.guildName || 'Không');
    const head = ui.el('Image_hero_head');
    if (head) {
        setBg(head, `${ICON}HeroHead/herohead_${view.avatarModelId || 0}.png`);
        const frame = document.createElement('img');
        frame.alt = '';
        frame.src = `${ICON}HeadFrame/headframe_${view.avatarFrameIcon || 1}.png`;
        frame.onerror = () => frame.remove();
        frame.style.cssText = 'position:absolute;inset:-8px;width:calc(100% + 16px);height:calc(100% + 16px);object-fit:contain;pointer-events:none';
        const lv = document.createElement('div');
        lv.className = 'hvu hvu-text';
        lv.textContent = String(view.level);
        lv.style.cssText = 'left:8px;top:5px;bottom:auto;font-size:18px;color:#fff;text-shadow:-1.5px 0 #000,1.5px 0 #000,0 -1.5px #000,0 1.5px #000';
        head.append(frame, lv);
    }
    const veh = view.vehicle;
    ui.show('Image_9', Boolean(veh));
    ui.show('Image_help_title_bg', Boolean(veh));
    if (veh) {
        ui.text('Text_help_name', veh.name);
        ui.text('Text_help_level', `Lv.${veh.strengLevel}`);
    }
    fx = createUiSpineOverlay(ui.el('Panel_action'), 2);
    if (fx) {
        ['Image_help_title_bg', 'Panel_help'].forEach(n => { const e = ui.el(n); if (e) e.style.zIndex = '3'; });
        const vehPlate = ui.el('Image_9');
        if (vehPlate) { // tấm nền nằm dưới Chiến Xa, còn bảng tên nằm trên
            const { left, bottom } = ui.el('Panel_help').style;
            vehPlate.style.left = `${parseFloat(left) + parseFloat(vehPlate.style.left)}px`;
            vehPlate.style.bottom = `${parseFloat(bottom) + parseFloat(vehPlate.style.bottom)}px`;
            vehPlate.style.zIndex = '1';
            ui.el('Panel_action').appendChild(vehPlate);
        }
        if (veh) fx.play(veh.modelId, 110.4, 720, { anim: 'holdon', loop: true, hold: true, scale: 0.304 });
        // UIChatAdd.lua: GameEffect loại 0 (sbody) scale 0.7 trong Panel_hero_effect scale 0.76
        const model = view.roleModelId || view.avatarModelId;
        if (model) {
            fx.stage.loadData(`sbody_${model}`, BODY_DIR)
                .catch(() => fx.stage.loadData(`sanim_${model}`))
                .then((data) => { if (!closed) fx.stage.addEffect(data, 'holdon', 360, 705, { scale: 0.532, loop: true, hold: true, z: 4 }); })
                .catch(() => { /* thiếu file Spine: để trống khung */ });
        }
    }

    // ---- nút bên phải (UIChatAdd.lua:onInit)
    const isSelf = view.relation === 'SELF';
    ['Button_add_friend', 'Button_sparring', 'Button_space'].forEach(n => ui.show(n, !isSelf));
    const self = { playerId: view.playerId, username: view.username, level: view.level };
    ui.show('Button_blacklist', !isSelf);
    if (!isSelf) {
        // Button_sparring_0 của UIChatAdd.lua không có trong CSB này: dựng từ nút So tài
        const src = ui.el('Button_sparring');
        const chat = src.cloneNode(true);
        chat.dataset.n = 'Button_chat';
        chat.style.left = `${parseFloat(src.style.left) - 90}px`;
        src.after(chat);
        chat.querySelector('[data-n^="Image_"]').style.backgroundImage = `url('${ICON}UIOpenSystem/open_system_icon_29.png')`;
        chat.querySelector('[data-n^="Text_"]').textContent = 'Nhắn tin';
        ui.click(chat, () => { ui.close(); openPrivateChat(self); });
    }
    ui.click('Button_blacklist', async () => {
        const ok = await openComicConfirmModal({ title: 'Danh sách đen',
            desc: `Bị đưa vào danh sách đen sẽ không thể nhận tin nhắn từ người chơi này, xác nhận đưa ${view.username} vào danh sách đen? (Nếu là bạn bè sẽ xóa người chơi này ra khỏi danh sách bạn bè)` });
        if (!ok) return;
        withActionLock(async () => {
            try {
                await GameApi.addChatBlock(view.playerId);
                view.relation = 'NONE';
                paintFriend();
                showToast(`Đã đưa ${view.username} vào danh sách đen.`);
            } catch (e) { showToast(e.message || 'Không thêm được vào danh sách đen.', true); }
        });
    });
    const paintFriend = () => ui.text('Text_add_friend', { FRIEND: 'Chat', OUTGOING: 'Đã mời', INCOMING: 'Đồng ý' }[view.relation] || 'Thêm bạn');
    paintFriend();
    ui.click('Button_add_friend', () => {
        if (view.relation === 'FRIEND') {
            ui.close();
            openPrivateChat(self);
            return;
        }
        if (view.relation === 'OUTGOING') { showToast('Đã gửi lời mời, hãy chờ đối phương đồng ý.'); return; }
        withActionLock(async () => {
            try {
                const accept = view.relation === 'INCOMING';
                await (accept ? GameApi.friendAccept(view.playerId) : GameApi.friendRequest(view.playerId));
                view.relation = accept ? 'FRIEND' : 'OUTGOING';
                paintFriend();
                showToast(accept ? `Bạn và ${view.username} đã là bạn bè.` : `Đã gửi lời mời kết bạn tới ${view.username}.`);
            } catch (e) {
                showToast(e.message || 'Không kết bạn được.', true);
            }
        });
    });
    const target = { id: view.playerId, username: view.username };
    const spar = () => { ui.close(); (typeof onSpar === 'function' ? onSpar : runSparWithPlayer)(target); };
    ui.click('Button_sparring', spar);
    ui.click('Button_space', () => openSpaceProfile({ playerId: view.playerId, onSpar: () => { ui.close(); (onSpar || runSparWithPlayer)(target); } }));

    // ---- đội hình
    const lineups = view.lineups || [];
    if (!isSelf) void warmFoes((lineups.find(l => l.type === 1) || lineups[0])?.heroes.map(h => h.modelId));
    let current = lineups[0] || { type: 1, name: 'Đội hình chiến đấu chính', power: 0, heroes: [] };
    const heroList = ui.el('ListView_hero');
    const rowStyle = { display: 'flex', flexDirection: 'row', flexWrap: 'nowrap', alignItems: 'center', gap: LIST_GAP, overflow: 'hidden' };
    const drawLineup = () => {
        ui.text('Text_des_1', current.name);
        ui.text('power', String(Math.round(current.power || 0)));
        if (!heroList) return;
        heroList.innerHTML = '';
        Object.assign(heroList.style, rowStyle);
        current.heroes.forEach((h) => {
            const cell = heroItemCell(heroLayout, {
                icon: `${ICON}HeroHead/herohead_${h.modelId}.png`, quality: heroQuality(h), raceTex: RACE_TEX[h.race],
                level: h.level, stars: h.stars, relief: h.relief,
            });
            Object.assign(cell.style, { position: 'relative', flex: '0 0 110px' });
            cell.title = `${h.name} • Lv.${h.level} • ${h.stars}★${h.relief ? ' • Viện Quân' : ''}`;
            Object.assign(cell.style, { pointerEvents: 'auto', cursor: 'pointer' });
            cell.onclick = () => openPlayerHero(view.playerId, h.instanceId);
            heroList.appendChild(cell);
        });
    };
    const drop = ui.el('Panel_province_show');
    const dropList = ui.el('ListView_province_show');
    const toggleDrop = () => {
        if (!drop || !dropList) return;
        const open = drop.classList.contains('hvu-hide');
        ui.show(drop, open);
        if (!open) return;
        const h = lineups.length * 44;
        const top = parseFloat(drop.style.bottom) + parseFloat(drop.style.height); // neo mép trên, dài theo số đội
        Object.assign(drop.style, { height: `${h}px`, bottom: `${top - h}px`, zIndex: '30' });
        ui.el('Panel_province').style.zIndex = '30';
        Object.assign(dropList.style, { height: `${h}px`, display: 'flex', flexDirection: 'column', gap: '0', overflow: 'hidden' });
        dropList.innerHTML = '';
        lineups.forEach((l) => {
            const row = ui.clone('Panel_province_list');
            if (!row) return;
            row.root.classList.remove('hvu-hide');
            Object.assign(row.root.style, { position: 'relative', left: '0', bottom: '0', flex: '0 0 44px', pointerEvents: 'auto', cursor: 'pointer' });
            const label = row.text('Text_province_list', l.name);
            if (label) { label.style.width = 'auto'; label.style.whiteSpace = 'nowrap'; }
            row.show('Image_76', l === current);
            row.root.onclick = (ev) => { ev.stopPropagation(); current = l; ui.hide(drop); drawLineup(); };
            dropList.appendChild(row.root);
        });
    };
    ui.click('Panel_touchPro', toggleDrop);
    ui.click('Button_pull_down_1', toggleDrop);
    drawLineup();

    // ---- Duel Disk
    const duel = view.duelDisk || { level: 0, grade: 0, cards: [] };
    const duelText = ui.text('Text_des_2', `Cấp quyết đấu: ${duel.level}(Tiến bậc: ${duel.grade})`);
    if (duelText) duelText.style.whiteSpace = 'nowrap';
    const duelList = ui.el('ListView_duel_card');
    const lockedCell = () => {
        const cell = itemCell({ quality: 0 });
        const lock = document.createElement('div');
        lock.style.cssText = `position:absolute;inset:0;background:url('${uiTex('common_194.png')}') center/37px 36px no-repeat,url('${uiTex('common_38.png')}') center/100% 100% no-repeat`;
        cell.appendChild(lock);
        return cell;
    };
    if (duelList) {
        duelList.innerHTML = '';
        Object.assign(duelList.style, rowStyle);
        [0, 1, 2, 3].forEach((i) => {
            const c = duel.cards[i];
            const cell = c ? itemCell({ icon: `${ICON}UIDuelCard/duelcard_role_${c.icon}.png`, quality: c.quality, lv: c.evoLevel > 0 ? `+${c.evoLevel}` : '' }) : lockedCell();
            if (c) {
                const stars = originalStarBadge(Math.min(5, c.star), { width: 74, height: 17 });
                Object.assign(stars.style, { left: '18px', bottom: '6px' });
                cell.appendChild(stars);
                cell.title = c.name;
                Object.assign(cell.style, { pointerEvents: 'auto', cursor: 'pointer' });
                cell.onclick = () => openNativeSkillTips({ name: c.skillName, icon: c.skillIcon, description: c.skillDesc, type: 2 }, Math.min(10, c.star + c.evoLevel));
            }
            Object.assign(cell.style, { position: 'relative', flex: '0 0 110px' });
            duelList.appendChild(cell);
        });
    }

    // ---- Thần Khí / Tiếp Ứng
    const drawSlot = (panelName, labelName, item, emptyLabel, label, icon) => {
        const panel = ui.el(panelName);
        slideText(ui, labelName, item ? label : emptyLabel);
        if (!panel) return;
        panel.innerHTML = '';
        const cell = item ? itemCell({ icon, quality: item.quality }) : lockedCell();
        if (item) {
            const lv = document.createElement('div');
            lv.className = 'hvu hvu-text';
            lv.textContent = String(item.skillLevel);
            lv.style.cssText = 'left:8.5px;bottom:77px;height:29px;font-size:20px;color:#fff;text-shadow:-2px 0 #000,2px 0 #000,0 -2px #000,0 2px #000';
            cell.appendChild(lv);
            cell.title = item.name;
            Object.assign(cell.style, { pointerEvents: 'auto', cursor: 'pointer' });
            cell.onclick = () => openNativeSkillTips({ name: item.skillName, icon: item.skillIcon, description: item.skillDesc, type: 2 }, item.skillLevel);
        }
        panel.appendChild(cell);
    };
    const { artifact, hearten } = view;
    drawSlot('Panel_magic', 'Text_des_3', artifact, 'Thần Khí', `Thần Khí cấp ${artifact?.level}`, `${ICON}Magic/magic_${artifact?.icon}.png`);
    drawSlot('Panel_support', 'Text_des_4', hearten, 'Tiếp Ứng', `Tiếp ứng cấp ${hearten?.level}`, `${ICON}Support/support_head_${hearten?.icon}.png`);
    return ui;
}
