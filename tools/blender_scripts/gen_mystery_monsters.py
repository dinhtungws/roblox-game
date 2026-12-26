"""Blender 5.3.1 headless generator for 30 original Mystery monsters (#71 ANTI-1222-MYS).

Usage:
    blender -b -P tools/blender_scripts/gen_mystery_monsters.py

Outputs:
    - assets/models/Mystery/FBX/<id>.fbx (30 articulated low-poly FBX files)
    - assets/models/Mystery/MysteryCollection.blend
    - assets/models/Mystery/counts.json (per-species tri counts, <= 8000)
    - assets/models/Mystery/MysteryGallery.png (6x5 rendered showcase sheet)
    - src/replicated/Shared/Voxels/MonsterGeometry/Mystery/<id>.luau (30 runtime mesh modules)
    - src/replicated/Shared/Voxels/MysteryBlueprints.luau (30 unique fallback blueprints)
"""

import json
import math
from math import cos, pi, sin, tau
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector as V

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "assets" / "models" / "Mystery"
FBX_DIR = OUT_DIR / "FBX"
GEOM_DIR = ROOT / "src" / "replicated" / "Shared" / "Voxels" / "MonsterGeometry" / "Mystery"
BP_PATH = ROOT / "src" / "replicated" / "Shared" / "Voxels" / "MysteryBlueprints.luau"

for d in (OUT_DIR, FBX_DIR, GEOM_DIR):
    d.mkdir(parents=True, exist_ok=True)


class MeshBuilder:
    """Builds named rig sections (Body, Head, Arm_L/R, Leg_L/R, Wing_L/R, Tail1/2/Tip, Light_*)."""

    def __init__(self, pal: dict[str, str]):
        self.pal = dict(pal)
        self.blocks = {}
        self.groups: dict[str, tuple[list[V], list[tuple[str, int, int, int]]]] = {}

    def _group(self, name: str):
        if name not in self.groups:
            self.groups[name] = ([], [])
        return self.groups[name]

    def _add_tris(self, section: str, color_key: str, verts: list[V], tris: list[tuple[int, int, int]]):
        # Route glowing emissive faces ('G') onto Light_<parent> so BlenderMonsters sets Material.Neon!
        target = section
        if color_key == "G" and not section.startswith("Light_"):
            target = f"Light_{section}"
        self.blocks.setdefault(section, []).append((color_key, verts))
        vs, fs = self._group(target)
        base = len(vs)
        vs.extend(verts)
        for a, b, c in tris:
            fs.append((color_key, base + a, base + b, base + c))

    def box(self, sec: str, col: str, pos, size, rot=(0.0, 0.0, 0.0)):
        sx, sy, sz = size
        hx, hy, hz = sx * 0.5, sy * 0.5, sz * 0.5
        raw = [
            V((-hx, -hy, -hz)), V((hx, -hy, -hz)), V((hx, hy, -hz)), V((-hx, hy, -hz)),
            V((-hx, -hy, hz)), V((hx, -hy, hz)), V((hx, hy, hz)), V((-hx, hy, hz)),
        ]
        m = Matrix.Translation(V(pos)) @ Euler(rot, "XYZ").to_matrix().to_4x4()
        verts = [m @ p for p in raw]
        quads = [
            (0, 3, 2, 1), (4, 5, 6, 7),
            (0, 1, 5, 4), (2, 3, 7, 6),
            (1, 2, 6, 5), (3, 0, 4, 7),
        ]
        tris = []
        for a, b, c, d in quads:
            tris.append((a, b, c))
            tris.append((a, c, d))
        self._add_tris(sec, col, verts, tris)

    def orb(self, sec: str, col: str, pos, radii, segs=8, rings=6, rot=(0.0, 0.0, 0.0)):
        rx, ry, rz = radii
        m = Matrix.Translation(V(pos)) @ Euler(rot, "XYZ").to_matrix().to_4x4()
        verts = [m @ V((0.0, 0.0, rz))]
        for r in range(1, rings):
            phi = pi * r / rings
            sp, cp = sin(phi), cos(phi)
            for s in range(segs):
                th = tau * s / segs
                # Broad planes and cut corners, matching the World bestiary.
                def plane(v):
                    return (1 if v >= 0 else -1) * abs(v) ** 0.76
                verts.append(m @ V((rx * plane(sp * cos(th)), ry * plane(sp * sin(th)), rz * plane(cp))))
        verts.append(m @ V((0.0, 0.0, -rz)))
        bot = len(verts) - 1
        tris = []
        for s in range(segs):
            s2 = (s + 1) % segs
            tris.append((0, 1 + s, 1 + s2))
        for r in range(rings - 2):
            row0 = 1 + r * segs
            row1 = row0 + segs
            for s in range(segs):
                s2 = (s + 1) % segs
                tris.append((row0 + s, row1 + s, row1 + s2))
                tris.append((row0 + s, row1 + s2, row0 + s2))
        last_row = 1 + (rings - 2) * segs
        for s in range(segs):
            s2 = (s + 1) % segs
            tris.append((last_row + s, bot, last_row + s2))
        self._add_tris(sec, col, verts, tris)

    def pipe(self, sec: str, col: str, points: list[tuple], radii: list[float], segs=7):
        assert len(points) == len(radii) and len(points) >= 2
        pts = [V(p) for p in points]
        ring_verts = []
        prev_u = None
        for idx, p in enumerate(pts):
            if idx == 0:
                tang = (pts[1] - pts[0])
            elif idx == len(pts) - 1:
                tang = (pts[-1] - pts[-2])
            else:
                tang = (pts[idx + 1] - pts[idx - 1])
            if tang.length < 1e-6:
                tang = V((0, 0, 1))
            tang = tang.normalized()
            ref = V((0, 1, 0)) if abs(tang.y) < 0.9 else V((1, 0, 0))
            u = tang.cross(ref).normalized()
            if prev_u is not None and u.dot(prev_u) < 0:
                u = -u
            prev_u = u
            w = tang.cross(u).normalized()
            rad = max(0.008, radii[idx])
            ring = [p + (u * cos(tau * s / segs) + w * sin(tau * s / segs)) * rad for s in range(segs)]
            ring_verts.append(ring)

        verts = [p for ring in ring_verts for p in ring]
        c_start = len(verts)
        verts.append(pts[0])
        c_end = len(verts)
        verts.append(pts[-1])

        tris = []
        for s in range(segs):
            s2 = (s + 1) % segs
            tris.append((c_start, s2, s))
        for r in range(len(pts) - 1):
            a0 = r * segs
            b0 = (r + 1) * segs
            for s in range(segs):
                s2 = (s + 1) % segs
                tris.append((a0 + s, a0 + s2, b0 + s2))
                tris.append((a0 + s, b0 + s2, b0 + s))
        last = (len(pts) - 1) * segs
        for s in range(segs):
            s2 = (s + 1) % segs
            tris.append((c_end, last + s, last + s2))
        self._add_tris(sec, col, verts, tris)

    def blade(self, sec: str, col: str, p0, p1, width=0.22, thick=0.07):
        a, b = V(p0), V(p1)
        d = b - a
        if d.length < 1e-5:
            return
        t = d.normalized()
        ref = V((0, 1, 0)) if abs(t.y) < 0.85 else V((1, 0, 0))
        u = t.cross(ref).normalized() * width
        w = t.cross(u).normalized() * thick
        mid = a.lerp(b, 0.34)
        verts = [a, mid + u, mid + w, mid - u, mid - w, b]
        tris = [
            (0, 1, 2), (0, 2, 3), (0, 3, 4), (0, 4, 1),
            (5, 2, 1), (5, 3, 2), (5, 4, 3), (5, 1, 4),
        ]
        self._add_tris(sec, col, verts, [(i,k,j) for i,j,k in tris])

    def ring(self, sec: str, col: str, center, radius, tube=0.08, segs=14, axis="Y", rot=(0.0, 0.0, 0.0)):
        c = V(center)
        m = Matrix.Translation(c) @ Euler(rot, "XYZ").to_matrix().to_4x4()
        pts = []
        for i in range(segs + 1):
            ang = tau * i / segs
            if axis == "Y":
                pt = V((radius * cos(ang), 0.0, radius * sin(ang)))
            elif axis == "Z":
                pt = V((radius * cos(ang), radius * sin(ang), 0.0))
            else:
                pt = V((0.0, radius * cos(ang), radius * sin(ang)))
            pts.append(tuple(m @ pt))
        self.pipe(sec, col, pts, [tube] * len(pts), segs=5)

    def prism(self, sec: str, col: str, pos, r_bot, r_top, height, sides=6, rot=(0.0, 0.0, 0.0)):
        m = Matrix.Translation(V(pos)) @ Euler(rot, "XYZ").to_matrix().to_4x4()
        hz = height * 0.5
        verts = []
        for s in range(sides):
            ang = tau * s / sides
            verts.append(m @ V((r_bot * cos(ang), r_bot * sin(ang), -hz)))
        for s in range(sides):
            ang = tau * s / sides
            verts.append(m @ V((r_top * cos(ang), r_top * sin(ang), hz)))
        cb = len(verts)
        verts.append(m @ V((0.0, 0.0, -hz)))
        ct = len(verts)
        verts.append(m @ V((0.0, 0.0, hz)))
        tris = []
        for s in range(sides):
            s2 = (s + 1) % sides
            tris.append((cb, s2, s))
            tris.append((ct, sides + s, sides + s2))
            tris.append((s, s2, sides + s2))
            tris.append((s, sides + s2, sides + s))
        self._add_tris(sec, col, verts, tris)

    def shade_facets(self):
        base_keys = [k for k in list(self.pal.keys()) if k not in ("G", "K", "W")]
        for key in base_keys:
            raw = bytes.fromhex(self.pal[key])
            self.pal[key + "o"] = "".join(f"{min(255, round(ch * 1.13)):02X}" for ch in raw)
            self.pal[key + "u"] = "".join(f"{round(ch * 0.82):02X}" for ch in raw)
        for sec, (vs, fs) in self.groups.items():
            if sec.startswith("Light_"):
                continue
            for idx, (c, a, b, d) in enumerate(fs):
                if c in base_keys and (c + "o") in self.pal:
                    n = (vs[b] - vs[a]).cross(vs[d] - vs[a])
                    if n.length > 1e-6:
                        nz = n.normalized().z
                        if nz > 0.42:
                            fs[idx] = (c + "o", a, b, d)
                        elif nz < -0.32:
                            fs[idx] = (c + "u", a, b, d)


def add_eyes(mb: MeshBuilder, y_face: float, z_eye: float, dx=0.22, size=0.09, tilt=0.18, sec="Head"):
    for s in (-1, 1):
        def p(x, y, z):
            return (s*x*dx, y_face+y*dx, z_eye+z*dx)
        rise = 0.32 + tilt
        mb.orb(sec, "K", p(.92, -.16, .05), (dx*.91, dx*.56, size*1.41), 7, 4, (0,-s*rise*.5,0))
        mb.blade(sec, "G", p(.16,-.69,-.16), p(1.76,-.60,rise), size*.93, size*.52)
        mb.blade(sec, "B", p(.02,-.49,.21), p(2.29,.32,1.12), size*1.39, size)
        mb.blade(sec, "C", p(1.1,-.51,-.32), p(2.08,.28,-.62), size*.63, size*.46)


def finish_world(mb, arch):
    # Keep joints in their original frames. Build claws around each foot's
    # actual sole, including species with asymmetric or staggered stances.
    for part, (vs, _) in list(mb.groups.items()):
        if not part.startswith("Leg"):
            continue
        floor = min(v.z for v in vs)
        sole = [v for v in vs if v.z < floor + .24]
        x = sum(v.x for v in sole) / len(sole)
        y = min(v.y for v in sole)
        r = max(.11, min(.30, (max(v.x for v in vs)-min(v.x for v in vs))*.39))
        mb.orb(part, "B", (x,y+.4*r,floor+.69*r), (1.26*r,1.32*r,.69*r), 7,4)
        for toe in (-1,0,1):
            mb.blade(part, "W", (x+toe*.58*r,y,floor+.75*r),
                     (x+toe*.94*r,y-(1.74-abs(toe)*.34)*r,floor), .35*r,.29*r)
    # Cut-stone carapace with paired lateral ridges and inset light.
    vs = mb.groups["Body"][0]
    lo, hi = min(v.z for v in vs), max(v.z for v in vs)
    z = lo + (hi-lo)*.69
    band = [v for v in vs if abs(v.z-z)<(hi-lo)*.22]
    if not band:
        return
    r = min(.53, (hi-lo)*.23, max(abs(v.x) for v in band)*.49)
    if r < .13:
        return
    y = min(v.y for v in band)
    for s in (-1,1):
        for j in range(3):
            a = (s*.1*r,y-.17*r,z-j*.48*r)
            b = (s*(1.86-j*.28)*r,y+.76*r,z+(.81-j*.59)*r)
            mb.blade("Body", "B" if j != 1 else "C", a,b,r*.41,r*.39)
    mb.orb("Body","K",(0,y,z),(r*.53,r*.42,r*.67),6,4)
    mb.orb("Body","G",(0,y-.37*r,z),(r*.29,r*.17,r*.43),5,2)


# =============================================================================
# 30 COMPLETELY ORIGINAL MYSTERY MONSTER SCULPTORS
# (Blender coords: +X right, -Y front, +Z up)
# =============================================================================

# Sheet 01–06: front is -Y, feet on Z=0. Explicitly model all jewelry.
def sun(m,part,x,y,z,r,n):
    m.ring(part,"C",(x,y,z),r,r*.092,20)
    for j in range(n):
        a=tau*j/n
        m.blade(part,"C",(x+sin(a)*r*.84,y,z+cos(a)*r*.84),
                 (x+sin(a)*r*1.39,y,z+cos(a)*r*1.39),r*.15,r*.065)


def s01_astral_seraph(m):
    o,p,d=m.orb,m.pipe,m.blade
    p("Body","A",[(0,0,1.9),(0,0,2.48),(0,0,2.96),(0,0,3.38)], [.47,.33,.61,.41],8)
    m.prism("Body","A",(0,.09,1.52),.84,.36,1.76,10)
    m.prism("Body","C",(0,.09,.66),.86,.81,.09,10)
    for z,r in [(2.35,.45),(3.32,.4)]:
        m.prism("Body","C",(0,0,z),r,r+.03,.12,8)
    o("Body","B",(0,-.19,3.07),(.60,.43,.37),8,5)
    for z,y,r in [(3.04,-.64,.18),(2.34,-.5,.14)]:
        o("Body","C",(0,y,z),(r,.075,r*1.43),4,2)
        o("Body","G",(0,y-.06,z),(r*.69,.06,r),4,2)
    o("Head","K",(0,-.06,3.82),(.34,.35,.48),8,5)
    sun(m,"Head",0,.34,4.16,.44,8)
    m.ring("Head","G",(0,.28,4.16),.395,.019,16)
    d("Head","C",(0,-.41,3.88),(0,-.22,4.58),.145,.095)
    d("Head","B",(0,-.47,3.96),(0,-.31,4.5),.091,.055)
    for s in (-1,1):
        wing="Wing_L" if s<0 else "Wing_R"
        arm="Arm_L" if s<0 else "Arm_R"
        d("Head","C",(0,-.44,3.88),(.43*s,-.2,4.14),.092,.07)
        d("Head","G",(.05*s,-.428,3.77),(.28*s,-.34,3.89),.04,.03)
        p("Head","B",[(.27*s,-.19,3.99),(.29*s,-.22,3.73),(.13*s,-.24,3.42)],[.09,.074,.035],5)
        p("Body","B",[(.33*s,0,1.5),(.35*s,-.02,.28),(.43*s,-.39,.12)],[.22,.14,.124],6)
        d("Body","C",(.19*s,-.33,2.35),(.68*s,-.57,.52),.22,.12)
        d("Body","B",(.21*s,-.37,2.33),(.65*s,-.61,.67),.18,.12)
        for j in range(6):
            d(wing,"W",(.33*s,.36,3.02),((1.57-.095*j)*s,.43,4.48-.25*j),.208,.093)
            if j<4:
                d(wing,"W",(.36*s,.35,2.68),((1.47-.13*j)*s,.44,2.11-.07*j),.16,.072)
        p(wing,"C",[(.37*s,.19,3),(.91*s,.2,3.63),(1.05*s,.21,4.03)], [.13,.08,.018],6)
        hand=(1.11*s,-.52,2.61) if s<0 else (.83,-.24,1.96)
        p(arm,"B",[(.58*s,0,3.14),(.79*s,-.04,2.57),hand],[.224,.145,.12],7)
        o(arm,"K",hand,(.14,.135,.17),6,4)
        for z,r in [(3.01,.31),(3.16,.35)]:
            m.prism(arm,"C",(.61*s,0,z),r,r*.5,.16,7)
            m.prism(arm,"B",(.61*s,0,z+.05),r*.95,r*.45,.16,7)
        d(arm,"C",(.5*s,-.22,3.08),(.95*s,-.16,3.7),.14,.08)
        o(arm,"G",(.53*s,-.32,3.23),(.09,.05,.13),4,2)
    m.prism("Arm_L","C",(-1.11,-.52,1.96),.045,.057,3.92,7)
    sun(m,"Arm_L",-1.11,-.52,4.24,.34,6)
    o("Arm_L","G",(-1.11,-.52,4.24),(.13,.13,.13),7,4)


def s02_chronos_owl(m):
    o,p,d=m.orb,m.pipe,m.blade
    o("Body","A",(0,0,1.69),(.97,.77,1.15),10,7)
    o("Head","A",(0,-.09,3.12),(.87,.79,.75),10,6)
    m.ring("Head","G",(0,0,4.23),.59,.037,18,"Z")
    m.ring("Head","G",(0,0,4.23),.49,.017,16,"Z")
    o("Head","C",(0,-.92,2.97),(.155,.23,.27),5,3)
    o("Body","K",(0,-.75,1.73),(.56,.1,.56),16,6)
    m.ring("Body","C",(0,-.85,1.73),.55,.067,18)
    for j in range(12):
        a=tau*j/12
        d("Body","G",(.35*sin(a),-.86,1.73+.35*cos(a)),(.47*sin(a),-.86,1.73+.47*cos(a)),.024,.021)
    for s in (-1,1):
        w="Wing_L" if s<0 else "Wing_R"
        l="Leg_L" if s<0 else "Leg_R"
        d("Body","G",(0,-.88,1.73),(s*.25,-.88,1.92+.08*s),.036,.021)
        o("Head","W",(s*.355,-.59,3.06),(.395,.208,.38),8,5)
        o("Head","K",(s*.355,-.75,3.14),(.27,.126,.26),8,4)
        o("Head","G",(s*.355,-.832,3.14),(.165,.083,.16),7,4)
        m.ring("Head","C",(s*.355,-.84,3.14),.285,.043,12)
        d("Head","B",(s*.045,-.91,3.25),(s*.91,-.36,3.99),.16,.09)
        o(w,"B",(s*.95,.04,1.83),(.33,.65,.8),7,5)
        for j in range(4):
            d(w,"A" if j%2 else "B",(s*.97,-.27,2.22),(s*(1.46-.1*j),.43*j-.19,.54+j*.06),.21,.13)
            d("Tail1","A",(s*.12,.41,1.35),(s*.15*j,1.21,.31+j*.07),.17,.09)
        o(w,"C",(s*1.07,-.45,2.21),(.28,.105,.28),9,4)
        o(w,"B",(s*1.07,-.56,2.21),(.135,.05,.135),8,4)
        for j in range(8):
            a=tau*j/8
            m.box(w,"C",(s*1.07+.273*sin(a),-.45,2.21+.273*cos(a)),(.095,.1,.12),(0,a,0))
        p(l,"C",[(s*.41,0,.83),(s*.42,0,.19),(s*.42,-.25,.115)],[.14,.087,.13],6)
        for j in (-1,0,1):
            d(l,"C",(s*.42,-.07,.14),(s*.42+j*.22,-.54,.05),.092,.075)
            d(l,"K",(s*.42+j*.16,-.41,.1),(s*.42+j*.25,-.64,.01),.054,.045)

def s03_nebula_jelly(m):
    o,p,d=m.orb,m.pipe,m.blade
    o("Head","K",(0,0,3.18),(.94,.9,.63),10,6)
    o("Head","A",(0,0,3.53),(1.05,1.02,.88),9,6)
    m.prism("Head","C",(0,0,3.34),1.107,1.089,.29,12)
    for j in range(4):
        a=tau*j/4
        for key,r,y in [("B",.23,1.11),("G",.15,1.18)]:
            o("Head",key,(y*sin(a),-y*cos(a),3.35),(r,.09,1.34*r),4,2,(0,0,a))
    o("Body","G",(0,0,1.89),(.29,.26,.29),6,3)
    for j in range(8):
        a=tau*j/8
        d("Body","G",(0,0,1.89),(.44*sin(a),0,1.89+.44*cos(a)),.14,.082)
    m.ring("Body","C",(0,0,1.89),.54,.044,16,"Z",(.16,-.34,0))
    for s in (-1,1):
        d("Head","G",(.105*s,-.921,2.97),(.56*s,-.841,3.16),.088,.045)
        for j in range(3):
            limb=(("Arm_L","Leg_L","Tail1") if s<0 else ("Arm_R","Leg_R","Tail1"))[j]
            y=(-.02,-.48,.36)[j]
            x=(1.19,.71,.24)[j]*s
            z=(1.55,1.04,.49)[j]
            p(limb,"C" if j==0 else "B",[((.72-j*.22)*s,y,2.93),(.77*x,y,2.31),(x*1.07,y-.08,(z+2.31)/2),(x,y,z)],[.114,.074,.085,.071],6)
            d(limb,("C","A","G")[j],(x,y,z+.08),(.92*x,y-.12,z-.48),.154,.125)


def beast(m,fox):
    o,p,d=m.orb,m.pipe,m.blade
    p("Body","A",[(0,1.33,1.35),(0,.76,1.38),(0,0,1.36),(0,-.77,1.42),(0,-.99,1.82),(0,-1.13,2.22)],[.26,.55,.43,.6,.49,.38],8)
    o("Body","W",(0,-.84,1.46),(.43,.52,.53),7,4)
    o("Head","A",(0,-1.25,2.36),(.607,.60,.54),8,5)
    for s in (-1,1):
        for front in (True,False):
            limb=("Arm" if front else "Leg")+("_L" if s<0 else "_R")
            x=.395*s
            y=-.8 if front else .93
            knee=y if front else y-.31
            ankle=y+.05 if front else y+.28
            o(limb,"A" if front or fox else "B",(x,y,1.27),(.26,.39,.5),7,4)
            p(limb,"A" if fox else "B",[(x,y,1.32),(x,knee,.91),(x,ankle,.54),(x,y,.15)],[.254,.195,.131,.1],6)
            o(limb,"B" if fox else "K",(x,y-.09,.124),(.184,.243,.123),7,4)
            for j in (-1,0,1):
                d(limb,"K" if fox else "W",(x+.082*j,y-.18,.145),(x+.117*j,y-.419,.021),.052,.053)
        for key,r,dy in [("K",.096,0),("G",.06,-.04),("C",.031,-.063)]:
            d("Head",key,(s*.11,-1.87+dy,2.33),(s*.44,-1.734+dy,2.49),r,.049)
        d("Head","W" if fox else "A",(0,-1.81,2.149),(s*.715,-1.46,2.282),.16,.16)
        for j in range(3):
            d("Body","W" if fox else "A",(s*.117*j,-1.14,2.14),(s*.207*j,-1.39,1.06+j*.21),.22,.16)


def s04_solaris_griffin(m):
    beast(m,False)
    p,d=m.pipe,m.blade
    p("Head","C",[(0,-1.67,2.34),(0,-2.023,2.25),(0,-2.145,2.04)],[.17,.141,.018],6)
    for s in (-1,1):
        d("Head","B",(.105*s,-1.87,2.48),(.683*s,-1.046,3.04),.12,.123)
        for j in range(5):
            a=.105+j*.406
            d("Body","G",(.51*s*sin(a),-1.16,1.97-.49*cos(a)),(s*sin(a),-1.52,1.97-cos(a)),.116,.07)
        w="Wing_L" if s<0 else "Wing_R"
        p(w,"A",[(.31*s,-.19,1.8),(.92*s,.14,2.19),(1.12*s,.62,2.99),(1.53*s,1.09,2.59)],[.24,.19,.132,.031],6)
        for j in range(8):
            x=s*(1.14-.056*j)
            z=2.93-.108*j
            d(w,"C",(x,.45,z),(s*(2.02-.15*j),2.22-.18*j,z-.51-j*.131),.235,.124)
            d(w,"B",(x,.33,z),(s*(1.774-.12*j),1.37-.15*j,z-.41-j*.081),.164,.1)
    p("Tail1","B",[(0,1.11,1.53),(.2,1.72,1.09),(.46,2.14,.86),(.64,2.41,1.04),(.67,2.51,1.5)],[.117,.09,.07,.06,.062],6)
    m.orb("Tail1","G",(.67,2.51,1.51),(.174,.186,.193),7,4)
    d("Tail1","C",(.66,2.46,1.46),(.57,2.62,1.91),.128,.114)


def s05_comet_fox(m):
    beast(m,True)
    m.pipe("Head","W",[(0,-1.62,2.21),(0,-1.93,2.136),(0,-2.142,2.16)],[.26,.17,.082],7)
    m.orb("Head","K",(0,-2.145,2.184),(.109,.074,.069),6,3)
    for s in (-1,1):
        for key,y,r,h in [("B",-1.205,.235,3.391),("G",-1.398,.142,3.247),("W",-1.465,.09,3.004)]:
            m.blade("Head",key,(s*.29,y,2.557),(s*.575,y+.08,h),r,r*.677)
    for s,limb in [(-1,"Tail1"),(1,"Tail2"),(0,"TailTip")]:
        z=3.057 if s else 3.714
        m.pipe(limb,"C" if s else "G",[(0,1.12,1.46),(.61*s,1.681,1.864),(.97*s,1.97,z*.755),(.953*s,1.974,z*.905),(1.19*s,1.97,z)],[.137,.214,.32,.26,.16],7)
        m.pipe(limb,"W",[(.974*s,1.979,z*.939),(1.19*s,1.97,z),(1.413*s+.164,2.184,z+.496)],[.222,.182,.012],7)
        m.blade(limb,"C" if s else "G",(.91*s,1.84,z*.748),(1.413*s-.11,1.88,z+.217),.18,.097)


def s06_eclipse_sphinx(m):
    o,p,d=m.orb,m.pipe,m.blade
    p("Body","A",[(0,0,1.94),(0,0,2.41),(0,0,3.15),(0,0,3.37),(0,0,3.79)],[.401,.36,.594,.597,.215],8)
    m.prism("Body","C",(0,0,3.337),.503,.747,.316,10)
    m.prism("Body","C",(0,0,2.102),.421,.455,.146,8)
    p("Tail1","A",[(0,.21,2.083),(0,.69,1.884),(0,.931,1.14),(0,1.288,.771),(0,1.594,.632)],[.112,.09,.072,.07,.008],6)
    o("Head","K",(0,.53,4.156),(.822,.089,.822),20,8)
    sun(m,"Head",0,.47,4.156,.829,16)
    m.ring("Head","G",(0,.417,4.156),.784,.046,20)
    o("Head","A",(0,-.198,4),(.422,.563,.471),8,6)
    p("Head","A",[(0,-.531,3.976),(0,-.839,3.891),(0,-1.11,3.859)],[.234,.17,.102],7)
    o("Head","K",(0,-1.11,3.886),(.116,.078,.08),6,3)
    o("Head","C",(0,-.643,4.279),(.121,.052,.149),4,2)
    for s in (-1,1):
        a="Arm_L" if s<0 else "Arm_R"
        l="Leg_L" if s<0 else "Leg_R"
        x=s*.395
        p(l,"A",[(s*.226,0,2.029),(x,-.164,1.212),(x,.192,.665),(x,-.077,.158)],[.253,.197,.144,.107],7)
        o(l,"A",(x,-.194,.134),(.17,.244,.123),7,4)
        p(a,"A",[(s*.558,0,3.236),(.832*s,0,2.456),(.968*s,-.131,1.848)],[.229,.14,.111],7)
        p(a,"C",[(.842*s,0,2.357),(.939*s,-.1,1.98)],[.192,.123],7)
        o(a,"A",(.968*s,-.144,1.774),(.134,.122,.179),6,4)
        for j in (-1,0,1):
            d(l,"C",(x+.073*j,-.263,.136),(x+.107*j,-.507,.012),.046,.056)
            d(a,"K",(.969*s+.064*j,-.148,1.735),(.904*s+.069*j,-.202,1.49),.052,.042)
        for j in range(8):
            m.box("Head","C" if j%2 else "A",(s*(.336+.018*j),-.033,4.274-.109*j),(.207,.618,.112),(0,-.156*s,0))
        for key,r,y in [("A",.148,-.139),("C",.069,-.272)]:
            d("Head",key,(s*.189,y,4.18),(s*.292,y,4.919),r,r)
        d("Head","G",(.096*s,-.755,4.023),(.329*s,-.621,4.119),.049,.038)


def s07_rift_stalker(mb: MeshBuilder):
    # Hunched void panther with jagged portal dorsal blades & scythe claws
    mb.pipe("Body", "A", [(0, 1.2, 1.35), (0, 0.1, 1.85), (0, -1.05, 1.95)], [0.62, 0.78, 0.72], 8)
    for k in range(5):
        mb.blade("Body", "G" if k % 2 == 0 else "C", (0, -0.8 + k * 0.45, 2.32 - k * 0.12), (0, -0.4 + k * 0.45, 3.25 - k * 0.16), 0.16, 0.07)
    mb.orb("Head", "A", (0, -1.55, 2.12), (0.62, 0.72, 0.54), 8, 6)
    mb.box("Head", "B", (0, -2.12, 1.98), (0.54, 0.52, 0.36))
    add_eyes(mb, -2.14, 2.24, dx=0.28, size=0.11, tilt=0.35)
    for s in (-1, 1):
        mb.blade("Head", "C", (s * 0.38, -1.35, 2.52), (s * 0.78, -0.65, 3.12), 0.18, 0.08)
        a = "Arm_L" if s < 0 else "Arm_R"
        mb.pipe(a, "A", [(s * 0.72, -0.92, 1.75), (s * 0.92, -1.15, 0.95), (s * 0.78, -1.25, 0.25)], [0.28, 0.24, 0.20], 6)
        mb.blade(a, "G", (s * 0.82, -1.25, 0.42), (s * 1.35, -2.25, 0.18), 0.18, 0.06)  # scythe claw
        lg = "Leg_L" if s < 0 else "Leg_R"
        mb.pipe(lg, "B", [(s * 0.65, 1.05, 1.38), (s * 0.75, 1.35, 0.72), (s * 0.68, 1.05, 0.18)], [0.30, 0.22, 0.18], 6)
    mb.pipe("Tail1", "A", [(0, 1.65, 1.42), (0, 2.45, 1.95), (0, 2.95, 2.85)], [0.18, 0.14, 0.08], 6)
    mb.blade("Tail1", "G", (0, 2.85, 2.75), (0, 3.55, 3.65), 0.24, 0.06)


def s08_prism_mantis(mb: MeshBuilder):
    # Narrow crystal praying mantis with huge stained-glass scythe forelimbs
    mb.pipe("Body", "A", [(0, 0.7, 1.6), (0, 0.1, 2.3), (0, -0.2, 3.2)], [0.58, 0.40, 0.44], 6)
    mb.orb("Head", "A", (0, -0.42, 3.72), (0.64, 0.44, 0.42), 6, 5)
    for s in (-1, 1):
        mb.orb("Head", "G", (s * 0.48, -0.68, 3.78), (0.24, 0.24, 0.28), 6, 5)
        mb.pipe("Head", "C", [(s * 0.22, -0.45, 4.08), (s * 0.58, -0.78, 4.85), (s * 0.92, -0.45, 5.25)], [0.06, 0.04, 0.02], 4)
        # Giant folding scythe forelimbs
        a = "Arm_L" if s < 0 else "Arm_R"
        mb.pipe(a, "B", [(s * 0.38, -0.25, 3.05), (s * 0.92, -0.95, 3.45), (s * 1.18, -1.55, 2.55)], [0.18, 0.16, 0.14], 5)
        mb.blade(a, "G", (s * 1.18, -1.55, 2.65), (s * 0.72, -2.45, 1.15), 0.34, 0.08)
        # Tall thin mantis legs
        lg = "Leg_L" if s < 0 else "Leg_R"
        mb.pipe(lg, "B", [(s * 0.45, 0.25, 1.95), (s * 1.25, 0.35, 1.45), (s * 1.15, 0.15, 0.14)], [0.16, 0.12, 0.08], 5)
        mb.pipe(lg, "C", [(s * 0.48, 0.65, 1.75), (s * 1.38, 1.15, 1.25), (s * 1.30, 1.05, 0.14)], [0.15, 0.11, 0.08], 5)
        w = "Wing_L" if s < 0 else "Wing_R"
        mb.blade(w, "C", (s * 0.25, 0.22, 2.95), (s * 1.55, 1.65, 3.65), 0.38, 0.05)
    mb.pipe("Tail1", "A", [(0, 0.95, 1.48), (0, 1.75, 1.18), (0, 2.45, 1.45)], [0.46, 0.56, 0.18], 6)


def s09_void_lantern(mb: MeshBuilder):
    # Hooded floating wraith carrying twin glowing soul lanterns
    mb.pipe("Body", "A", [(0, 0, 0.65), (0, 0, 1.85), (0, 0, 2.95), (0, 0, 3.55)], [1.05, 0.78, 0.68, 0.52], 8)
    for k in range(6):
        ang = tau * k / 6
        mb.blade("Body", "B", (0.85 * cos(ang), 0.85 * sin(ang), 0.85), (1.05 * cos(ang), 1.05 * sin(ang), 0.12), 0.26, 0.06)
    mb.orb("Head", "K", (0, -0.18, 4.05), (0.48, 0.48, 0.52), 8, 5)
    mb.prism("Head", "A", (0, 0.05, 4.22), 0.72, 0.18, 1.05, 7, rot=(0.22, 0, 0))  # peaked hood
    mb.orb("Head", "G", (0, -0.64, 4.08), (0.20, 0.12, 0.24), 6, 4)  # single void star-eye
    for s in (-1, 1):
        a = "Arm_L" if s < 0 else "Arm_R"
        mb.pipe(a, "B", [(s * 0.64, 0, 3.25), (s * 1.35, -0.25, 2.85), (s * 1.58, -0.58, 2.65)], [0.20, 0.16, 0.12], 6)
        # Hanging soul lantern
        mb.pipe(a, "C", [(s * 1.58, -0.58, 2.62), (s * 1.58, -0.58, 2.10)], [0.04, 0.04], 4)
        mb.prism(a, "C", (s * 1.58, -0.58, 1.65), 0.36, 0.36, 0.68, 6)
        mb.orb(a, "G", (s * 1.58, -0.58, 1.65), (0.26, 0.26, 0.32), 6, 4)


def s10_shatter_knight(mb: MeshBuilder):
    # Broad floating fractured-armor greatsword paladin
    mb.prism("Body", "A", (0, 0, 2.55), 0.72, 1.05, 1.48, 6)
    mb.orb("Body", "G", (0, -0.65, 2.65), (0.34, 0.22, 0.42), 6, 5)
    mb.prism("Head", "A", (0, -0.05, 3.85), 0.56, 0.46, 0.84, 6)
    mb.box("Head", "K", (0, -0.54, 3.88), (0.58, 0.12, 0.18))
    mb.blade("Head", "G", (-0.28, -0.60, 3.88), (0.28, -0.60, 3.88), 0.08, 0.04)
    for s in (-1, 1):
        mb.blade("Head", "C", (s * 0.42, 0, 4.18), (s * 0.88, 0.15, 4.92), 0.18, 0.09)
        a = "Arm_L" if s < 0 else "Arm_R"
        mb.prism(a, "C", (s * 1.25, 0, 3.18), 0.46, 0.32, 0.62, 6, rot=(0, s * 0.35, 0))  # floating pauldron
        mb.pipe(a, "A", [(s * 1.15, 0, 2.75), (s * 1.32, -0.22, 1.95), (s * 1.18, -0.45, 1.35)], [0.26, 0.22, 0.24], 6)
        lg = "Leg_L" if s < 0 else "Leg_R"
        mb.pipe(lg, "B", [(s * 0.48, 0, 1.55), (s * 0.56, -0.08, 0.85), (s * 0.54, -0.08, 0.24)], [0.28, 0.24, 0.22], 6)
    # Huge split glowing greatsword in right hand
    mb.pipe("Arm_R", "C", [(1.18, -0.45, 0.95), (1.18, -0.52, 1.65)], [0.09, 0.09], 5)
    mb.box("Arm_R", "C", (1.18, -0.52, 1.68), (0.85, 0.18, 0.16))
    mb.blade("Arm_R", "A", (1.06, -0.52, 1.75), (1.02, -0.55, 4.65), 0.22, 0.08)
    mb.blade("Arm_R", "A", (1.30, -0.52, 1.75), (1.34, -0.55, 4.65), 0.22, 0.08)
    mb.blade("Arm_R", "G", (1.18, -0.54, 1.85), (1.18, -0.56, 4.45), 0.10, 0.05)


def s11_mirror_hydra(mb: MeshBuilder):
    # Coiled 3-headed crystal prism hydra
    mb.pipe("Body", "A", [(0, 0.85, 0.55), (0.65, 0.25, 1.05), (0, -0.35, 1.65), (0, -0.15, 2.45)], [0.85, 0.82, 0.78, 0.68], 8)
    # Center neck + head
    mb.pipe("Head", "A", [(0, -0.15, 2.45), (0, -0.55, 3.35), (0, -0.95, 4.05)], [0.42, 0.34, 0.32], 7)
    mb.orb("Head", "A", (0, -1.25, 4.12), (0.48, 0.62, 0.42), 7, 5)
    add_eyes(mb, -1.72, 4.22, dx=0.22, size=0.09)
    for k in range(5):
        ang = -0.9 + k * 0.45
        mb.blade("Head", "C", (0.2 * sin(ang), -0.88, 4.05), (1.15 * sin(ang), -0.62, 4.55 + 0.35 * cos(ang)), 0.20, 0.06)
    # Left & Right extra hydra necks/heads on Arm_L & Arm_R so they sway independently!
    for s in (-1, 1):
        a = "Arm_L" if s < 0 else "Arm_R"
        mb.pipe(a, "B", [(s * 0.48, -0.1, 2.25), (s * 1.15, -0.45, 2.95), (s * 1.38, -0.92, 3.45)], [0.34, 0.26, 0.26], 6)
        mb.orb(a, "A", (s * 1.48, -1.18, 3.52), (0.40, 0.52, 0.36), 6, 5)
        mb.orb(a, "G", (s * 1.48, -1.62, 3.58), (0.18, 0.10, 0.12), 5, 4)
        mb.blade(a, "C", (s * 1.38, -0.85, 3.62), (s * 1.95, -0.55, 4.18), 0.18, 0.06)
    mb.pipe("Tail1", "B", [(0, 1.05, 0.52), (-0.75, 1.75, 0.65), (0.25, 2.45, 1.25), (0.55, 2.65, 2.15)], [0.52, 0.36, 0.22, 0.06], 6)


def s12_paradox_cube(mb: MeshBuilder):
    # Floating sacred-geometry tesseract core + dual golden gyro rings + 4 rune hands
    mb.box("Body", "A", (0, 0, 2.55), (1.55, 1.55, 1.55), rot=(0.62, 0.58, 0.45))
    mb.box("Body", "C", (0, 0, 2.55), (1.72, 0.32, 1.72), rot=(0.62, 0.58, 0.45))
    mb.ring("Body", "G", (0, 0, 2.55), 1.65, 0.08, 16, axis="Y", rot=(0.4, 0.2, 0.5))
    mb.ring("Body", "C", (0, 0, 2.55), 1.98, 0.07, 16, axis="Z", rot=(0.6, -0.4, 0.2))
    # Omniscient central eye inside floating crown prism
    mb.orb("Head", "K", (0, -0.92, 2.68), (0.52, 0.24, 0.52), 8, 5)
    mb.orb("Head", "G", (0, -1.12, 2.68), (0.26, 0.16, 0.32), 6, 4)
    mb.prism("Head", "C", (0, 0, 4.25), 0.52, 0.06, 0.78, 4)
    for s in (-1, 1):
        a = "Arm_L" if s < 0 else "Arm_R"
        mb.prism(a, "A", (s * 2.15, -0.25, 2.85), 0.46, 0.12, 0.82, 4, rot=(0.4, s * 0.5, 0))
        mb.orb(a, "G", (s * 2.15, -0.25, 2.85), (0.18, 0.18, 0.18), 5, 4)
        lg = "Leg_L" if s < 0 else "Leg_R"
        mb.prism(lg, "B", (s * 1.45, 0.15, 1.05), 0.10, 0.42, 0.85, 4, rot=(-0.2, s * 0.3, 0))


def s13_abyss_nautilus(mb: MeshBuilder):
    # Giant ribbed spiral nautilus shell + cephalopod face + tentacle crown
    # Spiral shell built with curved pipe segments of increasing radius
    pts, rads = [], []
    for k in range(14):
        ang = k * 0.44
        r_spiral = 0.25 + k * 0.11
        pts.append((0, 0.55 + r_spiral * cos(ang), 2.45 + r_spiral * sin(ang)))
        rads.append(0.18 + k * 0.075)
    mb.pipe("Body", "A", pts, rads, 8)
    for k in range(2, 13, 2):
        mb.ring("Body", "C", pts[k], rads[k] * 1.04, 0.07, 10, axis="X")
    mb.orb("Head", "B", (0, -0.95, 2.05), (0.76, 0.72, 0.68), 8, 6)
    add_eyes(mb, -1.58, 2.22, dx=0.38, size=0.14, tilt=0.05)
    for s in (-1, 1):
        a = "Arm_L" if s < 0 else "Arm_R"
        mb.pipe(a, "C", [(s * 0.58, -1.25, 1.92), (s * 1.15, -1.85, 1.65), (s * 1.38, -2.15, 2.25)], [0.22, 0.15, 0.06], 6)
        lg = "Leg_L" if s < 0 else "Leg_R"
        mb.pipe(lg, "B", [(s * 0.45, -1.05, 1.55), (s * 0.82, -1.45, 0.82), (s * 0.68, -1.25, 0.22)], [0.24, 0.16, 0.08], 6)
        mb.pipe(lg, "G", [(s * 0.28, -1.35, 1.48), (s * 0.42, -1.85, 0.68)], [0.14, 0.06], 5)


def s14_tide_seraphim(mb: MeshBuilder):
    # Graceful manta-winged sea wyrm with bioluminescent ribbon fins
    mb.pipe("Body", "A", [(0, 1.1, 1.8), (0, 0.0, 2.15), (0, -1.1, 2.35)], [0.68, 0.92, 0.62], 8)
    mb.orb("Head", "A", (0, -1.55, 2.48), (0.64, 0.68, 0.46), 8, 5)
    add_eyes(mb, -2.06, 2.60, dx=0.34, size=0.11, tilt=0.1)
    for s in (-1, 1):
        # Twin sweeping head ribbons
        mb.pipe("Head", "G", [(s * 0.42, -1.78, 2.55), (s * 0.88, -2.45, 2.95), (s * 1.25, -2.15, 3.55)], [0.12, 0.09, 0.03], 5)
        w = "Wing_L" if s < 0 else "Wing_R"
        mb.blade(w, "A", (s * 0.65, -0.35, 2.15), (s * 3.15, 0.35, 2.95), 0.95, 0.12)
        mb.blade(w, "G", (s * 0.95, -0.25, 2.22), (s * 2.95, 0.42, 2.88), 0.32, 0.06)
        mb.blade(w, "B", (s * 0.60, 0.45, 1.98), (s * 2.15, 1.35, 1.72), 0.56, 0.09)
    mb.pipe("Tail1", "B", [(0, 1.25, 1.78), (0, 2.25, 1.55), (0, 3.25, 2.05)], [0.42, 0.24, 0.08], 6)
    for s in (-1, 1):
        mb.blade("Tail1", "G", (0, 3.15, 2.02), (s * 0.85, 3.95, 2.55), 0.26, 0.05)


def s15_sunken_bell(mb: MeshBuilder):
    # Heavy ancient diving-bell colossus with glowing porthole visor & anchor arms
    mb.prism("Body", "A", (0, 0, 2.25), 1.35, 0.92, 1.95, 10)
    mb.orb("Head", "A", (0, 0, 3.45), (0.94, 0.94, 0.82), 10, 6)
    mb.ring("Head", "C", (0, -0.82, 3.35), 0.46, 0.09, 10, axis="Y")
    mb.orb("Head", "G", (0, -0.82, 3.35), (0.38, 0.14, 0.38), 8, 5)
    mb.ring("Head", "C", (0, 0, 4.38), 0.34, 0.08, 10, axis="Y")  # bell hoist ring
    for s in (-1, 1):
        a = "Arm_L" if s < 0 else "Arm_R"
        mb.pipe(a, "B", [(s * 1.18, 0, 2.85), (s * 1.65, -0.15, 2.05), (s * 1.52, -0.35, 1.18)], [0.34, 0.28, 0.34], 7)
        mb.blade(a, "C", (s * 1.52, -0.35, 1.05), (s * 1.98, -0.55, 0.55), 0.24, 0.10)  # anchor fluke
        lg = "Leg_L" if s < 0 else "Leg_R"
        mb.pipe(lg, "B", [(s * 0.62, 0, 1.25), (s * 0.68, 0, 0.28)], [0.38, 0.42], 7)


def s16_pearl_siren(mb: MeshBuilder):
    # Scallop-crowned sea sovereign with open giant pearl shell cape & trident
    mb.pipe("Body", "A", [(0, 0, 0.55), (0, 0, 1.65), (0, 0, 2.75), (0, 0, 3.35)], [0.95, 0.52, 0.62, 0.46], 8)
    mb.orb("Body", "G", (0, -0.56, 2.75), (0.28, 0.18, 0.28), 7, 5)
    mb.orb("Head", "W", (0, -0.05, 3.95), (0.48, 0.46, 0.52), 8, 6)
    add_eyes(mb, -0.46, 4.02, dx=0.18, size=0.08)
    # Giant open scallop shell halo behind head/shoulders
    for k in range(-3, 4):
        ang = k * 0.32
        mb.blade("Head", "C" if k % 2 == 0 else "W", (0.25 * sin(ang), 0.32, 3.35), (1.65 * sin(ang), 0.52, 3.95 + 1.15 * cos(ang)), 0.26, 0.08)
    for s in (-1, 1):
        a = "Arm_L" if s < 0 else "Arm_R"
        mb.pipe(a, "A", [(s * 0.58, 0, 3.05), (s * 0.98, -0.22, 2.35), (s * 0.88, -0.55, 1.85)], [0.20, 0.16, 0.14], 6)
    # Coral trident in right hand
    mb.pipe("Arm_R", "C", [(0.92, -0.58, 0.35), (0.92, -0.58, 4.25)], [0.075, 0.075], 6)
    mb.box("Arm_R", "C", (0.92, -0.58, 4.12), (0.86, 0.14, 0.14))
    for tx in (-0.36, 0.0, 0.36):
        mb.blade("Arm_R", "G", (0.92 + tx, -0.58, 4.15), (0.92 + tx * 1.15, -0.58, 4.95 if tx == 0 else 4.72), 0.12, 0.05)


def s17_trench_angler(mb: MeshBuilder):
    # Round gaping-jawed abyssal angler beast with blazing star-lure antenna
    mb.orb("Body", "A", (0, 0.2, 1.95), (1.28, 1.38, 1.18), 10, 7)
    mb.orb("Head", "B", (0, -0.88, 1.62), (1.05, 0.72, 0.56), 8, 5)  # underbite jaw
    mb.box("Head", "K", (0, -1.18, 1.92), (1.42, 0.42, 0.46))  # dark gaping maw
    for k in range(-3, 4):
        mb.blade("Head", "W", (k * 0.20, -1.36, 1.66), (k * 0.18, -1.42, 2.02), 0.07, 0.05)
    add_eyes(mb, -1.12, 2.52, dx=0.52, size=0.14, tilt=0.2)
    # Arching glowing angler rod + blazing star lure
    mb.pipe("Head", "C", [(0, -0.15, 3.02), (0, -0.95, 3.95), (0, -1.95, 3.55), (0, -2.18, 2.85)], [0.12, 0.09, 0.07, 0.05], 6)
    mb.orb("Head", "G", (0, -2.18, 2.68), (0.38, 0.38, 0.38), 8, 5)
    for s in (-1, 1):
        w = "Wing_L" if s < 0 else "Wing_R"
        mb.blade(w, "C", (s * 1.15, 0.15, 1.75), (s * 2.25, 0.65, 1.45), 0.52, 0.09)
    mb.pipe("Tail1", "A", [(0, 1.35, 1.95), (0, 2.25, 2.05)], [0.58, 0.22], 7)
    mb.blade("Tail1", "C", (0, 2.15, 2.05), (0, 3.15, 2.85), 0.28, 0.07)
    mb.blade("Tail1", "C", (0, 2.15, 2.05), (0, 3.15, 1.25), 0.28, 0.07)


def s18_vortex_crab(mb: MeshBuilder):
    # Armored hermit crab carrying tall glowing whirlpool tower shell
    mb.orb("Body", "A", (0, -0.25, 1.25), (1.35, 1.05, 0.72), 8, 5)
    # Tall spiraled crystal spire shell on back
    mb.pipe("Body", "B", [(0, 0.15, 1.65), (0.18, 0.52, 2.45), (-0.12, 0.85, 3.35), (0, 1.05, 4.35)], [1.18, 0.88, 0.54, 0.10], 9)
    for k in range(3):
        mb.ring("Body", "G", (0, 0.25 + k * 0.28, 2.05 + k * 0.75), 1.02 - k * 0.25, 0.075, 12, axis="Z", rot=(0.25, 0, 0))
    mb.orb("Head", "A", (0, -1.05, 1.42), (0.72, 0.52, 0.48), 7, 5)
    for s in (-1, 1):
        # Stalked eyes
        mb.pipe("Head", "C", [(s * 0.36, -1.18, 1.72), (s * 0.52, -1.42, 2.22)], [0.09, 0.08], 5)
        mb.orb("Head", "G", (s * 0.52, -1.45, 2.28), (0.18, 0.18, 0.18), 6, 4)
        # Massive crusher claws (asymmetric!)
        scale_c = 1.22 if s > 0 else 0.92
        a = "Arm_L" if s < 0 else "Arm_R"
        mb.pipe(a, "A", [(s * 1.05, -0.85, 1.25), (s * 1.68, -1.45, 1.45)], [0.30 * scale_c, 0.42 * scale_c], 6)
        mb.orb(a, "C", (s * 1.72, -1.92, 1.55), (0.48 * scale_c, 0.68 * scale_c, 0.42 * scale_c), 7, 5)
        mb.blade(a, "G", (s * 1.52, -2.15, 1.55), (s * 1.28, -2.75, 1.68), 0.18 * scale_c, 0.10)
        lg = "Leg_L" if s < 0 else "Leg_R"
        for z_off in (-0.35, 0.35):
            mb.pipe(lg, "B", [(s * 1.08, z_off, 1.05), (s * 1.85, z_off, 0.85), (s * 1.72, z_off, 0.14)], [0.18, 0.14, 0.08], 5)


def s19_jade_kirin(mb: MeshBuilder):
    # Antlered jade unicorn steed with sculpted mane & hoof flames
    mb.pipe("Body", "A", [(0, 1.15, 1.95), (0, 0.0, 2.05), (0, -1.15, 2.25)], [0.68, 0.76, 0.72], 8)
    mb.pipe("Head", "A", [(0, -1.1, 2.35), (0, -1.45, 3.25), (0, -1.85, 3.62)], [0.46, 0.38, 0.36], 7)
    mb.box("Head", "A", (0, -2.25, 3.45), (0.48, 0.78, 0.44))
    mb.blade("Head", "G", (0, -2.15, 3.78), (0, -2.78, 4.68), 0.16, 0.10)  # central jade horn
    add_eyes(mb, -2.38, 3.62, dx=0.22, size=0.09, tilt=0.2)
    for k in range(4):
        mb.orb("Head", "C", (0, -1.15 + k * 0.22, 3.55 - k * 0.32), (0.38, 0.32, 0.32), 6, 4)
    for s in (-1, 1):
        mb.pipe("Head", "C", [(s * 0.24, -1.55, 3.85), (s * 0.68, -1.15, 4.45), (s * 0.92, -0.78, 4.92)], [0.10, 0.08, 0.03], 5)
        a = "Arm_L" if s < 0 else "Arm_R"
        mb.pipe(a, "A", [(s * 0.52, -0.95, 2.05), (s * 0.56, -1.05, 1.08), (s * 0.54, -1.12, 0.20)], [0.24, 0.18, 0.15], 6)
        mb.blade(a, "G", (s * 0.54, -0.92, 0.32), (s * 0.58, -0.42, 0.68), 0.14, 0.06)
        lg = "Leg_L" if s < 0 else "Leg_R"
        mb.pipe(lg, "B", [(s * 0.52, 1.02, 1.92), (s * 0.56, 1.22, 1.02), (s * 0.54, 0.98, 0.20)], [0.26, 0.19, 0.15], 6)
    mb.pipe("Tail1", "C", [(0, 1.62, 2.08), (0, 2.35, 2.55), (0, 2.65, 3.25)], [0.22, 0.34, 0.16], 6)


def s20_obsidian_shogun(mb: MeshBuilder):
    # Horned kabuto samurai mech-spirit with crescent crest & dual katanas
    mb.prism("Body", "A", (0, 0, 2.35), 0.95, 1.12, 1.55, 6)
    mb.box("Body", "C", (0, -0.82, 2.52), (1.35, 0.22, 0.38))
    mb.orb("Head", "K", (0, -0.05, 3.68), (0.58, 0.56, 0.58), 8, 6)
    mb.prism("Head", "A", (0, 0.05, 3.92), 0.88, 0.42, 0.56, 8)  # kabuto helmet
    add_eyes(mb, -0.60, 3.66, dx=0.22, size=0.10, tilt=0.28)
    for s in (-1, 1):
        # Sweeping golden kabuto crescent crest
        mb.blade("Head", "C", (0, -0.58, 4.18), (s * 1.18, -0.45, 4.98), 0.20, 0.06)
        a = "Arm_L" if s < 0 else "Arm_R"
        mb.box(a, "B", (s * 1.25, 0, 3.05), (0.72, 0.88, 0.64), rot=(0, s * 0.38, 0))  # sode armor
        mb.pipe(a, "A", [(s * 1.12, 0, 2.65), (s * 1.32, -0.35, 1.85), (s * 1.15, -0.78, 1.55)], [0.24, 0.20, 0.18], 6)
        # Dual katanas
        mb.blade(a, "G", (s * 1.15, -0.85, 1.55), (s * 1.78, -2.55, 2.45), 0.12, 0.04)
        lg = "Leg_L" if s < 0 else "Leg_R"
        mb.pipe(lg, "A", [(s * 0.52, 0, 1.55), (s * 0.58, -0.06, 0.82), (s * 0.56, -0.10, 0.20)], [0.32, 0.26, 0.24], 6)
    # Back war banner
    mb.pipe("Body", "C", [(0, 0.88, 2.2), (0, 0.92, 5.25)], [0.06, 0.06], 5)
    mb.box("Body", "B", (0, 0.96, 4.35), (0.78, 0.06, 1.45))


def s21_gilded_scarab(mb: MeshBuilder):
    # Winged royal Egyptian scarab holding blazing solar sphere
    mb.orb("Body", "A", (0, 0.25, 1.85), (1.28, 1.55, 0.88), 10, 7)
    mb.box("Body", "C", (0, 0.25, 2.68), (0.24, 2.45, 0.16))
    mb.orb("Head", "B", (0, -1.25, 1.75), (0.78, 0.68, 0.56), 8, 5)
    add_eyes(mb, -1.78, 1.88, dx=0.38, size=0.11)
    # Floating blazing sun orb clutched between mandibles
    mb.orb("Head", "G", (0, -2.42, 2.38), (0.62, 0.62, 0.62), 8, 6)
    for s in (-1, 1):
        mb.blade("Head", "C", (s * 0.35, -1.75, 1.72), (s * 0.52, -2.45, 2.05), 0.16, 0.09)
        w = "Wing_L" if s < 0 else "Wing_R"
        mb.blade(w, "C", (s * 0.72, -0.15, 2.45), (s * 2.85, 0.85, 3.65), 0.65, 0.10)
        mb.blade(w, "G", (s * 0.85, 0.25, 2.38), (s * 2.45, 1.45, 3.15), 0.42, 0.06)
        lg = "Leg_L" if s < 0 else "Leg_R"
        for dy in (-0.55, 0.45):
            mb.pipe(lg, "C", [(s * 1.05, dy, 1.38), (s * 1.65, dy, 0.92), (s * 1.52, dy, 0.18)], [0.18, 0.14, 0.09], 5)


def s22_rune_gargoyle(mb: MeshBuilder):
    # Crouched cathedral stone-wing gargoyle with glowing cyan rune cracks
    mb.pipe("Body", "A", [(0, 0.35, 1.35), (0, -0.1, 2.25), (0, -0.25, 3.05)], [0.76, 0.92, 0.86], 7)
    mb.blade("Body", "G", (-0.38, -0.88, 2.55), (0.38, -0.88, 2.55), 0.09, 0.05)
    mb.blade("Body", "G", (0, -0.90, 2.95), (0, -0.90, 1.98), 0.09, 0.05)
    mb.orb("Head", "A", (0, -0.58, 3.62), (0.62, 0.66, 0.58), 7, 5)
    add_eyes(mb, -1.18, 3.68, dx=0.25, size=0.11, tilt=0.3)
    for s in (-1, 1):
        mb.pipe("Head", "B", [(s * 0.38, -0.45, 4.02), (s * 0.92, -0.18, 4.48), (s * 0.78, -0.48, 4.92)], [0.18, 0.13, 0.04], 6)
        w = "Wing_L" if s < 0 else "Wing_R"
        mb.pipe(w, "B", [(s * 0.65, 0.25, 2.95), (s * 1.95, 0.75, 4.35), (s * 2.85, 0.55, 3.45)], [0.22, 0.16, 0.08], 5)
        for k in range(3):
            mb.blade(w, "A", (s * (1.2 + k * 0.45), 0.58, 3.7 - k * 0.15), (s * (1.4 + k * 0.55), 0.72, 1.85 + k * 0.25), 0.42, 0.07)
        a = "Arm_L" if s < 0 else "Arm_R"
        mb.pipe(a, "A", [(s * 0.88, -0.18, 2.85), (s * 1.25, -0.68, 1.85), (s * 0.98, -0.85, 0.68)], [0.28, 0.24, 0.22], 6)
        lg = "Leg_L" if s < 0 else "Leg_R"
        mb.pipe(lg, "B", [(s * 0.58, 0.25, 1.38), (s * 0.72, -0.25, 0.78), (s * 0.64, 0.05, 0.18)], [0.30, 0.24, 0.22], 6)


def s23_origami_crane(mb: MeshBuilder):
    # Sharp folded-paper geometric crane with faceted wings & golden fold edges
    mb.prism("Body", "A", (0, 0, 2.25), 0.12, 1.05, 1.45, 4, rot=(pi / 2, 0, pi / 4))
    mb.prism("Body", "C", (0, 0, 2.25), 0.16, 1.12, 0.18, 4, rot=(pi / 2, 0, pi / 4))
    mb.pipe("Head", "A", [(0, -0.68, 2.45), (0, -1.25, 3.65), (0, -1.48, 4.35)], [0.32, 0.22, 0.18], 4)
    mb.blade("Head", "C", (0, -1.48, 4.35), (0, -2.58, 3.95), 0.24, 0.16)  # folded origami beak
    add_eyes(mb, -1.68, 4.25, dx=0.14, size=0.07)
    for s in (-1, 1):
        w = "Wing_L" if s < 0 else "Wing_R"
        mb.blade(w, "A", (s * 0.35, 0.0, 2.45), (s * 3.25, 0.18, 3.85), 1.05, 0.08)
        mb.blade(w, "C", (s * 0.45, -0.04, 2.52), (s * 3.28, 0.18, 3.88), 0.16, 0.10)
        mb.blade(w, "G", (s * 0.72, 0.02, 2.65), (s * 2.45, 0.12, 3.45), 0.12, 0.06)
    mb.blade("Tail1", "A", (0, 0.72, 2.45), (0, 2.65, 4.25), 0.56, 0.12)
    mb.blade("Tail1", "C", (0, 0.78, 2.48), (0, 2.70, 4.28), 0.14, 0.14)


def s24_amber_colossus(mb: MeshBuilder):
    # Hulking fossilized golden-amber titan with giant boulder fists & prehistoric core
    mb.prism("Body", "A", (0, 0, 2.55), 1.18, 1.48, 1.95, 7)
    mb.orb("Body", "G", (0, -1.05, 2.68), (0.48, 0.28, 0.56), 7, 5)
    mb.prism("Head", "B", (0, -0.25, 3.88), 0.76, 0.62, 0.86, 6)
    add_eyes(mb, -0.92, 3.96, dx=0.28, size=0.12, tilt=0.25)
    for s in (-1, 1):
        # Jagged amber shoulder crystals
        mb.blade("Body", "C", (s * 1.15, 0.1, 3.35), (s * 1.92, 0.28, 4.55), 0.38, 0.24)
        mb.blade("Body", "G", (s * 0.85, 0.25, 3.45), (s * 1.28, 0.45, 4.68), 0.26, 0.18)
        a = "Arm_L" if s < 0 else "Arm_R"
        mb.pipe(a, "A", [(s * 1.38, 0, 2.98), (s * 1.82, -0.18, 1.95), (s * 1.68, -0.35, 1.05)], [0.46, 0.42, 0.56], 6)
        mb.prism(a, "C", (s * 1.68, -0.35, 0.85), 0.64, 0.56, 0.82, 6)  # massive amber fist
        lg = "Leg_L" if s < 0 else "Leg_R"
        mb.pipe(lg, "B", [(s * 0.72, 0, 1.55), (s * 0.82, 0, 0.25)], [0.48, 0.52], 6)


def s25_tempest_djinn(mb: MeshBuilder):
    # Swirling storm-vortex genie tapering into tornado tail, turban & lightning pauldrons
    mb.pipe("Tail1", "C", [(0, 0, 0.15), (0.18, 0.12, 0.85), (-0.15, -0.08, 1.55), (0, 0, 2.25)], [0.12, 0.42, 0.68, 0.82], 9)
    for k in range(3):
        mb.ring("Tail1", "G", (0, 0, 0.65 + k * 0.55), 0.52 + k * 0.24, 0.065, 12, axis="Z", rot=(0.18, 0.12 * k, 0))
    mb.prism("Body", "A", (0, 0, 2.95), 0.72, 1.15, 1.25, 8)
    mb.orb("Head", "A", (0, -0.1, 3.92), (0.52, 0.50, 0.54), 8, 6)
    mb.orb("Head", "W", (0, 0.02, 4.38), (0.68, 0.64, 0.42), 8, 5)  # turban
    mb.orb("Head", "G", (0, -0.62, 4.38), (0.20, 0.14, 0.28), 6, 4)  # turban jewel
    add_eyes(mb, -0.58, 3.96, dx=0.20, size=0.10, tilt=0.22)
    for s in (-1, 1):
        a = "Arm_L" if s < 0 else "Arm_R"
        mb.orb(a, "C", (s * 1.18, 0, 3.45), (0.44, 0.38, 0.36), 6, 5)
        mb.pipe(a, "A", [(s * 1.18, 0, 3.25), (s * 1.48, -0.28, 2.48), (s * 0.95, -0.78, 2.25)], [0.30, 0.24, 0.22], 6)
        mb.ring(a, "C", (s * 1.05, -0.68, 2.30), 0.26, 0.07, 8, axis="Z")
        mb.blade(a, "G", (s * 1.25, 0.15, 3.68), (s * 1.98, 0.35, 4.45), 0.16, 0.06)


def s26_cinder_moth(mb: MeshBuilder):
    # Giant lunar ember moth with 4 eye-spotted flame wings & plumed antennae
    mb.orb("Body", "A", (0, 0.1, 2.15), (0.72, 0.85, 1.25), 8, 6)
    mb.orb("Body", "W", (0, -0.15, 3.05), (0.92, 0.82, 0.56), 8, 5)  # fuzzy moth collar
    mb.orb("Head", "B", (0, -0.35, 3.62), (0.54, 0.52, 0.48), 8, 5)
    for s in (-1, 1):
        mb.orb("Head", "G", (s * 0.34, -0.78, 3.68), (0.20, 0.16, 0.22), 6, 4)
        mb.blade("Head", "C", (s * 0.24, -0.45, 3.98), (s * 0.98, -0.82, 4.92), 0.26, 0.06)  # plumed antenna
        w = "Wing_L" if s < 0 else "Wing_R"
        # Huge upper ember wing + lower swallowtail wing + glowing eye spot
        mb.blade(w, "A", (s * 0.58, 0.18, 2.75), (s * 3.35, 0.55, 4.15), 1.15, 0.08)
        mb.orb(w, "G", (s * 2.05, 0.34, 3.55), (0.42, 0.12, 0.42), 7, 4)
        mb.blade(w, "C", (s * 0.52, 0.22, 1.92), (s * 2.45, 0.58, 0.72), 0.76, 0.07)
        lg = "Leg_L" if s < 0 else "Leg_R"
        mb.pipe(lg, "B", [(s * 0.42, -0.35, 1.55), (s * 0.48, -0.52, 0.65)], [0.14, 0.09], 5)


def s27_frost_valkyrie(mb: MeshBuilder):
    # Winged-helm ice champion with crystal wings, flowing ice cape & glacier lance
    mb.pipe("Body", "A", [(0, 0, 1.25), (0, 0, 2.25), (0, 0, 3.25)], [0.58, 0.52, 0.72], 8)
    mb.blade("Body", "B", (0, 0.48, 3.25), (0, 1.18, 0.55), 0.88, 0.10)  # flowing cape
    mb.orb("Head", "W", (0, -0.08, 3.85), (0.48, 0.48, 0.54), 8, 6)
    mb.prism("Head", "C", (0, 0.0, 4.12), 0.56, 0.32, 0.45, 8)  # valkyrie helm
    add_eyes(mb, -0.52, 3.88, dx=0.18, size=0.08)
    for s in (-1, 1):
        mb.blade("Head", "W", (s * 0.46, 0.0, 4.15), (s * 1.18, 0.32, 4.88), 0.24, 0.06)  # helm wings
        w = "Wing_L" if s < 0 else "Wing_R"
        for f in range(4):
            mb.blade(w, "G" if f % 2 == 0 else "C", (s * 0.48, 0.35, 3.05 - f * 0.22), (s * (2.55 - f * 0.22), 0.75, 4.25 - f * 0.58), 0.24, 0.06)
        a = "Arm_L" if s < 0 else "Arm_R"
        mb.pipe(a, "A", [(s * 0.72, 0, 3.05), (s * 1.05, -0.25, 2.25), (s * 0.92, -0.58, 1.75)], [0.22, 0.18, 0.16], 6)
        lg = "Leg_L" if s < 0 else "Leg_R"
        mb.pipe(lg, "B", [(s * 0.38, 0, 1.38), (s * 0.42, -0.05, 0.72), (s * 0.42, -0.08, 0.16)], [0.24, 0.20, 0.16], 6)
    # Glacier lance in right hand + diamond shield on left
    mb.blade("Arm_R", "G", (0.95, -0.62, 0.35), (0.95, -0.62, 5.15), 0.20, 0.10)
    mb.prism("Arm_L", "C", (-1.15, -0.68, 1.85), 0.58, 0.58, 0.14, 4, rot=(pi / 2, 0, 0))


def s28_sakura_dryad(mb: MeshBuilder):
    # Graceful floating cherry-blossom dryad with branch antlers & petal halo
    mb.pipe("Body", "A", [(0, 0, 0.48), (0, 0, 1.65), (0, 0, 2.65), (0, 0, 3.35)], [0.92, 0.48, 0.52, 0.38], 8)
    for k in range(6):
        ang = tau * k / 6
        mb.blade("Body", "C", (0.68 * cos(ang), 0.68 * sin(ang), 1.45), (1.18 * cos(ang), 1.18 * sin(ang), 0.45), 0.34, 0.06)
    mb.orb("Head", "W", (0, -0.05, 3.88), (0.46, 0.46, 0.52), 8, 6)
    add_eyes(mb, -0.46, 3.92, dx=0.18, size=0.08)
    for s in (-1, 1):
        # Twisting cherry-blossom branch antlers with pink bloom orbs
        mb.pipe("Head", "A", [(s * 0.28, 0, 4.25), (s * 0.88, 0.08, 4.78), (s * 1.25, 0.18, 5.32)], [0.12, 0.09, 0.04], 5)
        mb.orb("Head", "C", (s * 0.92, 0.05, 4.82), (0.42, 0.38, 0.36), 6, 5)
        mb.orb("Head", "G", (s * 1.25, 0.16, 5.28), (0.34, 0.32, 0.32), 6, 4)
        a = "Arm_L" if s < 0 else "Arm_R"
        mb.pipe(a, "A", [(s * 0.48, 0, 3.05), (s * 1.15, -0.18, 2.65), (s * 1.55, -0.35, 2.95)], [0.16, 0.13, 0.08], 5)
        mb.orb(a, "C", (s * 1.58, -0.35, 2.98), (0.28, 0.26, 0.26), 6, 4)
    # Floating blossom petal halo behind torso
    for k in range(8):
        ang = tau * k / 8
        mb.orb("Body", "G" if k % 2 == 0 else "C", (1.32 * cos(ang), 0.52, 3.15 + 1.32 * sin(ang)), (0.22, 0.12, 0.26), 6, 4)


def s29_thunder_raiju(mb: MeshBuilder):
    # Spiky lightning-wolf with floating Taiko thunder-drum ring halo & zigzag tail
    mb.pipe("Body", "A", [(0, 1.05, 1.65), (0, 0.0, 1.85), (0, -1.02, 2.02)], [0.68, 0.80, 0.78], 8)
    # Floating thunder drum ring arcing over shoulders
    mb.ring("Body", "G", (0, -0.15, 2.85), 1.48, 0.07, 14, axis="Y")
    for k in range(5):
        ang = 0.35 + k * 0.62
        mb.prism("Body", "C", (1.48 * cos(ang), -0.15, 2.85 + 1.48 * sin(ang)), 0.24, 0.24, 0.18, 8, rot=(pi / 2, 0, 0))
    mb.orb("Head", "A", (0, -1.48, 2.52), (0.62, 0.72, 0.58), 8, 6)
    mb.box("Head", "B", (0, -2.05, 2.38), (0.48, 0.62, 0.38))
    add_eyes(mb, -2.08, 2.62, dx=0.28, size=0.11, tilt=0.28)
    for s in (-1, 1):
        mb.blade("Head", "G", (s * 0.36, -1.25, 2.95), (s * 0.78, -0.95, 3.92), 0.22, 0.09)
        a = "Arm_L" if s < 0 else "Arm_R"
        mb.pipe(a, "A", [(s * 0.60, -0.85, 1.78), (s * 0.64, -0.95, 0.95), (s * 0.62, -1.05, 0.20)], [0.26, 0.20, 0.18], 6)
        lg = "Leg_L" if s < 0 else "Leg_R"
        mb.pipe(lg, "B", [(s * 0.60, 0.92, 1.65), (s * 0.65, 1.15, 0.88), (s * 0.62, 0.90, 0.20)], [0.28, 0.22, 0.18], 6)
    # Zigzag lightning-bolt tail
    mb.pipe("Tail1", "G", [(0, 1.48, 1.78), (0.48, 2.15, 2.45), (-0.42, 2.55, 2.95), (0.35, 3.15, 3.85)], [0.22, 0.18, 0.15, 0.05], 5)


def s30_dream_weaver(mb: MeshBuilder):
    # Mystic crescent-horned star-loom spirit with giant dreamcatcher web-ring behind back
    mb.pipe("Body", "A", [(0, 0, 0.62), (0, 0, 1.75), (0, 0, 2.85), (0, 0, 3.35)], [0.88, 0.56, 0.64, 0.44], 8)
    # Giant golden dreamcatcher ring + star web spokes behind torso
    mb.ring("Body", "C", (0, 0.65, 3.15), 1.85, 0.09, 18, axis="Y")
    for k in range(6):
        ang = tau * k / 6
        mb.pipe("Body", "G", [(0, 0.65, 3.15), (1.82 * cos(ang), 0.65, 3.15 + 1.82 * sin(ang))], [0.04, 0.04], 4)
    mb.orb("Head", "W", (0, -0.08, 3.92), (0.50, 0.48, 0.54), 8, 6)
    mb.orb("Head", "G", (0, -0.54, 4.18), (0.14, 0.08, 0.18), 6, 4)  # third eye
    add_eyes(mb, -0.52, 3.90, dx=0.18, size=0.08)
    for s in (-1, 1):
        # Twin sweeping crescent moon horns
        mb.pipe("Head", "C", [(s * 0.26, -0.05, 4.35), (s * 0.88, -0.05, 4.78), (s * 0.72, -0.05, 5.42)], [0.14, 0.12, 0.04], 6)
        # 4 graceful floating spindle limbs
        a = "Arm_L" if s < 0 else "Arm_R"
        mb.pipe(a, "B", [(s * 0.62, 0, 3.05), (s * 1.48, -0.25, 2.75), (s * 1.85, -0.58, 2.15)], [0.18, 0.14, 0.09], 5)
        mb.orb(a, "G", (s * 1.88, -0.62, 2.08), (0.20, 0.20, 0.20), 6, 4)
        w = "Wing_L" if s < 0 else "Wing_R"
        mb.pipe(w, "C", [(s * 0.58, 0.15, 2.35), (s * 1.65, 0.25, 1.85), (s * 2.05, -0.15, 1.35)], [0.14, 0.11, 0.06], 5)


# Complete 30 Mystery species catalog (id, name, rarity, archetype, scale, palette, sculptor)
MYSTERY_SPECS = [
    ("mys_astral_seraph",   "Astral Seraph",    "Celestial", "Tall",      1.35, dict(A="2E2664", B="5C4CA8", C="FFD464", G="7CF4FF", K="100E24", W="F2F6FF"), s01_astral_seraph),
    ("mys_chronos_owl",     "Chronos Owl",      "Mythic",    "Bird",      1.18, dict(A="4A3B6E", B="2B2246", C="F6BD41", G="68F0FF", K="121024", W="FFF3D2"), s02_chronos_owl),
    ("mys_nebula_jelly",    "Nebula Drifter",   "Secret",    "Alien",     1.22, dict(A="7C3AED", B="4C1D95", C="38BDF8", G="F472B6", K="140C2E", W="F8F0FF"), s03_nebula_jelly),
    ("mys_solaris_griffin", "Solaris Griffin",  "Divine",    "Quadruped", 1.28, dict(A="D97706", B="92400E", C="FDE047", G="FFF7AE", K="1E140A", W="FFFBEB"), s04_solaris_griffin),
    ("mys_comet_fox",       "Comet Kitsune",    "Ascendant", "Quadruped", 1.20, dict(A="1E3A8A", B="312E81", C="38BDF8", G="A855F7", K="0F172A", W="F0F9FF"), s05_comet_fox),
    ("mys_eclipse_sphinx",  "Eclipse Oracle",   "Celestial", "Tall",      1.32, dict(A="27213C", B="433666", C="F5B942", G="FFDF7A", K="0B0816", W="F8F4FF"), s06_eclipse_sphinx),
    ("mys_rift_stalker",    "Rift Stalker",     "Secret",    "Quadruped", 1.20, dict(A="1E1B38", B="3B1F5C", C="A855F7", G="FF3B8D", K="0B0914", W="F5E8FF"), s07_rift_stalker),
    ("mys_prism_mantis",    "Prism Mantis",     "Mythic",    "Mecha",     1.22, dict(A="0D9488", B="115E59", C="67E8F9", G="F0ABFC", K="0A1C1E", W="ECFEFF"), s08_prism_mantis),
    ("mys_void_lantern",    "Void Lantern",     "Secret",    "Tall",      1.26, dict(A="1F1938", B="372C63", C="CBD5E1", G="4ADE80", K="080712", W="E2E8F0"), s09_void_lantern),
    ("mys_shatter_knight",  "Shatter Knight",   "Ascendant", "Heavy",     1.30, dict(A="334155", B="1E293B", C="94A3B8", G="38BDF8", K="0F172A", W="F1F5F9"), s10_shatter_knight),
    ("mys_mirror_hydra",    "Mirror Hydra",     "Divine",    "Reptile",   1.34, dict(A="3B82F6", B="1D4ED8", C="C4B5FD", G="67E8F9", K="0F172A", W="EFF6FF"), s11_mirror_hydra),
    ("mys_paradox_cube",    "Paradox Monolith", "Eternal",   "Alien",     1.32, dict(A="1E1B4B", B="4338CA", C="FACC15", G="2DD4BF", K="09081A", W="FEF9C3"), s12_paradox_cube),
    ("mys_abyss_nautilus",  "Abyss Nautilus",   "Mythic",    "Heavy",     1.20, dict(A="155E75", B="0E7490", C="F59E0B", G="5EEAD4", K="08202A", W="ECFEFF"), s13_abyss_nautilus),
    ("mys_tide_seraphim",   "Tide Seraphim",    "Ascendant", "Reptile",   1.28, dict(A="0284C7", B="0369A1", C="7DD3FC", G="34D399", K="082032", W="F0F9FF"), s14_tide_seraphim),
    ("mys_sunken_bell",     "Sunken Chime",     "Secret",    "Heavy",     1.26, dict(A="5C4033", B="3D2B1F", C="D97706", G="38BDF8", K="141010", W="FEF3C7"), s15_sunken_bell),
    ("mys_pearl_siren",     "Pearl Sovereign",  "Divine",    "Tall",      1.28, dict(A="0F766E", B="115E59", C="FDA4AF", G="FEF08A", K="0B1F22", W="FFF5F5"), s16_pearl_siren),
    ("mys_trench_angler",   "Trench Phantom",   "Mythic",    "Heavy",     1.22, dict(A="1E293B", B="0F172A", C="38BDF8", G="FACC15", K="050810", W="F8FAFC"), s17_trench_angler),
    ("mys_vortex_crab",     "Vortex Hermit",    "Secret",    "Heavy",     1.24, dict(A="B91C1C", B="312E81", C="F97316", G="22D3EE", K="1A0B12", W="FFEDD5"), s18_vortex_crab),
    ("mys_jade_kirin",      "Jade Kirin",       "Divine",    "Quadruped", 1.28, dict(A="059669", B="065F46", C="FDE047", G="6EE7B7", K="06221A", W="ECFDF5"), s19_jade_kirin),
    ("mys_obsidian_shogun", "Obsidian Shogun",  "Eternal",   "Boss",      1.36, dict(A="1C1917", B="991B1B", C="F59E0B", G="FF4D6D", K="0A080C", W="FEF2F2"), s20_obsidian_shogun),
    ("mys_gilded_scarab",   "Gilded Scarab",    "Ascendant", "Mecha",     1.22, dict(A="047857", B="1E3A8A", C="FACC15", G="FEF08A", K="0C1612", W="FFFBEB"), s21_gilded_scarab),
    ("mys_rune_gargoyle",   "Rune Gargoyle",    "Mythic",    "Heavy",     1.24, dict(A="475569", B="334155", C="94A3B8", G="22D3EE", K="0F172A", W="E2E8F0"), s22_rune_gargoyle),
    ("mys_origami_crane",   "Origami Phoenix",  "Ascendant", "Bird",      1.26, dict(A="F8FAFC", B="E2E8F0", C="F59E0B", G="FB7185", K="1E293B", W="FFFFFF"), s23_origami_crane),
    ("mys_amber_colossus",  "Amber Colossus",   "Secret",    "Heavy",     1.30, dict(A="B45309", B="78350F", C="FBBF24", G="FEF08A", K="1C1208", W="FEF3C7"), s24_amber_colossus),
    ("mys_tempest_djinn",   "Tempest Djinn",    "Divine",    "Tall",      1.32, dict(A="1D4ED8", B="1E40AF", C="FACC15", G="67E8F9", K="0B1228", W="F0F9FF"), s25_tempest_djinn),
    ("mys_cinder_moth",     "Cinder Moth",      "Mythic",    "Bird",      1.24, dict(A="9A3412", B="431407", C="FB923C", G="FDE047", K="1A0B06", W="FFEDD5"), s26_cinder_moth),
    ("mys_frost_valkyrie",  "Frost Valkyrie",   "Celestial", "Tall",      1.32, dict(A="0369A1", B="1E3A8A", C="BAE6FD", G="67E8F9", K="0C192C", W="F8FAFC"), s27_frost_valkyrie),
    ("mys_sakura_dryad",    "Sakura Dryad",     "Ascendant", "Tall",      1.25, dict(A="5C3A21", B="3F2614", C="F472B6", G="FBCFE8", K="1A1014", W="FFF1F2"), s28_sakura_dryad),
    ("mys_thunder_raiju",   "Thunder Raiju",    "Celestial", "Quadruped", 1.28, dict(A="1E3A8A", B="0F172A", C="FACC15", G="38BDF8", K="090D1C", W="FEF9C3"), s29_thunder_raiju),
    ("mys_dream_weaver",    "Dream Weaver",     "Sovereign", "Boss",      1.38, dict(A="4C1D95", B="2E1065", C="F59E0B", G="F0ABFC", K="0E061C", W="FAF5FF"), s30_dream_weaver),
]

assert len(MYSTERY_SPECS) == 30


def make_material(name: str, hex_col: str, emissive: bool):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    r, g, b = [int(hex_col[i : i + 2], 16) / 255.0 for i in (0, 2, 4)]
    if name.startswith(("mys_astral_seraph_", "mys_chronos_owl_", "mys_nebula_jelly_", "mys_solaris_griffin_", "mys_comet_fox_", "mys_eclipse_sphinx_")):
        r, g, b = (x ** 2.2 for x in (r,g,b))
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (r, g, b, 1.0)
        bsdf.inputs["Roughness"].default_value = 0.25 if emissive else 0.55
        if emissive and "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = (r, g, b, 1.0)
            bsdf.inputs["Emission Strength"].default_value = 2.0
    return mat


def build_all():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    counts = {}
    bp_lines = [
        "--!strict",
        "-- Auto-generated unique fallback blueprints for the 30 Mystery species (#71 ANTI-1222-MYS).",
        "local VoxelModel = require(script.Parent:WaitForChild(\"VoxelModel\"))",
        "local MysteryBlueprints: { [string]: VoxelModel.VoxelMonsterBlueprint } = {}",
        "",
    ]

    for idx, (sid, name, rarity, arch, base_scale, pal, fn) in enumerate(MYSTERY_SPECS):
        mb = MeshBuilder(pal)
        fn(mb)
        if idx >= 6:
            finish_world(mb, arch)
        mb.shade_facets()

        # Verify Body & Head exist and total tris <= 8000
        assert "Body" in mb.groups and "Head" in mb.groups, f"Missing Body/Head on {sid}"
        total_tris = sum(len(fs) for _, fs in mb.groups.values())
        assert total_tris <= 8000, f"{sid} exceeded 8000 tris: {total_tris}"

        # Normalize height to ~3.4 studs grounded at Z = 0
        all_pts = np.array([tuple(v) for vs, _ in mb.groups.values() for v in vs], dtype=float)
        z_min = float(all_pts[:, 2].min())
        x_span = max(0.01, float(all_pts[:, 0].max() - all_pts[:, 0].min()))
        z_span = max(0.01, float(all_pts[:, 2].max() - z_min))
        norm_scale = min(3.45 / z_span, 4.4 / x_span)

        # One native block per sculpt primitive. Preserve joint-local offsets
        # and orient long blades along their tip axis when mesh memory is low.
        def vec(v):
            return 'Vector3.new(' + ','.join(str(round(float(x),4)) for x in v) + ')'
        bp_lines.append(f'MysteryBlueprints["{sid}"] = {{ VoxelSize = 1, Palette = {{')
        for pk in ("A","B","C","G","K","W"):
            bp_lines.append(f'{pk} = Color3.fromHex("{pal[pk]}"),')
        bp_lines.append('}, Assemblies = {')
        origins = {"":np.zeros(3)}
        for joint in sorted(mb.blocks, key=lambda x: x != "Body"):
            pieces = []
            for key, verts in mb.blocks[joint]:
                pts = np.array([(v.x,v.z,v.y) for v in verts])*norm_scale
                basis = np.eye(3)
                if len(verts)==6:
                    axis = pts[-1]-pts[0]
                    axis /= np.linalg.norm(axis)
                    side = np.cross(axis, np.eye(3)[np.argmin(abs(axis))])
                    side /= np.linalg.norm(side)
                    basis = np.column_stack([side,np.cross(axis,side),axis])
                local = pts @ basis
                span = np.maximum(np.ptp(local,axis=0),.025)
                center = basis @ ((local.max(axis=0)+local.min(axis=0))*.5)
                pieces.append((np.prod(span),center,span,basis,key))
            for i,(_,center,span,basis,key) in enumerate(sorted(pieces,key=lambda p:-p[0])):
                parent = joint if i else ("" if joint=="Body" else "Body")
                label = f"{joint}_Detail{i}" if i else joint
                origins[label] = center
                cf = "CFrame.new("+vec(center-origins[parent])+")"
                if i and not np.array_equal(basis,np.eye(3)):
                    cf = "CFrame.fromMatrix("+vec(center-origins[parent])+","+vec(basis[:,0])+","+vec(basis[:,1])+")"
                bp_lines.append(f'{{Name="{label}",Parent="{parent}",Key="{key}",Size={vec(span*.90)},Offset={cf}}},')
        bp_lines.append('}}')
        if "--blueprints-only" in __import__("sys").argv:
            continue
        col = bpy.data.collections.new(f"M{idx + 1:02d}_{sid}")
        bpy.context.scene.collection.children.link(col)
        mats = {k: make_material(f"{sid}_{k}", hx, k == "G") for k, hx in mb.pal.items()}

        luau_rows = []
        grid_x = (idx % 6) * 5.6
        grid_y = -(idx // 6) * 5.6

        for sec_name, (vs, fs) in mb.groups.items():
            # Ground & normalize vertices
            nvs = [V((v.x * norm_scale, v.y * norm_scale, (v.z - z_min) * norm_scale)) for v in vs]
            keys = list(dict.fromkeys(f[0] for f in fs))
            me = bpy.data.meshes.new(f"{sid}_{sec_name}")
            me.from_pydata([tuple(v) for v in nvs], [], [(f[1], f[2], f[3]) for f in fs])
            for k in keys:
                me.materials.append(mats[k])
            for poly, f in zip(me.polygons, fs):
                poly.material_index = keys.index(f[0])
            me.update()

            obj = bpy.data.objects.new(sec_name, me)
            col.objects.link(obj)
            obj["RigName"] = sec_name

            # Export Luau integer 1/10000 stud coordinates: Roblox (X, Y_up, Z) = Blender (x, z, y)
            verts_int = []
            for v in nvs:
                verts_int.extend([int(round(v.x * 10000)), int(round(v.z * 10000)), int(round(v.y * 10000))])
            faces_flat = []
            for ck, a, b, c in fs:
                hex_int = int(mb.pal[ck], 16)
                # Flip winding (a, c, b) for Blender->Roblox right-handed Y/Z swap
                faces_flat.extend([hex_int, a + 1, c + 1, b + 1])
            luau_rows.append([sec_name, verts_int, faces_flat])

        # Export FBX at origin
        bpy.ops.object.select_all(action="DESELECT")
        for obj in col.objects:
            obj.location = (0.0, 0.0, 0.0)
            obj.select_set(True)
        if "--gallery-only" not in __import__("sys").argv and (idx < 6 or "--six" not in __import__("sys").argv):
            bpy.ops.export_scene.fbx(
            filepath=str(FBX_DIR / f"{sid}.fbx"),
            use_selection=True,
            axis_forward="-Z",
            axis_up="Y",
            bake_anim=False,
            use_custom_props=True,
        )
        # Position on showcase grid for .blend & gallery render
        for obj in col.objects:
            obj.location = (grid_x, grid_y, 0.0)

        # Write runtime Luau mesh module
        lua_table = json.dumps(luau_rows, separators=(",", ":")).replace("[", "{").replace("]", "}")
        lua_src = f"--!strict\n-- ANTI-1222-MYS | {name}\n-- stylua: ignore\nreturn {lua_table}\n"
        if "--gallery-only" not in __import__("sys").argv and (idx < 6 or "--six" not in __import__("sys").argv):
            (GEOM_DIR / f"{sid}.luau").write_text(lua_src, encoding="utf-8")

        counts[sid] = {
            "index": idx + 1,
            "name": name,
            "rarity": "Mystery",
            "archetype": arch,
            "tris": total_tris,
            "sections": list(mb.groups.keys()),
        }

        print(f"[{idx + 1:02d}/30] {sid} ({name}): {total_tris} tris, {len(mb.groups)} parts", flush=True)

    bp_lines.append("return MysteryBlueprints\n")
    if "--gallery-only" not in __import__("sys").argv:
        BP_PATH.write_text("\n".join(bp_lines), encoding="utf-8")
    if "--blueprints-only" in __import__("sys").argv:
        return
    (OUT_DIR / "counts.json").write_text(json.dumps(counts, indent=2), encoding="utf-8")

    # Save source .blend
    bpy.context.preferences.filepaths.save_version = 0
    if "--gallery-only" not in __import__("sys").argv:
        bpy.ops.wm.save_as_mainfile(filepath=str(OUT_DIR / "MysteryCollection.blend"), compress=True)

    # Render crisp 6x5 showcase gallery PNG!
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "CYCLES"
    if scene.render.engine == "CYCLES":
        scene.cycles.samples = 16
        scene.cycles.max_bounces = 1
    scene.render.resolution_x = 1800
    scene.render.resolution_y = 1500
    scene.render.filepath = str(OUT_DIR / "MysteryGallery.png")
    scene.world = bpy.data.worlds.new("GalleryWorld")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.07, 0.06, 0.14, 1.0)
        bg.inputs["Strength"].default_value = 0.85

    cam_data = bpy.data.cameras.new("GalleryCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 36.5
    cam = bpy.data.objects.new("GalleryCam", cam_data)
    scene.collection.objects.link(cam)
    # For presentation only, arrange rows vertically after saving the source.
    for idx, (sid, *_) in enumerate(MYSTERY_SPECS):
        for obj in bpy.data.collections[f"M{idx + 1:02d}_{sid}"].objects:
            obj.location = ((idx%6)*5.6,-11.2, (2-idx//6)*5.55)
            obj.rotation_euler.z = .19
    cam.location = (14.0, -40.0, 6.0)
    direction = V((14.0, -11.2, 1.8)) - cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam

    for lx, ly, lz, energy in ((-18, -32, 34, 3.0), (36, -18, 22, 1.8)):
        ld = bpy.data.lights.new("Sun", type="SUN")
        ld.energy = energy
        lo = bpy.data.objects.new("Sun", ld)
        scene.collection.objects.link(lo)
        lo.location = (lx, ly, lz)
        lo.rotation_euler = (V((14, -11, 2)) - lo.location).to_track_quat("-Z", "Y").to_euler()

    if "--six" in __import__("sys").argv:
        scene.render.resolution_x = 1728
        scene.render.resolution_y = 1152
        scene.render.filepath = str(OUT_DIR / "MysterySheet01_06.png")
        cam_data.ortho_scale = 16.9
        for idx, (sid, *_) in enumerate(MYSTERY_SPECS):
            for obj in bpy.data.collections[f"M{idx + 1:02d}_{sid}"].objects:
                obj.hide_render = idx >= 6
                obj.location = (14.0 + (idx % 3-1)*4.68 + (0.52 if idx==3 else 0), -11.2, (0.5-idx//3)*4.46)
                obj.rotation_euler.z = (-.12,.26,.1,.38,.57,-.29)[idx%6]
        scene.render.engine = "CYCLES"
        scene.cycles.samples = 2
        scene.cycles.max_bounces = 1
        scene.cycles.device = "CPU"
        scene.view_settings.view_transform = "Standard"
        bg.inputs["Color"].default_value = (.52,.48,.41,1)

    bpy.ops.render.render(write_still=True)
    print(f"DONE! 30 Mystery models generated. Max tris = {max(v['tris'] for v in counts.values())}", flush=True)


if __name__ == "__main__":
    build_all()





