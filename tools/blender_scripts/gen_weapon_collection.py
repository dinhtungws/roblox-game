"""Build all FBX weapons, native Roblox geometry and the catalogue from the same profiles.

Run with blender --background --python tools/blender_scripts/gen_weapon_collection.py.
The historical IDs are save keys. Coordinates are grip-local studs, +Y toward the head.
All ornaments are solid, double-sided extrusions that also work in ViewportFrames.
"""
import json
import sys
from math import cos, hypot, pi, radians, sin
from pathlib import Path

import bpy

bpy.ops.wm.read_factory_settings(use_empty=True)
ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/models/eclipse/weapons"
OUT.mkdir(exist_ok=True, parents=True)
STUDS_PER_METER = 3.57
SIDES = (-1, 1)

# First three palette slots are dark alloy, facet, filigree. The rest are Neon.
# Every quad is split along its first-to-third diagonal in the native renderer.
def facet(slot, depth, *pts):
    # A taper can close at either end. Never emit duplicate vertices or
    # zero-area wedges at these tips.
    pts = tuple(dict.fromkeys(pts))
    assert len(pts) in (3, 4)
    assert 1 <= slot <= len(colors)
    def area(a,b,c):
        return (b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
    first = area(*pts[:3])
    assert abs(first) > 1e-6 and (len(pts) == 3 or first*area(pts[0],pts[2],pts[3]) > 0), pts
    shapes.append((slot, depth, pts))


def mix(a, b, t):
    return (a[0] + (b[0]-a[0])*t, a[1] + (b[1]-a[1])*t)


def polar(x, y, angle, r):
    return (x + r*sin(radians(angle)), y + r*cos(radians(angle)))


def bar(slot, depth, a, b, width):
    x, y = a
    u, v = b
    r = width/(2*hypot(u-x, v-y))
    p, q = (v-y)*r, (x-u)*r
    facet(slot, depth, (x+p, y+q), (u+p, v+q), (u-p, v-q), (x-p, y-q))


def diamond(slot, depth, x, y, w, h):
    facet(slot, depth, (x-w, y), (x, y+h), (x+w, y), (x, y-h))


def gem(x, y, w, h, light=4, d=.32):
    for j, (m, factor) in enumerate([(3, 1), (1, .84), (light, .59), (5, .30)]):
        diamond(m, d+j*.014, x, y, w*factor, h*(factor**.83))


def spike(a, b, w, metal=2, light=4, d=.21, cut=.36):
    """A pair of metal bevels with an inset sharp, tapered light channel."""
    x, y = a
    u, v = b
    f = w/hypot(u-x, v-y)
    p, q = (v-y)*f, (x-u)*f
    mx, my = mix(a, b, cut)
    edge = (mx+p, my+q)
    facet(metal, d, a, edge, b)
    facet(1, d, a, b, (mx-p, my-q))
    facet(light, d+.01, mix(edge, (mx, my), .10), mix(edge, (mx, my), .63), b)


def ribbon(cross_sections, bands):
    """Connect pairs of left and right outline points to form a curved blade."""
    for j, ((a, b), (c, e)) in enumerate(zip(cross_sections, cross_sections[1:])):
        for lo, hi, slot, d in bands:
            m = slot[j] if isinstance(slot, list) else slot
            facet(m, d, mix(a, b, lo), mix(a, b, hi), mix(c, e, hi), mix(c, e, lo))


def grip():
    # Shape 1 is replaced at runtime with the replicated handle of these exact dimensions.
    bar(1, .21, (0, -.52), (0, .52), .22)
    for j in range(5):
        y = -.398 + j*.181
        bar(3 if j in (0, 4) else 2, .225, (-.11, y), (.11, y+.06), .05)
    for y in (-.475, .45):
        bar(3, .244, (-.15, y), (.15, y), .077)
    diamond(2, .245, 0, -.615, .147, .225)
    diamond(4, .26, 0, -.615, .075, .125)


def edge(rows, bands):
    """Section list of (height, left, right), from guard to point."""
    ribbon([((lo,y), (hi,y)) for y,lo,hi in rows], bands)


def blade(route, bands):
    """Connect the cutting edge to the spine. Track the actual tip for the trail."""
    edge(route, bands)
    path = [((l+r)/2,y) for y,l,r in route]
    return [(0,.56)] + path[1:], path


def wing(s, x, y, reach, rise, w, light=6, d=.25):
    # A swept, two-plane feather with a bright leading edge.
    a = (s*x, y)
    b = (s*(x+reach), y+rise)
    k = (s*(x+reach*.47), y+rise*.47-w*.52)
    l = (k[0], k[1]-w)
    facet(3, d, a, l, b)
    facet(2, d+.007, a, k, b)
    facet(light, d+.012, a, (k[0], k[1]+w*.74), b)


def crown(y, reach, rise, count, light=6):
    for s in SIDES:
        for i in reversed(range(count)):
            wing(s,.09,y-.054*i,reach-i*.142,rise-i*.183,.223,light,.275-i*.015)
    gem(0,y+.055,.254,.355,4,.32)


def dawn():
    # Sun disk tsuba with a hooked back, flame notches and a forked tassel.
    path = blade([(.56,-.22,.20),(1.27,-.21,.26),(2.3,-.14,.33),(3.55,.09,.47),
                  (4.18,.44,.63),(4.62,.80,.80)],
                 [(0,.12,3,.157),(.12,.43,1,.15),(.43,.65,6,.156),(.65,.86,4,.15),(.86,1,5,.15)])
    for j in range(3):
        spike((-.09+j*.026,1.02+.41*j),(-.43+j*.11,1.52+.50*j),.104,3,4,.175)
    for s in SIDES:
        wing(s,.04,.54,.81,.24+s*.24,.16,4)
        wing(s,.12,.50,.50,.12+s*.24,.11,6)
        spike((s*.12,.55),(s*.41,1.31),.116,3,4,.26)
    for j in range(8):
        bar(3,.258,polar(0,.72,45*j,.4),polar(0,.72,45*(j+1),.4),.066)
    gem(0,.72,.225,.334)
    for i in range(2):
        ribbon([((-.28,.52),(-.41,.52)), ((-.42,-.06),(-.62,-.10)),
                ((-.58,-.43),(-.68,-.47)), ((-.43-.41*i,-.82-.26*i),)*2],
               [(0,.65,2,.10),(.65,1,6,.106)])
    return path


def moon():
    # Inverted crescent and a star cut into a double edged dagger.
    for s in SIDES:
        ribbon([((0,.63),(s*.28,.63)), ((0,1.55),(s*.51,1.55)),
                ((0,1.98),(s*.30,1.98)), ((0,3.42),)*2],
               [(0,.20,4,.18),(.20,.68,2 if s>0 else 1,.17),(.68,.81,3,.16),(.81,1,6,.16)])
        ribbon([((0,.60),(0,.26)), ((s*.46,.73),(s*.66,.48)),
                ((s*.68,1.14),(s*.94,1.13)), ((s*.66,1.68),)*2],
               [(0,.22,4,.244),(.22,.72,2,.24),(.72,1,3,.24)])
        spike((s*.16,.45),(s*.61,.13),.11,2,6,.245)
        diamond(5,.251,s*.8,1.12,.06,.18)
        diamond(6,.19,s*.42,2.08,.058,.14)
    gem(0,.64,.29,.41)
    gem(0,1.56,.255,.56,6,.208)
    diamond(5,.29,0,1.56,.37,.043)
    return [(0,.56),(0,3.42)], [(-.7,1.55),(-.83,1.1),(0,.48),(.83,1.1),(.7,1.55),(0,1.5),(0,3.42)]


def gale():
    # Needle rapier. Three wind vanes and a swept knuckle bow.
    path = blade([(.56,-.14,.14),(1.14,-.29,.29),(1.76,-.156,.156),
                  (3.8,-.108,.108),(4.86,0,0)],
                 [(0,.18,6,.147),(.18,.44,2,.156),(.44,.65,5,.161),(.65,1,4,.144)])
    for s in SIDES:
        for j in range(3):
            spike((s*.05,.48+j*.06),(s*(1.03-.27*j),.78+.49*j+.26*s),.121,3,4,.23+j*.01)
        diamond(6,.15,s*.27,2.1+s*.16,.062,.22)
    ribbon([((-.66,.58),(-.86,.58)), ((-.77,.09),(-.92,.02)),
            ((-.54,-.32),(-.62,-.45)), ((0,-.48),)*2],
           [(0,.62,3,.21),(.62,1,4,.21)])
    gem(0,.73,.23,.47)
    diamond(5,.19,0,1.46,.087,.28)
    return path


def dusk():
    # Violet slit set between stepped platinum shoulders.
    for s in SIDES:
        ribbon([((0,.59),(s*.26,.59)), ((0,1.12),(s*.61,1.12)), ((0,1.52),(s*.4,1.52)),
                ((0,4.09),(s*.39,4.09)), ((s*.053,4.43),(s*.54,4.37)), ((s*.035,5.25),)*2],
               [(0,.235,[4,4,4,4,2],.15),(.235,.35,[6,6,6,1,2],.16),(.35,.47,1,.18),
                (.47,.73,2,.19),(.73,1,3,.16)])
        ribbon([((0,.64),(0,.31)),((s*.49,.52),(s*.62,.42)),((s*.88,.86),(s*.89,.54)),
                ((s*1.19,.26),)*2],[(0,.35,3,.265),(.35,.72,2,.26),(.72,1,1,.26)])
        spike((s*.15,.55),(s*.59,1.12),.134,3,4,.245)
        diamond(6,.19,s*.59,3.82-.67*s,.065,.192)
        spike((s*.27,.58),(s*.87,1.63),.153,3,4,.244)
        spike((s*.41,4.29),(s*.06,3.94),.109,3,4,.203)
        for j in range(5):
            y = 2.00+j*.363
            diamond(6,.202,s*.22,y,.039,.091)
            bar(3,.204,(s*.19,y+.114),(s*.26,y+.176),.026)
    gem(0,.61,.307,.4)
    diamond(4,.214,0,1.25,.241,.55)
    diamond(5,.22,0,1.38,.11,.44)
    diamond(6,.20,0,2.75,.043,1.38)
    return [(0,.56),(0,5.25)],[(0,.57),(0,1.3),(0,4.7),(0,5.23)]


def sun():
    # Broad crescent on one face, small counter blade on the other.
    bar(1,.213,(0,.39),(0,2.91),.285)
    bar(3,.22,(-.068,.42),(-.068,2.61),.058)
    bar(6,.22,(.051,.44),(.051,2.25),.043)
    for y in (.59,1.59,2.83):
        diamond(3,.264,0,y,.23,.204)
        diamond(4,.27,0,y,.095,.098)
    for s,k in [(-1,.64),(1,1)]:
        ribbon([((s*.68*k,2.54-1.49*k),)*2, ((s*.64*k,2.54-.64*k),(s*1.31*k,2.54-.84*k)),
                ((s*.38*k,2.54),(s*1.56*k,2.54)), ((s*.66*k,2.54+.56*k),(s*1.37*k,2.54+.66*k)),
                ((s*.79*k,2.54+1.34*k),)*2],
               [(0,.16,3,.18),(.16,.55,2,.18),(.55,.85,4,.19),(.85,1,6,.16)])
        for j in (-1,0,1):
            spike((0,2.54+j*.14),(s*1.15*k,2.54+j*.49*k),.147,3,6,.23)
    spike((0,2.68),(0,3.54),.213,3,4,.25)
    gem(0,2.54,.39,.565)
    return [(0,.56),(0,2.54),(.79,3.88)],[(.68,1.05),(1.31,1.7),(1.56,2.54),(1.37,3.2),(.79,3.88)]


def tidal():
    # Deep belly, recurve and scalloped coral basket.
    path = blade([(.56,-.21,.21),(1.44,-.32,.28),(2.22,-.28,.36),(3.10,-.084,.83),
                  (3.76,.56,1.00),(4.22,1.22,1.22)],
                 [(0,.17,3,.14),(.17,.45,1,.17),(.45,.66,2,.18),(.66,.90,4,.17),(.90,1,5,.15)])
    for j in range(3):
        spike((.16+j*.18,2.33+j*.4),(.84+j*.16,2.85+j*.42),.115,2,6,.2)
    for j in range(7):
        a = -116+j*29
        end = polar(0,.42,a,1.08-.042*abs(j-3))
        spike((0,.42),end,.19,3,6 if j%2 else 4,.23+.01*j,.61)
        diamond(5,.31,*mix((0,.42),end,.84),.048,.077)
    spike((-.72,.2),(-.62,-.37),.151,3,4,.21)
    spike((-.64,-.32),(0,-.49),.13,3,6,.21)
    gem(0,.5,.27,.37,6)
    return path


def frost():
    # Glacial slab with a diagonal fracture and drifting splinters.
    path = blade([(.56,-.31,.31),(1.67,-.7,.66),(2.39,-.53,.49),(2.62,-.33,.64),
                  (4.14,-.36,.48),(5.36,.36,.36)],
                 [(0,.13,5,.153),(.13,.38,4,.17),(.38,.62,1,.20),(.62,.85,2,.17),(.85,1,6,.15)])
    for j,y in enumerate((1.35,2.30,3.40)):
        spike((-.34,y-.27),(.51-j*.07,y+.56),.088,2,6,.217)
    for s in SIDES:
        for i in range(3):
            spike((s*.08,.51),(s*(1.28-.23*i),.49+.60*i+s*.12),.174,3,6,.24+i*.014)
        for x,y in [(.74,2.43),(.61,3.05),(.35,4.18)]:
            diamond(6,.21,s*(x+.14),y+.2*s,.078,.23)
    gem(0,.83,.364,.72,6)
    return path


def rime():
    # Long ice fangs mirrored about the hands. The outer bevel runs back to a hook.
    path = blade([(.56,-.14,.20), (1.12,-.18,.44), (1.49,-.07,.32),
                  (2.35,.01,.39),(2.98,.13,.41),(3.71,.09,.31),(4.36,-.14,-.14)],
                 [(0,.13,6,.154),(.13,.49,2,.17),(.49,.74,1,.17),(.74,.93,4,.155),(.93,1,6,.145)])
    for j in range(3):
        y = 1.53+j*.71
        spike((.26,y-.37),(.64-.05*j,y),.096,2,6,.182)
        spike((.19,y-.31),(-.19+.10*j,y+.43),.082,3,4,.197)
    for s in SIDES:
        spike((0,.45),(s*.71,.18),.134,3,4,.236)
        spike((s*.08,.42),(s*.55,1.19),.174,3,6,.235)
        spike((s*.06,.38),(s*.46,-.12),.111,2,6,.255)
    gem(.06,.62,.196,.42,6)
    spike((0,-.46),(.11,-1.02),.136,3,4,.26)
    return path


def storm():
    # Stubby grip, split hammer faces and a floating bolt between the jaws.
    bar(1,.26,(0,.45),(0,1.83),.34)
    for s in SIDES:
        bar(3,.275,(s*.13,.52),(s*.13,1.88),.061)
        bar(4,.28,(s*.05,.5),(s*.05,1.98),.026)
        for j in SIDES:
            a = (0,2.34+.30*j)
            b = (s*1.52,2.34+.66*j)
            bar(1,.32,a,b,.38)
            bar(3,.33,a,b,.073)
            spike((s*.44,2.34+j*.37),(s*.98,2.34+j*.94),.16,2,6,.34)
        for x,m,w,h in [(.93,2,.18,.69),(1.09,6,.093,.62),(1.29,1,.33,.71),(1.49,3,.09,.77),(1.62,4,.14,.6)]:
            bar(m,.44,(s*x,2.34-h),(s*x,2.34+h),w)
        diamond(5,.45,s*1.28,2.34,.113,.32)
    diamond(1,.47,0,2.34,.887,1.037)
    diamond(2,.48,0,2.34,.72,.9)
    diamond(1,.49,0,2.34,.61,.78)
    facet(4,.501, (.34,3.10),(-.36,2.23),(.10,2.26))
    facet(5,.51, (-.33,1.53),(.37,2.5),(-.09,2.47))
    return [(0,.56),(0,3.377)],[(-1.63,1.8),(-1.63,2.97),(0,2.37),(1.63,2.97),(1.63,1.8)]


def rift():
    # Forked reaver. A suspended shard hangs in a fault between two hooks.
    for s in SIDES:
        h = .46*s
        ribbon([((0,.58),(s*.33,.58)), ((0,1.31),(s*.74,1.27)), ((s*.16,2.14),(s*.48,2.28)),
                ((s*.31,3.02+h),(s*.94,3.08+h)), ((s*.58,3.59+h),(s*.86,3.82+h)),
                ((s*.28,4.46+h),)*2],
               [(0,.16,6,.16),(.16,.42,2,.18),(.42,.80,1,.19),(.80,1,4,.16)])
        spike((s*.18,.49),(s*1.22,1.06),.197,2,6,.243)
        spike((s*.16,.47),(s*.74,.18),.143,3,4,.252)
        spike((s*.34,2.13),(s*1.02,2.80+h),.164,2,4,.226)
    gem(0,.77,.34,.61)
    diamond(4,.158,0,2.86,.172,.68)
    diamond(5,.17,0,2.86,.046,.37)
    return [(0,.56),(0,2.18),(.28,4.92)],[(-.28,4),(-.67,2.62),(0,1.17),(.51,2.79),(.75,4.16),(.28,4.92)]


def dragon():
    # A dragon's saw-backed chopping blade with a red eye in the jaw.
    path = blade([(.56,-.21,.24),(1.35,-.33,.57),(2.17,-.28,.79),(3.46,-.32,.98),
                  (4.27,.09,1.05),(4.63,1.21,1.21)],
                 [(0,.19,2,.18),(.19,.56,1,.21),(.56,.68,3,.195),(.68,.93,4,.174),(.93,1,6,.158)])
    for j in range(4):
        y = 1.3+j*.66
        spike((-.04,y),(-.89+j*.105,y+.99),.206,2,4,.246)
        spike((-.32,y+.32),(.51+j*.05,y+.55),.088,3,6,.249)
    spike((-.08,.43),(-1.16,.79),.191,3,4,.263)
    spike((.08,.43),(1.12,1.23),.236,3,4,.265)
    spike((-.27,.98),(.76,1.36),.22,2,6,.275)
    gem(.04,.92,.286,.421,4)
    diamond(1,.38,.04,.92,.031,.161)
    return path


def phoenix():
    # Black flamberge, tapering red fissure, offset hooked barbs.
    path = blade([(.56,-.23,.24),(1.26,-.36,.43),(1.84,-.5,.29),(2.7,-.25,.52),
                  (3.41,-.45,.32),(4.13,-.19,.51),(4.92,.76,.76)],
                 [(0,.095,4,.15),(.095,.41,1,.179),(.41,.54,4,.18),(.54,.60,6,.182),
                  (.60,.87,1,.20),(.87,1,2,.15)])
    for s in SIDES:
        for j in range(3):
            y = 1.13+j*1.12+.16*s
            spike((s*.15,y),(s*(.86-.06*j),y+.64),.16,2,4,.219)
            spike((s*.255,y+.18),(s*.46,y+.81),.129,1,4,.226)
        wing(s,.06,.52,1.12,.42,.25,4)
        spike((s*.17,.5),(s*.66,.16),.103,2,4,.26)
    spike((.10,3.87),(-.87,3.23),.254,2,6,.241)
    gem(0,.62,.32,.48)
    # Short chain with alternating edge-on links, terminating in an iron hook.
    nodes = [(-.03,-.65),(-.42,-.64),(-.81,-.54),(-1.14,-.34),(-1.41,-.05),
             (-1.58,.29),(-1.72,.66),(-1.78,1.04),(-1.78,1.42)]
    for j,(a,b) in enumerate(zip(nodes,nodes[1:])):
        p,q = mix(a,b,-.12),mix(a,b,1.12)
        if j%2 == 0:
            bar(1,.148,p,q,.202)
            bar(3,.157,p,q,.062)
        else:
            bar(2,.184,p,q,.216)
            bar(1,.194,mix(a,b,.1),mix(a,b,.9),.087)
            diamond(4,.21,*a,.042,.044)
    ribbon([((-1.7,1.28),(-1.87,1.28)),((-1.71,1.67),(-2.12,1.64)),
            ((-1.54,1.96),(-1.79,2.34)),((-1.17,1.83),(-1.26,2.16)),((-1.04,1.58),)*2],
           [(0,.62,2,.175),(.62,.84,3,.17),(.84,1,4,.16)])
    return path


def astral():
    # Palm-held ring. The hand fits through the open centre, no supporting pole.
    def at(a,r):
        return polar(0,.63,a,r)
    for j in range(12):
        a = j*30
        ribbon([(at(b,1.19),at(b,1.55)) for b in (a,a+30)],
               [(0,.20,3,.192),(.20,.59,1,.197),(.59,.86,4,.195),(.86,1,6,.18)])
        if j%2 == 0:
            spike(at(a,1.29),at(a+33,2.05),.214,2,6,.215)
            diamond(5,.28,*at(a,1.36),.061,.122)
    for s in SIDES:
        spike((0,.47),(s*1.36,.63),.135,3,6,.21)
    spike((0,.48),(0,1.24),.24,2,4,.235)
    spike((0,1.95),(0,2.72),.215,3,6,.227)
    gem(0,.56,.25,.36)
    return [(0,.56),(0,2.72)],[at(i*15,1.56) for i in range(25)]


def prism():
    # Cathedral point, gold feathers and a split emerald sunbeam.
    for s in SIDES:
        ribbon([((0,.59),(s*.18,.59)), ((0,1.16),(s*.48,1.16)), ((0,1.85),(s*.33,1.85)),
                ((0,5.02),(s*.29,5.02)), ((0,5.54),)*2],
               [(0,.14,4,.177),(.14,.47,2,.195),(.47,.64,4,.194),(.64,.78,1,.17),(.78,1,3,.152)])
        spike((s*.14,.63),(s*.44,1.86),.107,3,6,.22)
        diamond(5,.228,s*.53,2.4+.59*s,.047,.142)
        diamond(4,.22,s*.48,3.61+.54*s,.044,.14)
        for j in range(8):
            diamond(6,.21,s*.22,1.76+.38*j,.026,.080)
        spike((s*.24,.81),(s*.54,2.22),.103,3,4,.223)
    crown(.61,1.38,.71,4)
    gem(0,1.38,.185,.578,4,.25)
    gem(0,-.65,.206,.309,4,.274)
    return [(0,.56),(0,5.54)],[(-1.34,1.27),(0,.64),(1.34,1.27),(0,1.36),(0,5.54)]


def sovereign():
    # Cleft ice crown guard with twin suspended blades and a central glacier.
    for s in SIDES:
        ribbon([((0,.58),(s*.21,.58)), ((0,1.52),(s*.53,1.52)), ((0,2.37),(s*.31,2.37)),
                ((0,4.71),(s*.41,4.71)), ((0,5.78),)*2],
               [(0,.15,6,.184),(.15,.45,1,.197),(.45,.79,2,.174),(.79,1,5,.158)])
        ribbon([((s*.39,1.14),)*2, ((s*.67,2.39),(s*.93,2.53)),
                ((s*.51,3.35),(s*.72,3.91)), ((s*.55,4.43),)*2],
               [(0,.46,4,.143),(.46,.75,3,.139),(.75,1,6,.139)])
        spike((s*.08,.49),(s*1.33,1.49),.23,3,6,.23)
        spike((s*.16,.56),(s*.97,.23),.161,2,4,.26)
        spike((s*.27,1.44),(s*1.22,2.33),.133,3,6,.22)
        diamond(5,.15,s*1.03,3.26,.083,.26)
    gem(0,1.74,.266,.77,6,.235)
    gem(0,.68,.33,.54,4)
    diamond(5,.237,0,3.9,.08,.77)
    return [(0,.56),(0,5.78)],[(-.54,4.36),(-.81,2.52),(0,.68),(.81,2.52),(.54,4.36),(0,3.76),(0,5.78)]


DESIGNS = [
    ('wooden_katana', 'Dawn Katana', dawn, '211327 90253A FFBA59 FFA305 FFF2AE FF4319'),
    ('iron_kunai_blade', 'Moonfang Dagger', moon, '141738 4F659D E6EDFF 6466FF FFFFFF 74E4FF'),
    ('gale_wind_katana', 'Gale Rapier', gale, '052648 087890 C0FBE8 06EBDC E8FFFF 17ABFF'),
    ('dusk_mace', 'Dusk Claymore', dusk, '1D103B 71699D DEDFFF AC25FF F9CFFF D874FF'),
    ('sunstone_cleaver', 'Sunfire Axe', sun, '421127 AD2613 FFB655 FF5405 FFF7C0 FFA700'),
    ('coral_fan', 'Tidal Cutlass', tidal, '12204A 056777 FADD86 00F6D1 E6FFFD FF5187'),
    ('frostbite_greatsword', 'Frostfang', frost, '101845 3145BA AFC8FF 006FFF D0FFFF 49E8FF'),
    ('twin_fang_blades', 'Rime Fangs', rime, '121536 1259AC C6D9FF 006AFF DEF9FF 00C9FF'),
    ('stormbreaker_odachi', 'Storm Maul', storm, '121230 3B5598 F6B74A FFE600 FFFED2 20AAFF'),
    ('void_rift_katana', 'Rift Reaver', rift, '110818 4B1C83 BDB1F3 8B18FF F6BFFF FF2DBF'),
    ('dragon_halberd', 'Dragon Cleaver', dragon, '1B0E23 7F1422 D48028 FF260C FFE982 FF8B0B'),
    ('crimson_demon_blade', 'Phoenix Flamberge', phoenix, '120B15 49313F 9F6872 FF0319 FFE3AA FF2F0A'),
    ('astral_chakram', 'Astral Chakram', astral, '171341 3E4CB6 FFC763 5336FF F5FFFF 18EDFF'),
    ('celestial_rail_blade', 'Emerald Seraph', prism, '123827 00782C F3B72A 00FD44 ECFFA5 62FF3F'),
    ('glacial_sovereign', 'Glacial Sovereign', sovereign, '112450 2176AE B9E9FF 00A5FF F5FFFF 32FDFF'),
]


def linear(h):
    return tuple((int(h[i:i+2], 16)/255)**2.2 for i in (0, 2, 4)) + (1,)


def export(name):
    verts, faces, slots = [], [], []
    for mat, depth, points in shapes:
        n, k = len(points), len(verts)
        for z in [-depth/2, depth/2]:
            verts.extend((x/STUDS_PER_METER, z/STUDS_PER_METER, y/STUDS_PER_METER) for x,y in points)
        faces.extend([list(range(k, k+n)), list(reversed(range(k+n, k+2*n)))])
        for a in range(n):
            b = (a+1)%n
            faces.append([k+a, k+b, k+b+n, k+a+n])
        slots.extend([mat-1]*(n+2))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    assert not mesh.validate()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    for j, c in enumerate(colors):
        mat = bpy.data.materials.new(name+str(j))
        mat.diffuse_color = linear(c)
        mat.use_nodes = True
        bs = mat.node_tree.nodes.get('Principled BSDF')
        bs.inputs['Base Color'].default_value = linear(c)
        bs.inputs['Metallic'].default_value = .68 if j<3 else .14
        bs.inputs['Roughness'].default_value = .33
        if j>=3:
            bs.inputs['Emission Color'].default_value = linear(c)
            bs.inputs['Emission Strength'].default_value = 3 if j==4 else 1.72
        mesh.materials.append(mat)
    for face, mat_id in zip(mesh.polygons, slots):
        face.material_index = mat_id
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.ops.export_scene.fbx(filepath=str(OUT/(name+'.fbx')), use_selection=True,
                             axis_forward='-Z', axis_up='Y', bake_space_transform=True,
                             mesh_smooth_type='FACE', apply_scale_options='FBX_SCALE_ALL')
    tris = sum(len(f)-2 for f in faces)
    assert tris<1500
    manifest = {'id':name, 'mesh_count':1, 'triangles':tris,
                'extents_meters':dict(zip('xyz',[round(v,4) for v in obj.dimensions])),
                'expected_studs_length':round(obj.dimensions.z*STUDS_PER_METER,3),
                'fbx':'assets/models/eclipse/weapons/'+name+'.fbx'}
    (OUT/(name+'.manifest.json')).write_text(json.dumps(manifest,indent=2)+'\n')
    return obj


def native(tier, name, spine, aura):
    tx, ty = spine[-1]
    def array(values):
        if len(values)<=3:
            return '{ '+', '.join(values)+' }'
        return '{\n'+''.join('\t\t\t'+value+',\n' for value in values)+'\t\t}'

    def vec2s(points):
        return array([f'Vector2.new({x:.5f}, {y:.5f})' for x,y in points])

    assert all(p[1] < q[1] for p, q in zip(spine,spine[1:]))
    spine = [(x,(y-.56)/(ty-.56)) for x,y in spine]
    lua.extend([f'\t{name} = {{', f'\t\tTier = {tier},',
                f'\t\tTip = Vector3.new({tx:.5f}, {ty:.5f}, 0),',
                '\t\tPalette = '+array(['Color3.fromHex("'+h+'")' for h in colors])+',',
                '\t\tSpine = '+vec2s(spine)+',', '\t\tAuraPath = '+vec2s(aura)+',',
                '\t\tShapes = {'])
    for m,d,pts in shapes:
        lua.append('\t\t\t{ '+f'{m}, {d:.3f}, '+', '.join(f'{x:.5f}, {y:.5f}' for x,y in pts)+' },')
    lua.extend(['\t\t},','\t},'])


objects = []
lua = ['--!strict', '-- Generated by tools/blender_scripts/gen_weapon_collection.py.', 'return {']
for tier, (name, label, design, palette) in enumerate(DESIGNS,1):
    colors = palette.split()
    shapes = []
    grip()
    spine, aura = design()
    original=len(shapes)
    # A split knuckle guard, with stepped luminous quillons and inset stones.
    for side in SIDES:
        extent=.57+.041*tier
        for tooth in range(1+(tier-1)%3):
            root_pt=(side*(.09+.13*tooth),.48+.05*tooth)
            end=(side*(extent+.11*tooth),.12+.17*tooth+.12*((tier-1)//3))
            spike(root_pt,end,.105,metal=3,light=4,d=.365)
        diamond(5,.38,side*.22,.50,.06,.117)
    if sum(len(p)*4-4 for _,_,p in shapes)>=1500:
        del shapes[original:]
        for s in SIDES:
            facet(4,.35,(s*.12,.59),(s*.46,.48),(s*.79,.18))
    native(tier, name, spine, aura)
    objects.append(export(name))
(ROOT/'src/replicated/Shared/Voxels/BladeGeometry.luau').write_text(
    '\n'.join(lua+['}'])+'\n', newline='\n')


# The catalogue and icon cameras are set up after export so all FBX pivots remain at the hand.
def setup():
    scene = bpy.context.scene
    scene.world = bpy.data.worlds.new("Night")
    scene.world.color = (.12, .16, .24)
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 8
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 2
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGBA'
    scene.view_settings.view_transform = 'Khronos PBR Neutral'
    bpy.ops.object.camera_add(location=(0,-9,0), rotation=(pi/2,0,0))
    scene.camera = bpy.context.object
    scene.camera.data.type = 'ORTHO'
    for x,z,rotation,power in [(-3,3,1.06,610),(3,-2,1.99,540)]:
        bpy.ops.object.light_add(type='AREA',location=(x,-3,z),rotation=(rotation,0,0))
        lamp = bpy.context.object.data
        lamp.energy = power
        lamp.size = 6
    # The paired style is a single mirrored master in the client too.
    groups = [[o] for o in objects]
    for group in groups:
        if group[0].name == 'twin_fang_blades':
            twin = group[0].copy()
            bpy.context.collection.objects.link(twin)
            group.append(twin)
    return scene, groups


def pose(group, x, z, max_width, max_height, tilt):
    # Frame the actual projected vertices, important for wide heads and the skewed scythe.
    for index,obj in enumerate(group):
        side = -1 if index else 1
        obj.location = (side*.204 if len(group)>1 else 0, 0, 0)
        obj.scale = (side,1,1)
        obj.rotation_euler = (0, side*.08 if len(group)>1 else radians(tilt), side*.22)
    bpy.context.view_layer.update()
    pts = [o.matrix_world@v.co for o in group for v in o.data.vertices]
    left, right = min(p.x for p in pts), max(p.x for p in pts)
    bottom, top = min(p.z for p in pts), max(p.z for p in pts)
    k = min(max_width/(right-left), max_height/(top-bottom))
    for obj in group:
        obj.scale *= k
        obj.location.x = x + (obj.location.x-(left+right)/2)*k
        obj.location.z = z - (bottom+top)*k/2


def icons(scene, groups):
    out = ROOT/'assets/textures/weapons'
    out.mkdir(exist_ok=True, parents=True)
    scene.render.film_transparent = True
    scene.render.resolution_x = scene.render.resolution_y = 256
    scene.camera.data.ortho_scale = 2
    scene.cycles.samples = 12
    for group in groups:
        for obj in group:
            obj.hide_render = True
    for group in groups:
        for obj in group:
            obj.hide_render = False
        tilt = {'void_rift_katana':19,'coral_fan':8,'astral_chakram':24,
                'stormbreaker_odachi':32,'sunstone_cleaver':31}.get(group[0].name,42)
        pose(group,0,0,1.84,1.84,tilt)
        scene.render.filepath = str(out/(group[0].name+'.png'))
        bpy.ops.render.render(write_still=True)
        for obj in group:
            obj.hide_render = True
    for group in groups:
        for obj in group:
            obj.hide_render = False


def emission(name, rgba, intensity=1):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    graph = mat.node_tree
    shader = graph.nodes.new('ShaderNodeEmission')
    shader.inputs['Color'].default_value = rgba
    shader.inputs['Strength'].default_value = intensity
    graph.links.new(shader.outputs[0], graph.nodes['Material Output'].inputs['Surface'])
    return mat


def backdrop(color):
    mat = emission("Sky", linear(color))
    graph = mat.node_tree
    coord = graph.nodes.new('ShaderNodeTexCoord')
    distance = graph.nodes.new('ShaderNodeVectorMath')
    distance.operation = 'DISTANCE'
    distance.inputs[1].default_value = (.5,.5,.57)
    graph.links.new(coord.outputs['Generated'], distance.inputs[0])
    ramp = graph.nodes.new('ShaderNodeValToRGB')
    ramp.color_ramp.interpolation = 'EASE'
    ramp.color_ramp.elements[0].color = tuple(.105*v+.009 for v in linear(color)[:3])+(1,)
    ramp.color_ramp.elements[1].position = .62
    ramp.color_ramp.elements[1].color = linear('0C1222')
    ramp.color_ramp.elements.new(.44).color = linear('171F33')
    graph.links.new(distance.outputs['Value'], ramp.inputs[0])
    graph.links.new(ramp.outputs[0], graph.nodes['Emission'].inputs[0])
    return mat


def plaque(x, z, width, height, mat, y=1, angle=0):
    mesh = bpy.data.meshes.new("Plaque")
    mesh.from_pydata([(a*width/2,0,b*height/2) for a,b in [(-1,-1),(1,-1),(1,1),(-1,1)]],
                       [],[(0,1,2,3)])
    ob = bpy.data.objects.new("Plaque",mesh)
    bpy.context.collection.objects.link(ob)
    ob.location = (x,y,z)
    ob.rotation_euler.y = angle
    mesh.materials.append(mat)
    ob.visible_diffuse = ob.visible_glossy = ob.visible_shadow = False


def lettering(x, z, label, font, size, mat):
    bpy.ops.object.text_add(location=(x,.82,z),rotation=(pi/2,0,0))
    ob = bpy.context.object
    ob.data.body = label
    if font:
        ob.data.font = font
    ob.data.size = size
    ob.data.space_character = 1.12
    ob.data.align_x = 'CENTER'
    ob.data.align_y = 'CENTER'
    ob.data.materials.append(mat)
    ob.visible_diffuse = ob.visible_glossy = ob.visible_shadow = False
    bpy.context.view_layer.update()
    if ob.dimensions.x>1.81:
        ob.data.size *= 1.81/ob.dimensions.x


def studio_finish(groups):
    """Cel-shaded key light for the poster only. The FBX masters retain their PBR materials."""
    for group, design in zip(groups, DESIGNS):
        mesh = group[0].data
        for i, color in enumerate(design[-1].split()):
            mat = emission("Studio", linear(color))
            mesh.materials[i] = mat
            shader = mat.node_tree.nodes['Emission']
            if i>=3:
                shader.inputs['Strength'].default_value = 3 if i==4 else 2
                continue
            # Front faces retain the palette, bevels darken in proportion to the key light.
            graph = mat.node_tree
            normal = graph.nodes.new("ShaderNodeNewGeometry").outputs["Normal"]
            key = graph.nodes.new("ShaderNodeVectorMath")
            key.operation = 'DOT_PRODUCT'
            key.inputs[1].default_value = (.25,-.85,.21)
            graph.links.new(normal, key.inputs[0])
            fill = graph.nodes.new("ShaderNodeMath")
            fill.operation = 'ADD'
            fill.inputs[1].default_value = .34
            graph.links.new(key.outputs['Value'], fill.inputs[0])
            graph.links.new(fill.outputs[0], shader.inputs['Strength'])


def catalogue(scene, groups):
    scene.render.film_transparent = False
    scene.render.resolution_x, scene.render.resolution_y = 2000, 1440
    scene.camera.data.ortho_scale = 10
    scene.cycles.samples = 24
    scene.cycles.max_bounces = 0
    scene.cycles.use_denoising = False
    studio_finish(groups)
    gold = emission('Inlay',linear('A08662'))
    ivory = emission('Ivory',linear('EEF2FF'))
    border = emission('Frame',linear('424860'))
    plaque(0,0,10.2,7.4,border,1.2)
    fontpath = Path('C:/Windows/Fonts/constanb.ttf')
    font = bpy.data.fonts.load(str(fontpath)) if fontpath.is_file() else None
    for i,group in enumerate(groups):
        name,label,_,palette = DESIGNS[i]
        x,z = (i%5-2)*2, (1-i//5)*2.4
        light = palette.split()[3]
        accent = emission('Light',linear(light))
        plaque(x,z,1.992,2.392,backdrop(light))
        plaque(x,z-.86,.045,.045,accent,.90,pi/4)
        for s in SIDES:
            plaque(x+s*.283,z-.86,.43,.004,gold,.9)
        lettering(x,z-1.006,label.upper(),font,.123,ivory)
        lettering(x-.815,z+1.025,f'{i+1:02}',font,.102,accent)
        tilt = {'void_rift_katana':-14,'coral_fan':0,'astral_chakram':0,
                'stormbreaker_odachi':9,'glacial_sovereign':0,'dragon_halberd':14,
                'celestial_rail_blade':8,'gale_wind_katana':14}.get(name,11)
        pose(group,x,z+.151,1.76,1.78,tilt)
    tree = bpy.data.node_groups.new("Bloom","CompositorNodeTree")
    scene.compositing_node_group = tree
    tree.interface.new_socket(name='Image',in_out='OUTPUT',socket_type='NodeSocketColor')
    output = tree.nodes.new("NodeGroupOutput")
    render = tree.nodes.new('CompositorNodeRLayers')
    glow = tree.nodes.new("CompositorNodeGlare")
    glow.inputs['Type'].default_value = 'Fog Glow'
    glow.inputs['Quality'].default_value = 'High'
    glow.inputs['Threshold'].default_value = 1.10
    glow.inputs['Strength'].default_value = .71
    glow.inputs['Size'].default_value = .54
    tree.links.new(render.outputs['Image'],glow.inputs['Image'])
    tree.links.new(glow.outputs['Image'],output.inputs[0])
    scene.render.filepath = str(OUT/'collection.png')
    bpy.ops.render.render(write_still=True)


if '--models-only' not in sys.argv:
    scene, groups = setup()
    if '--no-icons' not in sys.argv:
        icons(scene, groups)
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"Armory.blend"),compress=True)
    catalogue(scene, groups)

