// Classic — Bang Hội giai đoạn 2: dùng hoàn toàn CSB gốc (UIGuildCreate, UIGuildHall, UIGuildMain, UIGuildBuild, UIGuildBoss, UIGuildSkill, UIShopCentre).
import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { emojiIconKey, packIcon } from '../engine/icon-pack.js';
import { GameApi } from '../core/api.js';
import { openClassicInputModal, openComicConfirmModal, openRuleModal, openShopBuyModal, showRewardPopup } from '../core/confirm.js';
import { crossServerSoon, fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openPlayerDetail } from './player-detail.js';
import { playBattle } from './battle.js';
import { runSparWithPlayer } from './friends.js';
import { paintShopRefresh } from './misc.js';
import { openRankDetail } from './rank.js';
import {
    openGuildActive,
    openGuildCopies,
    openGuildLog,
    openGuildRed,
    openGuildWorldBoss
} from './guild-original.js';

const GUILD_BOSS_HEADS = ['herohead_525171', 'herohead_645021', 'herohead_415141', 'herohead_225161', 'herohead_125161'];

const GUILD_MANAGE_RULE = {
    title: 'Quy Tắc Bang Hội',
    sections: [
        {
            heading: 'Quản Lý Guild (Quy tắc #41)',
            lines: [
                '1. Trưởng Guild có quyền hạn cao nhất trong Guild, như sửa thông tin nội bộ Guild, quản lý thành viên, bổ nhiệm/bãi miễn Phó Guild...',
                '2. Guild có thể gửi thông tin chiêu mộ hiển thị ở kênh chat thế giới.',
                '3. Sau khi rời Guild, trong 12h không được gia nhập Guild khác (bản offline cho phép gia nhập lại để kiểm thử linh hoạt).',
                '4. Xây dựng là con đường quan trọng nâng cao EXP Guild, tăng cấp Guild giúp mở rộng giới hạn thành viên và các lối chơi Guild.',
                '5. Khi Trưởng Guild offline 3 ngày, mọi thành viên đều có thể tố cáo để thành Trưởng Guild mới.',
                '6. Mỗi loại Lì Xì Guild mỗi ngày chỉ được phát 10 lần, 00:00 mỗi ngày cài lại lượt.',
            ],
        },
        {
            heading: 'Tiệm & Thành Tựu Guild (Quy tắc #24–#25)',
            lines: [
                '• Tiệm Bang dùng Xu Bang / Cống Hiến Guild (ID 8007) để đổi vật phẩm mỗi ngày.',
                '• Vật phẩm trong Tiệm thuộc cá nhân, từng người mua không ảnh hưởng nhau; rời Guild vẫn bảo lưu trạng thái đã mua và tiến độ thành tựu.',
            ],
        },
        {
            heading: 'Giao Đấu & Rương Guild Chiến (Quy tắc #26–#27)',
            lines: [
                '• Guild Chiến là tính năng liên server, sắp ra mắt: đấu vào 12:00 Thứ 2, 4, 6, Guild cấp 3 trở lên và hơn 8 thành viên sôi nổi.',
                '• Hiện có PB Guild 150 chương, Thủ Lĩnh Guild, Kỹ năng Bang, Sôi Nổi & Lì Xì.',
            ],
        },
    ],
};

const GUILD_BUILD_RULE = {
    title: 'Quy Tắc Đóng Góp Guild',
    sections: [
        {
            heading: 'Đóng Góp Guild (Quy tắc #3)',
            lines: [
                '1. Thành viên Guild mỗi ngày chỉ được xây dựng 1 lần (0h cài lại), chọn trong 3 loại xây dựng; mỗi mức đem lại lợi ích khác nhau.',
                '2. Sau khi xây dựng nhận EXP Guild và Cống Hiến Guild — con đường quan trọng để tăng cấp Guild.',
                '3. Sau khi xây dựng trong ngày nếu đổi Guild, không thể tiếp tục xây dựng thêm trong cùng ngày.',
            ],
        },
    ],
};

function notifyGuildDots() {
    window.dispatchEvent(new Event('hvbv:refresh-guild-dot'));
    window.dispatchEvent(new Event('hvbv:refresh-mission-dot'));
    window.dispatchEvent(new Event('hvbv:refresh-mail-dot'));
}

function resolvePlayerAvatarUrl(p) {
    const raw = String(p?.avatarKey || p?.avatarHeroCode || '').trim();
    if (!raw) return '/classic-game/res/icon/HeroHead/herohead_115121.png';
    if (raw.startsWith('herohead_')) return `/classic-game/res/icon/HeroHead/${raw}.png`;
    if (/^\d+$/.test(raw)) return `/classic-game/res/icon/HeroHead/herohead_${raw}.png`;
    return '/classic-game/res/icon/HeroHead/herohead_115121.png';
}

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
    btn.style.filter = active ? 'brightness(1.18) drop-shadow(0 0 6px #ffd36b)' : 'brightness(.94)';
    const lbl = btn.querySelector('[data-n="Text_name"], [data-n="text_name"]');
    if (lbl) {
        lbl.style.color = active ? '#ffe873' : '#fff4d6';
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
            const dark = (el, widthPx = null) => {
                if (!el) return;
                el.style.color = '#4a280a';
                el.style.textShadow = 'none';
                if (widthPx) {
                    el.style.display = 'block';
                    el.style.width = widthPx;
                    el.style.maxWidth = widthPx;
                    el.style.whiteSpace = 'nowrap';
                    el.style.overflow = 'hidden';
                    el.style.textOverflow = 'ellipsis';
                }
            };
            dark(setTxt(row, 'Text_guild_name', `${g.bannerIcon || ''} ${g.name}`), '215px');
            const imgPwr = row.querySelector('[data-n="Image_power"]');
            if (imgPwr) { imgPwr.style.left = '254px'; imgPwr.style.backgroundImage = 'none'; }
            const pwr = setTxt(row, 'BitmapFontLabel_power', `Boss ${g.bossStage}`);
            dark(pwr, '150px');
            if (pwr) {
                pwr.style.left = '0px';
                pwr.style.bottom = '0px';
                pwr.style.transform = 'none';
                pwr.style.fontSize = '20px';
                pwr.style.fontWeight = '900';
                pwr.style.color = '#a33d08';
            }
            const lvNeed = setTxt(row, 'Text_lv_need', `Cấp Bang: ${g.level}`);
            dark(lvNeed, '190px');
            if (lvNeed) lvNeed.style.left = '254px';
            const pwrNeed = setTxt(row, 'Text_power_need', g.notice || 'Chào mừng thành viên mới!');
            dark(pwrNeed, '250px');
            if (pwrNeed) pwrNeed.style.left = '254px';
            dark(setTxt(row, 'Text_master', `EXP: ${fmtCompact(g.exp)}`), '190px');
            dark(setTxt(row, 'Text_member', `Thành viên: ${g.memberCount}/${g.maxMembers}`), '195px');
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
    backBtn.onclick = () => {
        closeGuild();
        document.dispatchEvent(new CustomEvent('classic:return-city'));
    };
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
    ['Button_treasury', 'Text_war_time', 'Text_time'].forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    // Bố trí 3 nút đáy (Tiệm Bang, Nhật ký, Xếp hạng) gọn gàng trong khung kem, không đè nút Quay lại góc trái
    const layoutBottomBtn = (name, leftPx, label) => {
        const b = ui.el(name);
        if (!b) return;
        b.classList.remove('hvu-hide');
        b.style.left = `${leftPx}px`;
        b.style.width = '152px';
        const tx = b.querySelector('.hvu-text');
        if (tx) {
            tx.textContent = label;
            tx.style.left = '0px';
            tx.style.width = '152px';
            tx.style.justifyContent = 'center';
        }
    };
    layoutBottomBtn('Button_shop', 168, 'Tiệm Bang');
    layoutBottomBtn('Button_journal', 336, 'Nhật ký');
    layoutBottomBtn('Button_rank', 504, 'Xếp hạng');
    ui.root.querySelectorAll('.hvu-text').forEach(el => {
        if (/#C\(|%s/.test(el.textContent || '')) el.textContent = '';
    });
    const shiftVal = (name, dx) => {
        const el = ui.el(name);
        if (el) {
            const cur = parseFloat(el.style.left || '0') || 0;
            el.style.left = `${cur + dx}px`;
            el.style.whiteSpace = 'nowrap';
        }
    };
    shiftVal('Text_main_name', 38);
    shiftVal('Text_guild_lv', 78);
    shiftVal('Text_main_man_num', 34);
    shiftVal('Text_main_act_num', 76);
    shiftVal('Text_chairman_name', 26);

    const backHall = document.createElement('div');
    backHall.className = 'hvu hvu-btn';
    backHall.dataset.n = 'Button_guild_back';
    backHall.style.cssText = `left:26px;bottom:132px;width:124px;height:66px;background:url('${uiTex('common_60.png')}') center/100% 100% no-repeat;z-index:20`;
    backHall.onclick = () => {
        closeGuild();
        document.dispatchEvent(new CustomEvent('classic:return-city'));
    };
    ui.root.appendChild(backHall);

    // Nút ? xem Quy tắc Quản lý Guild (Luật 41 / 24-27)
    const hallRuleBtn = document.createElement('button');
    hallRuleBtn.type = 'button';
    hallRuleBtn.dataset.n = 'Button_guild_rule';
    hallRuleBtn.textContent = '?';
    hallRuleBtn.title = 'Quy tắc Bang Hội';
    hallRuleBtn.style.cssText = 'position:absolute;right:24px;bottom:1110px;width:48px;height:48px;border-radius:50%;'
        + 'border:2px solid #ffe08a;background:radial-gradient(circle at 35% 30%,#38bdf8,#1d4ed8);color:#fff;'
        + 'font:900 24px HVBV-UTM,sans-serif;box-shadow:0 3px 8px rgba(0,0,0,.45);cursor:pointer;z-index:20';
    hallRuleBtn.onclick = (ev) => { ev.stopPropagation(); openRuleModal(GUILD_MANAGE_RULE); };
    ui.root.appendChild(hallRuleBtn);

    function renderHall() {
        const g = ov.currentGuild;
        const m = ov.memberStatus;
        if (!g || !m) return;
        const isLeader = m.roleTitle === 'Hội Trưởng';
        const canEditNotice = isLeader || m.roleTitle === 'Phó Hội Trưởng';
        ui.show('Button_change_manifesto', canEditNotice);
        ui.show('Button_change_guild_name', isLeader);
        ui.text('Text_main_name', g.name);
        ui.text('Text_guild_lv', `Lv.${g.level}`);
        ui.text('Text_main_man_num', `${g.memberCount}/${g.maxMembers}`);
        ui.text('Text_main_act_num', `${fmtCompact(g.exp)}/${fmtCompact(g.nextLevelExp)}`);
        ui.text('Text_chairman_name', `${m.roleTitle} • ${fmtCompact(ov.guildCoins)} Xu`);
        ui.text('Text_notice', g.notice || 'Cùng nhau xây dựng Bang Hội vững mạnh!');
    }

    async function syncOverview() {
        await refreshState();
        notifyGuildDots();
        ov = await GameApi.getGuildOverview();
        if (!ov.inGuild) {
            await openGuild();
            return null;
        }
        renderHall();
        return ov;
    }

    ui.click('Button_change_manifesto', async () => {
        const val = await openClassicInputModal({
            title: 'Sửa thông báo Bang Hội',
            desc: 'Nhập thông báo hiển thị cho toàn bộ thành viên Bang (tối đa 180 ký tự).',
            inputLabel: 'Nội dung:',
            placeholder: ov.currentGuild?.notice || 'Nhập thông báo Bang...',
            initialValue: ov.currentGuild?.notice || '',
            maxLength: 180,
            confirmLabel: 'Lưu'
        });
        if (!val || !val.trim()) return;
        await withActionLock(async () => {
            try {
                ov = await GameApi.updateGuildNotice(val.trim());
                renderHall();
                showToast('Đã cập nhật thông báo Bang Hội!');
            } catch (e) { showToast(e.message || 'Không thể sửa thông báo', true); }
        });
    });

    ui.click('Button_change_guild_name', async () => {
        const val = await openClassicInputModal({
            title: 'Đổi tên Bang Hội',
            desc: 'Tốn 200 Kim Cương • Từ 2 đến 30 ký tự.',
            inputLabel: 'Tên mới:',
            placeholder: ov.currentGuild?.name || 'Nhập tên Bang mới...',
            initialValue: ov.currentGuild?.name || '',
            maxLength: 30,
            confirmLabel: 'Đổi tên'
        });
        if (!val || !val.trim()) return;
        await withActionLock(async () => {
            try {
                ov = await GameApi.renameGuild(val.trim());
                await refreshState();
                renderHall();
                showToast('Đã đổi tên Bang Hội thành công!');
            } catch (e) { showToast(e.message || 'Không thể đổi tên Bang', true); }
        });
    });

    ui.click('Button_hall', () => openGuildMain(ov, syncOverview));
    ui.click('Button_donate', () => openGuildBuild(ov, syncOverview));
    ui.click('Button_copy', () => openGuildCopies(syncOverview));
    ui.click('Button_secret', () => openGuildWorldBoss(syncOverview));
    ui.click('Button_active', () => openGuildActive(syncOverview));
    ui.click('Button_red', () => openGuildRed(syncOverview));
    ui.click('Button_journal', () => openGuildLog());
    ui.click('Button_skill', () => openGuildSkill(ov, syncOverview));
    ui.click('Button_shop', () => openGuildShop(ov, syncOverview));
    ui.click('Button_rank', () => openRankDetail('GUILD', 'Bảng Bang Hội'));
    ui.click('Button_war', () => crossServerSoon('Guild Chiến'));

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
    ui.click('Button_tips', () => openRuleModal(GUILD_MANAGE_RULE));

    const tpl = ui.el('Panel_hall_item');
    const list = ui.el('ListView_hall_main_item');
    if (list) list.style.gap = '8px';

    try {
        const res = await GameApi.getGuildMembers();
        const members = res?.members || [];
        const manEl = ui.text('Text_hall_main_man', `Số người: ${ov.currentGuild.memberCount}/${ov.currentGuild.maxMembers}`);
        if (manEl) {
            manEl.style.left = '430px';
            manEl.style.width = '230px';
            manEl.style.justifyContent = 'flex-end';
            manEl.style.whiteSpace = 'nowrap';
        }
        if (list && tpl) {
            list.innerHTML = '';
            list.style.display = 'flex';
            list.style.flexDirection = 'column';
            list.style.flexWrap = 'nowrap';
            list.style.overflowY = 'auto';
            members.forEach(mem => {
                const row = tpl.cloneNode(true);
                row.classList.remove('hvu-hide');
                row.style.position = 'relative';
                row.style.left = '0px';
                row.style.bottom = '0px';
                row.style.flex = '0 0 auto';
                const p = mem.player || {};
                const hd = row.querySelector('[data-n="Image_item_head"]') || row.querySelector('[data-n="Image_head"]');
                if (hd) {
                    const avUrl = resolvePlayerAvatarUrl(p);
                    hd.style.backgroundImage = `url('${avUrl}')`;
                    hd.style.backgroundSize = 'cover';
                    hd.style.backgroundPosition = 'center';
                    hd.style.borderRadius = '10px';
                    hd.style.cursor = 'pointer';
                    hd.style.pointerEvents = 'auto';
                    hd.onclick = (ev) => {
                        ev.stopPropagation();
                        openPlayerDetail({
                            playerId: p.playerId,
                            onSpar: !mem.me && p.playerId
                                ? (card) => runSparWithPlayer(card || p.playerId, card?.username || p.username)
                                : null
                        });
                    };
                }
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
            const npcRemain = Math.max(0, Number(ov.currentGuild?.memberCount || 0) - members.length);
            if (npcRemain > 0) {
                const note = document.createElement('div');
                note.className = 'hvu hvu-text';
                note.style.cssText = 'position:relative;width:100%;height:56px;justify-content:center;align-items:center;'
                    + 'border-radius:10px;background:rgba(120,76,28,.12);font-size:17px;color:#6e3a10;text-shadow:none';
                note.textContent = `+ ${npcRemain} thành viên NPC trực thuộc Bang Hội`;
                list.appendChild(note);
            }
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

// ------------------------------------------------------------------ Popup Xây dựng Bang 3 bậc gốc (UIGuildBuild / TAB_GuildBuild)
async function openGuildBuild(initialOv, syncOverview) {
    let ov = initialOv;
    let orig = await GameApi.getOriginalGuild().catch(() => null);
    const ui = await openHvbvScreen('UIGuildBuild', { touchClose: true });
    ui.hide('Panel_box_reward');
    ui.click('Button_help', () => openRuleModal(GUILD_BUILD_RULE));

    function draw() {
        const g = ov.currentGuild;
        const used = orig?.buildUsedToday ? 1 : 0;
        const limit = 1;
        ui.text('Text_lev', 'Cấp Bang:');
        ui.text('Text_lev_num', `Lv.${orig?.guildLevel || g.level}`);
        ui.text('Text_lev_0', 'Cống hiến:');
        ui.text('Text_lev_num_0', fmt(orig?.contributionOwned ?? ov.guildCoins));
        ui.text('Text_totle_des', 'EXP Bang:');
        ui.text('Text_totle_num', `${fmtCompact(orig?.guildExp ?? g.exp)}/${fmtCompact(orig?.guildNextExp ?? g.nextLevelExp)}`);
        ui.text('Text_rest', `Lượt xây dựng hôm nay: ${used}/${limit}`);
        const curExp = orig?.guildExp ?? g.exp;
        const nextExp = Math.max(1, orig?.guildNextExp ?? g.nextLevelExp);
        const bar = ui.el('LoadingBar_exp')?.querySelector('.hvu-bar');
        if (bar) bar.style.width = `${Math.min(100, (curExp / nextExp) * 100)}%`;

        const tiers = (orig?.builds && orig.builds.length) ? orig.builds : [
            { id: 1, description: 'Cống hiến thường', costItemId: 8001, costAmount: 20000, contributionGain: 100, guildExpGain: 50, usedToday: false },
            { id: 2, description: 'Cống hiến sơ cấp', costItemId: 8002, costAmount: 100, contributionGain: 200, guildExpGain: 100, usedToday: false },
            { id: 3, description: 'Cống hiến cao cấp', costItemId: 8002, costAmount: 300, contributionGain: 500, guildExpGain: 300, usedToday: false }
        ];
        const done = !!orig?.buildUsedToday;

        tiers.slice(0, 3).forEach((t, idx) => {
            const p = ui.el(`Panel_build_${idx + 1}`);
            if (!p) return;
            const isGold = Number(t.costItemId) === 8001;
            const title = t.description || `Xây dựng bậc ${t.id}`;
            setTxt(p, 'Text_build_name', title);
            setTxt(p, 'Text_get_num_1', `+${fmt(t.contributionGain)} Cống hiến`);
            setTxt(p, 'Text_get_num_2', `+${fmt(t.guildExpGain)} EXP Bang`);
            setTxt(p, 'Text_cost_num', `${fmtCompact(t.costAmount)} ${isGold ? 'Vàng' : 'KC'}`);
            const costIcon = p.querySelector('[data-n="Image_cost"]');
            if (costIcon) {
                costIcon.classList.remove('hvu-hide');
                costIcon.style.backgroundImage = `url('/classic-game/res/icon/Item/item_${t.costItemId}.png')`;
            }
            const btn = toggleEl(p, 'Button_sure', !done);
            toggleEl(p, 'Image_reward_over', done);
            setTxt(p, 'Text_sure', done ? 'Đã xong' : 'Xây dựng');
            if (btn) {
                btn.querySelectorAll('.hvu-text').forEach(tx => { tx.textContent = done ? 'Đã xong' : 'Xây dựng'; });
            }
            if (btn && !done) {
                btn.onclick = (ev) => {
                    ev.stopPropagation();
                    withActionLock(async () => {
                        try {
                            const res = await GameApi.buildOriginalGuild(t.id);
                            orig = res.overview || await GameApi.getOriginalGuild();
                            showToast(res?.message || `${title} thành công!`);
                            const next = await syncOverview();
                            if (next) ov = next;
                            draw();
                        } catch (e) { showToast(e.message || 'Xây dựng Bang thất bại', true); }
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
    ui.text('Text_reward', 'Thưởng sự kiện');
    ui.text('Text_skill', 'Kỹ năng Boss');
    let bossTab = 'reward';
    let bossHeroUrls = [];
    ui.click('Button_reward', () => { bossTab = 'reward'; draw(); });
    ui.click('Button_skill', () => { bossTab = 'skill'; draw(); });

    Promise.all([
        GameApi.getOriginalHeroCollection().catch(() => null),
        GameApi.getOriginalHeroFormation().catch(() => null),
    ]).then(([col, form]) => {
        const byInst = new Map();
        for (const entry of (col?.heroes || [])) {
            const defModel = entry?.source?.modelId || null;
            for (const inst of (entry?.instances || [])) {
                const mid = inst?.selectedModelId || defModel;
                if (mid) byInst.set(Number(inst.instanceId ?? inst.id), `/classic-game/res/icon/HeroHead/herohead_${mid}.png`);
            }
        }
        bossHeroUrls = (form?.slots || [])
            .map(s => byInst.get(Number(s?.originalHeroInstanceId)))
            .filter(Boolean);
        draw();
    });

    function draw() {
        const g = ov.currentGuild;
        const m = ov.memberStatus;
        const left = Math.max(0, (m.dailyBossLimit || 0) - (m.bossAttemptsUsedToday || 0));
        const pct = Math.min(100, (g.bossCurrentHp / Math.max(1, g.bossMaxHp)) * 100);
        const bar = ui.el('LoadingBar_blood_1');
        if (bar) ui.bar(bar, pct);
        const bNum = ui.text('Text_blood_num', `${fmtCompact(g.bossCurrentHp)} / ${fmtCompact(g.bossMaxHp)}`);
        if (bNum) {
            bNum.style.left = '200px';
            bNum.style.width = '320px';
            bNum.style.bottom = '15px';
            bNum.style.justifyContent = 'center';
            bNum.style.fontSize = '18px';
            bNum.style.color = '#fff';
            bNum.style.zIndex = '10';
        }
        const tips1 = ui.text('Text_tips_1', `Boss Bang Hội • Cấp ${g.bossStage}`);
        if (tips1) {
            tips1.style.left = '227px';
            tips1.style.width = '266px';
            tips1.style.bottom = '44px';
            tips1.style.justifyContent = 'center';
            tips1.style.fontSize = '20px';
            tips1.style.color = '#ffe873';
            tips1.style.textShadow = '0 1px 3px #000';
            tips1.style.zIndex = '10';
        }
        ui.hide('Text_all_num');
        ui.text('Text_last_num', `${left}/${m.dailyBossLimit}`);

        // Hiển thị Boss + đội hình xuất chiến hiện tại trên Panel_heros
        const bossSlot = ui.el('Panel_hero_boss');
        if (bossSlot) {
            const bossHead = GUILD_BOSS_HEADS[(Math.max(1, g.bossStage || 1) - 1) % GUILD_BOSS_HEADS.length];
            bossSlot.innerHTML = `<div style="position:relative;width:132px;height:132px;margin:-16px 0 0 -16px;border-radius:16px;border:3px solid #ff5a36;box-shadow:0 0 22px rgba(255,70,40,.65);background:url('/classic-game/res/icon/HeroHead/${bossHead}.png') center/cover no-repeat">
                <div style="position:absolute;left:50%;bottom:-14px;transform:translateX(-50%);padding:2px 10px;border-radius:10px;background:#8e170b;border:1px solid #ffd57a;color:#ffe694;font:800 16px HVBV-UTM,sans-serif;white-space:nowrap">BOSS Lv.${g.bossStage}</div>
            </div>`;
        }
        for (let i = 1; i <= 7; i++) {
            const slotEl = ui.el(`Panel_hero_${i}`);
            if (!slotEl) continue;
            const curLeft = parseFloat(slotEl.style.left || '0');
            if (curLeft < 16) slotEl.style.left = '16px';
            const url = bossHeroUrls[i - 1] || null;
            if (url) {
                slotEl.innerHTML = `<div style="width:84px;height:84px;margin:8px;border-radius:12px;border:2px solid #ffd87a;background:url('${url}') center/cover no-repeat;box-shadow:0 3px 10px rgba(0,0,0,.55)"></div>`;
            } else {
                slotEl.innerHTML = '';
            }
        }

        tabHighlight(ui.el('Button_reward'), bossTab === 'reward');
        tabHighlight(ui.el('Button_skill'), bossTab === 'skill');
        ui.show('ListView_reward', bossTab === 'reward');
        ui.show('ListView_skill', bossTab === 'skill');

        const rewardList = ui.el('ListView_reward');
        if (rewardList) {
            rewardList.innerHTML = '';
            const box = document.createElement('div');
            box.className = 'hvu hvu-text hvu-wrap';
            box.style.cssText = 'position:relative;display:block;width:620px;padding:10px;font-size:20px;font-weight:700;color:#4a2408;text-shadow:none;line-height:1.45';
            box.textContent = `Phần thưởng Boss Cấp ${g.bossStage}: Mỗi lượt đánh thưởng Xu Bang theo sát thương + Vàng. Hạ gục Boss tăng cấp Boss lên Cấp ${(g.bossStage || 1) + 1} và thưởng lớn Xu Bang cho thành viên kết liễu!`;
            rewardList.appendChild(box);
        }
        const skillList = ui.el('ListView_skill');
        if (skillList) {
            skillList.innerHTML = '';
            const box = document.createElement('div');
            box.className = 'hvu hvu-text hvu-wrap';
            box.style.cssText = 'position:relative;display:block;width:620px;padding:10px;font-size:20px;font-weight:700;color:#4a2408;text-shadow:none;line-height:1.45';
            box.textContent = `Boss Bang Cấp ${g.bossStage} • HP: ${fmt(g.bossCurrentHp)} / ${fmt(g.bossMaxHp)} • Kỹ năng: Hắc Ám Trùng Kích (sát thương toàn đội & phá giáp), Cuồng Nộ Thủ Lĩnh (tăng Công theo hiệp). Còn ${left}/${m.dailyBossLimit} lượt đánh hôm nay.`;
            skillList.appendChild(box);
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
                            ground: 4003,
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
    ui.show('Button_reset', true);
    ui.text('Text_reset', 'Đặt lại');
    ui.click('Button_reset', async () => {
        const totalLv = (ov.techs || []).reduce((acc, t) => acc + Number(t.level || 0), 0);
        if (totalLv <= 0) {
            showToast('Chưa có cấp kỹ năng Bang nào để đặt lại.', true);
            return;
        }
        const ok = await openComicConfirmModal({
            ribbonPrefix: 'Đặt lại',
            ribbonAccent: 'Kỹ Năng Bang',
            sectionTitle: 'Nghiên Cứu Bang Hội',
            title: 'Đặt lại toàn bộ kỹ năng Bang?',
            desc: 'Tất cả nhánh nghiên cứu sẽ về cấp 0 và hoàn trả 100% Xu Bang đã tiêu.',
            confirmLabel: 'Đặt lại',
            confirmTone: 'red'
        });
        if (!ok) return;
        await withActionLock(async () => {
            try {
                const res = await GameApi.resetGuildTech();
                showToast('Đã đặt lại kỹ năng Bang và hoàn trả 100% Xu Bang!');
                const next = await syncOverview();
                if (next) { ov = next; draw(); }
                await showRewardPopup(res, { title: 'HOÀN TRẢ KỸ NĂNG BANG', subtitle: 'Hoàn trả 100% Xu Bang' });
            } catch (e) { showToast(e.message || 'Không thể đặt lại kỹ năng Bang', true); }
        });
    });
    ui.hide('Panel_att');
    ui.all('Text_att_num_add').forEach(el => ui.hide(el));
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

        const gradeEl = ui.text('Text_grade', `${cur.roleName} • Cấp ${cur.level}/${cur.maxLevel}`);
        if (gradeEl) {
            gradeEl.style.bottom = '488px';
            gradeEl.style.color = '#ffe873';
            gradeEl.style.textShadow = '0 1px 3px #000';
            gradeEl.style.zIndex = '10';
        }
        ui.hide('Text_now_att');
        ui.hide('Text_now_att_num');
        ['Image_devotion', 'Image_coin'].forEach(n => {
            const ic = ui.el(n);
            if (ic) {
                ic.style.backgroundImage = `url('/classic-game/res/icon/Item/item_8007.png')`;
                ic.style.backgroundSize = 'contain';
            }
        });

        const attList = ui.el('ListView_att');
        if (attList) {
            attList.innerHTML = '';
            const info = document.createElement('div');
            info.className = 'hvu hvu-text hvu-wrap';
            info.style.cssText = 'position:relative;display:block;width:620px;padding:12px;font-size:21px;font-weight:700;color:#4a2408;text-shadow:none;line-height:1.4';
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
    ['ListView_wide', 'ListView_shop', 'Panel_skin', 'Panel_hero_show', 'Panel_skin_show', 'Panel_prop_show',
        'Panel_skill_show', 'Panel_item_show', 'Image_btn_2', 'Image_btn_3', 'Image_btn_4', 'Image_btn_5', 'Image_btn_6',
        'Image_cost_coin_2_bg', 'Button_refresh_free', 'Text_refresh_time', 'Text_time', 'Text_des10', 'Panel_layers']
        .forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    const coin1 = ui.el('Image_cost_coin_1');
    if (coin1) { coin1.style.backgroundImage = `url('/classic-game/res/icon/Item/item_8007.png')`; coin1.style.backgroundSize = 'contain'; }

    const tab1 = ui.el('Image_btn_1');
    if (tab1) {
        tab1.style.width = '164px';
        tab1.style.left = '12px';
        tab1.style.backgroundImage = `url('${uiTex('ui_shopcentre_4.png')}')`;
        const lbl = tab1.querySelector('[data-n="Text_btn"]');
        if (lbl) { lbl.textContent = 'Tiệm Bang'; lbl.style.left = '0px'; lbl.style.width = '164px'; lbl.style.justifyContent = 'center'; lbl.style.color = '#3b2200'; lbl.style.fontWeight = '900'; }
    }
    const shopBannerTitle = document.createElement('div');
    shopBannerTitle.className = 'hvu hvu-text';
    shopBannerTitle.style.cssText = 'left:48px;bottom:1098px;width:624px;height:46px;justify-content:center;align-items:center;'
        + 'font:900 26px HVBV-UTM,sans-serif;color:#5b2c06;text-shadow:0 1px 0 rgba(255,255,255,.7);pointer-events:none;z-index:10';
    shopBannerTitle.textContent = 'TIỆM BANG HỘI • ĐỔI VẬT PHẨM BẰNG XU BANG';
    ui.root.appendChild(shopBannerTitle);

    function draw() {
        paintShopRefresh(ui, { used: ov.shopRefreshesToday, limit: ov.shopRefreshLimit, cost: ov.shopRefreshCost }, async () => {
            await GameApi.refreshGuildShop();
            ov = await syncOverview() || ov;
            draw();
        });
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
                const GUILD_OFFER_ICONS = {
                    GUILD_SHARD_CHEST: '/classic-game/res/icon/Item/item_1006.png',
                    GUILD_GEAR_CHEST: '/classic-game/res/icon/Item/item_1003.png',
                    GUILD_STONES_150: '/classic-game/res/icon/Item/item_8003.png',
                    GUILD_TICKET_2: '/classic-game/res/icon/Item/item_1001.png',
                };
                const directIcon = GUILD_OFFER_ICONS[o.code] || null;
                const key = emojiIconKey(o.icon);
                const imgHtml = directIcon ? null : (key ? packIcon(key, 88) : null);
                const cellOpts = directIcon
                    ? { icon: directIcon, quality: 4 }
                    : { iconHtml: imgHtml || packIcon('item:HERO_BOX', 88) || '', quality: 4 };
                mountItem(cell.querySelector('[data-n="Panel_item"]'), itemCell(cellOpts));
                const nm = setTxt(cell, 'Text_item_name', o.name);
                if (nm) {
                    nm.style.display = 'block';
                    Object.assign(nm.style, { left: '-10px', bottom: '3px', height: '24px', lineHeight: '24px' }); // CSB để cao 0 nên tên bị cắt
                    nm.style.width = '164px';
                    nm.style.maxWidth = '164px';
                    nm.style.whiteSpace = 'nowrap';
                    nm.style.overflow = 'hidden';
                    nm.style.textOverflow = 'ellipsis';
                    nm.style.textAlign = 'center';
                    nm.style.fontSize = '16px';
                    nm.style.color = '#fff';
                }
                const priceIconEl = cell.querySelector('[data-n="Image_item_icon"]') || cell.querySelector('[data-n="Image_cost_coin"]');
                if (priceIconEl) {
                    priceIconEl.style.backgroundImage = `url('/classic-game/res/icon/Item/item_8007.png')`;
                    priceIconEl.style.backgroundSize = 'contain';
                }
                const cost = setTxt(cell, 'Text_cost_num', `${fmtCompact(o.price)} Xu`);
                if (cost) cost.style.color = ov.guildCoins >= o.price ? '#fff' : '#ff6b6b';

                cell.style.cursor = o.purchased ? 'default' : 'pointer';
                cell.onclick = async (ev) => {
                    ev.stopPropagation();
                    if (o.purchased) { showToast('Món này đã đổi hôm nay.'); return; }
                    if (ov.guildCoins < o.price) { showToast('Không đủ Xu Bang Hội.', true); return; }
                    const qty = await openShopBuyModal({
                        itemCellOpts: cellOpts,
                        name: o.name,
                        currencyIcon: '/classic-game/res/icon/Item/item_8007.png',
                        currencyName: 'Xu Bang',
                        unitPrice: o.price,
                        balance: ov.guildCoins,
                        maxQty: 1,
                        confirmLabel: 'Đổi ngay',
                    });
                    if (!qty) return;
                    withActionLock(async () => {
                        try {
                            const r = await GameApi.buyGuildShopOffer(o.code);
                            showToast(r?.message || `Đã đổi ${o.name}`);
                            const next = await syncOverview();
                            if (next) { ov = next; draw(); }
                            await showRewardPopup(r, {
                                title: 'ĐỔI QUÀ TIỆM BANG',
                                fallbackItems: [{ name: o.name, iconHtml: imgHtml || '', quality: 4, count: 1, desc: o.description }],
                            });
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
