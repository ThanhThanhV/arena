import { HERO_LOOKS, skillName } from '../data/heroes';
import { BUFF_COLOR, DEBUFF_COLOR, ELEMENTS, LOUD_STATUSES, MOVES } from '../data/labels';
import type { BattleEvent, BattleReport, EventOf, GameData, Uid } from '../lib/types';
import { easeIn, easeInOut, easeOut, type Clock } from './Clock';
import type { Field } from './Field';
import type { Fx } from './Fx';
import type { Point } from './layout';
import type { UnitView } from './UnitView';

export interface Scene {
  clock: Clock;
  units: Map<Uid, UnitView>;
  fx: Fx;
  field: Field;
  shake(strength: number): void;
}
export interface Listener {
  /** Gọi đúng lúc sự kiện hiện ra trên màn hình. */
  onEvent(e: BattleEvent): void;
}

/** Những sự kiện tự mở một nhịp mới; các sự kiện còn lại là hệ quả của CAST đứng trước. */
const OPENERS = new Set<BattleEvent['t']>(['ROUND', 'CAST', 'SKIP', 'DOT', 'MOVE_RESET', 'END']);
const TEXT = { damage: 0xffffff, crit: 0xffcf4a, heal: 0x86f0a4, dot: 0xff9a7a, shield: 0xbfe6ff, note: 0xe8e2ff };

/** Đổi biên bản thành hoạt cảnh. Không tính luật: máu, khiên, vị trí đều lấy từ sự kiện. */
export class Director {
  private readonly elements: Map<string, string>;
  private readonly texts = new Map<Uid, number>();

  constructor(private readonly report: BattleReport, private readonly data: GameData, private readonly scene: Scene, private readonly listener: Listener) {
    this.elements = new Map(data.heroes.map((h) => [h.id, h.element]));
  }

  async run(): Promise<void> {
    const { events } = this.report;
    for (let i = 0; i < events.length;) {
      const first = events[i];
      let end = i + 1;
      if (first.t === 'CAST') while (end < events.length && !OPENERS.has(events[end].t)) end++;
      else if (first.t === 'DOT' || first.t === 'MOVE_RESET') while (end < events.length && (events[end].t === first.t || !OPENERS.has(events[end].t))) end++;
      const beat = events.slice(i, end);
      if (first.t === 'CAST') await this.cast(first, beat.slice(1));
      else await this.simple(first, beat);
      i = end;
    }
  }

  // ---------------------------------------------------------------- nhịp không phải chiêu

  private async simple(first: BattleEvent, beat: BattleEvent[]): Promise<void> {
    const { clock, field } = this.scene;
    switch (first.t) {
      case 'ROUND':
        field.nextRound();
        for (const u of this.scene.units.values()) u.nextRound();
        this.listener.onEvent(first);
        await clock.wait(380);
        break;
      case 'SKIP':
        this.listener.onEvent(first);
        this.say(first.actor, first.lostSkill ? 'Mất lượt, lỡ chiêu' : 'Mất lượt', DEBUFF_COLOR, 20);
        await clock.wait(460);
        break;
      default:
        await this.results(beat);
        await clock.wait(first.t === 'END' ? 600 : 320);
    }
  }

  // ---------------------------------------------------------------- tung chiêu

  private async cast(e: EventOf<'CAST'>, results: BattleEvent[]): Promise<void> {
    const { clock, field, fx } = this.scene;
    const actor = this.unit(e.actor), look = HERO_LOOKS[actor.info.heroId];
    const color = this.color(actor), atAttacker = e.side === 'ATTACKER', onEnemy = atAttacker !== actor.attacker;
    const isSkill = e.skill !== 'basic', big = isSkill && !e.passive;
    this.listener.onEvent(e);
    if (isSkill) this.say(e.actor, skillName(actor.info.heroId, e.skill), color, big ? 25 : 17);
    field.aim(atAttacker, e.cells, color);
    if (!actor.alive) { await this.results(results); await clock.wait(200); return; }

    actor.hero.pose('windup');
    actor.root.zIndex = 5000;
    if (big) fx.burst('nova', chest(actor), { size: 130, color, ms: 420 });
    await clock.wait(big ? 300 : e.passive ? 130 : 170);

    const targets = e.targets.map((uid) => this.unit(uid)), melee = onEnemy && look.attack === 'melee' && targets.length > 0;
    if (melee) await this.slide(actor, this.beside(actor, targets), 130);
    actor.hero.pose('attack');
    if (onEnemy && look.attack === 'shoot') await Promise.all(targets.map((t) => fx.shot(chest(actor), chest(t), color)));
    if (onEnemy) this.impact(actor, targets, color, big);
    await this.results(results);
    await clock.wait(big ? 260 : 150);

    if (!actor.alive) return;
    actor.hero.pose('recover');
    if (melee) await this.slide(actor, actor.home(), 150);
    else await clock.wait(90);
    actor.hero.pose('idle');
    actor.place(actor.home());
  }

  private impact(actor: UnitView, targets: UnitView[], color: number, big: boolean): void {
    const { hit } = HERO_LOOKS[actor.info.heroId];
    for (const t of targets) this.scene.fx.burst(hit, chest(t), { size: big ? 185 : 130, color, flip: !actor.attacker, angle: hit === 'slash' ? -15 + Math.random() * 30 : Math.random() * 360 });
    if (big && targets.length > 0) this.scene.shake(targets.length > 2 ? 9 : 5);
  }

  /** Chỗ đứng để đánh: trước mặt nhóm mục tiêu. */
  private beside(actor: UnitView, targets: UnitView[]): Point {
    const homes = targets.map((t) => t.home()), side = actor.attacker ? -1 : 1;
    const x = actor.attacker ? Math.min(...homes.map((p) => p.x)) : Math.max(...homes.map((p) => p.x));
    return { x: x + side * 62, y: homes.reduce((s, p) => s + p.y, 0) / homes.length + 1 };
  }

  private slide(u: UnitView, to: Point, ms: number): Promise<void> {
    const from = { x: u.root.x, y: u.root.y };
    return this.scene.clock.tween(ms, (t) => u.root.position.set(from.x + (to.x - from.x) * t, from.y + (to.y - from.y) * t), easeInOut);
  }

  // ---------------------------------------------------------------- hệ quả

  /**
   * Nhiều mục tiêu trúng đòn cùng lúc, nhiều đòn vào một mục tiêu thì nối nhau. Thứ tự sự kiện của từng tướng
   * luôn giữ nguyên nên trạng thái cuối khớp biên bản.
   */
  private async results(events: BattleEvent[]): Promise<void> {
    const hits = new Map<Uid, number>(), waves: BattleEvent[][] = [], running: Promise<void>[] = [];
    for (const e of events) {
      const uid = 'target' in e ? e.target : '';
      if (e.t === 'HIT' && e.kind === 'HIT') hits.set(uid, (hits.get(uid) ?? 0) + 1);
      (waves[Math.max(0, (hits.get(uid) ?? 0) - 1)] ??= []).push(e);
    }
    for (let i = 0; i < waves.length; i++) {
      if (i > 0) await this.scene.clock.wait(120);
      for (const e of waves[i] ?? []) {
        this.listener.onEvent(e);
        const p = this.apply(e);
        if (p) running.push(p);
      }
    }
    await Promise.all(running);
  }

  private apply(e: BattleEvent): Promise<void> | void {
    const { fx, field } = this.scene;
    switch (e.t) {
      case 'HIT': {
        const u = this.unit(e.target);
        u.setHp(e.hp, e.shield);
        this.number(e.target, `${e.damage}${e.crit ? '!' : ''}`, e.crit ? TEXT.crit : TEXT.damage, e.crit ? 34 : e.kind === 'HIT' ? 26 : 20);
        if (e.kind !== 'HIT') fx.burst('nova', chest(u), { size: 90, color: this.color(this.unit(e.actor)) });
        return void this.recoil(u);
      }
      case 'DOT': {
        const u = this.unit(e.target);
        u.setHp(e.hp, e.shield);
        this.number(e.target, `${e.damage}`, TEXT.dot, 21);
        if (e.from === 'EXPIRE') { fx.burst('burst', chest(u), { size: 190, color: 0xffb15c }); this.scene.shake(5); }
        return void this.recoil(u);
      }
      case 'HEAL': {
        const u = this.unit(e.target);
        u.setHp(e.hp, e.shield);
        this.number(e.target, `+${e.amount}`, TEXT.heal, 23);
        fx.burst('heal', chest(u), { size: 130, color: TEXT.heal, ms: 460 });
        return;
      }
      case 'SHIELD': {
        const u = this.unit(e.target);
        u.setHp(e.hp, e.shield);
        if (e.shield > 0) fx.burst('heal', chest(u), { size: 140, color: TEXT.shield, ms: 420 });
        return;
      }
      case 'STATUS_ADD': {
        this.unit(e.target).setStatus(e.status, { id: e.status, rounds: e.rounds, stacks: e.stacks });
        const def = this.data.statuses.find((s) => s.id === e.status)!;
        if (LOUD_STATUSES.has(e.status)) this.say(e.target, def.name, def.kind === 'BUFF' ? BUFF_COLOR : DEBUFF_COLOR, 18);
        return;
      }
      case 'STATUS_REMOVE': return this.unit(e.target).setStatus(e.status, null);
      case 'RESIST': return this.say(e.target, 'Miễn nhiễm', TEXT.note, 17);
      case 'MARK': return this.unit(e.target).setMark(e.rounds > 0 ? e.element : null);
      case 'COMBO': {
        const u = this.unit(e.target), color = this.color(this.unit(e.actor));
        u.setMark(null);
        this.say(e.target, `${this.data.elements.combos.find((c) => c.id === e.combo)!.name}!`, color, 28);
        fx.burst('burst', chest(u), { size: 240, color, ms: 480 });
        return this.scene.shake(7);
      }
      case 'MOVE': {
        const u = this.unit(e.target);
        u.cell = e.to;
        this.say(e.target, MOVES[e.by], TEXT.note, 15);
        return this.relocate(u);
      }
      case 'MOVE_RESET': {
        const u = this.unit(e.target), other = e.swappedWith ? this.unit(e.swappedWith) : null;
        u.cell = e.to;
        if (!other) return this.relocate(u);
        other.cell = e.from;
        return Promise.all([this.relocate(u), this.relocate(other)]).then(() => {});
      }
      case 'GROUND': return field.cover(e.side === 'ATTACKER', e.cells, e.status, e.rounds);
      case 'COOLDOWN': return this.say(e.target, e.turns > 0 ? 'Lùi chiêu' : 'Sớm chiêu', e.turns > 0 ? DEBUFF_COLOR : BUFF_COLOR, 17);
      case 'DEATH': return this.unit(e.target).die();
      case 'REVIVE': {
        const u = this.unit(e.target);
        u.revive(e.hp, e.shield, e.cell);
        this.say(e.target, 'Hồi sinh', TEXT.heal, 24);
        return fx.burst('heal', chest(u), { size: 220, color: TEXT.heal, ms: 600 });
      }
      default: return;
    }
  }

  private async relocate(u: UnitView): Promise<void> {
    const to = u.home(), from = { x: u.root.x, y: u.root.y };
    await this.scene.clock.tween(260, (t) => {
      u.place({ x: from.x + (to.x - from.x) * t, y: from.y + (to.y - from.y) * t });
      u.hero.root.y = -26 * Math.sin(Math.PI * t);
    }, easeInOut);
  }

  private async recoil(u: UnitView): Promise<void> {
    if (!u.alive) return;
    const back = u.attacker ? -9 : 9, { clock } = this.scene;
    u.hero.flash();
    u.hero.pose('hurt');
    await clock.tween(70, (t) => { u.hero.root.x = back * t; }, easeOut);
    await clock.tween(170, (t) => { u.hero.root.x = back * (1 - t); }, easeIn);
    u.hero.pose('idle');
  }

  // ---------------------------------------------------------------- tiện ích

  private unit(uid: Uid): UnitView { return this.scene.units.get(uid)!; }
  private color(u: UnitView): number { return ELEMENTS[this.elements.get(u.info.heroId)!].color; }

  /** Số bay xếp so le để không đè nhau. */
  private number(uid: Uid, value: string, color: number, size: number): void {
    const u = this.unit(uid), n = (this.texts.get(uid) ?? 0) + 1;
    this.texts.set(uid, n);
    this.scene.fx.text(value, { x: u.root.x + ((n % 3) - 1) * 24, y: u.root.y - 92 - (n % 2) * 18 }, { color, size });
  }
  private say(uid: Uid, value: string, color: number, size: number): void {
    const u = this.unit(uid);
    // Hàng giữa cao hơn một chút để chữ của hai người đứng cạnh không đè nhau
    const lift = Math.floor(u.cell / 3) === 1 ? 24 : 0;
    this.scene.fx.text(value, { x: u.root.x, y: u.root.y - 178 - lift }, { color: lighten(color), size, rise: 16, ms: 900 });
  }
}

const chest = (u: UnitView): Point => ({ x: u.root.x, y: u.root.y - 58 });

/** Kéo màu về phía trắng để chữ đọc được trên nền tối. */
function lighten(color: number): number {
  const mix = (shift: number) => Math.round(((color >> shift) & 255) * 0.6 + 255 * 0.4) << shift;
  return mix(16) | mix(8) | mix(0);
}
