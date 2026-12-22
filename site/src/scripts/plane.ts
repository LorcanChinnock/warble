export type Corners = [number, number][];

export function plane(element: HTMLElement, corners: () => Corners, width: number, height: number) {
  const parent = element.parentElement!;
  const fit = () => {
    const { offsetWidth, offsetHeight } = parent;
    const from = [[0, 0], [width, 0], [width, height], [0, height]];
    const rows = corners().flatMap(([across, down], i) => {
      const [x, y] = from[i];
      const [u, v] = [across * offsetWidth, down * offsetHeight];
      return [
        [x, y, 1, 0, 0, 0, -u * x, -u * y, u],
        [0, 0, 0, x, y, 1, -v * x, -v * y, v],
      ];
    });
    const [a, b, c, d, e, f, g, h] = solve(rows);
    element.style.transform = `matrix3d(${[a, d, 0, g, b, e, 0, h, 0, 0, 1, 0, c, f, 0, 1]})`;
  };
  new ResizeObserver(fit).observe(parent);
  fit();
  return fit;
}

function solve(rows: number[][]) {
  const size = rows.length;
  for (let i = 0; i < size; i++) {
    let best = i;
    for (let j = i + 1; j < size; j++) if (Math.abs(rows[j][i]) > Math.abs(rows[best][i])) best = j;
    [rows[i], rows[best]] = [rows[best], rows[i]];
    for (let j = 0; j < size; j++) {
      if (j === i) continue;
      const ratio = rows[j][i] / rows[i][i];
      for (let k = i; k <= size; k++) rows[j][k] -= ratio * rows[i][k];
    }
  }
  return rows.map((row, i) => row[size] / row[i]);
}
