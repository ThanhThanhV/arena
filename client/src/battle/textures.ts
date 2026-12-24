import { Assets, Rectangle, Texture } from 'pixi.js';
import { HERO_LOOKS } from '../data/heroes';

export type Pose = 'idle' | 'windup' | 'attack' | 'recover' | 'hurt';
export type FxName = 'slash' | 'burst' | 'nova' | 'heal';
export type HeroTextures = Record<Pose, Texture>;

const FRAME = 256;
const SHEET: Pose[] = ['windup', 'attack', 'recover', 'hurt'];
const FX_FILES: Record<FxName, string> = { slash: 'vfx_slash_anime', burst: 'vfx_explosion_anime', nova: 'vfx_magic_nova', heal: 'vfx_heal_bloom' };

const heroCache = new Map<string, HeroTextures>();
const fx = {} as Record<FxName, Texture>;

/** Nạp hết ảnh trước khi vào trận để trong trận không phải nạp gì nữa. */
export async function loadTextures(heroIds: string[]): Promise<void> {
  await Promise.all([
    ...new Set(heroIds)].map(loadHero).concat((Object.keys(FX_FILES) as FxName[]).map(loadFx)));
}
export const heroTextures = (id: string): HeroTextures => heroCache.get(id)!;
export const fxTexture = (name: FxName): Texture => fx[name];

async function loadHero(id: string): Promise<void> {
  if (heroCache.has(id)) return;
  const file = `/sprites/${HERO_LOOKS[id].sprite}`;
  const [idle, sheet] = await Promise.all([Assets.load<Texture>(`${file}.png`), Assets.load<Texture>(`${file}_sheet.png`)]);
  const poses = { idle } as HeroTextures;
  SHEET.forEach((pose, i) => { poses[pose] = new Texture({ source: sheet.source, frame: new Rectangle(i * FRAME, 0, FRAME, FRAME) }); });
  heroCache.set(id, poses);
}

/** Ảnh hiệu ứng được đổi sang trắng xám một lần lúc nạp, nhờ đó tô được màu của mọi hệ mà không cần filter. */
async function loadFx(name: FxName): Promise<void> {
  if (fx[name]) return;
  const img = new Image();
  img.src = `/vfx/${FX_FILES[name]}.png`;
  await img.decode();
  const canvas = document.createElement('canvas');
  canvas.width = img.width;
  canvas.height = img.height;
  const g = canvas.getContext('2d')!;
  g.drawImage(img, 0, 0);
  const pixels = g.getImageData(0, 0, canvas.width, canvas.height);
  const d = pixels.data;
  for (let i = 0; i < d.length; i += 4) d[i] = d[i + 1] = d[i + 2] = Math.max(d[i], d[i + 1], d[i + 2]);
  g.putImageData(pixels, 0, 0);
  fx[name] = Texture.from(canvas);
}
