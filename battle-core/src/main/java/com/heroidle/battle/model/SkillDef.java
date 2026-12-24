package com.heroidle.battle.model;

import com.heroidle.battle.effect.Effect;

import java.util.List;

/** startTurn: lượt đầu tiên được dùng; cycle: số lượt giữa hai lần dùng. Đánh thường luôn là 1 và 1. */
public record SkillDef(String id, int startTurn, int cycle, AreaDef area, List<Effect> effects) { }
