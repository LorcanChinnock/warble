import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import sharp from 'sharp';
import { clipWalls } from '../src/data/clips.ts';
import { songs } from '../src/data/songs.ts';

const chrome = process.env.CHROME ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
export const url = (path) => new URL(path, import.meta.url).href;
const read = (path) => JSON.parse(readFileSync(new URL(path, import.meta.url), 'utf8'));
export const dir = mkdtempSync(join(tmpdir(), 'warble-pictures-'));

export const laptopCorners = read('../src/art/laptop/macro.json');
const footage = read('../src/data/footage.json');
export const wall = (name) => url(`../src/art/walls/${name}.webp`);

export const screenWidth = 1200;
export const screenHeight = 776;
export const unit = 1.34;
const reelWidth = { song: 600, still: 760 };

const solve = (rows) => {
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
};
export const plane = (corners, width, height) => {
  const from = [[0, 0], [screenWidth, 0], [screenWidth, screenHeight], [0, screenHeight]];
  const rows = corners.flatMap(([across, down], i) => {
    const [x, y] = from[i];
    const [u, v] = [across * width, down * height];
    return [
      [x, y, 1, 0, 0, 0, -u * x, -u * y, u],
      [0, 0, 0, x, y, 1, -v * x, -v * y, v],
    ];
  });
  const [a, b, c, d, e, f, g, h] = solve(rows);
  return `matrix3d(${[a, d, 0, g, b, e, 0, h, 0, 0, 1, 0, c, f, 0, 1]})`;
};

export const songFrame = (song, part = 'held') => {
  const [start, end] = footage.songs[song][part];
  const file = join(dir, `song-${song + 1}-${part}.png`);
  execFileSync('ffmpeg', [
    '-loglevel', 'error', '-y', '-c:v', 'libvpx-vp9', '-ss', String((start + end) / 2),
    '-i', new URL(`../src/footage/song-${song + 1}.webm`, import.meta.url).pathname,
    '-frames:v', '1', '-pix_fmt', 'rgba', file,
  ]);
  return { paper: songs[song].wall, reel: `file://${file}`, width: reelWidth.song };
};
export const clip = (name) => ({ paper: clipWalls[name], reel: url(`../src/footage/${name}-still.webp`), width: reelWidth.still });

export const paint = async (html, { width, height, scale, transparent = false }) => {
  const page = join(dir, 'page.html');
  const picture = join(dir, 'page.png');
  writeFileSync(page, html);
  execFileSync(chrome, [
    '--headless=new', '--hide-scrollbars', '--allow-file-access-from-files', `--force-device-scale-factor=${scale}`,
    `--window-size=${width},${height}`, '--virtual-time-budget=3000', ...(transparent ? ['--default-background-color=00000000'] : []),
    `--screenshot=${picture}`, `file://${page}`,
  ], { stdio: 'ignore' });
  return sharp(readFileSync(picture));
};
