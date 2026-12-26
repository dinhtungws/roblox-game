ffmpeg -y -loglevel error -i Angle0.png -i Angle1.png -i Angle2.png -filter_complex "hstack=inputs=3,scale=1440:480" -frames:v 1 Views.png
ffmpeg -y -loglevel error -i OldClose.png -i Detail0.png -filter_complex "[1:v]scale=600:600[right];[0:v][right]hstack" -frames:v 1 Compare.png
ffmpeg -y -loglevel error -i RootColossus-V5.mp4 -vf "fps=1,scale=240:180,tile=3x2" -frames:v 1 Check.jpg
ffprobe -v error -show_entries stream=nb_frames,duration,width,height RootColossus-V5.mp4
Compress-Archive -Path Review.html,Notes.txt,RootColossus.blend,RootColossus.glb,RootColossus.fbx,RootColossus-V5.mp4,Bark.png,Canopy.png,V4.png,Concept.png,Views.png,Proof.png,Compare.png,Angle*.png,Detail*.png -DestinationPath RootV5.zip
Get-Item RootV5.zip | Select-Object Length