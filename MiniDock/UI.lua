-- MiniDock : bouton sur la minimap, panneau des raccourcis, fenêtre d'options (style « flat » sombre)
local ADDON, ns = ...
local D = ns.D
local L = ns.L

local LOGO = "Interface\\AddOns\\MiniDock\\Logo"
local LOGO_ROUND = LOGO .. "Round"   -- LogoRound.tga : version ronde, pour le bouton minimap

local C = {
    bg = { 0.067, 0.071, 0.094, 0.96 }, header = { 0.095, 0.100, 0.135, 1 }, panel = { 0.105, 0.112, 0.150, 1 },
    row = { 0.130, 0.138, 0.182, 1 }, slot = { 1, 1, 1, 0.04 }, btn = { 0.160, 0.168, 0.220, 1 },
    border = { 0.200, 0.210, 0.275, 1 }, accent = { 0.545, 0.424, 1.000 }, gold = { 1.000, 0.824, 0.353 },
    text = { 0.910, 0.915, 0.950 }, muted = { 0.560, 0.580, 0.660 }, red = { 1.000, 0.330, 0.330 },
    green = { 0.300, 0.850, 0.540 },
}
local FONT = "Fonts\\ARIALN.TTF"
local function MakeFont(name, size, color)
    local f = CreateFont(name)
    f:SetFont(FONT, size, "")
    f:SetTextColor(unpack(color))
    f:SetShadowOffset(1, -1)
    f:SetShadowColor(0, 0, 0, 0.7)
    return f
end
local F = {
    big = MakeFont("MiniDockFontBig", 15, C.text),
    n = MakeFont("MiniDockFontNormal", 13, C.text),
    s = MakeFont("MiniDockFontSmall", 11, C.muted),
    sec = MakeFont("MiniDockFontSection", 10, C.accent),
}

local function Tex(parent, layer, r, g, b, a)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    t:SetColorTexture(r, g, b, a or 1)
    return t
end
local function Text(parent, font)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFontObject(font)
    fs:SetJustifyH("LEFT")
    return fs
end
local function Skin(f, bg, border)
    f.bg = Tex(f, "BACKGROUND", unpack(bg))
    f.bg:SetAllPoints()
    local edges = {}
    for i, s in ipairs({ { "TOPLEFT", "TOPRIGHT", false }, { "BOTTOMLEFT", "BOTTOMRIGHT", false },
        { "TOPLEFT", "BOTTOMLEFT", true }, { "TOPRIGHT", "BOTTOMRIGHT", true } }) do
        local e = f:CreateTexture(nil, "BORDER")
        e:SetPoint(s[1]); e:SetPoint(s[2])
        if s[3] then e:SetWidth(1) else e:SetHeight(1) end
        edges[i] = e
    end
    f.SetBorderColor = function(_, r, g, b, a) for _, e in ipairs(edges) do e:SetColorTexture(r, g, b, a or 1) end end
    f:SetBorderColor(unpack(border))
end
local function Button(parent, w, h, label, accent)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    Skin(b, C.btn, C.border)
    local fs = Text(b, F.n)
    fs:SetPoint("CENTER")
    fs:SetJustifyH("CENTER")
    b:SetFontString(fs)
    b:SetText(label)
    Tex(b, "HIGHLIGHT", 1, 1, 1, 0.07):SetAllPoints()
    if accent then
        b.bg:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.25)
        b:SetBorderColor(unpack(C.accent))
    end
    return b
end
local function Pill(parent, w, h, label, color)
    local b = Button(parent, w, h, label)
    local fs = b:GetFontString()
    fs:SetFontObject(F.s)
    b.color = color
    b.SetOn = function(self, on)
        self.on = on
        if on then
            self.bg:SetColorTexture(self.color[1], self.color[2], self.color[3], 0.9)
            self:SetBorderColor(self.color[1], self.color[2], self.color[3], 1)
            fs:SetTextColor(0.06, 0.06, 0.09)
        else
            self.bg:SetColorTexture(unpack(C.btn))
            self:SetBorderColor(unpack(C.border))
            fs:SetTextColor(unpack(C.muted))
        end
    end
    b:SetOn(false)
    return b
end
local function Header(f, title)
    local h = CreateFrame("Frame", nil, f)
    h:SetPoint("TOPLEFT", 1, -1)
    h:SetPoint("TOPRIGHT", -1, -1)
    h:SetHeight(30)
    Tex(h, "BACKGROUND", unpack(C.header)):SetAllPoints()
    local line = Tex(h, "ARTWORK", unpack(C.accent))
    line:SetPoint("BOTTOMLEFT"); line:SetPoint("BOTTOMRIGHT"); line:SetHeight(2)
    local logo = h:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(LOGO)
    logo:SetSize(18, 18)
    logo:SetPoint("LEFT", 8, 0)
    h.title = Text(h, F.n)
    h.title:SetPoint("LEFT", logo, "RIGHT", 6, 0)
    h.title:SetText(title)
    return h
end
local function IconButton(parent, label, tip)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(22, 22)
    local t = Text(b, F.big)
    t:SetPoint("CENTER")
    t:SetText(label)
    t:SetTextColor(unpack(C.muted))
    b:SetScript("OnEnter", function(s)
        t:SetTextColor(unpack(C.text))
        if tip then
            GameTooltip:SetOwner(s, "ANCHOR_TOP")
            GameTooltip:AddLine(tip)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function() t:SetTextColor(unpack(C.muted)); GameTooltip:Hide() end)
    return b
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
    Skin(p, C.bg, { 0, 0, 0, 1 })
    tinsert(UISpecialFrames, "MiniDockPanel")
    local h = Header(p, L["Raccourcis"])
    local gear = CreateFrame("Button", nil, h)
    gear:SetSize(18, 18)
    gear:SetPoint("RIGHT", -8, 0)
    local gtex = gear:CreateTexture(nil, "ARTWORK")
    gtex:SetAllPoints()
    gtex:SetTexture("Interface\\Icons\\INV_Misc_Gear_01")
    gtex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    gtex:SetDesaturated(true)
    gtex:SetAlpha(0.7)
    gear:SetScript("OnEnter", function(s)
        gtex:SetDesaturated(false); gtex:SetAlpha(1)
        GameTooltip:SetOwner(s, "ANCHOR_TOP")
        GameTooltip:AddLine("Options")
        GameTooltip:Show()
    end)
    gear:SetScript("OnLeave", function() gtex:SetDesaturated(true); gtex:SetAlpha(0.7); GameTooltip:Hide() end)
    gear:SetScript("OnClick", function() D:ToggleOptions() end)
    self.panelTitle = h.title

    local content = CreateFrame("Frame", nil, p)
    content:SetPoint("TOPLEFT", 8, -38)
    self.content = content
    self.panel = p
    p.empty = Text(p, F.s)
    p.empty:SetPoint("TOPLEFT", 12, -42)
    p.empty:SetText(L["Aucun bouton dans le dock.\nClic droit sur le bouton MiniDock\npour choisir quoi ranger."])

    -- fond des cases (dessiné derrière les boutons)
    self.slots = {}

    -- fermeture automatique quand la souris s'en va (mode survol)
    local away = 0
    p:SetScript("OnUpdate", function(_, elapsed)
        if not D.db.settings.hover or D.pinned or D.dragging then return end   -- ouvert au clic : reste ouvert
        if p:IsMouseOver() or (D.mmButton and D.mmButton:IsMouseOver()) then   -- MouseIsOver() n'existe plus sur ce client
            away = 0
        else
            away = away + elapsed
            if away > 0.8 then away = 0; D:ClosePanel(false) end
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
                s:SetVertexColor(1, 1, 1, 0.10)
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
    local w = math.max(170, usedCols * slot + 16)
    local h = (n > 0) and (rows * slot + 46) or 96
    self.content:SetSize(usedCols * slot, rows * slot)
    self.panel:SetSize(w, h)
    self.panel.empty:SetShown(n == 0)
    self.panelTitle:SetText(L["Raccourcis"] .. "  |cff8f94a8" .. n .. "|r")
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
local OPT_ROWS, OPT_ROW_H = 11, 34
local STATES = { { "dock", "Dock", C.accent }, { "minimap", "Minimap", C.gold }, { "hidden", "Caché", C.red } }

function D:CreateOptions()
    local o = CreateFrame("Frame", "MiniDockOptions", UIParent)
    o:SetSize(460, 594)
    o:SetPoint("CENTER")
    o:SetFrameStrata("DIALOG")
    o:SetToplevel(true)
    o:SetMovable(true)
    o:EnableMouse(true)
    o:SetClampedToScreen(true)
    o:Hide()
    Skin(o, C.bg, { 0, 0, 0, 1 })
    tinsert(UISpecialFrames, "MiniDockOptions")
    local h = Header(o, L["MiniDock - Options"])
    h:EnableMouse(true)
    h:RegisterForDrag("LeftButton")
    h:SetScript("OnDragStart", function() o:StartMoving() end)
    h:SetScript("OnDragStop", function() o:StopMovingOrSizing() end)
    local close = IconButton(h, "X")
    close:SetPoint("RIGHT", -6, 0)
    close:SetScript("OnClick", function() o:Hide() end)
    o:SetScript("OnShow", function() D:RefreshOptions() end)
    o:SetScript("OnHide", function() if D.preview then D:ClosePanel(false) end end)
    self.options = o

    -- Réglages généraux
    local sec = Text(o, F.sec)
    sec:SetPoint("TOPLEFT", 16, -44)
    sec:SetText(L["COLONNES DU DOCK"])
    o.cols = {}
    for i, n in ipairs({ 3, 4, 5, 6, 8 }) do
        local pill = Pill(o, 40, 22, tostring(n), C.accent)
        pill:SetPoint("TOPLEFT", sec, "BOTTOMLEFT", (i - 1) * 46, -6)
        pill:SetScript("OnClick", function()
            D.db.settings.columns = n
            D:Layout()
            D:RefreshOptions()
        end)
        pill.value = n
        o.cols[i] = pill
    end

    -- taille des icônes : le dock s'ouvre pour montrer le résultat, et se referme avec les options
    local secSize = Text(o, F.sec)
    secSize:SetPoint("TOPLEFT", 16, -93)
    secSize:SetText(L["TAILLE DES ICÔNES"])
    local function Step(label, dir, x)
        local b = Button(o, 26, 22, label)
        b:SetPoint("TOPLEFT", x, -88)
        b:SetScript("OnClick", function()
            if not D.panel:IsShown() then
                D:OpenPanel(true)
                D.preview = true
            end
            D:SetIconSize(D:IconSize() + dir * 4)
            D:RefreshOptions()
        end)
        return b
    end
    o.sizeMinus, o.sizePlus = Step("-", -1, 130), Step("+", 1, 198)
    o.size = Text(o, F.n)
    o.size:SetPoint("TOPLEFT", 158, -92)
    o.size:SetWidth(38)
    o.size:SetJustifyH("CENTER")

    local function Toggle(label, key, anchor, x)
        local pill = Pill(o, 150, 22, label, C.green)
        pill:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", x or 0, -6)
        pill:SetScript("OnClick", function()
            D.db.settings[key] = not D.db.settings[key]
            D:RefreshOptions()
        end)
        pill.key = key
        return pill
    end
    local sec2 = Text(o, F.sec)
    sec2:SetPoint("TOPLEFT", 260, -44)
    sec2:SetText(L["COMPORTEMENT"])
    o.hover = Toggle(L["Ouvrir au survol"], "hover", sec2)
    o.closeClick = Toggle(L["Fermer après un clic"], "closeOnClick", o.hover, 0)

    -- Liste des boutons
    local sec3 = Text(o, F.sec)
    sec3:SetPoint("TOPLEFT", 16, -120)
    sec3:SetText(L["TES BOUTONS"])
    o.summary = Text(o, F.s)
    o.summary:SetPoint("LEFT", sec3, "RIGHT", 10, 0)

    local list = CreateFrame("Frame", nil, o)
    list:SetPoint("TOPLEFT", 16, -138)
    list:SetSize(428, OPT_ROWS * OPT_ROW_H + 8)
    Skin(list, C.panel, C.border)
    list:EnableMouseWheel(true)
    o.offset = 0
    list:SetScript("OnMouseWheel", function(_, delta)
        o.offset = o.offset - delta * 2
        D:RefreshOptions()
    end)
    o.rows = {}
    for i = 1, OPT_ROWS do
        local row = CreateFrame("Frame", nil, list)
        row:SetSize(420, OPT_ROW_H - 3)
        row:SetPoint("TOPLEFT", 4, -4 - (i - 1) * OPT_ROW_H)
        Tex(row, "BACKGROUND", unpack(C.row)):SetAllPoints()
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(22, 22)
        row.icon:SetPoint("LEFT", 6, 0)
        row.name = Text(row, F.n)
        row.name:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
        row.name:SetWidth(170)
        row.name:SetWordWrap(false)
        row.pills = {}
        for s = #STATES, 1, -1 do
            local st = STATES[s]
            local pill = Pill(row, 62, 22, L[st[2]], st[3])
            pill:SetPoint("RIGHT", row, "RIGHT", -6 - (#STATES - s) * 66, 0)
            pill:SetScript("OnClick", function()
                if row.btnName then
                    D:SetState(row.btnName, st[1])
                    D:RefreshOptions()
                end
            end)
            pill.state = st[1]
            row.pills[s] = pill
        end
        o.rows[i] = row
    end
    o.empty = Text(list, F.s)
    o.empty:SetPoint("CENTER")
    o.empty:SetText(L["Aucun bouton détecté pour l'instant."])

    local help = Text(o, F.s)
    help:SetPoint("TOPLEFT", list, "BOTTOMLEFT", 0, -10)
    help:SetWidth(300)
    help:SetText(L["Glisse une icône dans le dock pour la changer de place.\nMinimap = le bouton reprend sa place d'origine.\nMolette pour faire défiler la liste."])
    local rescan = Button(o, 120, 26, L["Rescanner"], true)
    rescan:SetPoint("TOPRIGHT", list, "BOTTOMRIGHT", 0, -10)
    rescan:SetScript("OnClick", function()
        local n = D:Scan()
        D.Print(string.format(L["%d nouveau(x) bouton(s) trouvé(s)."], n))
        D:RefreshOptions()
    end)
    local sort = Button(o, 120, 24, L["Ranger de A à Z"])
    sort:SetPoint("TOPRIGHT", rescan, "BOTTOMRIGHT", 0, -6)
    sort:SetScript("OnClick", function()
        D:ResetOrder()
        if not D.panel:IsShown() then
            D:OpenPanel(true)
            D.preview = true
        end
    end)
    o.sort = sort
end

function D:RefreshOptions()
    local o = self.options
    if not o or not o:IsShown() then return end
    for _, pill in ipairs(o.cols) do pill:SetOn(pill.value == self.db.settings.columns) end
    for _, pill in ipairs({ o.hover, o.closeClick }) do pill:SetOn(self.db.settings[pill.key] and true or false) end
    o.size:SetText(tostring(self:IconSize()))
    local c = self:Counts()
    o.summary:SetText(string.format(L["%d dock  ·  %d minimap  ·  %d cachés"], c.dock, c.minimap, c.hidden))

    local list = self:List()
    o.offset = math.max(0, math.min(o.offset, #list - OPT_ROWS))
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
            for _, pill in ipairs(row.pills) do pill:SetOn(pill.state == state) end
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

function D:CreateUI()
    self:CreatePanel()
    self:CreateMinimapButton()
    self:CreateOptions()
end
