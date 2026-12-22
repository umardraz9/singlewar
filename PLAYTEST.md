# Signal Run • Campaign review

## What to work on next

Start with missions 6–10. The instant switch from individual health, tactical choices and three-phase bosses to a pooled troop count and rapid crate upgrades makes Sol's arrival less meaningful. Give the player one reason to care about losing a soldier before introducing more specialist types.

## What I measured

The [campaign run](build/story-qa/tour.csv) used the Godot combat simulation at 30 ticks per second, no shop upgrades, and automated steering. Stages 1–5 use the opening pilot. After Stage 5 the pilot prioritizes crates and air support and reacts to telegraphs late. It did not need the new Guard, Pulse or hero controls to clear the later missions. These are simulation times, excluding menus, story, and time spent choosing upgrades. They do not estimate human win rates.

| Missions | Wins | Mean boss duration | Fallen soldiers |
|---|---:|---:|---:|
| 1–5 | 5 | 26.5 s | 33 |
| 6–10 | 5 | 8.2 s | 0 |
| 11–20 | 10 | 10.6 s | 0 |
| 21–30 | 10 | 11.8 s | 0 |
| 31–40 | 10 | 11.6 s | 0 |
| 41–50 | 10 | 15.2 s | 0 |

The [second run](build/story-qa/casual.csv) used a different strategy after Stage 5. It sampled controls every 300 ms, started left, launched air support, sought crates and ignored dodge cues during one of every four three-second windows. Across all 45 wins it took 83 marked hits, lost 16 troops and recorded 14 automatic revives. A hit can consume armor without killing a soldier. This comparison changes several behaviors, so it cannot isolate the effect of response time.

## Proposed five-mission experiment

1. **6 • Keep the rhythm.** Let crates grant a weapon, troops or armor individually. Keep a first weapon upgrade early but move Nova from under five seconds toward the second half of the waves. Preserve the compact controls and existing dodge timing.
2. **7 • Make Kestrel matter.** Give the scout a marked sniper line to pierce. Use a brief effect on her rifle when the fifth volley is ready.
3. **8 • Give Sol a rescue.** Open with a stranded patrol. Let Sol return a fallen soldier under fire. Show a green trail from him to the returning ally. Keep this tutorial independent of deliberately taking damage.
4. **9 • Make a real lane decision.** Offer recruits on the left and armor on the right just before a telegraphed rush. A depleted squad and an intact one should have different reasons to move.
5. **10 • Earn the chapter ending.** Give Titan a breakable launcher and an exposed core. Aim for 18–25 seconds of meaningful boss play. Finish with a radio clue that leads to Bastion.

## Story and later chapters

Mira and Noah's three knocks are easy to recognize and the final reunion pays them off. Kestrel and Sol have specific reasons to join. After Sol's scene on clearing 7 the next story scene arrives on clearing 50. Short transmissions after 10, 20, 30 and 40 could reveal a convoy location, a jammed message, a field hospital and the final route. Use the existing Radio Log and keep narration outside the fight.

Bastion, Vesper, Glacier and Cinder look distinct, but their attacks often ask the same question about where to stand. Try an exposed flank on Bastion, a choice between destroying a relay and saving air support on Vesper, ice that Torch can melt on Glacier, and a runner interception during Cinder's final attack. Test these one at a time. The current Level 50 fight lasted 18.9 seconds and produced eight casts, so extra health alone is unlikely to improve it.

## Interface checks

Godot rendered portrait and landscape layouts. Injected mouse and touch events exercised Guard, Pulse, the Support tray, Rally, Barrage, Air, and Pause at 5, 6, 8, 11, 21, 31 and 50. Rescue and Pierce were also exercised from 8. The button test filled meters to isolate input and activation from balance. The later missions retain their original combat model. The lower left bar shows remaining squad strength relative to the largest squad in this run.
