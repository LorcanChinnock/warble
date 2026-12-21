import { clipWalls, type Clip } from '../data/clips';
import footage from '../data/footage.json';
import { wallUrl } from '../lib/art';
import { filmUrl, stillUrl } from '../lib/footage';

const startAtShare = 0.45;
const allowedDrift = 90;
const cameraEasing = 'cubic-bezier(0.62, 0, 0.16, 1)';
const reduced = matchMedia('(prefers-reduced-motion: reduce)');

const visitorArrived = new Promise<unknown>((done) => {
  if (!document.querySelector('[data-laptop]') || scrollY > 0) return done(undefined);
  for (const event of ['scroll', 'pointermove', 'pointerdown', 'keydown']) addEventListener(event, done, { once: true, passive: true });
});

async function mountClip(root: HTMLElement) {
  const clip = root.dataset.clip as Clip;
  const name = innerWidth <= 600 ? `${clip}-phone` : clip;
  const scene = root.querySelector<HTMLElement>('.scene')!;
  const video = root.querySelector('video')!;
  const button = root.querySelector('button')!;

  const dressing = new IntersectionObserver((entries) => {
    if (!entries.at(-1)!.isIntersecting) return;
    dressing.disconnect();
    scene.style.backgroundImage = `url(${wallUrl(clipWalls[clip])})`;
    video.poster = stillUrl(`${name}-still`);
  }, { rootMargin: '500px' });
  visitorArrived.then(() => dressing.observe(root));

  const zooms = footage.zooms[clip];
  const length = zooms.at(-1)![0];
  const camera = reduced.matches ? null : scene.animate(
    zooms.map(([at, zoom]) => ({ offset: Math.min(at / length, 1), transform: `scale(${zoom})`, easing: cameraEasing })),
    { duration: length * 1000, fill: 'both' },
  );
  camera?.pause();
  const followVideo = () => {
    if (!camera) return;
    const time = video.currentTime * 1000;
    if (Math.abs(Number(camera.currentTime) - time) > allowedDrift) camera.currentTime = time;
    if (video.paused) camera.pause();
    else if (camera.playState !== 'running' && video.currentTime < length - 0.1) camera.play();
  };
  const label = () => (button.textContent = `${video.paused ? 'Play' : 'Stop'} the clip: ${root.dataset.name}`);
  for (const event of ['playing', 'pause', 'timeupdate', 'seeked']) video.addEventListener(event, followVideo);
  for (const event of ['play', 'pause']) video.addEventListener(event, label);

  let stoppedByVisitor = reduced.matches;
  let near = false;
  const play = () => {
    if (!video.src) video.src = filmUrl(name);
    video.play().catch(() => {});
  };
  button.addEventListener('click', () => {
    stoppedByVisitor = !video.paused;
    if (stoppedByVisitor) video.pause();
    else play();
  });
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) video.pause();
    else if (near && !stoppedByVisitor) play();
  });

  await visitorArrived;
  new IntersectionObserver((entries) => {
    const { isIntersecting, intersectionRatio } = entries.at(-1)!;
    near = isIntersecting && (near || intersectionRatio >= startAtShare);
    if (!near) video.pause();
    else if (!stoppedByVisitor) play();
  }, { threshold: [0, startAtShare] }).observe(root);
}

for (const root of document.querySelectorAll<HTMLElement>('[data-clip]')) mountClip(root);
