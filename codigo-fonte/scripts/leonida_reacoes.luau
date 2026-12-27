-- Leonida Viva: como as pessoas reagem ao mundo (27/12/2026).
-- Quem esta na rua sente o que acontece de verdade ali: o alerta que toca no celular, o tornado que se ve de longe, o que vem
-- para cima, o raio que cai perto, a chuva, a ventania, o calor, o sol bom, a luz que cai e que volta, e o que fica depois.
-- Cada pessoa tem o seu jeito (coragem, curiosidade, humor): diante do mesmo tornado uma corre, outra filma, outra trava de medo.
-- Rosto, gesto, voz e corrida sao os do proprio jogo (leonida_emocao). So mexe em gente comum da rua e nunca durante uma missao.
local B = require("leonida_base")("Reacoes")
local nat, eu, log, dist, clamp = B.nat, B.eu, B.log, B.dist, B.clamp
local rand, min, max, sqrt, abs = math.random, math.min, math.max, math.sqrt, math.abs
local okE, criar = pcall(require, "leonida_emocao")
if not okE or type(criar) ~= "function" then log("peca leonida_emocao nao encontrada: esta parte fica desligada"); return end
local Em = (criar :: any)({ nat = nat, agora = function() return B.agora end })
local K: any = nil
do
    local ok, c = pcall(require, "leonida_cenas")
    local ok2, s = pcall(require, "leonida_seguro")
    if ok and ok2 then
        local ok3, k = pcall(function() return (c :: any)(B, (s :: any)("reacoes", function() return B.agora end, B.log)) end)
        if ok3 and type(k) == "table" then K = k end
    end
end
local function um(l: { any }): any return l[rand(#l)] end
local function T(pt: string, en: string): string return B.T(pt, en) end

local fichas: { [string]: any } = {} -- alca -> como e esta pessoa e o que ela esta fazendo
local perto: { any } = {}
local bichos: { [string]: number } = {}
local agenda: { any } = {}
local mundo: any = { raio_ant = 1e6, alerta_em = {}, fala = 0.0, luz = nil, passou = nil, n_passou = 0, ultimo = nil }
local conta = { filmando = 0, fugas = 0, sustos = 0, celular = 0, gestos = 0, depois = 0, carros = 0 }
local POLICIA = { [0xA49E591C] = true, [0x11CA4541] = true }
local FILMAR = { "stand_cellphone_camera", "stand_cellphone_camera", "stand_cellphone_camera_overhead", "stand_camera_takephoto" }

local function depois(seg: number, f: (any, any) -> (), a: any?, b: any?) table.insert(agenda, { em = B.agora + seg, f = f, a = a, b = b }) end
local function cuidar_agenda()
    local feitos = 0
    for i = #agenda, 1, -1 do
        local g = agenda[i]
        if B.agora >= g.em then
            table.remove(agenda, i)
            g.f(g.a, g.b)
            feitos += 1
            if feitos >= 4 then return end
        end
    end
end

-- ------------------------------------------------------------------ quem esta por perto
local function nova(h: string): any
    -- a = coragem, b = curiosidade, c = humor de sempre (0 a 1)
    return { h = h, a = rand(), b = rand(), c = rand(), x = 0.0, y = 0.0, z = 0.0, d = 99.0, visto = B.agora, prox = B.agora + rand(), livre = 0.0,
        clima = B.agora + 2 + rand() * 25, humor = B.agora + rand() * 6, fuga = 0.0, olhou = 0.0, filmou = false, roteiro = nil }
end
local prox_lista = 0.0
local function ver_gente()
    if B.agora < prox_lista then return end
    prox_lista = B.agora + 0.8
    table.clear(perto)
    for _, h in ipairs(B.listar("gente", eu.x, eu.y, eu.z, 115, 56)) do
        if h ~= eu.jog and (bichos[h] or 0) < B.agora then
            local x, y, z = B.onde(h)
            local s = fichas[h]
            if x and not s and B.inteira(h) then
                if B.sim("PED::IS_PED_HUMAN", h) then
                    s = nova(h)
                    fichas[h] = s
                else bichos[h] = B.agora + 60 end
            end
            if x and s then
                s.x, s.y, s.z, s.visto = x, y, z, B.agora
                s.d = dist(x, y, eu.x, eu.y)
                table.insert(perto, s)
            end
        end
    end
    for h, s in pairs(fichas) do if B.agora - s.visto > 9 then fichas[h] = nil end end
    for h, t in pairs(bichos) do if B.agora - t > 30 then bichos[h] = nil end end
end
local function vivo(s: any, sentados: boolean?): boolean -- gente comum da rua, viva e a pe (mesmo que ja esteja correndo); sentados = tambem quem esta nas mesas
    local h = s.h
    if B.meus[h] or not B.existe(h) or not B.inteira(h) then return false end
    local ok, tipo = nat("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->i32", h)
    if not ok or (tipo ~= 6 and not (tipo == 5 and sentados)) or not B.sim("PED::IS_PED_ON_FOOT", h) or B.sim("ENTITY::IS_ENTITY_DEAD", h) or B.sim("PED::IS_PED_RAGDOLL", h) then return false end
    if s.policia == nil then
        local ok2, g = nat("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", h)
        s.policia = ok2 and POLICIA[g] == true
    end
    return not s.policia
end
local function presente(s: any): boolean -- qualquer pessoa a pe por ali, tambem os moradores e os trabalhadores do mod: so para o rosto e a voz
    return B.existe(s.h) and B.inteira(s.h) and B.sim("PED::IS_PED_ON_FOOT", s.h) and not B.sim("ENTITY::IS_ENTITY_DEAD", s.h)
end
local function livre_acima(s: any): boolean return B.livre(s.x, s.y, s.z + 1.2, s.x, s.y, s.z + 9) end -- ceu aberto por cima dela?

-- ------------------------------------------------------------------ roteiro de uma pessoa: passos com hora marcada
local function roteiro(s: any, seg: number, passos: { any })
    s.roteiro, s.passo, s.em = passos, 1, B.agora + passos[1][1]
    mundo.vista = s.h
    s.livre = B.agora + seg + 8 + rand() * 16
    B.ocupar(s.h, seg + 3)
end
local function andar_roteiro(s: any)
    local r = s.roteiro
    local p = r[s.passo]
    if B.agora < s.em then return end
    s.passo += 1
    local q = r[s.passo]
    if q then s.em = B.agora + q[1] else s.roteiro = nil end
    p[2]()
end
local function soltar(s: any) -- acabou: ela segue a vida
    s.roteiro = nil
    if vivo(s) and not B.sim("PED::IS_PED_FLEEING", s.h) then B.parar(s.h); B.passear(s.h) end
end
local function dizer(s: any, pt: string, en: string) -- uma frase curta, so de quem esta bem perto de voce
    if s.d > 13 or B.agora < mundo.fala then return end
    mundo.fala = B.agora + 20
    pcall(vise.subtitle.show, T(pt, en), 2600)
end

-- ------------------------------------------------------------------ correr, filmar, encarar, se abrigar
local function fugir(s: any, x: number, y: number, seg: number, grita: boolean) -- para longe do ponto x, y
    local dx, dy = x - s.x, y - s.y
    local d = max(sqrt(dx * dx + dy * dy), 1)
    s.roteiro = nil
    s.fuga, s.correu = B.agora + seg, true
    s.livre = max(s.livre, B.agora + seg + 4)
    B.ocupar(s.h, seg + 4)
    nat("TASK::TASK_FLEE_COORD", "h,v3,i32,u64->", s.h, s.x + dx / d * 40, s.y + dy / d * 40, s.z, 4, "0x0")
    Em.cara(s.h, "panico", seg + 3, 6)
    conta.fugas += 1
    if s.d < 45 then mundo.vista = s.h end
    if grita and rand() < 0.5 then Em.voz(s.h, "medo") end
end
local function apressar(s: any, x: number, y: number, seg: number): boolean -- vai embora depressa, sem panico
    local dx, dy = s.x - x, s.y - y
    local d = max(sqrt(dx * dx + dy * dy), 1)
    local px, py = s.x + dx / d * 55, s.y + dy / d * 55
    local pz = B.chao(px, py, s.z + 6)
    if not pz or abs(pz - s.z) > 8 then return false end
    B.ir(s.h, px, py, pz, 2)
    roteiro(s, seg, { { seg, function() soltar(s) end } })
    return true
end
local function filmar(s: any, x: number, y: number, seg: number, cara: string, fim: (() -> ())?)
    conta.filmando += 1
    roteiro(s, seg + 2, {
        { 0, function() B.virar_para(s.h, x, y, s.z, 1500); Em.cara(s.h, cara, seg + 4, 4); if rand() < 0.5 then Em.expressao(s.h, "susto") end end },
        { 1.3, function() B.cenario(s.h, um(FILMAR), seg + 8); if rand() < 0.4 then Em.voz(s.h, "pasmo") end end },
        { seg, function() if fim then fim() else soltar(s) end end },
    })
end
local function encarar(s: any, x: number, y: number, seg: number, gesto: string, cara: string, fim: (() -> ())?)
    roteiro(s, seg + 2, {
        { 0, function() B.virar_para(s.h, x, y, s.z, 1400); Em.cara(s.h, cara, seg + 4, 4) end },
        { 1.2, function() Em.gesto(s.h, gesto); if rand() < 0.4 then Em.voz(s.h, "pasmo") end end },
        { seg, function() if fim then fim() else soltar(s) end end },
    })
end
local ABERTOS = { "mercado", "comida", "cafe", "bar", "bebidas", "posto", "hospital" }
local function abrigar(s: any, x: number, y: number) -- corre para o lugar aberto mais perto; sem nenhum, para longe de x, y
    local melhor, md = nil, 95
    for _, t in ipairs(ABERTOS) do
        local l, d = B.perto_de(t, s.x, s.y, md)
        if l and d < md then melhor, md = l, d end
    end
    local z = if melhor then B.chao(melhor.x, melhor.y, s.z + 4) else nil
    if not melhor or not z or abs(z - s.z) > 6 then fugir(s, x, y, 11 + rand() * 5, false); return end
    B.ir(s.h, melhor.x, melhor.y, z, 2)
    Em.cara(s.h, "assustado", 20, 5)
    local seg = md / 3.6 + 2
    roteiro(s, seg + 25, {
        { seg, function() B.cenario(s.h, um({ "stand_wait", "stand_cellphone", "stand_armscrossed" }), 40); Em.cara(s.h, "preocupado", 26, 4) end },
        { 18 + rand() * 14, function() soltar(s) end },
    })
end

-- ------------------------------------------------------------------ tornado: de longe filma, perto corre
local function enxerga(s: any, x: number, y: number, alto: number): boolean -- ha predio na frente do funil?
    local dx, dy = x - s.x, y - s.y
    local d = max(sqrt(dx * dx + dy * dy), 1)
    local a = min(150, d * 0.8)
    return B.livre(s.x, s.y, s.z + 1.65, s.x + dx / d * a, s.y + dy / d * a, s.z + 1.65 + a * min(alto / d, 0.8))
end
local function zona(s: any): (string?, number)
    local E = B.E
    if (E.tornado or 1e6) > 1.6e4 or not E.tx then return nil, 1e6 end
    local d = dist(s.x, s.y, E.tx, E.ty)
    if d < (if E.tromba then 170 else 480 + 130 * (E.tor_ef or 1)) then return "foge", d end
    if d < 850 + 230 * (E.tor_ef or 1) and not E.tromba then return "medo", d end
    return if d < 7500 then "olha" else nil, d
end
local function com_tornado(s: any, z: string, d: number): boolean
    local E = B.E
    local x, y = E.tx, E.ty
    if z == "foge" then
        if B.agora < s.fuga then return true end
        if not vivo(s, true) then return true end
        if s.travou == nil then
            s.travou = rand() < 0.09
            if s.travou and d > 260 then -- o medo prega a pessoa no lugar por uns segundos; depois ela corre
                encarar(s, x, y, 3 + rand() * 2, "medo", "panico", function() fugir(s, x, y, 12 + rand() * 5, true) end)
                return true
            end
        end
        fugir(s, x, y, 11 + rand() * 6, true)
        dizer(s, um({ "Corre! Corre!", "Tá vindo pra cá! Sai daí!", "Meu Deus, corre!" }), um({ "Run! Run!", "It's coming this way! Move!", "Oh my God, run!" }))
        return true
    end
    if z == "medo" then
        if s.roteiro or B.agora < s.fuga then return true end
        if not vivo(s, true) then return true end
        if not s.filmou and s.b > 0.5 and B.comum(s.h, true) and enxerga(s, x, y, 600) then
            s.filmou = true
            filmar(s, x, y, 4.5 + rand() * 4.5, "choque", function() fugir(s, E.tx or x, E.ty or y, 12 + rand() * 5, true) end)
            dizer(s, um({ "Olha o tamanho disso!", "É um tornado de verdade!", "Não acredito no que eu tô vendo..." }), um({ "Look at the size of that!", "That's a real tornado!", "I can't believe what I'm seeing..." }))
        elseif rand() < 0.45 then abrigar(s, x, y) -- entra debaixo do primeiro teto que achar
        else fugir(s, x, y, 10 + rand() * 6, rand() < 0.5) end
        return true
    end
    if s.roteiro or B.agora < s.livre or B.agora < s.olhou then return false end
    s.olhou = B.agora + 30 + rand() * 45
    if rand() < (if E.noite then 0.25 else 0.75) * (if d < 3800 then 1 else 0.65) and B.comum(s.h) and enxerga(s, x, y, 700) then
        if s.b > 0.4 then
            filmar(s, x, y, 8 + rand() * 9, if rand() < 0.5 then "choque" else "curioso", if d < 2600 and s.a < 0.5 then function() if not apressar(s, x, y, 14) then soltar(s) end end else nil)
            dizer(s, um({ "Olha aquilo ali!", "Tá vendo aquele funil?", "Filma! Filma isso!" }), um({ "Look at that!", "You see that funnel?", "Are you filming this?" }))
        else encarar(s, x, y, 5 + rand() * 5, "choque", "assustado", if s.a < 0.5 then function() if not apressar(s, x, y, 15) then soltar(s) end end else nil) end
        return true
    end
    return false
end
-- quem dirige perto dele tambem foge: acelera para longe
local carros: { [string]: number } = {}
local prox_carros = 0.0
local function cuidar_motoristas()
    if B.agora < prox_carros then return end
    prox_carros = B.agora + 0.9
    local E = B.E
    if (E.tornado or 1e6) > 1700 or not E.tx or E.tromba then return end
    for h, t in pairs(carros) do if B.agora > t then carros[h] = nil end end
    local feitos = 0
    for _, c in ipairs(B.listar("carro", eu.x, eu.y, eu.z, 140, 40)) do
        if not carros[c] and c ~= eu.carro and not B.meus[c] then
            local x, y = B.onde(c)
            if x and dist(x, y, E.tx, E.ty) < 420 + 110 * (E.tor_ef or 1) then
                carros[c] = B.agora + 14
                local ok, m = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", c, -1)
                if ok and B.valido(m) and m ~= eu.jog and B.inteira(m) and not B.sim("ENTITY::IS_ENTITY_DEAD", m) then
                    local ok2, tipo = nat("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->i32", m)
                    if ok2 and tipo == 6 then
                        local _, _, z = B.onde(c)
                        local dx, dy = E.tx - x, E.ty - y
                        local d = max(sqrt(dx * dx + dy * dy), 1)
                        nat("TASK::TASK_FLEE_COORD", "h,v3,i32,u64->", m, x + dx / d * 40, y + dy / d * 40, z, 4, "0x0")
                        Em.cara(m, "panico", 12, 6)
                        conta.carros += 1
                        feitos += 1
                        if feitos >= 2 then return end
                    end
                end
            end
        end
    end
end

-- ------------------------------------------------------------------ depois que ele passa
local function abracar(s: any): boolean -- dois que passaram pelo mesmo susto
    if not K then return false end
    local outro, md = nil, 9
    for _, o in ipairs(perto) do
        if o ~= s and not o.roteiro and B.agora >= o.livre then
            local d = dist(o.x, o.y, s.x, s.y)
            if d < md and abs(o.z - s.z) < 0.6 and B.comum(o.h) then outro, md = o, d end
        end
    end
    if not outro then return false end
    local sx = function(h: any): string return if Em.homem(h) then "m" else "f" end
    for _, nome in ipairs({ "abraco_longo", "abraco", "tapinha", "braco" }) do
        local l = if K.tem(nome) then K.papeis(nome, { s.h, outro.h }, sx) else nil
        if l then
            local c = K.tocar(nome, l, (s.x + outro.x) / 2, (s.y + outro.y) / 2, (s.z + outro.z) / 2, B.rumo(s.x, s.y, outro.x, outro.y), function() soltar(s); soltar(outro) end)
            if c then
                for _, p in ipairs({ s, outro }) do
                    p.passou, p.livre = mundo.n_passou, B.agora + 40
                    B.ocupar(p.h, 30)
                    Em.cara(p.h, "triste", 22, 4)
                end
                return true
            end
        end
    end
    return false
end
local function depois_dele(s: any): boolean
    local p = mundo.passou
    if not p or B.agora > p.ate or s.passou == mundo.n_passou or s.d > 90 or rand() > 0.35 then return false end
    if not B.comum(s.h) then return false end
    s.passou = mundo.n_passou
    conta.depois += 1
    local r = rand()
    if r < 0.28 and abracar(s) then return true end
    if r < 0.48 then
        Em.cara(s.h, "triste", 16, 4)
        B.cenario(s.h, "stand_cellphone", 20)
        dizer(s, um({ "Mãe? Eu tô bem. Eu tô bem.", "Oi, sou eu. Tá tudo bem, já passou." }), um({ "Mom? I'm okay. I'm okay.", "Hey, it's me. I'm fine, it's over." }))
        roteiro(s, 14, { { 12 + rand() * 5, function() Em.cara(s.h, "satisfeito", 12, 4); soltar(s) end } })
    elseif r < 0.64 then filmar(s, p.x, p.y, 7 + rand() * 6, "triste")
    elseif r < 0.82 then
        Em.voz(s.h, "suspiro")
        encarar(s, p.x, p.y, 5.5, "alivio", "satisfeito")
        dizer(s, um({ "Passou... graças a Deus.", "Achei que era o fim." }), um({ "It's over... thank God.", "I thought that was it." }))
    else encarar(s, p.x, p.y, 7.5, "triste", "triste") end
    return true
end

-- ------------------------------------------------------------------ alerta no celular: o seu e o de quem esta em volta tocam quase juntos
local function achar(t: string, l: { string }): boolean
    for _, p in ipairs(l) do if string.find(t, p, 1, true) then return true end end
    return false
end
local function classificar(t: string): string?
    if achar(t, { "VIGIL", "WATCH", "O olho", "The eye" }) then return nil end -- vigilancia e so recado: nao toca
    if achar(t, { "TORNADO" }) then return "tornado" end
    if achar(t, { "FURAC", "furacão", "HURRICANE", "hurricane" }) then return "furacao" end
    if achar(t, { "ENCHENTE", "INUNDA", "FLOOD", "ALAGA" }) then return "enchente" end
    if achar(t, { "TEMPESTADE", "THUNDERSTORM" }) then return "severa" end
    return nil
end
vise.events.on("leonida:alerta", function(m)
    local tipo = if type(m) == "table" then classificar(tostring(m.texto or "")) else nil
    if tipo and B.agora - (mundo.alerta_em[tipo] or -1e9) > 45 then
        mundo.alerta_em[tipo] = B.agora
        mundo.alerta = tipo
    end
end)
local QUANTOS = { tornado = 0.85, furacao = 0.75, enchente = 0.6, severa = 0.25 }
local function decidir(s: any, tipo: string) -- leu o recado: e agora?
    local E, r = B.E, rand()
    local x, y = E.mx or eu.x, E.my or eu.y
    if E.tempestade == nil then x, y = s.x + math.sin(math.rad(E.dir or 90)) * 400, s.y + math.cos(math.rad(E.dir or 90)) * 400 end
    if tipo == "tornado" then
        if r < 0.3 then
            local corre = function() if s.a < 0.6 then abrigar(s, x, y) else soltar(s) end end
            if enxerga(s, x, y, 900) then encarar(s, x, y, 5 + rand() * 3, "susto", "preocupado", corre) else corre() end
            dizer(s, "Aviso de tornado... é aqui perto!", "Tornado warning... that's right here!")
        elseif r < 0.82 then abrigar(s, x, y)
        else soltar(s) end
    elseif tipo == "furacao" then
        if r < 0.4 then if not apressar(s, x, y, 16) then soltar(s) end
        elseif r < 0.65 then
            dizer(s, "Você viu o alerta? Vou pra casa agora.", "Did you see the alert? I'm heading home now.")
            roteiro(s, 11, { { 9 + rand() * 5, function() soltar(s) end } })
        else soltar(s) end
    elseif r < 0.5 then abrigar(s, x, y)
    else soltar(s) end
end
local function olhar_celular(s: any, tipo: string)
    if s.roteiro or B.agora < s.fuga or not presente(s) then return end
    conta.celular += 1
    Em.cara(s.h, "preocupado", 14, 4)
    if not B.comum(s.h) then return end -- sentado ou ocupado: so o rosto muda
    if rand() < 0.35 then Em.expressao(s.h, "susto") end
    B.cenario(s.h, "stand_cellphone", 16)
    roteiro(s, 14, { { 4.5 + rand() * 4, function() decidir(s, tipo) end } })
end
local function soar(tipo: string)
    if tipo ~= "severa" then -- tempestade comum so vira recado no app; estes tres tocam em todo mundo
        B.tocar("alerta_celular", eu.x, eu.y, eu.z + 1, 0.55, 2.5, 24)
        Em.cara(eu.jog, "preocupado", 14, 4)
        if B.E.vibrar ~= false then
            for _, t in ipairs({ 0, 0.9, 1.4, 2.3, 3.2, 3.7 }) do depois(t, function() nat("PAD::SET_CONTROL_SHAKE", "i32,i32,i32->", 0, 320, 150) end) end
        end
        local n = 0
        table.sort(perto, function(a: any, b: any) return a.d < b.d end)
        for _, s in ipairs(perto) do
            if s.d > 3 and s.d < 42 and n < 5 then
                n += 1
                depois(0.3 + rand() * 2.4, function() B.tocar("alerta_celular", s.x, s.y, s.z + 1, 0.5, 2, 26) end)
            end
        end
    end
    for _, s in ipairs(perto) do
        if s.d < 80 and rand() < (QUANTOS[tipo] or 0.3) then depois(0.7 + rand() * 3.6, olhar_celular, s, tipo) end
    end
end

-- ------------------------------------------------------------------ raio perto, luz que cai e volta
local function gesto_curto(s: any, gesto: string, cara: string, seg_cara: number): boolean -- para, faz e segue andando
    local dur = Em.gesto(s.h, gesto)
    if not dur then return false end
    conta.gestos += 1
    Em.cara(s.h, cara, seg_cara, 3)
    roteiro(s, dur, { { dur + 0.15, function() if vivo(s) then B.passear(s.h) end end } })
    return true
end
local function levar_susto(s: any, km: number)
    if s.roteiro or B.agora < s.fuga or not presente(s) then return end
    conta.sustos += 1
    Em.expressao(s.h, "susto")
    Em.cara(s.h, "assustado", 5 + rand() * 5, 5)
    if rand() < (if km < 0.8 then 0.55 else 0.25) then Em.voz(s.h, if km < 0.8 and rand() < 0.6 then "medo" else "pasmo") end
    if not B.comum(s.h) then return end
    if km < 0.6 and s.a < 0.4 then abrigar(s, s.x + rand() - 0.5, s.y + rand() - 0.5); return end
    gesto_curto(s, if km < 1 then "choque" else "susto", "assustado", 8)
    if km < 1.2 then dizer(s, um({ "Nossa! Essa foi perto!", "Caramba, que susto!" }), um({ "Whoa! That was close!", "Jeez, that scared me!" })) end
end
local function trovao(km: number)
    if km < 1.7 and B.E.abrigado ~= true then -- quem voce controla tambem leva o susto
        Em.expressao(eu.jog, "susto")
        Em.cara(eu.jog, "assustado", 4, 5)
        if km < 1.1 then pcall(vise.events.emit, "leonida:gesto", { nome = "susto", quieto = 0.5, espera = 0.3 }) end
    end
    for _, s in ipairs(perto) do
        if s.d < 75 and rand() < clamp(1.12 - km * 0.42, 0.05, 0.95) * (1.2 - 0.6 * s.a) then depois(rand() * 0.4, levar_susto, s, km) end
    end
end
local function luz_mudou(caiu: boolean)
    if B.E.noite then Em.expressao(eu.jog, if caiu then "susto" else "alivio") end
    for _, s in ipairs(perto) do
        if s.d < 60 and rand() < (if caiu then (if B.E.noite then 0.6 else 0.2) else 0.65) then
            depois(0.3 + rand() * 1.8, function()
                if s.roteiro or B.agora < s.fuga or not presente(s) then return end
                if caiu then
                    Em.expressao(s.h, "susto")
                    Em.voz(s.h, if rand() < 0.5 then "pasmo" else "palavrao")
                    if B.comum(s.h) then gesto_curto(s, "susto", "frustrado", 25) else Em.cara(s.h, "frustrado", 25, 3) end
                    dizer(s, "Acabou a luz...", "Power's out...")
                else
                    B.falar(s.h, "festa")
                    if B.comum(s.h) then gesto_curto(s, "alivio", "contente", 25) else Em.cara(s.h, "contente", 25, 3) end
                    dizer(s, "Voltou a luz! Até que enfim!", "Power's back! Finally!")
                end
            end)
        end
    end
end

-- os primeiros pingos e o fim do aguaceiro: muita gente reage junto, cada um no seu tempo
local function chuva_mudou(comecou: boolean)
    for _, s in ipairs(perto) do
        if s.d < 60 and comecou then s.clima = min(s.clima, B.agora + 0.5 + rand() * 7)
        elseif s.d < 60 and rand() < 0.35 then
            depois(1 + rand() * 16, function()
                if s.roteiro or B.agora < s.fuga or not presente(s) then return end
                if B.comum(s.h) then gesto_curto(s, "alivio", "contente", 20) else Em.cara(s.h, "contente", 20, 2) end
                if rand() < 0.4 then dizer(s, um({ "Passou. Agora dá pra ir.", "Olha, parou!" }), um({ "It stopped. Let's go.", "Hey, it stopped!" })) end
            end)
        end
    end
end

-- ------------------------------------------------------------------ o que o tempo faz com o corpo e com a cara de cada um
local function clima(s: any): boolean
    if B.agora < s.clima or s.d > 60 then return false end
    s.clima = B.agora + 18 + rand() * 36
    local E = B.E
    local vento, chuva, sens = (E.vento or 0) * 3.6, E.chuva or 0, E.sens or 26 -- vento em km/h (o estado do mod vem em m/s)
    local gesto, cara, p, pt, en = nil, nil, 0, nil, nil
    if vento >= 42 then gesto, cara, p, pt, en = "vento", "vento", clamp((vento - 25) / 60, 0.25, 0.85), um({ "Que ventania!", "Segura o chapéu!" }), um({ "This wind is crazy!", "Hold on to your hat!" })
    elseif chuva > 0.5 then gesto, cara, p, pt, en = "chuva_forte", "vento", 0.5, "Que chuva é essa!", "Where did this rain come from!"
    elseif chuva > 0.14 then gesto, cara, p, pt, en = "chuva", "frustrado", 0.35, "E eu sem guarda-chuva...", "And me without an umbrella..."
    elseif sens >= 35 then gesto, cara, p, pt, en = if rand() < 0.6 then "suor" else "abanar", "exausto", 0.45, um({ "Que calor é esse...", "Tá de derreter." }), um({ "This heat...", "I'm melting out here." })
    elseif sens >= 31.5 and (E.sf or 0) > 0.3 then gesto, cara, p = if rand() < 0.6 then "suor" else "abanar", "cansado", 0.25
    elseif mundo.fumaca and B.agora < mundo.fumaca.ate and dist(s.x, s.y, mundo.fumaca.x, mundo.fumaca.y) < 60 then gesto, cara, p, pt, en = "fumaca", "enjoo", 0.35, "Que fumaça...", "All this smoke..."
    elseif B.S.areia and (E.sargaco or 0) > 0.55 and rand() < 0.5 then gesto, cara, p, pt, en = "mau_cheiro", "nojo", 0.3, "Que cheiro de alga podre...", "That seaweed stinks..."
    elseif sens <= 13 then
        Em.cara(s.h, "vento", 25, 2) -- frio: a cara fechada; os bracos cruzados ficam com os moradores (leonida_sentir)
        if rand() < 0.25 then dizer(s, um({ "Que frio! Nem parece Leonida.", "Cadê o meu casaco..." }), um({ "It's freezing! This is not Leonida.", "I need my coat..." })) end
        return false
    elseif (E.sf or 0) > 0.45 and sens > 20 and sens < 30 and vento < 28 then gesto, cara, p = "sol", "contente", 0.13 end
    if not gesto or rand() > p or not B.comum(s.h) or not livre_acima(s) then return false end
    if not gesto_curto(s, gesto, cara :: string, 14) then return false end
    if gesto == "suor" and rand() < 0.3 then Em.voz(s.h, "suspiro") elseif gesto == "fumaca" then Em.voz(s.h, "tosse") end
    if pt and rand() < 0.5 then dizer(s, pt, en :: string) end
    return true
end
-- no olho do furacao o vento some e o ceu abre por um tempo: quem sai olha para cima e filma, e sempre tem alguem avisando que ainda falta a outra metade
local function no_olho(s: any): boolean
    if B.E.olho ~= true or s.d > 60 or B.agora < (s.olho or 0) then return false end
    s.olho = B.agora + 50 + rand() * 70
    if rand() > 0.6 or not B.comum(s.h) or not livre_acima(s) then return false end
    local seg, avisa = 6 + rand() * 8, rand() < 0.4
    roteiro(s, seg + 2, {
        { 0, function() B.parar(s.h); Em.cara(s.h, if avisa then "preocupado" else "choque", seg + 8, 4) end },
        { 0.5, function()
            if avisa then Em.gesto(s.h, "alivio") else conta.filmando += 1; B.cenario(s.h, "stand_cellphone_camera_overhead", seg + 4) end
            if rand() < 0.35 then Em.voz(s.h, "pasmo") end
        end },
        { 1.6, function()
            if avisa then dizer(s, um({ "É o olho. Ainda falta a outra metade!", "Não acabou, não. Volta pra dentro!" }), um({ "It's the eye. The other half is still coming!", "It's not over. Get back inside!" }))
            else dizer(s, um({ "Acabou?", "Que silêncio estranho...", "Olha esse céu no meio do furacão!" }), um({ "Is it over?", "It's so quiet...", "Look at that sky, right in the middle of it!" })) end
        end },
        { seg, function() soltar(s) end },
    })
    return true
end
-- a cara de um dia comum: depende da hora, do dia da semana, do tempo, do que passou por aqui e do jeito da pessoa
local function humor(s: any)
    if B.agora < s.humor or s.d > 45 then return end
    s.humor = B.agora + 45 + rand() * 60
    local E = B.E
    local h, sens = E.hf or 12, E.sens or 26
    local ruim = E.sem_luz == true or (E.chuva or 0) > 0.2 or E.apos_furacao ~= nil and E.apos_furacao ~= false
    local bom = (if ruim then 0.12 else 0.42) + (if E.fds then 0.14 else 0) + (if B.S.areia then 0.2 else 0) + (s.c - 0.5) * 0.5
    local r = rand()
    if r < bom then Em.cara(s.h, if rand() < 0.55 then "contente" else "satisfeito", 40 + rand() * 40, 1); if rand() < 0.12 and s.d < 25 then Em.voz(s.h, "riso") end; return end
    r = rand()
    local cara: string? = nil
    if E.apos_furacao and r < 0.5 then cara = if r < 0.28 then "triste" else "cansado"
    elseif (E.falta_furacao or 999) < 48 and r < 0.55 then cara = "preocupado"
    elseif E.sem_luz and r < 0.4 then cara = "frustrado"
    elseif sens > 33 and r < 0.4 then cara = "cansado"
    elseif (h < 8 or h > 23) and r < 0.35 then cara = "sono"; if s.d < 25 then Em.expressao(s.h, "bocejo") end
    elseif not E.fds and ((h > 7 and h < 9.2) or (h > 16.8 and h < 18.8)) and r < 0.35 then cara = if r < 0.18 then "nervoso" else "cansado"
    elseif r < 0.1 then cara = "tedio" elseif r < 0.16 then cara = "preocupado" elseif r < 0.2 then cara = "triste" elseif r < 0.23 then cara = "bravo" end
    if cara then Em.cara(s.h, cara, 35 + rand() * 40, 1) end
end

-- ceu bonito (o sol nascendo no mar, se pondo na baia) ou arco-iris: tem sempre quem pare para fotografar
local function ceu_bonito(s: any): boolean
    if B.agora < (s.ceu or 0) or s.d > 60 then return false end
    s.ceu = B.agora + 25 + rand() * 30
    local E = B.E
    local h = E.hf or 12
    local sol = (abs(h - (E.poe or 18.3)) < 0.45 or abs(h - (E.nasce or 7)) < 0.4) and (E.sz or 1) < 0.2 and (E.chuva or 0) < 0.05 and (E.sf or 0) > 0.03
    local arco = B.agora < (mundo.arco or 0)
    if not sol and not arco or s.b < 0.5 or rand() > (if arco then 0.3 else 0.12) * (if B.S.areia or (B.S.mar or 1e6) < 250 then 1.6 else 1) then return false end
    local dx, dy = E.sx or 0, E.sy or 0
    if arco then dx, dy = -dx, -dy end -- o arco-iris fica sempre do lado oposto ao sol
    local n = sqrt(dx * dx + dy * dy)
    if n < 0.05 or not B.comum(s.h) or not B.livre(s.x, s.y, s.z + 1.6, s.x + dx / n * 45, s.y + dy / n * 45, s.z + 9) then return false end
    s.ceu = B.agora + 400
    Em.expressao(s.h, "satisfeito")
    filmar(s, s.x + dx / n * 200, s.y + dy / n * 200, 7 + rand() * 8, "contente")
    dizer(s, if arco then "Olha o arco-íris!" else "Que céu lindo...", if arco then "Look, a rainbow!" else "What a gorgeous sky...")
    return true
end

-- ------------------------------------------------------------------ Jason e Lucia: a cara e o corpo de quem voce controla
local dele: any = { prox = 0.0, gesto = 0.0, viu = -1e9, v = 0.0, bocejo = 0.0, mexeu = 0.0, x = 0.0, y = 0.0, passou = 0 }
local function pedir_gesto(nome: string, quieto: number) -- quem faz e o leonida_viva: so com ele parado, livre, e para no primeiro toque seu
    pcall(vise.events.emit, "leonida:gesto", { nome = nome, quieto = quieto, espera = 1.6 })
end
local function cuidar_dele()
    local E, j = B.E, eu.jog
    if eu.carro and dele.v - eu.v > 5 and B.dt < 0.15 then -- batida: perdeu 18 km/h ou mais num instante
        Em.expressao(j, "susto")
        Em.cara(j, if rand() < 0.6 then "bravo" else "assustado", 9, 5)
    end
    dele.v = if eu.carro then eu.v else 0
    if B.agora < dele.prox then return end
    dele.prox = B.agora + 0.7
    if dist(eu.x, eu.y, dele.x, dele.y) > 0.6 then dele.x, dele.y, dele.mexeu = eu.x, eu.y, B.agora end
    local fora = E.abrigado ~= true and not eu.carro
    local vento, chuva, sens, h = (E.vento or 0) * 3.6, E.chuva or 0, E.sens or 26, E.hf or 12
    local td = if E.tx then E.tornado or 1e6 else 1e6
    local do_corpo = E.cara
    local p = mundo.passou
    local cara: string?, forca = nil, 0
    local gesto: string?, quieto, cada = nil, 2.5, 45
    if td < 9000 and fora then
        if B.agora - dele.viu > 600 then dele.primeira = B.agora; dele.gesto = 0 end
        dele.viu = B.agora
    end
    if td < 700 and not E.tromba then cara, forca = "panico", 6
    elseif do_corpo == "panico" or do_corpo == "assustado" or (td < 2200 and not E.tromba) then cara, forca = do_corpo or "assustado", 5
    elseif td < 9000 and fora then
        cara, forca = if B.agora - (dele.primeira or 0) < 25 then "choque" else "preocupado", 4
        gesto, quieto, cada = "choque", 1, 1e3
    elseif p and dele.passou ~= mundo.n_passou and B.agora < p.ate then
        dele.passou, dele.triste = mundo.n_passou, { x = p.x, y = p.y, ate = B.agora + 900 }
        Em.expressao(j, "alivio")
        cara, forca, gesto, quieto, cada, dele.gesto = "satisfeito", 4, "alivio", 0.8, 20, 0
    elseif dele.triste and B.agora < dele.triste.ate and dist(eu.x, eu.y, dele.triste.x, dele.triste.y) < 260 then cara, forca = "triste", 4 -- diante do estrago
    elseif fora and E.olho == true then cara, forca = if h % 1 < 0.35 then "choque" else "curioso", 3 -- no olho: parou tudo de repente
    elseif fora and (vento >= 42 or E.furacao == "landfall") then cara, forca, gesto, cada = "vento", 3, "vento", 40
    elseif fora and chuva > 0.5 then cara, forca, gesto, cada = "vento", 3, "chuva_forte", 40
    elseif fora and sens >= 33 then cara, forca, gesto, cada = "cansado", 3, if rand() < 0.6 then "suor" else "abanar", 60 -- (antes do cansaco: no calor forte ele tambem esta cansado, e nunca enxugava o suor)
    elseif do_corpo == "cansado" then cara, forca = "cansado", 3
    elseif do_corpo == "contente" or (E.alcool or 0) > 0.35 then cara, forca = "contente", 2
    elseif fora and chuva > 0.14 then cara, forca, gesto, cada = "frustrado", 2, "chuva", 60
    elseif fora and sens <= 10 then cara, forca = "vento", 2
    elseif E.sem_luz and E.noite then cara, forca = "preocupado", 1
    elseif (E.energia or 80) < 28 or ((h > 23.5 or h < 5) and (E.energia or 80) < 55) then
        cara, forca = "sono", 1
        if B.agora > dele.bocejo then dele.bocejo = B.agora + 70 + rand() * 90; Em.expressao(j, "bocejo") end
    elseif (E.fome or 80) < 20 or (E.sede or 80) < 20 then cara, forca = "frustrado", 1
    elseif fora and (E.sf or 0) > 0.3 and sens > 20 and sens < 31 and vento < 28 then
        if (B.S.mar or 1e6) < 200 or E.no_mato then cara, forca = "satisfeito", 1 end
        gesto, quieto, cada = "sol", 7, 140
    end
    if not cara and B.agora - dele.mexeu > 90 and not eu.carro then cara, forca = "tedio", 1 end
    if cara then Em.cara(j, cara, 3, forca) end
    if gesto and B.agora >= dele.gesto and B.agora - dele.mexeu > quieto then
        dele.gesto = B.agora + cada * (0.7 + rand() * 0.6)
        pedir_gesto(gesto, quieto)
    end
end

-- ------------------------------------------------------------------ o que mudou no mundo desde a ultima olhada
local prox_mundo = 0.0
local function ver_mundo()
    if B.agora < prox_mundo then return end
    prox_mundo = B.agora + 0.2
    local E = B.E
    if mundo.alerta then local t = mundo.alerta; mundo.alerta = nil; soar(t) end
    local rs = E.raio_seg or 1e6
    if rs < mundo.raio_ant - 0.4 and rs < 4 and (E.raio_km or 99) < 2.6 then depois(max(E.raio_km / 0.343 - rs, 0), trovao, E.raio_km) end
    mundo.raio_ant = rs
    -- arco-iris: sol baixo de um lado e chuva do outro (ou que acabou de passar). O jogo desenha o arco; aqui so se sabe que ele deve estar la
    if (E.chuva or 0) > 0.04 then mundo.choveu = B.agora end
    if (E.sf or 0) > 0.45 and (E.sz or 1) > 0.05 and (E.sz or 1) < 0.62 and (E.chuva or 0) < 0.45 and B.agora - (mundo.choveu or -1e9) < 75 then mundo.arco = max(mundo.arco or 0, B.agora + 3) end
    local sem = E.sem_luz == true or E.escuro == true -- a cidade toda, ou so este pedaco (o tornado derrubou os postes)
    if mundo.luz ~= nil and sem ~= mundo.luz and E.num == mundo.dia and abs((E.hf or 0) - (mundo.hora or 0)) < 0.5 then luz_mudou(sem) end
    local chove = (E.chuva or 0) > (if mundo.chove then 0.05 else 0.14)
    if mundo.chove ~= nil and chove ~= mundo.chove and E.num == mundo.dia and abs((E.hf or 0) - (mundo.hora or 0)) < 0.5 then chuva_mudou(chove) end
    mundo.chove = chove
    mundo.luz, mundo.dia, mundo.hora = sem, E.num, E.hf
    local t = E.tornado or 1e6
    if t < 1.6e4 and E.tx then
        local u = mundo.ultimo or { d = 1e6 }
        mundo.ultimo = u
        u.x, u.y, u.em, u.tromba = E.tx, E.ty, B.agora, E.tromba == true
        if t < u.d then u.d, u.px, u.py = t, E.tx, E.ty end
    elseif mundo.ultimo and B.agora - mundo.ultimo.em > 4 then
        local u = mundo.ultimo
        mundo.ultimo = nil
        if u.d < 2600 and not u.tromba then
            mundo.n_passou += 1
            mundo.passou = { x = u.px, y = u.py, ate = B.agora + 260 }
            for _, s in pairs(fichas) do s.filmou, s.travou, s.fuga = false, nil, min(s.fuga, B.agora + 2) end
        end
    end
end

local vez = 0
local function cuidar_pessoa()
    if #perto == 0 then return end
    vez = vez % #perto + 1
    local s = perto[vez]
    if B.agora - s.visto > 3 then return end
    local z, d = zona(s)
    if z == "foge" and B.agora >= s.fuga and not (s.roteiro and s.travou) then com_tornado(s, z, d); return end
    if s.roteiro then
        if not B.existe(s.h) then s.roteiro = nil else andar_roteiro(s) end
        return
    end
    if B.agora < s.prox then return end
    s.prox = B.agora + 0.6 + rand() * 0.7
    if z and com_tornado(s, z, d) then return end
    if s.correu and B.agora >= s.fuga then -- saiu do perigo: para de correr, ainda assustado, e segue a vida
        s.correu = false
        if vivo(s) then
            B.parar(s.h)
            B.passear(s.h)
            Em.cara(s.h, "assustado", 25, 5)
            if rand() < 0.3 then Em.voz(s.h, "suspiro") end
        end
        return
    end
    if B.agora >= s.livre and B.agora >= s.fuga then
        if depois_dele(s) or no_olho(s) or clima(s) or ceu_bonito(s) then return end
    end
    if B.agora >= s.fuga and s.d < 45 and B.agora >= s.humor and presente(s) then humor(s) end
end
local em_missao = false
vise.on_tick(function()
    if not B.quadro() then return end
    Em.cuidar()
    if K then B.parte("cenas", K.cuidar) end
    if B.E.missao == true then
        if not em_missao then em_missao = true; table.clear(agenda); for _, s in pairs(fichas) do if s.roteiro then soltar(s) end end; Em.limpar() end
        return
    end
    em_missao = false
    B.parte("gente", ver_gente)
    B.parte("mundo", ver_mundo)
    B.parte("agenda", cuidar_agenda)
    for _ = 1, 2 do B.parte("pessoa", cuidar_pessoa) end
    B.parte("motoristas", cuidar_motoristas)
    B.parte("dele", cuidar_dele)
end)
vise.events.on("leonida:fumaca", function(m) if type(m) == "table" and tonumber(m.x) then mundo.fumaca = { x = m.x, y = m.y, ate = B.agora + 7 } end end)
vise.events.on("leonida:arco_iris", function(m) mundo.arco = B.agora + (if type(m) == "table" then tonumber(m.seg) or 60 else 60) end)
pcall(vise.exports.provide, "leonida.reacoes", function()
    local t = table.clone(conta) :: any
    t.perto, t.caras, t.vista = #perto, Em.n, mundo.vista
    return t
end)
vise.on_unload(function()
    for _, s in pairs(fichas) do if s.roteiro then pcall(soltar, s) end end
    if K then pcall(K.limpar) end
    pcall(Em.limpar)
    pcall(vise.exports.revoke, "leonida.reacoes")
    B.encerrar()
end)
pcall(function()
    (vise :: any).__bancada.reacoes = { fichas = fichas, perto = perto, mundo = mundo, conta = conta, Em = Em, classificar = classificar, soar = soar, trovao = trovao, luz_mudou = luz_mudou, B = B, humor = humor, clima = clima }
end)
log("carregado: as pessoas sentem o que acontece em volta")
