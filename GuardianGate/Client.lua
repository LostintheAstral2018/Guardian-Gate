local addon,G=...
local driver=CreateFrame('Frame')
local state, panel, nextBreak
local registered,advisories,errors=0,0,0
local advisoryEvents={PARTY_INVITE_REQUEST={'social','A group invitation arrived. Join only people or groups your family allows.'},GUILD_INVITE_REQUEST={'social','A guild invitation arrived. Ask a parent before joining an unfamiliar guild.'},DUEL_REQUESTED={'social','A duel request arrived. You do not have to accept.'},TRADE_SHOW={'finance','A trade window opened. Check every item and amount before accepting.'},AUCTION_HOUSE_SHOW={'finance','Check your family spending rules before buying or bidding.'},MERCHANT_SHOW={'finance','Check prices and family spending rules before purchasing.'},MAIL_SHOW={'finance','Check unfamiliar mail, attachments and cash-on-delivery charges.'},ZONE_CHANGED_NEW_AREA={'content','New area entered. Follow your family content and activity rules.'}}
local function say(s) print('|cffe0bd78Guardian Gate|r: '..s) end
local function filter(_,event,message,author)
  if not state then return false end
  -- Restricted or inaccessible sender data is never inspected.
  if type(issecretvalue)=='function' and issecretvalue(author) then author='' end
  if type(author)~='string' then author='' end
  if type(issecretvalue)=='function' and issecretvalue(message) then message=nil; if state.db.active then state:count('unreadable') end end
  local ok,result=pcall(state.filter,state,event,author,message)
  if not ok then errors=errors+1; return state.db.active and state:option(G.events[event])==true or false end
  return result
end
local minute,listPage=0,1
local db,art,title,body,note,draw,page,draft
local buttons,inputs={},{}
local media='Interface/AddOns/GuardianGate/Media/'
local border={bgFile='Interface/Buttons/WHITE8X8',edgeFile='Interface/Buttons/WHITE8X8',edgeSize=2}
local private={preview=true,limits=true,family=true,players=true,recovery=true,checks=true,restore=true,profile=true,rules=true,center=true,settings=true,change=true,report=true,chat=true,alerts=true,schedule=true,trusted=true,phrases=true,clear=true}
local function resetTimer() state.lastWarning=nil; nextBreak=GetTime()+db.schedule.breakMinutes*60 end
local function wipeInputs()
 for _,e in ipairs(inputs) do e:ClearFocus(); e:SetText(''); e:Hide() end
end
local function build()
 panel=CreateFrame('Frame','GuardianGatePanel',UIParent,'BackdropTemplate')
 panel:SetSize(900,480); panel:SetPoint('CENTER'); panel:SetFrameStrata('DIALOG')
 panel:EnableMouse(true); panel:SetBackdrop(border); panel:SetBackdropColor(.01,.02,.04,1)
 panel:SetBackdropBorderColor(.92,.69,.29,1)
 local function image(name,x,y,w,h)
  local t=panel:CreateTexture(nil,'ARTWORK')
  t:SetTexture(media..name); t:SetSize(w,h); t:SetPoint('TOPLEFT',x,-y); return t
 end
 image('Gate',4,4,892,472):SetTexCoord(.505,.995,.505,.995)
 art=image('Gate',6,6,420,468)
 image('Symbol',450,16,50,50)
 local function label(y,font,x,w)
  local t=panel:CreateFontString(nil,'OVERLAY',font)
  t:SetPoint('TOPLEFT',x or 450,-y); t:SetWidth(w or 416); t:SetJustifyH('LEFT'); return t
 end
 label(31,'GameFontNormalLarge',515,310):SetText('GUARDIAN GATE')
 title=label(82,'GameFontNormalLarge')
 body=label(116,'GameFontHighlight')
 note=label(443,'GameFontNormal')
 local close=CreateFrame('Button',nil,panel,'UIPanelCloseButton')
 close:SetPoint('TOPRIGHT',-6,-6); close:SetScript('OnClick',function() panel:Hide() end)
 panel:SetScript('OnHide',function() state:lock(); draft=nil; wipeInputs(); body:SetText('') end)
end
local function entry(i,y,secret,value)
 local e=inputs[i]
 if not e then
  e=CreateFrame('EditBox',nil,panel,'InputBoxTemplate'); inputs[i]=e
  e:SetAutoFocus(false); e:SetSize(388,30)
 end
 e:SetWidth(388); e:ClearAllPoints(); e:SetPoint('TOPLEFT',462,-y); e:SetNumeric(secret); e:SetPassword(secret)
 e:SetMaxLetters(secret and 8 or 100); e:SetText(value or ''); e:Show(); return e
end
local function home()
 if state.damaged then return 'unlock' end
 if not db.pin then return 'setup' end
 if db.stage=='pending' then return 'unlock' end
 if db.stage=='intro' then return 'intro' end
 return 'home'
end
local function summary()
 if not db.active then return 'Family filters and reminders are off.' end
 local rows={}
 if registered<15 then rows[1]='Some chat filters are unavailable.' end
 if registered>0 then
  if state:option('public') then rows[#rows+1]='Public chat is filtered.' end
  if state:option('links') then rows[#rows+1]='We look for links to hide.' end
  if state:option('whispers') then rows[#rows+1]='Whispers are limited to trusted players.' end
  local hidden={}
  for _,k in ipairs({'party','guild','raid','battleNet'}) do if state:option(k) then hidden[#hidden+1]=k end end
  if #hidden>0 then rows[#rows+1]='Other filters: '..table.concat(hidden,', ') end
 end
 if state:option('wellbeing') then rows[#rows+1]='Rest reminder every '..db.schedule.breakMinutes..' minutes.' end
 if state:option('finance') then rows[#rows+1]=db.schedule.gold>0 and ('Ask before spending '..db.schedule.gold..' gold or more.') or 'Ask before spending.' end
 if state:option('content') and state:option('pvp') then rows[#rows+1]='Ask before joining PvP.' end
 return table.concat(rows,'\n')
end
local function calendar()
 local ok,d,w,h=pcall(function() return date('%Y-%j'),date('%Y-%W'),tonumber(date('%H')) end)
 if not ok or not d or not w or not h then return end
 if db.stats.day~=d then db.stats.day=d; db.stats.today=0 end
 if db.stats.week~=w then db.stats.week=w; db.stats.thisWeek=0 end
 return d,w,h
end
local function refresh()
 if private[page] and not state:authorized() then draft=nil; draw('unlock'); return end
 if page=='home' then
  local timeLeft=db.active and state:option('wellbeing') and ('Next break in '..math.max(0,math.ceil((nextBreak-GetTime())/60))..' min') or 'Break reminders off'
  body:SetText(timeLeft..'\n\n'..(db.stats.today or 0)..' min tracked today')
 end
end
local function salt() return tostring(time())..tostring(math.random(100000,999999)) end
local function showList(names)
 local pages=math.max(1,math.ceil(#names/3))
 listPage=math.min(pages,listPage)
 local rows={}
 for i=(listPage-1)*3+1,math.min(#names,listPage*3) do
  local v=names[i]:gsub('|','||'):gsub('%c',' ')
  if #v>42 then v=v:sub(1,39)..'...' end
  rows[#rows+1]=v
 end
 return table.concat(rows,'\n'),pages
end
local function on(v) return v and 'On' or 'Off' end
draw=function(dest)
 if not panel then build() end
 if private[dest] and not state:authorized() then dest='unlock' end
 if not private[dest] then state:lock(); draft=nil end
 if page~=dest then listPage=1 end
 page=dest
 panel:SetScale(math.min(state:option('largeText') and 1.15 or 1,UIParent:GetWidth()/920,UIParent:GetHeight()/500))
 for _,b in ipairs(buttons) do b:Hide() end
 wipeInputs(); note:ClearAllPoints(); note:SetPoint('TOPLEFT',450,-443); note:SetText(''); panel:Show()
 local x,y=0,0
 if page=='intro' or page=='read' then x=.5 elseif page=='home' or page=='help' or page=='rest' then y=.5 end
 art:SetTexCoord(x+.005,x+.495,y+.005,y+.495)
 local n=0
 local function heading(h,s) title:SetText(h); body:SetText(s or '') end
 local function btn(text,top,action,col)
  n=n+1
  local b=buttons[n]
  if not b then
   b=CreateFrame('Button',nil,panel,'BackdropTemplate'); buttons[n]=b
   b:SetBackdrop(border); b:SetBackdropColor(.025,.08,.25,.94); b:SetBackdropBorderColor(.87,.62,.26,1)
   local glow=b:CreateTexture(nil,'ARTWORK')
   glow:SetPoint('TOPLEFT',3,-3); glow:SetPoint('BOTTOMRIGHT',-3,3)
   glow:SetTexture(media..'Gate'); glow:SetTexCoord(.51,.985,.88,.985)
   b:SetScript('OnEnter',function() b:SetBackdropBorderColor(1,.9,.53,1); glow:SetAlpha(.4) end)
   b:SetScript('OnLeave',function() b:SetBackdropBorderColor(.87,.62,.26,1); glow:SetAlpha(1) end)
   b:SetNormalFontObject('GameFontNormal'); b:SetHighlightFontObject('GameFontHighlight')
  end
  b:ClearAllPoints(); b:SetPoint('TOPLEFT',450+(col or 0)*212,-top)
  b:SetSize(col and 204 or 416,32); b:SetText(text); b:Show()
  b:SetScript('OnClick',function()
   if private[dest] and not state:authorized() then draw('unlock'); return end
   if type(action)=='string' then draw(action) else action() end
  end)
 end
 local function back(where) btn('Back',401,where) end
 if page=='setup' or page=='unlock' or page=='change' then
  local single=page=='unlock'
  heading(single and 'Parent access' or page=='change' and 'Change parent PIN' or 'Welcome to Guardian Gate',
    single and 'Enter your parent PIN.' or 'Create a 4-8 digit parent PIN, then repeat it below.\nThis lock applies to addon settings on this character.')
  local p=entry(1,180,true)
  local c=not single and entry(2,235,true)
  btn('Continue',308,function()
   local a,b=p:GetText(),c and c:GetText()
   p:SetText(''); if c then c:SetText('') end
   if single then
    if state:unlock(a) then draw(db.stage=='pending' and 'profile' or 'center')
    else note:SetText('Check the PIN or wait for the cooldown.') end
   elseif page=='change' then
    if G.changePin(state,a,b,salt()) then draw(home()) else note:SetText('Enter matching PINs of 4-8 digits.') end
   elseif state:setup(a,b,salt()) then db.stage='pending'; draw('profile')
   else note:SetText('Enter matching PINs of 4-8 digits.') end
  end)
  if single and db.recoveryHash then btn('Use recovery code',351,'recover') end
  if single and state.damaged then note:SetText('PIN data damaged. Recover or restore a backup.') end
  if page=='change' then back('settings') elseif single and db.stage~='pending' then back('home') end
 elseif page=='profile' then
  heading('Choose a starting profile','Pick a preset, then review the filters before saving.')
  for i,v in ipairs(G.profiles) do
   local idx,p=i,v
   btn(p.name,135+i*46,function()
    draft={profile=idx,public=p.public,links=p.links,whispers=p.whispers,minutes=p.minutes}
    draw('rules')
   end)
  end
  btn('Lock',401,'unlock')
 elseif page=='rules' then
  local p=G.profiles[draft.profile]
  heading('Choose your family rules',p.name..'   /   Party chat hidden: '..on(p.party)..'\nGuild and raid hidden: '..on(p.guild)..'   /   Battle.net hidden: '..on(p.battleNet))
  for i,key in ipairs({'public','links','whispers'}) do
   local k=key
   btn(({'Hide public chat','Hide web links','Trusted whispers only'})[i]..': '..on(draft[k]),123+i*40,function() draft[k]=not draft[k]; draw('rules') end)
  end
  btn('Break reminder: '..draft.minutes..' min',283,function() draft.minutes=draft.minutes%60+5; draw('rules') end)
  note:SetText('Display filters and reminders only. Play continues.')
  btn('Review other filters',325,'preview')
  btn('Back',390,'profile',0)
  btn('Save & hand over',390,function()
   if not state:setProfile(draft.profile) then return end
   for _,k in ipairs({'public','links','whispers'}) do state:setOption(k,draft[k]) end
   state:setSchedule('breakMinutes',draft.minutes)
   state:setSchedule('daily',({60,90,120,180})[draft.profile])
   if state:setActive(true) then db.stage='intro'; resetTimer(); draw('intro') end
  end,1)
 elseif page=='preview' then
  local p=G.profiles[draft.profile]
  heading('Other preset rules','Daily reminder: '..({60,90,120,180})[draft.profile]..' minutes\nWeekly reminder: 840 minutes\nPlay hours: 07:00 - 21:00 local time\n\nContact and scam filters are enabled.\nTrade and group reminders are enabled.\nAsk before PvP: '..on(p.pvp)..'\n\nParents can adjust these settings after setup.')
  back('rules')
 elseif page=='intro' or page=='read' then
  heading(page=='intro' and 'Welcome, adventurer!' or 'My rules',summary()..'\n\nIf a message feels wrong, stop replying and tell a trusted adult. Keep personal information private.')
  if page=='intro' then btn('Show me my gate',380,function() db.stage='ready'; draw('home') end) else back('home') end
 elseif page=='home' then
  heading('My Gate   /   Player '..db.slot); refresh()
  btn('My rules',217,'read'); btn('Take a break',262,'rest'); btn('I need help',307,'help'); btn('Adventure guide',352,'learn'); btn('Parents',401,'unlock')
 elseif page=='help' or page=='rest' then
  if page=='help' then heading('I need help','Stop replying. Tell a trusted adult what happened.\n\nDo not share your name, address or passwords. Ask for help using the game block and report tools.\n\nThis button does not send a message.')
  else heading('Take a break','Find a safe spot to stop. Rest your eyes, stretch and have some water.\n\nThe game keeps running.') end
  back('home')
  elseif page=='family' then
  heading('Family tools','Player '..db.slot..' of 4. Each player has separate rules and counts.\nThe PIN and master switch apply to this character.')
  btn('Switch player',170,'players')
  btn('Set recovery code',211,'recovery')
  btn('Back up rules',252,function() state:backup(); note:SetText('Saved one local copy for this player.') end,0)
  btn('Restore rules',252,'restore',1)
  btn('Delay daily reminder by 15 min',293,function()
   if state:extend() then draw('home') else note:SetText('Enable filters and reminders first.') end
  end)
  btn('Diagnostics',334,'checks',0); btn('Family reminders',334,'limits',1)
  back('center')
 elseif page=='limits' then
  heading('Family reminders','Ask before spending this many gold pieces. Zero means ask before any purchase. This reminder does not track or block purchases.')
  local amount=entry(1,190,false,tostring(db.schedule.gold or 0))
  btn('Save gold reminder',234,function()
   if state:setSchedule('gold',amount:GetText()) then note:SetText('Saved.') else note:SetText('Enter a whole number from 0 to 999999.') end
  end)
  btn('Ask before PvP: '..on(state:option('pvp')),278,function()
   state:setOption('pvp',not state:option('pvp')); draw('limits')
  end)
  btn('Report retention: '..(db.schedule.retention or 30)..' days',322,function()
   state:setSchedule('retention',({[7]=30,[30]=90,[90]=7})[db.schedule.retention] or 30); draw('limits')
  end)
  back('family')
 elseif page=='checks' then
  heading('Diagnostics','Player '..db.slot..'  /  Data version '..db.version..'\nChat registrations: '..registered..' of 15\nAdvisory registrations: '..advisories..' of 8\nFilter errors: '..errors..'\n\nRegistration does not verify message delivery.\nOnly supported incoming chat displays are filtered.\nOther addons may still display messages.\n\nUse account controls for enforced limits.')
  back('family')
 elseif page=='restore' then
  heading('Restore this player’s rules?','Replaces the current rules, including trusted names and phrases. The PIN and activity counts stay unchanged.')
  btn('Restore',235,function()
   if state:restore() then resetTimer(); draw('family') else note:SetText('No backup for this player.') end
  end)
  back('family')
 elseif page=='players' then
  heading('Switch player','Choosing another player locks settings and opens their guide. New players start with Little Adventurer.')
  for i=1,4 do
   local idx=i
   if idx~=db.slot then btn('Player '..idx,140+45*i,function()
    if state:switch(idx) then minute=0; calendar(); resetTimer(); draw(home()) end
   end) end
  end
  back('family')
 elseif page=='recovery' then
  heading('Set a recovery code','Choose eight digits different from your PIN. Enter them twice. Keep a copy away from this device. A new code replaces the old one.')
  local a,b=entry(1,195,true),entry(2,250,true)
  btn('Save recovery code',320,function()
   local code=a:GetText()
   if code==b:GetText() and G.pinDigest(code,db.salt)~=db.pin and state:recovery(code,salt()) then
    draw('family'); note:SetText('Recovery code saved.')
   else note:SetText('Use eight matching digits different from the PIN.') end
  end)
  back('family')
 elseif page=='recover' then
  heading('Recover parent access','Enter your recovery code, a new PIN, then repeat the new PIN. The recovery code works once.')
  local code,p,c=entry(1,175,true),entry(2,225,true),entry(3,275,true)
  btn('Reset PIN',337,function()
   if state:recover(code:GetText(),p:GetText(),c:GetText(),salt()) then draw('unlock'); note:SetText('Enter your new PIN.')
   else draw('recover'); note:SetText('Check the code, PIN and cooldown.') end
  end)
  back('unlock')
 elseif page=='learn' then
  heading('Adventure guide','Choose a situation to practice.')
  btn('Someone wants my contact info',185,'contact')
  btn('A stranger offers free gold',230,'gold')
  btn('A group makes me uncomfortable',275,'group')
  btn('I feel tired or upset',320,'rest')
  back('home')
 elseif page=='gold' or page=='contact' or page=='group' then
  local tips={
   gold={'Free gold?','Stop before you trade. Never share a password or open a link for a prize. Show a trusted adult the offer before you do anything.'},
   contact={'Keep it private','Keep your real name, school, photos and address private. You can say no to voice chat or another app. Stop replying and tell a trusted adult.'},
   group={'You can leave','You can decline an invite or leave a group. If someone scares you, stop replying. Ask a trusted adult to help you block or report them.'}}
  heading(tips[page][1],tips[page][2])
  btn('I need help',300,'help')
  back('learn')
 elseif page=='center' then
  heading('Parent Center',G.profiles[db.profile].name..'   /   Filters requested: '..on(db.active)..'\nChat hooks registered: '..registered..' (unverified)\n\n'..(db.stats.today or 0)..' min tracked today')
  btn('Settings',238,'settings'); btn('Reports',282,'report'); btn('Family tools',326,'family'); btn('Lock settings',400,'home')
 elseif page=='settings' then
  heading('Settings','Changes apply immediately. Parent access lasts two minutes.')
  for i,k in ipairs({'change','chat','trusted','phrases','schedule','alerts'}) do
   btn(({'Parent PIN','Chat filters','Trusted players','Custom phrases','Play time','Reminders'})[i],115+i*38,k)
  end
  btn('Done',396,'center',0)
  btn(db.active and 'Disable' or 'Enable',396,function() if state:setActive(not db.active) then minute=0; resetTimer(); draw('home') end end,1)
 elseif page=='chat' or page=='alerts' then
  local chat=page=='chat'
  heading(chat and 'Chat filters' or 'Reminders and display',chat and 'Incoming chat only. Filters can miss messages.' or 'Select an option to toggle it.')
  local keys=chat and {'public','whispers','party','guild','raid','battleNet','links','words','contact','scams'} or {'social','finance','content','wellbeing','largeText'}
  for i,key in ipairs(keys) do
   local k=key
   local name=({public='Hide public chat',whispers='Trusted whispers only',contact='Contact filter',finance='Trade reminders',battleNet='Filter B.net whispers'})[k] or G.settings[k]
   btn(name..': '..on(state:option(k)),150+math.floor((i-1)/2)*46,function()
    state:setOption(k,not state:option(k)); if k=='wellbeing' then resetTimer() end; draw(dest)
   end,(i-1)%2)
  end
  back('settings')
 elseif page=='trusted' or page=='phrases' then
  local trusted=page=='trusted'
  local list=trusted and db.trusted or db.phrases
  local names={}
  for k in pairs(list) do names[#names+1]=k end
  table.sort(names)
  heading(trusted and 'Trusted players' or 'Custom phrases', (trusted and 'Exact player name including realm.' or 'Enter a literal phrase.')..'\nSaved entries: '..#names)
  local rows,pages=showList(names)
  local field=entry(1,162,false)
  if #names>0 then
   body:SetText((trusted and 'Exact player name including realm.' or 'Enter a literal phrase.')..'\nSaved entries: '..#names..'   /   Page '..listPage..' of '..pages)
   note:SetText(rows)
   note:ClearAllPoints(); note:SetPoint('TOPLEFT',450,-276)
  end
  if listPage>1 then btn('Previous',352,function() listPage=listPage-1; draw(dest) end,0) end
  if listPage<pages then btn('Next',352,function() listPage=listPage+1; draw(dest) end,1) end
  local function update(add)
   local v=field:GetText()
   local fn=trusted and state.setTrusted or state.setPhrase
   if fn(state,v,add) then draw(dest) else note:SetText('Check the entry and try again.') end
  end
  btn('Add',214,function() update(true) end,0); btn('Remove',214,function() update(false) end,1)
  back('settings')
 elseif page=='schedule' then
  heading('Play time','Minutes for reminders. Hours use local time (0-23).\nEqual start and end hours allow all day.')
  for i,key in ipairs({'daily','weekly','breakMinutes','startHour','endHour'}) do
   local k=key
   local e=entry(i,112+i*45,false,tostring(db.schedule[k])); e:SetWidth(140)
   btn('Set '..({'daily','weekly','break','start hour','end hour'})[i],112+i*45,function()
    if state:setSchedule(k,e:GetText()) then if k=='breakMinutes' then resetTimer() end; note:SetText('Saved.')
    else note:SetText('Check the number and try again.') end
   end,1)
  end
  back('settings')
 elseif page=='report' then
  state:expireReport()
  local rows={}
  for k,v in pairs(db.stats) do if type(v)=='number' then rows[#rows+1]=k..'  '..v end end
  table.sort(rows)
  heading('Local report','Filter counts can include repeats. No chat text is saved.\n\n'..table.concat(rows,'\n'))
  btn('Clear report',375,'clear',0); btn('Back',375,'center',1)
 elseif page=='clear' then
  heading('Clear local counts?','Daily and weekly play minutes are preserved.')
  btn('Clear counts',235,function() state:clearStats(); draw('report') end); back('report')
 end
end
local function open() calendar(); draw(home()) end
driver:RegisterEvent('ADDON_LOADED'); driver:SetScript('OnEvent',function(_,event,name)
 if event=='PLAYER_LOGIN' then if state then open() end; return end
 if event~='ADDON_LOADED' then local a=advisoryEvents[event]; if state and state.db.active and a and state:option(a[1]) then local message=a[2]
   if a[1]=='finance' then
    message=message..(db.schedule.gold>0 and (' Ask before spending '..db.schedule.gold..' gold or more.') or ' Ask before spending.')
   elseif a[1]=='content' and state:option('pvp') then message=message..' Ask before joining PvP.' end
   say(message); state:count(a[1]..'Alerts') end; return end
 if name~=addon then return end
 state=G.new(GuardianGateDB,time); GuardianGateDB=state.db
 db=state.db; driver:RegisterEvent('PLAYER_LOGIN')
 local events={}; for e in pairs(G.events) do events[#events+1]=e end
 local addFilter=ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter
 if type(addFilter)~='function' then addFilter=ChatFrame_AddMessageEventFilter end
 if type(addFilter)=='function' then
  for _,e in ipairs(events) do
   if pcall(addFilter,e,filter) then registered=registered+1 end
  end
 end
 for e in pairs(advisoryEvents) do if pcall(driver.RegisterEvent,driver,e) then advisories=advisories+1 end end
 SLASH_GUARDIANGATE1='/ggate'; SlashCmdList.GUARDIANGATE=open
 nextBreak=GetTime()+state.db.schedule.breakMinutes*60
 local elapsed=0
 driver:SetScript('OnUpdate',function(_,dt)
  elapsed=elapsed+dt
  if db.active then minute=minute+dt end
  if elapsed<1 then return end
  elapsed=0
  state:expireReport()
  if minute>=60 then
   local d,w,h=calendar()
   local count=math.floor(minute/60)
   minute=minute%60
   if h then
    state:recordMinute(d,w)
    if count>1 then state:count('today',count-1); state:count('thisWeek',count-1) end
    local warning=state:timeWarning(h)
    if warning and (warning~=state.lastWarning or time()>=state.warnAgain) then
     say(warning..' Find a safe stopping point.')
     state.warnAgain=time()+300
    end
    state.lastWarning=warning
   end
  end
  if db.active and state:option('wellbeing') and GetTime()>=nextBreak then
   say('Time for a short break. Rest your eyes, stretch and drink water.')
   resetTimer()
  end
  if panel and panel:IsShown() then refresh() end
 end)
 if registered<15 then say('Some chat filters are unavailable. Check Parent Center.') end
end)
