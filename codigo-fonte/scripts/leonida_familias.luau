-- Leonida Viva: casais, familias com filhos, avos com netos e amigos na rua (24/12/2026). Script proprio.
--  * Cada grupo nasce longe da camera, numa calcada, e tem um programa de acordo com a hora, o dia e o lugar:
--    levar o filho para a escola, passear na praca, olhar vitrine, comer, sentar no banco, tirar foto, jantar fora,
--    igreja no domingo, praia. Andam lado a lado, no passo do mais lento, e esperam quem ficou para tras.
--  * A crianca corre na frente e volta, brinca em volta dos pais, cumprimenta. Os casais se abracam e se beijam no rosto.
--  * Crianca so aparece de dia, com pai, mae ou avos, longe de bar, uma familia por vez, e nada a machuca. Ao menor
--    sinal de perigo (tiro, arma apontada, policia) a familia vai embora. Nunca durante missao.
--  * Casais, pais com o filho e avos com o neto andam de maos dadas (pose do proprio jogo, ver lib/leonida_maos).
-- O jogo tem poucos modelos de crianca, entao o rosto se repete.

local CFG = { grupos = 2, criancas = true, cenas = true, praia = true, maos = true }

local B = require("leonida_base")("Familias")
local seguro = require("leonida_seguro")("familias", function() return B.agora end, B.log)
local K = require("leonida_cenas")(B, seguro)
local Maos = require("leonida_maos")(B, seguro)
local nat, sim, eu, dist, clamp, log, T = B.nat, B.sim, B.eu, B.dist, B.clamp, B.log, B.T
local rand, floor, min, max, abs, sin, cos = math.random, math.floor, math.min, math.max, math.abs, math.sin, math.cos
local function um(l: { any }): any return l[rand(1, #l)] end
local function entre(v: number, a: number, b: number): boolean return v >= a and v < b end

-- ------------------------------------------------------------------ quem e quem
local MOD: { [string]: { string } } = {
    jm = { "a_m_y_aa_genpop_casual_mixed_mid_00", "a_m_y_aa_streetwear_casual_mixed_mid_00", "a_m_y_aa_hipsterarty_casual_mixed_mid_00", "a_m_y_aa_skatewear_casual_mixed_mid_00", "a_m_y_aa_tourist_casual_mixed_mid_00", "a_m_y_aa_genpopcuban_casual_mixed_mid_00" },
    jf = { "a_f_y_aa_genpop_casual_mixed_mid_00", "a_f_y_aa_streetwear_casual_mixed_mid_00", "a_f_y_aa_hipsterarty_casual_mixed_mid_00", "a_f_y_aa_skatewear_casual_mixed_mid_00", "a_f_y_aa_touristgeneral_mixed_mixed_mid_00" },
    am = { "a_m_x_aa_genpop_casual_mixed_mid_00", "a_m_x_aa_daywear_casual_mixed_mid_00", "a_m_x_aa_localdaywear_casual_mixed_mid_00", "a_m_x_aa_touristdaywear_casual_mixed_mid_00", "a_m_x_aa_genpopcuban_casual_mixed_mid_00", "a_m_x_aa_househusbands_casual_mixed_high_00", "a_m_x_aa_genpopbasic_mixed_mixed_low_00" },
    af = { "a_f_x_aa_genpop_casual_mixed_mid_00", "a_f_x_aa_daywear_casual_mixed_mid_00", "a_f_x_aa_localdaywear_casual_mixed_mid_00", "a_f_x_aa_touristdaywear_casual_mixed_mid_00", "a_f_x_aa_genpopcuban_casual_mixed_mid_00", "a_f_x_aa_genpopbasic_mixed_mixed_low_00" },
    im = { "a_m_o_aa_genpopretireecasual_mixed_mixed_mid_00", "a_m_o_aa_retireeparty_mixed_mixed_mid_00", "a_m_o_aa_genpopcuban_mixed_mixed_mid_00" },
    ["if"] = { "a_f_o_aa_genpopretireecasual_mixed_mixed_mid_00", "a_f_o_aa_retireeparty_mixed_mixed_mid_00", "a_f_o_aa_genpopcuban_mixed_mixed_mid_00" },
    nm = { "a_m_x_aa_daywearelegant_mixed_mixed_high_00", "a_m_y_aa_nightlife_casual_mixed_mid_00", "a_m_x_aa_internationalbros_nightlife_mixed_mid_00", "a_m_y_aa_localnightlife_casual_mixed_mid_00" },
    nf = { "a_f_x_aa_localrefined_nightlife_mixed_high_00", "a_f_x_aa_daywearelegant_mixed_mixed_high_00", "a_f_y_aa_nightlife_casual_mixed_mid_00", "a_f_y_aa_localnightlife_casual_mixed_mid_00" },
    pm = { "a_m_x_aa_localbeachpop_mixed_mixed_mid_00", "a_m_x_aa_touristbeachpop_mixed_mixed_mid_00", "a_m_x_aa_touristdaywear_casual_mixed_mid_00" },
    pf = { "a_f_x_aa_localbeachpop_mixed_mixed_mid_00", "a_f_x_aa_touristbeachpop_mixed_mixed_mid_00", "a_f_x_aa_touristdaywear_casual_mixed_mid_00" },
    rm = { "a_m_x_aa_genpoprural_mixed_mixed_mid_00", "a_m_x_aa_genpopcountryrural_casual_mixed_mid_00" },
    rf = { "a_f_x_aa_genpoprural_mixed_mixed_mid_00", "a_f_x_aa_genpopcountryrural_casual_mixed_mid_00" },
    c = { "cs_rafanavarro", "cs_rafanavarro", "cs_tomas_kid", "cs_tomas_toddler" }, -- as criancas que o jogo tem
}
local sem: { [string]: boolean } = {} -- modelos que este jogo nao tem (ou que nao andam)
do
    local ok, s = pcall(vise.storage.get, "sem_modelo")
    if ok and type(s) == "table" then sem = s end
end
local function modelo(t: string): string?
    local l = {}
    for _, m in ipairs(MOD[t]) do if not sem[m] then table.insert(l, m) end end
    return if #l > 0 then um(l) else nil
end
-- membros: tipo de modelo e lugar em relacao a quem vai na frente (x para a direita, y para a frente)
local TIPOS: any = {
    jovens = { m = { { "jm", 0, 0 }, { "jf", 0.72, 0.05 } }, casal = true },
    casal = { m = { { "am", 0, 0 }, { "af", 0.74, 0.05 } }, casal = true },
    casal_f = { m = { { "jf", 0, 0 }, { "jf", 0.72, 0 } }, casal = true },
    casal_m = { m = { { "jm", 0, 0 }, { "jm", 0.76, 0 } }, casal = true },
    idosos = { m = { { "im", 0, 0 }, { "if", 0.7, 0 } }, casal = true, passo = 0.8 },
    noite = { m = { { "nm", 0, 0 }, { "nf", 0.72, 0 } }, casal = true },
    familia = { m = { { "am", 0, 0 }, { "c", 0.62, 0.35 }, { "af", 1.25, 0 } }, casal = true, crianca = true, passo = 0.86 },
    mae = { m = { { "af", 0, 0 }, { "c", 0.6, 0.25 } }, crianca = true, passo = 0.86 },
    pai = { m = { { "am", 0, 0 }, { "c", -0.62, 0.25 } }, crianca = true, passo = 0.86 },
    avos = { m = { { "if", 0, 0 }, { "c", 0.6, 0.3 }, { "im", 1.2, 0 } }, casal = true, crianca = true, passo = 0.78 },
    avo = { m = { { "im", 0, 0 }, { "c", 0.6, 0.25 } }, crianca = true, passo = 0.78 },
    vovo = { m = { { "if", 0, 0 }, { "c", 0.58, 0.25 } }, crianca = true, passo = 0.78 },
    amigos = { m = { { "jm", 0, 0 }, { "jm", 0.8, 0.1 }, { "jf", 0.4, -0.95 } } },
    amigas = { m = { { "jf", 0, 0 }, { "jf", 0.72, 0.1 }, { "af", 0.36, -0.9 } } },
}
local function festa(): any
    local ok, f = pcall(vise.exports.call, "leonida.festas")
    return if ok and type(f) == "table" then f else {}
end
local fe: any = {}
local function dia_de_aula(): boolean
    local E = B.E
    local m, d = tonumber(E.mes) or 1, tonumber(E.dia) or 1
    return E.fds ~= true and fe.folga ~= true and not (m == 6 and d > 3) and m ~= 7 and not (m == 8 and d < 11) and not (m == 12 and d > 20)
end
local function sortear_tipo(praia: boolean): (string?, string)
    local E = B.E
    local h, fds = tonumber(E.hf) or 12, E.fds == true or fe.folga == true
    local aula = dia_de_aula()
    local p: { [string]: number } = {}
    if entre(h, 8, 23.6) then p.casal, p.jovens, p.casal_f, p.casal_m = 0.9, 0.9, 0.09, 0.09 end
    if entre(h, 6.6, 19.5) then p.idosos = if h < 10 then 1 else 0.45 end
    if entre(h, 18.5, 23.8) and not praia then p.noite, p.casal = 1.4, 0.5 end
    if entre(h, 11, 23.5) then p.amigos, p.amigas = 0.5, 0.5 end
    local escola = aula and (entre(h, 7.1, 8.25) or entre(h, 14.7, 16))
    if CFG.criancas and entre(h, 7, 20.6) and (not aula or escola or h > 15 or h < 8) then
        p.familia = if fds then 1.7 else 0.5
        p.mae, p.pai = if escola then 1.8 else 0.45, if escola then 1.2 else 0.35
        p.avos, p.avo, p.vovo = if fds then 0.8 elseif h > 15 then 0.6 else 0.2, if h > 14 or fds then 0.4 else 0.1, if h > 14 or fds then 0.4 else 0.1
        if h > 19.5 then for _, k in ipairs({ "mae", "pai", "avo", "vovo", "avos" }) do p[k] *= 0.2 end end
    end
    if fe.chave == "namorados" then for _, k in ipairs({ "casal", "jovens", "noite", "idosos" }) do p[k] = (p[k] or 0) * 3 end end
    local soma = 0
    for _, v in pairs(p) do soma += v end
    if soma <= 0 then return nil, "" end
    local s = rand() * soma
    for k, v in pairs(p) do s -= v; if s <= 0 then return k, if escola and TIPOS[k].crianca and h < 9 then "escola" elseif escola and TIPOS[k].crianca then "volta" else "" end end
    return nil, ""
end

-- ------------------------------------------------------------------ nascer longe dos olhos
local grupos: { any } = {}
local prox_nascer, prox_festa = 6.0, 0.0
local perigo_ate = 0.0
local n_grupo = 0
local function calmo(): boolean
    local E = B.E
    return E.missao ~= true and eu.procurado == 0 and B.agora - eu.tiro > 45 and B.agora > perigo_ate and (E.furacao or "") == "" and (E.tornado or 1e6) > 6000 and (E.chuva or 0) < 0.35
        and (E.vento or 0) < 14 and (tonumber(E.sens) or 25) > 7 and (E.raio_seg or 1e6) > 40
end
local function escondido(x: number, y: number, z: number): boolean return dist(x, y, eu.x, eu.y) > 92 or not B.a_vista(x, y, z, 2) end
local function tem_crianca(): boolean for _, g in ipairs(grupos) do if g.t.crianca then return true end end; return false end
local function proteger(h: any) -- nada machuca a crianca
    nat("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", h, true)
    nat("ENTITY::SET_ENTITY_CAN_BE_DAMAGED", "h,b->", h, false)
    nat("PED::SET_PED_CAN_RAGDOLL", "h,b->", h, false)
    nat("PED::SET_PED_CAN_RAGDOLL_FROM_PLAYER_IMPACT", "h,b->", h, false)
    nat("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
end
local function desistir(g: any, motivo: string)
    if g.fase == "fim" then return end
    g.fase = "fim"
    for _, w in ipairs(g.gente) do
        local x, y, z = B.onde(w.h)
        if not x or escondido(x, y, z) then B.apagar(w.h)
        elseif w.crianca then B.sumir(w.h)
        else B.passear(w.h); B.soltar(w.h) end -- voce ja esta olhando: segue a vida como quem passa por ali
    end
    g.gente = {}
    if g.enfeites then for _, o in ipairs(g.enfeites) do B.apagar(o) end; g.enfeites = nil end
    log("grupo " .. g.tipo .. " desistiu: " .. motivo)
end
local function nascer_grupo(tipo: string, prog: string, x: number, y: number, z: number, r: number, praia: boolean): any
    n_grupo += 1
    local t = TIPOS[tipo]
    local g: any = { n = n_grupo, tipo = tipo, t = t, prog = prog, praia = praia, gente = {}, faltam = #t.m, fase = "criando", t0 = B.agora, prox = 0, vida = B.agora + 110 + rand() * 170, fala = B.agora + 5 + rand() * 12, feito = {} }
    table.insert(grupos, g)
    local rural = B.E.no_mato == true
    for i, m in ipairs(t.m) do
        local qual = m[1]
        if praia and (qual == "am" or qual == "jm") then qual = "pm" elseif praia and (qual == "af" or qual == "jf") then qual = "pf"
        elseif rural and qual == "am" then qual = "rm" elseif rural and qual == "af" then qual = "rf" end
        local nome = modelo(qual)
        if not nome then g.faltam -= 1; continue end
        local px, py = x + cos(r) * m[2] - sin(r) * m[3], y + sin(r) * m[2] + cos(r) * m[3]
        B.pessoa(nome, px, py, z + 0.6, r, function(h)
            g.faltam -= 1
            if not h then
                if g.fase ~= "fim" then g.erros = (g.erros or 0) + 1 end
                if m[1] == "c" and not sem[nome] then -- este jogo tem mesmo o modelo?
                    local cod = B.codigo(nome)
                    local ok, vale = nat("STREAMING::IS_MODEL_VALID", "u64->b", cod or "0x0")
                    if not cod or (ok and vale == false) then sem[nome] = true; pcall(vise.storage.set, "sem_modelo", sem); log("modelo " .. nome .. " nao existe neste jogo") end
                end
                return
            end
            if g.fase == "fim" then B.apagar(h); return end
            local w: any = { h = h, i = i, papel = m[1], modelo = nome, ox = m[2], oy = m[3], homem = string.sub(m[1], 2) == "m", crianca = m[1] == "c" }
            if w.crianca then
                proteger(h)
                local ok, alt = nat("PED::_GET_PED_HEIGHT", "h->f32", h)
                w.alt = if ok and type(alt) == "number" then alt else 0
                if w.alt > 1.56 then sem[nome] = true; pcall(vise.storage.set, "sem_modelo", sem); log("modelo " .. nome .. " nao e de crianca (" .. string.format("%.2f", w.alt) .. " m)"); B.apagar(h); return end
            end
            table.insert(g.gente, w)
        end, false, true)
    end
    return g
end
local function lugar_de_nascer(praia: boolean): (number?, number, number)
    for _ = 1, 3 do
        local a, r = rand() * 6.2832, 48 + rand() * 40
        local x, y = eu.x + cos(a) * r, eu.y + sin(a) * r
        if praia then
            local g = B.chao(x, y, eu.z + 12)
            local ag = if g then B.agua(x, y, g + 1) else nil
            if g and abs(g - eu.z) < 6 and not (ag and ag > g - 0.3) and escondido(x, y, g) then return x, y, g end
        else
            local px, py, pz = B.calcada(x, y, eu.z, 18)
            if px and abs(pz - eu.z) < 11 and dist(px, py, eu.x, eu.y) > 38 and escondido(px, py, pz) then return px, py, pz end
        end
    end
    return nil, 0, 0
end
local function tentar_nascer()
    if B.agora < prox_nascer then return end
    prox_nascer = B.agora + 3 + rand() * 4
    local maximo = CFG.grupos + (if (fe.pe or 1) > 1.2 or B.E.fds == true then 1 else 0)
    if #grupos >= maximo or B.criando() > 0 or not calmo() or B.E.abrigado == true or eu.v > 14 or not seguro.pode("grupos") then return end
    local S = B.S
    local praia = CFG.praia and S.areia == true and (tonumber(S.mar) or 1e6) < 110 and entre(tonumber(B.E.hf) or 12, 8.5, 19) and (tonumber(B.E.temp) or 20) > 21
    if B.E.no_mato == true and not praia and rand() < 0.75 then return end
    local tipo, prog = sortear_tipo(praia)
    if not tipo then return end
    local x, y, z = lugar_de_nascer(praia)
    if not x then return end
    if TIPOS[tipo].crianca then
        if tem_crianca() or not modelo("c") then return end
        if B.perto_de("bar", x, y, 55) then return end -- crianca nao anda em volta de bar
    end
    nascer_grupo(tipo, prog, x, y, z, rand() * 6.28, praia)
end

-- ------------------------------------------------------------------ andar junto
local function lado(g: any, w: any): (number, number) -- lugar em relacao a quem vai na frente (com o ajuste das maos dadas)
    local l = g.gente[1]
    return w.ox - l.ox + (w.cx or 0), w.oy - l.oy + (w.cy or 0)
end
local function seguir(g: any, w: any, v: number)
    local l = g.gente[1]
    w.indo = v
    local ox, oy = lado(g, w)
    if g.sem_seguir or not nat("TASK::TASK_FOLLOW_TO_OFFSET_OF_ENTITY", "h,h,v3,f32,i32,f32,b,b,b,b,b->", w.h, l.h, ox, oy, 0, v, -1, if w.par then 0.2 else 0.5, true, false, false, false, false) then
        g.sem_seguir = true -- o comando nao serve nesta versao: cada um recebe o ponto na mao
    end
end
local function passo_de(g: any, k: number)
    for _, w in ipairs(g.gente) do if not w.crianca then nat("PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", w.h, k) end end
end
local function largar_maos(g: any)
    for _, w in ipairs(g.gente) do if w.par then Maos.largar(w.par); w.par = nil end end
end
local function dar_maos(g: any) -- quem anda colado em quem conduz: a namorada, o filho, o neto
    if not CFG.maos or #g.gente < 2 or not Maos.pode() then return end
    local l, w = g.gente[1], g.gente[2]
    if not (g.t.casal or w.crianca) or abs(w.ox - l.ox) > 0.9 or w.par then return end
    if rand() > (if w.crianca then 0.7 elseif g.t.passo then 0.65 else 0.5) then return end
    w.par = Maos.dar(l.h, w.h, if w.ox > l.ox then "d" else "e", w.crianca, function(dx: number, dy: number)
        w.cx, w.cy = dx, dy
        if g.fase == "andando" and not w.solto then seguir(g, w, w.indo or 1) end
    end)
end
local function andar(g: any, x: number, y: number, z: number, corre: boolean?)
    g.fase, g.gx, g.gy, g.gz, g.saiu, g.parado = "andando", x, y, z, B.agora, B.agora
    local l = g.gente[1]
    for _, w in ipairs(g.gente) do w.quieto = nil; if w ~= l then w.solto = nil end end
    B.ir(l.h, x, y, z, if corre then 2 else 1)
    for i = 2, #g.gente do seguir(g, g.gente[i], if corre then 2.2 else 1) end
    if g.t.passo and not corre then passo_de(g, g.t.passo) end
    if not corre then dar_maos(g) end
end
local function parar_todos(g: any) largar_maos(g); for _, w in ipairs(g.gente) do B.parar(w.h); w.quieto = nil end end
local function centro(g: any): (number, number, number)
    local sx, sy, sz, n = 0, 0, 0, 0
    for _, w in ipairs(g.gente) do local x, y, z = B.onde(w.h); if x then sx += x; sy += y; sz += z; n += 1 end end
    n = max(n, 1)
    return sx / n, sy / n, sz / n
end

-- ------------------------------------------------------------------ o que fazem quando param
local function virar_para_rua(g: any, w: any, x: number, y: number) -- de costas para a rua, olhando a loja
    local rx, ry = B.estrada(x, y, eu.z)
    if rx then nat("ENTITY::SET_ENTITY_HEADING", "h,f32->", w.h, B.rumo(rx, ry, x, y)) end
end
local function em_roda(g: any) -- um olha para o outro
    local cx, cy, cz = centro(g)
    for _, w in ipairs(g.gente) do B.virar_para(w.h, cx, cy, cz, 1200) end
end
local ATOS: { [string]: any } = {}
ATOS.vitrine = { s = { 14, 26 }, faz = function(g: any)
    for _, w in ipairs(g.gente) do
        local x, y = B.onde(w.h)
        virar_para_rua(g, w, x or 0, y)
        B.cenario(w.h, if w.crianca then "stand_wait" else "stand_browse_window", 40)
    end
end }
ATOS.comer = { s = { 22, 38 }, faz = function(g: any)
    em_roda(g)
    for _, w in ipairs(g.gente) do B.cenario(w.h, if w.crianca or rand() < 0.75 then "stand_eat_handheldfood" else "stand_drink", 50) end
end }
ATOS.conversa = { s = { 14, 30 }, faz = function(g: any)
    em_roda(g)
    for _, w in ipairs(g.gente) do if not w.crianca then B.cenario(w.h, um({ "stand_generic", "stand_armscrossed", "stand_generic", "stand_wait" }), 40) end end
    g.brinca = true
end }
ATOS.banco = { s = { 35, 70 }, faz = function(g: any)
    local x, y, z = centro(g)
    for _, w in ipairs(g.gente) do
        if not w.crianca then nat("TASK::TASK_USE_NEAREST_SCENARIO_TO_COORD", "h,v3,f32,i32,b,b,b,b->", w.h, x, y, z, 14.0, 80000, false, false, true, false) end
    end
    g.brinca = true
end }
ATOS.foto = { s = { 13, 20 }, faz = function(g: any)
    local a, b = g.gente[1], g.gente[#g.gente]
    if #g.gente == 2 and not b.crianca then -- selfie dos dois
        local x, y, z = B.onde(a.h)
        B.cenario(a.h, "stand_cellphone_camera_selfie", 30)
        local _, r = nat("ENTITY::GET_ENTITY_HEADING", "h->f32", a.h)
        nat("ENTITY::SET_ENTITY_HEADING", "h,f32->", b.h, tonumber(r) or 0)
        B.cenario(b.h, "stand_wait", 30)
        return
    end
    local x, y, z = centro(g)
    for i, w in ipairs(g.gente) do -- um fotografa, os outros posam
        if i == 1 then B.virar_para(w.h, x, y, z, 900); B.cenario(w.h, "stand_cellphone_camera", 30)
        else local ax, ay, az = B.onde(a.h); B.virar_para(w.h, ax or x, ay, az, 900); B.cenario(w.h, if w.crianca then "stand_cheer" else um({ "stand_wait", "stand_armscrossed" }), 30) end
    end
end }
local function por_brinquedos(g: any) -- balde, pa e bola em volta de quem cava. Nunca surgem na sua frente: se voce estiver olhando, tenta de novo daqui a pouco
    g.prox_balde = B.agora + 5
    local x, y, z = B.onde(g.cavando)
    if not x or not seguro.pode("brinquedos") then return end
    g.enfeites, g.pos = g.enfeites or {}, g.pos or {}
    for k, o in ipairs({ "prop_am_beach_bucket_01a", "prop_am_beach_spade_01a", "prop_am_beachball_01a" }) do
        if not g.pos[k] then
            local px, py = x + sin(k * 2) * (0.5 + k * 0.25), y + cos(k * 2) * (0.5 + k * 0.25)
            local gz = B.chao(px, py, z + 1)
            if gz and not B.olhando(px, py, gz) then
                g.pos[k] = true
                B.objeto(o, px, py, gz + 0.03, function(h)
                    if h and g.enfeites and g.fase ~= "fim" then table.insert(g.enfeites, h) elseif h then B.apagar(h) elseif g.pos then g.pos[k] = nil end
                end, true)
            end
        end
    end
end
ATOS.areia = { s = { 70, 130 }, faz = function(g: any) -- na praia: adultos na areia, crianca cavando
    for _, w in ipairs(g.gente) do
        if w.crianca then
            B.cenario(w.h, "kneel_inspect_ground", 150)
            if not g.enfeites then g.cavando = w.h; por_brinquedos(g) end
        else B.cenario(w.h, um({ "sit_ground", "sit_ground_applysuntanlotion", "sit_ground_cellphone", "sit_ground_read_book", "stand_applysuntanlotion" }), 160) end
    end
end }
ATOS.olhar = { s = { 12, 24 }, faz = function(g: any)
    for _, w in ipairs(g.gente) do B.cenario(w.h, um({ "stand_wait", "stand_cellphone_camera", "stand_generic" }), 40) end
end }
local function sexo(g: any): (any) -> string
    return function(h: any): string for _, w in ipairs(g.gente) do if w.h == h then return if w.homem then "m" else "f" end end; return "m" end
end
local function em_cena(g: any, nome: string): boolean -- abraco, beijo...
    if not CFG.cenas or not K.tem(nome) then return false end
    local ad = {}
    for _, w in ipairs(g.gente) do if not w.crianca then table.insert(ad, w.h) end end
    local l = K.papeis(nome, ad, sexo(g)) or ad
    if #l < #K.CENAS[nome].c then return false end
    local x1, y1, z1 = B.onde(l[1])
    local x2, y2, z2 = B.onde(l[2])
    if not x1 or not x2 or abs(z1 - z2) > 0.6 then return false end
    parar_todos(g)
    local c = K.tocar(nome, l, (x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2, B.rumo(x1, y1, x2, y2), function(certo) g.cena = nil; if certo then g.cenas = (g.cenas or 0) + 1 end; if g.fase == "cena" then g.fase, g.prox = "escolher", B.agora + 0.6 end end)
    if not c then return false end
    g.cena, g.fase, g.t0 = c, "cena", B.agora
    for _, w in ipairs(g.gente) do if w.crianca then B.cenario(w.h, "stand_wait", 25) end end
    return true
end
local function fazer(g: any, ato: string)
    local a = ATOS[ato]
    g.fase, g.ato, g.brinca, g.t0 = "parado", ato, nil, B.agora
    g.ate = B.agora + a.s[1] + rand() * (a.s[2] - a.s[1])
    g.feito[ato] = B.agora
    g.paradas = (g.paradas or 0) + 1
    a.faz(g)
end
-- crianca solta: corre em volta dos pais, ou uns metros na frente, e volta
local function brincar(g: any, w: any, x: number, y: number, z: number)
    if B.agora < (w.prox_corre or 0) then return end
    w.prox_corre = B.agora + 2.2 + rand() * 3
    local a, r = rand() * 6.28, 1.8 + rand() * 3
    local px, py, pz = B.calcada(x + cos(a) * r, y + sin(a) * r, z, 4)
    if not px then return end
    local rx, ry = B.estrada(px, py, pz)
    if rx and dist(rx, ry, px, py) < 5 then return end -- longe da rua
    B.ir(w.h, px, py, pz, if rand() < 0.6 then 2 else 1)
end

-- ------------------------------------------------------------------ o que cada grupo decide
local function destino(g: any): (number?, number, number, string?)
    local x, y, z = centro(g)
    local E = B.E
    local h = tonumber(E.hf) or 12
    if g.praia then
        local S = B.S
        local a = rand() * 6.28
        local r = 10 + rand() * 25
        local px, py = x + cos(a) * r, y + sin(a) * r
        local gz = B.chao(px, py, z + 4)
        local ag = if gz then B.agua(px, py, gz + 1) else nil
        if gz and abs(gz - z) < 3 and not (ag and ag > gz - 0.25) then return px, py, gz, if g.feito.areia then um({ "olhar", "foto" }) else "areia" end
        return nil, 0, 0, nil
    end
    local function ate(tipo: string, raio: number, ato: string): (number?, number, number, string?)
        local l, d = B.perto_de(tipo, x, y, raio)
        if not l or d < 6 then return nil, 0, 0, nil end
        if g.t.crianca and B.perto_de("bar", l.x, l.y, 40) then return nil, 0, 0, nil end
        local px, py, pz = B.calcada(l.x, l.y, z, 16)
        if not px then return nil, 0, 0, nil end
        return px, py, pz, ato
    end
    if g.prog ~= "" and not g.feito.escola then -- indo para a escola ou voltando dela: caminho reto, sem vitrine
        g.feito.escola = true
        for _ = 1, 4 do
            local a = rand() * 6.28
            local qx, qy, qz = B.calcada(x + cos(a) * 130, y + sin(a) * 130, z, 24)
            if qx and abs(qz - z) < 9 and dist(qx, qy, x, y) > 60 then return qx, qy, qz, if g.prog == "volta" and rand() < 0.5 then "comer" else "conversa" end
        end
    end
    local px, py, pz, ato
    if entre(h, 9, 12.5) and (tonumber(E.semana) or 1) == 0 and not g.feito.igreja then px, py, pz, ato = ate("igreja", 260, "conversa"); g.feito.igreja = px ~= nil end
    if not px and (entre(h, 11.5, 14.5) or entre(h, 18, 22)) and not g.feito.comer then px, py, pz, ato = ate("comida", 150, if g.t.crianca or h < 17 then "comer" else "vitrine") end
    if not px and not g.feito.banco and rand() < 0.6 then px, py, pz, ato = ate("praca", 190, um({ "banco", "foto", "conversa" })) end
    if not px and not g.feito.vitrine and h > 9 and h < 21 and rand() < 0.5 then px, py, pz, ato = ate(um({ "mercado", "cafe", "bebidas", "comida" }), 130, if rand() < 0.35 then "comer" else "vitrine") end
    if not px and h > 20 and not g.t.crianca and rand() < 0.5 then px, py, pz, ato = ate("bar", 160, "vitrine") end
    if px then return px, py, pz, ato end
    for _ = 1, 3 do -- so passear: segue mais ou menos na mesma direcao
        local a = (g.dir or rand() * 6.28) + (rand() - 0.5) * 1.6
        local r = 45 + rand() * 60
        local qx, qy, qz = B.calcada(x + cos(a) * r, y + sin(a) * r, z, 20)
        if qx and abs(qz - z) < 9 and dist(qx, qy, x, y) > 18 then
            g.dir = math.atan2(qy - y, qx - x)
            return qx, qy, qz, nil
        end
        g.dir = rand() * 6.28
    end
    return nil, 0, 0, nil
end
local function embora(g: any, motivo: string?)
    g.indo_embora = true
    if motivo then g.motivo = motivo end
    local x, y, z = centro(g)
    local d = max(dist(x, y, eu.x, eu.y), 1)
    local px, py, pz = B.calcada(x + (x - eu.x) / d * 80, y + (y - eu.y) / d * 80, z, 26)
    if px then andar(g, px, py, pz) else andar(g, x + (x - eu.x) / d * 40, y + (y - eu.y) / d * 40, z) end
end
local function escolher(g: any)
    if B.agora > g.vida or g.indo_embora then embora(g); return end
    local x, y, z = centro(g)
    if g.t.casal and not g.t.crianca and B.agora > (g.prox_carinho or g.t0 + 18) and dist(x, y, eu.x, eu.y) < 60 then
        g.prox_carinho = B.agora + 45 + rand() * 60
        if em_cena(g, um({ "abraco", "beijo", "abraco_longo", "carinho", "carinho2" })) then return end
    end
    local px, py, pz, ato = destino(g)
    if not px then
        g.sem_rumo = (g.sem_rumo or 0) + 1
        if g.sem_rumo > 4 then embora(g) else fazer(g, um({ "conversa", "olhar" })) end
        return
    end
    g.sem_rumo = 0
    g.vai_fazer = ato
    andar(g, px, py, pz)
end
-- perigo: a familia corre dali; a crianca some assim que ninguem estiver olhando
local function fugir(g: any, motivo: string)
    if g.fase == "fugindo" then return end
    if g.cena then K.parar(g.cena); g.cena = nil end
    largar_maos(g)
    g.fase, g.t0 = "fugindo", B.agora
    perigo_ate = max(perigo_ate, B.agora + 90)
    log("grupo " .. g.tipo .. " foi embora correndo: " .. motivo)
    for i, w in ipairs(g.gente) do
        if w.crianca then w.ox, w.oy = 0.5, 0.3; seguir(g, w, 2.6)
        else nat("TASK::TASK_FLEE_COORD", "h,v3,i32,u64->", w.h, eu.x, eu.y, eu.z, 4, "0x0") end
    end
end
local mira, prox_mira = false, 0.0
local function perigo(x: number, y: number): string?
    local d = dist(x, y, eu.x, eu.y)
    if B.agora - eu.tiro < 4 and d < 130 then return "tiro" end
    if eu.procurado > 0 and d < 90 then return "policia" end
    if mira and d < 38 then return "arma apontada" end
    if B.E.missao == true then return "missao" end
    if (B.E.tornado or 1e6) < 3500 then return "tornado" end
    if (B.S.explosao_ha or 1e6) < 5 and d < 160 then return "explosao" end
    return nil
end
local function sair_de_cena(g: any)
    if g.cena then K.parar(g.cena); g.cena = nil end
    largar_maos(g)
    for _, w in ipairs(g.gente) do
        if w.crianca then
            local cx, cy, cz = B.onde(w.h)
            if cx and B.a_vista(cx, cy, cz, 1.5) and dist(eu.x, eu.y, cx, cy) < 70 then B.sumir(w.h) else B.apagar(w.h) end
        else
            nat("PED::_CLEAR_PED_MOVE_RATE_OVERRIDE", "h->", w.h)
            B.passear(w.h)
            B.soltar(w.h)
        end
    end
    if g.enfeites then for _, o in ipairs(g.enfeites) do B.sumir(o) end; g.enfeites = nil end
    g.gente, g.fase = {}, "fim"
end
local function alguem_a_vista(g: any): boolean -- olhar so para quem vai na frente fazia a crianca sumir atras dele, ainda na sua frente
    for _, w in ipairs(g.gente) do
        local x, y, z = B.onde(w.h)
        if x and B.a_vista(x, y, z, 3) then return true end
    end
    return false
end
local function cuidar_grupo(g: any)
    if B.agora < g.prox then return end
    g.prox = B.agora + 0.3
    if g.fase == "criando" then
        if g.faltam <= 0 then
            table.sort(g.gente, function(a, b) return a.i < b.i end)
            local adulto = g.gente[1] ~= nil and not g.gente[1].crianca
            if #g.gente < 2 or not adulto then desistir(g, "faltou gente"); return end
            g.fase, g.t0, g.certo = "escolher", B.agora, true
            if B.E.chuva and B.E.chuva > 0.3 then embora(g) end
        elseif B.agora - g.t0 > 40 then desistir(g, "demorou") end
        return
    end
    local x, y, z = centro(g)
    local d = dist(x, y, eu.x, eu.y)
    for i = #g.gente, 1, -1 do -- alguem sumiu ou se feriu?
        local w = g.gente[i]
        if not B.existe(w.h) then table.remove(g.gente, i)
        elseif not w.crianca and (sim("ENTITY::IS_ENTITY_DEAD", w.h) or sim("PED::IS_PED_FLEEING", w.h)) and g.fase ~= "fugindo" then fugir(g, "alguem correu"); return end
    end
    if #g.gente == 0 or g.gente[1].crianca then sair_de_cena(g); return end
    if g.fase ~= "fugindo" then
        local p = perigo(x, y)
        if p then fugir(g, p); return end
    end
    if d > 150 or (g.indo_embora and (d > 95 or (d > 45 and not alguem_a_vista(g)))) then sair_de_cena(g); return end
    if g.fase == "fugindo" then
        for _, w in ipairs(g.gente) do
            if w.crianca then local cx, cy, cz = B.onde(w.h); if cx and (dist(cx, cy, eu.x, eu.y) > 70 or not B.a_vista(cx, cy, cz, 1.5) or B.agora - g.t0 > 9) then B.sumir(w.h); w.fora = true end end
        end
        for i = #g.gente, 1, -1 do if g.gente[i].fora then table.remove(g.gente, i) end end
        if B.agora - g.t0 > 14 or d > 80 then sair_de_cena(g) end
        return
    end
    if not g.indo_embora and ((B.E.chuva or 0) > 0.4 or (g.t.crianca and (tonumber(B.E.hf) or 12) > 20.9)) then
        if g.cena then K.parar(g.cena) end
        parar_todos(g); embora(g); return
    end
    -- conversa e cumprimento
    if B.agora >= g.fala then
        g.fala = B.agora + 9 + rand() * 16
        local w = um(g.gente)
        if d < 4 and eu.pe and B.agora > (g.oi or 0) then g.oi = B.agora + 90; B.falar(g.gente[1].h, "oi", eu.jog)
        elseif d < 40 and not w.crianca then local o = um(g.gente); B.falar(w.h, if rand() < 0.7 then "amigo" else "obrigado", if o ~= w then o.h else nil) end
    end
    -- fogos no ceu: todo mundo para e olha
    if fe.show == true and g.fase ~= "fogos" and not g.cena and d < 160 then
        parar_todos(g)
        g.fase, g.t0 = "fogos", B.agora
        for _, w in ipairs(g.gente) do
            local wx, wy = B.onde(w.h)
            nat("ENTITY::SET_ENTITY_HEADING", "h,f32->", w.h, B.rumo(wx or x, wy, fe.sx or 0, fe.sy or 0))
            B.cenario(w.h, um({ "stand_cheer", "stand_cellphone_camera_overhead", "stand_wait" }), 160)
        end
        return
    elseif g.fase == "fogos" then
        if fe.show ~= true then parar_todos(g); g.fase = "escolher" end
        return
    end
    if g.fase == "escolher" then escolher(g)
    elseif g.fase == "andando" then
        local l = g.gente[1]
        local lx, ly = B.onde(l.h)
        lx = lx or x
        local df = dist(lx, ly, g.gx, g.gy)
        if B.vel(l.h) > 0.4 then g.parado = B.agora end
        local atras = 0
        for i = 2, #g.gente do
            local w = g.gente[i]
            local wx, wy = B.onde(w.h)
            local dw = dist(wx or lx, wy, lx, ly)
            if not w.solto then atras = max(atras, dw) end
            if g.sem_seguir and not w.solto and B.agora >= (w.prox_ir or 0) then
                w.prox_ir = B.agora + 1.1
                local _, r = nat("ENTITY::GET_ENTITY_HEADING", "h->f32", l.h)
                r = tonumber(r) or 0
                local ox, oy = lado(g, w)
                if df > 4 then oy += 1.6 end
                B.ir(w.h, lx + cos(r) * ox - sin(r) * oy, ly + sin(r) * ox + cos(r) * oy, g.gz, if dw > 3.2 then 2 else 1)
            end
            if w.crianca then
                w.andou = w.andou or { x = wx or lx, y = wy, t = B.agora, lx = lx, ly = ly }
                if B.agora - w.andou.t > 9 then -- este modelo sabe andar?
                    local dela, deles = dist(wx or lx, wy, w.andou.x, w.andou.y), dist(lx, ly, w.andou.lx, w.andou.ly)
                    if deles > 6 and dela < 0.4 and dw > 5 then
                        sem[w.modelo] = true; pcall(vise.storage.set, "sem_modelo", sem)
                        log("a crianca " .. w.modelo .. " nao anda neste jogo: nao uso mais"); B.sumir(w.h); table.remove(g.gente, i)
                        return
                    end
                    if not w.contou then w.contou = true; log(string.format("crianca %s: %.2f m de altura, andou %.1f m em 9 s", w.modelo, w.alt or 0, dela)) end
                    w.andou = nil
                end
                if w.solto then -- foi na frente: espera e volta para perto
                    if B.agora > w.solto and dw < 3.4 or B.agora > w.solto + 9 then w.solto = nil; seguir(g, w, 1) end
                elseif not w.par and B.agora > (g.prox_corre or g.saiu + 7) and df > 16 and dw < 3 then
                    g.prox_corre = B.agora + 16 + rand() * 18
                    local k = 7 + rand() * 4
                    local px, py, pz = B.calcada(lx + (g.gx - lx) / df * k, ly + (g.gy - ly) / df * k, g.gz, 4)
                    if px then
                        local rx, ry = B.estrada(px, py, pz)
                        if not rx or dist(rx, ry, px, py) > 5.2 then
                            w.solto = B.agora + 4
                            B.ir(w.h, px, py, pz, 2)
                            if d < 35 then B.falar(l.h, "amigo", w.h) end -- "vem ca!"
                        end
                    end
                end
            end
        end
        if g.t.casal and not g.t.crianca and not g.indo_embora and d < 40 and B.agora > (g.prox_carinho or g.t0 + 18) and B.agora - g.saiu > 9 and atras < 2.2 then
            g.prox_carinho = B.agora + 45 + rand() * 60
            if em_cena(g, um({ "abraco", "beijo", "abraco_longo", "carinho", "carinho2" })) then return end -- param no meio do passeio
        end
        if atras > 5.5 and not g.esperando then g.esperando = B.agora; B.parar(l.h); B.cenario(l.h, "stand_wait", 12)
        elseif g.esperando and (atras < 2.6 or B.agora - g.esperando > 10) then g.esperando = nil; g.saiu = B.agora; g.parado = B.agora; B.parar(l.h); B.ir(l.h, g.gx, g.gy, g.gz, 1) end
        if df < 1.9 or (df < 5 and B.agora - g.saiu > 25) or B.agora - g.saiu > 110 or (not g.esperando and B.agora - g.parado > 9) then
            parar_todos(g)
            if g.indo_embora then g.fase = "escolher"
            elseif g.vai_fazer and df < 9 then local a = g.vai_fazer; g.vai_fazer = nil; fazer(g, a)
            elseif (rand() < 0.6 or not g.paradas) and B.agora - g.saiu > 12 then fazer(g, um(if g.t.crianca then { "conversa", "foto", "olhar", "conversa" } else { "conversa", "foto", "olhar" })) -- uma parada no caminho
            else g.fase = "escolher" end
        end
    elseif g.fase == "parado" then
        if g.brinca then for _, w in ipairs(g.gente) do if w.crianca then brincar(g, w, x, y, z) end end end
        if g.cavando and g.ato == "areia" and B.agora > (g.prox_balde or 0) and g.ate - B.agora > 20 then por_brinquedos(g) end
        if B.agora > g.ate then
            parar_todos(g); g.fase = "escolher"
            if g.enfeites then for _, o in ipairs(g.enfeites) do B.sumir(o) end; g.enfeites = nil end -- a crianca recolhe os brinquedos
            g.cavando, g.pos = nil, nil
        end
    elseif g.fase == "cena" and not g.cena and B.agora - g.t0 > 30 then g.fase = "escolher" end
end
vise.events.on("leonida:virada", function() -- meia-noite do Ano-Novo: abraco e beijo
    for _, g in ipairs(grupos) do
        if g.certo and g.t.casal and #g.gente >= 2 and g.fase ~= "fugindo" and not g.cena then
            if not em_cena(g, "beijo") then for _, w in ipairs(g.gente) do B.cenario(w.h, "stand_cheer", 20) end end
        end
    end
end)

-- ------------------------------------------------------------------ quadro a quadro
local vez = 0
vise.on_tick(function()
    if not B.quadro() then return end
    seguro.passo()
    B.parte("cenas", K.cuidar)
    B.parte("maos", Maos.cuidar)
    if B.agora >= prox_festa then prox_festa = B.agora + 3; fe = festa() end
    if B.agora >= prox_mira then
        prox_mira = B.agora + 0.25
        mira = false
        if #grupos > 0 and eu.pe then
            local okp, id = nat("PLAYER::PLAYER_ID", "->i32")
            local ok, m = nat("PLAYER::IS_PLAYER_FREE_AIMING", "i32->b", if okp then id else 0)
            mira = ok and m == true
        end
    end
    if #grupos > 0 then
        vez = vez % #grupos + 1
        local g = grupos[vez]
        if g.fase == "fim" then table.remove(grupos, vez) else B.parte("grupo", cuidar_grupo, g) end
    end
    B.parte("nascer", tentar_nascer)
end)
pcall(vise.exports.provide, "leonida.familias", function()
    local n, c = 0, 0
    for _, g in ipairs(grupos) do for _, w in ipairs(g.gente) do n += 1; if w.crianca then c += 1 end end end
    return { grupos = #grupos, pessoas = n, criancas = c }
end)
vise.on_unload(function()
    Maos.limpar()
    K.limpar()
    for _, g in ipairs(grupos) do g.fase = "fim"; for _, w in ipairs(g.gente) do if w.crianca then pcall(B.apagar, w.h) end end end
    pcall(vise.exports.revoke, "leonida.familias")
    B.encerrar()
    seguro.encerrar()
end)
pcall(function()
    (vise :: any).__bancada.familias = { CFG = CFG, K = K, Maos = Maos, grupos = grupos, TIPOS = TIPOS, nascer = nascer_grupo, sortear = sortear_tipo, sem = sem, aula = dia_de_aula, em_cena = em_cena, fazer = fazer, andar = andar,
        fechar = sair_de_cena,
        parar_nascer = function(v: boolean) prox_nascer = if v then 1e12 else 0 end }
end)
log("carregado")
