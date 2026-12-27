-- Leonida Viva: pergunta segura sobre as pessoas do jogo (24/12/2026).
-- Quando alguem fica longe (ou vira motorista do transito), o jogo guarda so um resumo dessa pessoa: ela ainda
-- "existe", mas perguntar se esta a pe, brigando ou usando alguma coisa le uma parte que ja nao esta la, e o jogo trava
-- de vez. Por isso, antes de qualquer pergunta ou ordem para uma pessoa, confere se o corpo dela esta inteiro agora.
-- (medido no jogo em 24/12/2026: quem esta resumido responde "nao tem fisica" e nao aparece nas listas de quem esta perto)
-- Uso: local vivo = require("leonida_vivo")   if not vivo(nome_do_comando, h) then return false end
local chamar, relogio = vise.native.call, vise.time.clock
local PRECISA: { [string]: boolean } = {} -- comando -> e pergunta ou ordem para uma pessoa?
local certo: { [string]: boolean } = {} -- quem ja foi conferido neste quadro
local desde = -1.0
local barrados = 0

-- estes levam um ponto de cenario na frente, e nao uma pessoa
local DE_PONTO = { ["TASK::_SET_SCENARIO_POINT_ALLOW_ATTRACTION"] = true, ["TASK::_SET_SCENARIO_POINT_PED_SPAWNING"] = true, ["TASK::DOES_SCENARIO_POINT_EXIST"] = true }
local function precisa(nome: string): boolean
    if DE_PONTO[nome] then return false end
    local grupo, resto = string.match(nome, "^([%u%d_]+)::(.+)$")
    if grupo == "PED" or grupo == "TASK" or grupo == "WEAPON" then return true end
    if grupo == "PATH" then return resto == "NAVMESH_REQUEST_PATH" end -- pedir caminho para quem virou resumo fechou o jogo (27/12/2026, com a rua correndo do tornado)
    if grupo == "AUDIO" then return string.find(resto, "PED", 1, true) ~= nil end
    if grupo == "ENTITY" then
        return resto ~= "IS_ENTITY_A_PED" and (string.find(resto, "ANIM", 1, true) ~= nil or string.find(resto, "BONE", 1, true) ~= nil or string.find(resto, "PED", 1, true) ~= nil)
    end
    return false
end
local function conferir(h: string): boolean
    local ok, r = pcall(chamar, "ENTITY::DOES_ENTITY_HAVE_PHYSICS", "h->b", h)
    if ok and r == true then return true end
    local ok2, jog = pcall(chamar, "PLAYER::PLAYER_PED_ID", "->h") -- quem joga sempre passa
    if ok2 and jog == h then return true end
    barrados += 1
    return false
end
local M: any = setmetatable({}, { __call = function(_: any, nome: string, h: any): boolean
    local p = PRECISA[nome]
    if p == nil then p = precisa(nome); PRECISA[nome] = p end
    if not p or type(h) ~= "string" or #h ~= 16 then return true end
    local t = relogio()
    if t - desde > 0.003 then desde = t; table.clear(certo) end -- a resposta so vale dentro do mesmo quadro
    local c = certo[h]
    if c == nil then c = conferir(h); certo[h] = c end
    return c
end })
function M.inteira(h: any): boolean -- da para falar com esta pessoa agora?
    return type(h) == "string" and #h == 16 and M("PED::QUALQUER", h) -- (so "PED::", sem nome depois, nao era reconhecido e a resposta saia sempre "sim": visto em 25/12/2026)
end
function M.barrados(): number return barrados end
return M
