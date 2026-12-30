import { songs } from '../data/songs';
import { wallUrl, type Wall } from '../lib/art';
import { plane, type Corners } from './plane';
import { mountPlayer } from './player';
import { mountSilk } from './silk';

const laptop = document.querySelector<HTMLElement>('[data-laptop]')!;
const screen = laptop.querySelector<HTMLElement>('.screen')!;
const notch = laptop.querySelector<HTMLElement>('.notch')!;
const small = matchMedia('(max-width: 1100px)');
const corners = (): Corners => JSON.parse((small.matches ? laptop.dataset.whole : laptop.dataset.macro)!);

const fit = plane(screen, corners, screen.offsetWidth, screen.offsetHeight);
small.addEventListener('change', fit);

const papers = new Map<Wall, HTMLImageElement>();
const changeWallpaper = async (wall: Wall) => {
  if (!papers.has(wall)) {
    const image = Object.assign(new Image(), { className: 'paper', alt: '', src: wallUrl(wall) });
    notch.before(image);
    papers.set(wall, image);
  }
  const next = papers.get(wall)!;
  await next.decode().catch(() => {});
  papers.forEach((image) => image.classList.toggle('on', image === next));
};

const reduced = matchMedia('(prefers-reduced-motion: reduce)');
let wall = songs[0].wall;
let silk: Awaited<ReturnType<typeof mountSilk>> = null;
const startSilk = async () => {
  const opening = wall;
  silk = await mountSilk(screen, {
    opening,
    before: notch,
    fit: 'stretch',
    strength: 0.9,
    ended() {
      silk = null;
      changeWallpaper(wall);
    },
  });
  if (wall !== opening || reduced.matches) silk?.end();
};
const picture = laptop.querySelector<HTMLImageElement>('picture img')!;
if (!reduced.matches) picture.decode().then(startSilk, () => {});
reduced.addEventListener('change', () => reduced.matches && silk?.end());

mountPlayer(notch, (event, { song, paused }) => {
  if (event === 'open' || event === 'close') laptop.classList.toggle('near', event === 'open');
  if (event === 'open' && !silk) new Image().src = wallUrl(songs[(song + 1) % songs.length].wall);
  if (event === 'skip') {
    wall = songs[song].wall;
    if (silk) silk.change(wall);
    else changeWallpaper(wall);
  }
  screen.classList.toggle('dim', paused);
});
