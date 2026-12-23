// Classic — ghi nhớ đăng nhập trên thiết bị (localStorage). Chỉ giữ tên tài khoản và mã đăng nhập do máy chủ cấp, KHÔNG giữ mật khẩu.
import { GameApi } from './api.js';

const KEY = 'hvbv_login';

/** @returns {{username?:string, token?:string, guest?:boolean}} */
export function savedLogin() {
    try {
        const v = JSON.parse(localStorage.getItem(KEY) || '{}');
        return v && typeof v === 'object' ? v : {};
    } catch {
        return {};
    }
}

function save(v) {
    try { localStorage.setItem(KEY, JSON.stringify(v)); } catch { /* trình duyệt chặn lưu trữ: lần sau đăng nhập lại */ }
}

async function revokeSaved() {
    const { token } = savedLogin();
    if (token) await GameApi.revokeLoginToken(token).catch(() => {});
}

/** Vừa đăng nhập / đăng ký xong: xin mã mới cho thiết bị này. Không xin được thì vẫn nhớ tên tài khoản. */
export async function rememberAccount(username) {
    await revokeSaved();
    const res = await GameApi.issueLoginToken().catch(() => null);
    save(res?.token ? { username, token: res.token } : { username });
}

export function rememberGuest() {
    save({ username: savedLogin().username, guest: true });
}

/** Bỏ mã, giữ tên tài khoản để điền sẵn lần sau. */
export async function forgetLogin() {
    await revokeSaved();
    dropToken();
}

export function dropToken() {
    save({ username: savedLogin().username });
}
