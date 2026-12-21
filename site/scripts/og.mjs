import { execFileSync } from 'node:child_process';
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { clipWalls } from '../src/data/clips.ts';
import { songs } from '../src/data/songs.ts';
import { readGuide } from '../src/lib/guide-files.ts';

const chrome = process.env.CHROME ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const url = (path) => new URL(path, import.meta.url).href;
const read = (path) => JSON.parse(readFileSync(new URL(path, import.meta.url), 'utf8'));
const dir = mkdtempSync(join(tmpdir(), 'warble-og-'));

const laptopCorners = read('../src/art/laptop/macro.json');
const footage = read('../src/data/footage.json');
const wall = (name) => url(`../src/art/walls/${name}.webp`);

const screenWidth = 1200;
const screenHeight = 776;
const unit = 1.34;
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
const plane = (corners, width, height) => {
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

const songFrame = (song) => {
  const [start, end] = footage.songs[song].held;
  const file = join(dir, `song-${song + 1}.png`);
  execFileSync('ffmpeg', [
    '-loglevel', 'error', '-y', '-c:v', 'libvpx-vp9', '-ss', String((start + end) / 2),
    '-i', new URL(`../src/footage/song-${song + 1}.webm`, import.meta.url).pathname,
    '-frames:v', '1', '-pix_fmt', 'rgba', file,
  ]);
  return { paper: songs[song].wall, reel: `file://${file}`, width: reelWidth.song };
};
const clip = (name) => ({ paper: clipWalls[name], reel: url(`../src/footage/${name}-still.webp`), width: reelWidth.still });
const window = (file, paper, width) => ({ paper, inner: `<img class="window" src="${url(`../../docs/media/${file}`)}" style="width:${width}px">`, notch: true });
const command = (paper, lines) => ({ paper, inner: `<div class="command">${lines.map((line) => `<p>${line}</p>`).join('')}</div>`, notch: true });

const scenes = {
  home: songFrame(0),
  'get-started': clip('wake'),
  'control-playback': clip('jump'),
  'switch-speakers': { ...clip('speakers'), shift: -100, words: 430 },
  'more-than-one-player': songFrame(6),
  'external-displays': clip('drawn'),
  accessibility: songFrame(2),
  settings: window('settings-notch.png', 'violet', 520),
  updates: window('update-offer.png', 'pearl', 560),
  'when-nothing-shows': clip('quiet'),
  'remove-warble': command('ink', ['<b>$</b> curl -fsSL \\', '  warble.lorcanwashere.com/uninstall.sh \\', '  | bash']),
  changelog: window('update-offer.png', 'dusk', 560),
  privacy: songFrame(5),
  'notch-apps': songFrame(4),
};
const fallback = scenes.home;

const laptopWidth = 1000;
const laptopHeight = laptopWidth / 1.6;
const laptopLeft = 150;
const laptop = ({ paper, reel, width, inner = '', notch = false, shift = 0 }) => `<div class="laptop" style="left:${laptopLeft + shift}px">
  <img class="body" src="${url('../src/art/laptop/macro.webp')}">
  <div class="screen" style="transform:${plane(laptopCorners, laptopWidth, laptopHeight)}">
    <img class="paper" src="${wall(paper)}">
    ${inner}
    ${notch ? '<span class="notch"></span>' : ''}
    ${reel ? `<img class="reel" src="${reel}" style="width:${width * unit}px">` : ''}
  </div>
</div>`;

const page = ({ kicker, headline, lede, size, scene }) => `<!doctype html>
<style>
  @font-face { font-family: Onest; font-weight: 100 900; src: url(${url('../public/fonts/onest-latin.woff2')}); }
  * { margin: 0; box-sizing: border-box; }
  body { width: 1200px; height: 630px; overflow: hidden; position: relative; background: #08090c; color: #f3f4f6; font-family: Onest; }
  body::before { content: ''; position: absolute; inset: 0; background: radial-gradient(60% 70% at 72% 8%, #1a1d25, transparent 70%); }
  body::after { content: ''; position: absolute; z-index: 5; inset: auto 0 0; height: 55%; background: linear-gradient(transparent, #08090c 90%); }
  .brand { position: absolute; z-index: 9; left: 56px; top: 48px; display: flex; align-items: center; gap: 12px; font-size: 26px; font-weight: 600; letter-spacing: -0.03em; }
  .brand img { width: 44px; height: 44px; }
  .words { position: absolute; z-index: 9; left: 56px; bottom: 56px; width: ${scene.words ?? 500}px; display: grid; gap: 18px; }
  .kicker { font-size: 20px; font-weight: 500; color: #a9afbb; }
  h1 { font-size: ${size}px; font-weight: 500; line-height: 1; letter-spacing: -0.055em; text-wrap: balance; }
  .lede { font-size: 23px; line-height: 1.38; color: #a9afbb; text-wrap: pretty; }
  .laptop { position: absolute; top: -100px; width: ${laptopWidth}px; height: ${laptopHeight}px; }
  .body { display: block; width: 100%; }
  .screen { position: absolute; top: 0; left: 0; width: ${screenWidth}px; height: ${screenHeight}px; overflow: hidden; transform-origin: 0 0; border-radius: 30px; }
  .paper { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; }
  .reel { position: absolute; top: ${-8 * unit}px; left: 50%; max-width: none; translate: -50% 0; }
  .notch { position: absolute; top: 0; left: 50%; width: ${185 * unit}px; height: ${32 * unit}px; translate: -50% 0; border-radius: 0 0 ${10 * unit}px ${10 * unit}px; background: #000; }
  .window { position: absolute; left: 50%; top: 120px; translate: -50% 0; border-radius: 14px; box-shadow: 0 0 0 1px rgb(0 0 0 / .2), 0 30px 70px rgb(0 0 0 / .45); }
  .command { position: absolute; left: 140px; top: 150px; padding: 28px 36px; border-radius: 18px; background: #000; white-space: pre; font: 500 28px/1.6 ui-monospace, 'SF Mono', Menlo, monospace; color: #f3f4f6; box-shadow: 0 30px 70px rgb(0 0 0 / .45); }
  .command b { color: #f6c744; font-weight: 500; }
</style>
<body>
<div class="brand"><img src="${url('../public/icon-256.png')}">Warble</div>
${laptop(scene)}
<div class="words">${kicker ? `<span class="kicker">${kicker}</span>` : ''}<h1>${headline}</h1>${lede ? `<p class="lede">${lede}</p>` : ''}</div>`;

const render = (html, out) => {
  const file = join(dir, 'card.html');
  writeFileSync(file, html);
  execFileSync(chrome, [
    '--headless=new', '--hide-scrollbars', '--allow-file-access-from-files', '--force-device-scale-factor=1',
    '--window-size=1200,630', '--virtual-time-budget=3000',
    `--screenshot=${new URL(out, import.meta.url).pathname}`, `file://${file}`,
  ], { stdio: 'ignore' });
};

render(page({ headline: 'Change the song. Not the window.', lede: "Play, pause and skip in your Mac's notch.", size: 76, scene: scenes.home }), '../public/og.png');

rmSync(new URL('../public/og/', import.meta.url), { recursive: true, force: true });
mkdirSync(new URL('../public/og/', import.meta.url), { recursive: true });
const sized = (title) => (title.length > 13 ? 62 : 76);
for (const { slug, title, summary, group } of readGuide()) {
  render(page({ kicker: `User guide · ${group}`, headline: title, lede: summary, size: sized(title), scene: scenes[slug] ?? fallback }), `../public/og/${slug}.png`);
}
const pages = [
  { slug: 'changelog', headline: 'Changelog', lede: 'What changed in each Warble release, newest first.' },
  { slug: 'privacy', headline: 'Privacy', lede: 'What Warble and this website collect, which is nothing.' },
  { slug: 'notch-apps', headline: 'Warble and other notch apps', lede: "What Warble does and doesn't do, and when another notch app fits better." },
];
for (const { slug, headline, lede } of pages) {
  render(page({ kicker: 'Warble for Mac', headline, lede, size: sized(headline), scene: scenes[slug] ?? fallback }), `../public/og/${slug}.png`);
}
rmSync(dir, { recursive: true, force: true });
