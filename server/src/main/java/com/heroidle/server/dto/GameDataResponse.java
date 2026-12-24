package com.heroidle.server.dto;

import com.fasterxml.jackson.databind.JsonNode;

import java.util.List;

/** Tướng, buff, hệ đúng như file cấu hình trong battle-core. */
public record GameDataResponse(List<JsonNode> heroes, JsonNode statuses, JsonNode elements) { }
