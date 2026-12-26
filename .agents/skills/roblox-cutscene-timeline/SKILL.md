---
name: roblox-cutscene-timeline
description: Use for any cutscene (hunt, egg hatch, reveals): timeline sequencing, camera, slow motion, skip, and guaranteed cleanup.
---

- Build each cutscene as a list of timed steps in one module (step = {duration, run, cleanup}); one runner plays them with task.delay/Tween, never nested waits.
- All timings and scales live in a config table at the top.
- Slow motion = a shared timeScale applied to tweens and animation speed, not to the whole game.
- Camera is Scriptable during the cutscene, lerp/tween only. Always restore CameraType and subject in cleanup (also on death, leave, skip, errors).
- Skip jumps to the final state, delivers the server result, then cleanup.
- The server owns the result; the client never rolls. Text is outlined and readable on bright and dark backgrounds.
- No screen shake unless a config flag allows it.
