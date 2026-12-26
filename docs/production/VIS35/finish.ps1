ffmpeg -y -loglevel error -i Angle0.png -i Angle1.png -i Angle2.png -filter_complex "hstack=inputs=3,scale=1440:480" -frames:v 1 Views.png
ffmpeg -y -loglevel error -i ../VIS34/Angle0.png -i Angle0.png -filter_complex "[0:v]scale=604:604,pad=640:640:18:18:color=0x0b110e[left];[1:v]scale=640:640[right];[left][right]hstack" -frames:v 1 Compare.png
ffmpeg -y -loglevel error -i Turntable.mp4 -vf "fps=1,scale=240:180,tile=3x2" -frames:v 1 Check.jpg
ffprobe -v error -show_entries stream=nb_frames,duration,width,height Turntable.mp4
Copy-Item Turntable.mp4 RootColossus-V4.mp4 -Force
Compress-Archive -Path Review.html,Notes.txt,RootColossus.blend,RootColossus.glb,RootColossus.fbx,RootColossus-V4.mp4,Bark.png,Canopy.png,V3.png,Concept.png,Views.png,Proof.png,Compare.png,Angle*.png,Detail*.png -DestinationPath RootV4.zip
Get-Item RootV4.zip | Select-Object Length
