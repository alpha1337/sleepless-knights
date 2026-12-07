local _, ns = ...
local routes = {
 {
  {4182,"Dragonkin Menace"},{4183,"The True Masters (1)"},{4184,"The True Masters (2)"},
  {4185,"The True Masters (3)"},{4186,"The True Masters (4)"},{4223,"The True Masters (5)"},
  {4224,"The True Masters (6)"},{4241,"Marshal Windsor"},{4242,"Abandoned Hope"},
  {4264,"A Crumpled Up Note"},{4282,"A Shred of Hope"},{4322,"Jail Break!"},
  {6402,"Stormwind Rendezvous"},{6403,"The Great Masquerade",99435},
  {6501,"The Dragon's Eye"},{6502,"Drakefire Amulet"},
 },
 {
  {98325,"Blood and Thunder"},{4903,"Warlord's Command"},{4941,"Eitrigg's Wisdom"},
  {4974,"For The Horde!"},{6566,"What the Wind Carries"},{6567,"The Champion of the Horde"},
  {6568,"The Testament of Rexxar"},{6569,"Oculus Illusions"},{6570,"Emberstrife"},
  {6582,"The Test of Skulls, Scryer"},{6583,"The Test of Skulls, Somnus"},
  {6584,"The Test of Skulls, Chronalis"},{6585,"The Test of Skulls, Axtroz"},
  {6601,"Ascension..."},{6602,"Blood of the Black Dragon Champion"},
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
 local amulet=label(panel,"GameFontHighlightSmall",20,-286)
 local checked=label(panel,"GameFontDisableSmall",20,-310)

 function panel:Update(row)
  local a=row.report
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
 end
 panel:Hide()
 return panel
end

local function flag(fn,quest)
 local result=ns.Plain(ns.Try(fn,quest[1]))
 if not quest[3] or result==true then return result end
 local alt=ns.Plain(ns.Try(fn,quest[3]))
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
