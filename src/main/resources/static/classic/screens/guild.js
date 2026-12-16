// Classic — Bang Hội giai đoạn 2: dùng hoàn toàn CSB gốc (UIGuildCreate, UIGuildHall, UIGuildMain, UIGuildBuild, UIGuildBoss, UIGuildSkill, UIShopCentre).
import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { emojiIconKey, packIcon } from '../engine/icon-pack.js';
import { GameApi } from '../core/api.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { playBattle } from './battle.js';
import { openRankDetail } from './rank.js';

const fmt = (v) => Number(v || 0).toLocaleString('vi-VN');
let activeUi = null;

function setTxt(root, name, value) {
    const el = root.querySelector(`[data-n="${name}"]`);
    if (el) el.textContent = value;
    return el;
}

function toggleEl(root, name, show) {
    const el = root.querySelector(`[data-n="${name}"]`);
    if (el) el.classList.toggle('hvu-hide', !show);
    return el;
}

function mountInput(host, placeholder, maxLength = 40) {
    if (!host) return null;
    host.textContent = '';
    host.style.pointerEvents = 'auto';
    const input = document.createElement('input');
    input.type = 'text';
    input.maxLength = maxLength;
    input.placeholder = placeholder;
    input.style.cssText = 'position:absolute;inset:0;width:100%;height:100%;box-sizing:border-box;padding:0 10px;'
        + 'border:none;outline:none;background:transparent;color:#3d1d06;font:700 22px HVBV-UTM,sans-serif;pointer-events:auto';
    host.appendChild(input);
    return input;
}

function tabHighlight(btn, active) {
    if (!btn) return;
    btn.style.filter = active ? 'brightness(1.18) drop-shadow(0 0 6px #ffd36b)' : 'brightness(.82)';
    const lbl = btn.querySelector('[data-n="Text_name"], [data-n="text_name"]');
    if (lbl) {
        lbl.style.color = active ? '#ffe873' : '#f2e2b0';
        lbl.style.textShadow = '0 1px 3px #000';
    }
}

export async function openGuild() {
    closeGuild();
    const overview = await GameApi.getGuildOverview();
    if (overview.inGuild) {
        return openGuildHall(overview);
    }
    return openGuildCreate(overview);
}

export function closeGuild() {
    if (activeUi) {
        activeUi.close();
        activeUi = null;
    }
}

// ------------------------------------------------------------------ Chưa có Bang: UIGuildCreate
async function openGuildCreate(initialOverview) {
    let ov = initialOverview;
    const ui = await openHvbvScreen('UIGuildCreate', { touchClose: false });
    activeUi = ui;
    let tab = 'list';

    ui.hide('Panel_guild_list');
    ui.hide('Image_no_list');
    ui.text('Text_find_show', 'Chỉ xem Bang chưa đầy');
    ui.text('Text_guildname_des', 'Tên Bang:');
    ui.text('Text_limit_show', 'Từ 2–30 ký tự');
    ui.text('Text_declare_des', 'Thông báo:');
    ui.text('Text_create_buy', 'Thành lập');
    ui.text('Text_create_buy_num', fmtCompact(ov.createCostGold));
    ui.text('Text_pass_word', 'Nhập tên Bang Hội cần tìm');
    ui.text('Text_find_to', 'Tìm kiếm');
    ui.text('Text_back_find', 'Tìm lại');
    ui.text('Text_no_list_des', 'Chưa có Bang Hội nào');
    ['Text_test_des', 'Image_37', 'Text_test_need', 'Button_test_add', 'Button_test_minus',
        'Text_demands_des', 'Image_37_0', 'Text_demands_need', 'Button_demands_add', 'Button_demands_minus',
        'Text_power_des', 'Image_37_1', 'Text_power_need', 'Button_power_add', 'Button_power_minus',
        'Text_show_tips', 'Text_vip_need', 'CheckBox_find'].forEach(n => ui.hide(n));

    const tabs = [
        ['Button_guildlist', 'list', 'Danh sách'],
        ['Button_guildcreate', 'create', 'Tạo Bang'],
        ['Button_guildfind', 'find', 'Tìm Bang']
    ];
    tabs.forEach(([btn, key, label]) => {
        const el = ui.el(btn);
        const t = el && el.querySelector('[data-n="Text_name"]');
        if (t) t.textContent = label;
        ui.click(btn, () => { tab = key; drawTabs(); });
    });

    const nameInput = mountInput(ui.el('TextField_import_guild_name'), 'Nhập tên Bang Hội...', 30);
    const noticeInput = mountInput(ui.el('TextField_declare'), 'Thông báo Bang Hội...', 120);
    const findInput = mountInput(ui.el('TextField_find_need_word'), 'Nhập từ khóa tên Bang...', 30);
    const tpl = ui.el('Panel_guild_list');

    function renderGuildRows(listEl, guilds) {
        if (!listEl || !tpl) return;
        listEl.style.gap = '8px';
        listEl.innerHTML = '';
        ui.show('Image_no_list', guilds.length === 0);
        guilds.forEach(g => {
            const row = tpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            const dark = (el, maxW = null) => {
                if (!el) return;
                el.style.color = '#4a280a';
                el.style.textShadow = 'none';
                if (maxW) { el.style.maxWidth = maxW; el.style.overflow = 'hidden'; el.style.textOverflow = 'ellipsis'; }
            };
            dark(setTxt(row, 'Text_guild_name', `${g.bannerIcon || ''} ${g.name} (Lv.${g.level})`), '260px');
            const pwr = setTxt(row, 'BitmapFontLabel_power', `Boss ${g.bossStage}`);
            dark(pwr);
            if (pwr) pwr.style.left = '430px';
            dark(setTxt(row, 'Text_lv_need', `Cấp Bang: ${g.level}`));
            dark(setTxt(row, 'Text_power_need', g.notice || 'Chào mừng thành viên mới!'), '330px');
            dark(setTxt(row, 'Text_master', `EXP: ${fmtCompact(g.exp)}`));
            dark(setTxt(row, 'Text_member', `Thành viên: ${g.memberCount}/${g.maxMembers}`));
            toggleEl(row, 'Text_member_num', false);
            toggleEl(row, 'Button_remove', false);
            const joinBtn = toggleEl(row, 'Button_accept_apply', true);
            setTxt(row, 'Text_accept_apply', g.memberCount >= g.maxMembers ? 'Đã đầy' : 'Gia nhập');
            if (joinBtn) {
                const full = g.memberCount >= g.maxMembers;
                joinBtn.classList.toggle('hvu-disabled', full);
                if (!full) {
                    joinBtn.onclick = (ev) => {
                        ev.stopPropagation();
                        withActionLock(async () => {
                            try {
                                await GameApi.joinGuild(g.id);
                                await refreshState();
                                showToast(`Đã gia nhập ${g.name}`);
                                await openGuild();
                            } catch (e) { showToast(e.message || 'Không thể gia nhập Bang', true); }
                        });
                    };
                }
            }
            listEl.appendChild(row);
        });
    }

    function drawTabs() {
        tabs.forEach(([btn, key]) => tabHighlight(ui.el(btn), key === tab));
        ui.show('Panel_guildlist', tab === 'list');
        ui.show('Panel_guildcreate', tab === 'create');
        ui.show('Panel_guildfind', tab === 'find');
        ui.show('Panel_guildfindresult', tab === 'find_result');
        if (tab === 'list') {
            renderGuildRows(ui.el('ListView_guild'), ov.directory || []);
        } else {
            ui.hide('Image_no_list');
        }
    }

    ui.click('Button_create_buy', () => withActionLock(async () => {
        const name = (nameInput?.value || '').trim();
        const notice = (noticeInput?.value || '').trim();
        if (name.length < 2 || name.length > 30) {
            showToast('Tên Bang Hội phải từ 2 đến 30 ký tự.', true);
            return;
        }
        try {
            await GameApi.createGuild(name, '⚔️', notice);
            await refreshState();
            showToast('Thành lập Bang Hội thành công!');
            await openGuild();
        } catch (e) { showToast(e.message || 'Không thể tạo Bang Hội', true); }
    }));

    ui.click('Button_find_to', () => {
        const kw = (findInput?.value || '').trim().toLowerCase();
        const matched = (ov.directory || []).filter(g => !kw || String(g.name || '').toLowerCase().includes(kw));
        tab = 'find_result';
        drawTabs();
        renderGuildRows(ui.el('ListView_blacklist'), matched);
    });
    ui.click('Button_back_find', () => { tab = 'find'; drawTabs(); });

    // Nút quay lại góc dưới-trái
    const backBtn = document.createElement('div');
    backBtn.className = 'hvu hvu-btn';
    backBtn.style.cssText = `left:26px;bottom:132px;width:124px;height:66px;background:url('${uiTex('common_60.png')}') center/100% 100% no-repeat;z-index:20`;
    backBtn.onclick = () => closeGuild();
    ui.root.appendChild(backBtn);

    drawTabs();
    return ui;
}

// ------------------------------------------------------------------ Đã có Bang: UIGuildHall
async function openGuildHall(initialOverview) {
    let ov = initialOverview;
    const ui = await openHvbvScreen('UIGuildHall', { touchClose: false });
    activeUi = ui;

    ui.all('Button_back').forEach(b => ui.click(b, () => closeGuild()));
    ui.text('Text_notice_title', 'Thông báo Bang');
    ui.text('Text_main_name_des', 'Tên Bang:');
    ui.text('Text_main_man', 'Thành viên:');
    ui.text('Text_main_act', 'EXP Bang:');
    ui.text('Text_guild_lv_des', 'Cấp Bang:');
    ui.text('Text_chairman_des', 'Vai trò:');
    ui.text('Text_shop', 'Tiệm Bang');
    ui.text('Text_rank', 'Xếp hạng');
    ['Button_change_manifesto', 'Button_change_guild_name', 'Button_treasury', 'Button_journal'].forEach(n => ui.hide(n));

    function renderHall() {
        const g = ov.currentGuild;
        const m = ov.memberStatus;
        if (!g || !m) return;
        ui.text('Text_main_name', g.name);
        ui.text('Text_guild_lv', `Lv.${g.level}`);
        ui.text('Text_main_man_num', `${g.memberCount}/${g.maxMembers}`);
        ui.text('Text_main_act_num', `${fmtCompact(g.exp)}/${fmtCompact(g.nextLevelExp)}`);
        ui.text('Text_chairman_name', `${m.roleTitle} • ${fmtCompact(ov.guildCoins)} Xu`);
        ui.text('Text_notice', g.notice || 'Cùng nhau xây dựng Bang Hội vững mạnh!');
    }

    async function syncOverview() {
        await refreshState();
        ov = await GameApi.getGuildOverview();
        if (!ov.inGuild) {
            await openGuild();
            return null;
        }
        renderHall();
        return ov;
    }

    ui.click('Button_hall', () => openGuildMain(ov, syncOverview));
    ui.click('Button_donate', () => openGuildBuild(ov, syncOverview));
    ui.click('Button_boss', () => openGuildBoss(ov, syncOverview));
    ui.click('Button_copy', () => openGuildBoss(ov, syncOverview));
    ui.click('Button_skill', () => openGuildSkill(ov, syncOverview));
    ui.click('Button_shop', () => openGuildShop(ov, syncOverview));
    ui.click('Button_rank', () => openRankDetail('GUILD', 'Bảng Bang Hội'));
    ['Button_war', 'Button_red', 'Button_secret', 'Button_active'].forEach(n => {
        ui.click(n, () => showToast('Tính năng Bang Hội này sẽ mở ở giai đoạn mở rộng.'));
    });

    renderHall();
    return ui;
}

// ------------------------------------------------------------------ Popup Thành viên & Rời Bang (UIGuildMain)
async function openGuildMain(ov, syncOverview) {
    const ui = await openHvbvScreen('UIGuildMain', { touchClose: true });
    ui.hide('Panel_hall_item');
    ui.hide('Panel_master_btn');
    ui.hide('Text_master_vice');
    ui.text('Text_hall_retreat', 'Rời Bang');
    ui.click('Button_tips', () => showToast('Danh sách thành viên Bang Hội và đóng góp tích lũy.'));

    const tpl = ui.el('Panel_hall_item');
    const list = ui.el('ListView_hall_main_item');
    if (list) list.style.gap = '8px';

    try {
        const res = await GameApi.getGuildMembers();
        const members = res?.members || [];
        ui.text('Text_hall_main_man', `Thành viên: ${ov.currentGuild.memberCount}/${ov.currentGuild.maxMembers}`);
        if (list && tpl) {
            list.innerHTML = '';
            members.forEach(mem => {
                const row = tpl.cloneNode(true);
                row.classList.remove('hvu-hide');
                const p = mem.player || {};
                toggleEl(row, 'Image_myselect', !!mem.me);
                toggleEl(row, 'Button_func', false);
                setTxt(row, 'Text_name', mem.me ? `${p.username} (Bạn)` : (p.username || 'Thành viên'));
                setTxt(row, 'Text_lv', String(p.level || 1));
                setTxt(row, 'Text_job', 'Chức vụ:');
                setTxt(row, 'Text_job_0', mem.roleTitle || 'Thành viên');
                setTxt(row, 'Text_job_1', 'Đóng góp:');
                setTxt(row, 'Text_job_0_0', fmtCompact(mem.contribution || 0));
                setTxt(row, 'Text_act', 'Lực chiến:');
                setTxt(row, 'Text_act_num', fmtCompact(p.power || 0));
                setTxt(row, 'Text_act_0', '');
                setTxt(row, 'Text_act_num_0', '');
                setTxt(row, 'Text_time_zuzhang', p.lastSeen || (p.online ? 'Trực tuyến' : 'Ngoại tuyến'));
                list.appendChild(row);
            });
        }
    } catch (e) {
        showToast(e.message || 'Không tải được danh sách thành viên', true);
    }

    ui.click('Button_retreat', async () => {
        const ok = await openComicConfirmModal({
            ribbonPrefix: 'Rời', ribbonAccent: 'Bang Hội', sectionTitle: ov.currentGuild?.name || 'Bang Hội',
            title: 'Xác nhận rời Bang Hội?',
            desc: 'Bạn sẽ rời khỏi Bang Hội hiện tại và có thể gia nhập Bang khác.',
            confirmLabel: 'Rời Bang', confirmTone: 'red'
        });
        if (!ok) return;
        await withActionLock(async () => {
            try {
                await GameApi.leaveGuild();
                ui.close();
                showToast('Đã rời Bang Hội');
                await syncOverview();
            } catch (e) { showToast(e.message || 'Không thể rời Bang', true); }
        });
    });
    return ui;
}

// ------------------------------------------------------------------ Popup Điểm danh & Cống hiến (UIGuildBuild)
async function openGuildBuild(initialOv, syncOverview) {
    let ov = initialOv;
    const ui = await openHvbvScreen('UIGuildBuild', { touchClose: true });
    ui.hide('Panel_box_reward');
    ui.click('Button_help', () => showToast('Điểm danh và cống hiến mỗi ngày để nhận Xu Bang & tăng cấp Bang Hội.'));

    function draw() {
        const g = ov.currentGuild;
        const m = ov.memberStatus;
        ui.text('Text_lev', 'Cấp Bang:');
        ui.text('Text_lev_num', `Lv.${g.level}`);
        ui.text('Text_lev_0', 'Xu Bang:');
        ui.text('Text_lev_num_0', fmt(ov.guildCoins));
        ui.text('Text_totle_des', 'Cống hiến:');
        ui.text('Text_totle_num', fmt(m.totalContribution));
        ui.text('Text_rest', `Lượt cống hiến hôm nay: ${m.donationsUsedToday}/${m.dailyDonateLimit}`);
        const bar = ui.el('LoadingBar_exp')?.querySelector('.hvu-bar');
        if (bar) bar.style.width = `${Math.min(100, (g.exp / Math.max(1, g.nextLevelExp)) * 100)}%`;

        const cards = [
            {
                panel: 'Panel_build_1',
                title: 'Điểm danh Bang',
                gain1: '+60 Xu',
                gain2: '+EXP Bang',
                cost: 'Miễn phí',
                done: m.checkedInToday,
                action: () => GameApi.guildCheckIn()
            },
            {
                panel: 'Panel_build_2',
                title: 'Cống hiến Vàng',
                gain1: '+Xu Bang',
                gain2: '+EXP Bang',
                cost: `${fmtCompact(m.goldDonateCost)} Vàng`,
                done: m.donationsUsedToday >= m.dailyDonateLimit,
                action: () => GameApi.guildDonate('GOLD')
            },
            {
                panel: 'Panel_build_3',
                title: 'Cống hiến Kim Cương',
                gain1: '+Nhiều Xu',
                gain2: '+EXP Bang',
                cost: `${fmtCompact(m.gemDonateCost)} KC`,
                done: m.donationsUsedToday >= m.dailyDonateLimit,
                action: () => GameApi.guildDonate('GEMS')
            }
        ];

        cards.forEach(c => {
            const p = ui.el(c.panel);
            if (!p) return;
            setTxt(p, 'Text_build_name', c.title);
            setTxt(p, 'Text_get_num_1', c.gain1);
            setTxt(p, 'Text_get_num_2', c.gain2);
            setTxt(p, 'Text_cost_num', c.cost);
            const btn = toggleEl(p, 'Button_sure', !c.done);
            toggleEl(p, 'Image_reward_over', c.done);
            setTxt(p, 'Text_sure', 'Thực hiện');
            if (btn && !c.done) {
                btn.onclick = (ev) => {
                    ev.stopPropagation();
                    withActionLock(async () => {
                        try {
                            const res = await c.action();
                            showToast(res?.message || `${c.title} thành công!`);
                            const next = await syncOverview();
                            if (next) { ov = next; draw(); }
                        } catch (e) { showToast(e.message || 'Thao tác thất bại', true); }
                    });
                };
            }
        });
    }

    draw();
    return ui;
}

// ------------------------------------------------------------------ Popup Boss Bang Hội (UIGuildBoss)
async function openGuildBoss(initialOv, syncOverview) {
    let ov = initialOv;
    const ui = await openHvbvScreen('UIGuildBoss', { touchClose: true });
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));
    ['Button_book', 'Button_auction', 'Button_rank_reward', 'Button_sweep', 'Panel_hero', 'Panel_boss', 'Panel_item', 'Image_3']
        .forEach(n => ui.hide(n));
    ui.click('Button_ques', () => showToast('Khiêu chiến Boss Bang Hội mỗi ngày để nhận Xu Bang và thưởng hạ gục Boss.'));
    ui.click('Button_rank', () => openRankDetail('GUILD', 'Bảng Bang Hội'));
    ui.text('Text_1', 'Xếp hạng');
    ui.text('Text_tips_1', 'Cấp Boss hiện tại:');
    ui.text('Text_fight', 'Khiêu chiến');
    ui.text('Text_last_tips', 'Lượt đánh còn:');
    ui.text('Text_reward', 'Thông tin Boss');
    ui.text('Text_skill', 'Phần thưởng');

    function draw() {
        const g = ov.currentGuild;
        const m = ov.memberStatus;
        const left = Math.max(0, (m.dailyBossLimit || 0) - (m.bossAttemptsUsedToday || 0));
        const pct = Math.min(100, (g.bossCurrentHp / Math.max(1, g.bossMaxHp)) * 100);
        const bar = ui.el('LoadingBar_blood_1')?.querySelector('.hvu-bar');
        if (bar) bar.style.width = `${pct}%`;
        ui.text('Text_blood_num', `${fmtCompact(g.bossCurrentHp)} / ${fmtCompact(g.bossMaxHp)}`);
        ui.text('Text_all_num', `Boss Lv.${g.bossStage}`);
        ui.text('Text_last_num', `${left}/${m.dailyBossLimit}`);

        const infoList = ui.el('ListView_reward');
        if (infoList) {
            infoList.innerHTML = '';
            const box = document.createElement('div');
            box.className = 'hvu hvu-text hvu-wrap';
            box.style.cssText = 'position:relative;display:block;width:620px;padding:10px;font-size:20px;color:#fff2cf;line-height:1.45';
            box.textContent = `Boss Bang Cấp ${g.bossStage} • HP còn ${fmt(g.bossCurrentHp)}/${fmt(g.bossMaxHp)}. `
                + `Còn ${left} lượt đánh hôm nay. Hạ gục Boss sẽ tăng cấp Boss và thưởng thêm Xu Bang.`;
            infoList.appendChild(box);
        }

        const fightBtn = ui.el('Button_fight');
        if (fightBtn) {
            fightBtn.classList.toggle('hvu-disabled', left <= 0);
            fightBtn.onclick = (ev) => {
                ev.stopPropagation();
                if (left <= 0) { showToast('Đã hết lượt đánh Boss Bang hôm nay.', true); return; }
                withActionLock(async () => {
                    try {
                        const r = await GameApi.battleGuildBoss();
                        await playBattle(r.report, {
                            host: document.getElementById('classicRoot'),
                            title: `Boss Bang Hội • Cấp ${r.bossStage}`,
                            playerName: state.data?.profile?.username || 'Bạn',
                            enemyName: 'Boss Bang Hội',
                            onClose: async () => {
                                const next = await syncOverview();
                                if (next) { ov = next; draw(); }
                                showToast(`Gây ${fmt(r.damageDealt)} sát thương • ${r.bossDefeated ? 'Đã hạ Boss!' : 'Boss còn ' + fmt(r.bossHpRemaining) + ' HP'}`);
                            }
                        });
                    } catch (e) { showToast(e.message || 'Không thể đánh Boss Bang', true); }
                });
            };
        }
    }

    draw();
    return ui;
}

// ------------------------------------------------------------------ Popup Kỹ năng Bang Hội (UIGuildSkill)
async function openGuildSkill(initialOv, syncOverview) {
    let ov = initialOv;
    const ui = await openHvbvScreen('UIGuildSkill', { touchClose: false });
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));
    ui.hide('Panel_pvp');
    ui.hide('Button_reset');
    ui.hide('Panel_att');
    ui.click('Button_account', () => showToast('Nghiên cứu Bang Hội cộng vĩnh viễn chỉ số cho toàn bộ tướng cùng vai trò.'));

    const techs = () => ov.techs || [];
    let selectedIdx = 0;

    function draw() {
        const list = techs();
        for (let i = 0; i < 4; i++) {
            const btn = ui.el(`Button_skill${i + 1}`);
            const t = list[i];
            if (!btn) continue;
            if (!t) { btn.classList.add('hvu-hide'); continue; }
            btn.classList.remove('hvu-hide');
            const lbl = btn.querySelector('[data-n="text_name"]');
            if (lbl) lbl.textContent = t.roleName;
            tabHighlight(btn, i === selectedIdx);
            btn.onclick = () => { selectedIdx = i; draw(); };
        }

        const cur = list[selectedIdx] || list[0];
        if (!cur) return;

        for (let s = 1; s <= 6; s++) {
            const node = ui.el(`Panel_skill_${s}`);
            if (!node) continue;
            setTxt(node, 'Text_skill_lv', String(cur.level));
            toggleEl(node, 'Image_select', s === 1);
        }

        ui.text('Text_grade', `${cur.roleName} • Cấp ${cur.level}/${cur.maxLevel}`);
        ui.text('Text_now_att', cur.bonusSummary || 'Thuộc tính');
        ui.text('Text_now_att_num', `Lv.${cur.level}`);

        const attList = ui.el('ListView_att');
        if (attList) {
            attList.innerHTML = '';
            const info = document.createElement('div');
            info.className = 'hvu hvu-text hvu-wrap';
            info.style.cssText = 'position:relative;display:block;width:620px;padding:12px;font-size:21px;color:#fff3d0;line-height:1.4';
            info.textContent = `${cur.icon || ''} ${cur.roleName} (Cấp ${cur.level}/${cur.maxLevel}): ${cur.bonusSummary || 'Tăng chỉ số chiến đấu cho vai trò này.'}`;
            attList.appendChild(info);
        }

        const isMax = cur.level >= cur.maxLevel;
        ui.show('Text_max', isMax);
        ui.show('Panel_lv_up', !isMax);
        if (!isMax) {
            ui.text('Text_devotion_num', `${fmtCompact(ov.guildCoins)} / ${fmtCompact(cur.upgradeCostCoins)}`);
            ui.text('Text_coin_num', 'Xu Bang');
            ui.text('Text_activate', 'Nâng cấp');
            const actBtn = ui.el('Panel_routine')?.querySelector('[data-n="Button_activate"]');
            if (actBtn) {
                actBtn.classList.toggle('hvu-disabled', !cur.canUpgrade);
                actBtn.onclick = (ev) => {
                    ev.stopPropagation();
                    if (!cur.canUpgrade) { showToast('Không đủ Xu Bang để nâng cấp.', true); return; }
                    withActionLock(async () => {
                        try {
                            await GameApi.upgradeGuildTech(cur.role);
                            showToast(`Đã nâng cấp nghiên cứu ${cur.roleName}!`);
                            const next = await syncOverview();
                            if (next) { ov = next; draw(); }
                        } catch (e) { showToast(e.message || 'Nâng cấp thất bại', true); }
                    });
                };
            }
        }
    }

    draw();
    return ui;
}

// ------------------------------------------------------------------ Popup Tiệm Bang Hội (UIShopCentre)
async function openGuildShop(initialOv, syncOverview) {
    let ov = initialOv;
    const ui = await openHvbvScreen('UIShopCentre', { touchClose: false });
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));
    ['Image_btn_2', 'Image_btn_3', 'Image_btn_4', 'Image_btn_5', 'Image_btn_6', 'Image_cost_coin_2_bg', 'Button_refresh', 'Text_refresh_time']
        .forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    ui.hide('Panel_layers');

    const tab1 = ui.el('Image_btn_1');
    if (tab1) {
        tab1.style.backgroundImage = `url('${uiTex('ui_shopcentre_4.png')}')`;
        const lbl = tab1.querySelector('[data-n="Text_btn"]');
        if (lbl) { lbl.textContent = 'Tiệm Bang'; lbl.style.color = '#3b2200'; }
    }

    function draw() {
        ui.text('Text_cost_coin_1', `${fmtCompact(ov.guildCoins)} Xu`);
        const list = ui.el('ListView_shop_integral');
        if (!list) return;
        list.innerHTML = '';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        const offers = ov.shopOffers || [];
        for (let i = 0; i < offers.length; i += 3) {
            const row = ui.clone('Panel_layers');
            [1, 2, 3].forEach((n, j) => {
                const o = offers[i + j];
                const cell = row.el(`Panel_shop_item_${n}`);
                if (!o) { row.hide(cell); return; }
                ['Image_grasp', 'Image_exclusive', 'Image_off', 'Text_purchase'].forEach(x => toggleEl(cell, x, false));
                toggleEl(cell, 'Image_soldout', !!o.purchased);
                const key = emojiIconKey(o.icon);
                const imgSrc = key ? packIcon(key) : null;
                mountItem(cell.querySelector('[data-n="Panel_item"]'), itemCell({
                    img: imgSrc,
                    iconHtml: imgSrc ? null : `<div style="display:flex;align-items:center;justify-content:center;width:100%;height:100%;font-size:44px">${o.icon || '🎁'}</div>`,
                    quality: 4
                }));
                const nm = setTxt(cell, 'Text_item_name', o.name);
                if (nm) { nm.style.fontSize = '18px'; nm.style.color = '#fff'; nm.style.justifyContent = 'center'; }
                const cost = setTxt(cell, 'Text_cost_num', `${fmtCompact(o.price)} Xu`);
                if (cost) cost.style.color = ov.guildCoins >= o.price ? '#fff' : '#ff6b6b';

                cell.style.cursor = o.purchased ? 'default' : 'pointer';
                cell.onclick = async (ev) => {
                    ev.stopPropagation();
                    if (o.purchased) { showToast('Món này đã đổi hôm nay.'); return; }
                    if (ov.guildCoins < o.price) { showToast('Không đủ Xu Bang Hội.', true); return; }
                    const ok = await openComicConfirmModal({
                        ribbonPrefix: 'Đổi', ribbonAccent: 'Tiệm Bang', sectionTitle: ov.currentGuild?.name || 'Bang Hội',
                        title: o.name,
                        desc: `Giá: ${fmt(o.price)} Xu Bang (đang có ${fmt(ov.guildCoins)} Xu)`,
                        sub: o.description || '',
                        confirmLabel: 'Đổi ngay', confirmTone: 'yellow'
                    });
                    if (!ok) return;
                    withActionLock(async () => {
                        try {
                            const r = await GameApi.buyGuildShopOffer(o.code);
                            showToast(r?.message || `Đã đổi ${o.name}`);
                            const next = await syncOverview();
                            if (next) { ov = next; draw(); }
                        } catch (e) { showToast(e.message || 'Không thể đổi vật phẩm', true); }
                    });
                };
            });
            list.appendChild(row.root);
        }
    }

    draw();
    return ui;
}
