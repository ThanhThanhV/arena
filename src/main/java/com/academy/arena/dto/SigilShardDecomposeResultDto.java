package com.academy.arena.dto;

/**
 * Kết quả tách (phân giải) Thiên Phú / Ấn Ký trong túi thành Mảnh Ấn Ký (như game gốc).
 */
public record SigilShardDecomposeResultDto(
        String message,
        int decomposedCount,
        long shardsGained,
        long sigilShards
) {
}
