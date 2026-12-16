// Classic — Đồ Giám (Codex) & Skin (models[] APK) canonical cho 95 tướng gốc chơi được.
import { GameApi } from '../core/api.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { escapeHtml, refreshState, showToast, withActionLock } from '../core/state.js';

const ICON = '/classic-game/res/icon/';
const RACE_NAMES = { 0: 'Tất cả', 1: 'Khoa Học', 2: 'Ma Pháp', 3: 'Chiến Đấu', 4: 'Thần Minh', 5: 'Ác Ma', 7: 'Hỗn Loạn' };
const CSS = `
.ocs-ov{position:fixed;inset:0;z-index:1500;background:rgba(0,0,0,.72);display:grid;place-items:center}
.ocs-box{width:min(680px,95vw);max-height:88vh;display:flex;flex-direction:column;background:linear-gradient(160deg,#252038,#12172a);
  border:2px solid #c5984b;border-radius:14px;color:#f8ebd0;font-family:'HVBV-UTM',system-ui,sans-serif;overflow:hidden}
.ocs-head{display:flex;justify-content:space-between;align-items:center;padding:12px 16px;background:linear-gradient(#5c3e1b,#35220e);border-bottom:1px solid #b5893f}
.ocs-title{font-size:21px;font-weight:900;color:#ffe49a}.ocs-sub{font-size:12.5px;color:#dfd0ad}
.ocs-close{width:36px;height:36px;border-radius:8px;border:1px solid #d4a657;background:#592a2a;color:#fff;font-size:20px;cursor:pointer}
.ocs-filters{display:flex;flex-wrap:wrap;gap:6px;padding:10px 14px;border-bottom:1px solid rgba(197,152,75,.28)}
.ocs-chip{border:1px solid #8a6c3c;border-radius:999px;padding:5px 11px;background:#171d33;color:#e4d6b5;font-size:12px;font-weight:800;cursor:pointer}
.ocs-chip.on{background:#e2b354;color:#2c1805;border-color:#ffea9e}
.ocs-body{padding:12px 14px;overflow:auto;display:grid;grid-template-columns:repeat(auto-fill,minmax(145px,1fr));gap:10px}
.ocs-card{background:#182038;border:1px solid #79623b;border-radius:10px;padding:8px;display:flex;flex-direction:column;gap:6px;text-align:center}
.ocs-card.locked{filter:grayscale(.85) brightness(.72)}
.ocs-img{width:100%;aspect-ratio:1;border-radius:8px;background:#0e1324 center/cover no-repeat;border:1px solid #a88240}
.ocs-name{font-size:13px;font-weight:900;color:#fff4d6;line-height:1.2}.ocs-meta{font-size:11px;color:#c7b796}
.ocs-btn{padding:6px 8px;border-radius:8px;border:1px solid #d4a657;background:linear-gradient(#e0b351,#9d6522);color:#2b1704;font-weight:900;font-size:12px;cursor:pointer}
.ocs-btn.muted{background:#2d364f;color:#c9d3e8;border-color:#5b698a}.ocs-btn:disabled{opacity:.5;cursor:default}`;

function ensureCss() {
    if (document.getElementById('ocs-css')) return;
    const st = document.createElement('style');
    st.id = 'ocs-css';
    st.textContent = CSS;
    document.head.appendChild(st);
}

const headUrl = (modelId) => modelId ? `${ICON}HeroHead/herohead_${modelId}.png` : '';
const drawUrl = (modelId) => modelId ? `${ICON}HeroDraw/herodraw_${modelId}.png` : '';

export async function openOriginalCodex() {
    ensureCss();
    const ov = document.createElement('div');
    ov.className = 'ocs-ov';
    let data = null;
    let raceFilter = 0;

    async function load() {
        data = await GameApi.getOriginalHeroCodex();
        render();
    }

    function render() {
        if (!data) return;
        const entries = (data.entries || []).filter(e => raceFilter === 0 || e.race === raceFilter);
        ov.innerHTML = `<div class="ocs-box">
            <div class="ocs-head">
                <div>
                    <div class="ocs-title">Sổ Tay Anh Hùng Gốc (${data.unlockedCount}/${data.totalPlayable})</div>
                    <div class="ocs-sub">Đã nhận thưởng ${data.claimedCount} tướng · Có thể nhận thêm ${data.claimableGems} 💎</div>
                </div>
                <button class="ocs-close" data-close>×</button>
            </div>
            <div class="ocs-filters">${[0, 1, 2, 3, 4, 5, 7].map(r => `<button class="ocs-chip ${r === raceFilter ? 'on' : ''}" data-race="${r}">${RACE_NAMES[r]}</button>`).join('')}</div>
            <div class="ocs-body">${entries.map(e => {
                const btnHtml = e.claimed
                    ? '<button class="ocs-btn muted" disabled>Đã nhận</button>'
                    : e.unlocked
                        ? `<button class="ocs-btn" data-claim="${e.originalHeroId}">Nhận +${e.rewardGems} 💎</button>`
                        : '<button class="ocs-btn muted" disabled>Chưa mở khóa</button>';
                return `<div class="ocs-card ${e.unlocked ? '' : 'locked'}">
                    <div class="ocs-img" style="background-image:url('${headUrl(e.modelId)}')"></div>
                    <div class="ocs-name">${escapeHtml(e.originalName || e.name)}</div>
                    <div class="ocs-meta">${'★'.repeat(Math.min(5, e.initialStar))} · ${escapeHtml(e.raceName)}${e.skinCount > 1 ? ` · ${e.skinCount} skin` : ''}</div>
                    ${btnHtml}
                </div>`;
            }).join('')}</div>
        </div>`;
    }

    ov.addEventListener('click', (e) => {
        if (e.target === ov || e.target.closest('[data-close]')) { ov.remove(); return; }
        const raceBtn = e.target.closest('[data-race]');
        if (raceBtn) { raceFilter = Number(raceBtn.dataset.race); render(); return; }
        const claimBtn = e.target.closest('[data-claim]');
        if (claimBtn) {
            const hid = Number(claimBtn.dataset.claim);
            withActionLock(async () => {
                try {
                    const r = await GameApi.claimOriginalHeroCodex(hid);
                    showToast(`Đồ Giám [${r.heroName}]: +${r.gemsAwarded} Kim Cương!`);
                    await refreshState();
                    await load();
                } catch (err) { showToast(err.message || 'Không nhận được thưởng Đồ Giám', true); }
            });
        }
    });

    document.body.appendChild(ov);
    await load();
    return ov;
}

export async function openOriginalSkins(instanceId, onEquipped) {
    ensureCss();
    const ov = document.createElement('div');
    ov.className = 'ocs-ov';
    let data = null;

    async function load() {
        data = await GameApi.getOriginalHeroSkins(instanceId);
        render();
    }

    function render() {
        if (!data) return;
        const skins = data.skins || [];
        ov.innerHTML = `<div class="ocs-box">
            <div class="ocs-head">
                <div>
                    <div class="ocs-title">Skin · ${escapeHtml(data.heroName)}</div>
                    <div class="ocs-sub">Đang dùng model ${escapeHtml(data.equippedModelId)} · Kim Cương: ${Number(data.playerGems || 0).toLocaleString('vi-VN')}</div>
                </div>
                <button class="ocs-close" data-close>×</button>
            </div>
            <div class="ocs-body">${skins.map((s, idx) => {
                let btn = '<button class="ocs-btn muted" disabled>Thiếu Spine</button>';
                if (s.equipped) {
                    btn = '<button class="ocs-btn muted" disabled>Đang mặc</button>';
                } else if (s.owned) {
                    btn = `<button class="ocs-btn" data-equip="${escapeHtml(s.modelId)}">Trang bị</button>`;
                } else if (s.available) {
                    btn = `<button class="ocs-btn" data-unlock="${escapeHtml(s.modelId)}">Mở (${s.gemCost} 💎)</button>`;
                }
                return `<div class="ocs-card ${s.available ? '' : 'locked'}">
                    <div class="ocs-img" style="background-image:url('${drawUrl(s.modelId)}'),url('${headUrl(s.modelId)}')"></div>
                    <div class="ocs-name">${s.isDefault ? 'Mặc định' : `Skin #${idx}`}</div>
                    <div class="ocs-meta">Model: ${escapeHtml(s.modelId)}</div>
                    ${btn}
                </div>`;
            }).join('')}</div>
        </div>`;
    }

    ov.addEventListener('click', async (e) => {
        if (e.target === ov || e.target.closest('[data-close]')) { ov.remove(); return; }
        const eq = e.target.closest('[data-equip]');
        if (eq) {
            const mid = eq.dataset.equip;
            await withActionLock(async () => {
                try {
                    data = await GameApi.equipOriginalHeroSkin(instanceId, mid);
                    showToast(`Đã đổi sang ngoại hình ${mid}!`);
                    if (onEquipped) onEquipped(data.equippedModelId);
                    render();
                } catch (err) { showToast(err.message || 'Không thể trang bị skin', true); }
            });
            return;
        }
        const ul = e.target.closest('[data-unlock]');
        if (ul) {
            const mid = ul.dataset.unlock;
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Mở Khóa', ribbonAccent: 'Skin',
                title: `Mở khóa skin ${mid} cho ${data.heroName}?`,
                desc: 'Chi phí: 500 Kim Cương (mở vĩnh viễn cho tài khoản và dùng được cả trong trận chiến Spine).',
                confirmLabel: 'Mở khóa', confirmTone: 'yellow'
            });
            if (!ok) return;
            await withActionLock(async () => {
                try {
                    data = await GameApi.unlockOriginalHeroSkin(instanceId, mid);
                    showToast(`Đã mở khóa skin ${mid}!`);
                    await refreshState();
                    render();
                } catch (err) { showToast(err.message || 'Không mở khóa được skin', true); }
            });
        }
    });

    document.body.appendChild(ov);
    await load();
    return ov;
}
