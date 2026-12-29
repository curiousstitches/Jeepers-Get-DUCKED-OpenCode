# Owner Checklist

Work top to bottom. Items with checkboxes are for you to do in Roblox Studio, the Creator Hub
or your Roblox account. Roblox rules and rates can change: confirm the current version on
create.roblox.com and the Roblox support pages before you rely on it.

## 1. Roblox account and group

- [ ] Use a Roblox account you control. Turn on **2-Step Verification** and verify your email.
- [ ] Decide who owns the experience: your account or a **group**. A group is easier if more
      than one person works on it or gets paid. Make a group role with only the permissions
      each person needs.
- [ ] For payouts, check the current DevEx requirements (age, verified email, identity and tax
      details, eligible payout method) on the Roblox DevEx page. Do not wait until launch day.
- [ ] Never share your password, Roblox cookies or `.ROBLOSECURITY`. Never paste API keys into
      scripts, chat, screenshots or docs. A Deploy Key for a tool is not a Roblox login.

## 2. Pre-publish code checks

- [ ] Set `GameConfig.DEV_MODE = false` in `src/shared/GameConfig.lua`.
- [ ] Run `luau tools/check_config.luau` and confirm it ends with
      `PASS: config and catalog are consistent` (15,169 checks).
- [ ] Run `luau tools/check_layout.luau` and confirm it ends with
      `PASS: layout fits desktop, tablet and phone screens` (14 screen cases).
- [ ] Parse every script and rebuild the place:

      for f in src/shared/*.lua src/server/*.lua src/client/*.lua tools/*.luau; do
        luau-compile --only-parse "$f" || exit 1
      done
      rojo build -o build/JeepersGetDucked.rbxlx default.project.json

- [ ] Search the config and place for `DEV_MODE = true`. It must not be in the published place.
- [ ] Confirm each pass and product ID you created in section 3 and 4 is pasted into
      `GameConfig.lua`. No ID may stay `0` at launch unless you intend to keep that item off the
      shop. With `DEV_MODE` false and ID `0`, the button shows NOT SET UP and is disabled.
- [ ] Confirm the `price` for every pass and product matches the real Robux price in Creator Hub.
      If Roblox's minimum or local pricing differs, change the display `price` in `GameConfig.lua`.

## 3. Create the 20 game passes in Creator Hub

Open your experience in Creator Hub, then **Monetization > Passes**. Create each pass with the
exact name and price, upload an icon if you have one, and copy the **Pass ID** into
`GameConfig.Passes[key].id`. There are 14 perk passes and 6 redeemable passes.

Perk passes (work at once):

- [ ] `vip` - **VIP Duck Pass** - 399 R$ - +25% coins, +2 duck slots, VIP tag
- [ ] `double_coins` - **Double Coins** - 249 R$ - x2 coins
- [ ] `speed` - **Speedy Duck** - 99 R$ - +20% walk and race speed
- [ ] `crit_luck` - **Lucky Quack** - 199 R$ - +7% critical hit chance
- [ ] `combo_master` - **Combo Quacker** - 179 R$ - +3 s combo window, +5 max combo
- [ ] `lucky_block` - **Lucky Block Fan** - 199 R$ - Lucky Blocks: +5% duck chance, x1.5 coins
- [ ] `big_backpack` - **Big Backpack** - 249 R$ - +3 duck slots
- [ ] `upgrade_saver` - **Handy Duck** - 249 R$ - upgrades cost 15% less (max 50% off)
- [ ] `race_pro` - **Race Pro** - 249 R$ - +20% race speed
- [ ] `token_magnet` - **Token Magnet** - 149 R$ - +50% race tokens
- [ ] `quest_bonus` - **Goal Getter** - 149 R$ - +50% goal coins (daily, quests, achievements)
- [ ] `golden_touch` - **Golden Touch** - 199 R$ - x2 Golden Duck coins
- [ ] `auto_hatch` - **Auto-Hatch** - 149 R$ - opens the current map egg every 5 s while you can pay
- [ ] `golden_jeep` - **Golden Jeep** - 299 R$ - Golden Jeep with +30% speed, +20% coins

Redeemable passes (one-time fixed reward, claimed with REDEEM in Shop > Game Passes):

- [ ] `starter_pack` - **Quack Starter Pack** - 99 R$ - 5,000 coins, 5 race tokens, Midnight Pond Quacker (Rare pet)
- [ ] `coin_vault` - **Coin Vault Pass** - 599 R$ - 50,000 coins
- [ ] `pet_legendary` - **Legendary Pet Pass** - 199 R$ - Rainbow Star Sprinter (Legendary pet)
- [ ] `pet_mythic` - **Mythic Pet Pass** - 399 R$ - Rainbow Golden Cosmic Quacker (Mythic pet)
- [ ] `pet_huge` - **Huge Pet Pass** - 799 R$ - Huge Galaxy Cosmic Quacker (Huge pet)
- [ ] `egg_party` - **Egg Party Pass** - 349 R$ - Rainbow Pond Quacker, Rainbow Star Sprinter, Rainbow Cosmic Quacker (3 Legendary pets)

- [ ] Record your IDs here or in a private note: vip = ____, double_coins = ____, speed = ____,
      crit_luck = ____, combo_master = ____, lucky_block = ____, big_backpack = ____,
      upgrade_saver = ____, race_pro = ____, token_magnet = ____, quest_bonus = ____,
      golden_touch = ____, auto_hatch = ____, golden_jeep = ____, starter_pack = ____,
      coin_vault = ____, pet_legendary = ____, pet_mythic = ____, pet_huge = ____,
      egg_party = ____.

Redeemable pass rewards are fixed and listed on the Shop card before purchase, so they are not
paid random items. The Egg Party Pass gives the three listed pets, not a random roll. Do not
change a reward to a random pick without checking the Roblox paid random items policy.

## 4. Create the 7 developer products in Creator Hub

Under **Monetization > Developer Products**. Create each with the exact name and price, then copy
the **Product ID** into `GameConfig.Products[key].id`. Name paid eggs exactly **Lucky Egg**,
**Epic Egg** and **Huge Egg** so the name matches the odds window.

- [ ] `coins_1000` - **Pocket of Coins** - 25 R$ - 1,000 coins
- [ ] `coins_5000` - **Bucket of Coins** - 99 R$ - 5,000 coins
- [ ] `coins_25000` - **Truck of Coins** - 399 R$ - 25,000 coins
- [ ] `coins_100000` - **Mountain of Coins** - 1,299 R$ - 100,000 coins
- [ ] `egg_lucky` - **Lucky Egg** - 49 R$ - 1 of 8 listed ducks, odds in the ODDS window; fallback 1,500 coins if restricted
- [ ] `egg_epic` - **Epic Egg** - 199 R$ - 1 of 6 listed ducks; fallback 6,000 coins if restricted
- [ ] `egg_huge` - **Huge Egg** - 799 R$ - 1 of 4 listed Huge ducks, 25% each; fallback 25,000 coins if restricted

- [ ] Record your IDs: coins_1000 = ____, coins_5000 = ____, coins_25000 = ____,
      coins_100000 = ____, egg_lucky = ____, egg_epic = ____, egg_huge = ____.

Coin pack amounts are fixed in code. They are not multiplied by VIP, Double Coins, rebirths or
jeeps. Do not add bonus multipliers to coin packs without changing the UI text and docs.

## 5. Publish to a test place and test before going public

- [ ] In Studio, **File > Publish to Roblox As...** to your account or group. Name it
      **Jeepers Get Ducked**.
- [ ] **Game Settings > Security:** turn on **Enable Studio Access to API Services** if you want
      DataStore saving in Studio.
- [ ] **Game Settings > Permissions:** keep the experience private or unlisted while testing.
- [ ] Join from a second device or the Roblox app on your own account. Walk the loop: hatch a
      Pond Egg, break crates, buy an upgrade, race, check Race tokens, unlock Bubble Bay (test
      with TEST BUY first on a separate test place if you do not want to grind).
- [ ] Save test: earn some coins, leave, rejoin, and confirm the coins, ducks, jeep, tokens and
      upgrades are still there. Check Studio's Output for DataStore errors.
- [ ] Real purchase test on a published place with `DEV_MODE = false` and IDs filled in:
      buy the smallest coin pack and one pass. Confirm coins or the pass arrive, then rejoin and
      confirm the pass is still active. A real purchase uses real Robux.
- [ ] Redeemable pass test (test mode is enough): TEST BUY each of the 6 redeemable passes and
      press REDEEM. Confirm the exact listed coins, tokens and pets arrive (pets show in the hatch
      window and in the Pets tab), the button changes to REDEEMED, a second click is refused,
      and after a rejoin it still shows REDEEMED with no second reward. Confirm a non-redeemable
      pass has no REDEEM button and a redeem pass you do not own cannot be redeemed.
- [ ] Pass perk test (test mode is enough): TEST BUY and check Lucky Quack raises crit chance,
      Combo Quacker extends the combo window and max combo, Lucky Block Fan changes Lucky Block
      coins and duck chance, Big Backpack adds 3 slots, Handy Duck lowers upgrade costs (Upgrades
      tab, max 50% off), Race Pro speeds up races only, Token Magnet raises race tokens,
      Goal Getter raises daily/quest/achievement coins and Golden Touch doubles Golden Duck
      coins. Check the numbers in the Upgrades tab and in the race/daily results.
- [ ] Developer product receipt test: buy one paid egg. Confirm the egg opens and the duck is
      added. Check that the purchase ID is recorded in the profile and the grant is saved before
      Roblox marks the receipt done. A repeated receipt in the same session must not grant twice.
- [ ] PolicyService test with a second account: a restricted account must not see paid egg cards,
      must see the "Paid random eggs are not available" notice in the Paid Eggs tab, and must
      still be able to buy/use coin packs, coin eggs and Race Eggs.
- [ ] Phone check: join on a phone or tablet in portrait and landscape. Confirm the sidebar
      (2 columns on phone), top bar, panels, event banner, hatch windows, batch hatch grid,
      Goals/Settings rows, pager and race buttons fit inside notches and safe areas and can be
      tapped (touch targets are at least 40 px on phones). The layout math is checked offline by
      `tools/check_layout.luau`, but only a real device shows the final look. Fix any overlap you
      see in `src/client/Main.client.lua` or `src/shared/Layout.lua` and rebuild.
- [ ] Run a 2-player Local Server test in Studio for two players in one server.
- [ ] Timed events test (Local Server, wait about 90 s): confirm the chat `[EVENT]` message and
      the HUD banner with timer appear, one event runs at a time, the panel moves down for the
      banner, and the Golden Duck can be broken on each map for its coin bonus. Check Coin Rush
      doubles breakable/race/index coins and Jeep Rush triples race prizes.
- [ ] Race types and top times test: run Duck Dash, Pond Sprint, Long Rally and Jeep Rally (with
      no jeep it must say NEED JEEP). Confirm each has its own board and reward, each map has 4
      Race Boards, and a real finish appears in TOP TIMES (DataStore API access needed). Check
      the 20 s cooldown and that a timeout placement does not set a time.
- [ ] Goals test: claim the daily reward once, check the second claim is refused on the same UTC
      day. Progress a quest and claim it. Claim an achievement. Rejoin and confirm the streak,
      quest progress and claimed achievements are saved. To test day rollover, use a new server
      on a later UTC day.
- [ ] Hatch and pet QoL test: open x3 and x10 of the current map egg and the Race Egg (check the
      exact cost is taken and results show in one grid), use Equip Best, cycle SORT and filter by
      RARITY, FAMILY and FINISH. Confirm paid Robux eggs still open one at a time.
- [ ] Rebirth tier test: at 1, 3, 6, 10, 15, 20 and 25 rebirths (use a test place or repeated
      test grants), confirm the Upgrades tier card, the stat bonuses, the upgrade discount and
      the starter upgrades after rebirth. Do not edit live player DataStores by hand.
- [ ] Breakables test: confirm Strong blocks are tougher and pay more, Lucky Blocks pay 3x coins
      or drop a duck (with the "Lucky Block" source text), CRIT! popups happen, and the COMBO
      chip counts up and fades after 6 s. Confirm combo stops at x10 and the coin bonus matches.
- [ ] Settings test: change music and sound volume, camera view, Tap/Hold boost, camera shake
      and reduced effects. Confirm each applies right away, saves after a rejoin, and that
      reduced effects removes bursts and shake. Add a music ID and confirm the loop and Music
      Volume work.
- [ ] Check the Server Output for errors during a 10-minute mixed session (events, races, goals,
      batch hatches, settings, rebirth).

## 6. Safety, policy and content review

- [ ] Paid random eggs show exact odds before purchase (shop card summary and ODDS window). If
      you change any outcome or percent in `GameConfig.lua`, update the docs and re-test.
- [ ] Paid random eggs are blocked for restricted accounts by PolicyService, both in the shop
      and on the server. Receipts that arrive for restricted accounts grant fallback coins, not
      a random egg.
- [ ] No player trading exists, and paid egg ducks cannot be traded. The Index is display
      only. Do not add trading of paid random items.
- [ ] There is no player chat, no external links, no off-platform payments, and no request for
      personal information. The only chat messages are server system announcements for timed
      events (`[EVENT] ...` through TextChatService), and they contain no player-typed text.
      Event, quest and achievement text is fixed in `GameConfig.lua`; keep any edits kid-safe.
- [ ] Quest, achievement, daily reward and event rewards use only coins and race tokens (no
      Robux, no paid-only ducks). Lucky Block ducks come from the free map egg pools.
- [ ] All text is kid-safe. No gambling words such as "bet", "casino" or "jackpot" were added
      to the UI. Keep it that way if you edit text.
- [ ] Check the name **Jeepers Get Ducked** and your icon in the Roblox experience catalog and a
      trademark database. Do not use another game's name, logo or characters. This is not legal
      advice.
- [ ] Do not copy scripts, models, audio, icons or thumbnails from other games or from the old
      repo. Every asset you add must be yours or properly licensed for use in your experience.
- [ ] Do not use misleading thumbnails. Show real gameplay or clearly illustrative art.
- [ ] Review the Roblox Community Standards and the paid random items policy pages again before
      launch. They can change.

## 7. Publish for real and finish the page

- [ ] Set `DEV_MODE = false`, run the checks and rebuild. Publish the new place file.
- [ ] In Creator Hub, set the experience **name** to **Jeepers Get Ducked**, a short
      **description** with the tagline, genre, and **devices** (computer, phone, tablet).
- [ ] Upload a **512x512 game icon** and **16:9 thumbnails**. Wait for moderation to pass.
- [ ] Keep the experience private or unlisted until sections 2 to 6 pass. Then make it public.
- [ ] Do a final join on phone and computer. Check the shop shows real R$ prices, not TEST BUY,
      and that the Paid Eggs policy notice matches what you expect.

## 8. Payouts and money setup

- [ ] Understand the split: Roblox keeps **30%** of Robux spent and you get **70%**. Example:
      1,000 R$ spent by players gives you 700 R$.
- [ ] DevEx minimum is **30,000 Earned Robux**. At the published rate of **US$0.0038 per
      Robux**, that is about **US$114** before fees and taxes. Confirm the current rate and rules
      in the Roblox DevEx docs.
- [ ] Roblox Wallet is an alternative cash-out option for eligible creators. Check current
      eligibility.
- [ ] Complete DevEx tax and identity details before you need a payout. Keep your own records
      for taxes.
- [ ] Do not buy Robux on your own products to game the system. Do not advertise payouts or
      external cash rewards to players.
- [ ] Income depends on players and updates. This prototype does not promise earnings.

## 9. Launch day and after

- [ ] Test on a fresh account (`DEV_MODE` false, IDs set) one last time.
- [ ] Watch Roblox reports and messages and fix problems quickly.
- [ ] Keep a backup of the place file and this project before and after each update. Use version
      control for `src/` and docs.
- [ ] If you change the profile shape, raise `ProfileVersion` (currently 3) and add a migration
      or normalization in `src/server/Profiles.lua` instead of deleting player data. Version 1
      and 2 profiles are normalized on load with defaults for settings, daily, quests,
      achievements, redeemed passes and the new stats.
- [ ] The top-times leaderboard uses a separate DataStore (`JeepersGetDucked_RaceTimes_v1`).
      While testing, clear or reset that store on a test place if you change race lengths, and
      remember that Studio without API access keeps times in memory only.
- [ ] Re-check odds, prices and PolicyService behavior after any shop, egg or Roblox policy
      change.
