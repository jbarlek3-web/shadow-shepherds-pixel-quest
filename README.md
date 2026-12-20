# Shadow Shepherds: Backyard Quest (Pixel edition)

A Mario-style pixel-art platformer starring **Sniper** and **Keeley**, two German Shepherds.
Built with Godot 4.8. Runs on desktop and as an installable mobile web app (PWA).

**Play:** https://jbarlek3-web.github.io/shadow-shepherds-pixel-quest/

## The dogs
- **Sniper**: fast, double jump, *Shadow Dash* (invincible burst).
- **Keeley**: big jump, *Sonic Bark*, ground pound, smashes bricks.
- Swap between them any time.

## Stages
1. Backyard Meadow · 2. Midnight Rooftops · 3. Puppy Park · 4. Mailman's Junkyard (boss: The Mailman)
5. Kitchen Chaos · 6. Laundry Day (boss: Vac-3000) · 7. Sewer Run (boss: Rat King)
8. Snowy Peaks (boss: Yeti) · 9. Howling Woods (boss: Dire Wolf) · 10. The Shadow's Lair (final boss: The Shadow)

Each stage hides three golden J3B dog tags.

## Controls
| | Keyboard | Touch |
|---|---|---|
| Move | A/D, arrows | left/right pads |
| Jump (hold for higher) | Space, W, Z | JUMP |
| Ability (dash / bark) | X, J, Shift | DASH / BARK |
| Ground pound (Keeley) | Down in the air | down pad |
| Swap dogs | Tab, E | SWAP |
| Pause | Esc, P | pause button |

On phones, touch controls appear automatically. Portrait and landscape are both supported.
To install it, use your browser's "Add to Home Screen".

## Development
- Open the folder in Godot 4.8.
- Headless test of every stage and boss: `godot --headless --path . --fixed-fps 60 -- --autotest`
  - Add `--traverse` to make the autopilot damage-proof, which tests layout only.
- Screenshot tour: `godot --path . -- --shots=<dir>`
  - `--touch` shows the touch controls.
  - `--only=<stage>` captures a single stage.
- Re-bake the music after changing songs: `godot --headless --path . -- --bake-music`
- Web export: `godot --headless --path . --export-release "Web" build/web/index.html`
