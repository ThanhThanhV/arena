// Classic — Triệu Hồi 97 tướng gốc chuẩn APK (UICall + UIObtain + UICallNew + UICallShowTips).
// Bám trực tiếp TAB_WildCatch / TAB_Drop / TAB_WildCatchLv / TAB_WildCatchLucky qua /api/original-heroes/summon/**.
// Tối ưu hiệu năng 60 FPS:
//  - Không chặn UI bằng refreshState() (/api/state 15 bảng) hay getOriginalHeroCollection() sau mỗi lượt quay;
//    dùng thẳng res.state từ API triệu hồi và đồng bộ thanh tài nguyên bằng refreshHeader() chạy nền.
//  - Một Spine overlay duy nhất cho đài triệu hồi (uieffect_1: introPage → holdon → lotteryStart, đổi skin pf_1/pf_2/pf_3 tức thì 0ms).
//  - Tái sử dụng trực tiếp cửa sổ UIObtain khi bấm "Thêm 1/10 lần", hiệu ứng lật bài thuần GPU (transform/opacity), không filter: drop-shadow nặng.
//  - Màn khoe tướng 5★ mới chuẩn UICallNew.csb (splash art HeroDraw, Spine uieffect_107, 3-4 kỹ năng gốc, giọng nói tướng).

import { itemCell, mountItem, openHvbvScreen, setOriginalStars, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { playHeroVoice, playUiSfx } from '../engine/audio.js';
import { GameApi } from '../core/api.js';
import { openComicConfirmModal } from '../core/confirm.js';
import { escapeHtml, fmtCompact, refreshHeader, showToast, withActionLock } from '../core/state.js';
import { openNativeSkillTips } from './original-hero-popups.js';
import { mountSummonStorageToggle } from '../core/summon-storage.js';

const ICON_BASE = '/classic-game/res/icon/';
const SKIP_STORAGE_KEY = 'hvbv_summon_skip_anim';
const CJK_RE = /[\u4e00-\u9fff]/;

const RACE_ICONS = {
    1: 'common_33.png',
    2: 'common_34.png',
    3: 'common_35.png',
    4: 'common_36.png',
    5: 'common_37.png',
    6: 'common_32.png',
    7: 'common_382.png',
};

const HERO_TYPE_ICONS = { 1: 'common_28.png', 2: 'common_29.png', 3: 'common_30.png', 4: 'common_31.png' };
const HERO_TYPE_NAMES = { 1: 'Đỡ Đòn', 2: 'Chiến Sĩ', 3: 'Pháp Sư', 4: 'Hỗ Trợ' };

// Khớp UICall.lua:669 (Cao cấp = pf_3), 698 (Cơ bản = pf_2), 713 (Tình bạn = pf_1)
const BANNERS = [
    {
        key: 'NORMAL', btn: 'Button_select', text: 'Text_nomel_call', skin: 'pf_2',
        label: 'Cơ bản',
        desc: 'Triệu hồi 1–5★ · 1 lượt miễn phí/ngày · +1 điểm rương/lượt',
    },
    {
        key: 'PREMIUM', btn: 'Button_select_high', text: 'Text_high_call', skin: 'pf_3',
        label: 'Cao cấp',
        desc: 'Triệu hồi 3–5★ · 10 lượt chắc chắn 5★ · +20 điểm rương/lượt',
    },
    {
        key: 'FRIENDSHIP', btn: 'Button_select_friend', text: 'Text_friend_call', skin: 'pf_1',
        label: 'Tình bạn',
        desc: 'Triệu hồi 2–5★ bằng Điểm Tình Bạn · +2 điểm rương/lượt',
    },
];

// Cache nhẹ danh sách tướng playable cho UICallShowTips & kỹ năng cho UICallNew (nạp nền, không chặn UI)
let cachedPlayableHeroes = null;
let playablePromise = null;
const heroDetailCache = new Map();

function getPlayableHeroesLazy() {
    if (cachedPlayableHeroes) return Promise.resolve(cachedPlayableHeroes);
    if (!playablePromise) {
        playablePromise = GameApi.getOriginalHeroCollection()
            .then((col) => {
                cachedPlayableHeroes = (col?.heroes || [])
                    .map(e => e?.source)
                    .filter(s => s && s.playable === true);
                return cachedPlayableHeroes;
            })
            .catch(() => [])
            .finally(() => { playablePromise = null; });
    }
    return playablePromise;
}

async function getHeroSourceDetail(originalHeroId) {
    const id = Number(originalHeroId);
    if (!id) return null;
    if (heroDetailCache.has(id)) return heroDetailCache.get(id);
    try {
        const d = await GameApi.getOriginalHeroSourceData(id);
        heroDetailCache.set(id, d);
        return d;
    } catch {
        return null;
    }
}

const fmtHms = (sec) => {
    const s = Math.max(0, Math.floor(sec));
    return [Math.floor(s / 3600), Math.floor((s % 3600) / 60), s % 60]
        .map(v => String(v).padStart(2, '0')).join(':');
};

const itemIconUrl = (itemId) => `${ICON_BASE}Item/item_${itemId}.png`;

function ensureSummonCss() {
    if (document.getElementById('hv-summon-css')) return;
    const st = document.createElement('style');
    st.id = 'hv-summon-css';
    st.textContent = `
        @keyframes clCardPop {
            0%   { opacity: 0; transform: scale(.76) translateY(22px); }
            65%  { opacity: 1; transform: scale(1.04) translateY(-3px); }
            100% { opacity: 1; transform: scale(1) translateY(0); }
        }
        @keyframes clGlowPulse {
            0%, 100% { box-shadow: 0 0 12px rgba(255, 214, 77, .65); }
            50%      { box-shadow: 0 0 24px rgba(255, 214, 77, .98); }
        }
        @keyframes clRarePulse {
            0%, 100% { box-shadow: 0 0 14px rgba(244, 114, 182, .75), 0 0 26px rgba(250, 204, 21, .45); }
            50%      { box-shadow: 0 0 26px rgba(244, 114, 182, 1), 0 0 38px rgba(250, 204, 21, .8); }
        }
        @keyframes clPortalFlash {
            0%   { opacity: 0; }
            40%  { opacity: .88; }
            100% { opacity: 0; }
        }
        @keyframes clBoxPulse {
            0%, 100% { transform: scale(1); }
            50%      { transform: scale(1.07); }
        }
        .cl-altar-backdrop {
            position: absolute; inset: 0; pointer-events: none; z-index: 0;
            transition: background .35s ease;
        }
        .cl-altar-backdrop.pf_3 {
            background: radial-gradient(circle at 50% 42%, rgba(250,204,21,.22) 0%, rgba(124,58,237,.22) 34%, rgba(10,12,28,.88) 74%);
        }
        .cl-altar-backdrop.pf_2 {
            background: radial-gradient(circle at 50% 42%, rgba(56,189,248,.22) 0%, rgba(30,64,175,.22) 34%, rgba(10,16,32,.88) 74%);
        }
        .cl-altar-backdrop.pf_1 {
            background: radial-gradient(circle at 50% 42%, rgba(244,114,182,.22) 0%, rgba(157,23,77,.20) 34%, rgba(16,12,28,.88) 74%);
        }
        .cl-summon-flash {
            position: absolute; inset: 0; z-index: 80; pointer-events: none;
            background: radial-gradient(circle at 50% 45%, #fffbeb 0%, #fde047 36%, rgba(168,85,247,.85) 75%, rgba(15,23,42,.95) 100%);
            animation: clPortalFlash .55s ease-out forwards;
        }
        .cl-skip-overlay {
            position: absolute; inset: 0; z-index: 75; cursor: pointer;
            display: flex; align-items: flex-end; justify-content: center; padding-bottom: 120px;
            background: rgba(8, 10, 22, .18);
        }
        .cl-skip-pill {
            padding: 8px 20px; border-radius: 99px;
            background: rgba(15, 23, 42, .82); border: 1.5px solid rgba(253, 224, 71, .7);
            color: #fef08a; font: 700 15px/1.2 'HVBV-UTM', system-ui, sans-serif;
            letter-spacing: .3px;
        }
        .cl-pity-bar {
            position: absolute; inset: 0; display: flex; align-items: center; justify-content: center; gap: 6px;
            padding: 0 14px; font: 700 19px/1.2 'HVBV-UTM', system-ui, sans-serif;
            color: #f8fafc; text-shadow: 0 2px 4px rgba(0,0,0,.9); white-space: nowrap;
        }
        .cl-pity-num { color: #fde047; font-size: 25px; font-weight: 900; }
        .cl-pity-star { color: #fbbf24; font-size: 22px; font-weight: 900; }
        .cl-pity-rare { color: #f472b6; font-size: 16px; font-weight: 800; margin-left: 6px; }
        .cl-check-mark {
            position: absolute; inset: 4px; border-radius: 8px;
            display: flex; align-items: center; justify-content: center;
            font-size: 26px; font-weight: 900; color: #fde047;
            text-shadow: 0 2px 5px rgba(0,0,0,.95); pointer-events: none;
            transition: opacity .15s ease, transform .15s ease;
        }
        .cl-box-ring {
            position: absolute; inset: -3px; border-radius: 50%; pointer-events: none;
            -webkit-mask: radial-gradient(farthest-side, transparent calc(100% - 7px), #000 calc(100% - 6px));
            mask: radial-gradient(farthest-side, transparent calc(100% - 7px), #000 calc(100% - 6px));
        }
        .cl-box-ready { animation: clBoxPulse 1.15s ease-in-out infinite; }
        .cl-reddot {
            position: absolute; right: 2px; top: 2px; width: 14px; height: 14px; border-radius: 50%;
            background: radial-gradient(circle at 35% 35%, #ff8a8a, #dc2626);
            border: 2px solid #fff7ed; box-shadow: 0 1px 4px rgba(0,0,0,.7); pointer-events: none; z-index: 9;
        }
        .cl-tab-active {
            transform: translateY(-3px) scale(1.04);
            box-shadow: 0 0 14px rgba(253, 224, 71, .55);
            border-radius: 12px;
        }
        .cl-tab-inactive { opacity: .82; }
        .cl-obtain-card { will-change: transform, opacity; cursor: pointer; border-radius: 12px; }
        .cl-obtain-card.pop { animation: clCardPop .34s cubic-bezier(.22, 1, .36, 1) both; }
        .cl-obtain-card.gold-ring { animation-name: clCardPop; box-shadow: 0 0 16px rgba(250,204,21,.85); }
        .cl-obtain-card.gold-ring::after {
            content: ''; position: absolute; inset: -2px; border-radius: 12px; pointer-events: none;
            border: 2px solid #fde047; animation: clGlowPulse 1.6s ease-in-out infinite;
        }
        .cl-obtain-card.rare-ring::after {
            content: ''; position: absolute; inset: -3px; border-radius: 12px; pointer-events: none;
            border: 2.5px solid #f472b6; animation: clRarePulse 1.4s ease-in-out infinite;
        }
        .cl-obtain-costbar {
            display: flex; align-items: center; justify-content: center; gap: 6px;
            height: 36px; padding: 0 14px; border-radius: 18px;
            background: rgba(15, 23, 42, .86); border: 1.5px solid rgba(251, 191, 36, .55);
            color: #fef3c7; font: 700 17px/1 'HVBV-UTM', system-ui, sans-serif;
            white-space: nowrap;
        }
        .cl-obtain-costbar img { width: 28px; height: 28px; object-fit: contain; }
        .cl-obtain-costbar.short { color: #fca5a5; border-color: rgba(248, 113, 113, .7); }
        .cl-obtain-costbar.free { color: #86efac; border-color: rgba(74, 222, 128, .75); }
        .cl-callnew-vignette {
            position: absolute; left: 0; right: 0; bottom: 0; height: 470px; pointer-events: none; z-index: 4;
            background: linear-gradient(180deg, rgba(8,10,22,0) 0%, rgba(8,10,22,.68) 38%, rgba(8,10,22,.94) 100%);
        }
        .cl-callnew-header {
            position: absolute; left: 24px; right: 24px; bottom: 230px; z-index: 12; pointer-events: none;
            display: flex; flex-direction: column; align-items: center; gap: 6px;
        }
        .cl-callnew-namerow {
            display: inline-flex; align-items: center; justify-content: center; gap: 10px;
            padding: 4px 18px; border-radius: 99px;
            background: rgba(10, 12, 26, .65); border: 1px solid rgba(253, 224, 71, .35);
        }
        .cl-callnew-namerow img { width: 46px; height: 46px; object-fit: contain; }
        .cl-callnew-namerow span {
            font: 900 34px/1.15 'HVBV-UTM', system-ui, sans-serif;
            text-shadow: 0 3px 10px rgba(0,0,0,.95); white-space: nowrap;
        }
        .cl-callnew-rolerow {
            display: inline-flex; align-items: center; justify-content: center; gap: 8px;
            padding: 3px 14px; border-radius: 99px; background: rgba(15, 23, 42, .72);
        }
        .cl-callnew-rolerow img { width: 32px; height: 32px; object-fit: contain; }
        .cl-callnew-rolerow span {
            font: 700 20px/1.2 'HVBV-UTM', system-ui, sans-serif; color: #fef3c7;
            text-shadow: 0 2px 6px rgba(0,0,0,.95);
        }
        .cl-callnew-stars {
            position: absolute; left: 50%; transform: translateX(-50%); bottom: 378px;
            display: flex; gap: 6px; pointer-events: none; z-index: 12;
        }
        .cl-callnew-stars span {
            font-size: 36px; color: #fde047; text-shadow: 0 2px 10px rgba(245,158,11,.95), 0 0 3px #000;
        }
    `;
    document.head.appendChild(st);
}

function scrubCjk(ui) {
    if (!ui?.root) return;
    ui.root.querySelectorAll('.hvu-text').forEach((el) => {
        if (CJK_RE.test(el.textContent || '')) el.textContent = '';
    });
}

function setCardImg(el, modelId) {
    if (!el || !modelId) return;
    const primary = `${ICON_BASE}HeroRewardHead/herorewardhead_${modelId}.png`;
    const fallback = `${ICON_BASE}HeroHead/herohead_${modelId}.png`;
    el.style.backgroundSize = 'cover';
    el.style.backgroundPosition = 'center';
    el.style.backgroundImage = `url('${primary}'), url('${fallback}')`;
}

// =====================================================================
// MÀN KHOE TƯỚNG 5★ MỚI CHUẨN APK (UICallNew.csb + uieffect_107)
// =====================================================================
async function openCallNewShowcase(pull) {
    if (!pull) return;
    ensureSummonCss();
    const ui = await openHvbvScreen('UICallNew', { touchClose: false });
    scrubCjk(ui);
    playHeroVoice(pull.originalHeroId || pull.modelId);

    // Ẩn nút off-screen / các node xoay lệch của CSB gốc để dựng thanh thông tin thẳng, sắc nét
    ['Button_share', 'Button_commentary', 'Button_skill', 'Text_skill_des', 'Panel_star',
        'Image_race', 'Text_hero_name', 'Image_type', 'Text_type_des']
        .forEach(n => ui.hide(n));

    // Giữ ảnh splash art sáng rõ toàn màn hình (không bị lớp đen Panel_touch phủ mờ)
    const touchPanel = ui.el('Panel_touch');
    if (touchPanel) {
        touchPanel.style.background = 'transparent';
        touchPanel.style.backgroundColor = 'transparent';
        touchPanel.style.zIndex = '6';
    }
    const blackPanel = ui.el('Panel_black');
    if (blackPanel) blackPanel.style.zIndex = '0';

    const heroBg = ui.el('Image_hero_bg');
    if (heroBg && pull.modelId) {
        heroBg.style.zIndex = '1';
        heroBg.style.backgroundImage = `url('${ICON_BASE}HeroDraw/herodraw_${pull.modelId}.png'), url('${ICON_BASE}HeroRewardHead/herorewardhead_${pull.modelId}.png'), url('${ICON_BASE}HeroHead/herohead_${pull.modelId}.png')`;
        heroBg.style.backgroundSize = 'cover';
        heroBg.style.backgroundPosition = 'center';
    }

    const root1 = ui.el('Panel_root1') || ui.root;
    root1.style.zIndex = '8';
    const vignette = document.createElement('div');
    vignette.className = 'cl-callnew-vignette';
    root1.insertBefore(vignette, root1.firstChild);

    ui.show('Image_new', Boolean(pull.isNew));
    const rareEl = ui.el('Image_rare');
    if (rareEl) {
        const showRare = Boolean(pull.rareFiveStar || Number(pull.stars || 0) >= 5);
        ui.show(rareEl, showRare);
        if (showRare) {
            rareEl.style.left = '548px';
            rareEl.style.bottom = '1030px';
            rareEl.style.width = '144px';
            rareEl.style.height = '144px';
        }
    }

    // Thanh tên + hệ + nghề căn giữa thẳng hàng (không nghiêng, không tách rời)
    const raceIcon = RACE_ICONS[pull.race];
    const typeIcon = HERO_TYPE_ICONS[pull.type];
    const heroNameTxt = pull.originalName || pull.name || `Anh Hùng #${pull.originalHeroId}`;
    const roleLabel = `${HERO_TYPE_NAMES[pull.type] || 'Anh Hùng'}${pull.rareFiveStar ? ' · 5★ Hiếm' : ''}`;
    const header = document.createElement('div');
    header.className = 'cl-callnew-header';
    header.innerHTML = `
        <div class="cl-callnew-namerow">
            ${raceIcon ? `<img src="${uiTex(raceIcon)}" alt="">` : ''}
            <span style="color:${pull.rareFiveStar ? '#f9a8d4' : '#fde047'}">${escapeHtml(heroNameTxt)}</span>
        </div>
        <div class="cl-callnew-rolerow">
            ${typeIcon ? `<img src="${uiTex(typeIcon)}" alt="">` : ''}
            <span class="cl-callnew-roletxt">${escapeHtml(roleLabel)}</span>
        </div>
    `;
    root1.appendChild(header);

    // Hiển thị sao gốc chuẩn setOriginalStars (thay cho chữ ★ tự dựng) sau khi hiệu ứng bùng nổ kết thúc
    const showNativeCallNewStars = (starNum) => {
        const panelStar = ui.el('Panel_star');
        const panelStarHigh = ui.el('Panel_star_high');
        if (panelStar || panelStarHigh) {
            if (panelStar) {
                panelStar.style.left = '260px';
                panelStar.style.bottom = '466px';
                panelStar.style.width = '200px';
                panelStar.style.transform = 'none';
                panelStar.style.zIndex = '10';
            }
            setOriginalStars(panelStar, panelStarHigh, Math.max(1, Number(starNum || 5)));
        }
    };
    const fxOverlay = createUiSpineOverlay(root1, 14, 0.7);
    if (fxOverlay) {
        const starNum = Number(pull.stars || 5);
        const initAnim = starNum >= 5 ? (pull.rareFiveStar ? 'animation_6' : 'animation_5') : 'animation_4';
        fxOverlay.play(107, 360, 485, {
            anim: initAnim,
            loop: false,
            scale: 0.72,
            z: 8,
            tag: 'star',
            onComplete: () => {
                if (starNum >= 5 && pull.rareFiveStar) {
                    fxOverlay.playAnim('star', 'animation_7', true);
                } else {
                    showNativeCallNewStars(starNum);
                }
            },
        });
    } else {
        showNativeCallNewStars(Number(pull.stars || 5));
    }

    // Nạp đúng 3–4 kỹ năng gốc & icon thật từ playable catalog / source-data (tránh lặp placeholder 10001)
    ui.hide('Panel_skill_four');
    ui.hide('Panel_skill_three');
    Promise.all([getPlayableHeroesLazy(), getHeroSourceDetail(pull.originalHeroId)]).then(([playableList, detail]) => {
        if (!ui.root || !ui.root.isConnected) return;
        const catalogHero = (playableList || []).find(h => Number(h.id) === Number(pull.originalHeroId));
        const typeInfo = detail?.source?.s_HeroTypeInfo || catalogHero?.roleName;
        const roleSpan = header.querySelector('.cl-callnew-roletxt');
        if (typeInfo && roleSpan) {
            roleSpan.textContent = `${typeInfo}${pull.rareFiveStar ? ' · 5★ Hiếm' : ''}`;
        }

        let skills = [...(catalogHero?.skills || []), ...(catalogHero?.extraSkills || [])].slice(0, 4);
        if (!skills.length && detail) {
            const groups = [...(detail.skills || []), ...(detail.extraSkills || [])].slice(0, 4);
            skills = groups.map((g) => {
                const lv0 = g?.levels?.[0];
                const vals = lv0?.values || [];
                return {
                    groupId: g?.groupId,
                    icon: vals[17] || lv0?.icon || null,
                    name: vals[18] || 'Kỹ năng',
                    description: vals[14] || '',
                    _row: lv0 || null,
                };
            });
        }
        if (!skills.length) return;

        const panelName = skills.length === 3 ? 'Panel_skill_three' : 'Panel_skill_four';
        const panel = ui.el(panelName);
        if (!panel) return;
        ui.show(panel, true);
        panel.style.bottom = '54px';
        panel.style.zIndex = '12';
        skills.forEach((sk, idx) => {
            const slot = panel.querySelector(`[data-n="Panel_skill_${idx + 1}"]`);
            if (!slot) return;
            slot.classList.remove('hvu-hide');
            const ic = slot.querySelector('[data-n="Image_skill_icon"]');
            if (ic && sk.icon) {
                ic.style.backgroundImage = `url('${ICON_BASE}Skill/skill_${sk.icon}.png')`;
                ic.style.backgroundSize = 'cover';
            }
            slot.style.pointerEvents = 'auto';
            slot.style.cursor = 'pointer';
            slot.onclick = (ev) => {
                ev.stopPropagation();
                openNativeSkillTips(sk, 1, sk._row || null);
            };
        });
    });

    const tipsEl = ui.el('Text_tips');
    if (tipsEl) {
        tipsEl.classList.remove('hvu-hide');
        tipsEl.textContent = 'Chạm bất kỳ đâu để tiếp tục';
        tipsEl.style.bottom = '16px';
        tipsEl.style.zIndex = '12';
        tipsEl.style.fontSize = '18px';
        tipsEl.style.color = '#e2e8f0';
        tipsEl.style.textShadow = '0 2px 6px #000';
    }

    return new Promise((resolve) => {
        let done = false;
        const finish = () => {
            if (done) return;
            done = true;
            if (fxOverlay) fxOverlay.dispose();
            ui.close();
            resolve();
        };
        ui.click('Panel_touch', finish);
        ui.all('Button_back').forEach(b => ui.click(b, finish));
    });
}

// =====================================================================
// TÍNH CHI PHÍ CHO NÚT "THÊM X LẦN" TRÊN UIObtain (CHUẨN UIObtain.lua)
// =====================================================================
function computeCostInfo(st, bannerKey, count) {
    if (!st) return { iconId: 1003, text: '', cls: '' };
    if (bannerKey === 'NORMAL') {
        if (count === 1 && st.normalFreeAvailable) {
            return { iconId: null, text: 'Miễn phí triệu hồi!', cls: 'free' };
        }
        const need = count === 10 ? st.normalTenTickets : st.normalSingleTickets;
        return {
            iconId: 1002,
            text: `${fmtCompact(st.normalTickets)} / ${need}`,
            cls: st.normalTickets >= need ? '' : 'short',
        };
    }
    if (bannerKey === 'FRIENDSHIP') {
        const need = count === 10 ? st.friendTenPoints : st.friendSinglePoints;
        return {
            iconId: 8027,
            text: `${fmtCompact(st.friendshipPoints)} / ${need}`,
            cls: st.friendshipPoints >= need ? '' : 'short',
        };
    }
    // PREMIUM
    if (count === 1 && st.premiumFreeAvailable) {
        return { iconId: null, text: 'Miễn phí triệu hồi!', cls: 'free' };
    }
    const needTickets = count === 10 ? st.premiumTenTickets : st.premiumSingleTickets;
    if (st.premiumTickets >= needTickets) {
        return {
            iconId: 1003,
            text: `${fmtCompact(st.premiumTickets)} / ${needTickets}`,
            cls: '',
        };
    }
    const needGems = count === 10
        ? (st.premiumTenTickets - st.premiumTickets) * st.premiumTenGemsPerTicket
        : st.premiumSingleGems;
    const text = count === 10 && st.premiumTickets > 0
        ? `${st.premiumTickets} Vé + ${fmtCompact(needGems)} KC`
        : `${fmtCompact(st.gems)} / ${fmtCompact(needGems)}`;
    return {
        iconId: 8002,
        text,
        cls: st.gems >= needGems ? '' : 'short',
    };
}

// =====================================================================
// RENDER 1 THẺ KẾT QUẢ TRÊN UIObtain (GPU-COMPOSITED, KHÔNG DROP-SHADOW NẶNG)
// =====================================================================
function renderObtainCard(cardEl, pull, delayMs, onInspect) {
    if (!cardEl || !pull) return;
    const stars = Math.max(1, Math.min(5, Number(pull.stars || 3)));
    const q = pull.rareFiveStar ? 6 : stars;

    cardEl.classList.remove('pop', 'gold-ring', 'rare-ring');
    cardEl.classList.add('cl-obtain-card');
    const qBg = cardEl.querySelector('[data-n="Image_quality_bg"]');
    if (qBg) qBg.style.backgroundImage = `url('${ICON_BASE}CallCard/quality_${q}.png')`;

    setCardImg(cardEl.querySelector('[data-n="Image_hero"]'), pull.modelId);

    for (let s = 1; s <= 5; s++) {
        const sp = cardEl.querySelector(`[data-n="Panel_star_${s}"]`);
        if (sp) sp.classList.toggle('hvu-hide', s !== stars);
    }

    const raceEl = cardEl.querySelector('[data-n="Image_race_type"]');
    const raceIcon = RACE_ICONS[pull.race];
    if (raceEl && raceIcon) raceEl.style.backgroundImage = `url('${uiTex(raceIcon)}')`;

    const nameEl = cardEl.querySelector('[data-n="Text_hero_name"]');
    if (nameEl) {
        nameEl.textContent = pull.originalName || pull.name || `#${pull.originalHeroId}`;
        nameEl.style.color = pull.rareFiveStar ? '#f9a8d4' : (stars >= 5 ? '#fde047' : '#ffffff');
        nameEl.style.background = 'rgba(12,10,24,.92)';
        nameEl.style.borderRadius = '6px';
        nameEl.style.padding = '2px 6px';
        nameEl.style.maxWidth = '134px';
        nameEl.style.fontSize = '15px';
        nameEl.style.whiteSpace = 'nowrap';
        nameEl.style.overflow = 'hidden';
        nameEl.style.textOverflow = 'ellipsis';
        nameEl.style.display = 'block';
        nameEl.style.textAlign = 'center';
        nameEl.style.textShadow = '0 1px 3px #000';
    }

    // Ẩn Image_more (texture gốc lỗi chữ), gắn huy hiệu NEW / HIẾM sạch đẹp
    const more = cardEl.querySelector('[data-n="Image_more"]');
    if (more) more.classList.add('hvu-hide');
    cardEl.querySelectorAll('.cl-new-pill').forEach(x => x.remove());
    if (pull.isNew || pull.rareFiveStar) {
        const pill = document.createElement('div');
        pill.className = 'hvu hvu-text cl-new-pill';
        const isRare = Boolean(pull.rareFiveStar);
        pill.style.cssText = `right:4px;top:4px;bottom:auto;width:auto;height:22px;padding:0 7px;border-radius:10px;`
            + `background:${isRare ? 'linear-gradient(#ec4899,#9333ea)' : 'linear-gradient(#ff6a3d,#d62828)'};`
            + `border:1px solid #ffe48a;color:#fff;font-size:12px;font-weight:900;z-index:6;text-shadow:0 1px 2px #000`;
        pill.textContent = isRare ? (pull.isNew ? 'HIẾM · NEW' : 'HIẾM') : 'NEW';
        cardEl.appendChild(pill);
    }

    // Chế độ Lưu Kho: tướng đã tách thành mảnh → nhãn "Mảnh ×N"
    cardEl.querySelectorAll('.cl-shard-pill').forEach(x => x.remove());
    if (pull.storedAsShards) {
        const sp = document.createElement('div');
        sp.className = 'hvu hvu-text cl-shard-pill';
        sp.style.cssText = 'left:50%;transform:translateX(-50%);bottom:34px;width:auto;height:24px;padding:0 9px;border-radius:12px;'
            + 'background:linear-gradient(#0ea5e9,#1e40af);border:1px solid #bae6fd;color:#fff;font-size:14px;font-weight:900;'
            + 'z-index:7;white-space:nowrap;text-shadow:0 1px 2px #000';
        sp.textContent = `Mảnh ×${pull.shardCount}`;
        cardEl.appendChild(sp);
    }

    if (stars >= 5) {
        cardEl.classList.add(pull.rareFiveStar ? 'rare-ring' : 'gold-ring');
    }

    cardEl.style.animationDelay = `${Math.max(0, delayMs)}ms`;
    // Force reflow nhẹ để phát lại @keyframes khi tái sử dụng UIObtain
    void cardEl.offsetWidth;
    if (delayMs >= 0) cardEl.classList.add('pop');

    cardEl.style.pointerEvents = 'auto';
    cardEl.onclick = (ev) => {
        ev.stopPropagation();
        if (onInspect) onInspect(pull);
    };
}

// =====================================================================
// MÀN KẾT QUẢ UIObtain (TÁI SỬ DỤNG TRỰC TIẾP KHI BẤM "THÊM X LẦN")
// =====================================================================
async function openObtainSession(initialResult, { bannerKey, count, skipAnim, getState, onPullAgain }) {
    ensureSummonCss();
    const ui = await openHvbvScreen('UIObtain', { touchClose: false });
    scrubCjk(ui);
    const fxOverlay = createUiSpineOverlay(ui.el('Panel_root1') || ui.root, 22, 0.6);

    const closeModal = () => {
        if (fxOverlay) fxOverlay.dispose();
        ui.close();
    };

    // Chuyển Panel_cost thành thanh chi phí chuẩn sắc nét ngay trên Button_again
    const costPanel = ui.el('Panel_cost');
    let costBar = null;
    if (costPanel) {
        costPanel.innerHTML = '';
        costPanel.style.left = '450px';
        costPanel.style.bottom = '126px';
        costPanel.style.width = '238px';
        costPanel.style.height = '38px';
        costPanel.style.display = 'flex';
        costPanel.style.alignItems = 'center';
        costPanel.style.justifyContent = 'center';
        costBar = document.createElement('div');
        costBar.className = 'cl-obtain-costbar';
        costPanel.appendChild(costBar);
    }

    const tipsEl = ui.el('Text_tips');
    if (tipsEl) {
        tipsEl.classList.remove('hvu-hide');
        tipsEl.textContent = 'Chạm vào thẻ tướng để xem chi tiết & kỹ năng';
        tipsEl.style.bottom = '14px';
        tipsEl.style.fontSize = '15px';
        tipsEl.style.color = '#cbd5e1';
        tipsEl.style.textShadow = '0 1px 4px #000';
    }

    const updateCostUi = () => {
        const allowAgain = Boolean(onPullAgain && bannerKey && bannerKey !== 'LUCKY_BOX' && bannerKey !== 'TUTORIAL');
        ui.show('Button_again', allowAgain);
        ui.show('Panel_cost', allowAgain);
        if (!allowAgain || !costBar) return;
        const info = computeCostInfo(getState?.(), bannerKey, count);
        costBar.className = `cl-obtain-costbar${info.cls ? ' ' + info.cls : ''}`;
        costBar.innerHTML = `${info.iconId ? `<img src="${itemIconUrl(info.iconId)}" alt="">` : ''}<span>${escapeHtml(info.text)}</span>`;
        ui.text('Text_again', `Thêm ${count} lần`);
    };

    const renderResult = async (result, isSkip) => {
        const pulls = result?.pulls || [];
        const isTen = pulls.length > 1;
        fxOverlay?.clearPrefix('card:');

        // Nếu không bật bỏ qua hoạt ảnh và trúng 5★ mới hoặc 5★ hiếm → mở màn khoe tướng UICallNew trước (chuẩn UIObtain.lua:379)
        if (!isSkip) {
            const spotlight = pulls.find(p => Number(p?.stars || 0) >= 5 && (p.isNew || p.rareFiveStar));
            if (spotlight) {
                await openCallNewShowcase(spotlight);
            }
        }

        playUiSfx(isTen ? 'callsecond' : 'callfirst');
        const featured = [...pulls].sort((a, b) => Number(b?.stars || 0) - Number(a?.stars || 0))[0];
        if (featured && (Number(featured.stars || 0) >= 5 || pulls.length === 1)) {
            setTimeout(() => playHeroVoice(featured.originalHeroId || featured.modelId), 200);
        }

        ui.show('Panel_ten', isTen);
        ui.show('Panel_one', !isTen);

        const inspect = (p) => openCallNewShowcase(p);
        const burstOnCard = (cardEl, p, idx) => {
            if (!fxOverlay || !cardEl || Number(p?.stars || 0) < 5) return;
            const left = parseFloat(cardEl.style.left || '360') || 360;
            const bottom = parseFloat(cardEl.style.bottom || '640') || 640;
            const w = parseFloat(cardEl.style.width || '158') || 158;
            const h = parseFloat(cardEl.style.height || '242') || 242;
            const cx = left + w / 2;
            const cy = bottom + h / 2;
            const effId = p.rareFiveStar ? 201 : 3;
            fxOverlay.play(effId, cx, cy, { anim: 'animation', loop: false, scale: isTen ? 0.55 : 0.9, z: 6, tag: `card:${idx}` });
        };

        if (isTen) {
            for (let i = 1; i <= 10; i++) {
                const card = ui.el(`Panel_card_${i}`);
                const p = pulls[i - 1];
                if (!card) continue;
                card.classList.toggle('hvu-hide', !p);
                if (p) {
                    const delay = isSkip ? 0 : (i - 1) * 45;
                    renderObtainCard(card, p, delay, inspect);
                    if (!isSkip && Number(p.stars || 0) >= 5) {
                        setTimeout(() => burstOnCard(card, p, i), delay + 140);
                    }
                }
            }
        } else if (pulls[0]) {
            const card = ui.el('Panel_card');
            renderObtainCard(card, pulls[0], 0, inspect);
            if (!isSkip && Number(pulls[0].stars || 0) >= 5) {
                setTimeout(() => burstOnCard(card, pulls[0], 0), 120);
            }
        }

        updateCostUi();
    };

    const againBtn = ui.el('Button_again');
    if (againBtn) {
        ui.click(againBtn, async () => {
            if (!onPullAgain) return;
            const nextResult = await onPullAgain(count);
            if (nextResult) {
                await renderResult(nextResult, skipAnim);
            }
        });
    }
    ui.click('Button_sure', closeModal);

    await renderResult(initialResult, skipAnim);
    return ui;
}

/** Bảng 10 thẻ UIObtain cho nguồn tướng khác (Rút 1000): chỉ xem, không có nút "Thêm". */
export const showHeroCards = (pulls, skipAnim = false) => openObtainSession({ pulls }, { bannerKey: null, count: pulls.length, skipAnim });

// =====================================================================
// MÀN CHÍNH TRIỆU HỒI (UICall.csb + uieffect_1 + uieffect_86)
// =====================================================================
export async function openSummon() {
    ensureSummonCss();
    const ui = await openHvbvScreen('UICall', { touchClose: false });
    scrubCjk(ui);
    playUiSfx('callcharacter');

    // Ẩn các node không dùng trên bản chơi đơn
    ['Button_recommend', 'Button_gift', 'Panel_gift_effect', 'ListView_choose',
        'Image_call_title', 'Text_call_num', 'Text_2', 'Imaget_call_one_show', 'Imaget_call_ten_show']
        .forEach(n => ui.all(n).forEach(e => ui.hide(e)));

    // Dọn sạch text placeholder của CSB gốc NGAY TRƯỚC KHI API TRẢ VỀ (hết chớp chữ Trung / "Tài khoản" / "99999")
    ui.text('Text_1', 'Đang kết nối đài triệu hồi...');
    ui.text('Text_times', '');
    ui.text('Text_times_high', '');
    ui.text('Text_expends_num', '...');
    ui.text('Text_rate', '0/1.000');
    ui.hide('Panel_first_reward');

    // Nút chuyển chế độ nhận tướng: Kho Anh Hùng / Lưu Kho (mảnh) — tính năng thêm, không có trong bản gốc
    mountSummonStorageToggle(ui.root, { left: 12, bottom: 628, width: 196, toast: showToast });

    let selectedBanner = 'PREMIUM';
    let skipAnim = localStorage.getItem(SKIP_STORAGE_KEY) === '1';
    let summonState = null;
    let timer = null;
    let resetEpochSec = 0;
    let altarReady = false;

    // 1. Khóa stacking context của Panel_effect (z-index:0 + isolation:isolate) để Spine nền LUÔN nằm DƯỚI mọi nút/tab/chữ UI!
    const panelBlack = ui.el('Panel_black');
    if (panelBlack) panelBlack.style.zIndex = '0';
    ['Image_1', 'Image_4', 'Image_expends', 'Panel_first_reward', 'Imaget_call_one_bg', 'Imaget_call_ten_bg',
        'Button_call_one', 'Button_call_ten', 'CheckBox_jump'].forEach((n) => {
        const el = ui.el(n);
        if (el) el.style.zIndex = '6';
    });
    ['Panel_68', 'Button_mark', 'Button_box', 'Button_back'].forEach((n) => {
        const el = ui.el(n);
        if (el) el.style.zIndex = '10';
    });

    const panelEffect = ui.el('Panel_effect');
    let backdrop = null;
    let altarOverlay = null;
    if (panelEffect) {
        panelEffect.style.pointerEvents = 'none';
        panelEffect.style.zIndex = '1';
        panelEffect.style.isolation = 'isolate';
        panelEffect.style.overflow = 'hidden';
        backdrop = document.createElement('div');
        backdrop.className = 'cl-altar-backdrop pf_3';
        panelEffect.appendChild(backdrop);

        altarOverlay = createUiSpineOverlay(panelEffect, 2, 0.72);
        if (altarOverlay) {
            // Tọa độ gốc UICall.lua:125 -> (width/2 = 360, -height/5 = -256) giúp nữ thần & đài triệu hồi đứng trọn giữa khung trên!
            const startSkin = BANNERS.find(b => b.key === selectedBanner)?.skin || 'pf_3';
            altarOverlay.play(1, 360, -256, {
                anim: 'introPage',
                loop: false,
                scale: 1,
                z: 4,
                tag: 'altar',
                skin: startSkin,
                onComplete: () => {
                    altarOverlay?.playAnim('altar', 'holdon', true);
                },
            }).then((fx) => {
                if (!fx) return;
                altarReady = true;
                const curSkin = BANNERS.find(b => b.key === selectedBanner)?.skin || 'pf_3';
                altarOverlay?.setSkin('altar', curSkin);
            });
            // Cổng sáng nền đen uieffect_86 cho banner Cao Cấp (UICall.lua:138)
            altarOverlay.play(86, 360, 858, { anim: 'animation', loop: true, scale: 1.05, z: 2, tag: 'portal86' });
        }
    }

    // 2. Nâng cấp Panel_first_reward thành thanh 1 dòng căn giữa sắc nét (không chồng 4 Text CSB)
    const pityPanel = ui.el('Panel_first_reward');
    let pityBar = null;
    if (pityPanel) {
        pityPanel.querySelectorAll('.hvu-text').forEach(t => t.classList.add('hvu-hide'));
        pityBar = document.createElement('div');
        pityBar.className = 'cl-pity-bar';
        pityPanel.appendChild(pityBar);
    }

    // 3. Nâng cấp Button_box với vòng tròn tiến độ thật theo summonPoints / luckyGoal
    const boxBtn = ui.el('Button_box');
    const boxFullImg = ui.el('Image_boxfull');
    if (boxFullImg) boxFullImg.classList.add('hvu-hide');
    let boxRing = null;
    let boxReddot = null;
    if (boxBtn) {
        boxRing = document.createElement('div');
        boxRing.className = 'cl-box-ring';
        boxBtn.insertBefore(boxRing, boxBtn.firstChild);
        boxReddot = document.createElement('div');
        boxReddot.className = 'cl-reddot hvu-hide';
        boxBtn.appendChild(boxReddot);
    }

    // 4. Checkbox "Bỏ qua hoạt ảnh" có dấu tích ✓ thật & nhớ vào localStorage
    const jumpCb = ui.el('CheckBox_jump');
    let jumpMark = null;
    if (jumpCb) {
        ui.text('Text_jump', 'Bỏ qua hoạt ảnh');
        const jumpTxt = ui.el('Text_jump');
        if (jumpTxt) {
            jumpTxt.style.left = '56px';
            jumpTxt.style.width = '150px';
            jumpTxt.style.justifyContent = 'flex-start';
            jumpTxt.style.fontSize = '16px';
            jumpTxt.style.whiteSpace = 'nowrap';
        }
        jumpMark = document.createElement('div');
        jumpMark.className = 'cl-check-mark';
        jumpMark.textContent = '✓';
        jumpCb.appendChild(jumpMark);
        const paintSkip = () => {
            jumpMark.style.opacity = skipAnim ? '1' : '0';
            jumpMark.style.transform = skipAnim ? 'scale(1)' : 'scale(.5)';
        };
        paintSkip();
        jumpCb.style.cursor = 'pointer';
        jumpCb.style.pointerEvents = 'auto';
        jumpCb.onclick = (ev) => {
            ev.stopPropagation();
            skipAnim = !skipAnim;
            localStorage.setItem(SKIP_STORAGE_KEY, skipAnim ? '1' : '0');
            paintSkip();
            showToast(skipAnim ? 'Đã bật bỏ qua hoạt ảnh triệu hồi' : 'Đã tắt bỏ qua hoạt ảnh');
        };
    }

    // 5. Chấm đỏ miễn phí trên 2 tab Cơ bản & Cao cấp
    const freeDots = {};
    ['Button_select', 'Button_select_high'].forEach((btnName) => {
        const b = ui.el(btnName);
        if (!b) return;
        const dot = document.createElement('div');
        dot.className = 'cl-reddot hvu-hide';
        b.appendChild(dot);
        freeDots[btnName] = dot;
    });

    const closeAll = () => {
        if (timer) { clearInterval(timer); timer = null; }
        if (altarOverlay) { altarOverlay.dispose(); altarOverlay = null; }
        ui.close();
    };
    ui.all('Button_back').forEach(b => ui.click(b, closeAll));

    // 6. Popup Xem Tỷ Lệ chuẩn (UICallShowTips) — dùng cache catalog, không chặn DB
    async function openSummonRateTips() {
        const uiTips = await openHvbvScreen('UICallShowTips', { touchClose: true });
        scrubCjk(uiTips);
        ['ListView_1', 'Panel_hero_0', 'Panel_title', 'Panel_hero_show'].forEach(n => uiTips.hide(n));
        const list = uiTips.el('ListView_hero');
        if (list) {
            list.innerHTML = '<div style="padding:18px;text-align:center;color:#4b3556;font-weight:700">Đang tải danh sách Anh Hùng...</div>';
            list.style.flexDirection = 'column';
            list.style.flexWrap = 'nowrap';
            list.style.gap = '10px';
            list.style.padding = '8px 6px 16px';

            const playable = await getPlayableHeroesLazy();
            if (!uiTips.root || !uiTips.root.isConnected) return;
            list.innerHTML = '';

            const groups = selectedBanner === 'NORMAL'
                ? [
                    { title: 'Anh Hùng 5★ (Tỷ lệ: 1.5%)', star: 5 },
                    { title: 'Anh Hùng 4★ (Tỷ lệ: 18.5%)', star: 4 },
                    { title: 'Anh Hùng 3★ (Tỷ lệ: 80.0%)', star: 3 },
                ]
                : selectedBanner === 'FRIENDSHIP'
                    ? [
                        { title: 'Anh Hùng 5★ (Tỷ lệ: 2.0%)', star: 5 },
                        { title: 'Anh Hùng 4★ (Tỷ lệ: 28.0%)', star: 4 },
                        { title: 'Anh Hùng 3★ (Tỷ lệ: 70.0%)', star: 3 },
                    ]
                    : [
                        { title: 'Anh Hùng 5★ (Tỷ lệ: 10.0% · 10 lượt chắc chắn 5★)', star: 5 },
                        { title: 'Anh Hùng 4★ (Tỷ lệ: 35.0%)', star: 4 },
                        { title: 'Anh Hùng 3★ (Tỷ lệ: 55.0%)', star: 3 },
                    ];

            groups.forEach((g) => {
                const head = document.createElement('div');
                head.className = 'hvu';
                head.style.cssText = 'position:relative;width:454px;padding:6px 10px;border-radius:6px;'
                    + "background:rgba(120,86,42,.16);color:#4b3556;font:700 17px/1.25 'HVBV-UTM',sans-serif;text-shadow:none;";
                head.textContent = g.title;
                list.appendChild(head);

                const grid = document.createElement('div');
                grid.className = 'hvu';
                grid.style.cssText = 'position:relative;width:454px;display:flex;flex-wrap:wrap;gap:10px 4px;padding:2px 0 8px;';
                const heroes = playable.filter(h => Number(h.initialStar || 5) === g.star);
                heroes.forEach((h) => {
                    const card = document.createElement('div');
                    card.style.cssText = 'width:108px;display:flex;flex-direction:column;align-items:center;';
                    const box = document.createElement('div');
                    box.style.cssText = 'position:relative;width:96px;height:96px;';
                    mountItem(box, itemCell({
                        icon: `${ICON_BASE}HeroHead/herohead_${h.modelId}.png`,
                        quality: g.star >= 5 ? 5 : g.star === 4 ? 4 : 3,
                        stars: g.star,
                    }));
                    const nm = document.createElement('div');
                    nm.style.cssText = 'width:106px;height:26px;margin-top:2px;text-align:center;color:#3b3b46;'
                        + "font:700 13px/24px 'HVBV-UTM',sans-serif;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;text-shadow:none;";
                    nm.textContent = h.originalName || h.name || `#${h.id}`;
                    card.append(box, nm);
                    grid.appendChild(card);
                });
                if (heroes.length) list.appendChild(grid);
            });
        }
        uiTips.click('Image_2', () => uiTips.close());
    }

    ui.click('Button_mark', () => openSummonRateTips());

    function applyBannerTheme(bannerObj) {
        if (!bannerObj) return;
        if (backdrop) backdrop.className = `cl-altar-backdrop ${bannerObj.skin}`;
        if (altarOverlay && altarReady) {
            altarOverlay.setSkin('altar', bannerObj.skin);
            if (bannerObj.key === 'PREMIUM') {
                altarOverlay.play(86, 360, 858, { anim: 'animation', loop: true, scale: 1.05, z: 2, tag: 'portal86' });
            } else {
                altarOverlay.clearTag('portal86');
            }
        }
    }

    BANNERS.forEach((b) => {
        ui.text(b.text, b.label);
        ui.click(b.btn, () => {
            if (selectedBanner === b.key) return;
            selectedBanner = b.key;
            applyBannerTheme(b);
            draw();
        });
    });

    function updateCountdown() {
        if (!summonState) return;
        const left = Math.max(0, resetEpochSec - Math.floor(Date.now() / 1000));
        const tNorm = ui.el('Text_times');
        const tHigh = ui.el('Text_times_high');
        if (tNorm) {
            tNorm.textContent = summonState.normalFreeAvailable ? 'Miễn phí!' : fmtHms(left);
            tNorm.style.color = summonState.normalFreeAvailable ? '#86efac' : '#fde68a';
            tNorm.style.fontSize = '14px';
        }
        if (tHigh) {
            tHigh.textContent = summonState.premiumFreeAvailable ? 'Miễn phí!' : fmtHms(left);
            tHigh.style.color = summonState.premiumFreeAvailable ? '#86efac' : '#fde68a';
            tHigh.style.fontSize = '14px';
        }
    }

    function setCostBadge(panelName, itemId, text, isShort = false) {
        const panel = ui.el(panelName);
        if (!panel) return;
        panel.classList.remove('hvu-hide');
        const ic = panel.querySelector('[data-n="Image_expends_icon"]');
        if (ic) {
            ic.innerHTML = '';
            if (itemId) {
                ic.style.backgroundImage = `url('${itemIconUrl(itemId)}')`;
                ic.style.backgroundSize = 'contain';
                ic.style.backgroundRepeat = 'no-repeat';
                ic.style.backgroundPosition = 'center';
                ic.style.width = '40px';
                ic.style.height = '40px';
            } else {
                ic.style.backgroundImage = '';
            }
        }
        const num = panel.querySelector('[data-n="Text_cost_num"]');
        if (num) {
            num.textContent = text;
            num.style.color = isShort ? '#fca5a5' : (itemId ? '#fef3c7' : '#86efac');
            num.style.fontSize = '17px';
            num.style.whiteSpace = 'nowrap';
        }
    }

    function draw() {
        if (!summonState) return;
        const st = summonState;
        const cur = BANNERS.find(b => b.key === selectedBanner) || BANNERS[1];

        BANNERS.forEach((b) => {
            const btn = ui.el(b.btn);
            if (!btn) return;
            const active = b.key === selectedBanner;
            btn.classList.toggle('cl-tab-active', active);
            btn.classList.toggle('cl-tab-inactive', !active);
        });
        if (freeDots.Button_select) freeDots.Button_select.classList.toggle('hvu-hide', !st.normalFreeAvailable);
        if (freeDots.Button_select_high) freeDots.Button_select_high.classList.toggle('hvu-hide', !st.premiumFreeAvailable);
        updateCountdown();

        // Số dư chính chuẩn icon APK (UICall.lua:694, 708, 722)
        const expIcon = ui.el('Image_expends_icon');
        if (expIcon) {
            expIcon.innerHTML = '';
            expIcon.style.backgroundSize = 'contain';
            expIcon.style.backgroundRepeat = 'no-repeat';
            expIcon.style.backgroundPosition = 'center';
            expIcon.style.width = '42px';
            expIcon.style.height = '42px';
        }
        const expNum = ui.el('Text_expends_num');
        if (expNum) {
            expNum.style.whiteSpace = 'nowrap';
            expNum.style.fontSize = '18px';
            expNum.style.width = '220px';
            expNum.style.justifyContent = 'flex-start';
        }
        if (selectedBanner === 'NORMAL') {
            if (expIcon) expIcon.style.backgroundImage = `url('${itemIconUrl(1002)}')`;
            ui.text('Text_expends_num', `${fmtCompact(st.normalTickets)} Vé Thường`);
        } else if (selectedBanner === 'FRIENDSHIP') {
            if (expIcon) expIcon.style.backgroundImage = `url('${itemIconUrl(8027)}')`;
            ui.text('Text_expends_num', `${fmtCompact(st.friendshipPoints)} Tình Bạn`);
        } else {
            if (expIcon) expIcon.style.backgroundImage = `url('${itemIconUrl(1003)}')`;
            ui.text('Text_expends_num', `${fmtCompact(st.premiumTickets)} Vé · ${fmtCompact(st.gems)} KC`);
        }

        // Pity 5★ sắc nét trên 1 dòng duy nhất
        const isPremium = selectedBanner === 'PREMIUM';
        ui.show('Panel_first_reward', isPremium);
        if (isPremium && pityBar) {
            pityBar.innerHTML = `<span class="cl-pity-num">${st.pullsUntilGuaranteedFiveStar}</span>`
                + `<span>lượt nữa chắc chắn</span>`
                + `<span class="cl-pity-star">5★</span>`
                + `<span class="cl-pity-rare">(Hiếm ${st.ssPityCounter}/${st.ssPityThreshold})</span>`;
        }

        const descEl = ui.text('Text_1', `${cur.desc} · Túi tướng ${st.ownedOriginalHeroes}/${st.maxHeroSlots}`);
        if (descEl) {
            descEl.style.left = '24px';
            descEl.style.width = '672px';
            descEl.style.maxWidth = '672px';
            descEl.style.fontSize = '15px';
            descEl.style.whiteSpace = 'nowrap';
            descEl.style.textAlign = 'center';
            descEl.style.justifyContent = 'center';
        }

        // Rương điểm triệu hồi (TAB_WildCatchLucky: 1000 điểm → 5★)
        const goal = Math.max(1, Number(st.luckyGoal || 1000));
        const pct = Math.min(100, Math.round((Number(st.summonPoints || 0) / goal) * 100));
        ui.text('Text_rate', `${fmtCompact(st.summonPoints)}/${fmtCompact(goal)}`);
        if (boxRing) {
            boxRing.style.background = `conic-gradient(${st.canRedeemLucky ? '#4ade80' : '#facc15'} ${pct * 3.6}deg, rgba(15,23,42,.55) 0deg)`;
        }
        if (boxBtn) boxBtn.classList.toggle('cl-box-ready', Boolean(st.canRedeemLucky));
        if (boxReddot) boxReddot.classList.toggle('hvu-hide', !st.canRedeemLucky);

        // Chi phí & nhãn 2 nút quay x1 / x10
        if (st.tutorialFirstSummonAvailable) {
            ui.text('Text_friend_recruit10', 'Nhận tướng đầu');
            setCostBadge('Imaget_call_one_bg', null, 'Miễn phí');
            setCostBadge('Imaget_call_ten_bg', 1003, `${st.premiumTenTickets}`);
        } else if (selectedBanner === 'NORMAL') {
            ui.text('Text_friend_recruit10', st.normalFreeAvailable ? 'Triệu hồi miễn phí' : 'Triệu hồi 1 lần');
            setCostBadge('Imaget_call_one_bg', st.normalFreeAvailable ? null : 1002,
                st.normalFreeAvailable ? 'Miễn phí' : `${st.normalSingleTickets}`,
                !st.normalFreeAvailable && st.normalTickets < st.normalSingleTickets);
            setCostBadge('Imaget_call_ten_bg', 1002, `${st.normalTenTickets}`, st.normalTickets < st.normalTenTickets);
        } else if (selectedBanner === 'FRIENDSHIP') {
            ui.text('Text_friend_recruit10', 'Triệu hồi 1 lần');
            setCostBadge('Imaget_call_one_bg', 8027, `${st.friendSinglePoints}`, st.friendshipPoints < st.friendSinglePoints);
            setCostBadge('Imaget_call_ten_bg', 8027, `${st.friendTenPoints}`, st.friendshipPoints < st.friendTenPoints);
        } else {
            ui.text('Text_friend_recruit10', st.premiumFreeAvailable ? 'Triệu hồi miễn phí' : 'Triệu hồi 1 lần');
            if (st.premiumFreeAvailable) {
                setCostBadge('Imaget_call_one_bg', null, 'Miễn phí');
            } else if (st.premiumTickets >= st.premiumSingleTickets) {
                setCostBadge('Imaget_call_one_bg', 1003, `${st.premiumSingleTickets}`);
            } else {
                setCostBadge('Imaget_call_one_bg', 8002, `${st.premiumSingleGems}`, st.gems < st.premiumSingleGems);
            }
            if (st.premiumTickets >= st.premiumTenTickets) {
                setCostBadge('Imaget_call_ten_bg', 1003, `${st.premiumTenTickets}`);
            } else {
                const needGems = (st.premiumTenTickets - st.premiumTickets) * st.premiumTenGemsPerTicket;
                setCostBadge('Imaget_call_ten_bg', 8002, st.premiumTickets > 0
                    ? `${st.premiumTickets}V+${fmtCompact(needGems)}`
                    : `${fmtCompact(needGems)}`, st.gems < needGems);
            }
        }
        ui.text('Text_call_ten', 'Triệu hồi 10 lần');
        ui.show('Image_sale', isPremium);
        ui.text('Text_sale', '-10%');
    }

    // Hoạt ảnh mở cổng lotteryStart chạy song song với request API (bấm bất kỳ đâu để bỏ qua ngay)
    function playPortalBurst(apiPromise) {
        if (skipAnim) return apiPromise;
        return new Promise((resolve, reject) => {
            let apiDone = false;
            let apiResult = null;
            let apiErr = null;
            let animDone = false;
            let finished = false;

            const skipLayer = document.createElement('div');
            skipLayer.className = 'cl-skip-overlay';
            skipLayer.innerHTML = '<div class="cl-skip-pill">Chạm để bỏ qua hoạt ảnh</div>';
            ui.root.appendChild(skipLayer);

            const tryFinish = () => {
                if (finished || !apiDone) return;
                if (apiErr) {
                    finished = true;
                    skipLayer.remove();
                    if (altarOverlay && altarReady) altarOverlay.playAnim('altar', 'holdon', true);
                    reject(apiErr);
                    return;
                }
                if (!animDone) return;
                finished = true;
                skipLayer.remove();
                const flash = document.createElement('div');
                flash.className = 'cl-summon-flash';
                ui.root.appendChild(flash);
                setTimeout(() => flash.remove(), 580);
                if (altarOverlay && altarReady) altarOverlay.playAnim('altar', 'holdon', true);
                resolve(apiResult);
            };

            skipLayer.onclick = () => {
                animDone = true;
                tryFinish();
            };

            if (altarOverlay && altarReady) {
                altarOverlay.playAnim('altar', 'lotteryStart', false, () => {
                    animDone = true;
                    tryFinish();
                });
                // Giới hạn tối đa 950ms để nhịp triệu hồi luôn gọn gàng, không kéo dài
                setTimeout(() => { animDone = true; tryFinish(); }, 950);
            } else {
                setTimeout(() => { animDone = true; tryFinish(); }, 280);
            }

            apiPromise.then((r) => {
                apiDone = true;
                apiResult = r;
                tryFinish();
            }).catch((e) => {
                apiDone = true;
                apiErr = e;
                tryFinish();
            });
        });
    }

    // Xác nhận trừ Kim Cương (chỉ hỏi khi banner PREMIUM dùng KC)
    async function confirmPremiumGemsIfNeeded(count) {
        const st = summonState;
        if (!st || selectedBanner !== 'PREMIUM') return true;
        let needGems = 0;
        if (count === 1 && !st.premiumFreeAvailable && st.premiumTickets < st.premiumSingleTickets) {
            needGems = st.premiumSingleGems;
        } else if (count === 10 && st.premiumTickets < st.premiumTenTickets) {
            needGems = (st.premiumTenTickets - st.premiumTickets) * st.premiumTenGemsPerTicket;
        }
        if (needGems <= 0) return true;
        return openComicConfirmModal({
            ribbonPrefix: 'Triệu Hồi', ribbonAccent: 'Cao Cấp',
            title: `Xác nhận dùng ${fmtCompact(needGems)} Kim Cương?`,
            desc: count === 10 && st.premiumTickets > 0
                ? `Dùng ${st.premiumTickets} Vé Cao Cấp + ${fmtCompact(needGems)} Kim Cương để triệu hồi x10 (chắc chắn có ít nhất 1 tướng 5★).`
                : `Dùng ${fmtCompact(needGems)} Kim Cương để triệu hồi x${count}.`,
            confirmLabel: 'Triệu hồi', confirmTone: 'yellow',
        });
    }

    // Gọi API quay (dùng chung cho cả nút trên UICall lẫn nút "Thêm X lần" bên trong UIObtain)
    async function executePullRequest(count, withPortalAnim) {
        if (!summonState) return null;
        const ok = await confirmPremiumGemsIfNeeded(count);
        if (!ok) return null;

        let result = null;
        await withActionLock(async () => {
            try {
                const req = GameApi.pullOriginalHeroSummon(selectedBanner, count);
                const res = withPortalAnim ? await playPortalBurst(req) : await req;
                summonState = res.state;
                resetEpochSec = Math.floor(Date.now() / 1000) + Number(summonState?.secondsUntilDailyReset || 0);
                draw();
                // Đồng bộ thanh tài nguyên & túi tướng chạy NỀN — không bao giờ chặn hiển thị kết quả!
                document.dispatchEvent(new Event('classic:original-heroes-changed'));
                refreshHeader({ force: true });
                result = res;
            } catch (e) {
                showToast(e.message || 'Không thể triệu hồi', true);
            }
        });
        return result;
    }

    async function doPull(count) {
        if (!summonState) return;
        const st = summonState;

        // Phần thưởng hướng dẫn đầu tiên cố định (Angewomon 12516)
        if (count === 1 && st.tutorialFirstSummonAvailable) {
            await withActionLock(async () => {
                try {
                    const reward = await GameApi.grantOriginalHeroTutorialFirstSummon();
                    summonState = await GameApi.getOriginalHeroSummonState();
                    draw();
                    document.dispatchEvent(new Event('classic:original-heroes-changed'));
                    refreshHeader({ force: true });
                    await openObtainSession({
                        pulls: [{
                            originalHeroId: reward.originalHeroId,
                            name: reward.name,
                            originalName: reward.name,
                            stars: reward.stars,
                            race: 5,
                            type: 4,
                            modelId: `${reward.originalHeroId}1`,
                            isNew: true,
                            rareFiveStar: false,
                        }],
                    }, { bannerKey: 'TUTORIAL', count: 1, skipAnim: false, getState: () => summonState });
                    showToast(`Đã nhận ${reward.name} — vào Bày Trận để xếp đội hình!`);
                } catch (e) { showToast(e.message || 'Không nhận được tướng đầu tiên', true); }
            });
            return;
        }

        const res = await executePullRequest(count, true);
        if (!res) return;
        await openObtainSession(res, {
            bannerKey: selectedBanner,
            count,
            skipAnim,
            getState: () => summonState,
            onPullAgain: (c) => executePullRequest(c, false),
        });
    }

    ui.click('Button_call_one', () => doPull(1));
    ui.click('Button_call_ten', () => doPull(10));

    ui.click('Button_box', async () => {
        if (!summonState) return;
        if (!summonState.canRedeemLucky) {
            showToast(`Cần đủ ${summonState.luckyGoal} điểm triệu hồi để đổi rương 5★ (hiện có ${summonState.summonPoints}).`);
            return;
        }
        const ok = await openComicConfirmModal({
            ribbonPrefix: 'Rương Điểm', ribbonAccent: '5★',
            title: `Đổi ${summonState.luckyGoal} điểm lấy 1 anh hùng 5★?`,
            desc: 'Triệu hồi chắc chắn 1 tướng 5★ ngẫu nhiên từ pool DropID 2053 của APK.',
            confirmLabel: 'Đổi ngay', confirmTone: 'yellow',
        });
        if (!ok) return;
        await withActionLock(async () => {
            try {
                const res = await playPortalBurst(GameApi.redeemOriginalHeroSummonLucky());
                summonState = res.state;
                draw();
                document.dispatchEvent(new Event('classic:original-heroes-changed'));
                refreshHeader({ force: true });
                await openObtainSession(res, {
                    bannerKey: 'LUCKY_BOX',
                    count: 1,
                    skipAnim: false,
                    getState: () => summonState,
                });
            } catch (e) { showToast(e.message || 'Không thể đổi rương điểm', true); }
        });
    });

    // Chỉ tải duy nhất /api/original-heroes/summon/state (~3ms) — KHÔNG gọi getOriginalHeroCollection() nặng!
    summonState = await GameApi.getOriginalHeroSummonState();
    resetEpochSec = Math.floor(Date.now() / 1000) + Number(summonState?.secondsUntilDailyReset || 0);
    draw();
    timer = setInterval(updateCountdown, 1000);
    // Warm cache danh sách tướng ngầm lúc rảnh cho UICallShowTips
    setTimeout(() => { getPlayableHeroesLazy(); }, 600);
    return ui;
}
