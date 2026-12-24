export type Ease = (t: number) => number;
export const linear: Ease = (t) => t;
export const easeOut: Ease = (t) => 1 - (1 - t) ** 3;
export const easeIn: Ease = (t) => t * t * t;
export const easeInOut: Ease = (t) => (t < 0.5 ? 4 * t * t * t : 1 - (-2 * t + 2) ** 3 / 2);

interface Tween { elapsed: number; duration: number; step: (t: number) => void; done: () => void }

/** Đồng hồ duy nhất của trận. Tạm dừng, đổi tốc độ và bỏ qua chỉ tác động vào đây. */
export class Clock {
  speed = 1;
  paused = false;
  private tweens: Tween[] = [];
  private skipping = false;
  private stopped = false;

  /** Thời gian trận đã trôi trong khung hình này, tính bằng ms. */
  tick(deltaMs: number): number {
    if (this.paused || this.stopped) return 0;
    const dt = deltaMs * this.speed;
    for (const w of [...this.tweens]) {
      w.elapsed += dt;
      w.step(Math.min(1, w.elapsed / w.duration));
      if (w.elapsed >= w.duration) this.finish(w);
    }
    return dt;
  }

  /** step nhận tiến độ từ 0 tới 1, luôn được gọi với 1 ở cuối. */
  tween(duration: number, step: (t: number) => void, ease: Ease = linear): Promise<void> {
    if (this.stopped) return new Promise(() => {});
    if (this.skipping) { step(1); return Promise.resolve(); }
    step(0);
    return new Promise((done) => this.tweens.push({ elapsed: 0, duration, step: (t) => step(ease(t)), done }));
  }
  wait(ms: number): Promise<void> { return this.tween(ms, () => {}); }

  get isSkipping(): boolean { return this.skipping; }

  /** Mọi hoạt cảnh đang và sắp chạy nhảy thẳng tới cuối, nên kết quả luôn giống như xem hết. */
  skip(): void {
    this.skipping = true;
    this.paused = false;
    for (const w of [...this.tweens]) { w.step(1); this.finish(w); }
  }
  /** Rời trận: không chạy gì thêm. */
  stop(): void { this.stopped = true; this.tweens = []; }

  private finish(w: Tween): void {
    this.tweens = this.tweens.filter((x) => x !== w);
    w.done();
  }
}
