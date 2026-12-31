import { songs } from './songs.ts';

const songCard = (song: number, headline: string, lede: string) => ({
  song,
  headline,
  lede,
  alt: `${headline}${headline.endsWith('.') ? '' : '.'} ${lede} Beside the words, Warble is open in a Mac's notch, playing ${songs[song].title}.`,
});

export const cards = {
  home: songCard(0, 'Change the song. Not the window.', "Play, pause and skip in your Mac's notch."),
  'notch-apps': songCard(6, 'Warble and other notch apps', "What Warble does and doesn't do, and when another notch app fits better."),
};
