// Classic — F30: Chiến Xa / Thần Giáp Cơ gốc (TAB_SupportUpgrade 111 cấp + TAB_SupportReform 11 giai đoạn, Luật 100)
import { GameApi } from '../core/api.js';
import { openComicConfirmModal, openRuleModal } from '../core/confirm.js';
import { escapeHtml, refreshState, showToast, withActionLock } from '../core/state.js';

const ICON_ITEM = '/classic-game/res/icon/Item/item_';
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');

const VEHICLE_RULE_100_SECTIONS = [
    {
        heading: 'Quy tắc Chiến Xa (Luật 100)',
        lines: [
            '1. Chiến Xa có thể tiến hành cường hóa và cải tạo.',
            '2. Sau khi Chiến Xa cường hóa có thể tăng cấp vận chuyển và tăng buff thuộc tính cho toàn bộ anh hùng.',
            '3. Chiến Xa cường hóa đến cấp chỉ định có thể tiến hành cải tạo, sau khi cải tạo thành công sẽ thay đổi hình thức vận chuyển, tăng cấp thành Thần Giáp Cơ và mở khóa kỹ năng tương ứng.',
            '4. Khi Chiến Xa tiến hành cải tạo có khả năng thất bại, sau khi thất bại vật liệu sẽ không hoàn trả nhưng tăng tỷ lệ thành công cho lần cải tạo sau.',
        ],
    },
    {
        heading: 'Xem hiệu quả cải tạo (10 giai đoạn Thần Giáp Cơ)',
        lines: [
            'Cải tạo tổng cộng 10 giai đoạn, cơ thể ban đầu là M.E.K.A Cơ Giáp, cải tạo xong biến thành Thần Giáp Cơ, sau khi bắt đầu chiến đấu tăng tấn công toàn thể anh hùng phe ta trong chiến trường (duy trì 2 lượt, không thể thanh tẩy) và tăng tốc độ anh hùng viện quân.',
            '• Thiên Vương I/II/III: +0.5% / +1% / +1.5% Công toàn đội · +12% / 14% / 16% Tốc viện quân.',
            '• Hidaka I/II/III: +2% / +2.5% / +3% Công, +5% Chính xác · +18% / 20% / 22% Tốc viện quân.',
            '• Garuda I/II/III: +3.5% / +4% / +5% Công, +5% Chính xác, +3% Bạo kích · +24% / 26% / 28% Tốc viện quân.',
            '• Dạ Xoa Vương-Thần Giáp Cơ (Tối đa): +6% Công, +5% Chính xác, +3% Bạo kích, +3% Kháng bạo · +30% Tốc viện quân.',
        ],
    },
];

function ensureCss() {
    if (document.getElementById('hv-vehicle-css')) return;
    const st = document.createElement('style');
    st.id = 'hv-vehicle-css';
    st.textContent = `
        .hvv-overlay {
            position: fixed; inset: 0; z-index: 1450;
            padding: 16px; box-sizing: border-box;
            background: rgba(5, 8, 18, .72); display: flex; align-items: center; justify-content: center;
            font-family: 'HVBV-UTM', system-ui, -apple-system, sans-serif;
        }
        .hvv-panel {
            position: relative; width: min(calc(100vw - 32px), 520px); max-height: calc(100vh - 32px);
            box-sizing: border-box; overflow-y: auto;
            background: #f5ebd1 url('/assets/hvbv-pack/ui/tex/common_bg_common_bg_4.png') center/100% 100% no-repeat;
            border: 3px solid #2b1a0c; border-radius: 6px; padding: 20px 18px 18px;
            color: #4a2508; display: flex; flex-direction: column; gap: 10px;
            box-shadow: 0 14px 40px rgba(0,0,0,.78); text-shadow: none;
        }
        .hvv-head {
            display: flex; align-items: center; gap: 12px;
            background: rgba(251, 244, 225, .94); border: 2px solid #c9b17b; border-radius: 6px;
            padding: 8px 46px 8px 8px;
        }
        .hvv-badge {
            width: 72px; height: 72px; border-radius: 8px; border: 2px solid #92400e;
            background: #2d1b0e; display: grid; place-items: center; flex-shrink: 0; overflow: hidden;
        }
        .hvv-badge img { width: 64px; height: 64px; object-fit: contain; }
        .hvv-title { font-size: 21px; font-weight: 900; color: #7c2d12; line-height: 1.2; display: flex; align-items: center; gap: 8px; flex-wrap: wrap; }
        .hvv-sub { font-size: 14px; color: #5c3a1e; margin-top: 4px; line-height: 1.35; font-weight: 700; }
        .hvv-close {
            position: absolute; top: 12px; right: 12px; width: 38px; height: 38px;
            border: 2px solid #2b1a0c; border-radius: 8px;
            background: linear-gradient(180deg, #ef4444, #b91c1c);
            color: #fff; font-size: 20px; font-weight: 900; line-height: 1;
            display: grid; place-items: center; cursor: pointer;
            box-shadow: 0 2px 6px rgba(0,0,0,.45);
        }
        .hvv-sec { background: #fbf4e1; border: 2px solid #c9b17b; border-radius: 6px; padding: 10px 12px; }
        .hvv-sec-title { font-size: 15px; font-weight: 900; color: #9a3412; margin-bottom: 7px; border-bottom: 1px solid #e3d1a5; padding-bottom: 4px; }
        .hvv-chips { display: flex; flex-wrap: wrap; gap: 6px; }
        .hvv-chip {
            display: inline-flex; align-items: center; gap: 5px; padding: 4px 10px;
            border-radius: 6px; background: #efe0b9; border: 1.5px solid #b89452;
            font-size: 13.5px; font-weight: 800; color: #4a2508;
        }
        .hvv-costs { display: flex; flex-wrap: wrap; gap: 8px; margin-top: 6px; }
        .hvv-cost {
            display: inline-flex; align-items: center; gap: 6px; padding: 4px 10px;
            border-radius: 6px; background: #2d2520; border: 1.5px solid #6b5a4b;
            font-size: 13.5px; font-weight: 800; color: #fff;
        }
        .hvv-cost img { width: 22px; height: 22px; object-fit: contain; }
        .hvv-cost.ok { color: #86efac; border-color: #22c55e; }
        .hvv-cost.short { color: #fca5a5; border-color: #ef4444; }
        .hvv-actions { display: flex; flex-wrap: wrap; gap: 8px; margin-top: 8px; }
        .hvv-btn {
            flex: 1 1 130px; min-height: 50px; padding: 8px 14px; border: none;
            background: url('/assets/hvbv-pack/ui/tex/common_9.png') center/100% 100% no-repeat;
            color: #fff; font-size: 16px; font-weight: 900; cursor: pointer; text-align: center;
            text-shadow: -1.5px 0 #3a1904, 1.5px 0 #3a1904, 0 -1.5px #3a1904, 0 1.5px #3a1904;
        }
        .hvv-btn.blue, .hvv-btn.green { background-image: url('/assets/hvbv-pack/ui/tex/common_10.png'); }
        .hvv-btn:disabled { opacity: .48; cursor: not-allowed; filter: grayscale(.8); }
        .hvv-list { display: flex; flex-direction: column; gap: 6px; max-height: 240px; overflow-y: auto; }
        .hvv-row {
            display: flex; justify-content: space-between; align-items: center; gap: 8px;
            padding: 7px 10px; border-radius: 6px; background: #f2e4c2;
            border: 1.5px solid #cbb27c; font-size: 13px; line-height: 1.35; color: #4a2508;
        }
        .hvv-row.active { border-color: #d97706; background: #fde68a; }
    `;
    document.head.appendChild(st);
}

function fmtAttr(a) {
    const val = a.percent
        ? `+${(Number(a.value || 0) / 100).toFixed(1).replace(/\.0$/, '')}%`
        : `+${fmt(a.value)}`;
    return `<span class="hvv-chip">${escapeHtml(a.label)}: <b style="color:#15803d">${val}</b></span>`;
}

function fmtCosts(costs) {
    if (!costs || !costs.length) return '<span style="color:#15803d;font-size:13.5px;font-weight:800">Đã đạt mức tối đa</span>';
    return costs.map((c) => {
        const ok = Number(c.owned || 0) >= Number(c.need || 0);
        return `<span class="hvv-cost ${ok ? 'ok' : 'short'}"><img src="${ICON_ITEM}${c.icon || c.itemId}.png" alt="">${escapeHtml(c.name)}: ${fmt(c.owned)}/${fmt(c.need)}</span>`;
    }).join('');
}

export async function openSupportVehicleModal(onChanged = null) {
    ensureCss();
    const host = document.body;
    const overlay = document.createElement('div');
    overlay.className = 'hvv-overlay';
    overlay.dataset.screen = 'UIMyHeroHelpUp';
    host.appendChild(overlay);

    const onKey = (ev) => {
        if (ev.key === 'Escape') close();
    };
    const close = () => {
        window.removeEventListener('keydown', onKey);
        overlay.remove();
    };
    window.addEventListener('keydown', onKey);
    overlay.addEventListener('click', (ev) => {
        if (ev.target === overlay) close();
    });

    let data = await GameApi.getOriginalSupportVehicle();

    const render = () => {
        const probPct = Math.min(100, Math.round(Number(data.effectiveReformProbBps || 0) / 100));
        const luckPct = Math.round(Number(data.reformLuckBps || 0) / 100);
        const lowLevel = Number(data.playerLevel) < Number(data.strengthenNeedLevel); // TAB_Describe[3927]
        const isMaxReform = Number(data.reformLevel || 0) >= Number(data.maxReformLevel || 10);
        const isMaxStreng = Number(data.strengLevel || 0) >= Number(data.maxStrengLevel || 110);

        overlay.innerHTML = `
            <div class="hvv-panel">
                <button type="button" class="hvv-close" data-act="close" title="Đóng">✕</button>
                <div class="hvv-head">
                    <div class="hvv-badge"><img src="/assets/hvbv-pack/ui/tex/icon_support_support_big_pet_4.png" alt=""></div>
                    <div style="flex:1;min-width:0">
                        <div class="hvv-title">
                            <span>${escapeHtml(data.currentName || 'M.E.K.A')}</span>
                            <span style="font-size:12.5px;padding:2px 8px;border-radius:999px;background:#efe0b9;border:1.5px solid #b89452;color:#7c2d12;font-weight:800">Cường hóa Lv.${data.strengLevel}/${data.maxStrengLevel} · Bậc ${data.reformLevel}/${data.maxReformLevel}</span>
                            <button type="button" data-act="rule" title="Quy tắc Chiến Xa (Luật 100)" style="margin-left:auto;width:30px;height:30px;border-radius:50%;border:2px solid #9a3412;background:#fde68a;color:#7c2d12;font-weight:900;font-size:16px;cursor:pointer;line-height:1">?</button>
                        </div>
                        <div class="hvv-sub">${escapeHtml(data.currentEffectDesc || '')}</div>
                    </div>
                </div>

                <div class="hvv-sec">
                    <div class="hvv-sec-title">Thuộc tính cộng dồn toàn đội</div>
                    <div class="hvv-chips">${(data.totalAttributes || []).length ? data.totalAttributes.map(fmtAttr).join('') : '<span style="color:#6b4f35;font-size:13.5px;font-weight:700">Chưa cường hóa Chiến Xa</span>'}</div>
                </div>

                <div class="hvv-sec">
                    <div class="hvv-sec-title">Cường Hóa Chiến Xa · Lv.${data.strengLevel}/${data.maxStrengLevel}</div>
                    ${(data.nextUpgradeDelta || []).length ? `<div style="font-size:13px;color:#15803d;font-weight:800;margin-bottom:4px">Cấp kế cộng thêm: ${data.nextUpgradeDelta.map(a => `${escapeHtml(a.label)} +${fmt(a.value)}`).join(' · ')}</div>` : ''}
                    <div class="hvv-costs">${fmtCosts(data.upgradeCosts)}</div>
                    ${lowLevel ? `<div style="font-size:14px;font-weight:800;color:#b91c1c;margin-top:6px">Cấp ${data.strengthenNeedLevel} có thể cường hóa</div>` : ''}
                    <div class="hvv-actions">
                        <button type="button" class="hvv-btn" data-act="up1" ${(!isMaxStreng && data.canStrengthen) ? '' : 'disabled'}>Cường Hóa +1</button>
                        <button type="button" class="hvv-btn blue" data-act="up5" ${(!isMaxStreng && data.canStrengthen) ? '' : 'disabled'}>Cường Hóa +5</button>
                    </div>
                </div>

                <div class="hvv-sec">
                    <div class="hvv-sec-title">Cải Tạo Thần Giáp Cơ · ${isMaxReform ? 'Tối đa' : `${escapeHtml(data.currentName)} → ${escapeHtml(data.nextName)}`}</div>
                    ${isMaxReform
                        ? '<div style="color:#15803d;font-size:13.5px;font-weight:800">Chiến Xa đã đạt giai đoạn tối đa: Dạ Xoa Vương-Thần Giáp Cơ!</div>'
                        : `
                            <div style="font-size:13.5px;color:${data.strengLevel >= data.reformNeedStrengLv ? '#15803d' : '#b91c1c'};font-weight:800">
                                Yêu cầu cường hóa Lv.${data.reformNeedStrengLv} (hiện Lv.${data.strengLevel}) · Tỷ lệ thành công: <span style="color:#9a3412">${probPct}%</span>${luckPct > 0 ? ` (gồm +${luckPct}% may mắn tích lũy)` : ''}
                            </div>
                            <div class="hvv-costs">${fmtCosts(data.reformCosts)}</div>
                            <div class="hvv-actions">
                                <button type="button" class="hvv-btn green" data-act="reform" ${data.canReform ? '' : 'disabled'}>Cải Tạo (${probPct}%)</button>
                            </div>
                        `
                    }
                </div>

                <div class="hvv-sec">
                    <div class="hvv-sec-title">10 Giai Đoạn Cải Tạo Thần Giáp Cơ</div>
                    <div class="hvv-list">
                        ${(data.stages || []).map((s) => `
                            <div class="hvv-row ${s.current ? 'active' : ''}">
                                <div>
                                    <div style="font-weight:900;color:${s.unlocked ? '#7c2d12' : '#5c4630'}">Bậc ${s.lv}: ${escapeHtml(s.name)} ${s.needStrengLv > 0 ? `<span style="color:#9a3412;font-weight:700">(Mở bậc kế: Lv.${s.needStrengLv})</span>` : ''}</div>
                                    <div style="color:#5c3a1e;font-size:12.5px;margin-top:2px;font-weight:600">${escapeHtml(s.effectDesc)}</div>
                                </div>
                                <span style="color:${s.current ? '#b45309' : (s.unlocked ? '#15803d' : '#7a6550')};font-weight:900;flex-shrink:0">${s.current ? 'Đang dùng' : (s.unlocked ? 'Đã mở' : 'Khóa')}</span>
                            </div>
                        `).join('')}
                    </div>
                </div>
            </div>
        `;

        const run = (fn) => withActionLock(async () => {
            try {
                const res = await fn();
                data = res.overview || await GameApi.getOriginalSupportVehicle();
                showToast(res.message || 'Thành công!', res.success === false);
                render();
                await refreshState();
                if (onChanged) await onChanged(data);
            } catch (err) {
                showToast(err.message || 'Không thực hiện được', true);
            }
        });

        overlay.querySelector('[data-act="close"]')?.addEventListener('click', close);
        overlay.querySelector('[data-act="rule"]')?.addEventListener('click', () => openRuleModal({
            title: 'Quy tắc Chiến Xa',
            sections: VEHICLE_RULE_100_SECTIONS,
            zIndex: 1480,
        }));
        overlay.querySelector('[data-act="up1"]')?.addEventListener('click', () => run(() => GameApi.strengthenOriginalSupportVehicle(1)));
        overlay.querySelector('[data-act="up5"]')?.addEventListener('click', () => run(() => GameApi.strengthenOriginalSupportVehicle(5)));
        overlay.querySelector('[data-act="reform"]')?.addEventListener('click', async () => {
            if (probPct < 100) {
                const ok = await openComicConfirmModal({
                    ribbonPrefix: 'Cải Tạo',
                    ribbonAccent: 'Chiến Xa',
                    title: `Cải tạo lên ${data.nextName}`,
                    desc: `Tỷ lệ thành công hiện tại: ${probPct}%.\nTheo Luật 100 #4, nếu thất bại vật liệu sẽ không hoàn trả nhưng tỷ lệ lần kế sẽ tăng thêm!`,
                    confirmLabel: 'Cải tạo',
                    cancelLabel: 'Hủy',
                    zIndex: 1480,
                });
                if (!ok) return;
            }
            await run(() => GameApi.reformOriginalSupportVehicle());
        });
    };

    render();
    return { close };
}
