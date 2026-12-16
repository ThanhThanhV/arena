// Classic — Anh Hùng: danh sách tướng (UIMyHeroBag) + màn tướng gốc (UIMyHero) với các trang
// Dưỡng (cấp, chỉ số, kỹ năng), Trang Bị (4 trang bị + 2 Ấn Ký, mặc nhanh), Thiên Phú (3 ô).
// Chọn trang bị: UIMyHeroEquip. Thiên Phú / Ấn Ký dùng các popup gốc đã tái hiện (talent.js, sigil.js).

import { itemCell, mountHvbvScreen, mountItem, openHvbvScreen, qualityFrame, uiTex } from '../engine/csb-ui.js';
import { renderEquipIcon, renderRelicIcon, renderSigilIcon } from '../engine/icons.js';
import { packIcon } from '../engine/icon-pack.js';
import { modelFor } from '../core/hero-map.js';
import { SpineStage } from '../engine/spine-stage.js';
import { GameApi } from '../core/api.js';
import { findHero, fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openHvbvLearnTalent, openHvbvTalentSkillUp, talentSkillIconUrl, talentQuality } from './talent.js';
import { openHvbvRuneList, sigilQuality } from './sigil.js';
import { openHvbvRuneTips } from './bag.js';

const ICON = '/classic-game/res/icon/';
const EQUIP_QUALITY = { GREEN: 1, BLUE: 2, PURPLE: 3, RED: 5, GOLD: 6 };
const RARITY_QUALITY = { R: 2, SR: 3, SSR: 4, UR: 5 };
// Panel_equip_1..4 gốc: kiếm, mũ, áo, giày
const EQUIP_SLOTS = ['WEAPON', 'ACCESSORY', 'ARMOR', 'BOOTS'];
const FACTION_RACE = { SCIENCE: 'common_33.png', MAGIC: 'common_34.png', COMBAT: 'common_35.png', DEMON: 'common_36.png', DIVINE: 'common_37.png', CHAOS: 'common_32.png' };
const RACE_BTN = { Button_type_1: 1, Button_type_2: 2, Button_type_3: 3, Button_type_4: 4, Button_type_5: 5, Button_type_6: 6, Button_type_7: 7 };
const RACE_ICONS = { 1: 'common_33.png', 2: 'common_34.png', 3: 'common_35.png', 4: 'common_36.png', 5: 'common_37.png', 6: 'common_32.png', 7: 'common_382.png' };
const TABS = [
    { btn: 'Button_cultrue', key: 'culture' },
    { btn: 'Button_equip', key: 'equip' },
    { btn: 'Button_star', key: 'star' },
    { btn: 'Button_gift', key: 'gift' },
    { btn: 'Button_treasure', key: 'treasure' },
    { btn: 'Button_next', key: 'next' },
];
const CSS = `
#clHeroes{z-index:3}
#clHeroes .hvu{pointer-events:none}
#clHeroes .hvu-btn,#clHeroes .hvu-list,#clHeroes .hv-cell{pointer-events:auto}
.hv-cell{cursor:pointer}
#clHeroes .hv-original-grid{display:grid!important;grid-template-columns:repeat(4,minmax(0,1fr));grid-auto-rows:142px;gap:10px;padding:8px 8px 18px;align-content:start;overflow-y:auto;overscroll-behavior:contain}
#clHeroes .hv-roster-card{position:relative;min-width:0;height:142px;overflow:hidden;border:1px solid #d8b66b88;border-radius:9px;background:linear-gradient(155deg,#26364e,#101827 72%);box-shadow:inset 0 0 12px #0009;cursor:pointer}
#clHeroes .hv-roster-card:active{transform:scale(.97);filter:brightness(1.2)}
#clHeroes .hv-roster-frame{position:absolute;inset:0;background-position:center;background-size:100% 100%;opacity:.88;pointer-events:none}
#clHeroes .hv-roster-portrait{position:absolute;inset:3px 3px 22px;width:calc(100% - 6px);height:calc(100% - 25px);object-fit:contain;object-position:center bottom;filter:drop-shadow(0 3px 4px #000b)}
#clHeroes .hv-roster-name{position:absolute;left:3px;right:3px;bottom:3px;overflow:hidden;text-align:center;white-space:nowrap;text-overflow:ellipsis;color:#fff1c4;font-size:11px;font-weight:800;text-shadow:0 1px 3px #000,0 0 5px #000}
#clHeroes .hv-roster-race{position:absolute;top:4px;left:4px;width:22px;height:22px;object-fit:contain;filter:drop-shadow(0 1px 2px #000)}
#clHeroes .hv-roster-stars{position:absolute;top:4px;right:3px;color:#ffe28a;font-size:9px;letter-spacing:-1px;text-shadow:0 1px 3px #000}
#clHeroes  .hv-roster-id{position:absolute;left:4px;bottom:23px;color:#ffffffb0;font-size:8px;text-shadow:0 1px 2px #000}\n#clHeroes .hv-roster-owned{position:absolute;right:4px;bottom:22px;padding:2px 5px;border-radius:7px;background:#176b43;color:#eaffd7;font-size:8px;font-weight:900;text-shadow:0 1px 2px #000}
@media(max-width:520px){#clHeroes .hv-original-grid{grid-template-columns:repeat(3,minmax(0,1fr));grid-auto-rows:132px;gap:7px}#clHeroes .hv-roster-card{height:132px}}
.hv-tab-on{filter:brightness(1.25) drop-shadow(0 0 8px #ffd36b)}
.hv-stat{font-weight:700}
.hv-original-detail{position:fixed;inset:0;z-index:1000;display:flex;align-items:center;justify-content:center;padding:18px;background:rgba(3,7,18,.88);backdrop-filter:blur(8px)}
.hv-original-card{position:relative;display:grid;grid-template-columns:minmax(260px,38%) 1fr;width:min(1080px,96vw);height:min(850px,94vh);overflow:hidden;border:1px solid rgba(255,220,130,.35);border-radius:18px;background:linear-gradient(135deg,#18243a,#090f1d 70%);box-shadow:0 24px 90px #000b;color:#fff}
.hv-original-stage{position:relative;min-height:0;overflow:hidden;background:radial-gradient(ellipse at 50% 65%,#52627a55,transparent 62%)}
.hv-original-stage canvas{position:absolute;inset:0;width:100%;height:100%}
.hv-original-stage img{position:absolute;inset:0;width:100%;height:100%;object-fit:contain}
.hv-original-info{min-width:0;overflow:auto;padding:28px 28px 24px}
.hv-original-close{position:absolute;right:14px;top:12px;z-index:3;width:40px;height:40px;border:1px solid #ffffff55;border-radius:50%;background:#101827;color:#fff;font-size:24px;cursor:pointer}
.hv-original-name{margin:0 48px 8px 0;font-size:30px;color:#ffe4a1}
.hv-original-meta{color:#b8c5d8;font-size:14px;margin-bottom:16px}
.hv-original-desc{color:#e1e8f1;line-height:1.5;margin:14px 0 20px}
.hv-original-skills{display:grid;gap:10px}
.hv-original-skill{display:grid;grid-template-columns:54px 1fr;gap:12px;align-items:center;padding:10px;border:1px solid #ffffff20;border-radius:12px;background:#ffffff08}
.hv-original-skill img{width:52px;height:52px;object-fit:contain}
.hv-original-skill b{display:block;color:#ffe4a1;margin-bottom:4px}
.hv-original-progression{display:grid;gap:8px;margin:16px 0;padding:12px;border:1px solid #ffffff20;border-radius:12px;background:#ffffff06}
.hv-original-progression-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:7px}
.hv-original-progression-item{padding:8px;border:1px solid #ffffff18;border-radius:9px;background:#0a1220;color:#dbe6f5;font-size:12px;line-height:1.45}
.hv-original-progression-item b{display:block;color:#ffe4a1;margin-bottom:3px}
.hv-original-progression-muted{color:#aebbd0;font-size:11px}
.hv-original-skill small{display:block;color:#c7d2e2;line-height:1.4}
.hv-original-skins{display:flex;flex-wrap:wrap;gap:8px;margin-top:16px}
.hv-original-skin{border:1px solid #d8b66b66;border-radius:20px;padding:6px 11px;color:#f6d58c;background:#ffffff0b;font-size:12px}
.hv-original-status{position:absolute;left:12px;bottom:12px;padding:6px 10px;border-radius:8px;background:#070d18cc;color:#f7d88c;font-size:12px}
@media(max-width:700px){.hv-original-card{grid-template-columns:1fr;grid-template-rows:42% 58%;height:96vh}.hv-original-info{padding:16px}.hv-original-name{font-size:23px}.hv-original-desc{margin:8px 0 12px}}`;

function ensureCss() {
    if (document.getElementById('hv-heroes-css')) return;
    const st = document.createElement('style');
    st.id = 'hv-heroes-css';
    st.textContent = CSS;
    document.head.appendChild(st);
}

const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
const modelId = (h) => h.modelId || modelFor(h.templateCode, h.role).replace('sanim_', '');
const heroIdOf = (h) => Math.floor(Number(modelId(h)) / 10);
export const heroHeadUrl = (h) => `${ICON}HeroHead/herohead_${modelId(h)}.png`;
const heroDrawUrl = (h) => `${ICON}HeroDraw/herodraw_${modelId(h)}.png`;
const skillIconUrl = (h, k) => `${ICON}Skill/skill_${heroIdOf(h)}${k}1.png`;
const setBg = (el, url) => { if (el) el.style.backgroundImage = url ? `url('${url}')` : ''; };

function sortedHeroes() {
    return [...(state.data?.heroes || [])].sort((a, b) => (b.deployedInFormation - a.deployedInFormation)
        || ((b.stats?.combatPower || 0) - (a.stats?.combatPower || 0)));
}

function setStars(ui, panel, n, prefix = 'Image_star_') {
    if (!panel) return;
    for (let i = 1; i <= 5; i++) {
        const s = panel.querySelector(`[data-n="${prefix}${i}"]`);
        if (s) s.classList.toggle('hvu-hide', i > Math.min(5, n));
    }
}

// ------------------------------------------------------------------ danh sách tướng (UIMyHeroBag)
let bag = null;
let originalHeroes = null;
let originalCatalogPromise = null;
let originalDetail = null;

async function loadOriginalHeroCatalog() {
    if (originalHeroes) return originalHeroes;
    if (!originalCatalogPromise) {
        originalCatalogPromise = GameApi.getOriginalHeroCollection()
            .then(data => {
                if (!Array.isArray(data.heroes) || data.totalHeroes !== 97) throw new Error('Danh sách sở hữu tướng gốc không hợp lệ');
                // Collection API trả về nguồn catalog + trạng thái sở hữu theo originalHeroId.
                // Không đọc/mapping templateCode của 19 tướng prototype.
                originalHeroes = data.heroes.map(entry => ({
                    ...entry.source,
                    originalHeroId: entry.originalHeroId,
                    owned: entry.owned,
                    instances: entry.instances || []
                }));
                return originalHeroes;
            })
            .catch(error => { originalCatalogPromise = null; throw error; });
    }
    return originalCatalogPromise;
}

export async function openHeroBag() {
    ensureCss();
    try { await loadOriginalHeroCatalog(); }
    catch (e) { showToast(e.message || 'Không tải được danh sách tướng gốc', true); return; }
    if (!bag) {
        const host = document.createElement('div');
        host.id = 'clHeroes';
        host.className = 'cl-layer';
        document.getElementById('classicRoot').appendChild(host);
        const ui = await mountHvbvScreen('UIMyHeroBag', host);
        bag = { host, ui };
        ['Panel_sacristy', 'ListView_page2', 'Image_back5', 'Button_library', 'Button_fashion', 'Button_refer', 'Button_favor', 'Button_diamond_add',
            'Panel_help', 'Panel_dueldisk_unlock', 'Panel_dueldisk', 'Button_main', 'Button_add', 'Button_form', 'Button_left_0', 'Button_right_0',
            'Button_item', 'Button_chip', 'Button_help', 'Button_other', 'Button_explain'].forEach(n => ui.hide(n));
        // thẻ trên cùng: chỉ "Anh Hùng"
        const tab = ui.el('Button_equip');
        if (tab) {
            tab.style.backgroundImage = `url('${uiTex('common_39.png')}')`;
            const t = tab.querySelector('.hvu-text');
            if (t) { t.textContent = 'Anh Hùng'; t.style.color = '#ffe873'; }
        }
        // lọc theo 7 hệ HeroRace trong TAB_Hero gốc
        bag.filter = 6; // Button_type_6 trong game gốc là Tất cả
        Object.entries(RACE_BTN).forEach(([btn, race]) => ui.click(btn, () => { bag.filter = race; renderBag(); }));
        ui.show('Button_type_7');
        const list = ui.el('ListView_page1');
        // dùng cả chiều cao màn cho lưới (bỏ trang Thánh Văn bên dưới)
        if (list) {
            list.style.bottom = '185px';
            list.style.height = '740px';
            list.classList.add('hv-original-grid');
            list.style.gap = '';
            list.style.padding = '';
        }
        document.addEventListener('classic:state', () => { if (bag && bag.host.style.display !== 'none') renderBag(); });
    }
    bag.host.style.display = '';
    renderBag();
}

export function closeHeroBag() {
    if (originalDetail) originalDetail.close();
    if (bag) bag.host.style.display = 'none';
}

function heroCell(ui, h) {
    const row = ui.clone('Panel_heroitem');
    if (!row) return null;
    const el = row.root;
    el.classList.remove('hvu-hide');
    el.classList.add('hv-cell');
    setBg(row.el('Image_bg'), qualityFrame(RARITY_QUALITY[h.rarity] ?? 3));
    setBg(row.el('Image_icon'), heroHeadUrl(h));
    setBg(row.el('Image_race_type'), uiTex(FACTION_RACE[h.faction] || 'common_33.png'));
    row.text('Text_lv', String(h.level));
    row.hide('Image_rank');
    row.hide('Panel_star_high');
    setStars(row, row.el('Panel_star'), h.stars);
    row.show('Image_line', !!h.deployedInFormation);
    el.title = `${h.name} • Lv.${h.level} • ${h.stars}★ • Lực chiến ${fmt(h.stats?.combatPower)}`;
    return el;
}

function renderBag() {
    const { ui } = bag;
    const list = ui.el('ListView_page1');
    if (!list) return;
    const keep = list.scrollTop;
    list.innerHTML = '';
    const heroes = [...(originalHeroes || [])].sort((a, b) => (Number(a.sequence || 0) - Number(b.sequence || 0)) || (a.id - b.id))
        .filter(h => bag.filter === 6 || Number(h.race) === bag.filter);
    Object.entries(RACE_BTN).forEach(([btn, race]) => { const b = ui.el(btn); if (b) b.style.filter = bag.filter && bag.filter !== race ? 'grayscale(1) brightness(.7)' : ''; });
    heroes.forEach(h => {
        const el = originalHeroCell(ui, h);
        if (!el) return;
        el.onclick = (ev) => { ev.stopPropagation(); openOriginalHeroDetail(h); };
        list.appendChild(el);
    });
    list.scrollTop = keep;
    const ownedCount = originalHeroes.filter(h => h.owned).length;
    ui.text('Text_diamond_num', `${ownedCount}/${originalHeroes.length} sở hữu • ${heroes.length} hiển thị`);
}

function originalHeroCell(_ui, h) {
    // Roster gốc dùng card riêng, không clone Panel_heroitem của roster BE.
    const el = detailNode('button', 'hv-roster-card');
    el.type = 'button';
    el.setAttribute('aria-label', `${h.name} • ${h.raceName} • ${h.typeName}`);
    const frame = Math.max(2, Math.min(6, Math.ceil(Number(h.quality || h.initialStar * 3) / 3)));
    const frameLayer = detailNode('div', 'hv-roster-frame');
    setBg(frameLayer, qualityFrame(frame));
    el.appendChild(frameLayer);

    const portraitFallback = detailNode('div', 'hv-roster-placeholder', heroInitials(h.name || h.originalName));
    portraitFallback.style.display = h.headAvailable || h.drawAvailable ? 'none' : 'grid';
    el.appendChild(portraitFallback);
    if (h.headAvailable || h.drawAvailable) {
        const portrait = document.createElement('img');
        portrait.className = 'hv-roster-portrait';
        portrait.loading = 'lazy';
        portrait.alt = h.name;
        portrait.src = h.headAvailable ? heroHeadUrl(h) : heroDrawUrl(h);
        portrait.onerror = () => { portrait.remove(); portraitFallback.style.display = 'grid'; };
        el.appendChild(portrait);
    }

    const race = document.createElement('img');
    race.className = 'hv-roster-race';
    race.alt = h.raceName || '';
    race.src = uiTex(RACE_ICONS[h.race] || 'common_33.png');
    race.onerror = () => race.remove();
    el.appendChild(race);

    el.appendChild(detailNode('span', 'hv-roster-stars', '★'.repeat(Math.max(1, Math.min(5, Number(h.initialStar) || 1)))));
    el.appendChild(detailNode('span', 'hv-roster-id', String(h.id)));
    if (h.owned) el.appendChild(detailNode('span', 'hv-roster-owned', h.instances?.length > 1 ? `SỞ HỮU ×${h.instances.length}` : 'SỞ HỮU'));
    el.appendChild(detailNode('span', 'hv-roster-name', h.name || h.originalName || `Hero #${h.id}`));
    el.title = `${h.name} • ${h.raceName} • ${h.typeName} • ID ${h.id}`;
    return el;
}

function heroInitials(name) {
    return String(name || '?').trim().split(/\s+/).slice(0, 2).map(part => Array.from(part)[0] || '').join('').toUpperCase() || '?';
}

function detailNode(tag, className, text) {
    const node = document.createElement(tag);
    if (className) node.className = className;
    if (text != null) node.textContent = text;
    return node;
}

function openOriginalHeroDetail(hero) {
    if (originalDetail) originalDetail.close();
    const overlay = detailNode('div', 'hv-original-detail');
    const card = detailNode('section', 'hv-original-card');
    const stageHost = detailNode('div', 'hv-original-stage');
    const fallback = document.createElement('img');
    fallback.src = hero.drawAvailable ? heroDrawUrl(hero) : '';
    fallback.alt = hero.name;
    const stagePlaceholder = detailNode('div', 'hv-original-placeholder');
    stagePlaceholder.style.display = hero.drawAvailable ? 'none' : 'grid';
    stagePlaceholder.append(
        detailNode('strong', '', heroInitials(hero.name || hero.originalName)),
        detailNode('span', '', (hero.name || 'Tướng gốc') + ' • ' + (hero.typeInfo || hero.typeName || 'Học Viện Bá Vương') + '\nAPK chưa có ảnh vẽ hoặc Spine; hồ sơ kỹ năng gốc vẫn được giữ.')
    );
    fallback.onerror = () => { fallback.style.display = 'none'; stagePlaceholder.style.display = 'grid'; };
    if (!hero.drawAvailable) fallback.style.display = 'none';
    stageHost.append(fallback, stagePlaceholder);
    const canvas = document.createElement('canvas');
    canvas.width = 720; canvas.height = 1280;
    canvas.style.opacity = '0';
    stageHost.appendChild(canvas);
    const status = detailNode('div', 'hv-original-status', hero.modelAvailable ? 'Đang tải Spine gốc…' : 'APK hiện thiếu Spine cho tướng này');
    stageHost.appendChild(status);

    const info = detailNode('div', 'hv-original-info');
    const name = detailNode('h2', 'hv-original-name', hero.name);
    const close = detailNode('button', 'hv-original-close', '×');
    close.type = 'button'; close.setAttribute('aria-label', 'Đóng');
    const meta = detailNode('div', 'hv-original-meta', `${hero.raceName} • ${hero.typeName} • ${hero.initialStar}★ • ID ${hero.id}`);
    const role = detailNode('div', 'hv-original-meta', hero.typeInfo || hero.typeShow || '');
    const desc = detailNode('p', 'hv-original-desc', hero.description || hero.originalDescription || '');
    const appendSkillGroup = (title, rows) => {
        if (!rows?.length) return;
        info.appendChild(detailNode('h3', '', title));
        const list = detailNode('div', 'hv-original-skills');
        rows.forEach((skill, i) => {
            const item = detailNode('div', 'hv-original-skill');
            if (skill.iconAvailable) {
                const img = document.createElement('img');
                img.src = `${ICON}Skill/skill_${skill.icon}.png`;
                img.alt = skill.name || '';
                item.appendChild(img);
            } else item.appendChild(detailNode('div', '', '✦'));
            const body = detailNode('div');
            body.appendChild(detailNode('b', '', skill.name || `Kỹ năng ${i + 1}`));
            body.appendChild(detailNode('small', '', skill.description || 'Chưa có mô tả trong bảng kỹ năng.'));
            item.appendChild(body);
            list.appendChild(item);
        });
        info.appendChild(list);
    };
    info.append(name, meta, role, desc);
    appendSkillGroup('Kỹ năng gốc', hero.skills);
    appendSkillGroup('Kỹ năng đặc biệt / viện quân', hero.extraSkills);
    const progressionPanel = detailNode('section', 'hv-original-progression');
    progressionPanel.appendChild(detailNode('h3', '', 'Tiến cấp gốc từ APK'));
    progressionPanel.appendChild(detailNode('small', 'hv-original-progression-muted', 'Đang tải bảng sao và đột phá…'));
    info.appendChild(progressionPanel);
    const animationList = detailNode('div', 'hv-original-skins');
    if (hero.modelAvailable) {
        info.appendChild(detailNode('h3', '', 'Animation có trong Spine'));
        info.appendChild(animationList);
    }

    let stage = null;
    let closed = false;
    let modelLoadSeq = 0;
    const playModel = async (model, label) => {
        if (!stage || closed) return;
        const requestSeq = ++modelLoadSeq;
        try {
            const data = await stage.loadData(model.startsWith('sanim_') ? model : `sanim_${model}`);
            if (closed || requestSeq !== modelLoadSeq) return;
            stage.actors = stage.actors.filter(a => a.kind !== 'hero');
            const actor = stage.addActor(data, 360, 190, false);
            actor.scale = 0.58;
            canvas.style.opacity = '1';
            fallback.style.display = 'none';
            stagePlaceholder.style.display = 'none';
            status.textContent = `Spine gốc • ${label || 'animation idle'}`;

            // Liệt kê đúng animation name trong SkeletonData, không tự đặt tên theo phỏng đoán.
            animationList.replaceChildren();
            (data.animations || []).forEach(animation => {
                const animationName = animation.name;
                const button = detailNode('button', 'hv-original-skin', animationName);
                button.type = 'button';
                button.title = `Phát animation: ${animationName}`;
                button.onclick = () => {
                    if (closed || !stage?.actors.includes(actor)) return;
                    actor.st.setAnimation(0, animationName, /holdon|idle|stand|loop/i.test(animationName));
                    status.textContent = `Spine gốc • ${label || 'mẫu gốc'} • ${animationName}`;
                };
                animationList.appendChild(button);
            });
        } catch {
            if (requestSeq === modelLoadSeq) status.textContent = `Không tải được ${label || 'Spine'}; hiển thị ảnh minh họa nếu có`;
        }
    };
    if (hero.skins?.length) {
        info.appendChild(detailNode('h3', '', 'Skin có Spine'));
        const skinList = detailNode('div', 'hv-original-skins');
        const baseButton = detailNode('button', 'hv-original-skin', 'Mẫu gốc');
        baseButton.type = 'button';
        baseButton.onclick = () => playModel(hero.model, 'mẫu gốc');
        skinList.appendChild(baseButton);
        hero.skins.forEach(s => {
            const button = detailNode('button', 'hv-original-skin', s.name || s.modelId);
            button.type = 'button';
            button.onclick = () => playModel(s.modelId, s.name);
            skinList.appendChild(button);
        });
        info.appendChild(skinList);
    }

    card.append(close, stageHost, info);
    overlay.appendChild(card);
    document.body.appendChild(overlay);
    const closeDetail = () => {
        if (closed) return;
        closed = true;
        if (stage) stage.dispose();
        overlay.remove();
        if (originalDetail?.overlay === overlay) originalDetail = null;
    };
    close.onclick = closeDetail;
    overlay.onclick = ev => { if (ev.target === overlay) closeDetail(); };
    originalDetail = { overlay, close: closeDetail };
    GameApi.getOriginalHeroProgression(hero.id).then(progression => {
        if (closed || !progressionPanel.isConnected) return;
        progressionPanel.replaceChildren();
        progressionPanel.appendChild(detailNode('h3', '', 'Tiến cấp gốc từ APK'));
        const stars = Array.isArray(progression.starModels) ? progression.starModels : [];
        const breaks = Array.isArray(progression.breakthroughs) ? progression.breakthroughs : [];
        const starProgression = Array.isArray(progression.starProgression) ? progression.starProgression : [];
        const grid = detailNode('div', 'hv-original-progression-grid');
        stars.forEach(row => {
            const values = row?.values;
            if (!Array.isArray(values) || values.length < 10) return;
            const attrs = Array.isArray(values[9]) ? values[9] : [];
            const labels = { 18: 'HP', 19: 'Công', 20: 'Thủ', 21: 'Tốc' };
            const summary = attrs.filter(pair => Array.isArray(pair) && pair.length >= 2)
                .map(pair => `${labels[pair[0]] || `Thuộc tính ${pair[0]}`}: ${fmt(pair[1])}`).join(' • ');
            const item = detailNode('div', 'hv-original-progression-item');
            item.appendChild(detailNode('b', '', `Sao ${values[1]} • Cấp tối đa ${values[8]}`));
            item.appendChild(detailNode('span', '', summary || 'Không có thuộc tính bổ sung trong dòng này.'));
            grid.appendChild(item);
        });
        breaks.forEach(row => {
            const values = row?.values;
            if (!Array.isArray(values) || values.length < 8) return;
            const item = detailNode('div', 'hv-original-progression-item');
            item.appendChild(detailNode('b', '', `Đột phá ${values[1]} • Cấp tối đa ${values[2]}`));
            item.appendChild(detailNode('span', '', `Hệ số HP/Công: ${values[3]}/${values[4]} • Mở khóa: ${values[7]}`));
            grid.appendChild(item);
        });
        if (grid.childElementCount) progressionPanel.appendChild(grid);
        else progressionPanel.appendChild(detailNode('small', 'hv-original-progression-muted', 'APK không có dòng tiến cấp hiển thị cho tướng này.'));
        if (starProgression.length) {
            progressionPanel.appendChild(detailNode('h4', '', 'Điều kiện tăng sao theo APK'));
            const requirementGrid = detailNode('div', 'hv-original-progression-grid');
            starProgression.forEach(row => {
                const values = row?.values;
                if (!Array.isArray(values) || values.length < 16) return;
                const item = detailNode('div', 'hv-original-progression-item');
                item.appendChild(detailNode('b', '', `Mốc sao ${values[1]} • Cấp tối đa ${values[8]}`));
                const requirements = [
                    values[7] > 0 ? `Đột phá tối đa: ${values[7]}` : '',
                    values[12] > 0 ? `Cấp người chơi: ${values[12]}` : '',
                    values[13] > 0 ? `Cấp thế giới: ${values[13]}` : ''
                ].filter(Boolean).join(' • ');
                item.appendChild(detailNode('span', '', requirements || 'Không yêu cầu cấp người chơi/thế giới riêng.'));
                if (values[10] && values[10] !== '0') {
                    item.appendChild(detailNode('small', 'hv-original-progression-muted', String(values[10])));
                }
                requirementGrid.appendChild(item);
            });
            if (requirementGrid.childElementCount) progressionPanel.appendChild(requirementGrid);
        }
    }).catch(() => {
        if (progressionPanel.isConnected) {
            progressionPanel.replaceChildren();
            progressionPanel.appendChild(detailNode('h3', '', 'Tiến cấp gốc từ APK'));
            progressionPanel.appendChild(detailNode('small', 'hv-original-progression-muted', 'Không tải được bảng tiến cấp; hồ sơ tướng và kỹ năng vẫn hiển thị.'));
        }
    });
    if (hero.modelAvailable) {
        try {
            stage = new SpineStage(canvas);
            playModel(hero.model, 'animation idle');
        } catch {
            status.textContent = 'WebGL không khả dụng; hiển thị ảnh minh họa';
        }
    }
}

// ------------------------------------------------------------------ màn tướng (UIMyHero)
let detail = null;

export async function openHeroDetail(heroId, order = null, tab = 'culture') {
    ensureCss();
    if (detail) detail.ui.close();
    const ui = await openHvbvScreen('UIMyHero', { touchClose: false, onClose: () => { detail = null; } });
    detail = { ui, heroId, order: order || sortedHeroes().map(h => h.id), tab };
    ['Button_all', 'Button_skin_btn', 'Button_follow', 'Panel_hero_unique', 'Image_all_show', 'Panel_rare_effect',
        'Button_rebirth', 'Button_soul', 'Button_aidproject', 'Text_no_up', 'Panel_resonance', 'Panel_resonance_hero',
        'Panel_resonance_equip', 'Panel_next_btn', 'Panel_card', 'Panel_stand', 'Panel_force', 'Panel_aid',
        'Image_culture_attribute', 'Text_cul_attribute_des', 'Image_aptitude', 'Text_aptitude_des', 'Image_next_puls_bg',
        'Button_culture_mark', 'Button_gift_mark', 'Image_lv_max'].forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));
    ui.all('Button_left').forEach(b => ui.click(b, () => step(-1)));
    ui.all('Button_right').forEach(b => ui.click(b, () => step(1)));
    TABS.forEach(t => ui.click(t.btn, () => { detail.tab = t.key; renderDetail(); }));
    const onState = () => { if (detail && detail.ui === ui) renderDetail(); };
    document.addEventListener('classic:state', onState);
    const close0 = ui.close;
    ui.close = () => { document.removeEventListener('classic:state', onState); close0(); };
    renderDetail();
}

function step(d) {
    const ids = detail.order;
    const i = ids.indexOf(detail.heroId);
    detail.heroId = ids[(i + d + ids.length) % ids.length];
    renderDetail();
}

const PANELS = { culture: 'Panel_use_1', equip: 'Panel_use_2', gift: 'Panel_use_3', star: 'Panel_use_4', treasure: 'Panel_treasure', next: 'Panel_next' };
const BOTTOM = {
    culture: ['Panel_money', 'Button_lv_up'],
    equip: ['Button_equip_up'],
    gift: ['Button_previewing', 'Button_skillshop'],
    star: ['Panel_star_money', 'Button_star_lv_up'],
    treasure: ['Button_tre_list', 'Button_tre_get'],
    next: [],
};
const ALL_BOTTOM = ['Panel_money', 'Button_lv_up', 'Button_equip_up', 'Button_previewing', 'Button_skillshop', 'Panel_star_money',
    'Button_star_lv_up', 'Button_star_lv_cost', 'Button_goto_star', 'Image_level_over', 'Button_tre_list', 'Button_tre_get', 'Button_tre_shop'];

function renderDetail() {
    if (!detail) return;
    const { ui } = detail;
    const h = findHero(detail.heroId);
    if (!h) { ui.close(); return; }
    // phần chung
    setBg(ui.el('Image_draw'), heroDrawUrl(h));
    ui.text('Text_heroname', h.name);
    setBg(ui.el('Image_camp'), uiTex(FACTION_RACE[h.faction] || 'common_33.png'));
    ui.hide('Panel_main_star_high');
    setStars(ui, ui.el('Panel_main_star'), h.stars);
    // trang chưa làm → báo
    if (detail.tab === 'next') {
        showToast('Giải phóng gốc chưa có trong backend.');
        detail.tab = 'culture';
    }
    TABS.forEach(t => { const b = ui.el(t.btn); if (b) b.classList.toggle('hv-tab-on', t.key === detail.tab); });
    Object.entries(PANELS).forEach(([k, p]) => ui.all(p).forEach(e => ui.show(e, k === detail.tab)));
    ALL_BOTTOM.forEach(n => ui.all(n).forEach(e => ui.show(e, (BOTTOM[detail.tab] || []).includes(n))));
    if (detail.tab === 'culture') renderCulture(ui, h);
    if (detail.tab === 'equip') renderEquip(ui, h);
    if (detail.tab === 'gift') renderGift(ui, h);
    if (detail.tab === 'star') renderStar(ui, h);
    if (detail.tab === 'treasure') renderTreasure(ui, h);
}

// ------------------------------------------------------------------ Dưỡng
function renderCulture(ui, h) {
    const st = h.stats || {};
    ui.text('Text_culture_power', fmt(st.combatPower));
    ui.text('Text_culture_level', `Cấp: ${h.level}/${h.maxLevelForTier}`);
    ui.text('Text_life', 'HP'); ui.text('Text_lifenumber', fmt(st.hp));
    ui.text('Text_cul_attack', 'Công'); ui.text('Text_cul_attacknumber', fmt(st.atk));
    ui.text('Text_defense', 'Thủ'); ui.text('Text_defensenumber', fmt(st.def));
    ui.text('Text_speed', 'Tốc'); ui.text('Text_speednumber', fmt(st.spd));
    ui.text('Text_advanced_des', 'Bậc:');
    for (let i = 1; i <= 6; i++) ui.show(`Image_step_${i}`, i <= (h.tier || 0) - 1);
    // kỹ năng: đánh thường, kỹ năng, tuyệt kỹ, nội tại (icon gốc của tướng được ghép)
    const skills = [
        [h.normalSkillName, 'Đánh thường'],
        [h.activeSkill1?.name, h.activeSkill1?.description],
        [h.ultimateSkill?.name, h.ultimateSkill?.description],
        [h.passiveName, h.passiveDesc],
    ];
    skills.forEach(([name, desc], i) => {
        const box = ui.el(`Image_skill_bg_${i + 1}`);
        if (!box) return;
        box.style.backgroundImage = `url('${qualityFrame(i === 2 ? 5 : 3)}')`;
        setBg(box.querySelector('[data-n="Image_skill_icon"]'), skillIconUrl(h, i + 1));
        const lv = box.querySelector('[data-n="Text_skill_lv"]');
        if (lv) lv.textContent = String(h.skillLevel || 1);
        box.title = `${name || ''}${desc ? ' — ' + desc : ''}`;
        box.style.pointerEvents = 'auto';
        box.onclick = (ev) => { ev.stopPropagation(); showToast(`${name || ''}: ${desc || ''}`); };
    });
    // chi phí lên cấp
    const p = state.data?.profile || {};
    const icE = ui.el('Image_heroexp'); if (icE) { icE.style.backgroundImage = ''; icE.innerHTML = packIcon('cur:EXP', 60) || ''; }
    const icG = ui.el('Image_coins'); if (icG) { icG.style.backgroundImage = ''; icG.innerHTML = packIcon('cur:GOLD', 60) || ''; }
    const needBreak = h.level >= h.maxLevelForTier;
    if (needBreak) {
        ui.text('Text_heroexp_num', `${fmtCompact(p.breakthroughStones)}/${fmtCompact(h.breakthroughStoneCost)}`);
        if (icE) icE.innerHTML = packIcon('cur:STONES', 60) || '';
        ui.text('Text_coins_num', `${fmtCompact(p.gold)}/${fmtCompact(h.breakthroughGoldCost)}`);
        ui.text('Text_lv_up', 'Đột phá');
    } else {
        ui.text('Text_heroexp_num', `${fmtCompact(p.heroExp)}/${fmtCompact(h.nextLevelExpCost)}`);
        ui.text('Text_coins_num', `${fmtCompact(p.gold)}/${fmtCompact(h.nextLevelGoldCost)}`);
        ui.text('Text_lv_up', 'Lên cấp');
    }
    ui.click('Button_lv_up', () => withActionLock(async () => {
        try {
            if (needBreak) await GameApi.breakthroughHero(h.id);
            else await GameApi.levelUpHero(h.id, 1);
            await refreshState();
        } catch (e) {
            showToast(e.message || 'Không thực hiện được', true);
        }
    }));
}

// ------------------------------------------------------------------ Trang Bị + Ấn Ký
const equipCell = (eq) => itemCell({
    iconHtml: renderEquipIcon(eq.slotType, eq.setType, eq.grade, 100),
    quality: EQUIP_QUALITY[eq.grade] || 0,
    lv: eq.enhanceLevel > 0 ? `+${eq.enhanceLevel}` : '',
});
const equipScore = (eq) => Math.round((eq.hpBonus || 0) / 5 + (eq.atkBonus || 0) * 2 + (eq.defBonus || 0) * 2 + (eq.spdBonus || 0) * 4 + (eq.critBonus || 0) * 2000);

function renderEquip(ui, h) {
    const mine = (state.data?.equipments || []).filter(e => e.equippedHeroId === h.id);
    const free = (state.data?.equipments || []).filter(e => !e.equippedHeroId);
    EQUIP_SLOTS.forEach((slot, i) => {
        const p = ui.el(`Panel_equip_${i + 1}`);
        if (!p) return;
        const q = (sel) => p.querySelector(`[data-n="${sel}"]`);
        ['Image_reson', 'Image_unlock', 'Panel_equ_star', 'Image_equ_icon'].forEach(n => { const e = q(n); if (e) e.classList.add('hvu-hide'); });
        const eq = mine.find(e => e.slotType === slot);
        const holder = q('Panel_item');
        const add = q('Button_equ_add');
        if (eq) {
            mountItem(holder, equipCell(eq));
            if (holder) holder.style.transform = 'scale(.87)';
            if (add) { add.style.opacity = '0'; }
        } else {
            if (holder) holder.innerHTML = '';
            if (add) add.style.opacity = '1';
            // còn trang bị trống cùng loại → chấm đỏ
            if (add) add.style.filter = free.some(e => e.slotType === slot) ? 'drop-shadow(0 0 6px #ff5b3a)' : '';
        }
        if (add) add.onclick = (ev) => { ev.stopPropagation(); openEquipSelect(h, slot); };
    });
    // Ấn Ký: Panel_equip_sp_1/2
    (h.sigils || []).forEach((sl, i) => {
        const p = ui.el(`Panel_equip_sp_${i + 1}`);
        if (!p) return;
        const q = (sel) => p.querySelector(`[data-n="${sel}"]`);
        ['Image_reson', 'Image_unlock', 'Image_sp_icon', 'Text_sp_lv'].forEach(n => { const e = q(n); if (e) e.classList.add('hvu-hide'); });
        const mask = q('Image_sp_mask');
        if (mask) mask.classList.toggle('hvu-hide', !!sl.unlocked);
        const open = q('Text_sp_open');
        if (open) open.textContent = `${sl.requiredStars}★ mở`;
        const btn = q('Button_sp_add');
        let cellHost = p.querySelector('.hv-sp-cell');
        if (!cellHost) { cellHost = document.createElement('div'); cellHost.className = 'hvu hv-sp-cell'; cellHost.style.cssText = 'left:-7px;bottom:-7px;width:110px;height:110px;transform:scale(.87)'; p.insertBefore(cellHost, btn); }
        cellHost.innerHTML = '';
        if (sl.equipped && sl.sigil) {
            const c = itemCell({ iconHtml: renderSigilIcon(sl.sigil.sigilType, sl.sigil.grade, 100), quality: sigilQuality(sl.sigil.grade) });
            c.style.left = '0px'; c.style.top = '0px';
            cellHost.appendChild(c);
            if (btn) btn.style.opacity = '0';
        } else if (btn) {
            btn.style.opacity = '1';
        }
        if (btn) {
            btn.onclick = (ev) => {
                ev.stopPropagation();
                if (!sl.unlocked) { showToast(`Ấn Ký ${i + 1} mở ở ${sl.requiredStars}★`); return; }
                if (sl.equipped && sl.sigil) openHvbvRuneTips(sl.sigil.id, { hero: h, slotIndex: sl.slotIndex });
                else openHvbvRuneList(h, sl.slotIndex, {});
            };
        }
    });
    ui.text('Text_equip_up', 'Mặc nhanh');
    ui.click('Button_equip_up', () => quickEquip(h));
}

/** Mặc nhanh: mỗi ô chọn trang bị trống điểm cao nhất nếu hơn món đang mặc. */
async function quickEquip(h) {
    await withActionLock(async () => {
        const all = state.data?.equipments || [];
        let n = 0;
        try {
            for (const slot of EQUIP_SLOTS) {
                const cur = all.find(e => e.equippedHeroId === h.id && e.slotType === slot);
                const best = all.filter(e => !e.equippedHeroId && e.slotType === slot).sort((a, b) => equipScore(b) - equipScore(a))[0];
                if (best && (!cur || equipScore(best) > equipScore(cur))) { await GameApi.equipGear(best.id, h.id); n++; }
            }
            await refreshState();
            showToast(n ? `Đã mặc ${n} trang bị` : 'Không có trang bị tốt hơn');
        } catch (e) {
            showToast(e.message || 'Không mặc được', true);
            await refreshState();
        }
    });
}

function equipAttrs(eq) {
    return [
        ['HP', eq.hpBonus, 'icon_uiattribute_attribute_1.png'],
        ['Công', eq.atkBonus, 'icon_uiattribute_attribute_2.png'],
        ['Thủ', eq.defBonus, 'icon_uiattribute_attribute_3.png'],
        ['Tốc', eq.spdBonus, 'icon_uiattribute_attribute_4.png'],
        ['Bạo kích', eq.critBonus ? `${Math.round(eq.critBonus * 1000) / 10}%` : 0, 'icon_uiattribute_attribute_5.png'],
    ].filter(([, v]) => v);
}

const RELIC_QUALITY = { COMMON: 1, RARE: 2, EPIC: 3, LEGENDARY: 5, PERFECT: 6 };
// Panel_treasure_1..4 gốc
const RELIC_SLOTS = ['CROWN', 'PENDANT', 'TOME', 'CHALICE'];
const relicCell = (r) => itemCell({
    iconHtml: renderRelicIcon(r.slotType, r.setType, r.grade, 100),
    quality: RELIC_QUALITY[r.grade] || 0,
    lv: r.enhanceLevel > 0 ? `+${r.enhanceLevel}` : '',
    count: '★'.repeat(Math.max(1, r.stars || 1)),
});

/** Mô tả chung cho trang bị / Bảo Khí trong popup chọn (UIMyHeroEquip). */
const GEAR = {
    equip: {
        list: () => state.data?.equipments || [],
        cell: equipCell,
        name: (e) => `${e.slotName} ${e.gradeName}${e.enhanceLevel ? ' +' + e.enhanceLevel : ''}`,
        full: (e) => `${e.setName} • ${e.slotName} [${e.gradeName}]`,
        color: (e) => e.gradeColor,
        score: equipScore,
        attrs: (e) => equipAttrs(e).map(([k, v, ic]) => [`${k}: +${typeof v === 'number' ? fmt(v) : v}`, ic]),
        on: (e, h) => GameApi.equipGear(e.id, h.id),
        off: (e) => GameApi.unequipGear(e.id),
        up: (e) => (e.enhanceLevel >= e.maxEnhanceLevel
            ? (e.canForge ? { label: 'Rèn', cost: e.forgeGoldCost, run: () => GameApi.forgeGear(e.id) } : null)
            : { label: 'Cường hoá', cost: e.enhanceGoldCost, run: () => GameApi.enhanceGear(e.id, 1) }),
        empty: 'Túi không có trang bị loại này',
    },
    relic: {
        list: () => state.data?.relics || [],
        cell: relicCell,
        name: (r) => `${r.slotName} ${r.gradeName}${r.enhanceLevel ? ' +' + r.enhanceLevel : ''}`,
        full: (r) => `${r.setName} • ${r.slotName} [${r.gradeName}] ${r.stars}★`,
        color: (r) => r.gradeColor,
        score: (r) => r.powerScore || 0,
        attrs: (r) => String(r.statSummary || '').split('•').map(t => [t.trim(), 'icon_uiattribute_attribute_1.png']).filter(([t]) => t),
        on: (r, h) => GameApi.equipRelic(h.id, r.id),
        off: (r) => GameApi.unequipRelic(r.id),
        up: (r) => (r.canEnhance ? { label: 'Cường hoá', cost: r.enhanceGoldCost, run: () => GameApi.enhanceRelic(r.id) }
            : (r.canStarUp ? { label: 'Thăng sao', cost: r.starUpGoldCost, run: () => GameApi.starUpRelic(r.id) } : null)),
        empty: 'Túi không có Bảo Khí loại này',
    },
};

async function openEquipSelect(h, slot, kind = 'equip') {
    const G = GEAR[kind];
    const ui = await openHvbvScreen('UIMyHeroEquip');
    const tpl = ui.el('Panel_equip');
    const attrTpl = ui.el('Panel_attr');
    const run = (fn) => withActionLock(async () => {
        try { await fn(); ui.close(); await refreshState(); } catch (e) { showToast(e.message || 'Không thực hiện được', true); }
    });
    const fill = (row, it, worn) => {
        const r = (n) => row.querySelector(`[data-n="${n}"]`);
        mountItem(r('Panel_equip_item'), G.cell(it));
        const name = r('Text_equip_name');
        if (name) { name.textContent = G.name(it); name.style.color = G.color(it) || '#fff'; }
        row.title = G.full(it);
        const sc = r('Text_score'); if (sc) sc.textContent = `Điểm: ${fmt(G.score(it))}`;
        const al = r('ListView_attrs');
        if (al && attrTpl) {
            al.innerHTML = '';
            G.attrs(it).forEach(([text, ic]) => {
                const a = attrTpl.cloneNode(true);
                a.classList.remove('hvu-hide');
                a.style.left = ''; a.style.bottom = '';
                const img = a.querySelector('[data-n="Image_attribute"]'); if (img) img.style.backgroundImage = `url('${uiTex(ic)}')`;
                const t = a.querySelector('[data-n="Text_attribute"]'); if (t) t.textContent = text;
                al.appendChild(a);
            });
        }
        const on = r('Button_puton'); const off = r('Button_putoff');
        const tOn = r('Text_puton'); if (tOn) tOn.textContent = 'Mặc';
        const tOff = r('Text_putoff'); if (tOff) tOff.textContent = 'Tháo';
        if (on) on.classList.toggle('hvu-hide', worn);
        if (off) off.classList.toggle('hvu-hide', !worn);
        if (on) on.onclick = (ev) => { ev.stopPropagation(); run(() => G.on(it, h)); };
        if (off) off.onclick = (ev) => { ev.stopPropagation(); run(() => G.off(it)); };
        // món đang mặc: thêm nút Cường hoá / Rèn / Thăng sao (giữ popup mở để bấm liên tục)
        const up = worn ? G.up(it) : null;
        if (up && off) {
            off.style.transform = 'scale(.82)';
            off.style.bottom = '62px';
            const b = off.cloneNode(true);
            b.removeAttribute('data-n');
            b.style.backgroundImage = `url('${uiTex('common_16.png')}')`;
            b.style.bottom = '4px';
            const t = b.querySelector('.hvu-text'); if (t) t.textContent = up.label;
            b.title = `${up.label}: ${fmt(up.cost)} vàng`;
            b.onclick = (ev) => {
                ev.stopPropagation();
                withActionLock(async () => {
                    try {
                        await up.run();
                        await refreshState();
                        const fresh = G.list().find(x => x.id === it.id);
                        if (fresh) { row.querySelectorAll('[data-up]').forEach(x => x.remove()); off.style.transform = ''; off.style.bottom = ''; fill(row, fresh, true); }
                        showToast(`${up.label} thành công`);
                    } catch (e) { showToast(e.message || 'Không thực hiện được', true); }
                });
            };
            b.dataset.up = '1';
            off.parentElement.appendChild(b);
            const cost = document.createElement('div');
            cost.dataset.up = '1';
            cost.className = 'hvu hvu-text';
            cost.style.cssText = `left:${parseFloat(off.style.left) - 120}px;bottom:14px;width:120px;height:30px;justify-content:flex-end;font-size:20px;color:#ffe873;text-shadow:0 0 3px #000`;
            cost.innerHTML = `${packIcon('cur:GOLD', 26) || ''}&nbsp;${fmtCompact(up.cost)}`;
            off.parentElement.appendChild(cost);
        }
    };
    const all = G.list();
    const cur = all.find(e => e.equippedHeroId === h.id && e.slotType === slot);
    const nowBox = ui.el('Panel_now_equip');
    if (nowBox) {
        nowBox.innerHTML = '';
        if (cur && tpl) {
            const row = tpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.style.left = '0px'; row.style.bottom = '0px';
            fill(row, cur, true);
            nowBox.appendChild(row);
        }
    }
    const list = ui.el('ListView_equip');
    const cands = all.filter(e => !e.equippedHeroId && e.slotType === slot).sort((a, b) => G.score(b) - G.score(a));
    if (list && tpl) {
        list.innerHTML = '';
        if (cur) list.style.height = '520px';
        cands.forEach(it => {
            const row = tpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.style.marginBottom = '8px';
            fill(row, it, false);
            list.appendChild(row);
        });
    }
    if (tpl) tpl.classList.add('hvu-hide');
    if (attrTpl) attrTpl.classList.add('hvu-hide');
    ui.show('Image_no_list', !cands.length);
    ui.text('Text_no_list_des', G.empty);
    ui.hide('Text_title');
}

// ------------------------------------------------------------------ Bảo Khí (Panel_treasure)
function renderTreasure(ui, h) {
    ['Image_suitlight_1', 'Image_suitlight_2', 'Image_suitlight_3', 'Image_suitlight_4', 'Image_suit_light', 'Image_suit_bg',
        'Panel_suit_effect', 'Button_rule', 'Button_tre_preview', 'Image_tre_suit', 'Button_tre_shop'].forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    const mine = (state.data?.relics || []).filter(r => r.equippedHeroId === h.id);
    const free = (state.data?.relics || []).filter(r => !r.equippedHeroId);
    RELIC_SLOTS.forEach((slot, i) => {
        const p = ui.el(`Panel_treasure_${i + 1}`);
        if (!p) return;
        const q = (n) => p.querySelector(`[data-n="${n}"]`);
        ['Image_reson', 'Image_unlock'].forEach(n => { const e = q(n); if (e) e.classList.add('hvu-hide'); });
        const r = mine.find(x => x.slotType === slot);
        const holder = q('Panel_item');
        if (r) { mountItem(holder, relicCell(r)); if (holder) holder.style.transform = 'scale(.76)'; } else if (holder) holder.innerHTML = '';
        p.style.pointerEvents = 'auto';
        p.style.cursor = 'pointer';
        p.style.filter = !r && free.some(x => x.slotType === slot) ? 'drop-shadow(0 0 6px #ff5b3a)' : '';
        p.title = r ? `${r.setName} • ${r.slotName} [${r.gradeName}] ${r.stars}★ — ${r.statSummary}` : 'Chạm để mặc Bảo Khí';
        p.onclick = (ev) => { ev.stopPropagation(); openEquipSelect(h, slot, 'relic'); };
    });
    // hiệu ứng bộ đang kích hoạt
    let info = ui.root.querySelector('.hv-relic-set');
    const host = ui.el('Panel_tre_info');
    if (!info && host) {
        info = document.createElement('div');
        info.className = 'hvu hv-relic-set';
        info.style.cssText = 'left:285px;bottom:560px;width:280px;height:150px;color:#fff;font:600 19px system-ui;line-height:1.35;text-shadow:0 0 3px #000,0 0 3px #000;white-space:normal';
        host.appendChild(info);
    }
    if (info) {
        const sets = h.activeRelicSetBonuses || [];
        info.innerHTML = sets.length
            ? sets.map(b => `<div style="color:${b.colorHex || '#ffe873'}">${b.setName} (${b.equippedCount}/4)</div>`
                + `<div style="opacity:${b.twoPieceActive ? 1 : 0.5}">2 món: ${b.twoPieceDesc}</div>`
                + `<div style="opacity:${b.fourPieceActive ? 1 : 0.5}">4 món: ${b.fourPieceDesc}</div>`).join('')
            : '<div style="opacity:.75">Mặc đủ 2/4 món cùng bộ để kích hoạt hiệu ứng bộ</div>';
    }
    const txt = (btn, t) => { const b = ui.el(btn); const e = b && b.querySelector('.hvu-text'); if (e) e.textContent = t; };
    txt('Button_tre_list', 'Tháo hết');
    txt('Button_tre_get', 'Mặc nhanh');
    ui.click('Button_tre_list', () => withActionLock(async () => {
        try { await GameApi.unequipAllRelics(h.id); await refreshState(); } catch (e) { showToast(e.message || 'Không tháo được', true); }
    }));
    ui.click('Button_tre_get', () => withActionLock(async () => {
        try { await GameApi.quickEquipRelics(h.id); await refreshState(); showToast('Đã mặc nhanh Bảo Khí'); } catch (e) { showToast(e.message || 'Không mặc được', true); }
    }));
}

// ------------------------------------------------------------------ Thiên Phú
function renderGift(ui, h) {
    (h.talents || []).forEach((sl, i) => {
        const p = ui.el(`Panel_gift_${i + 1}`);
        if (!p) return;
        const q = (sel) => p.querySelector(`[data-n="${sel}"]`);
        ['Image_reson', 'Image_unlock'].forEach(n => { const e = q(n); if (e) e.classList.add('hvu-hide'); });
        const mask = q('Image_gift_mask'); if (mask) mask.classList.toggle('hvu-hide', !!sl.unlocked);
        const icon = q('Image_gift_icon');
        const bg = q('Image_gift_bg');
        const lv = q('Text_gift_lv');
        const name = q('Text_gift_name_des');
        const add = q('Button_gift_add');
        if (sl.equipped) {
            setBg(icon, talentSkillIconUrl(sl.talentCode, sl.grade));
            if (icon) icon.classList.remove('hvu-hide');
            setBg(bg, qualityFrame(talentQuality(sl.grade)));
            if (lv) { lv.textContent = String(sl.grade); lv.classList.remove('hvu-hide'); }
            if (name) name.textContent = sl.name;
            if (add) add.style.opacity = '0';
        } else {
            if (icon) icon.classList.add('hvu-hide');
            setBg(bg, qualityFrame(0));
            if (lv) lv.classList.add('hvu-hide');
            if (name) name.textContent = sl.unlocked ? 'Lĩnh hội' : `${sl.requiredStars}★ mở`;
            if (add) add.style.opacity = sl.unlocked ? '1' : '0';
        }
        const tap = (ev) => {
            ev.stopPropagation();
            if (!sl.unlocked) { showToast(`Thiên Phú ${i + 1} mở ở ${sl.requiredStars}★`); return; }
            if (sl.equipped) openHvbvTalentSkillUp(h, sl, {});
            else openHvbvLearnTalent(h, sl.slotIndex);
        };
        if (add) { add.onclick = tap; add.style.pointerEvents = 'auto'; }
        p.style.pointerEvents = 'auto';
        p.onclick = tap;
    });
    ui.text('Text_previewing', 'Đồ giám');
    ui.text('Text_skillshop', 'Tiệm kỹ năng');
    ui.click('Button_previewing', () => showToast('Đồ giám Thiên Phú gốc sẽ làm ở bước sau.'));
    ui.click('Button_skillshop', async () => {
        const { openHvbvSkillShop } = await import('./bag.js');
        openHvbvSkillShop(() => refreshState());
    });
}

// ------------------------------------------------------------------ Thức Tỉnh (Panel_star_up)
function starPanels(ui, normal, high, n) {
    const p = ui.el(normal);
    const ph = ui.el(high);
    const over = n > 5;
    if (p) { p.classList.toggle('hvu-hide', over); setStars(ui, p, n); }
    if (ph) {
        ph.classList.toggle('hvu-hide', !over);
        const t = ph.querySelector('[data-n="Text_star_lv"]');
        if (t) t.textContent = String(n - 5);
    }
}

/** Tự chọn phôi Thức Tỉnh như backend yêu cầu: bản thể chính, tướng chỉ định, phôi cùng hệ (tướng hoặc mảnh). */
function awakenPick(h) {
    const aw = h.awakening;
    const all = state.data?.heroes || [];
    const free = (x) => x.id !== h.id && !x.deployedInFormation;
    const asc = (a, b) => (a.stars - b.stars) || (a.level - b.level) || (a.id - b.id);
    const self = all.filter(x => free(x) && x.templateCode === h.templateCode).sort(asc).slice(0, aw.selfCopiesNeeded).map(x => x.id);
    const selfHave = Math.min(aw.selfCopiesNeeded, self.length + Math.floor((h.shards || 0) / 50));
    let partnerHero = null;
    let partnerOk = !aw.partnerTemplateCode;
    if (aw.partnerTemplateCode) {
        partnerHero = all.filter(x => free(x) && x.templateCode === aw.partnerTemplateCode).sort(asc)[0] || null;
        partnerOk = !!partnerHero || aw.partnerShardsHave >= aw.partnerShardsNeeded;
    }
    const reserved = new Set([...self, ...(partnerHero ? [partnerHero.id] : [])]);
    const fodders = all.filter(x => free(x) && x.faction === h.faction && !reserved.has(x.id)).sort(asc).slice(0, aw.factionFoddersNeeded).map(x => x.id);
    const shards = [];
    if (fodders.length < aw.factionFoddersNeeded) {
        all.filter(x => x.id !== h.id && x.faction === h.faction && !reserved.has(x.id) && !fodders.includes(x.id) && (x.shards || 0) >= (aw.factionShardsPerFodder || 30))
            .slice(0, aw.factionFoddersNeeded - fodders.length).forEach(x => shards.push(x.id));
    }
    return {
        self, selfHave, partnerHero, partnerOk, fodders, shards,
        factionHave: fodders.length + shards.length,
        payload: {
            selfFodderHeroIds: self,
            partnerFodderHeroId: partnerHero ? partnerHero.id : null,
            usePartnerHeroAsFodder: !!partnerHero,
            factionFodderHeroIds: fodders,
            factionShardHeroIds: shards,
        },
    };
}

function renderStar(ui, h) {
    const aw = h.awakening;
    const p = state.data?.profile || {};
    ui.text('Text_star_power', fmt(h.stats?.combatPower));
    ['Panel_expends_high', 'Text_star_go', 'Panel_star_skill', 'Button_star_lv_cost', 'Button_goto_star'].forEach(n => ui.hide(n));
    if (!aw || !aw.canAwakenFurther) {
        ui.hide('Button_star_lv_up');
        ui.hide('Panel_star_money');
        ui.show('Image_level_over');
        ui.text('Text_level_over', 'Đã Thức Tỉnh tối đa');
        starPanels(ui, 'Panel_star_now', 'Panel_star_now_high', h.stars);
        ['Panel_star_next', 'Panel_star_next_high', 'Image_arrow', 'Panel_expends'].forEach(n => ui.hide(n));
        return;
    }
    ['Image_arrow', 'Panel_expends'].forEach(n => ui.show(n));
    starPanels(ui, 'Panel_star_now', 'Panel_star_now_high', aw.currentStars);
    starPanels(ui, 'Panel_star_next', 'Panel_star_next_high', aw.nextStars);
    ui.text('Text_level_des', 'Cấp tối đa:'); ui.text('Text_level_now', String(aw.currentMaxLevel)); ui.text('Text_level_next', String(aw.nextMaxLevel));
    ui.text('Text_skill_des', 'Cấp kỹ năng:'); ui.text('Text_skilllv_now', String(aw.currentSkillLevel)); ui.text('Text_skilllv_next', String(aw.nextSkillLevel));
    ui.text('Text_skill_att', `Công/HP tăng ${aw.atkBonusPct}%/${aw.hpBonusPct}%`);
    ui.text('Text_star_res', 'Tướng phôi được hoàn 100% vàng, EXP, đá tiến bậc; trang bị / thiên phú tự tháo về túi.');
    ui.text('Text_expends_des', 'Tiêu hao');
    const pick = awakenPick(h);
    const codex = (code) => (state.data?.codex || []).find(c => c.templateCode === code);
    const cells = [
        { head: heroHeadUrl(h), name: aw.selfName, have: pick.selfHave, need: aw.selfCopiesNeeded, stars: h.stars },
        aw.partnerTemplateCode ? {
            head: heroHeadUrl({ templateCode: aw.partnerTemplateCode, role: codex(aw.partnerTemplateCode)?.role }),
            name: aw.partnerName, have: pick.partnerOk ? 1 : 0, need: 1, stars: codex(aw.partnerTemplateCode)?.baseStars || 5,
        } : null,
        { race: FACTION_RACE[h.faction], name: `Cùng hệ`, have: pick.factionHave, need: aw.factionFoddersNeeded, stars: 0 },
    ];
    for (let k = 1; k <= 3; k++) {
        const box = [...ui.all(`Panel_usehero_${k}`)].find(e => e.closest('[data-n="Panel_expends"]'));
        if (!box) continue;
        const c = cells[k - 1];
        box.classList.toggle('hvu-hide', !c);
        if (!c) continue;
        const q = (n) => box.querySelector(`[data-n="${n}"]`);
        setBg(q('Image_expends_icon'), c.head || uiTex(c.race || 'common_33.png'));
        setBg(q('Image_expends_bg'), qualityFrame(c.race ? 0 : 4));
        const sp = q('Image_expends_special_lv'); if (sp) sp.classList.add('hvu-hide');
        const num = q('Text_expends_num');
        if (num) { num.textContent = `${c.have}/${c.need}`; num.style.color = c.have >= c.need ? '#7dff6a' : '#ff6a5a'; }
        const nm = q('Text_usehero_name'); if (nm) nm.textContent = c.name || '';
        const st = q('Panel_expends_star'); if (st) { st.classList.toggle('hvu-hide', !c.stars || c.stars > 5); setStars(ui, st, c.stars); }
        const sh = q('Panel_expends_star_high'); if (sh) sh.classList.add('hvu-hide');
    }
    const ic = ui.el('Image_star_itemexp');
    if (ic) { ic.style.backgroundImage = ''; ic.innerHTML = packIcon('cur:GOLD', 60) || ''; }
    ui.text('Text_star_itemexp_num', `${fmtCompact(p.gold)}/${fmtCompact(aw.goldCost)}${aw.stoneCost ? ` • đá ${fmtCompact(p.breakthroughStones)}/${fmtCompact(aw.stoneCost)}` : ''}`);
    ui.hide('Image_level_over');
    ui.text('Text_star_lv_up', 'Thức tỉnh');
    ui.click('Button_star_lv_up', () => withActionLock(async () => {
        const miss = [];
        if (pick.selfHave < aw.selfCopiesNeeded) miss.push(`bản thể ${aw.selfName} ${pick.selfHave}/${aw.selfCopiesNeeded}`);
        if (!pick.partnerOk) miss.push(`tướng ${aw.partnerName} (hoặc ${aw.partnerShardsNeeded} mảnh)`);
        if (pick.factionHave < aw.factionFoddersNeeded) miss.push(`phôi cùng hệ ${pick.factionHave}/${aw.factionFoddersNeeded}`);
        if ((p.gold || 0) < aw.goldCost) miss.push(`vàng ${fmt(aw.goldCost)}`);
        if ((p.breakthroughStones || 0) < (aw.stoneCost || 0)) miss.push(`đá tiến bậc ${fmt(aw.stoneCost)}`);
        if (miss.length) { showToast('Chưa đủ: ' + miss.join(' • '), true); return; }
        const used = [...pick.self, ...(pick.partnerHero ? [pick.partnerHero.id] : []), ...pick.fodders].map(id => findHero(id)?.name).filter(Boolean);
        const { openComicConfirmModal } = await import('../core/confirm.js');
        const ok = await openComicConfirmModal({
            title: `${h.name}: ${aw.currentStarLabel} ➜ ${aw.nextStarLabel}`,
            desc: `Cấp tối đa ${aw.currentMaxLevel} ➜ ${aw.nextMaxLevel} • Kỹ năng Lv.${aw.currentSkillLevel} ➜ ${aw.nextSkillLevel}`,
            sub: used.length ? `Tiêu hao tướng: ${used.join(', ')}` : 'Tiêu hao mảnh tướng',
            confirmLabel: 'Thức tỉnh',
            cancelLabel: 'Huỷ',
        });
        if (!ok) return;
        try {
            await GameApi.awakenHero(h.id, pick.payload);
            showToast(`Thức tỉnh thành công ${h.name} lên ${aw.nextStarLabel}!`);
            await refreshState();
        } catch (e) {
            showToast(e.message || 'Không thức tỉnh được', true);
        }
    }));
}
