import type { BattleResult, GameData, Lineup } from './types';

async function call<T>(path: string, init?: RequestInit): Promise<T> {
  let r: Response;
  try {
    r = await fetch(path, init);
  } catch {
    throw new Error('Không kết nối được server. Chạy lại server rồi tải lại trang.');
  }
  if (!r.ok) throw new Error(await r.text());
  return r.json() as Promise<T>;
}

export const loadGameData = () => call<GameData>('/api/data');
export const fight = (lineup: Lineup) => call<BattleResult>('/api/battle', {
  method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(lineup),
});
