import footage from '../data/footage.json';
import { songs } from '../data/songs';
import { filmUrl } from '../lib/footage';

export type PlayerEvent = 'open' | 'close' | 'skip' | 'previous' | 'pause' | 'play';
type Part = keyof (typeof footage.songs)[number];
type Press = 'previous' | 'toggle' | 'next';

const afterPart: Record<Part, Part | number | null> = {
  arrive: 1,
  pause: null,
  pausedLeave: null,
  pausedReach: null,
  play: 'held',
  previous: 0.5,
  leave: 'rest',
  rest: 0,
  reach: 'held',
  held: 0,
};
const introductionDelay = 1400;
const introductionLength = 3400;
const openDelay = 80;
const closeDelay = 180;
const menuBarReach = 4;
const frameLength = 0.02;

const reduced = matchMedia('(prefers-reduced-motion: reduce)');

export function mountPlayer(root: HTMLElement, tell: (event: PlayerEvent, state: { song: number; paused: boolean }) => void) {
  const reach = root.querySelector<HTMLButtonElement>('.reach')!;
  const controls = root.querySelector<HTMLElement>('.controls')!;
  const toggle = controls.querySelector<HTMLButtonElement>('[data-press="toggle"]')!;
  const status = root.querySelector<HTMLElement>('[role="status"]')!;
  const films = new Map<number, { video: HTMLVideoElement; ready: Promise<void> }>();
  let shown: HTMLElement = root.querySelector('.frame')!;
  let song = 0;
  let turn = 0;
  let open = false;
  let paused = false;
  let introducing = false;
  let met = false;
  let caughtIntroduction = false;
  let offScreen = false;
  let pending: ReturnType<typeof setTimeout> | undefined;

  const film = (index: number) => {
    const known = films.get(index);
    if (known) return known;
    const video = Object.assign(document.createElement('video'), { muted: true, playsInline: true, className: 'frame' });
    video.setAttribute('aria-hidden', 'true');
    reach.before(video);
    const load = async () => {
      const answer = await fetch(filmUrl(`song-${index + 1}`));
      if (!answer.ok) throw new Error(`song ${index + 1}: ${answer.status}`);
      const url = URL.createObjectURL(await answer.blob());
      await new Promise((done, fail) => {
        video.addEventListener('loadeddata', done, { once: true });
        video.addEventListener('error', fail, { once: true });
        video.src = url;
        video.load();
      });
    };
    const made = { video, ready: load() };
    made.ready.catch(() => {
      films.delete(index);
      video.remove();
    });
    films.set(index, made);
    return made;
  };
  const loadNextSong = () => film((song + 1) % songs.length);
  const pauseShown = () => shown instanceof HTMLVideoElement && shown.pause();
  const show = (frame: HTMLElement) => {
    if (frame === shown) return;
    frame.classList.add('on');
    shown.classList.remove('on');
    pauseShown();
    shown = frame;
  };

  async function run(part: Part) {
    const mine = ++turn;
    const { video, ready } = film(song);
    try {
      await ready;
    } catch {
      return;
    }
    if (mine !== turn) return;
    const [start, end] = footage.songs[song][part];
    const next = afterPart[part];
    const seek = (time: number, then: () => void) => {
      video.addEventListener('seeked', () => mine === turn && then(), { once: true });
      video.currentTime = time;
    };
    if (reduced.matches) return seek(end - 0.05, () => show(video));
    const watch = () => {
      if (mine !== turn) return;
      if (video.currentTime >= end - frameLength) {
        if (next === null) return video.pause();
        if (typeof next === 'string') return void run(next);
        video.currentTime = start + next;
      }
      watchNearEnd();
    };
    const watchNearEnd = () => setTimeout(() => requestAnimationFrame(watch), Math.max(0, (end - video.currentTime) * 1000 - 60));
    seek(start, () => {
      show(video);
      video.play().catch(() => {});
      watchNearEnd();
    });
  }
  const carryOn = () => run(open ? (paused ? 'pausedReach' : 'held') : paused ? 'pausedLeave' : 'rest');

  const setOpen = (value: boolean) => {
    clearTimeout(pending);
    if (open === value) return;
    if (!value) introducing = false;
    open = value;
    root.classList.toggle('open', open);
    controls.inert = !open;
    reach.setAttribute('aria-expanded', String(open));
    if (open && met) loadNextSong();
    run(open ? (paused ? 'pausedReach' : 'reach') : paused ? 'pausedLeave' : 'leave');
    tell(open ? 'open' : 'close', { song, paused });
  };
  const setOpenSoon = (value: boolean) => {
    clearTimeout(pending);
    if (introducing && !value) return;
    if (value !== open) pending = setTimeout(setOpen, value ? openDelay : closeDelay, value);
  };
  const introduce = () => {
    if (met || document.hidden || reduced.matches || scrollY > innerHeight / 2) return;
    introducing = true;
    setOpen(true);
    setTimeout(() => {
      if (introducing) setOpen(false);
      introducing = false;
    }, introductionLength);
  };
  const meet = () => {
    if (met && !introducing) return;
    caughtIntroduction = introducing;
    introducing = false;
    if (met) return;
    met = true;
    if (open) loadNextSong();
  };

  const press: Record<Press, () => void> = {
    next() {
      song = (song + 1) % songs.length;
      paused = false;
      loadNextSong();
      run('arrive');
      tell('skip', { song, paused });
      status.textContent = `Playing ${songs[song].title}`;
    },
    previous() {
      paused = false;
      run('previous');
      tell('previous', { song, paused });
      status.textContent = `Playing ${songs[song].title} from the start`;
    },
    toggle() {
      paused = !paused;
      run(paused ? 'pause' : 'play');
      tell(paused ? 'pause' : 'play', { song, paused });
      status.textContent = `${paused ? 'Paused' : 'Playing'} ${songs[song].title}`;
    },
  };
  controls.addEventListener('click', ({ target }) => {
    const button = target instanceof Element && target.closest<HTMLElement>('[data-press]');
    if (!button) return;
    press[button.dataset.press as Press]();
    toggle.setAttribute('aria-label', paused ? 'Play' : 'Pause');
  });

  const isInside = (target: EventTarget | null) => target instanceof Element && root.contains(target);
  addEventListener('pointermove', (event) => {
    if (event.pointerType !== 'touch') setOpenSoon(isInside(event.target));
  });
  document.documentElement.addEventListener('pointerleave', (event) => {
    const leftThroughTheTop = open && event.clientY <= menuBarReach;
    if (event.pointerType !== 'touch' && !leftThroughTheTop) setOpenSoon(false);
  });
  addEventListener('pointerdown', (event) => {
    if (event.pointerType === 'touch' && open && !isInside(event.target)) setOpen(false);
  });
  addEventListener('keydown', (event) => {
    if (event.key !== 'Escape' || !open) return;
    if (controls.contains(document.activeElement)) reach.focus();
    setOpen(false);
  });
  reach.addEventListener('click', (event) => {
    const keepOpen = caughtIntroduction;
    caughtIntroduction = false;
    if (keepOpen) return;
    const fromKeyboard = event.detail === 0;
    const fromTouch = (event as PointerEvent).pointerType === 'touch';
    setOpen(fromKeyboard || fromTouch ? !open : true);
  });
  for (const event of ['pointerdown', 'pointerover', 'focusin']) root.addEventListener(event, meet);

  new IntersectionObserver((entries) => {
    const gone = !entries.at(-1)!.isIntersecting;
    if (gone === offScreen) return;
    offScreen = gone;
    if (!offScreen) return void carryOn();
    turn++;
    pauseShown();
  }).observe(root);
  document.addEventListener('visibilitychange', () => {
    if (offScreen) return;
    if (document.hidden) pauseShown();
    else carryOn();
  });

  run('rest');
  setTimeout(introduce, introductionDelay);
}
