// Module app/hvbv-talent-ui.js — Giao diện Thiên Phú theo bản gốc HVBV (dùng gói UI cục bộ).
// Ô Thiên Phú kiểu Panel_gift (UIMyHero), Lĩnh hội Thiên Phú (UIMyHeroGift), Tăng cấp kỹ năng (UIMyHeroSkillUp).
// Chỉ dùng khi hasHvbvUi() = true; ngược lại upgrade-modals.js giữ giao diện cũ.

import { GameApi } from '../core/api.js';
import { renderItemIcon, renderTalentIcon } from '../engine/icons.js';
import { hasHvbvUi, itemCell, mountItem, openHvbvScreen, qualityFrame, uiTex } from '../engine/csb-ui.js';
import { escapeHtml, findHero, fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openComicConfirmModal, showRewardPopup } from '../core/confirm.js';

export { hasHvbvUi };

const ROMAN = ['', 'I', 'II', 'III', 'IV'];
// Khung phẩm theo cấp — khớp màu icon kỹ năng gốc: I lục, II tím, III cam, IV đỏ
const TALENT_QUALITY = [0, 1, 3, 4, 5];

export function talentQuality(grade) {
    return TALENT_QUALITY[Math.max(1, Math.min(4, Number(grade || 1)))];
}

function srcOf(html) {
    const m = /src="([^"]+)"/.exec(html || '');
    return m ? m[1] : null;
}

/** URL icon kỹ năng Thiên Phú gốc theo cấp (null nếu gói không có). */
export function talentSkillIconUrl(code, grade) {
    return srcOf(renderTalentIcon(code, grade, 88, 'skill'));
}

function chipCell(code, grade, count) {
    return itemCell({ iconHtml: renderTalentIcon(code, grade, 100), quality: talentQuality(grade), count });
}

// ------------------------------------------------------------------ ô Thiên Phú trên màn tướng
const SLOT_CSS = `
.hvb-gift-wrap{display:flex;flex-direction:column;align-items:center;gap:3px}
.hvb-gift{position:relative;width:60px;height:60px;padding:0;border:0;background:center/100% 100% no-repeat;cursor:pointer;overflow:visible;box-shadow:none}
.hv-talent-sq.hvb-gift,.hv-talent-sq.hvb-gift.empty,.hv-talent-sq.hvb-gift.locked,.hv-talent-sq.hvb-gift.equipped{border:0;box-shadow:none;background-color:transparent;border-radius:0}
.hvb-gift:hover{filter:brightness(1.08)}
.hvb-gift-ic{position:absolute;left:2.5px;top:2.5px;right:2.5px;bottom:2.5px;background:center/100% 100% no-repeat}
.hvb-gift-lv{position:absolute;left:3px;top:0;font:16px/1 'HVBV-UTM',sans-serif;color:#fff;
  text-shadow:-1.5px 0 #000,1.5px 0 #000,0 -1.5px #000,0 1.5px #000,-1px -1px #000,1px 1px #000;z-index:2}
.hvb-gift-mask{position:absolute;inset:0;background:center/100% 100% no-repeat;display:grid;place-items:center}
.hvb-gift-mask i{width:23px;height:22px;background:center/100% 100% no-repeat}
.hvb-gift-add{position:absolute;inset:6px;background:center/100% 100% no-repeat}
.hvb-gift-dot{position:absolute;top:-3px;right:-3px;width:11px;height:11px;border-radius:50%;background:#ef4444;border:1.5px solid #fff;z-index:3}
.hvb-gift-plate{min-width:62px;height:19px;padding:0 6px;display:flex;align-items:center;justify-content:center;background:center/100% 100% no-repeat;
  font:12px/1 'HVBV-UTM',sans-serif;color:#fff;white-space:nowrap;text-shadow:0 1px 1px #000}
`;
let slotCssDone = false;
function ensureSlotCss() {
    if (slotCssDone) return;
    const st = document.createElement('style');
    st.textContent = SLOT_CSS;
    document.head.appendChild(st);
    slotCssDone = true;
}

/**
 * HTML 1 ô Thiên Phú kiểu gốc. Giữ class/data-* cũ (btn-pick-talent / btn-open-eq-talent / locked) để hero-modal gắn sự kiện như trước.
 */
export function hvbvTalentSlotHtml(slot) {
    if (!slot) return '';
    ensureSlotCss();
    const plate = `background-image:url('${uiTex('common_320.png')}')`;
    if (!slot.unlocked) {
        return `
            <div class="hv-talent-sq-wrap hvb-gift-wrap">
                <button type="button" class="hv-talent-sq hvb-gift locked" data-slot="${slot.slotIndex}" data-reqstars="${slot.requiredStars}"
                    style="background-image:url('${qualityFrame(0)}')" title="${escapeHtml(slot.slotLabel)} — Mở khóa ở ${slot.requiredStars}★">
                    <span class="hvb-gift-mask" style="background-image:url('${uiTex('common_38.png')}')"><i style="background-image:url('${uiTex('common_194.png')}')"></i></span>
                </button>
                <span class="hvb-gift-plate" style="${plate}">${slot.requiredStars} sao mở khóa</span>
            </div>`;
    }
    if (!slot.equipped) {
        return `
            <div class="hv-talent-sq-wrap hvb-gift-wrap">
                <button type="button" class="hv-talent-sq hvb-gift empty btn-pick-talent" data-slot="${slot.slotIndex}"
                    style="background-image:url('${qualityFrame(0)}')" title="${escapeHtml(slot.slotLabel)} — Lĩnh hội Thiên Phú">
                    <span class="hvb-gift-add" style="background-image:url('${uiTex('common_5.png')}')"></span>
                </button>
                <span class="hvb-gift-plate" style="${plate}">Lĩnh hội</span>
            </div>`;
    }
    const ic = talentSkillIconUrl(slot.talentCode, slot.grade);
    return `
        <div class="hv-talent-sq-wrap hvb-gift-wrap">
            <button type="button" class="hv-talent-sq hvb-gift equipped btn-open-eq-talent" data-slot="${slot.slotIndex}"
                style="background-image:url('${qualityFrame(talentQuality(slot.grade))}')"
                title="${escapeHtml(slot.name)} ${ROMAN[slot.grade] || ''}: ${escapeHtml(slot.description)}">
                <span class="hvb-gift-ic" style="${ic ? `background-image:url('${ic}')` : ''}">${ic ? '' : renderTalentIcon(slot.talentCode, slot.grade, 55, 'skill')}</span>
                <span class="hvb-gift-lv">${slot.grade}</span>
                ${slot.canMerge ? '<span class="hvb-gift-dot" title="Đủ phôi để thăng cấp!"></span>' : ''}
            </button>
            <span class="hvb-gift-plate" style="${plate}">${escapeHtml(slot.name)}</span>
        </div>`;
}

// ------------------------------------------------------------------ Lĩnh hội Thiên Phú (UIMyHeroGift)
/** Bản gốc: liệt kê mọi Thiên Phú Cấp I; có sẵn trong túi xếp đầu. Ở đây "Lĩnh hội" = gắn vật phẩm Thiên Phú từ túi vào ô. */
export async function openHvbvLearnTalent(hero, slotIndex) {
    const ui = await openHvbvScreen('UIMyHeroGift');
    const latestHero = () => findHero(hero.id) || hero;
    let currCode = null;

    ui.text('Text_learn', 'Lĩnh Hội');
    const costLbl = ui.text('Text_cost', 'Tiêu hao:');
    if (costLbl) { costLbl.style.whiteSpace = 'nowrap'; costLbl.style.justifyContent = 'flex-start'; costLbl.style.fontSize = '20px'; costLbl.style.left = '22px'; }
    ui.hide('Image_type_skill');

    const bagByCode = () => {
        const m = new Map();
        (state.data?.talentItems || []).filter(t => !t.equippedHeroId && !t.equippedOriginalHeroInstanceId).forEach(t => {
            const cur = m.get(t.talentCode);
            if (!cur) m.set(t.talentCode, { best: t, count: 1, byGrade: { [t.grade]: 1 } });
            else {
                cur.count += 1;
                cur.byGrade[t.grade] = (cur.byGrade[t.grade] || 0) + 1;
                if (t.grade > cur.best.grade) cur.best = t;
            }
        });
        return m;
    };

    const draw = () => {
        const h = latestHero();
        const slots = h.talents || [];
        const usedElsewhere = new Set(slots.filter(s => s.equipped && s.slotIndex !== slotIndex).map(s => s.talentCode));
        const bag = bagByCode();
        const catalog = (state.data?.talentCatalog || []).map(t => {
            const own = bag.get(t.code);
            const sort = usedElsewhere.has(t.code) ? 0 : (own ? 10 : 1);
            return { t, own, sort };
        }).sort((a, b) => b.sort - a.sort);
        if (!currCode || !catalog.some(x => x.t.code === currCode)) currCode = catalog[0]?.t.code || null;

        // danh sách (ListView_1, 4 cột) — nhân bản Panel_skill
        const list = ui.el('ListView_1');
        list.innerHTML = '';
        catalog.forEach(({ t, own, sort }) => {
            const cell = ui.clone('Panel_skill');
            const g = own ? own.best.grade : 1;
            cell.img('Image_bg', qualityFrame(own ? talentQuality(g) : 0));
            const ic = talentSkillIconUrl(t.code, g);
            if (ic) cell.img('Image_skill', ic);
            cell.text('Text_item_name', t.name);
            const tag = cell.el('Image_special_lv');
            if (sort === 10) cell.img(tag, uiTex('common_135.png'));
            else if (sort === 0) cell.img(tag, uiTex('common_184.png'));
            else cell.hide(tag);
            cell.hide('Image_type_skill');
            if (t.code === currCode) cell.root.style.filter = 'drop-shadow(0 0 6px #fde047) drop-shadow(0 0 3px #fde047)';
            if (!own) cell.el('Image_skill').style.filter = 'grayscale(0.85) brightness(0.8)';
            cell.root.style.cursor = 'pointer';
            cell.root.onclick = () => { currCode = t.code; draw(); };
            list.appendChild(cell.root);
        });

        // Thiên Phú đang chọn
        const sel = catalog.find(x => x.t.code === currCode);
        if (!sel) return;
        const g = sel.own ? sel.own.best.grade : 1;
        ui.img('Image_skill_bg', qualityFrame(talentQuality(g)));
        const selIc = talentSkillIconUrl(sel.t.code, g);
        if (selIc) ui.img('Image_skill', selIc);
        ui.text('Text_skill_name_select', `${sel.t.name} ${ROMAN[g]}`);
        ui.text('Text_describe', (sel.t.gradeDescriptions || [])[g - 1] || sel.t.summary || '');

        // Tiêu hao: 1 vật phẩm Thiên Phú cùng loại trong túi (có/cần)
        const costList = ui.el('ListView_item');
        costList.innerHTML = '';
        const shard = ui.clone('Panel_shards');
        const have = sel.own ? (sel.own.byGrade[g] || 0) : 0;
        mountItem(shard.el('Panel_item'), chipCell(sel.t.code, g, `${have}/1`));
        shard.text('Text_item_name', `${sel.t.name} ${ROMAN[g]}`);
        costList.appendChild(shard.root);

        const canLearn = Boolean(sel.own) && !usedElsewhere.has(sel.t.code);
        ui.enable('Button_learn', canLearn);
        ui.click('Button_learn', () => {
            if (usedElsewhere.has(sel.t.code)) { showToast(`Tướng đã lĩnh hội [${sel.t.name}] ở ô khác!`, true); return; }
            if (!sel.own) { showToast(`Chưa có vật phẩm [${sel.t.name}] trong túi — đổi ở Tiệm Thiên Phú.`, true); return; }
            withActionLock(async () => {
                try {
                    await GameApi.equipOriginalTalent(h.id, slotIndex, sel.own.best.id);
                    ui.close();
                    showToast(`Lĩnh hội [${sel.t.name} ${ROMAN[g]}] cho ${h.name}!`);
                    await refreshState();
                } catch (e) { showToast(e.message, true); }
            });
        });
    };
    // Button_learn mặc định nằm trên đường viền; bật/tắt bằng lớp hvu-disabled
    ui.enable('Button_learn', true);
    draw();
    return ui;
}

// ------------------------------------------------------------------ Tăng cấp kỹ năng (UIMyHeroSkillUp)
export async function openHvbvTalentSkillUp(hero, slot, helpers = {}) {
    const ui = await openHvbvScreen('UIMyHeroSkillUp');
    ui.text('Text_cost_0', 'Kỹ năng thăng cấp');
    ui.text('Text_cost', 'Tiêu hao thăng cấp');
    ui.text('Text_close', 'Quên Kỹ Năng');
    ui.text('Text_sure', 'Thăng Cấp');
    ui.text('Text_skill_full', 'Đã đạt cấp tối đa');
    ui.text('Text_no_item', 'Không');
    ui.hide('Text_no_item');
    const sureBtn = ui.el('Button_Sure');
    const closeBtn = ui.el('Button_Close');
    const closeBtnLeft = closeBtn.style.left;

    const fillSkill = (panelName, code, grade, name, desc) => {
        const p = ui.el(panelName);
        const w = { img: (n, url) => { const e = p.querySelector(`[data-n="${n}"]`); if (e) e.style.backgroundImage = `url('${url}')`; },
            text: (n, v) => { const e = p.querySelector(`[data-n="${n}"]`); if (e) e.textContent = v; } };
        w.img('Image_skill_bg', qualityFrame(talentQuality(grade)));
        const ic = talentSkillIconUrl(code, grade);
        if (ic) w.img('Image_skill', ic);
        w.text('Text_skill_name_select', `${name} ${ROMAN[grade] || ''}`);
        w.text('Text_describe', desc || '');
    };

    const draw = () => {
        const h = findHero(hero.id) || hero;
        const s = (h.talents || []).find(x => x.slotIndex === slot.slotIndex);
        if (!s || !s.equipped) { ui.close(); return; }
        const p = state.data?.profile || { gold: 0 };
        const isMax = s.grade >= s.maxGrade;
        fillSkill('Panel_now_skill', s.talentCode, s.grade, s.name, s.description);

        const cost = ui.el('ListView_cost');
        cost.innerHTML = '';
        if (isMax) {
            ui.hide('Panel_next_skill');
            ui.show('Panel_full_skill');
            ui.hide(cost);
            ui.show('Text_no_item');
            ui.hide(sureBtn);
            closeBtn.style.left = `${parseFloat(closeBtnLeft) + 180}px`;
        } else {
            ui.show('Panel_next_skill');
            ui.hide('Panel_full_skill');
            ui.show(cost);
            ui.hide('Text_no_item');
            ui.show(sureBtn);
            closeBtn.style.left = closeBtnLeft;
            fillSkill('Panel_next_skill', s.talentCode, s.grade + 1, s.name, s.nextGradeDescription);

            const haveCopies = s.availableMergeCopies || 0;
            const needCopies = s.requiredMergeCopies || 2;
            const goldCost = s.mergeGoldCost || 0;
            const rows = [
                { cell: chipCell(s.talentCode, s.grade), name: `${s.name} ${ROMAN[s.grade]}`, num: `${haveCopies}/${needCopies}`, ok: haveCopies >= needCopies },
                { cell: itemCell({ iconHtml: renderItemIcon('GOLD_POUCH', 100), quality: 4 }), name: 'Vàng', num: `${fmtCompact(p.gold)}/${fmtCompact(goldCost)}`, ok: p.gold >= goldCost },
            ];
            rows.forEach(r => {
                const sh = ui.clone('Panel_shards');
                mountItem(sh.el('Panel_item'), r.cell);
                sh.text('Text_item_name', r.name);
                const num = sh.text('Text_item_num', r.num);
                if (num && !r.ok) num.style.color = '#ff0000';
                cost.appendChild(sh.root);
            });

            const unequippedBag = (state.data?.talentItems || []).filter(t => !t.equippedHeroId && !t.equippedOriginalHeroInstanceId);
            const cascade = typeof helpers.simulateQuickUpgradeTarget === 'function'
                ? helpers.simulateQuickUpgradeTarget({ id: s.itemId, talentCode: s.talentCode, grade: s.grade, maxGrade: s.maxGrade }, unequippedBag, p.gold)
                : { canUpgrade: false };
            const useCascade = !s.canMerge && cascade.canUpgrade;
            ui.enable(sureBtn, s.canMerge || useCascade);
            ui.click(sureBtn, () => {
                if (!s.canMerge && !useCascade) {
                    showToast(haveCopies < needCopies
                        ? `Cần thêm ${needCopies - haveCopies} [${s.name} ${ROMAN[s.grade]}] trong túi để thăng cấp.`
                        : `Cần ${fmtCompact(goldCost)} Vàng để thăng cấp.`, true);
                    return;
                }
                withActionLock(async () => {
                    try {
                        const res = useCascade ? await GameApi.quickMergeTalentItem(s.itemId) : await GameApi.mergeTalentItem(s.itemId);
                        showToast(res.message);
                        await refreshState();
                        draw();
                        await showRewardPopup(res, {
                            title: 'THĂNG CẤP THIÊN PHÚ',
                            subtitle: res.message || '',
                            fallbackItems: [{ name: `${s.name} ${ROMAN[s.grade + 1] || ''}`, iconHtml: renderTalentIcon(s.talentCode, s.grade + 1, 100), quality: talentQuality(s.grade + 1), count: 1 }],
                        });
                    } catch (e) { showToast(e.message, true); }
                });
            });
        }

        ui.click(closeBtn, async () => {
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Quên',
                ribbonAccent: 'kỹ năng',
                sectionTitle: 'Quên Thiên Phú',
                avatarHtml: `<div style="width:56px;height:56px;display:grid;place-items:center;background:url('${qualityFrame(talentQuality(s.grade))}') center/100% 100%">${renderTalentIcon(s.talentCode, s.grade, 50, 'skill')}</div>`,
                title: `Quên [${s.name} ${ROMAN[s.grade]}]?`,
                desc: 'Vật phẩm Thiên Phú được trả nguyên cấp về Túi Đồ.',
                confirmLabel: 'Quên',
                confirmTone: 'red'
            });
            if (!ok) return;
            withActionLock(async () => {
                try {
                    await GameApi.unequipOriginalTalent(h.id, s.slotIndex);
                    ui.close();
                    showToast(`Đã quên [${s.name}] — vật phẩm trả về Túi Đồ.`);
                    await refreshState();
                } catch (e) { showToast(e.message, true); }
            });
        });
    };
    draw();
    return ui;
}
