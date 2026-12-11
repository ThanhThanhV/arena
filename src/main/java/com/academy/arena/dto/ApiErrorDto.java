package com.academy.arena.dto;

public record ApiErrorDto(
        String message,
        int status
) {
}
