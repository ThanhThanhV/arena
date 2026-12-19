// Classic — Điện Anh Linh (UIHeroUpload + UIHeroUploadSelect + UIHeroUploadAchivement CSB gốc)
// Dữ liệu canonical từ TAB_HeroSoul (39 tướng), TAB_HeroSoulReward (17 mốc), TAB_Drop (58001–58017),
// TAB_GlobleValue (10468..10472), TAB_Vip[60007] và Luật 118 (TAB_Describe[4804..4807]).
import { heroItemCell, itemCell, loadLayout, openHvbvScreen, originalStarBadge } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';
import { openComicConfirmModal, openRewardModal, openRuleModal } from '../core/confirm.js';

const HEAD = '/classic-game/res/icon/HeroHead/herohead_';
const ITEM_ICON = '/classic-game/res/icon/Item/item_';
const RACE_ICONS = { 1: 'common_33.png', 2: 'common_34.png', 3: 'common_35.png', 4: 'common_36.png', 5: 'common_37.png', 7: 'common_382.png' };
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
let cachedUploadHeroLayout = null;

// Nguyên văn APK TAB_Rule[118] / TAB_Describe[1252, 4804..4807]
const HERO_UPLOAD_RULE_SECTIONS = [
    {
        heading: 'Quy tắc',
        lines: [
            '1. Người chơi đạt đến cấp 110 mở khóa Điện Anh Linh.',
            '2. Người chơi có thể tải anh hùng 5 sao tư chất ≥16 (để lại) lên Điện Anh Linh, đồng thời nhận Búp Bê phe tương ứng. (Chú ý: Anh hùng Hỗn Loạn không thể tải lên)',
            '3. Điện Anh Linh mỗi ngày có thể sản sinh ra Quà Anh Linh lượng nhất định, tư chất Anh Linh trong Điện Anh Linh càng cao thì điểm càng cao, thưởng mỗi ngày sản sinh cũng càng hậu hĩnh.',
            '4. Nếu cần dưỡng cho anh hùng trong Điện Anh Linh, có thể chọn Búp Bê hoặc anh hùng 5 sao cùng một phe để tiến hành trở về Anh Linh.',
        ],
    },
];

function ensureBtnDot(btn, cls, visible) {
    if (!btn) return;
    let dot = btn.querySelector(`.${cls}`);
    if (!dot) {
        dot = document.createElement('span');
        dot.className = cls;
        dot.style.cssText = 'position:absolute;right:4px;top:4px;width:15px;height:15px;border-radius:50%;'
            + 'background:#ef4444;border:2px solid #fff;box-shadow:0 0 6px rgba(239,68,68,.95);pointer-events:none;z-index:12';
        btn.appendChild(dot);
    }
    dot.style.display = visible ? 'block' : 'none';
}

function makeUploadHeroPortrait(h, size = 82, selected = false) {
    const q = (h.stars || 5) >= 10 ? 6 : (h.stars || 5) >= 6 ? 5 : 4;
    if (cachedUploadHeroLayout) {
        const cell = heroItemCell(cachedUploadHeroLayout, {
            size,
            icon: `${HEAD}${h.headIcon || h.heroId}.png`,
            quality: q,
            raceTex: h.race ? (RACE_ICONS[h.race] || 'common_33.png') : '',
            level: h.level || '',
            stars: h.stars || 5,
            selected,
        });
        cell.style.position = 'relative';
        cell.style.left = '';
        cell.style.bottom = '';
        return cell;
    }
    const portrait = document.createElement('div');
    portrait.style.cssText = `position:relative;width:${size}px;height:${size}px;border-radius:10px;overflow:hidden;background:#120d22 url('${HEAD}${h.headIcon || h.heroId}.png') center/cover no-repeat`;
    if (selected) {
        portrait.innerHTML = '<span style="position:absolute;right:2px;top:2px;width:22px;height:22px;border-radius:50%;background:#22c55e;color:#fff;font:900 15px system-ui;display:flex;align-items:center;justify-content:center">✓</span>';
    }
    const stars = originalStarBadge(h.stars, { width: 70, height: 17 });
    stars.style.left = '6px';
    stars.style.bottom = '2px';
    portrait.appendChild(stars);
    return portrait;
}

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

function toRewardModalEntries(award) {
    return (award || []).map(a => ({
        icon: `${ITEM_ICON}${a.icon ?? a.itemId}.png`,
        name: a.name || `#${a.itemId}`,
        quality: a.quality ?? 3,
        count: fmtCompact(a.count ?? 1),
    }));
}

/** Popup Thành Tựu Điện Anh Linh (UIHeroUploadAchivement.csb — 17 mốc TAB_HeroSoulReward, xét theo peakScore/maxsouce) */
async function openAchievementsPopup(overview, onClaimed) {
    const ui = await openHvbvScreen('UIHeroUploadAchivement');
    ui.hide('Panel_list');
    ui.hide('Panel_item');

    const list = ui.el('ListView_journal');
    const tpl = ui.el('Panel_list');

    async function render(ov) {
        if (!list || !tpl) return;
        const peak = Math.max(ov?.peakScore || 0, ov?.totalScore || 0);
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
            if (tm) tm.textContent = `Điểm Anh Linh cao nhất đạt ${fmt(a.minScore)}`;
            const tn = q('Text_mission_num');
            if (tn) tn.textContent = `(${fmt(Math.min(peak, a.minScore))}/${fmt(a.minScore)})`;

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
                                if (r.award?.length) {
                                    await openRewardModal({ title: 'NHẬN THƯỞNG', subtitle: `Thành tựu mốc ${fmt(a.minScore)} điểm`, items: toRewardModalEntries(r.award) });
                                } else {
                                    showToast(r.message || 'Đã nhận thưởng thành tựu!');
                                }
                                await refreshState();
                                window.dispatchEvent(new Event('hvbv:refresh-hero-upload-dot'));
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
                        showToast(`Cần đạt ${fmt(a.minScore)} điểm Anh Linh (cao nhất ${fmt(peak)}).`);
                    };
                }
            }
            list.appendChild(row);
        });
    }

    await render(overview);
    return ui;
}

/** Popup Chọn Tướng Tải Lên Điện Anh Linh (UIHeroUploadSelect.csb — Luật 118 #2: 5★ tư chất >= 16, không gồm Hỗn Loạn) */
async function openSelectUploadPopup(overview, onUploaded) {
    if (!cachedUploadHeroLayout) cachedUploadHeroLayout = await loadLayout('ItemHero').catch(() => null);
    const ui = await openHvbvScreen('UIHeroUploadSelect');
    ui.hide('Panel_item_hero');
    const tipsEl = ui.text('Text_tips', 'Chọn Anh Hùng 5★ tư chất ≥16 (không gồm Hỗn Loạn) để tải lên và nhận Búp Bê phe');
    if (tipsEl) {
        const curBottom = parseFloat(tipsEl.style.bottom || '0');
        if (curBottom > 0) tipsEl.style.bottom = `${curBottom + 10}px`;
        tipsEl.style.fontSize = '15px';
        tipsEl.style.lineHeight = '1.2';
    }
    ui.text('Text_upload', 'Xác nhận tải lên');
    ui.text('Text_no_list_des', 'Chưa có Anh Hùng 5★ tư chất ≥16 khả dụng');

    let raceFilter = 0;
    const selected = new Set();
    const freeSlots = Math.max(0, (overview?.maxSlots || 2) - (overview?.uploadedCount || 0));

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
            card.appendChild(makeUploadHeroPortrait(h, 84, isSel));
            const nm = document.createElement('div');
            nm.style.cssText = 'width:100%;text-align:center;color:#fff;font:700 13px system-ui;white-space:nowrap;overflow:hidden;text-overflow:ellipsis';
            nm.textContent = h.name;
            const sc = document.createElement('div');
            sc.style.cssText = 'font:800 12px system-ui;color:#fde68a';
            sc.textContent = `+${h.score} điểm`;
            card.append(nm, sc);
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
        const chosen = (overview?.eligible || []).filter(h => selected.has(h.instanceId));
        const totalGain = chosen.reduce((s, h) => s + (h.score || 0), 0);
        const dollMap = new Map();
        chosen.forEach(h => {
            const label = h.sendBackDollName || 'Búp Bê 5★ cùng phe';
            dollMap.set(label, (dollMap.get(label) || 0) + 1);
        });
        const dollSummary = [...dollMap.entries()].map(([k, v]) => `${k} ×${v}`).join(', ');
        withActionLock(async () => {
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Điện Anh Linh',
                ribbonAccent: `${chosen.length} Anh Hùng`,
                title: `Xác nhận tải lên ${chosen.length} anh hùng (+${fmt(totalGain)} điểm)?`,
                desc: `Nhận lại: ${dollSummary} cùng 100% tài nguyên cấp/đột phá gốc đã đầu tư.`,
                confirmLabel: 'Tải Lên',
                confirmTone: 'gold',
            });
            if (!ok) return;
            try {
                const res = await GameApi.uploadHeroSouls(ids);
                ui.close();
                if (res.award?.length) {
                    await openRewardModal({ title: 'TẢI LÊN THÀNH CÔNG', subtitle: res.message || 'Đã tải lên Điện Anh Linh!', items: toRewardModalEntries(res.award) });
                } else {
                    showToast(res.message || 'Đã tải lên Điện Anh Linh!');
                }
                document.dispatchEvent(new Event('classic:original-heroes-changed'));
                window.dispatchEvent(new Event('hvbv:refresh-hero-upload-dot'));
                window.dispatchEvent(new Event('hvbv:refresh-risks-dot'));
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
    if (!cachedUploadHeroLayout) cachedUploadHeroLayout = await loadLayout('ItemHero').catch(() => null);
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
        const slotEl = ui.text('Text_upload_num', `Anh Linh: ${overview.uploadedCount}/${overview.maxSlots}`);
        if (slotEl) {
            slotEl.title = `Sức chứa ${overview.maxSlots} = Cơ bản ${overview.baseSlots ?? 2} + Cấp (+${overview.levelBonusSlots ?? 0}) + VIP${overview.vipLevel ?? 0} (+${overview.vipBonusSlots ?? 0})`;
        }

        const hasAchDot = (overview.achievements || []).some(a => a.claimable);
        ensureBtnDot(ui.el('Button_achive'), 'hu-ach-dot', hasAchDot);

        const giftBtn = ui.el('Button_upload_gift');
        const giftTxt = ui.el('Text_upload_gift');
        const giftLock = ui.el('Image_upload_gift_lock');
        ensureBtnDot(giftBtn, 'hu-gift-dot', !!overview.dailyGiftAvailable);
        if (overview.currentTierId > 0) {
            if (giftBtn) {
                giftBtn.classList.remove('hvu-hide');
                giftBtn.style.filter = overview.dailyGiftClaimedToday ? 'grayscale(.6) brightness(.85)' : '';
            }
            if (giftTxt) {
                giftTxt.classList.remove('hvu-hide');
                giftTxt.textContent = overview.dailyGiftClaimedToday
                    ? `Anh Linh Chi Lễ Lv.${overview.currentTierId} (Đã nhận)`
                    : `Anh Linh Chi Lễ Lv.${overview.currentTierId} • Nhận!`;
            }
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
                ui.text('Text_hero_word', 'Hãy tải lên Anh Hùng 5★ tư chất ≥16 đầu tiên!');
            } else {
                souls.forEach((s, idx) => {
                    const isSel = idx === selectedUploadedIdx;
                    const card = document.createElement('div');
                    card.style.cssText = `position:relative;width:112px;height:138px;border-radius:14px;cursor:pointer;pointer-events:auto;`
                        + `background:${isSel ? 'rgba(255,212,72,.3)' : 'rgba(18,12,34,.85)'};`
                        + `border:2px solid ${isSel ? '#ffe066' : 'rgba(216,184,116,.6)'};`
                        + `display:flex;flex-direction:column;align-items:center;padding:6px 4px;box-sizing:border-box;gap:4px`;
                    card.appendChild(makeUploadHeroPortrait(s, 82, false));
                    const nm = document.createElement('div');
                    nm.style.cssText = 'width:100%;text-align:center;color:#fff;font:700 13px system-ui;white-space:nowrap;overflow:hidden;text-overflow:ellipsis';
                    nm.textContent = s.name;
                    const sc = document.createElement('div');
                    sc.style.cssText = 'font:800 12px system-ui;color:#a7f3d0';
                    sc.textContent = `+${s.score} điểm`;
                    card.append(nm, sc);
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

    // Luật 118 (TAB_Rule[118] / TAB_Describe[4804..4807])
    ui.click('Button_ques', () => openRuleModal({
        title: 'Điện Anh Linh',
        sections: HERO_UPLOAD_RULE_SECTIONS,
    }));
    ui.click('Button_achive', () => openAchievementsPopup(overview, loadAndRender));
    ui.click('Button_upload_1', () => openSelectUploadPopup(overview, loadAndRender));
    ui.click('Button_upload_2', () => {
        const souls = overview?.uploaded || [];
        if (!souls.length) { showToast('Chưa có anh linh nào để Giáng Thế.', true); return; }
        const cur = souls[selectedUploadedIdx] || souls[0];
        const dollCount = Number(overview?.sameRaceDollCounts?.[cur.race] ?? overview?.sameRaceDollCounts?.[String(cur.race)] ?? 0);
        withActionLock(async () => {
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Anh Linh Giáng Thế',
                ribbonAccent: cur.name,
                title: `Gọi ${cur.name} (${cur.stars}★) trở về đội hình?`,
                desc: `Chi phí: ${fmt(cur.rebornGemCost)} Kim Cương`
                    + (cur.rebornDollName ? ` (hiện có ${fmt(dollCount)} ${cur.rebornDollName} trong túi).` : '.')
                    + ' Điểm thành tựu cao nhất vẫn được bảo lưu.',
                confirmLabel: 'Giáng Thế',
                confirmTone: 'gold',
            });
            if (!ok) return;
            try {
                const res = await GameApi.rebornHeroSoul(cur.index);
                showToast(res.message || `${cur.name} đã Giáng Thế!`);
                document.dispatchEvent(new Event('classic:original-heroes-changed'));
                window.dispatchEvent(new Event('hvbv:refresh-hero-upload-dot'));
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
                if (res.award?.length) {
                    await openRewardModal({ title: 'ANH LINH CHI LỄ', subtitle: res.message || 'Đã nhận Anh Linh Chi Lễ!', items: toRewardModalEntries(res.award) });
                } else {
                    showToast(res.message || 'Đã nhận Anh Linh Chi Lễ!');
                }
                window.dispatchEvent(new Event('hvbv:refresh-hero-upload-dot'));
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
