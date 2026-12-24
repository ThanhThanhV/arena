package com.heroidle.battle.effect;

import com.heroidle.battle.engine.Cast;

/** Một việc mà chiêu làm. Đối tượng bất biến, tạo một lần khi nạp cấu hình. */
public interface Effect {
    /** Trong một chiêu: sát thương trước, hiệu ứng khác sau, dời chỗ cuối cùng. Cùng nhóm thì theo thứ tự khai báo. */
    enum Phase { DAMAGE, NORMAL, MOVE }

    default Phase phase() { return Phase.NORMAL; }

    void apply(Cast cast);
}
