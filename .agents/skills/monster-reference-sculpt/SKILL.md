---
name: monster-reference-sculpt
description: Rebuild Slash for Monster creatures in Blender with reference-based silhouettes, articulated armor, layered materials and Roblox preview checks.
---

# Monster reference sculpt

Read the user reference before changing anatomy. Use the full lineup for silhouette and the individual painting for finish. Identify landmarks for chin, shoulder line, elbows, hip, toes, negative spaces, horn tips and visible energy openings. Match head-to-shoulder width before adding surface detail. Preserve species differences such as a low abdomen for the scorpion and a coiled spine for the wyrm. Avoid repeating a single humanoid stance.

Run tools/blender_scripts/gen_monster_collection.py with Blender in background mode. Use separate joint-local plates, recessed channels, ridges, branching tips and visible hinge gaps. Reserve G for emission. Check that every Light_ object has its parent. Keep the same canonical keys, mutation IDs, size tables and ground pivot. For hero detail measure actual triangle and memory costs in Studio before accepting a denser mesh.

Render the exported blend with tools/blender_scripts/render_monsters.py. Compare the face and torso at character scale and thumbnail scale. Check the oblique view for hovering details and missing backs. Validate all 32 entries with the real MonsterFactory in Play, including the size and mutation matrix. Confirm that Body is MeshPart to catch fallback. Report differences between the in-game render and reference. Do not label a concept image as an asset preview.
