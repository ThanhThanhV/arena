import { BitmapText, Container, Graphics } from 'pixi.js';
import { BUFF_COLOR, DEBUFF_COLOR, ELEMENTS, STATUS_ICONS } from '../data/labels';
import type { StatusDef, UnitInfo } from '../lib/types';
import type { Clock } from './Clock';
import { createHeroView, type HeroView } from './HeroView';
import { cellPoint, type Point } from './layout';

const BAR = 74;
/** Bề ngang dành cho ô "+n". */
const MORE = 20;
const HEAD = -152;

export interface LiveStatus { id: string; rounds: number; stacks: number }

/** Một tướng trên sân: hình, thanh máu, buff, dấu hệ. Giữ trạng thái đúng như biên bản. */
export class UnitView {
  readonly root = new Container();
  readonly hero: HeroView;
  readonly attacker: boolean;
  readonly statuses = new Map<string, LiveStatus>();
  cell: number;
  hp: number;
  shield = 0;
  mark: string | null = null;
  alive = true;

  private readonly ring = new Graphics();
  private readonly hud = new Container();
  private readonly bars = new Graphics();
  private readonly markDot = new Graphics();
  private readonly chips = new Container();
  private shownHp: number;
  private dirty = true;

  constructor(readonly info: UnitInfo, element: string, private readonly defs: Map<string, StatusDef>, clock: Clock) {
    this.attacker = info.uid.startsWith('A');
    this.cell = info.cell;
    this.hp = this.shownHp = info.hp;
    this.hero = createHeroView(info.heroId, this.attacker, clock);
    this.ring.ellipse(0, 0, 40, 12).fill({ color: 0x0d0a1c, alpha: 0.45 }).stroke({ color: ELEMENTS[element].color, width: 2, alpha: 0.75 });
    this.hud.y = HEAD;
    this.hud.addChild(this.bars, this.markDot, this.chips);
    this.chips.position.set(-BAR / 2, -20);
    this.markDot.position.set(-BAR / 2 - 9, 5);
    this.root.addChild(this.ring, this.hero.root, this.hud);
    this.root.eventMode = 'static';
    this.root.cursor = 'pointer';
    this.root.hitArea = { contains: (x, y) => this.alive && Math.abs(x) < 42 && y > -140 && y < 14 };
    this.place(this.home());
  }

  home(): Point { return cellPoint(this.attacker, this.cell); }
  place(p: Point): void {
    this.root.position.set(p.x, p.y);
    this.root.zIndex = p.y;
  }

  setHp(hp: number, shield: number): void { this.hp = hp; this.shield = shield; this.dirty = true; }

  setStatus(id: string, live: LiveStatus | null): void {
    if (live) this.statuses.set(id, live);
    else this.statuses.delete(id);
    this.drawChips();
    this.hero.root.alpha = this.statuses.has('STEALTH') ? 0.5 : 1;
  }

  /** Sang hiệp mới, mọi buff bớt một hiệp. Hết hạn thì server báo riêng. */
  nextRound(): void { for (const s of this.statuses.values()) s.rounds--; }

  setMark(element: string | null): void {
    this.mark = element;
    this.markDot.clear();
    if (element) this.markDot.poly([0, -7, 6, 0, 0, 7, -6, 0]).fill(ELEMENTS[element].color).stroke({ color: 0xffffff, width: 1.5 });
  }

  die(): Promise<void> {
    this.alive = false;
    this.hp = this.shield = 0;
    this.statuses.clear();
    this.setMark(null);
    this.hud.visible = this.ring.visible = false;
    return this.hero.fall();
  }
  revive(hp: number, shield: number, cell: number): void {
    this.alive = true;
    this.cell = cell;
    this.shownHp = 0;
    this.setHp(hp, shield);
    this.drawChips();
    this.hud.visible = this.ring.visible = true;
    this.hero.rise();
    this.place(this.home());
  }

  update(dt: number): void {
    this.hero.update(dt);
    if (this.shownHp !== this.hp) {
      const gap = this.hp - this.shownHp;
      this.shownHp = Math.abs(gap) < 1 ? this.hp : this.shownHp + gap * Math.min(1, dt / 140);
      this.dirty = true;
    }
    if (this.dirty) this.drawBars();
  }

  private drawBars(): void {
    this.dirty = false;
    const { maxHp } = this.info;
    // Khiên vượt quá máu tối đa thì co cả thanh lại cho vừa
    const full = Math.max(maxHp, this.hp + this.shield), w = (v: number) => (BAR * v) / full;
    const color = this.attacker ? 0x5fd98a : 0xf0616d;
    const g = this.bars.clear().roundRect(-BAR / 2 - 2, 0, BAR + 4, 11, 4).fill({ color: 0x0d0a1c, alpha: 0.85 });
    if (this.shownHp > this.hp) g.rect(-BAR / 2, 2, w(this.shownHp), 7).fill(0xfff1c9);
    if (this.hp > 0) g.rect(-BAR / 2, 2, w(Math.min(this.hp, this.shownHp)), 7).fill(color);
    if (this.shield > 0) g.rect(-BAR / 2 + w(this.hp), 2, w(this.shield), 7).fill(0xbfe6ff);
  }

  /** Chỉ hiện những buff mới nhất vừa bề ngang thanh máu; số còn lại gộp thành "+n". */
  private drawChips(): void {
    for (const c of this.chips.removeChildren()) c.destroy({ children: true });
    const queue = [...this.statuses.values()].reverse(), shown: Container[] = [];
    let used = 0;
    while (queue.length > 0) {
      const s = queue[0], def = this.defs.get(s.id)!;
      const text = (STATUS_ICONS[s.id] ?? def.name.slice(0, 2)) + (s.stacks > 1 ? s.stacks : '');
      const chip = this.chip(text, def.kind === 'BUFF' ? BUFF_COLOR : DEBUFF_COLOR);
      if (used + chip.width > BAR - (queue.length > 1 ? MORE : 0)) { chip.destroy({ children: true }); break; }
      used += chip.width + 1;
      shown.push(chip);
      queue.shift();
    }
    if (queue.length > 0) shown.push(this.chip(`+${queue.length}`, 0x4a4468));
    let x = 0;
    for (const c of shown.reverse()) { c.x = x; x += c.width + 1; this.chips.addChild(c); }
  }
  private chip(text: string, color: number): Container {
    const label = new BitmapText({ text, style: { fontFamily: 'Baloo 2', fontSize: 12, fontWeight: '700', fill: 0xffffff } });
    const box = new Graphics().roundRect(0, 0, label.width + 5, 15, 3).fill(color);
    label.position.set(2.5, (15 - label.height) / 2);
    return new Container({ children: [box, label] });
  }
}
