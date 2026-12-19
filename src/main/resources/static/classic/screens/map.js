// Classic — Bản đồ chương gốc (UIMap): 8 vùng chương trên bản đồ cuộn ngang, tiến độ từng chương,
// danh sách ải của chương (ô Panel_now gốc), chi tiết ải (UIMapDes) → khiêu chiến.

import { openHvbvScreen } from '../engine/csb-ui.js';
import { showToast } from '../core/state.js';
import { GameApi } from '../core/api.js';
import { loadChapter, originalItemCell } from './hook.js';
import { heroHeadUrl } from './heroes.js';

const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');

/** Chương gốc TAB_Chapter (5 chương) + tiến độ theo levelid (GET /api/original/chapter). */
function chapters(chState) {
    return (chState?.chapters || []).map(c => ({
        no: c.id,
        mapId: c.mapId,
        title: c.name,
        description: c.description,
        first: c.firstLevelId,
        last: c.lastLevelId,
        cleared: c.cleared,
        total: c.total,
        unlocked: c.unlocked,
    }));
}

/**
 * @param {{onFight:()=>void}} opts  gọi khi bấm Khiêu chiến ải kế tiếp (gốc chỉ cho đánh levelid + 1)
 */
export async function openMap(opts = {}) {
    const ui = await openHvbvScreen('UIMap', { touchClose: false });
    const chState = await loadChapter();
    const chs = chapters(chState);
    const next = chState?.nextLevel || null;
    let current = (next && next.chapterId) || (chs.length ? chs[chs.length - 1].no : 1);
    const levelCache = new Map();
    ['PageView_2', 'Page_map', 'Panel_no', 'Image_2', 'Image_map_title', 'Panel_hero'].forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));

    // cuộn ngang bản đồ
    const sv = ui.el('ScrollView_map');
    if (sv) { sv.style.overflowX = 'auto'; sv.style.overflowY = 'hidden'; sv.style.display = 'block'; }
    const box4 = ui.el('Panel_maps_now_4');
    if (box4 && parseFloat(box4.style.left || '0') > 510) {
        box4.style.left = '500px';
    }
    const box5 = ui.el('Panel_maps_now_5');
    if (box5 && parseFloat(box5.style.left || '0') > 700) {
        box5.style.left = '760px';
    }

    for (let i = 1; i <= 8; i++) {
        const ch = chs[i - 1];
        const lock = ui.el(`Image_lock_${i}`);
        const box = ui.el(`Panel_maps_now_${i}`);
        if (lock) lock.classList.toggle('hvu-hide', !!(ch && ch.unlocked));
        if (!box) continue;
        box.classList.toggle('hvu-hide', !ch);
        if (!ch) continue;
        const q = (n) => box.querySelector(`[data-n="${n}"]`);
        const nm = q('Text_map_name'); if (nm) nm.textContent = `${ch.no}. ${ch.title}`;
        const pro = q('Text_maopro'); if (pro) pro.textContent = `${ch.cleared}/${ch.total}`;
        const bar = q('LoadingBar_map');
        const fill = bar && bar.querySelector('.hvu-bar');
        if (fill) fill.style.width = `${(ch.cleared / Math.max(1, ch.total)) * 100}%`;
        const over = q('Image_chapter_over');
        if (over) over.classList.toggle('hvu-hide', ch.cleared < ch.total);
        const ot = q('Text_chapter_over'); if (ot) ot.textContent = 'Đã qua';
        box.style.pointerEvents = 'auto';
        box.style.cursor = ch.unlocked ? 'pointer' : 'default';
        box.style.filter = ch.unlocked ? '' : 'grayscale(1) brightness(.7)';
        box.onclick = (ev) => { ev.stopPropagation(); if (ch.unlocked) { current = ch.no; draw(); } };
    }

    // Marker dùng herohead_<Icon> của tướng đội trưởng canonical trong đội hình APK (không dùng herohead_0 nền đen).
    const FALLBACK_HEAD_URL = '/classic-game/res/icon/HeroHead/herohead_125161.png';
    let markerHeadUrl = FALLBACK_HEAD_URL;
    try {
        const [collection, formation] = await Promise.all([
            GameApi.getOriginalHeroCollection(),
            GameApi.getOriginalHeroFormation(),
        ]);
        const ownedEntries = (collection.heroes || []).filter(entry => entry.owned && entry.source?.playable === true);
        const captainSlot = (formation?.slots || [])
            .filter(slot => slot.originalHeroInstanceId != null)
            .sort((a, b) => a.slotIndex - b.slotIndex)[0];
        let pickedSource = null;
        let pickedModelId = null;
        if (captainSlot) {
            const instanceId = Number(captainSlot.originalHeroInstanceId);
            const owner = ownedEntries.find(entry => (entry.instances || []).some(instance =>
                Number(instance.instanceId ?? instance.id) === instanceId));
            const instance = owner?.instances?.find(item =>
                Number(item.instanceId ?? item.id) === instanceId);
            if (owner && instance) {
                pickedSource = owner.source;
                pickedModelId = instance.selectedModelId || owner.source.modelId;
            }
        }
        if (!pickedSource && ownedEntries.length) {
            const firstWithHead = ownedEntries.find(e => e.source?.headAvailable !== false) || ownedEntries[0];
            pickedSource = firstWithHead.source;
            pickedModelId = firstWithHead.instances?.[0]?.selectedModelId || firstWithHead.source?.modelId;
        }
        if (pickedSource && pickedModelId && pickedSource.headAvailable !== false) {
            markerHeadUrl = heroHeadUrl({ ...pickedSource, modelId: pickedModelId });
        }
    } catch {
        // Giữ ảnh Angewomon mặc định; lỗi tải roster không được làm hỏng bản đồ chương.
    }

    // Đầu tướng đội trưởng đánh dấu chương hiện tại dùng <img> thật + onerror fallback (tránh vòng tròn đen).
    const marker = document.createElement('div');
    marker.className = 'hvu';
    marker.style.cssText = 'width:66px;height:66px;border-radius:50%;border:3px solid #ffe873;box-shadow:0 0 12px #ffcf3a;'
        + 'overflow:hidden;background:#1e293b;transition:left .4s,bottom .4s;animation:mpBob 1.2s ease-in-out infinite alternate;z-index:12;pointer-events:none';
    const markerImg = document.createElement('img');
    markerImg.src = markerHeadUrl;
    markerImg.alt = '';
    markerImg.style.cssText = 'width:100%;height:100%;object-fit:cover;display:block;pointer-events:none';
    markerImg.onerror = () => {
        if (markerImg.src !== FALLBACK_HEAD_URL && !markerImg.src.endsWith(FALLBACK_HEAD_URL)) {
            markerImg.src = FALLBACK_HEAD_URL;
        }
    };
    marker.appendChild(markerImg);
    const st = document.createElement('style');
    st.textContent = '@keyframes mpBob{from{translate:0 0}to{translate:0 -10px}}';
    marker.appendChild(st);
    const mapMove = ui.el('Panel_map_move');
    if (mapMove) mapMove.appendChild(marker);

    function draw() {
        const fly = ui.el(`Panel_fly_${current}`);
        if (fly) {
            marker.style.left = `${parseFloat(fly.style.left) - 24}px`;
            marker.style.bottom = `${parseFloat(fly.style.bottom) + 92}px`;
            if (sv) sv.scrollTo({ left: Math.max(0, parseFloat(fly.style.left) - 360), behavior: 'smooth' });
        }
        // danh sách ải của chương (TAB_Level theo ChapterId)
        const ch = chs.find(c => c.no === current);
        const list = ui.el('ListView_all');
        const tpl = ui.el('Panel_now');
        if (!list || !tpl || !ch) return;
        list.style.flexWrap = 'nowrap';
        list.style.overflowX = 'auto';
        list.style.overflowY = 'hidden';
        list.style.alignItems = 'center';
        list.style.gap = '6px';
        list.innerHTML = '';
        const drawLevels = (levels) => {
            if (ch.no !== current) return;
            list.innerHTML = '';
            levels.forEach(s => {
                const cell = tpl.cloneNode(true);
                cell.classList.remove('hvu-hide');
                const open = s.cleared || s.current;
                cell.style.cursor = open ? 'pointer' : 'default';
                cell.style.pointerEvents = 'auto';
                const q = (n) => cell.querySelector(`[data-n="${n}"]`);
                const light = q('Image_light'); if (light) light.classList.toggle('hvu-hide', !s.current);
                const normal = q('Image_nomel'); if (normal) normal.style.filter = open ? '' : 'grayscale(1) brightness(.6)';
                const flag = q('Image_131'); if (flag) flag.classList.toggle('hvu-hide', !s.current);
                const t = q('Text_name_show');
                if (t) { t.textContent = `${s.name}${s.bossShow ? ' BOSS' : ''}`; t.style.color = s.cleared ? '#9dff8a' : (s.current ? '#ffe873' : '#fff'); }
                cell.onclick = (ev) => { ev.stopPropagation(); openStage(s); };
                list.appendChild(cell);
                if (s.current) requestAnimationFrame(() => cell.scrollIntoView({ inline: 'center', block: 'nearest' }));
            });
        };
        if (levelCache.has(ch.no)) drawLevels(levelCache.get(ch.no));
        else GameApi.getChapterLevels(ch.no).then(ls => { levelCache.set(ch.no, ls); drawLevels(ls); })
            .catch(e => showToast(e.message || 'Không tải được danh sách ải', true));
    }

    async function openStage(s) {
        const d = await openHvbvScreen('UIMapDes');
        d.text('Text_base', `${s.name}${s.bossShow ? ' • BOSS' : ''}`);
        const lvNow = chState?.playerLevel || 1;
        const desc = d.el('Text_time');
        if (desc) {
            desc.style.whiteSpace = 'normal';
            desc.style.display = 'block';
            desc.style.fontSize = '22px';
            desc.style.alignItems = 'flex-start';
            desc.style.lineHeight = '1.4';
            const mons = (s.monsters || []).map(m => `${m.name} Lv${m.level}`).join(', ');
            desc.innerHTML = `${s.stageName} • Ải ${s.id}<br>Quái: ${mons || '—'}<br>Lực chiến quái: <b>${fmt(s.fightValue)}</b>`
                + ` • Cấp mở: <b style="color:${lvNow < s.openLevel ? '#ff8a7a' : '#9dff8a'}">${s.openLevel}</b>`
                + `<br>${s.cleared ? 'Đã qua' : (s.current ? 'Thưởng qua ải lần đầu:' : 'Chưa mở — cần qua ải trước')}`;
            if (!s.cleared && s.firstClearReward?.length) {
                const row = document.createElement('div');
                row.style.cssText = 'display:flex;gap:8px;flex-wrap:wrap;margin-top:8px';
                s.firstClearReward.forEach(it => {
                    const w = document.createElement('div');
                    w.style.cssText = 'position:relative;width:77px;height:77px';
                    w.appendChild(originalItemCell(it, 77));
                    row.appendChild(w);
                });
                desc.appendChild(row);
            }
        }
        d.text('Text_go', s.current ? 'Khiêu chiến' : 'Đóng');
        d.click('Button_go', () => {
            d.close();
            if (!s.current) return;
            ui.close();
            if (typeof opts.onFight === 'function') opts.onFight();
        });
        d.hide('Image_title');
    }

    draw();
    return ui;
}
