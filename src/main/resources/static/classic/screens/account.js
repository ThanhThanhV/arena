// Classic — Hệ thống Đăng nhập, Tài khoản & Hồ sơ cá nhân chuẩn CSB gốc:
// - UISpace.json       (Hồ sơ người chơi / xem hồ sơ người khác)
// - UILogin.json       (Đăng nhập / Đăng ký / Liên kết tài khoản Khách)
// - UISpaceSetUp.json  (Cài đặt âm thanh / Đổi tài khoản / Đổi mật khẩu / Đăng xuất / Giftcode)
// - UISpaceRename.json (Đổi tên nhân vật — lần đầu miễn phí, từ lần 2 tốn 200 KC)

import { itemCell, mountItem, openHvbvScreen, originalStarBadge, uiTex } from '../engine/csb-ui.js';
import { AudioEngine } from '../engine/audio.js';
import { GameApi } from '../core/api.js';
import { openClassicInputModal, openComicConfirmModal } from '../core/confirm.js';
import { getGuideState, getRegisteredFeatureGuides, loadGuideState, resetAllGuides, setGuideEnabled } from '../core/guide.js';
import { refreshState, showToast, state, withActionLock } from '../core/state.js';
import { runSparWithPlayer } from './friends.js';

const ICON = '/classic-game/res/icon/';
const setBg = (el, url) => { if (el) el.style.backgroundImage = url ? `url('${url}')` : ''; };
const headUrl = (modelId) => `${ICON}HeroHead/herohead_${modelId || 0}.png`;

function extractModelId(assetKey) {
    const s = String(assetKey || '');
    if (s.startsWith('sanim_')) return s.slice(6);
    if (/^\d+$/.test(s)) return s;
    return '0';
}

function centerActionPanel(ui) {
    const p = ui.el('Panel_aciton');
    if (p) {
        p.style.left = '0px';
        p.style.bottom = '0px';
    }
}

function makeInput(placeholder, type = 'text', value = '') {
    const inp = document.createElement('input');
    inp.type = type;
    inp.value = value;
    inp.placeholder = placeholder;
    inp.autocomplete = type === 'password' ? 'current-password' : 'username';
    inp.style.cssText = 'width:100%;height:100%;box-sizing:border-box;border:none;outline:none;background:transparent;'
        + "color:#2a1d11;font:700 22px/1.2 'HVBV-UTM',system-ui,sans-serif;padding:0 12px;pointer-events:auto";
    return inp;
}

// =====================================================================
// 1. UILogin — Đăng nhập / Đăng ký / Liên kết tài khoản Khách
// =====================================================================
export async function openLoginModal({ onAuthChanged = null } = {}) {
    const authMe = await GameApi.getAuthMe().catch(() => ({ authenticated: false, guest: true }));
    const ui = await openHvbvScreen('UILogin', { touchClose: false });

    const tfUser = ui.el('TextField_1');
    const tfPass = ui.el('TextField_2');
    const authUname = authMe?.username || authMe?.accountUsername || authMe?.displayName || '';
    const userInput = makeInput('Nhập tên đăng nhập (3–24 ký tự)', 'text', authUname);
    const passInput = makeInput('Nhập mật khẩu (từ 6 ký tự)', 'password', '');

    if (tfUser) {
        tfUser.innerHTML = '';
        tfUser.style.left = '136px';
        tfUser.style.width = '452px';
        tfUser.style.height = '48px';
        tfUser.style.pointerEvents = 'auto';
        tfUser.appendChild(userInput);
    }
    if (tfPass) {
        tfPass.innerHTML = '';
        tfPass.style.left = '136px';
        tfPass.style.width = '452px';
        tfPass.style.height = '48px';
        tfPass.style.pointerEvents = 'auto';
        tfPass.appendChild(passInput);
    }

    ui.text('Text_user_name_des', 'Tài khoản:');
    ui.text('Text_password_des', 'Mật khẩu:');
    ui.text('Text_regist', 'Đăng ký');
    ui.text('Text_login', 'Đăng nhập');
    ['Text_regist', 'Text_login'].forEach(n => {
        const el = ui.el(n);
        if (el) el.style.textShadow = '0 2px 3px rgba(0,0,0,.65)';
    });
    ['Text_user_name_des', 'Text_password_des'].forEach(n => {
        const el = ui.el(n);
        if (el) { el.style.width = '200px'; el.style.whiteSpace = 'nowrap'; }
    });

    // Thanh trạng thái tài khoản & tùy chọn giữ tiến trình Khách khi đăng ký
    const action = ui.el('Panel_action') || ui.root;
    const statusRow = document.createElement('div');
    statusRow.className = 'hvu';
    statusRow.style.cssText = 'left:92px;bottom:496px;width:540px;height:66px;display:flex;flex-direction:column;'
        + 'align-items:center;justify-content:center;gap:6px;pointer-events:auto;z-index:20;';
    const keepWrap = document.createElement('label');
    keepWrap.style.cssText = 'display:flex;align-items:center;gap:8px;cursor:pointer;color:#4a2b0d;font:700 18px system-ui;';
    const keepCb = document.createElement('input');
    keepCb.type = 'checkbox';
    keepCb.checked = true;
    keepCb.style.cssText = 'width:20px;height:20px;accent-color:#d96b08;cursor:pointer';
    const keepSpan = document.createElement('span');
    keepSpan.textContent = authMe?.authenticated
        ? `Đang đăng nhập: ${authUname} (ID #${authMe.playerId})`
        : 'Giữ nguyên tiến trình Khách hiện tại khi Đăng ký';
    if (authMe?.authenticated) keepCb.style.display = 'none';
    keepWrap.append(keepCb, keepSpan);
    statusRow.appendChild(keepWrap);
    action.appendChild(statusRow);

    // Nút đóng góc trên phải + chạm nền để đóng
    const closeHint = document.createElement('div');
    closeHint.className = 'hvu hvu-clickable';
    closeHint.style.cssText = `left:135px;bottom:340px;width:450px;height:48px;background:url('${uiTex('common_102.png')}') center/contain no-repeat;cursor:pointer;pointer-events:auto;z-index:20`;
    closeHint.onclick = () => ui.close();
    action.appendChild(closeHint);
    ui.click('Panel_touch', () => ui.close());

    const afterAuthSuccess = async (res, verb) => {
        await refreshState();
        document.dispatchEvent(new CustomEvent('classic:original-heroes-changed'));
        document.dispatchEvent(new CustomEvent('classic:auth-changed', { detail: res }));
        showToast(`${verb} thành công! Xin chào ${res.displayName || res.username || res.accountUsername}!`);
        ui.close();
        if (typeof onAuthChanged === 'function') await onAuthChanged(res);
    };

    ui.click('Button_login', () => withActionLock(async () => {
        const u = userInput.value.trim();
        const p = passInput.value;
        if (!u || !p) {
            showToast('Vui lòng nhập đầy đủ tài khoản và mật khẩu.', true);
            return;
        }
        try {
            const res = await GameApi.loginAccount(u, p);
            await afterAuthSuccess(res, 'Đăng nhập');
        } catch (e) {
            showToast(e.message || 'Đăng nhập thất bại.', true);
        }
    }));

    ui.click('Button_regist', () => withActionLock(async () => {
        const u = userInput.value.trim();
        const p = passInput.value;
        if (!u || !p) {
            showToast('Vui lòng nhập tài khoản (3–24 ký tự) và mật khẩu (≥6 ký tự).', true);
            return;
        }
        try {
            const res = await GameApi.registerAccount(u, p, u, !!keepCb.checked);
            await afterAuthSuccess(res, 'Đăng ký');
        } catch (e) {
            showToast(e.message || 'Đăng ký thất bại.', true);
        }
    }));

    return ui;
}

// =====================================================================
// 2. Đổi mật khẩu (dùng hộp thoại UISpaceRename / form 2 dòng)
// =====================================================================
async function openChangePasswordModal() {
    const oldPass = await openClassicInputModal({
        title: 'Đổi mật khẩu (Bước 1/2)',
        desc: 'Nhập mật khẩu hiện tại của tài khoản:',
        placeholder: 'Mật khẩu hiện tại',
        confirmLabel: 'Tiếp tục',
    });
    if (!oldPass) return;
    const newPass = await openClassicInputModal({
        title: 'Đổi mật khẩu (Bước 2/2)',
        desc: 'Nhập mật khẩu mới (từ 6 đến 72 ký tự):',
        placeholder: 'Mật khẩu mới',
        confirmLabel: 'Đổi mật khẩu',
    });
    if (!newPass) return;
    await withActionLock(async () => {
        try {
            await GameApi.changeAccountPassword(oldPass, newPass);
            showToast('Đổi mật khẩu thành công!');
        } catch (e) {
            showToast(e.message || 'Không thể đổi mật khẩu.', true);
        }
    });
}

// =====================================================================
// 3. UISpaceSetUp — Cài đặt hệ thống & quản lý tài khoản
// =====================================================================
export async function openSpaceSetup({ onAuthChanged = null } = {}) {
    const [authMe] = await Promise.all([
        GameApi.getAuthMe().catch(() => ({ authenticated: false, guest: true })),
        loadGuideState(true).catch(() => null),
    ]);
    let onGuideChanged = null;
    const ui = await openHvbvScreen('UISpaceSetUp', {
        touchClose: true,
        onClose: () => {
            if (onGuideChanged) document.removeEventListener('classic:guide-changed', onGuideChanged);
        },
    });

    // Ẩn các nút ngoài khung (x > 1000) & thanh tốc độ không dùng
    ['Button_bug', 'Button_code', 'Button_community', 'Button_language', 'Button_binding', 'Button_faq',
        'Panel_goods', 'Text_speedup', 'Image_speedup', 'Panel_speed_button_1', 'Panel_speed_button_4',
        'Panel_speed_button_12', 'Image_speedgo1', 'Image_speedgo4', 'Image_speedgo12']
        .forEach(n => ui.hide(n));

    ui.text('Text_sound_des', 'Cài đặt hệ thống & Tài khoản');
    const srvDes = ui.text('Text_server_des', 'Trạng thái:');
    if (srvDes) { srvDes.style.left = '62px'; srvDes.style.fontSize = '18px'; }
    const srvEl = ui.el('Text_server');
    const authName = authMe?.username || authMe?.accountUsername || authMe?.displayName || '';
    if (srvEl) {
        srvEl.textContent = authMe?.authenticated ? `TK: ${authName}` : 'Khách (Guest)';
        srvEl.style.width = '122px';
        srvEl.style.left = '162px';
        srvEl.style.whiteSpace = 'nowrap';
        srvEl.style.overflow = 'hidden';
        srvEl.style.textOverflow = 'ellipsis';
        srvEl.style.fontSize = '14px';
    }
    const srvBg = ui.el('Image_26');
    if (srvBg) { srvBg.style.width = '130px'; srvBg.style.left = '156px'; }

    // 3 checkbox âm thanh đồng bộ AudioEngine
    const audioOpts = [
        { cb: 'CheckBox_music', key: 'bgm' },
        { cb: 'CheckBox_soundeffect', key: 'sfx' },
        { cb: 'CheckBox_sound', key: 'voice' },
    ];
    const syncCheck = (cbName, checked) => {
        const el = ui.el(cbName);
        if (el) setBg(el, uiTex(checked ? 'common_42.png' : 'common_43.png'));
    };
    const settings = AudioEngine.getSettings ? AudioEngine.getSettings() : { bgm: true, sfx: true, voice: true };
    audioOpts.forEach(({ cb, key }) => {
        syncCheck(cb, settings[key] !== false);
        ui.click(cb, () => {
            const cur = AudioEngine.getSettings ? AudioEngine.getSettings() : settings;
            const next = !(cur[key] !== false);
            if (AudioEngine.setChannelEnabled) AudioEngine.setChannelEnabled(key, next);
            else if (AudioEngine.toggleMuteAll) AudioEngine.toggleMuteAll();
            syncCheck(cb, next);
        });
    });

    // 2 checkbox đồ họa lưu localStorage
    let lowGfx = localStorage.getItem('classic_low_gfx') === '1';
    let fitScr = localStorage.getItem('classic_fit_screen') !== '0';
    syncCheck('CheckBox_fit', fitScr);
    syncCheck('CheckBox_quality', lowGfx);
    ui.click('CheckBox_fit', () => {
        fitScr = !fitScr;
        localStorage.setItem('classic_fit_screen', fitScr ? '1' : '0');
        syncCheck('CheckBox_fit', fitScr);
    });
    ui.click('CheckBox_quality', () => {
        lowGfx = !lowGfx;
        localStorage.setItem('classic_low_gfx', lowGfx ? '1' : '0');
        syncCheck('CheckBox_quality', lowGfx);
    });

    // Vùng quản lý tài khoản ngay giữa popup (bổ sung Đổi mật khẩu / Giftcode gọn gàng)
    const action = ui.el('Panel_action') || ui.root;
    const accBar = document.createElement('div');
    accBar.className = 'hvu';
    accBar.style.cssText = 'left:76px;bottom:562px;width:568px;height:66px;display:flex;flex-wrap:wrap;'
        + 'align-items:center;justify-content:center;gap:14px;pointer-events:auto;z-index:20';
    const mkBtn = (label, bg, onClick) => {
        const b = document.createElement('button');
        b.type = 'button';
        b.style.cssText = `padding:10px 20px;border-radius:10px;border:2px solid #fff0b8;background:${bg};`
            + "color:#fff;font:700 19px/1.1 'HVBV-UTM',system-ui;cursor:pointer;text-shadow:0 1px 2px #000;"
            + 'box-shadow:0 3px 8px rgba(0,0,0,.35)';
        b.textContent = label;
        b.onclick = onClick;
        return b;
    };
    accBar.appendChild(mkBtn(
        authMe?.authenticated ? 'Đổi mật khẩu' : 'Đăng ký / Liên kết TK',
        'linear-gradient(180deg,#4c8df5,#2356b8)',
        () => {
            if (authMe?.authenticated) openChangePasswordModal();
            else {
                ui.close();
                openLoginModal({ onAuthChanged });
            }
        }
    ));
    accBar.appendChild(mkBtn(
        'Nhập Giftcode',
        'linear-gradient(180deg,#e99c26,#b86308)',
        async () => {
            const code = await openClassicInputModal({
                title: 'Nhập Mã Quà Tặng',
                desc: 'Nhập Giftcode để nhận thưởng trực tiếp vào túi:',
                placeholder: 'Ví dụ: WELCOME2026',
                confirmLabel: 'Đổi quà',
            });
            if (!code) return;
            await withActionLock(async () => {
                try {
                    const res = await GameApi.redeemGiftcode(code.trim());
                    await refreshState();
                    showToast(res?.message || 'Đổi Giftcode thành công!');
                } catch (e) {
                    showToast(e.message || 'Giftcode không hợp lệ hoặc đã dùng.', true);
                }
            });
        }
    ));
    action.appendChild(accBar);

    // Khu vực cài đặt Hệ thống Hướng Dẫn Người Chơi (bật/tắt + xem lại từ đầu)
    const guidePanel = document.createElement('div');
    guidePanel.className = 'hvu';
    guidePanel.dataset.n = 'Panel_guide_setup';
    guidePanel.style.cssText = 'left:66px;bottom:426px;width:588px;min-height:112px;padding:12px 16px;'
        + 'border-radius:12px;background:rgba(130,86,36,.10);border:2px solid rgba(154,104,48,.32);'
        + 'display:flex;align-items:center;justify-content:space-between;gap:12px;pointer-events:auto;z-index:20;';

    const guideLeft = document.createElement('div');
    guideLeft.style.cssText = 'display:flex;align-items:center;gap:12px;flex:1;min-width:0;cursor:pointer;';

    const guideCb = document.createElement('div');
    guideCb.dataset.n = 'CheckBox_guide';
    guideCb.className = 'hvu-clickable';
    guideCb.style.cssText = 'width:44px;height:44px;flex:0 0 44px;background-size:100% 100%;background-repeat:no-repeat;';

    const guideTextWrap = document.createElement('div');
    guideTextWrap.style.cssText = 'display:flex;flex-direction:column;gap:4px;min-width:0;';
    const guideTitle = document.createElement('div');
    guideTitle.style.cssText = "color:#4a2608;font:800 20px/1.15 'HVBV-UTM',system-ui;white-space:nowrap;";
    guideTitle.textContent = 'Hướng dẫn từng chức năng';
    const guideStatus = document.createElement('div');
    guideStatus.dataset.n = 'Text_guide_status';
    guideStatus.style.cssText = "font:700 15px/1.25 'HVBV-UTM',system-ui;color:#6b553f;";
    guideTextWrap.append(guideTitle, guideStatus);
    guideLeft.append(guideCb, guideTextWrap);

    const guideResetBtn = document.createElement('button');
    guideResetBtn.type = 'button';
    guideResetBtn.dataset.n = 'Button_guide_reset';
    guideResetBtn.style.cssText = 'padding:10px 14px;border-radius:10px;border:2px solid #ffe5a3;'
        + 'background:linear-gradient(180deg,#d97b24,#9e4c08);color:#fff;flex:0 0 auto;white-space:nowrap;'
        + "font:700 17px/1.1 'HVBV-UTM',system-ui;cursor:pointer;text-shadow:0 1px 2px #000;"
        + 'box-shadow:0 3px 8px rgba(0,0,0,.32);';
    guideResetBtn.textContent = 'Xem lại từ đầu';

    const syncGuideUi = () => {
        const gs = getGuideState();
        const doneCount = gs.completedFeatures.length;
        const totalCount = getRegisteredFeatureGuides().length;
        const countLabel = totalCount > 0 ? `${doneCount}/${totalCount}` : String(doneCount);
        const checked = gs.serverEnabled && gs.playerEnabled;
        setBg(guideCb, uiTex(checked ? 'common_42.png' : 'common_43.png'));
        guideCb.style.opacity = gs.serverEnabled ? '1' : '0.45';
        guideLeft.style.cursor = gs.serverEnabled ? 'pointer' : 'not-allowed';
        if (!gs.serverEnabled) {
            guideStatus.textContent = 'Máy chủ đang tắt hướng dẫn (academy.guide.enabled=false)';
            guideStatus.style.color = '#b91c1c';
        } else if (gs.playerEnabled) {
            guideStatus.textContent = `Đang bật • Đã xem ${countLabel} chức năng (mỗi mục 1 lần)`;
            guideStatus.style.color = '#15803d';
        } else {
            guideStatus.textContent = `Đang tắt • Đã xem ${countLabel} chức năng`;
            guideStatus.style.color = '#6b553f';
        }
        guideResetBtn.style.opacity = doneCount > 0 ? '1' : '0.68';
    };

    guideLeft.onclick = () => withActionLock(async () => {
        const gs = getGuideState();
        if (!gs.serverEnabled) {
            showToast('Máy chủ đang tắt hệ thống hướng dẫn.', true);
            return;
        }
        try {
            const next = await setGuideEnabled(!gs.playerEnabled);
            syncGuideUi();
            showToast(next.effectiveEnabled ? 'Đã bật hướng dẫn từng chức năng.' : 'Đã tắt hướng dẫn từng chức năng.');
        } catch (e) {
            showToast(e.message || 'Không thể cập nhật cài đặt hướng dẫn.', true);
        }
    });

    guideResetBtn.onclick = async () => {
        const gs = getGuideState();
        if (gs.completedFeatures.length === 0) {
            showToast('Tất cả hướng dẫn đã ở trạng thái chưa xem.');
            return;
        }
        const ok = await openComicConfirmModal({
            title: 'Xem lại hướng dẫn từ đầu',
            desc: `Đặt lại tiến độ của ${gs.completedFeatures.length} chức năng đã xem để hiển thị lại hướng dẫn khi mở từng màn?`,
            confirmLabel: 'Đặt lại',
        });
        if (!ok) return;
        await withActionLock(async () => {
            try {
                await resetAllGuides();
                syncGuideUi();
                showToast('Đã đặt lại tiến độ hướng dẫn! Các màn sẽ hướng dẫn lại 1 lần.');
            } catch (e) {
                showToast(e.message || 'Không thể đặt lại tiến độ hướng dẫn.', true);
            }
        });
    };

    onGuideChanged = () => syncGuideUi();
    document.addEventListener('classic:guide-changed', onGuideChanged);
    syncGuideUi();

    guidePanel.append(guideLeft, guideResetBtn);
    action.appendChild(guidePanel);

    ui.text('Text_switching', authMe?.authenticated ? 'Đổi tài khoản' : 'Đăng nhập');
    ui.text('Text_quit', authMe?.authenticated ? 'Đăng xuất' : 'Phiên mới');
    ui.click('Button_switching', () => {
        ui.close();
        openLoginModal({ onAuthChanged });
    });
    ui.click('Button_quit', async () => {
        const curUname = authMe?.username || authMe?.accountUsername || authMe?.displayName || '';
        const ok = await openComicConfirmModal({
            title: authMe?.authenticated ? 'Đăng xuất tài khoản' : 'Tạo phiên Khách mới',
            desc: authMe?.authenticated
                ? `Bạn muốn đăng xuất khỏi tài khoản "${curUname}"? Tiến trình tài khoản vẫn được lưu an toàn.`
                : 'Tạo phiên Khách mới? (Hãy đăng ký tài khoản nếu muốn giữ lại tiến trình hiện tại!)',
            confirmLabel: authMe?.authenticated ? 'Đăng xuất' : 'Tạo mới',
            confirmTone: 'red',
        });
        if (!ok) return;
        await withActionLock(async () => {
            try {
                const res = await GameApi.logoutAccount();
                await refreshState();
                document.dispatchEvent(new CustomEvent('classic:original-heroes-changed'));
                document.dispatchEvent(new CustomEvent('classic:auth-changed', { detail: res }));
                showToast(authMe?.authenticated ? 'Đã đăng xuất về chế độ Khách.' : 'Đã tạo phiên Khách mới.');
                ui.close();
                if (typeof onAuthChanged === 'function') await onAuthChanged(res);
            } catch (e) {
                showToast(e.message || 'Không thể đăng xuất.', true);
            }
        });
    });

    ui.click('Image_9', () => ui.close());
    return ui;
}

// =====================================================================
// 4. Chọn ảnh đại diện / Tôn hiệu (mở từ UISpace)
// =====================================================================
async function openAvatarPickerModal(card, onUpdated) {
    const col = await GameApi.getOriginalHeroCollection().catch(() => ({ heroes: [] }));
    const models = [];
    const seen = new Set();
    for (const entry of (col.heroes || [])) {
        if (!entry.owned) continue;
        const mid = entry.instances?.[0]?.selectedModelId || entry.source?.modelId;
        if (mid && !seen.has(String(mid))) {
            seen.add(String(mid));
            models.push({ modelId: String(mid), name: entry.source?.originalName || entry.source?.name || `#${mid}` });
        }
    }
    if (!models.length) {
        showToast('Chưa có tướng sở hữu để chọn làm ảnh đại diện.', true);
        return;
    }

    const ui = await openHvbvScreen('UIRule', { touchClose: true });
    ui.hide('Panel_title');
    ui.hide('Panel_explain');
    const avTitle = ui.el('Image_title');
    if (avTitle) {
        avTitle.style.backgroundImage = 'none';
        avTitle.innerHTML = '<div class="hvu hvu-text" style="inset:0;width:100%;height:100%;justify-content:center;align-items:center;font:900 24px HVBV-UTM,sans-serif;color:#fff6d6;text-shadow:0 2px 4px #1f0802;white-space:nowrap">Chọn Ảnh Đại Diện</div>';
    }
    const list = ui.el('ListView_explain');
    if (list) {
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        list.style.gap = '10px';
        list.style.padding = '8px 6px 16px';
        list.style.overflowY = 'auto';

        const hdr = document.createElement('div');
        hdr.style.cssText = 'text-align:center;padding:8px 12px;border-radius:10px;background:linear-gradient(90deg,#e9d3a8,#f5e6c8,#e9d3a8);color:#5a2804;font:900 22px HVBV-UTM,sans-serif;flex:0 0 auto';
        hdr.textContent = 'Chọn Ảnh Đại Diện';
        list.appendChild(hdr);

        const grid = document.createElement('div');
        grid.style.cssText = 'display:grid;grid-template-columns:repeat(4,108px);justify-content:center;gap:12px;padding:6px 0';
        for (const m of models) {
            const box = document.createElement('div');
            box.style.cssText = 'display:flex;flex-direction:column;align-items:center;gap:4px;cursor:pointer;pointer-events:auto';
            const slot = document.createElement('div');
            slot.style.cssText = 'position:relative;width:100px;height:100px;';
            mountItem(slot, itemCell({ icon: headUrl(m.modelId), quality: String(card.avatarModelId) === m.modelId ? 5 : 3, size: 100 }));
            const lbl = document.createElement('div');
            lbl.style.cssText = 'width:106px;text-align:center;color:#3d2410;font:700 15px/1.15 system-ui;white-space:nowrap;overflow:hidden;text-overflow:ellipsis';
            lbl.textContent = m.name;
            box.append(slot, lbl);
            box.onclick = () => withActionLock(async () => {
                try {
                    const updated = await GameApi.setProfileAvatar(m.modelId);
                    showToast(`Đã đổi ảnh đại diện sang ${m.name}!`);
                    document.dispatchEvent(new CustomEvent('classic:original-heroes-changed'));
                    ui.close();
                    if (onUpdated) onUpdated(updated);
                } catch (e) {
                    showToast(e.message || 'Không thể đổi ảnh đại diện.', true);
                }
            });
            grid.appendChild(box);
        }
        list.appendChild(grid);
    }
}

async function openTitlePickerModal(card, onUpdated) {
    const ui = await openHvbvScreen('UIRule', { touchClose: true });
    ui.hide('Panel_title');
    ui.hide('Panel_explain');
    const tTitle = ui.el('Image_title');
    if (tTitle) {
        tTitle.style.backgroundImage = 'none';
        tTitle.innerHTML = '<div class="hvu hvu-text" style="inset:0;width:100%;height:100%;justify-content:center;align-items:center;font:900 24px HVBV-UTM,sans-serif;color:#fff6d6;text-shadow:0 2px 4px #1f0802;white-space:nowrap">Chọn Tôn Hiệu</div>';
    }
    const list = ui.el('ListView_explain');
    if (list) {
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        list.style.gap = '10px';
        list.style.padding = '8px 6px 16px';
        list.style.overflowY = 'auto';

        const hdr = document.createElement('div');
        hdr.style.cssText = 'text-align:center;padding:8px 12px;border-radius:10px;background:linear-gradient(90deg,#e9d3a8,#f5e6c8,#e9d3a8);color:#5a2804;font:900 22px HVBV-UTM,sans-serif;flex:0 0 auto';
        hdr.textContent = 'Chọn Tôn Hiệu';
        list.appendChild(hdr);

        for (const t of (card.titles || [])) {
            const active = t.code === card.titleCode;
            const row = document.createElement('div');
            row.style.cssText = `display:flex;align-items:center;justify-content:space-between;padding:12px 16px;`
                + `border-radius:10px;background:${active ? '#fff3c4' : '#f7efe0'};border:2px solid ${active ? '#d97706' : '#cfb898'};pointer-events:auto`;
            const info = document.createElement('div');
            info.innerHTML = `<div style="font:800 20px system-ui;color:#5a2804">${t.name}${active ? ' (Đang đeo)' : ''}</div>`
                + `<div style="font:600 16px system-ui;color:#6b553f;margin-top:2px">Điều kiện: ${t.condition}</div>`;
            const btn = document.createElement('button');
            btn.type = 'button';
            btn.disabled = !t.unlocked || active;
            btn.style.cssText = `padding:8px 16px;border-radius:8px;border:none;font:700 17px system-ui;cursor:${t.unlocked && !active ? 'pointer' : 'default'};`
                + `background:${active ? '#16a34a' : (t.unlocked ? '#d97706' : '#9ca3af')};color:#fff`;
            btn.textContent = active ? 'Đang đeo' : (t.unlocked ? 'Đeo' : 'Chưa mở');
            btn.onclick = () => withActionLock(async () => {
                try {
                    const updated = await GameApi.setProfileTitle(t.code);
                    showToast(`Đã đeo tôn hiệu "${t.name}"!`);
                    ui.close();
                    if (onUpdated) onUpdated(updated);
                } catch (e) {
                    showToast(e.message || 'Không thể đổi tôn hiệu.', true);
                }
            });
            row.append(info, btn);
            list.appendChild(row);
        }
    }
}

// =====================================================================
// 5. UISpace — Màn Hồ sơ người chơi (của mình hoặc xem người khác)
// =====================================================================
export async function openSpaceProfile({ playerId = null, onSpar = null, onAddFriend = null } = {}) {
    const isSelf = playerId == null;
    let card;
    let authMe;
    try {
        [card, authMe] = await Promise.all([
            isSelf ? GameApi.getProfileCard() : GameApi.getPlayerCard(playerId),
            isSelf ? GameApi.getAuthMe().catch(() => ({ authenticated: false, guest: true })) : Promise.resolve(null),
        ]);
    } catch (e) {
        showToast(e?.message || 'Không thể tải hồ sơ người chơi này.', true);
        return null;
    }

    const ui = await openHvbvScreen('UISpace', { touchClose: true });
    centerActionPanel(ui);

    // Ẩn các node ngoài khung / chế độ không dùng
    ['Panel_region_select', 'Panel_province', 'Panel_region', 'Image_no_list', 'Panel_hero_item',
        'Button_siliao', 'Button_friend_add'].forEach(n => ui.hide(n));

    let curCard = card;
    let curAuth = authMe;

    const render = () => {
        ui.text('Text_my_name', curCard.username || 'Học Viên');
        ui.text('Text_my_lv', String(curCard.level || 1));
        ui.text('Text_id', String(curCard.id || 0));
        const guildEl = ui.text('Text_my_guild', curCard.guildName || 'Không');
        if (guildEl) {
            guildEl.style.display = 'block';
            guildEl.style.width = '156px';
            guildEl.style.maxWidth = '156px';
            guildEl.style.whiteSpace = 'nowrap';
            guildEl.style.overflow = 'hidden';
            guildEl.style.textOverflow = 'ellipsis';
        }
        ui.text('Text_my_dan', curCard.titleName || 'Tân Binh');

        const mid = curCard.avatarModelId || extractModelId(curCard.showcase?.[0]?.assetKey);
        setBg(ui.el('Image_hero_head'), headUrl(mid));
        ui.show('Text_change_des', isSelf);
        ui.show('Button_name_change', isSelf);

        if (isSelf) {
            ui.show('Button_gift', true);
            const curUname = curAuth?.username || curAuth?.accountUsername || curAuth?.displayName || '';
            ui.text('Text_gift', curAuth?.authenticated ? `TK: ${curUname}` : 'Đăng nhập / ĐK');
            const giftTxt = ui.el('Text_gift');
            if (giftTxt) { giftTxt.style.fontSize = '17px'; giftTxt.style.whiteSpace = 'nowrap'; }

            ui.show('Button_risk_taking', true);
            ui.text('Text_risk_taking', 'Tài khoản');
            ui.show('Button_titles', true);
            ui.text('Text_titles', 'Tôn hiệu');
            ui.show('Button_system_setup', true);
            ui.text('Text_system_setup', 'Cài đặt');
        } else {
            ui.hide('Button_gift');
            ui.hide('Button_titles');
            ui.hide('Button_system_setup');
            const isOtherReal = Number(curCard.id || 0) > 0 && Number(curCard.id) !== Number(state.data?.profile?.id || 0);
            ui.show('Button_risk_taking', typeof onSpar === 'function' || isOtherReal);
            ui.text('Text_risk_taking', 'So tài');
            ui.show('Button_friend_add', typeof onAddFriend === 'function');
            ui.text('Text_friend_add', 'Kết bạn');
        }

        // Đội hình hiển thị (top 5 tướng gốc)
        const list = ui.el('ListView_hero_item');
        if (list) {
            list.innerHTML = '';
            list.style.display = 'flex';
            list.style.flexDirection = 'row';
            list.style.justifyContent = 'center';
            list.style.alignItems = 'center';
            list.style.gap = '10px';
            list.style.overflowX = 'auto';

            const heroes = curCard.showcase || [];
            if (!heroes.length) {
                const empty = document.createElement('div');
                empty.style.cssText = 'color:#6b553f;font:700 18px system-ui';
                empty.textContent = 'Chưa có anh hùng xuất trận';
                list.appendChild(empty);
            } else {
                for (const h of heroes) {
                    const wrap = document.createElement('div');
                    wrap.style.cssText = 'position:relative;width:106px;height:106px;flex:0 0 106px';
                    const cell = itemCell({
                        icon: headUrl(extractModelId(h.assetKey)),
                        quality: Number(h.stars) >= 10 ? 5 : Number(h.stars) >= 6 ? 4 : 3,
                        lv: h.level,
                        size: 106,
                    });
                    const stars = originalStarBadge(h.stars || 1, { width: 82, height: 18 });
                    stars.style.left = '12px';
                    stars.style.bottom = '2px';
                    wrap.append(cell, stars);
                    wrap.title = `${h.name} • Lv.${h.level} • ${h.stars}★`;
                    list.appendChild(wrap);
                }
            }
        }
    };

    const reloadSelf = async () => {
        [curCard, curAuth] = await Promise.all([
            GameApi.getProfileCard(),
            GameApi.getAuthMe().catch(() => ({ authenticated: false, guest: true })),
        ]);
        render();
    };

    if (isSelf) {
        const headBtn = ui.el('Panel_head_change');
        if (headBtn) {
            headBtn.style.pointerEvents = 'auto';
            headBtn.style.cursor = 'pointer';
            headBtn.onclick = () => openAvatarPickerModal(curCard, (u) => { curCard = u; render(); });
        }

        ui.click('Button_name_change', async () => {
            const cost = Number(curCard.nextRenameGemCost || 0);
            const next = await openClassicInputModal({
                title: 'Đổi tên nhân vật',
                desc: cost === 0 ? 'Lần đổi tên đầu tiên hoàn toàn miễn phí!' : `Chi phí đổi tên: ${cost} Kim Cương`,
                placeholder: curCard.username || 'Nhập tên mới (2–20 ký tự)',
                initialValue: curCard.username || '',
                confirmLabel: 'Đổi tên',
            });
            if (!next || next.trim() === curCard.username) return;
            await withActionLock(async () => {
                try {
                    curCard = await GameApi.renameProfile(next.trim());
                    await refreshState();
                    render();
                    showToast(`Đã đổi tên thành "${curCard.username}"!`);
                } catch (e) {
                    showToast(e.message || 'Không thể đổi tên.', true);
                }
            });
        });

        ui.click('Button_gift', () => openLoginModal({ onAuthChanged: reloadSelf }));
        ui.click('Button_risk_taking', () => openLoginModal({ onAuthChanged: reloadSelf }));
        ui.click('Button_titles', () => openTitlePickerModal(curCard, (u) => { curCard = u; render(); }));
        ui.click('Button_system_setup', () => openSpaceSetup({ onAuthChanged: reloadSelf }));
    } else {
        const isOtherReal = Number(curCard.id || 0) > 0 && Number(curCard.id) !== Number(state.data?.profile?.id || 0);
        if (typeof onSpar === 'function') {
            ui.click('Button_risk_taking', () => { ui.close(); onSpar(curCard); });
        } else if (isOtherReal) {
            ui.click('Button_risk_taking', () => { ui.close(); runSparWithPlayer(curCard); });
        }
        if (typeof onAddFriend === 'function') {
            ui.click('Button_friend_add', () => { ui.close(); onAddFriend(curCard); });
        }
    }

    ui.click('Image_15', () => ui.close());
    render();
    return ui;
}
