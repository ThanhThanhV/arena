// Classic — Chọn việc nâng cấp nên làm tiếp theo cho đội đang ra trận (dùng khi thua ải hoặc nhiệm vụ đòi lực chiến).
// Thứ tự: đủ người trong đội → mặc trang bị → tăng cấp / tiến bậc → Ấn Ký → Thiên Phú → Bảo Khí → triệu hồi thêm.
import { GameApi } from './api.js';
import { EXTRA_LESSONS, heroTab, levelUp, lineupRoute, summonRoute } from './journey-routes.js';

/** Tướng gốc đang có, tướng ra trận đứng trước và xếp mạnh → yếu. */
export async function loadTeam() {
    const [col, form] = await Promise.all([
        GameApi.getOriginalHeroCollection().catch(() => null),
        GameApi.getOriginalHeroFormation().catch(() => null),
    ]);
    const slots = form?.slots || [];
    const ids = new Set(slots.map(s => Number(s.originalHeroInstanceId || 0)).filter(Boolean));
    const owned = (col?.heroes || []).flatMap(h => (h.instances || []).map(i => ({
        id: Number(i.instanceId), kind: h.originalHeroId ?? h.heroId ?? h.id, level: Number(i.level || 1), stars: Number(i.stars || 0), deployed: ids.has(Number(i.instanceId)),
    })));
    const deployed = owned.filter(i => i.deployed).sort((a, b) => b.stars - a.stars || b.level - a.level);
    const kinds = new Set(deployed.map(i => i.kind));
    const spare = new Set(owned.filter(i => !i.deployed && !kinds.has(i.kind)).map(i => i.kind)).size;
    return { owned, deployed, canAdd: slots.length > deployed.length && spare > 0 };
}

/**
 * @param {Set<string>} dead  việc vừa thử mà không tiến triển (hết tài nguyên), bỏ qua
 * @param prev  việc đang dẫn dở: tăng cấp thì ở lại tướng đó tới khi hơn tướng yếu nhất 10 cấp, không nhảy qua lại
 */
export async function pickGrowth(dead, prev = null) {
    const team = await loadTeam();
    if (team.canAdd && !dead.has('line')) return { key: 'line', route: lineupRoute() };
    const loadouts = new Map();
    const loadoutOf = async (h) => {
        if (!loadouts.has(h.id)) loadouts.set(h.id, await GameApi.getOriginalHeroLoadout(h.id).catch(() => null));
        return loadouts.get(h.id);
    };
    if (!dead.has('equip')) {
        for (const h of team.deployed) {
            const l = await loadoutOf(h);
            if ((l?.equipmentSlots || []).some(s => !s.equipped && (s.available || []).length)) {
                return { key: 'equip', heroId: h.id, route: [...heroTab({ heroId: h.id }, 'Button_equip', 'Mở Trang bị'),
                    { in: 'UIMyHero', el: 'Button_equip_up', after: 'Button_equip', say: 'Mặc nhanh đồ tốt nhất' }] };
            }
        }
    }
    if (!dead.has('level')) {
        const order = [...team.deployed].sort((a, b) => a.level - b.level);
        const stay = prev?.key === 'level' ? order.find(h => h.id === prev.heroId) : null;
        if (stay && stay.level <= order[0].level + 10) order.unshift(stay);
        for (const h of order) {
            const p = await GameApi.getOriginalHeroInstanceProgression(h.id).catch(() => null);
            const cap = Number(p?.starModel?.maxLevel || p?.maxLevel || 0); // trần cấp theo sao
            if (p && Number(p.currentLevel) < cap) return { key: 'level', heroId: h.id, route: levelUp({ heroId: h.id }, {}) };
        }
    }
    for (const x of EXTRA_LESSONS) {
        if (!x.slot || dead.has(x.key)) continue;
        for (const h of team.deployed) {
            if (h.stars < (x.minStar || 0)) continue;
            const l = await loadoutOf(h);
            const slot = l && !x.worn(l) ? x.slot(l) : 0;
            if (slot) return { key: x.key, heroId: h.id, route: x.route({ heroId: h.id, slot }) };
        }
    }
    return dead.has('summon') ? null : { key: 'summon', route: summonRoute() };
}
