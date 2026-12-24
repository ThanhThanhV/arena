package com.heroidle.battle.model;

import com.heroidle.battle.effect.Effect;

import java.util.List;

/** Đánh bằng hệ {@code by} vào mục tiêu mang dấu {@code mark}. before chạy trước sát thương, after chạy sau. */
public record ComboDef(String id, String name, String mark, String by, double damageBonus, List<Effect> before, List<Effect> after) { }
