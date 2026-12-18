// Classic — Điện Anh Linh (UIHeroUpload + UIHeroUploadSelect + UIHeroUploadAchivement CSB gốc)
// Dữ liệu canonical từ TAB_HeroSoul (39 tướng), TAB_HeroSoulReward (17 mốc) và TAB_Drop (58001–58017).
import { itemCell, openHvbvScreen, originalStarBadge } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';
import { openComicConfirmModal } from '../core/confirm.js';

const HEAD = '/classic-game/res/icon/HeroHead/herohead_';
const ITEM_ICON = '/classic-game/res/icon/Item/item_';
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');

function makeItemChip(it, size = 80) {
    const w = document.createElement('div');
    w.style.cssText = `position:relative;width:${size}px;height:${size}px;flex:0 0 ${size}px`;
    const cell = itemCell({
        icon: `${ITEM_ICON}${it.icon ?? it.itemId}.png`,
        quality: it.quality ?? 0,
        count: fmtCompact(it.count ?? 0),
        size,
    });
    cell.style.left = '0px';
    cell.style.top = '0px';
    cell.title = `${it.name || `#${it.itemId}`} ×${fmt(it.count ?? 0)}`;
    w.appendChild(cell);
    return w;
}

/** Popup Thành Tựu Điện Anh Linh (UIHeroUploadAchivement.csb — 17 mốc TAB_HeroSoulReward) */
async function openAchievementsPopup(overview, onClaimed) {
    const ui = await openHvbvScreen('UIHeroUploadAchivement');
    ui.hide('Panel_list');
    ui.hide('Panel_item');

    const list = ui.el('ListView_journal');
    const tpl = ui.el('Panel_list');

    async function render(ov) {
        if (!list || !tpl) return;
        const rows = [...(ov?.achievements || [])].sort((a, b) => {
            const rank = (x) => (x.claimable ? 0 : !x.claimed ? 1 : 2);
            return rank(a) - rank(b) || (a.id - b.id);
        });

        list.innerHTML = '';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        list.style.gap = '10px';
        list.style.padding = '8px 0';

        rows.forEach(a => {
            const row = tpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.style.position = 'relative';
            row.style.left = '';
            row.style.bottom = '';
            row.style.flex = '0 0 156px';

            const q = (n) => row.querySelector(`[data-n="${n}"]`);
            const tm = q('Text_mission');
            if (tm) tm.textContent = `Điểm Anh Linh đạt ${fmt(a.minScore)}`;
            const tn = q('Text_mission_num');
            if (tn) tn.textContent = `(${fmt(Math.min(ov.totalScore, a.minScore))}/${fmt(a.minScore)})`;

            const il = q('ListView_item_list');
            if (il) {
                il.innerHTML = '';
                il.style.display = 'flex';
                il.style.flexDirection = 'row';
                il.style.alignItems = 'center';
                il.style.gap = '8px';
                il.style.overflowX = 'auto';
                (a.rewards || []).forEach(it => il.appendChild(makeItemChip(it, 76)));
            }

            const btn = q('Button_get');
            if (btn) {
                btn.style.pointerEvents = 'auto';
                const bt = btn.querySelector('[data-n="Text_get"]');
                if (a.claimed) {
                    if (bt) bt.textContent = 'Đã nhận';
                    btn.style.filter = 'grayscale(1) brightness(.75)';
                    btn.onclick = null;
                } else if (a.claimable) {
                    if (bt) bt.textContent = 'Nhận';
                    btn.style.filter = '';
                    btn.onclick = (ev) => {
                        ev.stopPropagation();
                        withActionLock(async () => {
                            try {
                                const r = await GameApi.claimHeroUploadAchievement(a.id);
                                showToast(r.message || 'Đã nhận thưởng thành tựu!');
                                await refreshState();
                                const fresh = await onClaimed();
                                await render(fresh);
                            } catch (e) { showToast(e.message || 'Không nhận được', true); }
                        });
                    };
                } else {
                    if (bt) bt.textContent = 'Chưa đạt';
                    btn.style.filter = 'grayscale(1) brightness(.8)';
                    btn.onclick = (ev) => {
                        ev.stopPropagation();
                        showToast(`Cần đạt ${fmt(a.minScore)} điểm Anh Linh (hiện ${fmt(ov.totalScore)}).`);
                    };
                }
            }
            list.appendChild(row);
        });
    }

    await render(overview);
    return ui;
}

/** Popup Chọn Tướng Tải Lên Điện Anh Linh (UIHeroUploadSelect.csb) */
async function openSelectUploadPopup(overview, onUploaded) {
    const ui = await openHvbvScreen('UIHeroUploadSelect');
    ui.hide('Panel_item_hero');
    const tipsEl = ui.text('Text_tips', 'Chọn Anh Hùng từ 5★ trở lên (chưa ra trận) để tải lên Điện Anh Linh');
    if (tipsEl) {
        const curBottom = parseFloat(tipsEl.style.bottom || '0');
        if (curBottom > 0) tipsEl.style.bottom = `${curBottom + 10}px`;
        tipsEl.style.fontSize = '16px';
        tipsEl.style.lineHeight = '1.2';
    }
    ui.text('Text_upload', 'Xác nhận tải lên');
    ui.text('Text_no_list_des', 'Chưa có Anh Hùng dự bị 5★+ nào khả dụng');

    let raceFilter = 0;
    const selected = new Set();
    const freeSlots = Math.max(0, (overview?.maxSlots || 10) - (overview?.uploadedCount || 0));

    function renderList() {
        const list = ui.el('ListView_goods');
        if (!list) return;
        const pool = (overview?.eligible || []).filter(h => !raceFilter || h.race === raceFilter);
        ui.text('Text_upload_num', `Đã chọn: ${selected.size}/${freeSlots}`);
        ui.show('Text_no_list_des', pool.length === 0);

        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'row';
        list.style.flexWrap = 'wrap';
        list.style.gap = '12px';
        list.style.padding = '12px';
        list.style.overflowY = 'auto';
        list.style.alignContent = 'flex-start';

        pool.forEach(h => {
            const isSel = selected.has(h.instanceId);
            const card = document.createElement('div');
            card.style.cssText = `position:relative;width:116px;height:142px;flex:0 0 116px;border-radius:12px;cursor:pointer;pointer-events:auto;`
                + `background:${isSel ? 'rgba(255,212,72,.28)' : 'rgba(22,16,38,.88)'};`
                + `border:2px solid ${isSel ? '#ffe066' : 'rgba(216,184,116,.55)'};`
                + `display:flex;flex-direction:column;align-items:center;padding:6px 4px;box-sizing:border-box;gap:4px`;
            card.innerHTML = `<div style="position:relative;width:82px;height:82px;border-radius:10px;overflow:hidden;background:#120d22 url('${HEAD}${h.headIcon || h.heroId}.png') center/cover no-repeat">`
                 + `${isSel ? '<span style="position:absolute;right:2px;top:2px;width:22px;height:22px;border-radius:50%;background:#22c55e;color:#fff;font:900 15px system-ui;display:flex;align-items:center;justify-content:center">✓</span>' : ''}`
                + `</div>`
                + `<div style="width:100%;text-align:center;color:#fff;font:700 13px system-ui;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${h.name}</div>`
                + `<div style="font:800 12px system-ui;color:#fde68a">+${h.score} điểm</div>`;
            const portrait = card.firstElementChild;
            const stars = originalStarBadge(h.stars, { width: 70, height: 17 });
            stars.style.left = '6px'; stars.style.bottom = '2px';
            portrait?.appendChild(stars);
            card.onclick = (ev) => {
                ev.stopPropagation();
                if (selected.has(h.instanceId)) selected.delete(h.instanceId);
                else if (selected.size < freeSlots) selected.add(h.instanceId);
                else showToast(`Điện Anh Linh chỉ còn ${freeSlots} ô trống.`, true);
                renderList();
            };
            list.appendChild(card);
        });
    }

    const uploadRaceMap = { 1: 1, 2: 2, 3: 3, 4: 4, 5: 5, 6: 0 };
    for (let i = 1; i <= 6; i++) {
        const b = ui.el(`Button_type_${i}`);
        if (b) {
            ui.click(b, () => {
                raceFilter = uploadRaceMap[i] ?? 0;
                renderList();
            });
        }
    }

    ui.click('Button_upload', () => {
        const ids = [...selected];
        if (!ids.length) { showToast('Hãy chọn ít nhất 1 Anh Hùng để tải lên.', true); return; }
        withActionLock(async () => {
            try {
                const res = await GameApi.uploadHeroSouls(ids);
                ui.close();
                showToast(res.message || 'Đã tải lên Điện Anh Linh!');
                document.dispatchEvent(new Event('classic:original-heroes-changed'));
                await refreshState();
                await onUploaded();
            } catch (e) {
                showToast(e.message || 'Không tải lên được', true);
            }
        });
    });

    renderList();
    return ui;
}

/** Màn Điện Anh Linh chính (UIHeroUpload.csb) */
export async function openHeroUpload() {
    const ui = await openHvbvScreen('UIHeroUpload', { touchClose: false });
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));
    ui.hide('Panel_hero');

    ui.text('Text_achive', 'Thành tựu');
    ui.text('Text_upload_set', 'Điểm Anh Linh:');
    ui.text('Text_upload_tips', 'Điểm càng cao, Anh Linh Chi Lễ mỗi ngày càng hậu hĩnh');
    ui.text('Text_upload_1', 'Tải Anh Hùng');
    ui.text('Text_upload_2', 'Giáng Thế');

    let overview = null;
    let selectedUploadedIdx = 0;

    async function loadAndRender() {
        overview = await GameApi.getHeroUploadOverview();
        if (selectedUploadedIdx >= (overview.uploaded || []).length) selectedUploadedIdx = 0;

        ui.text('Text_upload_ranknum', fmt(overview.totalScore || 0));
        ui.text('Text_upload_num', `Anh Linh: ${overview.uploadedCount}/${overview.maxSlots}`);

        const giftBtn = ui.el('Button_upload_gift');
        const giftTxt = ui.el('Text_upload_gift');
        const giftLock = ui.el('Image_upload_gift_lock');
        if (overview.currentTierId > 0) {
            if (giftBtn) giftBtn.classList.remove('hvu-hide');
            if (giftTxt) {
                giftTxt.classList.remove('hvu-hide');
                giftTxt.textContent = overview.dailyGiftClaimedToday
                    ? `Anh Linh Chi Lễ Lv.${overview.currentTierId} (Đã nhận)`
                    : `Anh Linh Chi Lễ Lv.${overview.currentTierId} • Nhận!`;
            }
            // Image_upload_gift_lock dùng texture common_72.png ("Đã nhận") → chỉ hiện khi đã nhận quà ngày
            if (giftLock) giftLock.classList.toggle('hvu-hide', !overview.dailyGiftClaimedToday);
        } else {
            if (giftBtn) {
                giftBtn.classList.remove('hvu-hide');
                giftBtn.style.filter = 'grayscale(.55) brightness(.88)';
            }
            if (giftTxt) {
                giftTxt.classList.remove('hvu-hide');
                giftTxt.textContent = 'Tải tướng để mở quà ngày';
            }
            if (giftLock) giftLock.classList.add('hvu-hide');
        }

        // Hiển thị đội hình Anh Linh đang lưu trú trên Panel_hero_ground
        const ground = ui.el('Panel_hero_ground');
        if (ground) {
            ground.innerHTML = '';
            ground.style.display = 'flex';
            ground.style.flexWrap = 'wrap';
            ground.style.justifyContent = 'center';
            ground.style.alignContent = 'center';
            ground.style.gap = '14px';
            ground.style.padding = '16px';
            ground.style.pointerEvents = 'auto';
            ground.style.overflowY = 'auto';

            const souls = overview.uploaded || [];
            if (!souls.length) {
                const em = document.createElement('div');
                em.style.cssText = 'padding:24px 18px;border-radius:16px;background:rgba(14,10,28,.82);border:1px solid #d4af5a;color:#ffe9a6;font:700 20px system-ui;text-align:center';
                em.textContent = 'Điện Anh Linh đang trống — bấm "Tải Anh Hùng" để lưu giữ anh linh và nhận thưởng mỗi ngày!';
                ground.appendChild(em);
                ui.text('Text_hero_word', 'Hãy tải lên Anh Hùng 5★+ đầu tiên!');
            } else {
                souls.forEach((s, idx) => {
                    const isSel = idx === selectedUploadedIdx;
                    const card = document.createElement('div');
                    card.style.cssText = `position:relative;width:112px;height:138px;border-radius:14px;cursor:pointer;pointer-events:auto;`
                        + `background:${isSel ? 'rgba(255,212,72,.3)' : 'rgba(18,12,34,.85)'};`
                        + `border:2px solid ${isSel ? '#ffe066' : 'rgba(216,184,116,.6)'};`
                        + `display:flex;flex-direction:column;align-items:center;padding:6px 4px;box-sizing:border-box;gap:4px`;
                    card.innerHTML = `<div style="position:relative;width:80px;height:80px;border-radius:10px;overflow:hidden;background:#120d22 url('${HEAD}${s.headIcon || s.heroId}.png') center/cover no-repeat">`
                        + `</div>`
                        + `<div style="width:100%;text-align:center;color:#fff;font:700 13px system-ui;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${s.name}</div>`
                        + `<div style="font:800 12px system-ui;color:#a7f3d0">+${s.score} điểm</div>`;
                    const portrait = card.firstElementChild;
                    const stars = originalStarBadge(s.stars, { width: 70, height: 17 });
                    stars.style.left = '5px'; stars.style.bottom = '2px';
                    portrait?.appendChild(stars);
                    card.onclick = (ev) => {
                        ev.stopPropagation();
                        selectedUploadedIdx = idx;
                        loadAndRender();
                    };
                    ground.appendChild(card);
                });
                const cur = souls[selectedUploadedIdx] || souls[0];
                ui.text('Text_hero_word', `${cur.name}: "${cur.dialogue}"`);
            }
        }
        return overview;
    }

    ui.click('Button_ques', () => showToast('Điện Anh Linh: tải tướng 5★+ để tích điểm Anh Linh, nhận quà hằng ngày theo mốc TAB_HeroSoulReward (17 cấp) & mở khóa thành tựu. Có thể gọi Giáng Thế bất kỳ lúc nào (30 KC).'));
    ui.click('Button_achive', () => openAchievementsPopup(overview, loadAndRender));
    ui.click('Button_upload_1', () => openSelectUploadPopup(overview, loadAndRender));
    ui.click('Button_upload_2', () => {
        const souls = overview?.uploaded || [];
        if (!souls.length) { showToast('Chưa có anh linh nào để Giáng Thế.', true); return; }
        const cur = souls[selectedUploadedIdx] || souls[0];
        withActionLock(async () => {
            const ok = await openComicConfirmModal({
                title: 'Anh Linh Giáng Thế',
                desc: `Tốn ${cur.rebornGemCost} Kim Cương để gọi ${cur.name} (${cur.stars}★) trở về đội hình?`,
            });
            if (!ok) return;
            try {
                const res = await GameApi.rebornHeroSoul(cur.index);
                showToast(res.message || `${cur.name} đã Giáng Thế!`);
                document.dispatchEvent(new Event('classic:original-heroes-changed'));
                await refreshState();
                await loadAndRender();
            } catch (e) { showToast(e.message || 'Không thể Giáng Thế', true); }
        });
    });

    const claimGift = () => {
        if (!overview?.dailyGiftAvailable) {
            showToast(overview?.dailyGiftClaimedToday ? 'Hôm nay đã nhận Anh Linh Chi Lễ rồi.' : 'Hãy tải lên ít nhất 1 Anh Hùng trước.', true);
            return;
        }
        withActionLock(async () => {
            try {
                const res = await GameApi.claimHeroUploadDailyGift();
                const summary = (res.award || []).map(a => `${a.name} ×${fmt(a.count)}`).join(' • ');
                showToast(`${res.message}${summary ? ' (' + summary + ')' : ''}`);
                await refreshState();
                await loadAndRender();
            } catch (e) { showToast(e.message || 'Không nhận được quà ngày', true); }
        });
    };
    ui.click('Button_upload_gift', claimGift);
    ui.click('Panel_gift_effect', claimGift);

    await loadAndRender();
    return ui;
}
