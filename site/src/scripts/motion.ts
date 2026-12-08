const key = 'warble-motion';
const root = document.documentElement;

export const motionPaused = () => root.dataset.motion === 'paused';

const apply = (paused: boolean) => {
  root.dataset.motion = paused ? 'paused' : 'playing';
  for (const button of document.querySelectorAll<HTMLButtonElement>('[data-motion-toggle]')) {
    button.querySelector('span')!.textContent = paused ? 'Play animation' : 'Pause animation';
  }
  document.dispatchEvent(new Event('motionchange'));
};

let stored = false;
try { stored = localStorage.getItem(key) === 'paused'; } catch {}
apply(stored);

for (const button of document.querySelectorAll<HTMLButtonElement>('[data-motion-toggle]')) {
  button.addEventListener('click', () => {
    const paused = !motionPaused();
    try { localStorage.setItem(key, paused ? 'paused' : 'playing'); } catch {}
    apply(paused);
  });
}
