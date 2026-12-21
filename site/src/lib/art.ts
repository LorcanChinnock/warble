export type Wall = 'dusk' | 'ember' | 'ink' | 'moss' | 'pearl' | 'rose' | 'sea' | 'violet';

const files = import.meta.glob<string>('../art/walls/*.webp', { query: '?url', import: 'default', eager: true });

export const wallUrl = (wall: Wall) => files[`../art/walls/${wall}.webp`];
