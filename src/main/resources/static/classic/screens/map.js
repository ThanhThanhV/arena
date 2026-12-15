// Classic — Bản đồ chương gốc (UIMap): 8 vùng chương trên bản đồ cuộn ngang, tiến độ từng chương,
// danh sách ải của chương (ô Panel_now gốc), chi tiết ải (UIMapDes) → khiêu chiến.

import { openHvbvScreen } from '../engine/csb-ui.js';
import { state } from '../core/state.js';
import { heroHeadUrl } from './heroes.js';

const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');

function chapters() {
    const map = new Map();
    (state.data?.stages || []).forEach(s => {
        if (!map.has(s.chapter)) map.set(s.chapter, []);
        map.get(s.chapter).push(s);
    });
    return [...map.entries()].sort((a, b) => a[0] - b[0]).map(([no, stages]) => ({
        no,
        stages,
        title: String(stages[0].title || '').split(' - ')[0] || `Chương ${no}`,
        cleared: stages.filter(s => s.cleared).length,
        unlocked: stages.some(s => s.unlocked),
    }));
}

/**
 * @param {{onFight:(stageNumber:number)=>void}} opts  gọi khi bấm Khiêu chiến một ải
 */
export async function openMap(opts = {}) {
    const ui = await openHvbvScreen('UIMap', { touchClose: false });
    const chs = chapters();
    const next = (state.data?.stages || []).find(s => s.unlocked && !s.cleared);
    let current = (next && next.chapter) || (chs.length ? chs[chs.length - 1].no : 1);
    ['PageView_2', 'Page_map', 'Panel_no', 'Image_2', 'Image_map_title', 'Panel_hero'].forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    ui.all('Button_back').forEach(b => ui.click(b, () => ui.close()));

    // cuộn ngang bản đồ
    const sv = ui.el('ScrollView_map');
    if (sv) { sv.style.overflowX = 'auto'; sv.style.overflowY = 'hidden'; sv.style.display = 'block'; }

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
        const pro = q('Text_maopro'); if (pro) pro.textContent = `${ch.cleared}/${ch.stages.length}`;
        const bar = q('LoadingBar_map');
        const fill = bar && bar.querySelector('.hvu-bar');
        if (fill) fill.style.width = `${(ch.cleared / Math.max(1, ch.stages.length)) * 100}%`;
        const over = q('Image_chapter_over');
        if (over) over.classList.toggle('hvu-hide', ch.cleared < ch.stages.length);
        const ot = q('Text_chapter_over'); if (ot) ot.textContent = 'Đã qua';
        box.style.pointerEvents = 'auto';
        box.style.cursor = ch.unlocked ? 'pointer' : 'default';
        box.style.filter = ch.unlocked ? '' : 'grayscale(1) brightness(.7)';
        box.onclick = (ev) => { ev.stopPropagation(); if (ch.unlocked) { current = ch.no; draw(); } };
    }

    // đầu tướng đội trưởng đánh dấu chương hiện tại
    const marker = document.createElement('div');
    marker.className = 'hvu';
    const lead = (state.data?.heroes || []).find(h => h.deployedInFormation);
    marker.style.cssText = `width:84px;height:84px;border-radius:50%;border:3px solid #ffe873;box-shadow:0 0 12px #ffcf3a;`
        + `background:#222 url('${lead ? heroHeadUrl(lead) : ''}') center/cover;transition:left .4s,bottom .4s;animation:mpBob 1.2s ease-in-out infinite alternate`;
    const st = document.createElement('style');
    st.textContent = '@keyframes mpBob{from{translate:0 0}to{translate:0 -10px}}';
    marker.appendChild(st);
    const mapMove = ui.el('Panel_map_move');
    if (mapMove) mapMove.appendChild(marker);

    function draw() {
        const fly = ui.el(`Panel_fly_${current}`);
        if (fly) {
            marker.style.left = `${parseFloat(fly.style.left) - 32}px`;
            marker.style.bottom = `${parseFloat(fly.style.bottom) + 20}px`;
            if (sv) sv.scrollTo({ left: Math.max(0, parseFloat(fly.style.left) - 360), behavior: 'smooth' });
        }
        // danh sách ải của chương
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
        ch.stages.forEach(s => {
            const cell = tpl.cloneNode(true);
            cell.classList.remove('hvu-hide');
            cell.style.cursor = s.unlocked ? 'pointer' : 'default';
            cell.style.pointerEvents = 'auto';
            const q = (n) => cell.querySelector(`[data-n="${n}"]`);
            const isNext = next && next.stageNumber === s.stageNumber;
            const light = q('Image_light'); if (light) light.classList.toggle('hvu-hide', !isNext);
            const normal = q('Image_nomel'); if (normal) normal.style.filter = s.unlocked ? '' : 'grayscale(1) brightness(.6)';
            const flag = q('Image_131'); if (flag) flag.classList.toggle('hvu-hide', !isNext);
            const t = q('Text_name_show');
            if (t) { t.textContent = `${s.stageCode}${s.bossStage ? ' BOSS' : ''}`; t.style.color = s.cleared ? '#9dff8a' : (isNext ? '#ffe873' : '#fff'); }
            cell.onclick = (ev) => { ev.stopPropagation(); if (s.unlocked) openStage(s); };
            list.appendChild(cell);
        });
    }

    async function openStage(s) {
        const d = await openHvbvScreen('UIMapDes');
        d.text('Text_base', `Ải ${s.stageCode}${s.bossStage ? ' • BOSS' : ''}`);
        const power = state.data?.totalTeamPower || 0;
        const desc = d.el('Text_time');
        if (desc) {
            desc.style.whiteSpace = 'normal';
            desc.style.display = 'block';
            desc.style.fontSize = '24px';
            desc.style.alignItems = 'flex-start';
            desc.style.lineHeight = '1.45';
            desc.innerHTML = `${s.title}<br>Số quái: ${s.enemyCount} • Lực chiến đề xuất: <b style="color:${power < s.recommendedPower ? '#ff8a7a' : '#9dff8a'}">${fmt(s.recommendedPower)}</b> (đội: ${fmt(power)})`
                + `<br>${s.cleared ? 'Đã qua — đánh lại không nhận thưởng lần đầu'
                    : `Thưởng lần đầu: ${fmt(s.firstClearGold)} vàng • ${fmt(s.firstClearGems)} kim cương${s.firstClearTickets ? ` • ${s.firstClearTickets} vé` : ''}`}`;
        }
        d.text('Text_go', 'Khiêu chiến');
        d.click('Button_go', () => { d.close(); ui.close(); if (typeof opts.onFight === 'function') opts.onFight(s.stageNumber); });
        d.hide('Image_title');
    }

    draw();
    return ui;
}
