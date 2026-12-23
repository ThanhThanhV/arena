package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import jakarta.persistence.Version;

import java.time.LocalDate;

/** Tiến độ Trận Chiến Chén Thánh, Kho Báu Đế Vương và lượt mua Cửa Hàng Bảo Khí của người chơi (TreasureCache gốc). */
@Entity
@Table(name = "original_grail_states",
        uniqueConstraints = @UniqueConstraint(name = "uk_original_grail_player", columnNames = "player_id"))
public class OriginalGrailState {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Version
    @Column(nullable = false)
    private Long version;

    @Column(name = "player_id", nullable = false)
    private Long playerId;

    @Column(name = "reset_date")
    private LocalDate resetDate;

    /** Lượt khiêu chiến / càn quét còn lại hôm nay. */
    @Column(name = "fight_count", nullable = false)
    private int fightCount;

    @Column(name = "fight_bought", nullable = false)
    private int fightBought;

    /** JSON {id ải: [mục tiêu sao đã đạt]}; có khóa = đã vượt ải. */
    @Column(name = "stars_json", nullable = false, columnDefinition = "TEXT")
    private String starsJson = "{}";

    /** JSON {chương: mặt nạ bit rương sao đã nhận}. */
    @Column(name = "boxes_json", nullable = false, columnDefinition = "TEXT")
    private String boxesJson = "{}";

    @Column(name = "draw_total", nullable = false)
    private int drawTotal;

    /** Số lượt liên tiếp chưa ra Ưu Tú trở lên / chưa ra Hoàn Mỹ. */
    @Column(name = "draw_lucky", nullable = false)
    private int drawLucky;

    @Column(name = "draw_orange", nullable = false)
    private int drawOrange;

    @Column(name = "draw_box_mask", nullable = false)
    private int drawBoxMask;

    @Column(name = "draw_free_used", nullable = false)
    private int drawFreeUsed;

    @Column(name = "draw_gem_used", nullable = false)
    private int drawGemUsed;

    /** JSON {id hàng: [đã mua, chu kỳ]}. */
    @Column(name = "shop_json", nullable = false, columnDefinition = "TEXT")
    private String shopJson = "{}";

    public Long getId() { return id; }
    public Long getPlayerId() { return playerId; }
    public void setPlayerId(Long playerId) { this.playerId = playerId; }
    public LocalDate getResetDate() { return resetDate; }
    public void setResetDate(LocalDate resetDate) { this.resetDate = resetDate; }
    public int getFightCount() { return fightCount; }
    public void setFightCount(int fightCount) { this.fightCount = fightCount; }
    public int getFightBought() { return fightBought; }
    public void setFightBought(int fightBought) { this.fightBought = fightBought; }
    public String getStarsJson() { return starsJson; }
    public void setStarsJson(String starsJson) { this.starsJson = starsJson; }
    public String getBoxesJson() { return boxesJson; }
    public void setBoxesJson(String boxesJson) { this.boxesJson = boxesJson; }
    public int getDrawTotal() { return drawTotal; }
    public void setDrawTotal(int drawTotal) { this.drawTotal = drawTotal; }
    public int getDrawLucky() { return drawLucky; }
    public void setDrawLucky(int drawLucky) { this.drawLucky = drawLucky; }
    public int getDrawOrange() { return drawOrange; }
    public void setDrawOrange(int drawOrange) { this.drawOrange = drawOrange; }
    public int getDrawBoxMask() { return drawBoxMask; }
    public void setDrawBoxMask(int drawBoxMask) { this.drawBoxMask = drawBoxMask; }
    public int getDrawFreeUsed() { return drawFreeUsed; }
    public void setDrawFreeUsed(int drawFreeUsed) { this.drawFreeUsed = drawFreeUsed; }
    public int getDrawGemUsed() { return drawGemUsed; }
    public void setDrawGemUsed(int drawGemUsed) { this.drawGemUsed = drawGemUsed; }
    public String getShopJson() { return shopJson; }
    public void setShopJson(String shopJson) { this.shopJson = shopJson; }
}
