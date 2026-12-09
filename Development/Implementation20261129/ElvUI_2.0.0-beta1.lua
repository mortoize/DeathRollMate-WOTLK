local E = ElvUI and ElvUI[1]
if not E then return end
local M = E.DeathRollMate
local function L(en,hu) return M:Settings().language == "huHU" and hu or en end
local function name(en,hu) return function() return L(en,hu) end end
local function readonly() return M:IsPlaying() end
local function toggle(key,en,hu,order,locked,desc)
    return {type="toggle",order=order,name=name(en,hu),desc=desc,disabled=locked and readonly or nil,
        get=function() return M:Settings()[key] end,
        set=function(_,v) M:Settings()[key]=v;M:Changed() end}
end
local function selectOption(key,en,hu,order,values)
    return {type="select",order=order,name=name(en,hu),values=values,disabled=readonly,
        get=function() return M:Settings()[key] end,
        set=function(_,v) if key=="gameMode" then M:SetMode(v) else M:Settings()[key]=v;M:Changed() end end}
end
local function range(key,en,hu,order,min,max,step)
    return {type="range",order=order,name=name(en,hu),min=min,max=max,step=step or 1,disabled=readonly,
        get=function() return M:Settings()[key] end,
        set=function(_,v) M:Settings()[key]=v;M:Changed() end}
end
function M:NotifyOptions()
    local registry=E.Libs and E.Libs.AceConfigRegistry or (LibStub and LibStub("AceConfigRegistry-3.0-ElvUI",true))
    if registry then registry:NotifyChange("ElvUI") end
end
function M:InsertOptions()
    if not E.Options or not E.Options.args or E.Options.args.deathRollMate then return end
    E.Options.args.deathRollMate={type="group",name=self.displayName,order=101,childGroups="tab",args={
        overview={type="group",order=1,name=name("Overview","Áttekintés"),args={
            heading={type="description",order=1,fontSize="large",name=self.displayName.."  "..self.version},
            intro={type="description",order=2,name=name("Host-managed Death Roll with manual /roll entry, invitations, countdown and payment tracking. No automatic gold transfers.","Host által vezérelt Death Roll kézi /roll belépéssel, meghívásokkal, visszaszámlálással és elszámolással. Automatikus aranyátadás nincs.")},
            game={type="execute",order=3,name=name("Open game","Játék megnyitása"),func=function() M:ShowGame() end},
            settlement={type="execute",order=4,name=name("Settlement","Elszámolás"),func=function() M:ShowSettlement() end},
            help={type="execute",order=5,name=name("Offline guide","Offline súgó"),func=function() M:ShowHelp() end},
            language={type="select",order=6,name="Language / Nyelv",values={enUS="English",huHU="Magyar"},
                get=function() return M:Settings().language end,set=function(_,v) M:Settings().language=v;M:NotifyOptions();if M.helpFrame and M.helpFrame:IsShown() then M:ShowHelp() end end},
            status={type="description",order=7,name=function() local s=M:Stats();return L("State: ","Állapot: ")..s.state.." | "..s.participants..L(" participants"," résztvevő") end},
            migration={type="description",order=8,name=name("Upgrade: retain the DeathRollMate folder and DeathRollMateDB saved data. ElvUI is now required. Existing games are restored only on request.","Frissítés: a DeathRollMate mappanév és a DeathRollMateDB mentés megmarad. Mostantól ElvUI szükséges. Korábbi játék csak kérésre áll vissza.")},
        }},
        rules={type="group",order=2,name=name("Rules and bets","Szabályok és tétek"),args={
            active={type="description",order=0,name=name("Game rules are locked while a session is armed or active. Finish or reset before changing them.","Előkészített vagy aktív játékban a szabályok zároltak. Módosítás előtt fejezd be vagy állítsd alaphelyzetbe a játékot.")},
            mode=selectOption("gameMode","Preset","Játékmód",1,{REVERSE="Reverse",CLASSIC="Classic",ELIMINATION="Elimination",FREE="Free"}),
            rule=selectOption("oneMeans","Minimum roll","Minimum dobás",2,{WIN="Wins / Nyer",LOSE="Loses / Veszít"}),
            start=range("startRoll","Starting maximum","Kezdő maximum",3,2,1000000),
            minimum=range("minRoll","Minimum","Minimum",4,1,999999),
            betmode=selectOption("betMode","Settlement mode","Elszámolási mód",5,{POT="Pot",WINNER_TAKES="Winner takes",LOSER_PAYS="Loser pays"}),
            gold=range("betGold","Gold","Arany",6,0,100000),silver=range("betSilver","Silver","Ezüst",7,0,99),copper=range("betCopper","Copper","Réz",8,0,99),
            auto=toggle("autoJoin","Auto-join valid rollers","Érvényes dobók automatikus belépése",9,true),
            validate=toggle("validateRange","Validate exact roll range","Pontos dobástartomány ellenőrzése",10,true),
            timeout=toggle("timeoutEnabled","Turn timeout","Köridőkorlát",11,true),
            seconds=range("timeoutSeconds","Timeout seconds","Időkorlát másodpercben",12,0,300),
        }},
        communication={type="group",order=3,name=name("Communication","Kommunikáció"),args={
            enabled=toggle("commEnabled","Addon communication","Addonkommunikáció",1,true),
            sync=toggle("acceptRemoteSync","Accept remote invitations and state","Távoli meghívások és állapot fogadása",2,true),
            approval=toggle("requireJoinRequest","Host approves addon join requests","Addonbelépés jóváhagyása a hostnál",3,true),
            invite=selectOption("inviteScope","Invitation audience","Meghívottak köre",4,{TARGET="Target / Célpont",PARTY="Party",RAID="Raid"}),
            watch=selectOption("watchScope","Manual roll audience","Kézi dobások figyelése",5,{SAY="Visible / Látható",PARTY="Party",RAID="Raid",NEARBY="Nearby / Közelben"}),
            report=selectOption("reportChannel","Report channel","Hirdetési csatorna",6,{AUTO="Auto",SAY="Say",PARTY="Party",RAID="Raid",SELF="Self / Saját"}),
            announce=toggle("autoReportResult","Announce results","Eredmények hirdetése",7,true),
            note={type="description",order=8,name=name("Invitations use addon messages only. Visible /roll messages have no original chat-channel metadata; nearby filtering is reliable only for known group/target units.","A meghívó csak addonüzenet. A /roll rendszerüzenet nem tartalmaz eredeti chatcsatornát; a közelség csak ismert csoport-/célpontegységeknél ellenőrizhető.")},
        }},
        appearance={type="group",order=4,name=name("Appearance","Megjelenés"),args={
            minimap=toggle("minimapEnabled","Minimap button","Minimapgomb",1),
            countdown=toggle("showCountdown","Countdown popup","Visszaszámláló ablak",2),
            sound=toggle("soundEnabled","Sound warnings","Hangjelzések",3),
            lock=toggle("lockFrame","Lock window positions","Ablakpozíciók zárolása",4),
            scale={type="range",order=5,name=name("Window scale","Ablakméretezés"),min=0.7,max=1.5,step=0.05,
                get=function() return M:Settings().scale end,set=function(_,v) M:Settings().scale=v;if _G.DeathRollMateMainFrame then _G.DeathRollMateMainFrame:SetScale(v) end end},
            position={type="description",order=6,name=name("Drag the minimap button around the minimap. Drag game/countdown windows to position them. Main windows use the current ElvUI template and font; branding uses gold and blue.","A minimapgomb húzható a minimap körül. A játék- és visszaszámláló ablak húzással helyezhető el. Az ablakok az aktuális ElvUI-sablont és betűtípust, a márkajelzés arany-kék színeket használ.")},
        }},
        diagnostics={type="group",order=5,name=name("Diagnostics","Diagnosztika"),args={
            version={type="execute",order=1,name=name("Check peer versions","Partnerek verzióellenőrzése"),func=function() M:CheckVersions() end},
            memory={type="execute",order=2,name=name("Measure memory","Memória mérése"),func=function() M:ReportMemory() end},
            limits={type="description",order=3,name=name("Bounded state: 50 participants, 50 history rows, 120 audit entries, 50 remote version peers. Timer redraw updates only the countdown; idle has no timer OnUpdate.","Korlátok: 50 résztvevő, 50 előzménysor, 120 auditesemény, 50 távoli verziópartner. A timer csak a visszaszámlálót frissíti; üresjáratban nincs timer OnUpdate.")},
            restore={type="execute",order=4,name=name("Restore saved session","Mentett játék visszaállítása"),disabled=readonly,func=function() M:RestoreSession() end},
        }},
    }}
end
function M:OpenOptions()
    if InCombatLockdown and InCombatLockdown() then
        E:Print(L("Leave combat before opening ElvUI options.","Az ElvUI-beállításokat harcon kívül nyisd meg."));return
    end
    if E.ToggleOptionsUI then E:ToggleOptionsUI("deathRollMate") end
    self:InsertOptions()
    local dialog=E.Libs and E.Libs.AceConfigDialog or (LibStub and LibStub("AceConfigDialog-3.0-ElvUI",true))
    if dialog and dialog.SelectGroup then dialog:SelectGroup("ElvUI","deathRollMate") end
end
local HELP_EN=[=[|cffd7b56dQuick start|r
1. /dr config: choose preset, start maximum, timeout and bet before a game.
2. /dr new 1000: you become host and the game waits for its first valid roll. No countdown starts merely from accepting an invite.
3. Invite sends an addon invitation to the selected target/party/raid audience. The receiver must accept and the host may approve entry. Players without the addon can join through a valid /roll while entry is open.
4. Roll uses the expected range; each accepted result becomes the next maximum. With two or more participants, the next named player must roll. Lock prevents new entrants.

|cff76b8e7Modes|r
Reverse: minimum wins. Classic: minimum loses. Elimination: minimum eliminates that player; the remaining players restart at the initial maximum until one remains. Free: no turn timeout. Presets set their documented defaults; the minimum rule and settlement mode can be customized before starting.

|cffd7b56dTimeout and synchronization|r
The host owns the game. A follower displays the countdown but waits for the host to confirm a timeout/result. A duplicate TURN does not extend a running timer. START announcements cannot replace a local game. Ignored invitations change no local settings. Only messages from the accepted host and exact game ID can update a remote session.

|cff76b8e7Bets and settlement|r
Pot/winner settlement lists each other active player's contribution to the winner. Loser-pays lists each active recipient. Elimination accumulates obligations across eliminations. No gold is traded automatically. /dr settlement opens a scrollable list; paid checks and session settings are retained in the session snapshot.

|cffd7b56dControls and recovery|r
/dr or /deathroll: game. /dr config: ElvUI options. /dr help: this guide.
/dr invite, /dr join, /dr roll, /dr lock, /dr reset.
/dr restore: explicit saved-session recovery; a local active timer restarts with a full turn. Remote restoration waits for the host. /dr discard: discard the stored recovery snapshot.
/dr audit: last audit messages. /dr versions: request peer versions.
Host-only recovery: /dr add NAME, /dr remove NAME, /dr out NAME, /dr next NAME, /dr correct MAX. These change the game, so use them deliberately. The test commands are diagnostic game mutations, not isolated simulations.

|cff76b8e7Appearance and limits|r
Left-click minimap: game. Right-click: ElvUI. Drag: minimap position. The main/countdown windows drag unless locked. The minimap icon retains a built-in fallback.
The 3.3.5a client exposes /roll through CHAT_MSG_SYSTEM without reliable original channel metadata. Nearby filtering depends on known unit tokens. Offline tests cannot verify the live renderer or actual raid transport.]=]
local HELP_HU=[=[|cffd7b56dGyors kezdés|r
1. /dr config: játék előtt válassz módot, maximumot, időkorlátot és tétet.
2. /dr new 1000: te leszel a host; az első érvényes dobásig nincs visszaszámlálás. A meghívó elfogadása önmagában sem indít timert.
3. Az Invite addonmeghívót küld a célpontnak/partynak/raidnek. A fogadó elfogadja, a host jóváhagyhatja a belépést. Addon nélkül is be lehet lépni megfelelő /roll dobással, amíg nyitott a belépés.
4. A Roll az elvárt tartományban dob; az elfogadott eredmény lesz a következő maximum. Legalább két résztvevőnél a kiírt következő játékos dob. A Lock lezárja az új belépést.

|cff76b8e7Módok|r
Reverse: a minimum nyer. Classic: a minimum veszít. Elimination: a minimum kiesést jelent; a többiek a kezdő maximumról folytatják, amíg egy marad. Free: nincs köridőkorlát. A módok alapértékeket állítanak; játék előtt a minimum szabálya és az elszámolási mód külön módosítható.

|cffd7b56dIdőzítés és szinkron|r
A host kezeli az állapotot. A távoli játékos visszaszámlálót lát, de az időtúllépésről és eredményről a host dönt. Az ismételt TURN nem hosszabbít aktív timert. START nem írhat felül helyi játékot. A figyelmen kívül hagyott meghívó semmit nem állít át. Távoli állapot csak az elfogadott hosttól, azonos játékazonosítóval fogadható.

|cff76b8e7Tét és elszámolás|r
Pot/winner esetén a többi aktív játékos nyerteshez tartozó befizetése látható. Loser-pays esetén az aktív címzettek külön szerepelnek. Elimination alatt a kiesések tartozásai összeadódnak. Aranyat az addon nem ad át. /dr settlement: görgethető lista, fizetett jelölések. A játék mentése tartalmazza a beállításokat és az elszámolást is.

|cffd7b56dKezelés és helyreállítás|r
/dr vagy /deathroll: játék. /dr config: ElvUI-beállítások. /dr help: súgó.
/dr invite, /dr join, /dr roll, /dr lock, /dr reset.
/dr restore: mentett játék visszaállítása kérésre. Helyi aktív játéknál új, teljes köridő indul; távoli játéknál a host üzenetére vár. /dr discard: a tárolt visszaállítási pont eldobása.
/dr audit: utolsó naplóbejegyzések. /dr versions: partnerverziók lekérése.
Host helyreállítás: /dr add NÉV, /dr remove NÉV, /dr out NÉV, /dr next NÉV, /dr correct MAX. Ezek valóban módosítják a játékot. A test parancsok is módosítanak, nem elkülönített szimulációk.

|cff76b8e7Megjelenés és korlátok|r
Minimap: bal kattintás játék, jobb kattintás ElvUI, húzás pozíció. A játék és timer ablaka zárolás nélkül húzható. Az ikonnak beépített tartalék textúrája is van.
A 3.3.5a /roll CHAT_MSG_SYSTEM esemény, megbízható eredeti chatcsatorna nélkül. A közelségszűrés ismert unit tokenekre támaszkodik. Az offline próba nem igazolja a játékbeli renderelést vagy az élő raidkommunikációt.]=]
function M:ShowHelp()
    if not self.helpFrame then
        local frame=CreateFrame("Frame","MortoizeDeathRollMateHelp",UIParent)
        frame:SetSize(640,530);frame:SetPoint("CENTER");frame:SetClampedToScreen(true)
        frame:SetMovable(true);frame:EnableMouse(true);frame:RegisterForDrag("LeftButton")
        frame:SetScript("OnDragStart",function(f) f:StartMoving() end)
        frame:SetScript("OnDragStop",function(f) f:StopMovingOrSizing() end)
        frame:SetTemplate("Transparent")
        local title=frame:CreateFontString(nil,"OVERLAY","GameFontNormal")
        title:SetPoint("TOPLEFT",18,-16);title:SetText(self.displayName)
        local close=CreateFrame("Button",nil,frame,"UIPanelCloseButton")
        close:SetPoint("TOPRIGHT",-4,-4)
        local skins=E:GetModule("Skins",true)
        if skins and skins.HandleCloseButton then skins:HandleCloseButton(close) end
        close:SetScript("OnClick",function() frame:Hide() end)
        local scroll=CreateFrame("ScrollFrame","MortoizeDeathRollMateHelpScroll",frame,"UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT",18,-48);scroll:SetSize(580,460)
        local content=CreateFrame("Frame",nil,scroll);content:SetWidth(552)
        local text=content:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        text:SetPoint("TOPLEFT");text:SetWidth(548);text:SetJustifyH("LEFT");text:SetJustifyV("TOP")
        if E.media and E.media.normFont then text:SetFont(E.media.normFont,12,"") end
        scroll:SetScrollChild(content)
        self.helpFrame,self.helpText,self.helpContent=frame,text,content
        if UISpecialFrames then table.insert(UISpecialFrames,"MortoizeDeathRollMateHelp") end
    end
    self.helpText:SetText(L(HELP_EN,HELP_HU))
    self.helpContent:SetHeight(self.helpText:GetStringHeight()+20)
    self.helpFrame:Show()
end
function M:ReportMemory()
    if UpdateAddOnMemoryUsage then UpdateAddOnMemoryUsage() end
    local kb=GetAddOnMemoryUsage and GetAddOnMemoryUsage("DeathRollMate") or 0
    local s=self:Stats()
    E:Print(self.displayName..": "..string.format("%.1f KiB; %d participants; %d history; %d audit",kb,s.participants,s.history,s.audit))
end
local plugin=LibStub and LibStub("LibElvUIPlugin-1.0",true)
if plugin then plugin:RegisterPlugin("DeathRollMate",function() M:InsertOptions() end) end
local loader=CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent",function(_,_,addon) if addon=="ElvUI_OptionsUI" then M:InsertOptions() end end)
if IsAddOnLoaded and IsAddOnLoaded("ElvUI_OptionsUI") then M:InsertOptions() end
E:RegisterModule("DeathRollMate",function() M:Initialize() end)
