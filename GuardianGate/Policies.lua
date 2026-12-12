local _,G=...
G.events={CHAT_MSG_CHANNEL='public',CHAT_MSG_SAY='public',CHAT_MSG_YELL='public',CHAT_MSG_EMOTE='public',CHAT_MSG_TEXT_EMOTE='public',CHAT_MSG_WHISPER='whispers',CHAT_MSG_PARTY='party',CHAT_MSG_PARTY_LEADER='party',CHAT_MSG_RAID='raid',CHAT_MSG_RAID_LEADER='raid',CHAT_MSG_GUILD='guild',CHAT_MSG_OFFICER='guild',CHAT_MSG_BN_WHISPER='battleNet',CHAT_MSG_INSTANCE_CHAT='party',CHAT_MSG_INSTANCE_CHAT_LEADER='party'}
G.settings={pvp='Ask before PvP',party='Hide party chat',raid='Hide raid chat',guild='Hide guild chat',battleNet='Hide Battle.net whispers',links='Hide web links',contact='Hide contact requests',scams='Hide suspicious offers',words='Hide custom phrases',social='Invitation reminders',finance='Trade and purchase reminders',content='Zone and PvP reminders',wellbeing='Wellbeing reminders',largeText='Large text'}
for i,p in ipairs(G.profiles) do
 for _,k in ipairs({'party','raid','guild','battleNet'}) do p[k]=i==1 or (i==2 and k=='battleNet') end
 for _,k in ipairs({'links','contact','scams','words','social','finance','content','wellbeing'}) do p[k]=true end
 p.largeText=false; p.pvp=i<3
end
local base=G.new
function G.new(db,clock)
 local s=base(db,clock); db=s.db
 if type(db.phrases)~='table' then db.phrases={} end
 if type(db.stats)~='table' then db.stats={} end
 for _,k in ipairs({'today','thisWeek'}) do if type(db.stats[k])~='number' or db.stats[k]~=db.stats[k] or db.stats[k]<0 then db.stats[k]=0 end end
 if type(db.schedule)~='table' then db.schedule={} end
 local function number(v,d,lo,hi) if type(v)~='number' or v~=v or v<lo or v>hi then return d end; return math.floor(v) end
 db.schedule.gold=number(db.schedule.gold,0,0,999999)
 db.schedule.retention=number(db.schedule.retention,30,7,90)
 db.schedule.daily=number(db.schedule.daily,({60,90,120,180})[db.profile],5,1440)
 db.schedule.weekly=number(db.schedule.weekly,840,5,10080)
 db.schedule.breakMinutes=number(db.schedule.breakMinutes,G.profiles[db.profile].minutes,5,180)
 db.schedule.startHour=number(db.schedule.startHour,7,0,23); db.schedule.endHour=number(db.schedule.endHour,21,0,23)
 function s:setSchedule(k,v)
  local bounds={gold={0,999999},retention={7,90},daily={5,1440},weekly={5,10080},breakMinutes={5,180},startHour={0,23},endHour={0,23}}
  local b=bounds[k]; v=tonumber(v); if not self:authorized() or not b or not v or v~=v or v~=math.floor(v) or v<b[1] or v>b[2] then return false end
  db.schedule[k]=math.floor(v); return true
 end
 local oldProfile=s.setProfile
 function s:setProfile(i) if not oldProfile(self,i) then return false end; db.schedule.daily=({60,90,120,180})[i]; db.schedule.breakMinutes=G.profiles[i].minutes; return true end
 local oldOption=s.setOption
 function s:setOption(k,v) if G.settings[k] then if not self:authorized() or type(v)~='boolean' then return false end; db.options[k]=v; return true end; return oldOption(self,k,v) end
 function s:setPhrase(p,v) if not self:authorized() or type(p)~='string' or #p<2 or #p>80 then return false end; p=p:lower(); if v then local n=0; for _ in pairs(db.phrases) do n=n+1 end; if n>=100 and not db.phrases[p] then return false end end; db.phrases[p]=v and true or nil; return true end
 function s:count(k,n) if not db.active then return end; db.stats[k]=number(db.stats[k],0,0,1e12)+(n or 1) end
 function s:expireReport()
  if type(db.reportStart)~='number' or db.reportStart>clock() or db.reportStart~=db.reportStart then db.reportStart=clock() end
  if clock()-db.reportStart>=db.schedule.retention*86400 then
   db.stats={today=db.stats.today,thisWeek=db.stats.thisWeek,day=db.stats.day,week=db.stats.week}
   db.reportStart=clock()
  end
 end
 function s:clearStats() if not self:authorized() then return false end; db.reportStart=clock(); db.stats={today=db.stats.today,thisWeek=db.stats.thisWeek,day=db.stats.day,week=db.stats.week}; return true end
 function s:filter(event,author,message)
  if not db.active then return false end
  local k=G.events[event]; if not k then return false end
  if self:option(k) and not ((k=='whispers' or k=='battleNet') and db.trusted[author:lower()]) then self:count('hiddenChannel'); return true end
  if type(message)~='string' then return false end
  local m=message:lower()
  local reason
  if self:option('links') and (m:find('https?://') or m:find('www%.')) then reason='links'
  elseif self:option('contact') and (m:find('your phone number',1,true) or m:find('your address',1,true) or m:find('send me your discord',1,true)) then reason='contact'
  elseif self:option('scams') and (m:find('buy gold',1,true) or m:find('free gold',1,true) or m:find('account password',1,true)) then reason='scams'
  elseif self:option('words') then for p in pairs(db.phrases) do if type(p)=='string' and m:find(p,1,true) then reason='words'; break end end end
  if reason then self:count(reason); return true end; return false
 end
 function s:recordMinute(day,week)
  if not db.active then return end
  if db.stats.day~=day then db.stats.day=day; db.stats.today=0 end
  if db.stats.week~=week then db.stats.week=week; db.stats.thisWeek=0 end
  self:count('today'); self:count('thisWeek')
 end
 function s:timeWarning(hour)
  if not db.active then return nil end
  local a,b=db.schedule.startHour,db.schedule.endHour
  local allowed=(a==b) or (a<b and hour>=a and hour<b) or (a>b and (hour>=a or hour<b))
  if not allowed then return 'Outside your family play schedule.' end
  if (db.stats.today or 0)>=db.schedule.daily and not (self.extension and self.extension>self.clock()) then return 'Daily play allowance reached.' end
  if (db.stats.thisWeek or 0)>=db.schedule.weekly then return 'Weekly play allowance reached.' end
 end
 return s
end
