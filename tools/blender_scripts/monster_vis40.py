"""Blender -b -P tools/blender_scripts/monster_vis40.py [-- apply].
Rebuild from the original production sculpts. Stage and validate both sets before sync.
"""
import bpy, json, math, sys, re, shutil
from pathlib import Path
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree
from math import sin,cos,pi,tau
here=Path(__file__).resolve().parent
root=here.parents[1]
out=root/'assets/models/VIS40/Bestiary'
source=root/'src/replicated/Shared/Voxels/MonsterGeometry'
stage=out/'Mesh'
backup=out/'Before'
for d in (stage,backup):d.mkdir(exist_ok=True,parents=True)
for path in source.glob('*.luau'):
    if not (backup/path.name).exists():
        assert 'VIS40-MON' not in path.read_text()
        shutil.copy2(path,backup)
# Reuse the two sculpt libraries up to their export boundary. Do not invoke
# the legacy exporter, which writes both the collision proxies and live modules.
gen=here/'gen_monster_collection.py'
lib=gen.read_text(encoding='utf-8-sig')
setup,loop=lib.split('for sid,number,a,b,c,g,name in specs:')
setup=setup.split("expansion='expansion'")[0]
body=loop.split('    assert all(k[6:]')[0]
assert 'proportions(i)' in body
bpy.ops.wm.read_factory_settings(use_empty=True)
# Each row: silhouette, number of rays, spread, sweep (degrees), size, enamel.
designs="""
Root
flower 7 360 0 31 FF76A8
leaf 3 73 34 35 A9F074
cap 3 89 14 27 F97850
fin 4 68 70 43 CFE558
fork 3 92 28 41 94D535
fan 6 101 84 37 35CBDE
spine 5 110 38 25 FFE07F
hook 2 45 58 37 FF9B38
veil 4 62 141 43 FFE4A0
fan 3 96 31 33 37ECD8
rib 3 49 116 36 FFF2CD
ice 5 93 22 42 B0F9FF
fork 2 75 49 48 DAF8FF
ice 3 100 71 48 47CFFF
fur 5 108 137 32 ECFBFF
plate 3 58 79 39 87BDFE
fin 5 66 61 40 B9F8FF
vent 3 38 21 30 FF8030
fin 2 38 111 40 E449FF
gear 9 360 0 27 F3B348
vent 4 56 69 29 FFB432
fan 4 84 86 31 22DBFF
plate 3 60 129 39 ED773E
eye 6 360 0 28 FF49A6
rib 4 67 56 43 C994F5
veil 5 108 47 39 86F4FF
ice 3 71 31 38 F14D97
hook 3 72 128 35 F792D8
horn 3 76 38 47 BD5BFF
horn 2 47 27 47 FCDFFF
veil 4 88 123 42 59FFCD
fork 3 84 46 34 FA818C
rib 3 57 120 34 74AE84
eye 8 360 0 21 EC9DBD
fin 4 86 58 45 51D4D7
fan 5 90 114 38 EAB65A
hook 4 81 66 45 FD8EAD
ice 3 77 46 29 FA6631
vent 3 58 38 34 FD932E
gear 6 360 0 27 B6906B
plate 4 66 115 40 E38F35
bell 3 70 169 32 FCD474
horn 4 105 37 49 FF5416
cap 2 70 22 25 B384F9
fork 2 89 61 37 8EBD59
flower 6 360 0 30 CB61BE
cap 4 115 48 34 B483E7
hook 2 48 43 44 FFD373
fork 4 90 26 44 A76BDD
fan 3 89 122 31 FFE5C9
plate 3 44 132 34 C33D3C
veil 3 67 84 48 FEF0BE
horn 2 54 46 42 F9B350
fan 6 112 45 40 FFF1B5
fin 5 111 59 48 F7C75C
eye 4 360 0 22 F0B34F
plate 4 54 65 36 DBAD5E
gear 12 360 0 24 FAD66C
rib 4 63 129 40 F4AB45
fur 6 95 66 45 FFF3BE
horn 3 96 14 46 FFC24D
""".strip().splitlines()
assert len(designs)==62

def shade_facets(groups, pal, keys=('A', 'B', 'C', 'P', 'M', 'R', 'S', 'Enamel')):
    for key in keys:
        if key not in pal:
            continue
        raw = bytes.fromhex(pal[key])
        pal[key + 'o'] = ''.join('%02X' % min(255, round(ch * 1.12)) for ch in raw)
        pal[key + 'u'] = ''.join('%02X' % round(ch * 0.84) for ch in raw)
    for _, (vs, fs) in groups.items():
        for idx, (c, a, b, d) in enumerate(fs):
            if c in keys and (c + 'o') in pal:
                n = (vs[b] - vs[a]).cross(vs[d] - vs[a])
                if n.length > 1e-6:
                    slope = n.normalized().z
                    fs[idx] = (c + ('o' if slope > 0.42 else 'u' if slope < -0.32 else ''), a, b, d)


def rebuild_treant_guardian(env):
    """06. Treant Guardian (emerald_drake) — Root Colossus benchmark ancient oak sentinel."""
    groups, pal = env['groups'], env['pal']
    groups.clear()
    pal.update(
        A='724E36', B='2C221E', C='6CD446', P='B3986A', M='355E2A',
        R='696350', S='9A9072', G='7AFF52', E='22B86B', K='12101A', W='E8F8D0',
    )
    geom, rings, orb, pipe, blade, disc, shield = [
        env[k] for k in ('geom', 'rings', 'orb', 'pipe', 'blade', 'disc', 'shield')
    ]
    lr, sides = env['lr'], env['sides']
    H, B = 'Head', 'Body'

    # Tapered dark heartwood torso + moss waist ribs + bark collar (no 'G' on Body to preserve joint set)
    pipe(B, 'B', [(0, 0, 1.85), (0, 0, 2.38), (0, 0, 3.06), (0, 0, 3.50), (0, 0, 3.74)], [0.46, 0.54, 0.92, 1.00, 0.56], 9)
    for k in range(4):
        z = 2.12 + k * 0.21
        pipe(B, 'E' if k % 2 else 'M', [(0, 0, z), (0, 0, z + 0.13)], [0.56 + 0.07 * k, 0.61 + 0.07 * k], 8)
        blade(B, 'C', (0, -0.66 - k * 0.065, z - 0.08), (0, -0.68 - k * 0.065, z + 0.17), 0.095, 0.055, 4)
    pipe(B, 'C', [(0, 0, 3.64), (0, 0, 3.86)], [0.60, 0.44], 9)
    blade(B, 'E', (0, -0.96, 2.66), (0, -1.03, 3.38), 0.13, 0.08, 4)

    # Head core + carved ancient bark mask + Light_Head Neon eyes/rune
    orb(H, 'B', (0, -0.22, 4.18), (0.54, 0.46, 0.64), 8)
    disc(H, 'K', 0, -0.66, 4.08, 0.34, 0.06, 8)
    blade(H, 'P', (0, -0.74, 4.62), (0, -0.82, 4.18), 0.12, 0.07, 4)
    # Glowing emerald rune crest & mouth on Light_Head via material 'G'
    blade(H, 'G', (0, -0.76, 4.46), (0, -0.80, 4.68), 0.08, 0.04, 4)
    for k in range(3):
        a0 = k * tau / 3 + 0.3
        pipe(H, 'G', [
            (r * cos(t + a0), -0.76, 3.98 + r * sin(t + a0))
            for t, r in [(0.0, 0.17), (0.7, 0.12), (1.4, 0.06)]
        ], [0.028, 0.024, 0.010], 4)

    for s in sides:
        # Cheek & brow bark shields
        shield(H, 'A', 'P', s * 0.40, -0.58, 4.10, [(-0.15, 0.18), (0.18, 0.32), (0.13, -0.15), (-0.05, -0.45), (-0.11, -0.14)], s, 0.11)
        blade(H, 'A', (0.04 * s, -0.74, 4.40), (0.56 * s, -0.58, 4.78), 0.15, 0.085, 4)
        # Fierce slanted Neon emerald eyes -> Light_Head
        blade(H, 'G', (0.10 * s, -0.75, 4.24), (0.39 * s, -0.72, 4.40), 0.078, 0.036, 4)
        blade(H, 'P', (0.20 * s, -0.74, 3.84), (0.18 * s, -0.75, 4.02), 0.062, 0.045, 4)

        # Sweeping ancient oak antlers + emerald foliage crown
        stem = [(0.26 * s, -0.10, 4.54), (0.68 * s, -0.04, 4.86), (0.94 * s, 0.05, 5.24), (1.06 * s, 0.14, 5.66)]
        pipe(H, 'A', stem, [0.22, 0.16, 0.10, 0.012], 6)
        pipe(H, 'A', [stem[1], (1.08 * s, 0.02, 4.94), (1.30 * s, 0.04, 5.16)], [0.095, 0.058, 0.008], 5)
        for k, (pt, ang) in enumerate([(stem[1], 0.3), (stem[2], 0.7), ((1.15 * s, 0.02, 5.02), 1.1)]):
            blade(H, 'C' if k % 2 == 0 else 'E', pt, (pt[0] + s * 0.24 * cos(ang), pt[1] - 0.08, pt[2] + 0.34), 0.11, 0.04, 4)
        blade(H, 'G', (0.24 * s, -0.34, 4.72), (0.48 * s, -0.26, 5.08), 0.10, 0.04, 4)

        # Hexagonal layered chest breastplates with carved emerald chevron runes
        shield(B, 'R', 'S', s * 0.54, -0.88, 3.26, [(-0.44, 0.25), (-0.10, 0.37), (0.30, 0.40), (0.56, 0.12), (0.42, -0.30), (0.02, -0.44), (-0.40, -0.30)], s, 0.16)
        pipe(B, 'C', [(s * (0.52 + 0.24 * u), -1.06, 3.25 + 0.22 * v) for u, v in [(-0.5, 0.8), (0.6, 0.5), (0.4, -0.7), (-0.6, -0.5), (-0.2, 0.15)]], [0.036] * 5, 4)
        blade(B, 'M', (0.32 * s, -0.92, 2.70), (1.10 * s, -0.72, 3.08), 0.12, 0.06, 4)

        # Sturdy rooted legs + hexagonal stone knee shields
        j = 'Leg' + lr(s)
        x = 0.62 * s
        pipe(j, 'B', [(0.34 * s, 0, 2.15), (x, -0.12, 1.26), (0.80 * s, 0, 0.32)], [0.38, 0.29, 0.23], 7)
        pipe(j, 'A', [(x, -0.10, 1.44), (0.42 * s, 0, 1.96)], [0.37, 0.43], 6)
        pipe(j, 'A', [(0.78 * s, 0, 0.28), (0.68 * s, -0.08, 1.14)], [0.29, 0.34], 6)
        orb(j, 'B', (0.80 * s, -0.15, 0.20), (0.43, 0.52, 0.20), 7)
        shield(j, 'R', 'S', x, -0.42, 1.24, [(-0.26, 0.10), (0, 0.29), (0.29, 0.14), (0.22, -0.12), (0, -0.30), (-0.22, -0.10)], s, 0.11)
        for k in range(3):
            xx = 0.80 * s + (k - 1) * 0.22
            blade(j, 'A', (xx, -0.22, 0.36), (xx + 0.08 * (k - 1), -0.78 + 0.06 * abs(k - 1), 0.04), 0.15, 0.11, 4)
            blade(j, 'C' if k == 1 else 'M', (xx, -0.28, 0.34), (0.68 * s + 0.16 * (k - 1), -0.42, 0.96), 0.11, 0.06, 4)

        # Massive articulated treant arms + hexagonal bark pauldrons + bracers
        j = 'Arm' + lr(s)
        pipe(j, 'B', [(1.06 * s, 0, 3.36), (1.62 * s, -0.06, 2.70), (1.78 * s, -0.22, 2.26), (1.70 * s, -0.44, 1.68)], [0.41, 0.29, 0.29, 0.24], 7)
        pipe(j, 'C', [(1.58 * s, -0.08, 2.76), (1.66 * s, -0.12, 2.54)], [0.29, 0.27], 6)
        orb(j, 'A', (1.38 * s, 0, 3.38), (0.64, 0.58, 0.56), 7)
        shield(j, 'A', 'S', s * 1.44, -0.50, 3.38, [(-0.54, 0.08), (-0.28, 0.52), (0.22, 0.46), (0.52, 0.08), (0.44, -0.28), (-0.04, -0.44), (-0.38, -0.34)], s, 0.16)
        pipe(j, 'C', [(s * (1.46 + 0.18 * u), -0.68, 3.36 + 0.19 * v) for u, v in [(-0.7, 0.8), (0.8, 0.6), (0.6, -0.8), (-0.7, -0.6), (-0.3, 0.15)]], [0.034] * 5, 4)
        # Shoulder oak sprout
        pipe(j, 'A', [(1.42 * s, 0, 3.66), (1.76 * s, 0.02, 4.10), (2.10 * s, -0.02, 4.24)], [0.10, 0.06, 0.012], 5)
        blade(j, 'C', (1.74 * s, -0.02, 4.06), (1.82 * s, -0.06, 4.44), 0.095, 0.04, 4)
        # Forearm bracer + emerald stone + 4 clawed fingers
        orb(j, 'R', (1.76 * s, -0.28, 2.18), (0.41, 0.39, 0.46), 7, 1)
        blade(j, 'E', (1.72 * s, -0.64, 1.92), (1.82 * s, -0.66, 2.48), 0.09, 0.05, 4)
        for k in range(3):
            xx = 1.52 + k * 0.22
            blade(j, 'A', ((xx - 0.04) * s, -0.52, 1.84), ((xx + 0.18) * s, -0.56, 2.54 + 0.12 * k), 0.15, 0.09, 4)
        orb(j, 'B', (1.72 * s, -0.42, 1.58), (0.33, 0.29, 0.30), 6)
        for k in range(4):
            xx = (1.46 + 0.18 * k) * s
            zz = 1.18 + abs(k - 1.5) * 0.07
            pipe(j, 'A', [(xx, -0.48, 1.56), (xx, -0.56, zz + 0.10), (xx - 0.04 * s, -0.62, zz)], [0.095, 0.078, 0.055], 4)
            blade(j, 'C', (xx - 0.04 * s, -0.62, zz + 0.04), (xx - 0.09 * s, -0.74, zz - 0.18), 0.072, 0.04, 4)

        # Sweeping ancient canopy-bough mantle on Wing_L/Wing_R (replaces awkward bat wings)
        w = 'Wing' + lr(s)
        bough = [(0.55 * s, 0.36, 3.34), (1.28 * s, 0.56, 3.58), (1.96 * s, 0.64, 3.74), (2.36 * s, 0.58, 3.52)]
        pipe(w, 'A', bough, [0.16, 0.13, 0.09, 0.014], 5)
        for k in range(5):
            t = 0.22 + k * 0.18
            idx_b = min(2, int(t * 3))
            orig = V(bough[idx_b]).lerp(V(bough[idx_b + 1]), (t * 3) % 1)
            tip = orig + V((s * (0.48 + 0.14 * k), 0.14, -0.95 + 0.26 * k))
            blade(w, 'M' if k % 2 == 0 else 'E', orig, tip, 0.24, 0.06, 4)
            blade(w, 'C', orig - V((0, 0.05, 0)), tip.lerp(orig, 0.15), 0.10, 0.03, 4)

    shade_facets(groups, pal)


def rebuild_pyramid_sentinel(env):
    """11. Pyramid Sentinel (sunfire_condor) — Floating gilded Egyptian guardian construct."""
    groups, pal = env['groups'], env['pal']
    groups.clear()
    pal.update(
        A='CFA042', B='3A2A1C', C='EBD078', P='8A6228',
        K='141222', G='38F2FF', E='1AA8D0', S='F7E39C',
    )
    rings, orb, pipe, blade, disc, core, shield = [
        env[k] for k in ('rings', 'orb', 'pipe', 'blade', 'disc', 'core', 'shield')
    ]
    lr, sides = env['lr'], env['sides']
    H, B = 'Head', 'Body'

    # Floating lower thruster prism + dark obsidian core + tapered gilded hull
    rings(B, 'B', [((0, 0, z), V((r, 0, 0)), V((0, r * 0.78, 0))) for z, r in [(0.16, 0.10), (0.62, 0.68), (1.38, 1.06), (2.06, 0.76)]], 4, pi / 4)
    disc(B, 'G', 0, 0, 0.24, 0.34, 0.06, 8)
    # 4 corner gilded architectural ribs wrapping the hovering body
    for a_idx in range(4):
        ang = pi / 4 + a_idx * pi / 2
        ca, sa = cos(ang), sin(ang)
        pipe(B, 'A', [(ca * r, sa * r * 0.80, z) for r, z in [(0.36, 0.44), (0.86, 0.84), (1.16, 1.42), (0.82, 2.04)]], [0.09, 0.13, 0.15, 0.10], 5)
        blade(B, 'C', (ca * 1.12, sa * 0.88, 1.44), (ca * 1.38, sa * 1.04, 1.72), 0.14, 0.08, 4)

    # Orbiting golden-and-cyan waist ring
    for s in sides:
        ring_pts = [(s * 1.24 * sin(k * pi / 6), -0.96 * cos(k * pi / 6), 1.02) for k in range(7)]
        pipe(B, 'C', ring_pts, [0.065] * 7, 5)
        pipe(B, 'G', [(p[0] * 1.04, p[1] * 1.04, p[2] + 0.05) for p in ring_pts[1:6]], [0.03] * 5, 4)

    # Hexagonal gilded breastplate shield + blazing Neon cyan solar core
    shield(B, 'A', 'S', 0, -0.92, 1.46, [(-0.58, 0.24), (-0.24, 0.48), (0.24, 0.48), (0.58, 0.24), (0.48, -0.34), (0, -0.52), (-0.48, -0.34)], 1, 0.18)
    core(B, 0, -1.12, 1.46, 0.34)
    for s in sides:
        blade(B, 'G', (0.34 * s, -1.08, 1.46), (0.76 * s, -0.92, 1.62), 0.065, 0.035, 4)
        blade(B, 'B', (0.34 * s, -1.02, 1.20), (0.78 * s, -0.82, 0.96), 0.09, 0.05, 4)
        # Dorsal golden obelisk fins
        blade(B, 'A', (0.26 * s, 0.56, 1.46), (0.68 * s, 0.98, 2.24), 0.18, 0.09, 4)

    # Pharaoh Sentinel Capstone Head + Nemes wings + Neon cyan visor eyes
    rings(H, 'A', [((0, 0, z), V((r, 0, 0)), V((0, r * 0.88, 0))) for z, r in [(2.04, 0.62), (2.52, 0.54), (3.08, 0.26), (3.44, 0.03)]], 4, pi / 4)
    orb(H, 'K', (0, -0.34, 2.48), (0.44, 0.26, 0.36), 7)
    # Central golden uraeus crest & Pharaoh beard
    blade(H, 'S', (0, -0.58, 2.74), (0, -0.68, 3.24), 0.11, 0.07, 4)
    disc(H, 'G', 0, -0.64, 2.86, 0.085, 0.035, 6)
    pipe(H, 'C', [(0, -0.52, 2.18), (0, -0.58, 1.84)], [0.11, 0.05], 5)

    for s in sides:
        # Sweeping striped Egyptian nemes headdress wings
        shield(H, 'B', 'C', s * 0.66, -0.18, 2.52, [(-0.24, 0.42), (0.28, 0.32), (0.42, -0.10), (0.22, -0.52), (-0.22, -0.44)], s, 0.12)
        for k in range(3):
            blade(H, 'C', (0.42 * s, -0.32, 2.76 - k * 0.24), (0.98 * s, -0.06, 2.66 - k * 0.26), 0.065, 0.045, 4)
        # Fierce slanted Neon cyan eyes -> Light_Head
        blade(H, 'G', (0.08 * s, -0.59, 2.48), (0.36 * s, -0.52, 2.60), 0.075, 0.035, 4)
        blade(H, 'S', (0.06 * s, -0.56, 2.58), (0.42 * s, -0.46, 2.74), 0.06, 0.04, 4)
        # Cheek guard
        blade(H, 'A', (0.42 * s, -0.38, 2.34), (0.14 * s, -0.56, 2.08), 0.09, 0.06, 4)

        # Satellite0_L/R (lower): floating hexagonal runic shield-gauntlets
        j0 = 'Satellite0' + lr(s)
        x0, z0 = s * 1.56, 0.92
        shield(j0, 'A', 'S', x0, -0.18, z0, [(-0.34, 0.24), (0, 0.44), (0.34, 0.24), (0.30, -0.26), (0, -0.46), (-0.30, -0.26)], s, 0.14)
        orb(j0, 'B', (x0, 0.06, z0), (0.30, 0.24, 0.36), 6, 1)
        core(j0, x0, -0.32, z0, 0.19)
        blade(j0, 'C', (x0, -0.04, z0 - 0.34), (x0 + s * 0.10, -0.24, z0 - 0.72), 0.12, 0.07, 4)
        blade(j0, 'G', (x0, -0.16, z0 + 0.32), (x0 + s * 0.08, -0.22, z0 + 0.64), 0.07, 0.04, 4)

        # Satellite1_L/R (upper): floating angled solar-obelisk wing pylons
        j1 = 'Satellite1' + lr(s)
        x1, z1 = s * 1.48, 2.18
        pipe(j1, 'A', [(x1 - s * 0.12, 0.08, z1 - 0.56), (x1, 0.0, z1), (x1 + s * 0.24, 0.12, z1 + 0.76)], [0.06, 0.26, 0.02], 4)
        shield(j1, 'B', 'C', x1, -0.16, z1, [(-0.22, 0.34), (0.14, 0.48), (0.28, 0.04), (0.16, -0.42), (-0.18, -0.30)], s, 0.11)
        core(j1, x1, -0.28, z1, 0.16)
        blade(j1, 'G', (x1 + s * 0.06, -0.12, z1 + 0.18), (x1 + s * 0.36, -0.04, z1 + 0.68), 0.065, 0.04, 4)

    shade_facets(groups, pal)


def rebuild_xeno_behemoth(env):
    """26. Xeno Behemoth (void_panther) — Hulking armored alien leviathan-behemoth."""
    groups, pal = env['groups'], env['pal']
    groups.clear()
    pal.update(
        A='4F2B8E', B='1C1432', C='9868FF', P='29E8FF',
        M='331B5C', S='C6AAFF', K='0E0A1B', G='3DF6FF', E='D938FF',
    )
    geom, rings, orb, pipe, blade, disc, shield = [
        env[k] for k in ('geom', 'rings', 'orb', 'pipe', 'blade', 'disc', 'shield')
    ]
    lr, sides = env['lr'], env['sides']
    H, B = 'Head', 'Body'

    # Hulking hunched armored xeno-behemoth torso (NO thin worm, NO 'G' on Body)
    pipe(B, 'B', [(0, 0.24, 0.36), (0, 0.14, 0.96), (0, 0.0, 1.68), (0, -0.16, 2.38), (0, -0.30, 2.74)], [0.46, 0.64, 0.92, 1.04, 0.62], 8)
    # Segmented armored ventral carapace plates
    for k in range(5):
        zz = 0.64 + k * 0.30
        yy = -0.34 - k * 0.075
        shield(B, 'M' if k % 2 else 'A', 'C', 0, yy, zz, [(-0.46 - k * 0.04, 0.11), (0, 0.18), (0.46 + k * 0.04, 0.11), (0.36 + k * 0.03, -0.14), (0, -0.18), (-0.36 - k * 0.03, -0.14)], 1, 0.12)
    # Glowing bio-plasma core crystal in chest (using 'P'/'E', non-'G')
    disc(B, 'K', 0, -0.94, 2.18, 0.32, 0.07, 8)
    disc(B, 'E', 0, -1.01, 2.18, 0.24, 0.06, 6)
    disc(B, 'P', 0, -1.07, 2.18, 0.14, 0.05, 6)
    # Dorsal carapace spine ridge
    for k in range(4):
        blade(B, 'C' if k % 2 else 'A', (0, 0.44 - k * 0.04, 1.08 + k * 0.42), (0, 0.96 - k * 0.05, 1.46 + k * 0.48), 0.15, 0.12, 4)

    # Heavy segmented xeno-scorpion armored tail curling powerfully
    t_pts = [(0, 0.36, 0.56), (-0.68, 0.58, 0.42), (-1.28, 0.84, 0.72), (-1.42, 0.96, 1.38), (-1.08, 0.86, 1.98), (-0.64, 0.64, 2.26)]
    pipe('Tail1', 'B', t_pts, [0.40, 0.34, 0.27, 0.21, 0.14, 0.05], 7)
    for k in range(1, 5):
        p = V(t_pts[k])
        orb('Tail1', 'A', p, (0.32 - k * 0.04, 0.28 - k * 0.03, 0.26 - k * 0.03), 6, 1)
        blade('Tail1', 'C', p, p + V((-0.18, 0.22, 0.32)), 0.11, 0.07, 4)
    blade('Tail1', 'P', t_pts[-2], (-0.28, 0.42, 2.46), 0.15, 0.08, 4)
    blade('Tail1', 'E', t_pts[-2], (-0.52, 0.50, 2.58), 0.09, 0.05, 4)

    # Swept-back predatory alien skull/carapace crest (NO round helmet, NO comb teeth, NO boxy eyes!)
    pipe(H, 'A', [(0, -0.44, 2.74), (0, -0.24, 3.04), (0, 0.22, 3.36), (0, 0.78, 3.58)], [0.54, 0.64, 0.56, 0.10], 8)
    pipe(H, 'C', [(0, -0.48, 2.94), (0, 0.02, 3.36), (0, 0.68, 3.66)], [0.22, 0.26, 0.04], 5)
    orb(H, 'K', (0, -0.78, 2.74), (0.48, 0.28, 0.36), 7)
    # Central Neon neural forehead fissure -> Light_Head
    blade(H, 'G', (0, -0.96, 2.88), (0, -0.90, 3.24), 0.075, 0.04, 4)

    for s in sides:
        # Armored brow crests & swept skull horns
        blade(H, 'C', (0.10 * s, -0.94, 2.94), (0.64 * s, -0.48, 3.22), 0.12, 0.07, 4)
        pipe(H, 'B', [(0.42 * s, -0.34, 2.98), (0.86 * s, 0.10, 3.28), (1.06 * s, 0.54, 3.56)], [0.16, 0.11, 0.015], 5)
        # 4 fierce slanted Neon cyan eyes -> Light_Head
        blade(H, 'G', (0.12 * s, -1.00, 2.80), (0.44 * s, -0.84, 2.94), 0.078, 0.036, 4)
        blade(H, 'G', (0.20 * s, -0.96, 2.98), (0.46 * s, -0.80, 3.08), 0.052, 0.028, 4)
        # Predatory articulated armored mandibles & fangs
        pipe(H, 'A', [(0.42 * s, -0.66, 2.66), (0.50 * s, -0.94, 2.48), (0.18 * s, -1.06, 2.42)], [0.14, 0.11, 0.025], 5)
        blade(H, 'S', (0.34 * s, -0.92, 2.58), (0.24 * s, -1.04, 2.34), 0.075, 0.05, 4)
        blade(H, 'S', (0.16 * s, -0.96, 2.56), (0.12 * s, -1.04, 2.38), 0.055, 0.04, 4)

        # Hexagonal chitin breastplates on Body
        shield(B, 'A', 'S', s * 0.56, -0.78, 2.36, [(-0.42, 0.24), (0.0, 0.36), (0.46, 0.20), (0.40, -0.26), (-0.04, -0.36), (-0.42, -0.20)], s, 0.16)
        blade(B, 'P', (s * 0.36, -0.94, 2.42), (s * 0.78, -0.84, 2.56), 0.06, 0.035, 4)

        # Massive predatory articulated arms + chitin pauldrons + plasma forearm scythes
        j = 'Arm' + lr(s)
        pipe(j, 'B', [(0.92 * s, -0.06, 2.38), (1.44 * s, -0.14, 1.84), (1.58 * s, -0.46, 1.24)], [0.38, 0.28, 0.23], 7)
        orb(j, 'A', (1.16 * s, -0.06, 2.44), (0.56, 0.52, 0.48), 7)
        shield(j, 'A', 'C', s * 1.26, -0.44, 2.42, [(-0.44, 0.14), (-0.16, 0.46), (0.32, 0.38), (0.44, -0.14), (0.04, -0.38), (-0.36, -0.26)], s, 0.15)
        blade(j, 'C', (1.18 * s, -0.04, 2.74), (1.64 * s, 0.08, 3.16), 0.15, 0.09, 4)
        # Armored forearm + swept plasma scythe-blade
        orb(j, 'M', (1.54 * s, -0.32, 1.54), (0.34, 0.34, 0.44), 6, 1)
        blade(j, 'P', (1.68 * s, -0.36, 1.72), (2.14 * s, -0.26, 0.78), 0.13, 0.06, 4)
        blade(j, 'E', (1.62 * s, -0.40, 1.66), (1.96 * s, -0.30, 1.02), 0.08, 0.04, 4)
        for k in range(3):
            xx = (1.42 + k * 0.16) * s
            blade(j, 'S', (xx, -0.52, 1.24), (xx + 0.06 * s, -0.76, 0.74 + abs(k - 1) * 0.08), 0.09, 0.06, 4)

        # Dramatic chitinous xeno-leviathan wings on Wing_L/Wing_R
        w = 'Wing' + lr(s)
        w0 = V((0.36 * s, 0.34, 2.38))
        w1 = V((1.18 * s, 0.56, 2.86))
        w2 = V((1.88 * s, 0.66, 3.24))
        w3 = V((2.46 * s, 0.54, 2.82))
        pipe(w, 'B', [w0, w1, w2, w3], [0.16, 0.13, 0.10, 0.015], 5)
        pipe(w, 'C', [p - V((0, 0.07, -0.04)) for p in (w0, w1, w2, w3)], [0.09, 0.07, 0.06, 0.008], 4)
        blade(w, 'P', w2, w2 + V((0.18 * s, -0.06, 0.48)), 0.11, 0.06, 4)
        tips = [V((1.10 * s, 0.52, 1.48)), V((1.72 * s, 0.60, 1.68)), V((2.22 * s, 0.56, 2.10)), w3]
        for k, (ta, tb) in enumerate(zip([w0] + tips[:-1], tips)):
            mid = (w2 + ta + tb) / 3 - V((0, 0.09, 0))
            pts = [w2, ta, tb, mid, mid + V((0, 0.16, 0))]
            fs = [(0, 1, 3), (1, 2, 3), (2, 0, 3), (1, 0, 4), (2, 1, 4), (0, 2, 4)]
            if s < 0:
                fs = [f[::-1] for f in fs]
            geom(w, 'E' if k % 2 else 'A', pts, fs)
            pipe(w, 'B', [w2, tb], [0.065, 0.015], 4)
            blade(w, 'P', w2.lerp(tb, 0.45) - V((0, 0.05, 0)), tb, 0.045, 0.025, 4)

    shade_facets(groups, pal)


def rebuild_expansion_monster(env, i):
    """Rebuild all 30 expansion monsters (33-62): remove 2D face decals, sculpt unique 3D masks/helmets, armor & weapon upgrades."""
    groups, pal = env['groups'], env['pal']
    orb, pipe, blade, disc, core, shield, rings = [
        env[k] for k in ('orb', 'pipe', 'blade', 'disc', 'core', 'shield', 'rings')
    ]
    lr, sides = env['lr'], env['sides']
    H, B = 'Head', 'Body'
    bulk = i in (1, 4, 6, 7, 8, 10, 11, 12, 16, 18, 22, 23, 28, 30)
    w = 1.03 if bulk else (0.57 if i in (13, 14, 17, 21, 25) else 0.72)
    d = w * 0.57
    z = 2.32 if bulk else 2.67
    t = z + 0.12 if i in (1, 6, 8) else z + 0.78
    f = -0.62 if i in (1, 6, 8) else -0.12

    # Clean palette helpers for crisp contrast
    pal.setdefault('R', '565066')
    pal.setdefault('S', ''.join('%02X' % min(255, round(int(pal['C'][k:k+2], 16) * 0.8 + 52)) for k in (0, 2, 4)))

    # 1) Fix specific Body/Weapon flaws from legacy expansion_monsters.py
    if i == 6:
        # Remove the awkward white U-shaped suitcase handle on Abyssal Devourer's back
        vs, fs = groups[B]
        kept = []
        for fc in fs:
            if fc[0] == 'W' and (vs[fc[1]].z + vs[fc[2]].z + vs[fc[3]].z) / 3.0 > t + 0.40:
                continue
            kept.append(fc)
        groups[B] = (vs, kept)
        # Replace with menacing jagged coral-obsidian dorsal spines
        for k in range(3):
            blade(B, 'A' if k != 1 else 'P', (0, 0.25 + k * 0.12, z + 0.52), (0, 0.58 + k * 0.15, z + 1.38 - abs(k - 1) * 0.22), 0.19, 0.11, 4)
            blade(B, 'G', (0, 0.18 + k * 0.12, z + 0.58), (0, 0.44 + k * 0.12, z + 1.15 - abs(k - 1) * 0.18), 0.075, 0.04, 4)

    # Upgrade weak/blocky weapons on expansion warriors
    hand_L = V((-w * 1.47, -0.36, 1.23))
    hand_R = V((w * 1.47, -0.36, 1.23))
    if i in (10, 11):
        # Molten Juggernaut & Bell Tyrant: forged warhammer with glowing molten strike-faces
        hx, hy, hz = hand_L.x, hand_L.y - 0.08, 0.52
        shield('Arm_L', 'B', 'C', hx, hy - 0.38, hz, [(-0.46, 0.26), (0.46, 0.26), (0.50, -0.26), (-0.50, -0.26)], 1, 0.14)
        for sx in sides:
            disc('Arm_L', 'G', hx + sx * 0.52, hy, hz, 0.24, 0.08, 6)
            blade('Arm_L', 'C', (hx + sx * 0.36, hy - 0.32, hz + 0.26), (hx + sx * 0.56, hy - 0.36, hz + 0.44), 0.09, 0.06, 4)
        if i == 11:
            # Rune bands on Bell Tyrant's war-bell
            bx = hand_R.x * 1.03
            for bz, br in [(0.74, 0.58), (1.08, 0.44)]:
                disc('Arm_R', 'B', bx, -0.43, bz, br, 0.045, 10)
            disc('Arm_R', 'G', bx, -0.94, 0.96, 0.13, 0.05, 6)
    elif i in (9, 17):
        # Remove legacy bottom stubby hook/scythe blade on Arm_L before attaching full crescent reaper scythe
        vs_a, fs_a = groups['Arm_L']
        groups['Arm_L'] = (vs_a, [fc for fc in fs_a if not (fc[0] == 'C' and (vs_a[fc[1]].z + vs_a[fc[2]].z + vs_a[fc[3]].z) / 3.0 < 0.85)])
        # Chain Reaper & Moonlit Reaper: dramatic sweeping crescent reaper scythe
        hx, hy = hand_L.x, hand_L.y - 0.10
        pipe('Arm_L', 'B', [(hx, hy, 0.14), (hx, hy, 2.36)], [0.065, 0.075], 6)
        blade('Arm_L', 'C', (hx, hy, 2.28), (hx - 1.08, hy - 0.16, 1.84), 0.22, 0.07, 4)
        blade('Arm_L', 'G', (hx - 0.12, hy - 0.06, 2.24), (hx - 1.02, hy - 0.20, 1.88), 0.08, 0.035, 4)
        blade('Arm_L', 'C', (hx - 0.88, hy - 0.14, 1.92), (hx - 1.24, hy - 0.22, 1.28), 0.16, 0.055, 4)
    elif i == 28:
        # Remove legacy bottom stubby axe blade on Arm_L before attaching double-bitted greataxe
        vs_a, fs_a = groups['Arm_L']
        groups['Arm_L'] = (vs_a, [fc for fc in fs_a if not (fc[0] == 'C' and (vs_a[fc[1]].z + vs_a[fc[2]].z + vs_a[fc[3]].z) / 3.0 < 0.85)])
        # Abyss Executioner: imposing gilded double-bitted greataxe
        hx, hy = hand_L.x, hand_L.y - 0.10
        pipe('Arm_L', 'B', [(hx, hy, 0.12), (hx, hy, 2.48)], [0.07, 0.085], 6)
        for sx in sides:
            blade('Arm_L', 'C', (hx, hy, 2.08), (hx + sx * 0.84, hy - 0.08, 2.42), 0.26, 0.07, 4)
            blade('Arm_L', 'C', (hx, hy, 2.08), (hx + sx * 0.80, hy - 0.08, 1.66), 0.26, 0.07, 4)
            blade('Arm_L', 'G', (hx + sx * 0.16, hy - 0.07, 2.08), (hx + sx * 0.72, hy - 0.11, 2.08), 0.10, 0.04, 4)

    # 2) Upgrade layered Root-Colossus-style armor plates on Body, Arms, Legs
    if i not in (3, 27):
        # Hexagonal armored chest shield framing the chest core
        for s in sides:
            shield(B, 'A', 'C', s * w * 0.44, -d - 0.04, z + 0.06, [(-0.26 * w, 0.22), (0.04 * w, 0.32), (0.34 * w, 0.16), (0.28 * w, -0.22), (-0.04 * w, -0.30), (-0.28 * w, -0.14)], s, 0.11)
            # Layered pauldron face-shield on arms
            aj = 'Arm' + lr(s)
            pr = 0.42 if bulk else 0.30
            shield(aj, 'A', 'C', s * w * 1.04, -(0.46 if bulk else 0.34), z + 0.22, [(-pr, 0.10), (-pr * 0.4, pr * 0.85), (pr * 0.55, pr * 0.72), (pr * 0.9, -0.10), (0, -pr * 0.75), (-pr * 0.75, -pr * 0.5)], s, 0.12)
            # Forearm bracer guard
            br_y = -0.56 if bulk else -0.46
            br_r = 0.26 if bulk else 0.19
            shield(aj, 'B', 'C', s * w * 1.44, br_y, 1.46 if i != 1 else 0.62, [(-br_r, 0.28), (0, 0.38), (br_r, 0.28), (br_r * 0.85, -0.26), (0, -0.34), (-br_r * 0.85, -0.26)], s, 0.09)
            # Knee pad shields on bipedal legs
            if i not in (6, 15, 18):
                lx = s * (0.66 if bulk else 0.46)
                kr = 0.22 if bulk else 0.16
                shield('Leg' + lr(s), 'A', 'C', lx, -(0.34 if bulk else 0.26), 0.92, [(-kr, 0.08), (0, kr * 1.15), (kr, 0.08), (kr * 0.75, -kr), (0, -kr * 1.1), (-kr * 0.75, -kr)], s, 0.09)

    # 3) COMPLETELY REBUILD HEAD IN CRISP 3D (NO 2D DECALS!)
    groups[H] = ([], [])

    def visor_eyes(cy, cz, spread=0.22, tilt=0.11, col='G', size=0.075):
        for s in sides:
            blade(H, col, (s * 0.08, cy, cz), (s * (0.08 + spread), cy + 0.05, cz + tilt), size, 0.036, 4)

    def jaw_fangs(cy, cz, r=0.24, count=5, col='W'):
        for k in range(count):
            u = (k / max(1, count - 1) - 0.5) * 2
            ang = u * 0.85
            blade(H, col, (r * sin(ang), cy + (1 - cos(ang)) * 0.16, cz), (r * 0.95 * sin(ang), cy - 0.08 + (1 - cos(ang)) * 0.16, cz - 0.17 + 0.04 * abs(u)), 0.048, 0.035, 4)

    def horned_crown(cz, r=0.26, h=0.68, col='C'):
        for s in sides:
            pipe(H, col, [(s * r, -0.04, cz), (s * (r + 0.26), 0.02, cz + h * 0.45), (s * (r + 0.18), 0.10, cz + h)], [0.12, 0.085, 0.012], 5)

    def cap_mesh(cx, cy, cz, r, col):
        pipe(H, 'W', [(cx, cy, cz - r * 0.45), (cx, cy, cz)], [r * 0.22, r * 0.16], 7)
        pipe(H, col, [(cx, cy, cz - 0.06 * r), (cx, cy, cz + 0.02), (cx, cy, cz + 0.28 * r), (cx, cy, cz + 0.44 * r)], [0.88 * r, r, 0.72 * r, 0.24 * r], 10)
        for k in range(6):
            a = k * tau / 6 + 0.25
            orb(H, 'G' if k % 2 == 0 else 'W', (cx + 0.62 * r * cos(a), cy + 0.62 * r * sin(a), cz + 0.26 * r), (0.12 * r, 0.12 * r, 0.06 * r), 5)

    def radial_teeth(cy, cz, r, n=12, col='W'):
        disc(H, 'K', 0, cy, cz, r * 1.04, 0.10, 12)
        for q in range(n):
            a = q * tau / n
            blade(H, col, (r * cos(a), cy - 0.05, cz + r * sin(a)), (0.54 * r * cos(a), cy - 0.20, cz + 0.54 * r * sin(a)), r * 0.16, 0.065, 4)

    # --- Biome 6: Pearlwake Reef (i = 1..6) ---
    if i == 1:  # 33. Coral Crawler — armored shell brow + giant 3D pearl cyclops core
        orb(H, 'A', (0, f, t), (0.58, 0.50, 0.54), 8, 1)
        shield(H, 'A', 'S', 0, f - 0.42, t + 0.04, [(-0.48, 0.28), (0, 0.44), (0.48, 0.28), (0.44, -0.26), (0, -0.40), (-0.44, -0.26)], 1, 0.15)
        disc(H, 'B', 0, f - 0.54, t, 0.36, 0.08, 10)
        disc(H, 'K', 0, f - 0.61, t, 0.27, 0.06, 10)
        disc(H, 'G', 0, f - 0.66, t, 0.18, 0.05, 8)
        disc(H, 'W', 0, f - 0.70, t, 0.08, 0.03, 6)
        for s in sides:
            pipe(H, 'P', [(s * 0.36, f, t + 0.30), (s * 0.58, f - 0.06, t + 0.66), (s * 0.48, f - 0.08, t + 0.88)], [0.11, 0.075, 0.012], 5)
            blade(H, 'P', (s * 0.48, f - 0.04, t + 0.52), (s * 0.78, f - 0.08, t + 0.68), 0.07, 0.04, 4)
    elif i == 2:  # 34. Drowned Husk — sunken deep-sea brass/pearl diver helmet
        orb(H, 'A', (0, f, t), (0.50, 0.48, 0.56), 9, 1)
        pipe(H, 'B', [(0, f, t - 0.48), (0, f, t - 0.36)], [0.54, 0.50], 9)
        disc(H, 'B', 0, f - 0.44, t + 0.02, 0.35, 0.08, 10)
        disc(H, 'K', 0, f - 0.50, t + 0.02, 0.28, 0.05, 10)
        visor_eyes(f - 0.55, t + 0.02, 0.19, 0.05, 'G', 0.072)
        # Diver helmet vertical & horizontal protective bars
        pipe(H, 'C', [(0, f - 0.58, t - 0.26), (0, f - 0.58, t + 0.30)], [0.036, 0.036], 5)
        pipe(H, 'C', [(-0.28, f - 0.56, t - 0.06), (0.28, f - 0.56, t - 0.06)], [0.032, 0.032], 5)
        for s in sides:
            pipe(H, 'P', [(s * 0.38, f + 0.06, t + 0.32), (s * 0.58, f + 0.08, t + 0.68)], [0.08, 0.015], 5)
    elif i == 3:  # 35. Abyss Watcher — giant 3D sculpted concentric abyssal eyeball
        disc(H, 'C', 0, -0.88, 2.0, 0.78, 0.16, 12)
        disc(H, 'B', 0, -1.00, 2.0, 0.68, 0.12, 12)
        disc(H, 'W', 0, -1.10, 2.0, 0.56, 0.09, 12)
        disc(H, 'G', 0, -1.18, 2.0, 0.42, 0.08, 10)
        blade(H, 'K', (0, -1.27, 2.26), (0, -1.27, 1.74), 0.11, 0.05, 4)
        disc(H, 'W', -0.14, -1.26, 2.14, 0.08, 0.03, 5)
        # Armored shell eyelids top & bottom + coral brow ridge
        for sg in (-1, 1):
            pipe(H, 'A', [(-0.74, -0.96, 2.0 + sg * 0.26), (0, -1.12, 2.0 + sg * 0.74), (0.74, -0.96, 2.0 + sg * 0.26)], [0.11, 0.16, 0.11], 6)
            for k in range(-2, 3):
                blade(H, 'P', (k * 0.26, -1.02, 2.0 + sg * 0.62), (k * 0.34, -1.10, 2.0 + sg * 0.96), 0.08, 0.05, 4)
    elif i == 4:  # 36. Tidebreaker — noble sea-knight greathelm
        orb(H, 'A', (0, f, t), (0.50, 0.48, 0.56), 8, 1)
        orb(H, 'K', (0, f - 0.34, t - 0.02), (0.38, 0.20, 0.30), 7)
        blade(H, 'S', (0, f - 0.52, t + 0.54), (0, f - 0.56, t - 0.32), 0.10, 0.07, 4)
        visor_eyes(f - 0.54, t + 0.02, 0.22, 0.10, 'G', 0.075)
        for s in sides:
            shield(H, 'A', 'S', s * 0.36, f - 0.36, t - 0.12, [(-0.14, 0.22), (0.16, 0.28), (0.14, -0.22), (-0.12, -0.30)], s, 0.09)
            blade(H, 'P', (s * 0.26, f, t + 0.42), (s * 0.56, f + 0.16, t + 0.88), 0.12, 0.06, 4)
    elif i == 5:  # 37. Leviathan Warden — Atlantean regal warrior helm + coral antlers
        orb(H, 'A', (0, f, t), (0.48, 0.46, 0.54), 8, 1)
        orb(H, 'K', (0, f - 0.34, t - 0.02), (0.36, 0.20, 0.28), 7)
        blade(H, 'C', (0, f - 0.52, t + 0.62), (0, f - 0.54, t - 0.34), 0.095, 0.07, 4)
        visor_eyes(f - 0.54, t + 0.04, 0.21, 0.09, 'G', 0.072)
        for s in sides:
            shield(H, 'C', 'S', s * 0.34, f - 0.34, t - 0.12, [(-0.14, 0.18), (0.14, 0.26), (0.12, -0.24), (-0.10, -0.32)], s, 0.09)
            pipe(H, 'P', [(s * 0.24, f, t + 0.38), (s * 0.48, f + 0.04, t + 0.82), (s * 0.62, f + 0.08, t + 1.18)], [0.11, 0.075, 0.012], 5)
            blade(H, 'P', (s * 0.44, f + 0.02, t + 0.72), (s * 0.76, f + 0.02, t + 0.94), 0.07, 0.04, 4)
    elif i == 6:  # 38. Abyssal Devourer — 3D multi-ring fanged abyssal lamprey maw + 6 eye nodes
        orb(H, 'A', (0, f, t), (0.64, 0.54, 0.62), 9, 1)
        radial_teeth(f - 0.50, t, 0.50, 14, 'W')
        radial_teeth(f - 0.58, t, 0.31, 10, 'P')
        for s in sides:
            for k in range(3):
                disc(H, 'G', s * (0.46 - k * 0.06), f - 0.36 - k * 0.04, t + 0.34 - k * 0.22, 0.085, 0.045, 6)
            blade(H, 'P', (s * 0.48, f - 0.12, t + 0.32), (s * 0.78, f - 0.24, t + 0.54), 0.11, 0.06, 4)

    # --- Biome 7: Emberbell Foundry (i = 7..12) ---
    elif i == 7:  # 39. Magma Spawn — jagged volcanic obsidian demon skull
        orb(H, 'B', (0, f, t), (0.50, 0.48, 0.54), 8, 1)
        orb(H, 'K', (0, f - 0.34, t - 0.04), (0.40, 0.20, 0.32), 7)
        visor_eyes(f - 0.52, t + 0.06, 0.23, 0.12, 'G', 0.082)
        jaw_fangs(f - 0.44, t - 0.16, 0.28, 5, 'G')
        horned_crown(t + 0.34, 0.26, 0.74, 'B')
        blade(H, 'G', (0, f - 0.50, t + 0.20), (0, f - 0.46, t + 0.44), 0.065, 0.04, 4)
        for s in sides:
            blade(H, 'A', (s * 0.10, f - 0.48, t + 0.16), (s * 0.48, f - 0.34, t + 0.34), 0.10, 0.06, 4)
    elif i == 8:  # 40. Furnace Maw — riveted blast-furnace visor helm
        orb(H, 'A', (0, f, t), (0.56, 0.50, 0.56), 8, 1)
        shield(H, 'B', 'C', 0, f - 0.42, t + 0.04, [(-0.46, 0.24), (0, 0.38), (0.46, 0.24), (0.40, -0.26), (0, -0.34), (-0.40, -0.26)], 1, 0.14)
        disc(H, 'K', 0, f - 0.54, t + 0.02, 0.32, 0.06, 8)
        visor_eyes(f - 0.58, t + 0.05, 0.24, 0.08, 'G', 0.085)
        for k in (-1, 0, 1):
            pipe(H, 'C', [(k * 0.14, f - 0.58, t - 0.24), (k * 0.14, f - 0.58, t + 0.22)], [0.035, 0.035], 4)
    elif i == 9:  # 41. Chain Reaper — horned iron executioner helm
        orb(H, 'A', (0, f, t), (0.48, 0.46, 0.56), 8, 1)
        orb(H, 'K', (0, f - 0.34, t - 0.02), (0.36, 0.20, 0.30), 7)
        blade(H, 'C', (0, f - 0.52, t + 0.52), (0, f - 0.54, t - 0.36), 0.09, 0.065, 4)
        visor_eyes(f - 0.54, t + 0.04, 0.21, 0.11, 'G', 0.075)
        horned_crown(t + 0.34, 0.24, 0.68, 'B')
        for s in sides:
            shield(H, 'B', 'C', s * 0.34, f - 0.36, t - 0.14, [(-0.14, 0.16), (0.14, 0.24), (0.12, -0.24), (-0.10, -0.30)], s, 0.09)
    elif i == 10:  # 42. Molten Juggernaut — heavy industrial forge-visor helmet
        orb(H, 'A', (0, f, t), (0.54, 0.50, 0.56), 8, 1)
        pipe(H, 'B', [(0, f, t - 0.46), (0, f, t - 0.32)], [0.58, 0.54], 8)
        # Wide glowing horizontal forge-visor slit
        pipe(H, 'K', [(-0.42, f - 0.38, t + 0.06), (0, f - 0.50, t + 0.02), (0.42, f - 0.38, t + 0.06)], [0.11, 0.14, 0.11], 5)
        pipe(H, 'G', [(-0.36, f - 0.46, t + 0.06), (0, f - 0.58, t + 0.02), (0.36, f - 0.46, t + 0.06)], [0.055, 0.075, 0.055], 5)
        blade(H, 'C', (0, f - 0.54, t + 0.48), (0, f - 0.54, t + 0.10), 0.12, 0.08, 4)
        for s in sides:
            blade(H, 'C', (s * 0.38, f - 0.36, t - 0.10), (s * 0.14, f - 0.52, t - 0.34), 0.11, 0.07, 4)
    elif i == 11:  # 43. Bell Tyrant — horned bronze temple-tyrant mask
        orb(H, 'A', (0, f, t), (0.52, 0.48, 0.56), 8, 1)
        orb(H, 'K', (0, f - 0.34, t - 0.04), (0.38, 0.22, 0.30), 7)
        visor_eyes(f - 0.54, t + 0.04, 0.22, 0.10, 'G', 0.078)
        horned_crown(t + 0.34, 0.28, 0.72, 'C')
        blade(H, 'C', (0, f - 0.52, t + 0.52), (0, f - 0.56, t - 0.34), 0.11, 0.075, 4)
        for s in sides:
            shield(H, 'C', 'S', s * 0.36, f - 0.36, t - 0.14, [(-0.14, 0.18), (0.16, 0.24), (0.14, -0.24), (-0.10, -0.32)], s, 0.09)
    elif i == 12:  # 44. Ragnarok Inferno — boss three-eyed volcanic warlord helm
        orb(H, 'B', (0, f, t), (0.54, 0.50, 0.58), 8, 1)
        orb(H, 'K', (0, f - 0.36, t - 0.04), (0.40, 0.22, 0.34), 7)
        visor_eyes(f - 0.55, t + 0.02, 0.24, 0.12, 'G', 0.082)
        # Blazing 3rd eye diamond on forehead
        blade(H, 'G', (0, f - 0.54, t + 0.18), (0, f - 0.52, t + 0.48), 0.095, 0.05, 4)
        jaw_fangs(f - 0.46, t - 0.18, 0.30, 5, 'G')
        horned_crown(t + 0.36, 0.28, 0.84, 'B')
        for s in sides:
            blade(H, 'C', (s * 0.14, f - 0.52, t + 0.16), (s * 0.54, f - 0.34, t + 0.38), 0.11, 0.06, 4)

    # --- Biome 8: Mooncap Hollow (i = 13..18) ---
    elif i == 13:  # 45. Spore Imp — shadowed imp mask + glowing cyan grin under purple cap
        orb(H, 'K', (0, f, t), (0.44, 0.42, 0.48), 8, 1)
        cap_mesh(0, f, t + 0.36, 0.98, 'C')
        visor_eyes(f - 0.46, t + 0.06, 0.21, 0.11, 'G', 0.082)
        disc(H, 'G', 0, f - 0.46, t + 0.24, 0.07, 0.035, 6)
        # Glowing jagged imp grin
        pipe(H, 'G', [(-0.26, f - 0.42, t - 0.12), (-0.12, f - 0.48, t - 0.22), (0, f - 0.49, t - 0.16), (0.12, f - 0.48, t - 0.22), (0.26, f - 0.42, t - 0.12)], [0.04, 0.048, 0.042, 0.048, 0.04], 4)
    elif i == 14:  # 46. Root Stalker — dark-hollow bark mask echoing Root Colossus
        orb(H, 'B', (0, f, t), (0.46, 0.44, 0.54), 8, 1)
        disc(H, 'K', 0, f - 0.42, t - 0.02, 0.30, 0.06, 8)
        visor_eyes(f - 0.48, t + 0.08, 0.20, 0.11, 'G', 0.075)
        blade(H, 'G', (0, f - 0.48, t - 0.26), (0, f - 0.48, t - 0.04), 0.065, 0.035, 4)
        for s in sides:
            shield(H, 'A', 'C', s * 0.34, f - 0.34, t - 0.04, [(-0.14, 0.24), (0.14, 0.32), (0.12, -0.24), (-0.10, -0.34)], s, 0.09)
            pipe(H, 'A', [(s * 0.24, f, t + 0.36), (s * 0.56, f + 0.06, t + 0.78), (s * 0.68, f + 0.12, t + 1.14)], [0.11, 0.075, 0.012], 5)
            blade(H, 'C', (s * 0.48, f + 0.04, t + 0.68), (s * 0.78, f + 0.02, t + 0.88), 0.075, 0.04, 4)
    elif i == 15:  # 47. Bloom Maw — 6-petal purple bioluminescent blossom with 3D fanged maw
        orb(H, 'B', (0, f, t), (0.50, 0.46, 0.50), 8, 1)
        radial_teeth(f - 0.48, t, 0.39, 14, 'W')
        disc(H, 'G', 0, f - 0.52, t, 0.14, 0.04, 6)
        for a_idx in range(6):
            ang = a_idx * pi / 3
            vx, vz = sin(ang), cos(ang)
            blade(H, 'C', (vx * 0.26, f - 0.28, t + vz * 0.26), (vx * 1.16, f - 0.34, t + vz * 1.16), 0.32, 0.14, 4)
            disc(H, 'G', vx * 0.58, f - 0.46, t + vz * 0.58, 0.085, 0.04, 6)
    elif i == 16:  # 48. Fungal Abomination — mutated mushroom-beast head with 4 cyan eyes & fangs
        orb(H, 'B', (0, f, t), (0.54, 0.48, 0.56), 8, 1)
        orb(H, 'K', (0, f - 0.36, t - 0.06), (0.40, 0.22, 0.32), 7)
        visor_eyes(f - 0.54, t + 0.08, 0.23, 0.10, 'G', 0.072)
        visor_eyes(f - 0.50, t + 0.24, 0.16, 0.08, 'G', 0.052)
        jaw_fangs(f - 0.48, t - 0.16, 0.30, 6, 'W')
        cap_mesh(0, f + 0.06, t + 0.44, 0.82, 'C')
    elif i == 17:  # 49. Moonlit Reaper — crescent-moon bone mask under witch mushroom cap
        orb(H, 'W', (0, f, t), (0.44, 0.42, 0.50), 8, 1)
        orb(H, 'K', (0, f - 0.34, t - 0.04), (0.32, 0.18, 0.26), 7)
        cap_mesh(0, f, t + 0.34, 1.02, 'A')
        blade(H, 'C', (0, f - 0.50, t + 0.26), (0, f - 0.52, t - 0.36), 0.085, 0.05, 4)
        visor_eyes(f - 0.49, t + 0.02, 0.19, 0.09, 'G', 0.072)
    elif i == 18:  # 50. The Hollow Sovereign — ancient 4-eyed stag-bark sovereign mask + antlers
        orb(H, 'B', (0, f, t), (0.54, 0.48, 0.58), 8, 1)
        shield(H, 'A', 'C', 0, f - 0.42, t - 0.02, [(-0.42, 0.30), (0, 0.46), (0.42, 0.30), (0.34, -0.32), (0, -0.44), (-0.34, -0.32)], 1, 0.14)
        disc(H, 'K', 0, f - 0.54, t - 0.02, 0.30, 0.06, 8)
        # 4 glowing mint-cyan sovereign eyes cleanly below cap shadow
        visor_eyes(f - 0.60, t + 0.04, 0.21, 0.10, 'G', 0.074)
        visor_eyes(f - 0.60, t - 0.15, 0.17, -0.06, 'G', 0.062)
        for s in sides:
            pipe(H, 'A', [(s * 0.26, f, t + 0.38), (s * 0.64, f + 0.06, t + 0.92), (s * 0.82, f + 0.12, t + 1.44)], [0.13, 0.09, 0.015], 5)
            blade(H, 'A', (s * 0.52, f + 0.04, t + 0.78), (s * 0.94, f + 0.04, t + 1.06), 0.09, 0.05, 4)

    # --- Biome 9: Kitewind Heights (i = 19..24) ---
    elif i == 19:  # 51. Paper Fiend — sharp folded origami talisman mask
        shield(H, 'W', 'C', 0, f - 0.22, t, [(-0.44, 0.36), (0, 0.54), (0.44, 0.36), (0.36, -0.32), (0, -0.48), (-0.36, -0.32)], 1, 0.26)
        orb(H, 'B', (0, f + 0.08, t), (0.42, 0.36, 0.48), 7)
        visor_eyes(f - 0.46, t + 0.10, 0.24, 0.14, 'K', 0.11)
        visor_eyes(f - 0.50, t + 0.10, 0.21, 0.13, 'G', 0.075)
        # Jagged origami grin
        pipe(H, 'K', [(-0.26, f - 0.46, t - 0.12), (-0.12, f - 0.49, t - 0.24), (0, f - 0.50, t - 0.14), (0.12, f - 0.49, t - 0.24), (0.26, f - 0.46, t - 0.12)], [0.045] * 5, 4)
        horned_crown(t + 0.38, 0.26, 0.68, 'C')
    elif i == 20:  # 52. Masked Ronin — samurai Hannya/Oni 3D menpo mask
        orb(H, 'B', (0, f, t), (0.48, 0.46, 0.54), 8, 1)
        shield(H, 'W', 'C', 0, f - 0.36, t, [(-0.40, 0.28), (0, 0.44), (0.40, 0.28), (0.34, -0.28), (0, -0.42), (-0.34, -0.28)], 1, 0.15)
        visor_eyes(f - 0.50, t + 0.08, 0.22, 0.12, 'K', 0.105)
        visor_eyes(f - 0.54, t + 0.08, 0.19, 0.11, 'G', 0.072)
        jaw_fangs(f - 0.48, t - 0.16, 0.24, 4, 'W')
        horned_crown(t + 0.36, 0.24, 0.66, 'C')
        blade(H, 'C', (0, f - 0.50, t + 0.18), (0, f - 0.48, t + 0.52), 0.085, 0.05, 4)
    elif i == 21:  # 53. Wind Puppeteer — eerie 4-eyed wooden kabuki/marionette mask
        orb(H, 'W', (0, f, t), (0.46, 0.44, 0.54), 8, 1)
        blade(H, 'A', (0, f - 0.46, t + 0.38), (0, f - 0.48, t - 0.22), 0.09, 0.05, 4)
        # 4 glowing eyes (2 slanted pairs) with crisp dark eye sockets
        visor_eyes(f - 0.46, t + 0.16, 0.22, 0.10, 'K', 0.090)
        visor_eyes(f - 0.50, t + 0.16, 0.19, 0.09, 'G', 0.058)
        visor_eyes(f - 0.46, t - 0.02, 0.24, 0.06, 'K', 0.090)
        visor_eyes(f - 0.50, t - 0.02, 0.21, 0.05, 'G', 0.058)
        pipe(H, 'K', [(-0.22, f - 0.46, t - 0.22), (0, f - 0.50, t - 0.30), (0.22, f - 0.46, t - 0.22)], [0.036, 0.045, 0.036], 4)
        for s in sides:
            blade(H, 'P', (s * 0.26, f - 0.44, t - 0.14), (s * 0.42, f - 0.36, t - 0.26), 0.065, 0.035, 4)
    elif i == 22:  # 54. Crimson Oni — fierce crimson war-oni 3D mask + tusks + brow gem
        orb(H, 'A', (0, f, t), (0.54, 0.50, 0.56), 8, 1)
        orb(H, 'B', (0, f + 0.18, t + 0.16), (0.58, 0.48, 0.54), 8)
        visor_eyes(f - 0.52, t + 0.06, 0.24, 0.12, 'G', 0.082)
        disc(H, 'G', 0, f - 0.52, t + 0.26, 0.085, 0.04, 6)
        jaw_fangs(f - 0.48, t - 0.18, 0.32, 5, 'W')
        horned_crown(t + 0.36, 0.28, 0.78, 'C')
        for s in sides:
            blade(H, 'W', (s * 0.24, f - 0.50, t - 0.34), (s * 0.40, f - 0.56, t - 0.04), 0.085, 0.055, 4)
    elif i == 23:  # 55. Tempest Shogun — white-gold-crimson Kabuto helmet + crescent crest
        orb(H, 'A', (0, f, t), (0.52, 0.48, 0.56), 8, 1)
        orb(H, 'K', (0, f - 0.34, t - 0.04), (0.38, 0.22, 0.30), 7)
        visor_eyes(f - 0.54, t + 0.04, 0.22, 0.11, 'G', 0.078)
        jaw_fangs(f - 0.48, t - 0.18, 0.26, 4, 'W')
        horned_crown(t + 0.36, 0.24, 0.78, 'C')
        # Shogun Kabuto crescent kuwagata & cheek plates
        pipe(H, 'C', [(-0.56, f - 0.44, t + 0.64), (0, f - 0.52, t + 0.32), (0.56, f - 0.44, t + 0.64)], [0.06, 0.11, 0.06], 5)
        for s in sides:
            shield(H, 'C', 'S', s * 0.38, f - 0.34, t - 0.14, [(-0.14, 0.18), (0.16, 0.24), (0.16, -0.24), (-0.12, -0.32)], s, 0.09)
    elif i == 24:  # 56. Celestial Calamity — sleek ivory/gold single-eye cyclops deity mask
        orb(H, 'W', (0, f, t), (0.48, 0.46, 0.56), 9, 1)
        shield(H, 'W', 'C', 0, f - 0.36, t, [(-0.38, 0.30), (0, 0.48), (0.38, 0.30), (0.32, -0.30), (0, -0.46), (-0.32, -0.30)], 1, 0.14)
        # Radiant vertical diamond golden eye
        blade(H, 'K', (0, f - 0.50, t - 0.26), (0, f - 0.50, t + 0.30), 0.16, 0.05, 4)
        blade(H, 'G', (0, f - 0.55, t - 0.19), (0, f - 0.55, t + 0.23), 0.10, 0.04, 4)
        blade(H, 'W', (0, f - 0.59, t - 0.10), (0, f - 0.59, t + 0.14), 0.045, 0.025, 4)
        horned_crown(t + 0.36, 0.24, 0.72, 'C')

    # --- Biome 10: Eclipse Court (i = 25..30) ---
    elif i == 25:  # 57. Voidling — obsidian shadow-hood with crisp slanted golden eyes
        orb(H, 'B', (0, f, t), (0.46, 0.46, 0.54), 8, 1)
        orb(H, 'K', (0, f - 0.32, t - 0.02), (0.38, 0.22, 0.34), 7)
        visor_eyes(f - 0.52, t + 0.04, 0.22, 0.11, 'G', 0.082)
        for s in sides:
            blade(H, 'C', (s * 0.22, f - 0.26, t + 0.34), (s * 0.46, f - 0.14, t + 0.68), 0.09, 0.05, 4)
    elif i == 26:  # 58. Obsidian Sentinel — obsidian & gold Templar cross greathelm
        orb(H, 'A', (0, f, t), (0.48, 0.46, 0.56), 8, 1)
        orb(H, 'K', (0, f - 0.34, t - 0.02), (0.36, 0.20, 0.30), 7)
        # Prominent golden cross crest
        blade(H, 'C', (0, f - 0.52, t + 0.60), (0, f - 0.54, t - 0.40), 0.10, 0.07, 4)
        pipe(H, 'C', [(-0.44, f - 0.44, t + 0.06), (0, f - 0.54, t + 0.06), (0.44, f - 0.44, t + 0.06)], [0.065, 0.085, 0.065], 5)
        visor_eyes(f - 0.54, t + 0.02, 0.21, 0.09, 'G', 0.072)
        for s in sides:
            shield(H, 'B', 'C', s * 0.34, f - 0.34, t - 0.14, [(-0.14, 0.18), (0.14, 0.24), (0.12, -0.24), (-0.10, -0.32)], s, 0.09)
    elif i == 27:  # 59. Eye of Judgment — crisp 3D biblical-angelic Ophanim Eclipse Eye
        disc(H, 'C', 0, -0.88, 2.0, 0.78, 0.15, 12)
        disc(H, 'B', 0, -1.00, 2.0, 0.68, 0.12, 12)
        disc(H, 'K', 0, -1.09, 2.0, 0.58, 0.09, 12)
        disc(H, 'G', 0, -1.17, 2.0, 0.46, 0.08, 12)
        disc(H, 'W', 0, -1.23, 2.0, 0.28, 0.05, 10)
        # Sharp vertical cat-slit eclipse pupil
        blade(H, 'K', (0, -1.29, 2.38), (0, -1.29, 1.62), 0.11, 0.055, 4)
        # Gilded angelic eyelid arches
        for sg in (-1, 1):
            pipe(H, 'C', [(-0.74, -0.96, 2.0 + sg * 0.24), (0, -1.12, 2.0 + sg * 0.74), (0.74, -0.96, 2.0 + sg * 0.24)], [0.10, 0.15, 0.10], 6)
    elif i == 28:  # 60. Abyss Executioner — horned obsidian-gold executioner greathelm
        orb(H, 'A', (0, f, t), (0.52, 0.48, 0.56), 8, 1)
        orb(H, 'K', (0, f - 0.34, t - 0.04), (0.38, 0.22, 0.32), 7)
        blade(H, 'C', (0, f - 0.54, t + 0.56), (0, f - 0.56, t - 0.42), 0.11, 0.075, 4)
        visor_eyes(f - 0.55, t + 0.04, 0.23, 0.11, 'G', 0.080)
        horned_crown(t + 0.36, 0.26, 0.76, 'C')
        for s in sides:
            shield(H, 'B', 'C', s * 0.36, f - 0.36, t - 0.14, [(-0.14, 0.18), (0.16, 0.24), (0.14, -0.24), (-0.10, -0.32)], s, 0.09)
    elif i == 29:  # 61. Fallen Seraph — sculpted alabaster & gold seraph mask
        orb(H, 'B', (0, f, t), (0.48, 0.46, 0.54), 8, 1)
        shield(H, 'W', 'C', 0, f - 0.36, t, [(-0.38, 0.30), (0, 0.48), (0.38, 0.30), (0.32, -0.30), (0, -0.46), (-0.32, -0.30)], 1, 0.14)
        blade(H, 'C', (0, f - 0.52, t + 0.42), (0, f - 0.54, t - 0.36), 0.085, 0.055, 4)
        visor_eyes(f - 0.53, t + 0.06, 0.20, 0.10, 'G', 0.075)
        for s in sides:
            blade(H, 'C', (s * 0.36, f - 0.22, t + 0.16), (s * 0.62, f - 0.04, t + 0.48), 0.10, 0.05, 4)
    elif i == 30:  # 62. The Eclipse Monarch — ultimate 3D Total Solar Eclipse Boss Head!
        # Pure pitch-black eclipse void orb + blazing 3D golden-white solar corona + sovereign eyes
        orb(H, 'K', (0, f, t), (0.50, 0.46, 0.54), 10, 1)
        # Radiant 3D solar corona ring framing the black eclipse core
        for s in sides:
            cor_pts = [(s * 0.60 * sin(k * pi / 10), f - 0.10, t + 0.60 * cos(k * pi / 10)) for k in range(11)]
            pipe(H, 'G', cor_pts, [0.085] * 11, 6)
            pipe(H, 'W', [(p[0] * 0.94, p[1] - 0.06, t + (p[2] - t) * 0.94) for p in cor_pts], [0.042] * 11, 5)
            # Outer royal eclipse halo arch
            halo_pts = [(s * 0.92 * sin(k * pi / 8), f + 0.22, t + 0.92 * cos(k * pi / 8)) for k in range(9)]
            pipe(H, 'C', halo_pts, [0.065] * 9, 5)
        # 8 solar corona crown flares radiating around the eclipse
        for k in range(8):
            a = k * tau / 8
            blade(H, 'G' if k % 2 == 0 else 'C', (0.56 * sin(a), f - 0.08, t + 0.56 * cos(a)), (0.94 * sin(a), f - 0.04, t + 0.94 * cos(a)), 0.11, 0.05, 4)
        # Fierce slanted golden sovereign eyes emerging from the void
        visor_eyes(f - 0.50, t + 0.06, 0.24, 0.12, 'G', 0.085)
        blade(H, 'W', (0, f - 0.50, t + 0.22), (0, f - 0.48, t + 0.42), 0.06, 0.035, 4)

    shade_facets(groups, pal)


def detail(env,num):
    if not num:return
    # Rebuilt P0 base monsters and all 30 expansion monsters use bespoke 3D sculpts instead of generic overlays.
    if num == 5:
        rebuild_treant_guardian(env)
        return
    if num == 10:
        rebuild_pyramid_sentinel(env)
        return
    if num == 25:
        rebuild_xeno_behemoth(env)
        return
    if num >= 32:
        rebuild_expansion_monster(env, num - 31)
        return
    groups=env['groups']
    blade,pipe,disc,orb=[env[k] for k in ('blade','pipe','disc','orb')]
    kind,count,spread,angle,size,color=designs[num].split()
    count=int(count)
    pal=env['pal']
    pal['Enamel']=color
    pal['Rim']=''.join('%02X'%round(int(color[k:k+2],16)*.56+110) for k in (0,2,4))
    pal['Jewel']=pal['G']
    trees={}
    for j,(vs,fs) in groups.items():
        if not j.startswith('Light_'):
            trees[j]=BVHTree.FromPolygons(vs,[f[1:] for f in fs],all_triangles=True)
    def anchor(j,s,u,h):
        vs=seed[j]
        lo,hi=[V(tuple(map(f,zip(*vs)))) for f in (min,max)]
        d=hi-lo
        p=lo+V((d.x*(u if s>0 else 1-u),0,h*d.z))
        hit=trees[j].ray_cast(p-V((0,2,0)),V((0,1,0)))[0]
        return hit if hit is not None else trees[j].find_nearest(p)[0]
    seed={j:vs.copy() for j,(vs,_) in groups.items()}
    for s in (-1,1):
        arm=next((k+env['lr'](s) for k in ('Arm','PincerArm','Wing','Satellite0') if k+env['lr'](s) in trees),None)
        j=arm or 'Body'
        p=anchor(j,s,.54 if arm else .79,.78 if arm else .64)
        r=int(size)*.01
        if kind in ('flower','eye','gear'):r*=.93
        for k in range(count):
            t=math.radians(float(angle)+float(spread)*(k/(count if spread=='360' else max(1,count-1))-.5))
            v=V((s*sin(t),0,cos(t)))
            cross=V((s*cos(t),0,-sin(t)))
            length=r*(1 if spread=='360' else 1.27-.48*abs(2*k/max(1,count-1)-1))
            q=p+v*length+V((0,-.06,0))
            base=p+v*r*.12
            if kind in ('fork','horn','hook','rib','veil'):
                mid=p+v*length*.62+cross*length*.17
                end=q-cross*length*(.37 if kind=='hook' else .11)
                pipe(j,'Enamel',[base,mid,end],[r*.193,r*.115,.006],6)
                if kind=='fork':
                    blade(j,'Rim',mid,mid+cross*r*.39+v*.14,r*.066)
                elif kind=='veil':
                    blade(j,'Rim',mid,end-V((0,0,.16)),r*.116)
                else:
                    blade(j,'Rim',mid-V((0,.03,0)),end,r*.062)
            elif kind in ('cap','bell'):
                pipe(j,'Rim',[base,q],[.038,.021],5)
                orb(j,'Enamel',q,(r*.31,r*.27,r*.23),7,1)
                disc(j,'W',q.x,q.y-r*.24,q.z,.031,.016,5)
            elif kind in ('gear','vent','plate','fan'):
                w=r*(.109 if kind=='gear' else .19)
                tip=q-v*.035
                env['rings'](j,'Enamel',[(a,cross*s*b,V((0,b*.53,0))) for a,b in [(base,w*.43),(tip,w),(q,w*.77)]],6)
                pipe(j,'Rim',[tip-V((0,w*.46,0)),base],[w*.19,.009],4)
            else:
                w=r*(.245 if kind in ('flower','leaf','fur') else .145)
                blade(j,'Enamel',base,q,w,w*.52,6)
                blade(j,'Rim',base-V((0,w*.5,0)),q,w*.34,w*.18,4)
        for mat,dy,rad in [('B',0,.47),('Rim',.037,.38),('K',.067,.295),('Jewel',.093,.195)]:
            disc(j,mat,p.x,p.y-dy,p.z,r*rad,.031,8)
        if kind=='eye':disc(j,'K',p.x,p.y-.13,p.z,.029,.018,6)
        # Add relief on broad uninterrupted planes. Keep each inset on its own joint.
        if num in (3,28):
            for k in range(4):
                a=anchor('Head',s,.56+k*.105,.72+.095*sin(k*2))
                rad=(.086,.135,.075,.115)[k]
                disc('Head','B',*a,rad,.029,7)
                disc('Head','Rim',a.x,a.y-.025,a.z,rad*.76,.03,7)
        if num in (10,14):
            for k in range(3):
                a=anchor('Body',s,.61+k*.065,.72-k*.17)
                tip=a+V((s*.13,-.05,-.16))
                blade('Body','B',a,tip,.103,.053)
                blade('Body','Jewel',a-V((0,.04,0)),tip,.049,.031)
            a=anchor('Head',s,.6,.36)
            pipe('Head','B',[a,a+V((s*.14,-.043,.064))],[.075,.038],5)
            disc('Head','Jewel',a.x,a.y-.07,a.z,.047,.02,6)
        if num in (15,16,21,35,41,46,57):
            for k in range(3):
                a=anchor('Body',s,.62,.68-k*.112)
                end=a+V((s*(.32-k*.046),-.078,.097))
                blade('Body','B',a,end,.094,.056)
                blade('Body','Rim',a-V((0,.05,0)),end,.041,.027)
        if num in (1,51):
            for k in range(5):
                a=anchor('Body',s,.61+.04*k,.71-.065*k)
                end=a+V((s*.18,-.095,.21-.082*k))
                blade('Body','Enamel',a,end,.079,.044)
                blade('Body','Rim',a-V((0,.043,0)),end,.023,.016)
        # Second pass after Play review: paws, spine lines, sting and facial relief.
        if num==6:
            foot='Leg_F'+env['lr'](s)
            for k in (-1,0,1):
                x=.559*s+.168*k
                blade(foot,'B',(x,-1.65,.32),(x,-1.99,.13),.091,.084)
                blade(foot,'Rim',(x,-1.81,.26),(x,-2.06,.086),.056,.055)
            for k in range(3):
                blade('Head','B',(.39*s,-1.34,1.94+.119*k),(.61*s,-1.04,2.05+.11*k),.049,.04)
        if num==7:
            for k in range(3):
                a=V((s*(1.07+.12*k),-.246,1.52))
                pipe(j,'B',[a,a+V((.035*s,-.061,.265)),a+V((.062*s,.01,.605))],[.028,.038,.021],5)
                for n in (0,1):
                    b=a+V((.024*s,-.038,.127+n*.266))
                    blade(j,'Rim',b,b+V((.048*s,-.16,.089)),.041,.038)
        if num==8:
            for k in range(3):
                a=V((s*(1.04+.14*k),-1.44,.98))
                blade(j,'Enamel',a,a+V((s*.062,-.49,-.084)),.068,.083)
            for k in range(2):
                a=anchor('Tail2',s,.69,.53+k*.15)
                blade('Tail2','B',a,a+V((s*.12,-.09,.17)),.061,.055)
        if num in (9,10,14):
            for k in range(4):
                a=anchor('Body',s,.58+.058*k,.57-.083*k)
                end=a+V((s*.16,-.05,-.23))
                blade('Body','B',a,end,.067,.052)
                blade('Body','Jewel',a-V((0,.048,0)),end,.027,.025)
            if num==9 and s==1:
                disc('Body','B',0,-.565,1.66,.211,.099,8)
                disc('Body','Jewel',0,-.672,1.66,.125,.051,6)
        if num in (56,57,59,60,61):
            # Keep the visor dimensional rather than projecting the face atlas over it.
            a=V((.051*s,-.65,3.45))
            b=V((.355*s,-.594,3.56))
            blade('Head','B',a,b,.118,.081)
            blade('Head','Jewel',a-V((0,.073,0)),b-V((0,.078,0)),.053,.029)
            for k in range(3):
                a=anchor('Body',s,.61,.56-.095*k)
                blade('Body','Enamel',a,a+V((s*.21,-.094,.11)),.058,.053)
        # Short overlapping cheek/neck scales and ventral lamellae.
        for part,u,h,sign in [('Head',.77,.41,1),('Body',.69,.45,-1)]:
            a=anchor(part,s,u,h)
            for n in range(3):
                start=a+V((0,-.022*n,.018*n))
                end=start+V((s*r*(.32+.17*n),-.062,r*(sign*.27-.34*n)))
                blade(part,'B' if n==0 else 'Enamel',start,end,r*.155,.048)
                blade(part,'Rim',start-V((0,.038,0)),end,r*.047,.018,4)
        if 'Leg'+env['lr'](s) in trees:
            leg='Leg'+env['lr'](s)
            a=anchor(leg,s,.58,.51)
            for n in range(2):
                blade(leg,'Enamel' if n else 'B',a,a+V((s*.096,-.073,-.21+n*.085)),.112,.043)

import numpy as np, bmesh
stats={}
def decode(t):
    raw=t.split('sections=')[1].strip()[:-1] if 'sections=' in t else t.split('return ')[1]
    return json.loads(raw.replace('{','[').replace('}',']'))
def bounds(rows):
    pts=np.array([v for row in rows for v in row[1]]).reshape(-1,3)
    return pts.min(0),pts.max(0)
def export(env):
    sid,name=env['sid'],env['name']
    num=env['i']-1+32*int(env['expansion'])
    old=(backup/(sid+'.luau')).read_text()
    original=decode(old)
    detail(env,num)
    groups=env['groups']
    pal=env['pal']
    total=sum(len(fs) for vs,fs in groups.values())
    assert total<=8000,(sid,total)
    col=bpy.data.collections.new(f'{num+1:02} {name}')
    bpy.context.scene.collection.children.link(col)
    mats={k:env['material'](k) for k in pal}
    rows=[]
    for j,(vs,fs) in groups.items():
        keys=list(dict.fromkeys(f[0] for f in fs))
        me=bpy.data.meshes.new(j)
        me.from_pydata(vs,[],[f[1:] for f in fs])
        assert not me.validate(),(name,j)
        for k in keys:me.materials.append(mats[k])
        for face,f in zip(me.polygons,fs):face.material_index=keys.index(f[0])
        me.update()
        obj=bpy.data.objects.new(j,me)
        col.objects.link(obj)
        obj['RigName']=j
        obj.location=(num%6*7,0,-(num//6)*7)
        if num==0:continue
        mod=obj.modifiers.new('Runtime','DECIMATE')
        rebuilt=num in (5,10,25) or num>=32
        mod.ratio=(.82 if rebuilt else .64) if j.startswith(('Light_','Head')) else (.42 if rebuilt else .43)
        mod.use_collapse_triangulate=True
        bm=bmesh.new()
        bm.from_mesh(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).data)
        obj.modifiers.remove(mod)
        bm.verts.index_update()
        verts=[x for v in bm.verts for x in (v.co.x,v.co.z,v.co.y)]
        faces=[]
        for f in bm.faces:
            a,b,c=[v.index+1 for v in f.verts]
            faces.extend([int(pal[keys[f.material_index]],16),a,c,b])
        bm.free()
        assert faces,(name,j)
        rows.append([j,verts,faces])
    # Ground the original sculpts at studio scale before exporting.
    pts=np.array([tuple(v) for vs,fs in groups.values() for v in vs])
    low=pts[:,2].min()
    scale=min(3.38/np.ptp(pts[:,2]),4.35/np.ptp(pts[:,0]))/3.57
    bpy.ops.object.select_all(action="DESELECT")
    for obj in col.objects:
        for v in obj.data.vertices:
            v.co=(v.co-V((0,0,low)))*scale
        obj.location=(0,0,0)
        obj.select_set(True)
    dest=out/"FBX"
    dest.mkdir(exist_ok=True)
    bpy.ops.export_scene.fbx(filepath=str(dest/(sid+".fbx")),use_selection=True,axis_forward="-Z",axis_up="Y",bake_anim=False,use_custom_props=True)
    for obj in col.objects:obj.location=(num%6*1.6,0,-(num//6)*1.6)
    if not num:return
    lo,hi=bounds(original)
    a,b=bounds(rows)
    for row in rows:
        pts=np.array(row[1]).reshape(-1,3)
        row[1]=np.rint(lo+(pts-a)/(b-a)*(hi-lo)).astype(int).flatten().tolist()
    # Expansion monsters now use crisp 3D sculpted masks/faces with per-triangle colors (no blurry 48px 2D face decal).
    assert {r[0] for r in original}=={r[0] for r in rows},(name,set(r[0] for r in rows)-set(r[0] for r in original))
    assert all(np.all(x==y) for x,y in zip(bounds(original),bounds(rows)))
    for row in rows:
        pts=np.array(row[1]).reshape(-1,3)
        f=np.array(row[2]).reshape(-1,4)
        assert f[:,1:].min()>=1 and f[:,1:].max()<=len(pts)
        x,y,z=pts[f[:,1:]-1].transpose(1,0,2)
        row[2]=f[np.any(np.cross(y-x,z-x),axis=1)].flatten().tolist()
        assert row[2]
    text=json.dumps(rows,separators=(',',':')).replace('[','{').replace(']','}')
    text='--!strict\n-- VIS40-MON | '+name+'\n-- stylua: ignore\nreturn '+text+'\n'
    assert decode(text)==rows
    (stage/(sid+'.luau')).write_text(text)
    stats[sid]=dict(name=name,source=total,before=sum(len(r[2])//4 for r in original),runtime=sum(len(r[2])//4 for r in rows))
    print(num,name,stats[sid]['runtime'],flush=True)
env=dict(__file__=str(gen),export=export)
exec(setup,env)
for more in (False,True):
    env['expansion']=more
    if more:exec((here/'expansion_monsters.py').read_text(),env)
    exec('for sid,number,a,b,c,g,name in specs:'+body+'    export(globals())\n',env)
assert len(stats)==61
(out/'counts.json').write_text(json.dumps(stats,indent=2))
bpy.context.preferences.filepaths.save_version=0
try:
    bpy.ops.wm.save_as_mainfile(filepath=str(out/'Bestiary.blend'),compress=True)
except RuntimeError:
    tmp_blend=out/'Bestiary.blend@'
    if tmp_blend.exists():
        shutil.copy2(tmp_blend,out/'Bestiary_Rebuilt.blend')
if 'apply' in sys.argv:
    for key in stats:
        path=source/(key+'.luau')
        assert path.read_bytes()==(backup/path.name).read_bytes() or 'VIS40-MON' in path.read_text()
    for key in stats:shutil.copy2(stage/(key+'.luau'),source)
if 'skip_render' in sys.argv:sys.exit(0)
render=(here/'render_monsters.py').read_text().split("if 'sheet' not")[0]
exec(render.replace('ortho_scale=dx*cols','ortho_scale=dx*max(rows,cols)'))
if not bpy.data.filepath:
    folder=out
for light in [o for o in scene.objects if o.type=="LIGHT"]:
    light.data.type="SUN"
    light.data.energy=2.4 if light.location.x<0 else 1.2
scene.cycles.max_bounces=1
render(list(range(1,63)),6,11,1536,2816,"Gallery")
if 'rebuilt_sheets' in __import__('sys').argv:
    render([1,6,11,26,38,44,50,55,62],3,3,1536,1536,"Rebuilt_Benchmark")
    render([6,11,26,33,34,35,36,37,38,39,40,41,42,43,44],5,3,1800,1140,"Rebuilt_33_A")
    render(list(range(45,63)),6,3,1920,1040,"Rebuilt_33_B")






