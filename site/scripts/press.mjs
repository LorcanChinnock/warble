import { execFileSync } from 'node:child_process';
import { mkdirSync, rmSync } from 'node:fs';
import { join } from 'node:path';
import { clip, dir, laptopCorners, paint, plane, screenHeight, screenWidth, songFrame, unit, url, wall } from './stage.mjs';

const folder = new URL('../src/press/', import.meta.url).pathname;
const width = 1200;
const height = 750;
const pointsAcross = 760;

const reset = `* { margin: 0; box-sizing: border-box; } body { position: relative; width: ${width}px; height: ${height}px; overflow: hidden; } img { display: block; max-width: none; }`;

const screen = ({ paper, reel, width: points }) => {
  const point = width / pointsAcross;
  return `<!doctype html><style>${reset}
    .paper { width: 100%; height: 100%; object-fit: cover; }
    .reel { position: absolute; top: ${-8 * point}px; left: 50%; width: ${points * point}px; translate: -50% 0; }
  </style><img class="paper" src="${wall(paper)}"><img class="reel" src="${reel}">`;
};

const laptopWidth = 1700;
const laptop = ({ paper, reel, width: points }, { body, ground, glow }) => `<!doctype html><style>${reset}
    body { background: radial-gradient(60% 70% at 72% 8%, ${glow}, transparent 70%) ${ground}; }
    .laptop { position: absolute; left: -500px; top: -215px; width: ${laptopWidth}px; }
    .body { width: 100%; }
    .screen { position: absolute; top: 0; left: 0; width: ${screenWidth}px; height: ${screenHeight}px; transform-origin: 0 0; transform: ${plane(laptopCorners, laptopWidth, laptopWidth / 1.6)}; }
    .paper { width: 100%; height: 100%; border-radius: 30px; object-fit: cover; }
    .reel { position: absolute; top: ${-8 * unit}px; left: 50%; width: ${points * unit}px; translate: -50% 0; }
  </style><div class="laptop"><img class="body" src="${url(`../src/art/laptop/${body}.webp`)}"><div class="screen"><img class="paper" src="${wall(paper)}"><img class="reel" src="${reel}"></div></div>`;

const pictures = {
  'on-a-mac-dark': laptop(songFrame(0), { body: 'macro', ground: '#08090c', glow: '#1a1d25' }),
  'on-a-mac-light': laptop(songFrame(4), { body: 'macrolight', ground: '#f1f3f7', glow: '#ffffff' }),
  player: screen(songFrame(0)),
  speakers: screen(clip('speakers')),
  volume: screen(clip('loudness')),
  'closed-notch': screen(songFrame(6, 'rest')),
  'no-notch': screen(clip('drawn')),
};

const film = async () => {
  const captions = [];
  for (const [i, words] of ['Point at the notch.', 'Skip the song.', 'Music stops? It’s gone.'].entries()) {
    const file = join(dir, `caption-${i}.png`);
    const page = `<style>@font-face { font-family: Onest; font-weight: 100 900; src: url(${url('../public/fonts/onest-latin.woff2')}); } body { margin: 0; } div { position: absolute; top: 910px; width: 1920px; text-align: center; font: 600 72px Onest; letter-spacing: -0.02em; color: #fff; }</style><div>${words}</div>`;
    await (await paint(page, { width: 1920, height: 1080, scale: 1, transparent: true })).png().toFile(file);
    captions.push(file);
  }
  const footage = (name) => ['-c:v', 'libvpx-vp9', '-i', new URL(`../src/footage/${name}.webm`, import.meta.url).pathname];
  const still = (path, seconds = 14) => ['-loop', '1', '-t', String(seconds), '-i', path];
  const paper = (name) => new URL(`../src/art/walls/${name}.webp`, import.meta.url).pathname;
  const card = 'crop=iw:ih-24:0:24,format=yuva420p,setpts=PTS-STARTPTS,fps=60';
  const desktop = 'scale=1920:1200:flags=lanczos,crop=1920:1080:0:0,format=yuv420p,fps=60';
  const caption = (from, to) => `format=rgba,fade=in:st=${from}:d=0.3:alpha=1,fade=out:st=${to}:d=0.3:alpha=1`;
  const ffmpeg = (...args) => execFileSync('ffmpeg', ['-v', 'error', '-y', ...args], { stdio: 'inherit' });
  const lossless = ['-map', '[out]', '-c:v', 'libx264', '-qp', '0', '-preset', 'ultrafast'];
  const songsPart = join(dir, 'songs.mp4');
  const quietPart = join(dir, 'quiet.mp4');
  ffmpeg(
    ...footage('song-9'), ...footage('song-1'), ...still(paper('ink')), ...still(paper('dusk')), ...still(captions[0]), ...still(captions[1]),
    '-filter_complex', `
      [0:v]split=3[a0][a1][a2];[1:v]split=3[b0][b1][b2];
      [a0]trim=16.25:17.75,${card}[p0];[a1]trim=19.0:19.7,${card}[p1];[a2]trim=19.9:21.1,${card}[p2];
      [b0]trim=0:3.4,${card}[p3];[b1]trim=15.2667:16.0,${card}[p4];[b2]trim=16.2:17.2,${card}[p5];
      [p0][p1][p2][p3][p4][p5]concat=n=6[card];
      [2:v]${desktop}[w1];[3:v]${desktop}[w2];[w1][w2]xfade=transition=fade:duration=0.7:offset=3.75[paper];
      [paper][card]overlay=(W-w)/2:0:shortest=1[v];
      [4:v]${caption(1.2, 3.2)}[t1];[5:v]${caption(3.7, 6.5)}[t2];
      [v][t1]overlay=0:0[v1];[v1][t2]overlay=0:0:shortest=1,trim=0:8.53,fps=60,format=yuv420p[out]`,
    ...lossless, songsPart,
  );
  ffmpeg(
    ...footage('quiet'), ...still(paper('rose'), 5), ...still(captions[2], 5),
    '-filter_complex', `
      [0:v]trim=0:3.7,crop=1920:1080:180:24,format=yuva420p,setpts=PTS-STARTPTS,fps=60[card];[1:v]${desktop}[paper];
      [paper][card]overlay=0:0:shortest=1[v];[2:v]format=rgba,fade=in:st=1.6:d=0.4:alpha=1[t];
      [v][t]overlay=0:0:shortest=1,trim=0:3.7,fps=60,format=yuv420p[out]`,
    ...lossless, quietPart,
  );
  ffmpeg(
    '-i', songsPart, '-i', quietPart, '-filter_complex', '[0:v][1:v]xfade=transition=fade:duration=0.5:offset=8.0,format=yuv420p',
    '-c:v', 'libx264', '-crf', '19', '-preset', 'slow', '-movflags', '+faststart', join(folder, 'film.mp4'),
  );
  ffmpeg('-i', join(folder, 'film.mp4'), '-frames:v', '1', '-q:v', '2', join(folder, 'film.jpg'));
};

mkdirSync(folder, { recursive: true });
for (const [name, html] of Object.entries(pictures)) {
  const picture = await paint(html, { width, height, scale: 4 });
  await picture.resize(2 * width).removeAlpha().jpeg({ quality: 94, chromaSubsampling: '4:4:4', mozjpeg: true }).toFile(join(folder, `${name}.jpg`));
}
await film();
rmSync(dir, { recursive: true, force: true });
