local addon,G=...
local driver=CreateFrame('Frame')
local state, panel, status, pin, confirm, trusted, nextBreak
local registered=0
local advisoryEvents={PARTY_INVITE_REQUEST={'social','A group invitation arrived. Join only people or groups your family allows.'},GUILD_INVITE_REQUEST={'social','A guild invitation arrived. Ask a parent before joining an unfamiliar guild.'},DUEL_REQUESTED={'social','A duel request arrived. You do not have to accept.'},TRADE_SHOW={'finance','A trade window opened. Check every item and amount before accepting.'},AUCTION_HOUSE_SHOW={'finance','Check your family spending rules before buying or bidding.'},MERCHANT_SHOW={'finance','Check prices and family spending rules before purchasing.'},MAIL_SHOW={'finance','Check unfamiliar mail, attachments and cash-on-delivery charges.'},ZONE_CHANGED_NEW_AREA={'content','New area entered. Follow your family content and activity rules.'}}
local function say(s) print('|cffe0bd78Guardian Gate|r: '..s) end
local function filter(_,event,message,author)
  if not state then return false end
  -- Restricted or inaccessible sender data is never inspected.
  if type(issecretvalue)=='function' and issecretvalue(author) then
    return state.db.active and state:option(G.events[event])==true or false
  end
  if type(author)~='string' then author='' end
  if type(issecretvalue)=='function' and issecretvalue(message) then message=nil end
  local ok,result=pcall(state.filter,state,event,author,message)
  return ok and result or false
end
local db,art,title,body,note,draw,page,draft
local buttons,inputs={},{}
local media='Interface/AddOns/GuardianGate/Media/'
local border={bgFile='Interface/Buttons/WHITE8X8',edgeFile='Interface/Buttons/WHITE8X8',edgeSize=2}
local private={profile=true,rules=true,center=true,settings=true,change=true,report=true,chat=true,alerts=true,schedule=true,trusted=true,phrases=true,clear=true}
local function resetTimer() nextBreak=GetTime()+db.schedule.breakMinutes*60 end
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
 if not db.pin then return 'setup' end
 if db.stage=='pending' then return 'unlock' end
 if db.stage=='intro' then return 'intro' end
 return 'home'
end
local function summary()
 if not db.active then return 'Family filters and reminders are off.' end
 local rows={}
 if registered==0 then rows[1]='Chat filters unavailable.' else
  if state:option('public') then rows[#rows+1]='Public chat is filtered.' end
  if state:option('links') then rows[#rows+1]='We look for links to hide.' end
  if state:option('whispers') then rows[#rows+1]='Whispers are limited to trusted players.' end
  local hidden={}
  for _,k in ipairs({'party','guild','raid','battleNet'}) do if state:option(k) then hidden[#hidden+1]=k end end
  if #hidden>0 then rows[#rows+1]='Other filters: '..table.concat(hidden,', ') end
 end
 if state:option('wellbeing') then rows[#rows+1]='Rest reminder every '..db.schedule.breakMinutes..' minutes.' end
 return table.concat(rows,'\n')
end
local function refresh()
 if private[page] and not state:authorized() then draft=nil; draw('unlock'); return end
 if page=='home' then
  local timeLeft=db.active and state:option('wellbeing') and ('Next break in '..math.max(0,math.ceil((nextBreak-GetTime())/60))..' min') or 'Break reminders off'
  body:SetText(timeLeft..'\n\n'..(db.stats.today or 0)..' min tracked today')
 end
end
local function salt() return tostring(time())..tostring(math.random(100000,999999)) end
local function on(v) return v and 'On' or 'Off' end
draw=function(dest)
 if not panel then build() end
 if private[dest] and not state:authorized() then dest='unlock' end
 if not private[dest] then state:lock(); draft=nil end
 page=dest
 panel:SetScale(math.min(state:option('largeText') and 1.15 or 1,UIParent:GetWidth()/920,UIParent:GetHeight()/500))
 for _,b in ipairs(buttons) do b:Hide() end
 wipeInputs(); note:SetText(''); panel:Show()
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
  btn('Back',390,'profile',0)
  btn('Save & hand over',390,function()
   if not state:setProfile(draft.profile) then return end
   for _,k in ipairs({'public','links','whispers'}) do state:setOption(k,draft[k]) end
   state:setSchedule('breakMinutes',draft.minutes)
   state:setSchedule('daily',({60,90,120,180})[draft.profile])
   if state:setActive(true) then db.stage='intro'; resetTimer(); draw('intro') end
  end,1)
 elseif page=='intro' or page=='read' then
  heading(page=='intro' and 'Welcome, adventurer!' or 'My rules',summary()..'\n\nIf a message feels wrong, stop replying and tell a trusted adult. Keep personal information private.')
  if page=='intro' then btn('Show me my gate',380,function() db.stage='ready'; draw('home') end) else back('home') end
 elseif page=='home' then
  heading('My Gate'); refresh()
  btn('My rules',217,'read'); btn('Take a break',262,'rest'); btn('I need help',307,'help'); btn('Parents',401,'unlock')
 elseif page=='help' or page=='rest' then
  if page=='help' then heading('I need help','Stop replying. Tell a trusted adult what happened.\n\nDo not share your name, address or passwords. Ask for help using the game block and report tools.\n\nThis button does not send a message.')
  else heading('Take a break','Find a safe spot to stop. Rest your eyes, stretch and have some water.\n\nThe game keeps running.') end
  back('home')
 elseif page=='center' then
  heading('Parent Center',G.profiles[db.profile].name..'   /   Filters requested: '..on(db.active)..'\nChat hooks registered: '..registered..' (unverified)\n\n'..(db.stats.today or 0)..' min tracked today')
  btn('Settings',238,'settings'); btn('Reports',282,'report'); btn('Lock settings',400,'home')
 elseif page=='settings' then
  heading('Settings','Changes apply immediately. Parent access lasts two minutes.')
  for i,k in ipairs({'change','chat','trusted','phrases','schedule','alerts'}) do
   btn(({'Parent PIN','Chat filters','Trusted players','Custom phrases','Play time','Reminders'})[i],115+i*38,k)
  end
  btn('Done',396,'center',0)
  btn(db.active and 'Disable' or 'Enable',396,function() if state:setActive(not db.active) then resetTimer(); draw('home') end end,1)
 elseif page=='chat' or page=='alerts' then
  local chat=page=='chat'
  heading(chat and 'Chat filters' or 'Reminders and display')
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
  local field=entry(1,180,false)
  local function update(add)
   local v=field:GetText()
   local fn=trusted and state.setTrusted or state.setPhrase
   if fn(state,v,add) then draw(dest) else note:SetText('Check the entry and try again.') end
  end
  btn('Add',245,function() update(true) end,0); btn('Remove',245,function() update(false) end,1)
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
  local rows={}
  for k,v in pairs(db.stats) do if type(v)=='number' then rows[#rows+1]=k..'  '..v end end
  table.sort(rows)
  heading('Local report','Filter counts can include repeats. No chat text is saved.\n\n'..table.concat(rows,'\n'))
  btn('Clear report',375,'clear',0); btn('Back',375,'center',1)
 elseif page=='clear' then
  heading('Clear local counts?','This also resets tracked daily and weekly minutes.')
  btn('Clear counts',235,function() state:clearStats(); draw('report') end); back('report')
 end
end
local function open() draw(home()) end
driver:RegisterEvent('ADDON_LOADED'); driver:SetScript('OnEvent',function(_,event,name)
 if event=='PLAYER_LOGIN' then if state then open() end; return end
 if event~='ADDON_LOADED' then local a=advisoryEvents[event]; if state and state.db.active and a and state:option(a[1]) then say(a[2]); state:count(a[1]..'Alerts') end; return end
 if name~=addon then return end
 state=G.new(GuardianGateDB,time); GuardianGateDB=state.db
 db=state.db; driver:RegisterEvent('PLAYER_LOGIN')
 local events={}; for e in pairs(G.events) do events[#events+1]=e end
 if type(ChatFrame_AddMessageEventFilter)=='function' then for _,e in ipairs(events) do if pcall(ChatFrame_AddMessageEventFilter,e,filter) then registered=registered+1 end end end
 for e in pairs(advisoryEvents) do pcall(driver.RegisterEvent,driver,e) end
 SLASH_GUARDIANGATE1='/ggate'; SlashCmdList.GUARDIANGATE=open
 nextBreak=GetTime()+state.db.schedule.breakMinutes*60
 local elapsed,minute=0,0; driver:SetScript('OnUpdate',function(_,dt) elapsed=elapsed+dt; minute=minute+dt; if minute>=60 then minute=minute-60; local ok,d,w,h=pcall(function() return date('%Y-%j'),date('%Y-%W'),tonumber(date('%H')) end); if ok then state:recordMinute(d,w); local warning=state:timeWarning(h); if warning and (state.db.stats.today or 0)%5==0 then say(warning..' Find a safe stopping point.') end end end; if elapsed<1 then return end; elapsed=0; if state.db.active and state:option('wellbeing') and GetTime()>=nextBreak then say('Time for a short break. Rest your eyes, stretch and drink water.'); nextBreak=GetTime()+state.db.schedule.breakMinutes*60 end; if panel and panel:IsShown() then refresh() end end)
 say('Development build loaded. /ggate opens settings. Chat hooks: '..registered..' (not live verified).')
end)
