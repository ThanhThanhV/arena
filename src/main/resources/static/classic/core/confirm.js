// Classic — hộp xác nhận & hộp nhập liệu theo phong cách HVBV (thay thế window.confirm / window.prompt).
// Giữ nguyên chữ ký: openComicConfirmModal({ title, desc, sub, note, avatarHtml, icon,
// ribbonPrefix, ribbonAccent, sectionTitle, confirmLabel, cancelLabel }) → Promise<boolean>.

import { escapeHtml } from './state.js';

const CSS = `
.cc-ov{position:fixed;inset:0;z-index:2000;background:rgba(0,0,0,.64);display:grid;place-items:center}
.cc-box{width:min(440px,88vw);background:linear-gradient(#fff8e6,#f2dcb0);border:3px solid #7d4c18;border-radius:14px;
  box-shadow:0 12px 32px rgba(0,0,0,.55);color:#4a2c10;font-family:'HVBV-UTM',system-ui,sans-serif;overflow:hidden}
.cc-head{background:linear-gradient(#d18b2d,#925314);color:#fff7dc;font-weight:800;padding:11px 16px;text-align:center;
  font-size:19px;text-shadow:0 2px 3px rgba(0,0,0,.55);border-bottom:2px solid #6b3b0e}
.cc-body{padding:16px 18px;display:flex;gap:12px;align-items:flex-start}
.cc-av{flex:none;width:56px;height:56px;display:grid;place-items:center}
.cc-t{font-weight:800;font-size:17px;margin-bottom:5px;color:#3d1d06}
.cc-d{font-size:14.5px;line-height:1.45;white-space:pre-line}
.cc-s{font-size:13px;color:#7a5a36;margin-top:6px}
.cc-input{width:100%;box-sizing:border-box;margin-top:10px;padding:10px 12px;border:2px solid #8a5a24;border-radius:8px;
  background:#fffdf6;color:#3d1d06;font:700 16px 'HVBV-UTM',system-ui,sans-serif;outline:none}
.cc-input:focus{border-color:#d4871e;box-shadow:0 0 0 2px rgba(212,135,30,.25)}
.cc-btns{display:flex;gap:12px;justify-content:center;padding:2px 16px 16px}
.cc-btns button{min-width:118px;padding:9px 16px;border-radius:9px;border:2px solid #6b3f12;font-weight:800;cursor:pointer;
  font-size:15.5px;font-family:'HVBV-UTM',system-ui,sans-serif}
.cc-no{background:linear-gradient(#efe2c6,#d8c29a);color:#543314}
.cc-yes{background:linear-gradient(#ffde66,#ec9c16);color:#422300}
.cc-red{background:linear-gradient(#f06a5a,#b92e22);color:#fff}`;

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
        const yesCls = o.confirmTone === 'red' ? 'cc-red' : 'cc-yes';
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
                ${o.hideCancel ? '' : `<button type="button" class="cc-no">${escapeHtml(o.cancelLabel || 'Hủy')}</button>`}
                <button type="button" class="${yesCls}">${escapeHtml(o.confirmLabel || 'Đồng ý')}</button>
            </div></div>`;
        const done = (v) => { ov.remove(); resolve(v); };
        const noBtn = ov.querySelector('.cc-no');
        if (noBtn) noBtn.onclick = () => done(false);
        ov.querySelector(`.${yesCls}`).onclick = () => done(true);
        ov.addEventListener('click', (e) => { if (e.target === ov) done(false); });
        document.body.appendChild(ov);
    });
}

export function openClassicInputModal(o = {}) {
    ensureCss();
    return new Promise((resolve) => {
        const ov = document.createElement('div');
        ov.className = 'cc-ov';
        ov.innerHTML = `<div class="cc-box">
            <div class="cc-head">${escapeHtml(o.title || 'Nhập thông tin')}</div>
            <div class="cc-body" style="display:block">
                ${o.desc ? `<div class="cc-d">${escapeHtml(o.desc)}</div>` : ''}
                <input class="cc-input" type="text" maxlength="${Number(o.maxLength || 60)}"
                    placeholder="${escapeHtml(o.placeholder || '')}" value="${escapeHtml(o.initialValue || '')}">
            </div>
            <div class="cc-btns">
                <button type="button" class="cc-no">${escapeHtml(o.cancelLabel || 'Hủy')}</button>
                <button type="button" class="cc-yes">${escapeHtml(o.confirmLabel || 'Xác nhận')}</button>
            </div></div>`;
        const input = ov.querySelector('.cc-input');
        const done = (v) => { ov.remove(); resolve(v); };
        ov.querySelector('.cc-no').onclick = () => done(null);
        ov.querySelector('.cc-yes').onclick = () => done(input.value.trim());
        input.addEventListener('keydown', (e) => {
            if (e.key === 'Enter') done(input.value.trim());
            if (e.key === 'Escape') done(null);
        });
        ov.addEventListener('click', (e) => { if (e.target === ov) done(null); });
        document.body.appendChild(ov);
        setTimeout(() => input.focus(), 20);
    });
}
