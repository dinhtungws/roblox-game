"""
Render clean combined Sky Portal + Altar Ring visual reference images (NO Standing Gate)
for user preview and Codex handoff.

Usage:
    blender -b -P tools/blender_scripts/render_mystery_sky_altar_refs.py

Outputs raw renders to: assets/vfx/MysteryPortalPack/_ref_renders/
  - hero_1920x1080.png         (Clean widescreen hero art: Sky Portal + Beam + Altar Ring)
  - phase1_rift_open.png       (Low-angle upward Act 1 RiftOpen view)
  - phase2_descent_ground.png  (Elevated 3/4 ground focus on Altar Ring + Magic Circle)
  - phase3_awaken_shatter.png  (AwakenRoar dimensional shatter burst over Altar Ring)
  - ortho_front_spec.png       (Orthographic front elevation for proportion/height reference)
"""

from __future__ import annotations

import math
from math import pi
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector as V

ROOT = Path(__file__).resolve().parents[2]
BLEND_PATH = ROOT / "assets" / "models" / "MysteryPortal" / "MysteryPortalPack.blend"
VFX_DIR = ROOT / "assets" / "vfx" / "MysteryPortalPack"
RAW_DIR = VFX_DIR / "_ref_renders"
RAW_DIR.mkdir(parents=True, exist_ok=True)


def hex_to_linear(hex_str: str) -> tuple[float, float, float, float]:
    r, g, b = [int(hex_str[i : i + 2], 16) / 255.0 for i in (0, 2, 4)]
    def s2l(c: float) -> float:
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (s2l(r), s2l(g), s2l(b), 1.0)


def make_pbr_mat(name: str, hex_col: str, roughness: float = 0.45, metallic: float = 0.15, emissive: float = 0.0) -> bpy.types.Material:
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


def make_emissive_tex_mat(name: str, image_path: Path, strength: float = 2.8, alpha_boost: float = 1.0) -> bpy.types.Material:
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


def make_uv_quad(name: str, width: float, height: float, mat: bpy.types.Material, col: bpy.types.Collection, matrix: Matrix) -> bpy.types.Object:
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")
    hw, hh = width * 0.5, height * 0.5
    v0 = bm.verts.new(matrix @ V((-hw, -hh, 0)))
    v1 = bm.verts.new(matrix @ V((hw, -hh, 0)))
    v2 = bm.verts.new(matrix @ V((hw, hh, 0)))
    v3 = bm.verts.new(matrix @ V((-hw, hh, 0)))
    f = bm.faces.new((v0, v1, v2, v3))
    for loop, uv in zip(f.loops, [(0, 0), (1, 0), (1, 1), (0, 1)]):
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


def bm_add_crystal(bm: bmesh.types.BMesh, rx: float, ry: float, h_bot: float, h_top: float, mat_idx: int, matrix: Matrix, sides: int = 6) -> None:
    v_top = bm.verts.new(matrix @ V((0, 0, h_top)))
    v_bot = bm.verts.new(matrix @ V((0, 0, -h_bot)))
    ring = [bm.verts.new(matrix @ V((rx * math.cos(math.tau * i / sides), ry * math.sin(math.tau * i / sides), 0.0))) for i in range(sides)]
    for i in range(sides):
        i2 = (i + 1) % sides
        bm.faces.new((ring[i], ring[i2], v_top)).material_index = mat_idx
        bm.faces.new((ring[i2], ring[i], v_bot)).material_index = mat_idx


def bm_add_ring(bm: bmesh.types.BMesh, radius: float, thickness: float, segs: int, mat_idx: int, matrix: Matrix) -> None:
    prof = [(-thickness, -thickness * 0.7), (thickness, -thickness * 0.7), (thickness, thickness * 0.7), (-thickness, thickness * 0.7)]
    rings = []
    for i in range(segs):
        a = math.tau * i / segs
        ca, sa = math.cos(a), math.sin(a)
        rings.append([bm.verts.new(matrix @ V(((radius + dr) * ca, (radius + dr) * sa, dz))) for dr, dz in prof])
    for i in range(segs):
        r0, r1 = rings[i], rings[(i + 1) % segs]
        for j in range(4):
            j2 = (j + 1) % 4
            bm.faces.new((r0[j], r1[j], r1[j2], r0[j2])).material_index = mat_idx


def render_shot(
    scene: bpy.types.Scene,
    cam: bpy.types.Object,
    loc: tuple,
    target: tuple,
    out_path: Path,
    res=(1200, 750),
    lens=32.0,
    ortho_scale: float | None = None,
) -> None:
    scene.render.resolution_x, scene.render.resolution_y = res
    if ortho_scale is not None:
        cam.data.type = "ORTHO"
        cam.data.ortho_scale = ortho_scale
    else:
        cam.data.type = "PERSP"
        cam.data.lens = lens
    cam.location = loc
    cam.rotation_euler = (V(target) - V(loc)).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = str(out_path)
    bpy.ops.render.render(write_still=True)


def main() -> None:
    bpy.ops.wm.open_mainfile(filepath=str(BLEND_PATH))
    scene = bpy.context.scene

    # Hide Standing Gate completely; position SkyPortal at Z=+18.0 and AltarRing at Z=0.0
    col_sky = bpy.data.collections["Prop_Mystery_SkyPortal_01"]
    col_gate = bpy.data.collections["Prop_Mystery_SummonGate_01"]
    col_altar = bpy.data.collections["Prop_Mystery_AltarRing_01"]

    col_gate.hide_render = True
    col_gate.hide_viewport = True
    for o in col_gate.objects:
        o.hide_render = True

    for o in col_sky.objects:
        o.location = (0.0, 0.0, 18.0)
        o.hide_render = False
    for o in col_altar.objects:
        o.location = (0.0, 0.0, 0.0)
        o.hide_render = False

    # Setup crisp dark cosmic studio lighting & render engine
    engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    scene.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in engines else "CYCLES"
    if scene.render.engine == "BLENDER_EEVEE" and hasattr(scene.eevee, "taa_render_samples"):
        scene.eevee.taa_render_samples = 40
    scene.view_settings.view_transform = "AgX" if "AgX" in [i.identifier for i in scene.view_settings.bl_rna.properties["view_transform"].enum_items] else "Standard"
    scene.render.image_settings.file_format = "PNG"

    world = bpy.data.worlds.new("SkyAltarWorld")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.012, 0.009, 0.036, 1.0)
        bg.inputs["Strength"].default_value = 0.9
    scene.world = world

    for lname, ltype, energy, col, loc, target in [
        ("KeySun", "SUN", 2.8, (1.0, 0.94, 0.88), (-18, -28, 34), (0, 0, 8)),
        ("RimCyan", "AREA", 480.0, (0.42, 0.92, 1.0), (22, 16, 16), (0, 0, 8)),
        ("FillViolet", "AREA", 360.0, (0.74, 0.42, 1.0), (-24, 12, 14), (0, 0, 8)),
        ("CoreLight", "POINT", 1600.0, (0.72, 0.48, 1.0), (0, -2.5, 9.0), (0, 0, 9.0)),
    ]:
        ld = bpy.data.lights.new(lname, type=ltype)
        ld.energy = energy
        ld.color = col
        if ltype == "AREA":
            ld.size = 15.0
        lo = bpy.data.objects.new(lname, ld)
        scene.collection.objects.link(lo)
        lo.location = loc
        lo.rotation_euler = (V(target) - V(loc)).to_track_quat("-Z", "Y").to_euler()

    cam_data = bpy.data.cameras.new("RefCam")
    cam_data.clip_end = 500.0
    cam = bpy.data.objects.new("RefCam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam

    # Add stage floor + Summon Beams + Cocoon + Shatter FX layers
    fx_col = bpy.data.collections.new("RefFX")
    scene.collection.children.link(fx_col)

    # Dark cosmic arena floor
    bm_fl = bmesh.new()
    bmesh.ops.create_cone(bm_fl, cap_ends=True, cap_tris=False, segments=48, radius1=48.0, radius2=48.0, depth=0.4, matrix=Matrix.Translation((0, 0, -0.22)))
    me_fl = bpy.data.meshes.new("StageFloor")
    bm_fl.to_mesh(me_fl)
    bm_fl.free()
    me_fl.materials.append(make_pbr_mat("M_CosmicFloor", "0E0B20", roughness=0.52, metallic=0.18))
    fl_obj = bpy.data.objects.new("StageFloor", me_fl)
    fx_col.objects.link(fl_obj)

    beam_mat = make_emissive_tex_mat("M_RefBeam", VFX_DIR / "VFX_Mystery_Summon_Beam_01.png", strength=2.6, alpha_boost=0.66)
    crack_mat = make_emissive_tex_mat("M_RefCrack", VFX_DIR / "VFX_Mystery_Portal_RiftCrack_01.png", strength=3.4, alpha_boost=0.92)
    outer_mat = make_emissive_tex_mat("M_RefOuterRing", VFX_DIR / "VFX_Mystery_Circle_OuterRing_01.png", strength=2.5, alpha_boost=0.72)

    beams = []
    for ang_deg in (0.0, 60.0, 120.0):
        beams.append(
            make_uv_quad(
                f"Beam_{int(ang_deg)}",
                6.8,
                18.2,
                beam_mat,
                fx_col,
                Matrix.Translation((0, 0, 9.0)) @ Matrix.Rotation(math.radians(ang_deg), 4, "Z") @ Matrix.Rotation(pi / 2, 4, "X"),
            )
        )

    # Floating descending Mystery prism cocoon + dual orbital rings
    bm_c = bmesh.new()
    bm_add_crystal(bm_c, 1.35, 1.15, 2.05, 2.35, 0, Matrix.Translation((0, 0, 7.6)), sides=6)
    bm_add_ring(bm_c, 2.45, 0.08, 28, 1, Matrix.Translation((0, 0, 7.6)) @ Euler((0.42, -0.32, 0), "XYZ").to_matrix().to_4x4())
    bm_add_ring(bm_c, 3.05, 0.065, 28, 2, Matrix.Translation((0, 0, 7.6)) @ Euler((-0.52, 0.38, 0), "XYZ").to_matrix().to_4x4())
    bmesh.ops.recalc_face_normals(bm_c, faces=bm_c.faces)
    bmesh.ops.triangulate(bm_c, faces=bm_c.faces)
    me_c = bpy.data.meshes.new("MysteryCocoon")
    bm_c.to_mesh(me_c)
    bm_c.free()
    me_c.materials.append(make_pbr_mat("M_CocoonCore", "160B36", roughness=0.22, metallic=0.35, emissive=0.6))
    me_c.materials.append(make_pbr_mat("M_CocoonGold", "FFD86B", roughness=0.2, metallic=0.4, emissive=3.4))
    me_c.materials.append(make_pbr_mat("M_CocoonCyan", "5AF2FF", roughness=0.15, metallic=0.1, emissive=4.5))
    cocoon_obj = bpy.data.objects.new("MysteryCocoon", me_c)
    fx_col.objects.link(cocoon_obj)

    # Shatter crack planes (hidden initially, enabled for Phase 1 & Phase 3)
    crack_sky = make_uv_quad("CrackSky", 18.5, 18.5, crack_mat, fx_col, Matrix.Translation((0, 0, 17.55)))
    crack_burst = make_uv_quad("CrackBurst", 16.5, 16.5, crack_mat, fx_col, Matrix.Translation((0, -0.6, 5.2)) @ Matrix.Rotation(pi / 2, 4, "X"))
    halo_mid = make_uv_quad("HoverRuneHalo", 13.5, 13.5, outer_mat, fx_col, Matrix.Translation((0, 0, 5.2)))
    crack_sky.hide_render = True
    crack_burst.hide_render = True
    halo_mid.hide_render = True

    # 1. Clean Widescreen Hero Art (1920x1080) — Full Sky Portal + Beam + Cocoon + Altar Ring
    render_shot(scene, cam, (15.5, -37.5, 13.5), (0, 0, 9.2), RAW_DIR / "hero_1920x1080.png", (1920, 1080), lens=32.0)

    # 2. Phase 1 (Act 1 RiftOpen): dramatic low upward angle looking into Sky Portal + Rift Crack
    crack_sky.hide_render = False
    cocoon_obj.hide_render = True
    for b in beams:
        b.hide_render = True
    render_shot(scene, cam, (11.5, -24.5, 4.2), (0, 0, 15.8), RAW_DIR / "phase1_rift_open.png", (1100, 680), lens=26.0)

    # 3. Phase 2 (Ground Altar Ring + 3-Layer Magic Circle + Beam Base Focus)
    crack_sky.hide_render = True
    cocoon_obj.hide_render = False
    for b in beams:
        b.hide_render = False
    render_shot(scene, cam, (14.0, -21.5, 15.2), (0, 0, 2.0), RAW_DIR / "phase2_descent_ground.png", (1100, 680), lens=32.0)

    # 4. Phase 3 (AwakenRoar Dimensional Shatter Burst over Altar Ring)
    for b in beams:
        b.hide_render = True
    crack_burst.hide_render = False
    halo_mid.hide_render = False
    cocoon_obj.location = (0, 0, -2.4)
    render_shot(scene, cam, (13.0, -32.0, 10.5), (0, 0, 7.6), RAW_DIR / "phase3_awaken_shatter.png", (1100, 680), lens=30.0)

    # 5. Orthographic Front Elevation (for exact proportion/height spec sheet for Codex)
    crack_burst.hide_render = True
    halo_mid.hide_render = True
    cocoon_obj.location = (0, 0, 0)
    for b in beams:
        b.hide_render = False
    render_shot(scene, cam, (0.0, -45.0, 9.8), (0, 0, 9.8), RAW_DIR / "ortho_front_spec.png", (1100, 680), ortho_scale=29.5)

    print("ALL COMBINED SKY PORTAL + ALTAR RING RENDERS COMPLETED!")


if __name__ == "__main__":
    main()
