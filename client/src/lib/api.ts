import type { BattleResult, GameData, Lineup } from './types';

async function call<T>(path: string, init?: RequestInit): Promise<T> {
  let r: Response;
  try {
    r = await fetch(path, init);
  } catch {
    throw new Error('Không kết nối được server. Chạy lại run-lab.ps1 rồi tải lại trang.');
  }
  if (!r.ok) throw new Error(await r.text());
  return r.json() as Promise<T>;
}

export const loadGameData = () => call<GameData>('/api/data');
export const fight = (lineup: Lineup) => call<BattleResult>('/api/battle', { method: 'POST', body: JSON.stringify(lineup) });
