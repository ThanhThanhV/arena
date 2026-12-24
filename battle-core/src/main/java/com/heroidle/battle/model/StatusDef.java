package com.heroidle.battle.model;

import com.heroidle.battle.support.Params;

import java.util.ArrayList;
import java.util.EnumSet;
import java.util.List;
import java.util.Set;

/** Khai báo một buff hoặc debuff. Thêm loại mới thường chỉ cần thêm một mục trong statuses.json. */
public record StatusDef(String id, String name, Kind kind, Stacking stacking, int maxStacks, List<Modifier> modifiers,
                        Tick tick, Set<Flag> flags, String breakOnElement) {

    public enum Kind { BUFF, DEBUFF }

    public enum Stacking {
        /** Giữ trị số cao hơn và thời hạn dài hơn. */
        REFRESH,
        /** Thêm một tầng, tối đa maxStacks. */
        STACK
    }

    /** Khi nào trị số của hiệu ứng được tính bằng máu. */
    public enum Tick { NONE, DAMAGE_EACH_ROUND, HEAL_EACH_ROUND, DAMAGE_ON_EXPIRE }

    /** Điều kiện nhân cho phần chỉ số thay đổi. */
    public enum Condition { ALWAYS, PER_ADJACENT_ALLY, WHEN_ALONE }

    public enum Flag {
        /** Mất lượt; chiêu định dùng bị bỏ và hồi lại từ đầu. */
        SKIP_TURN,
        BASIC_ONLY,
        /** Đánh thường phải nhắm người gây ra hiệu ứng. */
        FORCED_TARGET,
        BLOCK_PASSIVE,
        BLOCK_MOVE,
        BLOCK_DEBUFF,
        BLOCK_REVIVE,
        /** Máu không xuống dưới 1. */
        UNDYING,
        /** Không bị chọn làm tâm chiêu khi còn đồng đội khác; vẫn trúng chiêu vùng. */
        HIDDEN,
        /** CLEANSE, DISPEL và cướp buff không gỡ được. */
        PERMANENT
    }

    /** Thay đổi = trị số × factor × số tầng, nếu thỏa điều kiện. */
    public record Modifier(Stat stat, double factor, Condition when) { }

    public boolean has(Flag flag) { return flags.contains(flag); }
    public boolean debuff() { return kind == Kind.DEBUFF; }

    static StatusDef parse(Params p) {
        List<Modifier> mods = new ArrayList<>();
        for (Params m : p.objects("modifiers")) {
            mods.add(new Modifier(m.choice("stat", Stat.class), m.number("factor"), m.choice("when", Condition.class, Condition.ALWAYS)));
            m.done();
        }
        EnumSet<Flag> flags = EnumSet.noneOf(Flag.class);
        for (String f : p.strings("flags")) flags.add(Flag.valueOf(f));
        StatusDef d = new StatusDef(p.string("id"), p.string("name"), p.choice("kind", Kind.class),
                p.choice("stacking", Stacking.class, Stacking.REFRESH), p.integer("maxStacks", 1, 1), List.copyOf(mods),
                p.choice("tick", Tick.class, Tick.NONE), flags, p.string("breakOnElement", null));
        if (d.stacking == Stacking.REFRESH && d.maxStacks != 1) throw p.error("maxStacks chỉ dùng với STACK");
        if (mods.isEmpty() && d.tick == Tick.NONE && flags.isEmpty()) throw p.error("hiệu ứng không làm gì cả");
        p.done();
        return d;
    }
}
