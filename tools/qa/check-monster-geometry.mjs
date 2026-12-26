// Run with node tools/qa/check-monster-geometry.mjs. No Roblox or Blender needed.
import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";

const root = new URL("../../src/replicated/", import.meta.url);
const dir = new URL("Shared/Voxels/MonsterGeometry/", root);
const config = readFileSync(new URL("Config/Monsters.luau", root), "utf8");
const expected = new Set(Array.from(config.matchAll(/rawSp\(\s*"([\w]+)"/g), m => m[1]));
const files = readdirSync(dir).filter(n => n.endsWith(".luau"));
let total = 0, peak = 0, sections = 0;
for (const file of files) {
  try {
    // Generated tables contain only arrays and literal values. Never execute Luau.
    const data = readFileSync(new URL(file, dir), "utf8")
      .replace(/^--.*$/gm, "").replace(/^\s*return\s+/, "")
      .replaceAll("{", "[").replaceAll("}", "]").replace(/,\s*]/g, "]");
    const rows = JSON.parse(data);
    const joints = new Set();
    let tris = 0;
    for (const [name, v, f, ...attrs] of rows) {
      assert(typeof name === "string" && name && !joints.has(name), "duplicate or missing joint " + name);
      joints.add(name);
      assert(v.length && v.length % 3 === 0 && v.every(Number.isSafeInteger), name + " positions");
      assert(f.length && f.length % 4 === 0 && f.every(Number.isSafeInteger), name + " faces");
      const count = v.length / 3;
      assert(attrs.length <= 3 && attrs.every(a => a.length === count &&
        a.every(n => Number.isInteger(n) && n >= 0 && n <= 0xffffff)), name + " attributes");
      for (let i = 0; i < f.length; i += 4) {
        const [color, a, b, c] = f.slice(i, i + 4);
        assert(color >= -0x1000000 && color <= 0xffffff, name + " tint");
        assert(Math.min(a,b,c) >= 1 && Math.max(a,b,c) <= count &&
          a !== b && a !== c && b !== c, name + " indices at face " + i / 4);
      }
      tris += f.length / 4;
    }
    assert(joints.has("Body") && tris <= 8000, "body or budget " + tris);
    sections += rows.length;
    total += tris;
    peak = Math.max(peak, tris);
    expected.delete(file.slice(0, -5));
    console.log(file, rows.length, tris);
  } catch (error) {
    console.error(file, error.message.slice(0, 120));
    process.exitCode = 1;
  }
}
console.log({ files: files.length, sections, total, peak });
assert.equal(files.length, 32);
assert.equal(expected.size, 0, "Missing or invalid species " + [...expected].join(", "));
