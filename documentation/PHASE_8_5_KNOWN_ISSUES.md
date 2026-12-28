# PHASE 8.5 — KNOWN ISSUES & LIMITATIONS

- **Mint.gg Human Anime Models:** The 17 Mint.gg `.glb` human models in `res://assets/characters/mint/` remain preserved untouched in the project for future rigging (e.g. Mixamo/Blender), while active walking Player, Customer, and Staff characters now use the project's fully rigged 43-bone Quaternius skeletal models so every character genuinely walks, runs, sits, eats, and works without gliding.
- **Headless Exit ObjectDB Notice:** Headless test runners (`--headless`) print minor Godot `ObjectDB` exit notices from `ResourceLoader`/autoload references when quitting immediately; zero gameplay or runtime errors occur.
