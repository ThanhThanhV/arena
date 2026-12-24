package com.academy.arena.service;

import com.academy.arena.domain.catalog.OriginalTempleCatalog;
import com.academy.arena.domain.catalog.OriginalTempleCatalog.RoleTitle;
import com.academy.arena.domain.entity.PlayerProfile;
import com.academy.arena.repository.OriginalChampionTournamentRepository;
import com.academy.arena.repository.OriginalTempleSeatRepository;
import org.springframework.stereotype.Service;

import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Tôn hiệu gốc (TAB_RoleTitle): 101..103 khi đang giữ thần vị Thánh Điện, 104..106 cho hạng 1..3 Giải Vô Địch gần nhất.
 * Đang đeo và còn điều kiện thì cả đội được cộng thuộc tính. Mã lưu ở hồ sơ là "T" + id.
 */
@Service
public class OriginalRoleTitleService {

    private static final String PREFIX = "T";
    private static final int CHAMPION_FIRST = 104;

    private final OriginalTempleCatalog catalog;
    private final OriginalTempleSeatRepository seatRepo;
    private final OriginalChampionTournamentRepository tournamentRepo;
    private final OriginalChampionEngine championEngine;

    public OriginalRoleTitleService(OriginalTempleCatalog catalog, OriginalTempleSeatRepository seatRepo,
                                    OriginalChampionTournamentRepository tournamentRepo,
                                    @org.springframework.context.annotation.Lazy OriginalChampionEngine championEngine) {
        this.catalog = catalog;
        this.seatRepo = seatRepo;
        this.tournamentRepo = tournamentRepo;
        this.championEngine = championEngine;
    }

    public static String codeOf(int titleId) { return PREFIX + titleId; }

    public List<RoleTitle> all() { return catalog.titles(); }

    public RoleTitle byCode(String code) {
        if (code == null || !code.matches("T\\d+")) return null;
        return catalog.title(Integer.parseInt(code.substring(1)));
    }

    public Set<Integer> ownedIds(Long playerId) {
        Set<Integer> out = new HashSet<>();
        seatRepo.findByHolderId(playerId).forEach(s -> out.add(catalog.seat(s.getPos()).titleId()));
        tournamentRepo.findFirstByFinishedTrueOrderByPlayDayDesc().ifPresent(t -> championEngine.readEntrants(t).stream()
                .filter(e -> playerId.equals(e.playerId()) && e.rank() >= 1 && e.rank() <= 3)
                .forEach(e -> out.add(CHAMPION_FIRST + e.rank() - 1)));
        return out;
    }

    /** Tôn hiệu gốc đang đeo và còn hiệu lực, null nếu không có. */
    public RoleTitle worn(PlayerProfile p) {
        RoleTitle t = byCode(p.getTitleCode());
        return t != null && ownedIds(p.getId()).contains(t.id()) ? t : null;
    }

    public Map<Integer, Long> attrMap(PlayerProfile p) {
        RoleTitle t = worn(p);
        if (t == null) return Map.of();
        Map<Integer, Long> out = new LinkedHashMap<>();
        t.attributes().forEach(a -> out.merge(a.id(), a.value(), Long::sum));
        return out;
    }
}
