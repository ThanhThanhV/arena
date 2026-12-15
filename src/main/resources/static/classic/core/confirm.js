// Classic — hộp xác nhận (tạm thời; sẽ thay bằng UITips gốc khi tái hiện bộ popup chung).
// Giữ cùng chữ ký với các màn đã tái hiện: openComicConfirmModal({ title, desc, sub, note, avatarHtml, icon,
// ribbonPrefix, ribbonAccent, sectionTitle, confirmLabel, cancelLabel }) → Promise<boolean>.

import { escapeHtml } from './state.js';

const CSS = `
.cc-ov{position:fixed;inset:0;z-index:2000;background:rgba(0,0,0,.62);display:grid;place-items:center}
.cc-box{width:min(420px,88vw);background:linear-gradient(#fff8e6,#f3dfb4);border:3px solid #8a5a24;border-radius:14px;
  box-shadow:0 10px 30px rgba(0,0,0,.5);color:#4a2c10;font-family:system-ui,sans-serif;overflow:hidden}
.cc-head{background:linear-gradient(#c8852e,#9b5d1c);color:#fff;font-weight:800;padding:10px 14px;text-align:center;font-size:17px}
.cc-body{padding:14px 16px;display:flex;gap:12px;align-items:flex-start}
.cc-av{flex:none;width:56px;height:56px;display:grid;place-items:center}
.cc-t{font-weight:800;font-size:16px;margin-bottom:4px}
.cc-d{font-size:14px;line-height:1.4}
.cc-s{font-size:12.5px;color:#7a5a36;margin-top:6px}
.cc-btns{display:flex;gap:10px;justify-content:center;padding:0 16px 14px}
.cc-btns button{min-width:110px;padding:9px 14px;border-radius:9px;border:2px solid #6b3f12;font-weight:800;cursor:pointer;font-size:15px}
.cc-no{background:#e9dcc3;color:#5a3a1a}.cc-yes{background:linear-gradient(#ffd85c,#f0a21c);color:#4a2a00}`;

function ensureCss() {
    if (document.getElementById('cc-css')) return;
    const st = document.createElement('style');
    st.id = 'cc-css';
    st.textContent = CSS;
    document.head.appendChild(st);
}

export function openComicConfirmModal(o = {}) {
    ensureCss();
    return new Promise((resolve) => {
        const ov = document.createElement('div');
        ov.className = 'cc-ov';
        const head = [o.ribbonPrefix, o.ribbonAccent].filter(Boolean).join(' ') || o.sectionTitle || 'Xác nhận';
        ov.innerHTML = `<div class="cc-box">
            <div class="cc-head">${escapeHtml(head)}</div>
            <div class="cc-body">
                ${o.avatarHtml || o.icon ? `<div class="cc-av">${o.avatarHtml || o.icon}</div>` : ''}
                <div>
                    <div class="cc-t">${escapeHtml(o.title || '')}</div>
                    <div class="cc-d">${escapeHtml(o.desc || '')}</div>
                    ${o.sub ? `<div class="cc-s">${escapeHtml(o.sub)}</div>` : ''}
                    ${o.note ? `<div class="cc-s">${escapeHtml(o.note)}</div>` : ''}
                </div>
            </div>
            <div class="cc-btns">
                <button type="button" class="cc-no">${escapeHtml(o.cancelLabel || 'Hủy')}</button>
                <button type="button" class="cc-yes">${escapeHtml(o.confirmLabel || 'Đồng ý')}</button>
            </div></div>`;
        const done = (v) => { ov.remove(); resolve(v); };
        ov.querySelector('.cc-no').onclick = () => done(false);
        ov.querySelector('.cc-yes').onclick = () => done(true);
        ov.addEventListener('click', (e) => { if (e.target === ov) done(false); });
        document.body.appendChild(ov);
    });
}
