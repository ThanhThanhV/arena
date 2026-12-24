<script lang="ts">
  import Battle from './components/Battle.svelte';
  import Setup from './components/Setup.svelte';
  import { fight, loadGameData } from './lib/api';
  import { Coverage } from './lib/coverage';
  import { emptyBoard, randomSeed, toLineup, type Board } from './lib/lineup';
  import type { BattleResult, GameData } from './lib/types';

  let data = $state.raw<GameData>();
  let coverage = $state.raw<Coverage>();
  let result = $state.raw<BattleResult>();
  let error = $state('');
  let busy = $state(false);
  let mine = $state<Board>(emptyBoard());
  let foes = $state<Board>(emptyBoard());
  let level = $state(10);

  loadGameData().then((d) => { coverage = new Coverage(d); data = d; }, (e: Error) => { error = e.message; });

  async function start(seed = randomSeed()) {
    busy = true;
    error = '';
    try {
      result = await fight(toLineup(mine, foes, level, seed));
    } catch (e) {
      error = (e as Error).message;
    }
    busy = false;
  }
</script>

<main class="screen">
  {#if data && coverage && result}
    {#key result}
      <Battle {data} {result} {coverage} onAgain={() => start()} onReplay={() => { result = { ...result! }; }} onExit={() => { result = undefined; }} />
    {/key}
  {:else if data}
    <Setup {data} bind:mine bind:foes bind:level {busy} onFight={start} />
  {:else if !error}
    <p class="note">Đang tải…</p>
  {/if}
  {#if error}<p class="note bad" role="alert">{error}</p>{/if}
</main>

<style>
  .note { padding: 24px; text-align: center; color: var(--soft); }
  .bad { color: var(--bad); }
</style>
