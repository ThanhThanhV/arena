// Chế độ nhận kết quả Triệu Hồi / Triệu Hồi Hệ (tính năng thêm theo yêu cầu chủ dự án, KHÔNG có trong bản gốc):
//  - HERO  "Kho Anh Hùng": tướng vào thẳng túi tướng (mặc định, như gốc).
//  - SHARD "Lưu Kho": tướng được tách thành đúng số mảnh đủ ghép lại tướng đó, cất vào Túi → Mảnh.
// BE: tham số ?storage=HERO|SHARD (OriginalSummonStorageService). Lựa chọn nhớ theo trình duyệt.
// Không import module khác (api.js dùng file này) — tránh vòng import.

const KEY = 'hvbv.summonStorageMode';

export function getSummonStorageMode() {
    try { return localStorage.getItem(KEY) === 'SHARD' ? 'SHARD' : 'HERO'; } catch { return 'HERO'; }
}

export function setSummonStorageMode(mode) {
    try { localStorage.setItem(KEY, mode === 'SHARD' ? 'SHARD' : 'HERO'); } catch { /* bỏ qua */ }
}

const LABEL = { HERO: 'Kho Anh Hùng', SHARD: 'Lưu Kho (mảnh)' };

/** Gắn nút chuyển chế độ vào `host` (toạ độ theo hệ cocos: left/bottom px). Trả về phần tử nút. */
export function mountSummonStorageToggle(host, { left = 12, bottom = 640, width = 196, toast = null } = {}) {
    if (!host) return null;
    host.querySelectorAll(':scope > .cl-summon-storage').forEach(el => el.remove());
    const btn = document.createElement('div');
    btn.className = 'hvu hv-click cl-summon-storage';
    btn.style.cssText = `position:absolute;left:${left}px;bottom:${bottom}px;width:${width}px;height:46px;z-index:30;`
        + 'display:flex;flex-direction:column;align-items:center;justify-content:center;cursor:pointer;'
        + 'border-radius:12px;border:2px solid #d4af5a;background:linear-gradient(#3a2a62,#1d1436);'
        + 'box-shadow:0 2px 6px rgba(0,0,0,.55);color:#fff;text-shadow:0 1px 2px #000;pointer-events:auto;line-height:1.1';
    const cap = document.createElement('div');
    cap.style.cssText = 'font-size:13px;color:#e9d9a8';
    cap.textContent = 'Nhận tướng vào:';
    const val = document.createElement('div');
    val.style.cssText = 'font-size:17px;font-weight:900';
    btn.append(cap, val);
    const paint = () => {
        const m = getSummonStorageMode();
        val.textContent = `⇄ ${LABEL[m]}`;
        val.style.color = m === 'SHARD' ? '#7dd3fc' : '#fde047';
    };
    btn.onclick = (ev) => {
        ev.stopPropagation();
        const next = getSummonStorageMode() === 'SHARD' ? 'HERO' : 'SHARD';
        setSummonStorageMode(next);
        paint();
        if (toast) toast(next === 'SHARD'
            ? 'Lưu Kho: tướng triệu hồi được tách thành mảnh tương ứng và cất vào Túi → Mảnh.'
            : 'Kho Anh Hùng: tướng triệu hồi vào thẳng túi Anh Hùng.');
    };
    paint();
    host.appendChild(btn);
    return btn;
}
