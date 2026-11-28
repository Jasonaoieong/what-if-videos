# Clean the Hay! — Bedroom prototype

## Run it
1. Install Rokit, then Rojo: `rokit add rojo-rbx/rojo`
2. Install the Rojo plugin in Roblox Studio (Plugins → Manage Plugins, or `rojo plugin install`).
3. In this folder: `rojo serve`
4. Studio: open a new Baseplate, Rojo plugin → Connect, press Play.
5. For saving to work in Studio: Game Settings → Security → Enable Studio Access to API Services.

Or build a place file: `rojo build -o CleanTheHay.rbxlx` and open it.

## Controls
- PC: hold left-click on hay, or hold **F** (auto-aims nearest hay).
- Mobile: hold the big **COLLECT** button.
- Walk to the **SELL HAY** basket to auto-sell. Talk to **Hayley** or press **SHOP** to upgrade.

## Files
| File | Job |
|---|---|
| `src/shared/Config.lua` | All prices, tools, bags, sounds. Tune here. |
| `src/server/Main.server.lua` | Remotes, collect/sell/buy validation, map complete, saving loop |
| `src/server/HayGrid.lua` | Hay data: clumps per 2×2 floor cell |
| `src/server/MapBuilder.lua` | Builds the Bedroom, basket, shopkeeper from code |
| `src/server/DataService.lua` | DataStore save/load (swap to ProfileStore before launch) |
| `src/client/HayRenderer.lua` | Draws hay locally with pooled parts, collapse + reveal FX |
| `src/client/UI.lua` | HUD, shop, popups, toasts |
| `src/client/Effects.lua` | Particles, sounds, camera punch |
| `src/client/Main.client.lua` | Input, auto-aim, auto-sell, event reactions |

## Next to swap in
- Real sound IDs in `Config.Sounds` (rustle, scoop, cha-ching, reveal chime).
- A hay MeshPart instead of block parts in `HayRenderer.getPart`.
- Tool models + swing animations.
