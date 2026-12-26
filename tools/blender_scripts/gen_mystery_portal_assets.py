"""
Blender 5.3.1 headless generator for the Blade Hunt Mystery Summoning Portal &
Magic Circle 3D Asset Pack (Preview & Production Export).

Usage:
    blender -b -P tools/blender_scripts/gen_mystery_portal_assets.py

Outputs in assets/models/MysteryPortal/:
    - MysteryPortalPack.blend
    - FBX/Prop_Mystery_SkyPortal_01.fbx     (Overhead celestial astrolabe portal)
    - FBX/Prop_Mystery_SummonGate_01.fbx    (Standing monumental mystery portal arch)
    - FBX/Prop_Mystery_AltarRing_01.fbx     (3D ground arcane magic circle frame)
    - GLB/<name>.glb                        (glTF binary exports)
    - counts.json                           (Tri counts, bounds, pivot specs)
    - preview_02_sky_portal.png             (Multi-angle studio render of Sky Portal)
    - preview_03_standing_gate.png          (Multi-angle studio render of Standing Gate)
    - preview_04_altar_ring.png             (Multi-angle studio render of Altar Ring + Circle)
    - preview_05_full_summon_scene.png      (Hero in-context Mystery Summoning scene render)
"""

from __future__ import annotations

import json
import math
from math import cos, pi, sin, tau
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector as V

ROOT = Path(__file__).resolve().parents[2]
VFX_DIR = ROOT / "assets" / "vfx" / "MysteryPortalPack"
OUT_DIR = ROOT / "assets" / "models" / "MysteryPortal"
FBX_DIR = OUT_DIR / "FBX"
GLB_DIR = OUT_DIR / "GLB"
TMP_DIR = OUT_DIR / "_renders"

for d in (OUT_DIR, FBX_DIR, GLB_DIR, TMP_DIR):
    d.mkdir(parents=True, exist_ok=True)


def hex_to_linear(hex_str: str) -> tuple[float, float, float, float]:
    r, g, b = [int(hex_str[i : i + 2], 16) / 255.0 for i in (0, 2, 4)]
    def s2l(c: float) -> float:
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (s2l(r), s2l(g), s2l(b), 1.0)


def make_pbr_mat(
    name: str,
    hex_col: str,
    roughness: float = 0.45,
    metallic: float = 0.15,
    emissive: float = 0.0,
) -> bpy.types.Material:
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    col = hex_to_linear(hex_col)
    if bsdf:
        bsdf.inputs["Base Color"].default_value = col
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        if emissive > 0.0 and "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = col
            bsdf.inputs["Emission Strength"].default_value = emissive
    return mat


def make_emissive_tex_mat(name: str, image_path: Path, strength: float = 2.6, alpha_boost: float = 1.0) -> bpy.types.Material:
    """Create a transparent emissive material mapped to one of our RGBA VFX PNGs."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    if hasattr(mat, "blend_method"):
        mat.blend_method = "BLEND"
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    mix = nt.nodes.new("ShaderNodeMixShader")
    trans = nt.nodes.new("ShaderNodeBsdfTransparent")
    emis = nt.nodes.new("ShaderNodeEmission")
    emis.inputs["Strength"].default_value = strength

    tex = nt.nodes.new("ShaderNodeTexImage")
    img = bpy.data.images.load(str(image_path), check_existing=True)
    img.colorspace_settings.name = "sRGB"
    tex.image = img

    if alpha_boost != 1.0:
        math_n = nt.nodes.new("ShaderNodeMath")
        math_n.operation = "MULTIPLY"
        math_n.use_clamp = True
        math_n.inputs[1].default_value = alpha_boost
        nt.links.new(tex.outputs["Alpha"], math_n.inputs[0])
        nt.links.new(math_n.outputs["Value"], mix.inputs["Fac"])
    else:
        nt.links.new(tex.outputs["Alpha"], mix.inputs["Fac"])

    nt.links.new(tex.outputs["Color"], emis.inputs["Color"])
    nt.links.new(trans.outputs["BSDF"], mix.inputs[1])
    nt.links.new(emis.outputs["Emission"], mix.inputs[2])
    nt.links.new(mix.outputs["Shader"], out.inputs["Surface"])
    return mat


def make_palette_mats() -> dict[str, bpy.types.Material]:
    return {
        "Obsidian": make_pbr_mat("M_Obsidian", "1C1538", roughness=0.42, metallic=0.22),
        "Slate": make_pbr_mat("M_Slate", "2F255A", roughness=0.52, metallic=0.18),
        "Gold": make_pbr_mat("M_Gold", "F5C451", roughness=0.24, metallic=0.88),
        "GoldGlow": make_pbr_mat("M_GoldGlow", "FFD86B", roughness=0.20, metallic=0.40, emissive=3.2),
        "VioletGlow": make_pbr_mat("M_VioletGlow", "B25CFF", roughness=0.18, metallic=0.05, emissive=4.5),
        "CyanGlow": make_pbr_mat("M_CyanGlow", "5AF2FF", roughness=0.15, metallic=0.05, emissive=5.2),
        "Crystal": make_pbr_mat("M_Crystal", "8CEAFF", roughness=0.12, metallic=0.10, emissive=2.8),
        "Void": make_pbr_mat("M_Void", "0A0618", roughness=0.85, metallic=0.0),
    }


def bm_add_box(bm: bmesh.types.BMesh, size: tuple[float, float, float], mat_idx: int, matrix: Matrix) -> None:
    sx, sy, sz = size
    m = matrix @ Matrix.Diagonal((sx, sy, sz, 1.0))
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    for v in res["verts"]:
        for f in v.link_faces:
            f.material_index = mat_idx


def bm_add_oct_prism(
    bm: bmesh.types.BMesh,
    r_bot: float,
    r_top: float,
    height: float,
    segs: int,
    mat_idx: int,
    matrix: Matrix,
) -> None:
    res = bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=segs,
        radius1=r_bot,
        radius2=r_top,
        depth=height,
        matrix=matrix,
    )
    for v in res["verts"]:
        for f in v.link_faces:
            f.material_index = mat_idx


def bm_add_crystal(bm: bmesh.types.BMesh, rx: float, ry: float, h_bot: float, h_top: float, mat_idx: int, matrix: Matrix, sides: int = 6) -> None:
    """Double-terminated faceted crystal prism."""
    v_top = bm.verts.new(matrix @ V((0, 0, h_top)))
    v_bot = bm.verts.new(matrix @ V((0, 0, -h_bot)))
    ring = []
    for i in range(sides):
        a = tau * i / sides
        ring.append(bm.verts.new(matrix @ V((rx * cos(a), ry * sin(a), 0.0))))
    for i in range(sides):
        i2 = (i + 1) % sides
        f1 = bm.faces.new((ring[i], ring[i2], v_top))
        f1.material_index = mat_idx
        f2 = bm.faces.new((ring[i2], ring[i], v_bot))
        f2.material_index = mat_idx


def bm_add_swept_ring(
    bm: bmesh.types.BMesh,
    radius: float,
    profile_pts: list[tuple[float, float]],
    segs: int,
    mat_idx: int,
    matrix: Matrix,
    arc_start: float = 0.0,
    arc_end: float = tau,
    closed: bool = True,
) -> None:
    """Sweep a 2D (radial_offset, z_offset) profile around Z axis to create a crisp beveled ring or arch."""
    pcount = len(profile_pts)
    rings = []
    steps = segs if closed else segs + 1
    for i in range(steps):
        frac = i / segs
        ang = arc_start + (arc_end - arc_start) * frac
        ca, sa = cos(ang), sin(ang)
        rverts = []
        for dr, dz in profile_pts:
            rr = radius + dr
            rverts.append(bm.verts.new(matrix @ V((rr * ca, rr * sa, dz))))
        rings.append(rverts)

    seg_count = segs if closed else segs
    for i in range(seg_count):
        r0 = rings[i]
        r1 = rings[(i + 1) % len(rings)]
        for j in range(pcount):
            j2 = (j + 1) % pcount
            f = bm.faces.new((r0[j], r1[j], r1[j2], r0[j2]))
            f.material_index = mat_idx

    if not closed:
        f_start = bm.faces.new(list(reversed(rings[0])))
        f_start.material_index = mat_idx
        f_end = bm.faces.new(rings[-1])
        f_end.material_index = mat_idx


def finalize_object(name: str, bm: bmesh.types.BMesh, mats: list[bpy.types.Material], col: bpy.types.Collection) -> bpy.types.Object:
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    for p in me.polygons:
        p.use_smooth = False  # Stylized crisp low-poly faceted look
    me.update()
    obj = bpy.data.objects.new(name, me)
    col.objects.link(obj)
    return obj


def make_uv_quad(
    name: str,
    width: float,
    height: float,
    mat: bpy.types.Material,
    col: bpy.types.Collection,
    matrix: Matrix,
) -> bpy.types.Object:
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")
    hw, hh = width * 0.5, height * 0.5
    v0 = bm.verts.new(matrix @ V((-hw, -hh, 0)))
    v1 = bm.verts.new(matrix @ V((hw, -hh, 0)))
    v2 = bm.verts.new(matrix @ V((hw, hh, 0)))
    v3 = bm.verts.new(matrix @ V((-hw, hh, 0)))
    f = bm.faces.new((v0, v1, v2, v3))
    uvs = [(0, 0), (1, 0), (1, 1), (0, 1)]
    for loop, uv in zip(f.loops, uvs):
        loop[uv_layer].uv = uv
    bmesh.ops.triangulate(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat)
    me.update()
    obj = bpy.data.objects.new(name, me)
    col.objects.link(obj)
    return obj


# ==============================================================================
# ASSET 1: Prop_Mystery_SkyPortal_01 (Overhead Celestial Astrolabe Rift Portal)
# ==============================================================================
def build_sky_portal(mats: dict[str, bpy.types.Material], vortex_mat: bpy.types.Material) -> tuple[bpy.types.Collection, list[bpy.types.Object]]:
    col = bpy.data.collections.new("Prop_Mystery_SkyPortal_01")
    bpy.context.scene.collection.children.link(col)
    mat_list = [mats["Obsidian"], mats["Slate"], mats["Gold"], mats["GoldGlow"], mats["VioletGlow"], mats["CyanGlow"]]
    I_OBS, I_SLATE, I_GOLD, I_GGLOW, I_VGLOW, I_CGLOW = 0, 1, 2, 3, 4, 5

    # 1. Main Sculpted Celestial Astrolabe Ring (radius ~ 7.4 studs)
    bm = bmesh.new()
    # Thick chamfered obsidian hexagonal profile
    chassis_prof = [
        (-0.75, -0.42),
        (0.75, -0.42),
        (1.05, -0.15),
        (1.05, 0.15),
        (0.75, 0.42),
        (-0.75, 0.42),
        (-0.98, 0.16),
        (-0.98, -0.16),
    ]
    bm_add_swept_ring(bm, 7.2, chassis_prof, 24, I_OBS, Matrix.Identity(4))

    # Top & bottom golden trim bevels + inner glowing violet energy rim
    gold_prof = [(-0.22, -0.14), (0.22, -0.14), (0.30, 0.0), (0.22, 0.14), (-0.22, 0.14)]
    bm_add_swept_ring(bm, 7.95, gold_prof, 24, I_GOLD, Matrix.Translation((0, 0, 0.34)))
    bm_add_swept_ring(bm, 7.95, gold_prof, 24, I_GOLD, Matrix.Translation((0, 0, -0.34)))

    neon_prof = [(-0.18, -0.16), (0.18, -0.16), (0.18, 0.16), (-0.18, 0.16)]
    bm_add_swept_ring(bm, 6.18, neon_prof, 24, I_VGLOW, Matrix.Identity(4))

    # 8 Sculpted Runic Keystone Brackets straddling the ring every 45°
    for i in range(8):
        ang = tau * i / 8.0
        rot_z = Matrix.Rotation(ang, 4, "Z")
        is_cardinal = (i % 2 == 0)

        # Heavy sculpted obsidian clasp
        bm_add_box(bm, (2.35, 1.45 if is_cardinal else 1.10, 1.38 if is_cardinal else 1.15), I_SLATE, rot_z @ Matrix.Translation((7.25, 0, 0)))
        # Gold trim collar
        bm_add_box(bm, (2.52, 0.42, 1.48 if is_cardinal else 1.24), I_GOLD, rot_z @ Matrix.Translation((7.25, 0, 0)))
        # Glowing inward-pointing crystal chevron on underside + topside
        c_mat = I_CGLOW if is_cardinal else I_VGLOW
        bm_add_crystal(bm, 0.34, 0.34, 0.55, 0.78, c_mat, rot_z @ Matrix.Translation((6.05, 0, 0)) @ Matrix.Rotation(-pi / 2, 4, "Y"), sides=4)

        if is_cardinal:
            # Sweeping outer cardinal crown spire + floating star diamond
            bm_add_crystal(bm, 0.65, 0.48, 0.65, 2.35, I_GOLD, rot_z @ Matrix.Translation((8.95, 0, 0)) @ Matrix.Rotation(pi / 2, 4, "Y"), sides=4)
            bm_add_crystal(bm, 0.38, 0.38, 0.85, 0.85, I_CGLOW, rot_z @ Matrix.Translation((10.95, 0, -0.15)), sides=4)
        else:
            # Secondary floating prism shard orbiting off diagonal points
            bm_add_crystal(bm, 0.42, 0.32, 0.75, 1.15, I_VGLOW, rot_z @ Matrix.Translation((9.45, 0, -0.35)) @ Matrix.Rotation(0.32, 4, "Y"), sides=5)

    chassis_obj = finalize_object("SkyPortal_Chassis", bm, mat_list, col)

    # 2. Separate Tilted Gyroscopic Rune Ring A (Gold + glowing star beads — spins independently in Roblox)
    bm_ga = bmesh.new()
    ga_prof = [(-0.16, -0.12), (0.16, -0.12), (0.20, 0.0), (0.16, 0.12), (-0.16, 0.12)]
    tilt_a = Euler((math.radians(17), math.radians(-12), 0), "XYZ").to_matrix().to_4x4()
    bm_add_swept_ring(bm_ga, 8.95, ga_prof, 24, I_GGLOW, tilt_a)
    for i in range(6):
        a = tau * i / 6.0
        bm_add_crystal(bm_ga, 0.28, 0.28, 0.45, 0.45, I_CGLOW, tilt_a @ Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((8.95, 0, 0)), sides=4)
    gyro_a = finalize_object("SkyPortal_GyroRingA", bm_ga, mat_list, col)

    # 3. Separate Tilted Gyroscopic Rune Ring B (Cyan — counter-rotates in Roblox)
    bm_gb = bmesh.new()
    gb_prof = [(-0.13, -0.10), (0.13, -0.10), (0.16, 0.0), (0.13, 0.10), (-0.13, 0.10)]
    tilt_b = Euler((math.radians(-15), math.radians(18), 0), "XYZ").to_matrix().to_4x4()
    bm_add_swept_ring(bm_gb, 5.45, gb_prof, 20, I_CGLOW, tilt_b @ Matrix.Translation((0, 0, -0.95)))
    gyro_b = finalize_object("SkyPortal_GyroRingB", bm_gb, mat_list, col)

    # 4. UV-mapped Cosmic Portal Vortex Core Plane
    vortex_plane = make_uv_quad("SkyPortal_VortexCore", 12.6, 12.6, vortex_mat, col, Matrix.Translation((0, 0, -0.05)))

    return col, [chassis_obj, gyro_a, gyro_b, vortex_plane]


# ==============================================================================
# ASSET 2: Prop_Mystery_SummonGate_01 (Standing Monumental Mystery Portal Gate)
# ==============================================================================
def build_standing_gate(mats: dict[str, bpy.types.Material], vortex_mat: bpy.types.Material) -> tuple[bpy.types.Collection, list[bpy.types.Object]]:
    col = bpy.data.collections.new("Prop_Mystery_SummonGate_01")
    bpy.context.scene.collection.children.link(col)
    mat_list = [mats["Obsidian"], mats["Slate"], mats["Gold"], mats["GoldGlow"], mats["VioletGlow"], mats["CyanGlow"]]
    I_OBS, I_SLATE, I_GOLD, I_GGLOW, I_VGLOW, I_CGLOW = 0, 1, 2, 3, 4, 5

    bm = bmesh.new()

    # 1. Stepped Sculpted Obsidian Altar Plinth (Z = 0 .. 1.4)
    bm_add_box(bm, (16.4, 5.2, 0.72), I_OBS, Matrix.Translation((0, 0, 0.36)))
    bm_add_box(bm, (14.4, 4.2, 0.52), I_SLATE, Matrix.Translation((0, 0, 0.98)))
    # Golden threshold trim & glowing cyan summoning sill
    bm_add_box(bm, (14.8, 4.45, 0.16), I_GOLD, Matrix.Translation((0, 0, 1.28)))
    bm_add_box(bm, (10.2, 0.85, 0.22), I_CGLOW, Matrix.Translation((0, -0.45, 1.32)))

    # 2. Twin Tapered Obelisk Pillars (Left & Right at X = +-6.0, Z = 1.2 .. 12.4)
    for side in (-1.0, 1.0):
        px = side * 6.05
        # Pedestal foot
        bm_add_box(bm, (3.2, 3.2, 1.8), I_OBS, Matrix.Translation((px, 0, 2.1)))
        bm_add_box(bm, (3.45, 3.45, 0.28), I_GOLD, Matrix.Translation((px, 0, 3.05)))
        # Main column shaft (2 stepped tiers)
        bm_add_box(bm, (2.45, 2.45, 4.8), I_OBS, Matrix.Translation((px, 0, 5.55)))
        bm_add_box(bm, (2.75, 2.75, 0.34), I_GOLD, Matrix.Translation((px, 0, 8.05)))
        bm_add_box(bm, (2.15, 2.15, 4.1), I_SLATE, Matrix.Translation((px, 0, 10.2)))
        # Recessed vertical glowing violet/cyan energy channels on front & inner face
        bm_add_box(bm, (0.36, 0.28, 8.6), I_CGLOW, Matrix.Translation((px, -1.26, 7.6)))
        bm_add_box(bm, (0.28, 0.38, 8.6), I_VGLOW, Matrix.Translation((px - side * 1.18, 0, 7.6)))
        # Decorative golden diamond rune medallions on pillar front
        bm_add_crystal(bm, 0.55, 0.32, 0.85, 0.85, I_GOLD, Matrix.Translation((px, -1.35, 5.6)), sides=4)
        bm_add_crystal(bm, 0.32, 0.24, 0.52, 0.52, I_VGLOW, Matrix.Translation((px, -1.48, 5.6)), sides=4)

        # Flared shoulder capital + floating crystal spire
        bm_add_box(bm, (3.1, 2.8, 0.85), I_GOLD, Matrix.Translation((px + side * 0.25, 0, 12.45)))
        bm_add_crystal(
            bm,
            0.55,
            0.55,
            0.65,
            1.95,
            I_CGLOW,
            Matrix.Translation((px + side * 1.35, 0, 14.15)) @ Matrix.Rotation(-side * 0.22, 4, "Y"),
            sides=5,
        )

        # 3 Floating Runestone Monoliths flanking each side of the arch
        for k, (fx, fz, fh, tilt) in enumerate([(8.9, 5.2, 2.5, 0.14), (9.6, 10.4, 3.1, -0.10), (8.2, 15.8, 2.4, -0.26)]):
            m_run = Matrix.Translation((side * fx, -0.35 * k, fz)) @ Matrix.Rotation(side * tilt, 4, "Y")
            bm_add_crystal(bm, 0.58, 0.42, fh * 0.45, fh * 0.65, I_OBS, m_run, sides=4)
            bm_add_box(bm, (0.16, 0.48, fh * 0.55), I_VGLOW if k % 2 == 0 else I_CGLOW, m_run)

    # 3. Sweeping Celestial Arch Ring spanning X = -6.05 .. +6.05 centered at Z = 12.2
    arch_center = Matrix.Translation((0, 0, 12.2)) @ Matrix.Rotation(pi / 2, 4, "X")
    arch_prof = [(-0.85, -0.95), (0.85, -0.95), (1.15, -0.35), (1.15, 0.35), (0.85, 0.95), (-0.85, 0.95), (-1.05, 0.35), (-1.05, -0.35)]
    bm_add_swept_ring(bm, 6.05, arch_prof, 16, I_OBS, arch_center, arc_start=0.0, arc_end=pi, closed=False)

    # Inner glowing violet arch neon liner & outer golden arch crest
    liner_prof = [(-0.18, -0.28), (0.18, -0.28), (0.18, 0.28), (-0.18, 0.28)]
    bm_add_swept_ring(bm, 5.02, liner_prof, 16, I_VGLOW, arch_center, arc_start=0.0, arc_end=pi, closed=False)
    bm_add_swept_ring(bm, 7.12, liner_prof, 16, I_GOLD, arch_center, arc_start=0.06, arc_end=pi - 0.06, closed=False)

    # 7 Sculpted Keystone Wedges with Cyan Gems along the arch curve
    for i in range(7):
        ang = math.radians(18 + i * 24)
        rx = 6.15 * cos(ang)
        rz = 12.2 + 6.15 * sin(ang)
        km = Matrix.Translation((rx, 0, rz)) @ Matrix.Rotation(ang - pi / 2, 4, "Y")
        bm_add_box(bm, (1.1, 2.35, 2.25), I_SLATE, km)
        bm_add_box(bm, (0.38, 2.52, 2.35), I_GOLD, km)
        bm_add_crystal(bm, 0.32, 0.22, 0.48, 0.48, I_CGLOW if i % 2 == 0 else I_GGLOW, km @ Matrix.Translation((0, -1.24, 0)), sides=4)

    # 4. Grand Celestial Crown Astrolabe Apex (Z ~ 20.4)
    crown_z = 20.6
    bm_add_swept_ring(bm, 2.35, [(-0.18, -0.16), (0.18, -0.16), (0.18, 0.16), (-0.18, 0.16)], 20, I_GGLOW, Matrix.Translation((0, 0, crown_z)) @ Matrix.Rotation(pi / 2, 4, "X"))
    # Twin sweeping golden crescent horns cradling the floating mystery prism
    for side in (-1.0, 1.0):
        hm = Matrix.Translation((side * 2.15, 0, 19.8)) @ Matrix.Rotation(-side * 0.45, 4, "Y")
        bm_add_crystal(bm, 0.48, 0.38, 0.85, 2.65, I_GOLD, hm, sides=4)
    # Floating central Mystery Sovereign Prism Crystal
    bm_add_crystal(bm, 0.92, 0.92, 1.55, 1.85, I_CGLOW, Matrix.Translation((0, 0, crown_z)), sides=4)
    bm_add_crystal(bm, 1.18, 0.28, 0.55, 0.55, I_GGLOW, Matrix.Translation((0, 0, crown_z)), sides=4)

    gate_obj = finalize_object("SummonGate_Architecture", bm, mat_list, col)

    # 5. UV-Mapped Portal Vortex Interior Plane
    vortex_plane = make_uv_quad(
        "SummonGate_VortexCore",
        11.2,
        15.8,
        vortex_mat,
        col,
        Matrix.Translation((0, 0, 9.6)) @ Matrix.Rotation(pi / 2, 4, "X"),
    )

    return col, [gate_obj, vortex_plane]


# ==============================================================================
# ASSET 3: Prop_Mystery_AltarRing_01 (3D Ground Arcane Magic Circle Frame)
# ==============================================================================
def build_altar_ring(mats: dict[str, bpy.types.Material], circle_mat: bpy.types.Material) -> tuple[bpy.types.Collection, list[bpy.types.Object]]:
    col = bpy.data.collections.new("Prop_Mystery_AltarRing_01")
    bpy.context.scene.collection.children.link(col)
    mat_list = [mats["Obsidian"], mats["Slate"], mats["Gold"], mats["GoldGlow"], mats["VioletGlow"], mats["CyanGlow"]]
    I_OBS, I_SLATE, I_GOLD, I_GGLOW, I_VGLOW, I_CGLOW = 0, 1, 2, 3, 4, 5

    bm = bmesh.new()

    # Low-profile sculpted obsidian perimeter ring seated flush on Z = 0
    base_prof = [(-0.52, 0.0), (0.68, 0.0), (0.55, 0.28), (-0.38, 0.32)]
    bm_add_swept_ring(bm, 8.65, base_prof, 32, I_OBS, Matrix.Identity(4))

    # Inner glowing violet conduit & raised gold bevel rim
    trim_prof = [(-0.14, 0.26), (0.14, 0.26), (0.10, 0.42), (-0.10, 0.42)]
    bm_add_swept_ring(bm, 8.92, trim_prof, 32, I_GOLD, Matrix.Identity(4))
    bm_add_swept_ring(bm, 8.20, [(-0.10, 0.24), (0.10, 0.24), (0.10, 0.36), (-0.10, 0.36)], 32, I_VGLOW, Matrix.Identity(4))

    # Floating delicate golden halo rail hovering at Z = 0.85
    bm_add_swept_ring(bm, 9.35, [(-0.08, -0.06), (0.08, -0.06), (0.08, 0.06), (-0.08, 0.06)], 32, I_GGLOW, Matrix.Translation((0, 0, 0.88)))

    # 8 Angled Sculpted Rune Pylons + floating prism crystals at compass points
    for i in range(8):
        ang = tau * i / 8.0
        is_cardinal = (i % 2 == 0)
        rz = Matrix.Rotation(ang, 4, "Z")
        # Slanted obsidian pylon base
        pm = rz @ Matrix.Translation((9.15, 0, 0.65 if is_cardinal else 0.45)) @ Matrix.Rotation(0.28, 4, "Y")
        bm_add_box(bm, (1.15 if is_cardinal else 0.88, 0.92 if is_cardinal else 0.72, 1.35 if is_cardinal else 0.95), I_SLATE, pm)
        bm_add_box(bm, (1.22 if is_cardinal else 0.94, 0.28, 1.40 if is_cardinal else 1.00), I_GOLD, pm)
        # Hovering arcane crystal above each pylon
        cm = rz @ Matrix.Translation((9.42, 0, 2.05 if is_cardinal else 1.48))
        bm_add_crystal(bm, 0.28 if is_cardinal else 0.20, 0.28 if is_cardinal else 0.20, 0.42, 0.68 if is_cardinal else 0.48, I_CGLOW if is_cardinal else I_VGLOW, cm, sides=4)

    frame_obj = finalize_object("AltarRing_Frame", bm, mat_list, col)

    # UV-mapped ground Magic Circle decal plane inside the ring (diameter ~16.8 studs)
    circle_plane = make_uv_quad("AltarRing_MagicCircle", 16.6, 16.6, circle_mat, col, Matrix.Translation((0, 0, 0.14)))

    return col, [frame_obj, circle_plane]


def export_asset(name: str, objs: list[bpy.types.Object]) -> dict:
    """Export FBX + GLB at origin and compute triangle counts & bounding dimensions."""
    bpy.ops.object.select_all(action="DESELECT")
    total_tris = 0
    min_v = V((1e9, 1e9, 1e9))
    max_v = V((-1e9, -1e9, -1e9))
    parts = {}
    for o in objs:
        o.select_set(True)
        tris = len(o.data.polygons)
        total_tris += tris
        parts[o.name] = tris
        for c in o.bound_box:
            wc = o.matrix_world @ V(c)
            min_v = V((min(min_v.x, wc.x), min(min_v.y, wc.y), min(min_v.z, wc.z)))
            max_v = V((max(max_v.x, wc.x), max(max_v.y, wc.y), max(max_v.z, wc.z)))

    bpy.ops.export_scene.fbx(
        filepath=str(FBX_DIR / f"{name}.fbx"),
        use_selection=True,
        axis_forward="-Z",
        axis_up="Y",
        bake_anim=False,
        use_custom_props=True,
    )
    bpy.ops.export_scene.gltf(
        filepath=str(GLB_DIR / f"{name}.glb"),
        use_selection=True,
        export_format="GLB",
    )
    size = max_v - min_v
    return {
        "name": name,
        "tris": total_tris,
        "parts": parts,
        "size_studs": [round(size.x, 2), round(size.y, 2), round(size.z, 2)],
        "fbx": f"assets/models/MysteryPortal/FBX/{name}.fbx",
        "glb": f"assets/models/MysteryPortal/GLB/{name}.glb",
    }


def setup_render_scene() -> tuple[bpy.types.Scene, bpy.types.Object]:
    scene = bpy.context.scene
    engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    scene.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in engines else "CYCLES"
    if scene.render.engine == "CYCLES":
        scene.cycles.samples = 24
        scene.cycles.max_bounces = 2
    else:
        if hasattr(scene.eevee, "taa_render_samples"):
            scene.eevee.taa_render_samples = 32

    scene.view_settings.view_transform = "AgX" if "AgX" in [i.identifier for i in scene.view_settings.bl_rna.properties["view_transform"].enum_items] else "Standard"
    scene.render.image_settings.file_format = "PNG"

    world = bpy.data.worlds.new("MysteryStudioWorld")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.015, 0.011, 0.042, 1.0)
        bg.inputs["Strength"].default_value = 0.85
    scene.world = world

    # Crisp 3-point stylized studio lighting
    lights_spec = [
        ("KeySun", "SUN", 2.8, (1.0, 0.94, 0.88), (-18, -28, 32), (0, 0, 4)),
        ("RimCyan", "AREA", 420.0, (0.45, 0.92, 1.0), (20, 18, 16), (0, 0, 5)),
        ("FillViolet", "AREA", 320.0, (0.72, 0.42, 1.0), (-22, 10, 12), (0, 0, 5)),
    ]
    for lname, ltype, energy, col, loc, target in lights_spec:
        ld = bpy.data.lights.new(lname, type=ltype)
        ld.energy = energy
        ld.color = col
        if ltype == "AREA":
            ld.size = 14.0
        lo = bpy.data.objects.new(lname, ld)
        scene.collection.objects.link(lo)
        lo.location = loc
        lo.rotation_euler = (V(target) - V(loc)).to_track_quat("-Z", "Y").to_euler()

    cam_data = bpy.data.cameras.new("PreviewCam")
    cam_data.lens = 38.0
    cam_data.clip_end = 500.0
    cam = bpy.data.objects.new("PreviewCam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    return scene, cam


def set_collection_visible(col: bpy.types.Collection, visible: bool) -> None:
    col.hide_render = not visible
    col.hide_viewport = not visible
    for o in col.objects:
        o.hide_render = not visible


def render_view(scene: bpy.types.Scene, cam: bpy.types.Object, loc: tuple, target: tuple, out_path: Path, res=(900, 900), lens=38.0) -> Path:
    scene.render.resolution_x, scene.render.resolution_y = res
    cam.data.lens = lens
    cam.location = loc
    cam.rotation_euler = (V(target) - V(loc)).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = str(out_path)
    bpy.ops.render.render(write_still=True)
    return out_path


def compose_board(title: str, subtitle: str, panels: list[tuple[Path, str]], out_path: Path) -> None:
    """Write board manifest JSON so system Python (with Pillow) composes crisp labeled boards."""
    manifest = {
        "title": title,
        "subtitle": subtitle,
        "panels": [[str(p), lbl] for p, lbl in panels],
        "out_path": str(out_path),
    }
    mpath = TMP_DIR / f"{out_path.stem}.board.json"
    mpath.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"  Queued preview board manifest: {mpath}")


def main() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = make_palette_mats()
    vortex_mat = make_emissive_tex_mat("M_PortalVortex", VFX_DIR / "VFX_Mystery_Portal_Vortex_01.png", strength=3.4)
    circle_mat = make_emissive_tex_mat("M_MagicCircle", VFX_DIR / "VFX_Mystery_Circle_Composite_01.png", strength=3.2)
    beam_mat = make_emissive_tex_mat("M_SummonBeam", VFX_DIR / "VFX_Mystery_Summon_Beam_01.png", strength=2.4, alpha_boost=0.68)

    col_sky, objs_sky = build_sky_portal(mats, vortex_mat)
    col_gate, objs_gate = build_standing_gate(mats, vortex_mat)
    col_altar, objs_altar = build_altar_ring(mats, circle_mat)

    counts = {
        "Prop_Mystery_SkyPortal_01": export_asset("Prop_Mystery_SkyPortal_01", objs_sky),
        "Prop_Mystery_SummonGate_01": export_asset("Prop_Mystery_SummonGate_01", objs_gate),
        "Prop_Mystery_AltarRing_01": export_asset("Prop_Mystery_AltarRing_01", objs_altar),
    }
    (OUT_DIR / "counts.json").write_text(json.dumps(counts, indent=2), encoding="utf-8")
    for k, v in counts.items():
        print(f"  Exported {k}: {v['tris']} tris, size={v['size_studs']} studs")

    # Save clean source .blend with all 3 models arranged neatly side-by-side
    for o in objs_sky:
        o.location = (-24.0, 0.0, 10.0)
    for o in objs_gate:
        o.location = (0.0, 0.0, 0.0)
    for o in objs_altar:
        o.location = (24.0, 0.0, 0.0)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT_DIR / "MysteryPortalPack.blend"), compress=True)

    # Reset all to origin for individual studio turnaround renders
    for o in objs_sky + objs_gate + objs_altar:
        o.location = (0.0, 0.0, 0.0)

    scene, cam = setup_render_scene()

    # 1. Render Prop_Mystery_SkyPortal_01 (3 angles)
    set_collection_visible(col_sky, True)
    set_collection_visible(col_gate, False)
    set_collection_visible(col_altar, False)
    p_sky1 = render_view(scene, cam, (16.5, -21.0, 14.5), (0, 0, -0.3), TMP_DIR / "sky_34.png", (760, 760))
    p_sky2 = render_view(scene, cam, (8.5, -18.5, -14.5), (0, 0, 0.0), TMP_DIR / "sky_under.png", (760, 760))
    p_sky3 = render_view(scene, cam, (0.0, -0.01, 29.0), (0, 0, 0.0), TMP_DIR / "sky_top.png", (760, 760))
    compose_board(
        "3D ASSET 1  •  Prop_Mystery_SkyPortal_01 (Overhead Celestial Rift Portal)",
        f"Total: {counts['Prop_Mystery_SkyPortal_01']['tris']} tris  •  Diameter: ~22 studs  •  Independent spinning GyroRingA + GyroRingB + VortexCore",
        [
            (p_sky1, "Hero 3/4 Elevated View"),
            (p_sky2, "Worm's-Eye View (Act 1 RiftOpen)"),
            (p_sky3, "Top Orthographic Silhouette"),
        ],
        OUT_DIR / "preview_02_sky_portal.png",
    )

    # 2. Render Prop_Mystery_SummonGate_01 (3 angles)
    set_collection_visible(col_sky, False)
    set_collection_visible(col_gate, True)
    set_collection_visible(col_altar, False)
    p_g1 = render_view(scene, cam, (0.0, -34.0, 12.2), (0, 0, 10.6), TMP_DIR / "gate_front.png", (760, 820))
    p_g2 = render_view(scene, cam, (21.5, -28.0, 14.5), (0, 0, 10.4), TMP_DIR / "gate_34.png", (760, 820))
    p_g3 = render_view(scene, cam, (-23.0, -18.0, 7.2), (0, 0, 10.8), TMP_DIR / "gate_low.png", (760, 820))
    compose_board(
        "3D ASSET 2  •  Prop_Mystery_SummonGate_01 (Standing Mystery Summoning Gate)",
        f"Total: {counts['Prop_Mystery_SummonGate_01']['tris']} tris  •  Size: 21 x 23 studs  •  Monumental Obsidian-Gold Arch + Floating Runestones",
        [
            (p_g1, "Front Hero Silhouette"),
            (p_g2, "Dramatic 3/4 Angle"),
            (p_g3, "Low-Angle Player Scale"),
        ],
        OUT_DIR / "preview_03_standing_gate.png",
    )

    # 3. Render Prop_Mystery_AltarRing_01 (2 angles)
    set_collection_visible(col_sky, False)
    set_collection_visible(col_gate, False)
    set_collection_visible(col_altar, True)
    p_a1 = render_view(scene, cam, (16.5, -21.0, 13.8), (0, 0, 0.5), TMP_DIR / "altar_34.png", (860, 760))
    p_a2 = render_view(scene, cam, (0.0, -0.01, 27.5), (0, 0, 0.0), TMP_DIR / "altar_top.png", (860, 760))
    compose_board(
        "3D ASSET 3  •  Prop_Mystery_AltarRing_01 (3D Ground Magic Circle Frame)",
        f"Total: {counts['Prop_Mystery_AltarRing_01']['tris']} tris  •  Diameter: ~19 studs  •  Obsidian-Gold Beveled Ring + 8 Rune Pylons + Layered Magic Circle",
        [
            (p_a1, "3/4 Perspective with Glowing Magic Circle"),
            (p_a2, "Top-Down Alignment Check"),
        ],
        OUT_DIR / "preview_04_altar_ring.png",
    )

    # 4. HERO IN-CONTEXT FULL SUMMONING SCENE PREVIEW!
    # Combine Overhead SkyPortal (+17.5) + Ground AltarRing (0) + Standing Gate backdrop (-11) + Summon Beams + Cosmic Silhouette
    set_collection_visible(col_sky, True)
    set_collection_visible(col_gate, True)
    set_collection_visible(col_altar, True)
    for o in objs_sky:
        o.location = (0.0, 0.0, 18.2)
    for o in objs_altar:
        o.location = (0.0, 0.0, 0.0)
    for o in objs_gate:
        o.location = (0.0, 12.5, 0.0)

    # Subtle dark ground stage plane + crossed translucent summoning beam pillar + descending Mystery star core
    stage_col = bpy.data.collections.new("HeroStageExtras")
    bpy.context.scene.collection.children.link(stage_col)

    bm_floor = bmesh.new()
    bm_add_oct_prism(bm_floor, 42.0, 42.0, 0.4, 32, 0, Matrix.Translation((0, 0, -0.22)))
    floor_mat = make_pbr_mat("M_StageFloor", "100C22", roughness=0.58, metallic=0.12)
    finalize_object("StageFloor", bm_floor, [floor_mat], stage_col)

    # Crossed vertical energy beam planes connecting SkyPortal down to AltarRing
    for ang_deg in (0.0, 60.0, 120.0):
        make_uv_quad(
            f"SummonBeam_{int(ang_deg)}",
            7.4,
            18.4,
            beam_mat,
            stage_col,
            Matrix.Translation((0, 0, 9.1)) @ Matrix.Rotation(math.radians(ang_deg), 4, "Z") @ Matrix.Rotation(pi / 2, 4, "X"),
        )

    # Stylized descending Mystery creature cocoon crystal + halo silhouette at Z = 7.6
    bm_sil = bmesh.new()
    bm_add_crystal(bm_sil, 1.35, 1.15, 2.1, 2.35, 0, Matrix.Translation((0, 0, 7.6)), sides=6)
    bm_add_swept_ring(bm_sil, 2.45, [(-0.09, -0.07), (0.09, -0.07), (0.09, 0.07), (-0.09, 0.07)], 24, 1, Matrix.Translation((0, 0, 7.6)) @ Euler((0.45, -0.35, 0), "XYZ").to_matrix().to_4x4())
    bm_add_swept_ring(bm_sil, 3.05, [(-0.07, -0.06), (0.07, -0.06), (0.07, 0.06), (-0.07, 0.06)], 24, 2, Matrix.Translation((0, 0, 7.6)) @ Euler((-0.55, 0.4, 0), "XYZ").to_matrix().to_4x4())
    sil_mat = make_pbr_mat("M_MysterySilhouette", "120A2E", roughness=0.25, metallic=0.35, emissive=0.45)
    finalize_object("MysteryDescentCocoon", bm_sil, [sil_mat, mats["GoldGlow"], mats["CyanGlow"]], stage_col)

    # Add glowing center point light inside the summoning beam
    pl = bpy.data.lights.new("SummonCoreLight", type="POINT")
    pl.energy = 1400.0
    pl.color = (0.68, 0.45, 1.0)
    po = bpy.data.objects.new("SummonCoreLight", pl)
    stage_col.objects.link(po)
    po.location = (0, -2.0, 8.2)

    p_scene = render_view(scene, cam, (16.5, -39.5, 13.8), (0, 2.5, 9.6), TMP_DIR / "hero_scene.png", (1600, 960), lens=30.0)
    compose_board(
        "IN-CONTEXT PREVIEW  •  MYSTERY SUMMONING STAGE (Portal + Gate + Magic Circle)",
        "Sculpted obsidian-gold 3D Sky Portal & Standing Gate + 3-layer glowing Magic Circle + Volumetric Beams (Act 1 -> Act 2)",
        [(p_scene, "Full Cutscene Composition Preview (Sky Portal + Ground Altar + Standing Gate + Cocoon)")],
        OUT_DIR / "preview_05_full_summon_scene.png",
    )

    print("ALL 3D ASSETS & PREVIEWS GENERATED SUCCESSFULLY!")


if __name__ == "__main__":
    main()
