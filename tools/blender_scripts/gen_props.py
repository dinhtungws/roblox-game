"""Headless Blender generator for biome trees, rocks, and props.

Usage:
    blender --background --python tools/blender_scripts/gen_props.py
"""

from __future__ import annotations

import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix


PROJECT_ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = PROJECT_ROOT / "assets" / "models" / "props"


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system = "METRIC"
    bpy.context.scene.unit_settings.scale_length = 1.0


def make_mat(name: str, rgb: tuple[float, float, float]) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    if mat.node_tree is None:
        mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (rgb[0], rgb[1], rgb[2], 1.0)
        bsdf.inputs["Roughness"].default_value = 0.82
    return mat


def link_bm(name: str, bm: bmesh.types.BMesh, mat: bpy.types.Material) -> bpy.types.Object:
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


def export_fbx(filename: str) -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.ops.export_scene.fbx(
        filepath=str(OUT_DIR / filename),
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


def gen_pine_tree(name: str, leaf_rgb: tuple[float, float, float]) -> None:
    reset_scene()
    mat_trunk = make_mat("Trunk", (0.14, 0.08, 0.04))
    mat_leaf = make_mat("Leaves", leaf_rgb)

    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=0.28, radius2=0.18, depth=2.0, matrix=Matrix.Translation((0, 0, 1.0)))
    link_bm("Trunk", bm, mat_trunk)

    for idx, (z, r, h) in enumerate(((2.4, 1.5, 1.8), (3.5, 1.15, 1.6), (4.5, 0.75, 1.3))):
        bm_c = bmesh.new()
        bmesh.ops.create_cone(bm_c, cap_ends=True, segments=7, radius1=r, radius2=0.05, depth=h, matrix=Matrix.Translation((0, 0, z)))
        link_bm(f"Canopy_{idx + 1}", bm_c, mat_leaf)

    export_fbx(f"{name}.fbx")


def gen_boulder(name: str, rock_rgb: tuple[float, float, float]) -> None:
    reset_scene()
    mat_rock = make_mat("Rock", rock_rgb)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.2)
    for i, v in enumerate(bm.verts):
        jitter = 0.85 + 0.30 * abs(math.sin(i * 1.73))
        v.co.x *= jitter * 1.2
        v.co.y *= jitter * 1.0
        v.co.z = max(0.0, (v.co.z + 0.85) * 0.78)
    link_bm("Boulder", bm, mat_rock)
    export_fbx(f"{name}.fbx")


def main() -> None:
    gen_pine_tree("meadow_tree", (0.08, 0.36, 0.12))
    gen_pine_tree("frost_pine", (0.72, 0.84, 0.94))
    gen_boulder("meadow_rock", (0.28, 0.30, 0.33))
    gen_boulder("canyon_rock", (0.58, 0.22, 0.11))
    gen_boulder("frost_rock", (0.46, 0.56, 0.68))
    print(f"Exported 5 biome props to {OUT_DIR}")


if __name__ == "__main__":
    main()
