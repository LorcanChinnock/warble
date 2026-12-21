const reduced = matchMedia('(prefers-reduced-motion: reduce)');
const stoppedByVisitor = new WeakSet<HTMLVideoElement>();

const play = (video: HTMLVideoElement) => {
  if (video.preload === 'none') video.preload = 'auto';
  video.play().catch(() => {});
};
const near = new IntersectionObserver((entries) => {
  for (const { target, isIntersecting } of entries) {
    const video = target as HTMLVideoElement;
    if (!isIntersecting) video.pause();
    else if (!reduced.matches && !stoppedByVisitor.has(video)) play(video);
  }
}, { rootMargin: '200px' });

for (const video of document.querySelectorAll<HTMLVideoElement>('video.loop')) {
  const show = () => video.setAttribute('aria-pressed', String(!video.paused));
  video.addEventListener('play', show);
  video.addEventListener('pause', show);
  const flip = () => {
    if (video.paused) {
      stoppedByVisitor.delete(video);
      play(video);
    } else {
      stoppedByVisitor.add(video);
      video.pause();
    }
  };
  video.addEventListener('click', flip);
  video.addEventListener('keydown', (event) => {
    if (event.key !== 'Enter' && event.key !== ' ') return;
    event.preventDefault();
    flip();
  });
  near.observe(video);
}
