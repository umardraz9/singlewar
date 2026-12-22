# Battle presentation in Godot

All 50 stages select their sound and artwork through the existing route order in [landscape.gd](../landscape.gd). Combat schedules still use their own five terrain profiles. The examples below are playable from the campaign map.

| Environment | Example | Road | Background |
| --- | --- | --- | --- |
| Sun Canyon | 1 | Limestone with ochre inlay | Wind, dust and birds |
| Frost Pines | 2 | Snowy grip plates | Blowing snow and cold wind |
| Jade Valley | 3 | Mossy stone pavers | Leaf drift, filtered sunlight and birdsong |
| Cargo Bay | 4 | Wet bolted steel | Rain, sweeps of light and distant rumbling |
| Magma Ridge | 5, 50 | Scorched steel grates | Ash, glowing vents and embers |
| Neon Quay | 6 | Asphalt with illuminated studs | Searchlights and city hum |
| Falcon Dunes | 15 | Sandstone with a brass and teal border | Windblown sand, birds and heat haze |
| Blue Docks | 9 | Dry steel with hazard stripes | Gulls, sea spray and waves |
| Maple Keep | 8 | Clay-colored pavers | Falling leaves and distant chimes |

## Art and sound

- [Road surfaces](road_surface.gdshaderinc) share lane paint and tile coordinates across the regular and rainy decks. Repeats divide six metres. The road width, pickup positions and collision geometry are unchanged.
- [Air and weather](air/atmosphere.gd) uses its own random stream and the battle clock. The skyline shader sits behind the action. Gusts also affect [the route flags](roadside/README.md).
- [Sound](../sound.gd) loads one stereo loop per route. [The synthesis source](../audio/field/render.py) reproduces the 9 loops and 12 short effects. Godot plays the included WAV files directly. Python is only needed to regenerate them.
- The mix reserves priority for alerts. A group of simultaneous kills uses a single impact sound and a limited number of sparks. Pause preserves the music and ambience playheads.
