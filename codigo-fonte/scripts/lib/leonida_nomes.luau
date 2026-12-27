--!nonstrict
-- Nomes. Traduz para o ingles (leonida_ingles) e, com o Real Florida Overhaul instalado, usa os mesmos nomes reais que ele
-- poe nas placas e no mapa (Vice City vira Miami). A lista de nomes reais e lida dele na hora; sem ele, nada muda.
local M: any = { reais = false }
local REAL: { [string]: string } = {} -- nome do jogo, em ingles -> nome real
local MARCA: { [string]: string } = {} -- "Burger Shot" -> a marca real da mesma loja
local ingles: any = nil
local feito_para: any = nil
local dos_nomes: { [string]: string } = {}
local das_frases: { [string]: string } = {}
local guardados = 0
-- nomes que aparecem no meio das frases do mod, do mais comprido para o mais curto
local SOLTOS = { "Washington Beach", "Areias Poentes", "Port Gellhorn", "Waning Sands", "Ocean Beach", "Grassrivers", "Little Cuba", "Vice Beach", "Watson Bay", "Vice City", "Key Lento", "Ambrosia" }
local CURTO = { Road = "Rd", Street = "St", Avenue = "Ave", Boulevard = "Blvd", Drive = "Dr", Highway = "Hwy", Parkway = "Pkwy" }
local QUADRA = { NO = "NW", SO = "SW", NE = "NE", SE = "SE", Norte = "North", Sul = "South" }

local function preparar(en: boolean)
    feito_para, guardados, dos_nomes, das_frases, REAL, MARCA = en, 0, {}, {}, {}, {}
    if ingles == nil then
        local ok, m = pcall(require, "leonida_ingles")
        ingles = if ok and type(m) == "table" and type(m.traduzir) == "function" then m else false
    end
    local ok, c = pcall(require, "real_south_florida_places")
    if not ok or type(c) ~= "table" or type(c.categories) ~= "table" then M.reais = false; return end
    local trad: any = nil
    if not en then
        local ok2, m = pcall(require, "real_south_florida_i18n")
        if ok2 and type(m) == "table" and type(m.translate) == "function" then trad = m.translate end
    end
    for cat, l in pairs(c.categories) do
        if cat ~= "map_descriptions" and type(l) == "table" and (type(c.enabled) ~= "table" or c.enabled[cat] ~= false) then
            for _, e in ipairs(l) do
                if type(e) == "table" and type(e.orig) == "string" and type(e.name) == "string" then
                    local n = e.name
                    if trad then
                        local ok3, t = pcall(trad, n, "pt")
                        if ok3 and type(t) == "string" then n = t end
                    end
                    if REAL[e.orig] == nil then REAL[e.orig] = n end
                    local a, b = string.match(e.orig, "^(.-) %- ."), string.match(e.name, "^(.-) %- .")
                    if a and b and MARCA[a] == nil then MARCA[a] = b end
                end
            end
        end
    end
    M.reais = next(REAL) ~= nil
end
local function guardar(onde: { [string]: string }, s: string, r: string): string
    if guardados > 1600 then guardados = 0; table.clear(dos_nomes); table.clear(das_frases) end
    guardados += 1
    onde[s] = r
    return r
end
local function em_ingles(s: string): string return if ingles then ingles.traduzir(s) else s end
local function achar(s: string): string?
    local e = em_ingles(s)
    local r = REAL[s] or REAL[e]
    if r then return r end
    local a, b = string.match(s, "^(.-) %- (.+)$") -- loja: "Burger Shot - Ocean Beach"
    if a and b then
        local ea = string.match(e, "^(.-) %- ") or em_ingles(a)
        local na, nb = MARCA[a] or MARCA[ea] or REAL[a] or REAL[ea], achar(b)
        return if na or nb then (na or a) .. " - " .. (nb or b) else nil
    end
    local curta = string.gsub(e, "%u%l+", CURTO) -- "Ocean Beach Road" e "Ocean Beach Rd" sao a mesma rua
    local base, q = string.match(curta, "^(.+) (%a+)$")
    if base and QUADRA[q] then curta = QUADRA[q] .. " " .. base end -- "8th Street SO" e "SW 8th St" tambem
    return if curta ~= e then REAL[curta] else nil
end
local function na_frase(s: string, en: boolean): string
    for _, n in ipairs(SOLTOS) do
        if string.find(s, n, 1, true) then
            local r = achar(n)
            if r then
                r = string.gsub(r, "%%", "%%%%")
                if not en and n == "Grassrivers" and r == "Everglades" then
                    s = string.gsub(s, "em Grassrivers", "nos Everglades")
                    s = string.gsub(s, "de Grassrivers", "dos Everglades")
                end
                s = string.gsub(s, n, r)
            end
        end
    end
    local r = REAL.Leonida
    if r and string.find(s, "Leonida", 1, true) then
        s = string.gsub(s, "Leonida Viva", "\1") -- o nome do mod fica
        if not en then -- "de Leonida" vira "da Florida", "em Leonida" vira "na Florida"
            s = string.gsub(s, "%f[%a]de Leonida", "da " .. r)
            s = string.gsub(s, "%f[%a]em Leonida", "na " .. r)
            s = string.gsub(s, " a Leonida", " \u{00E0} " .. r)
            s = string.gsub(s, "([Pp]ara) Leonida", "%1 a " .. r)
            s = string.gsub(s, "(atingir) Leonida", "%1 a " .. r)
            s = string.gsub(s, "(parece) Leonida", "%1 a " .. r)
            s = string.gsub(s, "([%.!%?] )Leonida (%l)", "%1A " .. r .. " %2")
            s = string.gsub(s, "^Leonida (%l)", "A " .. r .. " %1")
        end
        s = string.gsub(s, "Leonida", r)
        s = string.gsub(s, "\1", "Leonida Viva")
    end
    return s
end

-- um nome sozinho: bairro, rua, loja, bicho, peixe
function M.nome(s: string, en: boolean): string
    if type(s) ~= "string" or s == "" then return s end
    if feito_para ~= en then preparar(en) end
    if not M.reais then return if en then em_ingles(s) else s end
    local r = dos_nomes[s]
    if r then return r end
    r = achar(s) or na_frase(if en then em_ingles(s) else s, en)
    return guardar(dos_nomes, s, r)
end
-- uma frase ja no idioma certo, com nomes de lugar no meio
function M.texto(s: string, en: boolean): string
    if type(s) ~= "string" then return s end
    if feito_para ~= en then preparar(en) end
    if not M.reais then return s end
    return das_frases[s] or guardar(das_frases, s, na_frase(s, en))
end
return M
