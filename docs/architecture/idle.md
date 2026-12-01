# Idle

Read this before changing when the notch goes back to Idle, which draws an empty notch or nothing: `NotchState.empty`, the housing's own shape with the wings slid back behind it, for a real notch and a virtual one that Settings keeps always, and `NotchState.hidden` for a virtual notch that it doesn't. Back to the [architecture index](../../CLAUDE.md#architecture).

An empty notch takes a hover, which opens the note ([The notch](notch.md#the-nothing-playing-note)), or the last track that played when there is one ([The remembered track](notch.md#the-remembered-track)); a song that starts turns the note into the player. A hidden one takes none.

After a pause, `IdleAfterPause` (WarbleModel) decides when the notch goes back to Idle: `pauseDelay` after the pause (10 seconds, 1 minute or never, which Settings chooses and which starts at never; `PauseDelay`), a new track or the pointer leaving. While the pointer is on a notch or a card is open it never goes Idle; playing again cancels the countdown, and a source that stops reporting goes Idle at once. Like `HoverIntent`, it takes timestamped events and returns the next deadline, and it's part of `AppState`, so its deadline joins the store's one timer, and there's none while playing or Idle, or paused with the delay set to Always, which stays until something else plays or the source stops. A new delay applies to a track that is already paused, counted from when its countdown started. Before it, `reduce` keeps a report of nothing from hiding the notch for `AppState.hideDelay` (1.5 seconds), longer than the gap a source leaves between tracks, so a skip doesn't close the notch under the pointer.

## Decisions

Code in Warble has no comments, so the reasons behind lines that aren't obvious live here. Each entry names where it applies. Keep an entry in step when you change that code, and delete it when the code goes.

- **Settings can change the delay under a running countdown.** A track already paused takes the new delay counted from when its countdown started, not from the change. (`Sources/WarbleModel/Idle/IdleAfterPause.swift`, `IdleAfterPause.pauseDelay`)
- **Same-track reports leave the countdown alone.** A seek or other report of the same paused track (identity ignores position and rate) doesn't restart the countdown or wake an Idle notch. (`Sources/WarbleModel/Idle/IdleAfterPause.swift`, `IdleAfterPause.handle`, track identity)
- **`standard` is Always.** It's what the notch did before the delay was a choice, so existing users see no change. (`Sources/WarbleModel/Idle/IdleAfterPause.swift`, `PauseDelay.standard`)
