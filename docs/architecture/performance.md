# Performance

Read this before changing anything on the hover, expand or play/pause path, or adding a timer. Back to the [architecture index](../../CLAUDE.md#architecture).

`docs/performance.md` holds the budgets, the reference Mac and how each is measured. `Perf` (`Sources/Warble/App/Perf.swift`) emits signposts in category `perf`: `Ready` at launch, and `Expand` and `Play/pause`, which run from the input to the next frame of the display after the change (`Perf.untilNextFrame`, one display link that goes away after it fires), so they cost nothing until someone touches the notch. Instruments shows them. A timer shows as wakeups long before it shows as CPU, so check a new one by comparing the process's context switches over a fixed interval, such as `top -l 2 -s 10 -stats pid,csw -pid <pid>`, since `top`'s and Activity Monitor's idle wakeup columns stay at 0 even for a timer that fires twice a second. `Tests/WarbleCoreTests/PerfTests.swift` (`make perf`, from `Tests/Perf.xctestplan`, which sets `WARBLE_PERF`) times the stream, artwork colours and idle-card art; `make test` skips it, and CI runs it on the release PR and on any PR labelled `performance`, and puts each timing in the job summary.

## Decisions

Code in Warble has no comments, so the reasons behind lines that aren't obvious live here. Each entry names where it applies. Keep an entry in step when you change that code, and delete it when the code goes.

- **Launch time counts from the kernel's process start.** `Perf` measures milliseconds since the kernel started the process, so it includes what runs before `main`. (`Sources/Warble/App/Perf.swift`, `Perf`)
- **The display link holds its target on purpose.** The link retains `NextFrame` until it's invalidated, and `fire` invalidates it, so nothing else needs to keep it alive. (`Sources/Warble/App/Perf.swift`, `NextFrame`)
- **Expand is timed from the end of the hover delay.** The `.tick` case measures from the store's deadline, not from when the timer fired, so a timer that fires late counts against the budget too. Play/pause is timed from the click or key. (`Sources/Warble/Notch/NotchController.swift`, `stateChanged`)
