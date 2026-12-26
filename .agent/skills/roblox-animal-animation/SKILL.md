---
name: roblox-animal-animation
description: Use for any animal/creature movement (hunting arena, plot roaming). Procedural, smooth, non-stiff voxel animals.
---

- Rig: voxel parts joined by Motor6D (body, head, legs, tail, ears). One AnimalRig module + a profile per species (leg count, stride, bob, tail type).
- Locomotion phase advances by distance, not time: phase += speed/stride*dt, so feet never slide. Quadrupeds: diagonal gait. Small animals: hop with squash & stretch.
- Smooth everything: acceleration/deceleration, turn-rate limit, body lean into turns, pitch on accel/decel.
- Secondary motion: tail, ears, antennae as damped springs following body velocity.
- Idle: breathing, head look-around, ear twitch, sniff/graze pauses at random intervals.
- Spawn/exit: scale pop-in with ease-out + dust at the door; fade/scale out on leave.
- Panic/flee: faster gait, quick head turns.
- Perf: one RenderStepped loop for all animals, animate only those near/on screen, pool objects, far ones just move.
