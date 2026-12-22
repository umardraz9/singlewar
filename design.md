# Signal Run • Game and visual design

## Player decisions

The first ten missions separate recruitment, weapons and tank repairs. They introduce one decision at a time, including when to spend a charged hero power on a rescue, rapid fire or a piercing shot. Stage-specific formations and objectives use [opening.gd](opening.gd).

The player defends the entire road. Choose the blue lane for a predictable stream of troops, the center to concentrate fire or the gold lane to build up the squad and weapons. Shooting a crate reduces the damage available against the horde. Every breach consumes armor and then troops.

## Camera and composition

The chase camera begins at (0, 6.36, 11.32), tilted down 21.45 degrees. Vertical field of view varies from 46 to 62 degrees. Scale the bridge horizontally to fit the viewport while keeping the same underlying lane coordinates. Four riflemen flank the tank and the three heroes stay in the back row. Extra recruits take the front ranks.

The 405 by 720 logical canvas expands on wide displays. On desktop the road stays centered and canyon walls occupy the wings. On narrow phones check the outer gate labels and display cutouts. The reference images are available in [battle](concepts/battle.png) and [base](concepts/base.png). The [portrait render](build/phone/field1.png) shows the current in-engine appearance.

## Visual language

Painted characters face the chase camera on the moving 3D bridge. Use teal armor and orange scarves for the squad. The commander wears a red scarf and gold helmet wings. Keep him in the middle of the last occupied row. Offset enemy ranks at long range so their outlines remain distinct. Anchor shadows under the sprites. Keep the five existing landscape paintings.

The [approved concept](build/approved-lanes.png) and [in-game capture](build/crossing.png) share the same lane order. Blue blocks show the size of the group. Stage 8 also has green SOS pickups. Gold crates show the upcoming weapon or power in stages 1–10 and +6 after that. Both show a segmented hit counter. Flat dashed stripes allow crossing at any point. The hazard-striped salvage wall has two damage states.

The top strip switches from wave progress to boss health. Place the squad count, weapon, Overdrive meter and helicopter control at the top edges. The bottom buttons steer directly to each lane and underline the active choice.

## Movement and combat feedback

Vary the six-pose run cycle slightly across the squad. The rear ranks follow a turn a fraction later than the front. Soldiers shift weight on each contact and raise a short dust puff under the planted boot. Keep the commander in view. At each volley the commander opens fire and successive soldiers respond. The guns track the current target in 3D. Keep the stock steady while the rotary barrels spin.

Vary running height by rank. Show recoil and use a warning lane and a countdown for incoming fire. A giant appears behind the ranks and joins combat when all waves have spawned. Atlas alternates a targeted slam and a double strike.

Use red for incoming damage. Gold edges mark the last chance to escape. The counter fires automatically and uses mint tracers. An early escape stays safe, giving players a choice between protecting the squad and earning a damage bonus. Results show perfect dodges and the best streak for this attempt.

## Menu design

The [wide lobby](build/1100home.png) keeps Deploy on the left and the hero on the right. The [phone layout](build/405home.png) centers the hero and places the action beneath the title. Keep active actions amber, completed missions mint and future missions marked with a lock. The header shows the Radio Log and roster count, credit balance and mute state. A fixed tab bar links Lobby, Campaign, Shop and Field guide.

The [campaign route](build/1100atlas.png) runs across wide screens and climbs in five rows on [narrow screens](build/405atlas.png). Each chapter has ten nodes, a boss and terrain preview for the selected node and a single launch button when available. Five regional backdrops repeat across five chapters. The environments within each chapter follow the rotation below.

The [shop](build/1100store.png) has two tabs of four upgrades each. Use a single row on desktop or a [two-column grid](build/405store.png) on phones. On selection, isolate the offer in a confirmation panel showing current value, next value, tier and price. When funds are low, show the missing amount. Give the close button and keyboard focus a clear target.

The map connects outposts with a curved road. Animate the preview ring and keep the gold flag on the next available stage. The chapter grid provides direct travel to all five maps. Locked previews leave the last playable deployment intact. The field guide puts the selected illustration beside the index on desktop and below it on phones.

## Campaign pacing

| Levels | Region | Encounter emphasis |
|---|---|---|
| 1–10 | Three Knocks | Rescue mission, scout and medic unlocks, original bosses |
| 11–20 | Break the Wall | Bastion and shield breaking |
| 21–30 | Silent Skies | Vesper and radio jamming |
| 31–40 | Icebound | Glacier and freeze recovery |
| 41–50 | Last Crossing | Cinder, explosive attacks and the rescue |

Each chapter visits the same five battlefields twice. The final four chapters mix specialist units and earlier villains. Read the [story and unit guide](STORY.md) for the counters.

## Battlefield rotation

| Stage ending | Setting | Landmarks |
|---|---|---|
| 1 or 6 | [Sun Canyon](build/field1.png) | Warm sandstone, dust and distant viaducts |
| 2 or 7 | [Frost Pines](build/field2.png) | Snow-covered conifers and a blue bridge |
| 3 or 8 | [Jade Valley](build/field3.png) | Jungle ruins and cascading waterfalls |
| 4 or 9 | [Cargo Bay](build/field4.png) | Cranes and container stacks in sunset light |
| 5 or 0 | [Magma Ridge](build/field5.png) | Basalt cliffs, lava flows and rising embers |

The road stays the same width and all gates obey the same rules. Changing the scenery preserves the steering skills learned in the first stage. The helicopter flies above labels. The tank leads the squad and fires at obstacles with visible recoil. A red lane, an audible alarm and a countdown communicate incoming attacks. The upper support panel shows tank rank, remaining armor and helicopter availability.

## Future art pass

Check the strength of the brief hit reaction on a phone and explore more variety in the 3D road geometry. The train depot and tank merging remain a separate concept. Keep instant retries available when adding progression.
