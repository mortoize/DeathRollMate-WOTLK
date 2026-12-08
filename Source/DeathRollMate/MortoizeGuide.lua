-- Generated help index. Body strings are in the optional documentation addon.
local L=_G["DeathRollMate_DocumentationLocale"]
L.guide={order={"installation","quick","modes","joining","payments","recovery","commands","localization"},locales={}}
L.guideDataAddon="DeathRollMate_Documentation"
L.guideState="not-ready"
function L:EnsureGuide()
 if self.guideDataReady then self.guideState="ready";return true end
 if self.guideState=="loading"or self.guideState=="error"then return false end
 if InCombatLockdown and InCombatLockdown()then return false end
 self.guideState="loading"
 local ok,reason
 if LoadAddOn then
  local success,value,err=pcall(LoadAddOn,self.guideDataAddon)
  ok=success and value;reason=success and err or value
 end
 if ok and self.guideDataReady then self.guideState="ready";self.guideError=nil;return true end
 self.guideState="error";self.guideError=tostring(reason or"MISSING");return false
end
local function page(code,id,title)
 return setmetatable({title=title},{__index=function(t,key)
  if key~="text"then return end
  if not L:EnsureGuide()then
   return (L.TextID and L:TextID("HELP")or"Help")..": "..L.guideDataAddon.." ("..tostring(L.guideError or"combat")..")"
  end
  local selected=L.guideBodies[code]or{}
  local value=selected[id]or(L.guideBodies.enUS or{})[id]or""
  rawset(t,"text",value);return value
 end})
end
L.guide.locales["enUS"]={
 ["installation"]=page("enUS","installation","Installation and updates"),
 ["quick"]=page("enUS","quick","Quick start"),
 ["modes"]=page("enUS","modes","Game modes"),
 ["joining"]=page("enUS","joining","Invitations and joining"),
 ["payments"]=page("enUS","payments","Settlement"),
 ["recovery"]=page("enUS","recovery","Restoring a game"),
 ["commands"]=page("enUS","commands","Commands"),
 ["localization"]=page("enUS","localization","Languages and the EC guide"),
}
L.guide.locales["huHU"]={
 ["installation"]=page("huHU","installation","Telepítés és frissítés"),
 ["quick"]=page("huHU","quick","Gyorskezdés"),
 ["modes"]=page("huHU","modes","Játékmódok"),
 ["joining"]=page("huHU","joining","Meghívás és belépés"),
 ["payments"]=page("huHU","payments","Elszámolás"),
 ["recovery"]=page("huHU","recovery","Visszaállítás"),
 ["commands"]=page("huHU","commands","Parancsok"),
 ["localization"]=page("huHU","localization","Nyelvek és az EC súgó"),
}
L.guide.locales["deDE"]={
 ["installation"]=page("deDE","installation","Installation und Aktualisierungen"),
 ["quick"]=page("deDE","quick","Schnellstart"),
 ["modes"]=page("deDE","modes","Spielmodi"),
 ["joining"]=page("deDE","joining","Einladungen und Beitritt"),
 ["payments"]=page("deDE","payments","Abrechnung"),
 ["recovery"]=page("deDE","recovery","Wiederherstellung eines Spiels"),
 ["commands"]=page("deDE","commands","Befehle"),
 ["localization"]=page("deDE","localization","Sprachen und der EG-Leitfaden"),
}
L.guide.locales["frFR"]={
 ["installation"]=page("frFR","installation","Installation et mises à jour"),
 ["quick"]=page("frFR","quick","Démarrage rapide"),
 ["modes"]=page("frFR","modes","Modes de jeu"),
 ["joining"]=page("frFR","joining","Invitations et adhésion"),
 ["payments"]=page("frFR","payments","Règlement"),
 ["recovery"]=page("frFR","recovery","Restaurer un jeu"),
 ["commands"]=page("frFR","commands","Commandes"),
 ["localization"]=page("frFR","localization","Les langues et le guide de la CE"),
}
L.guide.locales["esES"]={
 ["installation"]=page("esES","installation","Instalación y actualizaciones"),
 ["quick"]=page("esES","quick","Inicio rápido"),
 ["modes"]=page("esES","modes","Modos de juego"),
 ["joining"]=page("esES","joining","Invitaciones y afiliación"),
 ["payments"]=page("esES","payments","Asentamientos"),
 ["recovery"]=page("esES","recovery","Restaurar un juego"),
 ["commands"]=page("esES","commands","Comandos"),
 ["localization"]=page("esES","localization","Idiomas y guía de la CE"),
}
L.guide.locales["esMX"]={
 ["installation"]=page("esMX","installation","Instalación y actualizaciones"),
 ["quick"]=page("esMX","quick","Inicio rápido"),
 ["modes"]=page("esMX","modes","Modos de juego"),
 ["joining"]=page("esMX","joining","Invitaciones y afiliación"),
 ["payments"]=page("esMX","payments","Asentamientos"),
 ["recovery"]=page("esMX","recovery","Restaurar un juego"),
 ["commands"]=page("esMX","commands","Comandos"),
 ["localization"]=page("esMX","localization","Idiomas y guía de la CE"),
}
L.guide.locales["ruRU"]={
 ["installation"]=page("ruRU","installation","Установка и обновления"),
 ["quick"]=page("ruRU","quick","Быстрый старт"),
 ["modes"]=page("ruRU","modes","Режимы игры"),
 ["joining"]=page("ruRU","joining","Приглашения и присоединение"),
 ["payments"]=page("ruRU","payments","Урегулирование"),
 ["recovery"]=page("ruRU","recovery","Восстановление игры"),
 ["commands"]=page("ruRU","commands","Командование"),
 ["localization"]=page("ruRU","localization","Языки и руководство ЕС"),
}
L.guide.locales["koKR"]={
 ["installation"]=page("koKR","installation","설치 및 업데이트"),
 ["quick"]=page("koKR","quick","빠른 시작"),
 ["modes"]=page("koKR","modes","게임 모드"),
 ["joining"]=page("koKR","joining","초대 및 가입"),
 ["payments"]=page("koKR","payments","결제하기"),
 ["recovery"]=page("koKR","recovery","게임 복원"),
 ["commands"]=page("koKR","commands","의 명령"),
 ["localization"]=page("koKR","localization","언어 및 EC 가이드"),
}
L.guide.locales["zhCN"]={
 ["installation"]=page("zhCN","installation","安装和更新"),
 ["quick"]=page("zhCN","quick","快速启动"),
 ["modes"]=page("zhCN","modes","游戏模式"),
 ["joining"]=page("zhCN","joining","邀请和加入"),
 ["payments"]=page("zhCN","payments","结算"),
 ["recovery"]=page("zhCN","recovery","恢复游戏"),
 ["commands"]=page("zhCN","commands","图标"),
 ["localization"]=page("zhCN","localization","语文和欧共体指南"),
}
L.guide.locales["zhTW"]={
 ["installation"]=page("zhTW","installation","安裝和更新"),
 ["quick"]=page("zhTW","quick","快速啟動"),
 ["modes"]=page("zhTW","modes","遊戲模式"),
 ["joining"]=page("zhTW","joining","邀請和加入"),
 ["payments"]=page("zhTW","payments","結算"),
 ["recovery"]=page("zhTW","recovery","恢復遊戲"),
 ["commands"]=page("zhTW","commands","圖示"),
 ["localization"]=page("zhTW","localization","語文和歐共體指南"),
}
