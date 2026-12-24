<script lang="ts">
  import { HERO_LOOKS } from '../data/heroes';
  let { id }: { id: string } = $props();
</script>

<!-- Cắt phần đầu từ ảnh chibi, để chân dung luôn khớp với hình trong trận -->
<span class="avatar" style:background-image="url(/sprites/{HERO_LOOKS[id].sprite}.png)"></span>

<style>
  .avatar { display: block; width: 100%; aspect-ratio: 1; background-size: 150%; background-position: 50% 6%; background-repeat: no-repeat; }
</style>
