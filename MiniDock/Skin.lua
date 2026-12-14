-- MiniDock : habillage des boutons rangés dans le dock (tuile carrée à bords arrondis, sans l'anneau doré).
-- Rien n'est changé sur la minimap : l'aspect d'origine est noté avant, puis remis quand le bouton sort du dock.
local _, ns = ...
local D = ns.D

local PATH = "Interface\\AddOns\\"
local TILE, EDGE = PATH .. "MiniDock\\Tile", PATH .. "MiniDock\\TileEdge"
local INSET = 1                  -- marge autour d'une icône ordinaire
D.GAP = 4                        -- espace entre deux tuiles
local MIN, MAX, DEFAULT = 24, 56, 36

-- côté d'une tuile du dock (réglage iconSize)
function D:IconSize()
    local v = self.db and tonumber(self.db.settings.iconSize) or DEFAULT
    return math.min(MAX, math.max(MIN, math.floor(v + 0.5)))
end

function D:SetIconSize(v)
    self.db.settings.iconSize = math.min(MAX, math.max(MIN, math.floor(v + 0.5)))
    self:Layout()
end

-- addons de la même famille : leur bouton montre LogoRound, la version carrée est à côté
local SQUARE_LOGO = {
    RateMeMinimapButton = "RateMe", MiniMeterMinimapButton = "MiniMeterForever",
    FlyAndForgeMinimapButton = "FlyAndForge", DoIGetScammedMinimapButton = "DoIGetScammed",
    HammerAndDustMinimapButton = "HammerAndDust", NotMyAggroMinimapButton = "NotMyAggro",
    AuraGridMinimapButton = "AuraGrid",
}

local skins = {}                 -- nom -> { icon, tuile, aspect d'origine, on }

local function IsTexture(r) return r.IsObjectType and r:IsObjectType("Texture") end

-- textures à cacher : fond, lueur de survol et anneau (bien plus large que l'icône).
-- Le reste (marque d'un addon posée sur son icône, texte) est gardé.
local function IsDecor(r, icon, iconW)
    if r == icon or not IsTexture(r) then return false end
    local layer = r:GetDrawLayer()
    return layer == "BACKGROUND" or layer == "HIGHLIGHT" or (r:GetWidth() or 0) > iconW + 6
end

local function NewSkin(b, icon)
    local s = { icon = icon, hidden = {} }
    -- masque et tuile créés sur le bouton : un masque n'agit que sur les textures du même cadre
    s.mask = b:CreateMaskTexture()
    s.mask:SetTexture(TILE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    s.back = b:CreateTexture(nil, "BACKGROUND", nil, -8)
    s.back:SetTexture(TILE)
    s.back:SetVertexColor(0.12, 0.11, 0.10, 1)
    s.edge = b:CreateTexture(nil, "OVERLAY", nil, 6)
    s.edge:SetTexture(EDGE)
    s.edge:SetVertexColor(0.45, 0.40, 0.33, 1)
    s.glow = b:CreateTexture(nil, "HIGHLIGHT")
    s.glow:SetTexture(TILE)
    s.glow:SetBlendMode("ADD")
    s.glow:SetVertexColor(1, 1, 1, 0.16)
    for _, t in ipairs({ s.mask, s.back, s.edge, s.glow }) do
        t:SetPoint("CENTER", b, "CENTER")
    end
    return s
end

-- pose la tuile ; peut être rappelée (un addon peut remettre son anneau). Renvoie false si le bouton n'a pas d'icône.
function D:Skin(name)
    local b, s = self.buttons[name], skins[name]
    if not b then return false end
    if not s then
        local icon = self:IconOf(b)
        if not icon or icon:GetParent() ~= b then return false end
        s = NewSkin(b, icon)
        skins[name] = s
    end
    local icon = s.icon
    if not s.on then
        s.on = true
        -- aspect d'origine
        s.w, s.h = b:GetSize()
        s.iconW, s.iconH = icon:GetSize()
        s.points, s.masks, s.texture = {}, {}, nil
        for i = 1, (icon:GetNumPoints() or 0) do s.points[i] = { icon:GetPoint(i) } end
        for i = 1, (icon.GetNumMaskTextures and icon:GetNumMaskTextures() or 0) do s.masks[i] = icon:GetMaskTexture(i) end
        for _, m in ipairs(s.masks) do icon:RemoveMaskTexture(m) end
        icon:AddMaskTexture(s.mask)
        s.back:Show(); s.edge:Show(); s.glow:Show()
        local folder = SQUARE_LOGO[name]
        if folder then
            local old = icon:GetTexture()
            if icon:SetTexture(PATH .. folder .. "\\Logo") == false then
                icon:SetTexture(old)     -- ancienne version de l'addon, sans cette image
            else
                s.texture = old
            end
        end
    end
    local size = self:IconSize()
    for _, t in ipairs({ s.mask, s.back, s.edge, s.glow }) do t:SetSize(size, size) end
    -- le logo carré remplit la tuile (il a déjà son bord arrondi)
    local side = s.texture and size or size - 2 * INSET
    b:SetSize(size, size)                -- toute la tuile est cliquable
    icon:ClearAllPoints()
    icon:SetPoint("CENTER", b, "CENTER")
    icon:SetSize(side, side)
    local own = { [s.mask] = true, [s.back] = true, [s.edge] = true, [s.glow] = true }
    for _, r in ipairs({ b:GetRegions() }) do
        if not own[r] and not s.hidden[r] and IsDecor(r, icon, s.iconW) then
            s.hidden[r] = r:GetAlpha() or 1
        end
    end
    for r in pairs(s.hidden) do r:SetAlpha(0) end
    return true
end

-- remet le bouton exactement comme avant
function D:Unskin(name)
    local b, s = self.buttons[name], skins[name]
    if not (b and s and s.on) then return end
    s.on = false
    local icon = s.icon
    for r, a in pairs(s.hidden) do r:SetAlpha(a) end
    s.hidden = {}
    icon:RemoveMaskTexture(s.mask)
    for _, m in ipairs(s.masks) do icon:AddMaskTexture(m) end
    if s.texture then icon:SetTexture(s.texture) end
    b:SetSize(s.w, s.h)
    icon:SetSize(s.iconW, s.iconH)
    icon:ClearAllPoints()
    for _, pt in ipairs(s.points) do icon:SetPoint(unpack(pt)) end
    s.back:Hide(); s.edge:Hide(); s.glow:Hide()
end

-- icône d'un bouton habillé (pour la liste des options)
function D:SkinIcon(name)
    local s = name and skins[name]
    return s and s.icon
end
