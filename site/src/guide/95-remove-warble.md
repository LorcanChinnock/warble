---
title: Remove Warble
summary: Quit Warble, delete it, and clear away what it keeps on your Mac.
group: Help
---

## Remove Warble

1. If you turned on **Open at login**, open **Settings…** from the Warble icon in the menu bar and turn it off on the **General** tab.
2. Click the Warble icon in the menu bar and choose **Quit Warble**. If you've hidden the icon, right-click the notch instead.
3. In Finder, open your Applications folder and drag **Warble** to the Trash.

This leaves your settings on your Mac, so installing Warble again picks up where you left off.

## Clear away what it keeps

Warble keeps very little: its settings and a small cache from checking for updates. None of it ever leaves your Mac. To delete it, remove Warble first, then:

1. In Finder, press <kbd>⌘⇧G</kbd>, go to `~/Library/Caches`, and drag the **com.lorcanwashere.Warble** folder to the Trash.
2. Then go to `~/Library/Preferences` and drag **com.lorcanwashere.Warble.plist** to the Trash. If `~/Library/Application Support` or `~/Library/HTTPStorages` has anything named **com.lorcanwashere.Warble**, drag that to the Trash too.
3. If you used Warble before its ID changed, do the same for anything named **dev.lorcan.Warble**.

> [!NOTE]
> If you let Warble control Music or Spotify, it may still be listed in System Settings › Privacy & Security › Automation. Once Warble is gone, that entry does nothing.

## Or use Terminal

Paste this into Terminal and press <kbd>Return</kbd>. It quits Warble and moves it to the Trash, and leaves your settings and the permission you gave it to control other apps, such as Music, in place:

```sh
curl -fsSL https://warble.lorcanwashere.com/uninstall.sh | bash
```

To delete its settings, that permission and its cache as well, use this line instead:

```sh
curl -fsSL https://warble.lorcanwashere.com/uninstall.sh | bash -s -- --everything
```

If you turned on **Open at login**, also remove Warble in **System Settings › General › Login Items & Extensions**. A command can't do that for you.

> [!NOTE]
> If you installed Warble with Homebrew in the past, run `brew uninstall --cask warble` instead, or `brew uninstall --cask --zap warble` to delete its settings and cache as well.
