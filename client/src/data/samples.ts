import type { Board } from '../lib/lineup';

/**
 * Hai trận chọn sẵn: xem hết cả hai là thấy đủ mọi buff, debuff, combo và kiểu dời chỗ.
 * Đổi số của tướng thì diễn biến đổi theo; khi đó tìm lại seed nếu bảng cuối trận báo còn thiếu.
 */
export const SAMPLES: { name: string; mine: Board; foes: Board; level: number; seed: number }[] = [
  {
    name: 'Đủ cơ chế, phần 1', level: 10, seed: 273263,
    mine: [null, 'rengo', null, 'seraphina', 'aegis', null, 'morvus', null, 'nyx'],
    foes: ['kael', null, 'bram', null, null, 'sylvie', 'orion', 'vex', null],
  },
  {
    name: 'Đủ cơ chế, phần 2', level: 10, seed: 760573,
    mine: ['orion', 'morvus', null, 'nyx', 'rengo', null, null, 'seraphina', null],
    foes: ['vex', null, 'sylvie', 'kael', null, 'bram', null, 'aegis', null],
  },
];
