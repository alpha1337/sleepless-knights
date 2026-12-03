local _, ns = ...
ns.professions = {
 [129]="First Aid", [164]="Blacksmithing", [165]="Leatherworking", [171]="Alchemy",
 [182]="Herbalism", [185]="Cooking", [186]="Mining", [197]="Tailoring", [202]="Engineering",
 [333]="Enchanting", [356]="Fishing", [393]="Skinning",
}
-- Specialization spells, most specific first where a branch has children.
ns.branches = {
 [165]={{10656,"Dragonscale"},{10658,"Elemental"},{10660,"Tribal"}},
 [202]={{20219,"Gnomish"},{20222,"Goblin"}},
 [164]={{17039,"Swordsmith"},{17040,"Hammersmith"},{17041,"Axesmith"},{9788,"Armorsmith"},{9787,"Weaponsmith"}},
}
ns.branchNames = {[0]="Branch unreported",[1]="Unspecialized"}
for _, list in pairs(ns.branches) do
 for _, entry in ipairs(list) do ns.branchNames[entry[1]] = entry[2] end
end
-- Forever Wowhead pattern and profession guides. See SOURCES.md.
ns.requirements = {
 [1255005]="Alliance: Azeroth Commerce Authority • Daniel Stitchsong, Redridge Mountains\nHorde: Durotar Supply and Logistics • The Barrens\nFriendly • 60 Merchant's Favor • Crafter only (binds on pickup)",
 [23703]="Timbermaw Hold • Honored • Meilosh, Felwood",
}
ns.recipeBranch = {}
ns.generalLeatherworking = {[2152]=true,[23703]=true,[1255005]=true}
local names = {
 Tribal="Chimeric Gloves|Ironfeather Shoulders|Wildthorn Mail|Chimeric Boots|Frostsaber Boots|Chimeric Leggings|Frostsaber Leggings|Warbear Woolies|Chimeric Vest|Devilsaur Gauntlets|Ironfeather Breastplate|Frostsaber Gloves|Devilsaur Leggings|Frostsaber Tunic|Helm of the Great Chief|Corehound Boots|Corehound Belt|Hide of the Wild",
 Elemental="Living Shoulders|Volcanic Leggings|Stormshroud Pants|Living Leggings|Stormshroud Armor|Volcanic Breastplate|Storm Gauntlets|Stormshroud Shoulders|Volcanic Shoulders|Living Breastplate|Stormshroud Gloves|Invulnerable Mail|Molten Belt|Molten Helm|Shifting Cloak",
 Dragonscale="Green Dragonscale Breastplate|Green Dragonscale Leggings|Blue Dragonscale Breastplate|Black Dragonscale Breastplate|Black Dragonscale Shoulders|Blue Dragonscale Shoulders|Black Dragonscale Leggings|Red Dragonscale Breastplate|Black Dragonscale Boots|Chromatic Cloak|Chromatic Gauntlets|Dreamscale Breastplate|Onyxia Scale Breastplate",
}
for branch, items in pairs(names) do
 for name in items:gmatch("[^|]+") do ns.recipeBranch[name] = branch end
end

