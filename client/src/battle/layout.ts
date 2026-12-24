/** Tọa độ sân đấu trên khung thiết kế 540×960. Tướng đứng bằng chân tại điểm này. */
export const WIDTH = 540;
export const HEIGHT = 960;
const LANE_Y = [478, 624, 770];
const FRONT = 44;
const ROW_GAP = 79;
const SLANT = 8;

export interface Point { x: number; y: number }

/** ô = hàng × 3 + làn; hàng 0 đứng sát giữa sân. Bên tấn công ở trái. */
export function cellPoint(attacker: boolean, cell: number): Point {
  const row = Math.floor(cell / 3), lane = cell % 3;
  const fromCenter = FRONT + row * ROW_GAP + (lane - 1) * SLANT;
  return { x: WIDTH / 2 + (attacker ? -fromCenter : fromCenter), y: LANE_Y[lane] };
}
