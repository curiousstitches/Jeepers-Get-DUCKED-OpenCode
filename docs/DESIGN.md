# Jeepers Get Ducked - Design Document

All numbers below match `src/shared/GameConfig.lua`. If you change the config, update this doc
and run `luau tools/check_config.luau`.

## 1. Name options

| Name | Note |
| --- | --- |
| **Jeepers Get Ducked** | **Chosen.** Says "jeeps" and "ducks" fast, and sounds like a playful dare. |
| Jeepers Creepers, Duck! | Close rhyme, more spooky than sunny. |
| Quack & Clatter Rally | Focuses on racing over collecting. |
| Pond Patrol: Jeep & Quack | Clear, but longer and less punchy. |
| Ducky Derby Garage | Derby-first feel; loses the jeep-joke energy. |

Before publishing, search the Roblox experience catalog and a trademark database for the chosen
name. This doc is not legal advice. Do not use logos, names, music or art from other games.

## 2. Audience and safety rules

- Kid-safe tone: no chat, no external links, no scary or violent content, no gambling words.
- No player trading in v1. Paid random egg results cannot be traded or sold.
- Paid random eggs show exact odds before purchase, both on the shop card and in the odds window.
-   `PolicyService` hides paid egg offers from restricted users and blocks paid egg hatching.
  They receive fallback coins instead when a purchase comes through (see section 10).
- All paid eggs and all paid-item outcomes also exist in the free egg pools.

## 3. Core loop

1. **Hatch** eggs to collect ducks. New ducks are auto-equipped if you have a free slot.
2. **Smash** breakables with your equipped ducks. Hit power is your base 5 plus Big Quack upgrades plus the power of your equipped ducks. Coins from a break use your coin multiplier.
3. **Earn coins** and spend them on eggs, upgrades, jeeps and map unlocks.
4. **Race** at the Race Board on any map for coins and race tokens. Spend tokens on the Race Egg
   and the Champion Jeep.
5. **Unlock maps** for better coin eggs, tougher breakables, bigger prizes and harder bots.
6. **Rebirth** at a high coin cost for a permanent coin bonus, then start the climb again.
7. **Complete the Index** (1,020 ducks) for milestone coin rewards.

Controls: click or tap the on-screen buttons. Walk up to the Egg Stand, a breakable or the Race
Board and press the ProximityPrompt key (E on keyboard, tap on touch). In a race, tap **BOOST**
or press Space.

Starting profile: duck `d_pond_sunny_classic` ("Sunny Pond Quacker"), 100 coins, Rust Bucket
jeep owned and equipped, 3 duck slots, 5 base hit power, 16 base walk speed, auto-hatch off.

## 4. Maps

All maps are zones in one place at z = 0, 700, 1400, 2100 and 2800. Travel with the **Maps** tab.

| # | Map | Unlock cost | Egg | Race 1st prize | Bot speed | Breakable | HP | Coins per break | Count | Respawn |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Pond Park | Free | Pond Egg | 150 | 0.90x | Picnic Crate | 24 | 10-20 | 12 | 4 s |
| 2 | Bubble Bay | 2,500 | Bubble Egg | 600 | 0.98x | Sandcastle | 80 | 45-80 | 12 | 4 s |
| 3 | Mud Rally | 20,000 | Mud Egg | 3,000 | 1.06x | Mud Boulder | 240 | 220-380 | 12 | 5 s |
| 4 | Neon Speedway | 150,000 | Neon Egg | 14,000 | 1.14x | Neon Crate | 700 | 1,000-1,700 | 12 | 5 s |
| 5 | Cosmic Pond | 1,200,000 | Cosmic Egg | 80,000 | 1.22x | Moon Rock | 1,800 | 5,500-9,000 | 10 | 6 s |

Each map has a spawn pad, an Egg Stand, 4 Race Boards (one per race type, in a row), a trail of
breakables and themed props. Map unlock costs are paid once. Travel is blocked while you are in a race.

Breakable mix: 12 breakables on maps 1-4 (6 normal, 3 strong, 3 lucky) and 10 on Cosmic Pond
(6 normal, 2 strong, 2 lucky), from `GameConfig.BreakableMixes`.

## 5. Ducks

**Catalog size:** 1,020.

- Regular: 20 families x 12 colorways x 4 finishes = 960.
- Huge: 12 families (7th through 20th) x 5 Huge colorways = 60.

Families: Pond Quacker, Puddle Paddler, Muddy Mallard, Bubble Buddy, Sunny Sailor, Trail
Trotter, Jeep Jockey, Rally Runner, Turbo Teal, Nitro Nibbles, Drift Dabbler, Splash Scout,
Pebble Waddler, Bumper Buddy, Piston Paddler, Neon Nester, Lunar Lapper, Comet Cruiser, Cosmic
Quacker, Star Sprinter.

Colorways: Sunny, Bubblegum, Lagoon, Mint (tier 1); Trail, Lilac, Cherry, Cloud (tier 2);
Midnight, Mud (tier 3); Silver (tier 4); Rainbow (tier 5, rainbow finish).

Finishes: Classic (+0), Chrome (+1), Neon (+2), Golden (+3). Rarity = colorway tier + finish
bonus, capped at Mythic. Huge ducks are a separate tier.

Regular name format: `{Colorway} {Finish if not Classic} {Family}`, for example
"Sunny Pond Quacker", "Lagoon Neon Pond Quacker". Huge format: `Huge {Colorway} {Family}`.

| Rarity | Ducks | Hit power | Coin bonus | Model scale |
| --- | --- | --- | --- | --- |
| Common | 80 | 2 | +2% | 1.00 |
| Uncommon | 160 | 4 | +5% | 1.05 |
| Rare | 200 | 8 | +12% | 1.10 |
| Epic | 220 | 18 | +30% | 1.18 |
| Legendary | 160 | 40 | +75% | 1.28 |
| Mythic | 140 | 90 | +180% | 1.40 |
| Huge | 60 | 300 | +600% | 2.05 |

Duck slots: 3 base, +2 with the VIP Duck Pass. Duplicates stack in your inventory. Equipping a
duplicate gives the same stats. "Equip Best" fills open slots with your strongest ducks.

Coin multiplier = (1 + equipped ducks' coin bonus + Coin Jar level x 0.05 + jeep coin bonus +
rebirths x 0.25 + rebirth tier coin bonus) x 2 with Double Coins, then x 1.25 with VIP Duck Pass.
Coin packs are fixed and do not use this multiplier. Walk speed = 16 x speed multiplier, capped
at 48. Speed multiplier = 1 + Webbed Feet level x 0.02 + jeep speed bonus + 0.20 with Speedy
Duck + rebirth tier speed bonus (max 1.85x with all sources). Races use the same speed multiplier.

Hit power = (5 base + 2 x Big Quack level + sum of equipped ducks' power) x (1 + rebirth tier
hit bonus).

## 6. Eggs and full odds

Free eggs use the whole catalog. The table shows the chance of each rarity; the chance of one
specific duck is that rarity's percent divided by the number of ducks in the rarity (for example
a specific Huge duck in a Pond Egg is 0.001% / 60). Odds are rounded for display.

| Egg | Cost | Common | Uncommon | Rare | Epic | Legendary | Mythic | Huge |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Pond Egg | 250 coins | 64% | 27% | 7.5% | 1.3% | 0.18% | 0.019% | 0.001% |
| Bubble Egg | 1,000 coins | 56% | 30% | 11% | 2.5% | 0.4% | 0.09% | 0.01% |
| Mud Egg | 5,000 coins | 45% | 32% | 17% | 5% | 0.8% | 0.18% | 0.02% |
| Neon Egg | 25,000 coins | 30% | 30% | 26% | 11% | 2.5% | 0.45% | 0.05% |
| Cosmic Egg | 150,000 coins | 12% | 24% | 33% | 22% | 6.5% | 2.4% | 0.1% |
| Race Egg | 5 race tokens | 18% | 28% | 32% | 17% | 4.5% | 0.45% | 0.05% |

### Paid eggs (Robux)

Each paid egg rolls only from the listed ducks below. Percent sums to 100. These outcomes are
also in the free egg pools, so nothing is paid-only.

**Lucky Egg - 49 R$ - product key `egg_lucky` - 8 outcomes**

| Duck | Rarity | Chance |
| --- | --- | --- |
| Lagoon Neon Pond Quacker | Rare | 15% |
| Cherry Chrome Muddy Mallard | Rare | 15% |
| Sunny Neon Trail Trotter | Rare | 15% |
| Trail Chrome Rally Runner | Rare | 15% |
| Bubblegum Golden Pond Quacker | Epic | 10% |
| Sunny Golden Sunny Sailor | Epic | 10% |
| Cloud Golden Pond Quacker | Legendary | 10% |
| Cloud Golden Bubble Buddy | Legendary | 10% |

**Epic Egg - 199 R$ - product key `egg_epic` - 6 outcomes**

| Duck | Rarity | Chance |
| --- | --- | --- |
| Trail Neon Pond Quacker | Epic | 20% |
| Trail Neon Trail Trotter | Epic | 20% |
| Rainbow Pond Quacker | Legendary | 20% |
| Lilac Golden Jeep Jockey | Legendary | 20% |
| Silver Neon Pond Quacker | Mythic | 10% |
| Rainbow Golden Nitro Nibbles | Mythic | 10% |

**Huge Egg - 799 R$ - product key `egg_huge` - 4 outcomes**

| Duck | Rarity | Chance |
| --- | --- | --- |
| Huge Sunset Turbo Teal | Huge | 25% |
| Huge Royal Drift Dabbler | Huge | 25% |
| Huge Royal Bumper Buddy | Huge | 25% |
| Huge Royal Lunar Lapper | Huge | 25% |

An odds button sits on every egg card and opens the same rows shown above. The server sends
each player's PolicyService result to the client. Paid egg cards are hidden from restricted
accounts, and the server refuses to hatch a paid egg for them.

## 7. Jeeps

Owning a jeep adds its bonuses: speed to walk and race speed, and coin bonus to all coin gains
(hit coins, race coins, index rewards). You equip one jeep at a time. The jeep does not add hit
power.

| Jeep | How to get | Speed bonus | Coin bonus |
| --- | --- | --- | --- |
| Rust Bucket | Starter | +5% | +5% |
| Beach Cruiser | 5,000 coins | +10% | +10% |
| Mud Monster | 35,000 coins | +15% | +15% |
| Rally Racer | 200,000 coins | +20% | +20% |
| Neon Roadster | 1,000,000 coins | +25% | +25% |
| Cosmic Crawler | 5,000,000 coins | +30% | +30% |
| Champion Jeep | 40 race tokens | +35% | +25% |
| Golden Jeep | Golden Jeep pass | +30% | +20% |

## 8. Upgrades, rebirth and index

**Coin upgrades.** Next cost = `floor(baseCost * growth ^ currentLevel * (1 - rebirth tier discount))`.
Upgrades are balanced around the 25-rebirth cap and tier discounts: maxing all three upgrades
costs about 958,000 coins at 0% discount and about 670,000 at the top 30% discount. At 25
rebirths the flat +625% plus the top tier +140% gives x8.65 coins, so a full upgrade run is a
small share of one high-tier session while still giving players something to spend on.

| Upgrade | Stat | Per level | Max level | Base cost | Growth |
| --- | --- | --- | --- | --- | --- |
| Big Quack | Hit power | +2 hit power | 15 | 150 coins | 1.6 |
| Coin Jar | Coin bonus | +5% coins | 15 | 200 coins | 1.65 |
| Webbed Feet | Walk speed | +2% speed | 10 | 300 coins | 1.75 |

**Rebirth.** Cost = `floor(100,000 * 1.6 ^ rebirths)`, max 25 rebirths. Each rebirth gives +25%
coins on all coin gains, plus a rebirth tier with extra bonuses. Rebirth resets coins and resets
upgrades to the new tier's `startUpgrades`, resets map unlocks and sends you to Pond Park. You keep
ducks, inventory, index, jeeps, race tokens, wins, passes, daily streak, quests, achievements,
settings and claimed milestones. The first rebirth costs 100,000 coins.

**Rebirth tiers.** Tiers hold total bonuses and do not stack; a higher tier replaces the last.

| Rebirths | Tier | Hit | Coins | Crit | Speed | 1st tokens | Lucky Block duck | Upgrade discount | Golden Duck | Start upgrades (P/C/S) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 0 | Fresh Waddler | +0% | +0% | +0% | +0% | +0 | +0% | 0% | x1 | 0/0/0 |
| 1 | Quack Cadet | +10% | +0% | +0% | +0% | +0 | +0% | 0% | x1 | 0/0/0 |
| 3 | Pond Pro | +10% | +15% | +2% | +0% | +0 | +0% | 0% | x1 | 0/0/0 |
| 6 | Crate Crusher | +25% | +15% | +2% | +0% | +0 | +5% | 10% | x1 | 1/1/0 |
| 10 | Duck Baron | +25% | +40% | +2% | +0% | +1 | +5% | 10% | x1 | 2/2/1 |
| 15 | Jeep Legend | +25% | +40% | +5% | +10% | +1 | +5% | 20% | x1 | 2/2/1 |
| 20 | Pond Champion | +25% | +90% | +5% | +10% | +1 | +10% | 20% | x2 | 4/4/2 |
| 25 | Cosmic Ruler | +50% | +140% | +5% | +10% | +2 | +10% | 30% | x2 | 6/6/3 |

Base crit chance is 8% and crits deal x2.5 damage; the tier crit bonus adds to the 8%.

**Index milestones.** Claimed in the Index tab when your unique duck count reaches the target.

| Unique ducks | Coin reward |
| --- | --- |
| 25 | 2,500 |
| 100 | 15,000 |
| 250 | 60,000 |
| 500 | 250,000 |
| 750 | 1,000,000 |
| 1,020 | 5,000,000 |

**Breakables.** Breakable HP scales per map. You hit with a ProximityPrompt tap; the server
checks distance (15 studs), map and cooldown (0.22 s), applies hit power, updates the health bar
and sends a hit effect. On a break, the player who lands the last hit gets coins: random base
amount in the map's range x coin multiplier x combo bonus, rounded down, at least 1. A respawn
timer brings the breakable back at full HP. Breakables and eggs are blocked while you are in a race.

- **Kinds:** Normal (x1 HP, x1 coins), Strong (x2.2 HP, x2.5 coins, 12% bigger) and Lucky Block
  (x0.8 HP, x1 coins, teal block look).
- **Combo:** each break within 6 s of the last adds one combo step, up to 10. Each step above 1
  adds +4% coins (max +36% at x10). The HUD shows a COMBO chip with the time left.
- **Crits:** 8% base chance (+ tier crit bonus), x2.5 damage and x2.5 coins on that hit.
- **Lucky Block:** on break, 10% chance (+ tier lucky bonus) to drop a duck rolled from the map's
  egg pool instead of coins; otherwise it pays 3x coins. A Lucky Block duck does not count as an
  egg hatch, but it does count toward the index and quests/achievements for Lucky Blocks.

## 9. Duck races

Talk to any of the 4 Race Boards on a map, or pick a race type in the Race tab. Races are solo
against 3 computer rivals, with no entry fee and a 20-second cooldown.

| Race type | Length | Prize x map 1st prize | Race tokens (1st-4th) | Boost | Time limit | Bot speed | Entry |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Duck Dash (`classic`) | 100 | x1.0 | 3 / 2 / 1 / 1 | +0.6 | 45 s | +0.00 | Any |
| Pond Sprint (`sprint`) | 60 | x0.55 | 2 / 1 / 1 / 1 | +0.5 | 28 s | +0.02 | Any |
| Long Rally (`rally`) | 180 | x2.2 | 4 / 3 / 2 / 1 | +0.7 | 75 s | -0.03 | Any |
| Jeep Rally (`jeep_only`) | 110 | x1.7 | 4 / 3 / 2 / 1 | +0.65 | 48 s | +0.06 | Equipped jeep |

Common tuning (`GameConfig.Race`): base speed 3.0 units/s, countdown 2.5 s, boost cooldown
0.5 s, coin shares 100% / 60% / 40% / 25%, bot surge +0.4 every 2.2-3.8 s. Bots are Quack
Norris, Duck Rogers and Fender Bender; each gets the map's bot speed (0.90 to 1.22) plus a
random -0.04 to +0.04.

- Player speed = 3.0 x your speed multiplier (jeep, Webbed Feet, Speedy Duck, tier speed; max 1.85x).
- Boost: Tap mode fires on each tap/press; Hold mode fires while the button is held (about every
  0.12 s). Server checks a 0.5 s boost cooldown and the running phase.
- If you pass the finish, placement is 1 + the number of bots that already finished and your
  time is saved. If time runs out, placement is based on current progress and no time is saved.
- Coins = map 1st prize x race type prize multiplier x placement share x your coin multiplier.
- First place adds the race type's base token reward plus the rebirth tier token bonus.
- **Top times:** each map x race type has its own board of the best 5 times, one best time per
  player, kept in DataStore `JeepersGetDucked_RaceTimes_v1` (memory fallback in Studio). Only
  real finishes (crossing the finish line) set a time. The Race tab shows the board for the
  selected map and race type, with your own row marked (YOU).
- First-place finishes add 1 to your win count. Map travel, egg hatching, breakable hits and
  rebirth are blocked while a race is active.

## 10. Monetization plan

Prices below are the display prices in `GameConfig`. The real Robux charge is set on each pass
or product in the Roblox Creator Hub. All pass and product IDs start at `0` and must be filled
in by the owner.

### Game passes (one-time purchase, permanent)

There are 20 passes: 14 permanent perk passes and 6 one-time redeemable reward passes.
All perk numbers are in `GameConfig.PassPerks` and are applied in `Stats.compute`.

**Perk passes (14):**

| Pass | Display price | Effect | Config key |
| --- | --- | --- | --- |
| VIP Duck Pass | 399 R$ | +25% coins, +2 duck slots, VIP tag | `vip` |
| Double Coins | 249 R$ | x2 coins from breakables, races and index rewards (multiplies with VIP) | `double_coins` |
| Speedy Duck | 99 R$ | +20% walk speed (and race speed) | `speed` |
| Lucky Quack | 199 R$ | +7% critical hit chance on breaks and Golden Ducks | `crit_luck` |
| Combo Quacker | 179 R$ | +3 s combo window and +5 max combo (x15 max) | `combo_master` |
| Lucky Block Fan | 199 R$ | Lucky Blocks: +5% duck chance (15% total) and x1.5 coins (4.5x total) | `lucky_block` |
| Big Backpack | 249 R$ | +3 duck slots (stacks with VIP for 8 slots) | `big_backpack` |
| Handy Duck | 249 R$ | Upgrades cost 15% less; stacks with rebirth tiers, capped at 50% off | `upgrade_saver` |
| Race Pro | 249 R$ | +20% race speed; races only, not walk speed | `race_pro` |
| Token Magnet | 149 R$ | +50% race tokens from each race, rounded down, at least 1 | `token_magnet` |
| Goal Getter | 149 R$ | +50% coins from daily rewards, quests and achievements (tokens unchanged) | `quest_bonus` |
| Golden Touch | 199 R$ | x2 Golden Duck coins; stacks with the rebirth tier Golden bonus | `golden_touch` |
| Auto-Hatch | 149 R$ | Opens the current map egg every 5 s while you can pay | `auto_hatch` |
| Golden Jeep | 299 R$ | Golden Jeep (+30% speed, +20% coins) | `golden_jeep` |

**Redeemable passes (6):**

| Pass | Display price | One-time reward (fixed) | Config key |
| --- | --- | --- | --- |
| Quack Starter Pack | 99 R$ | 5,000 coins, 5 race tokens, Midnight Pond Quacker (Rare pet) | `starter_pack` |
| Coin Vault Pass | 599 R$ | 50,000 coins | `coin_vault` |
| Legendary Pet Pass | 199 R$ | Rainbow Star Sprinter (Legendary pet) | `pet_legendary` |
| Mythic Pet Pass | 399 R$ | Rainbow Golden Cosmic Quacker (Mythic pet) | `pet_mythic` |
| Huge Pet Pass | 799 R$ | Huge Galaxy Cosmic Quacker (Huge pet) | `pet_huge` |
| Egg Party Pass | 349 R$ | 3 Legendary pets: Rainbow Pond Quacker, Rainbow Star Sprinter, Rainbow Cosmic Quacker | `egg_party` |

**Perk stacking rules:** crit chance is capped at 100%, Lucky Block duck chance at 90%, and the
upgrade discount at 50% (`PassPerks.maxUpgradeDiscount`). Speedy Duck, Race Pro, Token Magnet,
Goal Getter and Golden Touch use the values in `PassPerks`; change the config value to tune the
pass. VIP, Double Coins, Lucky Block Fan, Handy Duck and Golden Touch multiply or add on top of
rebirth tier bonuses. Big Backpack adds 3 slots on top of the base 3 and VIP's 2.

**Redeemable passes:** each has `redeem = true` and a `reward` table (`coins`, `tokens`, `ducks`,
`eggName`). When the player owns the pass, the Shop > Game Passes card shows a green **REDEEM**
button. The server (`ShopService.RedeemPass`) checks ownership, grants the fixed reward once,
and saves `profile.redeemedPasses[key] = true`. Pet rewards are added to the inventory and index,
auto-equip when a slot is free, and show in the normal hatch window with the source text
"Redeemed from your <eggName>". The button then shows REDEEMED, and a second click is refused,
including after a rejoin. The rewards are fixed and listed in the Shop card before purchase, so
they are not paid random items; the paid random egg rules apply only to paid eggs. The Egg Party
Pass gives three listed pets, not a random roll.

### Developer products (repeatable)

| Product | Display price | What you get | Config key |
| --- | --- | --- | --- |
| Pocket of Coins | 25 R$ | +1,000 coins | `coins_1000` |
| Bucket of Coins | 99 R$ | +5,000 coins | `coins_5000` |
| Truck of Coins | 399 R$ | +25,000 coins | `coins_25000` |
| Mountain of Coins | 1,299 R$ | +100,000 coins | `coins_100000` |
| Lucky Egg | 49 R$ | 1 roll on the Lucky Egg table | `egg_lucky` |
| Epic Egg | 199 R$ | 1 roll on the Epic Egg table | `egg_epic` |
| Huge Egg | 799 R$ | 1 roll on the Huge Egg table | `egg_huge` |

Coin pack amounts are fixed and are not multiplied by passes or rebirths. Free eggs only cost
coins or race tokens and can all be earned by playing. Paid eggs are optional shortcuts and
their exact odds are listed in section 6 and shown in the shop.

### Roblox policy and payment rules built in

- **Odds shown before purchase:** every egg card and the odds window list exact percentages.
- **PolicyService check:** on join and when the player says Hello, the server checks
  `ArePaidRandomItemsRestricted`, `IsPaidItemTradingRestricted` and `IsContentSharingAllowed`.
  If paid random items are restricted, paid egg cards are hidden (the Paid Eggs tab shows a
  notice instead) and the server refuses to hatch a paid egg. If a product receipt arrives
  anyway, the player gets fallback coins: Lucky 1,500, Epic 6,000, Huge 25,000.
- **No trading:** there is no player trading and paid egg results are not tradable. The index is
  display only.
- **Receipt safety:** `ProcessReceipt` grants the item, records the `PurchaseId` in the
  player's profile and saves, and returns `PurchaseGranted` only after a successful save. If the
  save fails, Roblox retries; in the same session the recorded ID stops a second grant and only
  the save is retried. If the server crashes before a failed save ever succeeds, Roblox can
  deliver the receipt again; this is the usual Roblox edge case, so test receipts on a test
  place.
- **Pass refresh:** passes are checked on join, after a purchase prompt and when the player
  opens the Shop (the client sends `RefreshPasses`). There are 20 passes, so a normal refresh
  skips a repeat check under 30 seconds old; join, purchase completion and Shop open force a
  check. The autosave does not re-check pass ownership, only the policy. Product and pass prompts
  use IDs from `GameConfig`. If `DEV_MODE` is false and an ID is still `0`, the shop button shows
  NOT SET UP and is disabled.
- **Developer mode:** `GameConfig.DEV_MODE = true` makes the shop buttons call a server test
  purchase that grants the item free. The shop shows a TEST MODE banner and a notice is sent to
  the client. Set it to `false` before publishing; the server also refuses test purchases when
  it is false. Test-unlocked passes are stored in `devPasses` and are ignored in live mode.
  TEST BUY on a redeemable pass unlocks it, then its REDEEM button claims the reward on the test
  profile.

### Payout notes (verify current numbers on Roblox)

- Roblox keeps 30% of Robux spent and the experience owner receives 70%. Example: 1,000 R$
  spent on products = 700 R$ to the owner's account.
- Developer Exchange (DevEx) minimum is 30,000 Earned Robux. At the published rate of
  US$0.0038 per Robux, 30,000 R$ = US$114 before any fees or taxes. Rates and rules can change,
  so confirm in the Roblox Creator Hub before you plan a payout.
- Roblox Wallet is an alternative cash-out path for eligible creators; check the current rules.
- DevEx needs an eligible account (age, verified email, tax and identity details, and a
  Roblox-linked bank or payout method). Do not promise players refunds or trades outside Roblox.
- Real earnings depend on players. This prototype does not guarantee any income.

## 11. Audio and art plan

Everything you see in the build is built from Roblox parts at runtime by server and client code:
platforms, ponds, props, egg stands, race boards, the golden duck, breakables (normal, strong,
Lucky Block), 3D ducks (body, beak, wings, accessories, finishes) and jeeps. No uploaded assets
are required to run the game. An optional music loop uses `AssetIds.Sounds.Music`.

Manual polish the owner can add later (see SETUP.md for the exact list): meshes for ducks and
jeeps, map props and skyboxes, UI icons for eggs/jeeps/passes/products, thumbnails, owned sound
effects and music in `AssetIds.lua`, and a game icon. Only use assets you made or that have a
license that allows use in your experience. Do not copy assets from other games.

## 12. Out of scope

- Player trading and auctions (index only).
- Team or multiplayer races (all races are solo vs bots; multiple players can be in the world
  at once and each can race on their own).
- Pets other than ducks, jeeps beyond the 8 listed, extra maps.
- Cross-server events, clans and battle passes.
- Real-money purchase testing inside this workspace (needs Roblox Studio or a published place).

## 13. Timed world events

One event runs at a time on a server timer (`EventService`). The first event starts 90 s after
the server starts; after an event ends there is a 150 s gap. Each server picks a random starting
point in the cycle Golden Duck -> Coin Rush -> Jeep Rush. Every event is announced in chat as a
system message (`[EVENT] ...` through TextChatService, no player chat) and on the HUD event banner
with a countdown timer. All event text is in `GameConfig.Events`.

| Event | Duration | What happens |
| --- | --- | --- |
| Golden Duck | 120 s | A Golden Duck spawns on every map at the offset (x 17, z -16) from the map center. Players hit it with a ProximityPrompt; the last hit pays the map's coin reward x coin multiplier x tier Golden Duck bonus. It also counts for the golden duck quest and achievement. |
| Coin Rush | 90 s | x2 coins from breakables, race prizes and index milestone claims. Coin packs are not affected. |
| Jeep Rush | 120 s | Race first prizes are x3 (applies to the race type prize before placement share). |

Golden Duck HP / coins by map:

| Map | HP | Base coins |
| --- | --- | --- |
| Pond Park | 60 | 3,000 |
| Bubble Bay | 220 | 12,000 |
| Mud Rally | 700 | 60,000 |
| Neon Speedway | 2,200 | 300,000 |
| Cosmic Pond | 6,000 | 1,500,000 |

When an event starts, the panel moves down to make room for the event banner. When it ends, the
banner hides and the panel moves back.

## 14. Daily rewards, quests and achievements

All daily resets use the UTC day (`YYYY-MM-DD`). The goal logic lives in `src/shared/Goals.lua`.

**Daily login rewards** (`GameConfig.DailyRewards.days`, 7-day loop). The streak counts up each
UTC day you claim. Miss a day and the streak resets to Day 1. The reward shown for a streak is
Day `((streak - 1) % 7) + 1`.

| Day | Coins | Race tokens |
| --- | --- | --- |
| 1 | 500 | 0 |
| 2 | 1,000 | 0 |
| 3 | 2,000 | 1 |
| 4 | 3,500 | 1 |
| 5 | 5,500 | 2 |
| 6 | 8,000 | 2 |
| 7 | 12,000 | 5 |

**Daily quests.** 3 quests are picked from the pool of 12 each UTC day, chosen from a
deterministic shuffle of the player's userId + date so a player sees the same quests all day.
Progress counts automatically from profile counters. Rewards are flat coins and race tokens.

| Quest id | Goal | Coins | Tokens |
| --- | --- | --- | --- |
| `break_25` | Break 25 breakables | 1,200 | 1 |
| `break_50` | Break 50 breakables | 2,500 | 2 |
| `hatch_5` | Hatch 5 eggs | 1,000 | 1 |
| `hatch_12` | Hatch 12 eggs | 2,800 | 2 |
| `win_1` | Win 1 race | 1,500 | 2 |
| `win_2` | Win 2 races | 3,500 | 3 |
| `race_3` | Finish 3 races | 900 | 1 |
| `combo_5` | Reach a 5 break combo | 1,200 | 1 |
| `crit_10` | Land 10 critical hits | 800 | 1 |
| `lucky_2` | Break 2 Lucky Blocks | 1,600 | 2 |
| `earn_5000` | Earn 5,000 coins from breaks and races | 1,500 | 1 |
| `golden_1` | Break 1 Golden Duck | 3,000 | 3 |

**Achievements** (14, lifetime bests, claimable once). `maxCombo` keeps the best combo ever;
the other stats are cumulative counters or current totals (index count, race wins, rebirths).

| id | Name | Goal | Coins | Tokens |
| --- | --- | --- | --- | --- |
| `first_hatch` | First Quack | Hatch 1 egg | 500 | 0 |
| `break_100` | Crate Crusher | Break 100 breakables | 2,500 | 1 |
| `break_1000` | Break Master | Break 1,000 breakables | 15,000 | 5 |
| `combo_10` | Combo King | Reach a 10 break combo | 3,000 | 2 |
| `crit_100` | Critical Thinker | Land 100 critical hits | 3,000 | 1 |
| `lucky_25` | Lucky Finder | Break 25 Lucky Blocks | 5,000 | 3 |
| `golden_1` | Gold Rush | Break 1 Golden Duck | 5,000 | 3 |
| `hatch_100` | Egg Enthusiast | Hatch 100 eggs | 6,000 | 2 |
| `race_10` | Road Racer | Finish 10 races | 3,000 | 2 |
| `win_10` | Winner Winner | Win 10 races | 8,000 | 5 |
| `collect_250` | Collector | Discover 250 ducks | 10,000 | 3 |
| `collect_1020` | Pond Legend | Discover all 1,020 ducks | 100,000 | 25 |
| `rebirth_1` | New Cycle | Rebirth 1 time | 5,000 | 2 |
| `rebirth_10` | Cycle Master | Reach 10 rebirths | 50,000 | 10 |

## 15. Hatch and pet quality of life

- **Auto-hatch toggle:** unlocks with the Auto-Hatch pass. Opens the current map egg every 5 s
  while the player can pay; quiet hatch (toast, no big reveal).
- **Batch hatch:** open 3 or 10 eggs at once from the Eggs tab for the current map egg or the
  Race Egg. The total cost is `egg.cost * count`; the server checks the balance and pays out
  all results in one reveal grid. Allowed batch sizes are `GameConfig.EggBatchSizes = { 3, 10 }`.
  Paid Robux eggs open one at a time only. There is a 0.5 s server cooldown between hatches.
- **Quick Equip Best:** one button on the Pets tab and on the HUD fills open slots with your
  strongest ducks.
- **Sort and filter:** the Pets tab sorts by Best, Rarity, Name or Count (tap SORT to cycle) and
  filters by Rarity, Family and Finish with picker windows. Filters are display only; they do
  not change equip rules.

## 16. Settings

Settings are stored in the player profile (`settings`), validated on the server and synced to
the client. Defaults are in `GameConfig.DefaultSettings`; changing a row saves immediately.

| Setting | Values | Effect |
| --- | --- | --- |
| `musicVolume` | 0 to 1 in 10% steps (default 0.5) | Volume of the optional music loop (`AssetIds.Sounds.Music`). |
| `soundVolume` | 0 to 1 in 10% steps (default 0.8) | Volume of click, hatch, coin, crit and race sounds. |
| `cameraMode` | Close / Normal / Wide (default Normal) | Camera field of view: 62 / 70 / 82. |
| `cameraShake` | true / false (default true) | Small camera shake on crits. |
| `boostMode` | Tap / Hold (default Tap) | Race boost fires per tap, or keeps firing while the button is held. |
| `reducedEffects` | true / false (default false) | Turns off particle bursts and camera shake. |

## 17. Mobile-first layout

The layout math is pure and lives in `src/shared/Layout.lua`; the client calls it on every
viewport or inset change. `tools/check_layout.luau` tests it offline.

- The client uses `GuiService:GetGuiInset()` and device safe insets (`ScreenInsets` when
  available) so the UI stays out of notches and the Roblox top bar.
- The logical canvas is 1280x720 on desktop, 960x660 on tablet and 860x500 on phone, scaled to
  fit the usable screen (UI scale clamped 0.4 to 1.6, logical height capped at 900 so tall
  phones do not stretch the layout).
- Touch targets: on phones, mini buttons are at least 40 px tall (`Theme.minTouchHeight`),
  main actions are 52 px, pager and row buttons are 34-44 px. The sidebar becomes a 2-column
  grid on phones and stays 1 column on desktop and tablet.
- The panel, event bar and event reserve, toasts, race dialog/track lanes, combo chip and
  loading overlay are all positioned from the layout table. The race track uses the logical
  panel width so lanes shrink cleanly on small screens.
- The Pets and Index grids pick 1-4 columns from `Layout.columns(contentW, minCell, maxCols, gap)`.

## 18. Data saved in the profile (ProfileVersion 3)

Saved fields: coins, rebirths, race tokens, wins, equipped ducks, equipped jeep, owned jeeps,
unlocked maps, upgrades, pet slots, auto-hatch, map, index, claimed milestones, passes,
`devPasses`, `redeemedPasses` (the redeemable pass keys already claimed), processed purchase IDs,
stats (breakables, coins earned, crits, max combo, lucky blocks, golden ducks, race wins, races
run, hatches, ducks hatched), daily `{ lastClaim, streak }`, quests `{ day, list, claimed }`,
achievements `{ claimed }`, and `settings`. Old version 1 and 2 profiles are normalized on load
with defaults for all new fields. The top-times leaderboard is
stored separately in DataStore `JeepersGetDucked_RaceTimes_v1`; if that DataStore is not
available it uses memory-only times for the session.
