# Aschenmark

Third-person action RPG (working title), built with Godot 4.6 and GDScript.

## Local environment (Guix)

    guix shell -m manifest.scm
    git lfs install

## Running the tests

    godot --headless --import
    godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test -gexit

## Trying the combat foundation

Run `scenes/dev/combat_sandbox.tscn` from the editor (F6). The interfaces
other systems build on are described in `docs/combat-foundation.md`.

## Layout

- `scenes/`  scenes, kept small and composed
- `scripts/` game logic
- `data/`    balancing values as `.tres` resources
- `assets/`  models, audio, textures (Git LFS)
- `test/`    GUT tests
- `docs/`    design documents
- `addons/gut/` GUT 9.6.1 (vendored, matches Godot 4.6.x)
