# Signal Run • Frontline Warfare, missions 6–10

[Watch the 15-second gameplay montage](build/Frontline-6-10.mp4) · [Campaign and controls](game.md) · [Radio Log](STORY.md)

## What to try

Choose Chapter 1 in Campaign. Start at **06 Broken Front** after clearing 05. Each victory opens the next mission. Complete the optional goal and finish with eleven allies alongside Mira for all three stars. Each new star beyond the first pays 30 extra credits once.

| Mission | Waves | Optional goal | Boss and final attack |
|---|---:|---|---|
| 06 Broken Front | 8 | Dodge 8 attacks. Wait for the target to lock before moving. | Warden · Mirror Sweep |
| 07 Silent Hunter | 9 | Defeat 2 snipers. Use Kestrel’s Pierce from the right. | Drill · Burrow Strike |
| 08 No One Left Behind | 9 | Collect 3 green SOS patrols on the left during the waves. | Drill · Twin Fault |
| 09 Last Defense | 10 | Stop 3 charging flankers before they swing. | Warden · Prism Wall |
| 10 Titan’s Fortress | 10 | Break both launchers. Tap them in turn or use Q and R. | Titan · Last Salvo |

## Decisions on the bridge

- Start with seven people including heroes, plus two soldiers per Reinforcements rank. Troops take damage individually and surviving veterans keep their rank during the mission. When Mira stands alone she has three seconds of protection to reach a rescue group.
- Blue pickups add one to three soldiers. At five or fewer people, regular blue pickups give three. Staying left longer than 5.5 seconds pauses new arrivals. Move out to resume them. Emergency groups can still arrive on the right.
- Gold crates take 6, 8, 10 or 12 hits according to the weapon tier. Expect a refit on the third crate. After Nova, look for tactical supplies. Two mid-battle upgrade choices let you adapt to losses.
- Open Support and tap the hero power, or press F. Use Rally in the center, Pierce on the right and Sol’s Rescue on the left from 08. Rescue restores one fallen ally and has a ten-second cooldown. Sol can also help during a lull. SOS patrols are separate and can add up to two people, prioritizing fallen heroes.
- Boss phases turn at 70% and 35% health. Break a weapon to interrupt its pending attack. Dodge, then fire into the open core. After 14 seconds of boss combat, active dodges become more effective against armor and can trigger return fire.

## Repeatable checks

Godot simulations ran at 30 ticks per second without shop upgrades. The [focused run](build/chapter-qa/focus.csv) targeted launchers and steered toward SOS patrols. The [slower run](build/chapter-qa/casual.csv) sampled steering every 300 ms and periodically ignored warning cues. Durations exclude menus and upgrade selection.

| Mission | Focused run | Boss time | Fallen during run | Slower run boss time |
|---|---:|---:|---:|---:|
| 06 | 61.3 s | 19.6 s | 8 | 31.7 s |
| 07 | 66.9 s | 19.1 s | 8 | 33.4 s |
| 08 | 65.3 s | 18.7 s | 7 | 29.3 s |
| 09 | 70.0 s | 19.7 s | 11 | 35.2 s |
| 10 | 69.7 s | 19.6 s | 6 | 41.7 s |

Both strategies cleared all five. Holding [left](build/chapter-qa/left.csv), [center](build/chapter-qa/idle.csv) or [right](build/chapter-qa/right.csv) failed every mission. The [regular pilot](build/chapter-qa/first.csv) missed the optional goals on 08 and 10. These results describe scripted strategies. A useful human playtest is whether a new player discovers SOS pickups and weapon targeting without explanation.

The [controls and save test](build/chapter-qa/buttons.gd) used an isolated profile, simulated touch at 405 × 720 and mouse at 1100 × 720. It filled meters to test activation and checked the unlocked mission, credits, stars and Radio Log after reloading each victory. Run the project with `--headless -- check` for the [50-stage regression](build/chapter-qa/check.log) and `--headless -- shopcheck` for the [shop and save checks](build/chapter-qa/shop.log).

Only records 6–10 changed in campaign.json. The four 8.4-second radio scenes reuse existing illustrations and music. The original four scene IDs remain stable. A returning player can replay available transmissions without a backlog on startup.
