// Classic — Đồ Giám (UIHandbook CSB gốc — B2) & Skin (UIMyHeroSkin CSB gốc) cho 95 tướng gốc chơi được.
import { itemCell, mountItem, openHvbvScreen, setOriginalStars, uiTex } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { GameApi } from '../core/api.js';
import { showRewardPopup } from '../core/confirm.js';
import { refreshState, showToast, withActionLock } from '../core/state.js';
import { openNativeAttributePopup, openNativeSkillTips, openNativeSkinPopup } from './original-hero-popups.js';

const ICON = '/classic-game/res/icon/';
const RACE_ICONS = { 1: 'common_33.png', 2: 'common_34.png', 3: 'common_35.png', 4: 'common_36.png', 5: 'common_37.png', 7: 'common_382.png' };
const HERO_TYPE_ICONS = { 1: 'common_28.png', 2: 'common_29.png', 3: 'common_30.png', 4: 'common_31.png' };
const HERO_TYPE_NAMES = { 1: 'Đỡ đòn', 2: 'Chiến sĩ', 3: 'Pháp sư', 4: 'Hỗ trợ' };
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
const drawUrl = (modelId) => modelId ? `${ICON}HeroDraw/herodraw_${modelId}.png` : '';
const headUrl = (modelId) => modelId ? `${ICON}HeroHead/herohead_${modelId}.png` : '';

export async function openOriginalCodex(initialHeroId = null, onClaimed = null) {
    const [codexData, colData] = await Promise.all([
        GameApi.getOriginalHeroCodex(),
        GameApi.getOriginalHeroCollection().catch(() => null),
    ]);
    const entries = codexData?.entries || [];
    if (!entries.length) {
        showToast('Chưa có dữ liệu Đồ Giám Anh Hùng.', true);
        return null;
    }
    const heroById = new Map((colData?.heroes || []).map(item => [Number(item.originalHeroId ?? item.source?.id), item.source || item]));
    const sourceCache = new Map();

    const ui = await openHvbvScreen('UIHandbook', { touchClose: false });
    const fxOverlay = createUiSpineOverlay(ui.root, 18);
    const origClose = ui.close;
    ui.close = () => {
        if (fxOverlay) fxOverlay.dispose();
        origClose();
    };
    // Đưa Panel_culture / Panel_story (đặt trượt từ x=-360 và opacity=0 trong Timeline gốc) về x=0 & hiện rõ
    ['Panel_culture', 'Panel_story'].forEach(n => {
        const el = ui.el(n);
        if (el) { el.style.left = '0px'; el.style.opacity = '1'; }
    });
    ['Panel_hero_unique', 'Button_comment', 'Button_look', 'Button_sound', 'Panel_item_effect']
        .forEach(n => ui.all(n).forEach(el => ui.hide(el)));
    const pwrEl = ui.el('Text_culture_power');
    if (pwrEl) {
        pwrEl.style.left = `${(parseFloat(pwrEl.style.left || '84') || 84) + 14}px`;
        pwrEl.style.bottom = `${(parseFloat(pwrEl.style.bottom || '801') || 801) - 3}px`;
    }
    const markBtn = ui.el('Button_culture_mark');
    if (markBtn) {
        markBtn.style.width = '42px';
        markBtn.style.height = '42px';
        markBtn.style.left = '216px';
        markBtn.style.bottom = '636px';
    }
    const attrDes = ui.el('Text_cul_attribute_des');
    if (attrDes) {
        attrDes.classList.add('hvu-wrap');
        attrDes.style.width = '188px';
        attrDes.style.fontSize = '15px';
        attrDes.style.lineHeight = '1.15';
        attrDes.style.alignItems = 'center';
    }

    let idx = initialHeroId != null
        ? Math.max(0, entries.findIndex(e => Number(e.originalHeroId) === Number(initialHeroId)))
        : 0;
    let subTab = 'culture'; // 'culture' | 'story'

    async function loadSource(heroId) {
        if (sourceCache.has(heroId)) return sourceCache.get(heroId);
        const s = await GameApi.getOriginalHeroSourceData(heroId).catch(() => null);
        sourceCache.set(heroId, s);
        return s;
    }

    async function render() {
        const entry = entries[idx];
        if (!entry) return;
        const hero = heroById.get(Number(entry.originalHeroId)) || {};
        const src = await loadSource(entry.originalHeroId);
        const raw = src?.source || {};

        const modelId = entry.modelId || hero.modelId;
        const draw = ui.el('Image_draw');
        if (draw) {
            draw.style.backgroundImage = 'none';
            let pic = draw.querySelector('.cl-codex-art');
            if (!pic) {
                pic = document.createElement('img');
                pic.className = 'cl-codex-art';
                pic.alt = '';
                pic.style.cssText = 'position:absolute;inset:0;width:100%;height:100%;object-fit:contain;object-position:center bottom;pointer-events:none';
                draw.appendChild(pic);
            }
            if (modelId) {
                pic.style.display = '';
                pic.onerror = () => { pic.onerror = null; pic.src = headUrl(modelId); };
                pic.src = drawUrl(modelId);
            } else {
                pic.style.display = 'none';
            }
            draw.style.filter = entry.unlocked ? '' : 'grayscale(.55) brightness(.82)';
            draw.classList.add('hv-hero-breathe');
        }
        ui.text('Text_heroname', entry.originalName || entry.name || hero.originalName || `#${entry.originalHeroId}`);
        ui.img('Image_camp', uiTex(RACE_ICONS[entry.race] || 'common_33.png'));
        setOriginalStars(ui.el('Panel_main_star'), ui.el('Panel_main_star_high'), entry.initialStar || hero.initialStar || 5);

        // Nút tab Thuộc tính / Tiểu sử
        ui.show('Panel_culture', subTab === 'culture');
        ui.show('Panel_story', subTab === 'story');
        const cBtn = ui.el('Button_cultrue');
        const dBtn = ui.el('Button_daily');
        if (cBtn) cBtn.style.filter = subTab === 'culture' ? 'brightness(1.22) drop-shadow(0 0 8px #ffd36b)' : 'brightness(.82)';
        if (dBtn) dBtn.style.filter = subTab === 'story' ? 'brightness(1.22) drop-shadow(0 0 8px #ffd36b)' : 'brightness(.82)';

        // Thưởng Đồ Giám (TAB_Biography.u_Reward) gắn trên Panel_item, Button_rewards & chấm đỏ Button_daily (I8)
        const canClaim = Boolean(entry.unlocked && !entry.claimed);
        ui.show('Button_rewards', canClaim);
        if (dBtn) {
            let dot = dBtn.querySelector('.cl-story-dot');
            if (!dot) {
                dot = document.createElement('span');
                dot.className = 'cl-story-dot';
                dot.style.cssText = 'position:absolute;right:6px;top:4px;width:14px;height:14px;border-radius:50%;background:#ef4444;border:2px solid #fff;box-shadow:0 0 6px rgba(239,68,68,.95);pointer-events:none;z-index:8';
                dBtn.appendChild(dot);
            }
            dot.style.display = canClaim ? 'block' : 'none';
        }
        const itemSlot = ui.el('Panel_item');
        if (itemSlot) {
            itemSlot.classList.toggle('hvu-hide', !entry.rewardGems);
            const rewardItemId = Number(entry.rewardItemId || 8002);
            const cell = itemCell({
                icon: `/classic-game/res/icon/Item/item_${rewardItemId}.png`,
                quality: canClaim ? 6 : entry.claimed ? 2 : 4,
                count: entry.claimed ? 'Đã nhận' : `+${entry.rewardGems}`,
                size: 96,
            });
            cell.style.cursor = canClaim ? 'pointer' : 'default';
            if (entry.claimed) cell.style.filter = 'grayscale(.8) brightness(.75)';
            mountItem(itemSlot, cell);
            itemSlot.onclick = (ev) => {
                ev.stopPropagation();
                if (!entry.unlocked) { showToast('Sở hữu anh hùng này để mở thưởng Đồ Giám!'); return; }
                if (entry.claimed) { showToast('Đã nhận thưởng Đồ Giám của anh hùng này.'); return; }
                claimCurrent(entry);
            };
        }
        ui.click('Button_rewards', () => claimCurrent(entry));

        // Chỉ số gốc TAB_Hero.u_InitialAttribute
        const initAttrs = new Map((raw.u_InitialAttribute || []).filter(p => Array.isArray(p) && p.length >= 2).map(p => [Number(p[0]), Number(p[1])]));
        const hp = initAttrs.get(2) ?? 0;
        const atk = initAttrs.get(3) ?? 0;
        const def = initAttrs.get(4) ?? 0;
        const spd = initAttrs.get(5) ?? 0;
        const approxPower = Math.round(atk * 5 + def * 3 + hp / 2);

        ui.text('Text_culture_power', fmt(approxPower));
        const unlockedTotal = Number(codexData?.unlockedCount ?? entries.filter(e => e.unlocked).length);
        ui.text('Text_culture_level', entry.unlocked ? `Đã mở khóa (${unlockedTotal}/${entries.length})` : `Chưa sở hữu (#${idx + 1}/${entries.length})`);
        const heroType = Number(raw.HeroType || hero.heroType || 2);
        ui.img('Image_culture_attribute', uiTex(HERO_TYPE_ICONS[heroType] || 'common_29.png'));
        ui.text('Text_cul_attribute_des', raw.s_HeroTypeInfo || hero.typeName || HERO_TYPE_NAMES[heroType] || 'Chiến sĩ');
        const showQual = raw.s_ShowQuality || raw.Quality || '';
        const isCoreHero = Number(raw.IsCoreHero || 0) === 1
            || Number(raw.Quality || hero.quality || 0) >= 14
            || Number(entry.initialStar || hero.initialStar || 0) >= 5;
        ui.show('Image_aptitude', Boolean(showQual));
        if (showQual) ui.img('Image_aptitude', `${ICON}UIAttribute/attribute_${isCoreHero ? '1001' : '1000'}.png`);
        ui.show('Text_aptitude_des', Boolean(showQual));
        if (showQual) ui.text('Text_aptitude_des', `Tư chất: ${showQual}`);
        if (fxOverlay) {
            if (isCoreHero) {
                fxOverlay.play(107, 162, 1118, { anim: 'holdon', loop: true, scale: 0.72, z: 2, tag: 'rare' });
            } else {
                fxOverlay.clearTag('rare');
            }
        }
        ui.text('Text_advanced_des', 'Hệ:');
        for (let i = 1; i <= 6; i++) ui.show(`Image_step_${i}`, i <= Math.min(6, Number(entry.initialStar || 5)));

        ui.text('Text_life', 'HP'); ui.text('Text_lifenumber', fmt(hp));
        ui.text('Text_cul_attack', 'Công'); ui.text('Text_cul_attacknumber', fmt(atk));
        ui.text('Text_defense', 'Thủ'); ui.text('Text_defensenumber', fmt(def));
        ui.text('Text_speed', 'Tốc'); ui.text('Text_speednumber', fmt(spd));
        ui.click('Button_culture_mark', () => openNativeAttributePopup(hero, null, src));

        // 4 kỹ năng gốc
        const skills = [...(hero.skills || []), ...(hero.extraSkills || [])].slice(0, 4);
        const groups = [...(src?.skills || []), ...(src?.extraSkills || [])];
        for (let i = 1; i <= 4; i++) {
            const box = ui.el(`Image_skill_bg_${i}`);
            const skill = skills[i - 1];
            if (!box) continue;
            if (!skill) { box.classList.add('hvu-hide'); continue; }
            box.classList.remove('hvu-hide');
            box.style.pointerEvents = 'auto';
            box.style.cursor = 'pointer';
            const ic = box.querySelector('[data-n="Image_skill_icon"]');
            if (ic) ic.style.backgroundImage = skill.iconAvailable && skill.icon ? `url('${ICON}Skill/skill_${skill.icon}.png')` : '';
            const lv = box.querySelector('[data-n="Text_skill_lv"]');
            if (lv) lv.textContent = '1';
            const grp = groups.find(g => Number(g.groupId) === Number(skill.groupId));
            const row = grp?.levels?.[0] || null;
            box.onclick = (ev) => { ev.stopPropagation(); openNativeSkillTips(skill, 1, row); };
        }

        // Tab Tiểu sử (Panel_story — dữ liệu chuẩn TAB_Biography_1.lua)
        const sexEl = ui.text('Text_sex_show', entry.sex || raw.s_Sex || 'Chưa rõ');
        const wpnEl = ui.text('Text_weapons_show', entry.weapon || raw.s_Weapon || 'Chưa rõ');
        const brnEl = ui.text('Text_born_show', entry.born || raw.s_Born || entry.raceName || 'Học Viện');
        [sexEl, wpnEl, brnEl].forEach(el => {
            if (el) { el.style.width = '156px'; el.style.left = '106px'; el.style.fontSize = '17px'; el.style.justifyContent = 'center'; }
        });
        const storyEl = ui.text('Text_story', entry.biography || raw.s_HeroInfo || raw.s_Des || `${entry.originalName || entry.name} — Anh hùng hệ ${entry.raceName || ''}.`);
        if (storyEl) {
            storyEl.classList.add('hvu-wrap');
            storyEl.style.width = '232px';
            storyEl.style.height = '318px';
            storyEl.style.left = '14px';
            storyEl.style.fontSize = '17px';
            storyEl.style.lineHeight = '1.4';
            storyEl.style.color = '#f8f1dc';
            storyEl.style.alignItems = 'flex-start';
            storyEl.style.overflowY = 'auto';
            storyEl.style.pointerEvents = 'auto';
        }
    }

    function claimCurrent(entry) {
        if (!entry || !entry.unlocked || entry.claimed) return;
        withActionLock(async () => {
            try {
                const r = await GameApi.claimOriginalHeroCodex(entry.originalHeroId);
                entry.claimed = true;
                showToast(`Đồ Giám [${r.heroName}]: +${r.gemsAwarded} Kim Cương!`);
                await refreshState();
                if (typeof onClaimed === 'function') await onClaimed();
                await render();
                await showRewardPopup(r, {
                    title: 'THƯỞNG ĐỒ GIÁM',
                    subtitle: r.heroName || '',
                    fallbackItems: [{ itemId: 8002, name: 'Kim Cương', icon: 8002, quality: 5, count: r.gemsAwarded }],
                });
            } catch (err) {
                showToast(err.message || 'Không nhận được thưởng Đồ Giám', true);
            }
        });
    }

    ui.click('Button_cultrue', () => { subTab = 'culture'; render(); });
    ui.click('Button_daily', () => { subTab = 'story'; render(); });
    ui.click('Button_left', () => { idx = (idx - 1 + entries.length) % entries.length; render(); });
    ui.click('Button_right', () => { idx = (idx + 1) % entries.length; render(); });
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));

    await render();
    return ui;
}

export async function openOriginalSkins(instanceId, onEquipped) {
    return openNativeSkinPopup(instanceId, onEquipped);
}
