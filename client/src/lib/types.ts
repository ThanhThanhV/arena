/** Dữ liệu và biên bản do server trả về. Client chỉ đọc, không tính luật. */
export type Uid = string;

export interface Area { side: 'ENEMY' | 'ALLY'; shape: string; anchor: string; cell?: number }
export interface EffectDef {
  type: string; ratio?: number; hits?: number; pierce?: number; execute?: { below: number; bonus: number };
  lifesteal?: number; splash?: number; status?: string; value?: number; rounds?: number; chance?: number;
  to?: 'TARGETS' | 'SELF' | 'AROUND'; count?: number; hp?: number; turns?: number; mode?: string; share?: number; max?: number;
}
export interface SkillDef { id: string; startTurn: number; cycle: number; area: Area; effects: EffectDef[] }
export interface PassiveDef {
  id: string; trigger: string; chance?: number; hpBelow?: number; perTurn?: number; perRound?: number; perBattle?: number;
  area?: Area; effects: EffectDef[];
}
export interface HeroDef {
  id: string; name: string; element: string; role: string; base: Record<string, number>;
  skill1: SkillDef; skill2: SkillDef; passive?: PassiveDef;
}
export interface StatusDef { id: string; name: string; kind: 'BUFF' | 'DEBUFF' }
export interface ComboDef { id: string; name: string; mark: string; by: string }
export interface GameData {
  heroes: HeroDef[];
  statuses: StatusDef[];
  elements: { combos: ComboDef[] };
}

export interface Slot { hero: string; cell: number; level: number }
export interface Lineup { attackers: Slot[]; defenders: Slot[]; seed: number }

export interface UnitInfo { uid: Uid; heroId: string; level: number; cell: number; maxHp: number; hp: number }
type Side = 'ATTACKER' | 'DEFENDER';
export type BattleEvent =
  | { t: 'ROUND'; round: number }
  | { t: 'CAST'; actor: Uid; skill: string; passive?: boolean; side: Side; cells: number[]; targets: Uid[] }
  | { t: 'HIT'; actor: Uid; target: Uid; kind: string; damage: number; crit: boolean; hp: number; shield: number }
  | { t: 'DOT'; target: Uid; status: string; from: string; damage: number; hp: number; shield: number }
  | { t: 'HEAL'; actor: Uid; target: Uid; amount: number; hp: number; shield: number }
  | { t: 'SHIELD'; actor?: Uid; target: Uid; hp: number; shield: number; rounds: number }
  | { t: 'MARK'; target: Uid; element: string; rounds: number }
  | { t: 'COMBO'; actor: Uid; target: Uid; combo: string; mark: string }
  | { t: 'MOVE'; target: Uid; from: number; to: number; by: string; rounds: number }
  | { t: 'MOVE_RESET'; target: Uid; from: number; to: number; swappedWith?: Uid }
  | { t: 'STATUS_ADD'; target: Uid; status: string; rounds: number; stacks: number; source: Uid }
  | { t: 'STATUS_REMOVE'; target: Uid; status: string }
  | { t: 'RESIST'; target: Uid; status: string }
  | { t: 'GROUND'; actor: Uid; side: Side; cells: number[]; status: string; rounds: number }
  | { t: 'COOLDOWN'; target: Uid; turns: number }
  | { t: 'SKIP'; actor: Uid; lostSkill?: string }
  | { t: 'DEATH'; target: Uid }
  | { t: 'REVIVE'; target: Uid; hp: number; shield: number; cell: number }
  | { t: 'END'; round: number; winner: Side };
export type EventOf<T extends BattleEvent['t']> = Extract<BattleEvent, { t: T }>;

export interface BattleReport { seed: number; winner: Side; units: UnitInfo[]; events: BattleEvent[] }
export interface BattleResult { report: BattleReport; finalHp: Record<Uid, number> }
