-- MiniDock : range les boutons de la minimap dans un seul panneau
-- Chaque bouton a un état : "dock" (dans le panneau), "minimap" (laissé dehors) ou "hidden" (caché)
local ADDON, ns = ...
local L = ns.L
local D = {}
ns.D = D
_G.MiniDock = D

D.buttons = {}   -- nom -> bouton détecté
D.orig = {}      -- nom -> état d'origine sauvegardé avant capture
D.hooked = {}    -- nom -> hooks déjà posés

local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffffd25aMiniDock|r: " .. msg) end
D.Print = Print

-- Méthodes « réelles », prises sur un cadre témoin (partagées par tous les widgets)
local probe = CreateFrame("Button")
local RealSetPoint, RealClearAllPoints, RealSetParent = probe.SetPoint, probe.ClearAllPoints, probe.SetParent
D.RealSetPoint, D.RealClearAllPoints = RealSetPoint, RealClearAllPoints
local function noop() end

---------------------------------------------------------------------------
-- Détection
---------------------------------------------------------------------------
-- éléments de la minimap qui ne sont PAS des raccourcis d'addons
local IGNORE = {
    "^Minimap", "^MiniMap", "^GameTime", "^TimeManager", "^QueueStatus", "^GatherMate", "^HandyNotes",
    "^HereBeDragons", "^TomTom", "^GuildInstanceDifficulty", "^ExpansionLanding", "^AddonCompartment",
    "^MiniDock", "^Garrison", "^QuestieFrame", "^Questie_", "Pin%d*$", "^ZygorGuidesViewerPointer",
    "Node%d+$", "Marker%d+$",
}
-- addons de carte (Forever surtout) : leurs marqueurs sont posés sur la minimap et ne sont pas des raccourcis.
-- On ignore leurs cadres, SAUF ceux dont le nom contient « button » (leur vrai bouton reste détecté).
local MAP_ADDONS = { "^GatherLite", "^RareNet", "^QuestForever", "^ForeverUI.*[Gg]ather", "^Gatherer", "^Routes" }

-- taille lisible : sur Retail 12.x, certaines lectures renvoient une valeur « secrète » inutilisable
local function SafeSize(f)
    local ok, w, h = pcall(f.GetSize, f)
    if not ok or w == nil or h == nil then return nil end
    if issecretvalue and (issecretvalue(w) or issecretvalue(h)) then return nil end
    if type(w) ~= "number" or type(h) ~= "number" then return nil end
    return w, h
end

function D:IsCandidate(f)
    if not f or (f.IsForbidden and f:IsForbidden()) then return false end
    local name = f.GetName and f:GetName()
    if not name or self.buttons[name] then return false end
    if name:find("^LibDBIcon10_") then return true end
    for _, pat in ipairs(IGNORE) do
        if name:find(pat) then return false end
    end
    local lower = name:lower()
    if not lower:find("button") then
        for _, pat in ipairs(MAP_ADDONS) do
            if name:find(pat) then return false end
        end
    end
    if f.IsProtected and f:IsProtected() then return false end
    if not (f:IsObjectType("Button") or lower:find("button")) then return false end
    local w, h = SafeSize(f)
    if not w or w < 14 or w > 48 or h < 14 or h > 48 then return false end
    return true
end

function D:Scan()
    local found = 0
    for _, parent in ipairs({ Minimap, MinimapBackdrop, MinimapCluster }) do
        if parent and parent.GetChildren then
            for _, child in ipairs({ parent:GetChildren() }) do
                if self:IsCandidate(child) then
                    self:Register(child:GetName(), child)
                    found = found + 1
                end
            end
        end
    end
    -- boutons LibDBIcon (même s'ils ont été déplacés ailleurs)
    local lib = LibStub and LibStub("LibDBIcon-1.0", true)
    if lib and lib.objects then
        for _, b in pairs(lib.objects) do
            if self:IsCandidate(b) then
                self:Register(b:GetName(), b)
                found = found + 1
            end
        end
    end
    if found > 0 then self:Layout() end
    return found
end

-- Joli nom : "LibDBIcon10_Bagnon" -> "Bagnon", "DBMMinimapButton" -> "DBM"
function D:PrettyName(name)
    local n = name:gsub("^LibDBIcon10_", "")
    n = n:gsub("[_%-]?[Mm]ini[Mm]ap[_%-]?[Bb]utton.*$", ""):gsub("[_%-]?[Bb]utton$", ""):gsub("[_%-]?[Mm]ini[Mm]ap$", "")
    if n == "" then n = name end
    return n
end

-- Icône du bouton (pour la liste des options)
function D:IconOf(b)
    local known = self:SkinIcon(b:GetName())
    if known then return known end
    local icon = b.icon or b.Icon or (b:GetName() and _G[b:GetName() .. "Icon"])
    if icon and icon.GetTexture and icon:GetTexture() then return icon end
    for _, r in ipairs({ b:GetRegions() }) do
        if r.IsObjectType and r:IsObjectType("Texture") and r:GetDrawLayer() == "ARTWORK" and r:GetTexture() then
            return r
        end
    end
end

---------------------------------------------------------------------------
-- Capture / libération
---------------------------------------------------------------------------
function D:State(name)
    return self.db.buttons[name] or "dock"
end

function D:Register(name, b)
    self.buttons[name] = b
    if not self.hooked[name] then
        self.hooked[name] = true
        -- un bouton « caché » le reste même si son addon le réaffiche
        hooksecurefunc(b, "Show", function(btn)
            if D:State(name) == "hidden" then btn:Hide() end
        end)
        b:HookScript("OnShow", function() D:QueueLayout() end)
        b:HookScript("OnHide", function() D:QueueLayout() end)
        b:HookScript("OnClick", function()
            if D:State(name) == "dock" and D.db.settings.closeOnClick and D.panel and D.panel:IsShown() then
                D:ClosePanel(true)
            end
        end)
    end
    self:Apply(name)
end

function D:Capture(name)
    local b = self.buttons[name]
    if not b or self.orig[name] then return end
    local o = { parent = b:GetParent(), points = {}, strata = b:GetFrameStrata(), level = b:GetFrameLevel(),
        dragStart = b:GetScript("OnDragStart"), dragStop = b:GetScript("OnDragStop") }
    for i = 1, (b:GetNumPoints() or 0) do o.points[i] = { b:GetPoint(i) } end
    -- LibDBIcon récent verrouille la couche d'affichage : sans ça le bouton reste DERRIÈRE le panneau
    o.fixedStrata = b.HasFixedFrameStrata and b:HasFixedFrameStrata() or false
    o.fixedLevel = b.HasFixedFrameLevel and b:HasFixedFrameLevel() or false
    o.alpha = b:GetAlpha()
    self.orig[name] = o
    if b.SetFixedFrameStrata then b:SetFixedFrameStrata(false) end
    if b.SetFixedFrameLevel then b:SetFixedFrameLevel(false) end
    RealSetParent(b, self.content)
    b:SetFrameStrata(self.panel:GetFrameStrata())
    b:SetFrameLevel(self.content:GetFrameLevel() + 2)
    b:SetAlpha(1)
    -- l'addon ne peut plus le replacer sur la minimap pendant qu'il est dans le dock
    b.SetPoint, b.ClearAllPoints, b.SetParent = noop, noop, noop
    b:SetScript("OnDragStart", nil)
    b:SetScript("OnDragStop", nil)
end

function D:Release(name)
    local b, o = self.buttons[name], self.orig[name]
    if not b or not o then return end
    if self.dragging == name then self:StopDrag() end
    self:Unskin(name)                                           -- aspect d'origine : la minimap ne change pas
    b.SetPoint, b.ClearAllPoints, b.SetParent = nil, nil, nil   -- retour aux vraies méthodes
    RealSetParent(b, o.parent)
    b:SetFrameStrata(o.strata)
    b:SetFrameLevel(o.level)
    if b.SetFixedFrameStrata then b:SetFixedFrameStrata(o.fixedStrata) end
    if b.SetFixedFrameLevel then b:SetFixedFrameLevel(o.fixedLevel) end
    if o.alpha then b:SetAlpha(o.alpha) end
    RealClearAllPoints(b)
    for _, pt in ipairs(o.points) do RealSetPoint(b, unpack(pt)) end
    if not o.dragStart then b:RegisterForDrag() end              -- il n'était pas déplaçable : il ne l'est plus
    b:SetScript("OnDragStart", o.dragStart)
    b:SetScript("OnDragStop", o.dragStop)
    self.orig[name] = nil
end

function D:Apply(name)
    local b = self.buttons[name]
    if not b then return end
    local state = self:State(name)
    if state == "minimap" then
        self:Release(name)
        b:Show()
    else
        self:Capture(name)
        if state == "hidden" then b:Hide() else b:Show() end
    end
    self:QueueLayout()
end

function D:SetState(name, state)
    self.db.buttons[name] = state
    self:Apply(name)
end

-- Liste triée des boutons détectés
function D:List()
    local list = {}
    for name in pairs(self.buttons) do list[#list + 1] = name end
    table.sort(list, function(a, b) return D:PrettyName(a):lower() < D:PrettyName(b):lower() end)
    return list
end

function D:Counts()
    local c = { dock = 0, minimap = 0, hidden = 0 }
    for name in pairs(self.buttons) do
        local s = self:State(name)
        c[s] = c[s] + 1
    end
    return c
end

---------------------------------------------------------------------------
-- Disposition en grille
---------------------------------------------------------------------------
local pending = false
function D:QueueLayout()
    if pending then return end
    pending = true
    C_Timer.After(0, function() pending = false; D:Layout() end)
end

function D:Layout()
    if not self.content then return end
    local cols = self.db.settings.columns or 5
    local slot = self:IconSize() + self.GAP
    local visible, plain = {}, {}
    local names = {}
    for _, name in ipairs(self:Ordered()) do
        local b = self.buttons[name]
        if self:State(name) == "dock" and b:IsShown() then
            visible[#visible + 1] = b
            names[#visible] = name
            self:MakeDraggable(name)
            -- case visible : bouton sans icône trouvée (laissé tel quel), ou place de l'icône qu'on déplace
            plain[#visible] = not self:Skin(name) or name == self.dragging
        end
    end
    self.shownNames = names
    for i, b in ipairs(visible) do
        local dragged = names[i] == self.dragging      -- elle suit la souris (Order.lua), au-dessus des autres
        local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
        -- par sécurité : couche + opacité (certains addons font disparaître leur bouton en fondu)
        b:SetFrameStrata(self.panel:GetFrameStrata())
        b:SetFrameLevel(self.content:GetFrameLevel() + (dragged and 20 or 2))
        b:SetAlpha(1)
        if not dragged then
            RealClearAllPoints(b)
            RealSetPoint(b, "CENTER", self.content, "TOPLEFT", slot * col + slot / 2, -(slot * row + slot / 2))
        end
    end
    self.visibleCount = #visible
    if self.OnLayout then self:OnLayout(#visible, cols, plain) end
end

---------------------------------------------------------------------------
-- Démarrage
---------------------------------------------------------------------------
local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" and name == ADDON then
        MiniDockDB = MiniDockDB or {}
        local db = MiniDockDB
        db.buttons = db.buttons or {}
        db.settings = db.settings or {}
        db.order = db.order or {}
        local s = db.settings
        if s.columns == nil then s.columns = 5 end
        if s.iconSize == nil then s.iconSize = 36 end
        if s.hover == nil then s.hover = false end
        if s.closeOnClick == nil then s.closeOnClick = false end
        if s.fadeButton == nil then s.fadeButton = false end    -- bouton invisible tant que la souris n'est pas sur la minimap
        if s.autoClose == nil then s.autoClose = false end      -- dock ouvert au clic : se referme 5 s après le départ de la souris
        if s.angle == nil then s.angle = 225 end
        if s.lang == nil then s.lang = "auto" end
        ns.SetLanguage(s.lang)
        D.db = db
    elseif event == "PLAYER_LOGIN" then
        D:CreateUI()
        -- les addons créent leurs boutons à des moments différents : plusieurs passes
        D:Scan()
        for _, delay in ipairs({ 1, 4, 10, 25 }) do C_Timer.After(delay, function() D:Scan() end) end
        f:RegisterEvent("ADDON_LOADED")
        local lib = LibStub and LibStub("LibDBIcon-1.0", true)
        if lib and lib.RegisterCallback then
            lib.RegisterCallback(D, "LibDBIcon_IconCreated", function() C_Timer.After(0.1, function() D:Scan() end) end)
        end
    elseif event == "ADDON_LOADED" and D.content then
        C_Timer.After(1, function() D:Scan() end)   -- addon chargé à la demande
    end
end)

SLASH_MINIDOCK1 = "/dock"
SLASH_MINIDOCK2 = "/minidock"
SlashCmdList.MINIDOCK = function(msg)
    msg = (msg or ""):lower()
    local cmd, arg = msg:match("^(%S*)%s*(.-)$")
    if cmd == "options" or cmd == "config" then
        D:ToggleOptions()
    elseif cmd == "scan" then
        Print(string.format(L["%d nouveau(x) bouton(s) trouvé(s)."], D:Scan()))
    elseif (cmd == "size" or cmd == "taille") and tonumber(arg) then
        D:SetIconSize(tonumber(arg))
        D:RefreshOptions()
        Print(string.format(L["Taille des icônes : %d"], D:IconSize()))
    elseif cmd == "sort" or cmd == "tri" then
        D:ResetOrder()
        Print(L["Icônes du dock remises par ordre alphabétique."])
    elseif cmd == "lang" then
        if arg == "auto" or arg == "fr" or arg == "en" then
            D.db.settings.lang = arg
            Print(string.format(L["Langue : %s. Tape /reload pour l'appliquer."], arg))
        else
            Print(string.format(L["Langue actuelle : %s. Choix : /dock lang auto, fr ou en."], D.db.settings.lang))
        end
    elseif cmd == "fade" then
        D.db.settings.fadeButton = not D.db.settings.fadeButton
        D:UpdateButtonFade()
        D:RefreshOptions()
        Print(D.db.settings.fadeButton and L["Bouton discret : activé."] or L["Bouton discret : désactivé."])
    elseif cmd == "help" or cmd == "?" then
        Print(L["Commandes : /dock (dock), /dock options, /dock scan, /dock size 24-56, /dock sort, /dock fade, /dock lang auto|fr|en"])
    else
        D:TogglePanel()
    end
end
