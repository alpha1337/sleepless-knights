# Sleepless Knights Guild Professions

Find out who in your guild can craft a recipe, see which crafters are online, and track Onyxia attunement. Built by Sleepless Knights for any WoW Forever guild. Each guild has its own directory.

## Install with WowUp

1. Select **WoW Forever** in WowUp.
2. Open **Get Addons → Install from URL** and paste `https://github.com/alpha1337/sleepless-knights`.
3. Under **My Addons**, right-click **Sleepless Knights** and enable **Auto Update**.

Existing ZIP users can install over the same `SleeplessKnights` addon folder. Keep the game's saved variables to retain guild records. If installing manually, download the ZIP ending in `-forever.zip` from the [latest release](https://github.com/alpha1337/sleepless-knights/releases/latest).

In game, type `/skcraft` or open the book tab in Guild & Communities. [Usage, data sources, and pilot checks](SleeplessKnights/SOURCES.md).

## Publish an update

Commit the addon changes and bump the Version field in `SleeplessKnights/SleeplessKnights.toc`. Push that commit to main. GitHub Actions runs the simulated guild test and publishes the matching version tag and Forever ZIP. A matching version tag pushed manually also triggers the workflow. Guild members keep the same WowUp install URL.
