$ErrorActionPreference = "Stop"
foreach ($spec in @("Edge 768 256","Foam 384 384")) {
    $name,$w,$h = $spec.Split(" ")
    $tmp = [IO.Path]::GetTempFileName()
    try {
        ffmpeg -loglevel error -y -i "assets/models/TideCut/$name.png" -vf "scale=${w}:${h}:flags=lanczos" -pix_fmt rgba -f rawvideo $tmp
        $bytes = [IO.File]::ReadAllBytes($tmp)
        if ($bytes.Length -ne 4*[int]$w*[int]$h) { throw "Invalid $name" }
        $data = [Convert]::ToBase64String($bytes)
        for ($i=0; $i*160000 -lt $data.Length; $i++) {
            $part = $data.Substring($i*160000,[math]::Min(160000,$data.Length-$i*160000))
            Set-Content "src/client/Modules/Tide$name$i.luau" ('return "'+$part+'"') -Encoding ascii
        }
    } finally { Remove-Item -LiteralPath $tmp }
}
stylua (Get-ChildItem src/client/Modules/TideEdge*.luau,src/client/Modules/TideFoam*.luau).FullName
