package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.Version;

/** Trạng thái mở rộng dùng chung của từng Bang Hội (C9: PB Guild 1..150, Lì xì, Nhật ký). */
@Entity
@Table(name = "original_guild_extra_states")
public class OriginalGuildExtraState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, unique = true)
    private Long guildId;

    @Column(nullable = false)
    private int copyChapter = 1;

    @Column(nullable = false)
    private long copyBossMaxHp = 100000L;

    @Column(nullable = false)
    private long copyBossRemainingHp = 100000L;

    @Column(nullable = false)
    private int copyBuffLevel = 0;

    @Column(columnDefinition = "TEXT")
    private String redEnvelopesJson = "[]";

    @Column(columnDefinition = "TEXT")
    private String logsJson = "[]";

    @Version
    private Long version;

    public Long getId() { return id; }
    public Long getGuildId() { return guildId; }
    public void setGuildId(Long guildId) { this.guildId = guildId; }
    public int getCopyChapter() { return copyChapter; }
    public void setCopyChapter(int copyChapter) { this.copyChapter = copyChapter; }
    public long getCopyBossMaxHp() { return copyBossMaxHp; }
    public void setCopyBossMaxHp(long copyBossMaxHp) { this.copyBossMaxHp = copyBossMaxHp; }
    public long getCopyBossRemainingHp() { return copyBossRemainingHp; }
    public void setCopyBossRemainingHp(long copyBossRemainingHp) { this.copyBossRemainingHp = copyBossRemainingHp; }
    public int getCopyBuffLevel() { return copyBuffLevel; }
    public void setCopyBuffLevel(int copyBuffLevel) { this.copyBuffLevel = copyBuffLevel; }
    public String getRedEnvelopesJson() { return redEnvelopesJson; }
    public void setRedEnvelopesJson(String redEnvelopesJson) { this.redEnvelopesJson = redEnvelopesJson; }
    public String getLogsJson() { return logsJson; }
    public void setLogsJson(String logsJson) { this.logsJson = logsJson; }
}
