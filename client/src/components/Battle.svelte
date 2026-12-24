<script lang="ts">
  import { onMount } from 'svelte';
  import { Stage } from '../battle/Stage';
  import type { UnitView } from '../battle/UnitView';
  import type { Coverage } from '../lib/coverage';
  import { eventLogger } from '../lib/describe';
  import type { BattleEvent, BattleResult, GameData } from '../lib/types';

  interface Props { data: GameData; result: BattleResult; coverage: Coverage; onAgain(): void; onReplay(): void; onExit(): void }
  let { data, result, coverage, onAgain, onReplay, onExit }: Props = $props();

  // Mỗi trận mở một component mới nên biên bản không đổi trong suốt vòng đời
  // svelte-ignore state_referenced_locally
  const { report, finalHp } = result;
  // svelte-ignore state_referenced_locally
  const describe = eventLogger(report, data);

  let host: HTMLElement;
  let stage: Stage | undefined;
  let phase = $state<'loading' | 'playing' | 'done'>('loading');
  let error = $state('');
  let round = $state(1);
  let speed = $state(Number(readSpeed()));
  let paused = $state(false);
  let logOpen = $state(false);
  let log = $state.raw<{ text: string; round: boolean }[]>([]);
  let looking = $state<{ name: string; hp: string; statuses: string[] }>();
  let missing = $state<string[]>([]);

  function readSpeed(): string { try { return localStorage.getItem('speed') ?? '1'; } catch { return '1'; } }

  onMount(() => {
    let left = false;
    Stage.open({ host, report, data, onEvent, onTapUnit: look }).then(async (s) => {
      if (left) return s.close();
      stage = s;
      s.clock.speed = speed;
      phase = 'playing';
      await s.play();
      coverage.record(report.events);
      missing = coverage.missing();
      const wrong = report.units.filter((u) => s.units.get(u.uid)!.hp !== finalHp[u.uid]);
      if (wrong.length > 0) error = `Diễn sai máu cuối trận của ${wrong.map((u) => u.uid).join(', ')}`;
      looking = undefined;
      phase = 'done';
    }).catch((e: Error) => { error = `Không diễn được trận: ${e.message}`; });
    return () => { left = true; stage?.close(); };
  });

  function onEvent(e: BattleEvent) {
    if (e.t === 'ROUND') round = e.round;
    const text = describe(e);
    if (text) log = [...log, { text, round: e.t === 'ROUND' }];
  }
  function look(u: UnitView) {
    const hero = data.heroes.find((h) => h.id === u.info.heroId)!;
    looking = {
      name: hero.name,
      hp: `${u.hp}/${u.info.maxHp} máu${u.shield ? `, khiên ${u.shield}` : ''}`,
      statuses: [...u.statuses.values()].map((s) => `${data.statuses.find((d) => d.id === s.id)!.name}${s.stacks > 1 ? ` ×${s.stacks}` : ''}, còn ${s.rounds} hiệp`),
    };
  }
  function togglePause() { paused = !paused; if (stage) stage.clock.paused = paused; }
  function nextSpeed() {
    speed = speed >= 4 ? 1 : speed * 2;
    if (stage) stage.clock.speed = speed;
    try { localStorage.setItem('speed', String(speed)); } catch { /* chỉ là tiện ích, không lưu được cũng không sao */ }
  }
  function skip() { paused = false; stage?.clock.skip(); }
  /** Nhật ký luôn cuộn tới dòng mới nhất. */
  const follow = (_: unknown) => (node: HTMLElement) => { node.scrollTop = node.scrollHeight; };
</script>

<div class="battle">
  <div class="canvas" bind:this={host}></div>
  <header>
    <button class="btn" onclick={onExit}>Thoát</button>
    <strong>Hiệp {round}<small>/12</small></strong>
    <button class={['btn', { on: logOpen }]} aria-pressed={logOpen} onclick={() => { logOpen = !logOpen; }}>Nhật ký</button>
  </header>

  {#if logOpen}
    <ol class="log" {@attach follow(log)}>{#each log as line, i (i)}<li class={{ round: line.round }}>{line.text}</li>{/each}</ol>
  {/if}
  {#if looking}
    <button class="look" onclick={() => { looking = undefined; }}>
      <b>{looking.name}</b> {looking.hp}
      <span>{looking.statuses.length ? looking.statuses.join(' · ') : 'Không có buff, debuff nào'}</span>
    </button>
  {/if}
  {#if phase === 'loading' && !error}<p class="center">Đang tải trận…</p>{/if}

  {#if phase === 'done'}
    <section class="end" aria-live="polite">
      <h2 class={{ lose: report.winner !== 'ATTACKER' }}>{report.winner === 'ATTACKER' ? 'Thắng!' : 'Thua rồi'}</h2>
      <p>{missing.length === 0 ? 'Mọi cơ chế đều đã xuất hiện.' : `Đã thấy ${coverage.all.length - missing.length}/${coverage.all.length} cơ chế. Chưa thấy: ${missing.join(', ')}.`}</p>
      <div>
        <button class="btn" onclick={onReplay}>Xem lại</button>
        <button class="btn" onclick={onExit}>Đổi đội hình</button>
        <button class="btn main" onclick={onAgain}>Đấu lại</button>
      </div>
    </section>
  {:else}
    <footer>
      <button class="btn" onclick={togglePause} disabled={phase !== 'playing'}>{paused ? 'Chạy tiếp' : 'Tạm dừng'}</button>
      <button class="btn" onclick={nextSpeed} aria-label="Tốc độ {speed}">x{speed}</button>
      <button class="btn" onclick={skip} disabled={phase !== 'playing'}>Bỏ qua</button>
    </footer>
  {/if}
  {#if error}<p class="center bad" role="alert">{error}</p>{/if}
</div>

<style>
  .battle { position: relative; height: 100dvh; max-height: 960px; overflow: hidden; }
  .canvas { position: absolute; inset: 0; }
  .canvas :global(canvas) { display: block; touch-action: manipulation; }
  header, footer { position: absolute; left: 0; right: 0; display: flex; justify-content: space-between; align-items: center; padding: 12px; pointer-events: none; }
  header > button, footer > button { pointer-events: auto; background: #2a2447dd; }
  header { top: 0; }
  footer { bottom: 0; justify-content: center; gap: 10px; padding-bottom: calc(14px + env(safe-area-inset-bottom)); }
  strong { font-size: 24px; font-weight: 800; text-shadow: 0 2px 6px #000a; }
  small { font-size: 15px; font-weight: 700; color: var(--soft); }
  .on { color: var(--lamp); }
  .log { position: absolute; top: 68px; left: 12px; right: 12px; height: 26%; margin: 0; padding: 8px 12px; overflow-y: auto; border-radius: 12px; background: #1b1730e0; font-size: 14px; list-style: none; }
  .log .round { margin-top: 4px; font-weight: 700; color: var(--lamp); }
  .look { position: absolute; left: 12px; right: 12px; bottom: 78px; padding: 10px 14px; text-align: left; border-radius: 12px; background: #1b1730ee; }
  .look span { display: block; color: var(--soft); font-size: 14px; }
  .center { position: absolute; top: 40%; left: 0; right: 0; padding: 0 24px; text-align: center; }
  .bad { color: var(--bad); top: 34%; }
  .end { position: absolute; left: 0; right: 0; bottom: 0; display: grid; gap: 8px; padding: 18px 16px calc(18px + env(safe-area-inset-bottom)); text-align: center; background: #1b1730f0; border-radius: 22px 22px 0 0; }
  .end h2 { font-size: 38px; font-weight: 800; line-height: 1; color: var(--lamp); }
  .end h2.lose { color: var(--soft); }
  .end p { font-size: 14px; color: var(--soft); max-height: 5.4em; overflow-y: auto; }
  .end div { display: flex; gap: 8px; }
  .end .btn { flex: 1; padding: 0 8px; }
</style>
