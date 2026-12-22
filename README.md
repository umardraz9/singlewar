# Signal Run

![Signal Run](media/Cover-1280.png)

A three-lane tactical runner built in Godot 4.7.2. Recruit allies on the left, fight through the center and fire at supply crates on the right. Survive 50 stages across nine environments.

[Watch the gameplay trailer](media/Signal-Run-Trailer.mp4) · [Screenshots and artwork](media/) · [Battle environments](scenery/FIELD-NOTES.md)

## Play

Open project.godot with Godot 4.7.2, wait for import and press F5. Drag across the road or use A and D or the arrow keys. On Windows set GODOT_BIN to the Godot executable to use the launchers. Play-All-Levels.cmd opens a separate review profile. Play-Story.cmd starts normal progression.

## Test and export

Test-Level4.cmd runs the isolated Harbor suite. Install matching Godot export templates for builds. Choose Web for normal progression. For the local unlocked preview, export Review Web to build/review-platforms/web/index.html and run Play-Web-Review.cmd with Python 3 installed.

This source tree excludes private saves, optional editor plugins, signing keys and generated builds.
