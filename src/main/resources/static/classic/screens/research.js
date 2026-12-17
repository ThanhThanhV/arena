// Classic — Nghiên Cứu (UIResearchChoice + UIResearch) & Xuyên Không (UIBackOff) CSB gốc
import { openHvbvScreen } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { openShopCentre } from './misc.js';
import { openFactionSummon } from './faction-summon.js';

const HEAD = '/classic-game/res/icon/HeroHead/herohead_';
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');

function makeHeroMiniCard(h, { selected = false, badge = '', onClick } = {}) {
    const card = document.createElement('div');
    card.style.cssText = `position:relative;width:112px;height:132px;flex:0 0 112px;border-radius:12px;cursor:pointer;pointer-events:auto;`
        + `background:${selected ? 'rgba(255,204,64,.28)' : 'rgba(22,16,40,.86)'};`
        + `border:2px solid ${selected ? '#ffe066' : 'rgba(216,184,116,.55)'};`
        + `display:flex;flex-direction:column;align-items:center;padding:6px 4px;box-sizing:border-box;gap:4px`;
    const head = h.selectedModelId || h.modelId || h.originalHeroId;
    card.innerHTML = `<div style="position:relative;width:82px;height:82px;border-radius:10px;overflow:hidden;border:1px solid rgba(255,230,150,.5);background:#120d22 url('${HEAD}${head}.png') center/cover no-repeat">`
        + `<span style="position:absolute;left:3px;top:2px;padding:1px 5px;border-radius:6px;background:rgba(0,0,0,.78);color:#ffe873;font:800 13px system-ui">${h.stars}★</span>`
        + `<span style="position:absolute;right:3px;bottom:2px;padding:1px 5px;border-radius:6px;background:rgba(0,0,0,.78);color:#fff;font:700 13px system-ui">Lv.${h.level}</span>`
        + `${selected ? '<span style="position:absolute;right:2px;top:2px;width:22px;height:22px;border-radius:50%;background:#22c55e;color:#fff;font:900 15px system-ui;display:flex;align-items:center;justify-content:center">✓</span>' : ''}`
        + `</div>`
        + `<div style="width:100%;text-align:center;color:#fff;font:700 13px system-ui;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${h.name || `#${h.originalHeroId}`}</div>`
        + `${badge ? `<div style="font:700 11px system-ui;color:#a7f3d0">${badge}</div>` : ''}`;
    if (onClick) card.onclick = (ev) => { ev.stopPropagation(); onClick(h); };
    return card;
}

async function fetchOwnedWithCatalog() {
    const [col, form] = await Promise.all([
        GameApi.getOriginalHeroCollection(),
        GameApi.getOriginalHeroFormation().catch(() => ({ slots: [] })),
    ]);
    const deployed = new Set((form?.slots || []).map(s => s.originalHeroInstanceId).filter(Boolean));
    // OriginalHeroCollectionService.CollectionDto:
    // heroes[] = { originalHeroId, source, owned, instances[] }.
    const entries = col?.heroes || [];
    const catById = new Map(entries.map(entry => [Number(entry.originalHeroId), entry.source || {}]));
    const owned = entries.flatMap(entry => {
        const originalHeroId = Number(entry.originalHeroId);
        const meta = catById.get(originalHeroId) || {};
        return (entry.instances || []).map(inst => ({
            ...inst,
            originalHeroId,
            locked: !!inst.locked,
            breakthrough: Number(inst.breakthroughLevel ?? inst.breakthrough ?? 0),
            name: meta.originalName || meta.name || `Anh Hùng #${originalHeroId}`,
            race: Number(meta.race || 1),
            modelId: inst.selectedModelId || meta.modelId || String(originalHeroId),
            deployed: deployed.has(inst.instanceId),
        }));
    });
    return { owned, deployed };
}

/** Hub Nghiên Cứu (UIResearchChoice.csb — 5 lối vào gốc) */
export async function openResearchChoice() {
    const ui = await openHvbvScreen('UIResearchChoice', { touchClose: false });
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));

    const labels = [
        ['Button_awake', 'Thức Tỉnh Tướng', () => { ui.close(); openResearch(1); }],
        ['Button_sendback', 'Điều Trả Hàng Loạt', () => { ui.close(); openResearch(2); }],
        ['Button_return', 'Tái Sinh Tướng', () => { ui.close(); openBackOff(1); }],
        ['Button_conver', 'Chuyển Đổi Hệ', () => { ui.close(); openFactionSummon(); }],
        ['Button_time_return', 'Xuyên Không Hoàn Nguyên', () => { ui.close(); openBackOff(1); }],
    ];
    labels.forEach(([btnName, title, fn]) => {
        const b = ui.el(btnName);
        if (!b) return;
        b.title = title;
        ui.click(b, fn);
    });
    return ui;
}

/** Màn Nghiên Cứu gốc (UIResearch.csb — Tab 1: Thức Tỉnh nhanh · Tab 2: Điều Trả hàng loạt) */
export async function openResearch(initialTab = 1) {
    const ui = await openHvbvScreen('UIResearch', { touchClose: false });
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));
    ['Panel_hero_item', 'Panel_hero_back'].forEach(n => ui.hide(n));
    // Dọn toàn bộ chuỗi mẫu tiếng Trung trong các ô phôi/tên tướng trước khi nạp dữ liệu
    ui.root.querySelectorAll('.hvu-text').forEach(el => {
        if (!el.children.length && /[\u4e00-\u9fff]|%s/.test(el.textContent || '')) el.textContent = '';
    });

    ui.text('Text_awake', 'Thức Tỉnh');
    ui.text('Text_sendback', 'Điều Trả');
    ui.text('Text_compose', 'Thức Tỉnh');
    ui.text('Text_des_2', 'Anh Hùng có thể Thức Tỉnh');
    ui.text('Text_put', 'Chọn nhanh');
    ui.text('Text_send', 'Điều Trả');
    ui.text('Text_fastput', 'Trả 5★ dư');
    ui.text('Text_shop', 'Tiệm Anh Hùng');
    ui.text('Text_jump', 'Bỏ hoạt ảnh');

    let tab = initialTab === 2 ? 2 : 1;
    let raceFilter = 0; // 0 = tất cả
    let owned = [];
    let selectedAwakenId = null;
    let awakenPreview = null;
    const selectedSendIds = new Set();

    function updateCurrencies() {
        const p = state.data?.profile || {};
        ui.text('Text_coins_num_1', fmtCompact(p.heroExp || 0));
        ui.text('Text_coins_num_2', fmtCompact(p.soulCoins || 0));
        ui.text('Text_coins_num_3', fmtCompact(p.breakthroughStones || 0));
    }

    async function reload() {
        const data = await fetchOwnedWithCatalog();
        owned = data.owned;
        // Bỏ chọn các ID không còn tồn tại
        const existing = new Set(owned.map(h => h.instanceId));
        [...selectedSendIds].forEach(id => { if (!existing.has(id)) selectedSendIds.delete(id); });
        if (!selectedAwakenId || !existing.has(selectedAwakenId)) {
            selectedAwakenId = owned[0]?.instanceId ?? null;
        }
        updateCurrencies();
        await renderCurrentTab();
    }

    async function renderAwakenTab() {
        const list = ui.el('ListView_hero_star');
        if (!list) return;
        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'row';
        list.style.flexWrap = 'wrap';
        list.style.gap = '10px';
        list.style.padding = '8px';
        list.style.overflowY = 'auto';

        const filtered = owned.filter(h => !raceFilter || h.race === raceFilter);
        filtered.forEach(h => {
            list.appendChild(makeHeroMiniCard(h, {
                selected: h.instanceId === selectedAwakenId,
                badge: h.deployed ? 'Đang ra trận' : '',
                onClick: async () => {
                    selectedAwakenId = h.instanceId;
                    await renderAwakenTab();
                },
            }));
        });

        const cur = owned.find(h => h.instanceId === selectedAwakenId);
        if (!cur) {
            ui.all('Text_heroname').forEach(el => { el.textContent = ''; });
            ui.text('Text_heroname', 'Chưa có Anh Hùng');
            [1, 2, 3].forEach(i => ui.hide(`Panel_hero_material_${i}`));
            return;
        }
        const titleName = ui.root.querySelector('[data-n="Image_title"] [data-n="Text_heroname"]');
        if (titleName) titleName.textContent = cur.name;
        const head = cur.selectedModelId || cur.modelId || cur.originalHeroId;
        const heroShow = ui.el('Panel_hero_show');
        if (heroShow) {
            heroShow.innerHTML = '';
            const ped = document.createElement('div');
            ped.style.cssText = `position:absolute;left:50%;top:50%;transform:translate(-50%,-50%);width:172px;height:172px;border-radius:20px;`
                + `border:3px solid #ffe066;box-shadow:0 8px 24px rgba(0,0,0,.65),0 0 18px rgba(255,215,96,.45);`
                + `background:#120d22 url('${HEAD}${head}.png') center/cover no-repeat`;
            heroShow.appendChild(ped);
        }
        const mainPanel = ui.el('Panel_hero_main');
        if (mainPanel) {
            const mn = mainPanel.querySelector('[data-n="Text_heroname"]');
            if (mn) { mn.textContent = cur.name; mn.style.fontSize = '15px'; }
            let av = mainPanel.querySelector('.cl-res-main-av');
            if (!av) {
                av = document.createElement('div');
                av.className = 'cl-res-main-av';
                av.style.cssText = 'position:absolute;left:50%;top:12px;transform:translateX(-50%);width:86px;height:86px;border-radius:12px;border:2px solid #ffe066;box-shadow:0 4px 12px rgba(0,0,0,.55)';
                mainPanel.appendChild(av);
            }
            av.style.background = `#120d22 url('${HEAD}${head}.png') center/cover no-repeat`;
        }
        ui.text('Text_star_lv', String(cur.stars));
        ui.text('Text_hero_lv', `Cấp: ${cur.level}`);

        try {
            awakenPreview = await GameApi.getOriginalAwakenPreview(cur.instanceId);
            const prog = await GameApi.getOriginalHeroInstanceProgression(cur.instanceId).catch(() => null);
            const st = prog?.computedStats;
            if (st) {
                ui.text('Text_cul_attacknumber', fmtCompact(st.atk ?? st.attack ?? 0));
                ui.text('Text_lifenumber', fmtCompact(st.hp ?? st.maxHp ?? 0));
                ui.text('Text_defensenumber', fmtCompact(st.def ?? st.defense ?? 0));
                ui.text('Text_speednumber', fmtCompact(st.spd ?? st.speed ?? 0));
            }
            const reqs = awakenPreview?.requirements || [];
            [1, 2, 3].forEach((slotIdx, i) => {
                const mp = ui.el(`Panel_hero_material_${slotIdx}`);
                if (!mp) return;
                const req = reqs[i];
                mp.classList.toggle('hvu-hide', !req);
                const mn = mp.querySelector('[data-n="Text_heroname"]');
                if (mn) {
                    const lbl = req ? (String(req.label || '').includes('★') ? req.label : `${req.label} (${req.requiredStars}★)`) : '';
                    mn.textContent = req ? `${req.count}× ${lbl}` : '';
                    mn.style.fontSize = '13px';
                    mn.style.display = 'block';
                    mn.style.width = '120px';
                    mn.style.whiteSpace = 'nowrap';
                    mn.style.overflow = 'hidden';
                    mn.style.textOverflow = 'ellipsis';
                    mn.style.textAlign = 'center';
                }
            });
            const reqText = awakenPreview?.canAwakenFurther
                ? `Lên ${awakenPreview.nextStars}★: ${reqs.map(r => `${r.count}× ${String(r.label || '').includes('★') ? r.label : `${r.label} (${r.requiredStars}★)`}`).join(' + ')}`
                : 'Đã đạt mốc Thức Tỉnh tối đa (13★)';
            const des2 = ui.el('Text_des_2');
            if (des2) {
                des2.textContent = reqText;
                des2.style.display = 'block';
                des2.style.width = '480px';
                des2.style.maxWidth = '480px';
                des2.style.whiteSpace = 'nowrap';
                des2.style.overflow = 'hidden';
                des2.style.textOverflow = 'ellipsis';
            }
        } catch (e) {
            awakenPreview = null;
            [1, 2, 3].forEach(i => ui.hide(`Panel_hero_material_${i}`));
            ui.text('Text_des_2', e.message || 'Không tải được thông tin Thức Tỉnh');
        }
    }

    function renderSendBackTab() {
        const list = ui.el('ListView_back_hero');
        if (!list) return;
        const candidates = owned.filter(h => !h.locked && !h.deployed && (!raceFilter || h.race === raceFilter));
        ui.text('Text_send_hero', `Có thể điều trả: ${candidates.length}`);
        ui.text('Text_hero_num_now', `Đã chọn: ${selectedSendIds.size}/20`);

        list.innerHTML = '';
        list.style.display = 'flex';
        list.style.flexDirection = 'row';
        list.style.flexWrap = 'wrap';
        list.style.gap = '10px';
        list.style.padding = '10px';
        list.style.overflowY = 'auto';

        if (!candidates.length) {
            const em = document.createElement('div');
            em.style.cssText = 'width:100%;padding:48px 16px;text-align:center;color:#ffe9a6;font:700 20px system-ui';
            em.textContent = 'Không có tướng dự bị nào để Điều Trả (tướng đang ra trận được bảo vệ).';
            list.appendChild(em);
            return;
        }
        candidates.forEach(h => {
            list.appendChild(makeHeroMiniCard(h, {
                selected: selectedSendIds.has(h.instanceId),
                onClick: () => {
                    if (selectedSendIds.has(h.instanceId)) selectedSendIds.delete(h.instanceId);
                    else if (selectedSendIds.size < 20) selectedSendIds.add(h.instanceId);
                    else showToast('Mỗi lần chọn tối đa 20 tướng.', true);
                    renderSendBackTab();
                },
            }));
        });
    }

    async function renderCurrentTab() {
        ui.show('Panel_compose', tab === 1);
        ui.show('Panel_sendback', tab === 2);
        const b1 = ui.el('Button_awake');
        const b2 = ui.el('Button_sendback');
        if (b1) b1.style.filter = tab === 1 ? 'brightness(1.22)' : 'brightness(.82)';
        if (b2) b2.style.filter = tab === 2 ? 'brightness(1.22)' : 'brightness(.82)';
        if (tab === 1) await renderAwakenTab();
        else renderSendBackTab();
    }

    ui.click('Button_awake', () => { tab = 1; renderCurrentTab(); });
    ui.click('Button_sendback', () => { tab = 2; renderCurrentTab(); });
    ui.click('Button_shop', () => { ui.close(); openShopCentre(); });
    ui.click('Button_question', () => showToast('Điều Trả hoàn 100% Vàng, EXP, Đá Tiến Bậc đã đầu tư và tặng thêm Xu Linh Hồn để mua đồ tại Tiệm Anh Hùng.'));
    ui.click('Button_tips', () => showToast('Chọn tướng ở danh sách bên dưới rồi bấm Thức Tỉnh để tự ghép phôi phù hợp.'));

    // Lọc hệ Button_type_1..7 chuẩn CSB: 1=Khoa Học, 2=Ma Pháp, 3=Chiến Đấu, 4=Thần Minh (common_36), 5=Ác Ma (common_37), 6=Tất cả (common_32), 7=Hỗn Loạn
    const researchRaceMap = { 1: 1, 2: 2, 3: 3, 4: 4, 5: 5, 6: 0, 7: 7 };
    for (let i = 1; i <= 7; i++) {
        const b = ui.el(`Button_type_${i}`);
        if (b) {
            ui.click(b, () => {
                raceFilter = researchRaceMap[i] ?? 0;
                renderCurrentTab();
            });
        }
    }

    ui.click('Button_compose', () => {
        if (!selectedAwakenId || !awakenPreview?.canAwakenFurther) {
            showToast('Tướng này chưa thể Thức Tỉnh thêm.', true);
            return;
        }
        withActionLock(async () => {
            try {
                const res = await GameApi.awakenOriginalHero(selectedAwakenId, null);
                showToast(res.message || 'Thức Tỉnh thành công!');
                document.dispatchEvent(new Event('classic:original-heroes-changed'));
                await refreshState();
                await reload();
            } catch (e) {
                showToast(e.message || 'Chưa đủ phôi để Thức Tỉnh (hãy mở chi tiết tướng để chọn phôi thủ công).', true);
            }
        });
    });

    ui.click('Button_put', () => {
        selectedSendIds.clear();
        const eligible = owned.filter(h => !h.locked && !h.deployed && h.level <= 1 && h.stars <= 5);
        const limit = Math.min(20, Math.max(0, owned.length - 1), eligible.length);
        for (let i = 0; i < limit; i++) selectedSendIds.add(eligible[i].instanceId);
        if (!selectedSendIds.size) showToast('Không có tướng dự bị cấp 1 (≤5★) để chọn nhanh.');
        renderSendBackTab();
    });

    ui.click('Button_lookfor', async () => {
        const ids = [...selectedSendIds];
        if (!ids.length) { showToast('Hãy chọn tướng cần Điều Trả trước.'); return; }
        try {
            const p = await GameApi.previewBatchDismantleOriginalHeroes(ids);
            const r = p.refund || {};
            showToast(`Dự kiến hoàn: +${fmtCompact(r.soulCoinsRefunded)} Xu Linh Hồn • +${fmtCompact(r.goldRefunded)} Vàng • +${fmtCompact(r.heroExpRefunded)} EXP • +${fmtCompact(r.breakthroughStonesRefunded)} Đá Tiến Bậc`);
        } catch (e) { showToast(e.message || 'Không xem trước được', true); }
    });

    async function doBatchSend(ids) {
        if (!ids.length) { showToast('Hãy chọn ít nhất 1 tướng để Điều Trả.', true); return; }
        const ok = await openComicConfirmModal({
            title: 'Điều Trả Hàng Loạt',
            desc: `Xác nhận Điều Trả ${ids.length} tướng đã chọn? Toàn bộ Vàng, EXP, Đá Tiến Bậc đầu tư sẽ được hoàn trả 100% kèm Xu Linh Hồn.`,
        });
        if (!ok) return;
        withActionLock(async () => {
            try {
                const res = await GameApi.batchDismantleOriginalHeroes(ids);
                selectedSendIds.clear();
                showToast(res.message || `Đã điều trả ${ids.length} tướng!`);
                document.dispatchEvent(new Event('classic:original-heroes-changed'));
                await refreshState();
                await reload();
            } catch (e) {
                showToast(e.message || 'Không thể Điều Trả', true);
            }
        });
    }

    ui.click('Button_send', () => doBatchSend([...selectedSendIds]));
    ui.click('Button_fastput', () => {
        const ids = owned.filter(h => !h.locked && !h.deployed && h.level <= 1 && h.stars <= 5)
            .slice(0, Math.min(20, Math.max(0, owned.length - 1)))
            .map(h => h.instanceId);
        doBatchSend(ids);
    });

    await reload();
    return ui;
}

/** Màn Xuyên Không (UIBackOff.csb — Tái Sinh hoàn 100% tài nguyên & Chuyển Đổi) */
export async function openBackOff() {
    const ui = await openHvbvScreen('UIBackOff', { touchClose: false });
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));

    ui.show('Panel_hero_return', true);
    ui.show('Panel_cont_conver', false);
    ui.show('Panel_space_time_return', false);

    ui.root.querySelectorAll('.hvu-text').forEach(el => {
        if (!el.children.length && /[\u4e00-\u9fff]|456789/.test(el.textContent || '')) el.textContent = '';
    });
    ui.text('Text_hero_return', 'Tái Sinh');
    ui.text('Text_cont_conver', 'Đổi Hệ');
    ui.text('Text_space_time_return', 'Xuyên Không');
    ui.text('Text_noumenon', 'Bản Thể');
    ui.text('Text_random', 'Mảnh Ngẫu Nhiên');
    ui.text('Text_num', fmtCompact(state.data?.profile?.gems || 0));
    ui.text('Text_tip', 'Tái Sinh đưa Anh Hùng về Cấp 1 (Bậc 0) và hoàn trả 100% Vàng, EXP, Đá Tiến Bậc đã đầu tư.');
    ui.text('Text_preview', 'Chọn Anh Hùng cần Tái Sinh');
    ui.text('Text_choice', 'Tướng đã nâng cấp');
    ui.text('Text_back_des', 'Tái Sinh');
    ui.text('Text_1_free', 'Miễn phí');
    ui.text('Text_fuli', 'Phúc Lợi Xuyên Không');
    ui.text('Text_once', 'Hoàn trả 100%');

    // Khung danh sách tướng có thể Tái Sinh ngay trong UIBackOff
    let host = ui.root.querySelector('.cl-backoff-list');
    if (!host) {
        host = document.createElement('div');
        host.className = 'hvu cl-backoff-list';
        host.style.cssText = 'left:48px;bottom:230px;width:624px;height:390px;display:flex;flex-wrap:wrap;gap:12px;'
            + 'padding:14px;overflow-y:auto;pointer-events:auto;background:rgba(16,12,30,.82);'
            + 'border:2px solid #d4af5a;border-radius:16px;box-sizing:border-box;z-index:8;align-content:flex-start';
        ui.root.appendChild(host);
    }

    let selectedId = null;
    let owned = [];

    async function render() {
        const data = await fetchOwnedWithCatalog();
        owned = data.owned.filter(h => h.level > 1 || h.breakthrough > 0);
        if (!owned.some(h => h.instanceId === selectedId)) selectedId = owned[0]?.instanceId ?? null;
        host.innerHTML = '';
        if (!owned.length) {
            const em = document.createElement('div');
            em.style.cssText = 'width:100%;padding:48px 16px;text-align:center;color:#ffe9a6;font:700 20px system-ui';
            em.textContent = 'Chưa có tướng nào trên Cấp 1 để Tái Sinh.';
            host.appendChild(em);
            ui.text('Text_choice', 'Chưa chọn tướng');
            return;
        }
        owned.forEach(h => {
            host.appendChild(makeHeroMiniCard(h, {
                selected: h.instanceId === selectedId,
                badge: `Bậc ${h.breakthrough || 0}`,
                onClick: () => { selectedId = h.instanceId; render(); },
            }));
        });
        const cur = owned.find(h => h.instanceId === selectedId);
        if (cur) ui.text('Text_choice', `${cur.name} (Lv.${cur.level}, ${cur.stars}★)`);
    }

    ui.click('Button_cost', () => {
        const cur = owned.find(h => h.instanceId === selectedId);
        if (!cur) { showToast('Hãy chọn 1 tướng đã nâng cấp để Tái Sinh.', true); return; }
        withActionLock(async () => {
            const ok = await openComicConfirmModal({
                title: 'Xác nhận Tái Sinh',
                desc: `Tái Sinh ${cur.name} (Lv.${cur.level}) về Cấp 1 và hoàn trả 100% Vàng, EXP, Đá Tiến Bậc?`,
            });
            if (!ok) return;
            try {
                const res = await GameApi.resetOriginalHero(cur.instanceId);
                showToast(res.message || `Đã tái sinh ${cur.name}!`);
                document.dispatchEvent(new Event('classic:original-heroes-changed'));
                await refreshState();
                await render();
            } catch (e) {
                showToast(e.message || 'Không thể Tái Sinh', true);
            }
        });
    });

    ui.click('Button_details', () => showToast('Tái Sinh hoàn 100% Vàng, EXP, Đá Tiến Bậc và tháo toàn bộ trang bị về túi.'));

    await render();
    return ui;
}
