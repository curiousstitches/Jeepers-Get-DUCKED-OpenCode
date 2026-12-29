# Setup Guide

You do not need the old repo, PowerShell launch scripts or GitHub push flow. Open the ready
place, or connect Rojo if you want to edit code outside Studio. The game builds its own world,
ducks, jeeps and UI from code, so nothing needs to be placed by hand.

## 1. Fastest path: open the ready place in Roblox Studio

1. Install Roblox Studio from https://create.roblox.com/.
2. Start Studio, sign in, then choose **File > Open from File**.
3. Pick `build/JeepersGetDucked.rbxlx` in this folder.
4. Press **Play** (F5). Wait a moment while the server builds the maps and the loading screen
   clears.

You should spawn in Pond Park with 100 coins, a Sunny Pond Quacker and the Rust Bucket jeep.
Walk to the egg stand and press **E** to hatch a Pond Egg, hit a picnic crate, race at a Race
Board, and check the sidebar tabs: Shop, Eggs, Race, Pets, Index, Maps, Upgrades, Garage, Goals,
Settings. On a phone the sidebar becomes a 2-column grid and buttons grow to touch size.

`GameConfig.DEV_MODE = true` by default. In this mode the Shop buttons say **TEST BUY** and give
the product or pass for free. Nothing charges Robux in test mode.

**Important:** the built place is generated from `src/`. If you edit scripts in Studio and later
run `rojo build`, Studio edits are overwritten. For lasting code changes, edit files in `src/`
and rebuild or use Rojo sync. Changes to `GameConfig.lua` need a rebuild (or a Rojo sync).

## 2. Rojo path (code editing and syncing)

The project keeps the original folder mapping in `default.project.json`:

| Source folder | Roblox location |
| --- | --- |
| `src/shared` | `ReplicatedStorage/Shared` |
| `src/server` | `ServerScriptService` |
| `src/client` | `StarterPlayer/StarterPlayerScripts` |

`Service` scripts use the Rojo suffix `.server.lua` (for example `Bootstrap.server.lua`), client
scripts use `.client.lua` (`Main.client.lua`), and everything else is a ModuleScript (`.lua`).

1. Install **Rokit** from https://github.com/rojo-rbx/rokit/releases (or install Rojo 7.5.1
   directly from https://rojo.roblox.com/).
2. In this folder, run `rokit install`. It reads `rokit.toml` and installs Rojo 7.5.1.
3. Run `rojo serve`. Leave the terminal open.
4. In Studio, install the **Rojo** plugin from the Creator Store (by rojo-rbx). Open your place
   or a blank baseplate, open the Rojo plugin, and click **Connect**. The plugin uses
   `localhost:34872` by default.
5. Edit files in `src/`. Studio updates when you save.

To make a fresh place file after changes:

```bash
rojo build -o build/JeepersGetDucked.rbxlx default.project.json
```

Rebuild `build/JeepersGetDucked.rbxlx` after every code or config change before you share or
publish the place file.

## 3. Make saving work in Studio and live

Saving uses Roblox DataStore (`JeepersGetDucked_Profiles_v1`). Profiles also fall back to
in-memory data when DataStore is not available (for example in an unpublished place or a
Studio session without API access). Memory data is lost when the server stops, and a yellow
Studio warning may show.

To use real DataStore saving:

1. Publish the place to your account or group first (section 6).
2. In Studio, open **Home > Game Settings > Security** and turn on **Enable Studio Access to
   API Services**.
3. Press Play again. Now a rejoining player should keep coins, ducks, jeeps, upgrades, map
   unlocks, wins, milestones, pass ownership, settings, daily streak, quest progress and
   achievements. The top-times boards use a second DataStore (`JeepersGetDucked_RaceTimes_v1`);
   in Studio without API access both stores fall back to memory for that session.

## 4. Open the client and test the loop

In Studio, single-player Play is enough for most checks:

- **Hatch:** stand at the glowing Egg Stand and press E, or open **Eggs** and click **HATCH** on
  a coin egg you can afford. The hatch window shows the duck, rarity and "NEW" if it is a first
  find. Use **x3** or **x10** on the current map egg or the Race Egg to open several at once;
  the batch cost is the egg cost times the count and all results show in one grid.
- **Auto-hatch and QoL:** with the Auto-Hatch pass the HUD shows an AUTO-HATCH toggle. The HUD
  also has an EQUIP BEST shortcut. **Pets** tab: sort (SORT button), filter by RARITY, FAMILY or
  FINISH, equip, unequip and Equip Best.
- **Breakables:** walk to a crate and press E. Each hit lowers the bar by your hit power. Some
  blocks are bigger and tougher (Strong), and teal blocks are Lucky Blocks: they pay 3x coins
  or drop a duck. Watch for CRIT! popups and the COMBO chip at the bottom of the screen.
- **Pets:** **Pets** tab: equip, unequip and Equip Best. **Garage** tab: buy and equip jeeps.
- **Upgrades and rebirth:** **Upgrades** tab shows your rebirth tier card, discounted upgrade
  costs and the next tier. There are 25 rebirth levels and 8 tiers. Do not edit the live
  DataStore by hand; use a new test server or an unused place to reset.
- **Maps:** **Maps** tab. Unlock Bubble Bay for 2,500 coins that you earn in Pond Park, or use
  TEST BUY coin packs while `DEV_MODE` is true. Each map has 4 Race Boards in a row.
- **Race:** press E at a Race Board or open **Race**, pick one of the 4 tabs (Duck Dash, Pond
  Sprint, Long Rally, Jeep Rally) and click **START RACE**. Tap **BOOST** (or hold it in Hold
  mode) or press Space. Placement, coins, tokens and your time appear at the end. The TOP
  TIMES card lists the best 5 times for that map and race type. Jeep Rally needs an equipped
  jeep. The race has a 20-second cooldown.
- **Events:** wait in a server for about 90 seconds. One event starts and is announced in chat
  and on the HUD banner with a timer (Golden Duck, Coin Rush x2 or Jeep Rush x3 race prizes).
  Golden Ducks spawn at x 17, z -16 from the center of each map. Break one with the prompt.
- **Goals:** open **Goals** for the DAILY REWARD tab (claim once per UTC day, 7-day loop),
  DAILY QUESTS (3 per UTC day, progress counts by itself) and ACHIEVEMENTS (14 lifetime goals).
  The HUD shows a CLAIM DAILY! button when a daily reward is ready.
- **Settings:** open **Settings** to change music volume, sound volume, camera view
  (Close/Normal/Wide), boost control (Tap/Hold), camera shake and reduced effects. Changes save
  to the profile.
- **Shop in test mode:** **Shop** tab shows a yellow TEST MODE banner. TEST BUY on coin packs
  adds coins, TEST BUY on paid eggs opens them (or grants fallback coins if the account is
  restricted), and TEST BUY on passes unlocks them for the session/profile. The **ODDS** button
  on each paid egg shows the exact outcome list. The Game Passes tab lists 20 passes: 14 perk
  passes and 6 redeemable passes (Quack Starter Pack, Coin Vault, Legendary/Mythic/Huge Pet and
  Egg Party). TEST BUY a redeemable pass, then press its green **REDEEM** button. The reward is
  granted once, the button changes to REDEEMED, and a second click is refused. Rejoin and confirm
  it stays REDEEMED.

Use **Test > Local Server** with 2 players to check two players in one server (each can race
and build separately). Local Server uses one Roblox account, so real purchase and PolicyService
checks need a published test place and a second account.

## 5. Add your Roblox IDs (passes and products)

All IDs are `0` until you create the items. The `price` values in `GameConfig.lua` are display
labels only. The real charge is set on the item in the Roblox Creator Hub.

1. In the Creator Hub, open **Creations**, select your experience, then open **Monetization**
   and go to **Passes** and **Developer Products**.
2. Create each game pass with the exact name and price from this table, then put its **Pass ID**
   into `src/shared/GameConfig.lua` in `GameConfig.Passes[key].id`.

   | Config key | Name | Display price | Type |
   | --- | --- | --- | --- |
   | `vip` | VIP Duck Pass | 399 | Perk |
   | `double_coins` | Double Coins | 249 | Perk |
   | `speed` | Speedy Duck | 99 | Perk |
   | `crit_luck` | Lucky Quack | 199 | Perk |
   | `combo_master` | Combo Quacker | 179 | Perk |
   | `lucky_block` | Lucky Block Fan | 199 | Perk |
   | `big_backpack` | Big Backpack | 249 | Perk |
   | `upgrade_saver` | Handy Duck | 249 | Perk |
   | `race_pro` | Race Pro | 249 | Perk |
   | `token_magnet` | Token Magnet | 149 | Perk |
   | `quest_bonus` | Goal Getter | 149 | Perk |
   | `golden_touch` | Golden Touch | 199 | Perk |
   | `auto_hatch` | Auto-Hatch | 149 | Perk |
   | `golden_jeep` | Golden Jeep | 299 | Perk |
   | `starter_pack` | Quack Starter Pack | 99 | Redeem |
   | `coin_vault` | Coin Vault Pass | 599 | Redeem |
   | `pet_legendary` | Legendary Pet Pass | 199 | Redeem |
   | `pet_mythic` | Mythic Pet Pass | 399 | Redeem |
   | `pet_huge` | Huge Pet Pass | 799 | Redeem |
   | `egg_party` | Egg Party Pass | 349 | Redeem |

   Perk passes work as soon as they are owned. Redeem passes give a one-time fixed reward
   (pets, coins or tokens) through the REDEEM button in Shop > Game Passes. The full reward
   list is in [DESIGN.md](DESIGN.md) section 10 and on each Shop card. Name the pet passes
   exactly as listed so the reward text and the card blurb match.

3. Create each developer product with the exact name and price from this table, then put its
   **Product ID** into `src/shared/GameConfig.lua` in `GameConfig.Products[key].id`.

   | Config key | Name | Display price | Grants |
   | --- | --- | --- | --- |
   | `coins_1000` | Pocket of Coins | 25 | +1,000 coins |
   | `coins_5000` | Bucket of Coins | 99 | +5,000 coins |
   | `coins_25000` | Truck of Coins | 399 | +25,000 coins |
   | `coins_100000` | Mountain of Coins | 1,299 | +100,000 coins |
   | `egg_lucky` | Lucky Egg | 49 | 1 listed Lucky Egg roll |
   | `egg_epic` | Epic Egg | 199 | 1 listed Epic Egg roll |
   | `egg_huge` | Huge Egg | 799 | 1 listed Huge Egg roll |

4. If the price you can set in the Creator Hub differs from the display price (for example a
   minimum price limit), change the `price` value in `GameConfig.lua` so the UI shows the true
   price. Gold prices display on the button as `R$ price`. Never let the button show a price
   that differs from the real Roblox charge.
5. Set `GameConfig.DEV_MODE = false`, run the config check and rebuild the place, then publish.

Paid eggs also need the item names to match the odds shown in the game: Lucky Egg, Epic Egg and
Huge Egg. The exact outcome lists are in [DESIGN.md](DESIGN.md) section 6 and in the in-game
ODDS window.

## 6. Publish the game

1. Set `GameConfig.DEV_MODE = false` in `src/shared/GameConfig.lua`. This turns off free TEST BUY
   and makes the server refuse test purchases.
2. Run the checks and rebuild (section 8). Do not publish the built file with DEV_MODE true.
3. In Studio, use **File > Publish to Roblox As...**, pick your account or group, and create a
   new experience named **Jeepers Get Ducked**. Use the same name as the game.
4. In **Home > Game Settings**:
   - **Security:** turn on **Enable Studio Access to API Services** if you want Studio saving.
   - **Permissions:** set who can play. Use **Private/Unlisted** while you test, then open it.
   - **Basic Info:** add a description, genre and devices (phone, tablet, computer).
5. Open the experience page on Roblox and set the **game icon** and **thumbnails**. Plan a
   512x512 icon. These are uploaded as images in the Creator Hub and must pass moderation.
6. Join the published place from the Roblox app with your own account. Test the loop, check
   **Server** output in Studio (View > Output) for DataStore warnings, and do one small real
   purchase test for a game pass and a developer product. Real purchases use real Robux.
7. Test with a second account for PolicyService (restricted accounts should not see paid eggs
   but should still be able to use coins, Race Eggs, free eggs and coin packs).
8. Only after all that, make the experience public and share it.

**Do not** copy the old repo's launcher scripts, tokens or old shop IDs. Only use IDs from your
own experience.

## 7. Manual Studio asset polish list

The game runs without these; all visuals are built from parts. Add assets only after the game
plays well. Only use assets you made or have a license to use. Do not copy from other games.

| Asset | Why | Where to change it |
| --- | --- | --- |
| Duck meshes / better duck model | The part-built ducks use body, beak, wings, accessory shapes and finish material. A proper mesh makes all 1,020 look better. | `src/client/Visuals.lua` (`buildDuck`), or replace the viewport model in the hatch window. |
| Jeep meshes (8) | Part-built jeeps with wheels, roll bar and accent stripes. | `src/client/Visuals.lua` (`buildJeep`). |
| Map props and skyboxes | Pond reeds and lilies, beach umbrellas, rally tires and mud, neon signs, cosmic rocks and stars. | `src/server/MapService.lua` (`buildMap` themes). |
| Egg stand art (9 eggs) | Each stand currently uses a colored egg shape and a sign. | `src/server/MapService.lua` (egg stands). |
| UI icons (optional) | Small images for coins, tokens, eggs, jeeps, passes and products. | `src/client/Main.client.lua`, `src/client/Theme.lua`. Text labels work now. |
| Duck thumbnails (optional) | The Index and Pets cards use a rarity colour swatch and text; the hatch window shows a real-time 3D duck viewport. You can add rendered duck images to the cards for a richer look and faster cards. | `src/client/Main.client.lua` (pets and index card builders, hatch window), `src/client/Visuals.lua`. |
| Sound effects | Optional sounds for clicks, hatching, breaks, coins, crits, race countdown, go, win and errors. The game already calls `playSound(name)` and skips blank IDs. | Paste owned audio IDs into `src/shared/AssetIds.lua`: `Click`, `Equip`, `Hatch`, `Break`, `Coin`, `RaceCountdown`, `RaceGo`, `RaceWin`, `Error`. |
| Music loop | Optional background music loop. It plays when `AssetIds.Sounds.Music` is set and is scaled by the Music Volume setting. | Paste an owned audio ID into `AssetIds.Sounds.Music` in `src/shared/AssetIds.lua`. |
| Game icon and thumbnails | 512x512 icon, 16:9 thumbnails for the game page. | Roblox Creator Hub, after first publish. |
| Pass and product icons | Shown on Roblox purchase prompts and Creator Hub listings. | Creator Hub when creating each pass/product. |
| Badges / achievements (optional) | Not built in v1. Add only if you want them. | Creator Hub. |

Notes on uploads:

- Images, meshes and audio go through Creator Hub uploads and moderation. Upload fees and
  limits can apply; check the current rules in Creator Hub.
- Audio has rights and privacy rules. Only upload audio you made or that you have permission to
  use in your experience. Do not upload songs or sounds from other games.
- Use Roblox's official asset tools and keep the license for any asset you buy or download.
- Keep names kid-safe and free of other games' trademarks.

## 8. After changing balance or content

1. Edit `src/shared/GameConfig.lua` (prices, odds, maps, jeeps, passes, products, IDs, rebirth
   tiers, race types, events, daily rewards, quests, achievements, settings).
2. Run `luau tools/check_config.luau`. Fix any failed checks. Egg weights must sum to 1000,
   paid egg outcomes must sum to 100, rebirth tiers must be ordered and the top tier's
   `minRebirths` must equal `Rebirth.maxLevel`, and breakable mixes must use valid kinds.
3. Run `luau tools/check_layout.luau` to confirm the layout math still fits desktop, tablet and
   phone screens.
4. Parse check and rebuild:

   ```bash
   for f in src/shared/*.lua src/server/*.lua src/client/*.lua tools/*.luau; do
     luau-compile --only-parse "$f" || exit 1
   done
   rojo build -o build/JeepersGetDucked.rbxlx default.project.json
   ```

5. Update `docs/DESIGN.md` if you changed any number that is listed there.
5. The config check expects 1,020 ducks and the Index milestone at 1,020. If you add or remove
   ducks, update `tools/check_config.luau`, the Index milestone in `GameConfig.lua`, and the
   doc tables together.

## 9. Troubleshooting

| Problem | Fix |
| --- | --- |
| Studio says "not enough coins" right away | Starter profile has 100 coins and Pond Egg costs 250. Break a few picnic crates, or enable TEST BUY in DEV_MODE. |
| Saving does not stick in Studio | Publish the place, turn on **Enable Studio Access to API Services**, then Play again. Without it the game uses memory-only data. |
| A race, egg, breakable or map action is refused | Races block map travel, hatching, hitting breakables and rebirth while a race is active. Wait for the race to finish and the 20-second cooldown. |
| Paid Eggs tab says "Paid random eggs are not available" | PolicyService says this account or region cannot buy paid random items. This is expected. Free coin eggs and Race Eggs still work. |
| Shop buttons say NOT SET UP | `DEV_MODE` is false and the pass/product ID is still 0. Add the ID from Creator Hub and rebuild. |
| TEST BUY shows in a published game | `DEV_MODE` is still true. Set it to false, rebuild and publish again right away. |
| Paid egg purchase succeeded but no egg appeared | If the account is restricted, the server grants fallback coins instead (Lucky 1,500, Epic 6,000, Huge 25,000). Check the notice and the coin total. |
| Rojo plugin will not connect | Make sure `rojo serve` is running in this folder and the plugin points to `localhost:34872`. Reinstall Rojo 7.5.1 if the versions differ. |
| Changes in Studio disappeared after `rojo build` | The place file is generated from `src/`. Make script changes in `src/` (or connect the Rojo plugin) instead of editing the generated place directly. |
| Top times are empty after a new server | The leaderboard DataStore needs a published place with API access enabled. In Studio without API access times last only for that session. Only real finishes (crossing the line) set a time; placing by timeout does not. |
| Jeep Rally says NEED JEEP | Equip a jeep in the Garage. Any jeep works, including the starter Rust Bucket. |
| Hold boost does not fire | Set BOOST CONTROL to Hold in Settings, then press and hold the big race button. In Tap mode each press gives one boost. |
| Daily reward or quests look reset | They reset on the UTC day. The streak resets to Day 1 if a UTC day is missed. |
| No events during a quick test | The first event starts 90 s after the server starts, then events are separated by a 150 s gap. Wait for the HUD banner or the chat [EVENT] message. |
