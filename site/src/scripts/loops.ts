import { motionPaused } from './motion';

const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
const near = new Set<HTMLVideoElement>();
const play = (video: HTMLVideoElement) => {
  if (reduce || motionPaused()) return;
  if (video.preload === 'none') video.preload = 'auto';
  video.play().catch(() => {});
};
const seen = new IntersectionObserver((entries) => {
  for (const entry of entries) {
    const video = entry.target as HTMLVideoElement;
    if (entry.isIntersecting) {
      near.add(video);
      play(video);
    } else {
      near.delete(video);
      video.pause();
    }
  }
}, { rootMargin: '200px' });
for (const video of document.querySelectorAll<HTMLVideoElement>('video.loop')) {
  if (reduce) video.controls = true;
  seen.observe(video);
}
document.addEventListener('motionchange', () => {
  for (const video of near) {
    if (motionPaused()) video.pause();
    else play(video);
  }
});
