# NOVA
A Roblox 1v1 game with automatic two-player lobbies. Each server can host multiple independent duels across five maps.

Players spawn as normal Roblox characters in a dark 3D lobby (`Workspace.NOVALobby`). Walking onto the purple queue pad removes the character and enters matchmaking. Queued players join the oldest lobby waiting for an opponent in their mode. A third player starts another lobby, a fourth joins them, and so on up to the Roblox server player limit. Each lobby owns its map selection, countdown, movement, health, shots, results and rematch votes. The HUD shows the assigned lobby number. Completed duels keep their seats for rematch decisions. After a combat disconnect, the survivor sees Victory and can choose Find new rival to wait for another opponent. Empty lobbies are removed. Waiting players from separate lobbies pair automatically when a seat opens.

Clients send their assigned lobby ID and round with each gameplay intention. The server checks both against the sender's actual membership. Snapshots and Studio tuning events reach only the members of that lobby. Leave queue (while waiting) and Lobby (after a result) respawn the player in the 3D lobby.

## First-time tutorial

New players enter a private Beginner bot duel once the client and both profiles are ready. The normal map reel and face-off lead into a six-second countdown that highlights the controls and shows the current fire binding. Any completed result counts. The Lobby button and a ten-second timer both return the player to the lobby.

The lobby guide highlights Day 1 check-in, then the free Prestige Zero pack on the player card. The crate stays in Inventory until the player chooses to open it. Closing Progression after both claims unlocks movement and matchmaking. Players can also confirm Skip tutorial during the guided lobby steps.

The inventory saves `tutorialDuelDone` separately from `tutorialEnded`. Leaving mid-duel restarts the duel on rejoin. Leaving after the result resumes any outstanding reward steps. Previously completed or skipped tutorials stay complete. Normal Studio Play uses a fresh in-memory profile, while the named multiplayer integration scenarios start in the lobby.

## Season 1 Battle Pass

Open **Battle Pass** below Codes in the lobby, or under **Menu** on touch screens. Each of six pages shows five tiers, with Premium above Free. Use the arrows or controller bumpers to browse. **Claim all** collects every available reward across pages. Buying Premium later includes tiers already reached. Both tracks last for Season 1 with no displayed end date.

The season counter starts at zero on rollout. Each 1,000 XP from matches, boosts, quests and pass rewards unlocks a tier. Prestige preserves the counter and XP at the level cap still counts. The free track gives 100–400 XP and 15-minute double XP tokens, ten Season 1 Crates at tiers 5–25 in steps of five, and one Mystic Crate at 30. Premium gives five Season 1 Crates on regular tiers, one Mystic Crate at the five milestones and three at 30. Milestones replace regular rewards.

### Season Pass Unlock Tokens

**Battle Pass → Get token** opens the token balance, current rewards and odds links. The repeatable **Season Pass Unlock Token** developer product (`3747901787`, 299 Robux) gives one saved token per confirmed Roblox receipt. Buy extra tokens even after unlocking Premium. Choose **Use 1** and confirm to spend one on the active season. In Studio, **Buy 1 token** opens Roblox’s test purchase prompt. Only a confirmed receipt credits the session-only inventory. Canceling awards nothing.

Leave this product unlisted with managed pricing disabled. The same server eligibility check protects buying and spending tokens, claiming premium rewards, paid crate offers, exchanges, paid crate boosts and opening paid crates. The inventory keeps a paid count inside each total. Eligible players consume paid units first. Restricted players can still open earned units, including batches. Old profiles stored receipt IDs without item types. Existing mixed balances with prior purchase history are conservatively held for restricted accounts. New grants are tracked separately.

For rollover, change `Season` in `src/shared/BattlePass.luau` to a new number and update its reward schedule, art and odds. Keep the token product ID unchanged. Each season has separate premium access, claims, XP and bonus payout counters. Set `Active=false` between seasons to leave the token store available while disabling redemption and claims. Stop old servers accepting claims for the retired season as part of rollout. The permanent token receipt ledger is independent of the rotating shop purchase history.

## Stream codes

Open **Codes** below Settings in the lobby (on mobile, **More → Codes**). Enter the generated code and press **Redeem**. Case, spaces and hyphens are ignored. Each Roblox account can claim once per activation, across servers. Once the inventory save succeeds, **Code redeemed** uses the shop reward animation to show the number of Stream Crates received and the new balance. **Continue** returns to Codes and **View crates** selects Stream Crates in Inventory. Reduced Effects shows the same receipt immediately without motion. Shards use the text confirmation.

Only UserId **432115180** can open **Codes → Manage**. The server checks the account on every admin request. The starter preset gives **5 Stream Crates to the first 25 accounts for 30 minutes**. No code is active by default.

1. Use the arrows to browse saved presets, or choose **New preset**. Select Stream Crates (1–100) or Shards (1–10,000), players (1–500), and duration in minutes (1–10,080). **Save** keeps the settings without starting a giveaway.
2. **Generate & activate** saves the preset and starts a new code. Show the generated text on stream. The panel displays time remaining and reserved claims, with counts refreshed about every six seconds.
3. **Pause claims** leaves the timer running. Add minutes or change the player limit for this activation without changing the saved preset. A new limit must exceed the current count. **End code** requires a second click.
4. Expiration, reaching the limit or manual termination retires the code and clears the claimant list. Use **Generate & activate** again for a fresh code and a new set of claims. Only **Delete** removes the inactive preset. Up to 12 presets can be saved.

The Stream Crate is absent from the shop. It follows Season 1's effective rarity proportions after excluding Common, with equal odds among eligible cosmetics in each tier. No tokens drop. Duplicates award the usual Shards.

Studio uses in-memory codes and inventory for one play session. Published servers share the `stream` key in `NOVA_StreamCodes_v1`. A single UpdateAsync reserves the account and slot and retires the code on the final reservation. Expired codes are unusable immediately and removed on maintenance or the next successful update. A pending grant survives retirement until acknowledged. The inventory save includes a monotonic delivery receipt (`promoThrough`) so recovery can retry on reconnect without duplicating rewards. The code itself is never stored in the player's inventory. One shared key is intended for modest giveaways and can be throttled under heavy simultaneous demand. Verify cross-server behavior in a private published test before a large stream.

Review [Roblox's promotional offer requirements](https://en.help.roblox.com/hc/en-us/articles/10549651908244-Promo-Offers-for-Virtual-Rewards) before advertising externally. The guidance does not explicitly address shared cosmetic pools with purchasable crates.

## OBS giveaway overlay

In OBS, add **Scene → Add Existing → NOVA Overlay** above the gameplay capture. The separate scene contains a transparent 640 × 232 local Browser Source, **NOVA Stream Code**. Position the card in the overlay scene. The source depends on the files in `tools/obs`. If you move this project, update its Local File path to `overlay.html`.

1. For placement, run [Preview in OBS](tools/obs/Preview%20in%20OBS.cmd) while OBS displays the scene. This uses a labeled sample code. Close the preview helper before starting live mode. You can also open [preview.html](tools/obs/preview.html) in a browser.
2. Before streaming, run [Start NOVA Overlay](tools/obs/Start%20NOVA%20Overlay.cmd). On first use, press Enter for [Roblox's key setup](https://create.roblox.com/dashboard/credentials?prefill=1&scope=universe-datastores.objects%3A10775297291%2CNOVA_StreamCodes_v1%3Aread). Verify the only operation is **Read** for Data Store Objects on NOVA universe `10775297291`, store `NOVA_StreamCodes_v1`. Keep the key private. Paste it only into the helper's hidden input. Optional saving uses Windows encryption for your account under `%LOCALAPPDATA%\NOVA-OBS`. [Change Key](tools/obs/Change%20Key.cmd) accepts a replacement. Choose to remember it to overwrite the saved key.
3. Leave the helper open. Use **Codes → Manage → Generate & activate** in a published server. Studio Play sessions keep codes in memory and do not feed OBS. Press Ctrl+C to stop the helper.

The helper reads the published `stream` entry every three seconds, selects the most recently launched eligible code, and writes public fields only to a local file. The card counts down each second. Paused, expired, ended and fully claimed codes drop out. If no eligible code remains, the scene becomes transparent. A disconnected feed hides within 12 seconds. The preview helper is separate from live mode and never reads the Roblox key.

## TikTok LIVE Studio

Run [Start TikTok Link](tools/obs/Start%20TikTok%20Link.cmd) on the streaming PC. It uses Node.js and serves only the overlay files on the loopback interface. Keep it open alongside the existing [preview](tools/obs/Preview%20in%20OBS.cmd) or [live helper](tools/obs/Start%20NOVA%20Overlay.cmd). If OBS is already receiving live data, the same helper feeds both apps.

In LIVE Studio, choose **Add source → Link**, enter `http://127.0.0.1:34874/`, and position it above gameplay. Use a 640 × 232 viewport if available. Stop the preview before starting the live helper. Refresh the source after restarting the link launcher if necessary. No active code means a transparent overlay.

## Architecture decision
NOVA draws native ScreenGui rectangles on a fixed 16:9 stage. A server-owned fixed-step simulation operates in tile units with separate collision masks for bodies and projectiles. This preserves the reference's flat silhouettes, avoids perspective and 3D physics ownership differences, and lets the same collision code run in isolated tests. Roblox characters exist only in the 3D lobby; queued and dueling players have none. The client sends input edges and displays authoritative snapshots.

## Map reconstruction
The first screenshot (214811) contains 38 columns and 29 rows starting at image pixel (20,9), on a 32-pixel pitch. Coordinates start at the upper left, increase right and down, and mirror across x=19. The two centers start at (6.5,27.5) and (31.5,27.5). Purple bodies occupy the entire outlined tile. The upper rings have different masks on their inner and outer uprights. The original black interior, outline contours, central bridge and staircase floor are built from editable tiles. Yellow and muted green corner squares are visual markers. The colored spawn caps are interpreted as health bars. Two additional low mint strips near the spawns identify the actual launch triggers, which pass bullets and activate once per contact. Side margins contain the duel HUD.

## Map rotation

The selection reel plays the supplied `CSGO Case Click.mp3` whenever a card center crosses the selection pins. Its imported Roblox audio is `rbxassetid://92334355914521` (NOVA Map Cycle Click); the shared ID and playback volume are in `src/client/ReelAudio.luau`, used by both map and crate rolls. Audio is preloaded on each client, overlapping clicks keep their sample tails, and playback stops when the reel closes. Click spacing follows the reel's slowdown and no skipped clicks are replayed in a burst after a delayed frame.

The rotation includes Split Circuit (01), Crossfire (02), Skyline (03), Hourglass (04), and Nexus (05). The four new layouts trace screenshots 214830, 214842, 214905, and 214925 on a 40 × 30 grid. Crossfire and Nexus retain the small asymmetries in their references. Purple tiles block players and shots; dark blue tiles block players; light blue tiles block shots; green tiles are launch triggers.

When two queued players pair, the server chooses a map. The reel and map reveal take 4.8 seconds, followed by a 4.7-second face-off and the full three-second countdown. Movement and firing unlock together. Both rematch votes start a new shuffle, excluding the previous map when another map is available. Each lobby selects independently. Valid maps saved by the editor enter the rotation on the next Play session. Invalid maps are skipped with a Studio warning.

### Pre-match face-off

During the last 4.7 seconds of Selecting, Player 1 enters from the lower left and Player 2 from the upper right. The blue and red frames show the equipped square skins. Beneath each display name are career wins, losses and the current win streak. Bots show their difficulty. The server sends these totals only at selection, including pending results on rematches. Standard and Party Games share these totals across human opponents.

`src/client/Faceoff.luau` uses the same server deadline as the reels. Sound Effects controls the pitched rise, impact and processed spark sounds. Reduced Effects keeps the skins, names and static lightning, skips the shake, flash, flying sparks and crackle, and softens the impact. The Studio `NOVA/party` integration test checks both clients at the reveal, countdown and rematch.

### Duel soundtrack

Final Signal starts when the face-off opens. Its bass hit lands with the collision and three higher notes mark the countdown. Combat starts on the first beat of Grid Rush (134 BPM), Phase Shift (142 BPM), or Redline (150 BPM). Both clients choose by lobby number and round. Rematches rotate tracks and results fade the music out over 0.38 seconds.

Run `python tools/compose_duels.py` with NumPy and FFmpeg to render the original stereo masters in `assets/duel-music/`. Roblox asset IDs and mix levels live in `src/client/DuelMusic.luau`.

## Tournament

Select **Play → Tournament** below the three duel cards. Each server fills a bracket in join order. You can leave the queue until four players join. The two semifinals run concurrently, and both winners advance automatically. Every series is first to two wins. Draws replay after the same five-second intermission. Follow both scores on the live bracket or the full bracket between games.

Once play starts, a Veteran NOVA Bot takes over a disconnected player's seat, including health and series score. A bot can advance but receives no prize. The human champion earns ten Season 1 crates. Individual games award no XP or random crate rolls. Completed human games still count for duel stats and quests. Career stats count an entry when the bracket fills and a win on the deciding final game. The profile saves the win and crates together under one receipt.

## Party Games

Select **Play → Party Games** or step on the pink pad to the right of Standard 1v1. The two queues are separate. You can play a party round against a bot while waiting. A human party rival ends the warmup and starts a fresh session. Sidewall stations **03** and **04** start direct Party Games sessions. Stations **01** and **02** and private Bot Duels use standard rules.

The server chooses the map and one shared modifier. A second reel below the map scrolls in the opposite direction and lands just after the map, within the same 4.8-second reel window. The countdown and HUD show the selected modifier. Each rematch picks a different modifier and starts from the base config.

| Modifier | Effect on both players |
| --- | --- |
| One Shot, One Kill | Start with 1 HP. Simultaneous lethal hits still draw. |
| Ricochet | Shots bounce up to three times off shot-blocking tiles and arena edges. A fourth impact removes the shot. |
| Big Bullets | Triple diameter and collision radius, with 70% of normal speed. |
| Triple Shot | One input sends a center shot and two side shots at ±12°. Each deals one damage. |
| Double Bullet & Player Speed | Double projectile speed and horizontal movement speed. |

Party Games awards the usual XP and crate rolls for the opponent type. Completed rounds against human opponents, including rematches, count toward career stats, leaderboards, win streaks, ordinary duel quests and Party Games quests. The four career boards retain their stores. The retired scoring challenge has no active data store, remotes or leaderboard in this build. Its historical scores are untouched.

The menu image is in `assets/play-menu/v2/party-games.png` and uses Roblox image `112962640577501`. Run `game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(1,"NOVA/party")` in Edit to check both entry paths, paired rolls, match rewards and rematch selection.

## Duel rules
A/D move, Space jumps from a surface, and gravity brings the player down. Each left mouse press launches one shot at the opponent's authoritative center when the request arrives. Direction is frozen for the flight. The server accepts increasing integer shot IDs for the current round only. Impacts in the same simulation step are applied together; simultaneous lethal impacts draw. Both players must vote for a rematch. Lobby returns the player to the 3D lobby. A combat disconnect gives the remaining player a win, and they may choose to wait for a new opponent. New arrivals cannot enter an active duel.

## Duel session score and rematch limit

The left rail shows **Session Score** for Player 01 (blue) and Player 02 (red), the current **Match N / 11**, completed matches, and draws. The first duel counts toward the score and limit. Rematches keep the same tally; each completed win/loss or draw counts as one match, exactly once. Draws award neither side a session win. These scores are separate from career win streaks.

After the **11th completed match**, the session ends, rematches are rejected by the server, and the results show **Session Complete** with a **30-second lobby return countdown**. Players can use Lobby or open their earned chest sooner; both remaining players automatically respawn in the 3D lobby when the timer expires and must queue again. Rewards still save through the existing pipeline. Leaving or disconnecting cannot reopen the completed session. Changing opponents or queueing again starts at 0-0; other active duels remain independent.

Direct sessions at the sidewall stations use the same 11-match limit, score, and rematch votes. On expiry or when a player selects **Join queue**, the station hands them to the public queue for that mode. Party Games stations pick a new modifier on each rematch.

`SessionMatchLimit` and `SessionReturnDelay` live in `src/shared/Config.luau`. The logic suite includes session boundaries, draws, disconnects, early departures, score resets, blocked rematches, and automatic seat cleanup. The real two-client Studio check is `game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(1,"NOVA/session")`; it plays eleven duels through rematch buttons and checks both clients' scoreboards, blocked extra votes, automatic return, and fresh requeue.

## Server firing limit and live tuning

All duels share a server-enforced **12 shots per second** limit, with at least 1/12 second between accepted shots per player. Excess requests are discarded, never queued, and their shot IDs cannot be replayed later. Idle time cannot accumulate a burst. Only accepted shots spawn projectiles or count toward career shot totals in eligible matches. This limits firing speed without banning players for fast input.

Use Roblox Studio's built-in **File > Open Configs** panel as the live administration control. Create a **Number** config named **`NOVA_MaxShotsPerSecond`**, initially **12**. Stage edits for Studio testing, then **Publish now** in that panel to distribute a new limit to running servers that contain this implementation. Only whole numbers **1-60** are accepted. Roblox's propagation can take several minutes; the server applies received changes to all duel modes, including existing sessions.

`ShotLimiter` owns the policy and `FireRateConfig` loads/refreshes it through `ConfigService`. A missing key uses 12. Invalid values or temporary service errors retain the last valid cap. Inspect `ServerScriptService.NOVA` attributes **MaxShotsPerSecond** and **FireRateConfigStatus** in the test server to see its effective limit and configuration status. No client/admin RemoteEvent can change the cap, and no API key is stored in the game.

For a temporary test-server override, run `game:GetService("ConfigService"):SetTestingValue("NOVA_MaxShotsPerSecond", 6)` in the **Server Command Bar** during Play; clear it with `ClearTestingValue("NOVA_MaxShotsPerSecond")`. Testing overrides affect only that Play session. The gameplay scripts require an initial place publish before this protection and subsequent live config changes reach online players. See [Roblox Experience Configs](https://create.roblox.com/docs/production/configs).

## Career stats and global leaderboards

Open **Career stats** in the 3D lobby for matches played, wins, losses, win/loss ratio, current and longest win streak, accepted duel shots fired, crates opened, and best map. **By map** lists each played map's matches and W/L/D record. Best map means most wins, then highest win rate, then stable map ID for ties. A player with no wins has no best map; a positive win count with no losses shows an infinite W/L ratio. The summary includes draws. The menu uses large text, scrolling on phones, and controller navigation, and closes when entering matchmaking.

Completed duels count once per player. An active-combat disconnect gives the survivor a win and the departing player a loss; both count a match. Leaving during queue, map selection, countdown, or after an already recorded result adds nothing. Draws and losses end the current streak; longest streak survives. Shot totals use only server-accepted duel shots and are recorded when that duel ends, including combat disconnects. Party Games use the same rules against real players. Bot duels and warmups never affect stats or streaks. Single, triple and five-crate openings count every consumed crate once, including duplicate cosmetic rolls; reopening an old receipt never adds another opening.

Career stats share the existing leased inventory profile. Match callbacks enqueue ordered server events, save in bounded batches, and acknowledge only committed result keys. Ambiguous saves retain their exact candidate, and crate consumption and its opening count commit together. Existing profiles recover the historical `openSequence` as crates opened. Previously unsaved match/shot history cannot be reconstructed and starts at zero with this update. Career stats carry over when a player prestiges.

Four global top-10 boards sit on the sidewall for **Matches Played**, **Longest Win Streak**, **Wins**, and **Crates Opened**. Existing boards keep their positions. Rankings use separate `NOVA_Stats_Matches_v1`, `NOVA_Stats_Streak_v1`, `NOVA_Stats_Wins_v1`, and `NOVA_Stats_Crates_v1` OrderedDataStores, with atomic maximum updates. Only saved profile totals feed them. Boards show local changes immediately and coalesce global writes/refreshes on a 60-second cycle, retry failed writes, and reseed from saved career totals on login. Studio uses session rankings and never reads or modifies live stores. Cross-server ranking/persistence requires a published-server check.

Run the local suite normally for the pure stats cases. In Studio Play, `require(game.ServerStorage.NOVAUnitTest.RunUnitTest)("Stats")` also runs the inventory-service queue fixtures. In Edit, `game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(1,"NOVA/stats")` runs the real two-client stats flow.

## Quests

Open **Quests** in the 3D lobby (below Career stats). The launcher shows a mint badge with the number of rewards ready to claim. The menu has **Daily**, **Weekly**, **Career** and **Expert** tabs. Each row shows the objective, a progress bar and the reward. Click a finished quest to claim it; the server checks the claim and grants the XP.

- **Daily**: three quests from a pool of eight, 250–500 XP each. They reset at 00:00 UTC.
- **Weekly**: three quests from a pool of eight, 1,500–3,000 XP each. They reset on Monday 00:00 UTC.
- **Career** has six quests, including **Cosmetic Collector**, which tracks 5, 15, 30, 60 and 100 unique non-default cosmetics already owned or acquired later.
- **Expert** holds harder career quests, starting with **Untouchable**. Its lifetime flawless wins and claimed tiers carry over.

Both career groups use five tiers paying 500, 1,000, 2,500, 5,000 and 10,000 XP. Tiers 2, 4 and 5 also grant bundles of Season 1 Crates, Double XP tokens or Double Crates tokens, as shown on each quest. Tokens are stored until activated in Class setup. A tier claim saves its inventory bundle and claimed status together.

Every player gets the same daily and weekly quests, derived from the day or week number, with no two quests of the same type in one set. A finished quest that is not claimed before its reset pays out automatically, and the menu says so the next time it opens. Double XP tokens do not double quest XP. Human Party rounds advance both ordinary duel quests and Party quests. Bot duels give no quest progress.

The chest card below the daily and weekly quests tracks how many challenges are complete. Finish the full set to claim 3 daily or 10 weekly Season 1 Crates with the shop's chest reveal. An earned chest bonus left unclaimed goes to inventory when its rotation resets.

After a duel, the XP recap adds a **Quest progress** section with up to four quests that the match moved, finished ones first.

Quest progress uses the same server match event as career stats and commits in the same inventory save, so a replayed result cannot count twice. Crate openings count in the crate's own transaction. Duels now also record shots landed and wins without taking a hit (`shotsHit`, `flawlessWins`); older profiles start both at zero. Quest state is stored under `quests` in the `NOVA_Inventory_v1` profile. XP goes to the separate progression profile only after the inventory save that records the claim, so a failed save cannot pay twice; a server crash between the two saves can lose that XP.

`src/shared/Quests.luau` holds the pools, goals, XP and inventory bundles. Removing a quest from a pool drops it from saved lists on the next load.

## Collections

Open **Collections** in the 3D lobby (below Quests) to browse every skin, bullet skin, tracer, background and sound effect. Tabs split the list by rarity. Each row is one set, and locked pieces are grayed out. An item without a set gets its own row with empty slots. Click any item, owned or locked, to preview it on its own. The preview also says how to unlock the item, with its live crate chance (`src/shared/UnlockInfo.luau`). Crates and boost tokens are consumables and are not listed.

A set that mixes rarities appears once, under the rarity most of its pieces share; the colored bar under each piece shows its own rarity. `src/shared/CollectionRows.luau` builds the rows from the catalog, so new items and sets appear automatically.

The **Limited Time** tab lists events. Opening one shows its sets in the same rows, rarest first, with **All events** to go back. Limited items appear only there, so they do not count toward the regular tabs or the All items total, and the inventory lists them only once owned. To add an event, put an entry in `src/shared/LimitedEvents.luau` and set `limited` to its ID on the items.

## Christmas packs

Twenty-five sets of a skin, bullet skin, tracer and background: 5 Common, 5 Uncommon, 4 Rare, 4 Epic, 4 Legendary and 3 Cosmic. Each set is one self-contained module in `src/shared/holiday/` with its own names, artwork IDs and drawing code, and shares no shapes, palette or motion with the others. `ChristmasPacks.luau` lists them in order. `HolidayVisuals.luau` only handles what every set needs: sprite loops, visibility, Reduced Effects, cleanup, and keeping trails upright when a shot travels left.

Motion and light grow with rarity. Commons are still. Uncommons loop eight frames with no glow. Rares and above loop sixteen; Rares add a soft light, Epics a glow and moving cards, Legendaries effects outside the square, and Cosmics orbiting sleighs, searchlights or black fire timed to the skin's own loop.

The render scripts are in `assets/christmas/skins/<pack>/`. `_tools/go.sh <pack> <Module>` renders a pack, builds its sheets and previews the real Luau motion code without opening Studio.

## AI opponents

Players can duel a server-run bot in two ways. While waiting alone in the 1v1 queue, the waiting screen offers four difficulty buttons under **Play a bot while you wait**. The player stays in the queue: when a real opponent arrives, the bot duel ends at once with no result or reward, and the real duel starts with a new map roll. The blue **Bot Practice** beacon to the left of the queue pad opens a private room that never matches with other players.

The four difficulties are **Beginner**, **Intermediate**, **Experienced** and **Veteran**. They differ in fire rate, aim error, how often they notice and dodge incoming shots, reaction time, how much they stand still, and how quickly they move to find a clear shot. `src/shared/Bots.luau` holds these values. A bot sets the same move, jump and fire inputs a player can send and obeys the shared server fire limit. Its shots aim at the player with a small random error; it does not lead its target.

Bots close long gaps to give opponents less time to dodge. A bot holding fire can take a shot as soon as cover clears. In Party Games, bots open fire sooner and reposition faster when blocked. Ricochet and Triple Shot bots keep firing while they move to find a clear path, since a bounce or side shot can still connect. Dodging accounts for the extra radius in Big Bullets.

After a bot duel, **Rematch** starts the next duel immediately and the difficulty buttons change the bot for the next duel. Bot duels have no 11-match limit. The session score still counts wins against the bot.

Bot duels pay a share of PvP XP by difficulty. Completion and win payouts are 40 and 120 XP on Beginner, 60 and 180 on Intermediate, 80 and 240 on Experienced, and 100 and 300 on Veteran. An active Double XP token doubles these payouts. A win over a bot rolls for a crate at half the player's saved crate chance. If the roll misses, the saved chance grows by 8% on Beginner, 12% on Intermediate, 16% on Experienced or 20% on Veteran, capped at 100%. Bot losses and successful bot rolls leave the saved chance unchanged. Bot duels do not count toward career stats, win streaks, leaderboards or quests.

Bot crate receipts carry `bot=true` and a chance below the online minimum of 25%. A server running an older version rejects a profile that holds one, so publish this update to all servers together; the receipts expire after 24 hours.

The local suite simulates bot-versus-bot duels to check that each difficulty beats the one below it, and that a Veteran bot defeats a player who stands still on every map in the rotation.

## Lobby crate display

The Season 1 crate display sits to the right of the spawn deck. **Browse crates** opens the Shop directly to the crate bundles. The normal shop confirmation handles purchases. The Blender source and GLB export are under `assets/season1/`. The generated place includes the imported Roblox mesh references.

The Christmas Crate (`crate_christmas`) has its own Shop tab and lobby stand prompt. It awards one Christmas cosmetic per opening, with per-item odds available through **Items & odds**. The 1-, 5-, and 10-crate bundles are priced at 29, 116, and 232 Robux. The Shop opens Roblox checkout for these products. Artwork sources are in `assets/christmas/`.

## Daily check-in

The lobby's **Daily check-in** button shows a green badge when a reward is ready. Season One records one login day for each UTC calendar date the player is in the game. Missed dates leave the count intact. Each recorded day unlocks the next reward, and unlocked rewards can be collected later. The menu opens in the lobby when a reward is available and shows the complete schedule in one horizontal track. Existing profiles receive credit for their previously recorded check-ins.

| Days | Crate days (1, 4, 7 of each week) | Double XP days (2, 5) | Double Crates days (3, 6) |
| --- | --- | --- | --- |
| 1–7 | 1 crate | 1 × 15-minute token | 1 / 2 × 15-minute tokens |
| 8–14 | 2 crates | 1 × 30-minute token | 1 / 2 × 30-minute tokens |
| 15–21 | 4 crates | 1 × 60-minute token | 1 / 2 × 60-minute tokens |
| 22–28 | 8 crates; day 28 gives 10 | 2 × 60-minute tokens | 2 / 4 × 60-minute tokens |

Day 29 gives **10 crates**. Day 30 earns the **Event Horizon** cosmetic pack. Each logged-in day after day 30 gives **10 crates**. Tokens enter inventory and can be activated from **Class setup**; claiming does not start their timer.

`src/shared/DailyRewards.luau` defines the schedule. Day 30 grants Umbra Flux (skin), Rift Pearl (bullet skin), Void Current (tracer), and Gravity Well (player background). The permanent entitlement carries over from the previous streak system. Profiles that earned day 30 before the pack was available receive all four cosmetics at their next load. The pack is exclusive to the daily rewards schedule.

The streak, monotonic claim sequence, rewards and pack entitlement share the existing leased `NOVA_Inventory_v1` profile. The server chooses the date and reward, rejects stale or replayed request keys, and only confirms successful saves. Save retries retain the exact pending candidate. Older profiles migrate to an unclaimed streak without changing existing inventory. Studio uses session data and never writes live player inventories.

After a successful saved claim, the reward uses the shop's token flip/lift/stamp animation, counter-rotating golden rays, impact rings, sparks and stamp sound. The celebration shows the awarded quantity, keeps boost tokens stored until activation, and returns to the check-in menu with Continue. It appears above the scrolling forecast on phones and respects Reduced Effects. Failed or duplicate claims do not play it; closing the menu, entering a challenge or resizing clears the effect.

## Levels and prestige

Players start at level 1 and reach level 55 before choosing a prestige. Click the compact top-left level card to open progression, then use the **Requirements** tab to unlock the next prestige. The first click explains the reset; **Confirm Prestige** performs it. Each of the ten prestiges resets level to 1 and current XP to zero. After reaching Prestige 10 level 55, **Become Prestige Master** keeps level 55 and unlocks levels 56–1,000. Prestige Master level 1,000 is the final cap. Prestige is available only in the 3D lobby, outside matchmaking.

After the server confirms a prestige, the new icon appears in grayscale, grows and lifts while changing to full color, then stamps down with a short squash and rebound. Golden radial rays counter-rotate behind it, with a soft aura, an expanding impact ring, and sparks. The reveal displays the new prestige and item name, then returns to Progress automatically or through Continue / controller Back. Closing progression or entering a challenge cancels the effect and releases its resources. Failed requests do not animate. Grayscale image passes preserve the original artwork's exact alpha and geometry; assets and upload records are in `assets/ranks/reveal/`.

A completed duel gives its winner **300 total XP** and its loser **100 XP**. Draws give both players 100 XP. A combat disconnect gives the survivor 300 XP; the departing player receives none. Queueing, map selection, countdowns and abandoned duels do not award XP. Each round finishes and awards rewards once, including rematches. The match result shows the earned XP.

Results animate an itemized XP recap: **Duel completed +100 XP**, plus **Victory bonus +200 XP** for a win. Each row pops in and counts up, followed by its contribution filling the progression bar. Every crossed threshold gets a level-up pulse before the bar continues toward the next level. The recap finishes at the server's exact final level and XP, with a total and levels gained. At level 55 or Master 1,000 it shows the cap instead of a nonexistent next level. Rematch votes do not replay the recap; a new round gets a fresh recap. Rematch and Lobby stay available during the animation.

`XPRewards` creates server receipts with the pre-award rank, item list, total, and final rank. `XPRecap` renders them without awarding XP or changing saved progression. Future XP-granting activities can use the same receipt format.

`src/shared/Progression.luau` owns the tunable rewards and XP curve: the step from level 1 to 2 costs 100 XP, then each step costs 25 more. Master levels keep the level-55 cost of 1,450 XP per level. Excess XP is discarded at level 55 until prestige is chosen, and at the final cap. Lifetime XP survives prestige.

The compact lobby card contains only the rank icon, numeric level, and XP bar. Clicking anywhere on it opens a four-tab progression panel. **Progress** shows the current rank, XP toward the next level, and lifetime XP. **Prestiges** shows all twelve icons in a scrollable collection with Current, Unlocked, Next, Ready, or Locked states. Selecting any card opens its **Requirements**, including the previous prestige's level-55 prerequisite, reset behavior, and progress toward eligibility. The server remains authoritative for prestige actions. Load errors and prestige responses appear below the Requirements action when relevant; XP-per-win advertising is absent from this UI. **Packs** previews the four animated cosmetics for any rank and lets players redeem the set after reaching that rank. The enlarged panel scales up to 130% while fitting within the viewport, with no subtitle, completed-prestige statistic, or status/control-help footer.

The progression panel and Settings close each other when opened. Character movement is blocked while progression is open, including clients without a legacy PlayerModule. Entering a queue closes it and releases movement. Controller Y / Triangle opens progression, LB / RB switches tabs, and B closes it. The close button and Escape also dismiss it; Escape can open Roblox's system menu. A confirmation is cleared when closing the panel or changing tabs/targets.

At three consecutive duel wins, a fire icon and the current streak count appear on both left-hand duel player cards and below the rank on lobby nameplates. Counts include server-recorded results immediately while the existing career save completes; losses and draws clear the display. The original transparent sprite and generation prompt are in `assets/streak/`, and the shared display lives in `WinStreak`.

Nameplates above lobby characters show their display name and rank; the Roblox player list also shows Level and Prestige. Both duel seats show an avatar headshot and full rank from matchmaking through the result screen. Thumbnail loading happens independently of gameplay and is cached per user.

Twelve original cartoon icons identify Prestige 0, Prestiges 1–10, and Prestige Master. The icons appear in the lobby card, overhead nameplates, duel player panels, and animated XP recap, with rank and level text retained. The set progresses from a basic bronze chevron through jeweled weapons to an infernal crown, void phoenix, celestial dragon, and the winged cosmic Master crest. Sources, prompts, a contact sheet, and Roblox asset provenance are in `assets/ranks/`; selection and asset IDs live in `src/shared/RankIcons.luau`. Images load only as their ranks are displayed.

Five additional original sprites identify the Progress, Prestiges, and Requirements headers and locked/unlocked states. Their transparent PNGs, exact generation prompts, and approved Roblox upload IDs are in `assets/ranks/menu/`; runtime IDs are in `ProgressionArt`. `ProgressionInfo` derives the collection states and prerequisites from the existing progression rules.

Published servers store profiles in `NOVA_Progression_v1` using atomic updates, a per-server session token, and a 180-second lease renewed every 30 seconds. Failed loads never replace a saved profile with defaults; the progression panel reports the failure, retries, and challenges wait until the profile is available. Failed saves retry, retain pending progression in memory, and report the delayed save. Profiles save on prestige, periodically, on departure, and during shutdown. An expired lease stops progression changes until renewal succeeds. Studio uses session-only progression without reading or changing live profiles.

## Inventory

The **Inventory** button sits directly beneath the Level card in the main lobby. Xbox **X / PlayStation Square** also opens it; LB/RB changes categories, B closes the reveal or menu, and Escape dismisses it. Inventory, progression, and Settings close one another. Inventory blocks lobby movement and closes when entering a queue. Desktop uses tabs, an item grid, and a preview/details panel; narrow screens use a stacked, vertically scrollable layout with readable controls. Selecting a card scrolls to its preview on narrow screens.

Categories are **Skins, Bullet Skins, Tracers, Backgrounds, Sound Effects, and Crates**. Search, rarity filters, favorites-only filtering, and Equipped/Rarity/Name sorting operate on owned items. One cosmetic per category can be equipped; unequipping returns to its always-owned default. Backgrounds customize the duel player card. Skin colors, bullet colors, projectile tails, and shot sounds apply in real gameplay, including Party Games. These are development cosmetics; final collectible skin artwork is intentionally deferred. Defaults preserve NOVA's original appearance and silent shot sound.

Players receive no sample collectibles or crates automatically. From the **server Command Bar during Studio Play**, grant a sample bundle:

```lua
game.ServerScriptService.NOVA.GrantInventory:Invoke(game.Players:GetPlayers()[1], "samples")
```

The bundle grants all current cosmetics, boost tokens, and ten Season 1 crates. For just five crates, use `:Invoke(player, "crate_season1", 5)`. Individual stable IDs are in `src/shared/InventoryCatalog.luau`; for example `skin_mint` or `card_nebula`. This tool is a server-only BindableFunction, accessible to trusted developer server code; it has no client remote, chat command, or public admin UI. In a published server, trusted server-side invocation changes that player's saved inventory. Studio grants are session-only.

Opening a **Season 1 Crate** consumes one crate and grants one server-selected cosmetic. A scrolling reel slows onto that exact reward, using the map roll's click sound as cards pass the pins. The received sprite is prepared during the spin and immediately lifts, grows and stamps down at landing, with the prestige animation's golden rays, rings and sparks. Continue appears after two seconds. Duplicates become **Shards**, spendable in **Shop → Shards**. Crate details disclose rarity odds. The drop table and duplicate values live in `InventoryCatalog`; rewards do not affect combat statistics. The server checks ownership, lobby membership, profile readiness, request rate, and the opening cooldown. A bounded history of request receipts makes connection retries idempotent, including after a profile reload; the animation never grants rewards.

Crate menus offer **Open 1**, **Open 3**, and **Open 5** when the corresponding quantity is owned. Batches commit all rewards in one inventory save and replay the same consecutive opening receipts on retry. Three or five vertically stacked reels start 0.24 seconds apart, use independent click-sound pools, and settle at slightly different times. Each revealed reward can be equipped. When crates remain, **Open again** appears after single openings, and batch results also offer another batch when affordable. Continue remains purple. Reduced-effects mode skips reel motion and shows the same reward controls.

Crate details include **View contents**. The scrollable grid lists only the selected crate's eligible rewards, from Cosmic down to Common, with artwork, item name/type, ownership and the actual per-item drop chance. Within a rarity, collections appear alphabetically with unassigned items last, then lower-chance items and names within each collection. Selecting a card opens its focused preview; Back returns to the grid. Contents remain available without owning a crate. Its Open crate button uses the normal server opening flow. Thumbnails load only around visible rows to bound cosmetic VFX work.

The Season 1 Crate replaces NOVA Test Crate and Items Batch 1 Chest. Both legacy balances migrate one-for-one into `crate_season1` on profile validation, including favorites and recent opening receipts. Retry keys remain idempotent. Completed elimination wins roll for the new crate. Its pool automatically includes eligible skins, bullets, tracers, backgrounds, sounds, and boost tokens. Prestige rewards are claimed through Progression. Season 1 reserves rarity totals of Common 30%, Uncommon 25%, Rare 20%, Epic 13%, Legendary 8%, and Cosmic 4%, then splits each total equally among active items of that rarity. Rarity/deletion edits recompute those per-item shares. If a rarity has no eligible items, its budget is omitted and the remaining rarity totals normalize proportionally. Crate details label them as drop chances per opening, sort rarities from most to least likely, and show the per-item chance when weights are equal. The preview and decorative reel use the same reward weights as the authoritative server draw; configured Item Editor weights are respected. The graphite case artwork and editable Blender scene are in `assets/season1/`, with its uploaded icon ID in `src/shared/SeasonOne.luau`.

On a decisive elimination, a brief black cut opens a 1.32-second close-up of the final shot. The server supplies the last straight segment and both contact positions. A separate client arena replays up to four tiles of travel with the target frozen at contact. The result is already settled. Draws and disconnects skip this replay.

The **VICTORY**, **DEFEAT**, or **DRAW** title slams into the map with two shockwaves. Victory and defeat have separate sound cues rendered by `tools/compose_results.py`. The three-second banner fades out before results controls appear. Held fire inputs must be released and rapid clicking must stop briefly before the transition can finish. XP and crate popups wait behind the banner. Reduced Effects skips the replay and shockwaves, fades the title in and softens the result cue.

Crate earning uses a persistent personal chance starting at **25%**. Completed elimination wins get one server roll: a hit grants a Season 1 Crate and resets the chance to 25%; a miss multiplies it by 1.5. Completed losses multiply it by 1.2 without a roll. Chance caps at 100%, guaranteeing the next eligible win. Draws, disconnects and abandoned rounds do not change it. The result popup follows the XP recap, pops in the Season 1 case with a lit circular arc, spins an arrow to the committed landing angle, and then shows the unlock or animated increase. Reduced Effects skips the long spin. Open now is available only after a saved winning roll; Save for later/Continue returns to results. The server chooses and commits the roll, grant, chance and deduplication receipt together; the client animation cannot award anything. Match receipts retain a 24-hour expiry ledger and 64 recent display receipts, including misses and losses, so retries/reloads cannot reroll or multiply twice. Old profiles start at 25% without changing existing crate balances. Tuning is centralized in `src/shared/CrateDrop.luau`.

Published servers use `NOVA_Inventory_v1` with atomic UpdateAsync writes and a per-server 180-second lease, renewed every 30 seconds. Ownership, equipment, favorites, quantities, Shards, and recent crate receipts are saved. Invalid or failed loads never overwrite a profile with defaults; errors are shown and retried. Expired leases block mutations, and delayed saves retain pending changes for retries. Studio uses session data without accessing live profiles. Cross-session persistence needs verification in a published server; Studio API access is unnecessary for these previews.

The six original transparent category/launcher sprites were made with the NOVA UI Sprites skill and built-in image generation. Sources, exact prompts, asset IDs, moderation results, and a dark-background review sheet are under `assets/inventory/`; runtime IDs are in `InventoryArt`. Crate animation uses native UI transforms and TweenService.

Skin artwork is always the square combat body. `SkinVisuals` shares the same 128px atlas cells across duel bodies, inventory cards (including locked items), focused previews, crate reels, reward stamps and the Item Editor. Classic and sample skins use solid squares in their catalog colors. The Skins tab also uses a square. Legacy chestplate mappings are removed; the original uploaded-asset records remain in the Batch 1 manifest as history. The artwork generator now uses the square body for skin exports too.

The **Prism Veil** Blender pack adds four Legendary cosmetics: `skin_prism_veil`, `bullet_prism_pearl`, `tracer_prism_flow` and `card_prismatic_sky`. The square skin plays a 16-frame glass-panel loop; the circular pearl bullet rotates its highlight; the sky drifts crystals and a spectral sweep. Prism Flow uses continuously animated native ribbons, glass shards and sparks rather than a trail sprite sheet, with reduced object counts for Reduced Effects and high concurrency. These items are available in the inventory and Item Editor. The Season 1 Crate includes these cosmetics; inclusion and odds can be adjusted in the editor. Editable Blender scenes, the animated review, original reference and approved upload records are in `assets/prism-veil/`.

## Developer controls
Studio-only diagnostics and automated tests are gated by RunService:IsStudio(). Balance defaults are in ReplicatedStorage/NOVA/Config. The map and tile catalog are adjacent modules. Production has no configuration remote.

During Studio Play, switch the Command Bar to **Server** and use `game.ServerScriptService.NOVA.TestXP:Invoke(game.Players:GetPlayers()[1], "cap")` to fill the first player's current rank to level 55, or Master to level 1,000. Replace `"cap"` with a whole XP amount such as `5000` to grant exactly that amount. The returned table reports the new rank and eligibility, and the UI updates immediately. Use the normal Requirements tab to confirm a prestige, then run `"cap"` again to test the next one. This server-only BindableFunction is created only in Studio, has no client remote, uses session progression, and disappears when Play stops.

Press **F4** in a Studio client. **Show masks** displays tile and player bounds, spawn crosses and one-step projectile traces. Click the parameter name to cycle through five settings, then use **+ / −** to adjust the running server. **Set duel lane** moves both players onto an unobstructed platform in the current map during combat for repeatable shooting tests. The panel records phase changes, tuning and hits. Runtime adjustments last for the current server. Edit the Config source to change future sessions.

## Open and play

Open `build/NOVA.rbxlx` in Studio. For a fresh checkout, run `python tools/build.py` at the repository root to generate that file using Python 3 and its standard library. In Studio, select **Server & Clients**, choose **2 clients**, and start the session. Solo Play intentionally opens a one-player lobby. Use keyboard and mouse or a connected gamepad. Tilt the left stick sideways past its dead zone to move at full speed. Releasing or reversing horizontal input stops or reverses movement on the next simulation tick, including in midair. Press Xbox A or PlayStation Cross (×) to jump. Pull RT/R2 once per shot.

The lobby cycles through **Afterimage** and **Night Current**, two original instrumental house tracks made with synthesized sounds. Playback is local to each player and pauses when they enter a queue or a duel. It resumes when they return to the 3D lobby. The playlist and volume are in `src/client/LobbyMusic.luau`.

Player positions display directly from server updates at 60 Hz. Jumps immediately apply their configured upward impulse and then follow gravity. Network travel time still affects when an input reaches the authoritative simulation.

Hold Space or Xbox A / PlayStation Cross (×) to jump again automatically whenever the player lands on a solid surface. Release to finish the current arc and stop jumping. A short tap performs one jump. Opening the Roblox menu, losing focus or disconnecting the controller clears held input.

## Control settings

Click **Settings** in the top-right corner of the main lobby, including through Roblox's controller cursor/GUI navigation. **View / Touchpad** stays reserved for Roblox's native navigation mode and does not open Settings. Settings are hidden and unavailable in the 2D duel screens, including queues and results. F2 has no settings shortcut. The **Audio** section has independent **Music** and **Sound effects** mute toggles. Music covers both the lobby and duels. Sound effects include button hover ticks and clicks, the pre-match buildup, shots, reel clicks, and reward reveals. Menu buttons share two preloaded sounds from ButtonAudio. Mouse entry and gamepad selection tick, while activation clicks on mouse, touch, or gamepad. Mobile movement and fire controls are excluded. Both choices are saved to the player's inventory profile. The menu has separate **Keyboard + mouse** and **Console controller** tabs for Move, Jump, and Fire. Click a binding and press its replacement. PC movement has separate left and right keys. Console movement accepts the left stick, right stick, or D-pad. Jump and Fire accept keyboard/mouse inputs on PC and controller buttons on console.

Bindings apply immediately. Duplicate assignments are rejected. Escape closes settings. During rebinding, View/Touchpad cancels capture and passes through to Roblox navigation; Menu/Start and Backslash also remain available to Roblox. The native cursor pauses while capturing a replacement binding and is restored afterward. Gameplay releases held movement/jump and passes input through while the controller cursor is active. Controller navigation, Done, and Reset defaults work from either tab. Opening settings releases held movement and jump. Entering a challenge closes the menu. Done closes the menu and saves both sets of bindings. Defaults are A/D, Space, left mouse, left stick, A/Cross, and RT/R2.

Published servers load and save preferences per player in `NOVA_ControlPreferences_v1`. Studio uses session preferences without reading or writing live player data. If profile storage is unavailable, bindings still work for the current session and the menu reports that status. Bindings survive rematches and character respawns.

## Level editor

`plugin/NOVALevelEditor.lua` is a Studio plugin for painting duel maps. Install it by copying the file into Studio's local plugins folder, then restart Studio:

```bash
cp plugin/NOVALevelEditor.lua "$LOCALAPPDATA/Roblox/Plugins/"
```

Open it with **Plugins → NOVA → Level Editor**. Pick a map in the sidebar or click **New map**. Select a tile, then left-drag on the grid to paint and right-drag to erase. **Mirror** paints both halves and places the second spawn opposite the first. **Check map** runs the same compiler the game uses. **Save** writes a ModuleScript to `ReplicatedStorage.NOVA.Maps`. **Set active map** chooses the map shown while waiting for a rival; live duels use the map rotation. Without an active map the waiting screen shows Split Circuit.

Maps saved in Studio are part of the place, not this repository. To copy one into `src/shared/maps/`, start the local bridge at the repository root and keep it open:

```bash
python tools/map_bridge.py
```

Then open the map in the editor, Save it, and click **Export to repo**. The first export asks you to allow the plugin to reach `127.0.0.1`; choose Allow. The bridge listens only on this PC, accepts only map data modules, and writes `src/shared/maps/<MapName>.luau`. Run `python tools/build.py` afterwards to include the map in the generated place.

**Delete map** removes the open map from Studio and deletes `src/shared/maps/<MapName>.luau`. Click it twice within five seconds to confirm. The bridge must be running; the repo file is deleted first, so a failed request leaves both copies in place. Studio's Undo restores the Studio copy only; restore a committed repo copy with `git checkout -- src/shared/maps/<MapName>.luau`. If the map was active, the game returns to Split Circuit. Split Circuit cannot be deleted.

## Item editor

`plugin/NOVAItemEditor.lua` is a companion Studio plugin for managing existing cosmetics and crates. Copy it beside the Level Editor in `$LOCALAPPDATA/Roblox/Plugins/` and restart Studio. Open **Plugins → NOVA → Item Editor**.

The **Collections** tab groups existing themed sets automatically and lists other items under **Unassigned items**. Choose **New collection**, enter a name, then use **Add / move individual items** to search all item types and add members. Items already in another collection can be moved with **Move here**. **Show members** provides **Edit item** and **Remove** controls; removing a member leaves it unassigned. Each item row has a **Rarity** button that cycles through its valid rarities, including **Chest** for crates. This works in member lists, Unassigned items, and the add/move picker, with the same Undo/Redo and Save behavior as the item details editor. Deleted items must be restored before changing rarity. Collection names can be edited, and **Remove collection / keep its items** dissolves the group without deleting its cosmetics. Empty custom collections are retained. Search and rarity filters also work on collection cards.

Collection edits share the editor's Undo/Redo, **Save to place**, **Reload / discard**, and **Export to repo** flow. Membership is stored separately from artwork/set metadata, crate pools and player ownership. Existing version-1 inventory edits remain compatible; optional `collections` definitions and per-item `collectionId` overrides persist the new groups. No inventory edits are changed just by opening the tab. Restart an existing `tools/item_bridge.py` process after upgrading so it accepts the new export fields.

- Browse the same six type tabs as the inventory: Skins, Bullet Skins, Tracers, Backgrounds, Sound Effects and Crates. Large item cards show the existing inventory artwork, name and rarity; the selected item opens in the details panel. Text and inputs use 18–26px type, with 16px secondary metadata. Search names or stable IDs within the active type. IDs remain fixed so renaming preserves player ownership and equipment.
- **Rarity: All → …** cycles the rarity filter, including Chest. It combines with the active type and search. Turn on **Multi-select**, click item cards or **Select visible**, then click **Delete selected** twice within five seconds. Selections span types and filters; the editor reports hidden selections. **Clear selection** resets them. Bulk deletion is one undoable change, protects required items, and rejects the whole operation if it would empty a crate.
- In **Sound Effects**, select an item and use **Play sound preview** beneath its artwork. The same button stops playback or cancels loading. Previews use the inventory's clip and pitch settings, stop when switching items or closing the editor, and work in Studio Edit mode. The silent default is labeled **Silent / no sound**.
- **Delete item** requires two clicks within five seconds. It removes the definition from the runtime catalog and all crate pools when saved. Defaults and the duel reward chest are protected. Use **Show deleted → Restore item** to restore a definition, or **Undo / Redo** before saving.
- After deploying the saved catalog, players receive duplicate-value Shards for retired items on their next profile load. Owned/equipped cosmetics refund once; stacked crates refund per remaining copy. Equipped items fall back to defaults and retired favorites are removed. The login notice lists removed names, quantities, per-item refunds and the total; **Got it** acknowledges it durably. Shards, item removal and the notice commit together in the leased inventory load, so load retries and repeated logins cannot pay twice. Rates are Common/Uncommon 10, Rare 25, Epic 60, Legendary 150 and Cosmic 500 (Chest uses 60). The existing wallet cap applies; the notice reports the amount actually credited. Restoring a definition does not re-grant compensated ownership. Studio previews use session data only.
- Select a crate to include/exclude cosmetics, enter each item's percentage, or set rarity totals across included items. The contents list groups rewards by type and shows each item's icon. Excluded items have no chance of being drawn. **Normalize chances to 100%** rescales the included percentages proportionally. Saving rejects empty crates, invalid rewards and configured totals other than 100%. Deleting an item removes it from every pool and rescales the remainder.
- **Check changes** validates all edits. **Save to place** writes `ReplicatedStorage.NOVA.InventoryEdits` with Studio Undo support. Start a new Play session to load the updated catalog. Save the place normally to keep changes between Studio sessions. Reload refuses to discard staged changes until clicked twice, and Save detects changes made outside the editor.
- For repository persistence, run `python tools/item_bridge.py` (or double-click `tools/item_bridge.cmd` on Windows), then click **Export to repo** after saving. The Windows launcher keeps startup errors visible. If port 34873 is busy, a bridge may already be running; use that bridge or close it before restarting. It listens only on this PC at port 34873 and writes only data to `src/shared/InventoryEdits.luau`. The first export may ask you to allow localhost access. The Level Editor's bridge stays on port 34872. Run `python tools/build.py` for an updated generated place.

Both the client and the server read the edited catalog. Crate details calculate the current odds, including the duel reward chest. The Season 1 Crate uses fixed rarity totals and equal chances within each rarity for eligible rewards. Explicitly customized pools use their configured item chances; Reset to rarity-based chances restores the automatic tier split. Renaming preserves chances; rarity and deletion edits recompute automatic tier shares. Cosmetic art and effect metadata remain intact. This editor changes catalog definitions; it does not grant items or edit live player profiles.

## Prestige cosmetic packs

Progression → **Packs** contains Bronze Chevron through Cosmic Star, covering Prestige 0–10 and Prestige Master. Each of the 12 packs has a square skin, circular bullet skin, tracer, and player-card background. Players can preview every rank and press **Redeem pack** in the lobby once they reach it. Existing players can redeem earlier ranks. All four cosmetics use the turquoise **Prestige** rarity and are available to equip from Inventory or Class Setup after redemption.

The server checks the saved rank and commits all four pieces in one inventory update. Repeat claims return the existing ownership. Season 1 Crates retain their own reward pool.

Run Blender in background with `blender -b -P tools/render_prestige.py` to regenerate the editable loops and the 12 atlases in `assets/prestige`. Run `python tools/preview_prestige.py` with Pillow to verify the cells and regenerate the animated proof. The runtime asset IDs are in `src/shared/PrestigeAssets.luau`. Reduced Effects holds the first animation frame.

To regenerate just the Prestige 10 Celestial Dragon pack, run `blender -b -P tools/render_prestige.py -- 10` and `python tools/preview_prestige.py --rank 10`. These write the `prestige-10-celestial-dragon` Blender project, atlas, and preview in `assets/prestige`.

## Source-to-Studio mapping

| Repository directory | Studio parent | Responsibility |
| --- | --- | --- |
| `src/shared` | `ReplicatedStorage.NOVA` | Config, TileCatalog, Map1, ControlBindings, Progression, ProgressionInfo, ProgressionArt, PrestigeRevealArt, XPRewards, RankIcons, InventoryCatalog, Inventory, InventoryEdits, InventoryEditorModel, SkinVisuals, InventoryArt, Stats, Quests, PartyModes and Bots |
| `src/shared/maps` | `ReplicatedStorage.NOVA.Maps` | Map data modules for all five arenas |
| `src/server` | `ServerScriptService.NOVA` | Server, LobbyWorld, Lobbies, Match, Movement, Combat, DuelPads, StatsWorld, StatsLeaderboards, CareerLeaderboard, ControlPreferences, ProgressionService, ProgressionStore, InventoryService, InventoryStore, Bot and StudioTest |
| `src/client` | `StarterPlayer.StarterPlayerScripts.NOVA` | Client, Hud, LobbyHud, PlayMenu, MapRoller, ProgressionHud, ProgressionMenu, PrestigeReveal, XPRecap, RankIcon, Portrait, Widgets, Arena, Input, ControlSettings, SettingsMenu, InventoryMenu, InventoryRetirementNotice, InventoryPreview, InventoryStyle, CrateReveal, ItemUnlock, ReelAudio, StatsMenu, QuestsMenu and Diagnostics |
| `tests/unit`, `tests/cases` | `ServerStorage.NOVAUnitTest`, its `Cases` folder | Runner, fixtures, performance profile and acceptance cases |
| `tests/integration` | `ServerStorage.NOVATesting` | Multiplayer session driver and per-client input probe |

LobbyWorld builds `Workspace.NOVALobby` and the night lighting at server start unless the place already contains a NOVALobby, so a hand-edited lobby in Studio is kept. The build maps `.server.luau` to Script, `.client.luau` to LocalScript and other `.luau` files to ModuleScript. At runtime the server creates State and Input under ReplicatedStorage.NOVA. Each client creates PlayerGui.NOVA. Only a named Studio integration run clones the input probe into test clients.

## Shards and Collection Keys

Open **Shop → Shards** to spend duplicate rewards or select **Buy Shards** to see the Robux packs. Every exchange includes a confirmation and shows the balance that will remain. Stored boost timers start in **Inventory → Class setup**. Direct Robux purchases in the Double XP and Double Crates tabs still activate immediately.

| Stored boost | 15 minutes | 30 minutes | 60 minutes |
| --- | ---: | ---: | ---: |
| Double XP | 500 | 800 | 1,550 |
| Double Crates | 750 | 1,200 | 2,350 |

Prices are in Shards. A Cosmic duplicate pays for the shortest XP boost. Double Crates follows the roughly 1.5× price ratio in the Robux shop. Longer boosts reduce the cost per minute.

**Collection Key** costs 2,500 Shards, equal to five Cosmic duplicates. In **Collections**, select **Unlock with key** on a missing piece, then choose **Use 1 Collection Key** and **Confirm unlock**. The server verifies the player owns another non-default cosmetic from the same collection. Only missing pieces available from active crates qualify, including available holiday items. This preserves prestige and daily rewards. One key grants the exact item selected and does not equip it.

| Shards | Robux | Developer product | Shop sprite |
| ---: | ---: | ---: | ---: |
| 200 | 49 | 3746550890 | 82356629338327 |
| 425 | 99 | 3746550936 | 88961183961641 |
| 900 | 199 | 3746550961 | 93881039078331 |
| 1,900 | 399 | 3746551011 | 88857340381527 |
| 4,000 | 799 | 3746551029 | 117812660510603 |
| 8,500 | 1,599 | 3746551050 | 107225889008875 |

The 200 pack costs 49 Robux. The larger packs increase Shards per Robux, up to about 30% more per Robux for the largest box. Product IDs and prices are in `ShopCatalog`. Roblox controls checkout prices. Each product is a fixed grant processed by the existing `ShopService` receipt handler, with the same 64-receipt history. If a pack exceeds the wallet cap its receipt stays pending until there is room. The exchange sequence, balance and purchased item are saved together. Collection Keys use the inventory count `token_collection_key` outside the crate pools and timed boost list.

The source artwork and 512 px PNGs are in `assets/shop/shards/`. ForgeGUI used the Season 1 crate and XP token as references. The first two shard icons and the key came from ForgeGUI. The other four use the same crystals in compositions built by `render.cjs` with Node, `pngjs` and `@resvg/resvg-js`. The key sprite is `rbxassetid://121087280690191`.

## Reproduce the MCP deployment

1. Open a baseplate or the generated place. In the Roblox MCP connection, run `list_roblox_studios`, select the intended ID, and check `get_studio_state` for Edit mode.
2. Run `python -X utf8 tools/build.py --sync --service ReplicatedStorage` in this repository. Pass its complete stdout as the `code` argument to the Studio MCP `execute_luau` tool using that ID and the Edit data model.
3. Repeat for `ServerScriptService`, `StarterPlayer` and `ServerStorage`. Each batch checks object class and the NOVAOwned attribute before updating existing objects. Name conflicts stop the batch. The sync uses ScriptEditorService so changes are visible in the editor. Source control is authoritative for NOVA-owned scripts.
4. Run the checks below. For a new online experience use Studio **File → Publish**, select the personal creator and keep the new experience private. For subsequent updates, confirm the intended place and use Publish on that connected place. Only players with access to the private experience can join online. [Roblox publishing guide](https://create.roblox.com/docs/production/publishing/publish-games-and-places)

## Run the acceptance checks

For local logic checks without Studio, install the official [Luau CLI](https://github.com/luau-lang/luau/releases) and run `python tools/check_logic.py --luau <path-to-luau>`. This runs the progression, profile storage, match rewards, match, lobby, movement, combat, Party Games, and map rotation cases with a minimal module/Vector2 environment. It does not emulate Roblox UI, networking, or real DataStores.

Use `--stock-inventory` when checking tests that assume the original item rarities and loot pools; this substitutes an empty inventory-edit fixture in memory without touching saved `InventoryEdits.luau`. Collection validation/grouping tests are included. Run `python tools/test_item_bridge.py` for the collection export contract checks.

In a running Studio **server** data model, execute each line separately.

```lua
return require(game.ServerStorage.NOVAUnitTest.RunUnitTest)()
return require(game.ServerStorage.NOVAUnitTest.Profile)()
```

For the end-to-end test, stop Play and use the following in the Studio **Edit** data model. This test starts a real local server, adds a second Roblox client, drives keyboard and mouse input, and ends its own session. The result contains a pass flag and an observation log.

```lua
return game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(1,"NOVA/acceptance")
```

The performance gate is a p95 server simulation step below 12 ms over 90 samples with 120 simultaneous projectiles on Map 1. The sample measures simulation CPU time and excludes rendering and transport. See [the acceptance record](ACCEPTANCE.md) for the observed results.
