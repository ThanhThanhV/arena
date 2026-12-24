import { skillName } from '../data/heroes';
import { MOVES } from '../data/labels';
import type { Area, BattleEvent, BattleReport, EffectDef, GameData, PassiveDef } from './types';

const pct = (v: number) => `${Math.round(v * 100)}%`;

const SHAPES: Record<string, string> = { ROW: '1 hàng ngang', LANE: '1 làn dọc', CROSS: 'Vùng chữ thập', BLOCK_2X2: 'Vùng 2×2' };
const ANCHORS: Record<string, string> = {
  NEAREST: 'gần nhất', LOWEST_HP: 'ít máu nhất', HIGHEST_ATK: 'Công cao nhất', MOST_TARGETS: 'đông người nhất', RANDOM: 'ngẫu nhiên', FIXED: 'cố định', SELF: 'quanh bản thân',
};
const TRIGGERS: Record<string, string> = {
  BATTLE_START: 'Đầu trận', ROUND_START: 'Đầu mỗi hiệp', ROUND_END: 'Cuối mỗi hiệp', ON_CAST: 'Sau khi tung chiêu', ON_HIT: 'Sau khi gây sát thương',
  ON_HURT: 'Khi bị đánh', ON_KILL: 'Khi hạ gục địch', ON_COMBO: 'Khi nổ combo', ON_DEATH: 'Khi gục', ON_ALLY_DOWN: 'Khi đồng đội gục', HP_BELOW: 'Khi máu dưới',
};
const TO: Record<string, string> = { SELF: ' cho bản thân', AROUND: ' cho người đứng cạnh' };

/** Mô tả sinh từ chính cấu hình chiêu, nên không bao giờ lệch với luật. */
export function describeArea(a: Area): string {
  const enemy = a.side === 'ENEMY';
  if (a.shape === 'ALL') return enemy ? 'Cả đội địch' : 'Cả đội mình';
  if (a.shape === 'CELL') return a.anchor === 'SELF' ? 'Bản thân' : `1 ${enemy ? 'địch' : 'đồng đội'} ${ANCHORS[a.anchor]}`;
  return `${SHAPES[a.shape]} ${enemy ? 'bên địch' : 'bên mình'}, ${ANCHORS[a.anchor]}`;
}

export function describeEffect(e: EffectDef, data: GameData): string {
  const status = data.statuses.find((s) => s.id === e.status)?.name ?? e.status;
  const chance = e.chance !== undefined && e.chance < 1 ? `${pct(e.chance)} tỷ lệ: ` : '';
  const rounds = e.rounds ? `, ${e.rounds} hiệp` : '';
  const to = TO[e.to ?? ''] ?? '';
  switch (e.type) {
    case 'DAMAGE':
      return `Gây ${e.hits ? `${e.hits} × ` : ''}${pct(e.ratio!)} Công`
        + (e.pierce ? `, xuyên ${pct(e.pierce)} Thủ` : '')
        + (e.execute ? `, thêm ${pct(e.execute.bonus)} khi mục tiêu dưới ${pct(e.execute.below)} máu` : '')
        + (e.lifesteal ? `, hút ${pct(e.lifesteal)}` : '')
        + (e.splash ? `, lan ${pct(e.splash)} sang bên cạnh` : '');
    case 'STATUS': return `${chance}${status}${e.value ? ` ${pct(e.value)}` : e.ratio ? ` ${pct(e.ratio)} Công` : ''}${rounds}${to}`;
    case 'HEAL': return `Hồi máu ${pct(e.ratio!)} Công${to}`;
    case 'SHIELD': return `Khiên ${pct(e.ratio!)} Công${rounds}${to}`;
    case 'BREAK_SHIELD': return 'Phá khiên';
    case 'CLEANSE': return `${chance}Gỡ ${e.count ?? 1} debuff`;
    case 'DISPEL': return `${chance}Xóa ${e.count ?? 1} buff`;
    case 'STEAL_BUFF': return `${chance}Cướp ${e.count ?? 1} buff`;
    case 'REVIVE': return `Hồi sinh với ${pct(e.hp!)} máu`;
    case 'EXTRA_TURN': return `${chance}Đánh thêm một lượt`;
    case 'COOLDOWN': return `${chance}${e.turns! > 0 ? 'Lùi' : 'Giảm'} hồi chiêu ${Math.abs(e.turns!)} hiệp${to}`;
    case 'GROUND': return `Phủ ${status} ${pct(e.ratio!)} Công lên ô${rounds}`;
    case 'MOVE': return `${chance}${MOVES[e.mode!]}${rounds}`;
    default: return e.type;
  }
}

export function describePassive(p: PassiveDef): string {
  const limit = p.perTurn ? `, tối đa ${p.perTurn} lần mỗi lượt` : p.perRound ? `, tối đa ${p.perRound} lần mỗi hiệp` : p.perBattle ? `, ${p.perBattle} lần mỗi trận` : '';
  return TRIGGERS[p.trigger] + (p.hpBelow ? ` ${pct(p.hpBelow)}, 1 lần mỗi trận` : '') + (p.chance ? `, ${pct(p.chance)} tỷ lệ` : '') + limit;
}

const HIT_KINDS: Record<string, string> = { REFLECT: 'phản thương', SPLASH: 'đòn lan', SHARED: 'combo lan', BLOCKED: 'bị dồn vào chỗ kín' };

/** Đổi sự kiện thành một dòng nhật ký; null nếu không cần ghi. */
export function eventLogger(report: BattleReport, data: GameData): (e: BattleEvent) => string | null {
  const units = new Map(report.units.map((u) => [u.uid, u]));
  const names = new Map(data.heroes.map((h) => [h.id, h.name]));
  const who = (uid: string) => `${names.get(units.get(uid)!.heroId)}${uid.startsWith('A') ? '' : ' (địch)'}`;
  const status = (id: string) => data.statuses.find((s) => s.id === id)?.name ?? id;
  const skill = (uid: string, id: string) => skillName(units.get(uid)!.heroId, id);
  return (e) => {
    switch (e.t) {
      case 'ROUND': return `Hiệp ${e.round}`;
      case 'CAST': return `${who(e.actor)}: ${skill(e.actor, e.skill)}${e.passive ? ' (nội tại)' : ''}`;
      case 'HIT': return `${who(e.target)} mất ${e.damage}${e.crit ? ', chí mạng' : ''}${HIT_KINDS[e.kind] ? `, ${HIT_KINDS[e.kind]}` : ''}`;
      case 'DOT': return `${who(e.target)} mất ${e.damage} vì ${status(e.status)}${e.from === 'GROUND' ? ' dưới chân' : ''}`;
      case 'HEAL': return `${who(e.target)} hồi ${e.amount}`;
      case 'SHIELD': return e.shield > 0 ? `${who(e.target)} có khiên ${e.shield}` : `${who(e.target)} mất khiên`;
      case 'COMBO': return `Combo ${data.elements.combos.find((c) => c.id === e.combo)?.name} trên ${who(e.target)}`;
      case 'MOVE': return `${who(e.target)}: ${MOVES[e.by]}, ô ${e.from + 1} sang ô ${e.to + 1}`;
      case 'MOVE_RESET': return `${who(e.target)} về ô ${e.to + 1}${e.swappedWith ? `, đổi chỗ với ${who(e.swappedWith)}` : ''}`;
      case 'STATUS_ADD': return `${who(e.target)}: ${status(e.status)}${e.stacks > 1 ? ` ×${e.stacks}` : ''}, ${e.rounds} hiệp`;
      case 'RESIST': return `${who(e.target)} miễn ${status(e.status)}`;
      case 'GROUND': return `${status(e.status)} phủ ${e.cells.length} ô, ${e.rounds} hiệp`;
      case 'COOLDOWN': return `${who(e.target)} ${e.turns > 0 ? 'bị lùi' : 'được giảm'} hồi chiêu ${Math.abs(e.turns)} hiệp`;
      case 'SKIP': return `${who(e.actor)} mất lượt${e.lostSkill ? `, bỏ lỡ ${skill(e.actor, e.lostSkill)}` : ''}`;
      case 'DEATH': return `${who(e.target)} gục`;
      case 'REVIVE': return `${who(e.target)} hồi sinh`;
      case 'END': return e.winner === 'ATTACKER' ? 'Đội mình thắng' : 'Đội địch thắng';
      default: return null;
    }
  };
}
