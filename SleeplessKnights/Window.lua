local _, ns = ...
local view, host, search, scroll, card, cardArt, detailScroll, icon, title, body, link, bar, barText
local buttons, flat, collapsed = {}, {}, {}
local mode, profession, branch, reputation, available = "Recipes", nil, nil, nil, false
local professionFilters={}
local function switchMode(nextMode)
 if mode==nextMode then return end
 professionFilters[mode]={profession,branch}
 mode=nextMode
 local filters=professionFilters[mode] or {}
 profession,branch=filters[1],filters[2]
end
local selected, offset, selectedKey = nil, 0, nil
local count, rowHeight = 14, 23
local refresh, render, selectRow
local crafterPanel, showCrafters, drawCrafters
local onyxiaPanel
local list, chart, layoutButton
local quality, filterButton, portrait
local qualities={[0]="Poor","Common","Uncommon","Rare","Epic","Legendary","Artifact","Heirloom","WoW Token"}
local function rarity(recipe)
 return qualities[recipe[13]] or "No item rarity"
end
local attributes={agility="agility",agi="agility",strength="strength",str="strength",stamina="stamina",sta="stamina",
 intellect="intellect",int="intellect",spirit="spirit",spi="spirit"}
local function recipeQuery(query)
 local stats,words={},{}
 local ingredients={}
 for phrase in query:lower():gmatch("[^,]+") do
  local term=phrase:match("^%s*(.-)%s*$")
  if term~="" then ingredients[#ingredients+1]=term end
 end
 if query:find(",",1,true) then return stats,"",ingredients,true end
 for word in query:lower():gmatch("%S+") do
  local stat=attributes[word]
  if stat then stats[#stats+1]=stat else words[#words+1]=word end
 end
 return stats,table.concat(words," "),ingredients,false
end
local function description(r)
 local live=ns.Plain(ns.Try(C_TradeSkillUI and C_TradeSkillUI.GetRecipeDescription,r[9],{}))
 if type(live)=="string" and live~="" then return live end
 return ns.recipeDescriptions[r[9]] or ns.Plain(ns.Try(C_Spell.GetSpellDescription,r[9]))
end
local function grantsStat(r,stat)
 if (ns.recipeStats[r[9]] or ""):find(stat,1,true) then return true end
 if r[4]=="Member scan" and r[8]>0 then
  local stats=ns.Try(C_Item and C_Item.GetItemStats,"item:"..r[8])
  return ns.CanRead(stats) and (ns.Number(stats["ITEM_MOD_"..stat:upper().."_SHORT"]) or 0)>0
 end
end
local function hideTooltip(owner)
 if GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
end
local function iconTooltip(owner)
 local r=selected and selected.recipe
 if not r then return end
 GameTooltip:SetOwner(owner,"ANCHOR_RIGHT")
 if r[8]>0 then GameTooltip:SetHyperlink("item:"..r[8])
 else GameTooltip:SetSpellByID(r[9]) end
 GameTooltip:Show()
end
local function linkToChat(mouseButton,itemID,spellID)
 if mouseButton~="LeftButton" or not IsModifiedClick("CHATLINK") then return end
 local chatLink
 if itemID and itemID>0 then
  local _,itemLink=C_Item.GetItemInfo(itemID)
  chatLink=itemLink
 elseif spellID then
  chatLink=C_Spell.GetSpellLink(spellID)
 end
 if not chatLink then
  ns.Print("Link data is loading. Try clicking again in a moment.")
  return
 end
 if not ChatFrameUtil.InsertLink(chatLink) then ChatFrameUtil.OpenChat(chatLink) end
end
local function label(parent,font,x,y)
 local s=parent:CreateFontString(nil,"OVERLAY",font)
 s:SetPoint("TOPLEFT",x,y); s:SetJustifyH("LEFT"); return s
end
local function art(parent,atlas,layer)
 local t=parent:CreateTexture(nil,layer or "BACKGROUND")
 t:SetAllPoints(); t:SetAtlas(atlas); return t
end
local function button(parent,text,x,y,w,fn)
 local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
 b:SetPoint("TOPLEFT",x,y); b:SetSize(w,22); b:SetText(text); b:SetScript("OnClick",fn)
 return b
end
local function professionBranch(r)
 if r[1]==165 then return ns.recipeBranch[r[2]] or (ns.generalLeatherworking[r[9]] and "General" or "Branch unverified") end
end
local function rank(p)
 return p.rank and (p.rank.."/"..p.cap) or "Skill unknown"
end
local function seen(p)
 if p.linked then return "Guild chat link • "..date("%Y-%m-%d",p.scanned) end
 if p.scanned==0 then return #p.known>0 and "Learned recipe reported" or "Recipes unreported" end
 return (p.partial and "Partial list" or "Book scan").." • "..date("%Y-%m-%d",p.scanned)
end
local ingredientHeadings={"Uses the ingredient directly","Uses a crafted ingredient","Other search matches"}
local function groupRows(items,ingredientSearch)
 local groups,keys={},{}
 for _,row in ipairs(items) do
  local g=row.group
  if ingredientSearch then
   g=row.via==0 and ingredientHeadings[1] or (row.via and ingredientHeadings[2] or ingredientHeadings[3])
  end
  if not groups[g] then groups[g]={}; keys[#keys+1]=g end
  table.insert(groups[g],row)
 end
 if ingredientSearch then keys=ingredientHeadings else table.sort(keys) end
 flat={}
 for _,g in ipairs(keys) do
  if groups[g] then
   table.insert(flat,{header=true,group=g,text=g,fixed=ingredientSearch})
   if ingredientSearch or not collapsed[mode..g] then
    for _,row in ipairs(groups[g]) do table.insert(flat,row) end
   end
  end
 end
end
selectRow=function(row)
 local changed=selectedKey~=(row and row.key)
 if changed or not (row and row.recipe) then crafterPanel:Hide() end
 selected=row; selectedKey=row and row.key
 if row and row.attunement then
  if not onyxiaPanel then onyxiaPanel=ns.CreateOnyxiaPanel(card,label) end
  detailScroll:Hide()
  showCrafters:Hide()
  link:Hide()
  cardArt:SetAtlas("Professions-Recipe-Background")
  onyxiaPanel:Update(row)
  onyxiaPanel:Show()
  return
 end
 if onyxiaPanel then onyxiaPanel:Hide() end
 local lines,url,texture={},nil,134400
 local name=row and row.text or "No matching results"
 local r=row and row.recipe
 local profID=r and r[1] or (row and row.member and row.member.prof)
 local kit=ns.professions[profID]
 local atlas=kit and ("Profession-background-card-"..kit:gsub(" ",""))
 cardArt:SetAtlas(atlas and C_Texture and ns.Try(C_Texture.GetAtlasInfo,atlas) and atlas or "Professions-Recipe-Background")
 if r then
  texture=(r[8]>0 and ns.Try(C_Item.GetItemIconByID,r[8])) or ns.Try(C_Spell.GetSpellTexture,r[9]) or texture
  lines={ns.professions[r[1]]..(professionBranch(r) and " • "..professionBranch(r) or ""),row.status}
  if row.via then
   lines[#lines+1]=row.via==0 and "Uses the searched ingredient(s) directly" or ("Ingredient match via "..ns.IngredientLabel(row.via))
  end
  local effect=description(r)
  if type(effect)=="string" and effect~="" then lines[#lines+1]=effect end
  if #row.owners>0 and #row.owners<=2 then
   ns.SortCrafters(row.owners)
   for _,owner in ipairs(row.owners) do
    lines[#lines+1]=owner.name..(owner.online and "  |cff80dc80Online|r" or "  Offline")
   end
  end
  if qualities[r[13]] then lines[#lines+1]="Item rarity: "..qualities[r[13]] end
  if r[3]>0 then lines[#lines+1]="Learn at skill "..r[3] end
  if r[5]~="" then lines[#lines+1]="Requires: "..r[5] end
  if r[12] and #r[12]>0 then
   lines[#lines+1]="\n|cffffd100Reagents|r"
   for _,mat in ipairs(r[12] or {}) do
    local tex=C_Item and ns.Try(C_Item.GetItemIconByID,mat[1]) or 134400
    lines[#lines+1]=("|Hitem:%d|h|T%s:22:22|t  %s × %s|h"):format(mat[1],tex or 134400,mat[2],ns.MaterialName(mat))
   end
  end
  lines[#lines+1]="\n|cffffd100Source|r"
  lines[#lines+1]=ns.requirements[r[9]] or (r[4]=="item" and "Teaching item" or r[4])
  lines[#lines+1]="\n"..row.coverage
  url="https://www.wowhead.com/forever/"..(r[7]>0 and ("item="..r[7]) or ("spell="..r[9]))
 elseif row then
  local p=row.member
  lines={row.group,rank(p.skill).." • "..(p.online and "Online" or "Offline"),seen(p.skill),"\n|cffffd100Known recipes|r"}
  local names={}
  for _,spell in ipairs(p.skill.known) do
   local recipe=ns.Recipe(p.prof,spell)
   table.insert(names,recipe and recipe[2] or ns.Try(C_Spell.GetSpellName,spell) or ("Spell #"..spell))
  end
  table.sort(names)
  for _,n in ipairs(names) do table.insert(lines,n) end
 end
 icon:SetTexture(texture); icon:SetShown(row~=nil)
 if changed and GameTooltip:IsOwned(portrait) then
  if r then iconTooltip(portrait) else hideTooltip(portrait) end
 end
 title:SetText(name); body:SetText(table.concat(lines,"\n"))
 body:GetParent():SetHeight(math.max(90,body:GetStringHeight()+84))
 if changed then detailScroll:SetVerticalScroll(0) end
 link:SetText(url or ""); link:SetShown(url~=nil)
 local hasOwners=r and #row.owners>0
 if not hasOwners then crafterPanel:Hide() end
 showCrafters:SetShown(hasOwners and not crafterPanel:IsShown() or false)
 if hasOwners then showCrafters:SetText(("Guild crafters (%d)"):format(#row.owners)) end
 detailScroll:SetShown(not crafterPanel:IsShown())
 if hasOwners then detailScroll:SetPoint("BOTTOMRIGHT",-26,39)
 else detailScroll:SetPoint("BOTTOMRIGHT",-26,12) end
 if crafterPanel:IsShown() then drawCrafters(false) end
end
render=function()
 offset=math.max(0,math.min(offset,#flat-count))
 for i,b in ipairs(buttons) do
  local row=flat[i+offset]; b.row=row; b:SetShown(row~=nil)
  if row then
   b.header:SetShown(row.header==true); b.active:SetShown(row==selected and not row.header)
   b.text:SetText(row.header and ("|cffffd100"..row.text.."|r") or row.text)
   if row.header then b.mark:SetText(row.fixed and "" or (collapsed[mode..row.group] and "+" or "-"))
   elseif row.recipe then
    local online=row.owners.onlineCount or 0
    local color=online>0 and "|cff80dc80" or "|cffaaaaaa"
    b.mark:SetText(color..online.." online|r")
   elseif row.attunement then b.mark:SetText(row.online and "|cff80dc80Online|r" or "Offline")
   else b.mark:SetText(rank(row.member.skill)) end
  end
 end
end
refresh=function(reset)
 if not view or not host:IsVisible() then return end
 local people,owners,extras,coverage=ns.Directory()
 local query=search:GetText() or ""
 local items,known={},0
 local ingredientSearch=false
 local membersView=mode=="Guild members"
 local loadingMembers=membersView and #people==0 and not ns.Roster.ready
 local chartVisible=membersView and not loadingMembers and ns.db.settings.memberChart==true
 layoutButton:SetShown(membersView)
 layoutButton:SetText(chartVisible and "Member list" or "Pie chart")
 search:SetWidth(membersView and 137 or 202)
 filterButton:SetPoint("TOPLEFT",membersView and 170 or 238,-51)
 filterButton:SetWidth(membersView and 65 or 94)
 filterButton:SetShown(mode~="Onyxia")
 list:SetShown(not chartVisible)
 card:SetShown(not chartVisible)
 if chart then chart:SetShown(chartVisible) end
 if mode=="Recipes" then
  local wantedStats,words,ingredients,ingredientsOnly=recipeQuery(query)
  local directOnly=ns.db.settings.ingredientsOnly==true
  local materialMatches=ns.IngredientMatches(ingredients,extras,directOnly)
  local function add(r)
   local prof=ns.professions[r[1]]
   local spec=professionBranch(r)
   if (profession and prof~=profession) or (branch and branch~=spec) then return end
   if quality and rarity(r)~=quality then return end
   local requirements=ns.requirements[r[9]] or ""
   if reputation and not ns.HasReputation(r[9],reputation) then return end
   if ingredientsOnly or (directOnly and #ingredients>0) then
    if not materialMatches[r] then return end
   else
    local text=table.concat({prof,r[2],r[10] or "",r[11] or "",spec or "",requirements,r[4],
     r[7]>0 and "pattern" or "",ns.recipeDescriptions[r[9]] or ""}," ")
    local matches=ns.Matches(text,words)
    for _,stat in ipairs(wantedStats) do if not grantsStat(r,stat) then matches=false; break end end
    if not matches and not materialMatches[r] then return end
   end
   local key=r[1].."/"..r[9]; local list=owners[key] or {}
   if list.knownByPlayer and not ns.db.settings.showKnownRecipes and not materialMatches[r] then return end
   if #list>0 then known=known+1 elseif available then return end
   if materialMatches[r]~=nil then ingredientSearch=true end
   local c=coverage[r[1]] or {0,0}
   local status=#list==0 and "No known crafter" or ("Available • %d online / %d known"):format(list.onlineCount,#list)
   table.insert(items,{recipe=r,key=key,owners=list,text=r[2],status=status,via=materialMatches[r],
    group=profession and (r[11] and r[11]~="" and r[11] or "Other recipes") or prof,
    coverage=("%d of %d known %s members have a complete book scan."):format(c[1],c[2],prof)})
  end
  for _,r in ipairs(ns.catalog) do add(r) end
  for _,r in pairs(extras) do add(r) end
  table.sort(items,function(a,b)
   if (a.via==0)~=(b.via==0) then return a.via==0 end
   if a.text~=b.text then return a.text<b.text end
   return a.key<b.key
  end)
 elseif mode=="Onyxia" then
  local guild=ns.Data.CurrentGuild(false)
  for guid,member in pairs(ns.Roster.members) do
   local record=guild and guild.members[guid]
   local report=record and record.onyxia
   local status=ns.OnyxiaStatus(report)
   if ns.Matches(member.n.." "..status,query) then
    items[#items+1]={attunement=true,report=report,group=status,key=guid,text=member.n,online=member.on}
    if status=="Attuned" then known=known+1 end
   end
  end
  table.sort(items,function(a,b) return a.text<b.text end)
 else
  for _,p in ipairs(people) do
   local prof=ns.professions[p.prof] or "Professions unreported"
   local spec=ns.branches[p.prof] and ns.branchNames[p.skill.branch]
   local group=prof..(spec and " / "..spec or "")
   if (not profession or profession==prof) and (not branch or branch==spec) and ns.Matches(p.name.." "..group.." "..rank(p.skill),query) then
    table.insert(items,{member=p,key=p.guid.."/"..(p.prof or 0),group=group,text=p.name})
   end
  end
 end
 if chartVisible then
  if not chart then chart=ns.CreateMemberChart(view,label) end
  local members,online,unreported=chart:Update(items)
  bar:SetMinMaxValues(0,math.max(1,members)); bar:SetValue(members-unreported)
  barText:SetText(("%d %s • %d online • %d unreported"):format(members,members==1 and "member" or "members",online,unreported))
  link:Hide()
  return
 end
 groupRows(items,ingredientSearch)
 local nextSelection
 for _,row in ipairs(flat) do
  if not row.header and (not nextSelection or selectedKey==row.key) then nextSelection=row end
 end
 offset=reset and 0 or math.max(0,math.min(offset,#flat-count))
 scroll:SetMinMaxValues(0,math.max(1,#flat-count)); scroll:SetValue(offset); scroll:SetShown(#flat>count)
 bar:SetMinMaxValues(0,math.max(1,#items)); bar:SetValue(mode=="Guild members" and #items or known)
 if mode=="Onyxia" then barText:SetText(("Onyxia • %d of %d members attuned"):format(known,#items))
 elseif mode=="Recipes" then barText:SetText(("%s • %d of %d recipes known in guild"):format(profession or "All professions",known,#items))
 else barText:SetText(("%d profession entries"):format(#items)) end
 selectRow(nextSelection)
 if loadingMembers then
  title:SetText("Loading guild members")
  body:SetText("Waiting for the "..ns.Roster.DisplayGuildName().." roster.")
 end
 render()
end
local function makeFilter(parent)
 return button(parent,"Filter",238,-51,94,function(b)
  MenuUtil.CreateContextMenu(b,function(_,menu)
   local function choices(group,all,opts,current,set)
    local sub=menu:CreateButton(group)
    local function option(text,value)
     sub:CreateRadio(text,function() return current==value end,function() set(value); refresh(true) end)
    end
    option(all,nil)
    for _,v in ipairs(opts) do option(v,v) end
   end
   local names={}; for _,n in pairs(ns.professions) do table.insert(names,n) end; table.sort(names)
   choices("Profession","All professions",names,profession,function(v) profession=v end)
   choices("Specialization","All branches",{"Tribal","Elemental","Dragonscale","General","Branch unverified","Branch unreported","Unspecialized","Armorsmith","Weaponsmith","Axesmith","Hammersmith","Swordsmith","Goblin","Gnomish"},branch,function(v) branch=v end)
   if mode=="Recipes" then
    menu:CreateCheckbox("Ingredients only",function() return ns.db.settings.ingredientsOnly==true end,function()
     ns.db.settings.ingredientsOnly=not ns.db.settings.ingredientsOnly
     refresh(true)
    end)
    choices("Item rarity","All rarities",{"Poor","Common","Uncommon","Rare","Epic","Legendary","Artifact","Heirloom","No item rarity"},quality,function(v) quality=v end)
    choices("Reputation","All reputations",ns.reputationFilters,reputation,function(v) reputation=v end)
    menu:CreateCheckbox("Available only",function() return available end,function() available=not available; refresh(true) end)
    menu:CreateCheckbox("Show recipes I know",function() return ns.db.settings.showKnownRecipes==true end,function()
     ns.db.settings.showKnownRecipes=not ns.db.settings.showKnownRecipes
     refresh(true)
    end)
   end
   menu:CreateButton("Reset filters",function()
    profession,branch,reputation,quality,available=nil,nil,nil,nil,false
    ns.db.settings.showKnownRecipes=nil
    ns.db.settings.ingredientsOnly=nil
    refresh(true)
   end)
   menu:CreateCheckbox("Import guild profession links",function() return ns.db.settings.importGuildLinks == true end,
    function() ns.SetLinkImport(not ns.db.settings.importGuildLinks) end)
  end)
 end)
end
local function createCrafterPanel()
 crafterPanel=CreateFrame("Frame",nil,card)
 crafterPanel:SetAllPoints(); crafterPanel:Hide()
 local caption=label(crafterPanel,"GameFontNormalLarge",12,-12); caption:SetWidth(360); caption:SetWordWrap(false)
 local summary=label(crafterPanel,"GameFontHighlight",12,-39)
 local box=CreateFrame("EditBox",nil,crafterPanel,"SearchBoxTemplate")
 box:SetPoint("TOPLEFT",22,-65); box:SetSize(195,22); box:SetAutoFocus(false)
 local onlineOnly,page=false,1
 local pageSize=7
 local toggle=button(crafterPanel,"",228,-65,143,function() onlineOnly=not onlineOnly; drawCrafters(true) end)
 label(crafterPanel,"GameFontNormalSmall",14,-104):SetText("Crafter")
 label(crafterPanel,"GameFontNormalSmall",231,-104):SetText("Skill")
 label(crafterPanel,"GameFontNormalSmall",306,-104):SetText("Status")
 local slots={}
 for i=1,pageSize do
  local y=-127-(i-1)*23
  local name=label(crafterPanel,"GameFontHighlight",14,y)
  name:SetWidth(209); name:SetWordWrap(false)
  slots[i]={name=name,skill=label(crafterPanel,"GameFontHighlightSmall",231,y),status=label(crafterPanel,"GameFontHighlightSmall",306,y)}
 end
 local empty=label(crafterPanel,"GameFontDisable",14,-129)
 local range=label(crafterPanel,"GameFontHighlightSmall",14,-302)
 local prev=button(crafterPanel,"Previous",209,-295,80,function() page=page-1; drawCrafters(false) end)
 local nextPage=button(crafterPanel,"Next",294,-295,76,function() page=page+1; drawCrafters(false) end)
 button(crafterPanel,"Back to recipe",12,-325,133,function() crafterPanel:Hide(); selectRow(selected) end)
 drawCrafters=function(reset)
  if not selected or not crafterPanel:IsShown() then return end
  local owners=selected.owners
  ns.SortCrafters(owners)
  local matches={}
  for _,p in ipairs(owners) do
   if (not onlineOnly or p.online) and ns.Matches(p.name,box:GetText() or "") then matches[#matches+1]=p end
  end
  page=math.max(1,math.min(reset and 1 or page,math.ceil(#matches/pageSize)))
  local start=(page-1)*pageSize
  caption:SetText(selected.text); summary:SetText(("Guild crafters: %d online / %d known"):format(owners.onlineCount,#owners))
  toggle:SetText(onlineOnly and "Show all crafters" or "Show online only")
  for i,slot in ipairs(slots) do
   local p=matches[start+i]
   slot.name:SetText(p and p.name or ""); slot.skill:SetText(p and (p.skill.rank and rank(p.skill) or "Unknown") or "")
   slot.status:SetText(p and (p.online and "|cff80dc80Online|r" or "Offline") or "")
  end
  empty:SetText(#matches==0 and "No matching crafters" or "")
  range:SetText(#matches>0 and ("%d-%d of %d"):format(start+1,math.min(start+pageSize,#matches),#matches) or "")
  prev:SetShown(page>1); nextPage:SetShown(start+pageSize<#matches)
 end
 box:HookScript("OnTextChanged",function() drawCrafters(true) end)
 showCrafters=button(card,"Guild crafters",12,-327,200,function()
  onlineOnly=false; page=1; box:SetText("")
  detailScroll:Hide(); showCrafters:Hide(); crafterPanel:Show(); drawCrafters(true)
 end)
end
local function create(parent)
 host=parent
 view=CreateFrame("Frame",nil,parent); view:SetSize(744,445); view:SetPoint("CENTER")
 local function fit()
  local scale=math.min(parent:GetWidth()/744,parent:GetHeight()/445)
  if scale>0 then view:SetScale(scale) end
 end
 parent:HookScript("OnSizeChanged",fit); fit()
 art(view,"Profession-Background-Overview")
 bar=CreateFrame("StatusBar",nil,view)
 bar:SetPoint("TOPLEFT",17,-15); bar:SetSize(382,21)
 bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar"); bar:SetStatusBarColor(0.55,0.39,0.13)
 art(bar,"Professions-skillbar-bg"); art(bar,"Professions-skillbar-frame","OVERLAY")
 barText=bar:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); barText:SetPoint("CENTER")
 for i,v in ipairs({"Recipes","Guild members","Onyxia"}) do
  button(view,v,403+(i-1)*109,-13,107,function()
   switchMode(v)
   selectedKey=nil; search:SetText("")
   if mode=="Guild members" then ns.Roster.Refresh() end
   refresh(true)
  end)
 end
 search=CreateFrame("EditBox",nil,view,"SearchBoxTemplate")
 search:SetAutoFocus(false); search:SetPoint("TOPLEFT",24,-51); search:SetSize(202,22)
 search:HookScript("OnTextChanged",function() selectedKey=nil; refresh(true) end)
 search:HookScript("OnEnter",function(box)
  if mode~="Recipes" then return end
  GameTooltip:SetOwner(box,"ANCHOR_RIGHT")
  GameTooltip:SetText("Search recipes, crafted items, or ingredients")
  GameTooltip:AddLine("Separate ingredients with commas to require each one.",1,1,1)
  GameTooltip:Show()
 end)
 search:HookScript("OnLeave",hideTooltip)
 filterButton=makeFilter(view)
 layoutButton=button(view,"Pie chart",241,-51,91,function()
  ns.db.settings.memberChart=not ns.db.settings.memberChart
  refresh(false)
 end)
 list=CreateFrame("Frame",nil,view); list:SetPoint("TOPLEFT",10,-87); list:SetSize(325,330)
 art(list,"Professions-background-summarylist")
 scroll=CreateFrame("Slider",nil,list)
 scroll:SetPoint("TOPRIGHT",-4,-5); scroll:SetPoint("BOTTOMRIGHT",-4,6); scroll:SetWidth(16)
 scroll:SetOrientation("VERTICAL"); scroll:SetValueStep(1); scroll:SetObeyStepOnDrag(true)
 scroll:SetThumbTexture("Interface\\Buttons\\UI-ScrollBar-Knob")
 scroll:GetThumbTexture():SetSize(19,28)
 local track=scroll:CreateTexture(nil,"BACKGROUND"); track:SetAllPoints(); track:SetColorTexture(0,0,0,0.8)
 scroll:SetScript("OnValueChanged",function(_,value) offset=math.floor(value+0.5); render() end)
 for i=1,count do
  local b=CreateFrame("Button",nil,list)
  b:SetSize(297,rowHeight); b:SetPoint("TOPLEFT",2,-3-(i-1)*rowHeight)
  b:EnableMouseWheel(true); b:SetScript("OnMouseWheel",function(_,delta)
   local dest=math.max(0,math.min(#flat-count,offset-delta*3))
   scroll:SetValue(dest)
  end)
  b.header=art(b,"common-button-list-collapseExpand","ARTWORK")
  b.active=art(b,"Professions_Recipe_Active","ARTWORK"); art(b,"Professions_Recipe_Hover","HIGHLIGHT")
  b.text=label(b,"GameFontHighlight",10,-4); b.text:SetWidth(206); b.text:SetWordWrap(false)
  b.mark=b:CreateFontString(nil,"OVERLAY","GameFontNormalSmall"); b.mark:SetPoint("RIGHT",-6,0)
  b:SetScript("OnClick",function(self)
   if self.row.fixed then return end
   if self.row.header then local k=mode..self.row.group; collapsed[k]=not collapsed[k]; refresh(false)
   else selectRow(self.row); render() end
  end)
  buttons[i]=b
 end
 card=CreateFrame("Frame",nil,view); card:SetSize(386,357); card:SetPoint("TOPLEFT",348,-50)
 cardArt=art(card,"Professions-Recipe-Background"); art(card,"common-insideframe","BORDER")
 detailScroll=CreateFrame("ScrollFrame",nil,card,"UIPanelScrollFrameTemplate")
 detailScroll:SetPoint("TOPLEFT",9,-11); detailScroll:SetPoint("BOTTOMRIGHT",-26,12)
 local content=CreateFrame("Frame",nil,detailScroll); content:SetSize(338,100); detailScroll:SetScrollChild(content)
 content:SetHyperlinksEnabled(true)
 content:SetScript("OnHyperlinkEnter",function(self,linkData)
  if linkData:match("^item:%d+") then
   GameTooltip:SetOwner(self,"ANCHOR_CURSOR"); GameTooltip:SetHyperlink(linkData); GameTooltip:Show()
  end
 end)
 content:SetScript("OnHyperlinkLeave",hideTooltip)
 content:SetScript("OnHyperlinkClick",function(_,linkData,_,mouseButton)
  local itemID=tonumber(linkData:match("^item:(%d+)$"))
  if itemID then linkToChat(mouseButton,itemID) end
 end)
 content:HookScript("OnHide",hideTooltip)
 portrait=CreateFrame("Button",nil,content,"CircularGiantItemButtonTemplate")
 portrait:SetPoint("TOPLEFT",3,-2); portrait:SetSize(51,51)
 portrait:SetScript("OnClick",function(_,mouseButton)
  local recipe=selected and selected.recipe
  if recipe then linkToChat(mouseButton,recipe[8],recipe[9]) end
 end)
 portrait:SetScript("OnEnter",iconTooltip); portrait:SetScript("OnLeave",hideTooltip); portrait:HookScript("OnHide",hideTooltip)
 icon=portrait.Icon
 title=label(content,"GameFontNormalLarge",67,-12); title:SetWidth(260)
 body=label(content,"GameFontHighlight",8,-70); body:SetWidth(323); body:SetSpacing(3)
 createCrafterPanel()
 link=CreateFrame("EditBox",nil,view,"InputBoxTemplate"); link:SetPoint("TOPLEFT",360,-412); link:SetSize(352,22)
 link:SetAutoFocus(false); link:SetScript("OnEditFocusGained",link.HighlightText); link:SetScript("OnEscapePressed",link.ClearFocus)
end
function ns.OpenBook(parent,query)
 if not view then create(parent) end
 ns.RefreshNative()
 if query and query~="" then
  switchMode("Recipes")
  search:SetText(query)
 end
 if mode=="Guild members" then ns.Roster.Refresh() end
 refresh(true)
end
ns.On("DataChanged",function() refresh(false) end)
ns.On("RosterUpdated",function()
 if host and host:IsVisible() then ns.RefreshNative(); refresh(false) end
end)

