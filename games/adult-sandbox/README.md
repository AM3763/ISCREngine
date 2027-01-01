# ISCR Adult Sandbox

Player-facing 18+ sandbox. Worlds are native `.iscworld.json` files.

## Run

Godot 4.8+ (standard build, no .NET required):

```bash
godot --path games/adult-sandbox
```

From the repository root.

## Flow

1. Confirm you are 18+ and press **Play**.
2. Create an adult character: face, body sizes, and sex-specific anatomy.
3. Set NPC count, sex mix, and approximate sizes.
4. Generate the world and walk among the adult NPCs.

WASD to move, mouse to look, Space to jump, E or click to inspect an adult NPC, Esc to return to the menu.

The menu can also load the last generated world or the bundled starter `.iscworld.json`.

This repository does not yet contain the ISCREngine runtime, studio, Lua host, or a published world API. The sandbox player loads native `.iscworld.json` directly. Schema: `schema/iscworld.schema.json`.

## Age rules

- Minimum age is 18.
- Height stays in an adult range.
- There is no child, teen, or childlike body option.
