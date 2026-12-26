// Classic — Kịch bản dẫn đường theo Nhiệm Vụ Chính (TAB_MainTask + TAB_GuideTask).
// Mỗi loại nhiệm vụ (TAB_MainTask.Type) là một dãy bước xếp theo thứ tự đi tới; journey.js luôn chỉ vào bước XA NHẤT
// đang bấm được, nên người chơi lạc sang màn khác vẫn được dẫn tiếp.
//
// Bước: { in: phạm vi, el: tên node data-n hoặc hàm(root) → phần tử, say: lời bong bóng, after: node phải bấm trước trong cùng màn }
// Phạm vi: city / act / hud / hook / heroes / tên màn CSB đang mở trên cùng.

const HOME = {
    battle: { in: 'hud', el: 'Button_btn_func9', say: 'Vào Ra Trận' },
    heroes: { in: 'hud', el: 'Button_btn_func7', say: 'Mở Anh Hùng' },
    magic: { in: 'hud', el: 'Button_btn_func12', say: 'Mở Thần Khí' },
    guild: { in: 'hud', el: 'Button_btn_func11', say: 'Mở Guild' },
    adventure: { in: 'hud', el: 'Button_btn_func10', say: 'Mở Mạo Hiểm' },
};
const city = (el, say) => ({ in: 'city', el, say });
const hub = (hubBtn, hubSay, childBtn, childSay) => [
    city(hubBtn, hubSay),
    { in: 'UICityHub', el: childBtn, say: childSay },
];

/** Màn xếp đội mở ngay trước trận: vào đánh luôn. */
const LINE_GO = { in: 'UILine', el: 'Button_challenge', say: 'Vào trận' };

const shown = (e) => Boolean(e && e.getClientRects().length);
const all = (root, sel) => [...root.querySelectorAll(sel)].filter(shown);
const named = (root, n) => all(root, `[data-n="${n}"]`)[0] || null;
const byText = (root, re) => all(root, '.hvu-clickable,.hvu-btn,button').find(e => re.test((e.textContent || '').trim())) || null;

/** Thẻ tướng trong Kho: ưu tiên tướng đang ra trận, bỏ qua tướng đã đạt cấp cần. */
function heroCard(ctx, { below = 0 } = {}) {
    return (root) => {
        if (ctx.heroId) return all(root, '.hv-cell').find(e => (e.title || '').endsWith(`#${ctx.heroId}`)) || null;
        const cards = all(root, '.hv-cell').map((e) => {
            const [, lv, star] = /Lv\.(\d+) • (\d+)★/.exec(e.title || '') || [];
            const line = e.querySelector('[data-n="Image_line"]');
            return { e, lv: Number(lv || 1), star: Number(star || 0), deployed: Boolean(line && !line.classList.contains('hvu-hide')) };
        });
        const rest = below > 0 ? cards.filter(c => c.lv < below) : cards;
        rest.sort((a, b) => (b.deployed - a.deployed) || (below > 0 ? 0 : b.star - a.star) || (b.lv - a.lv));
        return rest[0]?.e || null;
    };
}

export const levelUp = (ctx, opts) => [
    HOME.heroes,
    { in: 'heroes', el: heroCard(ctx, opts), say: 'Chọn Anh Hùng cần nâng' },
    { in: 'UIMyHero', el: r => (named(r, 'Image_lv_max') ? null : named(r, 'Button_cultrue')) }, // đã kịch cấp thì đi ra chọn tướng khác
    { in: 'UIMyHero', el: 'Button_lv_up', say: 'Bấm để tăng cấp' },
    { in: 'UIMyHeroAdvance', el: 'Button_advance', say: 'Tiến bậc để mở giới hạn cấp' },
];
export const heroTab = (ctx, btn, say, opts) => [
    HOME.heroes,
    { in: 'heroes', el: heroCard(ctx, opts), say: 'Chọn Anh Hùng' },
    { in: 'UIMyHero', el: btn, say },
];

export const summonRoute = () => [
    ...hub('Button_hub_summon', 'Mở cổng Triệu Hồi', 'Button_call', 'Triệu hồi Anh Hùng mới'),
    { in: 'UICall', el: 'Button_select_high', say: 'Chọn cổng Cao cấp' },
    { in: 'UICall', el: 'Button_call_one', after: 'Button_select_high', say: 'Triệu hồi 1 lần' },
];
export const lineupRoute = () => [
    HOME.battle,
    { in: 'hook', el: 'Button_lineup', say: 'Mở Đội hình' },
    { in: 'UILine', el: 'Button_battle', say: 'Tự xếp: chọn nhanh đội mạnh nhất' },
    { in: 'UILine', el: 'Button_challenge', after: 'Button_battle', say: 'Lưu đội hình' },
];

const oneKeyOn = r => shown(named(r, 'CheckBox_onekey')?.querySelector(':scope > .hvu-cross'));

/** Dãy bước theo TAB_MainTask.Type; tham số đọc từ mô tả nhiệm vụ. */
export function routeFor(task, ctx) {
    const lv = Number((/Lv\s*(\d+)/i.exec(task.title) || [])[1] || 0);
    switch (task.type) {
        case 68: // Vượt ải
            return [HOME.battle, { in: 'hook', el: 'Button_challenge', say: 'Khiêu chiến Boss của ải' }];
        case 4: // Tốc chiến
            return [HOME.battle, { in: 'hook', el: 'Button_fast', say: 'Tốc chiến: nhận nhiều trang bị và EXP' },
                { in: 'UIFastFighting', el: 'Button_fast_fight', say: 'Mỗi ngày có lượt miễn phí' }];
        case 67: // Triệu hồi cao cấp
        case 2:
            return summonRoute();
        case 89: return lineupRoute(); // Đưa tướng mới vào đội
        case 14: return levelUp(ctx, { below: lv }); // ctx.heroId: tướng gần đạt cấp nhất (journey.js)
        case 75: return levelUp(ctx, {}); // Tiến bậc: tăng tới giới hạn cấp rồi tiến bậc
        case 83: // Mang trang bị
            return [...heroTab(ctx, 'Button_equip', 'Mở Trang bị'),
                { in: 'UIMyHero', el: 'Button_equip_up', after: 'Button_equip', say: 'Mặc nhanh đồ tốt nhất' }];
        case 21: // Ghép trang bị
            return [...hub('Button_hub_power', 'Mở Rèn & Phụ Trợ', 'Button_equip', 'Mở Đúc Trang Bị'), { in: 'UIEquip', el: 'Button_compose', say: 'Ghép trang bị mạnh hơn' }];
        case 22: // Ghép Ấn Ký
            return [...hub('Button_hub_power', 'Mở Rèn & Phụ Trợ', 'Button_equip', 'Mở Đúc Trang Bị'),
                { in: 'UIEquip', el: r => byText(r, /^Ấn Ký$/i), say: 'Chọn thẻ Ấn Ký' },
                { in: 'UIEquip', el: 'Button_oneclick', say: 'Đặt nhanh 3 Ấn Ký cùng loại' },
                { in: 'UIEquip', el: 'Button_compose', after: 'Button_oneclick', say: 'Hợp thành Ấn Ký' }];
        case 76: // Kích hoạt Thần Khí
            return [HOME.magic, { in: 'UIMagic', el: 'Button_right', say: 'Tìm Thần Khí chưa mở' },
                { in: 'UIMagic', el: 'Button_go', say: 'Làm nhiệm vụ mở khóa' },
                { in: 'UIMagic', el: 'Button_get', say: 'Nhận thưởng, đủ 4 lần là mở Thần Khí' }];
        case 77: // Mang Thần Khí
            return [HOME.magic, { in: 'UIMagic', el: 'Button_magic_equip', say: 'Cho Thần Khí ra trận' }];
        case 9: // Lịch Luyện / Phái cử
            return [city('Button_system_UIRisks', 'Mở Phái Cử'),
                { in: 'UIRisks', el: r => { const row = all(r, `[data-slot-id="${ctx.slot}"]`)[0]; return row && named(row, 'Button_takeover'); }, say: 'Nhận nhiệm vụ này' },
                { in: 'UIRisksDispatch', el: r => (oneKeyOn(r) ? null : named(r, 'CheckBox_onekey')), say: 'Phái nhanh: tự chọn tướng phù hợp' },
                { in: 'UIRisksDispatch', el: 'Button_battle', after: oneKeyOn, say: 'Tướng được phái vẫn ra trận bình thường' }];
        case 3: // Đấu Trường
            return [...hub('Button_hub_battle', 'Mở cổng Khiêu Chiến', 'Button_arena', 'Mở Đấu Trường'),
                { in: 'UIArenaMain', el: 'Button_challenge', say: 'Vào Giải Xếp Hạng' },
                { in: 'UIArena', el: r => named(r, 'Button_free_challenge') || named(r, 'Button_cost_challenge'), say: 'Khiêu chiến một đối thủ' }, LINE_GO];
        case 78: // Nhận thưởng thành tựu
            return [city('Button_system_UIDaily', 'Mở Nhiệm vụ ngày'),
                { in: 'UIDaily', el: 'Button_daily_2', say: 'Sang thẻ Thành tựu' },
                { in: 'UIDaily', el: 'Button_submit', after: 'Button_daily_2', say: 'Nhận thưởng' }];
        case 59:
        case 95: // Guild
            return [HOME.guild, { in: 'UIGuildCreate', el: r => byText(r, /^(Gia nhập|Xin vào|Vào)/i) || named(r, 'Button_create_buy'), say: 'Chọn một Guild để vào' }];
        case 5:
        case 46: // Tháp Vô Tận
            return [...hub('Button_hub_battle', 'Mở cổng Khiêu Chiến', 'Button_tower', 'Mở Tháp Vô Tận'),
                { in: 'UITowerChoice', el: r => all(r, '.hvu-clickable').find(e => /Vô Tận|Thí Luyện/i.test(e.textContent)) || all(r, '[data-n="Panel_Tran"]')[0], say: 'Chọn Tháp Vô Tận' },
                { in: 'UITower', el: 'Button_challenge', say: 'Vượt tầng nhận Đá Tiến Bậc' },
                { in: 'UITowerMessage', el: 'Button_challenge' }, LINE_GO];
        case 79: // Tầm Bảo
            return [...hub('Button_hub_summon', 'Mở cổng Triệu Hồi', 'Button_lucky', 'Mở Tầm Bảo'), { in: 'UILucky', el: 'Button_ordinary', say: 'Chọn vòng Thường' },
                { in: 'UILucky', el: 'Button_one', after: 'Button_ordinary', say: 'Quay 1 lần' }];
        case 23: // Triệu Hồi Hệ
            return [...hub('Button_hub_summon', 'Mở cổng Triệu Hồi', 'Button_call_high', 'Mở Triệu Hồi Hệ'), { in: 'UIHighCall', el: r => named(r, 'Button_call') || byText(r, /triệu hồi/i), say: 'Triệu hồi đúng hệ mong muốn' }];
        case 18: // Tăng sao
            return [...heroTab(ctx, 'Button_star', 'Mở Thức Tỉnh'),
                { in: 'UIMyHero', el: r => named(r, 'Button_star_lv_cost') || named(r, 'Button_star_lv_up'), after: 'Button_star', say: 'Cần tướng làm phôi, thiếu thì triệu hồi thêm' }];
        case 82: // Phó bản ngày
            return [HOME.adventure, { in: 'UIAdventure', el: r => all(r, '[data-mode="1"]')[0], say: 'Vào Phó Bản Ngày' }, { in: 'UIAdventureDaily', el: r => named(r, 'Button_challenge') || byText(r, /khiêu chiến/i), say: 'Khiêu chiến phó bản' }, LINE_GO];
        case 8: // Khiêu Chiến Giới Hạn
            return [HOME.adventure, { in: 'UIAdventure', el: r => all(r, '[data-mode="2"]')[0], say: 'Vào Khiêu Chiến Giới Hạn' },
                { in: 'UIAdventureTrial', el: 'Button_again', say: 'Bắt đầu khiêu chiến' }, LINE_GO];
        case 93: return [{ in: 'act', el: 'Panel_activity_warpass', say: 'Mở Chiến Lệnh' }];
        default: return [];
    }
}

/**
 * Đường nâng cấp ngoài chuỗi Nhiệm Vụ Chính (gốc: TAB_Guide 1028..1034, UIMyHeroGift / UIMyHeroRune.lua).
 * slot(loadout): ô cần chỉ khi tướng đã mở ô và trong túi có đồ; 0 = chưa làm được nên chưa dẫn. worn(loadout): đã làm rồi.
 */
export const EXTRA_LESSONS = [
    {
        key: 'jr_line', afterTask: 5, team: true, title: 'Đưa Anh Hùng mới vào đội', apiDone: /\/formation(\/types\/\d+)?$/,
        talk: 'Có Anh Hùng mới và đội còn chỗ trống. Đủ 5 người ra trận sẽ mạnh hơn nhiều đấy!',
        route: () => lineupRoute(),
    },
    {
        key: 'jr_rune', afterTask: 15, title: 'Gắn Ấn Ký cho Anh Hùng', apiDone: /\/runes\/\d+\/equip/,
        talk: 'Ấn Ký tăng mạnh chỉ số và mang theo kỹ năng. Mỗi Anh Hùng gắn được 2 viên.',
        worn: l => (l.runeSlots || []).some(s => s.equipped),
        slot: l => ((l.availableRunes || []).length ? (l.runeSlots || []).findIndex(s => s.unlocked && !s.equipped) + 1 : 0),
        route: ctx => [...heroTab(ctx, 'Button_equip', 'Mở Trang bị'),
            { in: 'UIMyHero', el: `Panel_equip_sp_${ctx.slot}`, after: 'Button_equip', say: 'Bấm ô Ấn Ký' },
            { in: 'UIMyHeroRune', el: 'Button_choose', say: 'Gắn viên này' }],
    },
    {
        key: 'jr_talent', afterTask: 15, minStar: 6, title: 'Lĩnh hội Thiên Phú', apiDone: /\/talents\/\d+\/equip/,
        talk: 'Anh Hùng đạt 6 sao có thể lĩnh hội Thiên Phú. Thiên Phú quyết định cách đánh của tướng.',
        worn: l => (l.talentSlots || []).some(s => s.equippedItemId != null),
        slot: l => ((l.availableTalents || []).length ? (l.talentSlots || []).findIndex(s => s.unlocked && s.equippedItemId == null) + 1 : 0),
        route: ctx => [...heroTab(ctx, 'Button_gift', 'Mở Thiên Phú'),
            { in: 'UIMyHero', el: `Panel_gift_${ctx.slot}`, after: 'Button_gift', say: 'Bấm ô Thiên Phú trống' },
            { in: 'UIMyHeroGift', el: 'Button_learn', say: 'Lĩnh hội' }],
    },
    {
        key: 'jr_relic', afterTask: 15, minStar: 6, title: 'Trang bị Bảo Khí', apiDone: /\/relics\/(quick-)?equip/,
        talk: 'Tính năng Bảo Khí mở rồi, sau khi mang có thể nhận nhiều thuộc tính, còn kích hoạt được hiệu ứng bộ.',
        worn: l => (l.equippedRelics || []).length > 0,
        slot: l => ((l.availableRelics || []).length ? 1 : 0),
        route: ctx => [...heroTab(ctx, 'Button_treasure', 'Mở Bảo Khí'),
            { in: 'UIMyHero', el: 'Button_tre_get', after: 'Button_treasure', say: 'Mặc nhanh Bảo Khí tốt nhất' }],
    },
    {
        key: 'jr_resonance', afterTask: 29, title: 'Tháp Cộng Hưởng', opens: 'UIResonance',
        talk: 'Tháp Cộng Hưởng đã mở, đặt Anh Hùng vào ô là lên cấp bằng Tháp mà không tốn tài nguyên.',
        route: () => [city('Button_resonance', 'Mở Tháp Cộng Hưởng')],
    },
];

/** Lời của Emi khi bắt đầu nhiệm vụ (TAB_Guide.u_Dialogue / TAB_GuideTask.u_Dialogue). */
export const TASK_TALK = {
    1: 'Bạn cuối cùng cũng đến rồi, thế giới này đang sụp đổ, cần bạn đi tìm sự thật. Trước hết hãy vượt ải đầu tiên!',
    3: 'Tặng bạn giấy phép Người Tuân Lệnh, có thể ký khế ước với Anh Hùng mới.',
    4: 'Hãy để tân anh hùng ra trận đi',
    6: 'Anh hùng có thể tăng cấp để mạnh hơn đấy',
    7: 'Thực lực tăng rồi, tiếp tục tiến về phía trước nào',
    8: 'Nhanh đổi trang bị cho anh hùng đi',
    10: 'Tốc chiến có thể giúp ta tăng cấp nhanh! Mỗi ngày đều có 1 lượt tốc chiến miễn phí đấy',
    11: 'Anh hùng cấp càng cao thì càng mạnh, hãy nâng lên cấp 30 nào',
    12: 'Anh hùng càng mạnh, đánh BOSS càng nhanh',
    13: 'Ghép trang bị có thể nhận trang bị mạnh hơn, thực lực anh hùng sẽ tăng lên',
    14: 'Thực lực mạnh lên rồi, hãy để quái vật thấy sự lợi hại đi',
    15: 'Anh hùng tiến bậc có thể tăng mạnh thực lực đấy',
    17: 'Mở Thần Khí có thể tăng thuộc tính anh hùng đấy',
    18: 'Thần Khí có kỹ năng đặc biệt, còn tăng thuộc tính anh hùng trong chiến đấu',
    19: 'Nếu thấy hành trình gian nan, có thể triệu hồi thêm 1 anh hùng',
    20: 'Sau khi nhận nhiệm vụ Lịch Luyện trong 1 khoảng thời gian, có thể nhận nhiều thưởng',
    22: 'Đấu Trường mở rồi, có thể kiểm chứng lực chiến bản thân rồi~',
    23: 'Có thể nhận thưởng thành tựu rồi',
    31: 'Nhanh gia nhập Guild đi, trong Guild có nhiều đồng hành lắm',
    32: 'Khiêu chiến Tháp Vô Tận có thể nhận nhiều Đá Tiến Bậc, số tầng càng cao thì thưởng càng nhiều',
    38: 'Người chơi có thể triệu hồi đội hình anh hùng mong muốn ở Triệu Hồi Thứ Nguyên',
};

export const LOSE_TALK = 'Đội mình còn yếu hơn quái. Hãy nâng cấp Anh Hùng rồi quay lại đánh tiếp nhé!';

export { named, shown };
