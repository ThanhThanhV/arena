// Classic — Hộp Rương Mốc Vượt Ải / Vượt Tháp gốc (UIChapterRewardBox.csb — TAB_StageClear Type 1 & Type 2)
import { itemCell, openHvbvScreen } from '../engine/csb-ui.js';
import { openItemDetailModal, showRewardPopup } from '../core/confirm.js';
import { fmtCompact, refreshState, showToast, withActionLock } from '../core/state.js';

const ITEM_ICON = '/classic-game/res/icon/Item/item_';
const HEAD_ICON = '/classic-game/res/icon/HeroHead/herohead_';
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');

function makeRewardCell(it) {
    const wrap = document.createElement('div');
    wrap.className = 'hvu-clickable';
    wrap.style.cssText = 'position:relative;width:94px;height:94px;flex:0 0 94px;cursor:pointer;pointer-events:auto';
    const iconId = Number(it.icon ?? it.itemId ?? 8001);
    const isHeroHead = iconId >= 100000 && iconId <= 999999;
    const iconUrl = isHeroHead ? `${HEAD_ICON}${iconId}.png` : `${ITEM_ICON}${iconId}.png`;
    const cell = itemCell({
        icon: iconUrl,
        quality: it.quality ?? 0,
        count: fmtCompact(it.count ?? 0),
        size: 92,
    });
    cell.style.left = '0px';
    cell.style.top = '0px';
    cell.style.pointerEvents = 'none';
    wrap.title = `${it.name || `Item #${it.itemId}`} ×${fmt(it.count ?? 0)} — Nhấp xem chi tiết`;
    wrap.onclick = (ev) => {
        ev.stopPropagation();
        openItemDetailModal({ ...it, icon: iconUrl });
    };
    wrap.appendChild(cell);
    return wrap;
}

/**
 * Mở hộp thưởng mốc chuẩn UIChapterRewardBox.csb.
 * @param {object} opts
 * @param {() => Promise<{progress: number, items: Array}>} opts.loadData
 * @param {() => Promise<{award?: Array}>} opts.claimNext
 * @param {() => void} [opts.onGoto]
 * @param {string} [opts.progressPrefix] - vd: 'Ải' hoặc 'Tầng'
 */
export async function openStageClearBox({ loadData, claimNext, onGoto, progressPrefix = 'Ải' }) {
    const ui = await openHvbvScreen('UIChapterRewardBox');
    ['Panel_goods', 'Panel_get_item'].forEach(n => ui.hide(n));
    ui.click('Panel_guide_close', () => ui.close());
    ui.click('Image_2', () => ui.close());

    const list = ui.el('ListView_chapter_reward');
    const tpl = ui.el('Panel_get_item');

    async function render() {
        const data = await loadData();
        if (!list || !tpl || !data) return;
        const progress = Number(data.progress || 0);
        const rows = [...(data.items || [])];
        // Chưa nhận (có thể nhận lên trước, tiếp theo là đang tiến hành), đã nhận xuống cuối
        rows.sort((a, b) => {
            const rank = (x) => (x.claimable ? 0 : !x.claimed ? 1 : 2);
            return rank(a) - rank(b) || (a.rewardIndex - b.rewardIndex);
        });

        list.innerHTML = '';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        list.style.gap = '10px';
        list.style.padding = '8px 0';

        if (!rows.length) {
            const empty = document.createElement('div');
            empty.style.cssText = 'padding:48px 16px;text-align:center;color:#5a3210;font:700 22px system-ui';
            empty.textContent = 'Chưa có mốc thưởng nào.';
            list.appendChild(empty);
            return;
        }

        rows.forEach((m) => {
            const row = tpl.cloneNode(true);
            row.classList.remove('hvu-hide');
            row.style.position = 'relative';
            row.style.left = '';
            row.style.bottom = '';
            row.style.flex = '0 0 154px';

            const q = (n) => row.querySelector(`[data-n="${n}"]`);
            const chTxt = q('Text_chapter');
            if (chTxt) {
                const shownProg = Math.min(progress, m.param);
                chTxt.textContent = `${m.description || `Vượt ${progressPrefix} ${m.param}`} (${shownProg}/${m.param})`;
                chTxt.style.width = '400px';
            }

            const rewList = q('ListView_reward');
            if (rewList) {
                rewList.innerHTML = '';
                rewList.style.display = 'flex';
                rewList.style.flexDirection = 'row';
                rewList.style.alignItems = 'center';
                rewList.style.gap = '10px';
                rewList.style.overflowX = 'auto';
                rewList.style.pointerEvents = 'auto';
                (m.reward || []).forEach(it => rewList.appendChild(makeRewardCell(it)));
            }

            const btnGet = q('Button_get');
            const btnGoto = q('Button_goto');
            const imgDone = q('Image_ready_reward');

            if (btnGet) {
                btnGet.classList.toggle('hvu-hide', !m.claimable);
                btnGet.style.pointerEvents = 'auto';
                const t = btnGet.querySelector('[data-n="Text_get"]');
                if (t) t.textContent = 'Nhận';
                btnGet.onclick = (ev) => {
                    ev.stopPropagation();
                    withActionLock(async () => {
                        try {
                            const r = await claimNext();
                            const summary = (r?.award || []).slice(0, 5).map(a => `${a.name} ×${fmt(a.count)}`).join(' • ');
                            showToast(`Nhận mốc thành công${summary ? ': ' + summary : '!'}`);
                            await refreshState();
                            await render();
                            await showRewardPopup(r, { title: 'NHẬN THƯỞNG MỐC', subtitle: m.description || `Vượt ${progressPrefix} ${m.param}`, fallbackItems: m.reward });
                        } catch (e) {
                            showToast(e.message || 'Không nhận được mốc thưởng', true);
                        }
                    });
                };
            }
            if (btnGoto) {
                btnGoto.classList.toggle('hvu-hide', m.claimed || m.claimable);
                btnGoto.style.pointerEvents = 'auto';
                const t = btnGoto.querySelector('[data-n="Text_goto"]');
                if (t) t.textContent = 'Đi đến';
                btnGoto.onclick = (ev) => {
                    ev.stopPropagation();
                    ui.close();
                    if (onGoto) onGoto();
                };
            }
            if (imgDone) {
                imgDone.classList.toggle('hvu-hide', !m.claimed);
                const t = imgDone.querySelector('[data-n="Text_17"]');
                if (t) t.textContent = 'Đã nhận';
            }

            list.appendChild(row);
        });
    }

    await render();
    return ui;
}
