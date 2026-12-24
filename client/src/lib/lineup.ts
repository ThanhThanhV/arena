import type { Lineup, Slot } from './types';

export const TEAM_SIZE = 5;
/** Đội hình trên màn xếp quân: 9 ô, ô trống là null. */
export type Board = (string | null)[];

export const emptyBoard = (): Board => Array<string | null>(9).fill(null);
export const count = (b: Board) => b.filter(Boolean).length;
const slots = (b: Board, level: number): Slot[] => b.flatMap((hero, cell) => (hero ? [{ hero, cell, level }] : []));
export const toLineup = (mine: Board, foes: Board, level: number, seed: number): Lineup => ({ attackers: slots(mine, level), defenders: slots(foes, level), seed });
export const randomSeed = () => Math.floor(Math.random() * 1_000_000);

function shuffled<T>(list: T[]): T[] {
  const a = [...list];
  for (let i = a.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [a[i], a[j]] = [a[j], a[i]];
  }
  return a;
}
/** Chia tướng ngẫu nhiên thành hai đội, không trùng khi còn đủ người. */
export function randomBoards(heroes: string[]): [Board, Board] {
  const pool = shuffled(heroes);
  const build = (from: number) => {
    const b = emptyBoard();
    shuffled([...b.keys()]).slice(0, TEAM_SIZE).forEach((cell, i) => { b[cell] = pool[(from + i) % pool.length]; });
    return b;
  };
  return [build(0), build(TEAM_SIZE)];
}
