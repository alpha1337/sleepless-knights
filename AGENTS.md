# Sleepless Knights release process

For each addon update, bump the version in `SleeplessKnights/SleeplessKnights.toc` and run the Lua 5.1 guild simulation. Commit the tested addon and its associated changes to `alpha1337/sleepless-knights` and push to `main`. Verify that the **Publish Forever addon** workflow succeeds for that commit and publishes the matching ZIP under the version tag.

Install the published ZIP in the local WoW Forever client's `_forever_/Interface/AddOns/SleeplessKnights` directory. Verify the installed files against the release asset and confirm the installed TOC version. Report the release link and how to load the update in game.
