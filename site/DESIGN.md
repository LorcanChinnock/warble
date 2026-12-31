---
name: Warble
description: A close-up of a real Mac, with Warble working in its notch.
colors:
  paper: "#f1f3f7"
  paper-dark: "#08090c"
  ink: "#0c0e13"
  ink-dark: "#f3f4f6"
  soft: "#4b5261"
  soft-dark: "#a9afbb"
  raise: "#ffffff"
  raise-dark: "#15171c"
  raise-2: "#e3e7ee"
  raise-2-dark: "#22252c"
  accent: "#9254e8"
  on-accent: "#ffffff"
  notch: "#000000"
typography:
  display:
    fontFamily: "Onest, system-ui, sans-serif"
    fontSize: "clamp(46px, 5.9vw, 92px)"
    fontWeight: 500
    lineHeight: 0.98
    letterSpacing: "-0.055em"
  headline:
    fontFamily: "Onest, system-ui, sans-serif"
    fontSize: "clamp(36px, 4.4vw, 64px)"
    fontWeight: 500
    lineHeight: 1.04
    letterSpacing: "-0.05em"
  title:
    fontFamily: "Onest, system-ui, sans-serif"
    fontSize: "24px"
    fontWeight: 600
    lineHeight: 1.2
    letterSpacing: "-0.03em"
  body:
    fontFamily: "Onest, system-ui, sans-serif"
    fontSize: "18px"
    fontWeight: 400
    lineHeight: 1.55
  command:
    fontFamily: "ui-monospace, 'SF Mono', Menlo, monospace"
    fontSize: "14px"
    fontWeight: 500
    lineHeight: 1.6
rounded:
  key: "6px"
  copy: "11px"
  command: "18px"
  clip: "30px"
  panel: "36px"
  pill: "99px"
spacing:
  gutter: "clamp(16px, 2.8vw, 40px)"
  grid: "20px"
  section: "120px"
components:
  cta:
    backgroundColor: "{colors.ink}"
    textColor: "{colors.raise}"
    rounded: "{rounded.pill}"
    height: "54px"
    padding: "0 28px"
  cta-hover:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.on-accent}"
  copy-button:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.on-accent}"
    rounded: "{rounded.copy}"
    height: "50px"
---

# Design

## Overview

Warble's mood is "black, quiet, gone when not needed". The site shows that by putting the visitor close to a real Mac and letting them use it. A rendered laptop fills the first screen, and a real recording of Warble works in its notch.

Colour comes from the wallpapers and the album covers. Everything around them is grey, ink and space, so the notch stays the blackest thing on the page.

It must never be mistaken for Shot's site, which is one chat on yellow.

## Colors

- **Paper and ink** carry the page: a cool grey in light, near-black in dark. Both follow the system, through `light-dark()`.
- **Soft** is for text that supports a heading. It passes 4.5:1 on paper in both schemes. With more contrast asked for, it becomes ink.
- **Violet** is the icon's. It means "this is the thing to press": the Copy button, and a main button under the pointer. It also marks the footer's underscore, selected text and the focus ring on footage. It never fills a section.
- **Wallpapers** (`src/art/walls`) are the only other colour. Each clip has its own, and each song changes the laptop's, its colours rippling out from the notch. The first screen opens on dusk, the icon's wallpaper, with a purple album cover to match.

## Typography

One family, Onest, self-hosted. Headings are large, medium weight and tightly set; they never go bold. The press kit's title is the one larger than the home page's, up to 148px. Body text stays under 62 characters wide. The monospaced font is for commands only.

Headings name the feature in plain words: "Switch speakers", not a slogan.

## Layout

- The page runs the full width, inside one gutter.
- The first screen fits 1280 by 800, with the button showing.
- **Wider than 1100px,** the tilted close-up runs off the right edge, with the words bottom left. Its lower third fades into the page, so the laptop never ends in a hard line.
- **Up to 1100px,** the whole laptop faces the front, under the words, and moves in when the player opens.
- Features sit two then three across, so the first two lead. They go to two across on a tablet and one on a phone.
- 16px gutters on a phone. Nothing scrolls sideways.

## Elevation & Depth

Depth comes from the laptop and the clips, which look like objects. A clip has a black edge, a hairline and one soft shadow in light, with no shadow in dark. Text never sits on a card.

## Shapes

Buttons are pills. Screens have the rounded corners of a Mac's. A clip's inner corner is its outer corner less the width of its edge, so the two stay parallel.

## Components

- **Header** (`Header.astro`): the menu, fixed at the top. It has no background at the top of the page, so the first screen's glow runs behind it, and fades to paper as soon as the page scrolls.
- **Laptop** (`Laptop.astro`): the player on the first screen. Opens on hover, focus and Enter, or a tap. Every button in the recording works, except the sliders.
- **Clip** (`Clip.astro`): one feature in a screen. Plays whenever it's on screen, and isn't a button. Under Reduce Motion it's a still that plays when pressed.
- **Command** (`Copy.astro`): a black bar with a violet Copy button.
- **Guide search** (`GuideSearch.astro`): a filled row at the top of the guide's sidebar, the same width and corners as the page list's rows, with a magnifying glass and no outline until it has focus. Results replace the page list, in its style.
- **Send to my Mac** (`SendToMac.astro`): takes the command's place on a touch screen.
- **Press kit** (`pages/press/index.astro`): the film leads, in a full-width screen with a Clip's black edge, under a large title and Download everything. Then the pictures, two across then three, each one a link that downloads it, with its size and a round download button that turns violet under the pointer. The words have Copy buttons, and the facts are a plain grid. The icon is shown on light and on dark.
- **Footer** (`Footer.astro`): the Lorcan was here stamp (`Stamp.astro`), linking to lorcanwashere.com, and "Not affiliated with Apple". The stamp is the block letters from lorcanwashere.com in ink. Its violet footprints (`Trail.astro`) walk in from the left edge of the page to the stamp, then off the right edge of the page. On a phone they only walk off to the right, and the stamp lines up with the links below it. The trail is faint, and every few seconds fresh footprints cross it and fade, only while the footer is on screen. Under Reduce Motion the trail is solid and still. Screen readers hear "Made by Lorcan".

## Do's and Don'ts

- Do show real footage of Warble. Never draw an imitation.
- Do play only made-up songs, with covers drawn for the site (`studio/albums`). Never use a real artist's name or artwork.
- Do move only what the visitor moved. As the page opens, the player opens itself once and the wallpaper flows for about five seconds, then both wait for them. Each home page clip's wallpaper flows once as the visitor scrolls to it, then rests. The guide's stay still.
- Do give everything that moves a still version for reduced motion.
- Do keep buttons and links at least 44px on any touch screen, tablets included, with a focus ring that shows in light and dark.
- Do keep "Free" on the first screen at every size. On a phone held sideways, Safari's bars leave about 300px, so the hero's words shrink and "Free. macOS 15 or later" stays beside the button.
- Don't fill a screen with flat colour or leave one empty.
- Don't tell people what to do with the page ("Point at the notch"). Show it working.
- Don't add pause buttons, confetti, shaking, or anything that drifts.
- Don't make up a claim, a review or a number.
