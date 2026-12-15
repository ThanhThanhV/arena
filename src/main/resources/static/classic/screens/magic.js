// Classic — Thần Khí (UIMagic): danh sách, mở khóa, trang bị và nâng cấp từ backend.
import { GameApi } from '../core/api.js';
import { escapeHtml, fmtCompact, refreshState, showToast, state } from '../core/state.js';

let layer = null;
let busy = false;

const CSS = [
'.cm-panel{position:absolute;inset:0;z-index:20;overflow:auto;background:radial-gradient(ellipse at 50% 0,#3b2a4d 0,#171626 48%,#090b16 100%);color:#f7ecd5;font-family:system-ui,sans-serif;padding:20px 15px 34px;box-sizing:border-box}',
'.cm-panel *{box-sizing:border-box}.cm-top{display:flex;align-items:center;justify-content:space-between;gap:10px;border-bottom:1px solid #94764b;padding:4px 2px 15px}',
'.cm-kicker{font-size:11px;letter-spacing:3px;color:#d4b978;font-weight:800}.cm-title{font-size:27px;font-weight:950;text-shadow:0 3px 5px #000;margin-top:3px}',
'.cm-close{border:1px solid #a88b57;background:#30243a;color:#fff1d0;border-radius:12px;width:42px;height:42px;font-size:25px;cursor:pointer}',
'.cm-res{display:flex;flex-wrap:wrap;gap:7px;margin:14px 0 18px}.cm-res span{flex:1 1 28%;min-width:95px;border:1px solid #776344;background:#111526;border-radius:9px;padding:9px;text-align:center;font-size:12px;color:#d9c9a8}',
'.cm-list{display:grid;grid-template-columns:1fr;gap:13px}.cm-card{position:relative;border:1px solid #816a4b;border-radius:15px;padding:15px;background:linear-gradient(145deg,#25243a,#111827);box-shadow:0 8px 18px #0006;overflow:hidden}',
'.cm-card:before{content:"";position:absolute;inset:0 auto 0 0;width:4px;background:var(--artifact-color,#b99a5c)}.cm-card-head{display:flex;align-items:flex-start;gap:12px}',
'.cm-orb{flex:0 0 52px;height:52px;border-radius:50%;display:grid;place-items:center;background:radial-gradient(circle,#fff8 0,#8e77a0 28%,#211d37 72%);border:2px solid var(--artifact-color,#b99a5c);font-size:25px;box-shadow:0 0 16px color-mix(in srgb,var(--artifact-color,#b99a5c),transparent 55%)}',
'.cm-name{font-size:17px;font-weight:900;color:#fff1c7}.cm-sub{font-size:11px;color:#c6b48e;margin-top:3px}.cm-desc{font-size:12px;line-height:1.5;color:#d4d0d1;margin:12px 0 8px}.cm-passive{font-size:12px;color:#b9e6c0;border-top:1px solid #ffffff18;padding-top:9px}',
'.cm-status{font-size:10px;font-weight:900;letter-spacing:1px;padding:5px 8px;border-radius:7px;background:#3a3445;color:#e4d6bd;white-space:nowrap}.cm-status.on{background:#234b38;color:#b7f3c5}',
'.cm-actions{display:flex;flex-wrap:wrap;gap:8px;margin-top:13px}.cm-btn{flex:1 1 30%;min-width:90px;border:1px solid #b3945d;border-radius:9px;padding:10px 8px;background:linear-gradient(#72563b,#493321);color:#fff0cf;font-weight:800;font-size:12px;cursor:pointer}',
'.cm-btn.primary{background:linear-gradient(#dfbd69,#9c642e);color:#281b0d}.cm-btn:disabled{opacity:.42;filter:grayscale(1);cursor:not-allowed}.cm-empty{padding:24px;text-align:center;color:#c7b99d}',
'.cm-panel button:focus-visible{outline:2px solid #fff1b8;outline-offset:3px}'
].join('');

function ensureCss() {
    if (document.getElementById('cm-css')) return;
    const style = document.createElement('style');
    style.id = 'cm-css';
    style.textContent = CSS;
    document.head.appendChild(style);
}

function fmt(value) { return Number(value || 0).toLocaleString('vi-VN'); }
function safeColor(value) { return /^#[0-9a-f]{6}$/i.test(String(value || '')) ? value : '#b99a5c'; }

function render() {
    if (!layer) return;
    const profile = state.data?.profile || {};
    const artifacts = state.data?.artifacts || [];
    const cards = artifacts.map((a) => {
        const color = safeColor(a.colorHex);
        const owned = !!a.unlocked;
        const maxed = owned && Number(a.level) >= Number(a.maxLevel);
        const canUnlock = Number(profile.gems || 0) >= Number(a.unlockGems || 0);
        const canUpgrade = Number(profile.gold || 0) >= Number(a.upgradeGoldCost || 0)
            && Number(profile.breakthroughStones || 0) >= Number(a.upgradeStoneCost || 0);
        const status = a.equipped ? '<span class="cm-status on">ĐANG TRANG BỊ</span>'
            : owned ? '<span class="cm-status">ĐÃ SỞ HỮU</span>' : '<span class="cm-status">CHƯA MỞ KHÓA</span>';
        let actions = '';
        if (!owned) {
            actions = '<button class="cm-btn primary" data-action="unlock" data-code="' + escapeHtml(a.code) + '" '
                + (canUnlock && !busy ? '' : 'disabled') + '>Mở khóa • ' + fmt(a.unlockGems) + ' KC</button>';
        } else {
            actions = '<button class="cm-btn" data-action="equip" data-code="' + escapeHtml(a.code) + '" '
                + (a.equipped || busy ? 'disabled' : '') + '>' + (a.equipped ? 'Đang trang bị' : 'Trang bị') + '</button>';
            actions += '<button class="cm-btn primary" data-action="upgrade" data-code="' + escapeHtml(a.code) + '" '
                + (maxed || !canUpgrade || busy ? 'disabled' : '') + '>' + (maxed ? 'Đã tối đa' : 'Nâng cấp • ' + fmt(a.upgradeGoldCost) + ' vàng + ' + fmt(a.upgradeStoneCost) + ' đá') + '</button>';
        }
        return '<article class="cm-card" style="--artifact-color:' + color + '"><div class="cm-card-head">'
            + '<div class="cm-orb">✦</div><div style="flex:1;min-width:0"><div class="cm-name">' + escapeHtml(a.name || a.code) + '</div>'
            + '<div class="cm-sub">' + escapeHtml(a.title || '') + (owned ? ' • Cấp ' + fmt(a.level) + '/' + fmt(a.maxLevel) : '') + '</div></div>' + status + '</div>'
            + '<div class="cm-desc">' + escapeHtml(a.description || '') + '</div>'
            + '<div class="cm-passive">' + escapeHtml(a.passiveDesc || '') + '</div><div class="cm-actions">' + actions + '</div></article>';
    }).join('');
    layer.innerHTML = '<header class="cm-top"><div><div class="cm-kicker">BẢO VẬT HỌC VIỆN</div><div class="cm-title">Thần Khí</div></div>'
        + '<button class="cm-close" data-action="close" aria-label="Đóng">×</button></header>'
        + '<div class="cm-res"><span>◆ Kim cương<br><b>' + fmtCompact(profile.gems) + '</b></span>'
        + '<span>● Vàng<br><b>' + fmtCompact(profile.gold) + '</b></span>'
        + '<span>✧ Đá tiến bậc<br><b>' + fmtCompact(profile.breakthroughStones) + '</b></span></div>'
        + '<div class="cm-list">' + (cards || '<div class="cm-empty">Chưa có dữ liệu Thần Khí.</div>') + '</div>';
}

async function act(action, code) {
    if (busy) return;
    busy = true;
    render();
    try {
        if (action === 'unlock') await GameApi.unlockArtifact(code);
        else if (action === 'equip') await GameApi.equipArtifact(code);
        else if (action === 'upgrade') await GameApi.upgradeArtifact(code);
        else return;
        await refreshState();
        render();
        showToast(action === 'unlock' ? 'Đã mở khóa Thần Khí.' : action === 'equip' ? 'Đã trang bị Thần Khí.' : 'Đã nâng cấp Thần Khí.');
    } catch (e) {
        showToast(e.message || 'Không thể thực hiện thao tác Thần Khí', true);
    } finally {
        busy = false;
        render();
    }
}

export async function openMagic() {
    ensureCss();
    if (!layer) {
        layer = document.createElement('section');
        layer.id = 'classicMagic';
        layer.className = 'cm-panel';
        document.getElementById('classicRoot').appendChild(layer);
        layer.addEventListener('click', (event) => {
            const button = event.target.closest('[data-action]');
            if (!button) return;
            if (button.dataset.action === 'close') closeMagic();
            else act(button.dataset.action, button.dataset.code);
        });
    }
    layer.style.display = '';
    render();
}

export function closeMagic() {
    if (layer) layer.style.display = 'none';
}
