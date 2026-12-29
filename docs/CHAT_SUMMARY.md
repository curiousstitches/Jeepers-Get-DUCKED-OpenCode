# Chat Summary: Jeepers Get Ducked

This file records what was built and changed in this chat, so the work can be picked up
from any computer. It matches the code, docs and build in this repository.

## 1. What the project is

**Jeepers Get Ducked** is a kid-safe Roblox pet-simulator prototype. Players hatch ducks from
eggs, break crates and boulders for coins, upgrade their hit power, coins and speed, rebirth,
unlock 5 map zones, buy and equip jeeps, and race solo against three computer rivals. The whole
world, the ducks, jeeps, UI and effects are built from Roblox parts at runtime by code. No
uploaded assets are needed. The place file is `build/JeepersGetDucked.rbxlx`, built with Rojo
7.5.1 from `src/`.

- 1,020 ducks (960 regular + 60 Huge), 7 rarities, 5 maps, 9 eggs (5 coin, 1 token, 3 Robux
  with listed odds), 8 jeeps, 25 rebirth levels in 8 tiers, 4 race types per map with a top-5
  time board per map and type, 3 timed world events, daily streak, daily quests, 14
  achievements, settings, and a mobile-first UI.
- Pure logic lives in `src/shared/` (`GameConfig`, `DuckCatalog`, `Formulas`, `Goals`,
  `Layout`, `Util`, `AssetIds`). Server services are in `src/server/`. All UI and input is in
  `src/client/Main.client.lua`, with `Theme.lua` and `Visuals.lua`.

## 2. What happened in this chat

### 2.1 Base prototype

The chat opened with a working prototype of the game (maps, eggs, ducks, jeeps, upgrades,
rebirth, races, shop, save data, docs and a check script). A latent bug was fixed: added the
missing `Profiles.TrySpendCoins`, used by egg hatches and upgrades.

### 2.2 First big ask: 8 groups of extra features

The user asked to "go all out in the first build". These 8 groups were added, wired into real
systems, config, save fields, UI and checks:

1. **Timed events** (`EventService`): one event at a time on a server timer. Cycle order
   Golden Duck -> Coin Rush (x2 coins) -> Jeep Rush (x3 race prizes). First event after 90 s,
   150 s gap, durations 120/90/120 s. Announced in chat as `[EVENT] ...` and on a HUD banner
   with countdown. Golden Ducks spawn on every map for 120 s.
2. **Race types** (`RaceService`, `LeaderboardService`): `classic` Duck Dash (100, x1.0),
   `sprint` Pond Sprint (60, x0.55), `rally` Long Rally (180, x2.2), `jeep_only` Jeep Rally
   (110, x1.7, needs a jeep). Each map has 4 race boards. Each map + type has its own top-5
   time board in DataStore `JeepersGetDucked_RaceTimes_v1` (memory fallback in Studio).
3. **Goals** (`Goals.lua`, `GoalsService`): 7-day daily streak (500 .. 12,000 coins, up to 5
   tokens), 3 daily quests from a pool of 12 (UTC day, seeded by user ID and date), 14 lifetime
   achievements. All pay coins and race tokens.
4. **Hatch and pet QoL**: auto-hatch (via pass), open 3 or 10 eggs in one batch, quick
   Equip Best, inventory sort and filters by rarity, family and finish.
5. **Rebirth tiers**: 8 tiers at 0/1/3/6/10/15/20/25 rebirths with hit, coin, crit, speed,
   token, Lucky Block, upgrade discount, Golden Duck and starter-upgrade bonuses. Cost
   `100000 * 1.6 ^ rebirths`, `maxLevel = 25`.
6. **Breakables**: normal, Strong (hp x2.2, coins x2.5) and Lucky Blocks (hp x0.8). Combo
   counter (6 s window, +4% per step, x10 max), crits (8% base, x2.5), Lucky Blocks pay 3x
   coins or drop a duck from the map egg pool (10% base).
7. **Settings**: music volume, sound volume, camera view (Close 62 / Normal 70 / Wide 82),
   camera shake, Tap/Hold boost, reduced effects. Saved in the profile.
8. **Mobile-first layout** (`Layout.lua`): logical canvas 1280x720 desktop, 960x660 tablet,
   860x500 phone; scale clamp 0.4-1.6; safe-area insets; 2-column sidebar and 40 px minimum
   touch targets on phones. Offline layout check covers 14 screen cases.

`ProfileVersion` became 2 at that point (old profiles are normalized on load).

### 2.3 Second ask: 20 game passes and a redeem flow

The user asked how many game passes there were (5), then asked for at least 20 different,
well-thought-out passes, with redeemables such as special pets and eggs.

Result: **20 passes** in `GameConfig.Passes` / `GameConfig.PassOrder`, with tuning numbers in
`GameConfig.PassPerks` and applied in `Stats.compute`.

**Perk passes (14, permanent, work at once):**

| Key | Name | Price | Effect |
| --- | --- | --- | --- |
| `vip` | VIP Duck Pass | 399 | +25% coins, +2 duck slots, VIP tag |
| `double_coins` | Double Coins | 249 | x2 coins (multiplies with VIP) |
| `speed` | Speedy Duck | 99 | +20% walk and race speed |
| `crit_luck` | Lucky Quack | 199 | +7% crit chance |
| `combo_master` | Combo Quacker | 179 | +3 s combo window, +5 max combo |
| `lucky_block` | Lucky Block Fan | 199 | Lucky Blocks: +5% duck chance, x1.5 coins |
| `big_backpack` | Big Backpack | 249 | +3 duck slots |
| `upgrade_saver` | Handy Duck | 249 | upgrades cost 15% less, capped at 50% off with tiers |
| `race_pro` | Race Pro | 249 | +20% race speed, races only |
| `token_magnet` | Token Magnet | 149 | +50% race tokens, rounded down, at least 1 |
| `quest_bonus` | Goal Getter | 149 | +50% goal coins (daily, quests, achievements) |
| `golden_touch` | Golden Touch | 199 | x2 Golden Duck coins, stacks with the tier bonus |
| `auto_hatch` | Auto-Hatch | 149 | opens the current map egg every 5 s while you can pay |
| `golden_jeep` | Golden Jeep | 299 | Golden Jeep (+30% speed, +20% coins) |

**Redeemable passes (6, one-time fixed reward, claim with REDEEM in Shop > Game Passes):**

| Key | Name | Price | Fixed reward |
| --- | --- | --- | --- |
| `starter_pack` | Quack Starter Pack | 99 | 5,000 coins, 5 race tokens, Midnight Pond Quacker (Rare) |
| `coin_vault` | Coin Vault Pass | 599 | 50,000 coins |
| `pet_legendary` | Legendary Pet Pass | 199 | Rainbow Star Sprinter (Legendary) |
| `pet_mythic` | Mythic Pet Pass | 399 | Rainbow Golden Cosmic Quacker (Mythic) |
| `pet_huge` | Huge Pet Pass | 799 | Huge Galaxy Cosmic Quacker (Huge) |
| `egg_party` | Egg Party Pass | 349 | Rainbow Pond Quacker, Rainbow Star Sprinter, Rainbow Cosmic Quacker (3 Legendary pets) |

**Redeem flow:**
- `GameConfig.Passes[key]` for a redeem pass has `redeem = true` and `reward = { coins, tokens,
  ducks, eggName }`. Perk passes have no reward table.
- Client Shop > Game Passes shows 20 cards. Owned redeem pass with no claim yet shows a green
  **REDEEM** button. Claimed shows **REDEEMED**.
- `ShopService.RedeemPass(player, key)` (request action `RedeemPass`) checks that the player
  owns the pass and has not claimed it, then grants the fixed reward once. Coins and tokens go
  to the profile. Pets are added by `EggService.GrantPassDuck`, which adds to inventory and
  index, auto-equips when a slot is free, and fires the normal `HatchResult` reveal with
  source `"pass"` and the configured `eggName` (client text: "Redeemed from your <eggName>").
  The claim is saved in `profile.redeemedPasses[key] = true`. A second click is refused, also
  after a rejoin.
- Rewards are fixed and listed before purchase, so they are not paid random items. The paid
  random egg rules still apply only to paid eggs. `egg_party` gives three listed pets, not a
  roll.
- Pass ownership refresh: checked on join, after a purchase prompt, and when the player opens
  the Shop (client sends `RefreshPasses`). A normal refresh skips a repeat check under 30 s.
  The autosave no longer re-checks pass ownership (only the paid-egg policy), because 20 passes
  would mean 20 Roblox calls per player every 2 minutes.
- All 20 pass IDs are still `0`. The owner must create them in Creator Hub and paste the IDs.
  Display prices are labels only; the real price is set in Creator Hub.

`ProfileVersion` is now 3. `redeemedPasses` was added to the default profile, the normalize
step and the `State` payload.

### 2.4 Phone to PC access and GitHub

The user wanted to open this chat on a PC and could not find the chat or a share button there.
The place file was opened in the chat's right-side panel for download. The user then asked to
upload the repository to GitHub and add this summary so they can pull it on their computer.

With the token saved as the Freebuff secret `Github` (an environment value named `Github`),
the two repos were checked: `curiousstitches/Jeepers-Get-DUCKED-` and
`curiousstitches/Jeepers-Get-DUCKED-OpenCode`. Both held the older Ducky prototype from June
2026. The OpenCode repo was the newer one (last push 6 June 2026 and a superset of the other),
so it was kept. Its old `main` was saved as branch `archive/ducky-v1.5`, and the other repo's
head was saved as branch `archive/ducky-prev`. The old `Jeepers-Get-DUCKED-` repo was then
deleted. All work from this chat was pushed to `main` of `Jeepers-Get-DUCKED-OpenCode`, which
removed the old prototype files from `main` (PowerShell and shell launch scripts, `launch-kit`,
`landing`, the empty `Ducky-v1.5` folder, old docs and old `src`).

## 3. Files changed or added in the second phase (20 passes)

- `src/shared/GameConfig.lua`: `PassPerks`, 20 `Passes`, new `PassOrder`, `ProfileVersion = 3`.
- `src/server/Stats.lua`: applies pass perks (slots, coins, speed, crit, combo, Lucky Block,
  upgrade discount, Golden Duck, race speed, token mult, goal coin mult).
- `src/server/Profiles.lua`: `redeemedPasses`, pass refresh throttle and force flag, autosave
  no longer re-checks pass ownership, `redeemedPasses` in `State`.
- `src/server/ShopService.lua`: `RedeemPass`.
- `src/server/EggService.lua`: `GrantPassDuck`.
- `src/server/RaceService.lua`: Race Pro speed and Token Magnet multiplier.
- `src/server/GoalsService.lua`: Goal Getter coin multiplier; notices show real granted values.
- `src/server/Bootstrap.server.lua`: `RedeemPass` request handler; forced refresh on hello and
  refresh request.
- `src/client/Main.client.lua`: 20-pass Shop tab with REDEEM/REDEEMED, refresh on Shop open,
  "Redeemed from your ..." source text.
- `tools/check_config.luau`: pass checks for 20 passes, unique names/order, perk keys, redeem
  rewards (pets exist in the catalog, egg names, non-empty reward), `PassPerks` ranges and caps.
- `README.md`, `docs/DESIGN.md`, `docs/SETUP.md`, `docs/OWNER_CHECKLIST.md`: updated tables,
  redeem rules, pass refresh, ProfileVersion 3, owner steps and Studio tests.
- `build/JeepersGetDucked.rbxlx`: rebuilt final place.

## 4. Checks run (latest, all pass)

```bash
luau tools/check_config.luau    # 1020 ducks, Checks run: 15169, PASS
luau tools/check_layout.luau    # Layout cases: 14, checks: 456, PASS
# parse every src/shared, src/server, src/client and tools file with luau-compile --only-parse
rojo build -o build/JeepersGetDucked.rbxlx default.project.json
```

`luau-analyze` on all `src/` files shows no warnings after filtering Roblox-global noise.

## 5. What was not verified, and what only the owner can test

No Roblox Studio or Roblox runtime is available in this workspace. These need Studio, a
published test place or a real device:

- In-engine playtest of every menu, reveal window, touch layout, safe areas and world visuals.
- Real Robux pass and product purchases, receipt handling, and pass ID setup in Creator Hub.
- DataStore saving and loading on live Roblox (including the top-times store), lock behavior,
  and that `redeemedPasses` stays claimed after a rejoin.
- PolicyService responses for restricted accounts.
- Chat `[EVENT]` messages and audio/music.
- Redeem flow and perk numbers in play (test mode is enough for most of it).

Suggested test list: `docs/OWNER_CHECKLIST.md` sections 2, 3, 5 and 6.

## 6. How to run the project

Open `build/JeepersGetDucked.rbxlx` in Roblox Studio and press Play. `DEV_MODE = true` by
default, so Shop buttons show TEST BUY and give items free. Set `DEV_MODE = false` before
publishing. To edit code, use Rojo 7.5.1 (`rojo serve`, or edit `src/` and run
`rojo build -o build/JeepersGetDucked.rbxlx default.project.json`). Setup details are in
`docs/SETUP.md`. Balance and design are in `docs/DESIGN.md`.

## 7. Git state

Remote `origin`: https://github.com/curiousstitches/Jeepers-Get-DUCKED-OpenCode.git (public).
`main` holds this project. The old Ducky prototype is kept on `archive/ducky-v1.5` and
`archive/ducky-prev`. The old `Jeepers-Get-DUCKED-` repo is deleted. Local branch:
`freebuff/147d84be6c869df5917e8bc8`.

On the PC:

```bash
git clone https://github.com/curiousstitches/Jeepers-Get-DUCKED-OpenCode.git
```

Then open `build/JeepersGetDucked.rbxlx` in Studio.
