// Classic — Tháp Cộng Hưởng theo client gốc: UIResonance (Cấp cộng hưởng / Kế thừa trang bị), UIResonanceSelect,
// UIResonanceUnloads, UIResonanceSuccess, UIResonanceIncrease, UIResonanceBoost, UIResonanceShow, UIResonanceEquip.
// Số liệu: TAB_Resonance*, câu chữ: TAB_Describe, luật 21 và 108.

import { heroItemCell, itemCell, loadLayout, mountItem, openHvbvScreen, qualityFrame, uiTex, wrapUi } from '../engine/csb-ui.js';
import { SpineStage, createUiSpineOverlay } from '../engine/spine-stage.js';
import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRuleModal } from '../core/confirm.js';
import { fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';
import { openGetAway } from './get-away.js';
import { talentSkillIconUrl, talentQuality } from './talent.js';
import { openOriginalEquipSoul } from './equip-soul.js';
import { openEquipSlot, openRelicSlot, openRuneSlot, openTalentSlot, origEquipCell, relicCell, runeCell } from './original-hero-tabs.js';

const ICON = '/classic-game/res/icon/';
const RACE_ICONS = { 1: 'common_33.png', 2: 'common_34.png', 3: 'common_35.png', 4: 'common_36.png', 5: 'common_37.png', 7: 'common_382.png' };
const TYPE_ICONS = { 1: 'common_28.png', 2: 'common_29.png', 3: 'common_30.png', 4: 'common_31.png' };
const TOWER_LEVEL = 140;     // TAB_GlobleValue[10355]
const STONE = 1014;          // Đá Cộng Hưởng
const CRYSTAL = 1171;        // Thủy Tinh Kế Thừa
const ITEM_NAME = { [STONE]: 'Đá Cộng Hưởng', [CRYSTAL]: 'Thủy Tinh Kế Thừa' };
const COLUMNS = 5;

// TAB_Rule[21] = TAB_Describe[1252, 1507] + [3966..3971]
const RULE_21 = [
    {
        heading: 'Quy tắc Cộng Hưởng',
        lines: [
            '1. 6 anh hùng cấp cao nhất tự động trở thành anh hùng dịch chuyển năng nguyên, khi cấp bằng nhau sẽ ưu tiên đặt vào anh hùng có lực chiến cao nhất',
            '2. Anh hùng đặt vào ô sẽ tăng cấp Tháp Cộng Hưởng, cấp sao anh hùng không đổi, cấp sau khi tăng vẫn chịu giới hạn của cấp phẩm chất anh hùng',
            '3. Anh hùng đặt vào ô thức tỉnh bình thường, có thể dùng trong các lối chơi, nhưng không thể tiến hành tăng cấp, điều trả, quay lại...',
            '4. Khi anh hùng rời khỏi ô, ô bắt đầu 24h thời gian CD, hết thời gian CD có thể đặt anh hùng lại, tốn Kim Cương làm mới ngay thời gian CD',
            '5. Khi anh hùng bị động rời khỏi ô, ô không vào thời gian CD',
            '6. Ô Tháp Cộng Hưởng tốn Đá Cộng Hưởng để mở, Đá Cộng Hưởng nhận được khi treo máy ở PB Cốt Truyện.',
        ],
    },
    {
        heading: 'Cấp tăng',
        lines: [
            'Giới hạn cấp anh hùng là 340, muốn đột phá cấp này cần cộng hưởng nhận được trong Tháp Cộng Hưởng sau khi tăng biên độ',
            'Cấp người chơi đạt 140, và khi có 6 chủ tháp 13 sao cấp 340, có thể kích hoạt biên độ của Tháp Cộng Hưởng',
            'Sau khi kích hoạt tăng biên độ, Tháp Cộng Hưởng không cần chủ tháp hỗ trợ, tự động tăng thành cấp 340, hiện tại 6 chủ tháp trở về cấp 1',
            'Sau khi kích hoạt tăng biên độ, thông qua tiêu hao tài nguyên nhất định, có thể nâng cao cấp Tháp Cộng Hưởng',
            'Sau khi kích hoạt tăng biên độ, anh hùng 12 sao trở lên trong Tháp Cộng Hưởng càng nhiều thì giới hạn tăng biên độ Tháp Cộng Hưởng sẽ tiếp tục tăng cao',
        ],
    },
];

// TAB_Rule[108] = TAB_Describe[4197..4201]; dòng cuối là phần chủ dự án thêm (Q86)
const RULE_108 = [
    {
        heading: 'Kế thừa trang bị',
        lines: [
            '1. Thông qua kế thừa trang bị có thể cộng hưởng bộ phận dưỡng của một anh hùng nào đó cho anh hùng khác, dưỡng kế thừa được bao gồm: Trang bị, Phụ Linh, Ấn Ký, Thiên Phú, Bảo Khí. Anh hùng (bao gồm kế thừa và được kế thừa) trong chuỗi kế thừa ở lối chơi đội hình đơn không thể đồng thời ra trận, lối chơi nhiều đội hình không giới hạn',
            '2. Anh hùng đạt 13 sao trở lên có thể mang trang bị kế thừa cho anh hùng khác, sau khi mở khóa vị trí kế thừa sẽ đưa trang bị kế thừa cho nhiều vị trí anh hùng, anh hùng đạt đến 11 sao trở lên mới được kế thừa trang bị của anh hùng khác.',
            '3. Anh hùng dùng trang bị kế thừa phải đạt yêu cầu phẩm chất nhất định mới được anh hùng khác kế thừa thành công, yêu cầu phẩm chất tối thiểu: Trang bị đỏ 3 sao, bảo khí hoàn mỹ 3 sao, Ấn Ký V, Thiên Phú cao cấp',
            '4. Khi tiến hành kế thừa trang bị, nếu nghề anh hùng tham gia kế thừa không giống nhau, một số kỹ năng và thuộc tính Bảo Khí khi kế thừa sẽ phân phối nghề tự động chuyển đổi, sau khi chuyển đổi nếu đã có kỹ năng/thuộc tính giống nhau sẽ không cộng dồn, kết quả chuyển đổi cụ thể xem trong chi tiết kế thừa.',
            '5. Khi anh hùng đang kế thừa trang bị của anh hùng khác, với Ấn Ký, Thiên Phú, Bảo Khí đều có thể cài đặt riêng kế thừa anh hùng khác hay không, nếu chọn đóng thì dùng dưỡng tương ứng của bản thân.',
            '6. Thẻ Tarot và Máy Dẫn Lực cũng kế thừa theo trang bị.',
        ],
    },
];

const css = (el, o) => { if (el) Object.assign(el.style, o); return el; };
const cooldownText = (sec) => {
    const s = Math.max(0, Math.floor(sec));
    return [Math.floor(s / 3600), Math.floor((s % 3600) / 60), s % 60].map(n => String(n).padStart(2, '0')).join(':');
};
const starQuality = (stars) => (stars >= 10 ? 6 : stars >= 6 ? 5 : 4);

let heroLayout = null;
const loadHeroLayout = async () => { heroLayout = heroLayout || await loadLayout('ItemHero'); };
const heroCell = (h, extra = {}) => heroItemCell(heroLayout, {
    icon: `${ICON}HeroHead/herohead_${h.modelId}.png`, quality: starQuality(h.stars), raceTex: RACE_ICONS[h.race],
    level: h.effectiveLevel || h.level, stars: h.stars, ...extra,
});

const heroesChanged = async () => {
    document.dispatchEvent(new Event('classic:original-heroes-changed'));
    window.dispatchEvent(new Event('hvbv:refresh-resonance-dot'));
    await refreshState();
};
const act = (fn, fallback) => withActionLock(async () => {
    try { await fn(); } catch (e) { showToast(e.message || fallback, true); }
});

/** Tướng đứng thở (sanim holdon) trên một sân khấu; x, y tính từ góc trái dưới. */
async function standHero(stage, modelId, x, y, scale) {
    const data = await stage.loadData(`sanim_${modelId}`).catch(() => null);
    if (!data || !stage.running) return null;
    const actor = stage.addActor(data, x, y, false);
    actor.scale = scale;
    return actor;
}

// ===================================================================== popup phụ
/** UIResonanceSelect: lưới 5 tướng, lọc theo hệ. onPick trả false thì giữ popup mở. */
async function openHeroSelect(heroes, onPick) {
    await loadHeroLayout();
    const ui = await openHvbvScreen('UIResonanceSelect');
    ui.hide('Panel_item_hero');
    const list = css(ui.el('ListView_goods'), { gap: '10px 12px', padding: '4px' });
    let picked = null;
    const draw = (race) => {
        picked = null;
        for (let i = 1; i <= 7; i++) {
            const mark = ui.el(`Button_type_${i}`)?.querySelector('[data-n="Image_select"]');
            mark?.classList.toggle('hvu-hide', i !== race);
        }
        const rows = heroes.filter(h => race === 6 || Number(h.race) === race);
        ui.show('Image_no_list', !rows.length);
        list.replaceChildren(...rows.map((h) => {
            const cell = heroCell(h, { locked: h.locked });
            cell.style.position = 'relative';
            cell.title = h.name;
            if (!h.locked) {
                cell.style.cursor = 'pointer';
                cell.onclick = (ev) => {
                    ev.stopPropagation();
                    picked = picked === h ? null : h;
                    list.querySelectorAll('[data-n="Image_selected"]').forEach(e => e.classList.add('hvu-hide'));
                    cell.querySelector('[data-n="Image_selected"]')?.classList.toggle('hvu-hide', picked !== h);
                };
            }
            return cell;
        }));
    };
    for (let i = 1; i <= 7; i++) ui.click(`Button_type_${i}`, () => draw(i));
    draw(6);
    ui.click('Button_close', () => ui.close());
    ui.click('Button_get', async () => {
        if (!picked) { ui.close(); return; }
        if (await onPick(picked) !== false) ui.close();
    });
}

/** UISureAgainCost: xác nhận mở ô bằng vật phẩm. */
async function openCostConfirm({ itemId, need, have, text, needLevel = 0, onSure }) {
    const ui = await openHvbvScreen('UISureAgainCost');
    ui.img('Image_title', uiTex('icon_uititle_title_4.png'));
    ui.text('Text_tips', text);
    css(ui.el('Text_tips'), { color: '#2b2b34', textShadow: 'none', justifyContent: 'center', alignItems: 'center', textAlign: 'center' });
    ui.img('Image_26', `${ICON}Item/item_${itemId}.png`);
    css(ui.text('Text_have_num', fmtCompact(have)), { color: have < need ? '#ff0000' : '#ffffff' });
    ui.show('Text_need', needLevel > 0);
    if (needLevel) {
        css(ui.text('Text_need', `Cần người chơi đạt cấp ${needLevel}`), { justifyContent: 'center' }); // TAB_Describe[4393]
        ui.hide('Button_Close');
        ui.hide('Button_Sure');
    }
    ui.click('Button_Close', () => ui.close());
    ui.click('Button_Sure', () => {
        ui.close();
        if (have < need) openGetAway(itemId);
        else onSure();
    });
}

/** UIResonanceUnloads */
async function openUnload(slot, onSure) {
    await loadHeroLayout();
    const pre = await GameApi.previewRemoveResonanceSlot(slot.slotIndex);
    const ui = await openHvbvScreen('UIResonanceUnloads');
    ui.img('Image_title', `${ICON}UITitle/title_4.png`);
    ui.text('Text_times', `${cooldownText(pre.cooldownSeconds)} sau có thể thêm anh hùng`); // TAB_Describe[1479]
    [['Panel_hero', pre.currentLevel], ['Panel_hero_back', pre.restoredBaseLevel]].forEach(([name, level]) => {
        const box = ui.el(name);
        mountItem(box.querySelector('[data-n="Panel_hero_item"]'), heroCell({ ...slot, effectiveLevel: level }));
        box.querySelector('[data-n="Text_hero_lv"]').textContent = `Lv.${level}`;
    });
    ui.click('Button_look', async () => {
        ui.close();
        (await import('./heroes.js')).openHeroByInstance(slot.instanceId);
    });
    ui.click('Button_Close', () => ui.close());
    ui.click('Button_Sure', () => { ui.close(); onSure(); });
}

/** UIResonanceSuccess */
async function openAttachSuccess(slot, before, towerLevel, cap) {
    await loadHeroLayout();
    const ui = await openHvbvScreen('UIResonanceSuccess');
    ui.text('Text_fight_now', `Lv ${before}`);
    ui.text('Text_fight_next', `Lv ${slot.effectiveLevel}`);
    ui.show('Text_nowlv_up', towerLevel > cap);
    ui.text('Text_nowlv_up', `Cấp anh hùng tối đa: ${cap}`);    // TAB_Describe[1481]
    ui.text('Text_share', `Cấp Tháp Cộng Hưởng: ${towerLevel}`); // TAB_Describe[1482]
    mountItem(ui.el('Panel_hero'), heroCell(slot));
    const fx = createUiSpineOverlay(ui.root, 6);
    fx?.play(79, 360, 823, { anim: 'animation_1', hold: true });
}

/** UIResonanceBoost: tự đóng sau 1,5 giây. */
async function openCapRaise(raise) {
    const ui = await openHvbvScreen('UIResonanceBoost');
    ui.text('Text_11', `LV ${raise.from}`);
    ui.text('Text_11_0', `LV ${raise.to}`);
    ui.text('Text_12', `Anh hùng 12 sao: ${raise.star12} người`);
    ui.text('Text_13', `Anh hùng 13 sao: ${raise.star13} người`);
    setTimeout(() => ui.close(), 1500);
}

/** UIResonanceIncrease */
async function openIncrease() {
    await loadHeroLayout();
    const hist = await GameApi.getResonanceBoostHistory();
    const ui = await openHvbvScreen('UIResonanceIncrease');
    ui.hide('Panel_heroitem');
    // CSB bản Việt gắn nhầm title_203 "Shop Liên SV"; title_204 là "Tăng giới hạn cấp"
    ui.img('Image_title', `${ICON}UITitle/title_204.png`);
    // TAB_Describe[3936]
    ui.text('Text_des_1', 'Trong Tháp Cộng Hưởng có một anh hùng 12 sao trở lên thì tăng giới hạn biên độ:\n12 sao cấp 2, 13 sao cấp 4, Linh Nguyệt cấp 5, Linh Nhật cấp 7');
    // TAB_Describe[3937]
    ui.text('Text_des_2', `#C(#662100)Hiện tại: #C(#1E90FF)${hist.currentLevel}/${hist.maxAmplifiedLevel}#C(#662100), cực hạn có thể đạt #C(#008000)Lv${hist.absoluteMaxLevel}#C(#662100)`);
    const list = css(ui.el('ListView_1'), { gap: '10px 12px', padding: '6px' });
    list.replaceChildren(...hist.heroes.map((h) => {
        const cell = heroCell(h);
        cell.style.position = 'relative';
        cell.title = h.name;
        return cell;
    }));
}

const ATTRS = [['hp', 'HP', 2], ['atk', 'Công', 3], ['def', 'Thủ', 4], ['spd', 'Tốc', 5]];

/** UIResonanceEquip: thuộc tính trước và sau khi nhận kế thừa. */
async function openInheritResult(hero, before, after) {
    if (!before || !after) return;
    const ui = await openHvbvScreen('UIResonanceEquip');
    ui.text('Text_zhanli_num_1', String(before.combatPower));
    ui.text('Text_zhanli_num_2', String(after.combatPower));
    ATTRS.forEach(([key, label, icon], i) => {
        const row = wrapUi(ui.el(`Panel_att_${i + 1}`));
        row.img('Image_att_type', uiTex(`icon_uiattribute_attribute_${icon}.png`));
        row.text('Text_basic_name', label);
        const num = wrapUi(ui.el(`Image_skill_later_${i + 1}`));
        num.text('Text_before', fmtCompact(before[key]));
        num.text('Text_after', fmtCompact(after[key]));
    });
    const fx = createUiSpineOverlay(ui.root, 6);
    if (fx) standHero(fx.stage, hero.modelId, 180, 473, 0.3);
}

const statsOf = async (instanceId) => (await GameApi.getOriginalHeroInstanceProgression(instanceId)).computedStats;

// ===================================================================== UIResonanceShow
/** g_isFinishByIndex: bit bật = ô dùng đồ của bản thân. */
const isOwn = (mask, i) => (Number(mask || 0) & (1 << i)) !== 0;

/**
 * Cài kế thừa. childInstanceId = null: xem tướng gốc (kiểu 1), ngược lại xem tướng thừa kế (kiểu 2).
 * @param {{fromHeroId?:number, openHero?:Function, onChanged?:Function}} ctx fromHeroId: tướng đang mở ở màn chi tiết
 */
export async function openResonanceShow(group, childInstanceId = null, ctx = {}) {
    await loadHeroLayout();
    const ui = await openHvbvScreen('UIResonanceShow');
    ui.hide('Panel_icon');
    const child = childInstanceId ? group.children.find(c => Number(c.childHero?.instanceId) === Number(childInstanceId)) : null;
    const hero = child ? child.childHero : group.parentHero;
    const masks = { RUNE: child?.runeOwn || 0, TALENT: child?.talentOwn || 0, TREASURE: child?.treasureOwn || 0 };
    const side = child ? 'Panel_children' : 'Panel_parent';
    ui.show('Panel_parent', !child);
    ui.show('Panel_children', Boolean(child));
    const top = wrapUi(ui.el(side));
    mountItem(top.el('Panel_parent_hero'), heroCell(group.parentHero));
    if (child) mountItem(top.el('Panel_children_hero'), heroCell(hero));

    const openHero = ctx.openHero || (async (id) => (await import('./heroes.js')).openHeroByInstance(id));
    const link = top.el('Text_change');
    if (ctx.fromHeroId && Number(ctx.fromHeroId) === Number(hero.instanceId)) {
        top.text('Text_change', 'Trở về kế thừa'); // TAB_Describe[4233]
        top.click('Text_change', () => { ui.close(); openResonance({ tab: 2 }); });
    } else {
        top.text('Text_change', 'Chuyển anh hùng'); // TAB_Describe[4143]
        top.click('Text_change', () => { ui.close(); openHero(hero.instanceId); });
    }
    link.style.whiteSpace = 'nowrap';
    ui.click('Button_soul', () => openOriginalEquipSoul(hero.instanceId, hero, () => changed()));

    let data = null;
    let soul = null;
    const load = async () => {
        [data, soul] = await Promise.all([
            GameApi.getOriginalHeroLoadout(hero.instanceId),
            GameApi.getOriginalHeroSoul(hero.instanceId),
        ]);
    };
    const changed = async () => {
        await load();
        draw();
        await ctx.onChanged?.();
    };

    /** Một hàng ô căn giữa trong ListView_<n>. */
    const row = (n, cells) => {
        const list = css(ui.el(`ListView_${n}`), { justifyContent: 'center', gap: '0 22px', overflow: 'visible' });
        list.replaceChildren(...cells.map((o, i) => {
            const c = ui.clone('Panel_icon');
            const show = (name, on) => c.show(name, Boolean(on));
            const own = !child || (o.kind && isOwn(masks[o.kind], i));
            show('Image_lock', o.lockText);
            if (o.lockText) c.text('Text_lock', o.lockText);
            show('Image_break', !o.lockText && !own && !o.cell);
            show('Image_frame', !o.lockText && !own);
            show('Button_add', !o.lockText && own && !o.cell && o.kind);
            show('Button_change', child && o.kind && !o.lockText);
            show('Panel_item_effect', false);
            if (o.cell) {
                mountItem(c.el('Panel_item'), o.cell);
                // Kiểu 1: món không đạt phẩm chất kế thừa thì xám
                if (!child && !o.pass) o.cell.style.filter = 'grayscale(1) brightness(.75)';
            }
            if (!o.lockText && o.open) c.click(c.root, () => o.open());
            c.click('Button_change', () => act(async () => {
                const next = !isOwn(masks[o.kind], i);
                const res = await GameApi.toggleResonanceInheritSlot(group.position, child.childIndex, o.kind, i + 1, next);
                const now = res.groups.find(g => g.position === group.position).children.find(x => x.childIndex === child.childIndex);
                Object.assign(masks, { RUNE: now.runeOwn, TALENT: now.talentOwn, TREASURE: now.treasureOwn });
                await changed();
                await heroesChanged();
            }, 'Không đổi được kế thừa'));
            c.root.style.overflow = 'visible';
            return c.root;
        }));
    };
    const afterSlot = async () => { await changed(); await refreshState({ force: true }); };

    const skillCell = (iconUrl, level, quality) => itemCell({ icon: iconUrl, quality, lv: level });
    const draw = () => {
        row(1, data.equipmentSlots.slice(0, 4).map(s => ({
            cell: s.equipped && origEquipCell(s.equipped),
            pass: s.equipped && (s.equipped.quality > 5 || (s.equipped.quality === 5 && s.equipped.star >= 3)),
            open: () => openEquipSlot(hero.instanceId, data, s, afterSlot),
        })));
        row(2, (soul.holes || []).slice(0, 4).map(h => ({
            cell: skillCell(`${ICON}Skill/skill_${h.skillIcon}.png`, h.effectiveSkillLevel, 5),
            pass: true,
            open: () => openOriginalEquipSoul(hero.instanceId, hero, () => changed()),
        })));
        row(3, data.runeSlots.slice(0, 2).map(s => ({
            kind: 'RUNE',
            lockText: s.unlocked ? '' : s.requiredHeroStars > 0 && hero.stars < s.requiredHeroStars ? `${s.requiredHeroStars} sao mở khóa` : `Lv ${s.requiredHeroLevel} mở`,
            cell: s.equipped && runeCell(s.equipped),
            pass: s.equipped && ['RED', 'GOLD'].includes(s.equipped.grade),
            open: () => openRuneSlot(hero.instanceId, data, s, afterSlot),
        })));
        row(4, data.talentSlots.slice(0, 3).map(s => ({
            kind: 'TALENT',
            lockText: s.unlocked ? '' : `${s.requiredStars} sao mở khóa`,
            cell: s.talentCode && skillCell(talentSkillIconUrl(s.talentCode, s.grade), s.grade, talentQuality(s.grade)),
            pass: s.grade >= 3,
            open: () => openTalentSlot(hero.instanceId, data, s, afterSlot),
        })));
        // Thứ tự theo TAB_Treasure.Position, khớp với bit của ô chuyển kế thừa
        row(5, ['CHALICE', 'TOME', 'CROWN', 'PENDANT'].map((type) => {
            const r = data.equippedRelics.find(x => x.slotType === type);
            return {
                kind: 'TREASURE', cell: r && relicCell(r),
                pass: r && ['LEGENDARY', 'PERFECT'].includes(r.grade) && r.stars >= 3,
                open: () => openRelicSlot(hero.instanceId, data, type, afterSlot),
            };
        }));
    };
    try {
        await load();
        draw();
    } catch (e) { showToast(e.message, true); }
    return ui;
}

// ===================================================================== UIResonance
export async function openResonance({ tab = 1 } = {}) {
    await loadHeroLayout();
    const ui = await openHvbvScreen('UIResonance', { touchClose: false, onClose: () => clearInterval(timer) });
    let data = null;
    let inherit = null;
    let page = tab;
    let timer = null;
    const cooldowns = [];

    ['Panel_hero_show', 'Panel_equip', 'Image_2', 'Panel_black', 'Panel_lucency', 'Image_activate', 'Button_level_up',
        'Button_activation', 'Button_max', 'Panel_tips'].forEach(n => ui.hide(n));
    for (let i = 1; i <= 6; i++) ui.hide(`Panel_hero_show_${i}`);
    css(ui.el('Panel_tip_1'), { clipPath: 'inset(-60px 4px -60px -60px)' }); // phần bảng tăng cấp thu gọn nằm ngoài mép phải màn

    // Sân khấu nằm giữa nền và chữ cấp của 6 chủ tháp
    const root1 = ui.el('Panel_root1');
    const fx = createUiSpineOverlay(root1, 0);
    if (fx) root1.insertBefore(fx.canvas, ui.el('Panel_hero_1'));
    css(ui.el('Button_activation'), { zIndex: '1' });
    let towerKey = '';

    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));
    ui.click('Button_instr', () => openRuleModal(page === 2
        ? { title: 'Kế thừa trang bị', sections: RULE_108 } : { title: 'Cộng Hưởng', sections: RULE_21 }));
    ui.click('Button_max', () => openIncrease().catch(e => showToast(e.message, true)));

    const setPage = async (next) => {
        page = next;
        const first = page === 1;
        ui.show('Panel_root1', first);
        ui.show('Panel_root2', !first);
        ui.show('Panel_tip_1', first);
        ui.show('Image_37', first);
        // setBright(false) = nút đang chọn
        ui.img('Button_level', uiTex(first ? 'common_334.png' : 'common_333.png'));
        ui.img('Button_equip', uiTex(first ? 'common_337.png' : 'common_336.png'));
        css(ui.el('Text_level'), { color: first ? 'rgb(113,49,11)' : 'rgb(242,226,176)' });
        css(ui.el('Text_equip'), { color: first ? 'rgb(242,226,176)' : 'rgb(113,49,11)' });
        if (!first) await loadInherit();
    };
    ui.click('Button_level', () => setPage(1));
    ui.click('Button_equip', () => setPage(2));

    // ------------------------------------------------ trang 1: Cấp cộng hưởng
    const apply = async (fn) => {
        data = await fn();
        draw();
        await heroesChanged();
        if (data.capRaise) openCapRaise(data.capRaise);
    };

    const pickFor = (slot) => openHeroSelect(data.candidates, async (hero) => {
        let ok = false;
        await act(async () => {
            await apply(() => GameApi.assignResonanceSlot(slot.slotIndex, hero.instanceId));
            ok = true;
            const now = [...data.slots, ...data.amplifiedBonusSlots].find(s => s.slotIndex === slot.slotIndex);
            openAttachSuccess(now, hero.level, data.resonanceLevel, now.effectiveLevel);
        }, 'Không đặt được tướng vào ô');
        return ok;
    });

    /** UIResonance.showOprate */
    const operate = (s) => {
        if (!s.unlocked) {
            if (s.slotIndex !== data.unlockedSlots) { showToast('Hãy mở ô đã cài đặt trước', true); return; } // TAB_Describe[1477]
            openCostConfirm({
                itemId: STONE, need: data.nextSlotStoneCost, have: data.playerResonanceStones,
                // TAB_Describe[1404]
                text: `#C(#2B2B34)Muốn tốn #C(#1A954A)${data.nextSlotStoneCost} ${ITEM_NAME[STONE]}#C(#2B2B34) mở vị trí thứ ${s.slotIndex + 1}`,
                onSure: () => act(() => apply(() => GameApi.unlockResonanceSlot()), 'Không mở được ô'),
            });
        } else if (s.instanceId) {
            openUnload(s, () => act(() => apply(() => GameApi.removeResonanceSlot(s.slotIndex)), 'Không tháo được tướng'))
                .catch(e => showToast(e.message, true));
        } else if (cooldownLeft(s) > 0) {
            act(async () => {
                const ok = await openComicConfirmModal({
                    ribbonPrefix: 'Cộng Hưởng', ribbonAccent: `Ô ${s.slotIndex + 1}`,
                    title: `Xác nhận dùng ${data.cleanCdGemCost} Kim Cương xóa thời gian CD?`, // TAB_Describe[1478]
                    confirmLabel: 'Xác nhận', confirmTone: 'gold',
                });
                if (ok) await apply(() => GameApi.cleanResonanceSlotCd(s.slotIndex));
            }, 'Không xóa được thời gian CD');
        } else pickFor(s);
    };

    const cooldownLeft = (s) => Number(s.cooldownEndsAtEpochSec || 0) - Date.now() / 1000;
    /** Trạng thái một ô: khóa / đang CD / trống. */
    const fillSlot = (box, s) => {
        const cd = !s.instanceId && s.unlocked && cooldownLeft(s) > 0;
        box.show('Image_lock', !s.unlocked);
        box.show('Image_times', cd);
        box.show('Button_add_hero', s.unlocked && !s.instanceId && !cd);
        if (cd) cooldowns.push({ s, box });
        box.click('Button_add_hero', () => operate(s));
    };

    const drawTower = () => {
        const bonus = data.amplified ? data.amplifiedBonusSlots : [];
        const heroes = data.amplified ? bonus : data.pillars;
        for (let i = 0; i < 6; i++) {
            const h = heroes[i];
            const box = wrapUi(ui.el(`Panel_hero_${i + 1}`));
            const filled = Boolean(h?.instanceId);
            box.show('Image_hero_bg', filled || !data.amplified);
            const lv = box.text('Text_hero_lv', filled ? `Lv ${h.effectiveLevel || h.level}` : data.amplified ? '' : 'Trống');
            css(lv, { color: data.amplified ? '#79befe' : '#ffffff' });
            const slotBox = wrapUi(ui.el(`Panel_hero_show_${i + 1}`));
            ui.show(`Panel_hero_show_${i + 1}`, data.amplified && !filled);
            if (data.amplified) {
                box.click(box.root, () => operate(h));
                if (!filled) fillSlot(slotBox, h);
            }
        }
        const key = `${data.amplified}|${heroes.map(h => h.modelId || '-').join()}`;
        if (!fx || key === towerKey) return;
        towerKey = key;
        fx.stage.actors.length = 0;
        fx.clearPrefix('t');
        const at = (name, dy = 0) => {
            const p = ui.el(name).style;
            return [parseFloat(p.left) + parseFloat(p.width) / 2, parseFloat(p.bottom) + dy];
        };
        fx.play(68, ...at('Panel_effect_light'), { anim: 'faguang', loop: true, z: -3, tag: 'tlight' });
        fx.play(data.amplified ? 240 : 68, ...at('Panel_effect'), { anim: data.amplified ? 'animation' : 'shuijin', loop: true, z: -2, tag: 'tcore' });
        heroes.forEach((h, i) => {
            fx.play(68, ...at(`Panel_effect_${i + 1}`), { anim: `lujin${i + 1}`, loop: true, z: -3, tag: `tway${i}` });
            fx.play(68, ...at(`Panel_foot_effect_${i + 1}`), { anim: 'dizuo', loop: true, z: -1, tag: `tfoot${i}` });
            if (!h.modelId) return;
            const p = ui.el(`Panel_hero_${i + 1}`).style;
            const hold = ui.el(`Panel_hero_${i + 1}`).querySelector('[data-n="Panel_hero_hold"]').style;
            standHero(fx.stage, h.modelId, parseFloat(p.left) + parseFloat(hold.left) + 35, parseFloat(p.bottom) + parseFloat(hold.bottom), 0.4)
                .then((actor) => {
                    if (actor && key !== towerKey) fx.stage.actors.splice(fx.stage.actors.indexOf(actor), 1);
                });
        });
    };

    const drawAmplify = () => {
        const high = data.playerLevel >= TOWER_LEVEL;
        ui.show('Panel_btn', high);
        ui.show('Button_activation', high && !data.amplified);
        ui.show('Button_max', data.amplified);
        ui.show('Panel_tips', data.amplified);
        if (high && !data.amplified) {
            fx?.play(49, 360, 1029, { loop: true, z: 9, tag: 'tact' });
        } else fx?.clearTag('tact');
        ui.click('Button_activation', () => act(async () => {
            if (!data.canAmplify) { showToast('Cần 6 chủ tháp toàn bộ đạt 13 sao cấp 340', true); return; } // TAB_Describe[3943]
            await apply(() => GameApi.activateResonanceBoost());
            ui.show('Image_activate');
            setTimeout(() => ui.hide('Image_activate'), 1800);
        }, 'Chưa kích hoạt được'));
        if (!data.amplified) return;
        const cost = data.nextLevelCost;
        ui.show('Panel_55', Boolean(cost));
        ui.show('Panel_star', !cost);
        ui.text('Text_lv', `Hiện tại: #C(#79BEFE)${data.amplifiedLevel}/${data.maxAmplifiedLevel}`); // TAB_Describe[3974]
        if (cost) {
            [[1001, cost.breakthroughStones, cost.playerBreakthroughStones], [8005, cost.heroExp, cost.playerHeroExp], [8001, cost.gold, cost.playerGold]]
                .forEach(([id, need, have], i) => {
                    const line = wrapUi(ui.el(['Image_96', 'Image_97', 'Image_98'][i]));
                    line.img('Image_67', `${ICON}Item/item_${id}.png`);
                    css(line.text('Text_56', `${fmtCompact(have)}/${fmtCompact(need)}`), { color: have < need ? '#ff0000' : '#00d300' });
                });
            ui.click('Button_24', () => {
                const lack = [[1001, cost.breakthroughStones, cost.playerBreakthroughStones], [8005, cost.heroExp, cost.playerHeroExp], [8001, cost.gold, cost.playerGold]]
                    .find(([, need, have]) => have < need);
                if (lack) { openGetAway(lack[0]); return; }
                act(async () => {
                    await apply(() => GameApi.upgradeResonanceBoost());
                    showToast('Tăng cấp thành công, cấp mọi anh hùng trong Tháp Cộng Hưởng +1'); // TAB_Describe[3944]
                }, 'Không tăng cấp được');
            });
        } else {
            const top = data.amplifiedLevel >= data.absoluteMaxLevel;
            ui.text('Text_61', top ? 'Đã đạt giới hạn' : 'Đi tăng sao'); // TAB_Describe[3972, 3975]
            css(ui.el('Button_25'), { filter: top ? 'grayscale(1)' : '' });
            ui.click('Button_25', async () => { ui.close(); (await import('./research.js')).openResearch?.(); });
        }
    };

    // UIResonance.showLvPanel: bảng tăng cấp thu gọn vào mép phải (move_on / move_off)
    let tipsOpen = false;
    const panelTips = css(ui.el('Panel_tips'), { transition: 'left .2s ease-out' });
    const tipsLeft = parseFloat(panelTips.style.left);
    const slideTips = () => {
        panelTips.style.left = `${tipsOpen ? -14 : tipsLeft}px`;
        css(ui.el('Button_begin'), { transform: tipsOpen ? 'scaleX(-1)' : '' });
    };
    ui.click('Button_begin', () => { tipsOpen = !tipsOpen; slideTips(); });
    slideTips();

    function draw() {
        cooldowns.length = 0;
        ui.text('Text_28', data.amplified ? `Có thể cộng hưởng: #C(#79BEFE)Lv${data.amplifiedLevel}` : `Cấp: Lv${data.resonanceLevel}`); // TAB_Describe[3973, 1476]
        const extra = data.amplified ? data.amplifiedBonusSlots.length : 0;
        ui.text('Text_diamond_num', `${data.usedSlots}/${data.unlockedSlots + extra}`);
        ui.img('Image_caves_bg', data.amplified ? '/classic-game/res/images/UIResonance/resonance_bg_2.png' : uiTex('images_uiresonance_resonance_bg_1.png'));
        drawTower();
        drawAmplify();
        const list = css(ui.el('ListView_5'), { gap: `8px ${(620 - 110 * COLUMNS) / (COLUMNS + 1)}px`, padding: `0 ${(620 - 110 * COLUMNS) / (COLUMNS + 1)}px` });
        const keep = list.scrollTop;
        list.replaceChildren(...data.slots.map((s) => {
            const box = ui.clone('Panel_hero_show');
            box.show('Panel_hero_item', Boolean(s.instanceId));
            if (s.instanceId) mountItem(box.el('Panel_hero_item'), heroCell(s));
            fillSlot(box, s);
            // common.lockItem: chấm đỏ ở ô kế tiếp khi đủ Đá Cộng Hưởng
            if (!s.unlocked && s.slotIndex === data.unlockedSlots && data.playerResonanceStones >= data.nextSlotStoneCost) box.root.appendChild(redDot());
            box.click(box.root, () => operate(s));
            return box.root;
        }));
        list.scrollTop = keep;
        tick();
    }

    const tick = () => cooldowns.forEach(({ s, box }) => {
        const left = cooldownLeft(s);
        if (left > 0) box.text('Text_times', cooldownText(left));
        else if (!box.el('Image_times').classList.contains('hvu-hide')) { box.hide('Image_times'); box.show('Button_add_hero'); }
    });
    timer = setInterval(tick, 1000);

    // ------------------------------------------------ trang 2: Kế thừa trang bị
    let rowStage = null;
    const applyInherit = async (fn) => {
        inherit = await fn();
        drawInherit();
        await heroesChanged();
    };
    async function loadInherit() {
        try {
            inherit = await GameApi.getResonanceInherit();
            drawInherit();
        } catch (e) { showToast(e.message, true); }
    }

    const showDetail = (group, childId = null) => openResonanceShow(group, childId, { onChanged: () => loadInherit() })
        .catch(e => showToast(e.message, true));

    /** UIResonance.addSunHero */
    const operateChild = (group, child) => {
        const cost = child.unlockCostAmount;
        if (child.childHero) { showDetail(group, child.childHero.instanceId); return; }
        if (!child.unlocked) {
            if (!cost) return;
            openCostConfirm({
                itemId: CRYSTAL, need: cost, have: inherit.playerInheritCrystals, needLevel: child.levelMet ? 0 : child.openLv,
                // TAB_Describe[4168]
                text: `#C(#2B2B34)Tốn #C(#1A954A)${cost} ${ITEM_NAME[CRYSTAL]}#C(#2B2B34) mở khóa vị trí kế thừa mới không?`,
                onSure: () => act(() => applyInherit(() => GameApi.unlockResonanceInheritChild(group.position, child.childIndex)), 'Không mở được vị trí'),
            });
            return;
        }
        if (!group.parentHero) { showToast('Hãy đặt vào anh hùng kế thừa', true); return; } // TAB_Describe[4160]
        openHeroSelect(inherit.childCandidates, async (hero) => {
            let ok = false;
            await act(async () => {
                const lineups = await GameApi.checkResonanceInheritLineups(group.position, hero.instanceId);
                if (lineups.length) {
                    const sure = await openComicConfirmModal({
                        ribbonPrefix: 'Kế thừa', ribbonAccent: hero.name,
                        title: `${hero.name} đang ra trận cùng chuỗi kế thừa này`,
                        desc: `Gỡ khỏi: ${lineups.join(', ')}?`,
                        confirmLabel: 'Xác nhận', confirmTone: 'gold',
                    });
                    if (!sure) return;
                }
                const before = await statsOf(hero.instanceId);
                await applyInherit(() => GameApi.assignResonanceInheritChild(group.position, child.childIndex, hero.instanceId, true));
                ok = true;
                openInheritResult(hero, before, await statsOf(hero.instanceId));
            }, 'Không đặt được tướng kế thừa');
            return ok;
        });
    };

    const operateParent = (group) => {
        if (group.parentHero) { showDetail(group); return; }
        openHeroSelect(inherit.parentCandidates, async (hero) => {
            let ok = false;
            await act(async () => {
                await applyInherit(() => GameApi.assignResonanceInheritParent(group.position, hero.instanceId));
                ok = true;
            }, 'Không đặt được anh hùng kế thừa');
            return ok;
        });
    };

    const removeParent = (group) => act(async () => {
        const ok = await openComicConfirmModal({
            ribbonPrefix: 'Kế thừa', ribbonAccent: group.parentHero.name,
            // TAB_Describe[4159]
            title: 'Xóa anh hùng kế thừa, kế thừa của tất cả anh hùng được kế thừa sẽ đứt ra, chỉ được dùng trang bị bản thân',
            confirmLabel: 'Xác nhận', confirmTone: 'red',
        });
        if (ok) await applyInherit(() => GameApi.removeResonanceInheritParent(group.position));
    }, 'Không xóa được');

    function drawInherit() {
        ui.text('Text_equip_tips', `Vị trí kế thừa đã kích hoạt: ${inherit.activeChildCount}`); // TAB_Describe[4007]
        const list = css(ui.el('ListView_equip'), { display: 'block' });
        const keep = list.scrollTop;
        const rowH = 236;
        const height = inherit.groups.length * rowH;
        const holder = document.createElement('div');
        holder.className = 'hvu';
        holder.style.cssText = `position:relative;width:640px;height:${height}px`;

        rowStage?.dispose();
        rowStage = null;
        const canvas = document.createElement('canvas');
        const dpr = Math.min(1.5, window.devicePixelRatio || 1);
        canvas.width = Math.round(640 * dpr);
        canvas.height = Math.round(height * dpr);
        canvas.style.cssText = `position:absolute;left:0;bottom:0;width:640px;height:${height}px;pointer-events:none;z-index:1`;

        inherit.groups.forEach((group, gi) => {
            const row = ui.clone('Panel_equip');
            css(row.root, { position: 'absolute', left: '0px', bottom: `${height - (gi + 1) * rowH}px` });
            const parent = group.parentHero;
            // Tướng đứng giữa nền hàng và các nút: đưa mọi thứ sau nền lên trên canvas
            [...row.root.children].forEach(c => { if (!['Image_equip_bg', 'Panel_hero_effect'].includes(c.dataset.n)) c.style.zIndex = '2'; });
            row.show('Image_black', !group.levelMet);
            row.text('Text_5', `Lv ${group.openLv} mở`);
            ['Image_camp', 'Image_level_bg', 'Text_level_num', 'Button_move'].forEach(n => row.show(n, Boolean(parent)));
            row.show('Button_add_hero', group.levelMet && !parent);
            if (parent) {
                row.img('Image_camp', uiTex(TYPE_ICONS[parent.heroType]));
                row.text('Text_level_num', `Lv${parent.level}`);
                row.click('Button_move', () => removeParent(group));
                row.click('Panel_hero_effect', () => operateParent(group));
            }
            row.click('Button_add_hero', () => operateParent(group));
            group.children.forEach((child) => {
                const i = child.childIndex;
                const hero = child.childHero;
                const bg = wrapUi(row.el(`Image_link_bg_${i}`));
                row.show(`Image_link_bg_${i}`, !hero);
                bg.show('Image_level_lock', !child.levelMet);
                bg.text('Text_level_lock', `Lv ${child.openLv} mở`);
                bg.show('Image_hero_lock', child.levelMet && !child.unlocked);
                bg.show('Button_add', child.levelMet && child.unlocked);
                if (child.canUnlockNow) bg.root.appendChild(redDot());
                row.show(`Button_move_${i}`, Boolean(hero));
                row.click(`Button_move_${i}`, () => act(
                    () => applyInherit(() => GameApi.removeResonanceInheritChild(group.position, i)), 'Không xóa được'));
                const cell = row.el(`Panel_link_hero_${i}`);
                if (hero) mountItem(cell, heroCell(hero));
                if (group.levelMet) row.click(cell, () => operateChild(group, child));
            });
            holder.appendChild(row.root);
        });
        holder.appendChild(canvas);
        list.replaceChildren(holder);
        list.scrollTop = keep;
        if (typeof spine === 'undefined') return;
        try { rowStage = new SpineStage(canvas, 640, height); } catch { return; }
        const stage = rowStage;
        inherit.groups.forEach((group, gi) => {
            if (group.parentHero) standHero(stage, group.parentHero.modelId, 91, height - (gi + 1) * rowH + 35, 0.3);
        });
    }

    data = await GameApi.getResonance();
    draw();
    if (data.capRaise) openCapRaise(data.capRaise);
    await setPage(data.playerLevel >= TOWER_LEVEL ? page : 1);
    return ui;
}

function redDot() {
    const dot = document.createElement('div');
    dot.className = 'hvu';
    dot.style.cssText = 'right:0;top:0;width:15px;height:15px;border-radius:50%;background:#ef4444;border:2px solid #fff;box-shadow:0 0 6px rgba(239,68,68,.95);z-index:3';
    return dot;
}
