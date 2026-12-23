// Classic — Bảng Xếp Hạng. Dựng theo UIRank.lua, UIFightRank / UILevelRank / UITowerRank / UITowerRaceRank /
// UIGuildRank / UIArenaRank.lua (mỗi bảng một màn CSB riêng) và UIRankReward / UIRankShow.lua. Nối /api/ranks.
import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { GameApi } from '../core/api.js';
import { openRewardModal } from '../core/confirm.js';
import { refreshState, showToast, withActionLock } from '../core/state.js';
import { openInfoTips } from './itemtips.js';
import { openPlayerDetail } from './player-detail.js';
import { runSparWithPlayer } from './friends.js';

const ICON = '/classic-game/res/icon/';
const BODY_DIR = '/classic-game/res/sbody/';
const EMPTY_NAME = 'Chờ cập nhật'; // TAB_Describe[620]
const UNRANKED = 'Chưa vào BXH'; // TAB_Describe[624]
const REWARD_BOARDS = new Set(['POWER', 'CAMPAIGN', 'TOWER']); // các RankId có trong TAB_RankReward

const PLAYER_ROW = { row: 'Panel_guild_show', mine: 'Panel_guild_my', list: 'ListView_guild_rank', podium: 'Text_player_name',
    head: 'Image_player_head', myHead: 'Image_my_head', value: 'Text_total_num', myValue: 'Text_mytotal_num' };
const TOWER_ROW = { row: 'Panel_layer_show', mine: 'Panel_layer_my', list: 'ListView_layer_rank', podium: 'Text_guild_name',
    head: 'Image_24', myHead: 'Image_24_0', value: 'Text_layers_all', myValue: 'Text_my_layers' };
const BOARDS = {
    POWER: { ...PLAYER_ROW, csb: 'UIFightRank', title: 89 },
    CAMPAIGN: { ...PLAYER_ROW, csb: 'UILevelRank', title: 90, row: 'Panel_level_show', mine: 'Panel_level_my',
        list: 'ListView_level_rank', value: 'Text_level', myValue: 'Text_mylevel' },
    TOWER: { ...TOWER_ROW, csb: 'UITowerRank', title: 81 },
    PURGATORY: { ...TOWER_ROW, csb: 'UITowerRank', title: 172 },
    GRAIL: { ...TOWER_ROW, csb: 'UIWarRank', title: 91 },
    ARENA: { ...PLAYER_ROW, csb: 'UIArenaRank', title: 88 },
    GUILD: { csb: 'UIGuildRank', title: 26, row: 'Panel_guild_show', mine: 'Panel_guild_my', list: 'ListView_guild_rank', podium: 'Text_guild_name' },
    // Bản gốc không có bảng này: mượn khung UIFightRank (QUY ƯỚC Q40)
    BOSS: { ...PLAYER_ROW, csb: 'UIFightRank', signText: 'Tấn Công Thứ Nguyên', valueName: 'Sát thương', valueIcon: false },
};
// Ảnh tiêu đề Tháp Hệ tra theo chữ trên ảnh; hệ không có ảnh đúng tên thì viết bằng chữ
const RACE_TITLES = { 'khoa học': 205, 'ma pháp': 206, 'chiến đấu': 207, 'thần minh': 208, 'ác ma': 209 };

function boardOf(type, name) {
    if (!type.startsWith('RACE_TOWER_')) return BOARDS[type] || BOARDS.POWER;
    const label = String(name || '').replace(/^BXH\s+/i, '');
    const hit = Object.keys(RACE_TITLES).find(k => label.toLowerCase().includes(k));
    return { ...TOWER_ROW, csb: 'UITowerRaceRank', title: hit ? RACE_TITLES[hit] : 0, signText: label };
}

/** g_setPlayerIcon: đầu tướng, khung đang đeo, cấp ở góc trên trái. */
function paintHead(el, who) {
    if (!el) return;
    el.style.backgroundImage = `url('${ICON}HeroHead/${who?.avatarKey || 'herohead_112021'}.png')`;
    const frame = document.createElement('img');
    frame.alt = '';
    frame.src = `${ICON}HeadFrame/headframe_${who?.avatarFrameIcon || 1}.png`;
    frame.onerror = () => frame.remove();
    frame.style.cssText = 'position:absolute;inset:-8px;width:calc(100% + 16px);height:calc(100% + 16px);object-fit:contain;pointer-events:none';
    el.replaceChildren(frame);
    if (who?.level > 0) {
        const lv = document.createElement('div');
        lv.className = 'hvu hvu-text';
        lv.textContent = String(who.level);
        lv.style.cssText = 'left:8px;top:5px;bottom:auto;font-size:18px;color:#fff;text-shadow:-1.5px 0 #000,1.5px 0 #000,0 -1.5px #000,0 1.5px #000';
        el.appendChild(lv);
    }
}

function redDot() {
    const dot = document.createElement('i');
    dot.style.cssText = 'position:absolute;top:-4px;right:-4px;width:20px;height:20px;border-radius:50%;background:radial-gradient(circle at 35% 30%,#ff8b7a,#e01b1b 60%);border:2px solid #fff;pointer-events:none;z-index:5';
    return dot;
}

const measure = document.createElement('canvas').getContext('2d');
/** Tên dài thì thu chữ cho vừa cột, không đè sang cột bên. */
export function fitText(ui, name, text, width) {
    const el = ui.text(name, text);
    if (!el) return el;
    const size = parseFloat(el.style.fontSize || '20');
    measure.font = `${size}px 'HVBV-UTM',sans-serif`;
    const w = measure.measureText(String(text)).width;
    if (w > width) el.style.fontSize = `${Math.max(11, Math.floor(size * width / w))}px`;
    return el;
}

/** Ba hạng đầu là huy hiệu number_1..3, còn lại là số. */
export function paintRank(ui, imgName, textName, rank, unranked = UNRANKED) {
    const medal = rank >= 1 && rank <= 3;
    ui.show(imgName, medal);
    ui.show(textName, !medal);
    if (medal) ui.img(imgName, uiTex(`number_${rank}.png`));
    else ui.text(textName, rank > 0 ? String(rank) : unranked);
}

function setSign(ui, cfg) {
    const el = ui.img('Image_title', cfg.title ? `${ICON}UITitle/title_${cfg.title}.png` : null);
    if (!el || cfg.title) return;
    const t = document.createElement('div');
    t.className = 'hvu hvu-text';
    t.textContent = cfg.signText || 'Bảng Xếp Hạng';
    t.style.cssText = "left:0;bottom:2px;height:44px;font:900 32px 'HVBV-Cafeta','HVBV-UTM',sans-serif;color:#fff;white-space:nowrap;text-shadow:-2px 0 #000,2px 0 #000,0 -2px #000,0 2px #000";
    ui.el('Image_title').replaceChildren(t);
    const left = parseFloat(el.style.left);
    if (left > 80) el.style.left = '60px';
}

function lookPlayer(entry) {
    const id = entry?.guild ? entry.guild.leaderId : entry?.entityId;
    if (!id) return;
    openPlayerDetail({
        playerId: id,
        onSpar: (card) => runSparWithPlayer(card || id, card?.username || entry.guild?.leaderName || entry.name),
    });
}

/** Bục top 3: hình tượng sbody scale 0.3, đứng giữa cạnh đáy Panel_hero, bấm vào để xem chi tiết. */
function paintPodium(ui, cfg, entries, fx, isClosed) {
    for (let i = 1; i <= 3; i++) {
        const pod = ui.el(`Panel_hero_${i}`);
        const slot = pod?.querySelector('[data-n="Panel_hero"]');
        if (!slot) continue;
        const entry = entries[i - 1];
        const name = pod.querySelector(`[data-n="${cfg.podium}"]`);
        ui.text(name, entry ? entry.name : EMPTY_NAME);
        // huy hiệu và tên nằm trên hình tượng, bục nằm dưới
        [name, pod.querySelector('[data-n="Image_rank_icon"]')].forEach(e => { if (e) e.style.zIndex = '3'; });
        if (!entry) continue;
        ui.click(slot, () => lookPlayer(entry));
        if (!fx || !entry.modelId) continue;
        const px = (e, k) => parseFloat(e.style[k] || '0');
        const x = px(pod, 'left') + px(slot, 'left') + px(slot, 'width') / 2;
        const y = px(pod, 'bottom') + px(slot, 'bottom');
        fx.stage.loadData(`sbody_${entry.modelId}`, BODY_DIR)
            .catch(() => fx.stage.loadData(`sanim_${entry.modelId}`))
            .then((data) => { if (!isClosed()) fx.stage.addEffect(data, 'holdon', x, y, { scale: 0.3, loop: true, hold: true, z: 4 }); })
            .catch(() => { /* thiếu file Spine: chỉ còn bục và tên */ });
    }
}

function guildRow(row, entry) {
    fitText(row, 'Text_guild_all_name', entry.name, 150);
    const leader = fitText(row, 'Text_master_all_name', `Trưởng Guild: ${entry.guild?.leaderName || '—'}`, 150);
    if (leader) leader.style.color = 'rgb(185,124,85)';
    row.text('Text_lv_all', entry.level);
    row.text('Text_member_all', `${entry.guild?.memberCount || 0}/${entry.guild?.memberLimit || 0}`);
    row.text('Text_fight_all', entry.valueText);
}

function guildMine(ui, me) {
    ui.text('Text_no_guild', me ? '' : 'Chưa có Guild');
    fitText(ui, 'Text_guild_my_name', me ? me.name : '', 190);
    fitText(ui, 'Text_guild_my_name_0', me ? `Trưởng Guild: ${me.guild?.leaderName || '—'}` : '', 190);
    ui.text('Text_fight_my', me ? me.valueText : '');
}

export async function openRankDetail(type, fallbackTitle = 'Bảng Xếp Hạng') {
    const cfg = boardOf(type, fallbackTitle);
    let fx = null;
    let closed = false;
    const ui = await openHvbvScreen(cfg.csb, { touchClose: true, onClose: () => { closed = true; fx?.dispose(); } });
    setSign(ui, cfg);
    ui.hide(cfg.row);
    ui.hide('Image_no_list');
    ui.hide(cfg.mine);
    if (cfg.valueName) ui.text('Text_des_3', cfg.valueName);
    paintPodium(ui, cfg, [], null, () => closed);

    let detail;
    try {
        detail = await GameApi.getRankBoard(type);
    } catch (e) {
        if (!closed) showToast(e.message || 'Không tải được bảng xếp hạng', true);
        return ui;
    }
    if (closed) return ui;
    const entries = detail.entries || [];
    const isGuild = type === 'GUILD';

    // hàng của tôi: ngoài danh sách thì bản gốc ghi "Chưa vào BXH"
    const me = detail.me;
    ui.show(cfg.mine, true);
    paintRank(ui, 'Image_rank_my', 'Text_rank_my', entries.find(e => e.mine)?.rank || 0);
    if (isGuild) guildMine(ui, me);
    else {
        paintHead(ui.el(cfg.myHead), me);
        fitText(ui, 'Text_my_name', me?.name || '', 190);
        fitText(ui, cfg.myValue, me?.valueText || '0', 180);
        if (cfg.valueIcon === false) ui.hide('Image_25');
    }

    ui.show('Image_no_list', !entries.length);
    fx = entries.some(e => e.rank <= 3 && e.modelId) ? createUiSpineOverlay(ui.el('Panel_action'), 2, 1, { band: [830, 260] }) : null;
    paintPodium(ui, cfg, entries, fx, () => closed);

    const list = ui.el(cfg.list);
    list?.replaceChildren(...entries.map(entry => {
        const row = ui.clone(cfg.row);
        row.img('Image_1', `${ICON}UIRank/rank_black_${Math.min(entry.rank, 4)}.png`);
        paintRank(row, 'Image_rank_all', 'Text_rank_all', entry.rank);
        if (isGuild) guildRow(row, entry);
        else {
            const name = row.el('Text_all_name');
            if (row.el('Text_all_fu')) { // dòng tên server chỉ có ở bảng liên server: ẩn đi và đưa tên về giữa hàng
                row.hide('Text_all_fu');
                name.style.bottom = row.el(cfg.value).style.bottom;
            }
            if (cfg.valueIcon === false) row.hide('Image_24');
            paintHead(row.el(cfg.head), entry);
            fitText(row, 'Text_all_name', entry.name, 190);
            fitText(row, cfg.value, entry.valueText, 200);
            if (entry.entityId) row.click(row.root, () => lookPlayer(entry));
        }
        return row.root;
    }));
    return ui;
}

// =====================================================================
// UIRankReward — thưởng mốc toàn server (TAB_RankReward)
// =====================================================================
async function openAchievers(entries) {
    const ui = await openHvbvScreen('UIRankShow', { touchClose: true });
    ui.hide('Panel_rank');
    ui.el('ListView_1')?.replaceChildren(...entries.map((entry, i) => {
        const row = ui.clone('Panel_rank');
        paintRank(row, 'Image_rank', 'Text_rank_all', i + 1);
        paintHead(row.el('Image_head'), entry);
        row.text('Text_player_name', entry.name);
        row.text('Text_times', entry.scoreLabel);
        if (entry.entityId) row.click('Image_head', () => lookPlayer(entry));
        return row.root;
    }));
}

export async function openRankRewards(boardType, fallbackTitle = 'Thưởng Xếp Hạng', onChanged = null) {
    const ui = await openHvbvScreen('UIRankReward', { touchClose: true });
    ui.hide('Panel_rewardcontent');
    const list = ui.el('ListView_reward');
    let data;
    let entries;
    try {
        const [rewards, board] = await Promise.all([GameApi.getRankRewards(boardType), GameApi.getRankBoard(boardType)]);
        data = rewards;
        entries = board.entries || [];
    } catch (e) {
        showToast(e.message || 'Không tải được thưởng mốc xếp hạng.', true);
        return ui;
    }

    const claim = (m) => withActionLock(async () => {
        try {
            const res = await GameApi.claimRankReward(boardType, m.id);
            data = res.rewards;
            render();
            openRewardModal({
                title: 'Thưởng Bảng Xếp Hạng',
                subtitle: m.description,
                items: [{ icon: `${ICON}Item/item_${res.rewardItemId || 8002}.png`, quality: 4, count: String(res.rewardCount), name: 'Kim Cương' }],
            });
            await refreshState();
            window.dispatchEvent(new Event('hvbv:refresh-rank-dot'));
            if (typeof onChanged === 'function') await onChanged();
        } catch (e) { showToast(e.message || 'Không thể nhận thưởng mốc.', true); }
    });

    function render() {
        list?.replaceChildren(...(data.milestones || []).map(m => {
            const row = ui.clone('Panel_rewardcontent');
            const canClaim = m.unlocked && !m.claimed;
            const reached = entries.filter(e => e.score >= m.targetValue).slice(0, 5);
            row.root.dataset.state = canClaim ? 'ready' : m.claimed ? 'done' : 'wait';
            row.text('Text_achievement', m.description);
            row.show('Text_no', !reached.length);
            row.show('Panel_infor', reached.length > 0);
            if (reached.length) {
                paintHead(row.el('Image_head'), reached[0]);
                row.text('Text_player_name', reached[0].name);
                row.click('Image_head', () => lookPlayer(reached[0]));
                row.click('Button_lookfor', () => openAchievers(reached));
            }
            row.show('Image_get', m.claimed);
            row.show('Image_mask', !canClaim);
            const icon = `${ICON}Item/item_${m.rewardItemId}.png`;
            const cell = { icon, quality: 4, count: m.rewardCount };
            mountItem(row.el('Panel_item'), itemCell(cell));
            if (canClaim) row.el('Panel_item').appendChild(redDot());
            row.click('Panel_item_show', () => (canClaim ? claim(m)
                : openInfoTips({ cell, name: 'Kim Cương', sub: `Số lượng: ${m.rewardCount}`, blocks: [] })));
            return row.root;
        }));
    }
    render();
    // Lua jumpToItem: nhảy tới mốc nhận được đầu tiên, không có thì mốc chưa đạt đầu tiên
    const target = list?.querySelector('[data-state="ready"]') || list?.querySelector('[data-state="wait"]');
    if (target) list.scrollTop = Math.max(0, target.offsetTop - (list.clientHeight - target.offsetHeight) / 2);
    return ui;
}

// =====================================================================
// UIRank — mỗi bảng một thẻ, hiện người đứng đầu
// =====================================================================
const CARDS = [ // thứ tự trong UIRank.lua:onInit
    { type: 'POWER', tex: 1, panel: 'Panel_fight', text: 'Text_fight' },
    { type: 'CAMPAIGN', tex: 2, text: 'Text_level' },
    { type: 'TOWER', tex: 3, text: 'Text_layers', format: v => `Số tầng vượt ải: ${v}` },
    { type: 'GUILD', tex: 4, panel: 'Panel_fight_total', text: 'Text_fight_total' },
    { type: 'ARENA', tex: 5, panel: 'Panel_arena', text: 'Text_arena_num' },
];

export async function openRank() {
    const ui = await openHvbvScreen('UIRank', { touchClose: false });
    ui.click('Button_back', () => ui.close());
    ui.click('Panel_touch', () => ui.close());
    ui.hide('Panel_Tran');
    ui.hide('ListView_rank_0');

    const paintTab = (name, on) => {
        const btn = ui.el(name);
        const plate = btn?.querySelector(':scope > .hvu-s9');
        if (plate) plate.style.borderImageSource = `url('${uiTex(on ? 'common_103.png' : 'common_104.png')}')`;
        const label = btn?.querySelector('[data-n="Text_btn"]');
        if (label) label.style.color = on ? 'rgb(113,49,11)' : 'rgb(242,226,176)';
    };
    paintTab('Button_rank', true);
    paintTab('Button_all_rank', false);
    ui.click('Button_all_rank', () => showToast('Bảng liên server chưa mở: game hiện chỉ có một server.'));

    async function loadRanks() {
        let boards;
        try {
            boards = new Map(((await GameApi.getRanks())?.boards || []).map(b => [b.type, b]));
        } catch (e) {
            showToast(e.message || 'Không tải được bảng xếp hạng', true);
            return;
        }
        ui.el('ListView_rank')?.replaceChildren(...CARDS.filter(c => boards.has(c.type)).map(c => {
            const board = boards.get(c.type);
            const top = board.top1;
            const isGuild = c.type === 'GUILD';
            const card = ui.clone('Panel_Tran');
            card.img('Image_Tran', uiTex(`ui_rank_${c.tex}.png`));
            ['Panel_fight', 'Panel_fight_total', 'Panel_arena', 'Text_level', 'Text_layers'].forEach(n => card.hide(n));
            card.show('Image_guild', isGuild);
            card.show('Image_head', !isGuild);
            fitText(card, 'Text_player_name', top?.name || EMPTY_NAME, 215);
            if (top) {
                if (c.panel) card.show(c.panel, true);
                card.show(c.text, true);
                fitText(card, c.text, c.format ? c.format(top.valueText) : top.valueText, c.panel ? 110 : 200);
            }
            if (!isGuild) {
                paintHead(card.el('Image_head'), top);
                if (top?.entityId) card.click('Panel_head', () => lookPlayer(top));
            }
            const hasBox = REWARD_BOARDS.has(c.type);
            card.show('Button_box', hasBox);
            if (hasBox) {
                if (board.claimableRewards > 0) card.el('Button_box').appendChild(redDot());
                card.click('Button_box', () => openRankRewards(c.type, board.title, loadRanks));
            }
            card.click(card.root, () => openRankDetail(c.type, board.title));
            return card.root;
        }));
    }

    ui.click('Button_rank', loadRanks);
    await loadRanks();
    return ui;
}
