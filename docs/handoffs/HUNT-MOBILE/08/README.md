# Mobile flight

HuntCutsceneController adds a touch lock toggle during Selecting. Swipe adjusts unlimited yaw and the existing pitch range. Taps select at release, using the center reticle when locked. No remote or asset changes.

PASS on Windows for StyLua 2.7 and Selene 0.33. Studio and physical touch tests pending. Hold movement while swiping, tap with lock off and on, exit, respawn and hunt again. Expect no selection while swiping, no retained lock and no overlap with altitude buttons. Verify joystick handling and safe areas on both orientations.

Rollback only the Selecting input and lock changes, preserving unrelated cutscene edits.
