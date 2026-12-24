<script lang="ts">
  import { HERO_LOOKS, skillName } from '../data/heroes';
  import { ELEMENTS, ROLES, hex } from '../data/labels';
  import { describeArea, describeEffect, describePassive } from '../lib/describe';
  import type { GameData, HeroDef } from '../lib/types';

  let { hero, data }: { hero: HeroDef; data: GameData } = $props();
  const stats = $derived([['Máu', hero.base.hp], ['Công', hero.base.atk], ['Thủ', hero.base.def], ['Tốc', hero.base.spd]] as const);
</script>

<article style:--c={hex(ELEMENTS[hero.element].color)}>
  <header>
    <h2>{hero.name}</h2>
    <p>{HERO_LOOKS[hero.id].title}. Hệ <b>{ELEMENTS[hero.element].name}</b>, {ROLES[hero.role].toLowerCase()}</p>
  </header>
  <ul class="stats">{#each stats as [name, value] (name)}<li>{name} <b>{value}</b></li>{/each}</ul>
  {#each [hero.skill1, hero.skill2] as s (s.id)}
    <section>
      <h3>{skillName(hero.id, s.id)} <small>từ hiệp {s.startTurn}, mỗi {s.cycle} hiệp</small></h3>
      <p>{describeArea(s.area)}: {s.effects.map((e) => describeEffect(e, data)).join('. ')}.</p>
    </section>
  {/each}
  {#if hero.passive}
    <section>
      <h3>{skillName(hero.id, hero.passive.id)} <small>nội tại</small></h3>
      <p>{describePassive(hero.passive)}: {hero.passive.effects.map((e) => describeEffect(e, data)).join('. ')}{hero.passive.area && hero.passive.area.anchor !== 'SELF' ? ` (${describeArea(hero.passive.area).toLowerCase()})` : ''}.</p>
    </section>
  {/if}
</article>

<style>
  article { display: grid; gap: 8px; padding: 12px 14px; border-radius: 14px; background: var(--panel); font-size: 15px; }
  header { display: flex; align-items: baseline; gap: 10px; flex-wrap: wrap; }
  h2 { font-size: 21px; font-weight: 800; color: var(--c); line-height: 1.1; }
  header p, section p { color: var(--soft); }
  b { color: var(--text); font-weight: 700; }
  h3 { font-size: 15px; font-weight: 700; }
  small { font-size: 13px; font-weight: 500; color: var(--soft); }
  .stats { display: flex; gap: 14px; color: var(--soft); }
</style>
