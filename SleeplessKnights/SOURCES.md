# Sleepless Knights Guild Professions

The Recipes tab hides recipes your current character already knows, including recipes shared with another crafter. Enable **Filter → Show recipes I know** to include them. Your choice is saved across sessions. Guildmates can still find you as a crafter.

The number beside a recipe counts online guild members with a learned record. The Guild crafters button opens a name search and a paged list, sorted online first. Use its All crafters / Online only toggle to narrow the list. Under Filter, Item rarity matches the quality of the crafted item. “No item rarity” includes enchants without a resulting item and outputs whose quality is unrecorded.

Open Guild & Communities, select Sleepless Knights, and click the book tab on the right. Type `/skcraft` to open the same page or `/skcraft devilsaur` to search. Filter to a profession to browse its recipe categories. Expand a heading or select a recipe for its reagents and crafters.

Each participating character checks catalog spell IDs against their own spellbook in small batches after login. Confirmed spells in a single profession can be shared immediately. An initial background list is partial. Opening your own profession book reconciles missing entries and removes obsolete ones. A filtered book preserves entries outside the filter. Guildmates without the addon can appear with basic profession information. Offline owners remain searchable from the last received record.

The catalog is English. The recipe rows carry the profession, name, learning skill where recorded, acquisition type, tools or station, materials, teaching item ID, output item ID, crafting spell ID, and output name. Some client spell records have uncertain obtainability. Positive learned records discovered by the guild appear even without a bundled catalog row. Offline availability is based on the last scan. Branch and reputation annotations are partial, with Leatherworking as the pilot. Branch filters for other professions apply to the member directory.

## Share a profession through guild chat

Members can contribute without installing the addon. Open your profession, start a guild chat message with `/g`, use the profession window's link button to insert your book, and send the message.

On one character running the addon, open `/skcraft` → **Filter** and enable **Import guild profession links** before the link is posted. Open the guildmate's link within 15 minutes. A local chat message confirms the number of learned recipes imported. Other members running version 0.4.0 or later receive the result through guild sync, including when they log in later. The option controls local capture and is off by default.

The member directory labels these reports **Guild chat link**. To update a report after learning recipes, post and open a fresh link. A newer complete scan from the crafter takes precedence. The game must be able to load the linked book and identify its owner.

## Onyxia attunement

Open the guild book and select **Onyxia**. Select a member to see their faction's quest checklist, last check time and whether they carried the Drakefire Amulet at that check. Use the search box to find a character or status. Every guild member appears, including offline characters. Each character needs to log in with version 0.5.0 or later to report. Members with no report appear as **Unreported**. Offline members retain their last reported status.

The addon checks your character's quest log and completed quests, and counts item 16309 in bags and equipped gear. Turning in the final quest or carrying the amulet confirms attunement. A character who finished the chain can still need to retrieve the amulet before raiding. The Alliance and Horde routes follow [Blizzard’s Forever raid overview](https://worldofwarcraft.blizzard.com/en-gb/news/24303009).

## Data and third-party code

- The main catalog uses client data build 1.60.1.70888 from the [Profit export](https://github.com/ExcEssIv3/profit/tree/bbf0b653f8c14544e77d261fc2cb8b4606656b69/export). See Catalog-LICENSE.txt. The generator uses item and spell facts and omits the export's separate Zockify guide fields.
- Nine camping spells for Fishing, Skinning and Herbalism use game record IDs and material counts from [decoded Forever client data](https://github.com/MAF2414/wow-forever-talents/blob/bab6cc7556feb95978c11ecb64aaa403a1bf19dd/docs/professions-data.json), build 1.60.1.69876. Current availability of every catalog row has not been audited in game.
- Pilot metadata was checked on December 2, 2026 against Wowhead's [Forever Leatherworking guide](https://www.wowhead.com/forever/guide/professions/leatherworking-overview-trainer-locations-recipes), [Alliance commerce guide](https://www.wowhead.com/forever/guide/azeroth-commerce-authority-reputation-professions), [Horde logistics guide](https://www.wowhead.com/forever/guide/durotar-supply-and-logistics-reputation-professions), [Skirmisher's pattern](https://www.wowhead.com/forever/item=252902), and [Timbermaw pattern](https://www.wowhead.com/forever/item=19326). Select the URL in a recipe detail to copy it.
- Lib/ embeds the MIT-licensed [LibGuildSync 0.3.0](https://github.com/Nedyar/LibGuildSync/tree/c1f4285914292a5501d0d41446651aaf437062c1). Its original notice is in Lib/LICENSE. Local changes isolate the library inside this addon and limit its roster and sync to Sleepless Knights. Each installation saves its own guild data; online peers exchange revisions over addon messages.

## Pilot checks

In the project, regenerate Catalog.lua with `py tools/build_knights_catalog.py`. Run `lua5.1 tests/knights_pilot.lua PATH_TO_PINNED_LIBGUILDSYNC_CHECKOUT` to exercise the production files with the library's simulated WoW clients.

In Forever, have a first-time participant log in with the addon and keep their book closed. After guild sync, compare a second member's recipe results before and after the crafter opens their profession. Switch between Chat, Roster and the book, then close and reopen the guild frame. Check that a linked profession never overwrites the viewer's own knowledge.

