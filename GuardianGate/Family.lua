local _,G=...
local base=G.new
local function copy(src,kind)
 local result={}
 if type(src)=='table' then
  for k,v in pairs(src) do
   if type(k)=='string' and #k<=100 and (type(v)==kind or (kind=='counter' and
    ((type(v)=='number' and v>=0 and v<1e12) or ((k=='day' or k=='week') and type(v)=='string')))) then
    result[k]=v
   end
  end
 end
 return result
end
local function rules(source)
 return {profile=source.profile,options=copy(source.options,'boolean'),schedule=copy(source.schedule,'number'),
         phrases=copy(source.phrases,'boolean'),trusted=copy(source.trusted,'boolean')}
end
local function apply(db,source,clock)
 local safe=base(rules(source),clock).db
 for k,v in pairs(rules(safe)) do db[k]=v end
end
function G.new(saved,clock)
 local s=base(saved,clock)
 local db=s.db
 db.version=2
 db.slots=type(db.slots)=='table' and db.slots or {}
 db.slot=({[1]=1,[2]=2,[3]=3,[4]=4})[db.slot] or 1
 db.stats=copy(db.stats,'counter')
 apply(db,db,clock)
 s.damaged=(db.pin~=nil and (type(db.pin)~='string' or type(db.salt)~='string' or not db.pin:match('^%d+$'))) or (db.active and not db.pin)
 if db.failed~=db.failed or db.failed<0 or db.failed>5 then db.failed=0 end
 if db.retryAt~=db.retryAt or db.retryAt>clock()+60 then db.retryAt=clock()+60 end
 function s:backup()
  if not self:authorized() then return false end
  db.backup=rules(db)
  return true
 end
 function s:restore()
  if not self:authorized() or type(db.backup)~='table' then return false end
  apply(db,db.backup,clock)
  return true
 end
 function s:switch(idx)
  if not self:authorized() or not G.profiles[idx] or idx==db.slot then return false end
  local old=rules(db)
  old.stage=db.stage
  old.stats=copy(db.stats,'counter')
  old.backup=db.backup; old.reportStart=db.reportStart
  db.slots[db.slot]=old
  local new=db.slots[idx]
  if type(new)~='table' then new={} end
  db.slot=idx
  db.slots[idx]=nil
  apply(db,new,clock)
  db.stats=copy(new.stats,'counter')
  db.stats.today=db.stats.today or 0
  db.stats.thisWeek=db.stats.thisWeek or 0
  db.backup=new.backup; db.reportStart=new.reportStart; self:expireReport()
  db.stage=new.stage=='ready' and 'ready' or 'intro'
  self.extension=nil
  self:lock()
  return true
 end
 function s:extend()
  if not self:authorized() or not db.active then return false end
  self.extension=clock()+900
  return true
 end
 function s:recovery(code,salt)
  if not self:authorized() or not G.validPin(code) or #code~=8 then return false end
  db.recoveryHash=G.pinDigest(code,salt)
  db.recoverySalt=salt
  return true
 end
 function s:recover(code,p,c,salt)
  if clock()<db.retryAt or not G.validPin(p) or p~=c or type(db.recoverySalt)~='string' then return false end
  if not G.validPin(code) or #code~=8 or G.pinDigest(code,db.recoverySalt)~=db.recoveryHash then
   self:unlock('')
   return false
  end
  db.recoveryHash,db.recoverySalt=nil,nil
  db.salt=salt
  db.pin=G.pinDigest(p,salt)
  db.failed,db.retryAt=0,0
  self.damaged=false
  self:lock()
  return true
 end
 s:expireReport()
 return s
end
