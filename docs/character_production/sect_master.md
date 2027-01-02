# Sect Master — high-resolution character production brief

Use this brief as the task for producing this character. The project references below describe the current game; proposed details and scale estimates remain subject to the reference review.

Continue with [Sect Master, part 2](sect_master_part_2.md) for phases 11–20 and the completion criteria. Both files form one task.

## Character information

**Character name**

Sect Master

**Game**

Immortal Petals

**Role**

Player character and leader of Plum Mountain Sect

**Age**

An ancient immortal who looks about twenty-five.

**Height**

Match the current master figure and world scale; approximately 1.7 m is a working estimate only.

**Personality**

He has reached the Perfection stage of Deity Transformation. A slight lift of one eyebrow and a crooked smile give away his amusement. He insists he must stay at the sect to cultivate and keep his disciples safe inside his spiritual Domain. The comfortable chair and the tea are entirely beside the point.

**Visual style**

Stylised cultivation fantasy; retain the game’s authored proportions, silhouettes and painted colour separation.

**Appearance**

A handsome, youthful Chinese man with a slender athletic build, pale skin, a clean-shaven face and intelligent dark eyes. His slightly androgynous features soften when he smiles. Silky black hair sweeps up into a high topknot, with the rest falling down his back.

**Clothing**

Layered white and ivory robes with a dark inner collar, wide sleeves, silver embroidery and small sprays of plum blossom. Keep the shoulders soft and the long front panels free to move.

**Accessories**

A white jade guan and hairpin, a jade belt with a hanging disc and a finely made jian in a lacquered sheath at his left hip. Both hands stay free.

**Distinctive features**

Calm, quietly intimidating and occasionally mischievous. A faint jade rim and a few drifting petals are the only signs of his power. His cultivation is character lore and leaves the disciples’ progression unchanged.

**Gameplay requirements**

Walk the sanctuary and road, talk to disciples and Mei, use buildings and the map table, sit at the tea table and interact with the dice game.

## Project references

- [GAME_DESIGN.md](../GAME_DESIGN.md)
- [Editable Blender model](../../studio/cast/master.blend) and [rebuild instructions](../../studio/cast/README.md)
- [Full-body front, side, back and three-quarter views](../verification/master_studio.png)
- [Relaxed, amused and serious expressions](../verification/master_studio_faces.png)
- [In-game turnaround](../verification/master_turntable.mp4) and [expression sheet](../verification/master_expressions.png)
- [Opening conversation](../verification/master_intro.png) and [tea at the pond](../verification/master_tea.png)

The earlier procedural figures in the named cast study are historical. Use the linked Blender model and Godot captures for his current appearance.

Create a detailed, professionally modelled, textured, rigged and animated 3D human character for Sect Master in Immortal Petals. Work through the complete production pipeline and integrate the game-ready version into the existing Godot game.

## Primary objective

Create a character that looks like a professionally produced video game character, with an expressive face, convincing anatomy, detailed clothing, attractive materials and natural movement.

The high-resolution Blender model should be suitable for promotional artwork, character portraits, cinematic animation and close-up renders.

The game-ready version should retain the character's identity and visual appeal while performing efficiently in real time.

The same character must be recognisable in both versions.

Avoid generic mannequin appearances, primitive-based body construction, simplistic geometry, flat materials, rigid posing and lifeless expressions.

Invest sufficient time in the details that define the character.

---

# Phase 1 — Research and preparation

Before modelling:

- Read AGENTS.md and relevant project documentation.
- Inspect the existing game, environments and character systems.
- Identify the Godot version and rendering backend.
- Identify the game's visual direction.
- Inspect existing character artwork and references.
- Identify the intended gameplay camera distances.
- Identify required animations, equipment and interactions.
- Determine the scale conventions used in the game.
- Identify existing character rigs and animation libraries that may be reusable.

Create a structured asset production directory.

Suggested structure:

studio/characters/[character]/
    references/
    high_resolution/
    textures/
    animations/
    renders/

tools/art/[character]/
    modelling/
    materials/
    rigging/
    animation/
    export/
    verification/

assets/characters/[character]/
    models/
    textures/
    materials/
    animations/
    scenes/

Adapt this structure to the project's existing conventions.

Keep Blender production files separate from Godot runtime assets. Use .gdignore where appropriate.

Use Blender's Python API and background execution for reproducible modelling, rigging, rendering and export where practical.

Preserve editable source assets and avoid destructive changes to existing work.

---

# Phase 2 — Reference analysis and character design

**Character direction**

Keep his personal name unknown. Match the other principal characters’ proportions and preserve his scale at the tea table.

Study the supplied character references carefully.

Identify the features that make this particular character recognisable.

Consider:

- Facial proportions.
- Skull shape.
- Eye size and spacing.
- Eyebrow shape.
- Nose structure.
- Mouth shape.
- Jawline and chin.
- Cheek volume.
- Hairline.
- Hairstyle and silhouette.
- Body proportions.
- Posture.
- Clothing construction.
- Colour palette.
- Accessories.
- Distinctive physical characteristics.

If reference artwork is available, prioritise likeness.

Preserve intentional stylisation.

Do not automatically replace unusual proportions or distinctive features with generic realistic anatomy.

Where references omit the back, sides or hidden details, design reasonable interpretations consistent with the visible character.

Establish a neutral front-facing reference pose and compare the model against the original artwork throughout production.

Avoid relying exclusively on attractive three-quarter camera angles that may conceal proportion problems.

---

# Phase 3 — High-resolution anatomical modelling

**Character direction**

Prioritise the topknot, long hair, flowing sleeves and layered hem. Check the drape over his knees and the angle of the sheathed jian at the tea table.

Create the high-resolution master character in Blender.

This is the artistic source of truth for all subsequent versions.

## Body

Create convincing human anatomy appropriate to the character's age, build and artistic style.

Include:

- Natural skeletal proportions.
- Well-defined neck and shoulders.
- Collarbone structure.
- Anatomically convincing torso.
- Natural transitions between body regions.
- Appropriate muscle and soft tissue definition.
- Proportional arms and legs.
- Proper elbows and knees.
- Convincing wrists and ankles.
- Detailed hands and fingers.
- Appropriate footwear and feet geometry.
- Natural posture and weight distribution.

Pay particular attention to deformation areas.

The character must remain convincing when bending, sitting, reaching, turning and interacting with objects.

Use clean, intentional topology with appropriate edge flow.

Avoid visible joins between body components.

Maintain appropriate clothing or coverage throughout modelling and verification.

## Head and face

The face is one of the highest-priority components.

Create a fully modelled head with convincing three-dimensional facial structure.

Include:

- Cranium and forehead.
- Temples.
- Eye sockets.
- Upper and lower eyelids.
- Tear ducts where stylistically appropriate.
- Brows and brow ridge.
- Cheekbones.
- Cheek volume.
- Nose bridge and nostrils.
- Lips and mouth corners.
- Chin and jaw.
- Detailed ears.
- Natural transition into the neck.

The face should look appealing and recognisable from every angle.

Avoid:

- Flat facial surfaces.
- Eyes pasted onto the head.
- A generic spherical head.
- Unnatural facial symmetry.
- Hollow cheeks.
- Pinched mouth corners.
- Incorrect skull depth.
- Disconnected ears.
- Unnaturally thin necks.

Model facial topology specifically for animation and expression.

Where appropriate, create teeth, gums, tongue and interior mouth geometry suitable for speech animation.

## Eyes

Create detailed, expressive eyes.

Include:

- Properly seated eyeballs.
- Detailed irises.
- Defined pupils.
- Sclera colouring.
- Corneal highlights.
- Natural eyelid curvature.
- Eyelashes.
- Eyebrows.
- Tear-line detail where appropriate.

Eyes should convey personality even in a neutral expression.

The eyelids must wrap around the curvature of the eyeball when blinking.

Avoid flat eyelids that simply slide vertically over the face.

## Hands

Give hands appropriate modelling attention.

Include:

- Five correctly formed digits.
- Natural thumb placement.
- Palm structure.
- Finger joints.
- Fingernails where appropriate.
- Finger taper.
- Natural resting curvature.

Hands must support believable gripping, pointing, waving and holding objects.

Do not conceal poor hand construction through permanent fists, hidden hands or restricted posing.

---

# Phase 4 — Hair

**Character direction**

Keep the jade headdress and pin editable. Attach the sheathed jian to the hip so his hands can gesture independently.

Create a detailed hairstyle matching the character's reference and personality.

Design the hair in multiple layers:

1. Overall silhouette.
2. Primary hair masses.
3. Secondary locks.
4. Smaller strands.
5. Flyaways and individual detail.
6. Hairline and root transitions.

Consider:

- Hair direction.
- Gravity.
- Volume.
- Parting.
- Layering.
- Natural asymmetry.
- Overlapping locks.
- Framing of the face.
- Back and side silhouettes.
- Interaction with clothing and accessories.

Use appropriate techniques for the visual style.

Options include sculpted hair, curve-based strands, textured hair cards, geometry-based locks or a combination.

Avoid:

- Helmet-like hair.
- Uniform cylindrical strands.
- Excessive repetition.
- Hair that appears glued onto the head.
- Flat colour without directional shading.

Provide a high-resolution hairstyle suitable for cinematic rendering and an optimised equivalent for Godot.

Maintain the approved hairstyle silhouette during optimisation.

---

# Phase 5 — Clothing and accessories

Construct clothing as believable garments.

Study how the individual garments would be cut, assembled, worn and affected by gravity.

Include appropriate details such as:

- Fabric thickness.
- Seams.
- Stitching.
- Hems.
- Collars.
- Cuffs.
- Buttons.
- Fasteners.
- Zippers.
- Pockets.
- Belts.
- Buckles.
- Embroidery.
- Decorative trim.
- Layering.
- Fabric tension.
- Natural folds.
- Compression around joints.
- Material-specific behaviour.

Different fabrics should have visibly different surface characteristics.

A cotton shirt, wool coat, leather belt, metal buckle and polished shoe should each respond differently to lighting.

Avoid simply painting clothing onto the body when separate geometry is appropriate.

Ensure clothes fit the character convincingly in neutral and animated poses.

Prevent intersections between clothing layers.

## Accessories

Model all important accessories and props with appropriate detail.

Examples include:

- Jewellery.
- Glasses.
- Watches.
- Bags.
- Backpacks.
- Weapons.
- Tools.
- Books.
- Personal possessions.

Use attachment points and appropriate rigging so accessories can move, be equipped, removed or exchanged when required by gameplay.

---

# Phase 6 — High-resolution materials and texturing

Create high-quality physically based materials appropriate to the chosen artistic style.

Use procedural Blender materials, painted textures, baked textures or a combination.

## Skin

Create convincing skin shading with:

- Natural colour variation.
- Subtle warm and cool regions.
- Appropriate surface roughness.
- Fine skin detail.
- Subtle pores where appropriate.
- Natural variation around the eyes, cheeks, nose, ears and lips.
- Freckles, scars or other distinctive features.
- Subsurface scattering for the high-resolution render where appropriate.

Avoid plastic, waxy or uniformly coloured skin.

## Eyes

Create detailed eye materials with:

- Iris fibres.
- Colour gradients.
- Pupil definition.
- Controlled reflections.
- Natural moisture.
- Appropriate corneal depth.
- Lighting-responsive highlights.

## Hair

Create hair materials that support:

- Directional highlights.
- Root-to-tip variation.
- Natural colour variation.
- Strand definition.
- Appropriate roughness.
- Anisotropic appearance where supported.

## Clothing

Create materials appropriate to each garment.

Include woven fibres, leather grain, embroidery, metal finishes, painted surfaces and decorative details where appropriate.

## Texture maps

Prepare suitable texture maps for real-time use:

- Base colour.
- Normal.
- Roughness.
- Metallic.
- Ambient occlusion.
- Emission, where required.
- Material masks.
- Hair opacity, where required.
- Additional character-specific shader data.

Use appropriate texture resolutions and texel density.

Keep high-resolution source textures separate from optimised runtime textures.

Ensure texture patterns remain attached to the character during deformation.

Use properly constructed UV layouts with sensible seams and sufficient padding.

---

# Phase 7 — High-resolution visual verification

Before finalising the rig, establish a Blender studio scene for character review.

Create:

- A neutral studio background.
- Soft key lighting.
- Fill lighting.
- Rim lighting.
- Ground shadows.
- Neutral diagnostic lighting.
- Appropriate portrait and full-body cameras.

Produce and visually inspect:

- Neutral front face.
- Three-quarter portrait.
- Left profile.
- Right profile.
- Rear head view.
- Full-body front.
- Full-body side.
- Full-body rear.
- Full-body three-quarter view.
- Hands and accessories close-up.
- Clothing details.
- Hair details.
- Neutral untextured geometry view.

Create a slow 360-degree turntable animation with the entire character visible throughout.

Use the project's target capture resolution.

Compare the renders against the reference artwork.

Correct anatomical, proportional, material, silhouette and likeness issues before proceeding.

Do not consider successful rendering alone sufficient verification.

Actually inspect the rendered images.

---

# Phase 8 — Production-quality rigging

Create a complete animation-ready human rig.

## Main skeleton

Include appropriate controls and deform bones for:

- Root.
- Pelvis.
- Spine.
- Chest.
- Upper chest.
- Neck.
- Head.
- Clavicles.
- Shoulders.
- Upper arms.
- Forearms.
- Wrists.
- Hands.
- Individual fingers.
- Thighs.
- Knees.
- Lower legs.
- Ankles.
- Feet.
- Toes.

Provide appropriate twist bones and corrective deformation where required.

Use a consistent naming convention.

Consider Godot's humanoid animation retargeting system when designing the export skeleton.

## Animation controls

Provide artist-friendly controls where appropriate:

- IK and FK limb controls.
- Pole targets.
- Foot placement.
- Heel and toe roll.
- Finger curling.
- Hand poses.
- Look-at targets.
- Spine controls.
- Shoulder controls.
- Facial controls.
- Prop attachment controls.

Separate Blender control bones from the game-ready deform skeleton.

Ensure the character can be posed conveniently without requiring manual manipulation of hundreds of individual bones.

## Weight painting

Carefully inspect and refine skin weights.

Pay particular attention to:

- Shoulders.
- Armpits.
- Elbows.
- Wrists.
- Fingers.
- Hips.
- Knees.
- Ankles.
- Neck.
- Clothing boundaries.
- Facial geometry.

Avoid collapsing joints, candy-wrapper twisting, unnatural stretching, disconnected surfaces and clothing penetration.

Test extreme poses and common gameplay poses.

Use corrective shape keys where necessary.

---

# Phase 9 — Facial rigging and expression

Create a reusable facial animation system.

Use blendshapes, facial bones or an appropriate combination.

Support independent movement where applicable.

## Required facial controls

- Left and right blink.
- Partial blink.
- Wink.
- Eye direction.
- Eyebrow raise.
- Eyebrow lower.
- Inner eyebrow movement.
- Squint.
- Cheek raise.
- Smile.
- Asymmetric smile.
- Frown.
- Surprise.
- Mouth opening.
- Jaw movement.
- Lip pursing.
- Mouth corner movement.
- Subtle facial compression.

Create speech visemes where dialogue requirements justify them.

## Required expressions

- Neutral.
- Happy.
- Amused.
- Curious.
- Surprised.
- Confused.
- Concerned.
- Sad.
- Angry.
- Embarrassed.
- Determined.
- Thoughtful.
- Character-specific expressions.

Expressions should involve multiple facial regions.

A smile should influence the cheeks and eyes as well as the mouth.

Avoid expressions that look like isolated facial components moving independently.

## Living facial animation

Implement:

- Natural blink timing.
- Small eye movements.
- Micro-saccades.
- Focus changes.
- Eye and head coordination.
- Subtle breathing.
- Small expression changes during conversation.
- Looking toward interaction targets.
- Natural asymmetry.

Avoid constant staring, repetitive blinking and abrupt expression resets.

---

# Phase 10 — Secondary movement

Create believable secondary motion for appropriate elements:

- Hair.
- Bangs.
- Ponytails.
- Loose clothing.
- Skirts.
- Coats.
- Capes.
- Jewellery.
- Straps.
- Bags.
- Other movable accessories.

Secondary movement should respond to:

- Walking.
- Running.
- Turning.
- Acceleration.
- Deceleration.
- Gravity.
- Wind where appropriate.
- Changes in posture.

Use suitable skeletal chains, procedural animation, spring systems or physics.

Include appropriate damping and collision handling.

Avoid excessive bouncing, unstable physics, clipping and synchronised mechanical movement.

Secondary animation should enhance the character's personality and physical presence.

Provide a practical real-time equivalent for Godot rather than relying on Blender-only simulation.

---

Continue with [Sect Master, part 2](sect_master_part_2.md).
