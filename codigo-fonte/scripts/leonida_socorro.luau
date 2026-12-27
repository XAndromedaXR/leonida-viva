-- Leonida Viva: socorro (24/12/2026). Script proprio.
--  * Depois de um tornado que deixou destrocos (ou do furacao), chegam os bombeiros com a sirene ligada:
--    vasculham monte por monte, chamam quem esta embaixo, e quem e achado e atendido pela ambulancia,
--    levanta com ajuda e vai para o hospital.
--  * Alguem passou mal com o calor na rua: a ambulancia vem, os socorristas ajoelham, atendem e vao embora.
--  * Luz caiu: a companhia de luz para no poste mais perto, isola com cones, conserta, e a luz so volta
--    quando ela termina (depois de furacao sao varios consertos; longe de voce a cidade se vira sozinha).
-- A limpeza (leonida_limpeza) espera os bombeiros terminarem. So apaga o que este script criou.

local CFG = {
    tornado = true,     -- bombeiros nos destrocos do tornado
    furacao = true,     -- bombeiros e luz depois do furacao
    calor = true,       -- ambulancia para quem passa mal na rua
    luz = true,         -- companhia de luz
    fogo = true,        -- bombeiros para carro em chamas
    consertos = 3,      -- quantos postes a companhia arruma perto de voce ate a luz voltar depois do furacao
}

local B = require("leonida_base")("Socorro")
local seguro = require("leonida_seguro")("socorro", function() return B.agora end, B.log)
local Q = require("leonida_equipe")(B, seguro)
local L = require("leonida_rede")(B, Q)
local nat, sim, eu, dist, clamp, log = B.nat, B.sim, B.eu, B.dist, B.clamp, B.log
local rand, floor, min, max, abs = math.random, math.floor, math.min, math.max, math.abs
local sin, cos, pi = math.sin, math.cos, math.pi

local function farda(): { string } -- cada cidade tem os seus bombeiros
    local b = B.E.bairro or ""
    if string.find(b, "Gellhorn", 1, true) then return { "s_m_x_pg_firefighterstation_00", "s_f_x_pg_firefighterstation_00", "s_m_x_pg_firefighterstation_00" } end
    local c = if eu.y < -4800 then "mc" elseif string.find(b, "Kelly", 1, true) or string.find(b, "Capri", 1, true) then "kc" elseif eu.y > 3600 then "lc" else "vd"
    return { "s_m_x_" .. c .. "_firefighteruniform_00", "s_f_x_" .. c .. "_firefighteruniform_00", "s_m_x_" .. c .. "_firefighteruniform_00" }
end
local MEDICO = { "s_m_x_aa_emt_00", "s_f_x_aa_emt_00" }
local LUZ = { "s_m_x_aa_utilitiesworker_00" }
local CIVIL = { "a_m_x_aa_genpop_casual_mixed_mid_00", "a_f_x_aa_genpop_casual_mixed_mid_00", "a_m_x_aa_daywear_casual_mixed_mid_00", "a_f_x_aa_genpopbasic_mixed_mixed_low_00",
    "a_m_x_aa_genpopbasic_mixed_mixed_low_00", "a_f_x_aa_genpoptowners_casual_mixed_low_00" }

local pedidos: any = { tornado = nil, casas = nil, calor = nil, fogo = nil }
local placar: any = { salvos = 0, consertos = 0, atendidos = 0, fogos = 0 }
local prox = 0.0

vise.events.on("leonida:estrago", function(m)
    if type(m) ~= "table" or type(m.x) ~= "number" then return end
    if m.tipo == "tornado" and CFG.tornado and (m.sobras or 0) > 0 and (m.ef or 0) >= 1 then
        pedidos.tornado = { x = m.x, y = m.y, z = m.z or 0, ef = m.ef, em = B.agora, espera = 12 }
    elseif m.tipo == "furacao" and CFG.furacao then
        pedidos.casas = { x = m.x, y = m.y, z = m.z or 0, ef = m.ef or 1, em = B.agora, espera = 25 }
    end
end)
vise.events.on("leonida:caido", function(m)
    if type(m) ~= "table" or type(m.x) ~= "number" or not CFG.calor then return end
    pedidos.calor = { x = m.x, y = m.y, z = m.z or 0, quem = m.quem, em = B.agora, espera = 5, jogador = m.motivo == "ferido" }
end)

-- ------------------------------------------------------------------ quem precisa de ajuda
local function pecas(x: number, y: number, raio: number): { any }
    local l: { any } = {}
    local ok, t = pcall(vise.exports.call, "leonida.destrocos")
    if ok and type(t) == "table" then
        for _, p in ipairs(t) do if type(p) == "table" and type(p.x) == "number" and dist(p.x, p.y, x, y) < raio then table.insert(l, p) end end
    end
    return l
end
local function soltar_vitima(v: any)
    if v.fim then return end
    v.fim = true
    if v.nossa then B.soltar(v.h) elseif v.h then pcall(vise.events.emit, "leonida:liberado", { quem = v.h }) end
end
local function por_vitima(o: any, x: number, y: number, z: number) -- alguem embaixo dos destrocos, fora da sua vista
    if not seguro.pode("vitimas") then return end
    local v: any = { x = x, y = y, z = z, nossa = true }
    table.insert(o.vitimas, v)
    B.pessoa(Q.um(CIVIL), x, y, z, rand() * 2 * pi, function(h)
        if not h then v.fim = true; return end
        if Q.obra ~= o then B.apagar(h); return end
        v.h = h
        B.cenario(h, "lying_ground_onback_exhausted", 900)
    end, false, true)
end

-- ------------------------------------------------------------------ bombeiros e ambulancia
local PROCURA = { "kneel_inspect_ground", "kneel_inspect", "stand_inspect", "kneel_inspect_ground" }
local CHAMA = {
    { "Bombeiros! Tem alguém aí?", "Fire rescue! Anybody in there?" }, { "Faz silêncio! Se me ouvir, bate em alguma coisa!", "Quiet! If you hear me, bang on something!" },
    { "Aqui está limpo, próximo!", "Clear here, next one!" }, { "Cuidado com os fios no chão!", "Watch the downed lines!" },
}
local function vitima_perto(o: any, x: number, y: number, r: number): any
    for _, v in ipairs(o.vitimas) do if v.h and not v.achada and not v.fim and dist(v.x, v.y, x, y) < r then return v end end
    return nil
end
local function escolher_resgate(o: any, g: any, w: any): any
    if w.papel == "bombeiro" then
        if w.cuida then -- achou alguem: fica do lado ate o socorrista assumir
            local v = w.cuida
            if v.fim or v.atendida then w.cuida = nil
            else return { tipo = "ficar", v = v, x = v.x + 1.0, y = v.y, z = v.z, ox = v.x, oy = v.y, cen = "kneel_inspect", seg = 6, chega = 1.8 } end
        end
        local p = table.remove(o.pontos, 1)
        if not p then return nil end
        return { tipo = "procurar", p = p, x = p.x + (rand() - 0.5) * 1.6, y = p.y + (rand() - 0.5) * 1.6, z = p.z, ox = p.x, oy = p.y, cen = Q.um(PROCURA), seg = 5 + rand() * 4,
            chega = 2.2, corre = w.feitos == 0,
            ao_chegar = function() if rand() < 0.6 then local f = Q.um(CHAMA); Q.dizer(w.h, f[1], f[2]) end end }
    end
    -- socorristas
    for _, v in ipairs(o.vitimas) do
        if v.h and not v.fim and (v.achada or v.no_chao) and (v.maos or 0) < 2 and not v.atendida then
            v.maos = (v.maos or 0) + 1
            local lado = if v.maos == 1 then 1 else -1
            return { tipo = "atender", v = v, alvo = if v.jogador then v.h else nil, dx = lado * 0.9, dy = 0.3, x = v.x + lado * 0.9, y = v.y + 0.3, z = v.z, ox = v.x, oy = v.y, cen = if lado == 1 then "kneel_inspect" else "stand_clipboard_inventory",
                seg = 17 + rand() * 5, chega = 1.7, corre = true,
                ao_chegar = function() if lado == 1 then Q.dizer(w.h, "Calma, a gente está aqui. Respira devagar.", "Easy, we're here. Breathe slowly.") end end }
        end
    end
    for _, v in ipairs(o.vitimas) do if not v.fim and (v.h or B.criando() > 0) then return "espera" end end
    return if #o.pontos > 0 then "espera" else nil
end
local function terminar_resgate(o: any, g: any, w: any, t: any, falhou: boolean)
    if falhou and t.tipo == "atender" then -- nao conseguiu chegar perto: outro tenta, e na terceira vez a pessoa segue sem ajuda
        local v = t.v
        v.falhas = (v.falhas or 0) + 1
        v.maos = math.max(0, (v.maos or 1) - 1)
        if v.falhas < 3 or v.atendida then return end
        v.prontos = 2
    end
    if t.tipo == "procurar" then
        local v = vitima_perto(o, t.p.x, t.p.y, 4)
        if v then
            v.achada = true
            w.cuida = v
            Q.falou = nil
            Q.dizer(w.h, "Achei! Aqui tem gente, e está viva! Traz a maca!", "Got one! Alive here! Bring the stretcher!", 40)
            log("bombeiros acharam uma pessoa nos destrocos")
        end
    elseif t.tipo == "atender" then
        local v = t.v
        v.prontos = (v.prontos or 0) + 1
        if v.prontos >= min(2, #g.gente) and not v.atendida then
            v.atendida = true
            placar.atendidos += 1
            if v.nossa and B.existe(v.h) then -- levanta com ajuda e vai para a ambulancia
                placar.salvos += 1
                B.parar(v.h)
                v.indo, v.ate = true, B.agora + 26
                nat("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", v.h, g.h, 24000, 1 + (#g.leva % 2), 1.0, 0)
                table.insert(g.leva, v.h)
            else -- passou mal com o calor: melhorou e fica por ali
                if v.jogador then Q.dizer(w.h, "Pronto. O sangue parou, mas passa no hospital.", "There. Bleeding's stopped, but get to a hospital.")
                else Q.dizer(w.h, "Muita água e sombra, tá bom?", "Lots of water and shade, okay?") end
                soltar_vitima(v)
            end
        end
    end
end
local function segurar_resgate(o: any, g: any): boolean -- a ambulancia espera quem ainda esta subindo
    for _, v in ipairs(o.vitimas) do
        if v.indo and not v.fim then
            if B.agora > v.ate or not B.existe(v.h) then
                v.fim = true
                if B.existe(v.h) and sim("PED::IS_PED_ON_FOOT", v.h) then B.sumir(v.h) end -- nao conseguiu entrar: entra pela porta de tras
            elseif not sim("PED::IS_PED_ON_FOOT", v.h) then v.fim = true
            else return true end
        end
    end
    return false
end
local function acabou_resgate(o: any, certo: boolean)
    for _, v in ipairs(o.vitimas) do
        if not v.fim then
            if v.nossa and v.h and not v.achada and not B.a_vista(v.x, v.y, v.z, 2) then v.fim = true; B.apagar(v.h) else soltar_vitima(v) end
        end
    end
    prox = B.agora + 20
    if certo then
        local n = 0
        for _, v in ipairs(o.vitimas) do if v.atendida then n += 1 end end
        pcall(vise.events.emit, "leonida:socorro", { tipo = o.causa, x = o.x, y = o.y, salvos = n, ef = o.ef })
    end
end
local function resgatar(p: any, causa: string): boolean
    local l = pecas(eu.x, eu.y, 290)
    local x, y, z = p.x, p.y, p.z
    if #l > 0 then -- o monte de destrocos mais perto de voce
        local perto, dm = l[1], 1e9
        for _, q in ipairs(l) do local d = dist(q.x, q.y, eu.x, eu.y); if d < dm then perto, dm = q, d end end
        x, y, z = perto.x, perto.y, perto.z
    else -- sem destroco marcado: uma rua do bairro, nunca em cima de voce
        local a, r = rand() * 2 * pi, 45 + rand() * 40
        local cx, cy, cz = B.calcada(eu.x + cos(a) * r, eu.y + sin(a) * r, eu.z, 30)
        if not cx then return false end
        x, y, z = cx, cy, cz
    end
    local o: any = { tipo = "resgate", causa = causa, ef = p.ef, x = x, y = y, z = z, pontos = {}, vitimas = {}, escolher = escolher_resgate, terminar = terminar_resgate,
        segurar = segurar_resgate, acabou = acabou_resgate, longe_da_rua = 90, teto = 330 }
    for _, q in ipairs(l) do if #o.pontos < 10 and dist(q.x, q.y, x, y) < 48 then table.insert(o.pontos, { x = q.x, y = q.y, z = q.z }) end end
    while #o.pontos < (if causa == "tornado" then 7 else 5) do -- em volta tambem: quintais e calcadas
        local a, r = rand() * 2 * pi, 6 + rand() * 20
        local px, py = x + cos(a) * r, y + sin(a) * r
        table.insert(o.pontos, { x = px, y = py, z = B.chao(px, py, z + 3) or z })
    end
    for i = #o.pontos, 2, -1 do local j = rand(1, i); o.pontos[i], o.pontos[j] = o.pontos[j], o.pontos[i] end
    local feridos = if causa == "tornado" then (if (p.ef or 1) >= 3 then 2 elseif (p.ef or 1) == 2 or rand() < 0.45 then 1 else 0) else (if rand() < 0.35 then 1 else 0)
    o.roupa = { bombeiro = farda(), medico = MEDICO }
    o.comboio = { { "firetruk2", { "bombeiro", "bombeiro", "bombeiro" }, sirene = true } }
    if feridos > 0 or (p.ef or 1) >= 2 then table.insert(o.comboio, { "ambulance", { "medico", "medico" }, sirene = true, portas = true }) end
    if not Q.comecar(o) then return false end
    for i = 1, min(feridos, #o.pontos) do -- a pessoa esta num dos ultimos pontos: os bombeiros precisam procurar
        local q = o.pontos[#o.pontos - (i - 1) * 2] or o.pontos[1]
        if not B.agua(q.x, q.y, q.z) then por_vitima(o, q.x + 0.8, q.y + 0.6, q.z + 0.2) end
    end
    return true
end
local function atender_calor(p: any): boolean
    if not p.quem or not B.existe(p.quem) then return true end -- ja se foi: esquece
    local x, y, z = B.onde(p.quem)
    if not x then return true end
    local o: any = { tipo = "ambulancia", causa = "calor", x = x, y = y, z = z, pontos = {}, vitimas = { { h = p.quem, x = x, y = y, z = z, no_chao = true, jogador = p.jogador } }, escolher = escolher_resgate,
        terminar = terminar_resgate, acabou = acabou_resgate, roupa = { medico = MEDICO }, comboio = { { "ambulance", { "medico", "medico" }, sirene = true, portas = true } }, teto = 150, recuo = 8 }
    if not Q.comecar(o) then return false end
    pcall(vise.events.emit, "leonida:atendendo", { quem = p.quem, ate = 170 })
    return true
end

-- ------------------------------------------------------------------ carro em chamas (27/12/2026)
-- O jogo nao manda ninguem, e um carro que explodiu queima por varios minutos no meio da avenida. Os bombeiros param antes do fogo,
-- cada um vai com o extintor ate um carro, joga po na base das chamas ate elas cederem, sobe o vapor, e o guincho vem depois.
local POSE_JATO = "ambient@scenarios@stand@leafblower@male_a@average@base" -- extintor na altura da cintura, varrendo de um lado para o outro
local vapores: { any } = {}
local function em_chamas(h: any): boolean return B.existe(h) and sim("FIRE::IS_ENTITY_ON_FIRE", h) end
local function por_extintor(w: any) -- na mao direita, ainda junto do caminhao
    if w.ext ~= nil or not seguro.pode("extintor") then return end
    w.ext = false
    w.roupa_de_fogo = true -- roupa de aproximacao: nao pega fogo (2), e um segundo estouro (4) derruba mas nao fere (quem liga e a `proteger` da equipe)
    local x, y, z = B.onde(w.h)
    if not x then return end
    B.objeto("prop_am_extinguisher_01a", x, y, z, function(q)
        if not q then return end
        local ok, k = nat("PED::GET_PED_BONE_INDEX", "h,u32->i32", w.h, vise.joaat("PH_R_Hand"))
        if w.guardou or not B.existe(w.h) or not ok or type(k) ~= "number" or k < 0 then B.apagar(q); return end
        nat("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", q, w.h, k, 0, 0, 0, 0, 0, 0, false, false, false, false, 2)
        w.ext = q
    end)
end
local function fechar_jato(w: any) if w.jato then B.fim_laco(w.jato); w.jato = nil end end
local function abrir_jato(w: any)
    if w.jato or not w.ext or not seguro.pode("jato") or not B.fx_pronto("exp_core") then return end
    w.jato = B.laco_em(w.h, "exp_core", "exp_sht_extinguisher_powder", 0.05, 0.75, 0.05, 1.0, 160, nil, -100)
end
local function medir_fogo(f: any) -- caminhao e onibus queimam na cabine, longe do meio (visto em 27/12/2026: o po nao chegava la e o caminhao nao apagava)
    if f.larg then return end
    local cod = B.modelo(f.h)
    local m = if cod then B.medidas(cod) else nil
    f.larg, f.comp = if m then clamp(max(m.x1, -m.x0), 0.8, 1.8) else 1.0, if m then clamp((m.y1 - m.y0) / 2, 1.6, 8) else 2.4
    local ok, r = nat("ENTITY::GET_ENTITY_HEADING", "h->f32", f.h)
    f.r = if ok and type(r) == "number" then r else 0
end
local function ao_lado(f: any, x: number, y: number): (number, number, number, number) -- veiculo comprido: sempre do lado dele, nunca dentro; e a beira dele mais perto dali
    local fx, fy = -sin(f.r), cos(f.r)
    local u, v = (x - f.x) * fx + (y - f.y) * fy, (x - f.x) * fy - (y - f.y) * fx
    if abs(u) < f.comp + 1.5 and abs(v) < f.larg + 2.2 then u, v = clamp(u, 1 - f.comp, f.comp - 1), (if v >= 0 then 1 else -1) * (f.larg + 2.6) end
    local pu, pv = clamp(u, -f.comp - 0.5, f.comp + 0.5), clamp(v, -f.larg - 0.5, f.larg + 0.5)
    return f.x + fx * u + fy * v, f.y + fy * u - fx * v, f.x + fx * pu + fy * pv, f.y + fy * pu - fx * pv
end
local function apagar_carro(f: any)
    f.apagado, f.apagou = true, B.agora
    medir_fogo(f)
    nat("FIRE::STOP_ENTITY_FIRE", "h,b,b->", f.h, true, false)
    nat("FIRE::STOP_FIRE_IN_RANGE", "v3,f32->", f.x, f.y, f.z, max(5.0, f.comp + 2))
    if seguro.pode("vapor") and B.fx_pronto("exp_core") then
        local id = B.laco("exp_core", "exp_sht_steam", f.x, f.y, f.z + 0.7, 0, 1.3, 140)
        if id then table.insert(vapores, { id = id, ate = B.agora + 9 }) end
    end
end
local function passa_longe(o: any, x1: number, y1: number, x2: number, y2: number): number -- a menor distancia deste trecho ate um carro que ainda queima
    local pior, vx, vy = 1e9, x2 - x1, y2 - y1
    local q = vx * vx + vy * vy
    for _, f in ipairs(o.focos) do
        if not f.apagado then
            local t = if q < 0.01 then 0 else clamp(((f.x - x1) * vx + (f.y - y1) * vy) / q, 0, 1)
            pior = min(pior, dist(x1 + vx * t, y1 + vy * t, f.x, f.y))
        end
    end
    return pior
end
local function volta_pelo_fogo(o: any, x: number, y: number, z: number, x2: number, y2: number, folga: number): any -- um ponto ao lado, por onde se passa longe das chamas
    for _, r in ipairs({ 6, 8.5, 11 }) do
        for _, f in ipairs(o.focos) do
            if not f.apagado then
                local a = math.atan2(y2 - y, x2 - x)
                for _, lado in ipairs({ pi / 2, -pi / 2 }) do
                    local vx, vy = f.x + cos(a + lado) * r, f.y + sin(a + lado) * r
                    if passa_longe(o, x, y, vx, vy) >= folga and passa_longe(o, vx, vy, x2, y2) >= folga and B.livre(x, y, z + 0.4, vx, vy, z + 0.6) and B.livre(vx, vy, z + 0.6, x2, y2, z + 0.6) then return { vx, vy } end
                end
            end
        end
    end
    return nil
end
local function escolher_fogo(o: any, g: any, w: any): any
    por_extintor(w)
    local wx, wy, wz = B.onde(w.h)
    if not wx then return nil end
    local f, dm, resta = nil, 1e9, false
    for _, q in ipairs(o.focos) do
        if not q.apagado then
            if not em_chamas(q.h) then q.apagado, q.apagou = true, B.agora -- ja apagou sozinho (ou o carro se foi)
            else
                resta = true
                local d = dist(q.x, q.y, wx, wy) + (q.n or 0) * 30 -- de preferencia, um que ninguem esta apagando
                if (q.n or 0) < 2 and d < dm then f, dm = q, d end
            end
        end
    end
    if f then
        local a = math.atan2(wy - f.y, wx - f.x) + (if (f.n or 0) > 0 then 0.9 else 0) + (f.falhas or 0) * 0.8 -- do lado de quem chega
        local folga = min(3.9, passa_longe(o, wx, wy, wx, wy) - 0.1)
        w.cercado = w.cercado or B.agora
        medir_fogo(f)
        for _, giro in ipairs({ 0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6 }) do
            local x, y = f.x + cos(a + giro) * 4.6, f.y + sin(a + giro) * 4.6
            local bx, by
            x, y, bx, by = ao_lado(f, x, y) -- o raio vai so ate a beira: ate o meio, bate na propria lataria de caminhao, van e onibus (visto em 27/12/2026: nenhum ponto servia, e queimava ate o fim)
            local z = B.chao(x, y, f.z + 1.5)
            local perto = 1e9
            for _, q in ipairs(o.focos) do if q ~= f then perto = min(perto, dist(q.x, q.y, x, y)) end end
            local via, serve = nil, false
            if z and abs(z - f.z) < 2 and perto > 3.2 and B.livre(x, y, z + 1.2, bx, by, z + 1.2) then
                serve = passa_longe(o, wx, wy, x, y) >= folga
                if not serve then via = volta_pelo_fogo(o, wx, wy, wz - 1, x, y, folga); serve = via ~= nil end
                if not serve and B.agora - w.cercado > 14 then serve = true end -- esperou e ninguem abriu caminho: vai assim mesmo
            end
            if serve then
                f.n, w.cercado = (f.n or 0) + 1, nil
                return { tipo = "apagar", f = f, via = via, x = x, y = y, z = z, ox = f.x, oy = f.y, seg = 11 + rand() * 4, chega = 0.9, corre = true,
                    ao_chegar = function()
                        pcall((vise :: any).anim.play, w.h, POSE_JATO, "base", { auto_request = true, timeout = 3, blend_in = 0.35, loop = true })
                        abrir_jato(w)
                        if rand() < 0.7 then Q.dizer(w.h, "Afasta, pessoal! Para trás!", "Back up, folks! Stay back!") end
                    end,
                    ver = function(t: any)
                        abrir_jato(w)
                        if not f.apagado and B.agora - t.desde > 6.5 then apagar_carro(f) end -- as chamas cedem depois de uns segundos de po
                    end }
            end
        end
        if B.agora - w.cercado > 15 then f.falhas, w.cercado = (f.falhas or 0) + 1, nil; if f.falhas > 4 then f.apagado = true end end -- sem jeito de chegar: este queima ate o fim
        return "espera" -- os colegas abrem caminho primeiro
    end
    if resta then return "espera" end
    if not w.rescaldo then -- confere se nao vai voltar a pegar
        w.rescaldo = true
        local q = o.focos[1 + (w.banco + 1) % #o.focos]
        if dist(wx, wy, q.x, q.y) > 45 then return nil end -- desceram longe, com a rua fechada, e o fogo acabou antes de chegarem: voltam para o caminhao, e o guincho ja pode vir (visto em 27/12/2026: 110 m a pe so para conferir)
        local a = math.atan2(wy - q.y, wx - q.x)
        local px, py = q.x + cos(a) * 3.4, q.y + sin(a) * 3.4
        if B.existe(q.h) then medir_fogo(q) end
        if (q.comp or 0) > 3 then px, py = ao_lado(q, px, py) end -- caminhao comprido: a 3,4 m do meio ainda e dentro dele
        return { tipo = "rescaldo", x = px, y = py, z = B.chao(px, py, q.z + 1.5) or q.z, ox = q.x, oy = q.y, cen = "stand_inspect", seg = 5 + rand() * 4, chega = 1.2,
            ao_chegar = function() if w.banco == 0 then Q.dizer(w.h, "Fogo apagado. Pode chamar o guincho!", "Fire's out. Get the tow truck in!") end end }
    end
    return nil
end
local function terminar_fogo(o: any, g: any, w: any, t: any, falhou: boolean)
    fechar_jato(w)
    if t.tipo ~= "apagar" then return end
    t.f.n = max(0, (t.f.n or 1) - 1)
    if falhou then t.f.falhas = (t.f.falhas or 0) + 1; if t.f.falhas > 4 then t.f.apagado = true end
    elseif t.f.apagado then placar.fogos = (placar.fogos or 0) + 1 end
end
local function guardar_extintores(o: any, ja: boolean) -- cada um devolve o seu quando chega ao caminhao
    for _, g in ipairs(o.grupos or {}) do
        local cx, cy = nil, nil
        if g.h then cx, cy = B.onde(g.h) end
        for _, w in ipairs(g.gente) do
            if w.jato and (ja or not w.tarefa) then fechar_jato(w) end
            if type(w.ext) == "string" then
                local x, y = B.onde(w.h)
                if ja or not x or (cx and (w.fim or g.fase == "voltando" or g.fase == "saindo") and (dist(x, y, cx, cy) < 5.5 or not sim("PED::IS_PED_ON_FOOT", w.h))) then
                    B.sumir(w.ext)
                    w.ext, w.guardou = nil, true
                end
            end
        end
    end
end
local function largar_extintores(_o: any, g: any) -- a equipe se desfez, ou o caminhao foi embora: nenhum jato fica aberto. Num susto o extintor cai ali mesmo (visto em 27/12/2026: os bombeiros corriam pela calcada com o po saindo)
    for _, w in ipairs(g.gente) do
        fechar_jato(w)
        if type(w.ext) == "string" then
            local x = B.onde(w.h)
            if x and sim("PED::IS_PED_ON_FOOT", w.h) then
                nat("ENTITY::DETACH_ENTITY", "h,b,b->", w.ext, true, true)
                Q.deixar(w.ext, 40)
            else B.sumir(w.ext) end
        end
        w.ext, w.guardou = nil, true
    end
end
local evita_mao: any = nil
local pressa = -1e9 -- a equipe ficou presa numa fila e o fogo continua: a outra sai logo, ninguem precisa ligar de novo
local function acabou_fogo(o: any, certo: boolean)
    guardar_extintores(o, true)
    prox = B.agora + 8
    evita_mao = if not certo and o.falhou_rumo then { r = o.falhou_rumo, ate = B.agora + 240 } else nil -- ficaram presos numa fila: a proxima vem pela outra mao
    if evita_mao then pressa = B.agora + 30 end
    for _, f in ipairs(o.focos) do if certo and not f.apagado and em_chamas(f.h) and not B.a_vista(f.x, f.y, f.z, 3) then apagar_carro(f) end end
end
local function combater(p: any): boolean
    local c = p.l[1]
    for _, q in ipairs(p.l) do if dist(q.x, q.y, eu.x, eu.y) < dist(c.x, c.y, eu.x, eu.y) then c = q end end
    local o: any = { tipo = "incendio", causa = "fogo", x = c.x, y = c.y, z = c.z, focos = {}, pontos = {}, vitimas = {}, escolher = escolher_fogo, terminar = terminar_fogo, acabou = acabou_fogo, fim_do_grupo = largar_extintores,
        roupa = { bombeiro = farda() }, comboio = { { "firetruk2", { "bombeiro", "bombeiro", "bombeiro" }, sirene = true } }, longe_da_rua = 45, teto = 240, recuo = 13, a_pe_ate = 62, evita = if evita_mao and B.agora < evita_mao.ate then evita_mao.r else nil,
        fechada = function(q: any): boolean for _, f in ipairs(q.focos) do if not f.apagado then return true end end; return false end } -- enquanto houver fogo, ninguem passa ao lado
    o.tambem = o.focos -- e quem passar depois so volta para a faixa la na frente do ultimo carro queimado
    for _, q in ipairs(p.l) do if #o.focos < 6 and dist(q.x, q.y, c.x, c.y) < 40 then table.insert(o.focos, { h = q.h, x = q.x, y = q.y, z = q.z }) end end
    return Q.comecar(o)
end
-- outro carro pegou fogo ao lado (visto em 27/12/2026: explodiu quando os bombeiros ja voltavam para o caminhao, e ficou queimando na frente deles): e servico da mesma equipe
local function mais_fogo(o: any, l: { any })
    for _, q in ipairs(l) do
        local ja, perto = false, false
        for _, f in ipairs(o.focos) do
            if f.h == q.h then
                ja = true
                if f.apagado and f.apagou and B.agora - f.apagou > 4 and (f.vezes or 0) < 3 then -- o estouro do carro ao lado reacendeu este (visto em 27/12/2026: davam por apagado e iam embora)
                    f.apagado, f.n, f.falhas, f.vezes, f.x, f.y, f.z = false, 0, 0, (f.vezes or 0) + 1, q.x, q.y, q.z
                    o.novo_fogo = true
                end
            elseif dist(f.x, f.y, q.x, q.y) < 45 then perto = true end
        end
        if not ja and perto and #o.focos < 8 and dist(q.x, q.y, o.x, o.y) < 70 then
            table.insert(o.focos, { h = q.h, x = q.x, y = q.y, z = q.z })
            o.novo_fogo = true
        end
    end
    if o.novo_fogo and Q.mais_servico() then
        o.novo_fogo = nil
        for _, g in ipairs(o.grupos) do
            for _, w in ipairs(g.gente) do
                w.rescaldo, w.cercado = nil, nil
                if w.guardou then w.ext, w.guardou = nil, nil end -- quem ja guardou o extintor pega outro
            end
        end
    end
end
local olha_fogo = 0.0
local ronda = Q.ronda("carro", 105)
local acesos: { [string]: boolean } = {}
local function vigiar_fogo() -- quem pegou fogo aqui por perto?
    for i = #vapores, 1, -1 do if B.agora > vapores[i].ate then B.fim_laco(vapores[i].id); table.remove(vapores, i) end end
    local o = Q.obra
    if o and o.tipo == "incendio" then guardar_extintores(o, false) end
    if B.agora < olha_fogo or not CFG.fogo then return end
    olha_fogo = B.agora + 2
    if B.cego() or (o and o.tipo ~= "incendio") then return end
    for _, c in ipairs(ronda(3)) do if c ~= eu.carro and not acesos[c] and em_chamas(c) then acesos[c] = true end end
    if o then for _, c in ipairs(B.listar("carro", o.x, o.y, o.z, 45, 56)) do if c ~= eu.carro and not acesos[c] and em_chamas(c) then acesos[c] = true end end end -- quem esta la olha sempre em volta
    local l = {}
    for c in pairs(acesos) do
        local x, y, z = B.onde(c)
        if not x or c == eu.carro or dist(x, y, eu.x, eu.y) > 125 or not em_chamas(c) then acesos[c] = nil
        elseif not B.agua(x, y, z) then table.insert(l, { h = c, x = x, y = y, z = z }) end
    end
    if o then mais_fogo(o, l); return end
    local p = pedidos.fogo
    if #l == 0 then if p and B.agora - p.visto > 12 then pedidos.fogo = nil end; return end
    if not p then
        p = { em = B.agora, espera = if B.agora < pressa then 3 else 32 + rand() * 14, vezes = 0 } -- alguem liga, e o quartel e perto
        pedidos.fogo = p
        log(string.format("fogo: %d carro(s) em chamas, bombeiros chamados", #l))
    end
    p.l, p.visto = l, B.agora
end

-- ------------------------------------------------------------------ companhia de luz
local arrumados: { any } = {}
local consertos_luz = 0
local function escolher_luz(s: any): (any, any, any) -> any
    local faz = L.tarefas(s)
    return function(o: any, g: any, w: any): any
        if s.tipo ~= "caixa" and o.escada == nil and w.banco >= 0 and seguro.pode("escada") then -- no poste, o colega arma a escada primeiro
            o.escada = false
            return { tipo = "escada", x = s.colega.x, y = s.colega.y, z = s.colega.z, ox = o.x, oy = o.y, cen = "kneel_inspect_ground", seg = 2.6, chega = 1.1 }
        end
        return faz(o, g, w)
    end
end
local function terminar_luz(o: any, g: any, w: any, t: any, falhou: boolean)
    if falhou or t.tipo ~= "escada" then return end -- nao chegou la: a escada nao aparece do nada
    local x, y = t.x + (o.x - t.x) * 0.45, t.y + (o.y - t.y) * 0.45 -- entre ele e o poste
    B.objeto("prop_am_stepladder_05a", x, y, t.z + 0.05, function(h)
        if not h then return end
        if Q.obra ~= o then B.apagar(h); return end
        o.escada = h
        nat("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, B.rumo(x, y, o.x, o.y))
        nat("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", h, false, false)
    end)
end
local function faisca(o: any) -- a luz volta: estalo e clarao no alto do poste (ou no armario)
    if not seguro.pode("faisca") then return end
    nat("GRAPHICS::USE_PARTICLE_FX_ASSET", "u32->", vise.joaat("exp_core"))
    nat("GRAPHICS::_TRIGGER_PARTICLE_FX_NON_LOOPED_AT_COORD", "u32,v3,v3,f32,b,b,b,b,i32->i32", vise.joaat("sp_exp_sparks_med"), o.x, o.y, o.z + (if o.alvo == "caixa" then 1.2 else 7.5), 0, 0, 0, 1.0, false, false, false, false, 0)
end
local function acabou_luz(o: any, certo: boolean)
    if o.escada then B.sumir(o.escada) end
    prox = B.agora + (if certo then 45 else 90)
    if not certo then return end
    table.insert(arrumados, { x = o.x, y = o.y })
    while #arrumados > 12 do table.remove(arrumados, 1) end
    consertos_luz += 1
    placar.consertos += 1
    faisca(o)
    local geral = B.E.sem_luz == true
    if not geral or consertos_luz >= CFG.consertos then
        consertos_luz = 0
        pcall(vise.events.emit, "leonida:luz_voltou", { geral = geral, x = o.x, y = o.y })
        log("companhia de luz terminou: a luz voltou")
    else log(string.format("poste consertado (%d de %d)", consertos_luz, CFG.consertos)) end
end
local sem_lugar = 0
local function consertar_luz(): boolean
    local function ja_arrumei(q: any): boolean
        for _, a in ipairs(arrumados) do if dist(a.x, a.y, q.x, q.y) < 25 then return true end end
        return false
    end
    return L.procurar(110, ja_arrumei, function(s) -- a resposta vem uns quadros depois
        if Q.obra or not Q.calmo(40) then prox = B.agora + 15; return end
        if not s then -- nada para consertar perto daqui: depois de um tempo, a luz volta por conserto feito em outra rua
            sem_lugar += 1
            prox = B.agora + 30
            if sem_lugar >= 5 then
                sem_lugar = 0
                pcall(vise.events.emit, "leonida:luz_voltou", { geral = B.E.sem_luz == true, x = eu.x, y = eu.y })
                log("sem armario nem poste por perto: a luz voltou por conserto em outra rua")
            end
            return
        end
        sem_lugar = 0
        local ok = Q.comecar({ tipo = "luz", alvo = s.tipo, x = s.p.x, y = s.p.y, z = s.z, escolher = escolher_luz(s), terminar = terminar_luz, acabou = acabou_luz, roupa = { eletricista = LUZ }, cones = 3, longe_da_rua = 60, teto = 240,
            comboio = { Q.viatura(if rand() < 0.6 then "rede" else "energia", { "eletricista", "eletricista" }) } })
        if not ok then prox = B.agora + 15 end
    end)
end

-- ------------------------------------------------------------------ quem sai agora
local function procurar()
    if B.agora < prox or B.criando() > 0 or eu.v > 32 or B.cego() then return end
    prox = B.agora + 2
    local p = pedidos.calor
    if p then
        if B.agora - p.em > 60 then pedidos.calor = nil
        elseif B.agora - p.em > p.espera and Q.calmo(20) then
            if atender_calor(p) then pedidos.calor = nil end
            return
        end
    end
    p = pedidos.fogo
    if p and p.l and B.agora - p.em > p.espera and Q.calmo(15) then
        if combater(p) then pedidos.fogo = nil else p.vezes += 1; p.espera = B.agora - p.em + 5; if p.vezes > 10 then pedidos.fogo = nil end end
        return
    end
    p = pedidos.tornado
    if p then
        if B.agora - p.em > 600 or dist(p.x, p.y, eu.x, eu.y) > 1500 then pedidos.tornado = nil
        elseif B.agora - p.em > p.espera and Q.calmo(20) then
            if resgatar(p, "tornado") then pedidos.tornado = nil else p.vezes = (p.vezes or 0) + 1; if p.vezes > 12 then pedidos.tornado = nil end end
            return
        end
    end
    p = pedidos.casas
    if p then
        if (B.E.furacao or "") ~= "" then p.em = B.agora - p.espera -- com o furacao em cima ninguem sai: a equipe vai assim que ele passar
        elseif B.agora - p.em > 900 then pedidos.casas = nil
        elseif B.agora - p.em > p.espera and Q.calmo(30) and B.E.abrigado ~= true then
            if resgatar(p, "furacao") then pedidos.casas = nil else p.vezes = (p.vezes or 0) + 1; if p.vezes > 12 then pedidos.casas = nil end end
            return
        end
    end
    if CFG.luz and (B.E.sem_luz == true or B.E.escuro == true) and Q.calmo(40) and (B.E.raio_seg or 1e6) > 60 and (B.E.chuva or 0) < 0.5 and B.E.abrigado ~= true then
        if not consertar_luz() then prox = B.agora + 15 end
    elseif B.E.sem_luz ~= true and B.E.escuro ~= true then consertos_luz = 0 end
end

vise.on_tick(function()
    if not B.quadro() then return end
    seguro.passo()
    B.parte("equipe", Q.cuidar)
    B.parte("fogo", vigiar_fogo)
    if not Q.obra then B.parte("procurar", procurar) end
end)
pcall(vise.exports.provide, "leonida.socorro", function()
    local o = Q.obra
    local livre = o ~= nil and o.tipo == "incendio" and #o.grupos > 0 -- fogo apagado e o caminhao indo embora: o guincho ja pode vir
    for _, g in ipairs(if livre then (o :: any).grupos else {}) do if g.fase ~= "saindo" and g.fase ~= "acabou" then livre = false end end
    return { ativo = o ~= nil, livre = livre, tipo = if o then o.tipo else "", x = if o then o.x else 0, y = if o then o.y else 0, espera = pedidos.tornado ~= nil or pedidos.casas ~= nil,
        salvos = placar.salvos, consertos = placar.consertos, atendidos = placar.atendidos, fogos = placar.fogos or 0 }
end)
vise.on_unload(function()
    local o = Q.obra
    Q.obra = nil
    if o and o.tipo == "incendio" then guardar_extintores(o, true) end
    for _, v in ipairs(vapores) do B.fim_laco(v.id, true) end
    if o then for _, v in ipairs(o.vitimas or {}) do if not v.nossa and v.h then pcall(vise.events.emit, "leonida:liberado", { quem = v.h }) end end end
    pcall(vise.exports.revoke, "leonida.socorro")
    Q.limpar()
    B.encerrar()
    seguro.encerrar()
end)
pcall(function() (vise :: any).__bancada.socorro = { Q = Q, pedidos = pedidos, placar = placar, CFG = CFG } end)
log("carregado: bombeiros, ambulancia e companhia de luz")
