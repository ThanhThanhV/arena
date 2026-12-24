import { Application, Assets, Container, Sprite, type Texture } from 'pixi.js';
import type { BattleReport, GameData, Uid } from '../lib/types';
import { Clock } from './Clock';
import { Director, type Listener } from './Director';
import { Field } from './Field';
import { Fx } from './Fx';
import { HEIGHT, WIDTH } from './layout';
import { loadTextures } from './textures';
import { UnitView } from './UnitView';

/** Có đủ chữ cái thường, chữ có dấu và ăơưđ để trình duyệt nạp hết các phần của font trước khi vẽ. */
const FONT_SAMPLE = 'Aa0ĂăĐđƠơƯưếộ';
const BACKGROUNDS = ['academy_courtyard', 'arcane_spire', 'celestial_ruins'];

export interface StageOptions extends Listener {
  host: HTMLElement;
  report: BattleReport;
  data: GameData;
  onTapUnit(u: UnitView): void;
}

/** Màn hình một trận: dựng cảnh, chạy đạo diễn, dọn dẹp. */
export class Stage {
  readonly clock = new Clock();
  readonly units = new Map<Uid, UnitView>();
  private readonly app = new Application();
  private readonly world = new Container();
  private director!: Director;
  private shakeLeft = 0;
  private closed = false;

  static async open(o: StageOptions): Promise<Stage> {
    const stage = new Stage();
    await stage.build(o);
    return stage;
  }

  private async build(o: StageOptions): Promise<void> {
    const file = `/backgrounds/${BACKGROUNDS[o.report.seed % BACKGROUNDS.length]}.jpg`;
    const [background] = await Promise.all([
      Assets.load<Texture>(file),
      loadTextures(o.report.units.map((u) => u.heroId)),
      document.fonts.load('700 16px "Baloo 2"', FONT_SAMPLE),
      document.fonts.load('800 16px "Baloo 2"', FONT_SAMPLE),
      this.app.init({ resizeTo: o.host, backgroundColor: 0x1b1730, antialias: true, autoDensity: true, resolution: Math.min(2, window.devicePixelRatio) }),
    ]);
    o.host.appendChild(this.app.canvas);

    const field = new Field(this.clock), fx = new Fx(this.clock);
    const people = new Container({ sortableChildren: true });
    const statuses = new Map(o.data.statuses.map((s) => [s.id, s])), elements = new Map(o.data.heroes.map((h) => [h.id, h.element]));
    for (const info of o.report.units) {
      const u = new UnitView(info, elements.get(info.heroId)!, statuses, this.clock);
      u.root.on('pointertap', () => o.onTapUnit(u));
      this.units.set(info.uid, u);
      people.addChild(u.root);
    }
    const back = new Sprite({ texture: background, width: WIDTH, height: HEIGHT, tint: 0xd8d2e6 });
    this.world.addChild(back, field.root, people, fx.root);
    this.app.stage.addChild(this.world);
    this.director = new Director(o.report, o.data, { clock: this.clock, units: this.units, fx, field, shake: (s) => { this.shakeLeft = Math.max(this.shakeLeft, s); } }, o);

    this.app.ticker.add((t) => {
      // Khung hình dài bất thường, ví dụ vừa quay lại tab, không làm trận nhảy cóc
      const dt = this.clock.tick(Math.min(50, t.deltaMS));
      for (const u of this.units.values()) u.update(dt);
      this.frame(dt);
    });
  }

  private frame(dt: number): void {
    const { width, height } = this.app.screen, scale = Math.min(width / WIDTH, height / HEIGHT);
    this.shakeLeft = Math.max(0, this.shakeLeft - dt * 0.035);
    const s = this.clock.isSkipping ? 0 : this.shakeLeft;
    this.world.scale.set(scale);
    this.world.position.set((width - WIDTH * scale) / 2 + (Math.random() - 0.5) * s * scale, (height - HEIGHT * scale) / 2 + (Math.random() - 0.5) * s * scale);
  }

  play(): Promise<void> { return this.director.run(); }

  close(): void {
    if (this.closed) return;
    this.closed = true;
    this.clock.stop();
    this.app.destroy({ removeView: true }, { children: true });
  }
}
