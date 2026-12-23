package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalHeroSkillLevel;

import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Objects;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Nội tại dạng buff của từng tướng (TAB_Skill Type 3 có s_Script), số liệu đọc từ s_Describe của cấp đang mở.
 * Cách kích hoạt nằm ở {@link HeroPassiveEngine}; quy ước ghi ở docs/BE_ORIGINAL_AUDIT.md mục 3bc (Q35).
 */
public record HeroPassiveKit(Map<Integer, Passive> passives) {

    /** @param v các con số theo thứ tự khai báo ở {@link #parse}; 0 nếu cấp này chưa có phần đó. */
    public record Passive(int group, String name, List<Double> v) {
        public double at(int i) { return v.get(i); }
    }

    public Passive get(int group) { return passives.get(group); }

    /** Kỹ năng chủ động có ấn ký mà nội tại của chính tướng đó cần: Geass, Phá Minh Đạo Tàn Nguyệt; hoặc có hiệu ứng thứ hai; và đánh thường của DIO. */
    private static final java.util.Set<Long> ACTIVE_GROUPS = java.util.Set.of(425151L, 515091L, 435011L, 625040L);

    /** Nội tại đã được xử lý riêng ở đây thì bộ nhận diện theo từ khóa phải bỏ qua. */
    public static boolean handles(long group) { return parse((int) group, "") != null; }

    private static final String P = "(\\d+(?:[.,]\\d+)?)\\s*%";

    /** Trả về null nếu tướng không có nội tại nào thuộc nhóm này. */
    public static HeroPassiveKit of(List<OriginalHeroSkillLevel> skills) {
        Map<Integer, Passive> map = new java.util.TreeMap<>();
        skills.stream().filter(Objects::nonNull).filter(s -> s.type() == 3 || ACTIVE_GROUPS.contains(s.groupId())).forEach(s -> {
            List<Double> v = parse((int) s.groupId(),
                    s.description() == null ? "" : s.description().toLowerCase(Locale.ROOT));
            if (v != null && v.stream().anyMatch(x -> x > 0.0)) {
                map.put((int) s.groupId(), new Passive((int) s.groupId(), s.name(), v));
            }
        });
        return map.isEmpty() ? null : new HeroPassiveKit(Map.copyOf(map));
    }

    private static List<Double> parse(int group, String d) {
        return switch (group) {
            // Hestia/Maple: [miễn ST với địch chậm hơn, kháng khống với địch nhanh hơn]
            case 135094 -> List.of(pct(d, "tăng " + P + " miễn s\\.thương"), pct(d, "tăng " + P + " kháng khống"));
            // Tanjiro: [giảm trị liệu]
            case 225134 -> List.of(pct(d, "toàn bộ địch " + P));
            // Shana: [bạo kích khi HP >= 30%, công khi HP < 30%]
            case 225154 -> List.of(pct(d, "tăng " + P + " hiệu quả tỉ lệ bạo kích"), pct(d, "tăng " + P + " lực công"));
            // Rem: [bạo kích]
            case 245114 -> List.of(pct(d, "tăng " + P + " tỉ lệ bạo kích"));
            // Akuma: [HP hồi sinh, miễn ST]
            case 335083 -> List.of(pct(d, "bằng " + P + " hp tối đa"), pct(d, "tăng " + P + " miễn s\\.thương"));
            // Ishtar: [chính xác, bạo thương, công mỗi tầng]
            case 415124 -> List.of(pct(d, "chiến trường tăng " + P), pct(d, "tăng " + P + " bạo thương"),
                    pct(d, "cho toàn bộ " + P));
            // Tohka: [kháng khống, giảm khống chế bản thân]
            case 415142 -> List.of(pct(d, "bản thân " + P + " kháng khống"), pct(d, "giảm " + P + " khống chế"));
            // Tohka: [ST, bạo khi nhanh nhất | miễn VL, miễn MP, miễn ST, kháng khống, được trị liệu, chính xác, bạo thương, ST VL, hút HP]
            case 415144 -> List.of(pct(d, "kèm " + P + " sát thương"), pct(d, "và " + P + " bạo kích"),
                    pct(d, P + " miễn vật lý"), pct(d, P + " miễn ma pháp"), pct(d, P + " miễn giảm sát thương"),
                    pct(d, P + " kháng khống"), pct(d, P + " được trị liệu"), pct(d, P + " chính xác"),
                    pct(d, P + " bạo thương"), pct(d, P + " sát thương vật lý"), pct(d, P + " hút hp"));
            // Luffy: [giảm ST cố định theo % HP]
            case 415182 -> List.of(pct(d, "bằng " + P + " giới hạn hp"));
            // Luffy: [ST khi thành Vua Hải Tặc, ST khi không]
            case 415184 -> List.of(pct(d, "sát thương tăng " + P), pct(d, "bản thân " + P));
            // Gilgamesh: [bạo thương, công, công đồng đội Thần Minh]
            case 425024 -> List.of(pct(d, "bạo kích tăng " + P), pct(d, "tấn công tăng " + P), pct(d, "tăng " + P + " lực công cho mọi"));
            // Asuka: [điểm phòng ST khác thường]
            case 435174 -> List.of(num(d, "đồng đội (\\d+) điểm phòng"));
            // Orihime: [tỉ lệ trị liệu → ST ma pháp]
            case 445164 -> List.of(pct(d, "chuyển hóa " + P));
            // Iori: [thủ]
            case 515152 -> List.of(pct(d, "phòng thủ tăng thêm " + P));
            // Sasuke: [kháng khống, miễn ST]
            case 535164 -> List.of(pct(d, "tăng " + P + " kháng khống"), pct(d, P + " miễn sát thương"));
            // Kaneki: [miễn ST, hút HP] khi HP < 50%
            case 544013 -> List.of(pct(d, "miễn s\\.thương tăng " + P), pct(d, "hồi hp bằng " + P));
            // Homura: [giảm công toàn địch]
            case 545064 -> List.of(pct(d, "giảm " + P + " lực công"));
            // Inori: [thủ cho 2 đồng đội công cao nhất]
            case 545142 -> List.of(pct(d, "tăng " + P + " thủ"));
            // Bayonetta: [tốc độ mỗi tầng, né khi HP < 50%, giảm trị liệu]
            case 545184 -> List.of(pct(d, "mỗi tầng tăng " + P), pct(d, "tăng " + P + " né"), pct(d, "trị liệu " + P));
            // Yhwach: [miễn ST sau lần đầu dùng KN1]
            case 615032 -> List.of(pct(d, "miễn giảm " + P + " sát thương"));
            // Yhwach: [miễn ST Khắc Ấn, công hấp thu mỗi đồng đội, ST mỗi Thánh Biệt]
            case 615034 -> List.of(pct(d, "tăng " + P + " miễn sát thương"), pct(d, "hấp thu " + P), pct(d, "tăng " + P + " sát thương cho bản thân"));
            // DIO: đánh thường [1 = nhắm địch HP thấp nhất] (TAB_Skill 6250401 script $24, 96 tướng còn lại đều $2)
            case 625040 -> List.of(d.contains("hp thấp nhất") ? 1.0 : 0.0);
            // DIO: [hút HP toàn đội, khống chế mỗi tầng HIGH, tốc độ mỗi tầng HIGH, tỉ lệ nội thương, % công trộm, ngưỡng HP trảm sát, trần trảm sát]
            case 625044 -> List.of(pct(d, "tăng cho nó " + P + " hút hp"), pct(d, "mỗi tầng tăng " + P + " khống chế"),
                    pct(d, "khống chế và " + P + " tốc độ"), pct(d, "mục tiêu, " + P + " tỉ lệ"),
                    pct(d, "mục tiêu " + P + " công"), pct(d, "hp < " + P), pct(d, "vượt quá " + P + " giới hạn"));
            // Rimuru: [hồi HP, công, thủ, miễn ST khi Viện Quân đã ra trận, HP hồi sinh theo công, HP hồi sinh tối thiểu]
            case 635014 -> List.of(pct(d, "bằng " + P + " hp tối đa"), pct(d, "kèm " + P + " lực công"),
                    pct(d, P + " thủ"), pct(d, "kèm " + P + " miễn giảm"),
                    pct(d, "hồi phục hp bằng " + P + " lực công"), pct(d, "tối thiểu hồi phục " + P));
            // Kaguya: 1 = mỗi đầu lượt tự gỡ Choáng / Giam cầm
            case 645022 -> List.of(d.contains("xóa mọi hiệu quả") ? 1.0 : 0.0);
            // Mikasa: [công mỗi tầng ấn ký]
            case 115124 -> List.of(pct(d, "mỗi tầng tăng " + P));
            // Ayanami Rei: [tỉ lệ gắn ấn, công mỗi tầng, ST phải chịu khi đủ 3 tầng]
            case 145114 -> List.of(d.contains("tỷ lệ kèm") ? pct(d, "có " + P + " tỷ lệ kèm") : d.isEmpty() ? 0.0 : 1.0,
                    pct(d, "sẽ tăng " + P + " tấn công"), pct(d, "chịu s\\.thương tăng " + P));
            // Ichigo: [công sau mỗi lần thi triển kỹ năng]
            case 215124 -> List.of(pct(d, "tăng " + P + " lực công"));
            // Killua: [ST lên mục tiêu Choáng]
            case 224073 -> List.of(pct(d, "tăng " + P + " sát thương"));
            // Marisa: [ST lên mục tiêu dưới 50% HP]
            case 225144 -> List.of(pct(d, "tăng " + P + " hiệu quả sát thương"));
            // Kenshiro: [hút HP khi đánh Hỗ Trợ]
            case 315114 -> List.of(pct(d, "bằng " + P + " sát thương"));
            // Asuna / Kakashi: [ST lên mục tiêu Mất HP, 1 = đánh thường ưu tiên mục tiêu Mất HP]
            case 315144, 325154 -> List.of(pct(d, "hàng loạt tăng " + P), d.contains("ưu tiên tấn công") ? 1.0 : 0.0);
            // Tsunade: [HP hồi toàn đội theo ST bạo kích]
            case 345094 -> List.of(pct(d, "dựa vào " + P));
            // Valkyrie: [khiên theo công]
            case 435013 -> List.of(pct(d, "bằng " + P + " lực công"));
            // Beerus: [HP hồi khi hạ gục, công mỗi tầng]
            case 515084 -> List.of(pct(d, "hồi phục " + P + " hp"), pct(d, "mỗi tầng tăng " + P));
            // Levi: [cấm hồi sinh mục tiêu bị Đôi Cánh Tự Do hạ gục]
            case 115134 -> List.of(pct(d, "có " + P + " tỉ lệ không thể"));
            // Saitama: [ST, bạo khi nhanh nhất phe, tỉ lệ đánh lan, ST lan]
            case 115144 -> List.of(pct(d, "kèm thêm " + P + " sát thương"), pct(d, "và " + P + " tỉ lệ bạo kích"),
                    pct(d, "tấn công có " + P + " tỉ lệ"), pct(d, "gây " + P + " sát thương"));
            // Angemon: [ST khi địch > 70% HP, tỉ lệ Phá Giáp khi địch < 70% HP]
            case 125154 -> List.of(pct(d, "tăng " + P + " sát thương"), pct(d, "có " + P + " tỉ lệ"));
            // Akame: [bạo lên mục tiêu Mất HP, ST Chôn Vùi lên Hỗ Trợ, tỉ lệ Trầm Mặc]
            case 315104 -> List.of(pct(d, "mục tiêu tăng " + P), pct(d, "hỗ trợ " + P + " sát thương"), pct(d, "có " + P + " kèm"));
            // Valkyrie: KN1 [miễn ST cho bản thân] — ô hiệu ứng của chiêu đã dành cho Khiêu Khích
            case 435011 -> List.of(pct(d, "bản thân " + P + " miễn s"));
            // Kirito: [tỉ lệ Mất HP toàn đội, ST thêm mỗi lần Mất HP theo công]
            case 315174 -> List.of(pct(d, "mất hp tăng " + P), pct(d, "bằng " + P + " lực công"));
            // Hiei: [bạo, bạo thương] lên mục tiêu Mất HP
            case 325164 -> List.of(pct(d, "tăng " + P + " tỉ lệ bạo kích"), pct(d, P + " st bạo kích"));
            // Akuma: [tỉ lệ, % HP tối đa] Nội thương lên kẻ tấn công
            case 335084 -> List.of(pct(d, "tấn công, " + P + " tỉ lệ"), pct(d, "bằng " + P + " hp tối đa"));
            // Kurumi: [số mục tiêu lan, ST lan] của Zayin
            case 425094 -> List.of(num(d, "cho (\\d+) kẻ địch"), pct(d, "sát thương bằng " + P));
            // Lelouch: Geass [ST ma pháp phải chịu]
            case 425151 -> List.of(pct(d, "mục tiêu tăng " + P));
            // Lelouch: [trần ST mỗi lần theo HP, ST khi địch > 60% HP, ST Freyja theo công]
            case 425154 -> List.of(pct(d, "vượt quá " + P + " giới hạn"), pct(d, "nhận thêm " + P + " tăng"), pct(d, "bằng " + P + " công"));
            // Saber: [trần ST mỗi lần theo HP]
            case 435032 -> List.of(pct(d, "không quá " + P));
            // Belldandy: [HP hồi toàn đội khi tử vong lần đầu, theo công]
            case 445064 -> List.of(pct(d, "bằng " + P + " tấn công"));
            // Athena: [tỉ lệ Phá Giáp khi đánh thường, số lượt]
            case 445074 -> List.of(pct(d, "có " + P + " tỉ lệ"), num(d, "duy trì (\\d+) lượt"));
            // Madoka: [HP hồi khi đánh thường, theo công]
            case 445084 -> List.of(pct(d, "bằng " + P + " lực công"));
            // Hades: [ST khi địch thấp HP, ngưỡng HP, ST lên Tank]
            case 515074 -> List.of(pct(d, "tăng " + P + " s\\.thương cho"), pct(d, "hp thấp hơn " + P), pct(d, "tăng " + P + " s\\.thương đối với"));
            // Sesshomaru: KN1 [giảm ST vật lý của mục tiêu mang Ấn Ký Yêu Lực]
            case 515091 -> List.of(pct(d, "sát thương vật lý giảm " + P));
            // Sesshomaru: [HP hồi toàn đội khi địch mang ấn tử vong, tỉ lệ gắn ấn mỗi đòn]
            case 515094 -> List.of(pct(d, "bằng " + P + " lực công"), pct(d, "có " + P + " kèm"));
            // Ma Vương: [ST lên Hỗ Trợ / Pháp Sư]
            case 515124 -> List.of(pct(d, "thêm " + P + " s\\.thương"));
            // Iori: [ST khi HP > 40%, hút HP khi HP <= 40%, tỉ lệ Banned, hệ số Banned]
            case 515154 -> List.of(pct(d, "lần này tăng " + P), pct(d, "không, " + P + " sát thương"),
                    pct(d, "có " + P + " thêm"), pct(d, "gây thêm " + P + " sát thương"));
            // Sebastian: [tỉ lệ Trúng Độc]
            case 524033 -> List.of(pct(d, "có " + P + " kèm"));
            // Kaguya: [HP hồi toàn đội theo ST chủ động của phe, 1 = có Tử Vong Duyên Trì]
            case 645024 -> List.of(pct(d, P + " sát thương chủ động"), d.contains("tử vong duyên trì") ? 1.0 : 0.0);
            default -> null;
        };
    }

    private static double pct(String text, String regex) { return num(text, regex) / 100.0; }

    private static double num(String text, String regex) {
        Matcher m = Pattern.compile(regex).matcher(text);
        return m.find() ? Double.parseDouble(m.group(1).replace(',', '.')) : 0.0;
    }
}
