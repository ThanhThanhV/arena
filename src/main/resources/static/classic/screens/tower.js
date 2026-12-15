// Classic — Tháp Vô Tận (UITower), dùng dữ liệu và trận đánh thật từ backend.
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshState, showToast, state } from '../core/state.js';
import { playBattle } from './battle.js';

let layer = null;
let overview = null;
let busy = false;

const CSS = [
'.ct-panel{position:absolute;inset:0;z-index:20;overflow:auto;background:radial-gradient(ellipse at 50% 12%,#34264d 0,#151426 48%,#090b16 100%);color:#f8edcf;font-family:system-ui,sans-serif;padding:22px 18px 34px;box-sizing:border-box}',
'.ct-panel *{box-sizing:border-box}.ct-top{display:flex;align-items:center;justify-content:space-between;gap:12px;border-bottom:1px solid #94764b;padding:4px 2px 18px}',
'.ct-kicker{font-size:11px;letter-spacing:3px;color:#d4b978;font-weight:800}.ct-title{font-size:27px;font-weight:950;text-shadow:0 3px 5px #000;margin-top:3px}',
'.ct-close{border:1px solid #a88b57;background:#30243a;color:#fff1d0;border-radius:12px;width:42px;height:42px;font-size:25px;cursor:pointer}',
'.ct-hero{margin:22px 0 16px;border:1px solid #a98a50;border-radius:18px;padding:20px;background:linear-gradient(135deg,rgba(109,72,120,.72),rgba(25,28,53,.94)),radial-gradient(circle at 80% 20%,#d8b46b,transparent 34%);box-shadow:0 12px 30px #0008}',
'.ct-floor-label{font-size:12px;letter-spacing:2px;color:#e7c97d;font-weight:800}.ct-floor{font-size:54px;line-height:1.1;font-weight:1000;color:#fff1bd;text-shadow:0 4px 8px #000;margin:6px 0}',
'.ct-meta{display:flex;flex-wrap:wrap;gap:8px;margin-top:16px}.ct-chip{border:1px solid #89734f;background:#090e1dcc;border-radius:9px;padding:8px 11px;font-size:12px;color:#e6d9bd}',
'.ct-power{margin-top:12px;color:#c7d5df;font-size:13px}.ct-power.low{color:#ff9b82}.ct-action{width:100%;border:1px solid #ffe19a;border-radius:13px;padding:15px 18px;margin-top:20px;background:linear-gradient(#e9c56d,#a66a2c);color:#241509;font-weight:950;font-size:18px;cursor:pointer;box-shadow:0 5px 0 #633d22}',
'.ct-action:disabled{filter:grayscale(.7);opacity:.55;cursor:wait}.ct-note{font-size:12px;color:#c8c0b3;line-height:1.6;margin:17px 4px}.ct-error{padding:18px;border:1px solid #9d514e;background:#421e2c;border-radius:12px;color:#ffd5c9}',
'.ct-loading{text-align:center;padding:50px 10px;color:#dfc58f}.ct-panel button:focus-visible{outline:2px solid #fff1b8;outline-offset:3px}'
].join('');

function ensureCss() {
    if (document.getElementById('ct-css')) return;
    const style = document.createElement('style');
    style.id = 'ct-css';
    style.textContent = CSS;
    document.head.appendChild(style);
}

function fmt(value) { return Number(value || 0).toLocaleString('vi-VN'); }

function render() {
    if (!layer) return;
    if (!overview) {
        layer.innerHTML = '<div class="ct-loading">Đang dò tìm tầng tháp...</div>';
        return;
    }
    const floor = Number(overview.highestTowerFloor || 0) + 1;
    const power = Number(state.data?.totalTeamPower || 0);
    const recommended = Number(overview.nextTowerRecommendedPower || 0);
    const low = power < recommended;
    const cap = Number(overview.maxTowerFloor || 0);
    layer.innerHTML = [
        '<header class="ct-top"><div><div class="ct-kicker">THỬ THÁCH VÔ TẬN</div><div class="ct-title">Tháp Vô Tận</div></div>',
        '<button class="ct-close" data-action="close" aria-label="Đóng">×</button></header>',
        '<section class="ct-hero"><div class="ct-floor-label">TẦNG TIẾP THEO</div><div class="ct-floor">', fmt(floor), '</div>',
        '<div>Đỉnh tháp đã chinh phục: <b>', fmt(overview.highestTowerFloor), '</b></div>',
        '<div class="ct-meta"><span class="ct-chip">', cap > 0 ? 'Giới hạn: tầng ' + fmt(cap) : 'Không giới hạn tầng', '</span>',
        '<span class="ct-chip">Mỗi 5 tầng có thưởng mốc</span></div>',
        '<div class="ct-power ', low ? 'low' : '', '">Lực chiến đội hình: <b>', fmt(power), '</b> / Đề xuất: <b>', fmt(recommended), '</b>',
        low ? ' • Đội hình hiện tại thấp hơn đề xuất' : ' • Đủ lực chiến đề xuất', '</div>',
        '<button class="ct-action" data-action="battle" ', busy ? 'disabled' : '', '>', busy ? 'ĐANG CHUẨN BỊ...' : '⚔  KHIÊU CHIẾN TẦNG ' + fmt(floor), '</button></section>',
        '<p class="ct-note">Thắng trận sẽ tự động mở tầng kế tiếp và nhận thưởng. Nếu thất bại, tầng hiện tại không tăng; mày có thể nâng cấp đội hình rồi thử lại.</p>'
    ].join('');
}

async function loadOverview() {
    overview = await GameApi.getPveOverview();
    render();
}

async function startBattle() {
    if (busy || !layer) return;
    busy = true;
    render();
    try {
        const report = await GameApi.battleEndlessTower();
        await playBattle(report, {
            host: document.getElementById('classicRoot'),
            title: report.stageTitle || 'Tháp Vô Tận',
            playerName: state.data?.profile?.username || 'Bạn',
            onClose: async () => {
                try {
                    await refreshState();
                    await loadOverview();
                    showToast(report.victory ? 'Đã chinh phục tầng tháp!' : 'Chưa vượt qua tầng này. Hãy thử lại!');
                } catch (e) {
                    showToast(e.message || 'Không cập nhật được tiến độ tháp', true);
                }
            },
            onReplay: async () => {
                await refreshState();
                await startBattle();
            }
        });
    } catch (e) {
        showToast(e.message || 'Không thể khiêu chiến Tháp Vô Tận', true);
    } finally {
        busy = false;
        render();
    }
}

export async function openTower() {
    ensureCss();
    if (!layer) {
        layer = document.createElement('section');
        layer.id = 'classicTower';
        layer.className = 'ct-panel';
        document.getElementById('classicRoot').appendChild(layer);
        layer.addEventListener('click', (event) => {
            const button = event.target.closest('[data-action]');
            if (!button) return;
            if (button.dataset.action === 'close') closeTower();
            if (button.dataset.action === 'battle') startBattle();
        });
    }
    layer.style.display = '';
    overview = null;
    render();
    try {
        await loadOverview();
    } catch (e) {
        layer.innerHTML = '<header class="ct-top"><div><div class="ct-kicker">THỬ THÁCH VÔ TẬN</div><div class="ct-title">Tháp Vô Tận</div></div><button class="ct-close" data-action="close">×</button></header>'
            + '<div class="ct-error">Không tải được dữ liệu Tháp: ' + String(e.message || 'Lỗi kết nối') + '</div>';
    }
}

export function closeTower() {
    if (layer) layer.style.display = 'none';
}
