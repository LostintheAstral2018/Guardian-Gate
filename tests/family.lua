local G={}
for _,file in ipairs({'Core','Policies','Family'}) do assert(loadfile('GuardianGate/'..file..'.lua'))('GuardianGate',G) end
local now=100
local clock=function() return now end
local s=G.new(nil,clock)
assert(not s:switch(2) and not s:backup() and not s:extend())
assert(s:setup('0123','0123','salt'))
assert(s:setTrusted('Alice',true) and s:setPhrase('forbidden',true))
assert(s:backup() and s:setTrusted('Alice',false) and s:restore() and s.db.trusted.alice)
assert(s:setActive(true)); assert(s:unlock('0123')); assert(s:setSchedule('daily',5))
for i=1,5 do s:recordMinute('day','week') end
assert(s:timeWarning(12)); assert(s:extend() and not s:timeWarning(12))
assert(s:clearStats() and s.db.stats.today==5)
assert(s:switch(2) and not s:authorized() and not s.db.trusted.alice and s.db.stats.today==0)
assert(s:unlock('0123') and s:switch(1) and s.db.trusted.alice and s.db.stats.today==5)
now=1100
assert(s:timeWarning(12))
assert(s:unlock('0123')); assert(s:recovery('12345678','salt2')); s:lock()
assert(not s:recover('00000000','1234','1234','x'))
assert(s:recover('12345678','1234','1234','y') and not s:authorized())
assert(not s:recover('12345678','9876','9876','z') and s:unlock('1234'))
local bad=G.new({pin={},active=true,options={public='oops'},trusted={bad='yes'},phrases={[1]=true}},clock)
assert(bad.db.active and bad.damaged and not bad:unlock('1234') and not bad.db.trusted.bad)
print('Family profile, backup, recovery, allowance and integrity tests passed')
assert(s:setSchedule('gold',250) and not s:setSchedule('gold',1.5))
assert(s:setSchedule('retention',7))
s:count('links'); now=now+604801; s:expireReport()
assert(not s.db.stats.links and s.db.stats.today==5)
assert(not s:setSchedule('gold',0))
local t=G.new(nil,clock)
assert(t:setup('1234','1234','x'))
for i=1,100 do assert(t:setPhrase('sample'..i,true)) end
assert(not t:setPhrase('one more',true))
assert(t:setProfile(4)); assert(t:setActive(true))
for i=1,10000 do assert(not t:filter('CHAT_MSG_GUILD','User','ordinary text')) end
print('Retention, limits and 10000-message regression passed')
