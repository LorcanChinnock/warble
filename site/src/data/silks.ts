import type { Wall } from '../lib/art';

export const silks: Record<Wall, { colours: string[]; gloss: number; seed: number; scale: number }> = {
  dusk: { colours: ['0a0d2e', '2733c4', '9a56e8', 'f486a6', 'ffd7a8'], gloss: 0.22, seed: 2.1, scale: 1.5 },
  ember: { colours: ['1a0508', '8c1420', 'ee4a2c', 'ff9a4d', 'ffe3b8'], gloss: 0.2, seed: 9.4, scale: 1.5 },
  ink: { colours: ['020203', '0a0c12', '1a1f2c', '39435c', '8e9ab4'], gloss: 0.16, seed: 21.3, scale: 1.35 },
  moss: { colours: ['07170f', '17573a', '5da667', 'c5dc8c', 'fbf4cf'], gloss: 0.18, seed: 12.2, scale: 1.45 },
  pearl: { colours: ['b9c3d6', 'd9dfeb', 'f1eef2', 'fbeadf', 'ffffff'], gloss: 0.1, seed: 3.3, scale: 1.3 },
  rose: { colours: ['3a0b25', 'b02a68', 'f0719a', 'ffb8b0', 'fff1df'], gloss: 0.2, seed: 26.6, scale: 1.5 },
  sea: { colours: ['04222e', '0a6b86', '38b2c4', 'a9e4dc', 'f6f3d7'], gloss: 0.25, seed: 5.7, scale: 1.4 },
  violet: { colours: ['0d0724', '40229a', '8d62ee', 'd3a8f6', 'fff0f4'], gloss: 0.26, seed: 17.9, scale: 1.5 },
};
