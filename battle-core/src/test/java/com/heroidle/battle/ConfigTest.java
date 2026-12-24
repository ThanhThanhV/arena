package com.heroidle.battle;

import com.heroidle.battle.effect.EffectRegistry;
import com.heroidle.battle.effect.MoveEffect;
import com.heroidle.battle.model.AreaDef;
import com.heroidle.battle.model.BattleData;
import com.heroidle.battle.model.HeroDef;
import com.heroidle.battle.model.PassiveDef.Trigger;
import org.junit.jupiter.api.Test;

import java.util.ArrayList;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

/** Cấu hình sai phải báo ngay lúc nạp, và mở rộng được mà không sửa core. */
public class ConfigTest extends BattleFixture {
    private static void rejected(String why, Build b) {
        IllegalArgumentException e = assertThrows(IllegalArgumentException.class, b::hero);
        assertTrue(e.getMessage().contains(why), e.getMessage() + " phải nhắc tới " + why);
    }

    @Test public void cauHinhSaiBiTuChoi() {
        rejected("chu kỳ C1", unit().skill1(1, 1, NEAREST, HIT));
        rejected("trường lạ 'ration'", unit().skill1(1, 3, NEAREST, "{'type':'DAMAGE','ratio':1,'ration':1}"));
        rejected("không có loại hiệu ứng", unit().skill1(1, 3, NEAREST, "{'type':'DAMGE','ratio':1}"));
        rejected("Không có hiệu ứng", unit().skill1(1, 3, NEAREST, status("STUNN", "'rounds':1")));
        rejected("cần 'value'", unit().skill1(1, 3, NEAREST, status("ATK_DOWN", "'rounds':1")));
        rejected("cần 'ratio'", unit().skill1(1, 3, NEAREST, status("BURN", "'rounds':1")));
        rejected("không dùng 'value'", unit().skill1(1, 3, NEAREST, status("STUN", "'value':1")));
        rejected("SELF chỉ dùng", unit().skill1(1, 3, "{'side':'ENEMY','shape':'CELL','anchor':'SELF'}", HIT));
        rejected("không có trong", unit().skill1(1, 3, "{'side':'ENEMY','shape':'CIRCLE','anchor':'NEAREST'}", HIT));
        rejected("không có hệ", unit().element("ICE"));
        rejected("HP_BELOW", unit().passive(passive("HP_BELOW", "", HIT)));
    }
    @Test public void doiHinhSaiBiTuChoi() {
        assertThrows(IllegalArgumentException.class, () -> fight(List.of(dummy().at(1), dummy().at(1)), List.of(dummy().at(1))));
        assertThrows(IllegalArgumentException.class, () -> fight(List.of(), List.of(dummy().at(1))));
    }

    /** Thêm debuff mới chỉ bằng dữ liệu, thêm loại hiệu ứng mới bằng một dòng đăng ký. */
    @Test public void moRongKhongSuaCore() {
        String statuses = BattleData.resource("/battle/statuses.json").replaceFirst("\"statuses\": \\[",
                "\"statuses\": [" + json("{'id':'RUST','name':'Rỉ sét','kind':'DEBUFF','stacking':'STACK','maxStacks':3,'modifiers':[{'stat':'DEF','factor':-1},{'stat':'SPD','factor':-0.5}]},"));
        EffectRegistry registry = EffectRegistry.standard().register("HALVE_HP", (p, d) -> cast -> cast.targets()
                .forEach(t -> cast.battle().combat().flat(cast, t, 777, "HALVE")));
        BattleData data = BattleData.parse(registry, statuses, BattleData.resource("/battle/elements.json"));
        String hero = json("{'id':'n','name':'n','element':'FIRE','role':'DAMAGE','base':{'hp':1000,'atk':1,'def':0,'spd':9},'basic':{'area':" + NEAREST + ",'effects':[" + HIT + "]},"
                + "'skill1':" + skill(1, 99, NEAREST, status("RUST", "'value':0.1")) + ",'skill2':" + skill(2, 99, NEAREST, "{'type':'HALVE_HP'}") + "}");
        BattleReport r = new BattleSimulator(data).simulate(List.of(new BattleSlot(data.hero(hero), 1, 1)), List.of(new BattleSlot(data.hero(hero), 1, 1)), 1);
        assertEquals(2, events(r, "STATUS_ADD", "status", "RUST").size());
        assertEquals(2, events(r, "HIT", "damage", 777L).size());
    }

    /** Dàn tướng mẫu dùng để thử bản chơi được, nên gộp lại phải có đủ mọi cơ chế. */
    @Test public void muoiTuongMauPhuDuCoChe() {
        assertEquals(10, Simulation.heroes(DATA).size());
        String all = String.join("", HeroRoster.ids().stream().map(HeroRoster::source).toList());
        List<String> needed = new ArrayList<>(DATA.statuses().keySet());
        needed.addAll(DATA.elements());
        for (Object[] values : List.of(MoveEffect.Mode.values(), AreaDef.Shape.values(), AreaDef.Anchor.values(), Trigger.values(), HeroDef.Role.values()))
            for (Object v : values) needed.add(v.toString());
        // Loại hiệu ứng chỉ dùng trong combo, và thời điểm chưa tướng nào dùng vì mỗi tướng chỉ có một nội tại
        needed.addAll(EffectRegistry.standard().types());
        needed.removeAll(List.of("SHARE_DAMAGE", "SHARE_HEAL", "ROUND_END"));
        assertEquals(List.of(), needed.stream().filter(n -> !all.contains("\"" + n + "\"")).toList());
    }
}
