local G={}; local frames={}; local filters={}; local buttons={}; local edits={}; local now=100; local ticks=0
local methods={}
function methods:SetScript(k,v) self[k]=v end
function methods:SetText(v) self.text=v end
function methods:GetText() return self.text or '' end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false; if self.OnHide then self:OnHide() end end
function methods:IsShown() return self.shown end
local function obj() return setmetatable({shown=true},{__index=function(_,k) return methods[k] or function() end end}) end
function methods:CreateFontString() return obj() end
function methods:CreateTexture() return obj() end
function CreateFrame(kind,name,parent,template) local f=obj(); f.parent=parent; frames[#frames+1]=f; if kind=='Button' then buttons[#buttons+1]=f elseif kind=='EditBox' then edits[#edits+1]=f end; return f end
function time() return now end
function GetTime() return ticks end
function ChatFrame_AddMessageEventFilter(e,f) filters[e]=f end
SlashCmdList={}; UIParent=obj()
assert(loadfile('GuardianGate/Core.lua'))('GuardianGate',G)
assert(loadfile('GuardianGate/Policies.lua'))('GuardianGate',G)
assert(loadfile('GuardianGate/Client.lua'))('GuardianGate',G)
function methods:GetWidth() return 1280 end
function methods:GetHeight() return 720 end
local driver=frames[1]
driver:OnEvent('ADDON_LOADED','GuardianGate')
driver:OnEvent('PLAYER_LOGIN')
local db=GuardianGateDB
local function find(name)
 for _,b in ipairs(buttons) do if b.shown and b.parent.shown and b.text==name then return b end end
end
local function click(name) assert(find(name),name):OnClick() end
local function pin(p,c)
 edits[1]:SetText(p)
 if c then edits[2]:SetText(c) end
 click('Continue')
end
pin('1234','1235'); assert(not db.pin)
pin('8765','8765'); assert(db.pin and not db.active)
click('Young Explorer')
click('Hide web links: On')
click('Save & hand over')
assert(db.active and not db.options.links and not find('Settings'))
assert(filters.CHAT_MSG_CHANNEL(nil,'CHAT_MSG_CHANNEL','hi','Player'))
SlashCmdList.GUARDIANGATE()
click('Show me my gate')
click('I need help'); click('Back')
click('Parents'); pin('0000'); assert(not find('Settings'))
pin('8765'); click('Settings')
now=now+121; driver:OnUpdate(1)
assert(not find('Disable') and db.active)
SlashCmdList.GUARDIANGATE(); click('Parents'); pin('8765'); click('Settings'); click('Disable')
assert(not db.active and not filters.CHAT_MSG_CHANNEL(nil,'CHAT_MSG_CHANNEL','hi','Player'))
assert(find('Parents'))
print('Mock client journey passed')
local function reload()
 buttons={}; edits={}
 local i=#frames+1
 assert(loadfile('GuardianGate/Client.lua'))('GuardianGate',G)
 driver=frames[i]; driver:OnEvent('ADDON_LOADED','GuardianGate'); driver:OnEvent('PLAYER_LOGIN')
end
click('Parents'); pin('8765'); click('Settings')
click('Chat filters'); click('Hide public chat: On'); click('Back')
click('Play time'); edits[3]:SetText('55'); click('Set break'); click('Back')
click('Parent PIN'); pin('1234','1234'); click('Parents'); pin('8765'); assert(not find('Settings'))
pin('1234'); click('Settings'); click('Enable')
assert(db.active and not db.options.public and db.schedule.breakMinutes==55)
db.stage=nil
reload()
assert(find('Parents') and db.active and not db.options.public and db.schedule.breakMinutes==55)
click('Parents'); pin('1234'); click('Reports'); click('Back'); click('Lock settings')
GuardianGateDB=nil; reload(); pin('1111','1111'); reload()
assert(not find('Young Explorer'))
pin('1111'); click('Little Adventurer'); click('Save & hand over'); reload()
assert(find('Show me my gate')); click('Show me my gate'); reload()
assert(find('Parents'))
print('Reload, legacy settings, PIN change and interruptions passed')
