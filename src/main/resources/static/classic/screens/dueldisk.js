// Classic — Duel Disk + Thẻ Quyết Đấu gốc (E4: dueldisk_pb + card_pb)
// Dựng 100% sao y bản gốc trên CSB & Lua APK:
// - Panel_dueldisk trong UIMyHeroBag (3 tab con: Giám định / Duel Disk / Sổ Tay)
// - Đủ toàn bộ popup CSB gốc: UIRule (88/89), UIDuelCardIdentify, UIDuelCardIdentifySuc,
//   UIDuelCardChoose, UIDuelCardSkill, UIDuelCardEvolution, UIDuelCardUpSuc,
//   UITipsDuelCard, UIDuelCardResolve, UIDuelDiskAtt, UIDuelDiskUpSuc, UIDuelCard, UITipsSkill.
import { itemCell, mountItem, openHvbvScreen, qualityFrame, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { playLevelUpSfx } from '../engine/audio.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshHeader, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openComicConfirmModal, openRewardModal, openRuleModal, openShopBuyModal, showRewardPopup } from '../core/confirm.js';
import { openNativeSkillTips } from './original-hero-popups.js';

const ICON_ITEM = '/classic-game/res/icon/Item/item_';
const ICON_CARD = '/classic-game/res/icon/UIDuelCard/';
const ICON_SKILL = '/classic-game/res/icon/Skill/skill_';

const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
const cardBgUrl = (q) => `${ICON_CARD}duelcard_${Math.max(1, Math.min(5, Number(q || 2)))}.png`;
const cardRankUrl = (q) => `${ICON_CARD}duelcard_rank_${Math.max(1, Math.min(5, Number(q || 2)))}.png`;
const cardRoleUrl = (icon) => `${ICON_CARD}duelcard_role_${icon}.png`;
const cardWholeUrl = (icon) => `${ICON_CARD}duelcard_whole_${icon}.png`;
const itemIconUrl = (icon) => `${ICON_ITEM}${icon}.png`;
const skillIconUrl = (icon) => icon ? `${ICON_SKILL}${icon}.png` : '';
const qualityFrameIdx = (q) => ({ 5: 6, 4: 5, 3: 4, 2: 3 }[q] || 2);
// TAB_Color (Quality + 1) cho tên thẻ/vật phẩm trên nền kem sáng
const QUALITY_COLOR_DARK = { 1: '#1b6e24', 2: '#1e4fd6', 3: '#7e22ce', 4: '#c2410c', 5: '#b91c1c' };
const QUALITY_COLOR_LIGHT = { 1: '#4ade80', 2: '#60a5fa', 3: '#d8b4fe', 4: '#fb923c', 5: '#f87171' };

// Dữ liệu gốc TAB_DuelcardEntrust & TAB_DuelcardEntrustRule (thứ tự 4 - Order: 3503 → 3502 → 3501)
const ENTRUST_PACKS = [
    {
        itemId: 3503,
        timeText: '08:00:00',
        rates: [
            { label: 'Thẻ Truyền Thuyết: 2.8%', color: '#964B12' },
            { label: 'Thẻ Sử Thi: 97.2%', color: '#641497' },
            { label: '(10 lần sẽ ra Thẻ Truyền Thuyết)', color: '#964B12' },
        ],
    },
    {
        itemId: 3502,
        timeText: '06:00:00',
        rates: [
            { label: 'Thẻ Truyền Thuyết: 5.7%', color: '#964B12' },
            { label: 'Thẻ Sử Thi: 29.4%', color: '#641497' },
            { label: 'Thẻ Ưu Tú: 64.9%', color: '#1E33AA' },
        ],
    },
    {
        itemId: 3501,
        timeText: '04:00:00',
        rates: [
            { label: 'Thẻ Sử Thi: 12.5%', color: '#641497' },
            { label: 'Thẻ Ưu Tú: 87.5%', color: '#1E33AA' },
        ],
    },
];

const SEAT_NAMES = ['Ô Giám Định thứ 1', 'Ô Giám Định thứ 2', 'Ô Đặc Quyền', 'Ô Đặc Quyền'];

// Quy tắc gốc TAB_Rule[88] & TAB_Rule[89] (TAB_Describe 3420..3432, 3894..3896)
const DUEL_RULE_88 = [
    {
        heading: 'Quy tắc',
        lines: [
            '1. Thẻ chưa giám định có thể đặt ở Ô Giám Định để giám định. Giám định cần 1 thời gian nhất định. Thời gian tùy theo phẩm chất của thẻ chưa giám định.',
            '2. Ban đầu mở 1 Ô Giám Định. Người chơi đạt đến số bậc nhất định của Duel Disk, có thể tốn lượng Kim Cương nhất định, mở khóa vĩnh viễn Ô Giám Định thứ 2.',
            '3. Ô Giám Định đặc quyền được mở khóa sau khi kích hoạt đặc quyền. Sau khi đặc quyền hết hạn, Ô Giám Định đặc quyền mất hiệu lực. Khi mất hiệu lực, nếu Ô Giám Định có Thẻ đang giám định, thì sẽ mất hiệu lực sau khi hoàn thành giám định.',
        ],
    },
];

const DUEL_RULE_89 = [
    {
        heading: 'Quy tắc',
        lines: [
            '1. Duel Disk tham gia chiến đấu với tư cách là một đơn vị chiến đấu độc lập, có thuộc tính và lực chiến riêng.',
            '2. Sau khi Duel Disk khảm thẻ mới có thể tham gia chiến đấu.',
            '3. Mỗi thẻ có kỹ năng đặc biệt riêng.',
            '4. Thứ tự khảm thẻ quyết định kỹ năng mà thẻ dành cho sẽ được thi triển trong vòng nào – Xoay vòng theo lượt 1, 2, 3, 4 của thứ tự khảm.',
            '5. Thẻ nhận được thông qua Giám Định.',
            '6. Thẻ chưa giám định có thể nhận được bằng cách dùng Vàng mua, tính năng xuất ra, sự kiện xuất ra.',
            '7. Thẻ có thể phân tách, phân tách thẻ có thể nhận nguyên liệu tăng cấp Duel Disk.',
            '8. Thuộc tính Duel Disk chia thành thuộc tính bản thân và thuộc tính kế thừa. Thuộc tính cơ bản quyết định bởi cấp độ và bậc của Duel Disk, thuộc tính kế thừa do tổng thuộc tính của đội Duel Disk ở hiện tại nhân với hệ số kế thừa thuộc tính hiện tại của Duel Disk để tính.',
            '9. Duel Disk có thể tăng cấp hoặc tăng bậc. Tăng cấp hoặc tăng bậc có thể tăng thuộc tính Duel Disk, tăng bậc còn có thể mở khóa Ô Thẻ, hoặc tăng hệ số kế thừa thuộc tính của Duel Disk.',
            '10. Sau khi người chơi đạt cấp 150, mở Dưỡng tiến hóa Kính Toái: Thẻ Truyền Thuyết tăng đến 5 sao có thể tiến hóa Kính Toái, tiến hóa Kính Toái xong được tăng hiệu quả kỹ năng Thẻ; thẻ sau khi tiến hóa tách sẽ mất thẻ tiến hóa nhưng hoàn toàn giữ lại vật liệu tiến hóa.',
        ],
    },
    {
        heading: 'Cách dùng',
        lines: [
            '1. Thẻ cài đặt Duel Disk trong túi thuộc cài mặc định, trong các lần ra trận đều có thể nhập nhanh cài đặt này.',
            '2. Trong mỗi đội hình, 4 ô Thẻ Quyết Đấu chỉ được chọn 4 Thẻ Quyết Đấu khác nhau, hơn nữa chỉ được dùng hiệu quả kỹ năng cấp cao nhất của mỗi loại Thẻ Quyết Đấu.',
        ],
    },
];

let overview = null;
let subTab = 'disk'; // 'identify' | 'disk' | 'handbook'
let wiredRoot = null;
let activeBagUi = null;
let diskFxOverlay = null;
let diskFxHost = null;

function disposeDiskFxOverlay() {
    if (diskFxOverlay) {
        try { diskFxOverlay.dispose(); } catch { /* bỏ qua */ }
        diskFxOverlay = null;
    }
    diskFxHost = null;
}

/** Chuẩn UIDuelCardChoose.lua:26-32,87-124 & DUEL_RULE_89: mỗi dòng Type chỉ giữ 1 bản cấp cao nhất (Quality > EvoLevel > Star). */
function bestOwnedCardsByType(ownedCards, pinnedId = 0) {
    const byType = new Map();
    const list = Array.isArray(ownedCards) ? ownedCards : [];
    for (const c of list) {
        if (!c) continue;
        const prev = byType.get(c.type);
        const rank = (x) => Number(x.quality || 0) * 10000 + Number(x.evoLevel || 0) * 100 + Number(x.star || 0);
        if (!prev || rank(c) > rank(prev)) {
            byType.set(c.type, c);
        }
    }
    if (pinnedId > 0) {
        const pinned = list.find((c) => c.id === pinnedId);
        if (pinned) byType.set(pinned.type, pinned);
    }
    return [...byType.values()].sort((a, b) =>
        (Number(b.id === pinnedId) - Number(a.id === pinnedId))
        || (Number(b.quality || 0) - Number(a.quality || 0))
        || (Number(b.evoLevel || 0) - Number(a.evoLevel || 0))
        || (Number(b.star || 0) - Number(a.star || 0))
        || (Number(a.type || 0) - Number(b.type || 0))
    );
}

export function cardCell(card, size = 100, { showCount = false } = {}) {
    const cell = itemCell({
        icon: cardRoleUrl(card.icon),
        quality: qualityFrameIdx(card.quality),
        count: showCount && card.ownedCount > 1 ? `×${card.ownedCount}` : '',
        stars: Math.min(5, Number(card.star || 1)),
        lv: card.evoLevel > 0 ? `+${card.evoLevel}` : '',
        size,
    });
    if (card?.locked) {
        const lk = document.createElement('span');
        lk.className = 'dd-card-lock-badge';
        lk.textContent = '🔒';
        lk.style.cssText = 'position:absolute;left:3px;top:3px;width:22px;height:22px;border-radius:6px;'
            + 'background:rgba(15,23,42,.82);border:1px solid #facc15;font-size:13px;'
            + 'display:flex;align-items:center;justify-content:center;pointer-events:none;z-index:5';
        cell.appendChild(lk);
    }
    return cell;
}

function mountBannerTitle(el, text) {
    if (!el) return;
    el.innerHTML = '';
    const d = document.createElement('div');
    d.style.cssText = 'position:absolute;inset:0;display:flex;align-items:center;justify-content:center;pointer-events:none;'
        + "font:900 34px/1.1 'HVBV-Cafeta','HVBV-UTM',sans-serif;color:#ffe978;letter-spacing:1px;"
        + 'text-shadow:-3px 0 #5a2204,3px 0 #5a2204,0 -3px #5a2204,0 3px #5a2204,0 5px 10px rgba(0,0,0,.7)';
    d.textContent = text;
    el.appendChild(d);
}

function openDuelSkillTips(card) {
    if (!card) return;
    openNativeSkillTips(
        {
            name: card.skillName || card.name,
            description: card.skillDesc || '',
            icon: card.skillIcon || 0,
            iconAvailable: Boolean(card.skillIcon),
        },
        card.skillLevel || 1,
        null
    );
}

function setSubTabVisuals(ui) {
    const panel = ui.el('Panel_dueldisk');
    if (!panel) return;
    const tabs = [
        { btn: 'Button_identify', pane: 'Panel_identify', key: 'identify', label: 'Giám định' },
        { btn: 'Button_dueldisk', pane: 'Panel_disk', key: 'disk', label: 'Duel Disk' },
        { btn: 'Button_handbook', pane: 'Panel_handbook', key: 'handbook', label: 'Sổ Tay' },
    ];
    tabs.forEach(({ btn, pane, key, label }) => {
        const b = panel.querySelector(`[data-n="${btn}"]`);
        const p = panel.querySelector(`[data-n="${pane}"]`);
        const on = subTab === key;
        if (p) p.classList.toggle('hvu-hide', !on);
        if (b) {
            b.style.zIndex = '5';
            b.style.filter = on ? 'brightness(1.22) drop-shadow(0 0 8px #ffd36b)' : 'brightness(.88)';
            const t = b.querySelector('[data-n="Text_1"]') || b.querySelector('.hvu-text');
            if (t) {
                t.textContent = label;
                t.style.width = '128px';
                t.style.left = '6px';
                t.style.justifyContent = 'center';
                t.style.color = on ? '#ffe873' : '#f3ebd8';
                t.style.textShadow = '0 2px 3px rgba(0,0,0,.85)';
            }
        }
    });
    // UIMyHeroBag.lua:1939-1953: Tab Sổ Tay ẩn nút ? (Button_question), 2 tab còn lại mở UIRule 88 / 89
    const qBtn = panel.querySelector('[data-n="Button_question"]');
    if (qBtn) {
        qBtn.style.zIndex = '5';
        qBtn.classList.toggle('hvu-hide', subTab === 'handbook');
    }

    // Chấm đỏ I8 cho tab Giám định (có gói thẻ trong túi) & tab Duel Disk (đủ nguyên liệu tăng cấp / đột phá)
    const setTabDot = (btnName, cls, show) => {
        const b = panel.querySelector(`[data-n="${btnName}"]`);
        if (!b) return;
        let dot = b.querySelector(`.${cls}`);
        if (!dot) {
            dot = document.createElement('span');
            dot.className = cls;
            dot.style.cssText = 'position:absolute;right:4px;top:4px;width:13px;height:13px;border-radius:50%;'
                + 'background:#ef4444;border:2px solid #fff;box-shadow:0 0 6px rgba(239,68,68,.95);pointer-events:none;z-index:9';
            b.appendChild(dot);
        }
        dot.style.display = show ? 'block' : 'none';
    };
    const hasPackInBag = (overview?.packs || []).some((pk) => Number(pk.owned || 0) > 0);
    const costs = overview?.actionCost || [];
    const canUpgradeNow = Boolean(overview && (overview.canLevelUp || overview.canBreakthrough) && costs.length > 0
        && costs.every((c) => Number(c.owned || 0) >= Number(c.required || 0)));
    setTabDot('Button_identify', 'dd-tab-id-dot', hasPackInBag);
    setTabDot('Button_dueldisk', 'dd-tab-up-dot', canUpgradeNow);
}

// ============================================================================
// 1. TAB DUEL DISK CHÍNH (Panel_disk — UIMyHeroBag.lua:2093-2321)
// ============================================================================
function renderDiskMain(ui) {
    const d = overview;
    const pane = ui.el('Panel_disk');
    if (!pane || !d) return;
    const q = (n) => pane.querySelector(`[data-n="${n}"]`);

    const attTpl = q('Panel_basic_att');
    if (attTpl) attTpl.classList.add('hvu-hide');

    // Hiệu ứng Spine gốc uieffect_195 (UIMyHeroBag.lua:2098-2107): animation_1 & animation_3 trên thân Duel Disk
    if (diskFxHost !== pane) {
        disposeDiskFxOverlay();
        diskFxOverlay = createUiSpineOverlay(pane, 2, 1.0);
        diskFxHost = pane;
        if (diskFxOverlay) {
            const pMax = q('Panel_max_effect');
            const pDisk = q('Panel_dueldisk_effect');
            const cxMax = pMax ? (parseFloat(pMax.style.left) || 310) + (parseFloat(pMax.style.width) || 100) / 2 : 360;
            const cyMax = pMax ? (parseFloat(pMax.style.bottom) || 740) + (parseFloat(pMax.style.height) || 100) / 2 : 790;
            const cxDisk = pDisk ? (parseFloat(pDisk.style.left) || 310) + (parseFloat(pDisk.style.width) || 100) / 2 : 360;
            const cyDisk = pDisk ? (parseFloat(pDisk.style.bottom) || 740) + (parseFloat(pDisk.style.height) || 100) / 2 : 790;
            diskFxOverlay.play(195, cxMax, cyMax, { anim: 'animation_1', loop: true, scale: 1.0, z: 1, tag: 'disk_max' });
            diskFxOverlay.play(195, cxDisk, cyDisk, { anim: 'animation_3', loop: true, scale: 1.0, z: 2, tag: 'disk_core' });
        }
    }
    const bubble = q('Image_bubble_bg');
    if (bubble) {
        const nextG = (d.grades || []).find((g) => g.grade === d.grade + 1);
        const showBubble = d.canBreakthrough && nextG && nextG.inheritPct > d.inheritPct;
        bubble.classList.toggle('hvu-hide', !showBubble);
        bubble.style.left = '164px';
        bubble.style.bottom = '280px';
        if (showBubble) {
            const bt = bubble.querySelector('[data-n="Text_bubble_inherit_num"]');
            if (bt) bt.textContent = `+${nextG.inheritPct - d.inheritPct}%`;
        }
    }

    const powerEl = q('Text_zhanli');
    if (powerEl) ui.text(powerEl, String(d.combatPower || 0));

    const lvNum = q('Text_duel_level_num');
    if (lvNum) {
        lvNum.textContent = `${d.level}/${d.maxLevelForGrade}`;
        lvNum.style.left = '178px';
        lvNum.style.width = '88px';
    }
    const clsNum = q('Text_duel_class_num');
    if (clsNum) {
        clsNum.textContent = `Bậc ${d.grade}`;
        clsNum.style.left = '412px';
        clsNum.style.width = '112px';
    }
    const chgBtn = q('Button_change_class');
    if (chgBtn) {
        const t = chgBtn.querySelector('[data-n="Text_18"]');
        if (t) {
            t.textContent = 'Tổng bậc';
            t.style.left = '4px';
            t.style.width = '74px';
            t.style.fontSize = '15px';
            t.style.justifyContent = 'flex-start';
            t.style.color = '#3b2009';
            t.style.textShadow = 'none';
        }
        chgBtn.classList.add('hvu-clickable');
        chgBtn.style.pointerEvents = 'auto';
        chgBtn.onclick = (ev) => { ev.stopPropagation(); openGradeOverviewPopup(); };
    }

    const shifaTxt = q('Text_shifa');
    if (shifaTxt) {
        shifaTxt.textContent = 'Điều chỉnh\nkỹ năng';
        shifaTxt.classList.add('hvu-wrap');
        shifaTxt.style.left = '20px';
        shifaTxt.style.width = '136px';
        shifaTxt.style.height = '42px';
        shifaTxt.style.bottom = '544px';
        shifaTxt.style.fontSize = '15px';
        shifaTxt.style.lineHeight = '1.15';
        shifaTxt.style.textAlign = 'center';
        shifaTxt.style.justifyContent = 'center';
        shifaTxt.style.whiteSpace = 'pre-line';
        shifaTxt.style.color = '#3b2009';
        shifaTxt.style.textShadow = 'none';
    }

    const attList = q('ListView_deul_att');
    if (attList && attTpl) {
        attList.innerHTML = '';
        attList.style.flexDirection = 'row';
        attList.style.flexWrap = 'wrap';
        attList.style.gap = '4px 12px';
        [
            ['HP:', d.hp, 2],
            ['Công:', d.atk, 3],
            ['Thủ:', d.def, 4],
            ['Tốc:', d.spd, 5],
        ].forEach(([lbl, val, ic]) => {
            const r = attTpl.cloneNode(true);
            r.classList.remove('hvu-hide');
            r.style.position = 'relative';
            r.style.left = '';
            r.style.bottom = '';
            r.style.width = '198px';
            r.style.height = '44px';
            const img = r.querySelector('[data-n="Image_att_type"]');
            if (img) img.style.backgroundImage = `url('${uiTex(`icon_uiattribute_attribute_${ic}.png`)}')`;
            const nm = r.querySelector('[data-n="Text_basic_name"]');
            if (nm) nm.textContent = lbl;
            const num = r.querySelector('[data-n="Text_basic_num"]');
            if (num) num.textContent = fmt(val);
            attList.appendChild(r);
        });
    }

    const inhNum = q('Text_inherit_num');
    if (inhNum) {
        inhNum.textContent = `${d.inheritPct}%`;
        inhNum.style.left = '178px';
        inhNum.style.width = '58px';
        inhNum.style.color = '#b45309';
        inhNum.style.fontWeight = '900';
        inhNum.style.textShadow = 'none';
    }
    const inhTips = q('Text_inherit_tips');
    if (inhTips) {
        inhTips.textContent = `(Kế thừa ${d.inheritPct}% thuộc tính đội hình đầu hiệp)`;
        inhTips.classList.add('hvu-wrap');
        inhTips.style.left = '244px';
        inhTips.style.bottom = '226px';
        inhTips.style.width = '432px';
        inhTips.style.height = '48px';
        inhTips.style.fontSize = '14px';
        inhTips.style.lineHeight = '1.2';
    }

    // 4 Ô Thẻ trên thân Duel Disk (UIMyHeroBag.lua:2241-2320)
    (d.holes || []).forEach((h) => {
        const idx = h.hole;
        const slot = q(`Panel_slot_${idx}`);
        if (slot) {
            slot.classList.add('hvu-clickable');
            slot.style.pointerEvents = 'auto';
            const act = slot.querySelector('[data-n="Image_activate"]');
            const pCard = slot.querySelector('[data-n="Panel_card"]');
            const lock = slot.querySelector('[data-n="Image_lock"]');
            const lockTxt = slot.querySelector('[data-n="Text_5"]');
            const plusBtn = slot.querySelector('[data-n="Button_puls"]');
            const cardBg = slot.querySelector('[data-n="Image_card_bg"]');

            if (act) act.classList.toggle('hvu-hide', !h.card);
            if (lock) lock.classList.toggle('hvu-hide', h.unlocked);
            if (lockTxt) lockTxt.textContent = `Bậc ${h.unlockGrade} mở khóa`;

            pCard?.querySelector('.dd-slot-card')?.remove();
            if (h.card && pCard) {
                if (plusBtn) plusBtn.classList.add('hvu-hide');
                if (cardBg) cardBg.classList.add('hvu-hide');
                const cell = cardCell(h.card, 108);
                cell.classList.add('dd-slot-card');
                cell.style.left = '1px';
                cell.style.top = '1px';
                pCard.appendChild(cell);
            } else {
                if (cardBg) cardBg.classList.remove('hvu-hide');
                if (plusBtn) {
                    plusBtn.classList.toggle('hvu-hide', !h.unlocked);
                    plusBtn.style.backgroundSize = '58% 58%';
                    plusBtn.style.backgroundPosition = 'center';
                    plusBtn.onclick = (ev) => {
                        ev.stopPropagation();
                        if (!h.unlocked) { showToast(`Duel Disk bậc ${h.unlockGrade} mở`, true); return; }
                        openCardChoosePopup(idx, () => reloadDuelDisk(ui));
                    };
                }
            }
            // UIMyHeroBag.lua:2241-2251: ô đã khảm mở UIDuelCardEvolution (Tăng sao / Tiến hóa / Đổi), ô trống mở UIDuelCardChoose
            slot.onclick = (ev) => {
                ev.stopPropagation();
                if (!h.unlocked) {
                    showToast(`Duel Disk bậc ${h.unlockGrade} mở`, true);
                    return;
                }
                if (h.card) {
                    openCardEvolutionPopup(h.card, { holeIndex: idx, onChanged: () => reloadDuelDisk(ui) });
                } else {
                    openCardChoosePopup(idx, () => reloadDuelDisk(ui));
                }
            };
        }

        // 4 Ô Kỹ năng bên dưới thân Duel Disk (Image_duel_skill_1..4)
        const skBox = q(`Image_duel_skill_${idx}`);
        const nameBg = q(`Image_skill_name_bg_${idx}`);
        const nameTxt = nameBg?.querySelector('[data-n="Text_skill_name"]');
        if (skBox) {
            skBox.classList.add('hvu-clickable');
            skBox.style.pointerEvents = 'auto';
            const blk = skBox.querySelector('[data-n="Image_duel_black"]');
            const skIcon = skBox.querySelector('[data-n="Image_skill_icon"]') || skBox.querySelector('[data-n="Image_skill"]');
            const clsIc = skBox.querySelector('[data-n="Image_class"]');
            const clsNumTxt = skBox.querySelector('[data-n="Text_class_num"]');
            const noName = skBox.querySelector('[data-n="Text_no_name"]');
            if (noName) noName.classList.toggle('hvu-hide', !h.unlocked || Boolean(h.card));
            if (h.card) {
                skBox.style.backgroundImage = `url('${qualityFrame(qualityFrameIdx(h.card.quality))}')`;
                if (blk) blk.classList.add('hvu-hide');
                if (skIcon) {
                    skIcon.classList.remove('hvu-hide');
                    const url = h.card.skillIcon ? skillIconUrl(h.card.skillIcon) : cardRoleUrl(h.card.icon);
                    skIcon.style.backgroundImage = `url('${url}')`;
                }
                if (clsIc) clsIc.classList.remove('hvu-hide');
                if (clsNumTxt) clsNumTxt.textContent = String(h.card.skillLevel || 1);
                skBox.onclick = (ev) => {
                    ev.stopPropagation();
                    openDuelCardTipsPopup(h.card, { holeIndex: idx, onChanged: () => reloadDuelDisk(ui) });
                };
            } else {
                skBox.style.backgroundImage = `url('${qualityFrame(0)}')`;
                if (blk) blk.classList.toggle('hvu-hide', h.unlocked);
                if (skIcon) skIcon.classList.add('hvu-hide');
                if (clsIc) clsIc.classList.add('hvu-hide');
                skBox.onclick = (ev) => {
                    ev.stopPropagation();
                    if (!h.unlocked) { showToast(`Duel Disk bậc ${h.unlockGrade} mở`, true); return; }
                    openCardChoosePopup(idx, () => reloadDuelDisk(ui));
                };
            }
        }
        if (nameTxt) {
            nameTxt.textContent = h.card ? h.card.skillName : (h.unlocked ? 'Không' : `Bậc ${h.unlockGrade} mở khóa`);
            nameTxt.style.display = 'block';
            nameTxt.style.left = '8px';
            nameTxt.style.width = '124px';
            nameTxt.style.bottom = '8px';
            nameTxt.style.textAlign = 'center';
            nameTxt.style.fontSize = '15px';
            nameTxt.style.fontWeight = '800';
            nameTxt.style.color = '#3b2009';
            nameTxt.style.textShadow = 'none';
            nameTxt.style.overflow = 'hidden';
            nameTxt.style.textOverflow = 'ellipsis';
            nameTxt.style.whiteSpace = 'nowrap';
        }
    });

    const sortBtn = q('Button_refresh_1');
    if (sortBtn) {
        sortBtn.classList.add('hvu-clickable');
        sortBtn.style.pointerEvents = 'auto';
        sortBtn.onclick = (ev) => { ev.stopPropagation(); openSkillOrderPopup(() => reloadDuelDisk(ui)); };
    }

    // Khu Nâng cấp / Tiến bậc dưới cùng (Panel_revive)
    const rev = q('Panel_revive');
    const maxTxt = q('Text_max');
    const isMax = !d.canLevelUp && !d.canBreakthrough;
    if (rev) {
        rev.classList.toggle('hvu-hide', isMax);
        rev.style.zIndex = '12';
    }
    if (maxTxt) {
        maxTxt.classList.toggle('hvu-hide', !isMax);
        maxTxt.style.zIndex = '12';
        maxTxt.textContent = `Đã đạt cấp & bậc tối đa (Lv.${d.maxLevel} • Bậc ${d.maxGrade})`;
    }
    if (!isMax && rev) {
        const costs = d.actionCost || [];
        for (let i = 1; i <= 2; i++) {
            const box = rev.querySelector(`[data-n="Image_disk_cost_${i}"]`);
            const c = costs[i - 1];
            if (!box) continue;
            box.classList.toggle('hvu-hide', !c);
            if (!c) continue;
            const ic = box.querySelector('[data-n="Image_item"]');
            const num = box.querySelector('[data-n="Text_num"]');
            if (ic) {
                ic.style.width = '46px';
                ic.style.height = '46px';
                ic.style.left = '-12px';
                ic.style.bottom = '-8px';
                ic.style.backgroundImage = `url('${itemIconUrl(c.icon || c.itemId)}')`;
                ic.title = c.name;
            }
            if (num) {
                num.textContent = `${fmtCompact(c.owned)}/${fmtCompact(c.required)}`;
                num.style.color = c.owned >= c.required ? '#00ff05' : '#ff221d';
                num.style.left = '40px';
                num.style.width = '136px';
                num.style.fontSize = '18px';
                num.style.justifyContent = 'center';
            }
        }
        const actBtn = rev.querySelector('[data-n="Button_deul_revive"]');
        const actTxt = actBtn?.querySelector('[data-n="Text_deul_revive"]');
        if (actTxt) {
            actTxt.textContent = d.canBreakthrough ? 'Tiến bậc' : 'Tăng cấp';
            actTxt.style.width = '140px';
            actTxt.style.left = '11px';
            actTxt.style.justifyContent = 'center';
        }
        if (actBtn) {
            actBtn.classList.add('hvu-clickable');
            actBtn.style.pointerEvents = 'auto';
            actBtn.style.zIndex = '14';
            actBtn.onclick = (ev) => {
                ev.stopPropagation();
                withActionLock(async () => {
                    try {
                        if (d.canBreakthrough) {
                            const prev = { ...d };
                            const res = await GameApi.breakthroughOriginalDuelDisk();
                            overview = res.overview;
                            playLevelUpSfx(true);
                            await refreshState();
                            renderAll(ui);
                            openBreakthroughSuccessPopup(prev, overview);
                        } else {
                            const res = await GameApi.levelUpOriginalDuelDisk(1);
                            overview = res.overview;
                            playLevelUpSfx(false);
                            showToast(res.message);
                            await refreshState();
                            renderAll(ui);
                        }
                    } catch (err) {
                        showToast(err.message || 'Không thể nâng cấp Duel Disk', true);
                    }
                });
            };
        }
    }
}

// ============================================================================
// 2. TAB GIÁM ĐỊNH THẺ (Panel_identify — UIMyHeroBag.lua:1956-2091)
//    Bấm vào bất kỳ ghế nào mở popup gốc UIDuelCardIdentify → UIDuelCardIdentifySuc
// ============================================================================
function renderIdentifyTab(ui) {
    const d = overview;
    const pane = ui.el('Panel_identify');
    if (!pane || !d) return;

    const rechBtn = pane.querySelector('[data-n="Button_deul_recharge"]');
    if (rechBtn) rechBtn.classList.add('hvu-hide');

    const totalPacks = (d.packs || []).reduce((s, p) => s + Number(p.owned || 0), 0);

    for (let s = 1; s <= 4; s++) {
        const seatEl = pane.querySelector(`[data-n="Panel_identify_seat_${s}"]`);
        if (!seatEl) continue;

        const titleEl = seatEl.querySelector('[data-n="Text_seat_name"]');
        if (titleEl) {
            titleEl.textContent = SEAT_NAMES[s - 1];
            titleEl.style.width = '196px';
            titleEl.style.left = '63px';
            titleEl.style.justifyContent = 'center';
            titleEl.style.fontSize = '18px';
        }
        const imgPlus = seatEl.querySelector('[data-n="Image_plus_card"]');
        const imgLock = seatEl.querySelector('[data-n="Image_lock"]');
        const imgUnlock = seatEl.querySelector('[data-n="Image_unlock"]');
        const canPlus = seatEl.querySelector('[data-n="Text_can_plus"]');
        const lastNum = seatEl.querySelector('[data-n="Text_last_num"]');
        const canUnlock = seatEl.querySelector('[data-n="Text_can_unlock"]');
        const rechUnlock = seatEl.querySelector('[data-n="Text_recharge_unlock"]');
        const plus = seatEl.querySelector('[data-n="Panel_plus"]');

        if (imgPlus) imgPlus.classList.remove('hvu-hide');
        if (imgLock) imgLock.classList.add('hvu-hide');
        if (imgUnlock) imgUnlock.classList.add('hvu-hide');
        if (lastNum) lastNum.textContent = '';
        if (canUnlock) canUnlock.textContent = '';
        if (rechUnlock) rechUnlock.textContent = '';
        if (canPlus) {
            canPlus.textContent = totalPacks > 0 ? `Có thể đặt vào (${totalPacks} gói)` : 'Có thể đặt vào';
            canPlus.style.width = '220px';
            canPlus.style.left = '51px';
            canPlus.style.justifyContent = 'center';
            canPlus.style.color = '#ffe873';
        }
        // Dọn icon tự chèn trước đó (nếu có), giữ đúng cấu trúc Image_plus_card gốc trong Panel_plus
        if (plus) {
            plus.querySelectorAll('.dd-seat-extra').forEach((n) => n.remove());
            plus.classList.add('hvu-clickable');
            plus.style.pointerEvents = 'auto';
        }

        const openIdentify = (ev) => {
            ev.stopPropagation();
            openCardIdentifyPopup(s, ui);
        };
        seatEl.classList.add('hvu-clickable');
        seatEl.style.pointerEvents = 'auto';
        seatEl.onclick = openIdentify;
        if (plus) plus.onclick = openIdentify;
    }
}

// ============================================================================
// 2B. POPUP CHỌN GÓI GIÁM ĐỊNH (UIDuelCardIdentify CSB gốc — UIDuelCardIdentify.lua)
// ============================================================================
async function openCardIdentifyPopup(seatIndex, bagUi) {
    const ui = await openHvbvScreen('UIDuelCardIdentify');
    const panelLine = ui.el('Panel_line');
    if (panelLine) panelLine.style.overflow = 'hidden';

    const packs = overview?.packs || [];
    let selectedIdx = 0;

    const selectPack = (idx) => {
        selectedIdx = idx;
        const cfg = ENTRUST_PACKS[idx];
        for (let i = 1; i <= 3; i++) {
            const cardEl = ui.el(`Panel_card_${i}`);
            const light = cardEl?.querySelector('[data-n="Image_light"]');
            if (light) light.classList.toggle('hvu-hide', i - 1 !== idx);
        }
        const timeEl = ui.el('Text_time_identify');
        if (timeEl) {
            timeEl.textContent = cfg.timeText;
            timeEl.style.width = '140px';
        }
        for (let i = 1; i <= 3; i++) {
            const pr = ui.el(`Text_probably_${i}`);
            if (!pr) continue;
            const r = cfg.rates[i - 1];
            if (r) {
                if (cfg.itemId === 3503 && i === 3) {
                    const left = Math.max(1, 10 - Number(overview?.atemPityCount || 0));
                    pr.textContent = `(Còn ${left} lần chắc chắn ra Thẻ Truyền Thuyết)`;
                } else {
                    pr.textContent = r.label;
                }
                pr.style.color = r.color;
                pr.style.textShadow = 'none';
                pr.style.fontWeight = '700';
                pr.style.width = i === 3 ? '380px' : '228px';
                pr.style.fontSize = '18px';
            } else {
                pr.textContent = '';
            }
        }
    };

    const refreshPackCards = () => {
        const curPacks = overview?.packs || packs;
        for (let i = 1; i <= 3; i++) {
            const cfg = ENTRUST_PACKS[i - 1];
            const pack = curPacks.find((p) => p.itemId === cfg.itemId);
            const cardEl = ui.el(`Panel_card_${i}`);
            if (!cardEl || !pack) continue;
            cardEl.classList.add('hvu-clickable');
            cardEl.style.pointerEvents = 'auto';

            const slot = cardEl.querySelector('[data-n="Panel_item"]');
            if (slot) {
                mountItem(slot, itemCell({
                    icon: itemIconUrl(pack.icon || pack.itemId),
                    quality: qualityFrameIdx(pack.quality),
                    count: pack.owned > 0 ? String(pack.owned) : '0',
                    size: 108,
                }));
            }
            const nm = cardEl.querySelector('[data-n="Text_card_name"]');
            if (nm) {
                nm.textContent = pack.name;
                nm.style.left = '12px';
                nm.style.width = '176px';
                nm.style.justifyContent = 'center';
                nm.style.textAlign = 'center';
                nm.style.fontSize = '16px';
                nm.style.color = QUALITY_COLOR_DARK[pack.quality] || '#3b2009';
                nm.style.textShadow = 'none';
                nm.style.fontWeight = '800';
            }
            const buyBtn = cardEl.querySelector('[data-n="Button_buy"]');
            if (buyBtn) {
                const isGoldRelic = cfg.itemId === 3501;
                const dailyLimit = Number(overview?.relicPackDailyLimit || 12);
                const boughtToday = Number(overview?.relicPackBoughtToday || 0);
                const goldRem = Math.max(0, dailyLimit - boughtToday);
                const goldPrice = Number(overview?.relicPackGoldPrice || 1800000);
                // Chuẩn UIDuelCardIdentify.lua:87 (TAB_SimpleShop[3501]): gói 3501 cho mua bằng Vàng (1.8M Vàng, 12/ngày); gói 3502/3503 giữ KC Q13
                buyBtn.classList.toggle('hvu-hide', pack.owned > 0 && !(isGoldRelic && goldRem > 0));
                const bt = buyBtn.querySelector('[data-n="Text_buy"]');
                if (bt) {
                    bt.textContent = isGoldRelic && goldRem > 0 ? 'Mua Vàng' : `${pack.quickBuyGems} KC`;
                    bt.style.width = '110px';
                    bt.style.left = '6px';
                    bt.style.justifyContent = 'center';
                    bt.style.fontSize = '16px';
                }
                buyBtn.onclick = (ev) => {
                    ev.stopPropagation();
                    selectPack(i - 1);
                    if (isGoldRelic && goldRem > 0) {
                        withActionLock(async () => {
                            const qty = await openShopBuyModal({
                                name: pack.name || 'Thẻ Di Tích',
                                icon: itemIconUrl(pack.icon || 3501),
                                quality: pack.quality || 2,
                                unitPrice: goldPrice,
                                currencyIcon: itemIconUrl(8001),
                                currencyName: 'Vàng',
                                balance: Number(state.data?.profile?.gold || 0),
                                minQty: 1,
                                maxQty: goldRem,
                                stockText: `Giới hạn ngày: ${boughtToday}/${dailyLimit} (còn ${goldRem})`,
                            });
                            if (!qty || qty <= 0) return;
                            try {
                                const res = await GameApi.buyOriginalDuelRelicPack(qty);
                                overview = res.overview;
                                await refreshState();
                                refreshPackCards();
                                if (bagUi) renderAll(bagUi);
                                showToast(res.message || `Đã mua ${qty}× Thẻ Di Tích!`);
                                await showRewardPopup(res, {
                                    title: 'MUA THẺ DI TÍCH',
                                    fallbackItems: [{ itemId: pack.itemId || 3501, name: pack.name || 'Thẻ Di Tích', icon: itemIconUrl(pack.icon || 3501), quality: pack.quality || 2, count: qty }],
                                });
                            } catch (err) {
                                showToast(err.message || 'Không mua được Thẻ Di Tích', true);
                            }
                        });
                    } else {
                        doIdentify();
                    }
                };
            }
            cardEl.onclick = (ev) => { ev.stopPropagation(); selectPack(i - 1); };
        }
    };

    const doIdentify = () => {
        const cfg = ENTRUST_PACKS[selectedIdx];
        withActionLock(async () => {
            try {
                const res = await GameApi.identifyOriginalDuelPack(seatIndex, cfg.itemId);
                overview = res.overview;
                await refreshState();
                ui.close();
                if (bagUi) renderAll(bagUi);
                if (res.resultCard) {
                    openCardIdentifySuccessPopup(res.resultCard, bagUi);
                } else {
                    showToast(res.message);
                }
            } catch (err) {
                showToast(err.message || 'Giám định thất bại', true);
            }
        });
    };

    const sureTxt = ui.el('Text_sure');
    if (sureTxt) {
        sureTxt.textContent = 'Bắt đầu giám định';
        sureTxt.style.left = '6px';
        sureTxt.style.width = '150px';
        sureTxt.style.justifyContent = 'center';
        sureTxt.style.fontSize = '17px';
    }
    ui.click('Button_sure', doIdentify);
    refreshPackCards();
    selectPack(0);
}

// ============================================================================
// 2C. POPUP GIÁM ĐỊNH THÀNH CÔNG (UIDuelCardIdentifySuc CSB gốc)
// ============================================================================
async function openCardIdentifySuccessPopup(card, bagUi) {
    const ui = await openHvbvScreen('UIDuelCardIdentifySuc');
    mountBannerTitle(ui.el('Panel_advup_effect'), 'GIÁM ĐỊNH THÀNH CÔNG');

    // Ẩn Text_des chữ Hoa dư (减速冰冻) trong CSB gốc
    ui.hide('Text_des');

    const imgCard = ui.el('Image_card');
    if (imgCard) imgCard.style.backgroundImage = `url('${cardBgUrl(card.quality)}')`;
    const imgRole = ui.el('Image_card_role');
    if (imgRole) imgRole.style.backgroundImage = `url('${cardRoleUrl(card.icon)}')`;
    const imgRank = ui.el('Image_rank');
    if (imgRank) imgRank.style.backgroundImage = `url('${cardRankUrl(card.quality)}')`;

    const nm = ui.el('Text_card_name');
    if (nm) {
        nm.textContent = card.name;
        nm.style.left = '4px';
        nm.style.width = '152px';
        nm.style.justifyContent = 'center';
        nm.style.fontSize = card.name.length > 16 ? '15px' : '18px';
    }
    const des = ui.el('Text_card_des');
    if (des) {
        des.textContent = `Đặc tính: ${card.features || 'Kỹ năng chủ động'}`;
        des.style.left = '4px';
        des.style.width = '168px';
        des.style.justifyContent = 'center';
        des.style.fontSize = '15px';
        des.style.color = '#3b2009';
        des.style.textShadow = 'none';
        des.style.fontWeight = '700';
    }

    const tClose = ui.el('Text_close');
    if (tClose) { tClose.textContent = 'Đóng'; tClose.style.left = '8px'; tClose.style.width = '146px'; tClose.style.justifyContent = 'center'; }
    const tGo = ui.el('Text_go');
    if (tGo) { tGo.textContent = 'Đến xem'; tGo.style.left = '8px'; tGo.style.width = '146px'; tGo.style.justifyContent = 'center'; }

    ui.click('Button_close', () => ui.close());
    ui.click('Button_go', () => {
        ui.close();
        subTab = 'disk';
        if (bagUi) renderAll(bagUi);
    });
}

// ============================================================================
// 3. TAB SỔ TAY THẺ QUYẾT ĐẤU (Panel_handbook — UIMyHeroBag.lua:2323-2449)
// ============================================================================
function renderHandbookTab(ui) {
    const d = overview;
    const pane = ui.el('Panel_handbook');
    if (!pane || !d) return;

    const list = pane.querySelector('[data-n="ListView_handbook"]');
    const groupTpl = pane.querySelector('[data-n="Panel_list_deul"]');
    const cardTpl = pane.querySelector('[data-n="Panel_deul_card"]');
    if (!list || !groupTpl || !cardTpl) return;

    groupTpl.classList.add('hvu-hide');
    cardTpl.classList.add('hvu-hide');
    list.innerHTML = '';
    list.style.flexDirection = 'column';
    list.style.flexWrap = 'nowrap';
    list.style.gap = '14px';
    list.style.padding = '8px 0 24px';

    // TAB_Describe 3408..3411: Thẻ Truyền Thuyết / Thẻ Sử Thi / Thẻ Tốt
    const groups = [
        { title: 'Thẻ Truyền Thuyết', match: (f) => f.baseQuality >= 4 },
        { title: 'Thẻ Sử Thi', match: (f) => f.baseQuality === 3 },
        { title: 'Thẻ Tốt', match: (f) => f.baseQuality <= 2 },
    ];

    groups.forEach((grp) => {
        const fams = (d.handbook || []).filter(grp.match);
        if (!fams.length) return;

        const sec = document.createElement('div');
        sec.className = 'hvu';
        sec.style.cssText = 'position:relative;width:652px;height:auto;display:flex;flex-direction:column;gap:10px';

        const header = document.createElement('div');
        header.className = 'hvu hvu-text';
        header.style.cssText = `position:relative;width:652px;height:38px;justify-content:center;background:url('${uiTex('ui_myherobag_14.png')}') center/500px 33px no-repeat;font-size:21px;font-weight:800;color:#ffe9a6;text-shadow:0 2px 4px #000`;
        header.textContent = `${grp.title} (${fams.filter((f) => f.discovered).length}/${fams.length})`;
        sec.appendChild(header);

        const grid = document.createElement('div');
        grid.style.cssText = 'display:grid;grid-template-columns:repeat(3,202px);justify-content:center;gap:12px 10px;padding:0 8px';

        fams.forEach((fam) => {
            const card = cardTpl.cloneNode(true);
            card.classList.remove('hvu-hide');
            card.classList.add('hvu-clickable');
            card.style.position = 'relative';
            card.style.left = '';
            card.style.bottom = '';
            card.style.width = '202px';
            card.style.height = '294px';
            card.style.pointerEvents = 'auto';
            card.style.filter = fam.discovered ? '' : 'grayscale(.68) brightness(.82)';

            const q = (n) => card.querySelector(`[data-n="${n}"]`);
            const dispQ = fam.highestEvo > 0 ? 5 : fam.baseQuality;
            const bg = q('Image_bg');
            if (bg) bg.style.backgroundImage = `url('${cardBgUrl(dispQ)}')`;
            const rate = q('Image_rate');
            if (rate) rate.style.backgroundImage = `url('${cardRankUrl(dispQ)}')`;
            const img = q('Image_card');
            if (img) img.style.backgroundImage = `url('${cardRoleUrl(fam.icon)}')`;

            const nm = q('Text_card_name');
            if (nm) {
                nm.textContent = fam.name;
                nm.style.display = 'block';
                nm.style.left = '4px';
                nm.style.width = '167px';
                nm.style.textAlign = 'center';
                nm.style.fontSize = '16px';
                nm.style.overflow = 'hidden';
                nm.style.textOverflow = 'ellipsis';
                nm.style.whiteSpace = 'nowrap';
            }
            const sk = q('Text_skill');
            if (sk) {
                sk.textContent = `Đặc tính: ${fam.features || '—'}`;
                sk.style.display = 'block';
                sk.style.left = '4px';
                sk.style.width = '165px';
                sk.style.textAlign = 'center';
                sk.style.fontSize = '14px';
                sk.style.fontWeight = '700';
                sk.style.color = '#3b2009';
                sk.style.textShadow = 'none';
                sk.style.overflow = 'hidden';
                sk.style.textOverflow = 'ellipsis';
                sk.style.whiteSpace = 'nowrap';
            }
            // UIMyHeroBag.lua:2342: Sổ Tay hiển thị bản 5★
            for (let st = 1; st <= 5; st++) {
                const sEl = q(`Image_star_${st}`);
                if (sEl) sEl.classList.toggle('hvu-hide', st > 5);
            }

            // UIMyHeroBag.lua:2447: click thẻ trong Sổ Tay luôn mở UIDuelCard gốc thuần
            card.onclick = (ev) => {
                ev.stopPropagation();
                openHandbookCardPopup(fam);
            };
            grid.appendChild(card);
        });
        sec.appendChild(grid);
        list.appendChild(sec);
    });
}

// ============================================================================
// 4. POPUP CHỌN / GẮN THẺ (UIDuelCardChoose CSB gốc — UIDuelCardChoose.lua)
// ============================================================================
async function openCardChoosePopup(holeIndex, onChanged) {
    if (!overview) {
        try { overview = await GameApi.getOriginalDuelDisk(); } catch { /* bỏ qua */ }
    }
    const ui = await openHvbvScreen('UIDuelCardChoose');
    const tpl = ui.el('Panel_card');
    const list = ui.el('ListView_cards');
    const chooseList = ui.el('ListView_choose');
    const chooseTpl = ui.el('Panel_choose');
    const textTpl = ui.el('Panel_text');
    [tpl, chooseTpl, textTpl].forEach((e) => e && e.classList.add('hvu-hide'));
    const panelLine = ui.el('Panel_line');
    if (panelLine) panelLine.style.overflow = 'hidden';

    const hole = (overview?.holes || []).find((h) => h.hole === holeIndex);
    const putonId = hole?.card?.id || 0;
    // Chuẩn UIDuelCardChoose.lua:26-32,87-124: mỗi dòng Type chỉ hiển thị bản cấp cao nhất
    const cards = bestOwnedCardsByType(overview?.ownedCards || [], putonId);
    let selectedId = putonId || (cards[0]?.id || 0);

    ui.text('Text_tips', 'Chọn lại có thể hủy chọn thẻ, bấm vào thẻ đang chọn để xem chi tiết');
    const tipsEl = ui.el('Text_tips');
    if (tipsEl) { tipsEl.style.width = '610px'; tipsEl.style.fontSize = '17px'; }
    ui.show('Image_no_list', cards.length === 0);

    const chooseEmptyTxt = ui.el('Panel_action')?.querySelector(':scope > [data-n="Text_no"]');
    const renderSelected = () => {
        const picked = cards.find((c) => c.id === selectedId) || null;
        if (chooseList) chooseList.innerHTML = '';
        if (chooseEmptyTxt) ui.show(chooseEmptyTxt, !picked);
        if (picked && chooseList && chooseTpl) {
            const box = chooseTpl.cloneNode(true);
            box.classList.remove('hvu-hide');
            box.style.position = 'relative';
            box.style.left = '';
            box.style.bottom = '';
            const itemSlot = box.querySelector('[data-n="Panel_choose_item"]');
            if (itemSlot) {
                mountItem(itemSlot, cardCell(picked, 108));
                itemSlot.classList.add('hvu-clickable');
                itemSlot.style.pointerEvents = 'auto';
                itemSlot.onclick = (ev) => {
                    ev.stopPropagation();
                    openDuelCardTipsPopup(picked, { holeIndex, onChanged });
                };
            }
            const skSlot = box.querySelector('[data-n="Panel_skill"]');
            if (skSlot) {
                mountItem(skSlot, itemCell({
                    icon: picked.skillIcon ? skillIconUrl(picked.skillIcon) : cardRoleUrl(picked.icon),
                    quality: qualityFrameIdx(picked.quality),
                    size: 76,
                }));
            }
            const nm = box.querySelector('[data-n="Text_name_level"]');
            if (nm) {
                nm.textContent = `${picked.skillName || picked.name} Lv.${picked.skillLevel || 1}`;
                nm.style.width = '340px';
            }
            const tp = box.querySelector('[data-n="Text_type_name"]');
            if (tp) { tp.textContent = 'Kỹ năng chủ động'; tp.style.width = '200px'; }
            const tList = box.querySelector('[data-n="ListView_text"]');
            if (tList) {
                tList.innerHTML = '';
                const dEl = document.createElement('div');
                dEl.className = 'hvu hvu-text hvu-wrap';
                dEl.style.cssText = 'position:relative;width:410px;padding:4px 8px;font-size:16px;color:#3d220a;text-shadow:none;line-height:1.35';
                dEl.textContent = picked.skillDesc || '';
                tList.appendChild(dEl);
            }
            chooseList.appendChild(box);
        }
        const tChoose = ui.el('Text_choose');
        if (tChoose) {
            tChoose.textContent = !picked && putonId > 0 ? 'Tháo thẻ' : 'Chọn';
            tChoose.style.left = '8px';
            tChoose.style.width = '146px';
            tChoose.style.justifyContent = 'center';
        }
    };

    if (list && tpl) {
        list.innerHTML = '';
        list.style.display = 'grid';
        list.style.gridTemplateColumns = 'repeat(4, 126px)';
        list.style.justifyContent = 'start';
        list.style.alignContent = 'start';
        list.style.gap = '10px 6px';
        list.style.padding = '8px 4px';
        cards.forEach((c) => {
            const cellWrap = tpl.cloneNode(true);
            cellWrap.classList.remove('hvu-hide');
            cellWrap.classList.add('hvu-clickable');
            cellWrap.style.position = 'relative';
            cellWrap.style.left = '';
            cellWrap.style.bottom = '';
            cellWrap.style.pointerEvents = 'auto';
            const holder = cellWrap.querySelector('[data-n="Panel_item"]');
            if (holder) mountItem(holder, cardCell(c, 100));
            const cut = cellWrap.querySelector('[data-n="Panel_cut"]');
            if (cut) {
                cut.innerHTML = '';
                const lbl = document.createElement('div');
                lbl.className = 'hvu hvu-text';
                lbl.style.cssText = 'left:0;bottom:0;width:110px;height:22px;display:block;text-align:center;font-size:13px;line-height:22px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;'
                    + `color:${QUALITY_COLOR_LIGHT[c.quality] || '#fff'};background:rgba(18,14,32,.84);border-radius:6px;padding:0 3px`;
                lbl.textContent = c.equippedHole > 0 ? `[Ô ${c.equippedHole}] ${c.name}` : c.name;
                cut.appendChild(lbl);
            }
            if (c.id === selectedId) cellWrap.style.outline = '3px solid #ffe873';
            cellWrap.onclick = (ev) => {
                ev.stopPropagation();
                selectedId = selectedId === c.id ? 0 : c.id;
                list.querySelectorAll('[data-dd-pick]').forEach((n) => { n.style.outline = ''; });
                if (selectedId === c.id) cellWrap.style.outline = '3px solid #ffe873';
                renderSelected();
            };
            cellWrap.dataset.ddPick = '1';
            list.appendChild(cellWrap);
        });
    }

    ui.click('Button_choose', () => withActionLock(async () => {
        if (selectedId === 0 && putonId === 0) {
            showToast('Vui lòng chọn thẻ trước', true);
            return;
        }
        try {
            const res = await GameApi.equipOriginalDuelCard(holeIndex, selectedId);
            overview = res.overview;
            await refreshState();
            showToast(res.message);
            ui.close();
            if (onChanged) await onChanged();
        } catch (err) {
            showToast(err.message || 'Không cập nhật được ô thẻ', true);
        }
    }));

    renderSelected();
}

// ============================================================================
// 5. POPUP SẮP XẾP THỨ TỰ KỸ NĂNG (UIDuelCardSkill CSB gốc — UIDuelCardSkill.lua)
// ============================================================================
export async function openDuelCardSkillOrderPopup(onChanged, opts = {}) {
    if (opts?.initialOverview) {
        overview = opts.initialOverview;
    } else if (!overview) {
        overview = await GameApi.getOriginalDuelDisk();
    }
    return openSkillOrderPopup(async (latestOv) => {
        if (latestOv) {
            overview = latestOv;
        } else {
            overview = await GameApi.getOriginalDuelDisk();
        }
        if (typeof onChanged === 'function') await onChanged(overview);
    }, opts);
}

async function openSkillOrderPopup(onChanged, { fromLine = false } = {}) {
    const ui = await openHvbvScreen('UIDuelCardSkill');
    const cardTpl = ui.el('Panel_card');
    if (cardTpl) cardTpl.classList.add('hvu-hide');
    const panelLine = ui.el('Panel_line');
    if (panelLine) panelLine.style.overflow = 'hidden';

    // UIDuelCardSkill.lua:7-11: mở từ UILine (fromLine=true) giữ Button_default (Dùng nhóm mặc định) & Button_choose (Lưu) đúng 2 cột CSB;
    // mở từ Panel_disk thì ẩn Button_default và căn giữa Button_choose.
    const defaultBtn = ui.el('Button_default');
    const chooseBtn = ui.el('Button_choose');
    if (fromLine) {
        if (defaultBtn) {
            ui.show(defaultBtn);
            const dt = defaultBtn.querySelector('[data-n="Text_default"]');
            if (dt) {
                dt.textContent = 'Nhóm mặc định';
                dt.style.left = '8px';
                dt.style.width = '146px';
                dt.style.justifyContent = 'center';
                dt.style.textAlign = 'center';
            }
        }
    } else {
        ui.hide('Button_default');
        if (chooseBtn) chooseBtn.style.left = `${360 - 81}px`;
    }
    const chooseTxt = ui.el('Text_choose');
    if (chooseTxt) { chooseTxt.textContent = 'Lưu'; chooseTxt.style.left = '8px'; chooseTxt.style.width = '146px'; chooseTxt.style.justifyContent = 'center'; }

    const t1 = ui.el('Text_tips_1');
    if (t1) {
        t1.textContent = 'Nhấp vào kính lúp để xem chi tiết kỹ năng • Chạm 2 ô kỹ năng để đổi thứ tự';
        t1.style.width = '590px';
        t1.style.left = '65px';
        t1.style.justifyContent = 'center';
        t1.style.fontSize = '16px';
        t1.style.color = '#3b2009';
        t1.style.textShadow = 'none';
    }

    const holes = overview?.holes || [];
    const rawOwnedCards = overview?.ownedCards || [];
    // Chuẩn UIDuelCardSkill.lua + DUEL_RULE_89: mỗi dòng Type chỉ hiển thị bản cấp cao nhất (ưu tiên giữ đúng bản đang khảm nếu có)
    const ownedCards = (() => {
        const equippedByType = new Map();
        holes.forEach((h) => { if (h?.card) equippedByType.set(h.card.type, h.card); });
        const best = bestOwnedCardsByType(rawOwnedCards, 0);
        return best.map((c) => equippedByType.get(c.type) || c);
    })();
    ui.show('Image_no_list', ownedCards.length === 0);

    const origSlotCardIds = [1, 2, 3, 4].map((idx) => holes.find((h) => h.hole === idx)?.card?.id || 0);
    const slotCardIds = [...origSlotCardIds];
    let swapPick = null;

    const findCard = (cid) => {
        if (!cid) return null;
        return ownedCards.find((c) => c.id === cid) || holes.find((h) => h.card?.id === cid)?.card || null;
    };

    const renderBottomCards = () => {
        const list = ui.el('ListView_cards');
        if (!list || !cardTpl) return;
        list.innerHTML = '';
        list.style.display = 'grid';
        list.style.gridTemplateColumns = 'repeat(4, 122px)';
        list.style.justifyContent = 'start';
        list.style.alignContent = 'start';
        list.style.gap = '14px 12px';
        list.style.padding = '8px 6px';

        ownedCards.forEach((c) => {
            const row = cardTpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.classList.add('hvu-clickable');
            row.style.position = 'relative';
            row.style.left = '';
            row.style.bottom = '';
            row.style.pointerEvents = 'auto';

            const holder = row.querySelector('[data-n="Panel_item"]');
            if (holder) mountItem(holder, cardCell(c, 102));

            const placedPos = slotCardIds.indexOf(c.id) + 1;
            const blk = row.querySelector('[data-n="Image_black"]');
            const num = row.querySelector('[data-n="Text_num_sort"]');
            if (blk) {
                blk.classList.toggle('hvu-hide', placedPos === 0);
                blk.style.zIndex = '4';
            }
            if (num) {
                num.textContent = placedPos > 0 ? String(placedPos) : '';
                num.style.fontSize = '34px';
                num.style.color = '#ffe873';
            }

            const cut = row.querySelector('[data-n="Panel_cut"]');
            if (cut) {
                cut.innerHTML = '';
                const lbl = document.createElement('div');
                lbl.className = 'hvu hvu-text';
                lbl.style.cssText = 'left:0;bottom:0;width:109px;height:20px;display:block;text-align:center;font-size:13px;line-height:20px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;'
                    + `color:${QUALITY_COLOR_LIGHT[c.quality] || '#fff'};background:rgba(18,14,32,.84);border-radius:5px;padding:0 3px`;
                lbl.textContent = c.name;
                cut.appendChild(lbl);
            }

            // UIDuelCardSkill.lua:487-532: chạm thẻ ở danh sách dưới → thêm vào ô trống đầu tiên hoặc tháo khỏi ô hiện tại
            row.onclick = (ev) => {
                ev.stopPropagation();
                const curIdx = slotCardIds.indexOf(c.id);
                if (curIdx >= 0) {
                    slotCardIds[curIdx] = 0;
                } else {
                    const sameType = slotCardIds.some((id) => {
                        const other = findCard(id);
                        return other && other.type === c.type;
                    });
                    if (sameType) {
                        showToast('Chỉ được khảm 1 thẻ cùng tên', true);
                        return;
                    }
                    const freeIdx = slotCardIds.findIndex((id, i) => id === 0 && holes[i]?.unlocked);
                    if (freeIdx < 0) {
                        showToast('Ô thẻ đã đầy', true);
                        return;
                    }
                    slotCardIds[freeIdx] = c.id;
                }
                swapPick = null;
                renderOrder();
                renderBottomCards();
            };
            list.appendChild(row);
        });
    };

    const renderOrder = () => {
        for (let pos = 1; pos <= 4; pos++) {
            const h = holes.find((x) => x.hole === pos);
            const unlocked = Boolean(h?.unlocked);
            const card = findCard(slotCardIds[pos - 1]);
            const choEl = ui.el(`Panel_cho_skill_${pos}`);
            const slotEl = ui.el(`Panel_item_${pos}`);

            if (choEl) {
                const lk = choEl.querySelector('[data-n="Image_lock"]');
                if (lk) lk.classList.toggle('hvu-hide', unlocked);
            }
            if (!slotEl) continue;
            slotEl.classList.add('hvu-clickable');
            slotEl.style.pointerEvents = 'auto';
            slotEl.style.outline = swapPick === pos ? '3px solid #ffe873' : '';

            slotEl.querySelector('.dd-ord-skill')?.remove();
            const clsIc = slotEl.querySelector('[data-n="Image_class"]');
            const clsNum = slotEl.querySelector('[data-n="Text_class_num"]');
            const nmBg = slotEl.querySelector('[data-n="Image_skill_name_bg"]');
            const nmTxt = nmBg?.querySelector('[data-n="Text_skill_name"]');
            const look = slotEl.querySelector('[data-n="Button_look"]');

            // UIDuelCardSkill.lua:362-388: ô có thẻ hiện icon KỸ NĂNG + Image_class + Image_skill_name_bg + Button_look (UITipsSkill)
            if (unlocked && card) {
                const skCell = itemCell({
                    icon: card.skillIcon ? skillIconUrl(card.skillIcon) : cardRoleUrl(card.icon),
                    quality: Math.max(1, Math.min(5, Number(card.quality) || 2)),
                    size: 108,
                });
                skCell.classList.add('dd-ord-skill');
                skCell.style.left = '1px';
                skCell.style.top = '1px';
                slotEl.insertBefore(skCell, slotEl.firstChild);

                if (clsIc) { clsIc.classList.remove('hvu-hide'); clsIc.style.zIndex = '4'; }
                if (clsNum) clsNum.textContent = String(card.skillLevel || 1);
                if (nmBg) { nmBg.classList.remove('hvu-hide'); nmBg.style.zIndex = '4'; }
                if (nmTxt) {
                    nmTxt.textContent = card.skillName || card.name;
                    nmTxt.style.left = '6px';
                    nmTxt.style.width = '118px';
                    nmTxt.style.display = 'block';
                    nmTxt.style.textAlign = 'center';
                    nmTxt.style.fontSize = '14px';
                    nmTxt.style.fontWeight = '800';
                    nmTxt.style.color = '#3b2009';
                    nmTxt.style.textShadow = 'none';
                    nmTxt.style.overflow = 'hidden';
                    nmTxt.style.textOverflow = 'ellipsis';
                    nmTxt.style.whiteSpace = 'nowrap';
                }
                if (look) {
                    look.classList.remove('hvu-hide');
                    look.style.zIndex = '6';
                    look.style.pointerEvents = 'auto';
                    look.onclick = (ev) => { ev.stopPropagation(); openDuelSkillTips(card); };
                }
            } else {
                if (clsIc) clsIc.classList.add('hvu-hide');
                if (nmBg) nmBg.classList.add('hvu-hide');
                if (look) look.classList.add('hvu-hide');
            }

            slotEl.onclick = (ev) => {
                ev.stopPropagation();
                if (!unlocked) {
                    showToast(`Duel Disk bậc ${h?.unlockGrade || pos} mở`, true);
                    return;
                }
                if (swapPick == null) {
                    if (!card) { showToast('Khảm thẻ để nhận kỹ năng', true); return; }
                    swapPick = pos;
                } else if (swapPick === pos) {
                    swapPick = null;
                } else {
                    const tmp = slotCardIds[swapPick - 1];
                    slotCardIds[swapPick - 1] = slotCardIds[pos - 1];
                    slotCardIds[pos - 1] = tmp;
                    swapPick = null;
                }
                renderOrder();
                renderBottomCards();
            };
        }
    };

    if (fromLine && defaultBtn) {
        ui.click('Button_default', () => {
            for (let i = 0; i < 4; i++) slotCardIds[i] = origSlotCardIds[i];
            swapPick = null;
            renderOrder();
            renderBottomCards();
            showToast('Đã khôi phục nhóm kỹ năng Duel Disk mặc định');
        });
    }

    // UIDuelCardSkill.lua:311-335: lưu toàn bộ 4 ô thẻ bằng 1 yêu cầu nguyên tử duy nhất (tránh khựng do 8 POST tuần tự)
    ui.click('Button_choose', () => withActionLock(async () => {
        const changed = slotCardIds.some((id, i) => id !== origSlotCardIds[i]);
        if (!changed) {
            ui.close();
            return;
        }
        try {
            const payloadSlots = [0, 1, 2, 3].map((i) => (holes[i]?.unlocked ? (slotCardIds[i] || 0) : 0));
            const res = await GameApi.saveOriginalDuelSlotsBatch(payloadSlots);
            if (res?.overview) overview = res.overview;
            showToast(res?.message || 'Đã lưu thứ tự kỹ năng Duel Disk!');
            ui.close();
            if (onChanged) await onChanged(overview);
            refreshHeader().catch(() => {});
        } catch (err) {
            overview = await GameApi.getOriginalDuelDisk().catch(() => overview);
            showToast(err.message || 'Không lưu được thứ tự kỹ năng', true);
        }
    }));

    renderOrder();
    renderBottomCards();
}

// ============================================================================
// 6. POPUP TĂNG SAO / TIẾN HÓA KÍNH TOÁI (UIDuelCardEvolution CSB gốc)
// ============================================================================
export async function openCardEvolutionPopup(card, { holeIndex = 0, onChanged = null } = {}) {
    try {
        overview = await GameApi.getOriginalDuelDisk();
    } catch { /* dùng cache nếu tạm lỗi */ }
    const ui = await openHvbvScreen('UIDuelCardEvolution');
    const panelLine = ui.el('Panel_line');
    if (panelLine) panelLine.style.overflow = 'hidden';

    // Luôn lấy dữ liệu thẻ mới nhất từ overview nếu có
    let cur = (overview?.ownedCards || []).find((c) => c.id === card.id)
        || (holeIndex ? overview?.holes?.find((h) => h.hole === holeIndex)?.card : null)
        || card;

    const fillComparePanel = (panel, data) => {
        if (!panel || !data) return;
        const pItem = panel.querySelector('[data-n="Panel_item"]');
        if (pItem) mountItem(pItem, cardCell(data, 108));
        const nm = panel.querySelector('[data-n="Text_card_name"]');
        if (nm) {
            nm.textContent = data.evoLevel > 0 ? `${data.name}+${data.evoLevel}` : data.name;
            nm.style.left = '2px';
            nm.style.width = '126px';
            nm.style.justifyContent = 'center';
            nm.style.fontSize = '14px';
            nm.style.color = QUALITY_COLOR_LIGHT[data.quality] || '#fff';
            nm.style.overflow = 'hidden';
            nm.style.textOverflow = 'ellipsis';
            nm.style.whiteSpace = 'nowrap';
        }
        const des = panel.querySelector('[data-n="Text_des"]');
        if (des) {
            des.textContent = `${data.skillName || data.name} Lv.${data.skillLevel || 1}`;
            des.style.width = '400px';
            des.style.color = '#6b2b08';
            des.style.textShadow = 'none';
            des.style.fontWeight = '800';
        }
        const t1 = panel.querySelector('[data-n="Text_tips_1"]');
        if (t1) {
            t1.classList.add('hvu-wrap');
            t1.style.color = '#3b2009';
            t1.style.textShadow = 'none';
            t1.style.fontSize = '15px';
            t1.style.lineHeight = '1.32';
            t1.style.overflowY = 'auto';
            if (data.secondarySkillDesc) {
                t1.innerHTML = `<div>${data.skillDesc || ''}</div>`
                    + `<div style="margin-top:6px;padding-top:5px;border-top:1px dashed rgba(120,66,18,.35);color:#9a3412;font-weight:800">`
                    + `✦ ${data.secondarySkillName || 'Tiến hóa Kính Toái'} Lv.${data.secondarySkillLevel || data.evoLevel || 1}: `
                    + `<span style="font-weight:700;color:#5a2204">${data.secondarySkillDesc}</span></div>`;
            } else {
                t1.textContent = data.skillDesc || '';
            }
        }
        // Ẩn các node ngoài khung trong Panel_evo (x=1295..1683)
        ['Image_212', 'Text_xiaoguo', 'Text_tips_2', 'Image_new'].forEach((n) => {
            const e = panel.querySelector(`[data-n="${n}"]`);
            if (e) e.classList.add('hvu-hide');
        });
    };

    const drawView = () => {
        ['Panel_one', 'Panel_two', 'Panel_evo', 'Panel_evo_1'].forEach((n) => ui.hide(n));
        const isStarUp = Boolean(cur.nextStarPreview);
        const isEvo = !isStarUp && Boolean(cur.nextEvoPreview);
        const titleImg = ui.el('Image_title');
        if (titleImg) {
            titleImg.style.backgroundImage = `url('${uiTex(isEvo ? 'icon_uititle_title_183.png' : 'icon_uititle_title_181.png')}')`;
        }

        const activePanel = ui.el(isEvo ? 'Panel_evo' : 'Panel_evo_1');
        if (!activePanel) return;
        activePanel.classList.remove('hvu-hide');
        // Giữ Panel_evo / Panel_evo_1 nổi lên trên Image_34 nền kem của Panel_two / Panel_one,
        // đồng thời pointer-events:none để các nút Button_change / Button_evo ở đáy Panel_two nhận bấm 100%.
        activePanel.style.zIndex = '3';
        activePanel.style.pointerEvents = 'none';

        const pNow = activePanel.querySelector('[data-n="Panel_now"]');
        const pAfter = activePanel.querySelector('[data-n="Panel_after"]');
        const imgGo = activePanel.querySelector('[data-n="Image_go"]');
        const txtMax = activePanel.querySelector('[data-n="Text_max"]');

        const nextData = isStarUp ? cur.nextStarPreview : (isEvo ? cur.nextEvoPreview : null);
        fillComparePanel(pNow, cur);

        if (nextData) {
            if (pAfter) { pAfter.classList.remove('hvu-hide'); fillComparePanel(pAfter, nextData); }
            if (imgGo) imgGo.classList.remove('hvu-hide');
            if (txtMax) txtMax.classList.add('hvu-hide');

            const pTwo = ui.el('Panel_two');
            if (pTwo) {
                pTwo.classList.remove('hvu-hide');
                pTwo.style.zIndex = '1';
                const costs = isStarUp ? (cur.starCost || []) : (cur.evoCost || []);
                for (let i = 1; i <= 2; i++) {
                    const c = costs[i - 1];
                    const pCard = pTwo.querySelector(`[data-n="Panel_card_${i}"]`);
                    const imgCost = pTwo.querySelector(`[data-n="Image_cost_${i}"]`);
                    const nmCost = pTwo.querySelector(`[data-n="Text_card_name_${i}"]`);
                    if (!c) {
                        pCard?.classList.add('hvu-hide');
                        imgCost?.classList.add('hvu-hide');
                        nmCost?.classList.add('hvu-hide');
                        continue;
                    }
                    pCard?.classList.remove('hvu-hide');
                    imgCost?.classList.remove('hvu-hide');
                    nmCost?.classList.remove('hvu-hide');
                    // Chuẩn UIDuelCardEvolution.lua:193-228:
                    // - Nếu nguyên liệu là chính thẻ đang dưỡng (1★→2★), trừ 1 bản thể chính.
                    // - Nếu nguyên liệu là thẻ phôi 1★ (itemId >= 1700000) đang khảm trên Duel Disk, trừ thêm 1 bản đang khảm.
                    const isCardCost = Number(c.itemId) >= 1700000;
                    const isEquippedFodder = isCardCost && (overview?.holes || []).some((h) => h.card && h.card.itemId === c.itemId && h.card.id !== cur.id);
                    const reserve = (c.itemId === cur.itemId ? 1 : 0) + (isEquippedFodder ? 1 : 0);
                    const usableOwned = Math.max(0, Number(c.owned || 0) - reserve);
                    if (pCard) {
                        mountItem(pCard, itemCell({
                            icon: isCardCost ? cardRoleUrl(c.icon || cur.icon) : itemIconUrl(c.icon || c.itemId),
                            quality: qualityFrameIdx(c.quality),
                            stars: isCardCost ? 1 : 0,
                            size: 96,
                        }));
                    }
                    if (nmCost) {
                        nmCost.textContent = c.name;
                        nmCost.style.width = '200px';
                        nmCost.style.fontSize = '17px';
                        nmCost.style.color = QUALITY_COLOR_DARK[c.quality] || '#3b2009';
                        nmCost.style.textShadow = 'none';
                        nmCost.style.fontWeight = '800';
                    }
                    const numEl = imgCost?.querySelector('[data-n="Text_num"]');
                    if (numEl) {
                        numEl.textContent = `${fmtCompact(usableOwned)}/${fmtCompact(c.required)}`;
                        numEl.style.color = usableOwned >= c.required ? '#00ff05' : '#ff221d';
                    }
                }

                const btnChg = pTwo.querySelector('[data-n="Button_change"]');
                const btnEvo = pTwo.querySelector('[data-n="Button_evo"]');
                const evoTxt = pTwo.querySelector('[data-n="Text_evo"]');
                const reqTips = pTwo.querySelector('[data-n="Text_tips_1"]');

                const showChg = holeIndex > 0;
                if (evoTxt) {
                    evoTxt.textContent = isEvo ? 'Tiến hóa' : 'Tăng sao';
                    evoTxt.style.left = '8px';
                    evoTxt.style.width = '146px';
                    evoTxt.style.justifyContent = 'center';
                }
                if (reqTips) {
                    const needLv = isEvo ? Number(nextData.evoNeedLevel || 0) : 0;
                    const lackLv = needLv > 0 && Number(overview?.level || 1) < needLv;
                    reqTips.classList.toggle('hvu-hide', !lackLv);
                    if (lackLv) {
                        reqTips.textContent = `Duel Disk cấp ${needLv} có thể tiến hóa Kính Toái`;
                        reqTips.style.width = '340px';
                        reqTips.style.left = showChg ? '315px' : '140px';
                        reqTips.style.justifyContent = 'center';
                        reqTips.style.fontSize = '15px';
                        reqTips.style.color = '#b91c1c';
                        reqTips.style.textShadow = 'none';
                    }
                }

                if (btnChg) {
                    btnChg.classList.toggle('hvu-hide', !showChg);
                    btnChg.classList.add('hvu-clickable');
                    btnChg.style.pointerEvents = 'auto';
                    btnChg.onclick = (ev) => {
                        ev.stopPropagation();
                        ui.close();
                        openCardChoosePopup(holeIndex, onChanged);
                    };
                    if (btnEvo) btnEvo.style.left = showChg ? '406.6px' : `${310 - 81}px`;
                }
                if (btnEvo) {
                    btnEvo.classList.add('hvu-clickable');
                    btnEvo.style.pointerEvents = 'auto';
                    btnEvo.onclick = (ev) => {
                        ev.stopPropagation();
                        withActionLock(async () => {
                            try {
                                const res = isEvo
                                    ? await GameApi.evolveOriginalDuelCard(cur.id)
                                    : await GameApi.starUpOriginalDuelCard(cur.id);
                                overview = res.overview;
                                playLevelUpSfx(true);
                                await refreshState();
                                if (activeBagUi) renderAll(activeBagUi);
                                if (onChanged) await onChanged();
                                // Chuẩn UIDuelCardEvolution.lua:288-294: giữ popup Evolution mở và cập nhật ngay sang sao/bậc mới để có thể nâng tiếp liên tục!
                                if (res.resultCard) {
                                    cur = res.resultCard;
                                    drawView();
                                    openCardUpSuccessPopup(res.resultCard, !isEvo);
                                } else {
                                    ui.close();
                                    showToast(res.message);
                                }
                            } catch (err) {
                                showToast(err.message || (isEvo ? 'Tiến hóa thất bại' : 'Tăng sao thất bại'), true);
                            }
                        });
                    };
                }
            }
        } else {
            if (pAfter) pAfter.classList.add('hvu-hide');
            if (imgGo) imgGo.classList.add('hvu-hide');
            if (txtMax) {
                txtMax.classList.remove('hvu-hide');
                txtMax.textContent = (isEvo || Number(cur.evoLevel || 0) > 0)
                    ? 'Cấp tiến hóa đã đạt tối đa'
                    : 'Tăng sao đã đạt tối đa';
                txtMax.style.width = '360px';
                txtMax.style.left = '130px';
                txtMax.style.justifyContent = 'center';
                txtMax.style.color = '#6b2b08';
                txtMax.style.textShadow = 'none';
            }
            const pOne = ui.el('Panel_one');
            if (pOne) {
                pOne.classList.remove('hvu-hide');
                pOne.style.zIndex = '1';
                const btnChg = pOne.querySelector('[data-n="Button_change"]');
                if (btnChg) {
                    btnChg.classList.toggle('hvu-hide', holeIndex <= 0);
                    btnChg.classList.add('hvu-clickable');
                    btnChg.style.pointerEvents = 'auto';
                    btnChg.onclick = (ev) => {
                        ev.stopPropagation();
                        ui.close();
                        openCardChoosePopup(holeIndex, onChanged);
                    };
                }
            }
        }
    };

    drawView();
}

// ============================================================================
// 6B. POPUP TĂNG SAO / TIẾN HÓA THÀNH CÔNG (UIDuelCardUpSuc CSB gốc)
// ============================================================================
async function openCardUpSuccessPopup(card, isStarUp) {
    const ui = await openHvbvScreen('UIDuelCardUpSuc');
    mountBannerTitle(ui.el('Panel_advup_effect'), isStarUp ? 'TĂNG SAO THÀNH CÔNG' : 'TIẾN HÓA THÀNH CÔNG');
    ui.hide('Text_evo');

    mountItem(ui.el('Panel_item'), cardCell(card, 110));
    mountItem(ui.el('Panel_skill'), itemCell({
        icon: card.skillIcon ? skillIconUrl(card.skillIcon) : cardRoleUrl(card.icon),
        quality: qualityFrameIdx(card.quality),
        size: 96,
    }));

    const upTxt = ui.el('Text_up_skill');
    if (upTxt) {
        upTxt.style.width = '400px';
        upTxt.style.fontSize = '20px';
        upTxt.innerHTML = isStarUp
            ? `<span style="color:#4d94d6">${card.name}</span>&nbsp;tăng đến&nbsp;<span style="color:#5caf19">${card.star}</span>&nbsp;sao`
            : `<span style="color:#4d94d6">${card.name}</span>&nbsp;Kính Toái tiến hóa đến cấp&nbsp;<span style="color:#5caf19">${card.evoLevel}</span>`;
    }
    const desEl = ui.el('Text_des');
    if (desEl) {
        desEl.classList.add('hvu-wrap');
        desEl.style.fontSize = '16px';
        desEl.style.lineHeight = '1.32';
        if (!isStarUp && card.secondarySkillDesc) {
            desEl.innerHTML = `<div>${card.skillDesc || ''}</div>`
                + `<div style="margin-top:6px;color:#ffe873;font-weight:800">✦ ${card.secondarySkillName || 'Kính Toái'} Lv.${card.secondarySkillLevel || card.evoLevel}: ${card.secondarySkillDesc}</div>`;
        } else {
            desEl.textContent = card.skillDesc || '';
        }
    }
}

// ============================================================================
// 6C. POPUP CHI TIẾT THẺ SỞ HỮU (UITipsDuelCard CSB gốc — tips/UITipsDuelCard.lua)
// ============================================================================
export async function openDuelCardTipsPopup(card, { holeIndex = 0, onChanged = null, onGoDuelDisk = null } = {}) {
    if (!overview) {
        try { overview = await GameApi.getOriginalDuelDisk(); } catch { /* bỏ qua */ }
    }
    if (card?.id && overview) {
        const fresh = (overview.ownedCards || []).find((c) => c.id === card.id)
            || (overview.holes || []).find((h) => h.card?.id === card.id)?.card;
        if (fresh) card = fresh;
    }
    const ui = await openHvbvScreen('UITipsDuelCard');
    ['Panel_skill_1', 'Panel_skill_2', 'Panel_button', 'Button_question'].forEach((n) => ui.hide(n));

    const q = Math.max(1, Math.min(5, Number(card.quality || 2)));
    const pes = ui.el('Image_show_pes');
    if (pes) pes.style.backgroundImage = `url('${uiTex(`icon_tipsquality_tipsquality_${Math.min(6, q + 1)}.png`)}')`;

    mountItem(ui.el('Panel_item'), cardCell(card, 108, { showCount: true }));
    const nm = ui.el('Text_equip_name');
    if (nm) {
        nm.textContent = card.evoLevel > 0 ? `${card.name}+${card.evoLevel}` : card.name;
        nm.style.color = QUALITY_COLOR_LIGHT[q] || '#fff';
        nm.style.fontSize = '22px';
        nm.style.width = '248px';
    }
    const tp = ui.el('Text_type_name');
    if (tp) {
        tp.textContent = card.locked ? 'Thẻ Quyết Đấu • Đã khóa' : 'Thẻ Quyết Đấu';
        tp.style.width = '230px';
    }
    if (card.ownedCount > 0 && pes) {
        pes.querySelector('.dd-tips-lock-btn')?.remove();
        const lockBtn = document.createElement('button');
        lockBtn.type = 'button';
        lockBtn.className = 'dd-tips-lock-btn hvu-clickable';
        lockBtn.style.cssText = 'position:absolute;right:16px;top:14px;padding:4px 10px;border-radius:10px;cursor:pointer;z-index:10;'
            + `border:1.5px solid ${card.locked ? '#facc15' : 'rgba(255,255,255,.45)'};`
            + `background:${card.locked ? 'rgba(202,138,4,.9)' : 'rgba(15,23,42,.75)'};`
            + 'color:#fff;font:800 14px/1.2 HVBV-UTM,sans-serif;pointer-events:auto';
        lockBtn.textContent = card.locked ? '🔒 Đã khóa' : '🔓 Khóa thẻ';
        lockBtn.onclick = (ev) => {
            ev.stopPropagation();
            withActionLock(async () => {
                try {
                    const res = await GameApi.toggleLockOriginalDuelCard(card.id);
                    overview = res.overview;
                    const updated = res.resultCard || { ...card, locked: !card.locked };
                    if (activeBagUi) renderAll(activeBagUi);
                    if (onChanged) await onChanged();
                    showToast(res.message || (updated.locked ? 'Đã khóa thẻ!' : 'Đã mở khóa thẻ!'));
                    ui.close();
                    await openDuelCardTipsPopup(updated, { holeIndex, onChanged, onGoDuelDisk });
                } catch (err) {
                    showToast(err.message || 'Không đổi được trạng thái khóa', true);
                }
            });
        };
        pes.appendChild(lockBtn);
    }

    const list = ui.el('ListView_2');
    const sk1Tpl = ui.el('Panel_skill_1');
    const btnTpl = ui.el('Panel_button');
    if (list && sk1Tpl) {
        list.innerHTML = '';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        list.style.gap = '6px';

        const row = sk1Tpl.cloneNode(true);
        row.classList.remove('hvu-hide');
        row.style.position = 'relative';
        row.style.left = '';
        row.style.bottom = '';
        const qr = (n) => row.querySelector(`[data-n="${n}"]`);
        const skSlot = qr('Panel_skill');
        if (skSlot) {
            mountItem(skSlot, itemCell({
                icon: card.skillIcon ? skillIconUrl(card.skillIcon) : cardRoleUrl(card.icon),
                quality: qualityFrameIdx(card.quality),
                size: 80,
            }));
        }
        const skNm = qr('Text_skill_name');
        if (skNm) { skNm.textContent = `${card.skillName || card.name} Lv.${card.skillLevel || 1}`; skNm.style.width = '276px'; skNm.style.color = '#6b2b08'; skNm.style.textShadow = 'none'; }
        const skTp = qr('Text_type_skill');
        if (skTp) { skTp.textContent = 'Kỹ năng chủ động'; skTp.style.width = '200px'; skTp.style.color = '#15803d'; skTp.style.textShadow = 'none'; }
        const cool = qr('Text_cool');
        if (cool) { cool.textContent = 'Không có thời gian CD'; cool.style.width = '280px'; cool.style.color = '#685e4a'; cool.style.textShadow = 'none'; }
        const pt = qr('Panel_text');
        if (pt) pt.classList.add('hvu-hide');
        const tList = qr('ListView_text');
        if (tList) {
            tList.innerHTML = '';
            const desc = document.createElement('div');
            desc.className = 'hvu hvu-text hvu-wrap';
            desc.style.cssText = 'position:relative;width:356px;padding:4px 6px;font-size:16px;color:#3b2009;text-shadow:none;line-height:1.35';
            desc.textContent = card.skillDesc || '';
            tList.appendChild(desc);
        }
        list.appendChild(row);

        // Chuẩn UITipsDuelCard.lua:84-106: thẻ đã Tiến hóa Kính Toái (EvoLevel > 0) hiển thị thêm Panel_skill_2 (Kỹ năng Kính Toái)
        const sk2Tpl = ui.el('Panel_skill_2');
        const hasEvoSkill = Number(card.evoLevel || 0) > 0 && Boolean(card.secondarySkillDesc);
        if (hasEvoSkill && sk2Tpl) {
            const row2 = sk2Tpl.cloneNode(true);
            row2.classList.remove('hvu-hide');
            row2.style.position = 'relative';
            row2.style.left = '';
            row2.style.bottom = '';
            const qr2 = (n) => row2.querySelector(`[data-n="${n}"]`);
            const sk2Title = qr2('Text_skill');
            if (sk2Title) {
                sk2Title.textContent = `${card.secondarySkillName || 'Tiến hóa Kính Toái'} Lv.${card.secondarySkillLevel || card.evoLevel}`;
                sk2Title.style.width = '300px';
                sk2Title.style.color = '#9a3412';
                sk2Title.style.textShadow = 'none';
            }
            const sk2Slot = qr2('Panel_skill');
            if (sk2Slot) {
                mountItem(sk2Slot, itemCell({
                    icon: card.secondarySkillIcon ? skillIconUrl(card.secondarySkillIcon) : (card.skillIcon ? skillIconUrl(card.skillIcon) : cardRoleUrl(card.icon)),
                    quality: 6,
                    size: 76,
                }));
            }
            const pt2 = qr2('Panel_text');
            if (pt2) pt2.classList.add('hvu-hide');
            const tList2 = qr2('ListView_text');
            if (tList2) {
                tList2.innerHTML = '';
                const desc2 = document.createElement('div');
                desc2.className = 'hvu hvu-text hvu-wrap';
                desc2.style.cssText = 'position:relative;width:280px;padding:4px 6px;font-size:15px;color:#5a2204;text-shadow:none;line-height:1.32;font-weight:700';
                desc2.textContent = card.secondarySkillDesc;
                tList2.appendChild(desc2);
            }
            list.appendChild(row2);
        }

        // Nút gốc CSB: Phân tách / Dưỡng / Khảm (hoặc Tháo nếu đang khảm — UITipsDuelCard.lua:18-21, 190-203)
        if (btnTpl && card.ownedCount > 0) {
            const bRow = btnTpl.cloneNode(true);
            bRow.classList.remove('hvu-hide');
            bRow.style.position = 'relative';
            bRow.style.left = '';
            bRow.style.bottom = '';
            bRow.style.zIndex = '5';

            const bRes = bRow.querySelector('[data-n="Button_resolve"]');
            const bUp = bRow.querySelector('[data-n="Button_up"]');
            const bOff = bRow.querySelector('[data-n="Button_off"]');
            const bDress = bRow.querySelector('[data-n="Button_dress"]');
            const maxResolvable = card.equippedHole > 0 ? Math.max(0, card.ownedCount - 1) : card.ownedCount;
            const isEquipped = card.equippedHole > 0;
            const resolvedHole = holeIndex || card.equippedHole || 0;

            if (bOff) {
                const tOff = bOff.querySelector('[data-n="Text_off"]');
                if (tOff) tOff.textContent = 'Tháo';
                bOff.classList.toggle('hvu-hide', !isEquipped);
                bOff.classList.add('hvu-clickable');
                bOff.style.pointerEvents = 'auto';
                bOff.onclick = (ev) => {
                    ev.stopPropagation();
                    withActionLock(async () => {
                        try {
                            const res = await GameApi.equipOriginalDuelCard(card.equippedHole, 0);
                            overview = res.overview;
                            await refreshState();
                            if (activeBagUi) renderAll(activeBagUi);
                            if (onChanged) await onChanged();
                            showToast(res.message || 'Đã tháo thẻ khỏi Duel Disk');
                            ui.close();
                        } catch (err) {
                            showToast(err.message || 'Không thể tháo thẻ', true);
                        }
                    });
                };
            }
            if (bRes) {
                const canResolveNow = maxResolvable > 0 && !card.locked;
                bRes.classList.add('hvu-clickable');
                bRes.style.pointerEvents = 'auto';
                bRes.style.opacity = canResolveNow ? '1' : '0.45';
                bRes.onclick = (ev) => {
                    ev.stopPropagation();
                    if (card.locked) {
                        showToast('Thẻ đang bị khóa — hãy bấm Mở khóa trước khi phân tách.', true);
                        return;
                    }
                    if (maxResolvable <= 0) {
                        showToast('Thẻ đang được khảm, hãy tháo khỏi Duel Disk hoặc có bản dư để phân tách.', true);
                        return;
                    }
                    ui.close();
                    openCardResolvePopup(card, onChanged);
                };
            }
            if (bUp) {
                bUp.classList.add('hvu-clickable');
                bUp.style.pointerEvents = 'auto';
                bUp.onclick = (ev) => {
                    ev.stopPropagation();
                    ui.close();
                    openCardEvolutionPopup(card, { holeIndex: resolvedHole, onChanged });
                };
            }
            if (bDress) {
                bDress.classList.toggle('hvu-hide', isEquipped);
                bDress.classList.add('hvu-clickable');
                bDress.style.pointerEvents = 'auto';
                bDress.onclick = (ev) => {
                    ev.stopPropagation();
                    ui.close();
                    if (resolvedHole > 0) {
                        openCardChoosePopup(resolvedHole, onChanged);
                        return;
                    }
                    const freeHole = (overview?.holes || []).find((h) => h.unlocked && !h.card);
                    if (freeHole) {
                        withActionLock(async () => {
                            try {
                                const res = await GameApi.equipOriginalDuelCard(freeHole.hole, card.id);
                                overview = res.overview;
                                await refreshState();
                                if (activeBagUi) renderAll(activeBagUi);
                                if (onChanged) await onChanged();
                                showToast(res.message || `Đã khảm ${card.name} vào Ô #${freeHole.hole}!`);
                            } catch (err) {
                                showToast(err.message || 'Không thể khảm thẻ', true);
                            }
                        });
                    } else if (typeof onGoDuelDisk === 'function') {
                        onGoDuelDisk();
                    } else {
                        subTab = 'disk';
                        if (activeBagUi) renderAll(activeBagUi);
                    }
                };
            }
            list.appendChild(bRow);
        }

        // Thu gọn khung nền sát nội dung giống UITipsDuelCard.lua:127-133 (ay=1.0 -> giữ nguyên đỉnh y)
        const totalH = 229 + (hasEvoSkill ? 123 : 0) + (card.ownedCount > 0 ? 75 : 0);
        list.style.height = `${totalH}px`;
        list.style.bottom = `${437.1 - totalH}px`;
        const bg = ui.el('Image_Sure_Gg');
        const bgH = 175 + totalH;
        if (bg) {
            bg.style.height = `${bgH}px`;
            bg.style.bottom = `${589.1 - bgH}px`;
        }
    }
}

// ============================================================================
// 6D. POPUP PHÂN TÁCH THẺ (UIDuelCardResolve CSB gốc — UIDuelCardResolve.lua)
// ============================================================================
async function openCardResolvePopup(card, onChanged) {
    const ui = await openHvbvScreen('UIDuelCardResolve');
    ui.hide('TextField_number');

    const maxQty = Math.max(1, card.equippedHole > 0 ? card.ownedCount - 1 : card.ownedCount);
    let qty = 1;

    mountItem(ui.el('Panel_item_0'), cardCell(card, 108));
    const nm = ui.el('Text_equip_name');
    if (nm) {
        nm.textContent = card.name;
        nm.style.color = QUALITY_COLOR_DARK[card.quality] || '#3b2009';
        nm.style.textShadow = 'none';
        nm.style.fontWeight = '800';
        nm.style.width = '280px';
    }
    const tp = ui.el('Text_type_name');
    if (tp) { tp.textContent = 'Thẻ Quyết Đấu'; tp.style.width = '200px'; tp.style.color = '#5b3a1a'; tp.style.textShadow = 'none'; }

    const rewards = card.resolveReward || [];
    const syncQty = () => {
        ui.text('Text_number', String(qty));
        for (let i = 1; i <= 2; i++) {
            const box = ui.el(`Image_expends_${i}`);
            const r = rewards[i - 1];
            if (!box) continue;
            box.classList.toggle('hvu-hide', !r);
            if (!r) continue;
            const ic = box.querySelector('[data-n="Image_expends_icon"]');
            if (ic) {
                ic.style.backgroundImage = `url('${itemIconUrl(r.icon || r.itemId)}')`;
                ic.style.width = '42px';
                ic.style.height = '42px';
            }
            const num = box.querySelector('[data-n="Text_expends_num"]');
            if (num) num.textContent = fmt(Number(r.required || 0) * qty);
        }
    };

    ui.click('Button_reduce', () => { if (qty > 1) { qty -= 1; syncQty(); } });
    ui.click('Button_add', () => { if (qty < maxQty) { qty += 1; syncQty(); } });
    ui.click('Button_resolve', async () => {
        // Chuẩn UIDuelCardResolve.lua:63 (TAB_DuelCard.NeedConfirm == 1): hỏi xác nhận với thẻ ≥2★, phẩm ≥3 hoặc Kính Toái
        const needConfirm = card.needConfirm != null
            ? Boolean(card.needConfirm)
            : (Number(card.star || 1) >= 2 || Number(card.quality || 2) >= 3 || Number(card.evoLevel || 0) > 0);
        if (needConfirm) {
            const ok = await openComicConfirmModal({
                title: 'Xác nhận phân tách',
                desc: 'Phân tách Thẻ Cao Cấp ngay, xác nhận phân tách?',
            });
            if (!ok) return;
        }
        withActionLock(async () => {
            try {
                const res = await GameApi.resolveOriginalDuelCard(card.id, qty);
                overview = res.overview;
                await refreshState();
                ui.close();
                if (onChanged) await onChanged();
                const items = (res.rewards || []).map((r) => ({
                    name: r.name,
                    icon: itemIconUrl(r.icon || r.itemId),
                    quality: qualityFrameIdx(r.quality || 3),
                    count: r.count,
                }));
                if (items.length) {
                    openRewardModal({ title: 'NHẬN VẬT LIỆU', items });
                } else {
                    showToast(res.message);
                }
            } catch (err) {
                showToast(err.message || 'Phân tách thất bại', true);
            }
        });
    });

    syncQty();
}

// ============================================================================
// 6E. POPUP PHÂN TÁCH NHANH THẺ QUYẾT ĐẤU (UIBagSellDuelCard.lua — theo phẩm chất)
// ============================================================================
export async function openBulkResolveDuelCardsPopup(onChanged) {
    try {
        overview = await GameApi.getOriginalDuelDisk();
    } catch { /* dùng cache hiện có */ }
    const cards = overview?.ownedCards || [];
    const ui = await openHvbvScreen('UISureAgain');
    ui.hide('Text_tips');
    ui.hide('Image_28');
    const sureBtn = ui.el('Button_Sure');
    const closeBtn = ui.el('Button_Close');
    const sureTxt = sureBtn?.querySelector('[data-n="Text_sure"]');
    const closeTxt = closeBtn?.querySelector('[data-n="Text_close"]');
    if (sureTxt) { sureTxt.textContent = 'Phân tách'; sureTxt.style.left = '8px'; sureTxt.style.width = '184px'; sureTxt.style.justifyContent = 'center'; }
    if (closeTxt) { closeTxt.textContent = 'Hủy'; closeTxt.style.left = '8px'; closeTxt.style.width = '184px'; closeTxt.style.justifyContent = 'center'; }

    const panel = ui.el('Panel_action') || ui.root;
    const box = document.createElement('div');
    box.className = 'hvu';
    box.style.cssText = 'left:65px;bottom:572px;width:590px;height:230px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:12px;pointer-events:auto;text-shadow:none;z-index:4';

    const title = document.createElement('div');
    title.style.cssText = 'font:900 24px HVBV-UTM,sans-serif;color:#5a2608;text-align:center';
    title.textContent = 'Phân tách nhanh Thẻ Quyết Đấu';

    const tiers = [
        { q: 2, label: 'Thẻ Ưu Tú (Lam)', color: '#1e4fd6', checked: true },
        { q: 3, label: 'Thẻ Sử Thi (Tím)', color: '#7e22ce', checked: false },
        { q: 4, label: 'Thẻ Truyền Thuyết (Cam)', color: '#c2410c', checked: false },
    ];
    const selected = new Set([2]);
    const row = document.createElement('div');
    row.style.cssText = 'display:flex;flex-wrap:wrap;justify-content:center;gap:10px 14px;width:100%';

    const preview = document.createElement('div');
    preview.style.cssText = 'font:700 18px/1.35 HVBV-UTM,sans-serif;color:#3b2009;text-align:center';

    const updatePreview = () => {
        let cnt = 0;
        const rewardMap = new Map();
        for (const c of cards) {
            if (!selected.has(Number(c.quality))) continue;
            const excess = c.equippedHole > 0 ? Math.max(0, Number(c.ownedCount || 0) - 1) : Number(c.ownedCount || 0);
            if (excess <= 0) continue;
            cnt += excess;
            for (const r of (c.resolveReward || [])) {
                rewardMap.set(r.name, (rewardMap.get(r.name) || 0) + Number(r.required || 0) * excess);
            }
        }
        if (cnt <= 0) {
            preview.textContent = 'Không có thẻ dư thuộc phẩm chất đã chọn (thẻ đang khảm luôn được giữ lại).';
            preview.style.color = '#8a5a32';
        } else {
            const parts = [...rewardMap.entries()].map(([n, v]) => `${fmt(v)} ${n}`);
            preview.textContent = `Sẽ phân tách ${cnt} thẻ dư → nhận ${parts.join(' + ') || 'nguyên liệu Duel Disk'}`;
            preview.style.color = '#1b7a1e';
        }
    };

    tiers.forEach((t) => {
        const lbl = document.createElement('label');
        lbl.style.cssText = `display:inline-flex;align-items:center;gap:6px;padding:7px 12px;border-radius:10px;border:2px solid ${t.color}66;background:rgba(255,250,236,.92);cursor:pointer;font:800 17px HVBV-UTM,sans-serif;color:${t.color}`;
        const cb = document.createElement('input');
        cb.type = 'checkbox';
        cb.checked = t.checked;
        cb.style.cssText = 'width:18px;height:18px;accent-color:#d97706;cursor:pointer';
        cb.onchange = () => {
            if (cb.checked) selected.add(t.q); else selected.delete(t.q);
            updatePreview();
        };
        lbl.append(cb, document.createTextNode(t.label));
        row.appendChild(lbl);
    });

    box.append(title, row, preview);
    panel.appendChild(box);
    updatePreview();

    ui.click('Button_Close', () => ui.close());
    ui.click('Button_Sure', () => {
        const quals = [...selected];
        if (!quals.length) {
            showToast('Vui lòng chọn ít nhất 1 phẩm chất thẻ.', true);
            return;
        }
        withActionLock(async () => {
            try {
                const res = await GameApi.resolveOriginalDuelCardsBulk(quals);
                overview = res.overview;
                await refreshState();
                if (activeBagUi) renderAll(activeBagUi);
                if (onChanged) await onChanged();
                ui.close();
                const items = (res.rewards || []).map((r) => ({
                    name: r.name,
                    icon: itemIconUrl(r.icon || r.itemId),
                    quality: qualityFrameIdx(r.quality || 3),
                    count: r.count,
                }));
                if (items.length) {
                    openRewardModal({ title: 'PHÂN TÁCH THÀNH CÔNG', subtitle: res.message, items });
                } else {
                    showToast(res.message);
                }
            } catch (err) {
                showToast(err.message || 'Phân tách nhanh thất bại', true);
            }
        });
    });
}

// ============================================================================
// 7. POPUP XEM TỔNG TIẾN BẬC (UIDuelDiskAtt CSB gốc — UIDuelDiskAtt.lua)
// ============================================================================
async function openGradeOverviewPopup() {
    const ui = await openHvbvScreen('UIDuelDiskAtt');
    const list = ui.el('ListView_att');
    const tpl = ui.el('Panel_att_1');
    const attTpl = ui.el('Panel_basic_att');
    [tpl, attTpl].forEach((e) => e && e.classList.add('hvu-hide'));
    if (!list || !tpl) return;

    list.innerHTML = '';
    list.style.flexDirection = 'column';
    list.style.flexWrap = 'nowrap';
    list.style.gap = '10px';

    const curGrade = Number(overview?.grade || 1);

    (overview?.grades || []).forEach((g) => {
        const row = tpl.cloneNode(true);
        row.classList.remove('hvu-hide');
        row.style.position = 'relative';
        row.style.left = '';
        row.style.bottom = '';
        const q = (n) => row.querySelector(`[data-n="${n}"]`);

        // Màu gốc UIDuelDiskAtt.lua:115-124: hiện tại #28a106, chưa mở #817f82, đã vượt #775e40
        const statColor = g.grade === curGrade ? '#28a106' : (g.grade > curGrade ? '#817f82' : '#775e40');

        const lvTxt = q('Text_level');
        if (lvTxt) {
            lvTxt.textContent = `Bậc quyết đấu: ${g.grade} (Cấp tối đa Lv${g.maxLevel})`;
            lvTxt.style.width = '405px';
            lvTxt.style.fontSize = '19px';
        }
        const nowTag = q('Image_now');
        if (nowTag) nowTag.classList.toggle('hvu-hide', !g.current);

        const inhLabel = q('Text_inherit_att');
        if (inhLabel) {
            inhLabel.textContent = `Thuộc tính kế thừa (${g.inheritPct}%):`;
            inhLabel.style.width = '280px';
        }

        const fillAttGrid = (container, pairs) => {
            if (!container || !attTpl) return;
            container.innerHTML = '';
            container.style.flexDirection = 'row';
            container.style.flexWrap = 'wrap';
            pairs.forEach(([lbl, val, ic]) => {
                const a = attTpl.cloneNode(true);
                a.classList.remove('hvu-hide');
                a.style.position = 'relative'; a.style.left = ''; a.style.bottom = '';
                const img = a.querySelector('[data-n="Image_att_type"]');
                if (img) img.style.backgroundImage = `url('${uiTex(`icon_uiattribute_attribute_${ic}.png`)}')`;
                const nm = a.querySelector('[data-n="Text_basic_name"]');
                if (nm) { nm.textContent = lbl; nm.style.color = statColor; nm.style.textShadow = 'none'; nm.style.fontWeight = '700'; }
                const num = a.querySelector('[data-n="Text_basic_num"]');
                if (num) { num.textContent = fmt(val); num.style.left = '120px'; num.style.width = '80px'; num.style.color = statColor; num.style.textShadow = 'none'; num.style.fontWeight = '800'; }
                container.appendChild(a);
            });
        };

        fillAttGrid(q('ListView_base'), [
            ['HP:', g.bonusHp, 2],
            ['Công:', g.bonusAtk, 3],
            ['Thủ:', g.bonusDef, 4],
            ['Tốc:', g.bonusSpd, 5],
        ]);
        fillAttGrid(q('ListView_inherit'), [
            ['HP:', g.inheritHp, 2],
            ['Công:', g.inheritAtk, 3],
            ['Thủ:', g.inheritDef, 4],
            ['Tốc:', g.inheritSpd, 5],
        ]);
        list.appendChild(row);
    });
}

// ============================================================================
// 8. POPUP TIẾN BẬC THÀNH CÔNG (UIDuelDiskUpSuc CSB gốc — UIDuelDiskUpSuc.lua)
// ============================================================================
async function openBreakthroughSuccessPopup(prev, next) {
    const ui = await openHvbvScreen('UIDuelDiskUpSuc');
    mountBannerTitle(ui.el('Panel_advup_effect'), 'TIẾN BẬC THÀNH CÔNG');

    const black = ui.el('Image_black_bg');
    if (black) {
        const b = black.querySelector('[data-n="Text_before"]'); if (b) b.textContent = String(prev.grade);
        const a = black.querySelector('[data-n="Text_after"]'); if (a) a.textContent = String(next.grade);
    }

    // UIDuelDiskUpSuc.lua:13-29: Bậc 2..4 mở ô thẻ mới (hiện Image_new, ẩn Image_later); Bậc 5..8 tăng Hệ số kế thừa
    const unlockedHole = next.grade <= 4 ? next.grade : 0;
    ui.show('Image_new', unlockedHole > 0);
    ui.show('Image_later', unlockedHole === 0);
    const geTxt = ui.el('Text_ge');
    if (geTxt) {
        geTxt.textContent = unlockedHole > 0 ? `Mở ô thẻ-${unlockedHole}` : 'Hệ số kế thừa thuộc tính';
        geTxt.style.width = '240px';
        geTxt.style.left = '24px';
        geTxt.style.justifyContent = 'flex-start';
    }
    if (unlockedHole === 0) {
        const later = ui.el('Image_later');
        if (later) {
            const b = later.querySelector('[data-n="Text_before"]'); if (b) b.textContent = `${prev.inheritPct}%`;
            const a = later.querySelector('[data-n="Text_after"]'); if (a) a.textContent = `${next.inheritPct}%`;
        }
    }

    const statRows = [
        ['HP', prev.hp, next.hp, 2],
        ['Công', prev.atk, next.atk, 3],
        ['Thủ', prev.def, next.def, 4],
        ['Tốc', prev.spd, next.spd, 5],
    ];
    statRows.forEach(([lbl, v0, v1, ic], idx) => {
        const p = ui.el(`Panel_att_${idx + 1}`);
        if (p) {
            const im = p.querySelector('[data-n="Image_att_type"]'); if (im) im.style.backgroundImage = `url('${uiTex(`icon_uiattribute_attribute_${ic}.png`)}')`;
            const nm = p.querySelector('[data-n="Text_basic_name"]');
            if (nm) { nm.textContent = `Duel Disk ${lbl}`; nm.style.width = '180px'; }
            const nv = p.querySelector('[data-n="Text_basic_num"]');
            if (nv) nv.textContent = '';
        }
        const sl = ui.el(`Image_skill_later_${idx + 1}`);
        if (sl) {
            const b = sl.querySelector('[data-n="Text_before"]'); if (b) { b.textContent = fmt(v0); b.style.width = '90px'; b.style.left = '-84px'; }
            const a = sl.querySelector('[data-n="Text_after"]'); if (a) { a.textContent = fmt(v1); a.style.width = '90px'; a.style.left = '66px'; }
        }
    });
}

// ============================================================================
// 9. POPUP SỔ TAY THẺ QUYẾT ĐẤU (UIDuelCard CSB gốc — UIDuelCard.lua:1-171)
//    Thuần giới thiệu thẻ gốc (không gắn nút HTML tự dựng, co khung Image_Sure_Gg sát kỹ năng)
// ============================================================================
async function openHandbookCardPopup(fam) {
    const ui = await openHvbvScreen('UIDuelCard');
    ['Panel_skill', 'Panel_skill_0', 'Panel_text'].forEach((n) => ui.hide(n));

    const dispQ = fam.highestEvo > 0 ? 5 : fam.baseQuality;
    const imgCard = ui.el('Image_card');
    if (imgCard) imgCard.style.backgroundImage = `url('${cardWholeUrl(fam.icon)}')`;
    const imgType = ui.el('Image_type');
    if (imgType) imgType.style.backgroundImage = `url('${cardRankUrl(dispQ)}')`;

    const nmEl = ui.text('Text_card_name', fam.name);
    if (nmEl) {
        nmEl.style.width = '420px';
        nmEl.style.left = '150px';
        nmEl.style.bottom = '708px';
        nmEl.style.height = '32px';
        nmEl.style.justifyContent = 'center';
        nmEl.style.fontSize = '24px';
    }
    const tpEl = ui.text('Text_type_name', fam.features || '');
    if (tpEl) { tpEl.classList.add('hvu-wrap'); tpEl.style.fontSize = '15px'; }
    const tipsEl = ui.text('Text_tips', fam.lore || '');
    if (tipsEl) {
        tipsEl.classList.add('hvu-wrap');
        tipsEl.style.bottom = '648px';
        tipsEl.style.height = '54px';
        tipsEl.style.fontSize = '15px';
        tipsEl.style.color = '#f8f1dc';
        tipsEl.style.textAlign = 'center';
    }

    for (let i = 1; i <= 5; i++) {
        ui.show(`Image_star_${i}`, i <= 5);
    }

    const list = ui.el('ListView_45');
    const tpl = ui.el('Panel_skill');
    if (list && tpl) {
        list.innerHTML = '';
        const row = tpl.cloneNode(true);
        row.classList.remove('hvu-hide');
        row.style.position = 'relative';
        row.style.left = '';
        row.style.bottom = '';
        const q = (n) => row.querySelector(`[data-n="${n}"]`);
        q('Panel_txt')?.classList.add('hvu-hide');

        const skSlot = q('Panel_skill_item');
        if (skSlot) {
            mountItem(skSlot, itemCell({
                icon: fam.skillIcon ? skillIconUrl(fam.skillIcon) : cardRoleUrl(fam.icon),
                quality: qualityFrameIdx(dispQ),
                size: 82,
            }));
        }
        const skNm = q('Text_skill_name');
        if (skNm) { skNm.textContent = `${fam.skillName || fam.name} Lv.${fam.skillLevel || 1}`; skNm.style.width = '320px'; }
        const skTp = q('Text_type_name');
        if (skTp) { skTp.textContent = 'Kỹ năng chủ động'; skTp.style.width = '200px'; }
        const tList = q('ListView_text');
        if (tList) {
            tList.innerHTML = '';
            const desc = document.createElement('div');
            desc.className = 'hvu hvu-text hvu-wrap';
            desc.style.cssText = 'position:relative;width:320px;padding:4px 6px;font-size:16px;color:#3b2009;text-shadow:none;line-height:1.38';
            desc.textContent = fam.skillDesc || '';
            tList.appendChild(desc);
        }
        list.appendChild(row);

        // UIDuelCard.lua:140-160: co ListView_45, Image_1 và Image_Sure_Gg sát vừa nội dung kỹ năng (không thừa khung trống)
        const h = 224;
        list.style.height = `${h}px`;
        list.style.bottom = `${639 - h}px`;
        const img1 = ui.el('Image_1');
        if (img1) { img1.style.height = `${h}px`; img1.style.bottom = `${640 - h}px`; }
        const bg = ui.el('Image_Sure_Gg');
        if (bg) { bg.style.height = `${390 + h}px`; bg.style.bottom = `${1022 - (390 + h)}px`; }
    }
}

// ============================================================================
// ENTRY POINT: GẮN VÀO TAB DUEL DISK (Button_chip) CỦA UIMyHeroBag
// ============================================================================
function renderAll(ui) {
    activeBagUi = ui;
    setSubTabVisuals(ui);
    if (subTab !== 'disk') disposeDiskFxOverlay();
    if (subTab === 'disk') renderDiskMain(ui);
    else if (subTab === 'identify') renderIdentifyTab(ui);
    else if (subTab === 'handbook') renderHandbookTab(ui);
}

export async function reloadDuelDisk(ui) {
    try {
        overview = await GameApi.getOriginalDuelDisk();
        renderAll(ui);
    } catch (e) {
        showToast(e.message || 'Không tải được dữ liệu Duel Disk', true);
    }
}

export async function mountDuelDiskInHeroBag(ui) {
    activeBagUi = ui;
    const panel = ui.el('Panel_dueldisk');
    if (!panel) return;
    panel.classList.remove('hvu-hide');
    ui.hide('Panel_dueldisk_unlock');
    // Ẩn ngay các node mẫu CSB (+99.9%, 99%, Đã đủ cấp, 999/9999) trước khi dữ liệu tải xong để tránh đè chữ
    const diskPane = ui.el('Panel_disk');
    if (diskPane) {
        ['Image_bubble_bg', 'Text_max', 'Panel_basic_att'].forEach((n) => {
            const e = diskPane.querySelector(`[data-n="${n}"]`);
            if (e) e.classList.add('hvu-hide');
        });
        const sh = diskPane.querySelector('[data-n="Text_shifa"]');
        if (sh) { sh.textContent = 'Điều chỉnh\nkỹ năng'; sh.style.left = '20px'; sh.style.width = '136px'; sh.style.fontSize = '15px'; }
        const inh = diskPane.querySelector('[data-n="Text_inherit_tips"]');
        if (inh) { inh.textContent = ''; inh.style.left = '244px'; inh.style.width = '432px'; }
    }
    setSubTabVisuals(ui);

    if (wiredRoot !== panel) {
        wiredRoot = panel;
        const bindSub = (btnName, targetTab) => {
            const b = panel.querySelector(`[data-n="${btnName}"]`);
            if (!b) return;
            b.classList.add('hvu-clickable');
            b.style.pointerEvents = 'auto';
            b.onclick = (ev) => {
                ev.stopPropagation();
                subTab = targetTab;
                renderAll(ui);
            };
        };
        bindSub('Button_identify', 'identify');
        bindSub('Button_dueldisk', 'disk');
        bindSub('Button_handbook', 'handbook');

        const qBtn = panel.querySelector('[data-n="Button_question"]');
        if (qBtn) {
            qBtn.classList.add('hvu-clickable');
            qBtn.style.pointerEvents = 'auto';
            qBtn.onclick = (ev) => {
                ev.stopPropagation();
                if (subTab === 'identify') {
                    openRuleModal({ title: 'Giám định Duel Disk', sections: DUEL_RULE_88 });
                } else {
                    openRuleModal({ title: 'Khảm Duel Disk', sections: DUEL_RULE_89 });
                }
            };
        }
    }

    await reloadDuelDisk(ui);
}

export function hideDuelDiskInHeroBag(ui) {
    disposeDiskFxOverlay();
    if (!ui) return;
    ui.hide('Panel_dueldisk');
    ui.hide('Panel_dueldisk_unlock');
}
