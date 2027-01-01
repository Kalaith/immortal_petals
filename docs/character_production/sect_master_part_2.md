# Sect Master — high-resolution character production brief, part 2

Continue the task in [sect_master.md](sect_master.md). Read both files before starting.

# Phase 11 — Animation library

**Character direction**

Test walking, turning, talking, sitting and standing at the tea table, and interaction poses. Keep the character controlled by the existing sanctuary movement system.

Create a reusable animation library appropriate to the character and game.

At minimum, implement the animations required by the existing gameplay.

Where relevant, include:

## Idle and personality

- Neutral idle.
- Breathing.
- Relaxed idle.
- Attentive idle.
- Looking around.
- Weight shifting.
- Character-specific idle gestures.

## Locomotion

- Walk.
- Jog.
- Run.
- Start moving.
- Stop moving.
- Turn left.
- Turn right.
- Turn in place.
- Step backward.
- Side movement.
- Other game-specific movement.

## Social interaction

- Greeting.
- Waving.
- Talking.
- Listening.
- Nodding.
- Shaking head.
- Smiling.
- Laughing.
- Pointing.
- Thinking.
- Reacting to another character.

## Environmental interaction

- Sitting down.
- Seated idle.
- Standing up.
- Picking up objects.
- Holding objects.
- Carrying objects.
- Using relevant equipment.
- Character-specific gameplay actions.

Adapt this list to the actual game. Do not invent unrelated gameplay systems simply to demonstrate animations.

## Animation quality

Pay attention to:

- Anticipation.
- Weight transfer.
- Centre of gravity.
- Natural timing.
- Acceleration and deceleration.
- Follow-through.
- Overlapping movement.
- Shoulder and hip counter-rotation.
- Foot contact.
- Hand contact.
- Eye direction.
- Facial expression.
- Personality.

Avoid robotic interpolation and excessive repeated movement.

Provide clean looping animations where appropriate.

Ensure transitions between animations preserve momentum and character intent.

---

# Phase 12 — Cinematic demonstration

Create a polished high-resolution Blender character demonstration.

The animation should be long enough to properly evaluate the character, typically 15–30 seconds.

Include:

- Full-body movement.
- Walking or other appropriate locomotion.
- Multiple viewing angles.
- A continuous 360-degree character view.
- Visible hair and clothing movement.
- Hand movement.
- Natural facial expressions.
- A character-specific gesture.
- A closer facial view toward the end.
- A natural conclusion.

Where appropriate, have the character finish moving, approach the camera and perform a personality-driven gesture.

Maintain continuity of lighting, background, clothing and character position.

Avoid abrupt camera cuts and animation resets.

Keep the entire character in frame during the movement demonstration.

Render a finished MP4 and preserve the editable Blender animation scene.

---

# Phase 13 — Game-ready model production

Create an optimised real-time version derived from the approved high-resolution model.

Preserve the high-resolution master.

The game-ready model should retain:

- Facial likeness.
- Body proportions.
- Hairstyle silhouette.
- Clothing silhouette.
- Important accessories.
- Distinctive surface details.
- Expressive eyes.
- Facial animation.
- Natural joint deformation.
- Secondary movement.

## Optimisation guidelines

Use the following as initial targets for a detailed primary human character, adjusting them according to the game's requirements and measured performance.

High-resolution source:
- No arbitrary polygon limit.
- Prioritise artistic quality and editability.

Gameplay LOD 0:
- Approximately 60,000–120,000 triangles.

Gameplay LOD 1:
- Approximately 30,000–60,000 triangles.

Gameplay LOD 2:
- Approximately 12,000–25,000 triangles.

Gameplay LOD 3:
- Approximately 3,000–10,000 triangles.

These are starting guidelines. Adapt them for camera distance, target hardware, rendering backend, platform and number of simultaneously visible characters.

Use:

- Appropriate retopology.
- Controlled subdivision reduction.
- Normal map baking.
- Ambient occlusion baking.
- Material baking.
- Mesh consolidation.
- Material consolidation.
- Texture atlasing where beneficial.
- Simplified hidden geometry.
- Appropriate bone reduction.
- Efficient skin weights.
- Automated or authored levels of detail.

Do not use indiscriminate decimation that destroys facial features, silhouette, UVs, blendshapes or deformation topology.

Preserve facial topology and important joint loops.

Test each optimisation stage visually.

---

# Phase 14 — Godot export pipeline

Create a reproducible Blender-to-Godot export pipeline.

Prefer glTF 2.0 / GLB where appropriate for the project's Godot version.

Export:

- Game-ready meshes.
- Deform skeleton.
- Skin weights.
- Bone hierarchy.
- Facial blendshapes.
- UV coordinates.
- Materials.
- Required texture data.
- Animation clips.
- Attachment points.
- Other necessary runtime data.

Exclude:

- Blender-only control bones where unnecessary.
- IK targets that are not required at runtime.
- Studio cameras.
- Studio lights.
- Background geometry.
- Reference images.
- High-resolution source geometry.
- Unused helpers.
- Unnecessary animation tracks.

Bake constraints, drivers and other Blender-only animation dependencies into exportable data where required.

Ensure:

- Correct scale.
- Correct orientation.
- Correct transforms.
- Correct rest pose.
- Correct root bone configuration.
- Correct normals and tangents.
- Correct material assignments.
- Correct animation naming.
- Correct looping.
- Correct facial deformation.
- Consistent animation retargeting.

Do not assume a successful GLB export means the character works correctly in Godot.

Import and inspect the actual result.

---

# Phase 15 — Godot materials and shaders

Recreate the important visual properties of the Blender character using Godot-compatible materials and shaders.

Respect the existing rendering backend.

Do not change the game's renderer simply to obtain a particular visual effect without investigating suitable alternatives.

Implement appropriate materials for:

- Skin.
- Eyes.
- Hair.
- Eyelashes.
- Clothing.
- Metal.
- Leather.
- Jewellery.
- Accessories.
- Character-specific effects.

Use real-time approximations where expensive cinematic effects are impractical.

Prioritise:

- Facial recognisability.
- Attractive skin rendering.
- Clear eyes.
- Natural hair highlights.
- Distinct material separation.
- Readable clothing detail.
- Consistent lighting response.
- Appropriate shadows.

Handle transparency carefully, particularly for hair and eyelashes.

Verify that the model looks correct under the game's actual lighting conditions.

Compare the real-time Godot character directly with the Blender reference.

---

# Phase 16 — Godot character implementation

Create a reusable Godot character scene using the project's existing architecture.

Use appropriate Godot systems such as:

- Node3D.
- CharacterBody3D.
- Skeleton3D.
- MeshInstance3D.
- AnimationPlayer.
- AnimationTree.
- BoneAttachment3D.
- Skeleton modifiers.
- Blendshapes.
- Shader materials.
- CollisionShape3D.

Implement a clean animation interface supporting relevant inputs such as:

- Movement speed.
- Movement direction.
- Facing direction.
- Look target.
- Current activity.
- Emotional state.
- Gesture.
- Interaction target.
- Equipped items.
- Seated state.
- Dialogue state.

Implement:

- Idle and movement blending.
- Smooth animation transitions.
- Facial expression blending.
- Automatic blinking.
- Procedural gaze.
- Head tracking.
- Secondary motion.
- Prop attachment and release.
- Appropriate foot placement.
- Character-specific behaviour.

Preserve gameplay ownership of movement and collision.

Use in-place animations or root motion according to the existing game's requirements.

Avoid double movement caused by applying both root animation and gameplay translation.

Ensure the character works correctly with navigation, physics, interaction systems and existing save data.

---

# Phase 17 — Integration into the existing game

Implement the character in the actual playable game.

Replace the existing placeholder or earlier character model where appropriate.

Identify and update all relevant:

- Character creation systems.
- Character selection screens.
- Gameplay scenes.
- Dialogue scenes.
- Cutscenes.
- Equipment systems.
- Character previews.
- Portrait systems.
- Interaction systems.
- Combat systems where applicable.
- Navigation systems.
- Save and load systems.
- Existing automated tests.

Preserve existing gameplay functionality.

Adjust collision bounds, interaction anchors, camera positioning and environmental alignment where necessary.

Do not introduce unrelated gameplay changes.

Do not break other characters.

Keep the implementation sufficiently modular that future human characters can reuse compatible components.

Where appropriate, establish a shared humanoid skeleton, animation library, facial expression interface and material system.

Avoid excessive abstraction before the first character is functioning successfully.

---

# Phase 18 — Performance optimisation

Measure actual runtime performance.

Evaluate:

- Model import time.
- Loading time.
- Time to first visible character frame.
- Triangle count.
- Vertex count.
- Bone count.
- Material count.
- Draw calls.
- Texture memory.
- GPU memory.
- Animation processing cost.
- CPU frame time.
- GPU frame time where measurable.
- Performance with multiple characters present.

Implement practical optimisations based on measurements.

Consider:

- Mesh LOD.
- Distance-based animation updates.
- Visibility-based processing.
- Shared animation resources.
- Shared materials.
- Texture compression.
- Reduced distant facial animation.
- Reduced distant secondary physics.
- Shadow optimisation.
- Efficient skeleton updates.
- Appropriate resource loading.

Maintain high-quality close-up rendering.

Document important quality and performance trade-offs.

---

# Phase 19 — Gameplay verification

Launch and actually play the game.

Do not rely exclusively on headless tests or code inspection.

Test the character in representative gameplay situations.

Verify:

- Standing.
- Walking.
- Running where applicable.
- Turning.
- Starting and stopping.
- Facial expressions.
- Dialogue.
- Eye movement.
- Blinking.
- Interaction with other characters.
- Interaction with the environment.
- Holding and releasing objects.
- Sitting where applicable.
- Equipment where applicable.
- Hair movement.
- Clothing movement.
- Camera transitions.
- Different lighting environments.
- Save and reload.
- Multiple characters appearing simultaneously.

Inspect for:

- Missing geometry.
- Incorrect proportions.
- Lost facial likeness.
- Broken materials.
- Incorrect texture coordinates.
- Lighting problems.
- Clipping.
- Floating limbs.
- Sliding feet.
- Collapsing joints.
- Unnatural facial movement.
- Hair intersections.
- Clothing penetration.
- Animation popping.
- Incorrect attachment positions.
- Incorrect collision.
- Performance problems.

Correct issues and repeat verification.

Capture actual Godot gameplay images and video.

Include:

- Full-body front.
- Full-body side.
- Full-body rear.
- Facial close-up.
- Character movement.
- Character interaction.
- Typical gameplay camera distance.
- A continuous in-engine character demonstration.

Produce a comparison between the Blender master and Godot runtime version.

The in-engine demonstration must use the actual Godot character, gameplay materials, skeleton and animation system.

---

# Phase 20 — Game build and release readiness

Verify the character works in an exported build of the game.

Do not assume editor functionality guarantees exported build functionality.

Use the project's existing export presets and deployment conventions.

Check:

- All required assets are included.
- Textures and materials load correctly.
- Shaders compile successfully.
- Animations load correctly.
- Character scripts work correctly.
- Resource paths are valid.
- Source Blender files are excluded from unnecessary runtime packaging.
- No dependencies on local development paths remain.
- The export runs without Blender installed.
- Loading and performance remain acceptable.
- Existing game functionality continues working.

Build and test the relevant local export targets.

Prepare the character and game for release.

Do not upload, push or publish externally unless I explicitly authorise external publication.

---

# Production workflow

Work through the following milestones independently.

1. Reference analysis and visual direction.
2. High-resolution head and facial likeness.
3. High-resolution body and anatomy.
4. Hair and accessories.
5. Clothing and garment construction.
6. Materials and texturing.
7. High-resolution studio verification.
8. Body rigging and skin weights.
9. Facial rigging and expressions.
10. Secondary movement.
11. Animation library.
12. Cinematic demonstration.
13. Game-ready retopology and optimisation.
14. Texture baking and export.
15. Godot materials and shaders.
16. Godot animation controller.
17. Gameplay integration.
18. Performance optimisation.
19. Gameplay and visual verification.
20. Exported game build verification.

Complete each milestone before treating it as finished.

Keep a development checklist showing completed, in-progress and outstanding work.

Commit completed features according to project conventions.

Preserve a working game throughout development.

Do not push or publish externally without authorisation.

---

# Autonomy and quality expectations

This is a substantial creative and technical production task.

Work autonomously through all achievable milestones.

Do not repeatedly ask for permission to continue.

Do not stop at documentation, placeholder models, basic geometry, simple rigs or an initial successful export.

If a particular approach fails, diagnose the issue and try appropriate alternatives.

Use the available Blender tools, Python scripting, Godot tooling and asset creation capabilities.

Use original assets, supplied assets or appropriately licensed resources. Preserve required attribution and licence information.

Do not download arbitrary third-party characters as substitutes for the requested design.

Maintain non-destructive, editable source files.

Capture and inspect actual renders frequently.

When a model looks incorrect, investigate the underlying anatomy, proportions, topology, material or rigging issue.

Do not conceal problems using flattering lighting, restricted camera angles, excessive bloom or distant framing.

Prioritise the character's likeness and artistic quality.

Where necessary, iterate several times to obtain a convincing result.

The character should feel alive, attractive, expressive and physically present within the game world.

---

# Definition of done

The task is complete when the following deliverables exist and have been verified:

1. Editable high-resolution Blender character.
2. Detailed high-resolution materials and textures.
3. Complete body rig.
4. Facial animation rig.
5. Secondary movement system.
6. Reusable animation library.
7. High-resolution promotional renders.
8. Full 360-degree character turntable.
9. Finished cinematic character demonstration MP4.
10. Optimised game-ready character.
11. Reproducible Blender-to-Godot export pipeline.
12. Godot-compatible textures and materials.
13. Functional Godot character scene.
14. Integrated gameplay animation controller.
15. Character implemented in the actual playable game.
16. Verified gameplay screenshots.
17. In-engine character demonstration MP4.
18. Performance measurements.
19. Successfully tested exported game build.
20. Documentation explaining how to edit, rebuild and extend the character.

Provide a concise final report containing:

- Links to the Blender source files.
- Links to the finished game assets.
- Links to rendered images.
- Links to cinematic and gameplay videos.
- A comparison of high-resolution and game-ready versions.
- Triangle, bone and material counts.
- Performance measurements.
- Completed integration work.
- Verification results.
- Remaining limitations.
- Relevant Git commits.

The ultimate objective is to establish a professional, repeatable character production pipeline that can produce additional high-quality human characters for this game.