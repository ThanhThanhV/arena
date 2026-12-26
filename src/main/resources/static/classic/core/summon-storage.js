// Chế độ nhận kết quả Triệu Hồi / Triệu Hồi Hệ (tính năng thêm theo yêu cầu chủ dự án, KHÔNG có trong bản gốc):
//  - HERO  (bỏ tích): tướng vào thẳng túi Anh Hùng (mặc định, như gốc).
//  - SHARD (đã tích "Lưu kho"): tướng được tách thành đúng số mảnh đủ ghép lại tướng đó, cất vào Túi → Mảnh.
// BE: tham số ?storage=HERO|SHARD (OriginalSummonStorageService). Lựa chọn nhớ theo trình duyệt.
// Không import module khác (api.js dùng file này) — tránh vòng import.

const KEY = 'hvbv.summonStorageMode';

export function getSummonStorageMode() {
    try { return localStorage.getItem(KEY) === 'SHARD' ? 'SHARD' : 'HERO'; } catch { return 'HERO'; }
}

export function setSummonStorageMode(mode) {
    try { localStorage.setItem(KEY, mode === 'SHARD' ? 'SHARD' : 'HERO'); } catch { /* bỏ qua */ }
}

/** Gắn checkbox "Lưu kho" giống "Bỏ qua hoạt ảnh" vào `host` (toạ độ theo hệ cocos: left/bottom px). */
export function mountSummonStorageToggle(host, { left = 7, bottom = 618, toast = null } = {}) {
    if (!host) return null;
    host.querySelectorAll(':scope > .cl-summon-storage').forEach(el => el.remove());

    const wrap = document.createElement('div');
    wrap.className = 'hvu hv-click cl-summon-storage';
    wrap.setAttribute('role', 'checkbox');
    wrap.style.cssText = `position:absolute;left:${left}px;bottom:${bottom}px;height:50px;z-index:30;`
        + 'display:flex;align-items:center;gap:6px;cursor:pointer;pointer-events:auto';

    const box = document.createElement('div');
    box.style.cssText = "position:relative;width:50px;height:50px;flex:0 0 50px;"
        + "background:url('/assets/hvbv-pack/ui/tex/common_43.png') center/100% 100% no-repeat;pointer-events:none";

    const mark = document.createElement('div');
    mark.style.cssText = 'position:absolute;inset:4px;border-radius:8px;display:flex;align-items:center;justify-content:center;'
        + 'font-size:26px;font-weight:900;color:#fde047;text-shadow:0 2px 5px rgba(0,0,0,.95);'
        + 'pointer-events:none;transition:opacity .15s ease,transform .15s ease';
    mark.textContent = '✓';
    box.appendChild(mark);

    const lbl = document.createElement('span');
    lbl.style.cssText = "font:700 16px/1.2 'HVBV-UTM',system-ui,sans-serif;color:#fff;white-space:nowrap;pointer-events:none;"
        + 'text-shadow:-2px 0 #000,2px 0 #000,0 -2px #000,0 2px #000,-1.5px -1.5px 0 #000,1.5px 1.5px 0 #000';
    lbl.textContent = 'Lưu kho';

    wrap.append(box, lbl);

    const paint = () => {
        const checked = getSummonStorageMode() === 'SHARD';
        wrap.setAttribute('aria-checked', checked ? 'true' : 'false');
        mark.style.opacity = checked ? '1' : '0';
        mark.style.transform = checked ? 'scale(1)' : 'scale(.5)';
    };

    wrap.onclick = (ev) => {
        ev.stopPropagation();
        const next = getSummonStorageMode() === 'SHARD' ? 'HERO' : 'SHARD';
        setSummonStorageMode(next);
        paint();
        if (toast) toast(next === 'SHARD'
            ? 'Đã bật Lưu kho: tướng triệu hồi được tách thành mảnh và cất vào Túi → Mảnh.'
            : 'Đã tắt Lưu kho: tướng triệu hồi vào thẳng túi Anh Hùng.');
    };

    paint();
    host.appendChild(wrap);
    return wrap;
}
