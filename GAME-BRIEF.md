# Signal Run

Research notes and a first playable level for an original mobile squad shooter. The title is a working name.

## Godot platform plan

Use one Godot 4.7.2 project with GDScript and the Compatibility renderer. Target Android, web and Windows first. For a native iOS release, plan a separate build step on macOS with Xcode.

| Target | Controls | First test |
| --- | --- | --- |
| Android | One-thumb horizontal drag | Check touch response and frame rate during the largest wave. |
| Web | Touch, mouse drag, A/D and arrow keys | Export single-threaded, serve over HTTP and test resizing, input and reloads. |
| Windows | Mouse drag, A/D and arrow keys | Check windowed and fullscreen play. |

Keep the same playable track width and enemy warning distance on every screen. Show extra scenery on wide screens. Map all controls to the same steering logic. Start with simple meshes and reuse projectiles. Measure the busiest wave on a phone and in a browser before increasing crowd size.

The first technical milestone is to play the same 45-second mission on all three targets with an immediate restart. Check [Godot web export requirements](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html) and [iOS build requirements](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html).

## What the references show

The [35-second YouTube Short by @jpgaming194](https://www.youtube.com/shorts/2_7Tuwlklrw) identifies itself as an ad description. These are observations from playback. The footage doesn't establish the controls, damage formulas, or availability of this exact level in the released app.

| Time | What happens onscreen | Design takeaway |
| --- | --- | --- |
| 0:04 | The group moves over colored rows and +1 and +2 appear in quick succession. | Show each recruit joining the formation immediately. |
| 0:07 | The squad has shifted left and sends a stream of shots into a crowd. A numbered weapon target is visible ahead. | Make the choice between growing and shooting easy to read with one thumb. |
| 0:16 | A large enemy reaches the front rank with little health remaining. | Let the player see both remaining health and distance to contact. |
| 0:24–0:27 | Two numbered targets display a heavy weapon and a vehicle. The squad's appearance and volley change. | Make upgrades visible on the battlefield without opening a menu. |
| 0:31–0:34 | A shielded enemy closes in. The formation shrinks dramatically as the clip ends. | Give players a warning and a way to counter a tough enemy. |

## What the published game offers

RiverGame's [Google Play listing](https://play.google.com/store/apps/details?id=com.topwar.gp) shows 50M+ downloads, a 4.6 rating and about 795K reviews in the US listing at the time of review. The game is free to play, lists ads and in-app purchases, and requires a network connection. These figures describe the whole game. They don't tell us how many people play the shooter activity.

The developer describes an island base that trains forces, matching pairs that upgrade buildings, skills and units, and heroes with equipment leading land, sea and air forces. Longer-term play includes alliances, server battles and weekly contests for control of the capital.

In a [2024 App Store response](https://apps.apple.com/ai/app/top-war-battle-game/id1479198816), the developer described advertised gameplay as an activity for players at levels 10–20. The reply doesn't identify this particular Short or establish today's unlock rules.

The [featured Google Play reviews](https://play.google.com/store/apps/details?id=com.topwar.gp&showAllReviews=true) offer a useful design question. Erin Morris and Richard Pena describe map tasks or repeated taps getting in the way of play. Lisa Jade Clark highlights rewards and an active alliance. These are individual accounts. Test whether players want another run immediately or enjoy a short upgrade break.

## Proposed game

Escort a repair train through a desert solar farm. A swarm of small rescue drones protects the engine from scrap machines. Use original drone designs, terrain, effects, music and interface art.

Drag horizontally anywhere on the lower screen. Drones aligned with the charging rail recruit idle drones. Those over the track fire automatically at approaching machines. The train keeps moving while the player recruits. Each second spent recruiting leaves less space to stop the next wave.

**The signature move is splitting the formation.** Straddle the line and part of the swarm keeps firing while the rest recruits. Light up the drones in each role so the player can see the tradeoff. Limit the rail to a few active sockets at a time. This gives the player a reason to move the entire swarm back into combat once the sockets run dry.

### First mission, 45 seconds

| Time | Encounter | What the player learns |
| --- | --- | --- |
| 0–6 s | Start with three drones. A short charging rail holds six more. A single drag cue appears. | Slide to recruit. |
| 6–15 s | A slow group of scrap crawlers approaches. The rail runs out. | Return to the track to fire. |
| 15–25 s | A second rail opens alongside a pulse upgrade target. A few crawlers advance at the same time. | Split the swarm or commit to one reward. |
| 25–35 s | A dense wave arrives. Pulse shots jump between nearby enemies. | Compare a larger swarm with a smaller upgraded one. |
| 35–45 s | A shielded drill machine winds up a charge. A glowing side vent opens before it attacks. | Move sideways to hit the vent and interrupt the charge. |

Start with three train armor points. An enemy group reaching the engine costs one point, then clears. A boss charge costs two. Win by destroying the drill before the tunnel. On failure show why the train stopped and offer a one-tap retry. Tune the time windows after testing.

### Build order

1. **Prove the controls.** Make one portrait level with automatic fire, recruitment, split formation, two enemy types, one boss, and instant restart. Use simple 3D models. Test on an Android phone with a thumb covering the lower screen.
2. **Prove replay value.** Try three missions with different rail placements. Offer a choice between a wider recruiting range and a stronger pulse. Save locally. Always offer the next battle immediately.
3. **Add a small workshop if the combat works.** Combine duplicate modules earned during runs. For example, two basic batteries unlock a second charging socket. Show the effect in the next mission. Keep the workshop optional.
4. **Reassess online features later.** A shared boss could give friends a reason to play together. A persistent world, chat, alliances and competitive rankings would require separate server, moderation and balancing work.

### First playtest

Give five new players the phone without explaining the rules. Watch whether they recruit, return to combat, and try a second run voluntarily. Ask what caused their biggest loss. If they park on the boundary for the whole level, stagger the rail openings and move the boss vent. If losses feel arbitrary, improve the enemy warning before adding upgrades.

The first milestone is a player who can explain why they lost and demonstrate a different tactic on the next run.
