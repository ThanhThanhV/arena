import { Container, Sprite } from 'pixi.js';
import type { Clock } from './Clock';
import { easeOut } from './Clock';
import { heroTextures, type HeroTextures, type Pose } from './textures';

/**
 * Hình của một tướng. Đạo diễn chỉ gọi qua interface này, nên sau này đổi sang Spine
 * thì viết thêm một class và sửa createHeroView, không đụng tới phần còn lại.
 */
export interface HeroView {
  readonly root: Container;
  pose(pose: Pose): void;
  /** Nháy khi trúng đòn. */
  flash(): void;
  fall(): Promise<void>;
  rise(): void;
  update(dt: number): void;
}

export const createHeroView = (heroId: string, facingRight: boolean, clock: Clock): HeroView => new SheetHeroView(heroTextures(heroId), facingRight, clock);

const SCALE = 0.56;
/** Ảnh 256×256, chân chạm đất ở y = 250. */
const FEET = 250 / 256;

class SheetHeroView implements HeroView {
  readonly root = new Container();
  private readonly body: Sprite;
  private readonly glow: Sprite;
  private current: Pose = 'idle';
  private time = Math.random() * 2000;
  private pop = 0;
  private flashLeft = 0;
  private fallen = false;

  constructor(private readonly textures: HeroTextures, facingRight: boolean, private readonly clock: Clock) {
    this.body = this.layer();
    this.glow = this.layer();
    this.glow.blendMode = 'add';
    this.glow.alpha = 0;
    this.root.scale.x = facingRight ? 1 : -1;
  }

  private layer(): Sprite {
    const s = new Sprite({ texture: this.textures.idle, anchor: { x: 0.5, y: FEET }, scale: SCALE });
    this.root.addChild(s);
    return s;
  }

  pose(pose: Pose): void {
    if (pose === this.current || this.fallen) return;
    this.current = pose;
    this.body.texture = this.glow.texture = this.textures[pose];
    this.pop = 1;
  }

  flash(): void { this.flashLeft = 140; }

  async fall(): Promise<void> {
    this.pose('hurt');
    this.fallen = true;
    await this.clock.tween(380, (t) => { this.root.angle = -70 * t * this.root.scale.x; this.root.alpha = 1 - t; }, easeOut);
  }
  rise(): void {
    this.fallen = false;
    this.root.angle = 0;
    this.root.alpha = 1;
    this.pose('idle');
  }

  update(dt: number): void {
    this.time += dt;
    this.pop = Math.max(0, this.pop - dt / 130);
    this.flashLeft = Math.max(0, this.flashLeft - dt);
    const breath = this.current === 'idle' ? Math.sin(this.time / 330) * 0.018 : 0;
    // Đổi dáng thì co giãn nhẹ để mắt không thấy ảnh nhảy
    const stretch = this.pop * (this.current === 'windup' ? -0.07 : 0.07);
    for (const s of [this.body, this.glow]) s.scale.set(SCALE * (1 - breath + stretch), SCALE * (1 + breath - stretch));
    this.glow.alpha = this.flashLeft / 140;
  }
}
