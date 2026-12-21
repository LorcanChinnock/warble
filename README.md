<p align="center">
  <img src="docs/icon.png" width="128" height="128" alt="Warble app icon">
</p>

<h1 align="center">Warble <sup>beta</sup></h1>

<p align="center">
  Your music, in your Mac's notch.<br>
  Free, open source, and private: no account, no cloud, no analytics.
</p>

<p align="center">
  <a href="https://github.com/LorcanChinnock/warble/releases/latest"><img src="https://img.shields.io/github/v/release/LorcanChinnock/warble?include_prereleases&label=version" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/status-beta-yellow" alt="Beta">
  <img src="https://img.shields.io/badge/macOS-15%2B-black" alt="macOS 15 or later">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0-blue" alt="GPL-3.0 license"></a>
  <a href="https://github.com/sponsors/LorcanChinnock"><img src="https://img.shields.io/badge/sponsor-%E2%99%A5-ea4aaa" alt="Sponsor Warble"></a>
</p>

<p align="center">
  <a href="https://warble.lorcanwashere.com/#install"><b>Download</b></a> ·
  <a href="https://warble.lorcanwashere.com">Website</a> ·
  <a href="https://warble.lorcanwashere.com/docs/get-started/">User guide</a> ·
  <a href="CHANGELOG.md">Changelog</a>
</p>

<p align="center">
  <img src="docs/media/skip.gif" width="480" alt="The notch opening on hover, then skipping to the next track">
</p>

Warble shows what's playing in the notch at the top of your Mac's screen. Hover over the notch to see the song, and click it to open the app playing it, then play, pause, skip or switch speakers. When nothing is playing, it stays out of sight, and pointing at the notch brings back the last song so you can play it again.

Warble is in beta: it works, and it's still being built.

## Install

[Download Warble](https://github.com/LorcanChinnock/warble/releases/latest/download/Warble.dmg), open **Warble.dmg** and drag Warble into Applications.

Or paste this into Terminal. It downloads the same release, checks it against the release's published checksum, and copies Warble into Applications ([read the script](site/public/install.sh)):

```sh
curl -fsSL https://warble.lorcanwashere.com/install.sh | bash
```

It needs macOS 15 or later, on Apple silicon or Intel. To remove Warble, run `curl -fsSL https://warble.lorcanwashere.com/uninstall.sh | bash`. The [user guide](https://warble.lorcanwashere.com/docs/get-started/) covers the rest. Warble follows your Mac's language: English, German, Spanish, French, Italian, Japanese, Korean, Brazilian Portuguese or Simplified Chinese.

## Features

- **What's playing, in the notch.** The album art sits on one side, and on the other a few bars move while it plays. Open it to see the song on a soft glow in the album art's colours. The title and bars take a touch of the album's colour too, and Settings has a choice of typeface for the title.
- **Controls.** Play, pause, skip, move through the song, and turn shuffle and repeat on or off when the app has them. Drag the volume bar or click the speaker beside it to mute, or scroll over the notch with two fingers: up and down changes the volume, sliding sideways moves through the song and a quick sideways flick skips.
- **Switch speakers.** Move your Mac's sound to its own speakers, headphones or AirPods from the notch.
- **Any player.** Apple Music, Spotify, podcast apps and video in your browser.
- **Calm by default.** A paused song stays until something else plays, or for 10 seconds or a minute if you choose that in Settings. Once it leaves, pointing at the notch brings that song back on a small card with a play button, kept in memory only. When nothing is playing, it hides behind the notch and uses no CPU.
- **Every Mac.** A main display without a notch, on a Mac without one or an external display, gets a notch Warble draws at the top.
- **For everyone.** Works with VoiceOver, and follows Increase Contrast and Reduce Motion.
- **Little to set up.** The first time you open Warble, a short window shows what it does and offers to open it at login. Settings is a standard Mac window with tabs. Its Notch tab has a live preview of the notch above the settings that change it, and its About tab shows your version and whether you're up to date. Right-click the notch, or use the menu bar icon, for Settings, updates and Quit. You can hide the icon in Settings if you'd rather not see it.
- **Updates itself.** Warble checks once a day if you agree, and a small dot on the menu bar icon shows when there's a new version. Its update window lists what changed since your version, and installing takes a few seconds while your music keeps playing.

<p align="center">
  <img src="docs/media/play-pause.gif" width="480" alt="The pointer opens the notch, then pauses and plays the song">
</p>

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
