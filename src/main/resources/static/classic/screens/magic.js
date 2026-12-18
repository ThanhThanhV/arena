// Classic — Hệ thống Thần Khí gốc (UIMagic + UIMagicSeal, artifact_pb / TAB_Artifact*)
// Đủ 5 Thần Khí gốc (60001..60005), 3 tab bồi dưỡng (Tăng cấp Lv1-70 / Kỹ năng Lv1-16 / Tinh Luyện Lv0-210),
// Thần Ấn (1024), Đúc lại (hoàn 100% nguyên liệu), Trang bị xuất chiến & cộng dồn toàn đội.

import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRuleModal } from '../core/confirm.js';
import { fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';

const ICON_ITEM = '/classic-game/res/icon/Item/';
const ICON_MAGIC = '/classic-game/res/icon/Magic/';
const ICON_SKILL = '/classic-game/res/icon/Skill/';

const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
const setBg = (el, url) => { if (el) el.style.backgroundImage = url ? `url('${url}')` : ''; };
const itemIcon = (icon) => `${ICON_ITEM}item_${icon}.png`;
const attrTex = (icon) => uiTex(`icon_uiattribute_attribute_${icon || 2}.png`);

function fmtAttrVal(a) {
    const v = Number(a?.value || 0);
    if (Number(a?.percent || 0) > 0) {
        const pct = v / 100;
        return `+${Number.isInteger(pct) ? pct : pct.toFixed(1)}%`;
    }
    return `+${fmt(v)}`;
}

const ARTIFACT_RULE = [
    {
        heading: 'Quy tắc Thần Khí',
        lines: [
            '1. Thuộc tính của TẤT CẢ Thần Khí đã mở khóa (Tăng cấp, Mốc Kỹ năng, Tinh Luyện, Thần Ấn) đều cộng dồn cho toàn đội hình.',
            '2. Trang bị Thần Khí quyết định kỹ năng chủ động Thần Khí kích hoạt trong trận đấu (từ hiệp 3, hồi chiêu 2 hiệp, gây ST thực bỏ qua phòng thủ).',
            '3. Tăng cấp Thần Khí (tối đa Lv.70) giúp tăng giới hạn Cấp Kỹ năng (tối đa Lv.16), Cấp Tinh Luyện (tối đa Lv.210) và số lượng Đá Thần Ấn.',
            '4. Đúc lại Thần Khí tốn 200 Kim Cương và hoàn trả 100% nguyên liệu đã tiêu hao.',
        ],
    },
];

let activeUi = null;
let overview = null;
let selectedIdx = 0;
let subTab = 'level'; // 'level' | 'skill' | 'refine'

function renderCostSlots(ui, imgPrefix, numPrefix, costs) {
    const list = Array.isArray(costs) ? costs : [];
    for (let i = 1; i <= 2; i++) {
        const c = list[i - 1] || null;
        const imgEl = ui.el(`Image_${imgPrefix}_coin_${i}`);
        const numEl = ui.el(`Text_${numPrefix}_coin_num_${i}`);
        if (imgEl) {
            ui.show(imgEl, !!c);
            if (c) setBg(imgEl, itemIcon(c.icon || c.itemId));
        }
        if (numEl) {
            ui.show(numEl, !!c);
            if (c) {
                numEl.textContent = `${fmtCompact(c.owned)}/${fmtCompact(c.required)}`;
                numEl.style.color = Number(c.owned) >= Number(c.required) ? '#ffffff' : '#ff6b6b';
                numEl.style.width = '140px';
            }
        }
    }
}

async function openSealPopup(art) {
    const ui = await openHvbvScreen('UIMagicSeal', { touchClose: true });
    ui.hide('Panel_magic_ob_att');

    let qty = 1;
    const render = () => {
        const cur = (overview?.artifacts || []).find(a => a.id === art.id) || art;
        const remain = Math.max(0, Number(cur.maxSealForLv || 0) - Number(cur.sealCount || 0));
        const owned = Math.max(0, Number(cur.holySealOwned || 0));
        const maxCan = Math.min(remain, owned);
        if (maxCan <= 0) qty = 0;
        else qty = Math.max(1, Math.min(qty || 1, maxCan));

        ui.text('Text_des', `Thuộc tính Thần Ấn (${cur.name})`);
        ui.text('Text_been_used', `Đã sử dụng: ${cur.sealCount}/${cur.maxSealForLv} (+500 HP, +50 Công/viên)`);
        ui.text('Text_source', `Đá Thần Ấn đang có: ${fmt(owned)}`);
        ui.text('Text_number', String(qty));
        ui.hide('TextField_number');

        const itemHost = ui.el('Panel_item');
        if (itemHost) {
            mountItem(itemHost, itemCell({
                icon: itemIcon(cur.holySealItemId || 1024),
                quality: 5,
                count: fmtCompact(owned),
                size: 112,
            }));
        }

        const list = ui.el('ListView_magic_ob_att');
        if (list) {
            list.innerHTML = '';
            list.style.display = 'flex';
            list.style.flexDirection = 'column';
            list.style.gap = '4px';
            for (const a of (cur.sealAttrs || [])) {
                const row = ui.clone('Panel_magic_ob_att');
                if (!row) continue;
                row.root.classList.remove('hvu-hide');
                row.root.style.cssText = 'position:relative;left:auto;top:auto;bottom:auto;right:auto;width:300px;height:56px';
                setBg(row.el('Image_magic_att_icon'), attrTex(a.icon));
                row.text('Text_magic_att', `${a.name}: ${fmtAttrVal(a)}`);
                list.appendChild(row.root);
            }
        }
        const useBtn = ui.el('Button_use');
        if (useBtn) useBtn.style.filter = maxCan <= 0 ? 'grayscale(1) brightness(.7)' : '';
    };

    ui.click('Button_minus', () => { if (qty > 1) { qty -= 1; render(); } });
    ui.click('Button_add', () => {
        const cur = (overview?.artifacts || []).find(a => a.id === art.id) || art;
        const maxCan = Math.min(Math.max(0, cur.maxSealForLv - cur.sealCount), cur.holySealOwned);
        if (qty < maxCan) { qty += 1; render(); }
    });
    ui.click('Button_max', () => {
        const cur = (overview?.artifacts || []).find(a => a.id === art.id) || art;
        qty = Math.min(Math.max(0, cur.maxSealForLv - cur.sealCount), cur.holySealOwned);
        render();
    });
    ui.click('Button_use', () => withActionLock(async () => {
        if (qty <= 0) {
            showToast('Không đủ Đá Thần Ấn hoặc đã đạt giới hạn cấp hiện tại.', true);
            return;
        }
        try {
            const res = await GameApi.sealOriginalArtifact(art.id, qty);
            overview = res.overview;
            await refreshState();
            qty = 1;
            render();
            renderMagic();
            showToast(res.message || 'Khảm Thần Ấn thành công!');
        } catch (e) {
            showToast(e.message || 'Không thể khảm Thần Ấn.', true);
        }
    }));
    ui.click('Image_28', () => ui.close());
    render();
}

function renderMagic() {
    if (!activeUi || !overview) return;
    const ui = activeUi;
    const artifacts = overview.artifacts || [];
    if (!artifacts.length) return;
    if (selectedIdx < 0 || selectedIdx >= artifacts.length) selectedIdx = 0;
    const a = artifacts[selectedIdx];
    const owned = !!a.unlocked;

    ui.text('Text_magic_name', `${a.name} (${selectedIdx + 1}/${artifacts.length})`);

    // Khung hiển thị ảnh Thần Khí chuẩn magic_60001..60005.png + huy hiệu Đang xuất chiến
    const stage = ui.el('Panel_model');
    if (stage) {
        stage.innerHTML = '';
        const wrap = document.createElement('div');
        wrap.style.cssText = 'position:absolute;left:-40px;top:-40px;width:280px;height:280px;'
            + 'display:flex;flex-direction:column;align-items:center;justify-content:center;pointer-events:none';
        const img = document.createElement('div');
        img.style.cssText = `width:236px;height:236px;background:url('${ICON_MAGIC}magic_${a.icon}.png') center/contain no-repeat;`
            + `filter:${owned ? 'drop-shadow(0 0 20px rgba(255,214,102,.85))' : 'grayscale(.85) brightness(.55)'}`;
        wrap.appendChild(img);
        if (a.equipped) {
            const tag = document.createElement('div');
            tag.style.cssText = 'margin-top:-12px;padding:4px 14px;border-radius:12px;background:linear-gradient(180deg,#f59e0b,#b45309);'
                + 'border:2px solid #fff3c4;color:#fff;font:800 17px system-ui;box-shadow:0 2px 8px rgba(0,0,0,.55)';
            tag.textContent = '★ Đang xuất chiến';
            wrap.appendChild(tag);
        }
        stage.appendChild(wrap);
    }

    // Chế độ Chưa mở khóa vs Đã mở khóa
    ui.show('Panel_task_all', !owned);
    ui.show('Panel_culture', owned);

    if (!owned) {
        ui.hide('ListView_task');
        ui.hide('Image_4');
        ui.hide('Text_progress_des');
        ui.hide('Image_progress_bg');
        ui.hide('LoadingBar_progress');
        ui.hide('Text_progress_num');
        ui.show('Panel_magic_skill');
        ui.show('Panel_obtain');
        if (a.skillIcon) setBg(ui.el('Image_magic_skill'), `${ICON_SKILL}skill_${a.skillIcon}.png`);
        ui.text('Text_magic_skill_name', `${a.skillName} (Lv.1)`);
        ui.text('Text_magic_skill_des', a.skillDesc || '');
        ui.text('Text_magic_att_ob', `Mở khóa Thần Khí ${a.name} để cộng vĩnh viễn chỉ số cho toàn đội và dùng kỹ năng trong chiến đấu!`);
        ui.text('Text_go_on', `Mở (${fmt(a.unlockGemCost)} KC)`);
        ui.click('Button_go_on', async () => {
            const ok = await openComicConfirmModal({
                title: `Mở khóa ${a.name}`,
                desc: `Dùng ${fmt(a.unlockGemCost)} Kim Cương để mở khóa Thần Khí [${a.name}]?`,
                confirmLabel: 'Mở khóa',
            });
            if (!ok) return;
            await withActionLock(async () => {
                try {
                    const res = await GameApi.unlockOriginalArtifact(a.id);
                    overview = res.overview;
                    await refreshState();
                    renderMagic();
                    showToast(res.message || `Đã mở khóa ${a.name}!`);
                } catch (e) {
                    showToast(e.message || 'Không thể mở khóa Thần Khí.', true);
                }
            });
        });
        return;
    }

    // ---- Đã mở khóa: 3 tab bồi dưỡng + 3 nút phụ (Đúc lại / Trang bị / Thần Ấn)
    ui.show('Button_refine', true);
    ['Button_recast', 'Button_magically', 'Button_seal'].forEach((bn) => {
        const b = ui.el(bn);
        if (b) {
            ui.show(b, true);
            b.style.bottom = '732px';
        }
    });
    ui.text('Text_recast', 'Đúc lại');
    ui.text('Text_magically', a.equipped ? 'Tháo' : 'Ra trận');
    ui.text('Text_seal', 'Thần Ấn');

    // Khung cộng dồn Tinh Luyện / Tổng thuộc tính toàn đội phía trên 3 tab
    ui.show('Image_skill_bonus_bg', true);
    ui.text('Text_skill_bonus_des', `Tổng thuộc tính toàn bộ Thần Khí (${artifacts.filter(x => x.unlocked).length}/5 đã mở)`);
    const bonusList = ui.el('ListView_skill_bonus');
    if (bonusList) {
        bonusList.innerHTML = '';
        bonusList.style.display = 'grid';
        bonusList.style.gridTemplateColumns = 'repeat(2, 1fr)';
        bonusList.style.gap = '2px 8px';
        bonusList.style.padding = '4px 12px';
        bonusList.style.overflowY = 'auto';
        const totals = overview.totalTeamAttrs || [];
        for (const attr of totals) {
            const item = document.createElement('div');
            item.style.cssText = 'display:flex;align-items:center;gap:6px;font:700 16px system-ui;color:#fff6d6;text-shadow:0 1px 2px #000';
            item.innerHTML = `<span style="display:inline-block;width:22px;height:22px;background:url('${attrTex(attr.icon)}') center/contain no-repeat"></span>`
                + `<span>${attr.name}: <b style="color:#7ef7a0">${fmtAttrVal(attr)}</b></span>`;
            bonusList.appendChild(item);
        }
    }

    // Nổi bật tab đang chọn — khớp đúng tên panel trong UIMagic.json (Panel_level_up / Panel_skill_lv / Panel_refine)
    [
        { key: 'level', btn: 'Button_level_up', panel: 'Panel_level_up' },
        { key: 'skill', btn: 'Button_skill', panel: 'Panel_skill_lv' },
        { key: 'refine', btn: 'Button_refine', panel: 'Panel_refine' },
    ].forEach(t => {
        const active = subTab === t.key;
        ui.show(t.panel, active);
        const btn = ui.el(t.btn);
        if (btn) btn.style.filter = active ? 'brightness(1.25) saturate(1.15)' : 'brightness(.78)';
    });

    ui.hide('Text_max');
    ui.hide('Button_stop');
    ui.hide('Panel_1');

    // ---- TAB 1: TĂNG CẤP (Lv 1..70)
    if (subTab === 'level') {
        const maxed = a.lv >= a.maxLv;
        const titleDes = ui.text('Text_all_att_des', `Cấp Thần Khí: Lv.${a.lv}/${a.maxLv} (Mốc KN Lv.${a.maxSkillForLv} • Tinh Luyện Lv.${a.maxRefineForLv})`);
        if (titleDes) {
            titleDes.style.left = '60px';
            titleDes.style.width = '600px';
            titleDes.style.textAlign = 'center';
            titleDes.style.fontSize = '20px';
            titleDes.style.fontWeight = '700';
            titleDes.style.color = '#5e2e0a';
            titleDes.style.textShadow = 'none';
        }
        const attrHost = ui.el('ListView_magic_all_ob');
        if (attrHost) {
            attrHost.innerHTML = '';
            attrHost.style.display = 'flex';
            attrHost.style.alignItems = 'center';
            attrHost.style.justifyContent = 'center';
            attrHost.style.gap = '18px';
            const fmtWithIcons = (arr) => (arr || []).map(x => `<span style="display:inline-flex;align-items:center;gap:4px"><span style="display:inline-block;width:18px;height:18px;background:url('${attrTex(x.icon)}') center/contain no-repeat"></span>${x.name} ${fmtAttrVal(x)}</span>`).join('  •  ');
            const curHtml = fmtWithIcons(a.lvAttrs) || 'HP +0  •  Công +0';
            const nxtHtml = maxed ? 'Đạt cấp tối đa' : (fmtWithIcons(a.nextLvAttrs) || curHtml);
            const box = document.createElement('div');
            box.style.cssText = 'text-align:center;font:700 17px/1.35 system-ui;color:#fff6d6;text-shadow:0 1px 2px #000;background:rgba(48,25,10,0.82);border:1px solid rgba(255,216,122,0.4);border-radius:10px;padding:4px 16px';
            box.innerHTML = `<div style="display:flex;align-items:center;justify-content:center;gap:8px;flex-wrap:wrap"><span>Hiện tại:</span><span style="color:#7ef7a0;display:inline-flex;align-items:center;gap:8px">${curHtml}</span></div>`
                + `<div style="font-size:15px;color:#ffd87a;display:flex;align-items:center;justify-content:center;gap:8px;flex-wrap:wrap;margin-top:2px"><span>Cấp kế (Lv.${Math.min(a.maxLv, a.lv + 1)}):</span><span style="display:inline-flex;align-items:center;gap:8px">${nxtHtml}</span></div>`;
            attrHost.appendChild(box);
        }
        const pct = maxed ? 100 : Math.min(100, Math.round((Number(a.exp || 0) * 100) / Math.max(1, Number(a.expNeed || 1))));
        ui.bar('LoadingBar_magic_all_ob', pct);
        ui.text('Text_magic_all_num', maxed ? 'MAX' : `${fmt(a.exp)}/${fmt(a.expNeed)}`);
        renderCostSlots(ui, 'level_up', 'level', a.lvCost);
        ui.show('Button_use_lv_up', !maxed);
        ui.show('Button_one_click_lvup', !maxed);
        ui.text('Text_use_lv_up', 'Tăng cấp');
        ui.text('Text_one_click_lvup', 'Tăng nhanh');
        const btnUse = ui.el('Button_use_lv_up');
        if (btnUse) btnUse.style.left = '155px';
        const btnAuto = ui.el('Button_one_click_lvup');
        if (btnAuto) btnAuto.style.left = '420px';
        ui.show('Text_max', maxed);

        const doLevelUp = (oneKey) => withActionLock(async () => {
            try {
                const res = await GameApi.levelUpOriginalArtifact(a.id, oneKey);
                overview = res.overview;
                await refreshState();
                renderMagic();
                showToast(res.message || 'Nâng cấp Thần Khí thành công!');
            } catch (e) {
                showToast(e.message || 'Không thể nâng cấp Thần Khí.', true);
            }
        });
        ui.click('Button_use_lv_up', () => doLevelUp(false));
        ui.click('Button_one_click_lvup', () => doLevelUp(true));
    }

    // ---- TAB 2: KỸ NĂNG (Lv 1..16 + mốc Lv 4/8/12/16)
    if (subTab === 'skill') {
        const maxed = a.skillLv >= a.maxSkillTotal;
        const gated = !maxed && a.skillLv >= a.maxSkillForLv;
        if (a.skillIcon) setBg(ui.el('Image_skill_icon'), `${ICON_SKILL}skill_${a.skillIcon}.png`);
        const skTitle = ui.text('Text_skill_att_name', `${a.skillName} • Lv.${a.skillLv}/${a.maxSkillTotal}`);
        if (skTitle) {
            skTitle.style.width = '480px';
            skTitle.style.color = '#6e2b04';
            skTitle.style.fontWeight = '900';
            skTitle.style.textShadow = 'none';
        }
        const desEl = ui.text('Text_skill_att_des', String(a.skillDesc || '').replace(/[{}]/g, ''));
        if (desEl) {
            desEl.style.width = '510px';
            desEl.style.fontSize = '17px';
            desEl.style.lineHeight = '1.28';
            desEl.style.color = '#3b1e0a';
            desEl.style.fontWeight = '700';
            desEl.style.textShadow = 'none';
        }
        ui.hide('Text_seal_des');
        ui.hide('Text_wish_des');
        ui.hide('Text_look_skill');
        ui.hide('Image_skill_add');
        ui.hide('Image_seal');

        renderCostSlots(ui, 'skill', 'skill', a.skillCost);
        ui.show('Panel_lv_up_cost', !maxed && !gated);
        ui.show('Button_skill_lv_up', !maxed && !gated);
        ui.text('Text_skill_lv_up', 'Nâng kỹ năng');
        ui.show('Text_no_lv_up', gated);
        if (gated) {
            const noLv = ui.text('Text_no_lv_up', `Tăng cấp Thần Khí để mở giới hạn Kỹ năng (tối đa Lv.${a.maxSkillForLv})`);
            if (noLv) { noLv.style.left = '80px'; noLv.style.width = '560px'; noLv.style.textAlign = 'center'; noLv.style.fontWeight = '700'; noLv.style.color = '#8a260a'; noLv.style.textShadow = 'none'; }
        }
        ui.show('Text_max', maxed);

        ui.click('Button_skill_lv_up', () => withActionLock(async () => {
            try {
                const res = await GameApi.skillUpOriginalArtifact(a.id);
                overview = res.overview;
                await refreshState();
                renderMagic();
                showToast(res.message || 'Nâng cấp kỹ năng thành công!');
            } catch (e) {
                showToast(e.message || 'Không thể nâng cấp kỹ năng.', true);
            }
        }));
    }

    // ---- TAB 3: TINH LUYỆN (Lv 0..210)
    if (subTab === 'refine') {
        const maxed = a.refineLv >= a.maxRefineTotal;
        const gated = !maxed && a.refineLv >= a.maxRefineForLv;
        ui.show('Panel_refine_now', true);
        ui.show('Panel_refine_next', !maxed);
        ui.show('Image_arrow', !maxed);

        const rNow = ui.text('Text_refine_lv', `Tinh Luyện Lv.${a.refineLv}/${a.maxRefineTotal}`);
        if (rNow) rNow.style.width = '220px';
        const curRefTxt = (a.refineAttrs || []).slice(0, 2).map(x => `${x.name} ${fmtAttrVal(x)}`).join(' • ') || 'Chưa tinh luyện';
        const rCurAtt = ui.text('Text_skill_hurt_att', curRefTxt);
        if (rCurAtt) { rCurAtt.style.width = '230px'; rCurAtt.style.fontSize = '17px'; }

        if (!maxed) {
            const rNxt = ui.text('Text_refine_lv_next', `Tinh Luyện Lv.${a.refineLv + 1}`);
            if (rNxt) rNxt.style.width = '220px';
            const nxtRefTxt = (a.nextRefineAttrs || []).slice(0, 2).map(x => `${x.name} ${fmtAttrVal(x)}`).join(' • ');
            const rNxtAtt = ui.text('Text_skill_hurt_att_next', nxtRefTxt || curRefTxt);
            if (rNxtAtt) { rNxtAtt.style.width = '230px'; rNxtAtt.style.fontSize = '17px'; }
        }

        renderCostSlots(ui, 'refine', 'refine', a.refineCost);
        ui.show('Panel_refine_cost', !maxed && !gated);
        ui.show('Button_refine_lv_up', !maxed && !gated);
        ui.text('Text_refine_lv_up', 'Tinh Luyện');
        ui.show('Text_notice', gated);
        if (gated) {
            const nt = ui.text('Text_notice', `Tăng cấp Thần Khí để mở tiếp Tinh Luyện (tối đa Lv.${a.maxRefineForLv})`);
            if (nt) { nt.style.left = '80px'; nt.style.width = '560px'; nt.style.textAlign = 'center'; nt.style.fontWeight = '700'; nt.style.color = '#8a260a'; nt.style.textShadow = 'none'; }
        }
        ui.show('Text_max', maxed);

        ui.click('Button_refine_lv_up', () => withActionLock(async () => {
            try {
                const res = await GameApi.refineOriginalArtifact(a.id);
                overview = res.overview;
                await refreshState();
                renderMagic();
                showToast(res.message || 'Tinh Luyện thành công!');
            } catch (e) {
                showToast(e.message || 'Không thể Tinh Luyện.', true);
            }
        }));
    }

    // 3 nút phụ bên phải
    ui.click('Button_seal', () => openSealPopup(a));
    ui.click('Button_magically', () => withActionLock(async () => {
        try {
            const res = await GameApi.equipOriginalArtifact(a.equipped ? 0 : a.id);
            overview = res.overview;
            await refreshState();
            renderMagic();
            showToast(res.message);
        } catch (e) {
            showToast(e.message || 'Không thể đổi trạng thái trang bị.', true);
        }
    }));
    ui.click('Button_recast', async () => {
        const ok = await openComicConfirmModal({
            title: `Đúc lại ${a.name}`,
            desc: `Tốn 200 Kim Cương để đặt lại [${a.name}] về Lv.1 và hoàn trả 100% nguyên liệu đã tiêu hao?`,
            confirmLabel: 'Đúc lại',
            confirmTone: 'red',
        });
        if (!ok) return;
        await withActionLock(async () => {
            try {
                const res = await GameApi.recastOriginalArtifact(a.id);
                overview = res.overview;
                await refreshState();
                renderMagic();
                showToast(res.message);
            } catch (e) {
                showToast(e.message || 'Không thể đúc lại Thần Khí.', true);
            }
        });
    });
}

export async function openMagic() {
    closeMagic();
    overview = await GameApi.getOriginalArtifacts();
    const ui = await openHvbvScreen('UIMagic', { touchClose: false });
    activeUi = ui;
    subTab = 'level';

    const eqIdx = (overview.artifacts || []).findIndex(a => a.equipped);
    selectedIdx = eqIdx >= 0 ? eqIdx : 0;

    ['Image_18add', 'Button_wish', 'Panel_effect_wish', 'Button_model_show', 'Panel_magic_ob_att',
        'Panel_task_content', 'Panel_skill_bonus', 'Panel_skill_add', 'Image_seal']
        .forEach(n => ui.all(n).forEach(e => ui.hide(e)));

    ui.click('Button_left', () => {
        const len = (overview?.artifacts || []).length;
        if (!len) return;
        selectedIdx = (selectedIdx - 1 + len) % len;
        renderMagic();
    });
    ui.click('Button_right', () => {
        const len = (overview?.artifacts || []).length;
        if (!len) return;
        selectedIdx = (selectedIdx + 1) % len;
        renderMagic();
    });
    ui.click('Button_level_up', () => { subTab = 'level'; renderMagic(); });
    ui.click('Button_skill', () => { subTab = 'skill'; renderMagic(); });
    ui.click('Button_refine', () => { subTab = 'refine'; renderMagic(); });
    ui.click('Button_explain', () => openRuleModal({ title: 'Quy tắc Thần Khí', sections: ARTIFACT_RULE }));

    const backBtn = document.createElement('div');
    backBtn.className = 'hvu hvu-btn hvu-clickable';
    backBtn.style.cssText = `left:16px;bottom:102px;width:112px;height:58px;background:url('${uiTex('common_60.png')}') center/100% 100% no-repeat;z-index:25`;
    backBtn.onclick = () => {
        closeMagic();
        document.dispatchEvent(new CustomEvent('classic:return-city'));
    };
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
