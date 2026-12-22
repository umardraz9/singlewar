# Signal Run • Runtime rules

## Ownership and state

main.gd owns a single Node3D arena, camera, world-space sprites, Control HUD, campaign parser and local unlock file. art.gd builds shared geometry. battle_art.gd assigns texture regions and world sizes. Enemy ranks occupy separate world positions. Target selection, splash damage and contact checks use the underlying lane positions. The single main scene has no external scene dependencies. reset_run disposes old actors and clears effects, reseeds the wave generator and builds the first encounter.

menu.gd controls the Lobby, Campaign, Shop and Field guide. The battlefield is hidden while those screens are active. Deploy rebuilds the selected stage and enters Run. Only Run advances combat. Pause freezes the encounter. Resume continues it. Retry or Next Stage resets the arena. The victory overlay waits 0.77 seconds for the final effects. Returning to the lobby after a victory selects the highest available stage. The Ready state remains in the capture tools.

The menu rebuilds its hit regions on redraw. An open offer replaces background targets with only its own actions. A pointer must release on the target where it pressed. Emulated duplicate events are ignored. Locked stages can be inspected. Deploy independently checks the unlock limit.

## Credits and permanent upgrades

The first load without user://armory.cfg grants 300 credits plus 120 per previous clear. The file stores the balance and eight integer ranks in the range 0–3. New wins award 120 credits or 200 for stages divisible by ten. A replay awards 30. Victory checks the previous unlock before updating progress. Purchases cost 150, 300 and 550 in order per item. Failed saves roll back the purchase.

Four-item saves keep the existing ranks and use zero for the four new slots. Field medic absorbs one casualty per rank per attempt after armor. Power cell adds 0.5 seconds per rank to the boost. Target scope multiplies the alignment width by 1 + 0.10 times rank. Heavy cannon multiplies tank hits against enemies by 1 + 0.10 times rank. It does not alter barricade damage.

Stages 1–3 start with Mira and 4–5 add Kestrel. These stages deliver purchased reinforcements with the first recruitment pickup. From 6 onward the starting formation has 7 + 2 × Reinforcements soldiers. Sol joins from Stage 8. Starting armor equals Tank plating rank. Rapid fire grants 10% squad damage per rank. Air command reduces the base 13-second cooldown by one second per rank.

## First five missions

[opening.gd](opening.gd) schedules 11, 12, 12, 13 and 13 waves across Stages 1–5. These missions use individual health, an escort tank, upgrades, veterans and three-phase bosses. Regular troops can shield Mira and be replaced from either side after a last stand.

Gold crates follow a timer independent of crate destruction. The first is already on the bridge, the next arrives at 4.8 s and subsequent arrivals are spaced 7.4 s apart. Six shots grant a weapon tier or a tactical cache at Nova. Only the left lane supplies recruits. Walls upgrade armor and the tank. Blue pickups, the medic and all shop bonuses still use the normal squad cap.

Hero charge belongs to a living hero. The default action is Rally. Pierce requires Kestrel in Stages 4–5. Sol joins later and uses automatic recovery. Victory, meeting the stage quota and bringing home 12 units each grant one star. Save the highest total under missions and pay 30 per increase beyond one star.

Each clean boss dodge opens a 1.36 second window that bypasses shielding and doubles squad damage. The fifth objective counts distinct openings hit with squad fire. At 56% HP bosses speed up, with an additional acceleration at 24% for stage 5. The shared soundtrack changes speed and volume as boss phases progress.

## Missions 6–10

[Frontline](FRONTLINE-6-10.md) uses the opening combat systems and its own wave schedules, reward cadence, mission quotas and boss tuning. Select the encounter profile by boss type. Stage 11 resumes the original campaign combat model.

## Campaign data

campaign.json contains 50 ordered records. Stage N is array index N−1. Keep stage numbers contiguous. Each record includes zone, waves, pack, ranks, health, speed, types, boss and seed. The roster keys must match STATS in main.gd. Each stage has seed 1009 × N. A separate random stream places weather particles.

- Health factor = 1 + 0.013 × (N − 1). Speed factor = 1 + 0.004 × N.
The following scheduling rules apply to stages 11–50.

- A wave has six columns and five ranks on stages 11–34, and six ranks on stages 35–50. Each opening wave adds another rank. The old pack field is retained for compatibility.
- Waves = 4 + floor((N − 1) / 30) + ((N − 1) mod 3).
- Stages 11–50 add villain and specialist fields. [Operations](operations.gd) chooses art, modifiers, attack patterns and recruits. See [Fronts](STORY.md) for counters.

These formulas describe the checked-in data. Runtime reads the records directly so a designer can change a stage independently.

## Simulation

The per-frame delta is capped at 80 ms. Steering approaches the requested center at 10 units per second, clamped to ±2.3. Keyboard input moves the request at 7 units per second. Touch or drag on the road to steer. The bridge scales horizontally with the viewport. Steering, target comparisons and area damage use normalized horizontal distances. The commander, medic and scout occupy the rear row. Four escorts flank the tank. Other recruits fill rows ahead of it.

### Lane rules

[lanes.gd](lanes.gd) moves blue pickups at 3.16 units per second, spaced 3.16 apart. At z ≥ 2.24 they give one soldier if x ≤ −1.56. The right lane fires when x ≥ 1.56 and a crate is in range from −8 to 2.24. A shot lands about every 147 ms. In the standard campaign, stages 11–25 require six hits, then the cost rises by one per 25 stages. From stage 11, each opened crate grants six troops, one weapon tier, a tank upgrade and two armor points, capped at 32 troops, Nova, Mk III and six armor. Unfinished counters persist until the crate passes. New pickups stop spawning when the boss joins the battle.

From stage 11, while present, Sol restores one casualty with a 4.8-second cooldown and Kestrel adds 52% to every fifth volley. The commander grants the alignment multiplier.

For stages 11–50 the front row starts near z = −5.25. Later waves arrive near −9.25 every 4.3 seconds. At waves × 4.3 seconds the boss enters combat at −15. Earlier boss art previews the threat and cannot take damage. Target lock comes after 0.38 seconds plus 0.25 per row on the opening wave and 0.48 per row thereafter, or immediately at z ≥ −3. Ordinary HP scales by stage health × (0.92 + 0.0026 × stage) × (1 + 0.17 × min(previous waves, 4)). Boss HP scales by stage health × (6.25 + 0.016 × stage). Movement uses 1.89 × stage speed × unit speed for normal enemies and 3.15 × 0.58 × stage speed × unit speed for bosses. A breach at z ≥ 1.85 consumes troops. The last casualty ends the run.

| Unit | Base health | Speed | Troop cost | Behavior |
|---|---:|---:|---:|---|
| Crawler | 3 | 1 | 2 | Straight advance |
| Runner | 2 | 1.5 | 2 | Fast and small |
| Tank | 10 | 0.72 | 4 | Armored turret |
| Weaver | 4 | 1.1 | 2 | Sinusoidal movement |
| Splitter | 5 | 0.92 | 3 | Spawns two runners on destruction |
| Ram | 6 | 1 | 4 | Accelerates 75% past z = −5 |
| Rifleman | 2.4 | 0.95 | 1 | Ranged shot from the second rank |
| Guard | 5.1 | 0.82 | 3 | Shielded infantry |
| Hound | 2 | 1.24 | 2 | Fast flank runner |
| Atlas | 124 | 0.51 | 40 | Slam and twin strikes |
| Drill | 95 | 0.54 | 40 | Straight siege attack |
| Warden | 110 | 0.49 | 40 | Lateral siege attack |
| Titan | 135 | 0.46 | 40 | Largest moving boss |

## Targeting and resolution

At each weapon interval, select the maximum of enemy z minus 0.45 × horizontal separation. Count the first 14 soldiers at full strength and each extra soldier at 45%. Damage equals weighted troops × 0.155 × (1 + 0.019 × stage) × weapon damage factor × squad damage multiplier. Multiply by 1.55 if horizontal distance is below 1.18 times the Target scope multiplier. Damage is immediate. The commander and up to six rotating squad members fire at 11 ms offsets. Projected tracers use their individual muzzle positions. Shot presentation is independent of the damage calculation. A kill triggers pooled sparks, a fireball and smoke. Results appear after a short delay. Killing the boss wins immediately. Boss contact always wipes the squad.

On victory store max(previous unlock, stage + 1) alongside credits and upgrades in user://armory.cfg. The legacy user://progress file remains a migration fallback. Clamp loaded progress to 1–51 at runtime and retain higher legacy progress on disk. The value 51 means campaign complete. Missing progress starts at 1. A write failure leaves progress in memory only.

## Overdrive

Each non-boss kill from squad fire, tank or helicopter adds one segment while the bonus is inactive. Soldier loss resets unspent segments. Damage absorbed entirely by armor keeps them. The eighth kill clears the counter and starts a three-second timer extended by Power cell. While active, multiply squad volley damage by 1.18 and suspend charge gain. Support damage stays unchanged. Reset clears both fields.

## Weapon tuning

| Tier | Seconds per volley | Damage factor | Secondary targets |
|---|---:|---:|---|
| Rifle | 0.190 | 1.00 | Up to 4 nearby machines |
| Rotary | 0.120 | 1.14 | Up to 3 nearby machines |
| Arc | 0.168 | 1.95 | Up to 4 nearby machines |
| Nova | 0.143 | 2.37 | Up to 5 nearby machines |

Rifle and Rotary spread 78% of damage to secondary targets. Arc and Nova spread 52%. Nova reaches four units and other weapons reach 2.65. Side lanes limit secondary hits to two and firing at a crate leaves 71% of squad damage for the horde. The boss takes direct hits only. Each new run starts at Rifle.

## Convoy simulation

convoy.gd manages supporting vehicles, armor, enemy attack timers and destructible barricades. Reset clears warnings, missiles, helicopter state, armor and upgrades. The main run clock advances only in combat.

In stages 1–5 walls start at 8.4 seconds and repeat every 14.2 seconds, except stage 3 where the times are 4.5 and 9.1 seconds. From stage 6 barricades start at 5.8 seconds, then every 8.6 seconds during ordinary waves. They appear at z = −15 and move at four units per second. Barricades occupy the middle lane. The tank prioritizes the first barricade. Each has 7 HP. A hit within 1.15 horizontal units deals 4 damage. Other hits deal 1. Crossing z = 0.62 intact costs 2 points if aligned. Destroying one awards a rank up to III and 2 armor up to 6. Armor absorbs collision, projectile and breach damage before soldiers.

| Tank | Shot interval | Damage to machines before stage health factor |
|---|---:|---:|
| Mk I | 0.88 s | 2.50 |
| Mk II | 0.74 s | 3.45 |
| Mk III | 0.62 s | 4.40 |

With no barricade the turret targets the nearest machine. Multiple barrels illustrate one combined hit. Helicopter support begins ready. Each call lasts six seconds, with a base 13-second cooldown from launch. The first rocket volley is available after 0.42 seconds. Later volleys are spaced by 0.72 seconds. Each machine within 2.28 units of impact takes 4.2 times the stage health factor.

## Incoming attacks

Siege tanks, Weavers and second-rank riflemen can issue a warning after 0.65 seconds. Only one ordinary warning can be active. The marker locks onto the original lane. Damage lands after 1.32 − 0.002 × stage seconds. It costs one point before stage 65 and two afterward.

The first boss cast begins about 0.2 seconds after entry. Further casts start every 2.76 − 0.004 × stage seconds.

| Boss | Mechanic | Counter |
|---|---|---|
| Atlas | Targeted slam after 1.28 s, then two outside strikes after 1.44 s, four damage per hit | Leave the marked zone, then hold the middle |
| Drill | 3 damage after 1.18 s within 1.12 units of the locked lane | Shift to the opposite side |
| Warden | 2 damage after 1.34 s. The shield is active for 1.75 s of each 3.2 s cycle | Stay more than 1.6 units from its horizontal position or deal 26% damage |
| Titan | Simultaneous center and outside strikes after 1.42 s, 3 damage per hit | Take the clear outside lane |

## Attack timing and counters

Use the remaining warning time for every projectile and its lane. Atlas releases at 0.64 s, Drill at 0.54 s, Warden at 0.60 s and Titan at 0.55 s after the warning starts. Ordinary rounds launch at the start of their warning. The flight curve is visual. Resolve hits against the marked lane at the end of its timer. A defeated boss clears pending attacks.

During the final 0.42 seconds, mark a risk if the squad center is in a danger lane. Group impacts on the same step. No hits and a marked risk earn one perfect dodge. A single impact breaks the dodge streak even if armor absorbs the hit. Successful twin dodges advance the streak once. The separate diagnostic dodge count tracks individual projectiles.

A perfect dodge arms a single charge. The next squad volley consumes it for a 2x multiplier, including chain damage. Charges do not stack. The bonus combines with alignment and Overdrive. Tank and aircraft hits cannot spend the charge. Restart clears charges, streaks and perfect counts.

## Regression test

Run shopcheck to test migration, insufficient funds, purchase limits, persistence, bonuses, rewards and locked stages using a temporary save. Run the check command in [game.md](game.md). The driver simulates each stage for up to 3,300 steps at 30 Hz. It dodges imminent attacks, fires on crates, lines up with barricades, flanks shields and calls air support. Test mode skips writes. Ten additional runs check maximum equipment. Run Godot with -- preview opening to capture the opening encounters and scorecard. Expect an empty failure list, ten Mk III and tier 4 wins and exit code 0. The counter test covers an early exit, a hit on the second lane of a twin strike, a late exit, one doubled volley and reset. A separate support test checks duplicate calls, barricade collision, taking a hit, armor absorption, squad loss, Overdrive activation and restart. The test verifies a successful path for every stage. It cannot measure human difficulty, device input latency, sound, rendering performance or browser persistence.
