// Classic — Thần Khí (UIMagic CSB gốc): duyệt Thần Khí, mở khóa, nâng cấp & trang bị từ backend.
import { openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { packIcon } from '../engine/icon-pack.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';

let activeUi = null;
let selectedIdx = 0;
let subTab = 'level'; // 'level' | 'skill'
let busy = false;

const fmt = (v) => Number(v || 0).toLocaleString('vi-VN');
const safeColor = (v) => (/^#[0-9a-f]{6}$/i.test(String(v || '')) ? v : '#ffd36b');

function renderMagic() {
    if (!activeUi) return;
    const ui = activeUi;
    const profile = state.data?.profile || {};
    const artifacts = state.data?.artifacts || [];
    if (!artifacts.length) {
        ui.text('Text_magic_name', 'Chưa có Thần Khí');
        ui.hide('Panel_task_all');
        ui.hide('Panel_culture');
        return;
    }
    if (selectedIdx < 0 || selectedIdx >= artifacts.length) selectedIdx = 0;
    const a = artifacts[selectedIdx];
    const color = safeColor(a.colorHex);
    const owned = !!a.unlocked;
    const maxed = owned && Number(a.level) >= Number(a.maxLevel);

    ui.text('Text_magic_name', `${a.name || a.code} (${selectedIdx + 1}/${artifacts.length})`);

    // Khung trưng bày Thần Khí trung tâm (Panel_model)
    const stage = ui.el('Panel_model');
    if (stage) {
        stage.innerHTML = '';
        const orb = document.createElement('div');
        orb.style.cssText = `position:absolute;left:10px;top:10px;width:180px;height:180px;border-radius:50%;`
            + `display:flex;flex-direction:column;align-items:center;justify-content:center;gap:8px;`
            + `background:radial-gradient(circle at 35% 30%,#fff9 0,${color}aa 32%,#18142b 76%);`
            + `border:3px solid ${color};box-shadow:0 0 28px ${color}aa,inset 0 0 18px #fff5`;
        orb.innerHTML = `<div style="font-size:64px;line-height:1;filter:drop-shadow(0 4px 8px #000)">${a.equipped ? '⚡' : owned ? '✦' : '🔒'}</div>`
            + `<div style="padding:2px 10px;border-radius:10px;background:rgba(12,8,24,.82);color:#ffe9a6;font:800 16px HVBV-UTM,sans-serif">`
            + `${a.equipped ? 'ĐANG MANG' : owned ? `Cấp ${a.level}/${a.maxLevel}` : 'CHƯA MỞ'}</div>`;
        stage.appendChild(orb);
    }

    const attTpl = ui.el('Panel_magic_ob_att');

    // Khi chưa mở khóa → dùng Panel_task_all / Panel_obtain gốc
    ui.show('Panel_task_all', !owned);
    ui.show('Panel_culture', owned);

    if (!owned) {
        ['Image_4', 'ListView_task', 'Panel_task', 'Text_progress_des', 'Image_progress_bg', 'LoadingBar_progress', 'Text_progress_num']
            .forEach(n => ui.hide(n));
        ui.show('Panel_magic_skill');
        ui.show('Panel_obtain');
        ui.text('Text_magic_skill_name', `${a.title || a.name} (Kích hoạt sau 3 hiệp)`);
        const skDes = ui.text('Text_magic_skill_des', a.description || '');
        if (skDes) { skDes.style.whiteSpace = 'normal'; skDes.style.fontSize = '18px'; }
        ui.text('Text_magic_att_ob', `Hiệu quả bị động: ${a.passiveDesc || 'Tăng chỉ số toàn đội'} • Mở khóa: ${fmt(a.unlockGems)} Kim Cương`);

        const obList = ui.el('ListView_magic_ob');
        if (obList && attTpl) {
            obList.innerHTML = '';
            const r = attTpl.cloneNode(true);
            r.classList.remove('hvu-hide');
            r.style.position = 'relative'; r.style.left = ''; r.style.bottom = '';
            const tx = r.querySelector('[data-n="Text_magic_att"]');
            if (tx) tx.textContent = `Kim Cương: ${fmtCompact(profile.gems)} / ${fmtCompact(a.unlockGems)}`;
            obList.appendChild(r);
        }

        const goBtn = ui.el('Button_go_on');
        if (goBtn) {
            const canUnlock = Number(profile.gems || 0) >= Number(a.unlockGems || 0);
            goBtn.classList.toggle('hvu-disabled', !canUnlock || busy);
            let txt = goBtn.querySelector('.hvu-text');
            if (!txt) {
                txt = document.createElement('div');
                txt.className = 'hvu hvu-text';
                txt.style.cssText = 'inset:0;width:100%;height:100%;justify-content:center;font-size:22px;color:#fff;text-shadow:0 1px 3px #000';
                goBtn.appendChild(txt);
            }
            txt.textContent = `Mở khóa (${fmtCompact(a.unlockGems)} KC)`;
            ui.click(goBtn, () => act('unlock', a.code));
        }
        return;
    }

    // Khi đã sở hữu → dùng Panel_culture gốc với 2 tab Nâng cấp & Kỹ năng
    ui.text('Text_level_up', 'Nâng cấp');
    ui.text('Text_skill', 'Kỹ năng');
    ['Button_refine', 'Button_recast', 'Button_magically', 'Button_seal', 'Image_skill_bonus_bg', 'Panel_refine', 'Button_stop']
        .forEach(n => ui.hide(n));

    const lvTab = ui.el('Button_level_up');
    const skTab = ui.el('Button_skill');
    if (lvTab) lvTab.style.filter = subTab === 'level' ? 'brightness(1.22) drop-shadow(0 0 6px #ffd36b)' : 'brightness(.8)';
    if (skTab) skTab.style.filter = subTab === 'skill' ? 'brightness(1.22) drop-shadow(0 0 6px #ffd36b)' : 'brightness(.8)';

    ui.show('Panel_level_up', subTab === 'level');
    ui.show('Panel_skill_lv', subTab === 'skill');
    ui.show('Text_max', subTab === 'level' && maxed);

    if (subTab === 'level') {
        ui.text('Text_all_att_des', `Chỉ số toàn đội • ${a.title || ''}`);
        const allList = ui.el('ListView_magic_all_ob');
        if (allList && attTpl) {
            allList.innerHTML = '';
            const r = attTpl.cloneNode(true);
            r.classList.remove('hvu-hide');
            r.style.position = 'relative'; r.style.left = ''; r.style.bottom = ''; r.style.width = '590px';
            const tx = r.querySelector('[data-n="Text_magic_att"]');
            if (tx) { tx.textContent = a.passiveDesc || 'Tăng lực chiến toàn đội'; tx.style.width = '520px'; }
            allList.appendChild(r);
        }

        const pct = Math.min(100, Math.round((Number(a.level || 1) / Math.max(1, Number(a.maxLevel || 1))) * 100));
        ui.bar('LoadingBar_magic_all_ob', pct);
        ui.text('Text_magic_all_num', `Cấp ${a.level}/${a.maxLevel}`);

        const ic1 = ui.el('Image_level_up_coin_1');
        if (ic1) { ic1.style.backgroundImage = ''; ic1.innerHTML = packIcon('cur:STONES', 48) || ''; }
        const ic2 = ui.el('Image_level_up_coin_2');
        if (ic2) { ic2.style.backgroundImage = ''; ic2.innerHTML = packIcon('cur:GOLD', 48) || ''; }
        ui.text('Text_level_coin_num_1', `${fmtCompact(profile.breakthroughStones)}/${fmtCompact(a.upgradeStoneCost)}`);
        ui.text('Text_level_coin_num_2', `${fmtCompact(profile.gold)}/${fmtCompact(a.upgradeGoldCost)}`);

        const canUpgrade = !maxed
            && Number(profile.gold || 0) >= Number(a.upgradeGoldCost || 0)
            && Number(profile.breakthroughStones || 0) >= Number(a.upgradeStoneCost || 0);

        const setBtnLabel = (btn, text) => {
            if (!btn) return;
            let t = btn.querySelector('.hvu-text');
            if (!t) {
                t = document.createElement('div');
                t.className = 'hvu hvu-text';
                t.style.cssText = 'inset:0;width:100%;height:100%;justify-content:center;font-size:23px;color:#fff;text-shadow:0 1px 3px #000';
                btn.appendChild(t);
            }
            t.textContent = text;
        };

        const upBtn = ui.el('Button_use_lv_up');
        if (upBtn) {
            upBtn.classList.toggle('hvu-hide', maxed);
            upBtn.classList.toggle('hvu-disabled', !canUpgrade || busy);
            setBtnLabel(upBtn, 'Nâng cấp');
            ui.click(upBtn, () => act('upgrade', a.code));
        }

        const eqBtn = ui.el('Button_one_click_lvup');
        if (eqBtn) {
            eqBtn.classList.remove('hvu-hide');
            eqBtn.classList.toggle('hvu-disabled', !!a.equipped || busy);
            setBtnLabel(eqBtn, a.equipped ? 'Đang trang bị' : 'Trang bị đội');
            ui.click(eqBtn, () => act('equip', a.code));
        }
    } else {
        ['Text_seal_des', 'Text_wish_des', 'Panel_lv_up_cost', 'Button_skill_lv_up', 'Text_no_lv_up', 'Text_look_skill', 'Image_skill_add', 'Image_seal']
            .forEach(n => ui.hide(n));
        ui.text('Text_skill_att_name', `${a.name} • Cấp ${a.level}/${a.maxLevel}`);
        const dEl = ui.text('Text_skill_att_des', `${a.description || ''}\nBị động: ${a.passiveDesc || ''}`);
        if (dEl) { dEl.style.whiteSpace = 'normal'; dEl.style.fontSize = '20px'; dEl.style.lineHeight = '1.45'; }
    }
}

async function act(action, code) {
    if (busy) return;
    busy = true;
    renderMagic();
    try {
        await withActionLock(async () => {
            if (action === 'unlock') await GameApi.unlockArtifact(code);
            else if (action === 'equip') await GameApi.equipArtifact(code);
            else if (action === 'upgrade') await GameApi.upgradeArtifact(code);
            await refreshState();
            showToast(action === 'unlock' ? 'Đã mở khóa Thần Khí!' : action === 'equip' ? 'Đã trang bị Thần Khí cho đội hình!' : 'Đã nâng cấp Thần Khí!');
        });
    } catch (e) {
        showToast(e.message || 'Không thể thực hiện thao tác Thần Khí', true);
    } finally {
        busy = false;
        renderMagic();
    }
}

export async function openMagic() {
    closeMagic();
    const ui = await openHvbvScreen('UIMagic', { touchClose: false });
    activeUi = ui;
    subTab = 'level';

    const artifacts = state.data?.artifacts || [];
    const eqIdx = artifacts.findIndex(a => a.equipped);
    selectedIdx = eqIdx >= 0 ? eqIdx : 0;

    ['Image_18add', 'Button_wish', 'Panel_effect_wish', 'Button_model_show', 'Panel_magic_ob_att']
        .forEach(n => ui.hide(n));

    ui.click('Button_left', () => {
        const len = (state.data?.artifacts || []).length;
        if (!len) return;
        selectedIdx = (selectedIdx - 1 + len) % len;
        renderMagic();
    });
    ui.click('Button_right', () => {
        const len = (state.data?.artifacts || []).length;
        if (!len) return;
        selectedIdx = (selectedIdx + 1) % len;
        renderMagic();
    });
    ui.click('Button_level_up', () => { subTab = 'level'; renderMagic(); });
    ui.click('Button_skill', () => { subTab = 'skill'; renderMagic(); });
    ui.click('Button_explain', () => showToast('Thần Khí trang bị cho cả đội và tự kích hoạt kỹ năng chủ động sau mỗi 3 hiệp chiến đấu.'));

    // Nút quay lại góc dưới-trái chuẩn HVBV
    const backBtn = document.createElement('div');
    backBtn.className = 'hvu hvu-btn';
    backBtn.style.cssText = `left:26px;bottom:130px;width:124px;height:66px;background:url('${uiTex('common_60.png')}') center/100% 100% no-repeat;z-index:25`;
    backBtn.onclick = () => closeMagic();
    ui.root.appendChild(backBtn);

    renderMagic();
    return ui;
}

export function closeMagic() {
    if (activeUi) {
        activeUi.close();
        activeUi = null;
    }
}
