package com.academy.arena.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.Version;

/** Một thần vị của Thánh Điện Dũng Sĩ, dùng chung cho cả server. */
@Entity
@Table(name = "original_temple_seats")
public class OriginalTempleSeat {

    @Id
    private Integer pos;

    @Version
    private Long version;

    /** null: thủ vệ ban đầu đang giữ. */
    @Column(name = "holder_id")
    private Long holderId;

    @Column(name = "evolution", nullable = false)
    private int evolution;

    /** 20 trận gần nhất. */
    @Column(name = "log_json", columnDefinition = "TEXT")
    private String logJson;

    protected OriginalTempleSeat() { }

    public OriginalTempleSeat(int pos) { this.pos = pos; }

    public Integer getPos() { return pos; }
    public Long getHolderId() { return holderId; }
    public void setHolderId(Long holderId) { this.holderId = holderId; }
    public int getEvolution() { return evolution; }
    public void setEvolution(int evolution) { this.evolution = evolution; }
    public String getLogJson() { return logJson; }
    public void setLogJson(String logJson) { this.logJson = logJson; }
}
