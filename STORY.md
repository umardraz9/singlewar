# Signal Run • Three knocks

Mira and her brother Noah used to knock three times to find each other in the dark. Now she hears that rhythm over a dead radio channel. A convoy is trapped beyond the last bridge. To reach it, she must get past Atlas and restore the route one crossing at a time.

## Story and squad

| When | Radio Log | On the road |
|---|---|---|
| First launch | Three knocks | Mira starts alone beside the escort tank. Steer left for the first three volunteers. |
| Clear 3 | The last lookout | Kestrel heard Noah call the roll of those left behind, including her own name. From 4 onward she adds 52% damage every fifth volley while present. |
| Clear 6 | A second signal | Kestrel hears a second radio and identifies the sniper line. |
| Clear 7 | One more seat | Sol remembers Noah giving up his seat for an injured passenger. Sol joins in 8 with Rescue and automatic triage. |
| Clear 8 | The return trip | A scarf in a patrol truck leads Sol toward the harbor. |
| Clear 9 | The transfer | Mira needs the route map from Titan’s convoy. |
| Clear 10 | Copper Falls | Three dots on a fuel receipt point to a way around Bastion. |
| Clear 50 | The crossing | Defeat Cinder and finish the rescue. The campaign returns to the map. |

Select **Radio Log** in the lobby to replay unlocked scenes. The four new transmissions play after the matching victories. Players beyond them can replay them directly. Skip dismisses the pending sequence. The journal stays available. The four original 12-second scenes and four shorter transmissions use illustrated camera moves, animated radio bars, captions and an original score. No spoken dialogue is required.

The campaign has five chapters of ten missions. A replay uses the heroes available at that point in the story. Regular soldiers can join from the first mission. Stages 1–10 use the Frontline combat rules. Starting in Stage 6, the convoy has seven people before shop upgrades, with regulars filling open positions. Specialists count toward the same 32-person limit. They can fall in battle, and their powers apply while at least one matching soldier remains.

## Field guide • Fronts

| Debut | Boss | Enemy specialist | Allied specialist | Counterplay |
|---|---|---|---|---|
| 11 | Bastion | Bulwark | Breacher | A frontal plate stops 57% of aligned fire. Dodge Quake and flank, or let the Breacher bypass the plate for 28% bonus damage. |
| 21 | Vesper | Jammer | Hacker | Static Field alternates safe sides. Hacker cuts the air support lockout from 3.8 seconds to one second. Normal cooldowns still apply. |
| 31 | Glacier | Frost gunner | Torch | Ice strikes slow fire. Torch reduces the freeze from 2.8 to 0.65 seconds and deals 32% bonus damage to ice units. Move across the bridge before the strike lands. |
| 41 | Cinder | Bomber | Aegis | Inferno alternates center and outer safe lanes. Aegis absorbs up to three blast damage every five seconds. Below 45% health Cinder sends runners. |

The first regular recruit and every fourth after that is a specialist. The newest specialty comes first, then the rotation moves backward through earlier ones. Each enemy wave includes the local specialist. Alternating waves and chapter finales add a second. Earlier bosses can return in later chapters. The safe lane is named in the existing warning strip. Every third cast above 45% health targets the current position instead. Chapter finales add health and damage.

## Asset sheet

The 1254 × 1254 transparent texture uses tight, unequal bounds. Use the rectangles from relay.json in the asset pack or REGIONS in operations.gd. Coordinates start at the upper left. Anchor sprites at the bottom center. Unit motion uses in-engine movement and recoil. Bosses have separate ready and attack illustrations.

| Sheet row | Left | Second | Third | Right |
|---|---|---|---|---|
| 1 | 0 Bastion ready | 1 Bastion attack | 2 Vesper ready | 3 Vesper attack |
| 2 | 4 Glacier ready | 5 Glacier attack | 6 Cinder ready | 7 Cinder attack |
| 3 | 8 Bulwark | 9 Jammer | 10 Frost gunner | 11 Bomber |
| 4 | 12 Breacher | 13 Hacker | 14 Torch | 15 Aegis |

The Godot asset pack includes 16 AtlasTexture resources, the transparent sheet, JSON and a visual index. Extract the battle folder into the target project so the texture resolves at res://battle/relay.png. For the story, ui/story.png contains Mira, Kestrel, Sol and the ending in reading order. The four music cues are audio/story0.wav through audio/story3.wav.

## Maintenance

Edit the encounter assignments in campaign.json. The boss key selects baseline stats and effects, villain selects a portrait and pattern, and specialist selects the local troops. Keep the first ten records free of the two new keys. Rebuild the standalone atlas pack with `python build/story-qa/package.py` from the project root after updating any rectangles.

Story flags use four bits in the story section of the existing profile. Unlock 51 means the campaign is complete. A higher legacy unlock is preserved on disk. Replaying a cleared mission cannot lower the saved high-water mark.
