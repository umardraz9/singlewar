# WARBOUND — Rise of the Last Battalion

![WARBOUND](media/Cover-1280.png)

A three-lane tactical runner built in Godot 4.7.2. Recruit allies on the left, fight through the center and fire at supply crates on the right. Survive 50 stages across nine environments.

[Watch the gameplay trailer](media/WARBOUND-Trailer.mp4) · [Screenshots and artwork](media/) · [Battle environments](scenery/FIELD-NOTES.md)

## Play

Open project.godot with Godot 4.7.2, wait for import and press F5. Drag across the road or use A and D or the arrow keys. On Windows set GODOT_BIN to the Godot executable to use the launchers. Play-All-Levels.cmd opens a separate review profile. Play-Story.cmd starts normal progression.

On Windows, macOS and Linux, the first normal launch copies existing Signal Run saves and mute settings into the WARBOUND profile without replacing existing files. The isolated test profile skips migration.

## Test and export

Test-Level4.cmd runs the isolated Harbor suite. Install matching Godot export templates for builds. Use Python 3.10+ and run `python tools/web_build.py "path/to/godot" --review` for the unlocked local preview, then launch Play-Web-Review.cmd. Omit `--review` to create build/WARBOUND-Web.zip with normal progression. The web preparation step uses a separate project under build/web-stage to keep the original art intact. It targets the Godot 4.7.2 texture and JS formats. Recheck the template bindings and light types before changing Godot versions or adding omni or area lights.

This source tree excludes private saves, optional editor plugins, signing keys and generated builds.

## Store packages

Run the normal web build above to prepare build/public/index.html. Run python tools/package.py to create the itch.io and GamePix archives and media kit under build/. Use clean output directories when rebuilding. Use a WebGL 2 browser and serve index.wasm as application/wasm. Enable HTTP compression for the engine if the host supports it. The single-threaded web export presents directly to the main canvas. For a performance check, use a fresh browser profile, deploy, trigger air support and collect the first weapon upgrade. Measure deployment and active gameplay separately. The GamePix build loads SDK v3 and connects pause, resume, mute and save synchronization. Validate it in the GamePix Testing Toolkit before publishing. Ads are not enabled.

Keep the original atlas sizes in the editor. The web tool restores the logical sprite coordinates after scaling selected textures. Applying one size limit to every sheet changes the crop of the reward cards.
