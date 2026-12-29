# Jeepers Get Ducked

A duck-collecting, crate-smashing, jeep-racing pet simulator prototype for Roblox.

**Tagline:** Hatch. Smash. Race. Rule the pond.

Built from scratch in Luau with a Rojo project and a ready-to-open Roblox place file. The
project lives at https://github.com/curiousstitches/Jeepers-Get-DUCKED-OpenCode. The earlier
Ducky prototype is kept on the `archive/ducky-v1.5` and `archive/ducky-prev` branches and was
used only as a reference for its Rojo folder mapping, remote-folder idea, memory-mode saving
idea and shop-ID config idea. No old code or assets were copied.

## Start here

1. Open `build/JeepersGetDucked.rbxlx` in Roblox Studio (File > Open from File).
2. Press **Play** (F5). The game builds all 5 maps, ducks, jeeps, breakables, races and UI by
   script, so there is nothing to place by hand.
3. Read [docs/SETUP.md](docs/SETUP.md) for the full steps, test tips and how to publish.

`GameConfig.DEV_MODE = true` by default, so every shop button gives its item for free in Studio.
Set it to `false` before you publish. See [docs/OWNER_CHECKLIST.md](docs/OWNER_CHECKLIST.md).

## What is in the game

- **1,020 collectible ducks:** 20 families x 12 colorways x 4 finishes (960), plus 60 Huge ducks.
- **5 zones in one place:** Pond Park, Bubble Bay, Mud Rally, Neon Speedway, Cosmic Pond.
- **Eggs:** 5 coin eggs, 1 race-token egg, and 3 Robux eggs with listed odds.
- **Jeeps:** 8 jeeps with speed and coin bonuses.
- **Breakables:** 10-12 per map: normal crates, tougher Strong blocks and Lucky Blocks. Crits (8% base, x2.5), a combo counter (up to x10, +4% each step in a 6 s window) and Lucky Blocks that pay 3x coins or drop a duck from the map egg pool.
- **Duck races:** 4 race types per map (Duck Dash 100, Pond Sprint 60, Long Rally 180, Jeep Rally 110 jeep-only), each with its own board, rewards and a top-5 top-times leaderboard. Solo vs 3 computer rivals. Tap or hold to boost.
- **Timed world events:** one at a time on a server timer: Golden Duck on every map, Coin Rush (x2 coins) and Jeep Rush (x3 race prizes). Announced in chat and on the HUD.
- **Goals:** 7-day daily login streak, 3 daily quests from a pool of 12, and 14 lifetime achievements. All pay coins and race tokens.
- **Progression:** coin upgrades, index milestones (25 to 1,020 ducks), and 8 rebirth tiers with real bonuses (hit, coins, crit, speed, tokens, lucky blocks, upgrade discount, Golden Duck bonus and starter upgrades).
- **Hatch and pet QoL:** auto-hatch, open 3 or 10 eggs at once, quick Equip Best, and inventory sort plus filters by rarity, family and finish.
- **Settings:** music and sound volume, camera view (Close/Normal/Wide), camera shake, boost control (Tap/Hold) and a reduced effects toggle. Saved per profile.
- **Mobile-first UI:** touch targets at least 40 px on phones, safe-area insets, a logical canvas that scales to the screen, a 2-column sidebar on phones and a wrapping layout for cards.
- **Shop:** 20 game passes (14 permanent perk passes and 6 one-time redeemable reward passes with fixed, listed pets, coins or race tokens) and 7 developer products (coin packs and eggs), with test mode built in.
- **Saving:** DataStore with a per-player lock, memory fallback in Studio, and safe receipt handling. Settings, daily streak, quests, achievements and redeemed pass rewards are saved in the profile (ProfileVersion 3).

## Folder map

| Path | What it is |
| --- | --- |
| `default.project.json` | Rojo mapping. `src/shared` -> `ReplicatedStorage/Shared`, `src/server` -> `ServerScriptService`, `src/client` -> `StarterPlayer/StarterPlayerScripts`. |
| `rokit.toml` | Pins Rojo 7.5.1 for Rokit. |
| `src/shared/` | `GameConfig.lua` (all balance, prices, Roblox IDs), `DuckCatalog.lua`, `Formulas.lua`, `Goals.lua` (daily, quests, achievements), `Layout.lua` (responsive layout math), `Util.lua`, `AssetIds.lua`. |
| `src/server/` | `Bootstrap.server.lua` plus services for profiles, eggs, pets, jeeps, index, progression, maps, breakables, races, shop, auto-hatch, `EventService` (world events), `GoalsService` (daily/quests/achievements), `SettingsService` and `LeaderboardService` (top times). |
| `src/client/` | `Main.client.lua` (all UI and input), `Theme.lua`, `Visuals.lua` (part-built ducks and jeeps). |
| `tools/check_config.luau` | Standalone Luau check for catalog counts, odds, price links, tiers, events, race types, goals and settings. |
| `tools/check_layout.luau` | Standalone Luau check for the responsive layout math on desktop, tablet and phone sizes. |
| `build/JeepersGetDucked.rbxlx` | Ready place built by Rojo. |
| `docs/` | Design, setup and owner checklist. |

## Run the checks

```bash
# 1. Config and catalog check (standalone Luau, no Roblox needed)
luau tools/check_config.luau

# 2. Layout check (desktop, tablet and phone sizes)
luau tools/check_layout.luau

# 3. Parse every script
for f in src/shared/*.lua src/server/*.lua src/client/*.lua tools/*.luau; do
  luau-compile --only-parse "$f" || exit 1
done

# 4. Rebuild the place (Rojo 7.5.1)
rojo build -o build/JeepersGetDucked.rbxlx default.project.json
```

## Docs

- [Design](docs/DESIGN.md): loop, maps, rarity, eggs and full odds, jeeps, upgrades, races, monetization and payout notes.
- [Setup](docs/SETUP.md): open or sync the project, set Roblox IDs, test, publish, manual asset list.
- [Owner checklist](docs/OWNER_CHECKLIST.md): Roblox account, passes/products, publishing, payouts, safety and name check.
- [Chat summary](docs/CHAT_SUMMARY.md): what was built in this chat, current values, checks and git state.

## What was checked, and what was not

Checked here: the config check passes (1,020 ducks, 15,169 assertions, all odds, prices, tiers,
race types, events, goals, passes and settings linked), the layout check passes (14 screen cases, 456
assertions, from tiny phones to desktop), every script parses with the Luau compiler, and Rojo
7.5.1 builds the place with the expected script classes and names.

Not checked here: Roblox Studio playtesting, DataStore saving against live Roblox servers (including
the top-times store), chat announcements, real Robux purchases, PolicyService responses, audio, and
how the 3D world and UI look on screen or on a real phone. Those need Roblox Studio, a published
test place or a device.
