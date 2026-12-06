local _, ns = ...
local tab, page, previousTab, hiddenChatBar
local tabKeys={"ChatTab","RosterTab","GuildBenefitsTab","GuildInfoTab","GuildPreferredPlaySettingsTab"}

local function close(restore)
 if not page or not page:IsShown() then return end
 page:Hide()
 if hiddenChatBar then hiddenChatBar:Show(); hiddenChatBar=nil end
 tab:SetChecked(false)
 if restore and previousTab and previousTab:IsShown() then previousTab:SetChecked(true) end
 previousTab=nil
end

local function isGuildView()
 -- Show the tab when the selected club is the game's guild club.
 -- ns.Roster.guildKey can be nil or stale here, which hid the tab and blocked /skcraft.
 if not (CommunitiesFrame and CommunitiesFrame.GuildInfoTab and CommunitiesFrame.GuildInfoTab:IsShown()) then return false end
 local guildClub=ns.Roster.GuildClubID()
 local selected=ns.Plain(CommunitiesFrame:GetSelectedClubId())
 return guildClub~=nil and selected~=nil and tostring(selected)==tostring(guildClub)
end

local function open(query)
 if not isGuildView() then return false end
 if not page:IsShown() then
  for _,other in ipairs(GuildWindowAddonPanels or {}) do
   if other.tab~=tab and type(other.Close)=="function" then
    local ok,before=pcall(other.Close)
    if ok and before then previousTab=before end
   end
  end
  for _,key in ipairs(tabKeys) do
   local b=CommunitiesFrame[key]
   if b and b:GetChecked() then previousTab=b; b:SetChecked(false) end
  end
  local chatBar=CommunitiesFrame.Chat and CommunitiesFrame.Chat.ScrollBar
  if chatBar and chatBar:IsShown() then hiddenChatBar=chatBar; chatBar:Hide() end
 end
 page:Show()
 tab:SetChecked(true)
 ns.OpenBook(page,query)
 return true
end

local function layout()
 local last
 for _,key in ipairs(tabKeys) do
  local b=CommunitiesFrame[key]
  if b and b:IsShown() then last=b end
 end
 local show=last and isGuildView()
 tab:SetShown(show and true or false)
 if not show then close(false); return end
 for _,other in ipairs(GuildWindowAddonPanels or {}) do
  if other.tab~=tab and (other.order or 0)<90 and other.tab:IsShown() then last=other.tab end
 end
 tab:ClearAllPoints()
 tab:SetPoint("TOPLEFT",last,"BOTTOMLEFT",0,-20)
end
local function attach()
 local host=CommunitiesFrame
 if tab or not (host and host.CommunitiesList and host.UpdateCommunitiesTabs) then return end
 page=CreateFrame("Frame","SleeplessKnightsGuildPage",host)
 page:SetPoint("TOPLEFT",host.CommunitiesList,"TOPRIGHT",7,0)
 page:SetPoint("BOTTOMRIGHT",host,"BOTTOMRIGHT",-5,5)
 page:SetFrameLevel(1250); page:EnableMouse(true)
 local backing=page:CreateTexture(nil,"BACKGROUND")
 backing:SetAllPoints(); backing:SetColorTexture(0.055,0.04,0.029,1)
 page:Hide()
 tab=CreateFrame("CheckButton","SleeplessKnightsGuildTab",host,"RightSideTabTemplate")
 tab:SetFrameLevel(510); tab.Icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
 tab.tooltip="Guild professions and Onyxia attunement"
 tab:HookScript("OnClick",function() if page:IsShown() then close(true) else open() end end)
 GuildWindowAddonPanels=GuildWindowAddonPanels or {}
 table.insert(GuildWindowAddonPanels,{id="SleeplessKnights",order=90,tab=tab,Close=function()
  local old=previousTab; close(true); return old
 end})
 hooksecurefunc(host,"UpdateCommunitiesTabs",layout)
 hooksecurefunc(host,"SetDisplayMode",function() close(false) end)
 if host.OnHide then hooksecurefunc(host,"OnHide",function() close(true) end) end
 layout()
end
local events=CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(_,_,name)
 if name=="Blizzard_Communities" or name=="SleeplessKnights" then attach() end
end)
ns.On("GuildChanged",function() if tab then layout() end end)
ns.On("RosterUpdated",function() if tab then layout() else attach() end end)
SLASH_SLEEPLESSKNIGHTS1="/skcraft"
SlashCmdList.SLEEPLESSKNIGHTS=function(query)
 if not CommunitiesFrame and C_AddOns.LoadAddOn then C_AddOns.LoadAddOn("Blizzard_Communities") end
 attach()
 if not tab then ns.Print("Open Guild & Communities to view the guild crafting book."); return end
 if not CommunitiesFrame:IsShown() then
  if ToggleGuildFrame then ToggleGuildFrame() else ShowUIPanel(CommunitiesFrame) end
 end
 if not isGuildView() and CommunitiesFrame.SelectClub and IsInGuild() then
  local club=ns.Roster.GuildClubID()
  if club then CommunitiesFrame:SelectClub(club) end
 end
 if not open(query) then ns.Print("Select your guild in Guild & Communities.") end
end

