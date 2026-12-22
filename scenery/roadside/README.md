# Signal Run | Bridge flags and lights

Godot uses the [flag atlas](flags.png) and [lamp atlas](lights.png) directly. The [roadside controller](roadside.gd) selects the route's fabric, lamp, wind speed and light settings. The [cloth shader](standard.gdshader) keeps the hoist edge attached to the mast while moving the free end. The [lens](beacon.gdshader) and [road light](spill.gdshader) shaders animate the light. The game clock drives both effects.

## Preview sheets

[Flag motion](../../concepts/roadside-flags-motion.png) and [light motion](../../concepts/roadside-lights-motion.png) show eight samples per route, read from left to right. Godot renders continuous motion in battle. These samples are for visual review only.

| Route index | Flag | Lamp |
| --- | --- | --- |
| 0 | Sunburst | Bronze outpost |
| 1 | Snowflake | Arctic steel |
| 2 | Jungle leaf | Shrine |
| 3 | Anchor | Caged harbor beacon |
| 4 | Phoenix | Iron brazier |
| 5 | Lightning | Neon tube |
| 6 | Falcon | Gilded lantern |
| 7 | Ocean waves | Marine warning light |
| 8 | Maple leaf | Pagoda lantern |

## Source artwork

Both transparent PNG atlases were generated with the built-in image generation tool. The source cells run left to right, top to bottom. When replacing an atlas, check the pixel bounds and lens centers in the controller.

### Flag prompt

Create a single production game texture atlas for a 2.5D stylized military adventure. Transparent background PNG wide landscape 1536x1024. EXACTLY NINE different horizontal flying cloth pennants laid out as 3 equal columns x 3 equal rows, one centered inside each cell, no lines separating cells, generous transparent gutters. Each flag fills 88 percent of its cell's width, about 68 percent of its cell's height, about 2:1 aspect ratio. Absolutely NO poles, hardware sticks, finials, bases, tassels or cord. Cloth only, perfectly straight vertical left hoist edge, free right end with a bold triangular swallowtail notch, nearly flat unfurled, slight sculpted folds, a little visible motion at the tails. All fly horizontally TOWARD THE RIGHT. Premium richly painted realistic game asset, raised embroidered hems, piping along edges, dark deep jewel colors, golden embroidered large readable graphic insignia at center-left and contrasting stitched stripes echoing the notched tails. Tastefully weathered. Easily distinguishable designs even rendered at 60px. No lettering, no text, no numbers, no national or actual military symbols, no surrounding environment. Each one is an original fictional army standard. Row one LEFT dark vermilion with large golden sunburst and twin gold edging, MIDDLE ice navy with white stylized snowflake, RIGHT deep emerald with bold gold jungle leaf. Row two LEFT deep naval blue with ivory anchor and gold piping, MIDDLE charcoal and crimson trim with bright fiery orange phoenix, RIGHT dark purple with bright cyan lightning bolt and turquoise trim. Row three LEFT vivid dark teal with a beautiful heraldic gold spread-wing falcon on a sun disc and rich gold hem, MIDDLE royal marine blue with white ocean waves and ivory stripe, RIGHT dark red with a single warm gold maple leaf. Keep the leftmost vertical edge sharp and visible and all nine fully inside their grid cells.

### Lamp prompt

One single square game asset atlas, PNG with transparent background. EXACTLY 9 isolated compact ornate roadside light fixtures, neatly aligned in equal 3 columns and 3 rows grid with even transparent margins. Each fixture is a short freestanding bollard light that will sit directly atop a bridge's guardrail. Each is centered in its own square cell, upright, same scale, aspect about 0.65 wide x 1 tall, 82 percent of cell height. No poles underneath, no pavement, no ground shadows. All seen from the front slightly above at a shallow 12 degree angle so tops and bases can be seen. Stylized premium 3D rendered game assets richly detailed with dark cast metal, aged brass edges, sturdy bolted mount foot, strong silhouette, bright luminous glass lens centered in the upper middle of each with soft INTERNAL luminous reflections, no light rays or outer glow. Readable when tiny. Top row LEFT rugged bronze military outpost lantern with protected round warm amber lamp, CENTER icy rugged arctic steel lamp with cyan white frosted glass, RIGHT golden jungle shrine lamp with jade stepped stone and warm luminous golden lens. Middle row LEFT rusty blue harbor ship caged amber nautical beacon, CENTER soot black iron brazier lamp with orange fire behind angular vents, RIGHT sleek cyberpunk dark navy high-tech beacon with vertical cyan tube surrounded by chrome rails. Bottom row LEFT gorgeous ancient Egyptian inspired gold and dark turquoise falcon wing lantern, bright honey colored illuminated glass, engraved brass cap, MIDDLE bright industrial striped naval orange and dark blue robust marine amber warning light, RIGHT traditional ornate dark jade pagoda garden lantern with glowing ivory paper and curved ornate tiled roof. Beautiful warm highlights, rich deep shadows, crisp edges, no people, no text, no labels, no image borders, no extraneous elements. Ensure each silhouette is completely separate inside its invisible grid cell.
