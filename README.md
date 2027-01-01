<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce) and (prefers-color-scheme: dark)" srcset="docs/readme/hero-dark-still.webp">
    <source media="(prefers-reduced-motion: reduce)" srcset="docs/readme/hero-light-still.webp">
    <source media="(prefers-color-scheme: dark)" srcset="docs/readme/hero-dark.webp">
    <img src="docs/readme/hero-light.webp" width="100%" alt="Warble: Change the song. Not the window. A close-up of a Mac with Warble open in its notch. Each time the song skips, the player and the wallpaper change colour with it.">
  </picture>
</p>

<p align="center">
  Warble puts play, pause and skip in your Mac's notch,<br>
  so you never go looking for the player.
</p>

<p align="center">
  <a href="https://warble.lorcanwashere.com/#install"><b>Download</b></a> &nbsp;·&nbsp;
  <a href="https://warble.lorcanwashere.com">Website</a> &nbsp;·&nbsp;
  <a href="https://warble.lorcanwashere.com/docs/get-started/">User guide</a> &nbsp;·&nbsp;
  <a href="#where-it-stands">Where it stands</a> &nbsp;·&nbsp;
  <a href="CHANGELOG.md">Changelog</a>
</p>

<p align="center">
  <a href="https://github.com/LorcanChinnock/warble/releases/latest"><img src="https://img.shields.io/github/v/release/LorcanChinnock/warble?label=version" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/macOS-15%2B-black" alt="macOS 15 or later">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0-blue" alt="GPL-3.0 license"></a>
  <a href="https://github.com/sponsors/LorcanChinnock"><img src="https://img.shields.io/badge/sponsor-%E2%99%A5-ea4aaa" alt="Sponsor Warble"></a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/readme/states-dark.webp">
    <img src="docs/readme/states-light.webp" width="100%" alt="The same Mac screen three times. Nothing playing: a plain black notch. A song starts: its cover on one side of the notch and moving bars on the other. You point at it: the notch opens into a player.">
  </picture>
</p>

When nothing is playing, Warble clears the notch and uses no CPU. When a song starts, its cover and a few moving bars appear either side. Point at the notch and it opens. Click the song to go to the app playing it.

## Install

[Download Warble](https://github.com/LorcanChinnock/warble/releases/latest/download/Warble.dmg), open **Warble.dmg** and drag Warble into Applications.

Or paste this into Terminal. It downloads the same release, checks it against the release's published checksum, and copies Warble into Applications ([read the script](site/public/install.sh)):

```sh
curl -fsSL https://warble.lorcanwashere.com/install.sh | bash
```

It needs macOS 15 or later, on Apple silicon or Intel. To remove Warble, quit it and drag it from Applications to the Trash. [Remove Warble](https://warble.lorcanwashere.com/docs/remove-warble/) covers clearing its settings, and has a Terminal command that does it for you. The [user guide](https://warble.lorcanwashere.com/docs/get-started/) covers the rest. Warble follows your Mac's language: English, German, Spanish, French, Italian, Japanese, Korean, Brazilian Portuguese or Simplified Chinese.

## Small player. Everything you need.

<table>
<tr>
<td width="50%" valign="top"><img src="docs/readme/jump.webp" width="100%" alt="The playback bar being dragged to 2:30 in the open notch"><br><b>Jump to any part of a song</b><br>Drag along the bar and let go at the bit you like.</td>
<td width="50%" valign="top"><img src="docs/readme/speakers.webp" width="100%" alt="A menu under the open notch, with Living Room picked instead of MacBook Air Speakers"><br><b>Switch speakers</b><br>Choose your Mac, headphones or AirPods without opening Control Centre.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="docs/readme/volume.webp" width="100%" alt="The volume bar being dragged up in the open notch"><br><b>Change the volume</b><br>Drag the bar, or slide two fingers up or down over the notch.</td>
<td width="50%" valign="top"><img src="docs/readme/drawn.webp" width="100%" alt="A small black notch with a song title, drawn at the top of a screen that has none"><br><b>Works without a notch</b><br>On other displays, or with the lid closed, Warble draws one.</td>
</tr>
</table>

- **Works with what you play.** Apple Music, Spotify, podcast apps and video in your browser.
- **Has the rest of the controls.** Shuffle and repeat are there when the app has them.
- **Takes gestures.** With two fingers over the notch, slide sideways to move through the song, or flick sideways to skip.
- **Remembers the last song.** Once a paused song leaves, point at the notch to bring it back. It's kept in memory only.
- **Works with VoiceOver,** and follows Increase Contrast and Reduce Motion.
- **Updates itself** if you agree, while your music keeps playing.

Right-click the notch or use the menu bar icon for Settings, where you can choose how long a paused song stays, how big the open notch is and the typeface for song titles.

## Where it stands

Each release is played, paused and skipped by a script on GitHub's Macs before it's published, using a made-up music player. The update from the version before is tested there too. When their code changes, another script turns Open at login on and off, and presses Allow in the music permission prompt.

Checks by hand have been on one Apple silicon Mac. In the last round, before 1.0, nobody tried switching speakers, an external display, the music permission prompt or opening Warble at login. Intel Macs are tested by script only, and a failure there doesn't hold up a release.

## Privacy

Warble collects nothing. It has no account, no cloud and no analytics, and it goes online only to check for updates, after you agree, and to find the album cover for a song playing in your browser, which sends just its title and artist to Apple's iTunes Search. When you click the artist, it asks Spotify or YouTube for the artist's page.

## Contributing

Bug reports, ideas and pull requests are welcome. [CONTRIBUTING.md](CONTRIBUTING.md) explains how to build Warble from source, run the tests and send a change. To report a security problem, see [SECURITY.md](SECURITY.md).

Warble shares its repository layout, tooling and release pipeline with [Shot](https://github.com/LorcanChinnock/shot), a screenshot app by the same author.

## Lorcan was here

Warble is one of Lorcan’s projects. They all live in a field of ash that keeps the footprints of everyone who walks it. [Come and walk it](https://lorcanwashere.com/#warble).

## Support

Warble is free, with no ads. [Sponsoring](https://github.com/sponsors/LorcanChinnock) keeps it that way.

## License

Warble is free software under the [GNU General Public License v3.0](LICENSE).

## Acknowledgements

Warble updates itself with [Sparkle](https://sparkle-project.org), under the MIT license, and reads what's playing with [MediaRemote Adapter](https://github.com/ungive/mediaremote-adapter), under the BSD 3-Clause license. See [Acknowledgements](Resources/Acknowledgements.txt).
