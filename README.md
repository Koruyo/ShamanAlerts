<p align="center">
  <img src="assets/banner.png" alt="ShamanAlerts" width="100%">
</p>

<p align="center">
  <b>Keep your eyes on the fight. ShamanAlerts tells you when it is time.</b><br>
  World of Warcraft · WoW Forever · Enhancement Shaman · 10 languages
</p>

---

> **ShamanAlerts has a successor: [ClassAlerts](https://www.curseforge.com/wow/addons/classalerts).**
> ClassAlerts brings the same alerts to all nine classes, with everything ShamanAlerts does for
> the shaman. There is no hurry to switch: both addons are maintained side by side for the time
> being. New features go into ClassAlerts first, and ShamanAlerts keeps getting fixes and the
> shaman features that fit it.
>
> To switch, install ClassAlerts next to ShamanAlerts, open `/cla`, go to the profile page and
> click **Import from ShamanAlerts**. It takes over your shaman alerts, the totem bar and your
> saved profiles. Then switch ShamanAlerts off.

## What it does

ShamanAlerts shows large, glowing symbols next to your character at the moment something
needs your attention: Maelstrom Weapon is full, Flame Shock is about to run out, Stormstrike is
ready, Lightning Shield is gone. You keep your eyes on the fight instead of on the action bars.

- **Maelstrom Weapon** at full stacks
- **Flame Shock missing** on your target, already two seconds before it runs out
- **Frost Shock missing** when your target is a player
- **Shock ready** for everything else, and **Interrupt** when your target casts something you
  can stop
- **Stormstrike ready** and **Fire Nova ready** (only with enough enemies around you)
- **Lightning Shield missing** (only with a target in Lightning Bolt range) and **weapon
  enchant missing**, off hand included, with the enchant you expect on each hand
- **Purge**: your target carries a buff you can remove
- **Out of totem range**: you walked away from your totems and their buff is gone
- **Clearcasting**, **Flurry**, **Blood Fury** and **Berserking**
- **Rage of the Farseer ready** and **Nature's Swiftness ready**
- For healing: **Flametongue Weapon missing**, **Mana Tide Totem ready** (only below a mana
  threshold), **Water Shield missing** and **Riptide ready**
- **Buffs from others**: Innervate, Power Infusion, Blessing of Protection and Blessing of
  Freedom received, each with a timer and a sound when it arrives
- **Supplies**: a big warning with its own sound when something runs low that you should buy:
  water, ankh, mana potions, totems, hearthstone, weapon buffs (stones and oils) and repair, plus healing
  potions, food, bandages, full bags and up to six supplies of your own (arrows, reagents ...).
  Drinks, potions and food count what suits your level. Per supply: threshold, how often the
  sound comes, in or out of combat, in or out of instances, specialization. The
  built-in warnings start switched off: you switch on the ones you want.
- **Options window** in a flat, modern look that matches the EllesmereUI settings (accent
  colour and font are taken over when EllesmereUI is loaded; the classic look stays
  available). Scale it, collapse it to a small bar, choose its font, and let a guided tour
  walk you through every page.
- **Totem bar** with your active totems and a row of cooldowns. Pick its spells by clicking
  their icons (Nature's Swiftness, Elemental Mastery, Stoneclaw Totem, your racial ability or
  any other spell). The row also shows your trinkets, the best healing and mana potion in
  your bags with their number and the healthstone, each with its cooldown. The bar can be
  dragged at any time; a checkbox locks its position.
  The row of cooldowns starts empty: pick what it shows, or let the Preset button fill in the
  three totems and the items.
- **One place for the shocks**: they follow an order (Interrupt, Frost Shock against players,
  Flame Shock, general shock), so only the most important one is shown and only the picture
  changes.
- **396 graphics** made for this addon: 176 painted ones, 120 in the style of WoW ability icons,
  66 plain ones and 34 Maelstrom Weapon pictures that build up piece by piece with every stack.
  Every alert has a painted, a WoW-style and a plain picture to choose from. Place every alert
  in the center, as an arc, on both sides or all around your character, and set size, color,
  glow, pulse, rotation and mirroring per alert. The picture browser shows a large preview of
  the picture under the mouse and also lists the pictures that other addons offer through
  LibSharedMedia.
- **Layers**: drag the alerts into the order in which they overlap, and choose whether they lie
  behind or in front of unit frames and bars. A graphic that lies behind others becomes
  fainter, so the front one stays readable.
- **Sounds** per alert, with your LibSharedMedia sounds if you have them.
- **Hotkeys**, optional: the key of the spell under the alert and on the cooldown icons.
- **Fade out**: after combat or without a target the graphics fade out instead of vanishing.
- **Conditions** per alert: in combat only, enough mana, own mana above or below a threshold, in range,
  target is casting, number of enemies nearby, target health, only against players or never
  against players, only with a target in attack range, only in certain specializations
  (Elemental, Enhancement, Restoration). Optionally an alert grows fainter step by step the
  farther away the target is.
- **Your own alerts** for any buff, debuff or spell: "is active", "is missing", "from X stacks"
  or "spell ready".
- **Quick switch**: right-click an alert in the list of the options window to switch it on or off.
- **Profiles and sharing**: save your setup as a profile, or export it as a short text and send
  it to a friend. Importing never runs code.
- **Minimap button**, **Addon Compartment** entry and an entry under **Options > AddOns**.
  Broker displays (LibDataBroker) such as Titan Panel or ChocolateBar show the addon as a launcher.
- **10 languages**: English, Deutsch, Français, Español, Italiano, Português, Русский, 한국어, 简体中文, 繁體中文

### New in 2.81.0

Elemental, Enhancement and Restoration have separate rotation priorities.
Elemental also gets an optional Lightning Bolt alert in three styles.
The preview follows your learned spells and enabled alerts. Custom priorities still apply.

### New in 2.80.0

- **Rotation** shows up to three current spell suggestions in combat with a hostile target.
  It starts off. Choose the number, size and position of icons, then test the layout outside
  combat. Gold marks the first choice. Other icons are alternatives available now.
- **New from spell** supports spellbook drops, readable auras and ten templates.
  In **Spell & aura**, duplicate your own alerts or add several IDs together.
  A duplicate starts disabled. Find alerts by spell name or ID and search pictures by name.
- **Cooldown icons** can be reordered in either direction. Right-click moves an icon
  forward and Shift + right-click moves it back. Undo remembers ten changes.
- **Raid shopping** can show only missing items. An empty shopping list leaves your
  existing Auctionator list intact.
- **Undo** on the profile page reverses the last save, deletion, load or import
  until you reload the UI. You can also use `/sha profile undo`. Restoring a setup
  replaces subsequent edits. Imported saved profiles stay in your library.

## Languages

German and English were written by the author. The other languages were translated by machine, and spell names may differ from the game client in places. Corrections are welcome as an issue or pull request; each language is one file in `Locales/`.

## Finding settings

Select an alert and open **Overview**. Search across the alert and addon settings or select **Addon and bars** for shared options. For Maelstrom Weapon, use **When to show** to set the threshold and **Stacks and effects** for the fill order, glow, count and timer. Choose **Graphics → One icon per stack** for an arc of icons. Click **Back to graphic** to leave that preset. **Previous graphic** restores the look from before your first selection in the current session or draft. **Default graphic** restores the built-in artwork and layout. **Undo** restores your last change in the **Effects** tab. In Advanced, open **Graphics → Effects** and apply your changes to the draft before saving. Adjust placement under **Position**.

## Choosing artwork

Open `/sha styles` to compare eight styles for each spell. Select an arc thumbnail to preview 16 shapes in six colors. Choose individual spells or apply a column to the filtered list. Use **Review selection** to see just the spells you selected. Click the X beside a spell to leave its artwork unchanged. Classic keeps the original simple artwork available.

## Advanced alerts

The quick tour opens once after the update. Try changing the example stack count, switching between a bar and an icon, or recoloring a picture. Examples leave your alerts untouched. Replay it under **Help & diagnostics** or select **All pages** for the full tour.

Choose **+ New alert**, enter a spell name, ID or link and choose when to display it. **Create alert** makes a normal alert. **Edit in Advanced** opens a draft with the same trigger. If the spell is already tracked, you can open the existing alert instead. Both appear in the same list. Click an alert to edit it or right-click to enable or disable it. An **A** marks advanced alerts (**E** in German). Search by name, spell ID, item ID or “advanced”.

Click **Advanced** on a regular alert to keep its original settings, including class filters, timers, sounds and placement. Additional AND filters restrict visibility. Edits that switch to independent evaluation require explicit confirmation. **Normal** shows fewer controls while keeping all rules in effect. **Original** restores the saved classic settings after confirmation.

Under **Display**, **Match normal** uses the original artwork, including mirrored sides and stack graphics. **Use original layout** also restores size and position. Conditional effects can still override the appearance.

Use the top-right **Normal** and **Advanced** buttons to switch editors. In Advanced, open **Graphics** to browse the same pictures and layouts as in Normal. **Apply** returns to the draft. **Cancel** discards the gallery edits.

In both editors, **None** keeps the original picture colors. Pick a swatch or click **+** for a custom color. The tint preserves shading, including on multicolored pictures. For artwork, **Auto** keeps the original blend setting, **Normal** preserves dark details, and **Additive** makes the picture glow against the game world. A star beside **Advanced** marks a pending draft for this alert.

For Maelstrom Weapon, choose **Graphics → One icon per stack**. Each stack adds a spell icon to the arc above your character, up to five. In Advanced, open **Graphics**, choose the preset, then apply and save.

For one icon that changes color, choose **Advanced → Maelstrom · colors**. New templates start at three stacks in gold, turn orange at four and green at five. Existing alerts keep their settings. For an older template, set the stack trigger to **At least 3**. The client can display the color stages when stack counts are hidden in combat. Sound and chat reactions still require readable counts.

New **Fire Nova** templates work against a single enemy. They require combat, a ready spell and an active fire totem. Existing templates retain their enemy and mana conditions.

In combat, supported templates use the game's aura display for buffs, debuffs and stacks, including missing buffs and effects you can dispel. Direct spell buttons can supply range, usability and cooldown information. When the game only allows a visual threshold, the alert stays silent. Unknown conditions such as an unavailable enemy count cannot trigger a notification.

For a single picture that builds up in stages, open **Graphics → Stacks**. A **5×** badge means five parts in one picture. Hover over the thumbnail to watch the parts appear. For separate spell icons, choose **One icon per stack** instead.

In **Stacks and effects → Fill order**, select Original, Left to right, Right to left, Outside in or Center out. Vertical layouts automatically use Top to bottom and Bottom to top. The numbers show when each piece appears. Use **Final stack** to make the last piece glow or pulse. For five copies, turn on **One more copy per stack**. For one picture made of five parts, place it once and let the parts fill. Original order and no highlight are the defaults.

Open **Position** and choose **Place with mouse** for an unobstructed view. Drag a picture to move it or scroll over it to resize. **Individual** changes one copy or layer, **Group** changes the whole alert, and **Next** brings overlapping pictures within reach. **Done** returns to the editor. In Advanced, apply picture changes and save the draft. Quick layouts replace custom copy offsets.

**Grid** uses 8, 16, 32 or 64 UI units per square. **Snap** aligns a picture center or the group anchor to the grid. Hold Shift to bypass snapping. **Dimensions** shows width × height and the center coordinates of each element, relative to the center of the screen. These guides are only visible during mouse placement.

Use the two menus under **Blend** to combine a blend mode with a picture effect. **Multiply** darkens the scene, **Cutout** makes edges sharp, and **Opaque** ignores transparency. Multiply and Opaque can reveal the rectangular image background. **Glow** follows the picture tint, **Shadow** adds a dark offset and **Neon** adds cyan and pink edges. Choose **No effect** to remove the extra layers without changing the blend mode.

Under **Display**, select **Icon** and enable **Cooldown ring**, or choose **Bar**. Adjust the colors, border, icon and text in the live preview. Drag its lower-right handle to resize. Use **+ Layer** to add up to three more displays, such as text below an icon. Each layer has its own X and Y offset from the main alert and shares its triggers. Save the alert to keep the draft.

1. Choose a template or start with a blank alert. The templates include low health, interrupts and a trinket. Shamans also have Maelstrom, Maelstrom spell selection and Fire Nova. A star indicates a template for the active specialization.
2. On **Triggers**, choose the type, unit, operator and threshold. Drop a spell or item onto its ID field. Positive and negative checks use 1 and 0. Cooldowns use seconds. Use `= 0` for an item that is ready and `> 0` for a running timer. For buffs use the actual aura ID. A missing aura has zero remaining time. To test only an existing aura nearing expiry, also require it to be present.
3. Add up to twelve triggers. AND binds more tightly than OR. **Value only** provides data to a reaction or display without affecting visibility. **Display source** chooses which trigger supplies the icon and text. Unreadable values stay unknown.
4. **Reactions** change color, size, spell icon, animation or sound. The last matching reaction wins. The display can be an icon, a bar, a ring, text or artwork. Text supports `{name}`, `{value}`, `{time}`, `{stacks}`, `{unit}`, `{id}` and `{percent}`.
5. Drag the preview on **Position**. Alerts of the same class and group share position, layout, gap and scale. Row and column close gaps automatically. **Highest priority** shows one alert. Ties use list order.
6. Use **Filters** to limit the alert by environment, exact zone, learned spell or equipped item. Set the specialization at the top of the editor. **Sound & chat** controls sound and local notifications. Group chat must be authorized explicitly for one saved alert. It is limited to once a minute outside combat. Saving another alert, reloading or loading a profile clears authorization.
7. Test with sliders before enabling and saving. Test values never run actions. The live line shows load restrictions, the first failed comparison, possible conflicts and average evaluation time for active rules when profiling is available. You can undo or redo up to 15 advanced edits per session. Loading a profile clears this history.
8. Use a full profile to preserve all native settings and class-specific triggers. **Share** exports one independent alert as `AL1:` text. Imports open as disabled drafts without chat or group membership. Full profiles include up to 80 advanced alerts. Older profiles without advanced settings leave existing advanced alerts alone.

Blizzard's Cooldown Manager entries are available when the client provides them. A CDM cooldown with `> 0` can display a native countdown ring even if only its active state and a duration object are available. Protected values cannot be used for arbitrary comparisons. A question mark means the value could not be read. The advanced editor uses German or English.

## Usage

| Command | Action |
|---|---|
| `/sha` | Open / close the options |
| `/sha test <alert>` | Preview an alert for three seconds, with its sound |
| `/sha status` | Write the state of every alert into the chat |
| `/sha set <alert> <field> <value>` | Change a setting by command |
| `/sha new [title]` | Create your own alert |
| `/sha supplies` | Supply warnings: state, `test`, `move` |
| `/sha strata <strata>` | Put all alerts behind or in front of the rest of the interface: background, low, medium, high |
| `/sha fade <seconds>` | Fade out after combat (0 = off) |
| `/sha profile` | Profiles and sharing |
| `/sha minimap` | Show / hide the minimap button |
| `/sha help` | All commands and fields |

Or: **Esc → Options → AddOns → ShamanAlerts**, or click the minimap button (left click for the
options, right click for the totem bar).

## Using your own pictures

You can use any picture as an alert, your own or one that another addon brings along.

1. Save the picture as **TGA** (32 bit, with alpha channel) or **BLP**. Width and height must
   be powers of two, for example 256 x 256 or 512 x 512.
2. Put it into a folder of its own inside `Interface\AddOns`, for example
   `Interface\AddOns\MyPictures\bolt.tga`. Do not put it into the ShamanAlerts folder: an update
   of the addon replaces that folder.
3. Restart the game completely. The game only notices new files when it starts; `/reload` is
   not enough.
4. Open `/sha`, pick the alert, go to the graphics tab and type the path into the field
   "Custom path", for example `Interface\AddOns\MyPictures\bolt.tga`. Press Enter.

Pictures that other addons offer through LibSharedMedia (backgrounds and status bars) are listed
in the picture browser under "Other addons" and are chosen with one click. Any other picture of
another addon works by its path: type the path of the file inside that addon's
folder, for example `Interface\AddOns\OtherAddon\Media\ring.tga`. Icons of the game work too,
for example `Interface\Icons\Spell_Nature_Lightning`.

Pictures added this way are not listed in the picture browser; they are chosen by their path.
The path is part of your profile and of an export, but the file itself is not: whoever imports
your export needs the same file in the same place.

## If something does not show

Type `/sha status` for the state of every alert. For a closer look, get into the situation
where it fails, type `/sha debug`, wait for the chat message that the diagnostics are done and
type `/reload`. The recording is then stored with your settings.

## Installation

- **Manual**: download the latest zip from [Releases](../../releases) and extract it into
  `World of Warcraft\_forever_\Interface\AddOns\`, so that the folder `ShamanAlerts` lies
  directly inside `AddOns`. Restart the game completely.

## Credits

The graphics were made for ShamanAlerts with the image generation of ChatGPT (Codex). All sounds
were computed for ShamanAlerts.

---

## Deutsch

- Im Reiter **Rotation** kannst du bis zu drei aktuelle Zaubervorschläge einschalten.
  Test und Kampf berücksichtigen Spezialisierung, gelernte Zauber und aktivierte Alarme.
  Gold markiert die erste Wahl. Größe und Position lassen sich außerhalb des Kampfes testen.
- Zieh einen Zauber aus dem Zauberbuch auf **+ Neuer Alarm** oder dupliziere einen
  eigenen Alarm unter **Zauber & Aura**. Die Kopie ist zunächst ausgeschaltet.
- **Rückgängig** unter **Profile & Austausch** macht bis zum Neuladen das letzte
  Speichern, Löschen, Laden oder Importieren rückgängig. Das geht auch mit `/sha profile undo`.

> **ShamanAlerts hat einen Nachfolger: [ClassAlerts](https://www.curseforge.com/wow/addons/classalerts).**
> ClassAlerts bringt dieselben Alarme für alle neun Klassen und kann für den Schamanen alles,
> was ShamanAlerts kann. Es eilt nicht: Beide Addons werden vorerst nebeneinander gepflegt.
> Neues kommt zuerst in ClassAlerts, ShamanAlerts bekommt weiter Fehlerbehebungen und die
> Schamanen-Funktionen, die dazu passen. Zum Umsteigen ClassAlerts dazu installieren, `/cla`
> öffnen und auf der Profil-Seite **Aus ShamanAlerts übernehmen** klicken.

**Alarme rund um den Charakter für Verstärker-Schamanen.** ShamanAlerts zeigt große, leuchtende
Symbole neben deinem Charakter, sobald etwas deine Aufmerksamkeit braucht: Waffe des Mahlstroms
ist voll, der Flammenschock läuft gleich aus, Sturmschlag ist bereit, das Blitzschlagschild fehlt.

- `/sha` öffnet die Optionen, `/sha help` listet alle Befehle.
- Die Schocks teilen sich eine Stelle und haben eine Rangfolge: Unterbrechen, Frostschock gegen
  Spieler, Flammenschock, allgemeiner Schock. Es wechselt nur das Bild.
- Eigene Alarme für beliebige Buffs, Debuffs und Zauber. Ein Rechtsklick in der Liste der
  Optionen schaltet einen Alarm an oder aus.
- Totem-Leiste mit einer Reihe von Abklingzeiten, deren Zauber per Klick auf ihre Symbole gewählt
  werden. Die Leiste lässt sich jederzeit verschieben; ein Haken sperrt ihre Position.
  Die Reihe zeigt auch Schmuckstücke, Heil- und Manatrank und den Gesundheitsstein.
  Ab Werk ist die Reihe leer: Man wählt, was sie zeigt, oder lässt den Knopf „Voreinstellung“
  die drei Totems und die Gegenstände eintragen.
- Bedingungen wie „Eigenes Mana mindestens“ und „Eigenes Mana höchstens“, Gegner in der Nähe,
  Leben des Ziels, nur gegen Spieler und mehr.
- Alarme für Reinigen, Totem-Reichweite und Buffs von anderen (Anregen, Seele der Macht,
  Segen des Schutzes, Segen der Freiheit).
- Vorräte: eine große Warnung mit eigenem Klang, wenn Wasser, Ankh, Manatränke, Totems,
  Ruhestein, Wetzsteine oder die Haltbarkeit knapp werden, dazu bis zu sechs eigene Vorräte. Die
  eingebauten Warnungen sind ab Werk aus: Man schaltet ein, was man haben will.
- Optionsfenster im flachen, modernen Aussehen, passend zu den EllesmereUI-Einstellungen
  (Akzentfarbe und Schrift werden übernommen, wenn EllesmereUI geladen ist; das klassische
  Aussehen bleibt wählbar). Skalierbar, einklappbar zu einer kleinen Leiste, mit wählbarer
  Schrift; eine geführte Tour erklärt jede Seite.
- Ebenen: die Reihenfolge der Alarme per Ziehen festlegen und wählen, ob sie hinter oder vor
  Einheitenfenstern liegen.
- 396 eigene Grafiken: gemalt, im Stil der WoW-Symbole und schlicht, dazu die Bilder anderer
  Addons über LibSharedMedia. Verdeckte Grafiken werden blasser, damit die vordere lesbar bleibt.
- Profile speichern und laden, Einstellungen als kurzen Text exportieren und importieren.
- Eigene Bilder: TGA oder BLP in einen eigenen Ordner unter `Interface\AddOns` legen, das Spiel
  neu starten und den Pfad im Reiter „Grafik" bei „Eigener Pfad" eintragen.
- Optionen: **Esc → Optionen → AddOns → ShamanAlerts** oder der Knopf an der Minimap.

Alle Änderungen im Einzelnen stehen in [docs/AENDERUNGEN.md](docs/AENDERUNGEN.md).

---

## License

[MIT](LICENSE)
