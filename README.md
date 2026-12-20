# ECHOES OF WAR
AI Game Jam — Master Project Instructions
Purpose: This README is the shared source of truth for every human teammate and AI agent working on ECHOES OF WAR. Read it before changing project files. Keep it updated when the team agrees to a change.

1. Project at a glance
Game: ECHOES OF WAR
Engine: Godot 4.8
Language: GDScript
Renderer: Compatibility
Genre: 3D first-person survivor shooter with boss fights
Target: Playable in a desktop browser through a Godot Web export
Hosting target: GitHub Pages or Vercel
Jam time: 3 hours
High concept
The player is trapped in a time fracture. One arena shifts through six timelines. Each timeline changes the environment, enemies, combat feel, weapon, lighting, and sound. Survive the enemy wave, defeat its era champion, earn an upgrade, and move forward. In the final timeline, the Chronarch combines enemies and tactics from every previous era.
Design priorities
1. A working playable game first.
2. Immediate, satisfying FPS controls and combat.
3. Six eras must be recognizable and feel meaningfully different.
4. Boss encounters and upgrade choices must make progression exciting.
5. Strong visual/audio feedback and a stable browser build.
6. Keep the architecture simple enough to finish and integrate in three hours.
Scope rule
Do not build six separate full games or six large scenes. Build one reusable arena whose era configuration changes the environment presentation, enemy roster, weapon, music, and encounter settings. Reuse systems and vary them through data.

If time becomes critical, reduce enemy variety, animation complexity, and environmental detail before removing player controls, the core combat loop, progression, or the final boss.
2. Competition rules — mandatory
The Prompt & Play Rulebook states:
- All game code must be written during the three-hour jam.
- Pre-made game code, templates, and earlier projects are not allowed.
- Free or properly licensed art and sound assets are allowed.
- AI-generated assets are allowed when created on competition day.
- Every prompt used with every AI tool must be retained for submission.
- The team must submit a playable build, all prompts, and give a live demo.
- The game must not contain offensive or inappropriate content.
Every agent must comply. Do not import an existing game, starter project, pre-written gameplay scripts, or code template. Create the project and all game code during the jam. Asset libraries may be used only where their licenses permit the intended use. Record asset sources and licenses.

Keep AI chat histories open or exported. Save prompts in docs/prompts/ when practical.
3. Game structure and progression
Six timelines
Level	Timeline	Weapon	Main enemies	Combat identity
1	Prehistoric Age	Wooden club / spear	Dinosaurs and prehistoric predators	Close-range, readable charging attacks
2	Ancient Roman Era	Sword	Lions, wolves, and other beasts	Faster melee enemies and aggressive flanking
3	World War I	Pistol	Human soldiers	Ranged combat, cover-like arena props, projectile avoidance
4	Space Wars	Plasma rifle	Aliens / futuristic combat units	Fast ranged pressure and sci-fi effects
5	Zombie Apocalypse	Pulse rifle	Zombies and mutated infected	Slow swarm, increasing numbers, pressure from multiple directions
6	Chronarch / Convergence	Combined arsenal	Enemies from all previous eras	Final encounter that combines and adapts to previous enemy behaviors
Level loop
1. Enter the era. Show its name and a short subtitle.
2. Spawn the configured enemy wave.
3. Player fights using the era's weapon.
4. When regular enemies are cleared, spawn that era's champion / mini-boss.
5. Defeat the champion.
6. Show an upgrade selection screen with 2–3 choices.
7. Apply the selected upgrade and transition the arena to the next timeline.
8. After Level 5, start the final Convergence level and Chronarch encounter.
9. On victory, show a clear win screen and restart option.
Boss scope: Each of Levels 1–5 should have a compact, reusable mini-boss encounter. Level 6 is the full Chronarch final boss. If time is short, use one reusable boss controller with era-specific configuration rather than building six unrelated boss systems.
Upgrade pool
Offer a small, understandable choice after each boss:
- Vitality: Increase maximum health and restore a small amount of health.
- Agility: Increase movement speed.
- Power: Increase damage.
- Rapid Fire: Reduce firing interval for ranged weapons.
- Reach: Increase melee range.
- Dash: Reduce dash cooldown or increase dash distance.
Use sensible caps so upgrades do not break balance. Display the current stats and the upgrade effect clearly.
Chronarch — final boss
The Chronarch should feel like it has learned from previous encounters. Implement this as a simple, reliable finite-state machine (FSM), not complex machine learning.

Suggested phases:
- Phase 1 — Echoes: Ranged attack volleys inspired by WWI / Space enemies.
- Phase 2 — The Hunt: Charge attack plus a small summon of zombies or prehistoric chargers.
- Phase 3 — Convergence: Hover or reposition, use magic-like projectiles, and summon a mixed group of previous enemy types.
Use a short stagger or transition between phases. Add a visible boss health bar and a strong visual/audio cue for each phase. If the full three-phase behavior cannot be completed, prioritize a working boss with two distinct attacks and a clear health bar.
4. Technical architecture
Core architectural decision
Use one Main.tscn and one reusable arena. Do not create a separate gameplay scene for every era. Era changes should be driven by configuration data and a central game-state controller.

Recommended structure:
res://
├── project.godot
├── scenes/
│   ├── Main.tscn
│   ├── player/
│   │   └── Player.tscn
│   ├── enemies/
│   │   └── Enemy.tscn
│   ├── bosses/
│   │   └── Boss.tscn
│   ├── weapons/
│   │   └── WeaponMount.tscn
│   └── ui/
│       ├── HUD.tscn
│       ├── UpgradePanel.tscn
│       ├── BossBar.tscn
│       └── EndScreen.tscn
├── scripts/
│   ├── core/
│   │   ├── GameManager.gd
│   │   ├── GameState.gd
│   │   ├── EraManager.gd
│   │   └── AudioManager.gd
│   ├── player/
│   │   ├── PlayerController.gd
│   │   └── PlayerStats.gd
│   ├── combat/
│   │   ├── WeaponBase.gd
│   │   ├── MeleeWeapon.gd
│   │   ├── HitscanWeapon.gd
│   │   └── ProjectileWeapon.gd
│   ├── enemies/
│   │   ├── EnemyBase.gd
│   │   ├── ChargerAI.gd
│   │   ├── FastChargerAI.gd
│   │   ├── RangedAI.gd
│   │   └── SwarmAI.gd
│   ├── bosses/
│   │   └── ChronarchAI.gd
│   └── ui/
│       └── HUDController.gd
├── data/
│   ├── eras/
│   └── upgrades/
├── assets/
│   ├── models/
│   ├── materials/
│   ├── textures/
│   ├── audio/
│   └── fonts/
├── docs/
│   ├── prompts/
│   ├── ASSET_SOURCES.md
│   └── INTEGRATION_NOTES.md
└── README.md
This is a suggested layout, not a requirement to create empty files. Keep only files that are actually needed.
Required systems
- GameManager: Owns progression, current level, enemy-clear checks, boss completion, upgrade selection, victory, and defeat.
- EraManager: Applies the current era configuration to the arena, enemy spawner, weapon, visuals, and music.
- PlayerController: FPS movement, mouse look, input, dash, health, and damage handling.
- Weapon system: Use only three core weapon behaviors:
  1. Melee swing
  2. Hitscan
  3. Projectile
- Enemy system: Reuse a small number of AI behaviors and configure enemy stats and appearance per era:
  1. Charger
  2. Fast charger
  3. Ranged
  4. Swarm
- Boss system: Reusable boss controller; Chronarch uses an FSM.
- Upgrade system: Applies stat changes to the player and refreshes HUD.
- AudioManager: Centralized sound/music playback. Use an autoload only if the core agent creates and verifies it.
- UI: HUD, health, current era, wave progress, weapon indicator, boss health, upgrade selection, pause, defeat, and victory.
Game state
Use a small, explicit state model, for example:
enum GameState {
    MENU,
    PLAYING,
    BOSS_FIGHT,
    UPGRADE,
    PAUSED,
    VICTORY,
    DEFEAT
}
Keep state ownership in the core system. Other subteams must not create competing game-state managers.
Era configuration contract
The core agent owns the final data format. A suggested configuration row:
{
    "id": 1,
    "name": "Prehistoric",
    "subtitle": "The first echo",
    "weapon_type": "melee",
    "weapon_name": "Wooden Club",
    "enemy_types": ["dinosaur_charger"],
    "enemy_count": 5,
    "boss_id": "prehistoric_champion",
    "arena_theme": "prehistoric",
    "music_id": "prehistoric"
}
Use the same agreed field names everywhere. Do not independently invent different data schemas in separate subteams. If a field changes, tell the core agent and update this README.
Suggested arena hierarchy
The core agent may adjust this, but communicate changes to every team:
Main (Node3D)
├── Arena (Node3D)
│   ├── Environment
│   ├── Floor
│   ├── Props
│   ├── SpawnPoints
│   └── EraVisuals
├── Player (CharacterBody3D)
├── EnemyContainer (Node3D)
├── BossContainer (Node3D)
├── WeaponMount (Node3D)
├── WorldEnvironment
├── DirectionalLight3D
├── HUD (CanvasLayer)
└── Audio
Use clear node names and stable paths. Avoid hard-coded node paths that depend on another team's unfinished scene.
5. Controls and player experience
Keyboard and mouse
Input	Action
WASD	Move
Mouse	Look / aim
Left mouse button	Attack
Shift	Dash
R	Restart
Esc	Pause / release mouse
Left click	Capture mouse pointer when starting
Controller
Input	Action
Left stick	Move
Right stick	Camera look / aim
Right trigger (RT)	Attack
South face button (A / Cross)	Dash
Start / Menu button	Pause / release mouse
Use Godot's Input Map actions for controller buttons as well as keyboard/mouse, rather than checking raw button codes throughout gameplay. Mouse and keyboard are the minimum required playable control scheme; controller support is a high-priority enhancement.
FPS feel
- Mouse look should feel responsive and not jitter.
- Movement should be smooth and predictable.
- The player must receive clear damage feedback.
- Enemies must telegraph attacks before dealing damage.
- Attacks must provide feedback: animation, flash, sound, hit effect, or damage indicator.
- Avoid spawning enemies directly inside the player.
- Add a brief invulnerability window after taking damage if needed to prevent instant repeated damage.
6. Browser and performance requirements
Target Godot 4.8 Web export using the Compatibility renderer.

Mandatory web constraints:
- Use a single-threaded Web export.
- Use CPUParticles3D, not GPU particle systems that are unsupported in the target setup.
- Keep dynamic lights to four or fewer.
- Keep textures at 512 × 512 or smaller.
- Do not use SDFGI, SSR, or volumetric fog.
- Avoid expensive shaders and excessive transparent effects.
- Keep enemy counts and physics complexity reasonable.
- Test the actual Web export in a browser, not only the Godot editor.
Hosting
The deliverable is a Godot Web export: a static web build that can be hosted on GitHub Pages or Vercel.
- Export the Web build into a clean folder such as web_build/.
- Include all files generated by Godot's export.
- Configure the host to serve the exported index.html and its related files.
- For GitHub Pages, publish the exported folder using the repository's Pages configuration.
- For Vercel, deploy the exported folder as a static site and set the output directory correctly.
- Confirm the game loads from the hosted URL, captures input correctly, and can be restarted.
Do not claim browser support until the hosted build has actually been tested. If hosting cannot be completed during the jam, provide the Web export folder and exact deployment steps.
7. Team responsibilities and AI-agent instructions
Every agent must:
1. Read this README before making changes.
2. Work only within its assigned ownership area.
3. Ask the core agent before changing shared interfaces, scene structure, input names, or data schemas.
4. Avoid editing another team's files unless explicitly coordinated.
5. Commit or clearly identify its changes.
6. Report completed work, files changed, dependencies, and any known issues.
7. Keep solutions minimal and compatible with Godot 4.8 Compatibility / Web.
8. Never claim something is implemented or tested unless it actually is.
A. CORE team
Owns: Project setup, Main.tscn, player controller, game state, progression, enemy spawning, combat integration, era switching, upgrade application, boss flow, and final integration.

Must deliver:
- A Godot 4.8 project that opens.
- A playable first-person player with working movement and mouse look.
- A working attack path and damage system.
- One arena that changes era using configuration data.
- Enemy spawn / clear / boss / upgrade / next-era loop.
- Final Chronarch encounter.
- Input Map and restart / pause handling.
- A stable Web export.
Do not: Wait for all assets before making the game playable. Use temporary primitive meshes and materials first, then replace them as assets arrive.
B. UI AND LEVELS team
Owns: HUD, menus, upgrade screen, boss health bar, victory / defeat screens, arena layout, era visual identity, and environmental props.

Must deliver:
- A clear, readable HUD showing health, era, wave or progress, and weapon.
- A boss health bar.
- A simple upgrade selection panel.
- Pause, victory, and defeat UI.
- One arena layout that can visually transform across six eras.
- Distinct color palettes / visual cues for each timeline.
- Clear visual communication when an era changes.
Integration contract:
- Coordinate exact node names and signals with CORE.
- Do not create a second player, game manager, or progression system.
- Keep UI separate from gameplay logic wherever possible.
- Use placeholders if the core systems are not ready.
- UI must remain readable at common browser resolutions.
C. ASSETS team
Owns: Finding or creating 3D models, materials, textures, sounds, music, and visual effects.

Potential resources (check licenses and record sources):
- Meshy: https://www.meshy.ai/
- Tripo: https://www.tripo3d.ai/
- Mixamo: https://www.mixamo.com/
- Rokoko Vision: https://www.rokoko.com/products/vision
- Material Maker: https://www.materialmaker.org/
- Quaternius: https://quaternius.com/
- Kenney: https://kenney.nl/assets
- Quaternius Ultimate Gun Pack: https://quaternius.com/packs/ultimategun.html
- Quaternius Sci-Fi Gun Pack: https://quaternius.com/packs/scifigun.html
Must deliver:
- Prioritized assets for the player weapon, enemies, boss, and arena.
- Era-specific visual assets or material variations.
- A small number of high-value sounds: attack, hit, enemy damage/death, boss cue, upgrade, era transition, and UI feedback.
- Correctly imported assets with sensible scale and orientation.
- An ASSET_SOURCES.md entry for every externally sourced asset, including its source and license/usage terms.
Priority order: recognizable enemy silhouettes > weapon visuals > arena identity > combat effects > decorative props.

Important: Do not spend the whole jam generating a large number of assets. A few consistent assets are better than many unfinished or broken imports. Keep textures within the web limit.
D. SOUND team
Owns: Music, ambience, weapon sounds, enemy sounds, boss sounds, UI sounds, and audio balancing. Coordinate with ASSETS if the team is combined.

Must deliver:
- Distinct ambience or music identity for the eras, even if some tracks are reused with different intensity.
- Weapon attack and hit sounds.
- Enemy attack / damage / death sounds where feasible.
- Boss introduction and phase-change cues.
- Era-transition and upgrade feedback.
- A clear, non-overwhelming mix.
Integration contract:
- Use the AudioManager interface agreed with CORE.
- Do not create a competing autoload or audio singleton.
- Provide filenames, intended use, format, and loop requirements.
- If audio is not ready, gameplay must still work silently without errors.
8. Shared integration contract
Before parallel work begins, CORE must publish these details in docs/INTEGRATION_NOTES.md:
- Godot project path and main scene.
- Exact Input Map action names.
- Exact player node path and public methods / signals.
- Exact enemy spawn API and enemy configuration format.
- Exact boss spawn / defeated signal.
- Exact era-change method and configuration fields.
- Exact upgrade application API.
- Exact UI node paths and signals.
- Exact AudioManager method names.
- Who is allowed to edit each shared file.
Rules for parallel AI work
- Do not let multiple agents edit the same file simultaneously.
- Do not rename shared nodes, scripts, signals, or input actions without notifying CORE.
- Do not duplicate shared systems.
- Prefer small, isolated scenes and scripts.
- If an integration dependency is missing, use a temporary mock only in your own isolated work and clearly label it.
- Merge and test changes frequently. Do not wait until the final minutes.
- If a conflict occurs, CORE owns the final architectural decision.
9. Three-hour execution plan
Use the timer aggressively. The schedule is a target, not a reason to skip testing.
Elapsed time	CORE	UI & Levels	ASSETS	SOUND
0–20 min	Create project, Main scene, player movement, shared contracts	HUD wireframe and arena blockout	Find/import priority assets	Select/import priority sounds
20–60 min	Attack, health, enemy spawn and damage	HUD, arena, era visual prototypes	Player weapon and first enemy models	Attack, hit, transition cues
60–100 min	Wave clear, boss flow, era config, upgrades	Upgrade panel, boss bar, era themes	Remaining enemy/boss assets	Boss and era audio
100–135 min	Integrate all systems; fix errors	Integrate UI and level visuals	Fix imports and missing references	Integrate AudioManager calls
135–160 min	Web export and gameplay testing	Polish readability and transitions	Replace only high-value placeholders	Balance volumes and cues
160–180 min	Final browser test, fixes, submission package	Check all screens	Verify asset sources	Verify audio and prompt records
Must-have milestones
- By 20 minutes: project opens and player can move/look.
- By 60 minutes: player can attack and at least one enemy can take damage and be defeated.
- By 100 minutes: one complete wave-to-boss-to-upgrade loop works.
- By 135 minutes: all six era configurations are connected, even if some use reused assets.
- By 160 minutes: Web export is tested locally in a browser.
- By 180 minutes: freeze features, verify the build, preserve prompts, and prepare the demo.
Scope cuts if behind schedule
Cut in this order:
1. Secret content.
2. Complex enemy animations.
3. Unique 3D models for every enemy (use material / scale / silhouette variations).
4. Complex environmental geometry.
5. Extra boss attacks and elaborate phase logic.
6. Controller support only if it threatens a stable keyboard/mouse build.
Do not cut:
- A working playable build.
- FPS movement and attack.
- Enemies that can damage the player.
- A clear progression loop.
- A visible final encounter / win condition.
- Browser export testing.
10. Secret content — optional only
Secret: The Magical Realm

Unlock condition: defeat the Chronarch without taking damage.
- Weapon: magic staff / projectile spell.
- Enemies: dragon and golem.
- AI: flyer and tank.
- Setting: fantasy realm.
This is strictly optional. Do not start it until the six main levels, final boss, and browser build work. If it is not completed, remove the unlock condition and do not show a broken or inaccessible feature.
11. Definition of done
The game is ready for submission only when the team has checked as many of these as possible:
Gameplay
- [ ] Game starts without errors.
- [ ] Player can move, look, attack, dash, pause, and restart.
- [ ] Enemies spawn and can damage the player.
- [ ] Player can defeat enemies and take damage.
- [ ] Clearing a wave triggers its boss.
- [ ] Boss defeat triggers an upgrade choice.
- [ ] Upgrade changes the correct player stat.
- [ ] The next era loads its configuration.
- [ ] Final Chronarch fight can be won.
- [ ] Victory and defeat states work.
Presentation
- [ ] Six eras are visually distinguishable.
- [ ] Current era and health are readable.
- [ ] Boss health is visible during boss fights.
- [ ] Attacks and hits have clear feedback.
- [ ] Audio does not overwhelm gameplay.
- [ ] No missing textures, broken models, or obvious UI overlap.
Web
- [ ] Compatibility renderer is used.
- [ ] Web export is single-threaded.
- [ ] No unsupported rendering features are required.
- [ ] Game loads in a supported desktop browser.
- [ ] Mouse pointer capture works and can be released.
- [ ] Restart works in the browser.
- [ ] Hosted build is tested, or deployment instructions are included.
Submission
- [ ] Playable build is ready in the organizer's requested format/location.
- [ ] All prompts from all AI tools are preserved.
- [ ] Asset sources and licenses are documented.
- [ ] Team can deliver a short live demo.
- [ ] No inappropriate content.
12. Live demo plan
Keep the demo short and reliable:
1. Start the game and show the title / premise.
2. Demonstrate FPS movement and combat.
3. Show an era transition and its unique weapon/enemies.
4. Defeat a boss and choose an upgrade.
5. Show the Chronarch or final encounter.
6. End on the victory screen if possible.
Do not spend the demo explaining architecture. Let the judges play or see the core loop quickly.
13. Instructions for every AI agent
Copy this prompt into each subteam's AI conversation and fill in the assigned role.
Shared agent prompt
You are a senior Godot 4.8 developer working on ECHOES OF WAR, a 3D FPS survivor shooter being built during a three-hour AI Game Jam.

First, read the complete root README.md. It is the project's source of truth. Follow its architecture, scope, browser constraints, competition rules, and integration contract.

Your assigned team: [CORE / UI AND LEVELS / ASSETS / SOUND]

Your exact task: [PASTE THE TASK HERE]

Work only within your team's ownership area. Before changing shared interfaces, scene structure, node names, input actions, signals, or configuration schemas, coordinate with CORE.
Mandatory working behavior
1. Inspect the existing project before changing anything. Do not assume files or APIs exist.
2. Do not use pre-made game code, templates, or code from earlier projects. All game code must be created during this jam.
3. Build the smallest complete, testable implementation of your task.
4. Use Godot 4.8, GDScript, Compatibility renderer, and Web-safe features.
5. Keep the implementation simple enough to integrate within the three-hour deadline.
6. Do not rewrite or restructure unrelated files.
7. Do not create duplicate managers, player controllers, audio systems, or game-state systems.
8. Use temporary placeholders where dependencies are not ready, and document them.
9. Do not invent node paths, signals, or method names. Verify them in the current project or ask CORE.
10. Do not claim that something works unless you have run or otherwise verified it.
Before coding
Reply with:
- Your understanding of the task.
- Files you intend to create or modify.
- Dependencies on CORE or other teams.
- The smallest working implementation you will deliver.
- Any blocker that must be resolved first.
Then proceed with implementation. Do not spend excessive time planning; the jam has a strict deadline.
At completion
Report:
- What was implemented.
- Exact files created or modified.
- How CORE should integrate it.
- Required node paths, methods, signals, and configuration fields.
- How to test it.
- Known bugs, missing work, and placeholders.
- Any asset sources and licenses, if relevant.
Update docs/INTEGRATION_NOTES.md or docs/ASSET_SOURCES.md when your work requires it. Do not overwrite another team's work.

Success means your contribution works with the shared project and can be integrated quickly — not that it is unnecessarily elaborate.
14. CORE agent — first prompt
You are the technical lead and integration owner. Read this README, inspect the current workspace, and create the Godot 4.8 project from scratch during the jam.

Your first objective is a playable vertical slice:
1. Create project.godot using Godot 4.8 and the Compatibility renderer.
2. Create Main.tscn and the arena blockout.
3. Implement a CharacterBody3D FPS controller with mouse look and keyboard movement.
4. Implement one working weapon path and a basic enemy that can take damage and damage the player.
5. Implement wave completion, boss spawn, boss defeat, upgrade choice, and next-era progression.
6. Make era data-driven so the same arena can change configuration without changing gameplay scenes.
7. Add the Chronarch as the final boss using a simple FSM.
8. Integrate UI, assets, and sound through the shared contracts.
9. Export and test the Web build.
Use simple primitive meshes and temporary materials before waiting for art assets. Do not overengineer. Keep only the systems needed for the game loop. Prioritize a stable playable result over architectural perfection.

Before parallel agents begin, publish the integration contract in docs/INTEGRATION_NOTES.md. Make sure all other agents know the exact shared interfaces.
15. Project communication log
Record important shared decisions here so agents joining later do not make conflicting assumptions.
Time	Decision / change	Owner	Affected teams
			
Final instruction
Make it playable, make each era recognizable, make the combat satisfying, and make the browser build stable. Finish the core loop before adding optional features.
