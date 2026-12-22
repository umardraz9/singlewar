# Signal Run: Survival Plan (Levels 1–5)

## Frontline Warfare

In missions 1–5 the squad screens the commander. Infantry, sniper, melee and boss hits land on the soldiers while any remain. An attack that drops the last soldier cannot hit the commander a second time. A red −1 appears at each casualty. FALLEN briefly shows recent losses. The end screen counts deaths, including troops subsequently rescued.

ARMY counts living companions only. The bar totals their remaining fractions of health against the largest army assembled this run. Each full-health soldier counts as one. The gold chevron counts decorated troops. SOLO shows the commander's own health. The survival star requires 11 companions plus the commander.

When the last companion falls, steer left or right for the blue +3. Both signs offer the same rescue. Fresh pickups come every 4.4 seconds while alone. The first collapse grants 3.2 seconds of cover, shared by returning troops. Cover can trigger again after 12 seconds. Ordinary blue pickups also recruit when solo. The battle ends in defeat only if the commander falls.

Frontline raiders sprint down the flanks, turn toward the squad and commit to one position for their swing. Move out, block or use piercing fire to break their armor. A short arc under the attacker turns red as the blow approaches.

## Horde Warfare and Dynamic Boss Battles

Waves 3, 7 and the final wave send massed ranks down the road. The first pushes use 32 or 40 slots. The last push uses 40 slots on missions 1–3 and 54 on missions 4–5. Vehicles can unload part of the formation later. The burst system still picks at most two shooters. Move into the center to spread fire, or save a barrage for the densest ranks.

A red sight marks a fixed firing position. Move the squad, use Guard or interrupt the shooter before release. The marked burst targets a soldier whenever one remains.

Atlas sends shockwaves across the road in mission 1. Drill dives below the road and reappears at the marked lane in mission 2. Flank Warden's strengthened shield during phase two of mission 3. Titan sends tanks down both sides in mission 4. In mission 5, dodge Atlas's forward charge in the last phase.

The boss health bar has phase marks at 65% and 30%. The opening attack uses the mounted weapons. In phase two the boss advances, renews its armor and can chain attacks. In the last stand it moves closer and uses its own close-range patterns even after both weapons are destroyed. Disarming each mount removes its queued attacks, takes up to 46 points off active armor and increases damage against exposed hull. Already launched shots remain live.

## Veteran and boss playtest

Every third consecutive lane dodge grants 2.4 seconds of 35% faster fire. A lane hit resets the streak. During staggered infantry bursts the second shooter can correct aim once, 0.43 seconds after the first warning. Move again after the correction, interrupt the shooter or use Guard.

These controls replace the older battle layout in missions 1–5 only. Tap or drag on the road to steer. Use the blue shield for Guard (G) and the green cross for Emergency Pulse (E). The gold star slows combat and opens the hero (F), tank (B) and helicopter (H) actions. Pause to check mission details or toggle sound (M).

Each volley awards one experience point to up to two living riflemen or gunners in rotation. At 12 points a soldier becomes a Veteran (+12% personal firepower). At 40 points the soldier becomes Elite (+25% total). Each promotion adds 35 armor. The gold chevron count includes both ranks. Results show them separately. Casualties lose their experience and every mission starts fresh.

Steer toward a shoulder weapon or tap it to focus fire for four seconds. On a keyboard use Q for left and R for right. The mint ring shows remaining focus. While the core is exposed, fire switches to the core and the focus timer pauses. Break a weapon before release to interrupt its attack. Dodge any rounds already launched. Break both weapons to weaken its remaining close-range attacks.

The warning shows one open lane based on all current lane strikes. CLEAR means the squad is outside their impact areas. Keep watching for squad gunfire and follow-up strikes. During a sniper warning, wait for the aim to lock before moving.

| Mission | Watch for |
| --- | --- |
| 1 | Successive missile locks |
| 2 | A fault line followed by an aftershock in the same lane |
| 3 | Prism beams with a safe side |
| 4 | Mortars covering the outer lanes before a center strike |
| 5 | Chain gun bursts and siege rockets |

## Tactical Warfare playtest

Only the first five missions use these rules. Tap or click a card, or press **1**, **2** or **3**. There is no time limit. Movement, projectiles and combat timers pause while the cards are open. Pick one upgrade after Wave 4 and another with three waves left. Both last until the mission ends or restarts. The choices cost no credits and do not change the saved profile.

| Key | First choice | Second choice |
| --- | --- | --- |
| 1 | **Iron Battalion** adds 25% of base armor to soldiers and the tank, including reinforcements. | **Field Hospital** brings back up to two fallen allies now and on each Emergency Pulse, subject to the squad cap. |
| 2 | **Overdrive** increases squad firing rate by 30%. | **Core Hunter** adds 60% squad damage while the boss core is exposed. |
| 3 | **Air Dominion** extends helicopter support from six to nine seconds and shortens its cooldown by three seconds. | **Siege Battery** fills the barrage gauge and doubles subsequent charge gains. |

### Choosing a lane

- **Left** builds the squad. Green crosses heal up to four wounded allies. Blue shields replenish armor, reduce the remaining Guard cooldown and add Pulse charge. At 32 troops, remaining recruit blocks convert into supplies. Boss fights continue to offer support pickups.
- **Center** grants Focus after 0.72 seconds near the middle of the road. Focus adds 40% squad damage until you move away. The bar on the center button shows the charge.
- **Right** upgrades the gun. After Nova, each completed crate advances a repeating sequence of seven seconds of armor-piercing fire, four rocket volleys and a free helicopter call. Armor-piercing rounds deal 45% more squad damage and bypass infantry cover. Gold crates still repair the tank.

### Specialist cues

| Cue | Response |
| --- | --- |
| FLANK | Move around the shield bearer or fire armor-piercing rounds through its cover. |
| TRACKING | The sniper follows your movement. Dodge after lock, use Guard, or eliminate the sniper before release. |
| GUNNER | Stay off the marked strip until the follow-up fire ends. Killing the gunner ends suppression. |
| MEDIC | Line up with the medic before it can bring back one defeated infantry unit. |
| DRONE | In Levels 3–5, move to center to intercept, time Guard for impact or use Emergency Pulse during the dive. |

### Automated comparison with base equipment

Both routes selected Overdrive and Core Hunter. The dodge route moved only to evade lane warnings and used no manual powers. The tactical route steered for rewards and used abilities. Counts include soldiers who were later revived. This is one fixed-seed comparison per stage, not a player win-rate estimate.

| Level | Dodge route | Tactical route | Knockdowns, dodge / tactical |
| --- | ---: | ---: | ---: |
| 1 | 83.2s | 74.0s | 4 / 1 |
| 2 | 85.3s | 79.4s | 5 / 2 |
| 3 | 90.9s | 86.3s | 8 / 3 |
| 4 | 102.2s | 94.7s | 10 / 5 |
| 5 | 117.7s | 107.9s | 7 / 1 |

All five tactical clears earned three stars. The dodge route still cleared every mission, with two stars on Level 3. A third route emphasized supply collection. Its runs exercised all three late gold rewards. The test logs and Godot captures are in `build/tactics-qa`.

## Current combat update for Levels 1–5

**Guard** is the blue shield beside the Commander bar. Tap it or press **G** just before a hit. For the first 0.42 seconds the squad and tank block all damage. The first block during this window doubles the next squad volley and gives 18 Pulse charge. Guard reduces damage by 84% for the rest of its 1.8 seconds. It becomes available again 10 seconds after activation. Blocking a marked strike still counts as taking that strike for dodge objectives.

**Emergency Pulse** is the green cross. Tap it or press **E** at 100% charge. It starts at 30%. Dodges, perfect blocks, damage and fallen allies add charge. Pulse clears incoming small-arms bursts, stops new bursts for 2.5 seconds and restores up to 220 Commander HP, 265 HP per surviving teammate and 55 armor per person. An operational tank also receives up to 230 HP and 75 armor. Keep evading lane attacks, rockets and boss strikes. Use Medic Rescue to revive allies and gold repairs to restart a disabled tank.

**Enemy bursts** use orange targeting rings and visible tracer rounds. The shooter picks an exposed soldier and locks the spot. Moving out of the ring can evade individual rounds, including the tail of a burst. Defeating the shooter during the windup cancels the burst. Once released, bullets continue to the original spot. Guards fire four rounds and riflemen fire three. Two enemies can fire together from Level 2. Wounded frontline troops attract more fire.

**Boss attacks** in Levels 2–5 can include a second aimed strike in later phases. It has its own 1.44-second warning. A phase change, regroup or exposed core cancels a pending follow-up. The boss health bar identifies the enemy shield as Boss Armor.

**Playtest** Level 1 with and without Guard. In Level 4, try holding a lane through an orange burst and tapping Guard just before impact. Use Pulse when several soldiers are wounded, then switch lanes for the next major attack. In Level 5 watch for the second warning after the first dodge.

The sections below describe earlier iterations. Earlier timing tables are historical measurements.

## Goal and scope

The player should have reasons to protect the squad, move between lanes and use abilities rather than leave the Commander in the center. This first pass applies to Levels 1–5 only. Keep the existing art, steering and touch controls, lane rewards, lobby, shop, save format and the combat logic of Levels 6–100. Stop after this pass for player feedback before extending the system.

## 1. Individual health, armor and downed units

| Friendly role | Starting HP | Starting armor | Main job |
| --- | ---: | ---: | --- |
| Commander | 1,000 | 200 | War Cry, general fire; defeat if downed |
| Field Medic | 750 | 100 | Stabilize injured units and use Emergency Rescue |
| Sharpshooter | 650 | 100 | Precision volleys and Pierce |
| Heavy Gunner | 1,400 | 350 | Durable forward fighter with boosted fire contribution |
| Rifleman | 570 | 85 | Frontline coverage; recruited one at a time |
| Allied Tank | 2,500 | 500 | Support fire, barricades and Barrage |

The armor absorbs part of individual damage. Front ranks take most contact and suppression damage, while marks and siege pressure can wound the Commander directly. Units go down individually. Survivors with low health contribute less damage and have a subdued run cycle. If the Commander is the last remaining fighter, the run continues until the Commander is down. A losing screen now identifies the threat that landed the final hit. Shop armor upgrades add tank armor but are not required to win.

A disabled tank stops its fire. Controlled smoke/dust and the tank status strip indicate damage. Gold upgrades and barricade salvage repair tank health and armor; a gold pickup can restore disabled support. A lost Medic prevents both its recovery beat and Rescue; loss of the Sharpshooter ends precision and Pierce.

## 2. Enemy behavior and firing

Enemy attacks telegraph the threatened lane and count down, then send stylized projectiles through the scene. The hit resolves at arrival, so leaving the threatened lane avoids damage. A late clean dodge earns the existing counter; choosing to leave early is safer. Several marked lanes may overlap, but every cast pattern leaves a reachable escape. Staying in one lane attracts faster pressure and makes consecutive hits more severe.

- Rifle soldiers fire warning bursts. Marks prioritize the Commander, and suppression can cover two lanes in later missions.
- Guards shelter nearby rear units from frontal fire. Move to the flank or use Pierce. Some guards act as enemy Medics and restore injured allies instead.
- Siege vehicles and selected rocket units punish grouped troops and damage the allied tank. Hovering enemies telegraph aerial strikes.
- Rushers can detonate at close range. Clearing the forward line does not stop an enemy emplacement from challenging a parked lane.

This iteration reuses available enemy models and effect art. Arrival is checked against the actual lane position/radius, not against a per-projectile 3D hitbox or cover mesh. Original trajectories support combat readability, not real-world simulation.

## 3. Three lanes, recovery and powers

| Lane | Advantages | Tradeoff |
| --- | --- | --- |
| Blue / left | Recruit, conditional field medkits and Medic charge | Blue cannot passively heal through sustained pressure |
| Fight / center | Best spreading fire, War Cry charge and faster tank charge | Incoming hits accumulate if you hold center |
| Gold / right | Fire on crates for upgrades, Pierce charge and tank repairs | Shooting crates takes fire away from enemy ranks |

All three heroes have separate meters. Lane activity and dodges charge them at different rates. Tap the visible hero button or use F to activate the hero associated with the current lane. If its specialist is down, the available fallback is shown.

- War Cry accelerates shooting for five seconds and grants temporary protection.
- Pierce cuts through the threatened lane and can exploit an exposed boss core.
- Emergency Rescue restores injured allies and can revive up to three downed troops while the Medic is alive.
- The tank charges its own Barrage. Tap the tank status strip or press B once ready. Repair a disabled tank before using it.
- Air Support (existing button or H) targets the lane selected when launched, rather than automatically chasing every enemy. It has its existing independent cooldown.

## 4. Five-mission pacing

Approach and recruit first, fight a marked contact, then take a recovery beat. Pressure rises through role-based attacks and mixed ranks. A second regroup beat gives injured players room to repair or use a power. The last push leads into the boss. Windows around 18–24 and 38–42 seconds relax pressure for players who move; camping still attracts danger.

| Level | Mission | Main focus | Target length for active play |
| --- | --- | --- | ---: |
| 1 | Sunscar Outpost | Learn to recruit, protect the Commander and read attack cues | ~60 s |
| 2 | Frost Hunt | Flank captains, manage crossfire and use Medic recovery | ~70 s |
| 3 | Sunbreak Pass | Break shield cover and barricades; keep tank support online | ~75 s |
| 4 | Harbor Siege | Read sniper marks, rockets and enemy tank salvos | ~85 s |
| 5 | Molten Crown | Combined pressure and five-phase Atlas encounter | ~90 s |

Atlas alternates a sweep and targeted fist in phase one. At 75% it switches to twin strikes; at 50% it calls reinforcements; at 30% the core is exposed; at 15% it switches to its faster final charge. Dodging opens a timed opportunity to hit the core. Existing slow conclusion effects and staged explosions remain; there is no new full cutscene.

## 5. Feedback and implementation checks

Attack names, road highlights, visible projectile travel, health bars and damage markers distinguish taking a hit from making a successful dodge. The Commander status strip, low-health heartbeat and screen-edge cue communicate danger. Tank status distinguishes charge, damage and offline conditions. Existing music shifts into the boss mix. Sound effects respect mute.

Test with base gear. Hold each of the three lanes without pressing an ability, then steer between lanes and use powers. Check that danger arrives before defeat so a first-time player has time to understand the warning. Test a player who starts steering only after 15 seconds to confirm a real comeback is possible. Check Commander defeat with allies alive, specialist loss/revival, tank disable/repair, marked shots before and after arrival and all five Atlas phases. Verify later stages do not use the new system.

The five-scenario Godot test driver is in build/survival-strategies.gd. The existing Godot command-line check also covers all 100 stages and dedicated survival smoke cases. Headless tests establish consistency and balance bounds; they do not replace human playtesting. Phone-sized captures are from Windows Godot, not an Android or browser build. Do not publish, rebuild exports or extend the survival rules to Levels 6–100 until the opening missions are reviewed.

## Recorded balance results

These are deterministic Godot simulations with zero shop upgrades, not human completion times. “Danger” is the first time the Commander is at or below 56% HP, the squad is down to four, or the tank is disabled. Each of the three parked lanes was tested separately.

| Level | Parked danger | Parked defeat | Active clear | Clear when steering began at 15 s |
| --- | ---: | ---: | ---: | ---: |
| 1 | 12.3 s | 18.8 s | 59.9 s | 59.4 s |
| 2 | 11.6 s | 17.8 s | 66.2 s | 66.2 s |
| 3 | 11.6 s | 17.5 s | 70.5 s | 70.7 s |
| 4 | 14.1 s | 19.6 s | 79.3 s | 80.7 s |
| 5 | 13.8 s | 16.4 s | 83.6 s | 82.1 s |

All 15 parked attempts failed. All five active attempts and all five delayed-steering attempts cleared. The delayed Level 3 clear recovered after the Commander reached 3% health. A Windows Godot capture at 405 × 720 showed the Level 1 suppression lane, countdown and 53% Commander health together at 15 seconds. A second capture showed the Level 5 phase-three warning and exposed Atlas core. Final pacing still needs human feedback.

## Playtest refinements: blue pickup and boss encounters

In Levels 1–5 only, blue recruit blocks now sit 0.24 lane units nearer the middle line and the pickup accepts the same small amount of shallower left steering. The squad's selected position still collects them, not an individual model. Center and right do not collect blue. Gold and dodge lanes and all later stages are unchanged.

The opening-wave boss silhouette was a decorative preview, separate from the real boss. The first five levels no longer show it in battle. At the real transition, an onscreen warning announces the boss signal, the remaining rank withdraws, and the road is safe for about 1.5–1.8 seconds before the real model and health bar appear. Once the boss is in view its first attack has its own readable warning.

Bosses now vary single-lane strikes and announced safe-lane patterns, pause between casts, and expose a timed weak point after a clean dodge. Stages 2–5 change which lane is safe so the same response does not work indefinitely. Per-cast anticipation, release motion, recoil and settle are on the boss model rather than the camera. Atlas finishes its third phase with alternating final charges. The base boss HP values were not increased.

| Stage | Old active boss encounter | Retuned active boss encounter |
| --- | ---: | ---: |
| 1 | 8.7 s | 10.7 s |
| 2 | 8.5 s | 9.1 s |
| 3 | 9.3 s | 12.0 s |
| 4 | 9.1 s | 12.2 s |
| 5 (Atlas) | 10.4 s | 16.8 s |

For these measurements the boss encounter begins at the real reveal, excluding the preparation interval. In the new base-gear runs, every generated attack had at least one safe lane and no warning was shorter than 1.38 seconds. The Atlas fight used seven casts rather than four. The opening, real reveal, final charge and exposed core were inspected in actual 405 × 720 Godot frames. These are automated and rendered checks; no production builds were rebuilt.
