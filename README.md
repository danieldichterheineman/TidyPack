# Tidy Pack

[![CurseForge downloads](https://img.shields.io/curseforge/dt/1794643?logo=curseforge&label=CurseForge&color=f16436)](https://www.curseforge.com/wow/addons/tidy-pack)
[![Latest release](https://img.shields.io/github/v/release/danieldichterheineman/TidyPack?label=release)](https://github.com/danieldichterheineman/TidyPack/releases/latest)
[![Game version](https://img.shields.io/curseforge/game-versions/1794643?label=WoW)](https://www.curseforge.com/wow/addons/tidy-pack/files)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

Tidy Pack sorts the game's own bag window into clear groups, so you find what you need at a
glance – made for WoW Forever, with mouse or controller.

Tidy Pack doesn't replace your bags with a new window. It keeps the game's own backpack and
money display, and simply puts your items in order. Everything the game lets
you do with an item – use, equip, sell, split, link – works as usual, also with a controller.

## Features

- **Groups**: Favorites, New, Consumables, Equipment, crafting materials by type, Recipes & Gems,
  Quest Items, Keys, Miscellaneous, Spare Bags and Junk. Empty groups are hidden, and similar items
  sit side by side.
  The groups come in five parts: your own, everyday, crafting, quests and the rest. Your free
  slots are shown at the bottom left.
- **Your own groups**: make groups like "Potions" or "Food & Drink" – Alt-click an item to put it
  in one, or add a whole type at once ("Add All "Potion" Items to Group"). Manage them from the
  options page (the gear button opens it).
- **Quests**: quest items show how many you have and need ("3/7") and which quest wants them. The
  Quests tab lists your quests with ready ones first – open a quest to see its items and what is
  still missing. Extra stacks of an item that a quest only needs some of can be sold.
- **Bank tab**: at a banker, your bank is sorted in the same groups as your bags. Right-click or
  drag items between your bank and your bags, or drop an item on an empty spot to put it in
  your bank. Away from the bank, the tab shows what your bank held the last time you were there.
  The bottom row shows your bank's bag slots: your bank bags and their size, empty slots, "+" for
  the next slot to buy (with its price), and how much room is left – point at "N free" for each bag.
- **Bag and bank counts**: item tooltips show how many you have in your bags and in your bank
  ("Bags 12 · Bank 40 · Total 52"), and what your other characters on the same realm have – each
  name in its class color. Forget a Character on the options page removes one you no
  longer play.
- **Money on all characters**: point at your money in the bag window to see what each of your
  characters on the same realm has, the account bank and the total.
- **Crafting materials** are grouped by type (Cloth, Herb, Leather …), with the ones your
  professions use first.
- **Your bags at a glance**: the Tidy Pack logo replaces the game's bag buttons, and your bags
  are shown as small icons at the bottom of the bag window – drop a bigger bag on one to swap it.
- **Drop anywhere**: hold an item over your bags and drop it on any empty spot.
- **Special bags** – quivers, ammo pouches, soul bags, profession bags and the reagent bag –
  get their own part at the bottom, with the bag's icon, name and free slots.
- **Show by bag** (optional): each bag and bank tab on its own rows, in slot order with its empty
  slots, with Favorites and your own groups still at the top.
- **Search box** (optional): search in the title bar of the Bags and Bank tabs – matches glow
  blue and the rest dims.
- **New loot** is shown at the top until you close your bags.
- **Favorites**: keep items like your Hearthstone at the top.
- **Locked items**: quest items, items your active quests ask for and items in the game's
  equipment sets can't be sold by mistake at a merchant. Their tooltip tells you why. You can
  turn the locks off on the options page.
- **Junk list**: whenever you loot an item on the list, Tidy Pack asks whether to delete it.
- **Bags full**: when something can't be looted, Tidy Pack suggests an item to delete.
  Nothing is ever deleted until you press Delete.
- **Upgrade arrows** on gear you can use that is better than what you wear.
- **Item level and "BoE"** on uncommon or better gear, and a free-slot count that turns red
  when you run low.
- **Quick bag swaps**: right-click a bigger bag to replace your smallest one.
- **Questie support** (optional): items that quests you haven't taken yet will need get a
  yellow exclamation mark and are never suggested for deletion.
- **Controller**: the cursor starts on your newest loot, LB and RB do nothing in the bags, and
  the D-pad moves row by row, like reading a page. Move the cursor onto a tab to open it. The selected button
  glows as under the mouse, and the Tidy Pack logo sits on the controller's own bag button. The
  Quests tab is hidden with a controller; quest items show in Bags.
- **Your language**: Tidy Pack follows the game's language – English, Deutsch, Español,
  Français, Italiano, Português, Русский, 한국어, 简体中文 or 繁體中文 – or the one you pick on the
  options page.

## How to use

- **Item options**: hold Alt (Option on a Mac) to see a small "..." on every item, then
  Alt-click one for a menu: favorite, junk list and your own groups, or drop the item on the gear
  button.
- **Options page**: click the gear button (next to the close button), or Esc → Options → the AddOns
  tab at the top → Tidy Pack. It has every option and the language, and Forget a Character. Under
  it are the pages Junk List and Groups, and About with a short guide and a link to updates. With a controller, open it from the game's menu.
- **Quests tab**: click a heading to open it, then a quest to see its items. Not with a controller.
- **Language**: on the options page, pick it in the Language list and press Reload Now under it.
  "Automatic" follows the game's language.
- **Move the window**: drag the bag window's title bar with the mouse. It stays where you put it;
  Reset under "Bag window position" on the options page puts it back.
- **Settings**: the gear button, a right-click on the Tidy Pack logo, `/tidypack` and the minimap's
  addon menu all open the options page. With a controller, open it from the game's menu: Options →
  AddOns → Tidy Pack.

## Known limitations

- Locks and the controller cursor can't change during combat. They catch up as soon as combat
  ends.
- With a controller, A works on items, not on Tidy Pack's own buttons (the game allows it only on
  items in the bag window): the gear button opens nothing, and the junk list, your own groups and
  Forget a Character are for the mouse.
- Quest locks match item names in the game's language.
- The merchant's own "Sell All Junk" button sells every grey item. It doesn't know about
  Tidy Pack's locks or your junk list.
- Quest hints need Questie, whose data for Forever's new quests isn't complete yet.
- Tidy Pack turns on the game's "Combined Bags" once, at your first login.
- The reagent bag's items stay in their own part at the bottom; they aren't mixed into the other
  groups.
- The Bank tab shows your character's bank, not the account-wide bank. With a controller, the
  game's own bank window is used.
- Counts on your other characters are from the last time you played them (their bank: their last
  visit to a banker). Mail, worn items and the account-wide bank aren't counted.
- The translations are machine-made. Corrections are very welcome – leave a comment or open an
  issue. Item names, item types and the game's own buttons stay in the game's language.

## Feedback

Found a bug or have an idea? Leave a comment on the CurseForge page.
