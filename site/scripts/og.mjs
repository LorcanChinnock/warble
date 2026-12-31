import { mkdirSync, rmSync } from 'node:fs';
import { cards } from '../src/data/cards.ts';
import { readGuide } from '../src/lib/guide-files.ts';
import { clip, dir, laptopCorners, paint, plane, screenHeight, screenWidth, songFrame, unit, url, wall } from './stage.mjs';

const window = (file, paper, width) => ({ paper, inner: `<img class="window" src="${url(`../../docs/media/${file}`)}" style="width:${width}px">`, notch: true });

const scenes = {
  home: songFrame(cards.home.song),
  'get-started': clip('wake'),
  'control-playback': clip('jump'),
  'switch-speakers': { ...clip('speakers'), shift: -55, words: 430 },
  'more-than-one-player': songFrame(8),
  'external-displays': clip('drawn'),
  accessibility: songFrame(4),
  settings: window('settings-notch.png', 'violet', 520),
  updates: window('update-offer.png', 'pearl', 560),
  'when-nothing-shows': clip('quiet'),
  'remove-warble': { paper: 'ink', notch: true },
  changelog: window('update-offer.png', 'dusk', 560),
  privacy: songFrame(7),
  press: songFrame(0),
  'notch-apps': songFrame(cards['notch-apps'].song),
};
const fallback = scenes.home;

const laptopWidth = 1000;
const laptopHeight = laptopWidth / 1.6;
const laptopLeft = 150;
const [[left, leftTop], [right, rightTop]] = laptopCorners;
const bezelTilt = Math.atan(((rightTop - leftTop) * laptopHeight) / ((right - left) * laptopWidth));
const laptop = ({ paper, reel, width, inner = '', notch = false, shift = 0 }) => `<div class="laptop" style="left:${laptopLeft + shift}px">
  <img class="body" src="${url('../src/art/laptop/macro.webp')}">
  <img class="rest" src="${url('../src/art/laptop/macro.webp')}">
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
  .words { position: absolute; z-index: 9; left: 56px; bottom: 88px; width: ${scene.words ?? 480}px; display: grid; gap: 18px; }
  .kicker { font-size: 20px; font-weight: 500; color: #a9afbb; }
  h1 { font-size: ${size}px; font-weight: 500; line-height: 1; letter-spacing: -0.055em; text-wrap: balance; }
  .lede { font-size: 23px; line-height: 1.38; color: #a9afbb; text-wrap: pretty; }
  .laptop { position: absolute; top: -100px; width: ${laptopWidth}px; height: ${laptopHeight}px; }
  .body { display: block; width: 100%; }
  .rest { position: absolute; top: 0; left: 100%; width: 100%; transform-origin: 0 0; transform: skewY(${2 * bezelTilt}rad) scaleX(-1) translateX(-100%); }
  .screen { position: absolute; top: 0; left: 0; width: ${screenWidth}px; height: ${screenHeight}px; overflow: hidden; transform-origin: 0 0; border-radius: 30px; }
  .paper { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; }
  .reel { position: absolute; top: ${-8 * unit}px; left: 50%; max-width: none; translate: -50% 0; }
  .notch { position: absolute; top: 0; left: 50%; width: ${185 * unit}px; height: ${32 * unit}px; translate: -50% 0; border-radius: 0 0 ${10 * unit}px ${10 * unit}px; background: #000; }
  .window { position: absolute; left: 50%; top: 120px; translate: -50% 0; border-radius: 14px; box-shadow: 0 0 0 1px rgb(0 0 0 / .2), 0 30px 70px rgb(0 0 0 / .45); }
</style>
<body>
<div class="brand"><img src="${url('../public/icon-256.png')}">Warble</div>
${laptop(scene)}
<div class="words">${kicker ? `<span class="kicker">${kicker}</span>` : ''}<h1>${headline}</h1>${lede ? `<p class="lede">${lede}</p>` : ''}</div>`;

const render = async (html, out) => {
  const picture = await paint(html, { width: 1200, height: 630, scale: 4 });
  await picture.resize(1200).removeAlpha().png({ compressionLevel: 9, adaptiveFiltering: true }).toFile(new URL(out, import.meta.url).pathname);
};

await render(page({ headline: cards.home.headline, lede: cards.home.lede, size: 76, scene: scenes.home }), '../public/og.png');

rmSync(new URL('../public/og/', import.meta.url), { recursive: true, force: true });
mkdirSync(new URL('../public/og/', import.meta.url), { recursive: true });
const sized = (title) => (title.length > 13 ? 62 : 76);
for (const { slug, title, summary, group } of readGuide()) {
  await render(page({ kicker: `User guide · ${group}`, headline: title, lede: summary, size: sized(title), scene: scenes[slug] ?? fallback }), `../public/og/${slug}.png`);
}
const pages = [
  { slug: 'changelog', headline: 'Changelog', lede: 'What changed in each Warble release, newest first.' },
  { slug: 'privacy', headline: 'Privacy', lede: 'What Warble and this website collect, which is nothing.' },
  { slug: 'press', headline: 'Press kit', lede: 'Pictures, a film, the words and the facts. Use any of it.' },
  { slug: 'notch-apps', headline: cards['notch-apps'].headline, lede: cards['notch-apps'].lede },
];
for (const { slug, headline, lede } of pages) {
  await render(page({ kicker: 'Warble for Mac', headline, lede, size: sized(headline), scene: scenes[slug] ?? fallback }), `../public/og/${slug}.png`);
}
rmSync(dir, { recursive: true, force: true });
