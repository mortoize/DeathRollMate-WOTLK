-- Route only this addon's ElvUI pages through the optional owned adapter.
local function MortoizeSelectGroup(dialog, app, ...)
 local engine = ElvUI and ElvUI[1]
 if app == 'ElvUI' and engine and engine.Mortoize and type(engine.Mortoize.SelectOptionsPath) == 'function' and type(engine.MortoizeOpenOptions) == 'function' then
  return engine:MortoizeOpenOptions({...})
 end
 return dialog:SelectGroup(app, ...)
end
-- End owned options route adapter.
local function __m(value) local L=_G["DeathRollMate_DocumentationLocale"];return L and L:Source(value)or value end
local E=ElvUI[1]
local M=E.DeathRollMate
local C=M.C
local function name(key) return function() return M:T(key) end end
local function locked() return M:IsPlaying() end
local function description(key,order) return {type="description",name=name(key),order=order,width="full"} end
local function execute(key,order,fn) return {type="execute",name=name(key),order=order,func=fn} end
local function group(key,order,args)
    args.sectionBorder={type="description",name=" ",order=-100,width="full",dialogControl=M:SectionControl()}
    return {type="group",inline=true,order=order,name=function() return "|cffd7b56d"..M:T(key).."|r" end,args=args}
end
local function change(key,value)
    local ok=key=="gameMode" and M:SetMode(value) or key~="gameMode" and M:SetSetting(key,value)
    if not ok then M:Warn(M:T("Invalid value; the previous setting is retained.")) end
    M:NotifyOptions()
end
local function toggle(key,label,order,rule)
    return {type="toggle",name=name(label),order=order,width="full",disabled=rule and locked or nil,
        get=function() return M:Settings()[key] end,set=function(_,v) change(key,v) end}
end
local function selectOption(key,label,order,values,rule)
    return {type="select",name=name(label),order=order,values=values,disabled=rule and locked or nil,
        get=function() return M:Settings()[key] end,set=function(_,v) change(key,v) end}
end
local function number(key,label,order)
    return {type="input",name=name(label),order=order,disabled=locked,
        get=function() return tostring(M:Settings()[key]) end,
        set=function(_,v) change(key,tonumber(v)) end,
        validate=function(_,v)
            local n=M:Int(v,0,1000000000);if not n then return M:T("Invalid value; the previous setting is retained.") end
            local d=M:Settings()
            if key=="startRoll" and (n<=d.minRoll or n>1000000) or key=="minRoll" and (n<1 or n>=d.startRoll)
                or (key=="betSilver" or key=="betCopper") and n>99 or key=="betGold" and n>100000 then return M:T("Invalid value; the previous setting is retained.") end
            local g=key=="betGold" and n or d.betGold;local s=key=="betSilver" and n or d.betSilver;local c=key=="betCopper" and n or d.betCopper
            if g*10000+s*100+c>M.MAX_MONEY then return M:T("Invalid value; the previous setting is retained.") end
            return true
        end}
end
function M:NotifyOptions()
    local registry=E.Libs and E.Libs.AceConfigRegistry or LibStub("AceConfigRegistry-3.0-ElvUI",true)
    if registry then registry:NotifyChange("ElvUI") end
end
function M:ModeDescription()
    local d=self:Settings();local expected=(d.gameMode=="CLASSIC" or d.gameMode=="ELIMINATION") and "LOSE" or "WIN"
    local text=self:T(d.oneMeans=="WIN" and "Minimum wins" or "Minimum loses")
    if d.oneMeans~=expected then text=self:T("Custom rules").." · "..text end
    if d.gameMode=="ELIMINATION" and d.oneMeans=="LOSE" then text=text..". "..self:T("Survivors restart at the initial maximum.") end
    return text
end
function M:PayoutExample()
    local d=self:Settings();local n=math.max(2,#C.order>0 and #C.order or 6);local b=d.betGold*10000+d.betSilver*100+d.betCopper
    if b==0 then return self:T("Bet off") end
    if d.gameMode=="ELIMINATION" and d.oneMeans=="LOSE" then
        return self:T("Example: %d players, %s. Each eliminated player pays every current survivor. A full sequence creates %d payments (%s gross).",n,self:Money(b),n*(n-1)/2,self:Money(b*n*(n-1)/2))
    end
    return self:T(d.oneMeans=="WIN" and "Example: %d players, %s. The other %d players each pay the winner; winner net %s." or "Example: %d players, %s. The loser pays each of the %d survivors; total %s.",n,self:Money(b),n-1,self:Money((n-1)*b))
end
function M:HelpOptions(chapter)
    local args={
        search=group("Language and search",1,{
            language=selectOption("language","Language",1,{enUS="English",huHU="Magyar"}),
            query={type="input",order=2,name=name("Search help"),width="double",get=function() return M.helpQuery end,
                set=function(_,value) M.helpQuery=M:Truncate(value or "",160);M:NotifyOptions() end},
        }),
        reader={type="group",inline=true,order=2,name=function() local title=M:HelpText(chapter);return "|cffd7b56d"..title.."|r" end,args={
            sectionBorder={type="description",name=" ",order=-100,width="full",dialogControl=M:SectionControl()},
            text={type="description",order=1,width="full",name=function() local _,paragraphs=M:HelpText(chapter);return table.concat(paragraphs,"\n\n") end},
        }},
    }
    return args
end
function M:InsertOptions()
    if not E.Options or not E.Options.args or E.Options.args.deathRollMate then return end
    local quick=function() return group("DeathRoll Mate",1,{
        intro=description("Host-managed Death Roll with invitations, a countdown and local payment tracking.",1),
        game=execute("Open game",2,function() M:ShowGame() end),settlement=execute("Settlement",3,function() M:ShowSettlement() end),help=execute("Help",4,function() M:ShowHelp() end),
    }) end
    local pages={
        overview={type="group",name=name("Overview"),order=10,childGroups="tree",args={quick=quick(),language=group("Language",2,{language=selectOption("language","Language",1,{enUS="English",huHU="Magyar"})})}},
        rules={type="group",name=name("Game rules"),order=20,childGroups="tree",args={
            mode=group("Game mode",1,{
                preset=selectOption("gameMode","Game mode",1,{REVERSE="Reverse",CLASSIC="Classic",ELIMINATION="Elimination",FREE="Free"},true),
                minimum=selectOption("oneMeans","Minimum roll",2,function() return {WIN=M:T("Wins"),LOSE=M:T("Loses")} end,true),
                note={type="description",order=3,width="full",name=function() return M:ModeDescription() end},
            }),
            limits=group("Roll range",2,{start=number("startRoll","Starting maximum",1),minimum=number("minRoll","Minimum",2),validate=toggle("validateRange","Validate the exact roll range",3,true)}),
            timeout=group("Turn timeout",3,{enabled=toggle("timeoutEnabled","Enable turn timeout",1,true),seconds={type="range",name=name("Timeout seconds"),order=2,min=0,max=300,step=1,disabled=locked,
                get=function() return M:Settings().timeoutSeconds end,set=function(_,v) change("timeoutSeconds",v) end},note=description("No countdown runs until the first valid roll.",3)}),
            registration=group("Registration",4,{auto=toggle("autoJoin","Valid manual rolls automatically join",1,true),note=description("Rules are locked while a game is armed or active.",2)}),
            game=execute("Open game",5,function() M:ShowGame() end),
        }},
        bets={type="group",name=name("Bets and settlement"),order=30,childGroups="tree",args={
            amount=group("Bet per player",1,{gold=number("betGold","Gold",1),silver=number("betSilver","Silver",2),copper=number("betCopper","Copper",3)}),
            rule=group("Payment rule",2,{mode=selectOption("betMode","Settlement mode",1,{POT="Pot",WINNER_TAKES="Winner takes",LOSER_PAYS="Loser pays"},true),example={type="description",order=2,width="full",name=function() return M:PayoutExample() end}}),
            tracking=group("Payment tracking",3,{note=description("Paid marks are saved locally.",1),localOnly=description("Local bookkeeping; no automatic gold transfer.",2),open=execute("Settlement",3,function() M:ShowSettlement() end)}),
        }},
        communication={type="group",name=name("Communication"),order=40,childGroups="tree",args={
            invitations=group("Invitations",1,{
                enabled=toggle("commEnabled","Enable addon communication",1,true),remote=toggle("acceptRemoteSync","Accept remote invitations and state",2,true),approval=toggle("requireJoinRequest","Host approves addon join requests",3,true),
                scope=selectOption("inviteScope","Invitation audience",4,{TARGET="Target",PARTY="Party",RAID="Raid"},true),
            }),
            audience=group("Manual rolls and announcements",2,{
                watch=selectOption("watchScope","Manual roll audience",1,function() return {SAY=M:T("Visible rolls"),PARTY="Party",RAID="Raid",NEARBY=M:T("Known nearby players")} end,true),
                report=selectOption("reportChannel","Report channel",2,function() return {AUTO=M:T("Automatic"),SAY="Say",PARTY="Party",RAID="Raid",SELF=M:T("Self only")} end,true),
                announce=toggle("autoReportResult","Announce results",3,true),note=description("Invitation recipients and the manual-roll audience are separate.",4),
            }),
        }},
        appearance={type="group",name=name("Appearance and movers"),order=50,childGroups="tree",args={
            windows=group("Windows",1,{
                game=execute("Move game window",1,function() M:MoveWindow("game") end),countdown=execute("Move countdown",2,function() M:MoveWindow("countdown") end),settlement=execute("Move settlement",3,function() M:MoveWindow("settlement") end),
                scale={type="range",name=name("Window scale"),order=4,min=.7,max=1.5,step=.05,get=function() return M:Settings().scale end,set=function(_,v) change("scale",v) end},
                note=description("Fonts and text style follow the current ElvUI profile.",5),
            }),
            minimap=group("Minimap and feedback",2,{minimap=toggle("minimapEnabled","Show minimap button",1),countdown=toggle("showCountdown","Separate countdown",2),sound=toggle("soundEnabled","Sound warnings",3)}),
        }},
        diagnostics={type="group",name=name("Diagnostics"),order=60,childGroups="tree",args={
            state=group("Game state",1,{state={type="description",order=1,width="full",name=function() return M:T("State")..": "..C.state.." · "..M:T("Participants")..": "..#C.order.." / 50\n"..M:T("Version")..": "..M.version end}}),
            recovery=group("Checks and recovery",2,{restore=execute("Review saved game",1,function() M:ShowRestore() end),versions=execute("Check peer versions",2,function() M:CheckVersions() end),memory=execute("Measure memory",3,function() M:ReportMemory() end)}),
        }},
        help={type="group",name=name("Help"),order=70,childGroups="tree",args=self:HelpOptions()},
    }
    for i,entry in ipairs(self.helpChapters) do
        local chapter=entry.id
        pages.help.args[chapter]={type="group",order=10+i,childGroups="tree",name=function() return M:Settings().language=="huHU" and entry.hu or entry.en end,args=self:HelpOptions(chapter)}
    end
    pages.quick=quick();pages.quick.order=0
    local root={type="group",name=self.displayName,order=101,childGroups="tree",args=pages}
    self:StyleInputOptions(root);E.Options.args.deathRollMate=root
end
function M:OpenOptions(page,chapter)
    if InCombatLockdown() then self.pendingOptions={page,chapter};return end
    local dialog=E.Libs and E.Libs.AceConfigDialog
    if not dialog or not dialog.OpenFrames or not dialog.OpenFrames.ElvUI then E:MortoizeOpenOptions("deathRollMate") end
    self:InsertOptions();dialog=E.Libs and E.Libs.AceConfigDialog or LibStub("AceConfigDialog-3.0-ElvUI",true)
    if dialog then if chapter then MortoizeSelectGroup(dialog, "ElvUI","deathRollMate",page or "rules",chapter) else MortoizeSelectGroup(dialog, "ElvUI","deathRollMate",page or "rules") end end
end
function M:ReportMemory()
    if UpdateAddOnMemoryUsage then UpdateAddOnMemoryUsage() end
    local kb=GetAddOnMemoryUsage and GetAddOnMemoryUsage("DeathRollMate") or 0
    self:Print(string.format(__m("%.1f KiB · %d / 50"),kb,#C.order))
end
local plugin=LibStub("LibElvUIPlugin-1.0",true)
if plugin then plugin:RegisterPlugin("DeathRollMate",function() M:InsertOptions() end) end
local loader=CreateFrame("Frame");loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent",function(_,_,addon) if addon=="ElvUI_Options" then M:InsertOptions() end end)
if IsAddOnLoaded("ElvUI_Options") then M:InsertOptions() end
E:RegisterModule("DeathRollMate",function() M:Initialize() end)
