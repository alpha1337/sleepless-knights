# Sleepless Knights Guild Professions

Choose **Recipes → Filter → Ingredients only** to return only recipes that directly consume each ingredient you type. For example, `living ess` includes Transmute: Life to Earth because it consumes Living Essence. The checkbox is saved across sessions.

Opening **Guild members** requests a fresh roster and reads any members already available. While the roster loads, the list can show members from the guild club. If the usual guild club ID and guild name are unavailable, the addon looks for a subscribed guild named **Sleepless Knights**. A complete guild roster still controls sync and removal of saved member records.

Version 0.5.8 uses the guild club ID to keep member and recipe records together when Forever hides the guild name. If the client supplies no usable club ID, the addon uses the guild name and realm when available. Guildmates should use 0.5.8 or later together for club-ID sync. Records saved under older guild names are recovered for confirmed members once the name and roster are readable.

In Recipes, type `living ess` to see recipes that consume Living Essence, including Bleakwood Hew and Alchemist's Stone. Direct uses appear first across professions, followed by indirect uses and other text matches. Search `firefin` for Fire Oil and recipes that use Fire Oil. The recipe card identifies indirect matches. Separate ingredients with commas to require each one. Ingredient matches include recipes your character knows. Profession, rarity and other selected filters still apply.

The Recipes tab hides recipes your current character already knows, including recipes shared with another crafter. Enable **Filter → Show recipes I know** to include them. Your choice is saved across sessions. Guildmates can still find you as a crafter.

The number beside a recipe counts online guild members with a learned record. The Guild crafters button opens a name search and a paged list, sorted online first. Use its All crafters / Online only toggle to narrow the list. Under Filter, Item rarity matches the quality of the crafted item. “No item rarity” includes enchants without a resulting item and outputs whose quality is unrecorded.

Open Guild & Communities, select your guild, and click the book tab on the right. Type `/skcraft` to open the same page or `/skcraft devilsaur` to search. Filter to a profession to browse its recipe categories. Expand a heading or select a recipe for its reagents and crafters.

In **Guild members**, choose **Pie chart** to see the share of reported professions and how many members of each profession are online. Search and profession or specialization filters apply to both layouts. Unreported members appear in the summary. Choose **Member list** to switch back. The addon remembers your layout.

Hover over the result icon for the item or enchant tooltip. Hover over a reagent icon or name for its item tooltip. Shift-click any of these to insert its link into your message. If chat is closed, a draft opens with the link.

Search for Agility, Strength, Stamina, Intellect or Spirit to find gear, enchants and consumables with a positive bonus to that attribute. Combine an attribute with a profession or recipe name to narrow the results. Reputation filters use the faction or standing associated with acquiring the teaching pattern. To include patterns already learned by this character, enable **Show recipes I know**.

Each participating character checks catalog spell IDs against their own spellbook in small batches after login. Confirmed spells in a single profession can be shared immediately. An initial background list is partial. Opening your own profession book reconciles missing entries and removes obsolete ones. A filtered book preserves entries outside the filter. Guildmates without the addon can appear with basic profession information. Offline owners remain searchable from the last received record.

The catalog is English. Some client spell records have uncertain obtainability. Positive learned records discovered by the guild appear even without a bundled catalog row. Offline availability is based on the last scan. Leatherworking recipes have branch annotations. Branch filters for other professions apply to the member directory.

## Share a profession through guild chat

Members can contribute without installing the addon. Open your profession, start a guild chat message with `/g`, use the profession window's link button to insert your book, and send the message.

On one character running the addon, open `/skcraft` → **Filter** and enable **Import guild profession links** before the link is posted. Open the guildmate's link within 15 minutes. A local chat message confirms the number of learned recipes imported. Other members running version 0.4.0 or later receive the result through guild sync, including when they log in later. The option controls local capture and is off by default.

The member directory labels these reports **Guild chat link**. To update a report after learning recipes, post and open a fresh link. A newer complete scan from the crafter takes precedence. The game must be able to load the linked book and identify its owner.

## Onyxia attunement

The selected quest includes a short completion objective, including the destination or turn-in when relevant. These instructions are bundled with the addon so they also work for offline guildmates. Quest references: [Wowhead’s Forever attunement guide](https://www.wowhead.com/forever/guide/raids/onyxias-lair-attunement-guide), [Icy Veins’ faction walkthroughs](https://www.icy-veins.com/wow-forever/onyxia-attunement), and [Blood and Thunder](https://wowfwiki.com/wiki/Blood_and_Thunder).

Open the guild book and select **Onyxia**. Select a member to see a progress bar and their current quest. The bar counts reported quest completions on their faction’s route. The card shows the first unfinished quest in their log, or the first unfinished step if none is active. A confirmed attunement fills the bar. The footer shows when the member last reported and whether they carried the Drakefire Amulet then. Search by character or status. Members without a report appear as **Unreported**. Offline members retain their last report.

The addon checks your character's quest log and completed quests, and counts item 16309 in bags and equipped gear. Turning in the final quest or carrying the amulet confirms attunement. A character who finished the chain can still need to retrieve the amulet before raiding. The Alliance and Horde routes follow [Blizzard’s Forever raid overview](https://worldofwarcraft.blizzard.com/en-gb/news/24303009).

## Data and third-party code

- The stat index uses base equipment bonuses, enchant effects and consumable buffs from the [Forever simulator database](https://github.com/wowsims/forever/tree/71ed493ea2a572dcdbdafc5f9d1a90cc8f5b96fe/assets/database), supplemented by Forever spell effects. The simulator's MIT notice is included in Catalog-LICENSE.txt.
- Enchant descriptions and teaching-item reputation requirements use the pinned Forever client export below. Commerce vendor standing and prices come from the [faction reward tables](https://www.method.gg/wow-forever/azerorth-commerce-authority-and-durotar-supply-and-logistics-reputation-guide), matched to teaching-item IDs in `tools/commerce_patterns.json`. A faction filter includes its vendor recipes at every documented standing.

- The main catalog uses client data build 1.60.1.70888 from the [Profit export](https://github.com/ExcEssIv3/profit/tree/bbf0b653f8c14544e77d261fc2cb8b4606656b69/export). See Catalog-LICENSE.txt. The generator uses item and spell facts and omits the export's separate Zockify guide fields.
- Nine camping spells for Fishing, Skinning and Herbalism use game record IDs and material counts from [decoded Forever client data](https://github.com/MAF2414/wow-forever-talents/blob/bab6cc7556feb95978c11ecb64aaa403a1bf19dd/docs/professions-data.json), build 1.60.1.69876. Current availability of every catalog row has not been audited in game.
- Pilot metadata was checked on December 2, 2026 against Wowhead's [Forever Leatherworking guide](https://www.wowhead.com/forever/guide/professions/leatherworking-overview-trainer-locations-recipes), [Alliance commerce guide](https://www.wowhead.com/forever/guide/azeroth-commerce-authority-reputation-professions), [Horde logistics guide](https://www.wowhead.com/forever/guide/durotar-supply-and-logistics-reputation-professions), [Skirmisher's pattern](https://www.wowhead.com/forever/item=252902), and [Timbermaw pattern](https://www.wowhead.com/forever/item=19326). Select the URL in a recipe detail to copy it.
- Lib/ embeds the MIT-licensed [LibGuildSync 0.3.0](https://github.com/Nedyar/LibGuildSync/tree/c1f4285914292a5501d0d41446651aaf437062c1). Its original notice is in Lib/LICENSE. Local changes isolate the library inside this addon and scope its roster and sync to your current guild. Each installation keeps separate records by guild and realm. Online guildmates exchange revisions over addon messages.

## Pilot checks

In the project, regenerate Catalog.lua with `py tools/build_knights_catalog.py`. Run `lua5.1 tests/knights_pilot.lua PATH_TO_PINNED_LIBGUILDSYNC_CHECKOUT` to exercise the production files with the library's simulated WoW clients.

In Forever, have a first-time participant log in with the addon and keep their book closed. After guild sync, compare a second member's recipe results before and after the crafter opens their profession. Switch between Chat, Roster and the book, then close and reopen the guild frame. Check that a linked profession never overwrites the viewer's own knowledge.

