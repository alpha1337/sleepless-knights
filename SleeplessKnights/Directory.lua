local _, ns = ...
local native = {}
local cached
local function invalidate() cached=nil end
ns.On("DataChanged",invalidate)
ns.On("RosterUpdated",invalidate)
ns.On("GuildChanged",function() native={}; invalidate() end)
local function refreshNative()
 invalidate()
 native={}
 if not ns.Roster.guildKey or not C_Club then return end
 local club=ns.Roster.GuildClubID()
 if not club then return end
 local members=ns.Plain(ns.Try(C_Club.GetClubMembers,club))
 if not ns.CanRead(members) then return end
 for _,member in ipairs(members) do
  local info=ns.Try(C_Club.GetMemberInfo,club,member)
  if info and ns.CanRead(info) then
   local guid=ns.Plain(info.guid)
   if guid and ns.Roster.members[guid] then
    local list={}
    for i=1,2 do
     local id=ns.Plain(info["profession"..i.."ID"])
     if ns.professions[id] then list[id]={branch=0,scanned=0,known={}} end
    end
    native[guid]=list
   end
  end
 end
end
ns.RefreshNative=refreshNative

local lookup={}
local itemNames={}
for _,r in ipairs(ns.catalog) do
 lookup[r[1].."/"..r[9]]=r
 for _,mat in ipairs(r[12] or {}) do itemNames[mat[1]]=mat[3] end
end

local function scannedIngredients(schematic)
 local materials={}
 if not ns.CanRead(schematic) or not ns.CanRead(schematic.reagentSlotSchematics) then return materials end
 for _,slot in ipairs(schematic.reagentSlotSchematics) do
  if ns.CanRead(slot) and ns.CanRead(slot.reagents) then
   for _,option in ipairs(slot.reagents) do
    local id=ns.CanRead(option) and ns.Number(option.itemID)
    if id and id>0 then
     materials[#materials+1]={id,ns.Number(slot.quantityRequired) or "?",itemNames[id]}
    end
   end
  end
 end
 return materials
end
function ns.MaterialName(material)
 return material[3] or ns.Plain(ns.Try(C_Item and C_Item.GetItemNameByID,material[1])) or ("Item #"..material[1])
end
-- Walk from a reagent to the recipes that consume it, then follow their outputs.
-- Index item IDs so alternate recipes and identically named items stay distinct.
local indexedExtras, consumers, materials
local function indexRecipes(recipes)
 for _,recipe in pairs(recipes) do
  for _,mat in ipairs(recipe[12] or {}) do
   local id=mat[1]
   materials[id]=materials[id] or mat
   consumers[id]=consumers[id] or {}
   table.insert(consumers[id],recipe)
  end
 end
end
local function usesOf(term,directOnly)
 local queue,visited,matches={},{},{}
 for id,mat in pairs(materials) do
  if ns.MaterialName(mat):lower():find(term,1,true) then
   queue[#queue+1]=id
   visited[id]=true
  end
 end
 local directCount=#queue
 local pos=1
 while pos<=#queue do
  local id=queue[pos]
  for _,recipe in ipairs(consumers[id]) do
   if matches[recipe]==nil then
    -- Zero denotes a direct use. Otherwise retain the immediate ingredient for display.
    matches[recipe]=pos<=directCount and 0 or id
    local output=recipe[8]
    if not directOnly and consumers[output] and not visited[output] then
     visited[output]=true
     queue[#queue+1]=output
    end
   end
  end
  pos=pos+1
 end
 return matches
end
function ns.IngredientMatches(terms,extras,directOnly)
 if #terms==0 then return {} end
 if indexedExtras~=extras then
  indexedExtras,consumers,materials=extras,{},{}
  indexRecipes(ns.catalog)
  indexRecipes(extras)
 end
 local matches=usesOf(terms[1],directOnly)
 for i=2,#terms do
  local other=usesOf(terms[i],directOnly)
  for recipe,via in pairs(matches) do
   if other[recipe]==nil then matches[recipe]=nil
   elseif via==0 then matches[recipe]=other[recipe] end
  end
 end
 return matches
end
function ns.IngredientLabel(id)
 return ns.MaterialName(materials[id])
end
local function linkedSkill(book, own, updated)
 if own and not own.partial and own.scanned >= book.scanned then return own end
 local known = book.known
 if own and own.partial and (updated or own.scanned) >= book.scanned then
  local set = {}
  known = {}
  for _, list in ipairs({book.known, own.known}) do
   for _, rid in ipairs(list) do
    if not set[rid] then known[#known+1] = rid; set[rid] = true end
   end
  end
  table.sort(known)
 end
 return {known=known,scanned=book.scanned,linked=true,branch=own and own.branch or 0,
         rank=own and own.rank,cap=own and own.cap}
end
function ns.Directory()
 if cached then return unpack(cached) end
 local guild=ns.Data.CurrentGuild(false)
 local owners,people,extras,coverage={},{},{},{}
 local linked={}
 for _,book in pairs(guild and guild.books or {}) do
  linked[book.guid]=linked[book.guid] or {}
  linked[book.guid][book.id]=book
 end
 for guid,member in pairs(ns.Roster.members) do
  local rec=guild and guild.members[guid]
  local skills=rec and rec.skills or native[guid] or {}
  local function add(id,p)
   local row={guid=guid,name=member.n,online=member.on,prof=id,skill=p}
   people[#people+1]=row
   if not id then return end
   local c=coverage[id] or {0,0}
   coverage[id]=c
   c[2]=c[2]+1
   if p.scanned>0 and not p.partial and not p.linked then c[1]=c[1]+1 end
   for _,rid in ipairs(p.known) do
    local key=id.."/"..rid
    owners[key]=owners[key] or {onlineCount=0}
    if guid==ns.playerGUID then owners[key].knownByPlayer=true end
    table.insert(owners[key],row)
    if row.online then owners[key].onlineCount=owners[key].onlineCount+1 end
    if not lookup[key] and not extras[key] then
     local schematic=ns.Try(C_TradeSkillUI and C_TradeSkillUI.GetRecipeSchematic,rid,false)
     local output=ns.CanRead(schematic) and ns.Number(schematic.outputItemID) or 0
     extras[key]={id,ns.Try(C_Spell.GetSpellName,rid) or ("Spell #"..rid),0,"Member scan","","",0,output,rid,
      output>0 and ns.Plain(ns.Try(C_Item and C_Item.GetItemNameByID,output)) or "",nil,scannedIngredients(schematic)}
    end
   end
  end
  local books=linked[guid] or {}
  local reported=false
  for id,p in pairs(skills) do
   add(id,books[id] and linkedSkill(books[id],p,rec and rec.t) or p)
   reported=true
  end
  for id,book in pairs(books) do
   if not skills[id] and (not rec or (rec.t or 0)<book.scanned) then
    add(id,linkedSkill(book)); reported=true
   end
  end
  if not reported then add(nil,{known={},scanned=0,branch=0}) end
 end
 local function group(row)
  return (ns.professions[row.prof] or "Professions unreported").." / "..(ns.branches[row.prof] and ns.branchNames[row.skill.branch] or "")
 end
 table.sort(people,function(a,b)
  if group(a)~=group(b) then return group(a)<group(b) end
  if a.skill.rank~=b.skill.rank then return (a.skill.rank or -1)>(b.skill.rank or -1) end
  return a.name<b.name
 end)
 cached={people,owners,extras,coverage}
 return unpack(cached)
end
function ns.SortCrafters(list)
 if list.sorted then return end
 table.sort(list,function(a,b) if a.online~=b.online then return a.online end return a.name<b.name end)
 list.sorted=true
end
function ns.Matches(text,query)
 text=text:lower()
 for word in query:lower():gmatch("%S+") do if not text:find(word,1,true) then return false end end
 return true
end
function ns.Recipe(id,spell) return lookup[id.."/"..spell] end
