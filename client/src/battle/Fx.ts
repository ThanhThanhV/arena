import { BitmapText, Container, Sprite } from 'pixi.js';
import { easeOut, type Clock } from './Clock';
import { WIDTH, type Point } from './layout';
import { fxTexture, type FxName } from './textures';

interface BurstOptions { size: number; color: number; angle?: number; flip?: boolean; ms?: number }

/** Hiệu ứng và số bay. Dùng lại đối tượng cũ, trong trận không tạo mới liên tục. */
export class Fx {
  readonly root = new Container();
  private readonly glows = new Container();
  private readonly labels = new Container();
  private readonly freeSprites: Sprite[] = [];
  private readonly freeTexts: BitmapText[] = [];

  constructor(private readonly clock: Clock) { this.root.addChild(this.glows, this.labels); }

  private sprite(name: FxName, color: number): Sprite {
    const s = this.freeSprites.pop() ?? this.glows.addChild(new Sprite({ anchor: 0.5, blendMode: 'add' }));
    s.texture = fxTexture(name);
    s.tint = color;
    s.visible = true;
    return s;
  }
  private release(s: Sprite): void { s.visible = false; this.freeSprites.push(s); }

  /** Ánh sáng loé ra rồi tắt, kèm một lõi trắng nhỏ hơn. */
  burst(name: FxName, at: Point, o: BurstOptions): void {
    if (this.clock.isSkipping) return;
    this.flare(name, at, o, o.color, 1);
    this.flare(name, at, o, 0xffffff, 0.4);
    if (name !== 'heal') this.sparks(at, o.color, o.size);
  }
  private flare(name: FxName, at: Point, o: BurstOptions, color: number, part: number): void {
    const s = this.sprite(name, color);
    s.position.copyFrom(at);
    s.angle = o.angle ?? 0;
    const size = (o.size * part) / 256;
    void this.clock.tween(o.ms ?? 320, (t) => {
      const grow = 0.45 + 0.65 * easeOut(t);
      s.scale.set(size * grow * (o.flip ? -1 : 1), size * grow);
      s.alpha = t < 0.35 ? 1 : 1 - (t - 0.35) / 0.65;
    }).then(() => this.release(s));
  }
  private sparks(at: Point, color: number, size: number): void {
    for (let i = 0; i < 5; i++) {
      const s = this.sprite('nova', color), a = Math.random() * Math.PI * 2, far = size * (0.4 + Math.random() * 0.4);
      void this.clock.tween(360, (t) => {
        const k = easeOut(t);
        s.position.set(at.x + Math.cos(a) * far * k, at.y + Math.sin(a) * far * k + 26 * t * t);
        s.scale.set(0.09 * (1 - t));
        s.alpha = 1;
      }).then(() => this.release(s));
    }
  }

  /** Đạn bay từ người bắn tới mục tiêu. */
  async shot(from: Point, to: Point, color: number): Promise<void> {
    if (this.clock.isSkipping) return;
    const s = this.sprite('nova', color);
    s.angle = (Math.atan2(to.y - from.y, to.x - from.x) * 180) / Math.PI;
    s.alpha = 1;
    s.scale.set(0.5, 0.14);
    await this.clock.tween(150, (t) => s.position.set(from.x + (to.x - from.x) * t, from.y + (to.y - from.y) * t));
    this.release(s);
  }

  text(value: string, at: Point, o: { color: number; size: number; rise?: number; ms?: number }): void {
    if (this.clock.isSkipping) return;
    const label = this.freeTexts.pop() ?? this.labels.addChild(new BitmapText({
      text: '', anchor: 0.5, style: { fontFamily: 'Baloo 2', fontSize: 40, fontWeight: '800', fill: 0xffffff, stroke: { color: 0x120d26, width: 8 } },
    }));
    label.text = value;
    label.tint = o.color;
    label.visible = true;
    label.scale.set(o.size / 40);
    const half = label.width / 2 + 6, x = Math.min(WIDTH - half, Math.max(half, at.x));
    void this.clock.tween(o.ms ?? 720, (t) => {
      const pop = t < 0.15 ? 0.6 + (t / 0.15) * 0.6 : 1.2 - Math.min(0.2, (t - 0.15) * 1.5);
      label.scale.set((o.size / 40) * pop);
      label.position.set(x, at.y - (o.rise ?? 34) * easeOut(t));
      label.alpha = t < 0.65 ? 1 : 1 - (t - 0.65) / 0.35;
    }).then(() => { label.visible = false; this.freeTexts.push(label); });
  }
}
