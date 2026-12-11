package com.academy.arena.domain.entity;

import com.academy.arena.domain.enums.HeroRole;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;

@Entity
@Table(
        name = "guild_techs",
        uniqueConstraints = @UniqueConstraint(columnNames = {"player_id", "hero_role"})
)
public class GuildTech {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Enumerated(EnumType.STRING)
    @Column(name = "hero_role", nullable = false, length = 20)
    private HeroRole heroRole;

    @Column(nullable = false)
    private int level;

    public GuildTech() {
    }

    public GuildTech(Long playerId, HeroRole heroRole, int level) {
        this.playerId = playerId;
        this.heroRole = heroRole;
        this.level = level;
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

    public HeroRole getHeroRole() {
        return heroRole;
    }

    public void setHeroRole(HeroRole heroRole) {
        this.heroRole = heroRole;
    }

    public int getLevel() {
        return level;
    }

    public void setLevel(int level) {
        this.level = level;
    }
}
