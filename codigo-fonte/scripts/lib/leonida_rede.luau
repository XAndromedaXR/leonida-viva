-- Leonida Viva: a rede de luz da rua (25/12/2026). Acha um armario de luz na calcada, um poste de rua ou um poste de fio que
-- tenha lugar para trabalhar, e diz o que cada eletricista faz ali. Usada pela equipe de energia do dia a dia e pela companhia
-- de luz que vem depois da tempestade.
--   local L = require("leonida_rede")(B, Q)
--   L.procurar(75, function(q) return ja_arrumei(q) end, function(s) ... end)   -- s = nil se nada por perto serve
--   Q.comecar({ x = s.p.x, y = s.p.y, z = s.z, escolher = L.tarefas(s), ... })
return function(B: any, Q: any): any
local eu = B.eu
local rand, abs, sin, cos, pi = math.random, math.abs, math.sin, math.cos, math.pi
local L: any = {}
-- nomes achados no jogo em seis bairros (25/12/2026)
local REDE = {
    caixa = { "prop_am_electricbox_01b", "prop_am_electricbox_02a", "prop_am_electricbox_03a", "prop_am_electricbox_03b", "prop_am_electricbox_03c", "prop_am_electricbox_06a",
        "prop_am_electricbox_10a", "prop_am_electricbox_11a", "prop_am_electricbox_45a" },
    luz = { "prop_am_streetlight_01a", "prop_am_streetlight_01b", "prop_am_streetlight_02a", "prop_am_streetlight_02b", "prop_am_streetlight_03a", "prop_am_streetlight_04a", "prop_am_streetlight_04b",
        "prop_am_streetlight_05a", "prop_am_streetlight_08a", "prop_am_streetlight_10a", "prop_am_streetlight_11a", "prop_am_streetlight_17a", "prop_am_streetlight_17b", "prop_am_streetlight_21a",
        "prop_am_streetlight_21b", "prop_am_streetlight_25a" },
    fio = { "prop_am_utilitypole_01a", "prop_am_utilitypole_01b", "prop_am_utilitypole_01c", "prop_am_utilitypole_01d", "prop_am_utilitypole_02a", "prop_am_utilitypole_02b", "prop_am_utilitypole_02c",
        "prop_am_utilitypole_02d", "prop_am_utilitypole_02e", "prop_am_utilitypole_02f", "prop_am_utilitypole_02g", "prop_am_utilitypole_03a", "prop_am_utilitypole_03b", "prop_am_utilitypole_03c",
        "prop_am_utilitypole_04a", "prop_am_utilitypole_04c", "prop_am_utilitypole_04e", "prop_am_utilitypole_06a", "prop_am_utilitypole_06d", "prop_am_utilitypole_06e" },
}

-- lugar de pe em volta de uma coisa da calcada: chao no mesmo nivel, fora da pista, sem parede no meio
local function em_volta(p: any, z0: number, angulos: { number }, d: number): any
    for _, a in ipairs(angulos) do
        local dx, dy = cos(a), sin(a)
        local x, y = p.x + dx * d, p.y + dy * d
        local z = B.chao(x, y, z0 + 1.6)
        if z and abs(z - z0) < 0.6 and not Q.R.na_pista(x, y, z + 0.3) and B.livre(x - dy * 0.35, y + dx * 0.35, z + 0.9, x + dy * 0.35, y - dx * 0.35, z + 0.9) and B.livre(x, y, z + 1.0, x + dx * 0.45, y + dy * 0.45, z + 1.0) then
            return { x = x, y = y, z = z, a = a }
        end
    end
    return nil
end
-- onde cada eletricista fica: { tipo, p, z, frente = quem conserta, caixa = onde abre a caixa de ferramentas, lado = o colega com o tablet }
local function posto_de_luz(p: any): any
    local tipo = if string.find(p.nome, "electricbox", 1, true) then "caixa" elseif string.find(p.nome, "streetlight", 1, true) then "luz" else "fio"
    local rx, ry, rz, rh = B.estrada(p.x, p.y, p.z)
    if not rx or abs(rz - p.z) > 4 then return nil end
    local lado = (p.x - rx) * cos(rh) + (p.y - ry) * sin(rh) -- distancia ate o meio da rua
    if abs(lado) > 24 or Q.R.na_pista(p.x, p.y, p.z + 0.3) then return nil end
    local z = B.chao(p.x, p.y, p.z + 1.2) or p.z
    if abs(z - p.z) > 1.2 then z = p.z end
    local a, frente, d = if lado >= 0 then rh else rh + pi, nil, 0.8 -- costas para as casas, longe dos carros
    if tipo == "caixa" then -- a porta do armario fica no lado -Y do modelo; se nao der, por tras
        local porta = math.atan2(-cos(p.r), sin(p.r))
        d = 0.98
        frente = em_volta(p, z, { porta, porta + pi }, d)
    else frente = em_volta(p, z, { a, a + 0.7, a - 0.7, a + 1.3, a - 1.3 }, d) end
    if not frente then return nil end
    a = frente.a
    local caixa = em_volta(p, z, { a + 0.75, a - 0.75, a + 1.1, a - 1.1 }, d + 0.55) or frente
    local colega = em_volta(p, z, { a - 0.6, a + 0.6, a - 1.0, a + 1.0, a, a - 1.5, a + 1.5 }, 2.5)
    return if colega then { tipo = tipo, p = p, z = z, frente = frente, caixa = caixa, colega = colega } else nil
end
local FALA_LUZ = {
    caixa = { { "O fusível queimou, já troco.", "Tensão normal. Só falta apertar aqui.", "Pode religar esse disjuntor." }, { "Blown fuse, I'll swap it.", "Voltage's fine. Just tightening this up.", "Go ahead, flip that breaker back." } },
    luz = { { "Essa lâmpada apagou ontem à noite.", "Era só mau contato. Hoje ela acende.", "Fio roído. Foi bicho, certeza." }, { "This light went out last night.", "Just a loose contact. It'll be back on tonight.", "Chewed wire. Some critter, for sure." } },
    fio = { { "O fusível queimou, já troco.", "Tensão normal. Só falta apertar aqui.", "Cuidado com o cabo, chefe." }, { "Blown fuse, I'll swap it.", "Voltage's fine. Just tightening this up.", "Watch that cable, boss." } },
}
-- o que o eletricista faz: { onde, gesto, segundos }
local CONSERTO = {
    caixa = { { "frente", "stand_inspect", 14 }, { "caixa", "squat_browse_toolbox", 14 }, { "frente", "kneel_inspect", 20 }, { "frente", "disjuntor", 6.8 }, { "frente", "stand_tablet", 14 } },
    luz = { { "frente", "stand_inspect", 12 }, { "caixa", "squat_browse_toolbox", 14 }, { "frente", "kneel_inspect", 24 }, { "frente", "stand_tablet", 16 } },
    fio = { { "frente", "stand_inspect", 14 }, { "caixa", "squat_browse_toolbox", 14 }, { "frente", "stand_drill_wall", 22 }, { "frente", "stand_tablet", 16 } },
}
local COLEGA = { { "stand_tablet", 22 }, { "stand_clipboard_inventory", 24 }, { "stand_cellphone", 18 } }
local DISJUNTOR = { "gameplay@interaction_prop@ambient@lever_electric_box@default@stand@rh@mid@up", "rf_base" }
local function disjuntor(h: any): boolean
    local a = (vise :: any).anim
    if type(a) ~= "table" or type(a.play) ~= "function" or not B.inteira(h) then return false end
    local ok, r = pcall(a.play, h, DISJUNTOR[1], DISJUNTOR[2], { blend_in = 0.25, blend_out = 0.3, auto_request = true, timeout = 2 })
    return ok and type(r) == "table" and r.status ~= "unavailable"
end
-- primeiro o que rende mais conserto (armario e poste de fio); se nao houver por perto, os postes de rua
local function na_rodovia(q: any): boolean local x, y, z = B.estrada(q.x, q.y, q.z); return x ~= nil and Q.R.rodovia(x, y, z) end -- ali o carro da equipe nao encosta
function L.procurar(raio: number, evitar: ((any) -> boolean)?, pronto: (any) -> ()): boolean
    if B.procurando() then return false end
    local a, b = table.clone(REDE.caixa), REDE.luz
    for _, n in ipairs(REDE.fio) do table.insert(a, n) end
    if rand() < 0.3 then a, b = b, a end
    local function bom(l: { any }): any -- um dos quatro mais perto que tenham lugar para trabalhar
        local bons: { any } = {}
        for _, q in ipairs(l) do
            if q.d > 14 and #bons < 4 and not (evitar and evitar(q)) and not na_rodovia(q) then
                local s = posto_de_luz(q)
                if s then table.insert(bons, s) end
            end
        end
        return if #bons > 0 then bons[rand(1, #bons)] else nil
    end
    return B.procurar(a, eu.x, eu.y, eu.z, raio, function(l)
        local s = bom(l)
        if s then pronto(s); return end
        if not B.procurar(b, eu.x, eu.y, eu.z, raio, function(l2) pronto(bom(l2)) end) then pronto(nil) end
    end)
end
-- o motorista conserta; o colega confere, anota e liga para a central
function L.tarefas(s: any): (any, any, any) -> any
    local passos, falou = CONSERTO[s.tipo], false
    return function(o: any, _g: any, w: any): any
        if w.banco >= 0 then
            local c = COLEGA[w.feitos + 1]
            return if c then { tipo = "poste", x = s.colega.x, y = s.colega.y, z = s.colega.z, ox = o.x, oy = o.y, cen = c[1], seg = c[2], chega = 0.9 } else nil
        end
        local c = passos[w.feitos + 1]
        if not c then return nil end
        local k = s[c[1]]
        if w.feitos == 2 and not falou then falou = true; local f = FALA_LUZ[s.tipo]; local n = rand(1, #f[1]); Q.dizer(w.h, f[1][n], f[2][n]) end
        if c[2] == "disjuntor" then
            return { tipo = "poste", x = k.x, y = k.y, z = k.z, ox = o.x, oy = o.y, seg = c[3], chega = 0.7, ao_chegar = function(w2) if not disjuntor(w2.h) then B.cenario(w2.h, "stand_inspect", 6) end end }
        end
        return { tipo = "poste", x = k.x, y = k.y, z = k.z, ox = if c[1] == "caixa" then k.x + cos(k.a + pi) else o.x, oy = if c[1] == "caixa" then k.y + sin(k.a + pi) else o.y, cen = c[2], seg = c[3], chega = 0.7 }
    end
end
return L
end
