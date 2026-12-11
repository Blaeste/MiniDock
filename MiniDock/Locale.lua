-- MiniDock : traductions
-- Le texte français sert de clé : L["Caché"] renvoie "Caché" en français, "Hidden" en anglais.
-- La langue est choisie une seule fois, au chargement de l'addon (réglage settings.lang).
local _, ns = ...

ns.L_EN = {}            -- rempli par Locales/enUS.lua
local active            -- table de la langue active (nil = français)

ns.L = setmetatable({}, { __index = function(_, key)
    return (active and active[key]) or key
end })

function ns.SetLanguage(lang)
    if lang == "fr" then
        active = nil
    elseif lang == "en" then
        active = ns.L_EN
    else    -- "auto" : langue du client
        active = (GetLocale() ~= "frFR") and ns.L_EN or nil
    end
end
