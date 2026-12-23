// Classic — màn đăng nhập gốc (UILoginMain.csb / UILoginMain.lua): mở game là vào đây, vào game rồi mới dựng Thành Chính.
import { mountHvbvScreen, preloadHvbvLayouts } from '../engine/csb-ui.js';
import { playBgm } from '../engine/audio.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { GameApi } from '../core/api.js';
import { dropToken, forgetLogin, rememberAccount, rememberGuest, savedLogin } from '../core/remember.js';
import { showToast, withActionLock } from '../core/state.js';
import { openLoginModal } from './account.js';

const BG = '/classic-game/res/images/login_bg.png'; // UILoginMain.lua: g_loadTextureByCode(Image_loading_bg, …)
const FADE_MS = 220;
const VERSION = (/\/classic\/(v\d+)/.exec(import.meta.url) || [])[1] || '';

/** Máy chủ bản cũ chưa có /session thì dùng /me (bản đó luôn có sẵn hồ sơ Khách). */
async function readSession() {
    try {
        return await GameApi.getAuthSession();
    } catch (e) {
        if (e.status !== 404 && e.status !== 405) throw e;
        const me = await GameApi.getAuthMe();
        return { authenticated: Boolean(me?.authenticated), username: me?.username || '', hasGuest: true };
    }
}

/**
 * Hiện màn đăng nhập và chờ người chơi bấm vào game.
 * @returns {Promise<{close: Function}>} close() gỡ màn này, gọi khi Thành Chính đã dựng xong.
 */
export async function runLoginGate(root) {
    const layer = document.createElement('div');
    layer.className = 'cl-login';
    layer.style.cssText = `position:absolute;inset:0;z-index:1300;background:#07080f;transition:opacity ${FADE_MS}ms ease-out`;
    const holder = document.createElement('div');
    holder.style.cssText = 'position:absolute;inset:0;display:none'; // hiện sau khi đã thay ảnh nền, tránh tải ảnh mặc định của CSB
    layer.appendChild(holder);
    root.appendChild(layer);

    let ui;
    try {
        ui = await mountHvbvScreen('UILoginMain', holder);
    } catch (e) {
        layer.remove();
        throw e;
    }
    // Không có trong bản này: thông báo máy chủ, dọn dẹp, CSKH, đổi ngôn ngữ / khu vực / server, giấy phép phát hành
    ['Button_announcement', 'Button_clean', 'Image_16', 'Button_service_login', 'Button_language_login', 'Button_area_login',
        'Button_facebook', 'Panel_help', 'Panel_declaration', 'Panel_version', 'Image_23', 'Text_change_server',
        'Text_server_name_fu'].forEach((n) => {
        const el = ui.el(n);
        if (!el) return;
        el.querySelectorAll('.hvu-text').forEach((t) => { t.textContent = ''; });
        if (el.classList.contains('hvu-text')) el.textContent = '';
        ui.hide(el);
    });
    ui.img('Image_loading_bg', BG);
    ui.text('Text_verson', VERSION);
    ui.text('Text_change_user_id', 'Đổi tài khoản'); // TAB_Update[12]
    const loginBtn = ui.el('Button_login_show');
    const loginText = ui.el('Text_regist_and_login');
    loginText.style.fontSize = '24px'; // chữ Việt dài hơn bản gốc, giữ trên một dòng
    loginText.style.whiteSpace = 'nowrap';
    const enterText = ui.el('Text_enter_game');
    const ready = ui.el('Panel_ready_login');

    // Dòng trạng thái: mượn ô chữ Text_decl0_0 của bản gốc
    const status = ui.el('Text_decl0_0');
    status.style.cssText += ';left:60px;width:600px;bottom:160px;justify-content:center;text-align:center;white-space:nowrap;color:#fff';
    const say = (text) => { status.textContent = text || ''; ui.show(status, Boolean(text)); };

    // Chơi khách: nhân bản nút gốc (QUY ƯỚC Q46)
    const guestBtn = loginBtn.cloneNode(true);
    guestBtn.dataset.n = 'Button_guest_login';
    guestBtn.style.bottom = `${parseFloat(loginBtn.style.bottom) - 104}px`;
    const guestText = guestBtn.querySelector('[data-n="Text_regist_and_login"]');
    guestText.dataset.n = 'Text_guest_login';
    guestText.textContent = 'Chơi khách';
    loginBtn.after(guestBtn);

    const name = ui.el('Text_server_name');
    name.style.cssText += ';left:0;width:720px;justify-content:center;text-align:center;white-space:nowrap';

    let session = { authenticated: false, username: '', hasGuest: false };
    let failed = false; // nút chính đang là "Thử lại"
    let enter;
    const entered = new Promise((r) => { enter = r; });

    const hideAll = () => { ui.hide(loginBtn); ui.hide(guestBtn); ui.hide(ready); };
    const showChoice = () => {
        failed = false;
        say('');
        hideAll();
        loginText.textContent = 'Đăng ký/Đăng nhập';
        ui.show(loginBtn);
        ui.show(guestBtn);
    };
    const showReady = (label) => {
        say('');
        hideAll();
        name.textContent = label;
        enterText.textContent = 'Vào game';
        ui.show(ready);
    };
    const showFailed = () => {
        failed = true;
        hideAll();
        say('Không kết nối được máy chủ, bạn kiểm tra mạng rồi thử lại.');
        loginText.textContent = 'Thử lại';
        ui.show(loginBtn);
    };
    const go = () => {
        hideAll();
        say('Đang vào game…');
        enter();
    };

    const check = async () => {
        failed = false;
        hideAll();
        say('Đang kiểm tra đăng nhập…');
        try {
            session = await readSession();
            const saved = savedLogin();
            if (!session.authenticated && saved.token) {
                try {
                    const me = await GameApi.loginWithToken(saved.token);
                    session = { authenticated: true, username: me.username, hasGuest: false };
                } catch (e) {
                    if (!(e.status >= 400 && e.status < 500)) throw e;
                    dropToken();
                    showChoice();
                    showToast(e.message || 'Bạn hãy đăng nhập lại.', true);
                    return;
                }
            }
            if (session.authenticated) showReady(session.username);
            else if (saved.guest && session.hasGuest) showReady('Khách');
            else showChoice();
        } catch {
            showFailed();
        }
    };

    ui.click(loginBtn, () => {
        if (failed) { void check(); return; }
        void openLoginModal({
            session,
            username: savedLogin().username || '',
            onAuthChanged: go,
        });
    });
    ui.click(guestBtn, () => {
        void withActionLock(async () => {
            try {
                if (session.authenticated) {
                    await forgetLogin();
                    await GameApi.logoutAccount();
                }
                rememberGuest();
                go();
            } catch (e) {
                showToast(e.message || 'Không vào được game.', true);
            }
        });
    });
    ui.click('Button_enter_game', () => {
        go();
        // Phiên cũ còn sống nhưng thiết bị chưa có mã ghi nhớ
        if (session.authenticated && !savedLogin().token) void rememberAccount(session.username);
    });
    ui.click('Button_change_login', showChoice);

    hideAll();
    say('Đang kiểm tra đăng nhập…');
    holder.style.display = '';
    ui.place();
    document.getElementById('clMsg').hidden = true; // màn này có dòng trạng thái riêng
    playBgm('login');

    // GameEffect 4/130: tỉ lệ 0.6, đặt ở giữa đáy Panel_effect (342, 340 - 640), nằm trên ảnh nền và dưới các nút
    let fx = createUiSpineOverlay(ui.root, 0, 1, { band: [-220, 1500] }); // thấp hơn khung 720×1280 để không cụt trên máy dài
    if (fx) {
        fx.canvas.style.zIndex = 'auto';
        ui.el('Panel_effect').replaceWith(fx.canvas);
        void fx.play(130, 342, -300, { loop: true, scale: 0.6 });
    }
    // Tranh thủ lúc người chơi còn ở đây để nạp bố cục sảnh
    void preloadHvbvLayouts(['UICity', 'UICityActivity', 'UIMainHome', 'UIMainHomeTitle']);

    await check();
    await entered;
    return {
        close() {
            layer.style.pointerEvents = 'none';
            layer.style.opacity = '0';
            setTimeout(() => {
                fx?.dispose();
                fx = null;
                ui.remove();
                layer.remove();
            }, FADE_MS);
        },
    };
}
