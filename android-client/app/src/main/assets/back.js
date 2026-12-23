// Nút Back của Android → đóng màn đang mở trên cùng của game. Chạy trong trang bằng evaluateJavascript.
// Trả về "handled" nếu đã đóng/lùi một màn, "root" nếu không còn gì để đóng (app sẽ hỏi thoát).
(function () {
    // Escape: đóng hướng dẫn và mọi popup cho phép đóng (engine/csb-ui.js, core/guide.js). Bắn thẳng vào window để
    // ô nhập liệu không nhận cùng phím này, tránh đóng hai màn một lúc.
    var esc = new KeyboardEvent('keydown', { key: 'Escape', cancelable: true });
    window.dispatchEvent(esc);
    if (esc.defaultPrevented) return 'handled';

    // Màn khóa chạm nền (touchClose: false): bấm hộ nút lùi/đóng gốc của chính màn đó.
    var top = null;
    var topZ = -1;
    document.querySelectorAll('.hvu-overlay').forEach(function (o) {
        var z = Number(o.style.zIndex) || 0;
        if (o.getClientRects().length && z >= topZ) { top = o; topZ = z; }
    });
    // Vài màn (Công Hội, Thần Khí…) tự gắn mũi tên vàng không đặt tên, nhận ra qua ảnh gốc common_60.png.
    var closers = ['[data-n="Button_back"]', '[style*="common_60.png"]', '[data-n="Button_close"]',
        '[data-n="Button_return"]', '[data-n="Button_quit"]'];
    for (var i = 0; top && i < closers.length; i++) {
        var list = top.querySelectorAll(closers[i]);
        for (var j = 0; j < list.length; j++) {
            var b = list[j];
            if (b.onclick && b.getClientRects().length && getComputedStyle(b).visibility !== 'hidden') {
                b.click();
                return 'handled';
            }
        }
    }

    // Đang ở tab khác (Anh Hùng, Túi, Ra Trận, Công Hội…): về Thành Chính. #clCityAct chỉ hiện khi đang ở Thành Chính.
    // Chỉ bấm khi nút thật sự lộ ra để chạm được; trong trận đấu nút bị che nên không bao giờ làm mất trận.
    var cityBar = document.getElementById('clCityAct');
    var home = document.querySelector('#clHud [data-n="Button_btn_func6"]');
    if (home && home.onclick && home.getClientRects().length && cityBar && !cityBar.getClientRects().length) {
        var r = home.getBoundingClientRect();
        var hit = document.elementFromPoint(r.left + r.width / 2, r.top + r.height / 2);
        if (hit && home.contains(hit)) {
            home.click();
            return 'handled';
        }
    }
    return 'root';
})();
