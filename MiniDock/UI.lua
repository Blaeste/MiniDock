-- MiniDock : bouton sur la minimap, panneau des raccourcis, fenêtre d'options (surfaces du jeu : Theme.lua)
local ADDON, ns = ...
local D = ns.D
local L = ns.L

local LOGO = "Interface\\AddOns\\MiniDock\\Logo"
local LOGO_ROUND = LOGO .. "Round"   -- LogoRound.tga : version ronde, pour le bouton minimap

local Kit = ns.Kit
local C = Kit.C
local FONT = Kit.FONT

local function Muted(parent, size) return Kit.Text(parent, size or 11, C.mut[1], C.mut[2], C.mut[3]) end
-- infobulle d'un mot sur un bouton ; à appeler avant Kit.Glow ou par HookScript
local function Tip(b, text)
    b:HookScript("OnEnter", function(s)
        GameTooltip:SetOwner(s, "ANCHOR_TOP")
        GameTooltip:AddLine(text)
        GameTooltip:Show()
    end)
    b:HookScript("OnLeave", function() GameTooltip:Hide() end)
end
-- titre de section : or du jeu, filet qui s'efface vers la droite
local function Section(parent, text, x, y, width)
    local fs = Kit.Title(parent, 12)
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetText(text)
    local line = Kit.Rule(parent)
    line:SetPoint("TOPLEFT", x, y - 16)
    line:SetWidth(width)
    return fs
end

---------------------------------------------------------------------------
-- Bouton MiniDock sur la minimap
---------------------------------------------------------------------------
local function PositionButton(b)
    local a = math.rad(D.db.settings.angle or 225)
    local r = (Minimap:GetWidth() / 2) + 10
    b:ClearAllPoints()
    b:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

function D:CreateMinimapButton()
    local b = CreateFrame("Button", "MiniDockButton", Minimap)
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(9)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(LOGO_ROUND)
    icon:SetSize(21, 21)
    icon:SetPoint("TOPLEFT", 6, -5)
    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    -- petit compteur
    b.count = b:CreateFontString(nil, "OVERLAY")
    b.count:SetFont(FONT, 10, "OUTLINE")
    b.count:SetPoint("BOTTOMRIGHT", -2, 3)
    b.count:SetTextColor(unpack(C.gold))

    b:SetScript("OnClick", function(_, btn)
        if btn == "RightButton" then D:ToggleOptions() else D:TogglePanel() end
    end)
    b:SetScript("OnDragStart", function(s)
        s:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            D.db.settings.angle = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
            PositionButton(s)
        end)
    end)
    b:SetScript("OnDragStop", function(s) s:SetScript("OnUpdate", nil) end)
    b:SetScript("OnEnter", function(s)
        if D.db.settings.hover and not D.suppressHover and not D.panel:IsShown() then D:OpenPanel(false) end
        local c = D:Counts()
        GameTooltip:SetOwner(s, "ANCHOR_LEFT")
        GameTooltip:AddLine("|T" .. LOGO .. ":16|t MiniDock")
        GameTooltip:AddLine(string.format(L["%d dans le dock  ·  %d sur la minimap  ·  %d cachés"], c.dock, c.minimap, c.hidden), 1, 1, 1)
        GameTooltip:AddLine(L["Clic gauche : ouvrir le dock"], 0.8, 0.8, 0.8)
        GameTooltip:AddLine(L["Clic droit : options"], 0.8, 0.8, 0.8)
        GameTooltip:AddLine(L["Glisser : déplacer"], 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function()
        GameTooltip:Hide()
        D.suppressHover = false      -- la souris est partie : le survol peut de nouveau ouvrir
    end)
    PositionButton(b)
    self.mmButton = b

    -- bouton discret : invisible tant que la souris n'est pas sur la minimap (il reste cliquable)
    local watch, acc = CreateFrame("Frame"), 0
    watch:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < 0.05 then return end
        local target = D:ButtonAlphaTarget()
        local a = b:GetAlpha()
        if a ~= target then
            local step = acc * 5          -- environ 0,2 s pour apparaître ou disparaître
            b:SetAlpha(target > a and math.min(target, a + step) or math.max(target, a - step))
        end
        acc = 0
    end)
end

function D:ButtonAlphaTarget()
    local b = self.mmButton
    if not self.db.settings.fadeButton then return 1 end
    if b:IsMouseOver() or Minimap:IsMouseOver() or b:GetScript("OnUpdate")    -- en cours de déplacement
        or (self.panel and self.panel:IsShown()) or (self.options and self.options:IsShown()) then
        return 1
    end
    return 0
end

function D:UpdateButtonFade()
    if self.mmButton then self.mmButton:SetAlpha(self:ButtonAlphaTarget()) end
end

---------------------------------------------------------------------------
-- Panneau du dock
---------------------------------------------------------------------------
function D:CreatePanel()
    local p = CreateFrame("Frame", "MiniDockPanel", UIParent)
    p:SetFrameStrata("DIALOG")
    p:SetClampedToScreen(true)
    p:EnableMouse(true)
    p:Hide()
    tinsert(UISpecialFrames, "MiniDockPanel")
    local frame, title = Kit.Window(p, L["Raccourcis"])
    self.panelTitle = title
    local close = Kit.Close(frame, 22)
    close:SetPoint("TOPRIGHT", 1, 1)
    close:SetScript("OnClick", function() D:ClosePanel(false) end)
    local gear = Kit.Gear(frame, 17)
    gear:SetPoint("RIGHT", close, "LEFT", -2, -1)
    gear:SetScript("OnClick", function() D:ToggleOptions() end)
    Tip(gear, "Options")

    local well = Kit.Panel(CreateFrame("Frame", nil, p))
    well:SetPoint("TOPLEFT", 8, -27)
    well:SetPoint("BOTTOMRIGHT", -8, 9)
    local content = CreateFrame("Frame", nil, well)
    content:SetPoint("CENTER")
    self.content = content
    self.panel = p
    p.empty = Muted(well)
    p.empty:SetPoint("CENTER")
    p.empty:SetWordWrap(true)
    p.empty:SetText(L["Aucun bouton dans le dock.\nClic droit sur le bouton MiniDock\npour choisir quoi ranger."])

    -- fond des cases (dessiné derrière les boutons)
    self.slots = {}

    -- fermeture automatique quand la souris s'en va :
    -- ouvert au survol -> 0,8 s ; ouvert au clic -> 5 s si « Refermer seul » est coché, sinon il reste ouvert
    local away = 0
    p:SetScript("OnUpdate", function(_, elapsed)
        local s = D.db.settings
        if D.dragging then return end
        local limit
        if D.pinned then
            if s.autoClose and not D.preview then limit = 5 end   -- aperçu ouvert par les options : reste ouvert
        elseif s.hover then
            limit = 0.8
        end
        if not limit then away = 0; return end
        if p:IsMouseOver() or (D.mmButton and D.mmButton:IsMouseOver()) then   -- MouseIsOver() n'existe plus sur ce client
            away = 0
        else
            away = away + elapsed
            if away > limit then away = 0; D:ClosePanel(false) end
        end
    end)
    p:SetScript("OnHide", function() D:StopDrag(); D.pinned = false; D.preview = false; away = 0 end)
end

function D:OnLayout(n, cols, plain)
    local slot = self:IconSize() + self.GAP
    local usedCols = math.max(1, math.min(cols, n))
    local rows = math.max(1, math.ceil(n / cols))
    for i = 1, math.max(n, #self.slots) do
        local s = self.slots[i]
        if i <= n then
            if not s then
                s = self.content:CreateTexture(nil, "ARTWORK")
                s:SetTexture("Interface\\AddOns\\MiniDock\\Tile")
                s:SetVertexColor(1, 0.95, 0.85, 0.10)
                self.slots[i] = s
            end
            s:SetSize(slot - 4, slot - 4)
            local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
            s:ClearAllPoints()
            s:SetPoint("TOPLEFT", self.content, "TOPLEFT", slot * col + 2, -(slot * row + 2))
            s:SetShown(plain[i])
        elseif s then
            s:Hide()
        end
    end
    -- 16 + 12 : bords de la fenêtre et marge dans le panneau ; largeur mini : titre, engrenage et croix
    local w = math.max(n > 0 and 190 or 220, usedCols * slot + 16 + 12)
    local h = (n > 0) and (rows * slot + 36 + 12) or 110
    self.content:SetSize(usedCols * slot, rows * slot)
    self.panel:SetSize(w, h)
    self.panel.empty:SetShown(n == 0)
    self.panelTitle:SetText(L["Raccourcis"] .. "  |cffa89f93" .. n .. "|r")
    if self.mmButton then self.mmButton.count:SetText(n > 0 and n or "") end
end

-- place le panneau du côté où il y a de la place
function D:AnchorPanel()
    local b, p = self.mmButton, self.panel
    local x, y = b:GetCenter()
    local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
    local right, top = x > sw / 2, y > sh / 2
    p:ClearAllPoints()
    -- décalage vers l'EXTÉRIEUR du bouton : le panneau ne doit jamais le recouvrir
    -- (sinon, en mode survol, apparition/disparition du panneau = entrée/sortie du bouton en boucle)
    p:SetPoint((top and "TOP" or "BOTTOM") .. (right and "RIGHT" or "LEFT"), b,
        (top and "BOTTOM" or "TOP") .. (right and "LEFT" or "RIGHT"), right and -4 or 4, top and -4 or 4)
end

-- pinned : ouvert au clic -> ne se ferme pas tout seul
function D:OpenPanel(pinned)
    self.pinned = pinned and true or false
    if self.panel:IsShown() then return end
    self:Layout()
    self:AnchorPanel()
    self.panel:Show()
end

-- manual : fermé par l'utilisateur -> le survol ne le rouvre pas tant que la souris n'a pas quitté le bouton
function D:ClosePanel(manual)
    if manual then self.suppressHover = true end
    self.panel:Hide()
end

function D:TogglePanel()
    if self.panel:IsShown() then self:ClosePanel(true) else self:OpenPanel(true) end
end

---------------------------------------------------------------------------
-- Fenêtre d'options
---------------------------------------------------------------------------
local OPT_ROWS, OPT_ROW_H = 11, 28
local STATES = { { "dock", "Dock" }, { "minimap", "Minimap" }, { "hidden", "Caché" } }

function D:CreateOptions()
    local o = CreateFrame("Frame", "MiniDockOptions", UIParent)
    o:SetSize(480, 620)
    o:SetPoint("CENTER")
    o:SetFrameStrata("DIALOG")
    o:SetToplevel(true)
    o:SetMovable(true)
    o:EnableMouse(true)
    o:SetClampedToScreen(true)
    o:Hide()
    tinsert(UISpecialFrames, "MiniDockOptions")
    local frame = Kit.Window(o, L["MiniDock - Options"], true)
    local function Movable(f)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", function() o:StartMoving() end)
        f:SetScript("OnDragStop", function() o:StopMovingOrSizing() end)
    end
    local band = CreateFrame("Frame", nil, o)
    band:SetPoint("TOPLEFT")
    band:SetPoint("TOPRIGHT", -26, 0)
    band:SetHeight(24)
    Movable(band)
    -- notre logo dans le rond du cadre
    local logo = CreateFrame("Frame", nil, o)
    logo:SetSize(56, 56)
    logo:SetPoint("CENTER", o, "TOPLEFT", 25, -22)
    logo:SetFrameLevel(o:GetFrameLevel() + 5)
    Movable(logo)
    local face = logo:CreateTexture(nil, "ARTWORK")
    face:SetAllPoints()
    face:SetTexture(LOGO_ROUND)
    local close = Kit.Close(frame, 24)
    close:SetPoint("TOPRIGHT", 1, 1)
    close:SetScript("OnClick", function() o:Hide() end)
    o:SetScript("OnShow", function() D:RefreshOptions() end)
    o:SetScript("OnHide", function() if D.preview then D:ClosePanel(false) end end)
    self.options = o

    -- ouvre le dock pour montrer le résultat ; il se referme avec les options
    local function Preview()
        if D.panel:IsShown() then return end
        D:OpenPanel(true)
        D.preview = true
    end

    -- Réglages du dock
    local dock = Kit.Panel(CreateFrame("Frame", nil, o))
    dock:SetPoint("TOPLEFT", 9, -56)
    dock:SetSize(227, 150)
    Section(dock, L["Colonnes du dock"], 12, -10, 200)
    o.cols = {}
    for i, n in ipairs({ 3, 4, 5, 6, 8 }) do
        local link = Kit.Link(dock, tostring(n), 18)
        link:SetWidth(36)
        link:SetPoint("TOPLEFT", 10 + (i - 1) * 40, -31)
        link:SetScript("OnClick", function()
            D.db.settings.columns = n
            D:Layout()
            D:RefreshOptions()
        end)
        link.value = n
        o.cols[i] = link
    end
    Section(dock, L["Taille des icônes"], 12, -56, 200)
    local function Step(label, dir, x)
        local b = Kit.Button(dock, label, 26, 18)
        b:SetPoint("TOPLEFT", x, -78)
        b:SetScript("OnClick", function()
            Preview()
            D:SetIconSize(D:IconSize() + dir * 4)
            D:RefreshOptions()
        end)
        return b
    end
    o.sizeMinus, o.sizePlus = Step("-", -1, 12), Step("+", 1, 76)
    o.size = Kit.Text(dock, 12)
    o.size:SetPoint("TOPLEFT", 38, -81)
    o.size:SetWidth(38)
    o.size:SetJustifyH("CENTER")

    -- Comportement
    local act = Kit.Panel(CreateFrame("Frame", nil, o))
    act:SetPoint("TOPLEFT", dock, "TOPRIGHT", 8, 0)
    act:SetSize(227, 150)
    Section(act, L["Comportement"], 12, -10, 200)
    local function Toggle(label, key, y, tip)
        local c = Kit.Check(act, label)
        c:SetPoint("TOPLEFT", 12, y)
        c:SetScript("OnClick", function()
            D.db.settings[key] = not D.db.settings[key]
            D:UpdateButtonFade()
            D:RefreshOptions()
        end)
        if tip then Tip(c, tip) end
        c.key = key
        return c
    end
    o.hover = Toggle(L["Ouvrir au survol"], "hover", -35)
    o.closeClick = Toggle(L["Fermer après un clic"], "closeOnClick", -59)
    o.autoClose = Toggle(L["Refermer seul (5 s)"], "autoClose", -83,
        L["Le dock ouvert au clic se referme 5 s après le départ de la souris."])
    o.fade = Toggle(L["Bouton discret"], "fadeButton", -107,
        L["Le bouton MiniDock n'apparaît que quand la souris passe sur la minimap."])

    -- Liste des boutons
    local list = Kit.Panel(CreateFrame("Frame", nil, o))
    list:SetPoint("TOPLEFT", dock, "BOTTOMLEFT", 0, -8)
    list:SetSize(462, 34 + OPT_ROWS * OPT_ROW_H + 6)
    local sec = Section(list, L["Tes boutons"], 12, -10, 436)
    o.summary = Muted(list)
    o.summary:SetPoint("LEFT", sec, "RIGHT", 10, -1)
    list:EnableMouseWheel(true)
    o.offset = 0
    local bar = Kit.ScrollBar(list)
    bar:SetPoint("TOPRIGHT", -9, -48)
    bar:SetPoint("BOTTOMRIGHT", -9, 18)
    bar:SetMinMaxValues(0, 0)
    bar:SetValueStep(1)
    bar:SetObeyStepOnDrag(true)
    bar:SetScript("OnValueChanged", function(_, v)
        v = math.floor((v or 0) + 0.5)
        if v == o.offset then return end
        o.offset = v
        D:RefreshOptions()
    end)
    o.bar = bar
    list:SetScript("OnMouseWheel", function(_, delta) bar:SetValue(o.offset - delta * 2) end)
    o.rows = {}
    for i = 1, OPT_ROWS do
        local row = CreateFrame("Frame", nil, list)
        row:SetSize(434, OPT_ROW_H)
        row:SetPoint("TOPLEFT", 6, -33 - (i - 1) * OPT_ROW_H)
        Kit.Row(row)
        row:Stripe(i)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(20, 20)
        row.icon:SetPoint("LEFT", 6, 0)
        row.name = Kit.Text(row, 12)
        row.name:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
        row.name:SetWidth(190)
        row.pills = {}
        for s = #STATES, 1, -1 do
            local st = STATES[s]
            local link = Kit.Link(row, L[st[2]], 18)
            link:SetWidth(62)
            link:SetPoint("RIGHT", row, "RIGHT", -4 - (#STATES - s) * 66, 0)
            link:SetScript("OnClick", function()
                if row.btnName then
                    D:SetState(row.btnName, st[1])
                    D:RefreshOptions()
                end
            end)
            link.state = st[1]
            row.pills[s] = link
        end
        o.rows[i] = row
    end
    o.empty = Muted(list)
    o.empty:SetPoint("CENTER")
    o.empty:SetText(L["Aucun bouton détecté pour l'instant."])

    local help = Muted(o)
    help:SetPoint("TOPLEFT", list, "BOTTOMLEFT", 6, -6)
    help:SetWordWrap(true)
    help:SetText(L["Glisse une icône dans le dock pour la changer de place.\nMinimap = le bouton reprend sa place d'origine."])
    local rescan = Kit.Button(o, L["Rescanner"], 90, 20, "red")
    rescan:SetPoint("TOPRIGHT", list, "BOTTOMRIGHT", -2, -8)
    rescan:SetScript("OnClick", function()
        local n = D:Scan()
        D.Print(string.format(L["%d nouveau(x) bouton(s) trouvé(s)."], n))
        D:RefreshOptions()
    end)
    local sort = Kit.Button(o, L["Ranger de A à Z"], 110, 20)
    sort:SetPoint("RIGHT", rescan, "LEFT", -6, 0)
    sort:SetScript("OnClick", function()
        D:ResetOrder()
        Preview()
    end)
    o.sort = sort
end

function D:RefreshOptions()
    local o = self.options
    if not o or not o:IsShown() then return end
    for _, pill in ipairs(o.cols) do Kit.SetActive(pill, pill.value == self.db.settings.columns) end
    for _, c in ipairs({ o.hover, o.closeClick, o.autoClose, o.fade }) do c:SetChecked(self.db.settings[c.key] and true or false) end
    o.size:SetText(tostring(self:IconSize()))
    local c = self:Counts()
    o.summary:SetText(string.format(L["%d dock  ·  %d minimap  ·  %d cachés"], c.dock, c.minimap, c.hidden))

    local list = self:List()
    local last = math.max(0, #list - OPT_ROWS)
    o.offset = math.max(0, math.min(o.offset, last))
    o.bar:SetMinMaxValues(0, last)
    o.bar:SetValue(o.offset)
    o.bar:SetActive(last > 0)
    for i, row in ipairs(o.rows) do
        local name = list[o.offset + i]
        if name then
            local b = self.buttons[name]
            row.btnName = name
            row.name:SetText(self:PrettyName(name))
            local icon = self:IconOf(b)
            if icon then
                row.icon:SetTexture(icon:GetTexture())
                row.icon:SetTexCoord(icon:GetTexCoord())
            else
                row.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
                row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            end
            local state = self:State(name)
            for _, pill in ipairs(row.pills) do Kit.SetActive(pill, pill.state == state) end
            row:Show()
        else
            row.btnName = nil
            row:Hide()
        end
    end
    o.empty:SetShown(#list == 0)
end

function D:ToggleOptions()
    self.options:SetShown(not self.options:IsShown())
end

-- Raccourcis clavier (Bindings.xml) : noms affichés dans Échap > Raccourcis > AddOns
-- (noms posés dans CreateUI : la langue n'est choisie qu'à ADDON_LOADED, après le chargement des fichiers)
BINDING_HEADER_MINIDOCK = "MiniDock"

-- Page « MiniDock » dans les options du jeu (Échap > Options > AddOns).
-- Elle ne contient qu'un bouton qui ouvre NOTRE fenêtre : aucun réglage n'est posé dans les panneaux du jeu.
function D:CreateSettingsPage()
    local page = CreateFrame("Frame")
    page.name = "MiniDock"
    local title = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("MiniDock")
    local text = page:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    text:SetText(L["Les réglages de MiniDock sont dans sa propre fenêtre."])
    local open = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    open:SetSize(200, 24)
    open:SetPoint("TOPLEFT", text, "BOTTOMLEFT", 0, -12)
    open:SetText(L["Ouvrir les options de MiniDock"])
    open:SetScript("OnClick", function()
        if SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel) end
        if InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then HideUIPanel(InterfaceOptionsFrame) end
        D.options:Show()
    end)
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local ok = pcall(function()
            local cat = Settings.RegisterCanvasLayoutCategory(page, "MiniDock")
            Settings.RegisterAddOnCategory(cat)
        end)
        if ok then return end
    end
    if InterfaceOptions_AddCategory then pcall(InterfaceOptions_AddCategory, page) end
end

function D:CreateUI()
    BINDING_NAME_MINIDOCK_TOGGLE = L["Ouvrir / fermer le dock"]
    BINDING_NAME_MINIDOCK_OPTIONS = L["Ouvrir / fermer les options"]
    self:CreatePanel()
    self:CreateMinimapButton()
    self:CreateOptions()
    self:CreateSettingsPage()
    self:UpdateButtonFade()
end
