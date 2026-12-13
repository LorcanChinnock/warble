---
title: Updates
summary: How Warble finds a new version and tells you about it, and how the Software Update window installs it.
group: Reference
---

Warble updates itself. If you let it, it checks once a day, and when there's a new version a small dot appears on its menu bar icon.

## How Warble checks

The second time you open Warble, it asks once whether to check for updates automatically. If you choose **Check Automatically**, it checks once a day. Choose **Don't Check**, or close the question, and it only checks when you ask. You can change your answer at any time with **Check for updates automatically**, on the About tab of [Settings](/docs/settings/#about).

To check right away, click Warble's icon in the menu bar, or right-click the notch, and choose **Check for Updates…**. The Software Update window opens and says **Checking for updates…**, with **Cancel** to stop. If you already have the newest version, the window says **Warble is up to date**. If the check fails, the window says why and has a **Try Again** button.

## See whether Warble is up to date

The About tab of Settings shows the version you have, with a line under it:

- **Up to date · checked today at 09:12**, with a green dot, after a check since Warble opened found nothing new.
- **Last checked today at 09:12**, with a grey dot, when the last check was before Warble last opened. Click **Check for Updates…** to check again.
- **Checking for updates…** while a check runs.
- **Version 1.0.0 is available**, with a yellow dot, when there's a new version. It says **is ready** instead once Warble has downloaded it. Click **Update…** to see it.
- **Couldn't reach the update server. Check your connection.**, with a grey dot, when a check failed. Click **Try Again** once you're back online.
- **The update downloaded but couldn't be installed.**, with a grey dot, when a new version arrived but something went wrong while installing it. Click **Try Again** to download it afresh.

## When there's a new version

The menu bar icon keeps its three bars and gains a small dot at its top right. In both menus, **Update to 1.0.0…**, with the new version's number and a yellow dot, takes the place of **Check for Updates…**. Choose it to open the Software Update window.

When the daily check finds a new version, the Software Update window also opens by itself, on top of your other windows. It doesn't take the keyboard from what you're typing in, and if you close it, the menu item brings it back.

![Warble's menu bar menu open, with Open the Notch, Settings…, Update to 1.0.0… and a yellow dot, and Quit Warble](../../../docs/media/menu-update.png "The menu item that opens the waiting update.")

If you let Warble check automatically, the Software Update window also opens by itself when a check finds a new version. Apart from the window at your first launch and the question about checking, it's the only window Warble opens on its own.

## Install an update

The Software Update window says which version is available and which one you have, how big the download is, and that Warble quits and reopens to finish. Under that is what's new in every version since yours.

![The Software Update window: Warble 1.0.0 is available, the version you have and the download size, a list of what's new and fixed in each version, a checkbox to install updates automatically from now on, and the buttons Skip This Version, Remind Me Tomorrow and Install and Relaunch](../../../docs/media/update-offer.png "The Software Update window, with what changed since your version.")

Click **Install and Relaunch**. The window shows the download's progress and about how long is left. When the download finishes, Warble quits and opens the new version by itself, and your music keeps playing.

You can close the window while it downloads. The download carries on, and the menu item shows how far it's got, such as **Downloading 1.0.0 (53%)…**. Choose it to see the window again. It comes back by itself just before Warble relaunches.

The other buttons wait:

- **Remind Me Tomorrow** offers the version again at the next day's check. Closing the window does the same. It's there only while Warble checks automatically, since otherwise there's no next check.
- **Skip This Version** stops offering that version. Warble offers the next one when it comes out.

An important fix may come without either button, so it can't be put off. If Warble has already downloaded the version, the window says it's ready, and the middle button may be **Install on Quit** instead. An update with nothing to download, only a page to read, has **Learn More…** as its main button.

## Install updates automatically

Tick **Install updates automatically from now on** in the Software Update window, or turn on **Install updates automatically** on the About tab, and new versions download by themselves and install the next time Warble quits. Usually you won't see the window for them. Turn it off on the About tab, and Warble asks before it downloads anything again.

> [!NOTE]
> If a new version of Warble is installed some other way while it's running, such as with the install command, the Software Update window says it's installed and offers **Relaunch** to start using it.
