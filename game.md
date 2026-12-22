# Signal Run • Player and build guide

Follow Mira across five environments and 50 missions to rescue her brother. [Watch the opening](build/Three-Knocks.mp4) or see the [story, unlocks and specialist counters](STORY.md).

## The first five missions

[Watch the playable opening](build/first-five.mp4) · [Frost Hunt](build/intro2.png) · [Boss core](build/phone/exposed.png)

On an existing save, open Campaign, choose chapter one and select Stage 01. Replaying keeps your progress and permanent purchases. Each mission grants a star for victory, one for the optional task and one for finishing with at least 12 soldiers. Your highest star count is saved. Each new star above the first pays 30 extra credits once.

| Mission | Bonus task | Try this |
|---|---|---|
| 01 Sunscar Outpost | Recruit 6 | Start left, then swing right for Rotary. Return to the center when enemies crowd the tank. |
| 02 Frost Hunt | Defeat 4 marked captains | Steer toward a gold reticle to bypass the captain’s damage reduction. |
| 03 Sunbreak Pass | Break 4 barricades | Line the tank up for two direct hits. A broken wall blasts nearby machines. |
| 04 Harbor Siege | Evade 5 salvos | Let the mortar lock on, then dodge the target marker. Watch both Titan missiles. |
| 05 Molten Crown | Hit 3 exposed cores | Dodge Atlas, then keep firing. Each opening counts once. Watch for a double slam at low health. |

Fight in the center and dodge attacks to charge a hero power. Tap the lit ability or press F. Mira can Rally the squad. From Stage 4, move right to use Kestrel’s Pierce while she is alive. Use Emergency Pulse for healing in the opening missions.

## Missions 6–10

[Watch 15 seconds of battle footage](build/Frontline-6-10.mp4) or [read the mission guide and playtest results](FRONTLINE-6-10.md). Use blue pickups to replace casualties. Leave the left lane periodically so reinforcements keep arriving. Look for green SOS markers in Stage 8. Tap a boss weapon to focus fire, or press Q or R on a keyboard.

## Start playing

- Windows users can launch [SignalRun-Frontline.exe](build/SignalRun-Frontline.exe). The game data is embedded.
- For Android use the [debug APK](build/SignalRun-Frontline.apk) on a compatible ARM64 device. It is signed for testing.
- For a browser, serve the contents of [the web folder](build/frontline-web/) over HTTP. From the project directory run `python -m http.server 8127 --bind 127.0.0.1 --directory build/frontline-web` and visit [the local game](http://127.0.0.1:8127/). The [web ZIP](build/SignalRun-Frontline-web.zip) has index.html at its root. Use a WebGL 2 browser and a server that serves .wasm as application/wasm.
- To edit, import project.godot into Godot 4.7.2 and press F5. The entry point is main.tscn. The project uses GDScript and Compatibility rendering.

## Lobby and campaign

[Open the lobby preview](build/1100home.png) or the [phone layout](build/story-qa/home.jpg). The mission card shows the enemy commander, wave count and win reward. Deploy is free. Tap the stage name to see the route. Use [Campaign](build/1100atlas.png) to browse five chapters with ten stages each. Select an outpost for the boss and battlefield. Gold flags mark the next operation and green flags mark cleared stages. Swipe or use the arrows to change chapters. Tap the chapter title to open [all five chapters](build/story-qa/chapters.jpg). Locks mark future missions. Clear the preceding stage to deploy there. A check marks a completed stage. The final mission leads back to the campaign map.

The [Supply Shop](build/1100store.png) opens with 300 credits on a new profile. Select an item to compare stats, then confirm or close. Each of three ranks costs 150, 300 and 550 credits respectively. Reinforcements adds two soldiers per rank, Rapid fire boosts squad damage by 10% per rank, Tank plating grants one starting armor per rank and Air command reduces the cooldown by one second per rank. The [Specialists tab](build/405specialists.png) adds four permanent upgrades. Field medic saves one more soldier per rank after armor runs out. Power cell adds half a second of Overdrive per rank. Target scope widens the aiming bonus by 10% per rank. Heavy cannon adds 10% tank damage per rank against enemies. All eight items carry into later battles. First victories pay 120 credits or 200 on every tenth stage. Replay wins pay 30 credits.

The [Field guide](build/405guide.png) includes six tactics, six weapon and vehicle notes and [nine machine profiles](build/1100enemies.png), plus [seven new profiles](build/405units.png) for heroes and red enemies. Tap an illustration, swipe or use the arrows. Select a boss to see its attack poses. Use Tab or the arrow keys to focus controls, Enter or Space to activate and Escape to close an offer or return to the lobby. Leaving a paused battle for the lobby or campaign ends the attempt.

## Battle previews

[Portrait formation](build/phone/intro1.png) · [Mortar warning](build/phone/mortar.png) · [Jungle crossing](build/breach.png) · [Atlas with a full platoon](build/phone/boss100.png)

Mira starts alone behind the escort tank. The scout joins from Stage 4 and boosts every fifth volley by 52%. Sol joins in Stage 8. Move left and choose Rescue in Support to revive a fallen soldier. In Stages 8–10 his automatic triage also requires a short break from incoming damage. Replay earlier stages with their original lineups. The first five missions grant purchased reinforcements on the first recruitment pickup. Stages 6–50 begin with seven troops plus purchased bonuses. See [Fronts](build/story-qa/guide0.jpg) for the twelve new combatants.

## Battle controls across all 50 stages

Tap the shield for Guard, the gold star for Support and the green cross for Pulse. Choose a hero power, Barrage or Air from Support. On stages 11–50, Pulse restores up to two fallen troops, adds one armor and blocks incoming lane strikes for 2.5 seconds. Dodge or block attacks to recharge. Pause to mute or inspect armor. The squad bar tracks strength relative to the largest formation in the current run.

## First battle

Select Deploy. Tap the road, drag across the road or use the keyboard. The squad fires automatically.

- **Recruit** collects volunteers from blue blocks. Bundles give three troops.
- **Fight** spreads shots across the advancing ranks. Align with an enemy for 55% extra damage. A breach anywhere harms the convoy.
- **Upgrade** shoots a gold crate. In the first five missions, six hits improve your weapon or grant a tactical cache at Nova. In stages 6–10, look for weapon, refit and ammo labels on crates costing 6–12 hits. From stage 11, **Fire to unlock** uses the original reward of up to six troops, a weapon tier, a tank rank and two armor points. Rotary fires faster, Arc chains between targets and Nova hits a wider group. At the upgrade caps, crates can still replace losses.

The boss enters after the final wave. From stage 11 you can see it waiting behind the army.

**Overdrive** rewards clean play. Defeat eight ordinary enemies without losing a soldier to fill the segments below your weapon. Tank and helicopter kills count too. The squad gets 18% extra damage for three seconds before Power cell upgrades. Armor and medics can protect your streak, so aim at barricades early.

| Action | Touch or mouse | Keyboard |
|---|---|---|
| Start | Deploy | Space or Enter |
| Steer | Tap the road or drag horizontally | A/D or left/right |
| Hero power | Open the gold star and tap the charged power | F |
| Guard or Emergency Pulse | Tap the shield or green cross | G or E |
| Tank Barrage | Open the gold star and tap Barrage | B |
| Focus a boss weapon in stages 1–10 | Tap the weapon | Q or R |
| Call helicopter | Open the gold star and tap AIR during combat | H |
| Toggle effects | Speaker icon | M |
| Pause or resume | II, then Resume | P or Escape |
| Retry or continue | Result button | Enter or Space |
| Replay | Campaign → cleared node → Replay | Tab and Enter |

Progress saves after a boss falls. Losing never removes unlocks or credits. Saves are local to each installation or browser origin. Clearing site data can erase browser progress.

## Autopilot and test saves

Normal play uses `user://armory.cfg`. Autopilot runs in the editor and Autopilot command-line sessions use `user://autopilot/armory.cfg`. Stars, credits, gear, unlocks, story progress and the mute setting stay separate. A missing test profile starts from a new campaign. The Windows test profile on this machine was seeded once from the existing level 10 save.

To play manually on the test profile, run `godot --path . -- --test-save` from the project directory with your Godot executable. Look for **Signal Run · Test save** in the game window title or the isolated save path in Godot's Output panel.

If Autopilot takes over an open player session, the game reloads into the test profile. Finish a personal battle before starting automation to avoid losing the current attempt. Once testing begins, that game process stays on the test profile. After Autopilot stops, close the running game and press F5 again for normal play.

## Perfect dodges

Leave a targeted lane early for safety. For a counterattack, stay in the lane until the small target ring turns gold and **DODGE NOW** appears. Move the squad center into clear space before the countdown ends. A perfect dodge doubles the next squad volley automatically. You can combine it with Overdrive. Check your perfect dodge count and longest dodge streak on the pause and results screens.

| Threat | What to watch for | How to escape |
|---|---|---|
| [Drill](build/phone/attack2_9.png) | Both claws rise, then the drill hits the road | Move clear of the gold lane before the shockwave arrives |
| [Warden](build/phone/attack6_19.png) | The wings open and a violet orb curves toward the marked lane | Ignore the curve and stay clear of the marked destination. A mint shield means you have flanked it |
| [Titan](build/phone/attack10_19.png) | Both missile racks ignite | Move to the single unmarked outside lane. Escaping only one missile earns no counter |
| [Atlas](build/phone/attack100_19.png) | A fist rises, followed on the next cast by twin missiles | Dodge the targeted fist and return to the middle for the double strike |

## Vehicle tactics

- Start with a Mk I escort tank. Follow the black and amber barricades marked MK +1. Keep the center of your formation in their lane for two cannon shots. The first two destroyed barricades upgrade your tank to Mk II and Mk III. Gold crates also upgrade the tank from stage 6. Later ones replenish armor. Tank rank and armor reset each mission.
- The ARM counter is how many points of damage you can absorb before losing soldiers. Steering away from an intact barricade avoids the collision but forfeits the reward.
- Open the gold star and tap AIR or press H to call a six-second rocket pass. The next pass becomes available up to 13 seconds after the call. Save one for a packed wave or the boss.
- Move the squad center away from the target markers before impact. Drill targets one lane. Move to the side of Warden’s purple shield to deal full damage. Against Titan, use the unmarked outside lane.

## Battle recording

[Watch the new attack animations and counterattacks](build/first-five.mp4). Run the game with extra arguments `-- demo` at a fixed 30 FPS to reproduce the route. For a new video from the project root run `godot --write-movie build/run.avi --fixed-fps 30 -- demo`. The recording visits all five opening stages and skips repeated waves before the finale. Demo play does not unlock levels. Sound preference persists locally.

[Fighting captains](build/phone/intro2.png) · [Atlas attack warning](build/slam.png) · [Mission results](build/stars.png)

## Project guide

- [Product scope and acceptance checks](prd.md)
- [Visual design and campaign](design.md)
- [Rules, formulas and testing](logic.md)
- [Asset inventory and production notes](assets.md)
- [50 stage definitions](campaign.json)
- [Original research](GAME-BRIEF.md) records early brainstorming. The soldier and gate design in the current documents supersedes its drone proposal.

## Build and test

Run these from the project root with the Godot 4.7.2 executable available as godot. Install matching export templates. Android also uses the configured Android SDK, Java and a debug signing key.

```sh
godot --headless --import
godot --headless --quit-after 180 -- check
godot --headless --quit-after 15 -- shopcheck
godot --headless --export-debug "Windows Desktop"
godot --headless --export-debug Web
godot --headless --export-debug Android
```

The web preset writes build/index.*. Refresh build/frontline-web with all index.* files after a new export and zip its contents to distribute. The build and concepts folders contain .gdignore files so source imports skip them. Keep signing credentials out of source control. Current builds are development snapshots.
