import { mkdirSync, rmSync, writeFileSync } from 'node:fs';
import sharp from 'sharp';

const path = (relative) => new URL(relative, import.meta.url).pathname;
const wallpaper = await sharp(path('../src/art/walls/dusk.webp'))
  .extract({ left: 150, top: 0, width: 1500, height: 1500 })
  .resize(1024)
  .png()
  .toBuffer();
const silk = `data:image/png;base64,${wallpaper.toString('base64')}`;

const cornerCurve = [1.52866498, 1.08849296, 0.86840694, 0.63149379, 0.07491139, 0.37282383, 0.16905956];
const tilePath = (x, y, side, radius) => {
  const [a, b, c, d, e, f, g] = cornerCurve.map((step) => step * radius);
  const corner = (turn) => {
    const at = (u, v) => {
      const [across, down] = turn(u, v);
      return `${x + across} ${y + down}`;
    };
    return `${at(a, 0)}C${at(b, 0)} ${at(c, 0)} ${at(d, e)}C${at(f, g)} ${at(g, f)} ${at(e, d)}C${at(0, c)} ${at(0, b)} ${at(0, a)}`;
  };
  return `M${[
    corner((u, v) => [u, v]),
    corner((u, v) => [v, side - u]),
    corner((u, v) => [side - u, side - v]),
    corner((u, v) => [side - v, u]),
  ].join('L')}Z`;
};

const notchPath = ({ left, right, top, bottom, radius, shoulder }) => {
  const reach = radius * 1.25;
  const pull = radius * 0.42;
  const ease = shoulder * 0.45;
  return `M${left - shoulder} ${top - 20}V${top}C${left - ease} ${top} ${left} ${top + ease} ${left} ${top + shoulder}V${bottom - reach}C${left} ${bottom - pull} ${left + pull} ${bottom} ${left + reach} ${bottom}H${right - reach}C${right - pull} ${bottom} ${right} ${bottom - pull} ${right} ${bottom - reach}V${top + shoulder}C${right} ${top + ease} ${right + ease} ${top} ${right + shoulder} ${top}V${top - 20}Z`;
};

const bars = ({ width, gap, heights, bottom, center }, fill) =>
  heights
    .map((height, i) => `<rect x="${center - width * 1.5 - gap + i * (width + gap)}" y="${bottom - height}" width="${width}" height="${height}" rx="${width / 2}" fill="${fill}"/>`)
    .join('');

const drawing = (canvas, defs, body) =>
  Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${canvas} ${canvas}" width="${canvas}" height="${canvas}"><defs>${defs}</defs>${body}</svg>`);

const large = ({ rounded }) => {
  const tile = rounded ? tilePath(100, 100, 824, 185) : 'M100 100H924V924H100Z';
  const notch = notchPath({ left: 262, right: 762, top: 100, bottom: 640, radius: 112, shoulder: 34 });
  const scale = 0.84;
  const marks = { width: 96 * scale, gap: 56 * scale, heights: [250, 380, 190].map((height) => height * scale), bottom: 548, center: 512 };
  return drawing(
    1024,
    `<clipPath id="tile"><path d="${tile}"/></clipPath>
    <clipPath id="notch"><path d="${notch}"/></clipPath>
    <filter id="soft" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="14"/></filter>
    <filter id="softer" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="22"/></filter>
    <filter id="glow" x="-100%" y="-150%" width="300%" height="400%"><feGaussianBlur stdDeviation="60"/></filter>
    <linearGradient id="rim" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#fff" stop-opacity=".5"/><stop offset=".45" stop-color="#fff" stop-opacity=".05"/><stop offset="1" stop-color="#fff" stop-opacity=".22"/></linearGradient>
    <linearGradient id="mark" gradientUnits="userSpaceOnUse" x1="0" y1="229" x2="0" y2="548"><stop stop-color="#fff"/><stop offset="1" stop-color="#f3d9ff"/></linearGradient>`,
    `<path d="${tile}" fill="#000" opacity=".3" filter="url(#soft)" transform="translate(0 12)"/>
    <g clip-path="url(#tile)">
      <image href="${silk}" x="60" y="60" width="904" height="904"/>
      <path d="${notch}" fill="#000" opacity=".42" filter="url(#softer)" transform="translate(0 20)"/>
      <g clip-path="url(#notch)">
        <path d="${notch}" fill="#000"/>
        <ellipse cx="300" cy="700" rx="230" ry="150" fill="#5a2fd0" opacity=".62" filter="url(#glow)"/>
        <ellipse cx="730" cy="700" rx="230" ry="150" fill="#c65fb4" opacity=".62" filter="url(#glow)"/>
      </g>
      ${bars(marks, 'url(#mark)')}
      ${rounded ? `<path d="${tile}" fill="none" stroke="url(#rim)" stroke-width="7"/>` : ''}
    </g>`,
  );
};

const tiny = () => {
  const tile = tilePath(1, 1, 14, 3.2);
  const notch = notchPath({ left: 3, right: 13, top: 1, bottom: 11, radius: 2, shoulder: 0 });
  return drawing(
    16,
    `<clipPath id="tile"><path d="${tile}"/></clipPath>`,
    `<g clip-path="url(#tile)">
      <image href="${silk}" x="1" y="1" width="14" height="14"/>
      <path d="${notch}" fill="#000"/>
      ${bars({ width: 2, gap: 1, heights: [4, 6, 3], bottom: 9, center: 8 }, '#fff')}
    </g>`,
  );
};

const master = await sharp(large({ rounded: true })).png().toBuffer();
const render = (size) => (size === 16 ? sharp(tiny()) : sharp(master).resize(size)).png();

const iconset = path('../../Resources/Assets.xcassets/AppIcon.appiconset/');
rmSync(iconset, { recursive: true, force: true });
mkdirSync(iconset, { recursive: true });
const images = [];
for (const base of [16, 32, 128, 256, 512]) {
  for (const scale of [1, 2]) {
    const filename = `icon_${base}x${base}${scale === 2 ? '@2x' : ''}.png`;
    await render(base * scale).toFile(iconset + filename);
    images.push({ filename, idiom: 'mac', scale: `${scale}x`, size: `${base}x${base}` });
  }
}
writeFileSync(`${iconset}Contents.json`, `${JSON.stringify({ images, info: { author: 'xcode', version: 1 } }, null, 2)}\n`);

await render(512).toFile(path('../../docs/icon.png'));
await render(64).toFile(path('../public/favicon.png'));
await render(64).toFile(path('../public/icon-64.png'));
await render(256).toFile(path('../public/icon-256.png'));
const square = await sharp(large({ rounded: false })).extract({ left: 100, top: 100, width: 824, height: 824 }).png().toBuffer();
await sharp(square).resize(180).removeAlpha().png().toFile(path('../public/apple-touch-icon.png'));
