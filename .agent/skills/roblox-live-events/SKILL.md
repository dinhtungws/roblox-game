---
name: roblox-live-events
description: Use for timed world events (Blizzard, Sword Arena, boosts): server-synced schedule, effects, cleanup.
---

- Schedule is computed from workspace:GetServerTimeNow() aligned to the cycle, so all servers/joiners agree. The server owns state; the client only displays and plays effects.
- One EventService module per event with Start/Stop hooks; every effect (weather, lighting, spawns, UI) has a matching cleanup and is also correct for players who join mid-event.
- Never leave Lighting/Atmosphere/Camera changed after the event; tween in/out.
- Rewards and spawns are decided on the server; numbers and timings live in a config table.
- Effects respect the player's Brightness setting and performance toggles.
