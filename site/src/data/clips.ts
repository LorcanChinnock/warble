import type { Wall } from '../lib/art';

export type Clip = 'jump' | 'speakers' | 'loudness' | 'drawn' | 'quiet' | 'wake';

export const clipWalls: Record<Clip, Wall> = {
  jump: 'rose',
  speakers: 'sea',
  loudness: 'ink',
  drawn: 'moss',
  quiet: 'violet',
  wake: 'dusk',
};
