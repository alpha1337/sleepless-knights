-- Lua 5.1. Pass the pinned LibGuildSync checkout path (see SOURCES.md).
LIB_PATH=assert(arg[1])
ADDON_PATH="SleeplessKnights"
ADDON_NAME="SleeplessKnights"
local H=dofile(LIB_PATH.."/Tests/harness.lua")
local world=H.NewWorld({seed=7})
world.guildName="The Night Watch"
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
local details=table.concat(bob.ns.OnyxiaDetails(report),"\n")
assert(details:find("The Great Masquerade • Complete",1,true) and details:find("The Dragon's Eye • In quest log",1,true))
questLog(bob,{[98325]=true},{[4903]=true})
world:RunFor(3)
assert(findRow("Borin").group=="In progress" and findRow("Borin").report.route==2)
done[6502]=true
world:FireEvent(alice,"QUEST_TURNED_IN",6502)
bob.bags={[16309]=1}
world:FireEvent(bob,"BAG_UPDATE_DELAYED")
world:RunFor(125)
assert(findRow("Asha").group=="Attuned" and findRow("Asha").report.amulet==1,"finished chain, amulet absent")
assert(findRow("Borin").group=="Attuned" and findRow("Borin").report.amulet==2,"amulet carried")
local oldRelay=bob.ns.Data.CleanRecord(bob.ns.Data.CurrentGuild(false).members[alice.ns.playerGUID])
oldRelay.onyxia=nil
assert(bob.ns.Data.Accept(bob.ns.Roster.guildKey,alice.ns.playerGUID,oldRelay,true))
world:RunFor(1)
assert(findRow("Asha").group=="Attuned","an older-format copy preserves the last known attunement")
click("Guild members")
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
world:Logout(bob); world:Login(bob); world:RunFor(4)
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
world:FireEvent(bob,"PLAYER_GUILD_UPDATE")
world:RunFor(2)
assert(bob.ns.Data.CurrentGuild(false)==firstGuild and firstGuild.members[bob.ns.playerGUID]==firstRecord,"return restores original records")
bob.inGuild=false
world:FireEvent(bob,"PLAYER_GUILD_UPDATE")
world:RunFor(2)
assert(not bob.ns.Roster.guildKey and not bob.ns.Data.CurrentGuild(false),"guildless character has no directory")
print("Two guilds, same-name guilds across realms, queued sends, incoming messages and guild departure passed.")
clean()
print("Guild sync, directory UI, guild chat import, attribution, late join, replacement, reload and departure passed.")

