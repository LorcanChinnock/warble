import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { download, latestRelease, releaseDate } from './release';
import { zip } from './zip';

export interface PressPicture {
  source: string;
  file: string;
  title: string;
  alt: string;
}
export interface Fact {
  name: string;
  value: string;
  href?: string;
}

const release = latestRelease();
const longDate = (day?: string) => day && new Intl.DateTimeFormat('en-GB', { dateStyle: 'long', timeZone: 'UTC' }).format(new Date(day));

export const permission = "Use any of it, in writing or in a video. You don't need to ask first.";
export const songsNote = 'Every song, artist and album cover is made up, so the pictures are free to publish.';
export const email = 'press@lorcanwashere.com';
export const repo = 'https://github.com/LorcanChinnock/warble';
export const site = 'https://warble.lorcanwashere.com';

export const words = [
  { name: 'Headline', text: 'Change the song. Not the window.' },
  { name: 'One line', text: "Warble is a free, open-source Mac app that shows what's playing in the notch and controls it, with no account, no cloud and no analytics." },
  { name: 'One paragraph', text: "Hover over your Mac's notch and Warble shows the song that's playing, on a soft glow in the album art's colours, with buttons to play, pause, skip, change the volume and switch speakers. It works with Apple Music, Spotify, podcast apps and video in the browser. On a Mac without a notch, or on an external display, it draws a notch of its own. When nothing is playing, Warble draws nothing and uses no CPU. It's made by one developer, Lorcan, and is free software under the GPL-3.0 license." },
];

export const facts: Fact[] = [
  { name: 'Price', value: 'Free, with no ads and no paid tier' },
  { name: 'Needs', value: 'macOS 15 or later, on Apple silicon or Intel' },
  { name: 'Latest version', value: [release.version, longDate(release.date)].filter(Boolean).join(', '), href: '/changelog/' },
  { name: 'Version 1.0', value: longDate(releaseDate('1.0.0'))! },
  { name: 'Made by', value: 'Lorcan, one developer', href: 'https://lorcanwashere.com' },
  { name: 'Privacy', value: 'No account, no cloud and no analytics', href: '/privacy/' },
  { name: 'Source code', value: 'github.com/LorcanChinnock/warble', href: repo },
  { name: 'License', value: 'GPL-3.0', href: `${repo}/blob/main/LICENSE` },
  { name: 'Languages', value: 'English, German, Spanish, French, Italian, Japanese, Korean, Brazilian Portuguese and Simplified Chinese' },
];

export const pictures: PressPicture[] = [
  { source: 'src/press/on-a-mac-dark.jpg', file: 'warble-on-a-mac-dark.jpg', title: 'On a Mac, dark', alt: "A MacBook's screen close up on black, with Warble open in the notch playing Second Moon." },
  { source: 'src/press/on-a-mac-light.jpg', file: 'warble-on-a-mac-light.jpg', title: 'On a Mac, light', alt: "A MacBook's screen close up on white, with Warble open in the notch playing Slack Water." },
  { source: 'src/press/player.jpg', file: 'warble-player.jpg', title: 'The open player', alt: 'Warble open at the top of a purple desktop: the cover, title, position, play, skip and volume.' },
  { source: 'src/press/speakers.jpg', file: 'warble-speakers.jpg', title: 'Switching speakers', alt: "Warble open with its speaker menu, choosing Living Room instead of the Mac's own speakers." },
  { source: 'src/press/volume.jpg', file: 'warble-volume.jpg', title: 'Changing the volume', alt: 'The pointer dragging the volume bar in the open player.' },
  { source: 'src/press/closed-notch.jpg', file: 'warble-closed-notch.jpg', title: 'Closed, with a song on', alt: 'The closed notch with a small album cover on the left and moving bars on the right.' },
  { source: 'src/press/no-notch.jpg', file: 'warble-no-notch.jpg', title: 'On a display without a notch', alt: 'A notch drawn by Warble on an external display, with the cover, the title Orchard Hours and moving bars.' },
  { source: '../docs/media/settings-notch.png', file: 'warble-settings.png', title: 'Settings', alt: "Warble's Settings window, with a preview of the notch above its options." },
];
export const film = { source: 'src/press/film.mp4', file: 'warble-film.mp4' };
export const icon = { source: '../Resources/Assets.xcassets/AppIcon.appiconset/icon_512x512@2x.png', file: 'warble-icon.png' };
export const kitFile = 'warble-press-kit.zip';

const read = (source: string) => readFileSync(resolve(process.cwd(), source));

const notes = () => [
  'Warble press kit', `${permission}\n${songsNote}\nPlease don't change the icon's colours or shape.`,
  ...words.map(({ name, text }) => `${name}\n${text}`),
  `Facts\n${facts.map(({ name, value }) => `${name}: ${value}`).join('\n')}`,
  `Links\nWebsite: ${site}\nDownload: ${download}\nPress kit: ${site}/press/\nQuestions: ${email}\nReport a bug: ${repo}/issues`,
].join('\n\n') + '\n';

export const pressFiles = new Map<string, Uint8Array>([...pictures, film, icon].map(({ source, file }) => [file, read(source)]));
pressFiles.set(kitFile, zip(
  [{ name: 'Warble press kit/Read me.txt', data: Buffer.from(notes()) }, ...[...pressFiles].map(([name, data]) => ({ name: `Warble press kit/${name}`, data }))],
  release.date ?? '2026-12-28',
));

export const sizeOf = (file: string) => {
  const megabytes = pressFiles.get(file)!.length / 1e6;
  return megabytes < 1 ? `${Math.round(megabytes * 1000)} KB` : `${megabytes.toFixed(1)} MB`;
};
