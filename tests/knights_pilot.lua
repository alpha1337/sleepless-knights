-- Lua 5.1. Pass the pinned LibGuildSync checkout path (see SOURCES.md).
LIB_PATH=assert(arg[1])
ADDON_PATH="SleeplessKnights"
ADDON_NAME="SleeplessKnights"
local H=dofile(LIB_PATH.."/Tests/harness.lua")
local world=H.NewWorld({seed=7})
world.guildName="The Night Watch"
local hiddenValue={}
local makeEnv=world.MakeEnv
function world:MakeEnv(c)
 local env=makeEnv(self,c)
 env.issecretvalue=function(value) return value==hiddenValue end
 env.C_Club={GetGuildClubId=function() return 1 end}
 return env
end
local function client(name,skills)
 return world:NewClient(name,{addons={H.MAIN},professions=skills or {}})
end
local alice=client("Asha",{{sl=165,r=290,m=300,spell=2108}})
alice.knownSpells={[10660]=true,[19097]=true}
local bob=client("Borin")
local cara=client("Cara")
local doranKey,doranGuid=world:AddMember("Doran",nil,{})
world:Login(alice)
world:Login(bob)
world:RunFor(5)
world:RunFor(120)
local function owners(c,id)
 local _,byID=c.ns.Directory()
 return byID["165/"..id] or {}
end
local function clean()
 assert(#world.errors==0,table.concat(world.errors,"\n"))
end
clean()
assert(#owners(bob,19097)==1 and #owners(bob,23703)==0,"login sync before any book was opened")
assert(owners(bob,19097)[1].skill.partial,"login discoveries marked partial")
world:OpenProfession(alice,165,{19097,23703},{19097})
world:RunFor(120)
assert(not owners(bob,19097)[1].skill.partial,"book reconciles full list")
-- Supply the widget geometry methods outside the sync harness's UI subset.
H.TemplateRegions.BasicFrameTemplateWithInset={TitleText="FontString"}
H.FrameMethods.GetFontString=function(self) return self:CreateFontString() end
H.FrameMethods.GetParent=function(self) return self._parent end
H.FrameMethods.GetStringHeight=function() return 40 end
H.NoOpMethods.SetVerticalScroll=true
H.NoOpMethods.EnableMouseWheel=true
H.NoOpMethods.SetMinMaxValues=true
H.NoOpMethods.SetHyperlinksEnabled=true
H.FrameMethods.IsOwned=function(self,owner) return self._owner==owner end
local labels={}
local newLabel=H.FrameMethods.CreateFontString
H.FrameMethods.CreateFontString=function(self,...)
 local label=newLabel(self,...)
 labels[#labels+1]=label
 return label
end
bob.env.C_TradeSkillUI.GetRecipeDescription=function() return "" end
local tip=bob.env.GameTooltip
tip.SetOwner=function(self,owner) self._owner=owner end
tip.SetHyperlink=function(self,link) self.target=link end
tip.SetSpellByID=function(self,id) self.target="spell:"..id end
for _,name in ipairs({"SetThumbTexture","SetValueStep","SetOrientation","SetObeyStepOnDrag"}) do H.NoOpMethods[name]=true end
H.FrameMethods.GetThumbTexture=function(self) return self:CreateTexture() end
bob.env.CommunitiesFrame=H.FakeCommunities(bob)
bob.env.CommunitiesFrame.GetSelectedClubId=function() return 1 end
bob.env.C_Club={GetGuildClubId=function() return 1 end}
world:FireEvent(bob,"ADDON_LOADED","Blizzard_Communities")
bob.env.SleeplessKnightsGuildTab:GetScript("OnClick")(bob.env.SleeplessKnightsGuildTab)
assert(bob.env.SleeplessKnightsGuildPage:IsShown(),"guild side tab opens embedded page")
bob.env.CommunitiesFrame:SetDisplayMode("Chat")
assert(not bob.env.SleeplessKnightsGuildPage:IsShown(),"Blizzard tab restores native page")
bob.env.SlashCmdList.SLEEPLESSKNIGHTS("devilsaur leggings")
local function findButton(text)
 for _,frame in ipairs(bob.created) do
  if frame._text==text and frame:IsShown() then return frame end
 end
end
local function findRow(text)
 for _,frame in ipairs(bob.created) do
  if frame.row and frame.row.text==text and frame:IsShown() then return frame.row end
 end
end
assert(findRow("Devilsaur Leggings").status:find("Available"),"catalog search through /skcraft")
local function click(text)
 local b=assert(findButton(text),text)
 b:GetScript("OnClick")(b)
end
-- One popular recipe with more owners than fit in the guild card.
local guild=bob.ns.Data.CurrentGuild(false)
local roster=bob.ns.Roster.members
for i=1,60 do
 local key="test-crafter-"..i
 roster[key]={n=("Crafter %02d"):format(i),on=i<=12}
 guild.members[key]={skills={[165]={rank=300,cap=300,branch=10660,scanned=0,known={19097}}}}
end
bob.ns.Fire("DataChanged")
local recipe=findRow("Devilsaur Leggings")
assert(recipe.owners.onlineCount==13 and #recipe.owners==61,"only online owners counted")
click("Guild crafters (61)")
click("Next")
assert(findButton("Previous"),"can page forward through owners")
click("Show online only")
assert(not findButton("Previous"),"online filter restarts at first page")
click("Next")
assert(not findButton("Next"),"only two pages for 13 online owners")
local ownerSearch
for _,f in ipairs(bob.created) do
 if f._template=="SearchBoxTemplate" and f:GetParent()==findButton("Show all crafters"):GetParent() then ownerSearch=f end
end
assert(ownerSearch,"crafter name search")
ownerSearch:SetText("Crafter 12")
ownerSearch:GetScript("OnTextChanged")(ownerSearch)
assert(not findButton("Next") and not findButton("Previous"),"name search narrows active filter and resets page")
click("Back to recipe")
for i=1,60 do
 local key="test-crafter-"..i
 guild.members[key],roster[key]=nil,nil
end
bob.ns.Fire("DataChanged")
local menu
bob.env.MenuUtil={CreateContextMenu=function(b,build) menu=H.NewMenuDescription(); build(b,menu) end}
local function entry(sub,text)
 for _,opt in ipairs(sub.entries) do if opt.text==text then return opt end end
 error(text)
end
local function search(query) bob.env.SlashCmdList.SLEEPLESSKNIGHTS(query) end
do
 local box,slider
 for _,frame in ipairs(bob.created) do
  if frame._template=="SearchBoxTemplate" and frame:GetText()=="devilsaur leggings" then box=frame end
  if frame:GetScript("OnValueChanged") and frame._type=="Slider" then slider=frame end
 end
 assert(box and slider,"recipe search box and results scrollbar")
 for _,query in ipairs({"living","living ess","Living Essence"}) do
  box:SetText(query)
  box:GetScript("OnTextChanged")(box,true)
  assert(findRow("Uses the ingredient directly") and findRow("Bleakwood Hew").via==0,
   "typing "..query.." shows a blacksmithing recipe that consumes Living Essence on the first page")
 end
 local expected,seen={},{}
 for _,recipe in ipairs(bob.ns.catalog) do
  for _,mat in ipairs(recipe[12] or {}) do
   if mat[1]==12803 then expected[recipe]=true end
  end
 end
 local offset=0
 while true do
  for _,frame in ipairs(bob.created) do
   local row=frame.row
   if row and row.via==0 then seen[row.recipe]=true end
  end
  if findRow("Uses a crafted ingredient") or findRow("Other search matches") then break end
  offset=offset+10
  assert(offset<=#bob.ns.catalog,"missing end of direct ingredient matches")
  slider:GetScript("OnValueChanged")(slider,offset)
 end
 for recipe in pairs(expected) do assert(seen[recipe],"missing direct use: "..recipe[2]) end
 for recipe in pairs(seen) do assert(expected[recipe],"false direct use: "..recipe[2]) end
 click("Filter"); entry(menu,"Ingredients only").setSelected()
 box:SetText("living ess"); box:GetScript("OnTextChanged")(box,true)
 local shown={}
 local expectedCount=0
 for _ in pairs(expected) do expectedCount=expectedCount+1 end
 for pos=0,expectedCount+14,10 do
  slider:GetScript("OnValueChanged")(slider,pos)
  for _,frame in ipairs(bob.created) do
   local row=frame.row
   if row and row.recipe then
    assert(expected[row.recipe] and row.via==0,"direct filter showed "..row.text)
    shown[row.recipe]=true
   end
  end
 end
 for recipe in pairs(expected) do assert(shown[recipe],"direct filter missed "..recipe[2]) end
 search("Firefin, Kingsblood")
 assert(not findRow("Elixir of Fire Power"),"every comma-separated reagent must be direct")
 search("Earth to Life")
 assert(not findRow("Transmute: Earth to Life"),"title alone cannot match")
 click("Filter"); entry(menu,"Reset filters").callback()
 assert(findRow("Transmute: Earth to Life"),"reset restores title search")
end
local alchemy=bob.ns.Data.GetOwnRecord(false).skills
local priorAlchemy=alchemy[171]
alchemy[171]={rank=150,cap=225,branch=0,scanned=bob.ns.Now(),known={7837}}
bob.ns.Fire("DataChanged")
search("firefin")
assert(findRow("Fire Oil").via==0,"partial ingredient search includes the player's learned Fire Oil")
assert(findRow("Elixir of Fire Power").via==6371,"Firefin reaches elixirs through Fire Oil")
assert(findRow("Enchant Cloak - Lesser Fire Resistance").via==6371,"ingredient search crosses professions")
search("FireFin, Kingsblood")
assert(findRow("Elixir of Fire Power") and not findRow("Fire Oil"),"intersect direct and indirect ingredient matches")
alchemy[171]=priorAlchemy
bob.ns.Fire("DataChanged")
search("DEVILSAUR LEATHER")
assert(findRow("Devilsaur Leggings"),"find a recipe by ingredient name")
search("devilsaur leather,  rune thread")
assert(findRow("Devilsaur Leggings"),"both ingredients can occur in different slots")
search("devilsaur leather, copper bar")
assert(not findRow("Devilsaur Leggings"),"all ingredient filters must match")
local portrait
for _,frame in ipairs(bob.created) do
 if frame._template=="CircularGiantItemButtonTemplate" then portrait=frame end
end
search("agility dusky bracers")
assert(findRow("Dusky Bracers"),"gear search reads crafted item stats")
portrait:GetScript("OnEnter")(portrait)
assert(tip.target=="item:7378","result icon shows crafted item")
local modified=false
local draft="Looking for "
local bracers="|cff1eff00|Hitem:7378|h[Dusky Bracers]|h|r"
local shard="|cff0070dd|Hitem:14344|h[Large Brilliant Shard]|h|r"
local enchant="|cff71d5ff|Hspell:1248665|h[Enchant Bracer - Superior Deflection]|h|r"
bob.env.IsModifiedClick=function(binding) return binding=="CHATLINK" and modified end
bob.env.C_Item.GetItemInfo=function(id) return "Item",({[7378]=bracers,[14344]=shard})[id] end
bob.env.C_Spell.GetSpellLink=function(id) if id==1248665 then return enchant end end
bob.env.ChatFrameUtil.InsertLink=function(text)
 if not draft then return false end
 draft=draft..text; return true
end
bob.env.ChatFrameUtil.OpenChat=function(text) assert(not draft); draft=text end
local function clickIcon(button) portrait:GetScript("OnClick")(portrait,button) end
clickIcon("LeftButton")
modified=true; clickIcon("RightButton")
assert(draft=="Looking for ","ordinary and right clicks leave the message alone")
clickIcon("LeftButton")
assert(draft=="Looking for "..bracers,"shift-click inserts the native crafted item link into the draft")
search("agility greater stats")
assert(findRow("Enchant Chest - Greater Stats"),"all-stat enchant grants agility")
search("agility grilled squid")
assert(not findRow("Grilled Squid"),"Forever grilled squid gives crit")
search("agility mongoose")
assert(findRow("Elixir of the Mongoose"),"consumable buff found without stat in name")
search("enchant bracer superior deflection")
for _,faction in ipairs({"Azeroth Commerce Authority","Durotar Supply and Logistics","Honored"}) do
 click("Filter"); entry(entry(menu,"Reputation"),faction).setSelected()
 assert(findRow("Enchant Bracer - Superior Deflection"),"Superior Deflection sold by "..faction)
end
portrait:GetScript("OnEnter")(portrait)
assert(tip.target=="spell:1248665","enchant icon shows the spell")
local content=portrait:GetParent()
draft=nil; clickIcon("LeftButton")
assert(draft==enchant,"shift-click opens a draft with the selected enchant spell link")
content:GetScript("OnHyperlinkClick")(content,"item:14344","icon and quantity","LeftButton")
assert(draft==enchant..shard,"shift-click inserts the reagent's native link")
content:GetScript("OnHyperlinkClick")(content,"item:999999","uncached","LeftButton")
assert(draft==enchant..shard,"uncached reagent leaves the draft intact")
local foundDescription=false
for _,frame in ipairs(labels) do
 if frame:GetParent()==content and frame._text and frame._text:find("Permanently enchant bracers") then
  foundDescription=frame._text:find("|Hitem:14344|h",1,true)~=nil
 end
end
assert(foundDescription,"enchant description and linked reagent displayed")
content:GetScript("OnHyperlinkEnter")(content,"item:14344")
assert(tip.target=="item:14344" and tip:IsOwned(content),"reagent tooltip")
content:GetScript("OnHyperlinkLeave")(content)
assert(not tip:IsShown(),"reagent tooltip hides on leave")
click("Filter"); entry(entry(menu,"Reputation"),"Argent Dawn").setSelected()
assert(not findRow("Enchant Bracer - Superior Deflection"),"unrelated faction excluded")
local argent=bob.ns.Recipe(164,16660)[2]
search(argent)
assert(findRow(argent),"another faction's teaching item indexed")
click("Filter"); entry(menu,"Reset filters").callback()
search("devilsaur leggings")
local ownSkills=bob.ns.Data.GetOwnRecord(false).skills
ownSkills[165]={rank=300,cap=300,branch=0,scanned=bob.ns.Now(),known={19097,23703}}
bob.ns.Fire("DataChanged")
assert(not findRow("Devilsaur Leggings"),"shared recipe hidden when current character knows it")
local soloName=bob.ns.Recipe(165,23703)[2]
bob.env.SlashCmdList.SLEEPLESSKNIGHTS(soloName)
assert(not findRow(soloName),"recipe known only by current character hidden")
click("Filter")
assert(not entry(menu,"Show recipes I know").isSelected(),"default hides known recipes")
entry(menu,"Show recipes I know").setSelected()
assert(#findRow(soloName).owners==1,"opt-in restores own recipe")
bob.env.SlashCmdList.SLEEPLESSKNIGHTS("devilsaur leggings")
assert(findRow("Devilsaur Leggings").owners.onlineCount==2,"opt-in restores shared recipe with both crafters")
click("Filter")
entry(menu,"Reset filters").callback()
assert(not findRow("Devilsaur Leggings") and #owners(bob,19097)==2,"reset hides own recipes and preserves guild records")
ownSkills[165]=nil
bob.ns.Fire("DataChanged")
assert(#findRow("Devilsaur Leggings").owners==1,"guildmate recipe visible after ownership changes")
click("Filter")
entry(entry(menu,"Item rarity"),"Common").setSelected()
assert(not findRow("Devilsaur Leggings"),"common filter excludes rare output")
click("Filter")
entry(entry(menu,"Item rarity"),"Rare").setSelected()
assert(findRow("Devilsaur Leggings"),"rare filter includes rare output")
click("Filter")
entry(menu,"Reset filters").callback()
bob.env.C_Club={GetGuildClubId=function() return 1 end,GetClubMembers=function() return {1} end,
 GetMemberInfo=function() return {guid=doranGuid,profession1ID=165,profession1Rank=1} end}
bob.ns.RefreshNative()
local rosterButton=assert(findButton("Guild members"))
rosterButton:GetScript("OnClick")(rosterButton)
assert(findRow("Asha").group=="Leatherworking / Tribal" and findRow("Asha").member.skill.rank==290,"roster shows skill and specialization")
assert(findRow("Doran").group=="Leatherworking / Branch unreported" and findRow("Doran").member.skill.rank==nil,"non-user profession only")
-- Exercise the same member rows through the chart, including a multi-profession
-- character, a roster-only profession, search, and empty results.
do
 local facets={}
 bob.env.UPPER_LEFT_VERTEX,bob.env.LOWER_LEFT_VERTEX=1,2
 bob.env.UPPER_RIGHT_VERTEX,bob.env.LOWER_RIGHT_VERTEX=3,4
 H.FrameMethods.SetVertexOffset=function(self,vertex,x,y)
  facets[self]=facets[self] or {}
  facets[self][vertex]={x,y}
 end
 local function visibleLabel(text)
  for _,l in ipairs(labels) do if l:IsShown() and l:GetText()==text then return l end end
 end
 local function pieArea()
  local sum=0
  for tex,points in pairs(facets) do
   if tex:IsShown() then
    local a,b=points[1],points[3]
    local area=((b[1]+1)*(a[2]+1)-(a[1]-1)*(b[2]+1))/2
    assert(area>0,"clockwise pie triangle")
    sum=sum+area
   end
  end
  return sum
 end
 local skill=guild.members[alice.ns.playerGUID].skills
 skill[185]={rank=100,cap=150,branch=0,scanned=0,known={}}
 bob.ns.Fire("DataChanged")
 click("Pie chart")
 assert(findButton("Member list") and bob.ns.db.settings.memberChart)
 assert(visibleLabel("66.7%") and visibleLabel("33.3%"),"three entries between two reported members")
 assert(visibleLabel("4 members • 2 online • 2 unreported"),"online and coverage count distinct characters")
 assert(math.abs(pieArea()/math.pi/101^2-1)<0.002,"slices fill the circle")
 local box
 for _,f in ipairs(bob.created) do
  if f._template=="SearchBoxTemplate" and f:GetParent()==rosterButton:GetParent() then box=f end
 end
 local function memberSearch(text) box:SetText(text); box:GetScript("OnTextChanged")(box) end
 memberSearch("Tribal")
 assert(visibleLabel("100.0%") and not visibleLabel("33.3%"),"specialization search updates the pie")
 click("Member list")
 assert(findRow("Asha") and not findRow("Doran"),"switching back preserves the member search")
 click("Pie chart")
 memberSearch("Borin")
 assert(visibleLabel("No reported professions") and pieArea()==0,"unreported member excluded from pie")
 memberSearch("no matching character")
 assert(visibleLabel("No matching guild members") and not visibleLabel("100.0%"),"empty view clears legend")
 memberSearch("")
 click("Filter"); entry(entry(menu,"Profession"),"Cooking").setSelected()
 assert(visibleLabel("100.0%") and visibleLabel("1 member • 1 online • 0 unreported"),"profession filter applies to chart")
 click("Filter"); entry(menu,"Reset filters").callback()
 click("Recipes")
 assert(not findButton("Member list"),"chart control hidden on recipes")
 click("Guild members")
 assert(findButton("Member list"),"remembers chart on returning")
 click("Member list")
 skill[185]=nil
 bob.ns.Fire("DataChanged")
end
for _,q in ipairs({"Azeroth Commerce Friendly","Timbermaw Honored","Dragonscale","Elemental"}) do
 local hits=0
 for _,r in ipairs(bob.ns.catalog) do
  if bob.ns.Matches((bob.ns.requirements[r[9]] or "").." "..(bob.ns.recipeBranch[r[2]] or ""),q) then hits=hits+1 end
 end
 assert(hits>0,q)
end
assert(#owners(bob,19097)==1 and #owners(bob,23703)==0,"sync learned recipes only")
-- Exercise both quest routes, including reports on a character with no
-- professions. Missing APIs on another client must leave it unreported.
local function questLog(c,done,active)
 c.env.C_QuestLog={IsQuestFlaggedCompleted=function(id) return done[id]==true end,
  IsOnQuest=function(id) return active[id]==true end}
 world:FireEvent(c,"QUEST_LOG_UPDATE")
end
local done,active={[99435]=true},{[6501]=true}
questLog(alice,done,active)
bob.faction="Horde"
questLog(bob,{}, {})
world:RunFor(125)
click("Onyxia")
assert(findRow("Doran").group=="Unreported" and findRow("Borin").group=="Not started")
local report=findRow("Asha").report
assert(findRow("Asha").group=="In progress" and report.route==1)
local function selectAttunement(name)
 for _,frame in ipairs(bob.created) do
  if frame.row and frame.row.attunement and frame.row.text==name and frame:IsVisible() then
   frame:GetScript("OnClick")(frame)
   return
  end
 end
 error("Missing member row: "..name)
end
local function visibleText(text)
 for _,font in ipairs(labels) do
  if font:GetText()==text then
   local region=font
   while region and region:IsShown() do region=region:GetParent() end
   if not region then return font end
  end
 end
end
selectAttunement("Asha")
assert(visibleText("1 / 16 quests complete") and visibleText("The Dragon's Eye") and visibleText("Step 15  •  In quest log"))
local objective=assert(visibleText("Bring Bolvar's medallion fragment to Haleh in Winterspring. The rune at the back of Mazthoril takes you to her ledge."))
selectAttunement("Doran")
assert(objective:GetText()=="","an unreported member has no quest objective")
assert(visibleText("Waiting for a guild report.") and not visibleText("1 / 16 quests complete"))
selectAttunement("Borin")
assert(visibleText("0 / 15 quests complete") and visibleText("Blood and Thunder") and visibleText("Step 1  •  Up next"))
assert(objective:GetText():find("Goretooth in Kargath",1,true),"next step has its own objective")
questLog(bob,{[98325]=true},{[4903]=true})
world:RunFor(3)
assert(findRow("Borin").group=="In progress" and findRow("Borin").report.route==2)
assert(visibleText("1 / 15 quests complete") and visibleText("Warlord's Command") and visibleText("Step 2  •  In quest log"))
assert(objective:GetText():find("Important Blackrock Documents",1,true),"the objective updates with a new report")
done[6502]=true
world:FireEvent(alice,"QUEST_TURNED_IN",6502)
bob.bags={[16309]=1}
world:FireEvent(bob,"BAG_UPDATE_DELAYED")
world:RunFor(125)
assert(findRow("Asha").group=="Attuned" and findRow("Asha").report.amulet==1,"finished chain, amulet absent")
assert(findRow("Borin").group=="Attuned" and findRow("Borin").report.amulet==2,"amulet carried")
assert(visibleText("Attunement complete") and visibleText("Amulet carried") and not visibleText("Warlord's Command"))
assert(objective:GetText()=="","completed attunement clears the previous objective")
selectAttunement("Asha")
assert(visibleText("Attunement complete") and visibleText("Amulet not carried"))
local oldRelay=bob.ns.Data.CleanRecord(bob.ns.Data.CurrentGuild(false).members[alice.ns.playerGUID])
oldRelay.onyxia=nil
assert(bob.ns.Data.Accept(bob.ns.Roster.guildKey,alice.ns.playerGUID,oldRelay,true))
world:RunFor(1)
assert(findRow("Asha").group=="Attuned","an older-format copy preserves the last known attunement")
click("Guild members")
assert(not visibleText("Attunement complete"),"member list restores the regular detail card")
alice.noAllRecipeIDs=true
world:OpenProfession(alice,165,{23703},{23703})
world:RunFor(120)
assert(#owners(bob,19097)==1 and #owners(bob,23703)==1,"filtered scan preserves older knowledge")
alice.noAllRecipeIDs=false
world:OpenProfession(alice,165,{19097,23703},{23703})
world:RunFor(120)
assert(#owners(bob,19097)==0,"complete newer list replaces old one")
world:Logout(alice)
world:Login(cara)
world:RunFor(180)
assert(#owners(cara,23703)==1 and not owners(cara,23703)[1].online,"relay offline crafter")
local function aliceReport(c) return c.ns.Data.CurrentGuild(false).members[alice.ns.playerGUID].onyxia end
assert(cara.ns.OnyxiaStatus(aliceReport(cara))=="Attuned","offline attunement relay")
assert(owners(cara,23703).onlineCount==0,"offline owner counts as known but not online")
world:Logout(cara); world:Login(cara); world:RunFor(5)
assert(#owners(cara,23703)==1,"saved offline crafter")
assert(cara.ns.OnyxiaStatus(aliceReport(cara))=="Attuned","attunement survives reload")
world:RemoveMember(alice.key); world:RosterChanged(); world:RunFor(10)
assert(#owners(cara,23703)==0,"departed crafter excluded")
-- Doran has no addon client. Only a guild post and the matching loaded book
-- may contribute recipes, and the observing client keeps its own record.
local trade="|cffffd000|Htrade:"..doranGuid..":2108:165|h[Leatherworking]|h|r"
local source="Doran"
bob.env.C_TradeSkillUI.IsTradeSkillLinked=function()
 return bob.session and bob.session.linked,source
end
local function post(sender,text)
 world:FireEvent(bob,"CHAT_MSG_GUILD",text or trade,sender)
end
local function openBook()
 world:OpenProfession(bob,165,{19097,23703},{19097},true)
 world:RunFor(2)
end
post("Doran"); openBook()
assert(#owners(bob,19097)==0,"capture disabled by default")
click("Filter")
entry(menu,"Import guild profession links").setSelected()
post("Cara"); openBook()
assert(#owners(bob,19097)==0,"forwarded link ignored")
post("Doran","|Hspell:2108|h[Leatherworking]|h"); openBook()
assert(#owners(bob,19097)==0,"plain spell ignored")
post("Doran"); source="Cara"; openBook()
assert(#owners(bob,19097)==0,"different open book ignored")
source="Doran"; bob.noAllRecipeIDs=true; openBook()
assert(#owners(bob,19097)==0,"unloaded recipe list ignored")
world:Logout(cara)
bob.noAllRecipeIDs=false; openBook()
assert(#owners(bob,19097)==1 and owners(bob,19097)[1].guid==doranGuid and owners(bob,19097)[1].skill.linked)
assert(#owners(bob,23703)==0 and bob.ns.Data.GetOwnRecord(false).skills[165]==nil,"learned-only and no viewer attribution")
world:Login(cara); world:RunFor(90)
assert(#owners(cara,19097)==1 and owners(cara,19097)[1].guid==doranGuid,"late join receives guild book")
post("Doran")
world:OpenProfession(bob,165,{19097,23703},{23703},true)
world:RunFor(15)
assert(#owners(cara,19097)==0 and #owners(cara,23703)==1,"updated link replaces old snapshot on peer")
world:Logout(bob); bob.created={}; world:Login(bob); world:RunFor(4)
local function buildMenu(_,build) menu=H.NewMenuDescription(); build(nil,menu) end
bob.env.MenuUtil={CreateContextMenu=buildMenu}
assert(bob.ns.db.settings.importGuildLinks and #owners(bob,23703)==1,"setting and linked book survive reload")
local stamp=bob.ns.Now()
local firsthand={n="Doran",t=stamp,skills={[165]={rank=300,cap=300,branch=0,partial=false,scanned=stamp,known={19097}}}}
assert(bob.ns.Data.Accept(bob.ns.Roster.guildKey,doranGuid,firsthand,true))
world:RunFor(1)
assert(#owners(bob,23703)==0 and #owners(bob,19097)==1,"newer firsthand scan supersedes linked book")
world:RemoveMember(doranKey); world:RosterChanged(); world:RunFor(15)
assert(#owners(cara,23703)==0,"departed linked crafter excluded")
-- Move one client while its peer stays in the first guild. The harness delivers
-- guild broadcasts to both, so addon-level separation is exercised as well.
local firstKey=bob.ns.Roster.guildKey
local firstGuild=bob.ns.Data.CurrentGuild(false)
local firstRecord=firstGuild.members[bob.ns.playerGUID]
local wireType=230
local firstMessage=bob.ns.Sync.Begin(wireType):Result()
local received=0
bob.ns.Sync.handlers[wireType]=function() received=received+1 end
local delivered
assert(bob.ns.Comm.Send(firstMessage,"GUILD",nil,"control",function(sent) delivered=sent end))
local secondRealm=world.guildRealm
bob.env.C_Club=nil
bob.env.GetGuildInfo=function() return "Sleepless Knights","Member",1,secondRealm end
bob.ns.Comm.handler(firstMessage,"Cara","GUILD",bob.ns.PROTOCOL)
assert(received==0,"old guild message ignored before roster event")
world:FireEvent(bob,"PLAYER_GUILD_UPDATE")
world:RunFor(10)
assert(delivered==false,"message queued in previous guild dropped")
local secondKey=bob.ns.Roster.guildKey
assert(secondKey=="Sleepless Knights@"..bob.ns.NormalizeRealm(secondRealm),"existing guild key preserved")
assert(cara.ns.Roster.guildKey==firstKey and firstKey~=secondKey)
local secondGuild=bob.ns.Data.CurrentGuild(true)
assert(secondGuild~=firstGuild and secondGuild.members[bob.ns.playerGUID]~=firstRecord)
bob.ns.Comm.handler(firstMessage,"Cara","GUILD",bob.ns.PROTOCOL)
assert(received==0,"foreign guild hash rejected even for a known sender")
bob.ns.Comm.handler(bob.ns.Sync.Begin(wireType):Result(),"Cara","GUILD",bob.ns.PROTOCOL)
assert(received==1,"same-guild message accepted")
secondRealm="Another Realm"
world:FireEvent(bob,"PLAYER_GUILD_UPDATE")
world:RunFor(2)
assert(bob.ns.Roster.guildKey=="Sleepless Knights@AnotherRealm" and bob.ns.Data.CurrentGuild(true)~=secondGuild)
bob.env.GetGuildInfo=cara.env.GetGuildInfo
bob.env.C_Club=cara.env.C_Club
world:FireEvent(bob,"PLAYER_GUILD_UPDATE")
world:RunFor(2)
assert(bob.ns.Data.CurrentGuild(false)==firstGuild and firstGuild.members[bob.ns.playerGUID]==firstRecord,"return restores original records")
-- Forever can supply a guild name while both realm-name APIs are empty.
local guildFrame=H.FakeCommunities(bob)
bob.env.CommunitiesFrame=guildFrame
local selectedClub=123
guildFrame.GetSelectedClubId=function() return selectedClub end
guildFrame.SelectClub=function(_,id) selectedClub=id end
bob.env.GetGuildInfo=function() return "The Night Watch","Member",1,"" end
bob.env.GetNormalizedRealmName=function() return "" end
bob.env.GetRealmName=function() return "" end
bob.env.C_Club={GetGuildClubId=function() return 123 end}
local legacy=bob.ns.Data.GetGuild("The Night Watch@",true)
legacy.members[bob.ns.playerGUID]=H.DeepCopy(firstRecord)
local outsider="Player-91-000000FF"
legacy.members[outsider]=H.DeepCopy(firstRecord)
world:FireEvent(bob,"PLAYER_GUILD_UPDATE")
world:RunFor(2)
assert(bob.ns.Roster.guildKey=="club:123")
assert(bob.ns.Data.CurrentGuild(false).members[bob.ns.playerGUID],"restored existing member")
assert(legacy.members[outsider] and not bob.ns.Data.CurrentGuild(false).members[outsider],"unrelated record kept separate")
world:FireEvent(bob,"ADDON_LOADED","Blizzard_Communities")
guildFrame.GuildInfoTab:Hide()
guildFrame:UpdateCommunitiesTabs()
assert(not bob.env.SleeplessKnightsGuildTab:IsShown(),"hidden Guild Info tab hides the crafting tab")
guildFrame.GuildInfoTab:Show()
local savedKey=bob.ns.Roster.guildKey
bob.ns.Roster.guildKey=nil
guildFrame:UpdateCommunitiesTabs()
assert(bob.env.SleeplessKnightsGuildTab:IsShown(),"guild tab visible before roster key resolves")
bob.env.SleeplessKnightsGuildTab:GetScript("OnClick")(bob.env.SleeplessKnightsGuildTab)
assert(bob.env.SleeplessKnightsGuildPage:IsShown(),"guild tab opens without a roster key")
selectedClub=nil
local getGuildClubId=bob.env.C_Club.GetGuildClubId
bob.env.C_Club.GetGuildClubId=function() return nil end
guildFrame:UpdateCommunitiesTabs()
assert(not bob.env.SleeplessKnightsGuildTab:IsShown(),"two unresolved club IDs cannot match")
bob.env.C_Club.GetGuildClubId=getGuildClubId
selectedClub=456
bob.ns.Roster.guildKey="stale"
guildFrame:UpdateCommunitiesTabs()
assert(not bob.env.SleeplessKnightsGuildTab:IsShown(),"community does not show guild tab")
bob.env.SlashCmdList.SLEEPLESSKNIGHTS("")
assert(selectedClub==123 and bob.env.SleeplessKnightsGuildPage:IsShown(),"/skcraft selects the guild even with a stale key")
bob.ns.Roster.guildKey=savedKey
bob.env.GetRealmName=function() return "Display Realm" end
assert(bob.ns.Roster.CurrentGuildKey()=="club:123","club identity stays stable when realm resolves")
local readableName=bob.env.GetGuildInfo
local clubStore=bob.ns.Data.CurrentGuild(false)
cara.env.C_Club={GetGuildClubId=function() return "123" end}
world:FireEvent(cara,"PLAYER_GUILD_UPDATE")
world:RunFor(2)
for _,name in ipairs({"",hiddenValue}) do
 bob.env.GetGuildInfo=function() return name end
 world:FireEvent(bob,"PLAYER_GUILD_UPDATE")
 world:RunFor(2)
 assert(bob.ns.Roster.guildKey=="club:123" and bob.ns.Data.CurrentGuild(false)==clubStore)
 assert(bob.ns.Roster.ready and bob.ns.Roster.members[cara.ns.playerGUID],"roster populated")
end
cara.professions={{sl=165,r=300,m=300,spell=2108}}
world:OpenProfession(cara,165,{19097},{19097})
world:RunFor(120)
local found=false
for _,owner in ipairs(owners(bob,19097)) do
 if owner.guid==cara.ns.playerGUID then found=true end
end
assert(found,"crafter discovered over guild sync despite hidden guild name")
bob.env.GetGuildInfo=readableName
assert(bob.ns.Roster.CurrentGuildKey()=="club:123","readable name returns to the same store")
bob.env.C_Club=nil
assert(bob.ns.Roster.CurrentGuildKey()=="The Night Watch@DisplayRealm","named fallback when club unavailable")
bob.env.GetGuildInfo=function() return hiddenValue end
assert(bob.ns.Roster.CurrentGuildKey()==nil,"unresolved guild identity")
do
 local getCount=bob.env.GetNumGuildMembers
 bob.env.GetNumGuildMembers=function() return 0 end
 bob.env.Enum=bob.env.Enum or {}
 bob.env.Enum.ClubType={Guild=2}
 bob.env.Enum.ClubMemberPresence={Online=1}
 local ids={}
 bob.env.C_Club={
  GetSubscribedClubs=function() return {
   {clubId=889,name="Sleepless Knights",clubType=1},
   {clubId=890,name="Sleepless Knights",clubType=2}} end,
  GetClubMembers=function(id) assert(id==890); return ids end,
  GetMemberInfo=function() return {guid=cara.ns.playerGUID,name="Cara",presence=1} end
 }
 world:FireEvent(bob,"INITIAL_CLUBS_LOADED")
 world:RunFor(1)
 bob.env.SlashCmdList.SLEEPLESSKNIGHTS("living ess")
 click("Filter"); entry(entry(menu,"Profession"),"Enchanting").setSelected()
 click("Guild members")
 assert(selectedClub==890 and bob.ns.Roster.guildKey=="club:890","fallback selects the actual Sleepless Knights guild club")
 local message=false
 for _,label in ipairs(labels) do
  if label:GetText()=="Waiting for the Sleepless Knights roster." then message=true end
 end
 assert(message,"loading state identifies the fallback guild")
 ids={1}
 world:FireEvent(bob,"CLUB_MEMBERS_UPDATED",890)
 world:RunFor(1)
 assert(findRow("Cara") and findRow("Cara").member.online,"club member visible before standard roster arrives")
 assert(not bob.ns.Roster.ready,"partial club list cannot prune guild records")
 bob.env.GetNumGuildMembers=getCount
 click("Guild members")
 world:RunFor(1)
 assert(bob.ns.Roster.ready and findRow("Borin"),"opening members reads the available roster")
end
bob.env.C_Club=cara.env.C_Club
bob.inGuild=false
world:FireEvent(bob,"PLAYER_GUILD_UPDATE")
world:RunFor(2)
assert(not bob.ns.Roster.guildKey and not bob.ns.Data.CurrentGuild(false),"guildless character has no directory")
print("Two guilds, same-name guilds across realms, queued sends, incoming messages and guild departure passed.")
clean()
print("Guild sync, directory UI, profession popularity chart, guild chat import, attribution, late join, replacement, reload and departure passed.")

