# WARBOUND — Rise of the Last Battalion

![WARBOUND](media/Cover-1280.png)

A three-lane tactical runner built in Godot 4.7.2. Recruit allies on the left, fight through the center and fire at supply crates on the right. Survive 50 stages across nine environments.

[Watch the gameplay trailer](media/WARBOUND-Trailer.mp4) · [Screenshots and artwork](media/) · [Battle environments](scenery/FIELD-NOTES.md)

## Play

Open project.godot with Godot 4.7.2, wait for import and press F5. Drag across the road or use A and D or the arrow keys. On Windows set GODOT_BIN to the Godot executable to use the launchers. Play-All-Levels.cmd opens a separate review profile. Play-Story.cmd starts normal progression.

On Windows, macOS and Linux, the first normal launch copies existing Signal Run saves and mute settings into the WARBOUND profile without replacing existing files. The isolated test profile skips migration.

## Test and export

Test-Level4.cmd runs the isolated Harbor suite. Install matching Godot export templates for builds. Choose Web for normal progression. For the local unlocked preview, export Review Web to build/review-platforms/web/index.html and run Play-Web-Review.cmd with Python 3 installed.

This source tree excludes private saves, optional editor plugins, signing keys and generated builds.

## Store packages

Export the Web preset to build/public/index.html in a clean checkout. Run python tools/package.py to create the itch.io and GamePix archives and media kit under build/. Use clean output directories when rebuilding. The package loader targets modern browsers with DecompressionStream support. The GamePix build loads SDK v3 and connects pause, resume, mute and save synchronization. Validate it in the GamePix Testing Toolkit before publishing. Ads are not enabled.

For a smaller download, import the large PNG textures with lossy compression at quality 0.83 and a 1536 pixel size limit in a separate web export copy. Keep the master artwork at full resolution.
