// Classic — Mở khóa Viện Quân: 4 nhiệm vụ TAB_SupportTask (UIHelpTask) rồi màn "Viện Quân" (UISupportOpen, Sourceid 113)
import { itemCell, mountItem, openHvbvScreen } from '../engine/csb-ui.js';
import { createUiSpineOverlay } from '../engine/spine-stage.js';
import { GameApi } from '../core/api.js';
import { ICON, act, addDot, css, itemIcon, showAward } from '../core/mode-ui.js';
import { refreshState } from '../core/state.js';
import { goToSource } from './get-away.js';

/** Nút "Đến": TAB_SupportTask.Jump → màn trong game (1 Ra Trận, 2 Tháp Vô Tận, 7 Triệu Hồi Hệ). */
const JUMP = { 13: 'hook', 68: 'hook', 46: 'tower', 23: 'faction' };

/** Tấm hình của TAB_Source[113] bay về ô Viện Quân rồi mới mở ô (UISupportOpen.startLearn). */
async function openSupportOpen(target, onDone) {
    const ui = await openHvbvScreen('UISupportOpen', { touchClose: false });
    css(ui.text('Text_name', 'Viện Quân'), { whiteSpace: 'nowrap' });
    css(ui.text('Text_tip', 'Ra trận thêm 1 anh hùng'), { whiteSpace: 'nowrap' });
    ui.img('Image_support', `${ICON}UIOpenSystemBig/open_systembig_icon_30.png`);
    let leaving = false;
    ui.overlay.addEventListener('click', async () => {
        if (leaving) return;
        leaving = true;
        ui.hide('Text_tip');
        const panel = ui.el('Panel_support');
        const from = panel.getBoundingClientRect();
        const to = target?.isConnected ? target.getBoundingClientRect() : from;
        const k = panel.offsetWidth ? from.width / panel.offsetWidth : 1; // khung 720×1280 đang bị thu phóng
        const dx = (to.left + to.width / 2 - from.left - from.width / 2) / k;
        const dy = (to.top + to.height / 2 - from.top - from.height / 2) / k;
        await panel.animate([{ translate: '0 0', opacity: 1 }, { translate: `${dx}px ${dy}px`, opacity: 0 }], { duration: 300, fill: 'forwards' })
            .finished.catch(() => null);
        ui.close();
        onDone?.();
    });
    return ui;
}

/**
 * target: ô Viện Quân trên màn Bày Trận; onOpened: gọi khi đã mở khóa xong; onLeave: đóng màn Bày Trận trước khi "Đến" nơi khác;
 * onChanged(state): gọi sau mỗi lần nhận thưởng để màn Bày Trận vẽ lại chấm đỏ.
 */
export async function openHelpTask({ state, target = null, onOpened = null, onLeave = null, onChanged = null }) {
    let data = state;
    let fx = null;
    const ui = await openHvbvScreen('UIHelpTask', { onClose: () => fx?.dispose() });
    ui.hide('Panel_task');
    void standModel();
    const label = ui.el('Text_help_skill_name');
    css(label, { whiteSpace: 'nowrap', width: 'auto', left: '14px' });
    css(ui.text('Text_help_skill_des', 'Sau khi mở khóa, người chơi có thể cho anh hùng thứ 6 ra trận. Nếu anh hùng tử trận, thì anh hùng viện quân lượt sau sẽ ra trận.'),
        { left: '170px', width: '420px' }); // TAB_Describe[2384]

    const draw = () => {
        const { tasks } = data;
        const done = tasks.filter(t => t.claimed).length;
        ui.bar('LoadingBar_progress', Math.floor(done / tasks.length * 100));
        ui.text('Text_progress_num', `${done}/${tasks.length}`);
        const list = css(ui.el('ListView_task'), { display: 'flex', flexFlow: 'row wrap', alignContent: 'flex-start', overflowY: 'auto', overflowX: 'hidden' });
        list.replaceChildren(...tasks.map((t) => {
            const c = ui.clone('Panel_task');
            css(c.root, { position: 'relative', left: '0', bottom: '0', flex: '0 0 auto' });
            c.show(c.root);
            const text = css(c.text('Text_task_content', `${t.desc}(${t.progress}/${t.target})`), { whiteSpace: 'nowrap', width: 'auto', transformOrigin: 'left center' });
            requestAnimationFrame(() => { // g_setLabelScale: chữ dài hơn khung 280 thì thu nhỏ
                if (text.scrollWidth > 280) text.style.scale = String(280 / text.scrollWidth);
            });
            mountItem(c.el('Panel_item'), itemCell({ icon: itemIcon(t.rewardItemId), quality: 5, count: t.rewardCount, size: 110 }));
            c.show('Button_go', !t.claimed && !t.claimable);
            c.show('Button_get', t.claimable);
            c.show('Image_get_over', t.claimed);
            addDot(c.el('Button_get'), t.claimable);
            c.click('Button_go', () => { ui.close(); onLeave?.(); goToSource(JUMP[t.type]); });
            c.click('Button_get', () => act(async () => {
                const res = await GameApi.claimReliefTask(t.id);
                data = res.state;
                await refreshState();
                if (res.opened) {
                    ui.close();
                    await openSupportOpen(target, onOpened);
                } else {
                    draw();
                    onChanged?.(data);
                }
                showAward(res.award, 'Nhận thưởng');
            }, 'Không nhận được thưởng.'));
            return c.root;
        }));
    };
    draw();
    return ui;

    // Chiến Xa bóng đen và dáng người trên xe, cùng nhấp nhô: xuống 7 trong 0.6s rồi lên/xuống 14, mỗi chiều 1.2s
    async function standModel() {
        fx = createUiSpineOverlay(ui.el('Panel_action'), 2, 1, { band: [600, 500] });
        if (!fx) return;
        css(ui.el('Image_1'), { zIndex: 3 });
        css(ui.el('Panel_help_skill'), { zIndex: 4 });
        const alive = () => ui.overlay.isConnected && fx.stage.running;
        const [car, man] = await Promise.all([
            fx.play(160, 354.4, 703.7, { anim: 'black', loop: true, hold: true, scale: 0.6, z: 1 }),
            fx.stage.loadData('sanim_100000')
                .then(d => (alive() ? fx.stage.addEffect(d, 'holdon', 354.1, 774.4, { scale: 0.5, loop: true, hold: true, z: 2 }) : null)).catch(() => null),
        ]);
        const parts = [[car, 703.7], [man, 774.4]].filter(([a]) => a);
        const start = performance.now();
        const bob = () => {
            if (!alive()) return;
            const dy = bobOffset((performance.now() - start) / 1000);
            parts.forEach(([a, y]) => { a.y = y + dy; });
            requestAnimationFrame(bob);
        };
        bob();
    }
}

/** Độ lệch y khi nhấp nhô của Chiến Xa (UILine.lua:2684-2697, UIHelpTask.lua). */
export function bobOffset(t) {
    if (t < 0.6) return -7 * (t / 0.6);
    const k = ((t - 0.6) % 2.4) / 1.2;
    return k < 1 ? -7 + 14 * k : 7 - 14 * (k - 1);
}
