local _, ns = ...
local lib, pack, roster = ns.guildSync, ns.Pack, ns.Roster
local api = C_TradeSkillUI
local BOOK, INVENTORY = string.byte("BI", 1, 2)
local buckets = 64
local posted, pending = {}, {}
local lastHello, activeGuild

local function writeBook(w, book)
 w:Str(book.guid)
 w:UInt(book.id)
 w:UInt(book.scanned)
 pack.WriteList(w, book.known)
end

local function valid(book)
 if type(book) ~= "table" or not lib.IsGUID(book.guid) or not ns.professions[book.id]
    or not lib.IsTime(book.scanned) or book.scanned > ns.Now()+300
    or type(book.known) ~= "table" or #book.known > 1500 then return false end
 local previous = 0
 for _, id in ipairs(book.known) do
  if not lib.IsID(id) or id <= previous then return false end
  previous = id
 end
 return true
end

local function identify(book)
 local writer = pack.Writer()
 writeBook(writer, book)
 book.hash = pack.Hash(writer:Result())
 return book.guid.."/"..book.id
end

-- Keep observations in their own guild store. The crafter's personal record
-- can only be changed by the crafter, including after a profession reset.
function ns.Data.SanitizeExtra(clean, saved)
 for key, guild in pairs(clean.guilds) do
  guild.books = {}
  local source = saved.guilds[key].books
  if type(source) == "table" then
   for _, book in pairs(source) do
    if valid(book) then guild.books[identify(book)] = book end
   end
  end
 end
end

local function accept(book)
 if not roster.ready or not roster.members[book.guid] or not valid(book) then return end
 local guild = ns.Data.CurrentGuild(true)
 guild.books = guild.books or {}
 local key = identify(book)
 local old = guild.books[key]
 if old and (old.scanned > book.scanned or (old.scanned == book.scanned and old.hash > book.hash)) then return end
 pending[key] = nil
 if old and old.hash == book.hash and old.scanned == book.scanned then return end
 guild.books[key] = book
 ns.Data.Changed(guild)
 return true
end

local function recoverMembers(oldKey,guild,present)
 local old = oldKey and ns.db.guilds[oldKey]
 if not old or old == guild then return end
 for guid, record in pairs(old.members) do
  if present[guid] then
   if ns.Data.MergeRecord(guild,guid,record,false) then ns.Data.Changed(guild) end
   old.members[guid] = nil
  end
 end
 for key, book in pairs(old.books or {}) do
  if present[book.guid] then
   accept(book)
   old.books[key] = nil
  end
 end
 if not next(old.members) and not next(old.books or {}) then ns.db.guilds[oldKey] = nil end
end

function ns.Data.OnPrune(guild, present)
 for key, book in pairs(guild.books or {}) do
  if not present[book.guid] then guild.books[key] = nil end
 end
 -- Older releases used three forms of name-based key. Recover records
 -- only when the guild name is readable and this roster confirms the GUID.
 local namedKey,name=roster.NamedGuildKey()
 if name then
  recoverMembers(name.."@",guild,present)
  if roster.guildKey:match("^club:") then
   recoverMembers(namedKey,guild,present)
   recoverMembers(name.."@"..roster.guildKey,guild,present)
  end
 end
end

local function broadcast(book)
 local writer = ns.Sync.Begin(BOOK)
 writeBook(writer, book)
 ns.Comm.Send(writer:Result(), "GUILD", nil, "bulk")
end

ns.Sync.handlers[BOOK] = function(reader)
 local book = {guid=reader:Str(), id=reader:UInt(), scanned=reader:UInt(), known=pack.ReadList(reader,1500)}
 if reader:AtEnd() then accept(book) end
end

-- Announce compact bucket digests on login. Peers stagger missing books
-- and cancel their copy when another peer has already supplied it.
local function inventory()
 local hashes = {}
 local guild = ns.Data.CurrentGuild(false)
 for key, book in pairs(guild and guild.books or {}) do
  local i = pack.Hash(key)%buckets+1
  hashes[i] = pack.AddHash(hashes[i] or 0, book.hash)
 end
 return hashes
end

ns.Sync.handlers[INVENTORY] = function(reader)
 if not roster.ready then return end
 local hashes, different = inventory(), {}
 for i=1,buckets do different[i] = reader:UInt() ~= (hashes[i] or 0) end
 if not reader:AtEnd() then return end
 local guild = ns.Data.CurrentGuild(false)
 for key, book in pairs(guild and guild.books or {}) do
  if different[pack.Hash(key)%buckets+1] and not pending[key] then
   local k, snapshot = key, book
   pending[k] = snapshot
   C_Timer.After(1+math.random()*12,function()
    if pending[k] == snapshot and ns.Data.CurrentGuild(false) == guild then
     pending[k] = nil
     if guild.books[k] == snapshot then broadcast(snapshot) end
    end
   end)
  end
 end
end

ns.On("GuildChanged",function()
 posted, pending, lastHello, activeGuild = {}, {}, nil, nil
end)
ns.On("RosterUpdated",function()
 local key = roster.guildKey
 if not key or not roster.ready or (activeGuild == key and lastHello and GetTime()-lastHello < 1800) then return end
 activeGuild, lastHello = key, GetTime()
 C_Timer.After(4+math.random()*5,function()
  if roster.guildKey ~= key or not roster.ready then return end
  local writer, hashes = ns.Sync.Begin(INVENTORY), inventory()
  for i=1,buckets do writer:UInt(hashes[i] or 0) end
  ns.Comm.Send(writer:Result(), "GUILD", nil, "control")
 end)
end)

function ns.SetLinkImport(enabled)
 ns.db.settings.importGuildLinks = enabled == true
 posted = {}
 if enabled then ns.Print("Open a guildmate's profession link in guild chat to import their learned recipes.") end
end

local function remember(message, sender, guid)
 if not ns.db or not ns.db.settings.importGuildLinks or not roster.ready or not roster.guildKey then return end
 message, sender, guid = ns.Plain(message), ns.Plain(sender), ns.Plain(guid)
 guid = guid or roster.GUIDOfSender(sender)
 if not roster.members[guid] or guid == ns.playerGUID or type(message) ~= "string" then return end
 local now = GetTime()
 for payload, post in pairs(posted) do if post.untilTime < now then posted[payload] = nil end end
 for payload in message:gmatch("|H(trade:[^|]+)|h") do
  local owner, id = payload:match("^trade:(Player%-%d+%-%x+):%d+:(%d+)")
  if not owner or owner == guid then
   posted[payload] = {guid=guid, id=tonumber(id), untilTime=now+900}
  end
 end
end

local function capture()
 if not ns.db or not ns.db.settings.importGuildLinks or not next(posted) or not roster.ready then return end
 if ns.Try(api.IsTradeSkillReady) ~= true or ns.Try(api.IsDataSourceChanging) then return end
 local linked, owner = ns.Try(api.IsTradeSkillLinked)
 if ns.Plain(linked) ~= true then return end
 local current = ns.Plain(ns.Try(api.GetTradeSkillListLink))
 local exact = type(current) == "string" and current:match("|H(trade:[^|]+)|h")
 owner = ns.Plain(owner)
 local guid
 if owner and owner ~= "" then guid = roster.GUIDOfSender(owner)
 elseif exact then guid = exact:match("^trade:(Player%-%d+%-%x+):") end
 if not guid or not roster.members[guid] then return end
 local info = ns.Try(api.GetChildProfessionInfo)
 if not ns.CanRead(info) or not info.professionID or info.professionID == 0 then info = ns.Try(api.GetBaseProfessionInfo) end
 if not ns.CanRead(info) then return end
 local id = (info.parentProfessionID or 0)>0 and info.parentProfessionID or info.professionID
 if not ns.professions[id] then return end
 local match
 for payload, post in pairs(posted) do
  if post.guid == guid and post.untilTime >= GetTime() and
     (payload == exact or post.id == id or (post.id and post.id == info.professionID)) then match = payload; break end
 end
 if not match then return end
 local ids = ns.Try(api.GetAllRecipeIDs)
 if not ns.CanRead(ids) or #ids == 0 then return end
 local known, seen = {}, {}
 for _, rid in ipairs(ids) do
  local recipe = ns.Try(api.GetRecipeInfo,rid)
  if not ns.CanRead(recipe) or type(ns.Plain(recipe.learned)) ~= "boolean" then return end
  if recipe.learned and not recipe.isDummyRecipe and not seen[rid] then
   seen[rid] = true
   known[#known+1] = rid
  end
 end
 table.sort(known)
 local book = {guid=guid,id=id,scanned=ns.Now(),known=known}
 if not valid(book) then return end
 posted[match] = nil
 if accept(book) then
  broadcast(book)
  ns.Print("Imported %d learned %s recipes from %s.", #known, ns.professions[id], roster.members[guid].n)
 end
end

local frame = CreateFrame("Frame")
ns.RegisterEvents(frame,"CHAT_MSG_GUILD","TRADE_SKILL_SHOW","TRADE_SKILL_LIST_UPDATE","TRADE_SKILL_DATA_SOURCE_CHANGED")
frame:SetScript("OnEvent",function(_,event,...)
 if event == "CHAT_MSG_GUILD" then
  local message, sender = ...
  remember(message,sender,select(12,...))
 else
  ns.Debounce("linked-book",0.4,capture,2)
 end
end)
