# WARBOUND • Asset register

| Source | Contents | Use |
|---|---|---|
| [vanguard.png](battle/vanguard.png) | Original generated transparent atlas of Guard, support and Pulse buttons, five boss weapons and a wreck | Missions 1–5 in field_hud.gd and boss_rig.gd |
| [battle.png](concepts/battle.png) | Generated portrait visual target | Art direction only |
| [base.png](concepts/base.png) | Generated rail depot concept | Future strategy screen |
| [Jade Valley](build/phone/field3.png) | Godot portrait capture | Current visual baseline |
| [art.gd](art.gd) | Runtime model recipes | Mesh construction and cache |
| [main.gd](main.gd) | Camera, sunlight, fog, UI and effects | Runtime presentation |
| [Fronts atlas](battle/relay.png) | Four two-pose bosses, four enemies and four allied specialists | [Godot pack and JSON](build/Signal-Run-Atlas.zip) |
| [Radio Log](ui/story.png) | Four original illustrated story panels and four original WAV cues | [Story guide](STORY.md) and [playback](story.gd) |
| [campaign.json](campaign.json) | 50 stage records | Required game data |

## Menu art

[menu.gd](menu.gd) draws controls, labels, paths and stat comparisons at runtime. The AI-generated [command squad](ui/command.png) and [title lettering](ui/warbound-logo.png) are separate layers for phone and desktop. The [interface sheet](ui/kit.png) contains 16 illustrated assets including navigation, map buildings, Specialist equipment, coins and a medal. The old lobby image remains available for reference. [Store](ui/store.png) contains four item illustrations rendered from individual regions. [Canyon](ui/map.png), [jungle](ui/jungle.png), [snow](ui/snow.png), [port](ui/port.png) and [volcanic](ui/volcano.png) artwork provide the five campaign backgrounds. The menu retains the most recently viewed map texture and requests the next one when the chapter changes.

The ui folder contains 20 custom SVG symbols. Barlow Black Italic, Bold and SemiBold are bundled with the [SIL Open Font License](ui/OFL.txt). Retain the license when distributing the fonts. The browser and native builds use the same local resources.

## Opening missions

[opening.gd](opening.gd) draws captain markers, the exposed core, hero controls, phase feedback and the Pierce beam. [lanes.gd](lanes.gd) crops the original crate to fit dynamic weapon labels during missions 1–5. The five battles use the existing music track with adaptive intensity.

## Battle art

Fourteen AI-generated PNG sheets are in [battle](battle/). [battle_art.gd](battle_art.gd) maps atlas regions to camera-facing sprites with a foot pivot, mipmaps and depth testing. The same weapon and vehicle art appears in the HUD. The silhouettes use soft contact shadows.

| Sheet | Content | Runtime |
|---|---|---|
| [Scout](battle/scout.png) | Six sharpshooter running poses | squad.gd |
| [Medic](battle/medic.png) | Six rescue specialist running poses | squad.gd |
| [Legion](battle/legion.png) | Three minions and three Atlas attack poses | attacks.gd and battle_art.gd |
| [Rewards](battle/rewards.png) | One-soldier block and six-soldier crate with live counter | lanes.gd |
| [Commander](battle/captain.png) | Gold helmet wings, red scarf, six running poses | squad.gd |
| [Infantry](battle/heroes.png) | Six running poses with different leg and scarf positions | squad.gd |
| [Armor](battle/armor.png) | Three tank ranks and a gunship with a separate 3D main rotor | convoy.gd |
| [Opponents](battle/foes.png) | Six machines and Drill, Warden and Titan | main.gd and convoy.gd |
| [Boss attacks](battle/casts.png) | Three poses per boss, arranged in rows for Drill, Warden and Titan | attacks.gd |
| [Enemy actions](battle/pounce.png) | One action keyframe for each of the six regular machines | attacks.gd |
| [Armory](battle/armory.png) | Four guns, recruit portrait and two barricade damage states | battle_art.gd and convoy.gd |
| [Pads](battle/pads.png) | Legacy platforms | Retained for reference |
| [Blast](battle/burst.png) | Six stages of flash, flame and smoke in a 3 by 2 grid | main.gd and explosions.gd |
| [Bridge surface](battle/deck.png) | Tiled road surface | deck.gdshader |

[squad.gd](squad.gd) registers each runner by helmet center and foot height. [art.gd](art.gd) builds the four shoulder weapons and a separate spinning barrel assembly. [gunfire.gd](gunfire.gd) projects the muzzle, tracers, shell casings, energy arcs and sparks. [attacks.gd](attacks.gd) defines keyframe regions, release timing, the Warden shield and projectile trails. [convoy.gd](convoy.gd) offsets the gunship as the viewport narrows. Enemies hover, recoil, lunge or charge according to type. [explosions.gd](explosions.gd) pools 3D sparks. The HUD draws the shock ring and blast frames over the projected impact point.

## Convoy and terrain

[landscape.gd](landscape.gd) controls regional sunlight, fill and fog. [deck.gdshader](deck.gdshader) renders slab seams and grit over the tiled road texture on 13 scrolling bridge segments. [sunscar.gd](sunscar.gd) assembles the gatehouse, flags, weather particles, shadows, dust and background. The bridge uses 3D geometry. Units, pickups and obstacles use transparent artwork positioned in that world. Each distant vista is one static painted panorama. The camera crops it to the viewport and offsets it during steering.

The [original canyon](sunscar_backdrop.png) supplied the composition for four new AI-generated backgrounds, [snow](scenery/snow.png), [jungle](scenery/jungle.png), [port](scenery/port.png) and [lava](scenery/lava.png). Only the active region is referenced by the horizon material. The three earlier Sunscar character cutouts remain in the workspace for reference and are excluded from game exports.

## Sound bank

The original effects are synthesized at 24 kHz mono, 16-bit PCM. Rebuild the nineteen WAVs with `python audio/synthesize.py` and reimport in Godot. sound.gd cycles through twelve playback channels for overlapping shots, kills, breaches, pickups and result tunes. The SFX control or M toggles the local mute marker. The convoy adds a cannon, a missile, rotor takeoff and a warning alarm. Drill, Warden and Titan each have a separate release sound. A rising two-note cue signals a perfect dodge. Sunscar Outpost uses the existing looping audio/sunscar_outpost.ogg music track.

## Replacement workflow

Replace a PNG with the same dimensions or update the atlas rectangles in battle_art.gd or attacks.gd and the runner registration in squad.gd. Preserve transparent margins so adjacent frames do not bleed at distance. Reimport in Godot and check both portrait and wide framing, especially weapon fire and troop overlap at 32 soldiers. Retain licenses and attribution alongside any future third-party assets. Review engine notices before public distribution.
