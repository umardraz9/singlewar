# Signal Run • Product requirements

## Purpose and audience

A short-session single-player squad shooter for phone, browser and desktop players. Players should understand that steering changes recruitment and damage during their first battle. A loss should lead directly to another attempt. The first product milestone is a playable campaign prototype.

## Scope and delivery

| Priority | Requirement | Acceptance condition |
|---|---|---|
| P0 | Field guide | Browse 28 entries covering tactics, equipment, heroes, nine ordinary enemy types and four bosses |
| P0 | Navigation | Responsive lobby, campaign, shop and guide with pointer, touch and keyboard controls |
| P0 | Shop | Eight persistent upgrades, three ranks each, earned credits and explicit confirmation |
| P0 | Story | Skippable prologue, two companion stories, final rescue and Radio Log replay |
| P0 | Campaign | 50 selectable stages, sequential unlocking, replay, final completion screen |
| P0 | Three lanes | Single recruits and blue bundles, center fire, gold weapon upgrades and separate tank rewards in stages 1–10. The remaining stages retain the original crates |
| P0 | Heroes | Three distinct runners, automatic medic recovery, scout precision shot and commander alignment bonus |
| P0 | Combat | Start with Mira and unlock Kestrel and Sol after stages 3 and 7, recruit to 32, auto-fire, accumulate attack bonuses, lose troops on breaches |
| P0 | Battle readability | Distinguish the commander at 7 and 32 troops, all four guns, the two pickup types and both barricade states |
| P0 | Overdrive | Show eight segments, award 18% extra squad damage for three seconds, reset charge on a casualty |
| P0 | Attack feedback | See the windup and release for each boss, the gold dodge cue and separate weapon recoil |
| P0 | Counterattack | Leaving danger during the final 0.42 seconds doubles one squad volley. A hit from either Titan missile cancels the reward |
| P0 | Variety | Four new paired specialist types and four new villains from Stage 11, eight bosses total, deterministic encounters |
| P0 | Controls | Drag on touch or mouse, keyboard steering, pause and retry |
| P0 | Persistence | Reopening a game after a win retains unlocked stages on the same device and storage origin |
| P0 | Delivery | Windows executable, static web export and Android test APK |
| P0 | Vehicles | Upgrade tank twice by destroying barricades. Call limited-duration helicopter support with a cooldown |
| P0 | Counterplay | Read attack warnings, avoid projectiles, flank Warden and dodge Titan’s paired strikes |
| P0 | Environments | Five distinct environments cycle every five stages |
| P1 | Mobile quality | Confirm touch, rotation, safe areas, battery use and performance on devices |
| P1 | Feedback | Stronger breach warnings, enemy animation variety and audio mix testing |
| P2 | Expansion | Additional weapon branches and depot |

The current prototype includes four weapon tiers, six-frame running cycles, projectile tracers, animated explosions with pooled sparks and 19 sound effects with a mute toggle. It has no multiplayer, payments, advertising, analytics, accounts, online saves or native iOS build. Native iOS packaging requires a separate macOS and Xcode workflow. Browser play on iOS still needs validation.

## Opening playtest

Test the first ten missions without gear purchases. Compare constant left, center and right steering against deliberate lane changes. A single held lane should lose on each stage and a responsive path should clear all ten. Verify an early dodge, a perfect dodge, all three active powers, empty and partial crate counters, repeated stars and the transition back to standard combat at stage 11.

## Manual acceptance plan

1. On a clean profile verify that only stage 1 can be launched. Collect the first blue bundle and verify four troops before a breach. Compare recruiting with taking Rotary. Confirm a faster volley, then check Arc and Nova hits. Test mute and relaunch.
2. Pause during a wave. Verify actors freeze, resume, then deliberately allow a boss through. Retry and verify the stage lineup and Rifle.
3. Win, close and reopen. Confirm the next stage is available. Replay a lower stage and ensure progress never regresses. Check all five chapter routes and the final Campaign Clear action.
4. Test phone portrait and landscape, desktop resize, touch and mouse drags, keyboard focus, and browser storage after reload. Check that the HUD stays usable at screen edges.
5. Break two barricades and verify Mk III, then collide with one to check armor. Call AIR twice and check that the cooldown blocks a second immediate launch. Pause during a warning. Check Warden on stage 3, Titan on stage 4 and the final Atlas charge on stage 5.
6. Measure stage 50 on representative hardware. Target at least 30 FPS on the baseline phone and 60 FPS on capable desktop hardware. Record hardware and frame-time spikes. These are goals pending measurement.

7. Preview locked nodes and confirm they cannot launch. Inspect an item, cancel and confirm the balance is unchanged. Buy on a test profile, relaunch and verify the bonus. Test low funds and full ranks. Check 120 credits for a new win, 200 for a new chapter finale and 30 for replay.

## Battle graphics checks

Run Godot with `-- preview` in a graphical session to capture the five stages, weapon progression, six encounters covering all four bosses and a 32-soldier formation. Inspect the gate labels, rotor clearance, muzzle positions and warning strips on both narrow and wide canvases. Preview writes PNG files to build and skips progression. Check the live web build for missing sprites or transparency artifacts after any change to atlas import settings. Physical-device testing remains open.

## Prototype verification

The 30 Hz campaign driver exercises every stage and ten upgrade-focused runs. Additional checks cover the first blue pickup, partial and complete crate counters, medic recovery, armor, damage, dodge timing, reset, saving and shop purchases. See [runtime checks](logic.md) for coverage. Human difficulty testing and performance on actual phones remain open.

For early playtests, observe five new players. Record whether they understand gate selection, can describe a loss and voluntarily replay. Use those observations before adding a base-management loop.
