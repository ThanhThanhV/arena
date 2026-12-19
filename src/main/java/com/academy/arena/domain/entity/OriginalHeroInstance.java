package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.Table;
import jakarta.persistence.Version;

/**
 * A player-owned instance of a hero from the original APK roster.
 * Kept separate from HeroInstance so prototype template codes and progression
 * can never leak into the canonical game.
 */
@Entity
@Table(name = "original_hero_instances", indexes = @Index(name = "idx_original_hero_instances_player", columnList = "player_id"))
public class OriginalHeroInstance {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Version
    @Column(nullable = false, columnDefinition = "bigint default 0")
    private Long version;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Column(name = "original_hero_id", nullable = false)
    private Long originalHeroId;

    @Column(name = "hero_level", nullable = false)
    private int level;

    @Column(name = "breakthrough_level", nullable = false)
    private int breakthrough;

    @Column(name = "star_level", nullable = false)
    private int stars;

    @Column(nullable = false)
    private int shards;

    @Column(name = "selected_model_id", length = 40)
    private String selectedModelId;

    /** Bitmask 0..15 đại diện 4 Hồn Hỏa (bit 0..3) đã thắp sáng ở cảnh giới Giải Phóng hiện tại (13★/14★). */
    @Column(name = "liberation_fire_mask", nullable = false, columnDefinition = "int default 0")
    private int liberationFireMask;

    /** MSG_HERO_LOCK (UIMyHero.Button_lock): tướng khóa không được chọn làm phôi Thức Tỉnh. */
    @Column(name = "hero_locked", nullable = false, columnDefinition = "bit default 0")
    private boolean locked;

    /** A13 — Phụ Linh / Đúc Hồn (UIEquipSoul): 4 vị trí trang bị [-1..5], -1 = chưa mở, 0 = đã mở cấp 0, 1..5 = cấp Phụ Linh. */
    @Column(name = "soul_holes_json", length = 64)
    private String soulHolesJson;

    /** F12 — Tư Thế Giải Phóng đã chọn ở 18★+ Linh Nguyệt / 23★ Thánh Nhật (HERO_STAR_SHAPE: 30111..30422). */
    @Column(name = "selected_liberation_shape_id")
    private Integer selectedLiberationShapeId;

    public OriginalHeroInstance() {
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public Long getOriginalHeroId() { return originalHeroId; }
    public void setOriginalHeroId(Long originalHeroId) { this.originalHeroId = originalHeroId; }
    public int getLevel() { return level; }
    public void setLevel(int level) { this.level = level; }
    public int getBreakthrough() { return breakthrough; }
    public void setBreakthrough(int breakthrough) { this.breakthrough = breakthrough; }
    public int getStars() { return stars; }
    public void setStars(int stars) { this.stars = stars; }
    public int getShards() { return shards; }
    public void setShards(int shards) { this.shards = shards; }
    public String getSelectedModelId() { return selectedModelId; }
    public void setSelectedModelId(String selectedModelId) { this.selectedModelId = selectedModelId; }
    public int getLiberationFireMask() { return liberationFireMask; }
    public void setLiberationFireMask(int liberationFireMask) { this.liberationFireMask = liberationFireMask; }
    public boolean isLocked() { return locked; }
    public void setLocked(boolean locked) { this.locked = locked; }
    public String getSoulHolesJson() { return soulHolesJson; }
    public void setSoulHolesJson(String soulHolesJson) { this.soulHolesJson = soulHolesJson; }
    public Integer getSelectedLiberationShapeId() { return selectedLiberationShapeId; }
    public void setSelectedLiberationShapeId(Integer selectedLiberationShapeId) { this.selectedLiberationShapeId = selectedLiberationShapeId; }

    /** Trả về mảng 4 cấp Phụ Linh [-1..5] tương ứng 4 ô trang bị (mặc định [-1,-1,-1,-1]). */
    public int[] parseSoulHoles() {
        int[] out = new int[]{-1, -1, -1, -1};
        if (soulHolesJson == null || soulHolesJson.isBlank()) {
            return out;
        }
        String cleaned = soulHolesJson.replace("[", "").replace("]", "").trim();
        if (cleaned.isEmpty()) return out;
        String[] parts = cleaned.split(",");
        for (int i = 0; i < Math.min(4, parts.length); i++) {
            try {
                int v = Integer.parseInt(parts[i].trim());
                out[i] = Math.max(-1, Math.min(5, v));
            } catch (NumberFormatException ignored) { }
        }
        return out;
    }

    /** Lưu mảng 4 cấp Phụ Linh [-1..5] về chuỗi JSON gọn. */
    public void writeSoulHoles(int[] holes) {
        int[] safe = new int[]{-1, -1, -1, -1};
        if (holes != null) {
            for (int i = 0; i < Math.min(4, holes.length); i++) {
                safe[i] = Math.max(-1, Math.min(5, holes[i]));
            }
        }
        this.soulHolesJson = "[" + safe[0] + "," + safe[1] + "," + safe[2] + "," + safe[3] + "]";
    }
}
