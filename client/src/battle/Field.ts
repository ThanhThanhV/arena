import { Container, Graphics } from 'pixi.js';
import type { Clock } from './Clock';
import { cellPoint } from './layout';

const GROUND_COLORS: Record<string, number> = { BURN: 0xff7a45, POISON: 0x8be04e, BLEED: 0xe0384f };
const key = (attacker: boolean, cell: number) => `${attacker}:${cell}`;

/** Các ô trên sân: viền ô, vùng chiêu đang nhắm, ô bị phủ hiệu ứng. */
export class Field {
  readonly root = new Container();
  private readonly covers = new Map<string, { view: Graphics; rounds: number }>();

  constructor(private readonly clock: Clock) {
    const grid = new Graphics();
    for (const side of [true, false]) for (let c = 0; c < 9; c++) {
      const p = cellPoint(side, c);
      grid.ellipse(p.x, p.y, 38, 13);
    }
    this.root.addChild(grid.fill({ color: 0x0d0a1c, alpha: 0.18 }).stroke({ color: 0xffffff, width: 1, alpha: 0.28 }));
  }

  /** Sáng các ô nằm trong vùng chiêu. */
  aim(attacker: boolean, cells: number[], color: number): void {
    if (this.clock.isSkipping) return;
    const g = this.root.addChild(new Graphics());
    for (const c of cells) { const p = cellPoint(attacker, c); g.ellipse(p.x, p.y, 40, 14); }
    g.fill({ color, alpha: 0.4 }).stroke({ color, width: 2.5 });
    void this.clock.tween(620, (t) => { g.alpha = t < 0.2 ? t / 0.2 : 1 - (t - 0.2) / 0.8; }).then(() => g.destroy());
  }

  cover(attacker: boolean, cells: number[], status: string, rounds: number): void {
    for (const c of cells) {
      this.covers.get(key(attacker, c))?.view.destroy();
      const p = cellPoint(attacker, c), color = GROUND_COLORS[status] ?? 0xffffff;
      const view = new Graphics().ellipse(p.x, p.y, 40, 14).fill({ color, alpha: 0.5 }).ellipse(p.x, p.y, 27, 9).fill({ color, alpha: 0.55 });
      this.root.addChild(view);
      this.covers.set(key(attacker, c), { view, rounds });
    }
  }
  /** Gọi khi sang hiệp mới. */
  nextRound(): void {
    for (const [k, c] of this.covers) if (--c.rounds <= 0) { c.view.destroy(); this.covers.delete(k); }
  }
}
