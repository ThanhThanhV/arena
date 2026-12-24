package com.heroidle.battle.model;

import com.heroidle.battle.effect.Effect;

import java.util.List;

/** area null: tác dụng lên người gây ra sự kiện. Giới hạn bằng 0 nghĩa là không giới hạn. */
public record PassiveDef(String id, Trigger trigger, double chance, double hpBelow, int perTurn, int perRound, int perBattle,
                         AreaDef area, List<Effect> effects) {
    public enum Trigger {
        BATTLE_START, ROUND_START, ROUND_END,
        /** Sau khi tung C1 hoặc C2. */
        ON_CAST,
        /** Sau hành động có gây sát thương; người gây ra sự kiện là mục tiêu đầu tiên. */
        ON_HIT,
        ON_HURT, ON_KILL, ON_COMBO, ON_DEATH, ON_ALLY_DOWN,
        /** Khi máu xuống dưới hpBelow. */
        HP_BELOW
    }
}
