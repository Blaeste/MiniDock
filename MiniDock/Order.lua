-- MiniDock : ordre des icônes dans le dock, changé en glissant une icône avec la souris.
-- db.order = liste de noms de boutons ; un bouton absent de la liste se range à la fin, par ordre alphabétique.
local _, ns = ...
local D = ns.D

-- boutons détectés, dans l'ordre du dock
function D:Ordered()
    local rank, list = {}, {}
    for i, name in ipairs(self.db.order) do rank[name] = i end
    local base = #self.db.order
    for i, name in ipairs(self:List()) do
        rank[name] = rank[name] or base + i
        list[i] = name
    end
    table.sort(list, function(a, b) return rank[a] < rank[b] end)
    return list
end

-- met « name » à la place de « target » (les autres se décalent)
function D:MoveTo(name, target)
    if name == target then return end
    local order, seen = {}, {}
    local function add(n)
        if not seen[n] then seen[n] = true; order[#order + 1] = n end
    end
    -- les noms d'addons absents aujourd'hui sont gardés : ils retrouveront leur place
    for _, n in ipairs(self.db.order) do add(n) end
    for _, n in ipairs(self:Ordered()) do add(n) end
    local from, to
    for i, n in ipairs(order) do
        if n == name then from = i elseif n == target then to = i end
    end
    if not (from and to) then return end
    table.remove(order, from)
    table.insert(order, to, name)
    self.db.order = order
end

function D:ResetOrder()
    self:StopDrag()
    self.db.order = {}
    self:Layout()
end

---------------------------------------------------------------------------
-- Glisser-déposer
---------------------------------------------------------------------------
local driver = CreateFrame("Frame")      -- suit la souris ; on ne touche pas au OnUpdate des boutons
driver:Hide()

-- position de la souris dans la grille, depuis le coin en haut à gauche (y vers le bas)
local function CursorInGrid()
    local c = D.content
    local left, top = c:GetLeft(), c:GetTop()
    if not (left and top) then return end
    local x, y = GetCursorPosition()
    local scale = c:GetEffectiveScale()
    return x / scale - left, top - y / scale
end

local function Follow()
    local name = D.dragging
    local b = name and D.buttons[name]
    -- bouton de souris relâché ou icône disparue sans que le jeu le signale
    if not b or not b:IsShown() or not IsMouseButtonDown("LeftButton") then D:StopDrag() return end
    local x, y = CursorInGrid()
    if not x then return end
    D.RealClearAllPoints(b)
    D.RealSetPoint(b, "CENTER", D.content, "TOPLEFT", x, -y)
    -- case survolée ; hors du dock (à plus d'une demi-case), l'icône garde sa dernière place
    local slot, cols = D:IconSize() + D.GAP, D.db.settings.columns or 5
    local shown = D.shownNames or {}
    local n = #shown
    local gridW, gridH = math.min(cols, n) * slot, math.ceil(n / cols) * slot
    if x < -slot / 2 or y < -slot / 2 or x > gridW + slot / 2 or y > gridH + slot / 2 then return end
    local col = math.max(0, math.min(cols - 1, math.floor(x / slot)))
    local row = math.max(0, math.floor(y / slot))
    local target = shown[math.min(n, row * cols + col + 1)]
    if target and target ~= name then
        D:MoveTo(name, target)
        D:Layout()
    end
end
driver:SetScript("OnUpdate", Follow)

function D:StartDrag(name)
    if self.dragging or self:State(name) ~= "dock" then return end
    self.dragging = name
    GameTooltip:Hide()
    self:Layout()
    driver:Show()
    Follow()
end

function D:StopDrag()
    if not self.dragging then return end
    self.dragging = nil
    driver:Hide()
    self:Layout()
end

-- appelé à chaque mise en page : un addon peut remettre ses propres scripts de déplacement
function D:MakeDraggable(name)
    local b = self.buttons[name]
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function() D:StartDrag(name) end)
    b:SetScript("OnDragStop", function() D:StopDrag() end)
end
