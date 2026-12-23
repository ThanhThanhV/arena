// Classic — Đấu Trường: màn cổng UIArenaMain (Giải Xếp Hạng / Đấu Quán Quân) và Giải Vô Địch Chiến Đấu mỗi ngày.
// Dựng theo UIArenaMain.lua, UIArenaHigh.lua và các popup UIArenaHigh*.lua. Nối /api/original/arena/champion.
import { heroItemCell, itemCell, loadLayout, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { GameApi } from '../core/api.js';
import { openRuleModal } from '../core/confirm.js';
import { fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openBattleStatsModalFromReport, playBattle } from './battle.js';
import { openLine } from './line.js';
import { openShopCentre } from './misc.js';
import { openPlayerDetail } from './player-detail.js';
import { openPlayerHero } from './player-hero.js';
import { fitText, paintRank } from './rank.js';

const ICON = '/classic-game/res/icon/';
const BODY_DIR = '/classic-game/res/sbody/';
const RACE_TEX = { 1: 'common_33.png', 2: 'common_34.png', 3: 'common_35.png', 4: 'common_36.png', 5: 'common_37.png', 6: 'common_32.png', 7: 'common_382.png' };
const LINEUP_CHAMPION = 7;
const BULLET_COLORS = ['#747474', '#20cf9b', '#49C5ff', '#BE69FF', '#F69D1E', '#FF2C5E', '#FFDE00', '#7ac8ff', '#ff91ec', '#ffaf32']; // TAB_BilibiliColor
const RULES = { // TAB_Rule[18]
    title: 'Giải Vô Địch Chiến Đấu',
    sections: [
        ['Quy tắc cơ bản', ['1. Giải Vô Địch Chiến Đấu bao gồm Vòng Loại và Top 32 tạo thành', '2. Mỗi ngày chọn ra Top 128 người chơi trên BXH giải chiến đấu tự động tham đấu', '3. Hình thức thi đấu là kiểu đối kháng 1V1', '4. Nếu trận đấu quá thời gian, phe có tổng sát thương cao hơn sẽ thắng']],
        ['Quy tắc Vòng Loại', ['1. Vòng Loại sẽ mở lúc 21:05, với tổng cộng 6 vòng. Mỗi vòng thi được chia thành giai đoạn chuẩn bị (để thay đổi đội hình), giai đoạn dự đoán (để tham dự đoán) và giai đoạn chiến đấu', '2. Thắng mỗi vòng thi đấu nhận được điểm Vòng Loại, thất bại không nhận điểm', '3. Tổng điểm cuối cùng bằng điểm Vòng Loại thêm tỷ lệ nhất định của điểm Chiến Đấu. Top 32 người chơi có tổng điểm cao nhất sẽ tham gia vào trận đấu Top 32']],
        ['Quy tắc Top 32', ['1. Thi đấu Top 32 bắt đầu sau khi Vòng Loại kết thúc, chia 4 nhóm tiến hành. Hình thức đấu loại trực tiếp, cuối cùng xác định Top 1, Top 2, Top 3', '2. Top 3 được xác định bằng tổng điểm cao nhất trong Top 4.']],
        ['Quy tắc dự đoán', ['1. Mỗi vòng đấu mở dự đoán một trận đấu chỉ định, có thể đặt cược trong giai đoạn dự đoán. Mỗi vòng chỉ đặt cược 1 lần, không thể thay đổi', '2. Bắt đầu mỗi vòng, sẽ phát Xu Dự Đoán dùng để dự đoán', '3. Dự đoán đúng nhận được Xu Dự Đoán theo tỉ lệ cược tương ứng, nếu sai sẽ trừ số Xu Dự Đoán đã cược.', '4. Sau khi giải vô địch chiến đấu kết thúc, Xu Dự Đoán sẽ tự đổi thành Danh Vọng Chiến Đấu dùng để đổi trong Cửa Hàng Điểm']],
        ['Phát thưởng', ['1. Sau khi Giải Vô Địch Chiến Đấu kết thúc dựa vào xếp hạng cuối cùng để gửi thưởng qua thư']],
    ].map(([heading, lines]) => ({ heading, lines })),
};

const headUrl = (modelId) => `${ICON}HeroHead/herohead_${modelId || '112021'}.png`;
const pad = (n) => String(n).padStart(2, '0');
const hms = (ms) => {
    const s = Math.max(0, Math.ceil(ms / 1000));
    return [Math.floor(s / 3600), Math.floor((s % 3600) / 60), s % 60].map(pad).join(':');
};
const dayTime = (ms) => {
    const d = new Date(ms);
    return `${pad(d.getHours())}:${pad(d.getMinutes())} ${pad(d.getDate())}-${pad(d.getMonth() + 1)}`;
};
const heroQuality = (h) => (h.stars >= 10 ? 6 : h.stars >= 6 ? 5 : Math.max(2, Math.min(6, Math.ceil((h.quality || h.stars * 2) / 2))));

/** Tên vòng theo TAB_Describe 1036 / 993 / 992 / 991 / 990 / 989. */
function roundName(stage, round) {
    if (stage === 1) return `Lượt ${round} Vòng Loại`;
    return { 2: ['Top 32', 'Top 16', 'Tứ kết'], 3: ['Bán kết', 'Chung kết'] }[stage]?.[round - 1] || '';
}

let autoPlayed = null; // trận đã tự phát, mở lại màn không phát lần nữa

function remember(key, value) {
    try {
        if (value === undefined) return localStorage.getItem(key);
        localStorage.setItem(key, value);
    } catch { /* chế độ ẩn danh: không nhớ được thì thôi */ }
    return null;
}

async function watch(matchId) {
    await withActionLock(async () => {
        try {
            const res = await GameApi.getChampionReplay(matchId);
            await playBattle(res.report, {
                host: document.getElementById('classicRoot'), ground: res.fightGround, title: res.title,
                playerName: res.atkName, enemyName: res.defName, isReplay: true, nextLabel: 'Xem lại',
            });
        } catch (e) { showToast(e.message || 'Không tải được dữ liệu phát lại.', true); }
    });
}

async function watchStats(matchId) {
    await withActionLock(async () => {
        try {
            const res = await GameApi.getChampionReplay(matchId);
            await openBattleStatsModalFromReport(res.report, { playerName: res.atkName, enemyName: res.defName, onReplay: () => watch(matchId) });
        } catch (e) { showToast(e.message || 'Không tải được số liệu trận đấu.', true); }
    });
}

const openChampionLine = () => openLine({ lineupType: LINEUP_CHAMPION, titleOverride: 'Đội hình Giải Vô Địch' });

// =====================================================================
// UIArenaMain — cổng Đấu Trường
// =====================================================================
/** @param {{page?: 1|2, openQualifying: () => Promise<void>}} opts  page 1 = Giải Xếp Hạng, 2 = Đấu Quán Quân */
export async function openArenaMain({ page = 1, openQualifying }) {
    let timer = 0;
    let fx = null;
    let closed = false;
    let select = page;
    let arena = null;
    let champ = null;
    let offset = 0;
    const ui = await openHvbvScreen('UIArenaMain', {
        touchClose: false,
        onClose: () => { closed = true; clearInterval(timer); fx?.dispose(); },
    });
    ['Image_week_title', 'Button_figure'].forEach(n => ui.hide(n)); // Cài Avatar là của bản khác
    [1, 2, 3].forEach(i => ['Image_honor'].forEach(n => ui.el(`Panel_hero_${i}`)?.querySelector(`[data-n="${n}"]`)?.classList.add('hvu-hide')));
    ui.click('Button_close', () => ui.close());
    ui.click('Button_qualifying', () => change(1));
    ui.click('Button_match', () => change(2));
    ui.click('Button_line', openChampionLine);
    ui.click('Button_rank_show', () => openChampionRank());
    ui.click('Button_tips', () => openRuleModal(RULES));
    ui.click('Button_add', () => enter());
    ui.click('Button_challenge', () => enter());

    async function enter() {
        const to = select;
        await (to === 1 ? openQualifying() : openChampion({ openQualifying }));
        ui.close();
    }

    function change(next) {
        if (select === next) return;
        select = next;
        load();
    }

    async function load() {
        try {
            if (select === 1) arena = await GameApi.getOriginalArena();
            else {
                champ = await GameApi.getChampion();
                offset = champ.serverNow - Date.now();
            }
        } catch (e) { showToast(e.message || 'Không tải được Đấu Trường', true); }
        if (!closed) draw();
    }

    function draw() {
        const match = select === 2;
        ui.img('Button_qualifying', uiTex(match ? 'ui_arenamain_1.png' : 'ui_arenamain_2.png'));
        ui.img('Button_match', uiTex(match ? 'ui_arenamain_4.png' : 'ui_arenamain_3.png'));
        ui.show('Button_add', !match);
        ui.show('Button_line', match);
        ui.show('Button_rank_show', match);
        ui.text('Text_challenge', match ? 'Vào' : 'Khiêu chiến');
        ui.text('Text_next_3', 'Chú ý: Kết thúc mùa đấu sẽ phát thưởng XH qua thư');
        if (match && champ) {
            const running = champ.state === 'RUNNING';
            ui.text('Text_integral', `Lịch thi đấu: ${running ? `${roundName(champ.stage, champ.round)} #C(#43F643)Đang tiến hành` : '#C(#43F643)Chưa mở'}`);
            ui.text('Text_myrank', `Xếp hạng: ${champ.me.rank || 'Không có xếp hạng'}`);
            ui.text('Text_useitem', `Xếp hạng cao nhất: #C(#00D300)${champ.me.bestRank || 'Không có xếp hạng'}`);
            ui.text('Text_next_3', 'Mở lúc 21:05 mỗi ngày, thưởng gửi qua thư');
        } else if (!match && arena) {
            ui.text('Text_integral', `Điểm: ${arena.score}`);
            ui.text('Text_myrank', `Xếp hạng: ${arena.rank}`);
            ui.text('Text_useitem', `Vé chiến đấu: #C(#00D300)${fmtCompact(arena.ticketsOwned)}`);
        }
        const top = match ? champ?.top || [] : (arena?.leaderboard || []).filter(p => p.rank <= 3).map(p => ({
            rank: p.rank, key: p.targetKey, playerId: p.realPlayer ? Number(String(p.targetKey).replace('PLAYER_', '')) : null,
            name: p.name, headModelId: p.headModelId, praised: p.praised || !p.canPraise, self: p.isSelf,
        }));
        ui.text('Text_worships', 'Lượt like: ');
        ui.text('Text_worships_num', String((match ? champ?.praiseLeft : arena?.praiseLeftToday) ?? 0));
        drawTop(top, match);
        tick();
    }

    function drawTop(top, match) {
        fx?.dispose();
        fx = createUiSpineOverlay(ui.el('Panel_root'), 2, 1, { band: [430, 480] });
        for (let i = 1; i <= 3; i++) {
            const pod = ui.el(`Panel_hero_${i}`);
            const q = (n) => pod.querySelector(`[data-n="${n}"]`);
            const p = top.find(x => x.rank === i);
            const name = q('Text_hero_name');
            const btn = q('Button_click');
            ui.show(q('Text_none'), !p);
            ui.show(name, Boolean(p));
            ui.show(btn, Boolean(p));
            [name, btn, q('Image_rank_icon')].forEach(e => { e.style.zIndex = '3'; });
            if (!p) continue;
            fitText(ui, name, p.name, 180);
            ui.text(q('Text_click'), match ? String(p.praise) : 'Thích');
            btn.style.filter = p.praised || p.self ? 'grayscale(1)' : '';
            ui.click(btn, () => praise(p, match));
            const slot = q('Panel_hero');
            if (p.playerId) ui.click(slot, () => openPlayerDetail({ playerId: p.playerId }));
            if (!fx || !p.headModelId) continue;
            const px = (e, k) => parseFloat(e.style[k] || '0');
            const x = px(pod, 'left') + px(slot, 'left') + px(slot, 'width') / 2;
            const y = px(pod, 'bottom') + px(slot, 'bottom');
            const layer = fx;
            layer.stage.loadData(`sbody_${p.headModelId}`, BODY_DIR)
                .catch(() => layer.stage.loadData(`sanim_${p.headModelId}`))
                .then((data) => { if (!closed && fx === layer) layer.stage.addEffect(data, 'holdon', x, y, { scale: 0.34, loop: true, hold: true, z: 4 }); })
                .catch(() => { /* thiếu file Spine: để trống bục */ });
        }
    }

    function praise(p, match) {
        if (p.self) { showToast('Không thể nhấn like cho bản thân', true); return; }
        if (p.praised) { showToast('Lượt like hôm nay đã dùng hết', true); return; }
        withActionLock(async () => {
            try {
                const res = match ? await GameApi.praiseChampion(p.key) : await GameApi.praiseOriginalArena(p.key);
                if (match) champ = res.overview; else arena = res.overview;
                draw();
                showToast(`${res.message} (${(res.rewards || []).map(x => `${x.name} ×${x.count}`).join(' • ')})`);
                await refreshState();
            } catch (e) { showToast(e.message || 'Không thể tán dương.', true); }
        });
    }

    let asked = 0;
    function tick() {
        const now = Date.now() + offset;
        if (select === 1) {
            ui.text('Text_times', arena ? `Mùa kết thúc sau: #C(#00D300)${Math.ceil((arena.seasonEndsInSeconds || 0) / 3600)} giờ` : '');
        } else if (champ) {
            const running = champ.state === 'RUNNING';
            const end = running ? champ.endsAt : champ.startsAt;
            ui.text('Text_times', `Thời gian giải đấu: ${dayTime(champ.startsAt)} #C(#00D300)(${running ? 'Kết thúc sau' : 'Mở sau'}: ${hms(end - now)})`);
            const stale = now >= (running ? champ.sectionEndsAt : champ.startsAt) + 1200;
            if (stale && Date.now() - asked > 4000) { asked = Date.now(); load(); }
        }
    }
    timer = setInterval(tick, 1000);
    draw();
    await load();
    return ui;
}

// =====================================================================
// UIArenaHigh — Giải Vô Địch Chiến Đấu
// =====================================================================
export async function openChampion({ openQualifying = null } = {}) {
    let ov = null;
    let offset = 0;
    let tab = 1;
    let closed = false;
    let bracket = [];
    let group = 0;
    let topView = false;
    let shown = null; // trận đang hiện ở Panel_compete
    let looking = false; // đang xem một trận mở từ nhánh đấu
    let lastBullet = 0;
    let bulletsOn = true;
    let asked = 0;
    const timers = [];
    const heroLayout = await loadLayout('ItemHero').catch(() => null);
    const ui = await openHvbvScreen('UIArenaHigh', { touchClose: false, onClose: () => { closed = true; timers.forEach(clearInterval); } });
    const PANELS = ['Panel_title', 'Panel_wait', 'Panel_no_compete', 'Panel_compete', 'Panel_race', 'Panel_rank', 'Button_riddle', 'Button_challenge', 'Panel_infor', 'Panel_move'];
    const TABS = ['Button_compete', 'Button_guessing', 'Button_race', 'Button_rank'];
    const now = () => Date.now() + offset;

    ui.text('Text_compete', 'Thi đấu');
    ['Text_contown', 'Text_des'].forEach(n => { const e = ui.el(n); if (e) e.style.textShadow = 'none'; });
    ['Panel_match_show', 'Panel_match_fight', 'Panel_player_infor', 'Panel_rank_show', 'Panel_bili_show', 'Button_look'].forEach(n => ui.hide(n));
    TABS.forEach((n, i) => ui.click(n, () => { if (tab !== i + 1) { tab = i + 1; looking = false; draw(); } }));
    ui.click('Button_close', async () => {
        if (openQualifying) await openArenaMain({ page: 2, openQualifying });
        ui.close();
    });
    ui.click('Button_shop', () => openShopCentre('arena'));
    ui.click('Button_tips', () => openRuleModal(RULES));
    ui.click('Button_challenge', openChampionLine);
    ui.click('Button_riddle', () => openRecords(true));
    ui.click('Button_notes', () => openRecords(false));
    ui.click('Button_reward', openChampionRewards);
    ui.click('Button_match_show', () => { topView = false; drawRace(); });
    ui.click('Button_match_top', () => { topView = true; drawRace(); });
    ui.click('Button_left', () => { group = Math.max(0, group - 1); drawRace(); });
    ui.click('Button_right', () => { group = Math.min(3, group + 1); drawRace(); });
    ui.click('Button_vote_blue', () => vote(true));
    ui.click('Button_vote_red', () => vote(false));
    ui.click('Button_video', () => shown && watch(shown.id));
    ui.click('Button_write', () => openBulletInput((list) => fly(list)));
    ui.click('Button_barrage', () => {
        bulletsOn = !bulletsOn;
        ui.show('Panel_bilibili', bulletsOn);
        ui.el('Button_barrage').style.filter = bulletsOn ? '' : 'grayscale(1) brightness(.6)';
    });
    const sky = ui.el('Panel_bilibili');
    if (sky) Object.assign(sky.style, { overflow: 'hidden', pointerEvents: 'none', zIndex: '20' });
    let drawerOpen = true;
    ui.click('Button_detain', () => {
        drawerOpen = !drawerOpen;
        ui.show('Panel_move', drawerOpen);
        ui.el('Button_detain').style.transform = drawerOpen ? '' : 'scaleX(-1)';
    });

    async function load() {
        asked = Date.now();
        try {
            const next = await GameApi.getChampion();
            if (closed) return;
            const before = ov;
            ov = next;
            offset = ov.serverNow - Date.now();
            draw();
            // đang xem lúc hết giải, hoặc mình có dự mà vào lại sau khi giải đã xong
            if (ov.state === 'WAIT' && (before?.state === 'RUNNING' || (!before && ov.me.entrant))) showResult(ov);
            autoPlay();
        } catch (e) { showToast(e.message || 'Không tải được Giải Vô Địch', true); }
    }

    /** UIArenaHigh.lua isPlayFight: bắt đầu giai đoạn thi đấu thì phát trận đang xem. */
    function autoPlay() {
        if (ov.state !== 'RUNNING' || ov.section !== 3 || looking || document.querySelector('.cb-root')) return;
        const id = tab === 1 ? ov.myMatchId : tab === 2 ? ov.guess?.id : null;
        if (!id || autoPlayed === id || (tab === 1 && shown?.id !== id) || now() > ov.revealAt || document.querySelectorAll('.hvu-overlay').length > 1) return;
        autoPlayed = id;
        watch(id);
    }

    function draw() {
        if (!ov) return;
        PANELS.forEach(n => ui.hide(n));
        TABS.forEach((n, i) => {
            const on = tab === i + 1;
            ui.img(n, uiTex(on ? 'ui_arenahigh_1.png' : 'ui_arenahigh_2.png'));
            const t = ui.el(['Text_compete', 'Text_guessing', 'Text_race', 'Text_rank'][i]);
            if (t) t.style.color = on ? 'rgb(113,49,11)' : 'rgb(242,226,176)';
        });
        const running = ov.state === 'RUNNING';
        ui.show('Button_detain', tab !== 4);
        ui.show('Panel_move', tab !== 4 && drawerOpen);
        ui.show('Panel_title', tab !== 4);
        ui.show('Button_notes', tab === 1);
        if (tab === 1) {
            ui.show('Button_challenge');
            if (!running) ui.show('Panel_wait');
            else if (ov.me.entrant && ov.myMatchId) drawMatch(ov.myMatchId);
            else showNote('Người chơi cần đạt xếp hạng Top 128 đấu trường mới có thể tham gia, tiếp tục cố gắng nhé');
        } else if (tab === 2) {
            ui.show('Button_riddle');
            if (running && ov.guess) {
                drawCompete(ov.guess);
                ui.show('Panel_infor');
                drawInfo();
            } else showNote('Giải vô địch lần này đã kết thúc');
        } else if (tab === 3) {
            ui.show('Button_riddle');
            ui.show('Panel_race');
            loadRace();
        } else {
            ui.show('Panel_rank');
            drawRank();
        }
        tick();
    }

    function showNote(text) {
        ui.show('Panel_no_compete');
        const t = ui.text('Text_no_compete', text);
        if (t) Object.assign(t.style, { whiteSpace: 'normal', justifyContent: 'center', textAlign: 'center' });
    }

    async function drawMatch(id) {
        try {
            const v = await GameApi.getChampionMatch(id);
            if (closed || !(looking ? shown?.id === id || shown === null : tab === 1)) return;
            drawCompete(v);
            autoPlay();
        } catch (e) { showToast(e.message || 'Không tải được trận đấu', true); }
    }

    // ------------------------------------------------ Panel_compete
    function drawCompete(v) {
        shown = v;
        ui.show('Panel_compete');
        drawSide('Panel_blue_line', v.atk, 1);
        drawSide('Panel_red_line', v.def, 10);
        const known = v.atkWin != null;
        ui.show('Image_vs', !v.replay);
        ui.show('Button_video', v.replay);
        [['Panel_blue_line', v.atkWin === true], ['Panel_red_line', v.atkWin === false]].forEach(([n, win]) => {
            const img = ui.el(n).querySelector('[data-n="Image_result"]');
            ui.show(img, known);
            if (known) ui.img(img, uiTex(win ? 'common_244.png' : 'common_245.png'));
        });
    }

    function drawSide(panel, f, firstSlot) {
        const box = ui.el(panel);
        const q = (n) => box.querySelector(`[data-n="${n}"]`);
        const headEl = q('Image_head');
        ui.img(headEl, headUrl(f.headModelId));
        if (f.playerId) ui.click(headEl, () => openPlayerDetail({ playerId: f.playerId }));
        else headEl.onclick = null;
        fitText(ui, q('Text_player_name'), f.name, 180);
        ui.text(q('Text_player_lv'), `Lv.${f.level}`);
        ui.text(q('Text_power_num'), fmtCompact(f.power));
        ui.img(q('Image_array'), uiTex(`ui_linearray_${f.formationId || 1}.png`));
        ui.show(q('Panel_artifact'), Boolean(f.artifactIcon));
        if (f.artifactIcon) ui.img(q('Panel_artifact'), `${ICON}Magic/magic_${f.artifactIcon}.png`);
        const help = q(firstSlot === 1 ? 'Panel_my_help' : 'Panel_other_help');
        help.replaceChildren();
        for (let i = 0; i < 9; i++) q(`Panel_hero_line_${firstSlot + i}`).replaceChildren();
        f.heroes.forEach((h) => {
            const host = h.relief ? help : q(`Panel_hero_line_${firstSlot + h.cell}`);
            if (!host) return;
            const cell = heroItemCell(heroLayout, {
                icon: headUrl(h.modelId), quality: heroQuality(h), raceTex: RACE_TEX[h.race], level: h.level, stars: h.stars, relief: h.relief,
                size: h.relief ? 60 : 77,
            });
            cell.title = `${h.name} • Lv.${h.level} • ${h.stars}★`;
            mountItem(host, cell);
            if (f.playerId && h.instanceId) ui.click(host, () => openPlayerHero(f.playerId, h.instanceId));
        });
    }

    // ------------------------------------------------ dự đoán
    function drawInfo() {
        const g = ov.guess;
        fitText(ui, 'Text_name_blue', g.atk.name, 200);
        fitText(ui, 'Text_name_red', g.def.name, 200);
        ui.text('Text_odds_blue', `Tỉ lệ cược: ${g.atkOdds / 10000}`);
        ui.text('Text_odds_red', `Tỉ lệ cược: ${g.defOdds / 10000}`);
        const sum = g.atk.power + g.def.power;
        ui.bar('LoadingBar_blue', sum ? (g.atk.power / sum) * 100 : 50);
        ui.img('Image_guess_icon', `${ICON}Item/item_8029.png`);
        ui.text('Text_guess_des', 'Có thể đoán:');
        ui.text('Text_guess_num', String(ov.chips));
        const mine = ov.myGuess;
        ui.text('Text_vote_blue', mine?.pickAtk === true ? 'Đã đặt cược' : 'Dự đoán');
        ui.text('Text_vote_red', mine?.pickAtk === false ? 'Đã đặt cược' : 'Dự đoán');
    }

    async function vote(atk) {
        if (ov.section !== 2) { showToast('Giai đoạn hiện tại không thể dự đoán', true); return; }
        if (ov.myGuess) { showToast('Đã dự đoán', true); return; }
        if (ov.chips < 10) { showToast('Xu Dự Đoán không đủ', true); return; }
        await openGuessCost(ov, atk, (next) => { ov = next; offset = ov.serverNow - Date.now(); draw(); });
    }

    // ------------------------------------------------ nhánh đấu
    async function loadRace() {
        try {
            bracket = await GameApi.getChampionBracket();
            if (!closed && tab === 3) drawRace();
        } catch (e) { showToast(e.message || 'Không tải được nhánh đấu', true); }
    }

    function drawRace() {
        const top = topView;
        const host = ui.el('PageView_match');
        const wrap = ui.clone(top ? 'Panel_match_top' : 'Panel_match_show');
        ui.hide('Panel_match_top');
        host.replaceChildren(wrap.root);
        Object.assign(wrap.root.style, { left: '0px', bottom: '0px' });
        ui.img('Button_match_show', uiTex(top ? 'ui_arenahigh_20.png' : 'ui_arenahigh_19.png'));
        ui.img('Button_match_top', uiTex(top ? 'ui_arenahigh_21.png' : 'ui_arenahigh_22.png'));
        ui.show('Text_group', !top);
        ui.text('Text_group', `Nhóm ${'ABCD'[group]}`);
        ui.show('Button_left', !top);
        ui.show('Button_right', !top);
        ui.el('Button_left').style.filter = group === 0 ? 'grayscale(1)' : '';
        ui.el('Button_right').style.filter = group === 3 ? 'grayscale(1)' : '';
        // Panel_match_show: 1–4 = Top 32, 5–6 = Top 16, 7 = Tứ kết. Panel_match_top: 1–2 = Bán kết, 3 = Chung kết
        const at = new Map();
        bracket.filter(m => (top ? m.stage === 3 : m.stage === 2 && m.group === group))
            .forEach(m => at.set((top ? [0, 2] : [0, 4, 6])[m.round - 1] + m.slot + 1, m));
        for (let i = 1; i <= (top ? 3 : 7); i++) {
            const m = at.get(i);
            [['left', true], ['right', false]].forEach(([side, atk]) => {
                const slot = wrap.el(`Panel_player_${side}_${i}`);
                const card = ui.clone('Panel_player_infor');
                Object.assign(card.root.style, { left: '0px', bottom: '0px' });
                fitText(card, 'Text_fight_player', m ? (atk ? m.atkName : m.defName) : '???', 140);
                const won = m?.atkWin == null ? null : m.atkWin === atk;
                card.img('Image_condition', uiTex(won == null ? 'ui_arenahigh_4.png' : won ? 'ui_arenahigh_3.png' : 'ui_arenahigh_5.png'));
                if (m && (atk ? m.atkSelf : m.defSelf)) card.root.style.filter = 'drop-shadow(0 0 6px #ffe27a)';
                slot.replaceChildren(card.root);
                const line = i === 7 ? 'Image_line' : `Image_line_${side}_${i}`;
                if (i !== 7) wrap.show(line, won === true);
                else wrap.show(line, won != null);
            });
            wrap.show(`Button_lookup_${i}`, Boolean(m));
            if (m) wrap.click(`Button_lookup_${i}`, () => look(m.id));
        }
        if (top) {
            const last = at.get(3);
            const done = last?.atkWin != null;
            wrap.show('Panel_winner', done);
            wrap.show('Button_lookup_3', Boolean(last) && !done);
            if (done) {
                wrap.img('Image_hero_head', headUrl(last.atkWin ? last.atkHead : last.defHead));
                wrap.click('Panel_winner', () => look(last.id));
            }
        }
    }

    function look(id) {
        looking = true;
        shown = null;
        ui.hide('Panel_race');
        drawMatch(id);
    }
    ui.el('Panel_compete')?.addEventListener('click', (ev) => { // UIArenaHigh.closeCompete: chạm nền để về nhánh đấu
        if (!looking || ev.target.closest('.hvu-clickable') !== null) return;
        looking = false;
        ui.hide('Panel_compete');
        ui.show('Panel_race');
    });

    // ------------------------------------------------ xếp hạng
    async function drawRank() {
        let rows = [];
        try { rows = await GameApi.getChampionRank(); } catch (e) { showToast(e.message || 'Không tải được xếp hạng', true); }
        if (closed || tab !== 4) return;
        ui.show('Image_no_list', !rows.length);
        fillRank(ui, ui.el('ListView_rank'), 'Panel_rank_show', rows);
        const me = rows.find(r => r.self);
        paintRank(ui, 'Image_rank_all_my', 'Text_rank_all_my', me?.rank || 0, '-');
        ui.img('Image_rankhead_my', headUrl(me?.headModelId || state.data?.profile?.avatarModelId));
        ui.text('Text_rankpower_my_num', fmtCompact(me?.power || 0));
        fitText(ui, 'Text_rank_my_name', me?.name || state.data?.profile?.username || '', 200);
        ui.hide('Button_clickit_my');
        ui.text('Text_tryouts', `Điểm Vòng Loại: ${me?.score || 0}`);
    }

    // ------------------------------------------------ đồng hồ
    function tick() {
        if (!ov) return;
        if (ov.state === 'RUNNING') {
            const label = ['', 'Giai đoạn chuẩn bị', 'Giai đoạn dự đoán', 'Giai đoạn thi đấu'][ov.section];
            ui.text('Text_bout', looking && shown ? roundName(shown.stage, shown.round) : roundName(ov.stage, ov.round));
            ui.text('Text_stage', `${label}: ${hms(ov.sectionEndsAt - now()).slice(3)}`);
            ui.show('Text_stage');
        } else {
            ui.text('Text_bout', `Giải Vô Địch lần sau ${dayTime(ov.startsAt)}`);
            ui.hide('Text_stage');
            ui.text('Text_no_open', 'Giải Vô Địch lần này vẫn chưa bắt đầu');
            ui.text('Text_contown', `#C(#AF4E00)Đếm ngược thời gian mở: #C(#00AA3C)${hms(ov.startsAt - now())}`);
            ui.text('Text_des', '#C(#AF4E00)Người chơi xếp hạng #C(#00AA3C)Top 128#C(#AF4E00) đấu trường sẽ tự động tham gia');
            ui.text('Text_time', '');
        }
        const edge = ov.state === 'RUNNING' ? (ov.revealAt && ov.serverNow < ov.revealAt ? ov.revealAt : ov.sectionEndsAt) : ov.startsAt;
        if (now() >= edge + 600 && Date.now() - asked > 2000) load();
    }

    // ------------------------------------------------ bình luận chạy
    function fly(list) {
        if (closed || !sky) return;
        list.filter(b => b.id > lastBullet).forEach((b, i) => {
            lastBullet = Math.max(lastBullet, b.id);
            const node = ui.clone('Panel_bili_show');
            const text = node.text('Text_bilibili', b.text);
            node.hide('Image_select'); // viền dòng của mình vẽ bằng CSS vì ảnh gốc co theo độ dài chữ
            Object.assign(text.style, { color: BULLET_COLORS[b.id % BULLET_COLORS.length], position: 'relative', left: '0', bottom: '0' });
            Object.assign(node.root.style, { left: '720px', bottom: `${20 + ((b.id * 137) % 720)}px`, width: 'auto', whiteSpace: 'nowrap', padding: '0 10px' });
            if (b.self) node.root.style.border = '2px solid #ffe27a';
            sky.appendChild(node.root);
            const w = node.root.offsetWidth;
            node.root.animate([{ transform: 'translateX(0)' }, { transform: `translateX(${-720 - w}px)` }], { duration: 7000 + (b.id % 5) * 600, delay: Math.min(i, 20) * 700, fill: 'backwards' })
                .finished.then(() => node.root.remove(), () => node.root.remove());
        });
    }
    const pollBullets = async () => {
        if (document.hidden || document.querySelector('.cb-root')) return;
        try { fly(await GameApi.getChampionBullets(lastBullet)); } catch { /* mất mạng: lượt sau thử lại */ }
    };

    await load();
    timers.push(setInterval(tick, 500), setInterval(pollBullets, 5000));
    pollBullets();
    return ui;
}

function fillRank(ui, list, rowName, rows) {
    list?.replaceChildren(...rows.map((r) => {
        const row = ui.clone(rowName);
        paintRank(row, 'Image_rank_all', 'Text_rank_all', r.rank);
        row.img('Image_rankhead', headUrl(r.headModelId));
        row.text('Text_rankpower_num', fmtCompact(r.power));
        fitText(row, 'Text_rank_name', r.name, 200);
        row.hide('Button_clickit');
        row.text('Text_tryouts_my', `#C(#5F4A2F)Điểm Vòng Loại: #C(#00AA3C)${r.score}`);
        if (r.playerId) row.click(row.root, () => openPlayerDetail({ playerId: r.playerId }));
        return row.root;
    }));
}

// =====================================================================
// Các popup UIArenaHigh*
// =====================================================================
async function openChampionRank() {
    const ui = await openHvbvScreen('UIArenaHighRank', { touchClose: true });
    ui.hide('Panel_rank_show');
    ui.text('Text_des_3', 'Điểm');
    let rows = [];
    try { rows = await GameApi.getChampionRank(); } catch (e) { showToast(e.message || 'Không tải được xếp hạng', true); }
    ui.show('Image_no_list', !rows.length);
    fillRank(ui, ui.el('ListView_rank'), 'Panel_rank_show', rows);
    const me = rows.find(r => r.self);
    paintRank(ui, 'Image_rank_all_my', 'Text_rank_all_my', me?.rank || 0, '-');
    ui.img('Image_rankhead_my', headUrl(me?.headModelId || state.data?.profile?.avatarModelId));
    ui.text('Text_rankpower_my_num', fmtCompact(me?.power || 0));
    fitText(ui, 'Text_rank_my_name', me?.name || state.data?.profile?.username || '', 200);
    ui.hide('Button_clickit_my');
    ui.text('Text_tryouts', `Điểm Vòng Loại: ${me?.score || 0}`);
}

async function openChampionRewards() {
    const ui = await openHvbvScreen('UIArenaHighReward', { touchClose: true });
    ['Panel_get_item', 'Panel_goods'].forEach(n => ui.hide(n));
    let rows = [];
    try { rows = await GameApi.getChampionRewards(); } catch (e) { showToast(e.message || 'Không tải được thưởng', true); }
    ui.el('ListView_rank_reward')?.replaceChildren(...rows.map((r) => {
        const row = ui.clone('Panel_get_item');
        paintRank(row, 'Image_rank', 'Text_rank', r.rankMin);
        if (r.rankMin > 3) row.text('Text_rank', `${r.rankMin}-${r.rankMax}`);
        row.el('ListView_reward')?.replaceChildren(...r.items.map((it) => {
            const cell = itemCell({ icon: `${ICON}Item/item_${it.icon}.png`, quality: it.quality, count: it.count > 1 ? fmtCompact(it.count) : '' });
            Object.assign(cell.style, { position: 'relative', marginRight: '10px' });
            cell.title = `${it.name} ×${it.count}`;
            return cell;
        }));
        return row.root;
    }));
}

/** guess = true: ghi chép dự đoán (UIArenaHighGuess), false: ghi chép thi đấu (UIArenaHighRecords). */
async function openRecords(guess) {
    const ui = await openHvbvScreen(guess ? 'UIArenaHighGuess' : 'UIArenaHighRecords', { touchClose: true });
    ui.hide('Panel_guild_show');
    let rows = [];
    try { rows = guess ? await GameApi.getChampionGuesses() : await GameApi.getChampionLogs(); } catch (e) { showToast(e.message || 'Không tải được ghi chép', true); }
    ui.show('Image_no_list', !rows.length);
    ui.el('ListView_mu_video')?.replaceChildren(...rows.map((m) => {
        const row = ui.clone('Panel_guild_show');
        row.img('Image_player_head', headUrl(m.atkHead));
        row.img('Image_player_head_other', headUrl(m.defHead));
        fitText(row, 'Text_player_name', m.atkName, 130);
        fitText(row, 'Text_player_name_other', m.defName, 130);
        row.show('Image_win', m.atkWin === true);
        row.show('Image_otherwin', m.atkWin === false);
        const name = roundName(m.stage, m.round);
        if (guess) {
            row.hide('Panel_round_get');
            const box = row.el('Panel_betting');
            if (box) box.style.bottom = row.el('Panel_round_get').style.bottom;
            // nhãn tiếng Việt dài hơn bản gốc: đẩy phần giá trị sang phải
            row.el('Text_betting_player').style.left = '146px';
            row.el('Image_betting_icon').style.left = '132px';
            row.el('Text_betting_num').style.left = '166px';
            const settled = m.guess.award != null && m.atkWin != null;
            row.text('Text_betting_round', name);
            row.text('Text_betting_des', 'Đặt cược:');
            fitText(row, 'Text_betting_player', m.guess.pickAtk ? m.atkName : m.defName, 84);
            row.img('Image_betting_icon', `${ICON}Item/item_8029.png`);
            row.text('Text_betting_num_0', !settled || m.guess.award === 0 ? (settled ? 'Mất đi:' : 'Đã đặt:') : 'Nhận:');
            row.text('Text_betting_num', String(settled && m.guess.award > 0 ? m.guess.award : m.guess.amount));
        } else {
            row.show('Panel_round', m.stage === 1);
            row.show('Text_race', m.stage !== 1);
            row.text('Text_race', name);
            row.text('Text_fight_round', name);
            row.text('Text_fight_intger', `Điểm nhận được: ${m.score}`);
        }
        ['Button_video', 'Button_new'].forEach(n => row.show(n, m.replay));
        row.click('Button_video', () => watch(m.id));
        row.click('Button_new', () => watchStats(m.id));
        return row.root;
    }));
}

async function openGuessCost(ov, atk, onDone) {
    const ui = await openHvbvScreen('UIArenaHighGuessCost', { touchClose: true });
    const side = atk ? ov.guess.atk : ov.guess.def;
    const odds = (atk ? ov.guess.atkOdds : ov.guess.defOdds) / 10000;
    const max = Math.floor(Math.min(ov.chips, ov.maxBet) / 10);
    let n = 1;
    ['Image_coin', 'Image_26', 'Image_26_0'].forEach(i => ui.img(i, `${ICON}Item/item_8029.png`));
    ui.el('Image_26').style.left = '222px'; // chữ "Có thể đoán" tiếng Việt dài hơn bản gốc
    ui.el('Text_cost_num').style.left = '268px';
    fitText(ui, 'Text_player_name', side.name, 260);
    ui.text('Text_cost_num', String(ov.chips));
    const track = ui.el('Panel_slippage');
    const knob = ui.el('Button_slippage');
    const left = parseFloat(track.style.left);
    const width = parseFloat(track.style.width);
    const half = parseFloat(knob.style.width) / 2;
    const draw = () => {
        ui.text('Text_coin_num', String(n * 10));
        ui.text('Text_get_num', String(Math.floor(n * 10 * odds)));
        ui.bar('LoadingBar_slippage', (n / max) * 100);
        knob.style.left = `${left + (n / max) * width - half}px`;
        ui.el('Button_minus').style.filter = n <= 1 ? 'grayscale(1)' : '';
        ['Button_add', 'Button_max'].forEach(b => { ui.el(b).style.filter = n >= max ? 'grayscale(1)' : ''; });
    };
    const set = (v) => { n = Math.max(1, Math.min(max, v)); draw(); };
    ui.click('Button_minus', () => set(n - 1));
    ui.click('Button_add', () => set(n + 1));
    ui.click('Button_max', () => set(max));
    knob.style.pointerEvents = 'auto';
    knob.style.touchAction = 'none';
    knob.onpointerdown = (ev) => {
        knob.setPointerCapture(ev.pointerId);
        knob.onpointermove = (e) => {
            const r = track.getBoundingClientRect();
            set(Math.round(((e.clientX - r.left) / r.width) * max));
        };
        knob.onpointerup = () => { knob.onpointermove = null; };
    };
    ui.click('Button_Close', () => ui.close());
    ui.click('Button_Sure', () => withActionLock(async () => {
        try {
            const next = await GameApi.guessChampion(ov.guess.id, atk, n * 10);
            showToast('Dự đoán thành công');
            ui.close();
            onDone(next);
        } catch (e) { showToast(e.message || 'Không dự đoán được', true); }
    }));
    draw();
}

async function openBulletInput(onSent) {
    const ui = await openHvbvScreen('UIArenaHighBili', { touchClose: true });
    const field = ui.el('TextField_notice_des');
    const input = document.createElement('textarea');
    input.maxLength = 40;
    input.placeholder = 'Nhập bình luận';
    input.style.cssText = 'position:absolute;inset:0;width:100%;height:100%;resize:none;border:0;outline:0;background:transparent;font:700 22px HVBV-UTM,sans-serif;color:#474746;pointer-events:auto';
    field.textContent = '';
    field.appendChild(input);
    field.style.pointerEvents = 'auto';
    ui.img('Image_cost_coin', `${ICON}Item/item_8001.png`);
    ui.text('Text_cost_coin', '500');
    ui.click('Button_sure', () => withActionLock(async () => {
        try {
            const list = await GameApi.sendChampionBullet(input.value);
            ui.close();
            onSent(list);
            await refreshState();
        } catch (e) { showToast(e.message || 'Không gửi được', true); }
    }));
    setTimeout(() => input.focus(), 50);
}

/** Hết giải: bảng thành tích của mình (UIArenaHighSettle) rồi Top 3 (UIArenaHighWiner). Mỗi kỳ hiện một lần. */
async function showResult(ov) {
    const key = `hvbv_champion_result_${ov.tournamentId}`;
    if (!ov.top?.length || remember(key)) return;
    remember(key, '1');
    const winners = async () => {
        const ui = await openHvbvScreen('UIArenaHighWiner', { touchClose: true });
        ov.top.forEach((p) => {
            const box = ui.el(`Panel_${p.rank}`);
            const q = (n) => box.querySelector(`[data-n="${n}"]`);
            ui.img(q('Image_head'), headUrl(p.headModelId));
            ui.text(q('Text_lv'), String(p.level));
            fitText(ui, q('Text_player_name'), p.name, 170);
        });
        ui.text('Text_times', `Thời gian thi đấu: ${ov.playDay.split('-').reverse().join('-')} 21:05`);
        const fx = createUiSpineOverlay(ui.el('Panel_action'), 5);
        fx?.play(96, 360, 850, { anim: 'animation', hold: true });
        const close = ui.close;
        ui.close = () => { fx?.dispose(); close(); };
    };
    if (!ov.me.entrant || !ov.me.fights) { await winners(); return; }
    const ui = await openHvbvScreen('UIArenaHighSettle', { touchClose: true });
    ui.text('Text_rank_num', String(ov.me.rank));
    ui.text('Text_matches_num', String(ov.me.fights));
    ui.text('Text_win_num', String(ov.me.wins));
    ui.text('Text_player_win', `Chúc mừng #C(#00AA3C)${state.data?.profile?.username || ''}`);
    const close = ui.close;
    ui.close = () => { close(); winners(); };
}

// =====================================================================
// Nhắc giờ: UIArenaHighTips (TAB_MainReminder[5001])
// =====================================================================
const REMIND_BEFORE = 5 * 60 * 1000; // 21:00, trước giờ mở 5 phút

/** @param {{canShow: () => boolean, go: () => void}} host  canShow: đang ở Thành Chính, không có màn nào khác và đã mở Đấu Trường */
export function startChampionReminder({ canShow, go }) {
    let ov = null;
    let offset = 0;
    let readAt = 0;
    const check = async () => {
        if (document.hidden) return;
        const now = Date.now() + offset;
        const due = !ov || now >= ov.endsAt || Date.now() - readAt > 30 * 60 * 1000;
        if (due && canShow()) {
            try {
                ov = await GameApi.getChampion();
                offset = ov.serverNow - Date.now();
                readAt = Date.now();
            } catch { return; }
        }
        if (!ov || !canShow()) return;
        const t = Date.now() + offset;
        if (t < ov.startsAt - REMIND_BEFORE || t >= ov.endsAt) return;
        const key = `hvbv_champion_tip_${new Date(ov.startsAt).toDateString()}`;
        if (remember(key)) return;
        remember(key, '1');
        await openTips(go);
    };
    setInterval(check, 10000);
    setTimeout(check, 4000);
}

async function openTips(go) {
    const ui = await openHvbvScreen('UIArenaHighTips', { touchClose: true });
    ui.hide('Panel_item');
    const tips = ui.el('Text_tips');
    if (tips) tips.style.whiteSpace = 'normal';
    ui.el('ListView_item')?.replaceChildren(...[[2001, 4], [8009, 3], [8001, 3]].map(([id, quality]) => {
        const cell = itemCell({ icon: `${ICON}Item/item_${id}.png`, quality });
        Object.assign(cell.style, { position: 'relative', marginRight: '12px' });
        return cell;
    }));
    ui.click('Button_close', () => ui.close());
    ui.click('Button_go', () => { ui.close(); go(); });
}
