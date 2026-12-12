local _, G = ...
G.profiles = {
  {name='Little Adventurer',public=true,whispers=true,minutes=15},
  {name='Young Explorer',public=true,whispers=true,minutes=25},
  {name='Pathfinder',public=false,whispers=true,minutes=40},
  {name='Independent Adventurer',public=false,whispers=false,minutes=60},
}
local function validPin(pin) return type(pin)=='string' and #pin>=4 and #pin<=8 and pin:match('^%d+$')~=nil end
-- Local convenience gate, not cryptographic authentication or account security.
local function digest(pin,salt)
  local h=17
  for i=1,#(salt..pin) do h=(h*131+(salt..pin):byte(i))%2147483647 end
  return tostring(h)
end
G.pinDigest=digest
G.validPin=validPin
function G.new(db,clock)
  if type(db)~='table' then db={} end
  local self={db=db,clock=clock,untilTime=0}
  db.version=1
  if type(db.active)~='boolean' then db.active=false end
  if type(db.profile)~='number' or not G.profiles[db.profile] then db.profile=1 end
  if type(db.trusted)~='table' then db.trusted={} end
  if type(db.options)~='table' then db.options={} end
  if type(db.failed)~='number' then db.failed=0 end
  if type(db.retryAt)~='number' then db.retryAt=0 end
  function self:authorized() return self.untilTime>self.clock() end
  function self:setup(pin,confirm,salt)
    if self.db.pin or self.db.active or not validPin(pin) or pin~=confirm then return false end
    self.db.salt=tostring(salt); self.db.pin=digest(pin,self.db.salt); self.untilTime=self.clock()+120; return true
  end
  function self:unlock(pin)
    if self.clock()<self.db.retryAt or not self.db.pin or type(self.db.salt)~='string' then return false end
    if validPin(pin) and digest(pin,self.db.salt)==self.db.pin then
      self.db.failed=0; self.db.retryAt=0; self.untilTime=self.clock()+120; return true
    end
    self.untilTime=0; self.db.failed=self.db.failed+1
    if self.db.failed>=5 then self.db.retryAt=self.clock()+60; self.db.failed=0 end
    return false
  end
  function self:lock() self.untilTime=0 end
  function self:setActive(v) if not self:authorized() or type(v)~='boolean' then return false end; self.db.active=v; self:lock(); return true end
  function self:setProfile(i) if not self:authorized() or not G.profiles[i] then return false end; self.db.profile=i; self.db.options={}; return true end
  function self:option(k) local v=self.db.options[k]; if type(v)=='boolean' then return v end; return G.profiles[self.db.profile][k] end
  function self:setOption(k,v) if not self:authorized() or (k~='public' and k~='whispers') or type(v)~='boolean' then return false end; self.db.options[k]=v; return true end
  function self:setTrusted(name,v) if not self:authorized() or type(name)~='string' or #name>100 or name=='' then return false end; self.db.trusted[name:lower()]=v and true or nil; return true end
  function self:filter(event,author)
    if not self.db.active then return false end
    if event=='CHAT_MSG_WHISPER' then return self:option('whispers') and not self.db.trusted[author:lower()] or false end
    if event=='CHAT_MSG_CHANNEL' or event=='CHAT_MSG_SAY' or event=='CHAT_MSG_YELL' or event=='CHAT_MSG_EMOTE' or event=='CHAT_MSG_TEXT_EMOTE' then return self:option('public')==true end
    return false
  end
  return self
end

function G.changePin(s,p,c,salt)
 if not s:authorized() or not validPin(p) or p~=c then return false end
 s.db.salt=salt
 s.db.pin=digest(p,salt)
 s:lock()
 return true
end
