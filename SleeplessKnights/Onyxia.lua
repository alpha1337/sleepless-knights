local _, ns = ...
local routes = {
 {
  {4182,"Dragonkin Menace",objective="At Morgan's Vigil, Helendis needs 15 Black Broodlings, 10 Black Dragonspawn, 4 Black Wyrmkin and 1 Black Drake slain in the Burning Steppes. Report back to him."},
  {4183,"The True Masters (1)",objective="Bring Helendis's letter to Magistrate Solomon in Lakeshire, Redridge Mountains."},
  {4184,"The True Masters (2)",objective="Take Solomon's plea to Highlord Bolvar Fordragon in Stormwind Keep."},
  {4185,"The True Masters (3)",objective="Ask Lady Katrana Prestor for advice in Stormwind Keep, then speak to Bolvar again."},
  {4186,"The True Masters (4)",objective="Bring Bolvar's decree to Magistrate Solomon in Lakeshire."},
  {4223,"The True Masters (5)",objective="Report to Marshal Maxwell at Morgan's Vigil in the Burning Steppes."},
  {4224,"The True Masters (6)",objective="Find Ragged John near Flame Crest in the Burning Steppes. Hear his account of Windsor's capture, then report to Marshal Maxwell."},
  {4241,"Marshal Windsor",objective="Find Marshal Windsor in a cell in the Detention Block of Blackrock Depths and speak to him."},
  {4242,"Abandoned Hope",objective="Return to Marshal Maxwell at Morgan's Vigil with news of Windsor."},
  {4264,"A Crumpled Up Note",objective="Loot A Crumpled Up Note from enemies in Blackrock Depths. Use it to start the quest, then deliver it to Windsor in his cell."},
  {4282,"A Shred of Hope",objective="Recover both pieces of Windsor's lost information from General Angerforge and Golem Lord Argelmach in Blackrock Depths. Bring them to Windsor."},
  {4322,"Jail Break!",objective="Escort Windsor through the prison and out of Blackrock Depths. Report to Marshal Maxwell at Morgan's Vigil."},
  {6402,"Stormwind Rendezvous",objective="Speak to Squire Rowe at the gates of Stormwind to summon Windsor, then meet him outside the city."},
  {6403,"The Great Masquerade",objective="Accompany Windsor to Stormwind Keep for the confrontation with Lady Prestor. Speak to Bolvar after the fight.",alternate=99435},
  {6501,"The Dragon's Eye",objective="Bring Bolvar's medallion fragment to Haleh in Winterspring. The rune at the back of Mazthoril takes you to her ledge."},
  {6502,"Drakefire Amulet",objective="Loot the Blood of the Black Dragon Champion from General Drakkisath in Upper Blackrock Spire. Take it to Haleh in Winterspring."},
 },
 {
  {98325,"Blood and Thunder",objective="Speak to Warlord Goretooth in Kargath, Badlands. Follow his conversation to receive his command."},
  {4903,"Warlord's Command",objective="In Lower Blackrock Spire, kill Omokk, Voone and Wyrmthalak and collect the Important Blackrock Documents. Report to Goretooth in Kargath."},
  {4941,"Eitrigg's Wisdom",objective="Hear Eitrigg's advice in Grommash Hold, Orgrimmar, then speak to Thrall."},
  {4974,"For The Horde!",objective="Bring Thrall the head of Warchief Rend Blackhand from Upper Blackrock Spire."},
  {6566,"What the Wind Carries",objective="Stay with Thrall in Orgrimmar and hear his account."},
  {6567,"The Champion of the Horde",objective="Find Rexxar on the road through Desolace between Stonetalon Mountains and Feralas. Speak to him."},
  {6568,"The Testament of Rexxar",objective="Bring Rexxar's Testament to Myranda the Hag at Sorrow Hill in the Western Plaguelands."},
  {6569,"Oculus Illusions",objective="Gather 20 Black Dragonspawn Eyes in Upper Blackrock Spire and bring them to Myranda the Hag."},
  {6570,"Emberstrife",objective="Enter Emberstrife's Den in Dustwallow Marsh. Use the Amulet of Draconic Subversion to disguise yourself, then speak to Emberstrife."},
  {6582,"The Test of Skulls, Scryer",objective="Slay Scryer inside Mazthoril in Winterspring and deliver his skull to Emberstrife in Dustwallow Marsh."},
  {6583,"The Test of Skulls, Somnus",objective="Hunt Somnus in the southeastern Swamp of Sorrows. Take his skull to Emberstrife in Dustwallow Marsh."},
  {6584,"The Test of Skulls, Chronalis",objective="Kill Chronalis near the entrance to the Caverns of Time in Tanaris. Return his skull to Emberstrife in Dustwallow Marsh."},
  {6585,"The Test of Skulls, Axtroz",objective="Find Axtroz on the road to Grim Batol in the Wetlands. Kill him and take his skull to Emberstrife in Dustwallow Marsh."},
  {6601,"Ascension...",objective="Show Rexxar the Dull Drakefire Amulet. Look for him on the road through Desolace."},
  {6602,"Blood of the Black Dragon Champion",objective="Defeat General Drakkisath in Upper Blackrock Spire and take his blood to Rexxar on the road through Desolace."},
 },
}
local function has(mask, index)
 return math.floor(mask / 2^(index-1)) % 2 == 1
end

function ns.ValidOnyxia(a, stamp)
 if type(a)~="table" or not routes[a.route] then return false end
 local max=2^#routes[a.route]-1
 local count=ns.guildSync.IsCount
 return ns.guildSync.IsTime(a.checked) and a.checked<=stamp and count(a.done,max)
    and count(a.active,max) and count(a.amulet,2)
end

function ns.OnyxiaStatus(a)
 if not a then return "Unreported" end
 if a.amulet==2 or has(a.done,#routes[a.route]) then return "Attuned" end
 if a.done>0 or a.active>0 then return "In progress" end
 return "Not started"
end

local amuletStates={[0]="Amulet status unknown","Amulet not carried","Amulet carried"}

function ns.CreateOnyxiaPanel(parent,label)
 local panel=CreateFrame("Frame",nil,parent)
 panel:SetAllPoints()
 local name=label(panel,"GameFontNormalLarge",20,-22)
 name:SetWidth(344)
 local status=label(panel,"GameFontHighlight",20,-55)
 local progress=CreateFrame("StatusBar",nil,panel)
 progress:SetPoint("TOPLEFT",20,-90)
 progress:SetSize(344,22)
 progress:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
 local track=progress:CreateTexture(nil,"BACKGROUND")
 track:SetAllPoints()
 track:SetColorTexture(0.07,0.06,0.05,0.9)
 local count=progress:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
 count:SetPoint("CENTER")
 local step=label(panel,"GameFontNormalSmall",20,-137)
 local questName=label(panel,"GameFontHighlightLarge",20,-159)
 questName:SetWidth(344)
 local objective=panel:CreateFontString(nil,"OVERLAY","GameFontHighlight")
 objective:SetPoint("TOPLEFT",questName,"BOTTOMLEFT",0,-8)
 objective:SetWidth(344)
 objective:SetJustifyH("LEFT")
 objective:SetWordWrap(true)
 local amulet=label(panel,"GameFontHighlightSmall",20,-286)
 local checked=label(panel,"GameFontDisableSmall",20,-310)

 function panel:Update(row)
  local a=row.report
  objective:SetText("")
  name:SetText(row.text)
  progress:SetShown(a~=nil)
  if not a then
   status:SetText("Unreported")
   step:SetText("")
   questName:SetText("Waiting for a guild report.")
   amulet:SetText("")
   checked:SetText("")
   return
  end
  local state=ns.OnyxiaStatus(a)
  local route=routes[a.route]
  status:SetText((a.route==1 and "Alliance" or "Horde").."  •  "..state)
  progress:SetMinMaxValues(0,#route)
  amulet:SetText(amuletStates[a.amulet])
  checked:SetText("Last reported "..date("%Y-%m-%d %H:%M",a.checked))
  if state=="Attuned" then
   progress:SetStatusBarColor(0.20,0.51,0.33)
   progress:SetValue(#route)
   count:SetText("Attunement complete")
   step:SetText("")
   questName:SetText("")
   return
  end
  local done,active,nextStep=0,nil,nil
  for i=1,#route do
   if has(a.done,i) then
    done=done+1
   else
    nextStep=nextStep or i
    if not active and has(a.active,i) then active=i end
   end
  end
  local index=active or nextStep
  progress:SetStatusBarColor(0.58,0.40,0.14)
  progress:SetValue(done)
  count:SetText(("%d / %d quests complete"):format(done,#route))
  step:SetText(("Step %d  •  %s"):format(index,active and "In quest log" or "Up next"))
  questName:SetText(route[index][2])
  objective:SetText(route[index].objective)
 end
 panel:Hide()
 return panel
end

local function flag(fn,quest)
 local result=ns.Plain(ns.Try(fn,quest[1]))
 if not quest.alternate or result==true then return result end
 local alt=ns.Plain(ns.Try(fn,quest.alternate))
 if alt==true then return true end
 if result==false and alt==false then return false end
end

local function scan()
 if not ns.ready or not ns.Roster.ready or not C_QuestLog then return end
 local record=ns.Data.GetOwnRecord(false)
 if not record or not record.skills then return end
 local faction=ns.Plain(ns.Try(UnitFactionGroup,"player"))
 local route=faction=="Alliance" and 1 or faction=="Horde" and 2
 if not route then return end
 local old=record.onyxia
 local done,active=0,0
 for index,quest in ipairs(routes[route]) do
  local finished=flag(C_QuestLog.IsQuestFlaggedCompleted,quest)
  local inLog=flag(C_QuestLog.IsOnQuest,quest)
  if type(finished)~="boolean" or type(inLog)~="boolean" then return end
  if finished or (old and old.route==route and has(old.done,index)) then
   done=done+2^(index-1)
  elseif inLog then active=active+2^(index-1) end
 end
 local count=ns.Number(ns.Try(C_Item and C_Item.GetItemCount or GetItemCount,16309,false))
 local amulet=count and (count>0 and 2 or 1) or 0
 local now=ns.Now()
 if old and old.route==route and old.done==done and old.active==active and old.amulet==amulet
    and now-old.checked<86400 then return end
 record.onyxia={route=route,done=done,active=active,amulet=amulet,checked=now}
 ns.Data.TouchOwn(record)
end
local function schedule() ns.Debounce("onyxia",0.6,scan,3) end
local frame=CreateFrame("Frame")
ns.RegisterEvents(frame,"PLAYER_ENTERING_WORLD","QUEST_LOG_UPDATE","QUEST_TURNED_IN","BAG_UPDATE_DELAYED","PLAYER_EQUIPMENT_CHANGED")
frame:SetScript("OnEvent",schedule)
ns.On("RosterUpdated",schedule)
