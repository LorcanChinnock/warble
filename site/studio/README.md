# Recording Warble for the website

Every clip on the site is WarbleDev, recorded with a see-through background, so the notch sits on any colour with no frame. `render.py` turns the recordings into `../src/footage`, with the time of each part in `../src/data/footage.json`. The original recordings are too big for the repository: they're in `~/Movies/warble-site-takes` (set `WARBLE_TAKES` to use another folder).

Run everything from the top of the repository.

1. Build the tools into `build/`, then the player:

   ```sh
   mkdir -p build
   for tool in record backdrop camera speaker; do swiftc -O site/studio/$tool.swift -o build/$tool; done
   docs/demo/build.sh
   ```

2. Film at double size, so the footage stays sharp on a Retina display: `git apply site/studio/double-size.patch`, then `make run APP_ARGS='-studioScale 2'`. The patch is for filming only, so undo it with `git apply -R site/studio/double-size.patch` afterwards. These takes use WarbleDev's large card size.
3. Record with `site/studio/take.sh`, adding `--scale 2` to every take except `speakers`. The pointer moves by itself, so leave the mouse alone.
4. Run `make stop`, then render with `python3 site/studio/render.py ~/Movies/warble-site-takes`, adding names such as `songs` or `jump` for only those. It writes over the old footage, so check the site before you commit. It needs ffmpeg and `cwebp`.

| Take | Command after `site/studio/take.sh` | Shows |
| --- | --- | --- |
| `hero-1` to `hero-3` | `hero-1 "--songs $PWD/site/studio/songs.json --track 9"` (track 3 for the second, 6 for the third) | Every button, for three songs each |
| `jump` | `jump "--track 1" --pointer` | Dragging along the playback bar |
| `speakers` | `speakers "--track 2" --pointer --width 760 --height 340` | Choosing a speaker |
| `loudness` | `loudness "--track 2" --pointer` | Dragging the volume |
| `quiet` | `quiet "--track 4" --pointer` | The music stops, then the note |
| `wake` | `wake none` | A song starts and the notch fills |
| `drawn` | `drawn "--track 3" --pointer` | The notch Warble draws on a Mac without one |

- **`speakers`** is filmed with `-studioScale 1`, because its menu is drawn by macOS and the patch can't enlarge it. It needs a second speaker. `build/speaker "Living Room" &` adds a temporary one that plays through your Mac, and `pkill -TERM -x speaker` removes it and puts your sound back. It also removes itself after a minute.
- **`drawn`** needs WarbleDev started with `make run APP_ARGS='-studioScale 2 -notchPreviewVirtual YES'`.

A take script is in `takes/`. Positions are in points: across from the middle of the notch, and down from the top of the screen. Each `mark` is saved beside the recording with its time, which is how `render.py` finds each part.

`render.py` writes a `.webm` for Chrome and Firefox and a `.mov` for Safari, since they read see-through video differently. It adds a strip of black above every frame, so the notch and the edge of the screen never show a gap.

`songs.json` lists the nine songs on the home page. They and their covers are made up. `albums/render.sh` draws the covers into `build/albums`: Blender models five of them (`albums/scene.py`), and `albums/covers.html` draws the rest and adds the lettering. Copy the ones you want to keep into `albums/`. `../src/data/songs.ts` gives the page the songs' titles and wallpapers, in the same order.

## The pictures behind the footage

Draw the wallpapers first, then the laptop, which has one on its screen. The laptop needs Blender.

```sh
site/studio/wallpapers/render.sh build/pictures
site/studio/scenes.sh build/pictures
```

The laptop has two pictures, each light and dark: `macro` is the close-up on a computer, and `whole` is the full laptop on a phone or tablet. `scene.py` holds the model, lights and cameras. It also saves where the laptop's screen is in each picture, so the page can lay live footage over it at the right angle.
