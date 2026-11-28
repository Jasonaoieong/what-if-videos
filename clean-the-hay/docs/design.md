# Clean the Hay! — Design

**Pitch:** The whole house is buried in golden hay. Start with bare hands and a tiny bag, finish with a vacuum that clears whole rooms. Every scoop reveals clean floor.

## Tools (Config.Tools)
| Tier | Tool | Price | Area | Clumps/cell | Cooldown | Range | Max clumps/action | ~Clumps/sec |
|---|---|---|---|---|---|---|---|---|
| 1 | Bare Hands | $0 | 1 cell | 1 | 0.30 | 10 | 1 | 3 |
| 2 | Hay Grabber | $15 | 1 cell | 4 | 0.30 | 12 | 4 | 13 |
| 3 | Small Rake | $60 | 3×3 | 2 | 0.45 | 12 | 18 | 40 |
| 4 | Big Scoop | $250 | 5×5 | 3 | 0.60 | 14 | 75 | 125 |
| 5 | Pitchfork | $900 | 3×3 | 4 | 0.40 | 35 | 36 | 90 + range |
| 6 | Vacuum | $3000 | 5×5 | 1 | 0.10 | 16 | 25 | 250 |

Clump = $1, golden = $10 (3% of cells).

## Bags (Config.Bags)
8 → 20 ($12) → 45 ($45) → 90 ($140) → 200 ($450) → 500 ($1400) → 1500 ($5000) → Infinite (gamepass, later)

## Pacing check (Bedroom: 20×20 cells, ~1500 clumps, ~$1900 incl. golden)
- 0:00–0:45: hands, 8-bag, two sell trips → Grabber ($15).
- ~1:30: 20-bag. ~3:00: Rake. Bag is the bottleneck → 45-bag, 90-bag.
- ~8:00: Scoop. Room drops fast; golden hay + lost items (Teddy, Phone, Diary) pay spikes.
- ~12:00: 98% clean → +$100 banner → room regrows (prototype). Real game: Hallway unlocks.
- Vacuum lands around 25 min across Bedroom + Hallway.

## First 10 minutes (feel)
1. Spawn on the landing, wall of hay in front, Hayley waving. Nothing explained but "hold COLLECT".
2. First clump: rustle, strands fly, a patch of floor appears with a sparkle. Bag fills in 3 seconds → red BAG FULL.
3. Basket is 10 steps away: auto-sell, +$8 rises, green burst, FOV punch.
4. SHOP button glows "SHOP!" the moment Grabber is affordable. Buying = big FX + Hayley line.
5. Each tier visibly carves bigger holes; the % bar is always moving.

## Feedback list
- Hay: strand burst + dust per changed cell (max 10 per batch), squash-settle tween, shrink on clear.
- Reveal: sparkle + soft chime (throttled), clean wood shows through.
- Bag: pulse on every collect, red + shake at full, sound.
- Sell: +$ popup rising, counting cash label, cash particles, FOV punch.
- Buy: gold burst, FOV punch, Hayley voice line toast.
- Golden hay: neon gold cell, gold sparkles, "GOLDEN HAY!" toast.
- Map complete: banner, confetti, bonus.

## Standout features (build after prototype)
1. **Floor stories:** each room's floor has a hidden drawing/message that only shows once fully cleaned (screenshot moment, shareable).
2. **Hay weather:** every 20 min a hay storm refills part of the map with 3× golden hay — everyone rushes.
3. **Co-op room bounty:** clear a room with others in under X minutes → shared multiplier for 5 min.
4. **Pets that sneeze hay into your bag** — each pet has a personality animation, not just a stat.
5. **Satisfying replay:** at 100% you get a 10-second time-lapse of the room being cleaned.

## Tech
- Server: one number per 2×2 cell (`HayGrid`). Collect = position → server checks cooldown, range, bag space → lowers cells → batches changes to all clients 10×/sec.
- Client: renders cells as pooled parts in a local folder (never replicated). ~400 parts/room.
- Selling/buying fully server-side. Clients only send positions and button presses.
- Saving: DataStore now; ProfileStore before launch.

## Prototype status
Done: Bedroom, grid, 6 tools, 7 bags, selling, shop + Hayley, %, golden hay, lost items, completion, saving, mobile button, FX.
Next: real sounds, hay mesh, tool models/animations, Hallway + door unlock, ProfileStore.
