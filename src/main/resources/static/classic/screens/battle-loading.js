// Classic — màn chờ trước trận (UILoading.csb): che sân đấu cho tới khi tướng, trang bị và hiệu ứng nạp xong rồi mới mở một lượt.
import { mountHvbvScreen, preloadHvbvLayouts } from '../engine/csb-ui.js';
import { setLoadBurst } from '../engine/perf.js';

// TAB_Loading.s_Describe_cn
const TIPS = [
    'Anh Hùng 4 kỹ năng mạnh hơn Anh Hùng 3 kỹ năng',
    'Sau khi Anh Hùng cùng phe ra trận có thể kích hoạt tăng thuộc tính đặc biệt',
    'Anh Hùng 6 sao, 9 sao có thể làm vật liệu Thức Tỉnh',
    'Thần Minh, Anh Hùng của Ác Ma mạnh hơn so với phe khác',
    'Đừng quên nhận thưởng treo máy',
    'Gilgamesh là anh hùng trung tâm của hệ Toàn Thần, vô cùng hiếm',
    'Thức tỉnh Anh Hùng 6 sao cần Anh Hùng chỉ định làm vật liệu',
    'Triệu hồi cao cấp 10 lần chắc chắn ra Anh Hùng 5 sao',
    'Khoa Học khắc chế Ma Pháp, Ma Pháp khắc chế Chiến Đấu, Chiến Đấu khắc chế Khoa Học',
    'Phe Thần Minh và phe Ác Ma khắc chế lẫn nhau',
];
// TAB_LoadingPic.u_Picid = {1..5}. Mỗi lần mở game chỉ dùng một ảnh để điện thoại không phải tải cả 5.
const PIC = `/classic-game/res/images/UILoading/loding_bg_${1 + Math.floor(Math.random() * 5)}.png`;
const UNITS_PART = 40; // phần thanh dành cho lúc dựng đội hình, còn lại là hiệu ứng chiêu
const FADE_MS = 140;
const SAFETY_MS = 30000; // trận dựng lỗi giữa chừng thì vẫn trả lại màn cho người chơi

/** Nạp sẵn bố cục và ảnh nền lúc rảnh để màn chờ hiện ngay khi bấm đánh. */
export function preloadBattleLoading() {
    void preloadHvbvLayouts(['UILoading']);
    new Image().src = PIC;
}

/** Phủ màn chờ lên `root`. Luôn trả về bộ điều khiển, kể cả khi thiếu bố cục (lúc đó chỉ là nền đen). */
export async function openBattleLoading(root) {
    setLoadBurst(true);
    const cover = document.createElement('div');
    cover.className = 'cb-loading';
    cover.style.cssText = `position:absolute;inset:0;z-index:60;background:#07080f;transition:opacity ${FADE_MS}ms ease-out`;
    root.appendChild(cover);

    const holder = document.createElement('div');
    holder.style.cssText = 'position:absolute;inset:0;display:none'; // hiện sau khi đã thay ảnh nền, tránh tải ảnh mặc định của CSB
    cover.appendChild(holder);
    let ui = null;
    try {
        ui = await mountHvbvScreen('UILoading', holder);
        ui.img('Image_loading_Bg', PIC);
        ui.text('Text_loading', TIPS[Math.floor(Math.random() * TIPS.length)]);
        ui.text('Text_dec', '0%');
        ui.bar('LoadingBar_p', 0);
        holder.style.display = '';
        ui.place();
    } catch { /* thiếu bố cục trong gói: giữ nền đen */ }

    let stages = [];
    let effectsPhase = false;
    let shown = 0;
    let done = false;
    const paint = () => {
        let loaded = 0;
        let total = 0;
        stages.forEach((s) => { const p = s.loadProgress(); loaded += p.loaded; total += p.total; });
        const ratio = total ? loaded / total : 0;
        const pct = Math.floor(effectsPhase ? UNITS_PART + ratio * (100 - UNITS_PART) : ratio * UNITS_PART);
        if (pct <= shown) return; // số mẫu cần nạp còn tăng dần: không cho thanh chạy lùi
        shown = pct;
        ui?.bar('LoadingBar_p', shown);
        ui?.text('Text_dec', `${shown}%`);
    };
    const poll = setInterval(paint, 100);
    const close = async () => {
        if (done) return;
        done = true;
        setLoadBurst(false);
        clearInterval(poll);
        clearTimeout(safety);
        ui?.bar('LoadingBar_p', 100);
        ui?.text('Text_dec', '100%');
        cover.style.pointerEvents = 'none';
        cover.style.opacity = '0';
        await new Promise((r) => { setTimeout(r, FADE_MS); });
        ui?.remove();
        cover.remove();
    };
    const safety = setTimeout(close, SAFETY_MS);
    return {
        /** Đang dựng đội hình trên sân khấu này. */
        watchUnits(stage) { stages = [stage]; },
        /** Đội hình đã xong, chờ nốt hiệu ứng của mọi lớp. */
        watchEffects(list) { stages = list; effectsPhase = true; },
        close,
    };
}
