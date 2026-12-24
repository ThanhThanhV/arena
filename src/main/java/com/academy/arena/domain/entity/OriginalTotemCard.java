package com.academy.arena.domain.entity;

import jakarta.persistence.*;

/**
 * Cấp và bậc của một Thẻ Tarot khi không gắn trên tướng nào (bản gốc: Totem {configid, lv, grade, heroid} trong totem_pb).
 * Khi thẻ đang gắn, số liệu đúng nằm ở {@link OriginalHeroExpansionState}; dòng ở đây được ghi lại lúc thẻ rời tướng.
 */
@Entity
@Table(name = "original_totem_cards",
       uniqueConstraints = @UniqueConstraint(name = "uk_otc_player_totem", columnNames = {"player_id", "totem_id"}))
public class OriginalTotemCard {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Column(name = "totem_id", nullable = false)
    private int totemId;

    @Column(name = "card_level", nullable = false)
    private int level = 1;

    @Column(name = "card_grade", nullable = false)
    private int grade = 1;

    public OriginalTotemCard() {}

    public OriginalTotemCard(Long playerId, int totemId) {
        this.playerId = playerId;
        this.totemId = totemId;
    }

    public Long getId() { return id; }
    public Long getPlayerId() { return playerId; }
    public int getTotemId() { return totemId; }
    public int getLevel() { return level; }
    public void setLevel(int level) { this.level = level; }
    public int getGrade() { return grade; }
    public void setGrade(int grade) { this.grade = grade; }
}
