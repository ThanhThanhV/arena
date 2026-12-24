<script lang="ts">
  import { ELEMENTS, hex } from '../data/labels';
  import { SAMPLES } from '../data/samples';
  import { TEAM_SIZE, count, emptyBoard, randomBoards, type Board } from '../lib/lineup';
  import type { GameData } from '../lib/types';
  import Avatar from './Avatar.svelte';
  import HeroInfo from './HeroInfo.svelte';

  interface Props { data: GameData; mine: Board; foes: Board; level: number; busy: boolean; onFight(seed?: number): void }
  let { data, mine = $bindable(), foes = $bindable(), level = $bindable(), busy, onFight }: Props = $props();

  type Side = 'mine' | 'foes';
  /** Đang cầm tướng nào; from là ô đang đứng nếu lấy từ trên sân. */
  let picked = $state<{ hero: string; from?: { side: Side; cell: number } }>();

  const heroes = $derived(new Map(data.heroes.map((h) => [h.id, h])));
  const shown = $derived(heroes.get(picked?.hero ?? data.heroes[0].id)!);
  const ready = $derived(count(mine) > 0 && count(foes) > 0);
  const color = (id: string) => hex(ELEMENTS[heroes.get(id)!.element].color);
  const board = (s: Side) => (s === 'mine' ? mine : foes);
  /** Vẽ đúng hướng trong trận: hàng trước của hai đội quay vào nhau. */
  const cellsOf = (s: Side) => [0, 1, 2].flatMap((lane) => (s === 'mine' ? [6, 3, 0] : [0, 3, 6]).map((row) => row + lane));

  function tap(side: Side, cell: number) {
    const b = board(side), here = b[cell];
    if (picked?.from) {
      const { side: s, cell: c } = picked.from;
      if (s === side && c === cell) { picked = undefined; return; }
      if (!here && s !== side && count(b) >= TEAM_SIZE) return;
      board(s)[c] = here;
      b[cell] = picked.hero;
      picked = undefined;
    } else if (picked && (here || count(b) < TEAM_SIZE)) {
      b[cell] = picked.hero;
    } else if (here) {
      picked = { hero: here, from: { side, cell } };
    }
  }
  function remove() {
    if (picked?.from) board(picked.from.side)[picked.from.cell] = null;
    picked = undefined;
  }
  function random() { [mine, foes] = randomBoards(data.heroes.map((h) => h.id)); picked = undefined; }
  function clear() { mine = emptyBoard(); foes = emptyBoard(); picked = undefined; }
  function sample(i: number) {
    ({ mine, foes, level } = structuredClone(SAMPLES[i]));
    onFight(SAMPLES[i].seed);
  }
</script>

<div class="setup">
  <div class="field">
    {#each ['mine', 'foes'] as const as side (side)}
      <section class={side}>
        <h2>{side === 'mine' ? 'Đội mình' : 'Đội địch'} <small>{count(board(side))}/{TEAM_SIZE}</small></h2>
        <div class="grid">
          {#each cellsOf(side).map((cell) => ({ cell, hero: board(side)[cell] })) as { cell, hero } (cell)}
            <button class={['cell', { held: picked?.from?.side === side && picked.from.cell === cell, open: picked && !hero }]}
              aria-label="Ô {cell + 1}, {hero ? heroes.get(hero)!.name : 'trống'}" onclick={() => tap(side, cell)} style:--c={hero ? color(hero) : null}>
              {#if hero}<Avatar id={hero} />{/if}
            </button>
          {/each}
        </div>
      </section>
    {/each}
  </div>
  <p class="hint">
    {#if picked?.from}Chọn ô mới để chuyển chỗ, hoặc <button class="link" onclick={remove}>bỏ {heroes.get(picked.hero)!.name} ra</button>
    {:else if picked}Chọn ô trên sân để đặt {heroes.get(picked.hero)!.name}
    {:else}Chọn tướng bên dưới rồi chọn ô. Hai hàng sát nhau là hàng trước.{/if}
  </p>

  <div class="samples">
    <h3>Xem nhanh</h3>
    {#each SAMPLES as s, i (s.seed)}<button class="btn" disabled={busy} onclick={() => sample(i)}>{s.name}</button>{/each}
  </div>

  <div class="roster">
    {#each data.heroes as h (h.id)}
      <button class={['card', { on: picked?.hero === h.id && !picked.from }]} aria-pressed={picked?.hero === h.id} style:--c={color(h.id)}
        onclick={() => { picked = picked?.hero === h.id && !picked.from ? undefined : { hero: h.id }; }}>
        <Avatar id={h.id} /><span>{h.name}</span>
      </button>
    {/each}
  </div>

  <HeroInfo hero={shown} {data} />
</div>

<footer>
  <button class="btn" onclick={random}>Ngẫu nhiên</button>
  <button class="btn" onclick={clear}>Xóa</button>
  <label>Cấp <input type="number" min="1" max="200" bind:value={level} /></label>
  <button class="btn main" disabled={!ready || busy} onclick={() => onFight()}>Đấu</button>
</footer>

<style>
  .setup { display: grid; gap: 12px; padding: 14px 14px 92px; }
  .field { display: grid; grid-template-columns: 1fr 1fr; gap: 14px; padding: 12px; border-radius: 18px;
    background: linear-gradient(#1b173099, #1b173066), url(/backgrounds/academy_courtyard.jpg) 50% 88% / cover; }
  h2 { font-size: 16px; font-weight: 700; margin-bottom: 6px; }
  .foes h2 { text-align: right; }
  small { color: var(--soft); font-weight: 500; }
  .grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 5px; }
  .cell { aspect-ratio: 1; border-radius: 12px; overflow: hidden; background: #0d0a1c88; border: 2px solid #ffffff30; }
  .cell[style*='--c'] { border-color: var(--c); }
  .cell.open { border-color: var(--rune); border-style: dashed; }
  .cell.held { outline: 3px solid var(--lamp); }
  .hint { min-height: 22px; text-align: center; font-size: 15px; color: var(--soft); }
  .link { color: var(--lamp); font-weight: 700; text-decoration: underline; padding: 4px 0; }
  .roster { display: grid; grid-template-columns: repeat(5, 1fr); gap: 7px; }
  .card { overflow: hidden; border-radius: 12px; background: var(--panel); border: 2px solid transparent; border-bottom-color: var(--c); }
  .card span { display: block; padding: 1px 2px 3px; font-size: 14px; font-weight: 700; background: #0d0a1c66; }
  .card.on { border-color: var(--lamp); background: var(--panel-2); }
  .samples { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; }
  .samples h3 { font-size: 15px; font-weight: 700; }
  footer { position: fixed; bottom: 0; width: 100%; max-width: 540px; display: flex; align-items: center; gap: 8px; padding: 10px 14px calc(12px + env(safe-area-inset-bottom)); background: #1b1730f2; border-top: 1px solid var(--line); }
  footer .main { flex: 1; }
  label { font-size: 14px; color: var(--soft); }
  input { width: 56px; height: 44px; border-radius: 10px; border: 1px solid var(--line); background: var(--panel); color: var(--text); font: inherit; font-weight: 700; text-align: center; }
</style>
