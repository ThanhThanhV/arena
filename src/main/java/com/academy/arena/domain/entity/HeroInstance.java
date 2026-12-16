package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.Version;

@Entity
@Table(name = "hero_instances")
public class HeroInstance {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Version
    @Column(nullable = false, columnDefinition = "bigint default 0")
    private Long version;

    @Column(nullable = false)
    private Long playerId;

    /** Canonical APK identity. Nullable only during the staged migration away from prototype saves. */
    @Column(name = "original_hero_id")
    private Long originalHeroId;

    /** @deprecated Prototype identity; retained temporarily so existing services remain deployable during cutover. */
    @Deprecated
    @Column(nullable = false, length = 50)
    private String templateCode;

    @Column(nullable = false)
    private int level;

    @Column(nullable = false)
    private int tier;

    @Column(nullable = false)
    private int stars;

    @Column(nullable = false)
    private int shards;

    /** Skin đang mặc (null = mặc định). Xem SkinService. */
    @Column(length = 40)
    private String skinCode;

    public HeroInstance() {
    }

    public String getSkinCode() {
        return skinCode;
    }

    public void setSkinCode(String skinCode) {
        this.skinCode = skinCode;
    }

    public Long getId() {
        return id;
    }

    public void setId(Long id) {
        this.id = id;
    }

    public Long getPlayerId() {
        return playerId;
    }

    public void setPlayerId(Long playerId) {
        this.playerId = playerId;
    }

    public Long getOriginalHeroId() {
        return originalHeroId;
    }

    public void setOriginalHeroId(Long originalHeroId) {
        this.originalHeroId = originalHeroId;
    }

    /** @deprecated Prototype identity; remove after all consumers use originalHeroId. */
    @Deprecated
    public String getTemplateCode() {
        return templateCode;
    }

    /** @deprecated Prototype identity; remove after all consumers use originalHeroId. */
    @Deprecated
    public void setTemplateCode(String templateCode) {
        this.templateCode = templateCode;
    }

    public int getLevel() {
        return level;
    }

    public void setLevel(int level) {
        this.level = level;
    }

    public int getTier() {
        return tier;
    }

    public void setTier(int tier) {
        this.tier = tier;
    }

    public int getStars() {
        return stars;
    }

    public void setStars(int stars) {
        this.stars = stars;
    }

    public int getShards() {
        return shards;
    }

    public void setShards(int shards) {
        this.shards = shards;
    }
}
