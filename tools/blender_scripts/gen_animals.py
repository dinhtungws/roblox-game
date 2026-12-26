"""Headless Blender generator for all 12 Blade Hunt low-poly animals.

Each animal separates meshes into Roblox hitbox/animation parts:
  Head (Headshot x2, or glowing tail tip for Obsidian Scorpion),
  Body (PrimaryPart), Leg_FL, Leg_FR, Leg_BL, Leg_BR, plus Tail / Antlers / Wings.

Usage:
    blender --background --python tools/blender_scripts/gen_animals.py
"""

from __future__ import annotations

import json
import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector


PROJECT_ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = PROJECT_ROOT / "assets" / "models" / "animals"

ANIMALS = [
    {"id": "meadow_rabbit", "archetype": "rabbit", "scale": 0.55, "primary": (0.48, 0.36, 0.26), "secondary": (0.88, 0.84, 0.78), "accent": (0.76, 0.32, 0.36)},
    {"id": "meadow_fox", "archetype": "canine", "scale": 0.75, "primary": (0.68, 0.14, 0.03), "secondary": (0.92, 0.88, 0.82), "accent": (0.03, 0.02, 0.02)},
    {"id": "meadow_stag", "archetype": "stag", "scale": 1.35, "primary": (0.26, 0.12, 0.05), "secondary": (0.68, 0.54, 0.36), "accent": (0.80, 0.72, 0.52)},
    {"id": "golden_boar", "archetype": "boar", "scale": 1.15, "primary": (0.58, 0.30, 0.04), "secondary": (0.20, 0.09, 0.02), "accent": (1.00, 0.76, 0.14)},
    {"id": "sand_coyote", "archetype": "canine", "scale": 0.85, "primary": (0.58, 0.34, 0.14), "secondary": (0.84, 0.68, 0.44), "accent": (0.14, 0.06, 0.03)},
    {"id": "canyon_ram", "archetype": "ram", "scale": 1.20, "primary": (0.28, 0.18, 0.12), "secondary": (0.76, 0.62, 0.48), "accent": (0.14, 0.08, 0.04)},
    {"id": "obsidian_scorpion", "archetype": "scorpion", "scale": 1.05, "primary": (0.03, 0.02, 0.04), "secondary": (0.08, 0.04, 0.12), "accent": (1.00, 0.18, 0.04)},
    {"id": "sunfire_condor", "archetype": "bird", "scale": 1.50, "primary": (0.40, 0.03, 0.02), "secondary": (0.96, 0.50, 0.04), "accent": (1.00, 0.80, 0.22)},
    {"id": "snow_wolf", "archetype": "canine", "scale": 1.05, "primary": (0.78, 0.86, 0.94), "secondary": (0.50, 0.62, 0.76), "accent": (0.05, 0.52, 0.94)},
    {"id": "ice_grizzly", "archetype": "bear", "scale": 1.85, "primary": (0.40, 0.58, 0.74), "secondary": (0.20, 0.34, 0.50), "accent": (0.24, 0.76, 1.00)},
    {"id": "frost_mammoth", "archetype": "mammoth", "scale": 2.75, "primary": (0.18, 0.12, 0.10), "secondary": (0.50, 0.68, 0.84), "accent": (0.92, 0.86, 0.72)},
    {"id": "spirit_kitsune", "archetype": "kitsune", "scale": 1.65, "primary": (0.94, 0.90, 1.00), "secondary": (0.96, 0.18, 0.26), "accent": (0.04, 0.68, 0.54)},
]


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system = "METRIC"
    bpy.context.scene.unit_settings.scale_length = 1.0


def make_mat(name: str, rgb: tuple[float, float, float], rough: float = 0.78) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    if mat.node_tree is None:
        mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (rgb[0], rgb[1], rgb[2], 1.0)
        bsdf.inputs["Roughness"].default_value = rough
    return mat


def make_box(name: str, scale: tuple[float, float, float], loc: tuple[float, float, float], rot_deg: tuple[float, float, float], mat: bpy.types.Material) -> bpy.types.Object:
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    rot_m = (
        Matrix.Rotation(math.radians(rot_deg[2]), 4, "Z")
        @ Matrix.Rotation(math.radians(rot_deg[1]), 4, "Y")
        @ Matrix.Rotation(math.radians(rot_deg[0]), 4, "X")
    )
    bmesh.ops.transform(bm, matrix=Matrix.Translation(loc) @ rot_m @ Matrix.Diagonal((*scale, 1.0)), verts=bm.verts)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    mesh.polygons.foreach_set("use_smooth", [False] * len(mesh.polygons))
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def build_animal(spec: dict) -> list[bpy.types.Object]:
    s: float = spec["scale"]
    arch: str = spec["archetype"]
    mat_p = make_mat(f"{spec['id']}_Primary", spec["primary"], 0.78)
    mat_s = make_mat(f"{spec['id']}_Secondary", spec["secondary"], 0.80)
    mat_a = make_mat(f"{spec['id']}_Accent", spec["accent"], 0.35)
    objs: list[bpy.types.Object] = []

    if arch == "bird":
        # Aerial condor resting base on Z=0
        objs.append(make_box("Body", (0.34 * s, 0.72 * s, 0.28 * s), (0, 0, 0.38 * s), (-6, 0, 0), mat_p))
        objs.append(make_box("Head", (0.22 * s, 0.26 * s, 0.20 * s), (0, -0.44 * s, 0.46 * s), (0, 0, 0), mat_s))
        objs.append(make_box("Wing_L", (0.95 * s, 0.38 * s, 0.06 * s), (0.62 * s, -0.02 * s, 0.44 * s), (0, -10, -8), mat_s))
        objs.append(make_box("Wing_R", (0.95 * s, 0.38 * s, 0.06 * s), (-0.62 * s, -0.02 * s, 0.44 * s), (0, 10, 8), mat_s))
        objs.append(make_box("Tail", (0.30 * s, 0.36 * s, 0.05 * s), (0, 0.50 * s, 0.36 * s), (8, 0, 0), mat_a))
        objs.append(make_box("Leg_FL", (0.06 * s, 0.08 * s, 0.24 * s), (0.09 * s, 0.02 * s, 0.12 * s), (0, 0, 0), mat_a))
        objs.append(make_box("Leg_FR", (0.06 * s, 0.08 * s, 0.24 * s), (-0.09 * s, 0.02 * s, 0.12 * s), (0, 0, 0), mat_a))
        return objs

    if arch == "scorpion":
        # Low-slung scorpion; glowing stinger tail tip acts as Head weakpoint
        objs.append(make_box("Body", (0.48 * s, 0.74 * s, 0.22 * s), (0, 0, 0.24 * s), (0, 0, 0), mat_p))
        objs.append(make_box("TailStem", (0.16 * s, 0.20 * s, 0.56 * s), (0, 0.40 * s, 0.50 * s), (-26, 0, 0), mat_s))
        objs.append(make_box("Head", (0.24 * s, 0.26 * s, 0.24 * s), (0, 0.26 * s, 0.80 * s), (22, 0, 0), mat_a))
        for tag, lx, ly in (("Leg_FL", 0.34, -0.22), ("Leg_FR", -0.34, -0.22), ("Leg_BL", 0.34, 0.20), ("Leg_BR", -0.34, 0.20)):
            objs.append(make_box(tag, (0.28 * s, 0.09 * s, 0.14 * s), (lx * s, ly * s, 0.12 * s), (0, 0, 0), mat_s))
        return objs

    # Quadruped baseline (Rabbit, Canine, Stag, Boar, Ram, Bear, Mammoth, Kitsune)
    body_w = 0.42 * s if arch in ("bear", "mammoth", "boar") else 0.32 * s
    body_l = 0.82 * s if arch in ("stag", "mammoth") else 0.68 * s
    body_h = 0.40 * s if arch in ("bear", "mammoth", "boar") else 0.30 * s
    leg_h = 0.22 * s if arch == "rabbit" else (0.50 * s if arch in ("stag", "mammoth") else 0.38 * s)
    leg_t = 0.13 * s if arch in ("bear", "mammoth") else 0.09 * s
    body_z = leg_h + body_h * 0.45

    objs.append(make_box("Body", (body_w, body_l, body_h), (0, 0, body_z), (0, 0, 0), mat_p))

    head_size = (0.26 * s, 0.28 * s, 0.24 * s) if arch != "mammoth" else (0.38 * s, 0.40 * s, 0.36 * s)
    head_z = body_z + (0.28 * s if arch == "stag" else 0.16 * s)
    head_y = -body_l * 0.55 - 0.10 * s
    objs.append(make_box("Head", head_size, (0, head_y, head_z), (-6, 0, 0), mat_s if arch == "rabbit" else mat_p))

    lx_off = body_w * 0.34
    ly_off = body_l * 0.34
    for tag, sx, sy in (("Leg_FL", lx_off, -ly_off), ("Leg_FR", -lx_off, -ly_off), ("Leg_BL", lx_off, ly_off), ("Leg_BR", -lx_off, ly_off)):
        objs.append(make_box(tag, (leg_t, leg_t, leg_h), (sx, sy, leg_h * 0.5), (0, 0, 0), mat_s if arch == "kitsune" else mat_p))

    # Tail / special silhouette cues
    if arch == "kitsune":
        for i in range(5):
            ang = (i - 2) * 20
            rad = math.radians(ang)
            objs.append(
                make_box(
                    f"Tail_{i + 1}",
                    (0.11 * s, 0.58 * s, 0.14 * s),
                    (math.sin(rad) * 0.22 * s, body_l * 0.62, body_z + 0.18 * s),
                    (-30, 0, ang),
                    mat_a if i % 2 == 1 else mat_s,
                )
            )
    else:
        tail_l = 0.14 * s if arch in ("rabbit", "bear", "boar") else 0.38 * s
        objs.append(make_box("Tail", (0.10 * s, tail_l, 0.10 * s), (0, body_l * 0.5 + tail_l * 0.4, body_z + 0.04 * s), (-22, 0, 0), mat_s))

    if arch in ("stag", "ram"):
        for side, sx in (("L", 0.18 * s), ("R", -0.18 * s)):
            objs.append(make_box(f"Antlers_{side}", (0.06 * s, 0.24 * s, 0.34 * s), (sx, head_y + 0.04 * s, head_z + 0.26 * s), (-18, 20 if sx > 0 else -20, 0), mat_a))

    if arch in ("boar", "mammoth"):
        tusk_l = 0.46 * s if arch == "mammoth" else 0.18 * s
        for side, sx in (("L", 0.14 * s), ("R", -0.14 * s)):
            objs.append(make_box(f"Tusk_{side}", (0.05 * s, tusk_l, 0.06 * s), (sx, head_y - tusk_l * 0.5, head_z - 0.06 * s), (22, 0, 0), mat_a))

    return objs


def export_one(spec: dict) -> dict:
    reset_scene()
    objs = build_animal(spec)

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
        "parts": [o.name for o in objs],
        "triangles": tris,
        "height_meters": round(ext.z, 3),
        "expected_studs_height": round(ext.z / 0.28, 2),
        "fbx": str(fbx_path.relative_to(PROJECT_ROOT)).replace("\\", "/"),
    }
    (OUT_DIR / f"{spec['id']}.manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    return manifest


def main() -> None:
    results = [export_one(spec) for spec in ANIMALS]
    print(f"Exported {len(results)} animals to {OUT_DIR}")
    for r in results:
        print(f"  - {r['id']}: {r['triangles']} tris, {r['expected_studs_height']} studs, parts={len(r['parts'])}")


if __name__ == "__main__":
    main()
