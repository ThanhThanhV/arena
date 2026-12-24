package com.heroidle.server.dto;

import com.fasterxml.jackson.annotation.JsonRawValue;

import java.util.Map;

/**
 * @param report  biên bản trận, là JSON do battle-core tạo sẵn
 * @param finalHp máu cuối trận theo mã tướng, để client tự kiểm tra sau khi diễn xong
 */
public record BattleResponse(@JsonRawValue String report, Map<String, Long> finalHp) { }
