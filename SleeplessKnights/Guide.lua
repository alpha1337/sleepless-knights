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
local factions, rankings = {}, {}
ns.reputationFilters = {}
for spell, sources in pairs(ns.recipeReputations) do
 local lines={}
 for _, source in ipairs(sources) do
  local faction,standing,cost=unpack(source)
  local parts={faction}
  factions[faction]=true
  if standing~="" then
   parts[#parts+1]=standing
   rankings[standing]=true
  end
  if cost>0 then parts[#parts+1]=cost.." Merchant's Favor" end
  lines[#lines+1]=table.concat(parts," • ")
 end
 ns.requirements[spell]=ns.requirements[spell] or table.concat(lines,"\n")
end
for faction in pairs(factions) do table.insert(ns.reputationFilters,faction) end
table.sort(ns.reputationFilters)
for _,standing in ipairs({"Neutral","Friendly","Honored","Revered","Exalted"}) do
 if rankings[standing] then table.insert(ns.reputationFilters,standing) end
end
function ns.HasReputation(spell,filter)
 for _,source in ipairs(ns.recipeReputations[spell] or {}) do
  if filter==source[1] or filter==source[2] then return true end
 end
 return false
end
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

