// Classic — Danh mục kịch bản Hướng Dẫn Người Chơi cho toàn bộ chức năng chính (Phần 2).
// Mỗi mã chức năng chỉ hiển thị duy nhất 1 lần mỗi tài khoản (đồng bộ /api/guide),
// có thể tắt hoặc bấm "Xem lại từ đầu" trong Cài đặt (UISpaceSetUp).

import { registerFeatureGuide } from './guide.js';

export const FEATURE_GUIDE_DEFINITIONS = {
    city: {
        title: 'Chào Mừng Đến Học Viện Bá Vương',
        steps: [
            {
                title: 'Thanh Chức Năng Chính',
                target: '#clHud [data-n="Button_btn_func9"]',
                text: 'Thanh đáy là nơi chuyển nhanh giữa **Thành Chính**, **Anh Hùng**, **Túi** và **Ra Trận**. Nút **Ra Trận** giúp bạn treo máy nhận thưởng và vượt ải chính tuyến.',
            },
            {
                title: 'Khám Phá Công Trình Thành Chính',
                target: '#clCity [data-n="Button_call"]',
                text: 'Vuốt ngang màn hình Thành Chính để mở **Triệu Hồi**, **Đấu Trường**, **Lò Rèn**, **Cộng Hưởng**, **Tiếp Ứng** và nhiều công trình khác. Chạm nút mũi tên góc dưới-trái để mở menu phụ.',
            },
            {
                title: 'Hồ Sơ & Bật/Tắt Hướng Dẫn',
                target: '#clTitle [data-n="Image_head"]',
                text: 'Chạm vào **Ảnh Đại Diện** góc trên-trái để mở Hồ Sơ, liên kết tài khoản và vào **Cài đặt** nếu muốn bật/tắt hoặc xem lại toàn bộ hướng dẫn từ đầu.',
                nextLabel: 'Bắt đầu thôi!',
            },
        ],
    },

    battle_hook: {
        title: 'Ra Trận & Treo Máy AFK',
        steps: [
            {
                title: 'Nhận Thưởng Treo Máy & Chiến Đấu Nhanh',
                target: '#clHook [data-n="Button_fast"]',
                text: 'Đội hình của bạn tự động chiến đấu và tích lũy **Vàng, EXP, Trang bị** ngay cả khi ngoại tuyến. Chạm rương treo máy để thu hoạch và bấm **Chiến Đấu Nhanh** để nhận ngay thưởng nhiều giờ.',
            },
            {
                title: 'Khiêu Chiến Vượt Ải',
                target: '#clHook [data-n="Button_challenge"]',
                text: 'Bấm **Khiêu Chiến** để đánh Boss ải hiện tại. Qua ải mới sẽ tăng mạnh sản lượng treo máy, mở khóa thêm công trình và tích tiến độ nhận **Rương Chương**.',
            },
            {
                title: 'Xếp Đội Hình Ra Trận',
                target: '#clHook [data-n="Button_lineup"]',
                text: 'Trước khi gặp ải khó, bấm **Đội Hình** để sắp xếp vị trí đứng, chọn **Trận Pháp**, **Tiếp Ứng**, **Duel Disk** và **Thần Khí** hỗ trợ toàn đội.',
            },
        ],
    },

    line: {
        title: 'Bày Trận & Trợ Chiến',
        steps: [
            {
                title: 'Lưới 9 Ô Đội Hình',
                target: '[data-n="Panel_heros"]',
                text: 'Xếp tối đa **5 Anh Hùng** vào lưới 9 ô (có thể chạm hoặc kéo-thả để đổi chỗ). Hàng trước nên đặt tướng **Đỡ Đòn / Chiến Sĩ**, hàng sau đặt **Pháp Sư / Hỗ Trợ**.',
            },
            {
                title: 'Trận Pháp, Tiếp Ứng & Thần Khí',
                target: '[data-n="Button_formation"]',
                text: 'Dải phía trên cho phép chọn **Trận Pháp** đổi bố cục 9 ô, gắn **Tiếp Ứng** + **Duel Disk** và chọn **Thần Khí** tung kỹ năng sát thương thực trong trận.',
            },
            {
                title: 'Tự Xếp & Lưu Đội Hình',
                target: '[data-n="Button_challenge"]',
                text: 'Có thể bấm **Tự xếp** để chọn nhanh đội mạnh nhất theo lực chiến, sau đó bấm nút **Lưu / Ra trận** để áp dụng.',
            },
        ],
    },

    heroes: {
        title: 'Kho Anh Hùng',
        steps: [
            {
                title: 'Quản Lý & Lọc Theo Hệ',
                target: '#clHeroes [data-n="Button_type_6"]',
                text: 'Tại đây hiển thị toàn bộ Anh Hùng bạn sở hữu cùng bộ lọc theo 6 hệ (**Phong, Thủy, Hỏa, Thần, Ma, Hỗn Loạn**). Chạm vào thẻ tướng bất kỳ để bồi dưỡng sức mạnh.',
            },
            {
                title: 'Đồ Giám, Duel Disk & Thánh Đường',
                target: '#clHeroes [data-n="Button_item"]',
                text: 'Các thẻ phía trên cho phép chuyển nhanh sang **Thư Viện / Đồ Giám** (nhận Kim Cương mở khóa), **Duel Disk** (quái thú trợ chiến) và **Thánh Đường** (Thánh Văn tăng chỉ số theo hệ).',
            },
        ],
    },

    hero_detail: {
        title: 'Bồi Dưỡng Anh Hùng',
        steps: [
            {
                title: 'Lên Cấp & Đột Phá Kỹ Năng',
                text: 'Dùng **Vàng** và **EXP Anh Hùng** để lên cấp; khi đạt mốc sẽ cần **Đá Đột Phá** để nâng bậc và mở khóa đủ 4 kỹ năng chiến đấu.',
            },
            {
                title: 'Trang Bị, Thiên Phú, Bảo Khí & Thức Tỉnh',
                text: 'Chuyển các thẻ bên dưới để mặc **Trang Bị** (đủ bộ kích thêm thuộc tính), khảm **Thiên Phú / Ấn Ký**, gắn **Bảo Khí** và **Thức Tỉnh** tăng sao. Đạt **≥10★** sẽ mở thêm **Giải Phóng** và **Phụ Linh** trang bị Đỏ.',
            },
        ],
    },

    summon: {
        title: 'Triệu Hồi Anh Hùng',
        steps: [
            {
                title: '3 Cổng Triệu Hồi',
                target: '[data-n="Button_call_one"]',
                text: 'Chọn **Triệu Hồi Thường**, **Cao Cấp** hoặc **Hữu Nghị** để chiêu mộ Anh Hùng mới. Triệu hồi **×10** giúp tiết kiệm thời gian và đảm bảo tỉ lệ ra tướng phẩm chất cao.',
            },
            {
                title: 'Tích Điểm Đổi Rương 5★',
                target: '[data-n="Button_box"]',
                text: 'Mỗi lần Triệu Hồi Cao Cấp đều tích điểm vào thanh thưởng phía trên. Đủ điểm hãy chạm **Rương Điểm** để nhận ngay Anh Hùng 5★ miễn phí!',
            },
        ],
    },

    bag: {
        title: 'Túi Đồ & Hợp Thành',
        steps: [
            {
                title: 'Phân Loại Vật Phẩm',
                target: '#inventoryModal [data-n="ListView_wide"]',
                text: 'Túi Đồ chia rõ **Vật Phẩm**, **Trang Bị**, **Thiên Phú**, **Ấn Ký** và **Mảnh Tướng**. Chạm vào từng món để xem chi tiết, mở rương chọn hoặc ghép mảnh tướng.',
            },
            {
                title: 'Ghép Nhanh & Đúc Ấn Ký',
                text: 'Ở tab **Thiên Phú** có nút **Ghép Nhanh** tự gộp bộ 3 Thiên Phú cùng cấp lên bậc cao hơn; tab **Ấn Ký** cho phép **Đúc Ấn Ký** tăng mạnh hiệu ứng thực chiến.',
            },
        ],
    },

    arena: {
        title: 'Đấu Trường PvP',
        steps: [
            {
                title: 'Khiêu Chiến & Leo Hạng',
                target: '[data-n="ListView_rivals_show"]',
                text: 'Mỗi ngày có **3 lượt khiêu chiến miễn phí**. Bấm vào đối thủ để xem đội hình hoặc khiêu chiến giành điểm xếp hạng, **Kim Cương** và **Xu Đấu Trường**.',
            },
            {
                title: 'Đội Phòng Thủ & Bỏ Qua Trận',
                target: '[data-n="CheckBox_jump"]',
                text: 'Tick **Bỏ qua chiến đấu** để nhận kết quả ngay lập tức. Đừng quên cập nhật **Đội Phòng Thủ**, nhận thưởng ngày/mùa và đổi vật phẩm hiếm tại **Cửa Hàng Đấu Trường**.',
            },
        ],
    },

    tower: {
        title: 'Tháp Thí Luyện & Tháp Hệ',
        steps: [
            {
                title: '3 Chế Độ Leo Tháp',
                target: '[data-n="Panel_Tran"]',
                text: '**Tháp Thí Luyện** không tốn lượt khi thua, rơi nhiều **Đá Đột Phá** và mảnh 5★. **Tháp Hệ** chỉ cho phép dùng tướng đúng hệ, còn **Cung Hades** mở khóa khi đạt tầng 400.',
            },
            {
                title: 'Rương Mốc & Càn Quét Hằng Ngày',
                text: 'Vượt các mốc tầng tròn để mở **Rương Thưởng** và nhớ dùng lượt **Càn Quét** mỗi ngày để tích thêm tài nguyên nâng cấp.',
            },
        ],
    },

    guild: {
        title: 'Bang Hội',
        steps: [
            {
                title: 'Xây Dựng & Boss Bang Hội',
                text: 'Gia nhập hoặc tạo Bang Hội để tham gia **Xây Dựng Bang** nhận Xu Bang, đánh **Phó Bản / Boss Bang** cùng đồng đội và săn **Lì Xì Bang Hội** mỗi ngày.',
            },
            {
                title: 'Kỹ Năng Bang Hội',
                text: 'Dùng **Xu Bang** nâng **Kỹ Năng Bang Hội** theo 4 nghề (Chiến Sĩ, Pháp Sư, Đỡ Đòn, Hỗ Trợ) để tăng vĩnh viễn HP, Công, Bạo kích cho toàn đội hình.',
            },
        ],
    },

    magic: {
        title: 'Thần Khí Trợ Chiến',
        steps: [
            {
                title: 'Kích Hoạt & Ra Trận Thần Khí',
                text: 'Hoàn thành điều kiện để mở khóa 5 **Thần Khí** cổ đại. Chọn 1 Thần Khí **Ra Trận** — Thần Khí sẽ tự động tung kỹ năng sát thương thực bỏ qua phòng thủ ở các hiệp lẻ (3, 5, 7...).',
            },
            {
                title: 'Nâng Cấp, Tẩy Luyện & Thần Ấn',
                text: 'Nâng cấp, tăng **Kỹ Năng**, **Tẩy Luyện** và khắc **Thần Ấn** đều cộng hào quang chỉ số trực tiếp cho toàn bộ Anh Hùng trong đội.',
            },
        ],
    },

    support: {
        title: 'Tiếp Ứng & Tứ Đại Linh Thú',
        steps: [
            {
                title: 'Kết Duyên & Bồi Dưỡng Tiếp Ứng',
                target: '[data-n="Button_made_friends"]',
                text: 'Mở khóa Tiếp Ứng rồi chạm để **Hẹn Hò**, **Tặng Quà**, nâng **Kỹ Năng** và **Du Lịch**. Chỉ số Tiếp Ứng sẽ cộng hào quang thẳng cho toàn đội hình.',
            },
            {
                title: 'Linh Thú & Chọn Ra Trận',
                target: '[data-n="Button_equip"]',
                text: 'Nâng bậc **Tứ Đại Linh Thú** để kích mốc Duyên phận và kỹ năng **Linh Sủng**, sau đó chọn Tiếp Ứng xuất chiến ở màn **Bày Trận**.',
            },
        ],
    },

    adventure: {
        title: 'Mạo Hiểm, Phó Bản & Phái Cử',
        steps: [
            {
                title: '6 Phó Bản Tài Nguyên Hằng Ngày',
                target: '[data-n="ListView_40"]',
                text: 'Chọn từng **Phó Bản Ngày** (Vàng, EXP, Anh Hùng, Đột Phá, Trang Bị, Thiên Phú) để càn quét miễn phí mỗi ngày, hoặc khiêu chiến **Săn Boss Thứ Nguyên** lấy thưởng lớn.',
            },
            {
                title: 'Phái Cử Nhàn Rỗi',
                text: 'Chuyển sang thẻ **Phái Cử** để cử Anh Hùng đi làm nhiệm vụ tự động nhận **Kim Cương**, **Vé Triệu Hồi** và nguyên liệu nâng cấp.',
            },
        ],
    },

    forge: {
        title: 'Lò Rèn Trang Bị & Ấn Ký',
        steps: [
            {
                title: 'Hợp Thành Trang Bị Bậc Cao',
                target: '[data-n="Button_compose"]',
                text: 'Dùng **3 trang bị** cùng vị trí và phẩm chất để rèn lên bậc cao hơn (tới trang bị **Đỏ 1★–5★**). Đủ bộ 2/3/4 món cùng bậc sẽ kích thưởng bộ cực mạnh.',
            },
            {
                title: 'Hợp Thành Ấn Ký',
                text: 'Chuyển sang tab **Ấn Ký** để ghép các Ấn Ký cấp thấp lên phẩm chất cao hơn, tăng thêm hiệu ứng đặc biệt cho Anh Hùng chủ lực.',
            },
        ],
    },

    resonance: {
        title: 'Tháp Cộng Hưởng',
        steps: [
            {
                title: 'Chia Sẻ Cấp Độ Không Tốn Tài Nguyên',
                target: '[data-n="Button_level"]',
                text: 'Hệ thống tự chọn **6 Anh Hùng cấp cao nhất** làm mốc chuẩn (6 trụ). Chỉ cần đặt tướng mới vào ô Cộng Hưởng, tướng đó sẽ lập tức đạt đúng cấp mốc mà không tốn Vàng hay EXP!',
            },
            {
                title: 'Mở Rộng Ô Cộng Hưởng',
                text: 'Dùng **Tinh Thể Cộng Hưởng** hoặc **Kim Cương** để mở thêm ô chứa nhiều tướng dự bị, dễ dàng xoay bài cho **Tháp Hệ** và **Đấu Trường**.',
            },
        ],
    },

    treasure: {
        title: 'Tầm Bảo May Mắn',
        steps: [
            {
                title: 'Vòng Quay Thường & Cao Cấp',
                target: '[data-n="Button_ten"]',
                text: 'Dùng **Xu Tầm Bảo** quay Vòng Thường (quay ×15 chỉ tốn 12 xu) hoặc Vòng Cao Cấp săn tướng 5★, trang bị Đỏ và nguyên liệu hiếm.',
            },
            {
                title: 'Tích Điểm Mở Rương Mốc',
                text: 'Mỗi lượt quay đều cộng điểm vào thanh mốc phía trên để mở **5 Rương Thưởng** giá trị. Có thể bấm **Làm mới** để đổi bộ phần thưởng mới.',
            },
        ],
    },

    faction_summon: {
        title: 'Triệu Hồi Hệ & Chuyển Đổi',
        steps: [
            {
                title: 'Triệu Hồi Đúng Hệ Mong Muốn',
                target: '[data-n="Button_call"]',
                text: 'Dùng **Thẻ Hệ** để triệu hồi chính xác Anh Hùng thuộc hệ bạn đang xây dựng đội hình, đồng thời nhận thêm **Tinh Hoa Chuyển Đổi**.',
            },
            {
                title: 'Chuyển Đổi Tướng Cùng Hệ',
                text: 'Chuyển sang tab **Chuyển Đổi** để đổi 1 Anh Hùng 4★/5★ sang tướng khác cùng hệ; bạn có thể xem kết quả trước khi quyết định **Lưu** hoặc **Hủy**.',
            },
        ],
    },
};

let registered = false;

export function registerAllFeatureGuides() {
    if (registered) return;
    registered = true;
    for (const [key, cfg] of Object.entries(FEATURE_GUIDE_DEFINITIONS)) {
        registerFeatureGuide(key, cfg);
    }
}
