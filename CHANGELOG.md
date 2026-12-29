# Changelog

## 2.88.5
- Advanced templates can now use native displays for player and target auras, missing buffs, dispels and stacks when combat hides aura data.
- Improved spell rank, cooldown, range, usability, item and totem checks. Visual health, mana and cooldown thresholds can work when the game hides raw values. Sound and chat still require readable values.
- Maelstrom spell selection now supports hidden stack counts. New Fire Nova templates work against single targets. Existing alerts and profiles keep their settings.

## 2.88.4
- The Maelstrom · colors template now uses the game's native stack display when combat hides stack counts. Sound and chat reactions still require readable counts.
- New copies show a single gold icon at three stacks, orange at four and green at five. Existing alerts keep their settings. To start at three, set the stack trigger to At least 3.

## 2.88.3
- Improved Maelstrom Weapon visibility in combat by handling opacity outside the game's aura container.
- If the stack graphic fails to initialize, the addon now tries to show the spell icon and stack count. It retries the graphic once outside combat.
- Use `/sha maelstrom` during combat to check the display mode, threshold and opacity without reading protected stack counts.

## 2.88.2
- Preview graphic presets before selecting them. The icon arc shows one spell icon per stack.
- Find multipart pictures under Graphics → Stacks. A 5× badge means five parts in one picture. Hover to watch it fill.
- Drag the bottom right corner of the turquoise frame to resize an individual picture or a group in both Normal and Advanced. The mouse wheel still works.

## 2.88.1
- Find soft arcs, one icon per stack and Copy look under Graphics. Use Effects for fill order, glow, counters and timers.
- Click Back to graphic to leave the stack icon preset. Previous graphic restores the earlier layout in the current session or draft. Default graphic restores the built-in artwork and layout.
- Grouped spell priority controls under Priority. In Advanced, Reactions now describes changes to color, size or sound. Updated search, tooltips and help in both editors.

## 2.88.0
- Larger text, clearer spacing and a wider alert list. Search now finds more settings, including class buff requests and blessing priorities.
- Added contextual help in both editors and a clickable stack preview in Overview. Compare the last two stacks without changing your alert.
- Editing another alert no longer interrupts active event timers or breaks fallback displays in combat. Advanced alerts with custom artwork follow updated normal trigger settings.
- Improved hotkey detection for spell ranks, macros and trinkets. Reduced repeated updates and improved duplicate totem warnings.

## 2.87.6
- The totem bar now marks your active totem in red with an exclamation point when it detects the same totem from another shaman in your party or raid subgroup. Grounding, Earthbind and Tremor are excluded.
- Other shamans' totem durations are estimated. The warning can persist if a totem is destroyed early. To turn it off, uncheck “Mark duplicates in red” in the totem bar settings.

## 2.87.5
- Reduced repeated range, resource and aura checks in combat. Advanced alerts now respond to matching casts on the next frame and group rapid aura updates.
- Fixed stale stack previews, cooldown checks and dimming after moving or resizing individual graphics. The buff bar retries unavailable spell names.
- Prevented false Stormstrike reset flashes after unreadable cooldowns. Improved recovery when the game temporarily blocks a display update.
- A failed Advanced display no longer stops other alerts. The editor distinguishes display errors from group priority. Existing alerts and profiles are preserved.

## 2.87.4
- Ready alerts now use the same learned spell rank for usability, range, cooldown and conversion to Advanced. A conflicting spell name no longer overrides a clear result for the spell ID.
- Improved fire totem checks when only the spellbook reports a learned spell. Existing alerts and profiles are preserved.

## 2.87.3
- Fire Nova now works on a single target by default. The separate boss toggle has been removed. The fire totem reminder can appear while Fire Nova is on cooldown.
- Dragonbreath Chili has its own buff bar slot and timer alongside Well Fed.
- Improved settings search and reduced repeated totem checks. Use `/sha nova` to check Fire Nova status.

## 2.87.2
- In the Fire Nova overview, enable the new single-boss option to show Fire Nova and its fire totem reminder even below your minimum enemy count. Other targets keep their usual limits. The option is off by default.

## 2.87.1
- Fix overlapping controls when opening Advanced for the first time. Edit stacks, effects and arc shapes directly in the Effects tab in both editors.

## 2.87.0
- Create alerts from a spell name, link or active aura on one page. Open existing alerts, undo a change in the stack preview and review artwork selections before applying them.
- Find alert and addon settings from a searchable overview. Group stack effects, counters and timers with the preview. Keep equipment and help separate from display settings.

## 2.86.0
- Compare spell artwork during setup. Add 96 soft arcs and 208 geometric designs while retaining existing artwork and profiles.
- Preview stack stages, customize the final stack, and create alerts from equipment and enchantment spells.
- Use native aura displays for eligible advanced player buffs and stacks when counts are unavailable in combat.

## 2.85.4
- Keep Maelstrom Weapon visible at half opacity in combat when the target is missing or out of range. Retry native stack display after login and support clients with aura slots but no aura groups.
- Choose a fill direction for stacked copies and multipart artwork. Direction follows the layout automatically. The last piece can glow or pulse. Existing alerts retain their original sequence and effects.

## 2.85.3
- Add One icon per stack under Position for Maelstrom Weapon. The fallback display now also reveals one icon per stack when stack counts are readable.

## 2.85.2
- Add a centered placement grid with optional snapping and live dimensions for each picture. Hold Shift to drag freely.
- Move and resize individual pictures or a complete alert directly on screen. Quick layouts, a temporary hide-editor mode and cycling through overlapping pictures are available in both editors.
- Combine Multiply, Cutout or Opaque blending with optional Glow, Shadow or Neon effects in both artwork editors. Existing alerts keep their appearance.

## 2.85.1
- Choose Auto, Normal or Additive blending for artwork in both editors, including pictures with a preset blend mode.
- Offer both Firewater items on the Juju Might slot for melee and track their shared buff timer.
- Introduce Advanced with a six-step interactive tour on the next options visit. Try stacks, colors and layered displays without changing any saved alerts. The full tour remains available under All pages.
- Simplify the editor by hiding irrelevant controls, labeling comparisons and moving custom image paths behind a button.
- Return to the same alert with Normal and keep pending advanced edits marked with an asterisk. Hide the redundant Back to alerts link inside the editor.
- Use the same seven color presets and custom picker in Normal and Advanced. Artwork keeps its original colors by default. Choose None to remove a tint.
- Update layer offsets while typing. Show trigger names for meters and correct ready-state percentages.

## 2.85.0
- Combine up to four display layers on one alert. Add a cooldown ring to an icon, place text over artwork or add a segmented bar.
- Customize colors, borders, icon shape and placement. Drag the preview handle to resize a bar or ring.
- Use the same artwork gallery and layout controls in both editors. Preview animations while editing and choose pulse, fade or bounce in Normal.
- Hide the options background image by default. Existing preferences are preserved.
- Match the original artwork, tint, mirrored positions and per-stack graphics when editing classic alerts in the advanced editor.
- Share one searchable list across Normal and Advanced views. Switch views without losing rules and restore the original after conversion.
- Add an Advanced view alongside Normal. Combine triggers, conditional styles, dynamic text, group layouts, item and cooldown checks, load filters and actions.
- Add a draggable preview, test sliders, live diagnostics, undo and redo, templates and single-alert sharing. Advanced alerts are stored separately and included in profiles.
- Preserve Fire Nova thresholds and fire totem positioning when exporting settings.

## 2.84.0
- Choose blessing priority and individual class buffs per specialization. Automatic chat requests for a newly received unwanted blessing are off by default, stored separately from profiles and limited to once per minute outside combat.
- Show missing class buffs on the buff bar when providers are present. Click a question mark outside combat to ask in group chat. Enhancement prefers Kings, Might, then Wisdom.
- Reset reused cooldown icons when the spell or item changes and refresh newly learned spells. Keep legacy totem bars counting down between events.
- Bring expired buffs back to the missing-only bar and keep choices open when auras change without moving buttons.
- Highlight remaining time below five minutes in gold and below one minute in red. Keep main-hand and off-hand enchant checks separate on older clients.
- Share the food check with the buff scan and skip repeated idle scans when the bar is disabled.
- Compare raid consumables by the cost of the missing quantity. Count equivalent elixirs and firewater together and reuse price lookups within each refresh.
- Show stock in a dedicated column, add a missing-item count and show the cost of each missing quantity on hover.
- Drop items or spells into the alert search, paste links, or combine names and IDs. Use Tab and Shift + Tab to browse results.
- Match German umlauts and their ae, oe and ue spellings. Reuse picture search terms while typing.
- Cancel layer drops below the last row of a short column.

## 2.83.0
- Keep long layer lists inside the window with pages. Double-click to edit, or Shift-click an arrow to move an alert to the front or back.
- Enter exact alert sizes (16–1000 px) and opacity (5–100%). Adjust size, opacity and coordinates with the wheel or hold Shift for steps of ten.
- Undo the last position change per alert, including dragging and centering. Hover over Undo to see the previous coordinates.
- Stop sound previews when switching pages or playing another sample. Use Stop on supported clients. Live warnings keep playing.
- Restart the three-second timer on repeated alert tests. Scan shared sounds only for the open sound or supplies page.
- Use the built-in modern dropdowns for sounds, layout and fonts even without the game menu API.
- Keep focused edits through refreshes and restore saved values with Escape. Clear unfinished input when switching alerts or supplies.
- Update color previews without refreshing all options. Ignore stale color and drag callbacks after changing settings.
- Stop resizing when the window closes during a drag.
- Jump to matching picture styles from an empty search without retyping the query.
- Ask before exporting over pasted text. Limit profile names to 32 characters and disable Save for blank names.
- Remember the last settings page during a session. Return directly to the alert or clear an empty search.
- Keep long alert descriptions clear of the tabs. Hover over the heading or Details for the full text and alert status.
- Fit dropdowns to their labels and open them upwards near the bottom of the screen. Disable import when the exchange field is blank.
- Keep checking enabled food and weapon buffs while the warning is hidden. Skip disabled supply checks and avoid overlapping sounds during tests.
- Share aura scans across alerts and update layers once at login and on full profile loads.
- Refresh only the picture grid when paging through artwork.
- Right-clicking an alert now updates the clicked alert even when another one is selected.
- Search alerts by item ID or several words. Scroll three rows at a time or hold Shift to scroll a page.
- See result counts in the picture browser. Search by filename and press Enter to use a single match.
- Skip idle cooldown animations and reuse the alert layer order between changes.
- Reject malformed text profiles before replacing existing alerts.
- Reduced the addon size with lossless PNG compression. All artwork retains its original resolution, colors and transparency.

## 2.82.2
- New installations start with the author's current layout. Stored settings stay as they are.
  - Maelstrom Weapon and Fire Nova no longer pulse; Fire Nova is a little smaller.
  - Maelstrom Weapon lies in front, right behind "Fire totem missing"; the alerts added later have their place in
    the order of layers.
  - "Fire totem missing" shows the plain fire totem.
  - Lightning Mastery, Elemental Devastation and the earth, water and air totem alerts stand in the middle below the
    character; mana potion and rune high above it; Clearcasting at the place of Stormstrike.
  - The totem bar is a little smaller and sits slightly lower.
  - Lightning Shield and Clearcasting start switched on again. Water Shield starts for Enhancement and Restoration,
    Flametongue for Elemental, Fire Nova for Elemental and Enhancement and without a mana threshold. The Grounding
    Totem alert, still off, is set to combat only, when castable, with priority while the target casts.

## 2.82.1
- "Mana potion: drink now" and "Rune: use now" go away again when you pass them over for ten seconds. The time
  starts when your mana falls below the threshold; the alert returns when your mana has been above it in between
  or the potion or rune is ready again after use. Change or switch off the time under Conditions ("Show for at
  most"). Where the game keeps your mana secret, the alert stays up, because the moment cannot be told.
- A display time no longer runs out while a mana threshold keeps the picture invisible.

## 2.82.0
- Two new alerts for boss fights: "Mana potion: drink now" and "Rune: use now". They show once your mana is low
  enough, as in the sim: the potion below 75 % mana, the rune below 70 %. Elemental below 80 %. Only while a mana potion or a
  Demonic or Dark Rune is in your bags and not cooling down. Change the percentage under Conditions.
- With "Show key bindings" the alerts show the key of the potion or rune on your action bars.

## 2.81.3
- "Flame Shock: switch target" asks for the third enemy too. Back on a target that already carried Flame Shock the
  hint went silent, so it stopped after two targets; now it stays while another enemy nearby is without it.
- An alert no longer fades behind a picture that may not be visible at all.

## 2.81.2
- "Flame Shock: switch target" no longer looks transparent: Earth Shock and Frost Shock at the same place now give
  way entirely while the hint is up, instead of staying pale on top of it.

## 2.81.1
- The buff bar has a place for each weapon hand: the oil or stone the sim takes for your specialization. It shows
  whether one is on the weapon and for how long; a click applies it to that weapon. Can be switched off in the
  bar's settings.
- Raid consumables follow the sim's current presets again: Elemental takes the Major Spellblasting Potion.
- The Flasks of Natural Accuracy, Aggression and Swiftness can be ticked by Elemental and Restoration too: hit, crit
  and haste count for spells as well. The buff bar tells the four flasks apart.
- New to tick: Juju Flurry, Caustic Smog Potion, Potion of Elemental Purging, Potion of Beast Slaying, Restored
  Healing and Mana Potion. The combat potions count twice per try in the raid shopping.

## 2.81.0
- Select rotation priorities for Elemental, Enhancement and Restoration.
  Recheck learned spells when talents or the spellbook change. Keep custom priority rules.
- Test the rotation with enabled spells learned by your character, even outside combat.
  Show fewer icons when fewer spells qualify.
- Add an optional Lightning Bolt alert for Elemental with three artwork styles.

## 2.80.0
- Edit priority and cooldown dependencies on the new Rotation tab.
- Undo the last profile save, overwrite, deletion, load or import until reload.
  The options window asks before overwriting a profile. Failed operations keep
  the undo step. Reject empty, truncated or structurally damaged imports.
- Duplicate a custom alert from Spell & aura. Copies start disabled and can
  be positioned independently. Editing a title now survives UI refreshes.
- Refuse ambiguous reset and delete commands. An unknown alert key can no
  longer reset all settings.
- Restore all custom alerts in local profiles. Reject text imports with over
  40 custom alerts before changing settings. Keep multibyte names intact.
- Flag priority loops and overlapping cooldown rules in the editor. Hover for
  details and remove missing alerts individually from rotation lists.
- Count repeated priority entries once. Deleting an alert clears its links.
  New alerts skip IDs still referenced in older profiles.
- Add an optional combat rotation preview with up to three ranked spell icons, hotkeys and adjustable size and position.
  Test the layout outside combat and save it in profiles or text exports.
- Group ranks of the same spell in the preview and check health and mana
  thresholds when the game exposes their results.
- Keep separate debuff refresh timers when switching between identifiable targets.
  Priority and cooldown previews now respect the chosen early refresh window.
- Release priority when a timed alert expires. Inverted cooldowns no longer affect
  interrupt priority or dim other alerts during their lead time.
- Check spell readiness once per spell per rotation update. Show all selected spells
  in rotation tooltips and let each list be cleared or restored to its preset.
- Create an alert from a spellbook drag, name, ID or readable aura. Ten templates cover
  cooldowns, readiness, stack thresholds, buffs and debuffs. Sound and combat-only mode are optional.
- Add short labels to pictures and icons. Search within the current picture style and jump
  back to the selected image.
- Paste several spell IDs together. Page through long ID lists and remove any individual ID.
  Switching alerts clears unfinished ID input.
- The cooldown picker supports long lists, spellbook drops, moving icons in either direction
  and ten levels of undo per totem bar. Resetting the whole bar asks for confirmation.
- Search alerts by name or spell ID and filter by enabled or disabled. Enter opens the first
  match and Escape clears the filters. The sidebar now shows your scroll position.
- Use the mouse wheel over a picture to flip through pages and update the enlarged preview.
- The guided tour now covers the buff bar and raid shopping.
- In raid shopping, hide items you have enough of with
  “Only missing items”. Missing prices only count for items you still need.
- Keep the existing Auctionator list when there is nothing to buy or an item cannot be exported.

## 2.79.13
New: a window tells what is new
- The first time you open the options after an update that brings something new, a small window
  names it in a few sentences, with a button that opens it. This time: the raid shopping, the buff
  bar and the question about a mixed build
- It shows once per update. `/sha news`, or the button "What's new?" on the Help page, opens it
  again. Whoever opens the options for the very first time gets the guided tour instead

The buff bar and the raid shopping are easier to find:
- Both have an entry of their own in the menu on the left of the options, right under the totem
  bar. The page holds the settings of the bar, or the shopping window itself. `/sha buffs
  options` and `/sha shopping` still open them as windows of their own
- The buff bar names the specialization whose list it follows, in its settings and on its handle.
  With a mixed build the list can be another one than you expect: `/sha spec ask` sets it

Supplies, raid shopping:
- What goes on the weapon is on the list now, as the sim sets it for each specialization: Shadow
  Oil for an Enhancement shaman (it works beside Windfury Weapon), Wizard Oil for Elemental,
  Lesser Mana Oil for Restoration, stones for warriors and rogues, and so on. Whoever chose kinds
  for the weapon stock by hand gets those instead
- Items that need a profession, such as the Goblin Sapper Charge, are left out when the character
  does not have it. The bag warning no longer misses them either
- What you tick yourself in the item list under Supplies, Raid consumables, now counts for the
  shopping list and the buff bar even without "Only what I ticked". Rum can be ticked by every role
- The sliders for the raid night reach further: up to 20 bosses and up to 100 wipes

## 2.79.12
Supplies, the window "Raid shopping", now with quantities for a raid night:
- Three sliders at the bottom set the night: hours (4 from the start), bosses (10) and wipes (4).
  From these every row tells how many you need and how many you carry, such as 2/28, and the
  price column how many are still to buy times the price. The sum is what the whole night costs
- Buffs count by how long they last, plus one for each wipe, because death takes them; a flask
  survives death. What is used in the fight counts per try, bosses plus wipes: potions and runes
  two (their cooldowns are separate, so both work in one fight), bombs and dynamite three,
  everything else one
- The durations are those of Classic until the addon has seen a buff on you: from then on its real
  duration counts. The tooltip of a row says how its number comes about and whether the duration
  is still assumed
- "Send to Auctionator" passes the quantities along and leaves out what you carry enough of. The
  cheapest cover of elixirs now compares what the whole night costs, not one piece

Supplies, raid consumables:
- The window "Raid shopping" shows the specializations of your class as buttons under the title.
  A click shows what another specialization needs, for when you respec for a boss, and "Send to
  Auctionator" sends that list. Nothing else changes: alerts, the bag warning and the buff bar
  keep following what you play. `/sha shopping ele` opens the window on a specialization
- The Dark Rune now stands in for the Demonic Rune throughout: with a known price it is the row
  to buy, without one the Demonic Rune still names it and it goes to Auctionator all the same.
  Until now it only showed when Auctionator already knew its price
- The bag warning "Raid consumables missing" counts an equal item for the one on the list: Dark
  Runes for the Demonic Rune, a meal with the same buff for the one the sim takes
- New button "Back to the sim's list" next to the item list under Supplies, Raid consumables: it
  undoes every tick set or removed there

## 2.79.11
New: the buff bar (off from the start; `/sha buffs`, or the button "Buff bar" at the top of the
Supplies page):
- A row of icons, one for each kind of raid consumable the sim takes for your specialization:
  flask, food, the Blasted Lands group and one per group of elixirs, scrolls and Jujus. Red: the
  buff is missing. Green: it is on you, with the time left. Grey: missing and none in your bags.
  Each icon shows how many you carry
- A click takes what is missing. While the buff is on you only shift-click takes another one, so
  nothing is wasted by accident; in its last five minutes a plain click does again
- Under the mouse an icon unfolds what else fits its place: other elixirs of the same group you
  carry, and what suits your role. Another elixir of the same group on you fills the place, and
  so do other buffs that give at least as much
- Settings (right-click the blue handle, or `/sha buffs options`): always visible, only while
  something is missing, or only under the mouse; only what is missing; hide what you do not
  carry; hide in combat; row or column; icon size; lock. Drag the bar by its handle
- The bar follows the same list as the raid shopping, the ticks under Supplies included when
  "Only what I ticked" is set there. In combat the game keeps buffs secret and locks the buttons:
  the bar then shows the state from before and catches up after the fight

New: with a mixed build a window asks what you play
- When a second talent tree holds at least half the points of the strongest, the points do not
  tell for sure what you play. After a talent change, and once after logging in, a window then
  asks for the specialization. Alerts, supplies, the raid shopping and the buff bar follow it
- The answer is remembered for that build: switching back to it applies it without asking, a
  clear build goes by the talents again. `/sha spec ask` opens the window any time. What you set
  by hand on a clear build stays untouched

Supplies, the window "Raid shopping":
- The list no longer waits for you to tick anything: it takes by itself what the sim uses for
  your specialization, and the title names that specialization. Until now it took the ticks of
  the bag warning under Supplies, Raid consumables, and stayed empty for whoever had unticked
  those
- New checkbox "Only what I ticked" in the window for the old way: then the items ticked under
  Supplies count, extras included
- The button "Raid shopping" now stands at the top of the Supplies page, always visible, no
  longer only with the raid consumables chosen

Shaman, totem pictures:
- New pictures of a plain fire totem in the WoW style (two) and in the simple style, to choose
  for "Fire totem missing" in place of the Magma Totem
- All totem pictures are a little narrower: fire, earth, water and air in every style

## 2.79.10
Supplies, raid consumables:
- New window "Raid shopping" in place of the chat lines: the button under Supplies, Raid
  consumables, or `/sha shopping`, opens it. One row per item with its icon, its name, what you
  already carry and the price. On top what to buy at the auction house, below what to farm or
  fetch, each with what the auction house has in its place; at the bottom what the cheaper cover
  makes unnecessary and the sum for one of each
- The tooltip of a row shows the item as the game does, then why it stands there: its price, what
  it stands in for, or where to get it (Juju, R.O.I.D.S. and the like)
- The button "Send to Auctionator" creates the shopping list there. The window follows your bags
  and works without Auctionator too, then without prices
- `/sha shopping chat` still creates the list at once and tells everything in the chat

## 2.79.9
Supplies, the Auctionator shopping list for raid consumables:
- Elixirs, scrolls and Jujus are no longer listed one by one but chosen so that every stat they
  give is covered for the least gold. The rule is the one of the sim: of each stat only the
  strongest elixir counts, the 2 % crit only once, and of each group only one works. With Elixir
  of the Mongoose for the crit, Strength then only needs a plain Strength elixir and no Grizzly;
  if another crit elixir plus a plain Agility elixir costs less than the Mongoose, those two go on
  the list. The chat says what covers the same for less and which ticked items are no longer needed
- Bound items the sim takes stay: Juju Power and Juju Might give more than anything sold. Beside
  the hint where to get them the chat now names the best the auction house has in their place
  (25 instead of 30 Strength and so on), and puts it on the list. For Demonic Rune that is the
  Dark Rune, for Rumsey Rum and Gordok Green Grog the Black Label
- Flasks, food, the buffs from the Blasted Lands and items that do more than their numbers say
  (Gift of Arthas, Bogling Root) stay as ticked; of meals with the same buff still the cheapest
- The values and stacking groups of about a hundred consumables come from the database of the sim

## 2.79.8
Shaman, after the priority list of the sim for Elemental:
- "Chain Lightning ready" stays silent for 15 seconds after you used Lightning Mastery while you
  fight a single enemy: the sim does not cast Chain Lightning then, and since Lightning Mastery
  takes its cooldown away, the alert used to stand there the whole time. From two enemies within
  20 yards it shows as before. The addon goes by its own clock of your casts; with enemy
  nameplates switched off it assumes a single enemy
- Two new sliders on the Conditions tab of the alert: "Pause for" (seconds) and "No pause from"
  (enemies)

Supplies, raid consumables:
- New: a shopping list for Auctionator. The button "Auctionator shopping list" next to the item
  list, or `/sha shopping`, creates the list "ShamanAlerts Raid" in Auctionator with every consumable that
  counts for your character. Of equal ones (two meals with the same buff, two elixirs with the
  same effect) it takes the cheapest by Auctionator's last scan. The chat shows each price, what
  you already carry and the sum for one of each
- What the auction house does not sell stays off the list and gets a hint where to get it
  instead: Juju Power and Juju Might (E'ko in Winterspring), R.O.I.D.S. and the other four from
  the Blasted Lands with the parts each one takes, Demonic Rune, Rumsey Rum, Gordok Green Grog.
  Bogling Root, Winterfall Firewater and Dark Rune get their hint when no price is known

## 2.79.7
- "Flame Shock: switch target" and the limit of three targets now also work when the game does not
  tell the addon who an enemy is (no name behind target and nameplates, as in combat): the addon
  then counts your target changes instead. Each change counts as a new target, so after switching
  back to an enemy the hint waits for your next Flame Shock there. Enemy nameplates are still needed
- "Earth totem missing", "Water totem missing" and "Air totem missing" have pictures of their own
  in the WoW style and in the simple style; until now there was only the painted one. Stored
  settings that still show the old painted picture get the new one once

## 2.79.6
Shaman, after the priority lists of the sim:
- New alert "Flame Shock: switch target": while your target already carries your Flame Shock and
  another enemy within 20 yards does not, it asks you to switch and put Flame Shock there too. It
  goes by the addon's own clock of your casts and needs enemy nameplates. On from the factory for
  Elemental and Enhancement
- Flame Shock is kept on at most three enemies at a time, as in the lists of the sim: with three
  others carrying it, "Flame Shock missing" and the hint stay silent. New setting "On at most N
  targets" on "missing" alerts on the target, 0 means no limit
- The hint stands at the place of the shocks and goes first there: while it asks to switch, Earth
  Shock and Frost Shock stand back. Interrupting still comes before everything
- "Earth Shock ready" no longer shows for Elemental, who only uses Flame Shock
- "Elemental Mastery ready" and "Chain Lightning ready" are on from the factory for Elemental
- "Fire totem missing" only shows with an enemy within 10 yards (the reach of Fire Nova): whoever
  fights at range does not need the reminder. As Elemental an enemy within 20 yards is enough,
  the reach of Searing Totem, which the sim places against a single enemy. The radius can be
  changed or the condition switched off on the Conditions tab; the other totem alerts have the
  condition too, switched off
- As Elemental Fire Nova only shows from two enemies in range, as in the list of the sim. New
  condition for this on the shaman's spell-ready alerts: "As Elemental only from N enemies"
- Fire Nova no longer stands back behind Stormstrike and the shocks from two enemies in range: in
  the lists of the sim it moves to the front against a group. Against one enemy it stays last. New
  condition for this on spell-ready alerts: "No standing back from N enemies"
- Stored settings follow where they still stand on the old default

## 2.79.5
- The discolored healing potions of WoW Forever count as healing potions: Lesser, plain,
  Greater, Superior and Major Discolored Healing Potion, for the supply warning and for the
  healing potion on the cooldown bar. The major one needs level 60
- New: reversed display, for every "missing", "is active" and "spell ready" alert, built-in or
  your own (checkbox "Reversed display" on the Conditions tab, or /sha set <alert> invert on).
  A "missing" alert then shows while the aura is there, with the time it has left under the
  graphic: Flame Shock only while it is on the target. An "is active" alert shows while the aura
  is missing. A "spell ready" alert shows while the spell is cooling down, with the time left of
  the cooldown
- Reversed, an alert only tells what is running: enough mana, the health of the target, the
  number of enemies, lead time, early refresh and the priority among the alerts do not apply,
  and no key is shown on the graphic
- "Time left below the graphic" on the Graphics tab switches the number off again

## 2.79.4
- New condition "Against a boss only from N enemies" on the Conditions tab: while the target is a
  boss, the alert only shows with at least that many enemies in range, the boss included
- Fire Nova uses it from the factory with three enemies: on a boss alone it stays away and the
  mana goes to the shocks and Stormstrike. Stored settings get it only where the mana minimum
  still stands at the factory's 50 %

## 2.79.3
- New condition "No mana minimum from N enemies" next to "Own mana at least": from that many
  enemies in range the mana minimum no longer applies, because against a group the spell is
  worth its mana sooner. The slider shows once a mana minimum is set; 0 switches it off
- Fire Nova uses it from the factory: against one or two enemies it shows from 50 % mana,
  against three or more whenever the mana is enough for it. From three enemies it deals as much
  damage per mana as the shocks. Stored settings get the exemption only where the mana minimum
  still stood at 50 % or was off; a minimum you set yourself stays as it is

## 2.79.2
- The weapon buff supply now counts shadow oil without ticking it: shadow oil goes on every
  weapon, so whoever carries more of it than of the stones or oil that suit the weapon is
  taken to use it. Before, an axe with shadow oil in the bags still asked for sharpening stones
- "Weapon stone supply" is now called "Weapon buff supply". With nothing suitable in the bags
  its warning says "Buy weapon buffs!"; with some left it names the kind that runs low
- The "Weapon buff" warning always says "Apply a weapon buff!". Its picture still shows what
  suits the weapon or the kind you picked

## 2.79.1
- "Water Shield missing" (the blue orbs above your character) only appears when you have taken
  the Water Shield talent, and then instead of Lightning Shield. Before, the addon also took a
  Water Shield it only found by name for learned, so Enhancement shamans without the talent saw
  the orbs all the time. To switch the alert off completely: open the options and right-click
  "Water Shield missing" in the list on the left, or untick "Enabled" on its page

## 2.79.0
- New supply warning "Food buff": in raids it reminds you to eat while no buff from food is on
  you. Every buff food counts, nothing to choose: the shared
  "Well Fed" buffs of WoW Forever, the older ones and the holiday foods. Rum and Dragonbreath
  Chili do not count, they work beside food. In combat the game hides your buffs, so the
  warning waits until the fight is over. Off from the start
- Raid consumables: besides what the sim takes, the list offers many more consumables from the
  sim's database that suit the role of your specialization, for example Elixir of the Grizzly,
  Elixir of the Whale, the flasks of the Titans and of Chromatic Resistance, Spirit of Zanza,
  buff food, protection potions and explosives. They count only once ticked; the sim's own
  choices are marked "(Sim)" in the list and count from the start
- The supply "Weapon stone supply" can count chosen kinds: a button next to the threshold opens
  the list of sharpening stones, weightstones, wizard oil, mana oil and, new, shadow oil. With
  kinds ticked it counts those whatever weapon you carry and warns about the scarcest; without
  a choice it keeps counting what suits your weapon and specialization. Shadow oil has no
  picture of its own yet and shows the icon of the item
- The supply warning "Weapon stones" is now called "Weapon buff" and warns only in raids, no
  longer in dungeons and battlegrounds: while a weapon carries no stone or oil at all; which one
  does not matter. Your shaman enchant still does not
  count. With kinds chosen for the weapon stone supply, the text names the first of them

## 2.78.6
- "Fire totem missing" is now an alert of its own that works together with Fire Nova. In a new
  installation it is switched on and stands at the place of Fire Nova: without a fire totem it
  shows a Magma Totem, with one standing Fire Nova takes over. It does not depend on the
  conditions of Fire Nova (mana threshold, enemy count, cooldown) and is not faded behind
  Stormstrike and the shocks, because the sim places the totems before everything else
- The alert only shows for a character who has placed a fire totem before, and with "Show only
  with enough mana" only while your mana is enough for the Magma Totem (or the Searing Totem)
- New picture: the Magma Totem, in three styles. The totem hint of the Fire Nova alert shows it too
- In a new installation the Fire Nova alert only shows while you have at least 50 % mana. Per
  point of mana Fire Nova is the most expensive spell of the list; when mana runs short it takes
  it from the shocks and Stormstrike. Runs in the sim (wowsims Forever, 9 December 2026): with
  the threshold Fire Nova never loses more than 2 % against the better of "always" and "never"
- Settings you already have stay as they are: the totem hint inside the Fire Nova alert, "Fire
  totem missing" at its own place and switched as you left it, Fire Nova at any mana. To switch
  over, untick "Without a fire totem show a totem instead" in the Fire Nova alert and press
  "Reset" in "Fire totem missing". The mana slider is "Own mana at least" on the Conditions tab

## 2.78.5
- Fire Nova and its fire totem hint only show with enough mana. "Only with enough mana" now
  also asks whether your mana is enough for the totem the hint wants you to place: the highest
  Magma Totem you have learned, otherwise the Searing Totem
- The fire totem hint only shows for a character who has placed a fire totem before. A shaman
  who never uses fire totems no longer sees a totem picture in every fight
- With these two limits Fire Nova is offered on a single enemy again in a new installation, as
  the sim list casts it. Settings you already have keep their enemy count

## 2.78.4
- Fixed: a fire totem picture stood on screen in every fight and ignored what you set. It was
  the fire totem hint of the Fire Nova alert, not an alert of its own, so switching off or
  moving another alert changed nothing. 2.78.3 had switched off the enemy count of Fire Nova to
  follow the sim list, which casts it on a single target too; with that, the hint showed
  whenever no fire totem stood. Fire Nova asks for several enemies again (four by default), and
  whoever had the count switched off by that version gets it back with the number they had

## 2.78.3
- As in the sim: Fire Nova also on a single target (it is the last spell of the list there; the
  enemy count is switched off once, also where you had set one), Mana Tide Totem for Elemental
  too and from 50 % mana

## 2.78.2
- Order: an alert already fades while the alert in front of it is in its lead time, the second
  before its spell is ready and its graphic already shows. Until now it only faded once that
  spell was really ready, so for a moment both stood at full strength side by side

## 2.78.1
- Order (Shaman): Flame Shock now stands in front of Stormstrike, Earth Shock and Fire Nova, as
  in the sim's list. Until now the order only knew the three "spell ready" alerts, so with Flame
  Shock or Maelstrom Weapon on screen nothing stepped back. Flame Shock takes precedence while
  it is missing and the shocks are ready; with a health threshold on its alert only on a boss,
  because in combat the addon cannot read the health of an ordinary enemy
- The fading is graded: for every alert in front of it, an alert becomes fainter by the set share
  once more, with 50 % that is 50, 25 and 12 %, never below 10 %. The default is 50 % now
  (30 % before); a value you set yourself stays
- An alert whose spell is still on cooldown no longer takes precedence over others

## 2.78.0
The alerts now follow the priority list of the WoW Forever sim (wowsims.com/forever).
- Order: Stormstrike before Earth Shock before Fire Nova. While a spell further up in the sim's
  list is ready, the ones behind it step back, so of these alerts the next spell stands out.
  An order you never changed moves to the sim's once; one you set yourself stays
- An alert that steps back in the order is no longer hidden but shown faintly (30 %), so you
  already see which spell comes next. The slider "Opacity while it steps back" on the Conditions
  tab sets it for all alerts; 0 hides them completely as before
- "Water Shield missing" now applies in every specialization as soon as you have learned Water
  Shield, and the Lightning Shield alert stays silent for a character who has learned it. With a
  mixed build the Water Shield alert no longer stays away
- Supplies: new warning "Raid consumables missing!" (off by default, like every supply). In a
  raid group or raid it lists what the sim takes for your class and specialization and is not in
  your bags: flask, food, elixirs, juju, Dragonbreath Chili and the like, potions, runes,
  explosives. On the Supplies page a button opens the list; a click on an item decides whether it
  counts. Oils and weapon stones stay with the weapon stone supply
- Off by default from now on, because the sim's lists do not contain them: Lightning Shield and
  Clearcasting. Settings you already have keep their switches; "Reset" brings the new defaults

## 2.77.7
- New on the Conditions tab: "Your specialization". It shows which specialization the addon
  reads from your talents (the tree with the most points) and lets you set it yourself. With a
  mixed build an alert that is limited to one specialization could stay away without a visible
  reason, for example "Water Shield missing", which is preset to Restoration. The choice
  applies to all alerts and supplies and is the same as `/sha spec`
- The Conditions tab is tidier: conditions that belong together ("at least" and "at most")
  stand side by side, and the specialization moved to the right column

## 2.77.6
- New condition on the Conditions tab: "Own health at least", the counterpart of "Own health at
  most", for spell-ready and missing alerts. Both together give a range. By command:
  `/sha set <alert> minownhealth <percent>`
- "Only against players (PvP)" and "Not against players (PvP)" can now be set on every alert
  the addon switches itself, not just on missing alerts for the target
- Supplies: the weapon-stone warnings name what fits the equipped weapon and specialization
  everywhere (sharpening stone, weightstone, wizard oil or mana oil): in the list of the
  options window and in the test too, not just when a stone is really missing

## 2.77.5
- New on the Conditions tab: "Show for at most". The graphic disappears after the set number
  of seconds, even while its reason still holds, and comes back the next time the alert
  triggers, for example when the cooldown has run out again. It exists for the alerts the
  addon switches itself (spell ready, weapon, pet, totem, counters); 0 leaves the graphic up
  as before. By command: `/sha set <alert> showfor <seconds>`

## 2.77.4
- New conditions on the Conditions tab: "Own health at most" (for emergency spells; where the
  game keeps your health secret in combat, it switches the graphic itself), "Where" (in a
  group or raid, in a raid, in an instance, alone) and "Only against bosses". By command:
  `/sha set <alert> maxownhealth|where|needboss <value>`

## 2.77.3
- The modern options window has a painted background: a dark plate with the addon's emblem
  engraved faintly, and a soft glow in the accent colour at the top. It can be switched off
  on the General page ("Background picture") for a plain dark window
- Modern look: every selection is now drawn as a dropdown, one box with the value on the left
  and an arrow on the right, and a click anywhere on it opens the list. This includes the
  lists for font, sound, layout and profile, which looked like plain buttons before. In the
  classic look a click still steps to the next value and the arrow opens the list
- Modern look: the tabs are plain text with a line under the open one, and the input fields
  use the same font size as the rest of the window
- Fixed: the test of the supply warnings showed nothing when the options window covered the
  top of the screen, which the larger window now often does. While testing or placing, the
  warning lies above the window. The test shows every switched-on warning, also while one
  of them is really due (before, only that one stayed). With no warning switched on, it
  shows the supply chosen in the list, with its sound
- Collapsing the window keeps the preview of the chosen alert on screen, so you can look at
  it and drag it even where the window was in the way

## 2.77.2
- Guided tour: walks you through the options window in 15 steps, frames what it is talking
  about and explains it in a box with Next and Back. It changes no setting. It introduces
  itself once when the window is opened for the first time; after that it starts from the
  page Help & diagnostics or with `/sha tour`
- New modern look for the options window, now the default: flat and dark with white text and
  one accent colour, in the style of the EllesmereUI settings. With EllesmereUI loaded the
  window takes over its accent colour and its font, so both windows match. The classic look
  with the window frames of the game can be chosen on the General page (applies after a
  reload)
- In the modern look the dropdowns are one box with an arrow, and the arrow opens a flat list
  under it; long lists scroll with the mouse wheel
- The font of the options window can be chosen on the General page: automatic (EllesmereUI's
  font when it is loaded, otherwise the game's), the game's font, or any font other addons
  have registered. It applies at once
- The options window can be scaled from 50 to 150 %: with the slider at its top right, the
  slider on the General page or by dragging the grip at its bottom right corner. A right
  click on the grip goes back to 100 %
- Collapse: the button at the top right hides the window behind a small bar with the addon's
  icon, so you can see the game; a click on the bar brings the window back
- Supply warnings: every built-in warning now starts switched off, at every level; switch on
  the ones you want on the supplies page. This replaces the rule of 2.77.1 (on from level
  60). Supplies of your own are on as before. Settings you already have stay as they are
- The row of cooldowns at the totem bar starts empty. Pick what it shows by clicking the icons on its
  page, or click Preset to fill in the three totems and the items. A bar you already have
  keeps its list

## 2.77.1
- Supply warnings are switched on by default only at level 60. Below that every built-in
  supply warning starts switched off, so a levelling character is not told to buy water or
  repair; switch on the ones you want on the supplies page. A warning you have switched on or
  off yourself stays that way at every level, and supplies of your own are not affected.
  This also applies to existing settings: a warning that still stood on its default now
  follows the level, so below 60 it goes quiet until you switch it on

## 2.77.0
- Rows in the cooldown row at the totem bar: set how many icons stand in one row; after that
  a new row begins further away from the bar, each row centred by itself. The spacing between
  icons and rows can be set as well, and items (trinkets, potions, healthstone) can start a
  row of their own behind the spells. All three are on the totem bar page next to the size
  settings. By default everything stays in one row as before
- Ten more alerts. War Stomp of the tauren appears as soon as your target casts something that
  can be interrupted. The other nine start switched off: Lightning Mastery ready, Chain
  Lightning ready, Grounding Totem as soon as your target casts, Elemental Devastation active,
  "poison or disease on you" (the game picks what you can cure), and one alert per element
  that warns in combat while no fire, earth, water or air totem is standing. Each has a
  painted, a WoW-style and a plain picture
- Supply warnings show a picture made for the addon instead of the item icon: water, food,
  potions, bandages, ankh, totems, hearthstone, repair, bags and weapon stones, each in WoW
  style, painted and plain. The supplies page has a list for it: one of the three styles, the
  icon of the item as before, or no picture. The picture follows what is actually missing:
  mana oil, wizard oil, a sharpening stone or a weightstone
- Supplies of your own get a picture too: pick one from a list on the supplies page (the
  pictures of the built-in supplies and sixteen more such as poison, elixir, scroll, rune,
  candle, powder, key, bomb, pet food, gem), keep the icon of the first item, or type the
  path of an icon of the game or of your own file

## 2.76.0
- Your own sound files: the sound tab of every alert and the supplies page have a field for a
  custom sound. Type the path of an OGG or MP3 file (for example
  `Interface\AddOns\MySounds\ding.ogg`) or a file ID of the game and press Enter; the sound
  plays right away. Put the file into a folder of its own inside `Interface\AddOns` and
  restart the game once. Until now this only worked for alerts and only by command

## 2.75.0
- The cooldown row at the totem bar now also shows items: both trinkets (if they have a use
  effect), the strongest healing potion and mana potion in your bags with their number, and
  the healthstone. Each shows its cooldown like a spell. An item only takes a place while it
  is there (worn or in the bags)
- The items are part of the preset and are picked like spells on the totem bar page: click to
  add or remove, right-click to move forward. A row set up before gets them appended once; a
  row you emptied stays empty

## 2.74.0
- The spells of the cooldown row at the totem bar are picked by clicking icons instead of typing
  names: the bright icons are in the row, the pale ones are offered on top (Nature's Swiftness,
  Elemental Mastery, Stoneclaw Totem and your racial ability). A click adds or removes a
  spell, a right click moves it forward. Other spells can still be added by name or ID, and a
  button brings the preset back
- Graphics that lie on top of each other: the one further back becomes fainter for every
  graphic in front of it, so the front one stays readable. Front and back follow the order of
  the layers. The share is set on the General page (30 % by default, 0 switches it off). Only
  graphics the addon switches itself count as in front (spell ready, weapon); whether the
  graphic of a buff or debuff is visible is decided by the game
- The picture browser shows a large preview of the picture under the mouse
- Every button that steps through choices has a small arrow that opens them as a list:
  display, expected weapon enchants, counting radius, "stands behind", kind, unit and type of
  your own alerts, font outline and the style of the totem bar
- Options window: the open tab and the chosen picture group are highlighted instead of grayed
  out, the picture group buttons are as wide as their text, the style and direction buttons
  of the totem bar no longer squeeze their text, the General page keeps the hotkey settings
  in a group of their own, and the Supplies page comes before the General page
- A new own alert opens on the tab where its spell is entered
- German: "Klang" everywhere instead of a mix of "Sound" and "Klang"

## 2.73.0
- The picture browser has a new group "Other addons": every background and status bar picture
  that another addon offers through LibSharedMedia, chosen with one click like the own
  graphics. It is stored by its path, like a custom path, so whoever imports such a setup
  needs that addon too. Without such pictures the group says how to type a path instead
- A right-click on an alert in the list on the left switches it on or off, without leaving the
  page you are on. The tooltip of each alert says so
- New condition "Own mana at least" for spell-ready and missing alerts on yourself: the alert only
  appears while your mana is at or above this share. It works together with "Own mana at most"
  and in combat, because the game evaluates the secret mana itself. Also by command:
  /sha set <alert> minmana <0-100>

## 2.72.0
- Stack alerts (Maelstrom Weapon, own "from X stacks" alerts) no longer offer the sound "At the
  threshold": in combat the game hides the number of stacks from addons, so that sound stayed
  silent in combat. "On every stack" stays; the game plays it itself, in combat too. A stored
  "At the threshold" becomes "Off"

## 2.71.0
- The totem bar can be dragged with the mouse at any time, not only while its options page is
  open. New checkbox "Lock position" on the "Totem bar" page (or `/sha totem lock on|off`)
  keeps it in place; locked, it moves only while the page is open, as before. Unlocked by
  default

## 2.70.0
- New condition "Only with a target in attack range" for every alert: it only appears while an
  attackable target stands within reach of your farthest damage spell, mostly Lightning Bolt.
  Also `/sha set <alert> needreach on|off`
- "Lightning Shield missing" uses it from now on, so the warning only shows with a target in
  Lightning Bolt range
- New defaults for new installs and resets: Maelstrom Weapon and Clearcasting pulse; supplies
  sound every 120 s instead of every 10 s, water warns from 18, weapon stones from 2

## 2.69.0
- The painted and the simple graphics now cover every alert the WoW-style set covers:
  20 new painted pictures (Maelstrom Weapon, Fire Nova, Interrupt, Purge, Totem range,
  Innervate, Power Infusion, Blessing of Protection, Blessing of Freedom, helpful buff) and
  7 new simple ones (Purge, Totem range, the four buffs from others, helpful buff)
- New defaults for new installs and resets (existing settings stay as they are):
  - Purge, Totem range and the four buffs from others are switched on; the buffs stand a bit
    higher, Power Infusion only as Elemental or Restoration, Innervate shows its spiral,
    Totem range the torn thread
  - Shield and weapon enchant higher above the character, Flametongue and Purge further up,
    Riptide below the character
  - A fixed order of the layers: Maelstrom Weapon in front, the buffs from others at the back
  - Supplies: water from 24, ankh from 2; mana potions (from 2), totems, hearthstone and
    repair (from 30 %) are switched on
  - German client: Rage of the Farseer is no longer in the cooldown row of the totem bar

## 2.68.0
- Alerts lie behind unit frames again: since the layers (2.60.0) they were raised to high frame
  levels and covered unit frames, raid frames and bars. Now the hindmost alert sits at the same
  level as before, the order of the layers still applies among the alerts
- New choice "All alerts lie in the strata" on the layers page: Background, Low, Medium
  (standard) or High. With Low or Background the alerts stay behind most of the interface.
  Also `/sha strata background|low|medium|high`

## 2.67.0
- New group "Buffs from others" with one alert per buff another player casts on you. Each shows
  while the buff lasts, with a timer, its own WoW-style graphic and a sound when it arrives:
  "Innervate received" (druid), "Power Infusion received" (priest), "Blessing of Protection
  received" and "Blessing of Freedom received" (paladin). Two new graphics per buff plus three
  general ones (blessing, star, orb). All off by default
- The list of alerts has slightly lower rows, so everything plus one own alert still fits

## 2.66.0
- Every supply can be limited to specializations, like the alerts: three checkboxes
  "Specialization" on the supplies page, or `/sha supplies <supply> spec ele,enh,resto|all`.
  All three checked (default): always. Switching talents or `/sha spec` updates the warnings at
  once; the status line names the restriction

## 2.65.0
- New supply "Weapon stone supply": counts what suits your equipped weapon and specialization.
  Sharpening stones for axes, swords, daggers and polearms; weightstones for maces, staves and
  fist weapons; wizard oil as Elemental; mana oil as Restoration. Elemental Sharpening Stones
  count for every melee weapon. With two different weapons the scarcer kind warns. Text and
  icon follow the kind ("Buy weightstones!"). On by default, warns from 9
- An own supply that counts only stones or oils is taken over by the new supply once, with its
  settings
- "Weapon stones" (stone missing on the weapon) is now on by default and names the right kind
  ("Apply a weightstone!", "Apply wizard oil!"). Switched on once for existing settings too

## 2.64.0
- New alert "Out of totem range": in combat it shows when you have walked away from your own
  totems. It counts a totem that gives a buff (Strength of Earth, Stoneskin, Mana Spring, Healing
  Stream, Grace of Air, the resistance totems, Windwall, Tranquil Air) while that buff is
  missing. Totems without a buff (Searing, Tremor, Windfury ...) do not count. Three new
  WoW-style graphics. Off by default, under "Shields & weapons"
- New alert "Purge: buff on the target": shows while your target carries a buff that you can
  remove with Purge. The game itself decides which buffs count (filter
  `HELPFUL|RAID_PLAYER_DISPELLABLE`), in combat too, so no aura IDs are needed. Three new
  WoW-style graphics. Off by default, under "Shocks"
- The list of alerts on the left has slightly lower rows, so all built-in alerts and one own
  alert fit without scrolling
## 2.63.0
- New supply warning "Weapon stones": in dungeons, raids, battlegrounds and arenas it warns while
  a weapon carries no sharpening stone, weightstone or oil. The shaman enchant (Windfury,
  Flametongue ...) does not count, shields need nothing. Off by default, switch it on in the
  "Supplies" page or with `/sha supplies stones on`; like the others it waits until combat ends
- Every supply can now warn "Only in instances" (new checkbox, or
  `/sha supplies <supply> inside on|off`); it excludes "Not in instances"
## 2.62.0
- Buttons that switch through places now have a small arrow next to them that opens all choices
  as a list: the place of the key on the graphics, the direction of the totem bar and the side
  of its cooldown row. A click on the button itself still picks the next one
- Font size of the keys: a slider on the "General" page for the keys on the alert graphics
  (starts at the size of the time left, as before), and one on the "Totem bar" page for the keys
  on the cooldown icons ("automatic" fits them to the icon size, as before)
- New defaults for new installs and resets: Maelstrom Weapon, Flame Shock, Stormstrike, Earth
  Shock, Fire Nova and Frost Shock grow paler the farther the target is; Riptide stands on both
  sides; keys on the alert graphics start hidden; Fire Nova knows its newer spell IDs; the German
  cooldown row no longer lists Blood Fury. Existing settings stay as they are
## 2.61.0
- Layers are now one list instead of a slider: "Order layers" on the "Arrangement" tab opens a
  page with all alerts. Drag them with the mouse (or use the arrows); the higher an alert stands,
  the further in front it lies. Existing layer values decide the starting order, otherwise the
  order of the list on the left. Own alerts start at the back
- `/sha set <alert> layer <place>` moves an alert to a place in that list (1 = in front)
- Resetting one alert keeps its place; "Reset everything" restores the order of the list
## 2.60.0
- Spell and aura IDs can be removed one by one: each ID on the "Spell & aura" tab is a button,
  a click removes just that ID. Removed IDs are not learned again by name; entering one again
  brings it back. Also `/sha id <alert> -<ID>` (or `remove <ID>`); `reset` still restores all
- Layers: a "Layer" slider (1-10, all start on 5) on the "Arrangement" tab decides which alert
  is drawn in front when two overlap. Also `/sha set <alert> layer <1-10>`
## 2.59.1
- Supplies no longer sound when you enter a dungeon in combat: the loading screen ends combat
  before the dungeon counts as one. During a loading screen and for three seconds after it the
  supplies stay quiet, and the end of combat is checked a moment later
## 2.59.0
- Own supplies: "+ New supply" on the supplies page creates up to six own warnings with their
  own text and the items they count, for example arrows or reagents. Items by name, ID or link,
  or dragged from the bags onto the field. They have the same settings as the built-in ones
  (threshold, sound, repeats, combat, instances) and can be deleted again
- `/sha supplies new [text]`, `<supply> items <names, IDs or links>`, `<supply> text <text>`,
  `delete <supply>`
- Fixed: choosing the ankh on the supplies page after a supply with a higher threshold set the
  ankh's threshold to 10 (since 2.58.0). Please check the ankh's value once

## 2.58.0
- Supplies page rebuilt: the supplies on the left, the settings of the chosen one on the right
- Per supply: how often the sound comes (once, a set number of times or again and again until
  it is fixed), the time between two sounds, and whether the text disappears after the last
  sound. All warnings together: sounds on or off, pulsing on or off, icon, text size
- Enough of a weaker kind: if the drinks, potions or food for your level run low but you still
  carry enough of an older kind (for example Moonberry Juice at level 47), only a small hint
  appears, "Water: only a weaker kind left", with one sound and without pulsing. The real
  warning comes when the old stock runs low too
- `/sha supplies <supply> repeat <0-20>`, `interval <5-120>`, `hide on|off` and
  `/sha supplies pulse on|off`

## 2.57.1
- Supplies: "only out of combat" and "not in dungeons, raids, battlegrounds and arenas" can now
  be set for every supply on its own, on the page and with
  `/sha supplies <supply> combat|instances on|off`. The common setting of 2.57.0 is carried
  over to every supply

## 2.57.0
- New page "Supplies": a big warning with its own sound when something runs low that you
  should buy or take from the bank
  - "Buy water!" from 20 drinks or fewer and "Buy ankh!" from one ankh or fewer (from level 30,
    when shamans learn Reincarnation), both switched on
  - Prepared, switched off: healing potions, mana potions, food, bandages, missing totems,
    missing hearthstone, repair (durability) and almost full bags
  - Drinks, potions and food count what suits your level, for every level from 1 to 60: vendor
    and conjured water, quest and event drinks, health and mana foods. Nothing to enter
  - Only out of combat and never in dungeons, raids, battlegrounds and arenas (both switchable)
  - Ten new sounds made for ShamanAlerts; each warning can also use any other sound of the
    addon or of other addons through LibSharedMedia. The new sounds are registered there too
  - The item's icon from the game stands in front of the text; size and place are adjustable
  - `/sha supplies` for status, `test`, `move` and `<supply> on|off|<number>`

## 2.56.2
- Fainter by distance: without a target the graphic is now invisible, as out of range. Before,
  it was hidden with a far target but came back faintly once the target was gone. When it fades
  out after combat or without a target, it keeps the strength it had last (invisible stays
  invisible, full fades from full)

## 2.56.1
- Fainter by distance: Maelstrom Weapon keeps its full strength up to the reach of Lightning
  Bolt, the spell it is used for, whatever the specialization

## 2.56.0
- "Fainter while no target is in attack range" now works in steps by distance instead of only
  full or faint: full strength while the target is within reach of the alert's own spell
  (Stormstrike: melee, shocks: 20 yards), fainter with every step beyond that, and invisible
  once the target is out of reach of your damage spell with the longest range (usually
  Lightning Bolt). Alerts without a range of their own (shields, procs, cooldowns) count up to
  melee as Enhancement and up to Lightning Bolt otherwise. Without a target the graphic is
  still shown faintly. `/sha status <alert>` names the current step and strength

## 2.55.0
- New defaults for new installations and for "Reset" (existing settings stay as they are):
  - Flame Shock, Earth Shock, Frost Shock, Stormstrike and Water Shield also show out of combat
  - Only Fire Nova pulses; the other graphics stand still
  - Weapon enchant, Blood Fury, Berserking and Rage of the Farseer only as Elemental or
    Enhancement; Mana Tide Totem and Riptide only as Restoration
  - Riptide is switched on, Nature's Swiftness is switched off
  - Flametongue for healers also watches the off hand
  - Fade out after combat or without a target: 5 seconds
  - Hotkeys at the graphics are shown
  - German client: Blood Fury joins the cooldown row at the totem bar

## 2.54.1
- Fade out: only graphics that were really to be seen fade. Fixed: a spell that had just been
  cast (the strike that killed the target) stayed and faded although it was on cooldown; an
  alert with a lead time showed up during its cooldown; Flame Shock appeared after the target
  died although the shock was on it. A fade also ends at once when the spell is cast meanwhile
  or a new target comes for which the alert does not apply

## 2.54.0
- Options window tidied up. The list of alerts is sorted by groups with a heading each: attacks
  and procs, the shocks below each other, shields and weapons, cooldowns, your own alerts.
  `/sha status` and the priority button follow the same order
- New page "General" for what applies to everything: hotkeys at the graphics, fade out after
  combat, font and the minimap button. These moved there from "Help & diagnostics" and from the
  page of the totem bar, which is now called "Totem bar"
- Tab "Conditions": the conditions stand in groups (when the alert appears, target,
  specialization) and move up without gaps, whatever kind the alert is
- The version number stands in the title bar of the window

## 2.53.0
- Fade out, optional: when the fight ends or your target is gone, the graphics that were just
  visible fade out over a time you set instead of vanishing at once. If the fight goes on or a
  new target comes, they are back at once, so they no longer flicker away between two enemies.
  Slider "Fade out after combat" on the page "Help & diagnostics", or `/sha fade 5` (0 = off)

## 2.52.0
- Hotkeys, optional: an alert shows the key its spell is bound to, and the cooldown icons of the
  totem bar can show it too. The keys are read from your action bars, macros included. The key
  stands in the bottom right corner of the picture, or in any other corner, at a side or in the
  centre (`/sha hotkeys topleft`). Checkbox "Show hotkeys at the graphics" and a button for the
  place on the page "Help & diagnostics" (`/sha hotkeys on`), "Show hotkeys on the icons" on the
  totem page (`/sha totem hotkeys on`)
- New option for every alert, off by default: "Fainter while no target is in attack range". The
  graphic is then shown faintly while you have no attackable target within reach of your damage
  spell with the longest range, usually Lightning Bolt: ready, but too far away. Checkbox on the
  conditions tab, or `/sha reach on` for all alerts at once (`/sha set shield reachdim on` for one)
- Fire Nova: while none of your fire totems stands, the alert shows a fire totem in place of its
  own picture, so you know to place the totem first. Checkbox "Without a fire totem show a totem
  instead" on the conditions tab (`/sha set firenova totemhint off`)
- New defaults for new installations and after "Reset": several alerts sit below the character
  at one place and size, Flame Shock is suggested down to 50 % target health, the cooldown icons
  are larger and show their hotkeys
- Loading a profile no longer switches options of the totem bar back on that were switched off

## 2.51.0
- Six more Maelstrom Weapon pictures that build up in five parts, in the form many players know
  from other addons: a winged lightning emblem with a middle piece and two wings on each side
  (storm wing, wide wing, thunderbird, raised wings, storm crest), and a row of five ringed
  storm orbs. They are in the picture category "In parts"

## 2.50.0
- Flame Shock: the alert reads the talent Call of Flame, which extends Flame Shock by 3 seconds
  per rank, and sets the aura duration for the early warning by itself whenever the rank
  changes. A duration you set by hand stays until then

## 2.49.0
- Weapon enchants by kind: a weapon alert can now expect a certain enchant per hand (Windfury,
  Flametongue, Rockbiter or Frostbrand Weapon) and also warns while the weapon carries another
  one. Two buttons on the conditions tab, or `/sha set weapon mainimbue windfury` and
  `/sha set weapon offimbue flametongue` (`any` accepts every enchant, as before)
- New alert "Flametongue Weapon missing" for healers: it shows as Restoration while the main
  hand does not carry Flametongue Weapon. While it warns, "Weapon enchant missing" stays quiet
- `/sha status` names the enchant on each weapon, and `/sha status weapon` prints the lines of
  one alert only
- Specialization: a character without talent points counts as Enhancement, and right after
  login an alert limited to a specialization waits until the talents are known instead of
  flashing up

## 2.48.0
- Alerts per specialization: on the conditions tab every alert (except stack alerts) can be
  limited to Elemental, Enhancement or Restoration. Your specialization is the talent tree
  that holds most of your points. `/sha spec` shows what the addon reads, and
  `/sha spec enhancement` sets it by hand if the game does not tell
  (`/sha set shield specs enhancement,elemental`, `all` lifts the limit)
- New defaults for the two shield alerts: "Lightning Shield missing" shows as Elemental and
  Enhancement, "Water Shield missing" is switched on and shows as Restoration. Settings and
  profiles you already have stay as they are; "Reset" brings the new defaults

## 2.47.0
- Five new alerts: "Rage of the Farseer ready" and "Nature's Swiftness ready" for the two
  talents, "Mana Tide Totem ready", "Water Shield missing" and "Riptide ready". Water Shield and
  Riptide are switched off by default
- New condition "Own mana at most" for spell-ready and missing alerts on yourself: the alert only
  shows while your mana is at or below the threshold. Mana Tide Totem uses it with 40 %
  (`/sha set manatide maxmana 40`, 0 switches it off)
- The shield alert is now called "Lightning Shield missing" and only watches Lightning Shield.
  Water Shield has its own alert, so healers can switch one on and the other off. Stored
  settings are adjusted once
- 40 new pictures for them: three in the style of WoW ability icons, three painted ones and two
  plain ones per spell
- The alert list of the options window holds 20 rows

## 2.46.0
- Against a boss, Flame Shock is now always suggested while your Flame Shock is not on it: the
  health threshold of the alert (35 % by default) no longer applies there, and Earth Shock no
  longer takes its place below that threshold. A boss is what the game ranks as one, what holds
  a boss frame or what shows a skull as its level. Earth Shock still comes first while the
  target casts something you can interrupt. New checkbox "Always against bosses" on the
  conditions tab (`/sha set flameshock bossalways off` switches it off)

## 2.45.0
- Sixteen more Maelstrom Weapon pictures that build up in five parts, plainer in form and of
  very different footprints, from compact to widely spread: dots, sparks, short bolt, gem, orbit,
  fan, arch, chevrons, spiral, compass star, arrow, row of bolts, starburst, frame, V shape and
  roots. They are in the picture category "In parts"

## 2.44.0
- Broker displays such as Titan Panel or ChocolateBar now pick up the addon: it registers as a
  LibDataBroker launcher whenever that library is loaded, no longer only together with LibDBIcon.
  Left click opens the options, right click the totem bar

## 2.43.0
- Pictures that build up in parts: a stack alert can show a picture piece by piece, one more
  piece with every stack, until the whole picture stands at the threshold. New picture category
  "In parts" with twelve such pictures for Maelstrom Weapon: storm orb, crescent, ring, lightning
  bolt, claws, vortex, crown, star, column, runes, chain and wings
- New picture category "Simple": one plain motif per alert in the same painted style, 14 pictures

## 2.42.0
- When your target casts something you can interrupt and the shocks are ready, Earth Shock is
  now always suggested: the general shock alert takes the place of Flame Shock and Frost Shock
  for that time. New checkbox "Priority while the target casts" on the conditions tab
  (`/sha set earthshock castfirst off` switches it off)
- The shocks can be taken apart: a checkbox on the layout tab of "Earth Shock ready" releases
  Flame Shock and Frost Shock from the shared place and size, or ties them together again. Each
  follower still has its own checkbox. The order of the shocks stays the same either way

## 2.41.1
- Releases are now uploaded to CurseForge as well; no change to the addon itself

## 2.41.0
- Localized for every client language: English, Deutsch, Français, Español, Italiano,
  Português (BR), Русский, 한국어, 简体中文, 繁體中文. English is the base language; all texts,
  picture names and chat messages follow the language of the game client
- Spells are found in every client language: the addon reads their names from the game instead
  of relying on German and English names

## 2.40.0
- New defaults: size 120 for most alerts, rune arrows for Flame Shock and Earth Shock, Fire Nova
  from 4 enemies, Interrupt and Berserking switched off
- The Interrupt alert no longer shares its place with the shocks
- Minimap button (left click: options, right click: totem bar), `/sha minimap`
- The entry under Options > AddOns shows icon and version and leads to every page
- Profiles and sharing: save, load and delete profiles; export and import the settings as a
  short text (`/sha profile`, `/sha export`)
- The addon has its own icon

## 2.39.0
- Flame Shock, Frost Shock and the general shock share one place, only the picture changes
- New condition "Not against players (PvP)", switched on for Flame Shock

## 2.38.0
- New alert "Frost Shock missing" against players, new condition "Only against players (PvP)"
- Order of the shocks, so only the most important one is shown: Interrupt, Frost Shock, Flame
  Shock, general shock
- New rune-style pictures for Earth Shock and Frost Shock

## 2.33.0 to 2.37.0
- Early refresh: Flame Shock is suggested two seconds before it runs out, timed by the addon's
  own clock
- Pictures that stand for all three shocks, and rune-style pictures for Flame Shock
- An error in one alert no longer stops the others

## 2.32.0
- New options window: list of alerts on the left, five tabs per alert, pages for the totem bar
  and for help and diagnostics

## 2.31.0
- New alert "Interrupt": appears when your target casts something you can stop

## 2.26.0 to 2.30.0
- New alert "Fire Nova ready" with an enemy count and a fire totem condition
- Row of totem cooldowns at the totem bar
- More Flame Shock pictures in the style of WoW ability icons

## 2.24.0 and 2.25.0
- New alert "Berserking ready" for trolls
- 30 pictures in the style of WoW ability icons; they are the default for all alerts

The detailed history up to 2.40.0 is kept in German in `docs/AENDERUNGEN.md` of the repository.
