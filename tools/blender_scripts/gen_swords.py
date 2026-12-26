"""Headless Blender generator for all 10 Blade Hunt low-poly swords.

Usage:
    blender --background --python tools/blender_scripts/gen_swords.py
Outputs:
    assets/models/swords/<sword_id>.fbx
    assets/models/swords/<sword_id>.manifest.json
"""

from __future__ import annotations

import json
import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector


PROJECT_ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = PROJECT_ROOT / "assets" / "models" / "swords"

SWORDS = [
    {"id": "wooden_katana", "length": 1.25, "width": 0.055, "style": "katana", "blade": (0.50, 0.27, 0.10), "accent": (0.20, 0.09, 0.03), "grip": (0.08, 0.04, 0.02), "metal": 0.05, "rough": 0.78},
    {"id": "iron_kunai_blade", "length": 1.15, "width": 0.075, "style": "kunai", "blade": (0.52, 0.58, 0.65), "accent": (0.14, 0.17, 0.22), "grip": (0.05, 0.05, 0.07), "metal": 0.85, "rough": 0.28},
    {"id": "wind_katana", "length": 1.38, "width": 0.058, "style": "katana", "blade": (0.28, 0.88, 0.70), "accent": (0.04, 0.40, 0.34), "grip": (0.03, 0.08, 0.09), "metal": 0.80, "rough": 0.22},
    {"id": "sunstone_cleaver", "length": 1.48, "width": 0.125, "style": "cleaver", "blade": (0.90, 0.28, 0.04), "accent": (0.36, 0.05, 0.01), "grip": (0.08, 0.03, 0.02), "metal": 0.75, "rough": 0.30},
    {"id": "twin_fang_blades", "length": 1.18, "width": 0.068, "style": "fang", "blade": (0.55, 0.24, 0.96), "accent": (0.16, 0.03, 0.48), "grip": (0.04, 0.02, 0.07), "metal": 0.85, "rough": 0.24},
    {"id": "crimson_demon_blade", "length": 1.55, "width": 0.072, "style": "katana", "blade": (0.78, 0.03, 0.06), "accent": (0.06, 0.01, 0.02), "grip": (0.03, 0.01, 0.02), "metal": 0.88, "rough": 0.22},
    {"id": "frost_greatsword", "length": 1.85, "width": 0.165, "style": "greatsword", "blade": (0.24, 0.76, 1.00), "accent": (0.03, 0.14, 0.42), "grip": (0.04, 0.06, 0.11), "metal": 0.80, "rough": 0.18},
    {"id": "thunder_odachi", "length": 1.92, "width": 0.072, "style": "odachi", "blade": (0.96, 0.68, 0.06), "accent": (0.05, 0.52, 0.94), "grip": (0.03, 0.04, 0.07), "metal": 0.90, "rough": 0.20},
    {"id": "void_rift_katana", "length": 1.62, "width": 0.068, "style": "katana", "blade": (0.32, 0.12, 0.92), "accent": (0.02, 0.01, 0.05), "grip": (0.02, 0.01, 0.05), "metal": 0.90, "rough": 0.18},
    {"id": "celestial_rail_blade", "length": 1.98, "width": 0.110, "style": "rail", "blade": (0.96, 0.18, 0.26), "accent": (0.04, 0.68, 0.54), "grip": (0.03, 0.03, 0.06), "metal": 0.92, "rough": 0.15},
]


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system = "METRIC"
    bpy.context.scene.unit_settings.scale_length = 1.0


def make_mat(name: str, rgb: tuple[float, float, float], metallic: float, roughness: float) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    if mat.node_tree is None:
        mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (rgb[0], rgb[1], rgb[2], 1.0)
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = roughness
    return mat


def link_bm(name: str, bm: bmesh.types.BMesh, mat: bpy.types.Material) -> bpy.types.Object:
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    if len(mesh.polygons) > 0:
        mesh.polygons.foreach_set("use_smooth", [False] * len(mesh.polygons))
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def build_sword(spec: dict) -> list[bpy.types.Object]:
    objs: list[bpy.types.Object] = []
    length: float = spec["length"]
    w: float = spec["width"]
    style: str = spec["style"]

    mat_blade = make_mat(f"{spec['id']}_BladeMat", spec["blade"], spec["metal"], spec["rough"])
    mat_accent = make_mat(f"{spec['id']}_AccentMat", spec["accent"], 0.65, 0.35)
    mat_grip = make_mat(f"{spec['id']}_GripMat", spec["grip"], 0.05, 0.80)

    # 1. Handle centered at (0, 0, 0)
    grip_len = 0.24 if length < 1.6 else 0.34
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=0.022, radius2=0.025, depth=grip_len)
    objs.append(link_bm("Handle", bm, mat_grip))

    # 2. Pommel
    pommel_z = -grip_len * 0.5 - 0.028
    bm = bmesh.new()
    if style == "kunai":
        # Kunai ring pommel
        bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=0.045, radius2=0.045, depth=0.024)
        bmesh.ops.transform(bm, matrix=Matrix.Translation((0.0, 0.0, pommel_z - 0.02)) @ Matrix.Rotation(math.radians(90), 4, "X"), verts=bm.verts)
    else:
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=0.036, matrix=Matrix.Translation((0.0, 0.0, pommel_z)))
    objs.append(link_bm("Pommel", bm, mat_accent))

    # 3. Crossguard
    guard_z = grip_len * 0.5 + 0.018
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    guard_w = max(0.18, w * 2.4)
    for v in bm.verts:
        v.co.x *= guard_w
        v.co.y *= 0.055
        v.co.z *= 0.042
        if v.co.x > 0 and style in ("katana", "odachi", "rail"):
            v.co.z += 0.022  # Asymmetric orientation cue
        v.co.z += guard_z
    objs.append(link_bm("Guard", bm, mat_accent))

    # 4. Blade extending along +Z
    blade_start = guard_z + 0.02
    blade_end = length - grip_len * 0.5
    blade_len = blade_end - blade_start
    bm = bmesh.new()

    if style == "cleaver":
        sections = [
            (0.00, w * 0.70, 0.018),
            (0.45, w * 1.15, 0.020),
            (0.85, w * 1.25, 0.018),
        ]
    elif style == "kunai":
        sections = [
            (0.00, w * 0.35, 0.016),
            (0.25, w * 1.20, 0.022),
            (0.75, w * 0.55, 0.014),
        ]
    elif style in ("greatsword", "rail"):
        sections = [
            (0.00, w * 0.95, 0.024),
            (0.55, w * 1.00, 0.022),
            (0.86, w * 0.72, 0.016),
        ]
    else:
        sections = [
            (0.00, w * 0.85, 0.015),
            (0.50, w * 0.80, 0.014),
            (0.88, w * 0.55, 0.010),
        ]

    rings = []
    for frac, hx, hy in sections:
        z = blade_start + blade_len * frac
        curve_x = (frac * frac * 0.045) if style in ("katana", "odachi", "fang") else 0.0
        ring = [
            bm.verts.new((hx + curve_x, 0.0, z)),
            bm.verts.new((curve_x, hy, z)),
            bm.verts.new((-hx + curve_x, 0.0, z)),
            bm.verts.new((curve_x, -hy, z)),
        ]
        rings.append(ring)

    tip_x = 0.055 if style in ("katana", "odachi", "fang") else 0.0
    tip = bm.verts.new((tip_x, 0.0, blade_end))

    bm.faces.new(list(reversed(rings[0])))
    for r0, r1 in zip(rings, rings[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((r0[i], r0[j], r1[j], r1[i]))
    top = rings[-1]
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((top[i], top[j], tip))
    objs.append(link_bm("Blade", bm, mat_blade))

    # Optional energy rail prongs for Celestial Rail-Blade
    if style == "rail":
        for side, sx in (("L", w * 0.95), ("R", -w * 0.95)):
            bm_r = bmesh.new()
            bmesh.ops.create_cube(bm_r, size=1.0)
            bmesh.ops.transform(
                bm_r,
                matrix=Matrix.Translation((sx, 0.0, blade_start + blade_len * 0.45)) @ Matrix.Diagonal((0.025, 0.028, blade_len * 0.72, 1.0)),
                verts=bm_r.verts,
            )
            objs.append(link_bm(f"RailProng_{side}", bm_r, mat_accent))

    # Match the diamond-cut pommel on the runtime blades.
    seal = bmesh.new()
    bmesh.ops.create_cube(seal, size=1)
    transform = (Matrix.Translation((0, 0, pommel_z)) @ Matrix.Rotation(math.pi / 4, 4, "Y")
                 @ Matrix.Diagonal((0.052, 0.075, 0.052, 1.0)))
    bmesh.ops.transform(seal, matrix=transform, verts=seal.verts)
    objs.append(link_bm("PommelSeal", seal, mat_accent))
    return objs


def export_one(spec: dict) -> dict:
    reset_scene()
    objs = build_sword(spec)

    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    tris = 0
    min_pt = Vector((math.inf, math.inf, math.inf))
    max_pt = Vector((-math.inf, -math.inf, -math.inf))
    for o in objs:
        o.data.calc_loop_triangles()
        tris += len(o.data.loop_triangles)
        for v in o.data.vertices:
            wp = o.matrix_world @ v.co
            min_pt = Vector((min(min_pt.x, wp.x), min(min_pt.y, wp.y), min(min_pt.z, wp.z)))
            max_pt = Vector((max(max_pt.x, wp.x), max(max_pt.y, wp.y), max(max_pt.z, wp.z)))

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    fbx_path = OUT_DIR / f"{spec['id']}.fbx"
    bpy.ops.export_scene.fbx(
        filepath=str(fbx_path),
        use_selection=False,
        object_types={"MESH"},
        global_scale=0.01,
        apply_unit_scale=True,
        apply_scale_options="FBX_SCALE_ALL",
        axis_forward="-Z",
        axis_up="Y",
        mesh_smooth_type="FACE",
        bake_space_transform=True,
    )

    ext = max_pt - min_pt
    manifest = {
        "id": spec["id"],
        "mesh_count": len(objs),
        "triangles": tris,
        "extents_meters": {"x": round(ext.x, 3), "y": round(ext.y, 3), "z": round(ext.z, 3)},
        "expected_studs_length": round(ext.z / 0.28, 2),
        "fbx": str(fbx_path.relative_to(PROJECT_ROOT)).replace("\\", "/"),
    }
    (OUT_DIR / f"{spec['id']}.manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    return manifest


def main() -> None:
    results = [export_one(spec) for spec in SWORDS]
    print(f"Exported {len(results)} swords to {OUT_DIR}")
    for r in results:
        print(f"  - {r['id']}: {r['triangles']} tris, {r['expected_studs_length']} studs")


if __name__ == "__main__":
    main()
