local name, ns = ...
ns.ADDON_NAME = name
ns.guildSync.Attach(ns, {title="Sleepless Knights",tag="SK",prefix="SKCraftDir",protocol="1",probe="0",savedVariable="SleeplessKnightsDB"})
local pack, data = ns.Pack, ns.Data

function pack.WriteRecord(writer, guid, record)
 local body = pack.Writer()
 body:Str(guid)
 body:Str(record.n or "")
 body:UInt(record.t)
 body:UInt(record.av or 0)
 body:Str(record.rl or "")
 local keys = {}
 for id in pairs(record.skills or {}) do keys[#keys+1] = id end
 table.sort(keys)
 body:UInt(#keys)
 for _, id in ipairs(keys) do
  local p = record.skills[id]
  for _, n in ipairs({id,p.rank,p.cap,p.branch,p.scanned,p.partial and 1 or 0}) do body:UInt(n) end
  pack.WriteList(body,p.known)
 end
 writer:Str(body:Result())
end

function pack.ReadRecord(reader)
 local b = reader:Sub(reader:UInt())
 local guid, r = b:Str(), {n=b:Str(),t=b:UInt(),av=b:UInt(),rl=b:Str(),skills={}}
 local count = b:UInt()
 if count > 16 then error("Invalid profession count") end
 for i=1,count do
  local id = b:UInt()
  if r.skills[id] then error("Duplicate profession") end
  r.skills[id] = {rank=b:UInt(),cap=b:UInt(),branch=b:UInt(),scanned=b:UInt(),partial=b:UInt()==1,known=pack.ReadList(b,5000)}
 end
 return guid,r
end

function data.CleanRecord(record, now)
 local clean = data.CleanBase(record, now)
 if not clean or type(record.skills) ~= "table" then return end
 clean.skills = {}
 for id,p in pairs(record.skills) do
  if not ns.professions[id] or type(p) ~= "table" or not ns.guildSync.IsCount(p.rank,2000)
     or not ns.guildSync.IsCount(p.cap,2000) or not ns.branchNames[p.branch]
     or not ns.guildSync.IsCount(p.scanned,record.t) or type(p.known) ~= "table" or #p.known>5000 then return end
  local list = {}
  for i,v in ipairs(p.known) do
   if not ns.guildSync.IsID(v) or (i>1 and v<=list[i-1]) then return end
   list[i]=v
  end
  clean.skills[id]={rank=p.rank,cap=p.cap,branch=p.branch,scanned=p.scanned,partial=p.partial==true,known=list}
 end
 return clean
end
function data.Stats(record)
 local count=0
 for _,p in pairs(record.skills or {}) do count=count+#p.known end
 return count
end

