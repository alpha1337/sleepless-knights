local addon, ns = ...
local api = C_TradeSkillUI
local missingSince = {}
local generation, lastSkills = 0, nil
local byProfession, spellProfession = {}, {}
for _, row in ipairs(ns.catalog) do
 local id, spell = row[1], row[9]
 byProfession[id] = byProfession[id] or {}
 table.insert(byProfession[id], row)
 spellProfession[spell] = spellProfession[spell] == nil and id or 0
end
local function knowledgeAPI()
 return IsPlayerSpell or (C_SpellBook and C_SpellBook.IsSpellKnown)
end
local function exceptions()
 local settings=ns.db.settings
 settings.spellExceptions=settings.spellExceptions or {}
 local key=ns.playerGUID
 settings.spellExceptions[key]=settings.spellExceptions[key] or {}
 return settings.spellExceptions[key]
end
-- Book-closed checks only add positive discoveries. Only the owner's open
-- profession can authoritatively replace the list or mark coverage complete.
local function backgroundScan(record)
 generation=generation+1
 local ticket=generation
 local known=knowledgeAPI()
 if not known then return end
 local skip=exceptions()
 local work, found={},{}
 for id in pairs(record.skills) do
  found[id]={}
  for _,row in ipairs(byProfession[id] or {}) do work[#work+1]=row end
 end
 local cursor=1
 local function step()
  if generation~=ticket or record~=ns.Data.GetOwnRecord(false) then return end
  for i=cursor,math.min(cursor+63,#work) do
   local row=work[i]
   local id,spell=row[1],row[9]
   if spellProfession[spell]==id and not skip[spell] and ns.Try(known,spell)==true then
    found[id][spell]=true
   end
  end
  cursor=cursor+64
  if cursor<=#work then C_Timer.After(0.05,step); return end
  local changed=false
  for id,set in pairs(found) do
   local p=record.skills[id]
   if p then
    for _,spell in ipairs(p.known) do set[spell]=nil end
    if next(set) then
     for spell in pairs(set) do table.insert(p.known,spell) end
     table.sort(p.known)
     if p.scanned==0 then p.partial=true; p.scanned=ns.Now() end
     changed=true
    end
   end
  end
  if changed then ns.Data.TouchOwn(record) end
 end
 C_Timer.After(0.1,step)
end

local function branchFor(id)
 if not ns.branches[id] then return 0 end
 local known = IsPlayerSpell or (C_SpellBook and C_SpellBook.IsSpellKnown)
 if not known then return 0 end
 for _, b in ipairs(ns.branches[id]) do
  local result = ns.Try(known,b[1])
  if result == true then return b[1] end
  if result == nil then return 0 end
 end
 return 1
end

function ns.RefreshSkills()
 if not ns.Roster.ready or not GetProfessions then return end
 local record=ns.Data.GetOwnRecord(true)
 if not record then return end
 record.skills=record.skills or {}
 local seen,changed={},false
 local slots={GetProfessions()}
 for _,slot in pairs(slots) do
  local _,_,rank,cap,_,_,id=GetProfessionInfo(slot)
  if ns.professions[id] and type(rank)=="number" and type(cap)=="number" then
   seen[id],missingSince[id]=true,nil
   local branch=branchFor(id)
   local p=record.skills[id]
   if not p or (branch~=0 and p.branch~=0 and p.branch~=branch) then
    p={known={},scanned=0,partial=false}
    record.skills[id]=p
   end
   if branch==0 then branch=p.branch or 0 end
   if p.rank~=rank or p.cap~=cap or p.branch~=branch then
    p.rank,p.cap,p.branch=rank,cap,branch
    changed=true
   end
  end
 end
 for id in pairs(record.skills) do
  if not seen[id] then
   if missingSince[id] and GetTime()-missingSince[id]>=10 then
    record.skills[id],missingSince[id],changed=nil,nil,true
   elseif not missingSince[id] then
    missingSince[id]=GetTime()
    C_Timer.After(11,ns.RefreshSkills)
   end
  end
 end
 if changed or not ns.Data.IsShareable(record) then ns.Data.TouchOwn(record) end
 ns.ready=true
 local signature={}
 for id,p in pairs(record.skills) do signature[#signature+1]=id.."/"..p.branch end
 table.sort(signature)
 local key=ns.Roster.guildKey..":"..table.concat(signature,",")
 if key~=lastSkills then lastSkills=key; backgroundScan(record) end
end
function ns.Sync.OwnReady() return ns.ready==true end

function ns.Scan()
 if not ns.Roster.ready or not api or ns.Try(api.IsTradeSkillReady)~=true or ns.Try(api.IsDataSourceChanging) then return end
 for _,name in ipairs({"IsTradeSkillLinked","IsTradeSkillGuild","IsTradeSkillGuildMember","IsNPCCrafting"}) do
  if ns.Try(api[name]) then return end
 end
 local info=ns.Try(api.GetChildProfessionInfo)
 if not info or not info.professionID or info.professionID==0 then info=ns.Try(api.GetBaseProfessionInfo) end
 if not info then return end
 local id=(info.parentProfessionID or 0)>0 and info.parentProfessionID or info.professionID
 ns.RefreshSkills()
 local record=ns.Data.GetOwnRecord(false)
 local p=record and record.skills and record.skills[id]
 if not p then return end
 local ids=ns.Try(api.GetAllRecipeIDs)
 local partial=type(ids)~="table" or #ids==0
 if partial then ids=ns.Try(api.GetFilteredRecipeIDs) end
 if type(ids)~="table" or #ids==0 then return end
 local learned={}
 local skip=exceptions()
 for _,rid in ipairs(ids) do
  local recipe=ns.Try(api.GetRecipeInfo,rid)
  if not recipe then partial=true
  elseif recipe.learned and not recipe.isDummyRecipe then learned[rid]=true; skip[rid]=nil
  elseif recipe.isDummyRecipe or ns.Try(knowledgeAPI(),rid)==true then skip[rid]=true end
 end
 if partial then for _,rid in ipairs(p.known) do learned[rid]=true end end
 local list={}
 if not partial then
  -- A finished book scan takes precedence over a pending login batch.
  for _,row in ipairs(byProfession[id] or {}) do
   if not learned[row[9]] and ns.Try(knowledgeAPI(),row[9])==true then skip[row[9]]=true end
  end
  backgroundScan(record)
 end
 for rid in pairs(learned) do list[#list+1]=rid end
 table.sort(list)
 if p.scanned==0 or p.partial~=partial or table.concat(p.known,",")~=table.concat(list,",") or ns.Now()-p.scanned>=86400 then
  p.known,p.partial,p.scanned=list,partial,ns.Now()
  ns.Data.TouchOwn(record)
 end
end

local function learnedRecipe(spell)
 if type(spell)~="number" or not ns.Roster.ready then return end
 local info=ns.Try(api.GetProfessionInfoByRecipeID,spell)
 if not info then return end
 local id=(info.parentProfessionID or 0)>0 and info.parentProfessionID or info.professionID
 local record=ns.Data.GetOwnRecord(false)
 local p=record and record.skills and record.skills[id]
 if not p then return end
 for _,existing in ipairs(p.known) do if existing==spell then return end end
 p.known[#p.known+1]=spell
 table.sort(p.known)
 if p.scanned==0 then p.partial=true end
 ns.Data.TouchOwn(record)
end
local f=CreateFrame("Frame")
ns.RegisterEvents(f,"ADDON_LOADED","PLAYER_LOGIN","PLAYER_LOGOUT","SKILL_LINES_CHANGED","SPELLS_CHANGED","NEW_RECIPE_LEARNED","TRADE_SKILL_SHOW","TRADE_SKILL_LIST_UPDATE","TRADE_SKILL_DATA_SOURCE_CHANGED")
f:SetScript("OnEvent",function(_,event,arg)
 if event=="ADDON_LOADED" then
  if arg==addon then ns.Data.Load() end
 elseif event=="PLAYER_LOGIN" then
  ns.On("GuildChanged",function() ns.ready=false; missingSince={}; lastSkills=nil; generation=generation+1 end)
  ns.On("RosterUpdated",ns.RefreshSkills)
  ns.guildSync.Start(ns)
  C_Timer.After(2,ns.RefreshSkills)
 elseif event=="PLAYER_LOGOUT" then
  ns.Data.PackForSave(ns.db)
 elseif event=="SPELLS_CHANGED" then
  ns.Debounce("spellbook",2,function()
   local record=ns.Roster.ready and ns.Data.GetOwnRecord(false)
   if record and record.skills then backgroundScan(record) end
  end)
 elseif event=="SKILL_LINES_CHANGED" then
  ns.Debounce("skills",1,ns.RefreshSkills)
 else
  if event=="NEW_RECIPE_LEARNED" then learnedRecipe(ns.Plain(arg)) end
  ns.Debounce("scan",0.3,ns.Scan,1)
 end
end)
