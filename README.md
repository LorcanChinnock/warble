<p align="center">
  <img src="docs/readme/banner.svg" width="100%" alt="The word Warble in a black notch, its letters bobbing along to a tune. A small yellow bird sits on the letter l and sings, and music notes drift out across the notch.">
</p>

<h3 align="center">Your music, in your Mac's notch.</h3>

<p align="center">
  See what's playing, and play, pause or skip without leaving what you're doing.<br>
  Free and open source, with no account, no cloud and no analytics.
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
  <img src="docs/readme/three-states.webp" width="100%" alt="The top of the same Mac screen three times. Nothing playing: a plain black notch. A song starts: album art on one side of the notch and moving bars on the other. You point at it: the notch opens into a player with the song, a playback bar, buttons and volume.">
</p>

When nothing is playing, Warble hides behind the notch and uses no CPU. When a song starts, the album art and a few moving bars appear either side of it. Point at the notch and it opens. Click the song to go to the app playing it.

## Install

[Download Warble](https://github.com/LorcanChinnock/warble/releases/latest/download/Warble.dmg), open **Warble.dmg** and drag Warble into Applications.

Or paste this into Terminal. It downloads the same release, checks it against the release's published checksum, and copies Warble into Applications ([read the script](site/public/install.sh)):

```sh
curl -fsSL https://warble.lorcanwashere.com/install.sh | bash
```

It needs macOS 15 or later, on Apple silicon or Intel. To remove Warble, run `curl -fsSL https://warble.lorcanwashere.com/uninstall.sh | bash`. The [user guide](https://warble.lorcanwashere.com/docs/get-started/) covers the rest. Warble follows your Mac's language: English, German, Spanish, French, Italian, Japanese, Korean, Brazilian Portuguese or Simplified Chinese.

## What it does

<table>
<tr>
<td width="50%" valign="top"><img src="docs/media/skip.gif" width="100%" alt="The notch opens as the pointer reaches it, and a press of skip changes the song and its colours"><br><b>Skip a song</b><br>Play, pause and skip from the notch. Shuffle and repeat are there when the app has them.</td>
<td width="50%" valign="top"><img src="docs/media/scrub.gif" width="100%" alt="The playback bar being dragged from the start of a song to 2:12"><br><b>Find your place</b><br>Drag the bar to move through the song.</td>
</tr>
<tr>
<td width="50%" valign="top"><img src="docs/media/volume.gif" width="100%" alt="The volume slider being dragged up and down in the open notch"><br><b>Turn it up or down</b><br>Drag the slider, or slide two fingers up or down over the notch.</td>
<td width="50%" valign="top"><img src="docs/media/player.png" width="100%" alt="The open notch with a song playing. A small laptop icon sits beside the volume slider"><br><b>Switch speakers</b><br>The icon beside the volume sends your Mac’s sound to its own speakers, headphones or AirPods.</td>
</tr>
</table>

- **Works with your player.** Apple Music, Spotify, podcast apps and video in your browser.
- **Takes gestures.** With two fingers over the notch, slide sideways to move through the song, or flick sideways to skip.
- **Remembers the last song.** Once a paused song leaves, point at the notch to bring it back. It's kept in memory only.
- **Draws a notch if you don't have one,** on an older Mac or an external display.
- **Works with VoiceOver,** and follows Increase Contrast and Reduce Motion.
- **Updates itself** if you agree, while your music keeps playing.

Right-click the notch or use the menu bar icon for Settings, where you can choose how long a paused song stays, how big the open notch is and the typeface for song titles.

## Where it stands

Each release is played, paused and skipped by a script on GitHub's Macs before it's published, using a made-up music player. The update from the version before is tested there too.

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
