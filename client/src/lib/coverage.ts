import { MOVES } from '../data/labels';
import type { BattleEvent, GameData } from './types';

/** Ghi lại cơ chế nào đã xuất hiện từ lúc mở trang, để biết còn gì chưa thử. */
export class Coverage {
  private readonly seen = new Set<string>();
  readonly all: { id: string; name: string }[];

  constructor(data: GameData) {
    this.all = [
      ...data.statuses.map((s) => ({ id: s.id, name: s.name })),
      ...Object.entries(MOVES).map(([id, name]) => ({ id: `move:${id}`, name })),
      ...data.elements.combos.map((c) => ({ id: `combo:${c.id}`, name: `Combo ${c.name}` })),
    ];
  }
  record(events: BattleEvent[]): void {
    for (const e of events) {
      if (e.t === 'STATUS_ADD' || e.t === 'DOT') this.seen.add(e.status);
      if (e.t === 'MOVE') this.seen.add(`move:${e.by}`);
      if (e.t === 'COMBO') this.seen.add(`combo:${e.combo}`);
    }
  }
  missing(): string[] { return this.all.filter((m) => !this.seen.has(m.id)).map((m) => m.name); }
}
