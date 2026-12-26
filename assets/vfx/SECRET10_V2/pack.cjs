const {execFileSync}=require("node:child_process"), fs=require("node:fs"),z=require("node:zlib");
let out="--!strict\n-- SECRET10 V2. Rebuild with node assets/vfx/SECRET10_V2/pack.cjs\nreturn {\n";
for (let [name,w,h] of [["FX",512,512],["Moon",640,360]]) {
 const raw=execFileSync("ffmpeg",["-v","error","-i",__dirname+"/"+name+".png","-vf","scale="+w+":"+h+":flags=lanczos","-pix_fmt","rgba","-f","rawvideo","pipe:1"],{maxBuffer:2000000});
 if(raw.length!==4*w*h)throw Error(name);
 const b=z.zstdCompressSync(raw);
 if(!z.zstdDecompressSync(b).equals(raw))throw Error("roundtrip");
 out+="\t"+name+' = "'+b.toString("base64")+'",\n';
}
fs.writeFileSync("src/client/Modules/VFX/SecretAtlas.luau",out+"}\n")
