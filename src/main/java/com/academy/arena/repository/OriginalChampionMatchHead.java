package com.academy.arena.repository;

/** Bản đọc nhẹ của một cặp đấu Giải Vô Địch: không kéo đội hình và báo cáo trận. */
public record OriginalChampionMatchHead(Long id, int roundIndex, int groupNo, int slotNo, String atkKey, String defKey,
                                        Long atkPlayerId, Long defPlayerId, boolean featured, Boolean atkWin, boolean hasReport) { }
