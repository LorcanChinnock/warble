import type { Kind } from '../lib/changelog';

export const entries: Record<number, { text?: string; kind?: Kind }> = {
  558: { text: 'make the update window ask once, fit its notes and float as a card' },
  540: { text: 'put Check for Updates under Settings and take About Warble out of the menu', kind: 'changed' },
  501: { text: 'translate the 18 labels that still showed in English' },
  88: { text: 'close the part of Warble that reads what’s playing when Warble is force quit' },
  67: { text: 'read and control what’s playing through a helper built into Warble' },
};
