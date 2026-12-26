"""Headless Blender Python generator & Roblox-ready FBX/GLB exporter.

Usage:
    blender --background --python blender_export_helper.py -- --asset sword --out assets/models
    blender --background --python blender_export_helper.py -- --asset wolf --out assets/models
"""

from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system = "METRIC"
    bpy.context.scene.unit_settings.scale_length = 1.0


def linear_to_srgb(c: float) -> float:
    if c <= 0.0031308:
        return 12.92 * c
    return 1.055 * (c ** (1.0 / 2.4)) - 0.055


def make_material(name: str, rgba: tuple[float, float, float, float], metallic: float = 0.0, roughness: float = 0.6) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    if mat.node_tree is None:
        mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = roughness
    return mat


def create_mesh_object(name: str, bm: bmesh.types.BMesh, material: bpy.types.Material, flat: bool = True) -> bpy.types.Object:
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    if len(mesh.polygons) > 0:
        mesh.polygons.foreach_set("use_smooth", [not flat] * len(mesh.polygons))
    mesh.update()

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(material)
    return obj


def build_stylized_sword() -> tuple[list[bpy.types.Object], str]:
    """Build a low-poly stylized sword (~1.25m total) with grip centered at (0, 0, 0)."""
    mat_blade = make_material("BladeSteel", (0.72, 0.78, 0.88, 1.0), metallic=0.85, roughness=0.25)
    mat_guard = make_material("GuardGold", (0.85, 0.62, 0.16, 1.0), metallic=0.75, roughness=0.35)
    mat_grip = make_material("GripLeather", (0.14, 0.07, 0.04, 1.0), metallic=0.0, roughness=0.8)

    objs: list[bpy.types.Object] = []

    # 1. Grip cylinder centered at Z=0 (-0.11m to +0.11m)
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=8,
        radius1=0.022,
        radius2=0.024,
        depth=0.22,
    )
    objs.append(create_mesh_object("Sword_Grip", bm, mat_grip, flat=True))

    # 2. Pommel diamond at Z = -0.14m
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=0.036, matrix=Matrix.Translation((0.0, 0.0, -0.135)) @ Matrix.Scale(1.2, 4, (0, 0, 1)))
    objs.append(create_mesh_object("Sword_Pommel", bm, mat_guard, flat=True))

    # 3. Asymmetric crossguard at Z = +0.125m (slightly swept toward +X as orientation marker)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= 0.24
        v.co.y *= 0.055
        v.co.z *= 0.042
        if v.co.x > 0:
            v.co.z += 0.025  # Asymmetric upward sweep on +X side
        v.co.z += 0.125
    objs.append(create_mesh_object("Sword_Guard", bm, mat_guard, flat=True))

    # 4. Diamond-profile tapered blade from Z = +0.14m to Z = +1.12m
    bm = bmesh.new()
    sections = [
        (0.14, 0.045, 0.016),
        (0.45, 0.042, 0.015),
        (0.88, 0.034, 0.012),
        (1.04, 0.020, 0.008),
    ]
    rings = []
    for z, hx, hy in sections:
        ring = [
            bm.verts.new((hx, 0.0, z)),
            bm.verts.new((0.0, hy, z)),
            bm.verts.new((-hx, 0.0, z)),
            bm.verts.new((0.0, -hy, z)),
        ]
        rings.append(ring)
    tip = bm.verts.new((0.0, 0.0, 1.13))

    # Cap base
    bm.faces.new(list(reversed(rings[0])))
    # Loft rings
    for r0, r1 in zip(rings, rings[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((r0[i], r0[j], r1[j], r1[i]))
    # Tip triangles
    top = rings[-1]
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((top[i], top[j], tip))
    objs.append(create_mesh_object("Sword_Blade", bm, mat_blade, flat=True))

    return objs, "Crossguard sweeps upward on +X side; blade extends along +Z from grip at origin."


def build_lowpoly_wolf() -> tuple[list[bpy.types.Object], str]:
    """Build a stylized low-poly wolf (~0.82m tall) standing on Z=0, facing -Y."""
    mat_fur = make_material("WolfFur", (0.36, 0.39, 0.44, 1.0), metallic=0.0, roughness=0.85)
    mat_belly = make_material("WolfBelly", (0.76, 0.77, 0.80, 1.0), metallic=0.0, roughness=0.9)
    mat_nose = make_material("WolfDark", (0.04, 0.04, 0.05, 1.0), metallic=0.0, roughness=0.5)

    objs: list[bpy.types.Object] = []

    def box_part(name: str, scale: tuple[float, float, float], loc: tuple[float, float, float], rot_x: float = 0.0, mat=mat_fur):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        mat_xform = Matrix.Translation(loc) @ Matrix.Rotation(math.radians(rot_x), 4, "X") @ Matrix.Diagonal((*scale, 1.0))
        bmesh.ops.transform(bm, matrix=mat_xform, verts=bm.verts)
        return create_mesh_object(name, bm, mat, flat=True)

    # Torso & chest
    objs.append(box_part("Wolf_Torso", (0.30, 0.68, 0.28), (0.0, 0.05, 0.48), rot_x=-4.0, mat=mat_fur))
    objs.append(box_part("Wolf_Chest", (0.33, 0.28, 0.30), (0.0, -0.22, 0.52), rot_x=10.0, mat=mat_belly))

    # Head + snout facing -Y
    objs.append(box_part("Wolf_Head", (0.24, 0.26, 0.22), (0.0, -0.44, 0.68), rot_x=-8.0, mat=mat_fur))
    objs.append(box_part("Wolf_Snout", (0.12, 0.18, 0.10), (0.0, -0.61, 0.64), rot_x=-4.0, mat=mat_belly))
    objs.append(box_part("Wolf_Nose", (0.06, 0.05, 0.05), (0.0, -0.71, 0.66), mat=mat_nose))

    # Pointed ears
    for side, sx in (("L", 0.085), ("R", -0.085)):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=4, radius1=0.048, radius2=0.005, depth=0.13)
        bmesh.ops.transform(bm, matrix=Matrix.Translation((sx, -0.39, 0.83)) @ Matrix.Rotation(math.radians(-12), 4, "X"), verts=bm.verts)
        objs.append(create_mesh_object(f"Wolf_Ear_{side}", bm, mat_fur, flat=True))

    # 4 legs resting strictly on Z = 0 (height 0.40 -> center at Z = 0.20)
    leg_coords = [
        ("FL", 0.11, -0.22),
        ("FR", -0.11, -0.22),
        ("BL", 0.11, 0.29),
        ("BR", -0.11, 0.29),
    ]
    for label, lx, ly in leg_coords:
        objs.append(box_part(f"Wolf_Leg_{label}", (0.09, 0.10, 0.40), (lx, ly, 0.20), mat=mat_fur))

    # Angled tail extending toward +Y
    objs.append(box_part("Wolf_Tail", (0.09, 0.34, 0.10), (0.0, 0.50, 0.44), rot_x=-28.0, mat=mat_belly))

    return objs, "Wolf faces -Y (snout at -Y, tail at +Y), paws rest on Z=0."


def collect_manifest(objs: list[bpy.types.Object], asymmetric_note: str) -> dict:
    min_pt = Vector((math.inf, math.inf, math.inf))
    max_pt = Vector((-math.inf, -math.inf, -math.inf))
    mesh_info = []
    materials = {}

    for obj in objs:
        obj.data.calc_loop_triangles()
        tris = len(obj.data.loop_triangles)
        mesh_info.append({"name": obj.name, "triangles": tris})
        for v in obj.data.vertices:
            wp = obj.matrix_world @ v.co
            min_pt.x = min(min_pt.x, wp.x)
            min_pt.y = min(min_pt.y, wp.y)
            min_pt.z = min(min_pt.z, wp.z)
            max_pt.x = max(max_pt.x, wp.x)
            max_pt.y = max(max_pt.y, wp.y)
            max_pt.z = max(max_pt.z, wp.z)
        for mat in obj.data.materials:
            if mat and mat.name not in materials:
                bsdf = mat.node_tree.nodes.get("Principled BSDF") if mat.node_tree else None
                if bsdf:
                    rgba = list(bsdf.inputs["Base Color"].default_value)
                    srgb = [round(linear_to_srgb(c), 4) for c in rgba[:3]]
                    materials[mat.name] = {"linear_rgb": [round(c, 4) for c in rgba[:3]], "srgb_rgb": srgb}

    extents_m = max_pt - min_pt
    return {
        "mesh_count": len(objs),
        "total_triangles": sum(m["triangles"] for m in mesh_info),
        "meshes": mesh_info,
        "materials": materials,
        "extents_meters": {"x": round(extents_m.x, 4), "y": round(extents_m.y, 4), "z": round(extents_m.z, 4)},
        "expected_roblox_studs": {
            "x": round(extents_m.x / 0.28, 3),
            "y": round(extents_m.z / 0.28, 3),  # Blender Z -> Roblox Y (height)
            "z": round(extents_m.y / 0.28, 3),  # Blender Y -> Roblox Z
        },
        "asymmetric_feature": asymmetric_note,
    }


def export_assets(out_dir: Path, stem: str, manifest: dict) -> None:
    out_dir.mkdir(parents=True, exist_ok=True)
    fbx_path = out_dir / f"{stem}.fbx"
    glb_path = out_dir / f"{stem}.glb"
    manifest_path = out_dir / f"{stem}.manifest.json"

    # Apply transforms cleanly
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    bpy.ops.export_scene.fbx(
        filepath=str(fbx_path),
        use_selection=False,
        object_types={"MESH"},
        global_scale=1.0,
        apply_unit_scale=True,
        apply_scale_options="FBX_SCALE_UNITS",
        axis_forward="-Z",
        axis_up="Y",
        bake_space_transform=True,
        use_mesh_modifiers=True,
        mesh_smooth_type="FACE",
        path_mode="COPY",
        embed_textures=True,
    )

    bpy.ops.export_scene.gltf(
        filepath=str(glb_path),
        export_format="GLB",
        use_selection=False,
        export_apply=True,
        export_yup=True,
    )

    manifest_path.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"Exported: {fbx_path}, {glb_path}, {manifest_path}")


def main() -> None:
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Generate and export Roblox-ready Blender assets.")
    parser.add_argument("--asset", choices=["sword", "wolf"], default="sword")
    parser.add_argument("--out", type=Path, default=Path("assets/models"))
    args = parser.parse_args(argv)

    reset_scene()
    if args.asset == "sword":
        objs, note = build_stylized_sword()
    else:
        objs, note = build_lowpoly_wolf()

    manifest = collect_manifest(objs, note)
    export_assets(args.out, f"lowpoly_{args.asset}", manifest)


if __name__ == "__main__":
    main()
