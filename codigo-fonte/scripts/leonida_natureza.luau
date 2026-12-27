-- Leonida Viva: natureza de cada estacao (24/12/2026). Script proprio.
--  * Queimada: na seca (marco a maio) o mato pega fogo longe das casas. Uma coluna de fumaca que se ve de
--    quilometros, a linha de fogo anda com o vento, para na estrada, espanta os bichos e acaba com a chuva,
--    com os bombeiros ou quando nao ha mais o que queimar. A noite as chamas iluminam em volta.
--  * Queima da cana em Ambrosia, nas manhas de dia util de outubro a marco, e queima controlada dos guardas
--    florestais no inverno, como na Florida de verdade.
--  * Sargaco: quando o mar traz a alga, ela se junta na linha da mare, com moscas; de manha a prefeitura limpa.
--  * Insetos da epoca: vaga-lumes na primavera, borboletas de dia, libelulas no pantano, nuvens de mosquitos
--    no calor umido do entardecer e os lovebugs de maio e setembro.
-- So acontece uma queimada por vez e nada disto toca em missao, casa ou carro do jogo.

local CFG = {
    queimada = true, cana = true, bombeiros = true,
    fogo_machuca = true,     -- encostar nas chamas queima
    sargaco = true, limpeza_da_praia = true,
    insetos = true,
    chamas = 8,              -- focos de fogo de perto, ao mesmo tempo
}

local B = require("leonida_base")("Natureza")
local seguro = require("leonida_seguro")("natureza", function() return B.agora end, B.log)
local Q = require("leonida_equipe")(B, seguro)
local nat, eu, dist, clamp, log, T = B.nat, B.eu, B.dist, B.clamp, B.log, B.T
local rand, floor, min, max, abs, sin, cos = math.random, math.floor, math.min, math.max, math.abs, math.sin, math.cos
local function horas(): number return (tonumber(B.E.num) or 0) * 24 + (tonumber(B.E.hf) or 12) end
local function entre(v: number, a: number, b: number): boolean return v >= a and v < b end

-- ------------------------------------------------------------------ lugares de mato
local MATO: { any }, CANA: { any } = {}, {}
do
    local ok, D = pcall(require, "leonida_dados")
    local SELVAGEM = { ["Grassrivers"] = 1, ["Pântano Buckskin"] = 1, ["Sul do Distrito Kelly"] = 1, ["West Kalaga"] = 1, ["Gellhorn"] = 1, ["Distrito Vice-Dale (oeste)"] = 1, ["Grayson"] = 1, ["Ambrosia"] = 2 }
    local nomes: { string } = {}
    local primeira = true
    for linha in string.gmatch(if ok and type(D) == "table" then (D :: any).bairros or "" else "", "[^\n]+") do
        if primeira then
            primeira = false
            for n in string.gmatch(linha, "[^|]+") do table.insert(nomes, n) end
        else
            local i, x, y = string.match(linha, "^(%d+) (%-?%d+) (%-?%d+)")
            local nome = nomes[tonumber(i) or 0]
            local tipo = SELVAGEM[nome or ""]
            if tipo then table.insert(if tipo == 2 then CANA else MATO, { x = tonumber(x), y = tonumber(y), nome = nome }) end
        end
    end
    if #MATO == 0 then log("sem a lista de lugares: queimadas desligadas") end
end
local function sortear_lugar(l: { any }, de: number, ate: number): any
    local op = {}
    for _, p in ipairs(l) do
        local a, r = rand() * 6.2832, 140 + rand() * 230
        local x, y = p.x + cos(a) * r, p.y + sin(a) * r
        local d = dist(x, y, eu.x, eu.y)
        if d > de and d < ate then table.insert(op, { x = x, y = y, nome = p.nome }) end
    end
    return if #op > 0 then op[rand(1, #op)] else nil
end

-- ------------------------------------------------------------------ queimada
local fogo: any = nil
local prox_sorteio = 0.0
local VISTA = 5200 -- a fumaca se ve daqui
local function comecar_fogo(tipo: string, p: any)
    local v = math.rad(tonumber(B.E.dir) or rand() * 360) -- de onde o vento vem (graus, 0 = norte)
    fogo = { tipo = tipo, x = p.x, y = p.y, z = min(max(eu.z, 1), 14), nome = p.nome, h0 = horas(), dura = if tipo == "mato" then 7 + rand() * 9 elseif tipo == "cana" then 1.6 + rand() * 1.4 else 4 + rand() * 3,
        dx = -sin(v), dy = -cos(v), forca = 0.0, avanco = 0.0, chamas = {}, brasas = {}, colunas = {}, area = 0.0, prox_coluna = 0, prox_chama = 0, prox_z = 0, prox_som = 0, perto_ha = 0.0, apagadas = 0 }
    log(string.format("%s em %s (%.0f, %.0f), a %.0f m", if tipo == "mato" then "queimada" elseif tipo == "cana" then "queima da cana" else "queima controlada", tostring(p.nome), p.x, p.y, dist(p.x, p.y, eu.x, eu.y)))
    pcall(vise.events.emit, "leonida:queimada", { tipo = tipo, x = p.x, y = p.y, nome = p.nome, fase = "comeco" })
end
local function limpar_colunas() if fogo then for _, c in ipairs(fogo.colunas) do B.fim_laco(c.id) end; fogo.colunas = {} end end
local function acabar_fogo(motivo: string)
    local f = fogo
    if not f then return end
    fogo = nil
    for _, c in ipairs(f.colunas) do B.fim_laco(c.id) end
    for _, c in ipairs(f.chamas) do B.fim_laco(c.id) end
    for _, c in ipairs(f.brasas) do B.fim_laco(c.id) end
    if f.som then pcall(vise.audio.stop, f.som) end
    log("fim do fogo: " .. motivo)
    pcall(vise.events.emit, "leonida:queimada", { tipo = f.tipo, x = f.x, y = f.y, nome = f.nome, fase = "fim", motivo = motivo, area = f.area })
end
-- o que cada dia traz e decidido uma vez, de manha: na seca forte, ate um dia em cada tres tem queimada
local plano: any = { dia = -1, tipo = nil, hora = 0.0 }
local function planejar(dia: number)
    local E, r = B.E, rand()
    local mes, risco = tonumber(E.mes) or 6, tonumber(E.risco_fogo) or 0
    local seca = clamp((risco - 0.42) / 0.5, 0, 1)
    plano.dia, plano.tipo, plano.hora = dia, nil, 9 + rand() * 3
    if CFG.queimada and r < 0.33 * seca then plano.tipo, plano.hora = "mato", 10.5 + rand() * 5
    elseif E.fds == true then return
    elseif CFG.queimada and (mes == 12 or mes <= 2) and risco < 0.55 and r > 0.88 then plano.tipo = "controlada"
    elseif CFG.cana and (mes >= 10 or mes <= 3) and r > 0.5 then plano.tipo = "cana" end
end
local function sorteio_fogo()
    if fogo or #MATO == 0 then return end
    local E = B.E
    local h, dia = tonumber(E.hf) or 12, tonumber(E.num) or 0
    if plano.dia ~= dia then planejar(dia) end
    if not plano.tipo or h < plano.hora or h > plano.hora + 2.5 or (E.chuva or 0) > 0.1 or (E.furacao or "") ~= "" or (plano.tipo ~= "mato" and (E.vento or 0) > 9) then return end
    local p = sortear_lugar(if plano.tipo == "cana" then CANA else MATO, 420, 4600)
    if not p then return end
    comecar_fogo(plano.tipo, p)
    plano.tipo = nil
end
local function cuidar_colunas(f: any, d: number)
    if B.agora < f.prox_coluna or not seguro.pode("fumaca") then return end
    f.prox_coluna = B.agora + 2.5
    local quer = if d > VISTA or f.forca < 0.08 then 0 elseif f.tipo == "cana" then 2 elseif f.forca > 0.7 then 3 elseif f.forca > 0.35 then 2 else 1
    while #f.colunas > quer do B.fim_laco(table.remove(f.colunas).id) end
    if #f.colunas < quer then
        local k = #f.colunas
        local lado = (k - 1) * 26 * (if k == 0 then 0 else 1)
        local x, y = f.x - f.dy * lado, f.y + f.dx * lado
        local id = if k == 1 then B.laco("ent_kit", "ent_amb_kit_amo_sugar_cane_field_smoke", x, y, f.z, 0, 2.2, VISTA, { wind = clamp((B.E.vento or 3) / 14, 0, 1), smolder = 0.2 })
            else B.laco("ent_core_amb", "ent_amb_fire_smoke_plume", x, y, f.z, 0, 2 + f.forca * 1.4, VISTA, { fire = if d < 1200 then 0.5 else 0, outwardSpeed = clamp((B.E.vento or 3) / 14, 0.1, 1) })
        if id then table.insert(f.colunas, { id = id, x = x, y = y }) end
        f.sem_efeito = (f.sem_efeito or 0) + (if id then -1 else 1)
        if f.sem_efeito > 6 then acabar_fogo("o jogo nao desenhou a fumaca"); return end
    end
    for _, c in ipairs(f.colunas) do B.evo(c.id, "LOD", if d > 900 then 1 else 0); B.evo(c.id, "lifetime", clamp(0.4 + f.forca * 0.6, 0, 1)) end
end
local function chao_seco(x: number, y: number, z: number): number? -- z do chao, ou nil se for agua, buraco ou estrada
    local g = B.chao(x, y, z + 28)
    if not g or abs(g - z) > 26 then return nil end
    local a = B.agua(x, y, g + 1)
    if a and a > g + 0.05 then return nil end
    local rx, ry, rz = B.estrada(x, y, g)
    if rx and dist(rx, ry, x, y) < 7 and abs(rz - g) < 6 then return nil end -- a estrada segura o fogo
    return g
end
local FRASES_FOGO: any = {
    mato = { "Queimada no mato", "Brush fire", "O mato está seco e o vento espalha o fogo. Fique longe e do lado de onde o vento vem.", "The brush is dry and the wind spreads the fire. Stay away, on the upwind side." },
    cana = { "Queima da cana", "Sugar cane burn", "Estão queimando a palha antes da colheita. A fumaça passa em uma ou duas horas.", "They burn the leaves before harvest. The smoke clears in an hour or two." },
    controlada = { "Queima controlada", "Prescribed burn", "Guardas florestais queimam o mato no inverno para evitar incêndio grande na seca.", "Rangers burn brush in winter to prevent big wildfires in the dry season." },
}
local function cuidar_frente(f: any, d: number, dt: number) -- as chamas de perto
    -- altura certa do terreno, quando ele ja esta carregado
    if not f.z_certo and d < 900 and B.agora >= f.prox_z then
        f.prox_z = B.agora + 2
        local g = B.chao(f.x, f.y, eu.z + 60) or B.chao(f.x, f.y, 90)
        if g then f.z, f.z_certo = g, true; limpar_colunas(); f.prox_coluna = 0 end
    end
    if d < 700 then
        local k = FRASES_FOGO[f.tipo]
        B.dica("fogo_" .. f.tipo, T(k[1], k[2]), T(k[3], k[4]), 900, 8)
    end
    if f.tipo == "mato" and f.forca > 0.3 and not f.parado then
        f.avanco += dt * (0.08 + 0.022 * clamp(tonumber(B.E.vento) or 3, 0, 16)) * f.forca
        if f.avanco > 130 then f.parado = true end
    elseif f.tipo ~= "mato" then f.avanco = min(70, f.avanco + dt * 0.16) end
    f.area = max(f.area, f.avanco * 72 / 10000) -- hectares
    for i = #f.chamas, 1, -1 do
        local c = f.chamas[i]
        if B.agora > c.ate or d > 820 or f.forca < 0.12 then
            table.remove(f.chamas, i)
            B.fim_laco(c.id)
            if d < 500 and #f.brasas < 6 then -- fica fumegando
                local id = B.laco("ent_core_amb", "ent_amb_smoke_slash_pile", c.x, c.y, c.z, 0, 1, 300)
                if id then table.insert(f.brasas, { id = id, ate = B.agora + 60 + rand() * 60 }) end
            end
        end
    end
    for i = #f.brasas, 1, -1 do local c = f.brasas[i]; if B.agora > c.ate or d > 600 then table.remove(f.brasas, i); B.fim_laco(c.id) end end
    if f.z_certo and d < 700 and f.forca > 0.25 and #f.chamas < CFG.chamas * f.forca and B.agora >= f.prox_chama and seguro.pode("chamas") then
        f.prox_chama = B.agora + 0.35
        f.vez = (f.vez or 0) % 9 + 1
        local lado = (f.vez - 5) * 8.5 + (rand() - 0.5) * 4
        local a_frente = f.avanco - abs(f.vez - 5) * 2.4 + (rand() - 0.5) * 5
        local x, y = f.x + f.dx * a_frente - f.dy * lado, f.y + f.dy * a_frente + f.dx * lado
        local livre = true
        for _, c in ipairs(f.chamas) do if dist(c.x, c.y, x, y) < 5 then livre = false; break end end
        if livre then
            local g = chao_seco(x, y, f.z)
            if g then
                local id = B.laco("ent_kit", if f.vez % 2 == 0 then "ent_amb_kit_amo_sugar_cane_field_fire" else "ent_amb_kit_amo_sugar_cane_field_fire_var", x, y, g, rand() * 6.28, 0.7 + 0.5 * f.forca, 1000, { spread = 0.4 + 0.4 * f.forca })
                if id then table.insert(f.chamas, { id = id, x = x, y = y, z = g, ate = B.agora + 34 + rand() * 38, fase = rand() * 6 }) end
            end
        end
    end
    -- ouvir, ver e sentir o fogo
    local perto, dp = nil, 1e9
    for _, c in ipairs(f.chamas) do local dc = dist(c.x, c.y, eu.x, eu.y); if dc < dp then perto, dp = c, dc end end
    f.dp, f.perto = dp, perto
    if perto and dp < 140 and B.agora >= (f.prox_susto or 0) then -- bicho e gente correm das chamas
        f.prox_susto = B.agora + 0.8
        f.vez_susto = (f.vez_susto or 0) % #f.chamas + 1 -- uma chama de cada vez, sem pular nenhuma
        local c = f.chamas[f.vez_susto]
        f.fugiu = f.fugiu or {}
        for _, h in ipairs(B.listar("gente", c.x, c.y, c.z, 17, 10)) do
            if h ~= eu.jog and not B.meus[h] and (f.fugiu[h] or 0) < B.agora and B.sim("PED::IS_PED_ON_FOOT", h) and not B.sim("ENTITY::IS_ENTITY_DEAD", h) then
                local okp, tipo = nat("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->i32", h)
                if okp and tipo < 7 then -- (7 e 8 = tem dono)
                    f.fugiu[h] = B.agora + 25
                    nat("TASK::TASK_FLEE_COORD", "h,v3,i32,u64->", h, c.x, c.y, c.z, 4, "0x0")
                end
            end
        end
    end
    if perto and dp < 190 and B.agora >= f.prox_som then
        f.prox_som = B.agora + 12.2
        f.som = B.tocar("queimada", perto.x, perto.y, perto.z + 1, 1.3 + 0.8 * f.forca, 14, 190)
    end
    if perto and dp < 220 and B.agora >= (f.prox_fumaca or 0) then -- quem esta perto do fogo tosse e se afasta (leonida_reacoes)
        f.prox_fumaca = B.agora + 4
        vise.events.emit("leonida:fumaca", { x = perto.x, y = perto.y })
    end
    if dp < 45 then B.dica("fumaca", T("Fumaça", "Smoke"), T("Arde nos olhos e corta o fôlego. Saia do caminho do vento.", "It stings your eyes and cuts your breath. Get out of the wind's path."), 400, 6) end
end
local prox_queima = 0.0
local function calor_do_fogo(f: any)
    local c = f.perto
    if not c then return end
    if B.E.noite == true or (tonumber(B.E.sf) or 1) < 0.12 then -- de noite as chamas iluminam em volta
        local n = 0
        for _, o in ipairs(f.chamas) do
            if n < 3 and dist(o.x, o.y, eu.x, eu.y) < 170 then
                n += 1
                nat("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", o.x, o.y, o.z + 1.6, 255, 128, 38, 17, 7 + 2.2 * sin(B.agora * 9 + o.fase) + 1.4 * sin(B.agora * 23 + o.fase * 2))
            end
        end
    end
    if CFG.fogo_machuca and eu.pe and B.agora >= prox_queima and B.E.missao ~= true and B.E.sobrevivencia ~= false and dist(c.x, c.y, eu.x, eu.y) < 2.3 and abs(c.z - eu.z) < 3 then
        prox_queima = B.agora + 0.5
        local ok, v = nat("ENTITY::GET_ENTITY_HEALTH", "h->i32", eu.jog)
        local ok2, m = nat("PED::GET_PED_MAX_HEALTH", "h->i32", eu.jog)
        if ok and ok2 and type(v) == "number" and type(m) == "number" and v > m * 0.15 then
            nat("ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", eu.jog, floor(max(v - max(1, m * 0.035), m * 0.15)), B.NADA, false, false)
            nat("PAD::SET_CONTROL_SHAKE", "i32,i32,i32->", 0, 180, 90)
            pcall(vise.events.emit, "leonida:queimou", {})
        end
    end
end
-- bombeiros (no mato) ou guardas florestais (queima controlada e cana)
local function uniforme(): { string }
    local c = if eu.y < -4800 then "mc" elseif eu.y > 3600 then "lc" else "kc"
    return { "s_m_x_" .. c .. "_firefighteruniform_00", "s_f_x_" .. c .. "_firefighteruniform_00", "s_m_x_" .. c .. "_firefighteruniform_00" }
end
local prox_equipe = 0.0
local function chamar_bombeiros(f: any, d: number, dt: number)
    if Q.obra then return end
    f.perto_ha = if d < 330 and f.z_certo and f.forca > 0.3 and #f.chamas > 1 then f.perto_ha + dt else 0
    if f.perto_ha < 22 or not CFG.bombeiros or B.agora < prox_equipe or f.equipe or not Q.calmo(35) then return end
    prox_equipe = B.agora + 45
    local mato = f.tipo == "mato"
    local ok = Q.comecar({ tipo = if mato then "bombeiros do mato" else "guardas da queima", x = f.x + f.dx * f.avanco, y = f.y + f.dy * f.avanco, z = f.z, longe_da_rua = 130, solto = true, teto = 300, recuo = 6, cones = if mato then 2 else 0, grupo_cones = if mato then 2 else 1, f = f, -- os cones vem na picape dos guardas
        roupa = { bombeiro = uniforme(), guarda = { "s_m_x_aa_parkranger_00", "s_f_x_aa_parkranger_00", "s_m_x_aa_wildernessranger_00" } },
        comboio = if mato then { { "firetruk2", { "bombeiro", "bombeiro", "bombeiro" }, sirene = true }, { "bison1800", { "guarda", "guarda" } } } else { { "bison1800", { "guarda", "guarda" } } },
        escolher = function(o: any, _g: any, w: any): any
            local fg = o.f
            if fg ~= fogo or w.feitos >= 6 then return nil end
            if w.papel == "guarda" or not mato then -- vigia de longe e anota
                if w.feitos >= 3 then return nil end
                local a = (w.banco * 34 + w.feitos * 17) - 24
                return { tipo = "vigiar", x = fg.x + fg.dx * (fg.avanco - 26) - fg.dy * a, y = fg.y + fg.dy * (fg.avanco - 26) + fg.dx * a, z = fg.z, ox = fg.x + fg.dx * fg.avanco, oy = fg.y + fg.dy * fg.avanco,
                    cen = Q.um({ "stand_tablet", "stand_write_notebook", "stand_binoculars", "stand_checkmap" }), seg = 30, chega = 4 }
            end
            local melhor, dm = nil, 1e9
            local wx, wy = B.onde(w.h)
            for _, c in ipairs(fg.chamas) do
                if wx and not c.dono then local dc = dist(c.x, c.y, wx, wy); if dc < dm then melhor, dm = c, dc end end
            end
            if not melhor then return if #fg.chamas > 0 or fg.forca > 0.25 then "espera" else nil end
            melhor.dono, melhor.ate = w, max(melhor.ate, B.agora + 40)
            return { tipo = "apagar", chama = melhor, x = melhor.x - fg.dx * 6.5, y = melhor.y - fg.dy * 6.5, z = melhor.z, ox = melhor.x, oy = melhor.y, cen = "stand_hose_lawn", seg = 11, chega = 2.2, corre = dm > 25 }
        end,
        terminar = function(o: any, _g: any, _w: any, t: any, falhou: boolean)
            if falhou or t.tipo ~= "apagar" or o.f ~= fogo then return end
            t.chama.ate = 0
            B.estalo("ent_core_amb", "ent_amb_smoke_slash_pile", t.x, t.y, t.z, 1)
            fogo.apagadas += 1
            if fogo.apagadas >= 9 then fogo.vencida = fogo.vencida or horas() end -- controlado
        end,
        acabou = function(o: any, _certo: boolean) if o.f == fogo and fogo then fogo.equipe = false; prox_equipe = B.agora + 90 end end })
    if ok then f.equipe = true end
end
local prox_fogo, antes_fogo = 0.0, 0.0
local function cuidar_fogo()
    local f = fogo
    if not f then return end
    calor_do_fogo(f)
    if B.agora < prox_fogo then return end
    local dt = clamp(B.agora - antes_fogo, 0.02, 0.6)
    antes_fogo, prox_fogo = B.agora, B.agora + 0.2
    local d = dist(f.x + f.dx * f.avanco, f.y + f.dy * f.avanco, eu.x, eu.y)
    local idade = horas() - f.h0
    if idade < -1 or idade > f.dura + 2 then acabar_fogo("queimou tudo"); return end
    if d > VISTA + 1500 then acabar_fogo("ficou longe"); return end
    -- cresce, dura e morre; a chuva e os bombeiros aceleram o fim
    local alvo = clamp(idade / (f.dura * 0.14), 0.15, 1) * clamp((f.dura - idade) / (f.dura * 0.25), 0, 1)
    f.molhou = clamp((f.molhou or 0) + dt * (if (B.E.chuva or 0) > 0.25 then 0.02 else -0.004), 0, 1)
    alvo *= 1 - f.molhou
    if f.vencida then alvo = 0 end
    if f.tipo == "controlada" then alvo *= 0.6 end
    f.forca += clamp(alvo - f.forca, -dt * 0.03, dt * 0.05)
    if f.forca < 0.05 and (f.vencida or f.molhou > 0.6 or idade > f.dura * 0.8) then acabar_fogo(if f.vencida then "bombeiros" elseif f.molhou > 0.6 then "chuva" else "queimou tudo"); return end
    cuidar_colunas(f, d)
    if fogo ~= f then return end
    cuidar_frente(f, d, dt)
    chamar_bombeiros(f, d, dt)
end

-- ------------------------------------------------------------------ sargaco na linha da mare
local ALGA = { { "des_mtl_dtt_haybale_end5", 0.42 }, { "vfx_hay_pile_01", 0.28 }, { "des_mtl_dtt_haybale_end3", 0.36 }, { "vfx_hay_pile_02", 0.26 }, { "vfx_hay_debris_01", 0.1 }, { "vfx_hay_pile_03", 0.28 } }
local alga: any = { montes = {}, prox = 0, ax = nil, ay = 0, fila = 0, n = 0, moscas = 0, erros = 0 }
local function beira(x: number, y: number, ux: number, uy: number, nivel: number): (number?, number, number) -- onde a onda para
    local dentro, fora = nil, nil
    for d = -36, 90, 7 do
        local g = B.chao(x + ux * d, y + uy * d, nivel + 12)
        if g and g > nivel + 0.28 then dentro = d elseif dentro then fora = d; break end
    end
    if not dentro or not fora then return nil, 0, 0 end
    local a, b = dentro :: number, fora :: number
    for _ = 1, 4 do
        local m = (a + b) / 2
        local g = B.chao(x + ux * m, y + uy * m, nivel + 12)
        if g and g > nivel + 0.28 then a = m else b = m end
    end
    local px, py = x + ux * a, y + uy * a
    return px, py, B.chao(px, py, nivel + 12) or nivel + 0.3
end
local function tirar_monte(i: number, ja: boolean?)
    local m = table.remove(alga.montes, i)
    if m.moscas then B.fim_laco(m.moscas); alga.moscas -= 1 end
    if m.h then if ja then B.apagar(m.h) else B.sumir(m.h) end end
end
local function por_monte(x: number, y: number, z: number, k: number)
    local mod = ALGA[(k + rand(0, 2)) % #ALGA + 1]
    if alga["sem_" .. mod[1]] then mod = ALGA[1] end
    local med = B.medidas(mod[1])
    local alt = z + mod[2] - (if med then med.z1 else mod[2] + 0.9)
    local m: any = { x = x, y = y, z = z, k = k }
    table.insert(alga.montes, m)
    B.objeto(mod[1], x, y, alt, function(h)
        if not h then m.fora = true; if not B.olhando(x, y, z) then alga["sem_" .. mod[1]] = true; alga.erros += 1 end; return end
        m.h = h
        nat("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, false, false, false) -- da para andar por cima
        nat("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, true)
        nat("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, rand() * 360)
    end, dist(x, y, eu.x, eu.y) < 48)
end
local function cuidar_alga()
    if B.agora < alga.prox then return end
    alga.prox = B.agora + 0.3
    local E, S = B.E, B.S
    local q = tonumber(E.sargaco) or 0
    for i = #alga.montes, 1, -1 do
        local m = alga.montes[i]
        local d = dist(m.x, m.y, eu.x, eu.y)
        if m.fora or d > 150 or (q < 0.1 and d > 60) then tirar_monte(i, d > 90); return end
    end
    if not CFG.sargaco or q < 0.2 or alga.erros > 4 or E.missao == true then return end
    local mar = tonumber(S.mar) or 1e6
    if mar > 95 or S.areia ~= true or (tonumber(S.ux) or 0) < 0.2 or eu.z - (tonumber(S.mar_z) or 0) > 8 then return end -- praias viradas para o Atlantico
    if not alga.ax or dist(alga.ax, alga.ay, eu.x, eu.y) > 42 then alga.ax, alga.ay, alga.fila = eu.x, eu.y, 0 end
    local quantos = floor(3 + 11 * q)
    if #alga.montes >= quantos + 3 or alga.fila >= 17 or B.criando() > 0 or not seguro.pode("sargaco") then return end
    alga.fila += 1
    local passo = (if alga.fila % 2 == 0 then 1 else -1) * floor(alga.fila / 2) * 7.5 + (rand() - 0.5) * 4
    local ux, uy = S.ux, S.uy
    local x, y, z = beira(alga.ax - uy * passo, alga.ay + ux * passo, ux, uy, tonumber(S.mar_z) or 0)
    if not x then return end
    for _, m in ipairs(alga.montes) do if dist(m.x, m.y, x, y) < 5.5 then return end end
    if dist(x, y, eu.x, eu.y) < 48 and B.a_vista(x, y, z, 1.6) then return end -- nada aparece na sua frente
    alga.n += 1
    por_monte(x, y, z, alga.n)
end
local function cheiro_da_alga()
    local perto, dp = nil, 1e9
    for _, m in ipairs(alga.montes) do local d = dist(m.x, m.y, eu.x, eu.y); if m.h and d < dp then perto, dp = m, d end end
    if not perto then return end
    if dp < 9 then B.dica("sargaco", T("Sargaço na areia", "Seaweed on the beach"), T("Alga trazida do Atlântico. Apodrece no sol e cheira a ovo podre; o mar perto dela fica marrom.", "Seaweed carried in from the Atlantic. It rots in the sun and smells like rotten eggs."), 1800, 8) end
    if dp < 26 and not perto.moscas and alga.moscas < 3 and (B.E.temp or 25) > 18 and B.E.noite ~= true then
        perto.moscas = B.laco("ent_core_amb", "ent_amb_insects_flies", perto.x, perto.y, perto.z + 0.5, 0, 1, 40)
        if perto.moscas then alga.moscas += 1 end
    end
end
-- a prefeitura limpa de manha: dois funcionarios com ancinho
local turma: any = nil
local limpou_em, prox_turma = -1, 0.0
local function lugar_da_turma(): (number?, number, number) -- de onde os dois chegam: atras de um monte que voce nao olha, ou la do fim da praia
    local ux, uy = tonumber(B.S.ux) or 1, tonumber(B.S.uy) or 0
    for i = #alga.montes, 1, -1 do
        local m = alga.montes[i]
        if m.h and dist(m.x, m.y, eu.x, eu.y) > 38 then
            local x, y = m.x - ux * 13, m.y - uy * 13
            if not B.olhando(x, y, m.z) then return x, y, m.z + 1 end
        end
    end
    for lado = -1, 1, 2 do
        local x, y = eu.x - uy * 96 * lado - ux * 6, eu.y + ux * 96 * lado - uy * 6
        local g = B.chao(x, y, eu.z + 12)
        local a = if g then B.agua(x, y, g + 1) else nil
        if g and abs(g - eu.z) < 7 and not (a and a > g) and not B.olhando(x, y, g) then return x, y, g + 1 end
    end
    return nil, 0, 0
end
local function cuidar_turma()
    local h = tonumber(B.E.hf) or 12
    if not turma then
        if not CFG.limpeza_da_praia or limpou_em == B.E.num or B.agora < prox_turma or not entre(h, 5.8, 10.5) or #alga.montes < 4 or B.criando() > 0 or not Q.calmo(40) or (B.E.chuva or 0) > 0.2 then return end
        prox_turma = B.agora + 3
        local x, y, z = lugar_da_turma()
        if not x then return end
        local t: any = { gente = {}, desde = B.agora }
        turma = t
        for i = 1, 2 do
            B.pessoa(if i == 1 then "s_m_x_aa_municipalworker_00" else "s_m_x_aa_municipalworkerservice_00", x - (tonumber(B.S.ux) or 1) * i * 1.8, y - (tonumber(B.S.uy) or 0) * i * 1.8, z, 0, function(p)
                if not p then return end
                if turma ~= t then B.apagar(p); return end
                t.veio = true; limpou_em = B.E.num
                nat("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", p, true) -- um barulho qualquer nao faz largar o rastelo
                B.cenario(p, "stand_rake", 12) -- pega o rastelo aqui, longe da vista, e ja chega com ele na mao
                table.insert(t.gente, { h = p, prox = B.agora + 1.6, chegando = true })
            end, false, true)
        end
        return
    end
    if B.agora - turma.desde < 6 or (B.criando() > 0 and B.agora - turma.desde < 40) then return end -- ainda chegando
    if not turma.veio then turma, prox_turma = nil, B.agora + 15; return end -- ninguem conseguiu chegar sem aparecer do nada: tenta de novo
    local acabou = #turma.gente == 0 or h > 11 or #alga.montes == 0 or B.E.missao == true or B.agora - eu.tiro < 5 or B.agora - turma.desde > 600
    for i = #turma.gente, 1, -1 do
        local w = turma.gente[i]
        local x, y = B.onde(w.h)
        if not x or not B.existe(w.h) then table.remove(turma.gente, i)
        elseif acabou or dist(x, y, eu.x, eu.y) > 190 then
            nat("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", w.h, false)
            B.passear(w.h); B.soltar(w.h); table.remove(turma.gente, i)
        elseif B.agora >= w.prox then
            w.prox = B.agora + 0.5
            if w.chegando then w.chegando = nil; B.parar(w.h) end
            local m = w.monte
            if m and not m.h then m = nil end
            if not m then
                local dm = 1e9
                for _, o in ipairs(alga.montes) do local d = dist(o.x, o.y, x, y); if o.h and not o.dono and d < dm then m, dm = o, d end end
                w.monte = m
                if m then m.dono = w; w.fase = "indo"; w.saiu = B.agora; B.ir(w.h, m.x - (B.S.ux or 1) * 1.8, m.y - (B.S.uy or 0) * 1.8, m.z, 1) else w.prox = B.agora + 3 end
            elseif w.fase == "indo" and (dist(x, y, m.x, m.y) < 3 or B.agora - w.saiu > 40) then
                w.fase, w.ate = "rastelo", B.agora + 24
                nat("ENTITY::SET_ENTITY_HEADING", "h,f32->", w.h, B.rumo(x, y, m.x, m.y))
                B.cenario(w.h, "stand_rake", 27)
            elseif w.fase == "rastelo" and B.agora > w.ate then
                w.monte = nil
                B.parar(w.h)
                for k, o in ipairs(alga.montes) do if o == m then tirar_monte(k); break end end
            end
        end
    end
    if acabou and #turma.gente == 0 then turma = nil; log("limpeza da praia terminou") end
end

-- ------------------------------------------------------------------ insetos da epoca
local enxames: { any } = {}
local prox_inseto = 0.0
local function que_inseto(): (string?, number, number) -- efeito, altura, quantos
    local E = B.E
    local h, mes, t = tonumber(E.hf) or 12, tonumber(E.mes) or 6, tonumber(E.temp) or 25
    local nasce, poe = tonumber(E.nasce) or 6.5, tonumber(E.poe) or 19
    local fora = E.no_mato == true
    if (E.chuva or 0) > 0.08 or (E.vento or 0) > 8.5 or t < 15 then return nil, 0, 0 end
    if fora and entre(mes, 3, 7) and t > 17 and entre(h, poe + 0.15, poe + 2.6) then return "ent_amb_insects_fireflies", 0.9, if mes == 4 or mes == 5 then 4 else 2 end
    if (mes == 5 or mes == 9 or (mes == 4 and (E.dia or 1) > 18)) and entre(h, 9.5, 17) and t > 23 then return "ent_amb_insects_gnats", 1.4, 3 end -- lovebugs
    if entre(h, poe - 0.8, poe + 1.6) and entre(mes, 5, 11) and t > 23 and (fora or (tonumber(B.S.mar) or 1e6) < 60) then return "ent_amb_insects_gnats", 1.7, 2 end
    if entre(h, nasce + 2, poe - 2) and t < 35 then
        if fora and entre(mes, 5, 11) and rand() < 0.5 then return "ent_amb_insects_dragonflies", 0.9, 2 end
        if (B.S.piso == "grama" or fora) and entre(mes, 3, 12) then return "ent_amb_insects_butterflies_v" .. tostring(floor((tonumber(E.num) or 1) + mes) % 4 + 1), 0.8, 2 end
    end
    return nil, 0, 0
end
local function cuidar_insetos()
    if B.agora < prox_inseto then return end
    prox_inseto = B.agora + 1.4
    local qual, alt, quantos = que_inseto()
    if not CFG.insetos or B.E.abrigado == true or eu.v > 9 or B.E.missao == true then qual = nil end
    for i = #enxames, 1, -1 do
        local x = enxames[i]
        if B.agora > x.ate or x.qual ~= qual or dist(x.x, x.y, eu.x, eu.y) > 34 then table.remove(enxames, i); B.fim_laco(x.id) end
    end
    if not qual or #enxames >= quantos or not seguro.pode("insetos") then return end
    local a, r = rand() * 6.28, 6 + rand() * 11
    local x, y = eu.x + cos(a) * r, eu.y + sin(a) * r
    local g = B.chao(x, y, eu.z + 3)
    if not g or abs(g - eu.z) > 5 then return end
    local ag = B.agua(x, y, g + 1)
    local id = B.laco("ent_core_amb", qual, x, y, (if ag and ag > g then ag else g) + alt, 0, 1, 60)
    if id then table.insert(enxames, { id = id, qual = qual, x = x, y = y, ate = B.agora + 30 + rand() * 40 }) end
    if qual == "ent_amb_insects_fireflies" then B.dica("vagalume", T("Vaga-lumes", "Fireflies"), T("Na primavera eles acendem logo depois do pôr do sol, só onde não há luz da cidade.", "In spring they light up right after sunset, only away from city lights."), 7200, 7)
    elseif alt == 1.4 then B.dica("lovebug", T("Lovebugs", "Lovebugs"), T("Voam em casal, duas vezes por ano, e sujam o para-brisa de todo mundo.", "They fly in pairs, twice a year, and splatter everyone's windshield."), 7200, 7) end
end

-- ------------------------------------------------------------------ quadro a quadro
local prox_devagar = 0.0
vise.on_tick(function()
    if not B.quadro() then return end
    seguro.passo()
    B.parte("fogo", cuidar_fogo)
    B.parte("equipe", Q.cuidar)
    B.parte("alga", cuidar_alga)
    if turma then B.parte("turma", cuidar_turma) end
    B.parte("insetos", cuidar_insetos)
    if B.agora < prox_devagar then return end
    prox_devagar = B.agora + 1
    B.parte("cheiro", cheiro_da_alga)
    if not turma then B.parte("turma", cuidar_turma) end
    if B.agora >= prox_sorteio and B.E.missao ~= true and B.E.num ~= nil then prox_sorteio = B.agora + 6; B.parte("sorteio", sorteio_fogo) end
end)
pcall(vise.exports.provide, "leonida.natureza", function()
    local f = fogo
    return { fogo = f ~= nil, tipo = if f then f.tipo else "", x = if f then f.x else 0, y = if f then f.y else 0, nome = if f then f.nome or "" else "", forca = if f then f.forca else 0, area = if f then f.area else 0,
        chama = if f and f.dp then min(f.dp, 1e6) else 1e6, bombeiros = Q.obra ~= nil, algas = #alga.montes }
end)
vise.on_unload(function()
    Q.obra = nil
    pcall(vise.exports.revoke, "leonida.natureza")
    if fogo and fogo.som then pcall(vise.audio.stop, fogo.som) end
    fogo = nil
    Q.limpar()
    B.encerrar()
    seguro.encerrar()
end)
pcall(function()
    (vise :: any).__bancada.natureza = { Q = Q, CFG = CFG, fogo = function() return fogo end, comecar = comecar_fogo, alga = alga, enxames = enxames, turma = function() return turma end, MATO = MATO, CANA = CANA, inseto = que_inseto,
        sorteio = function(v: boolean) prox_sorteio = if v then 0 else 1e12 end }
end)
log(string.format("carregado: %d lugares de mato e %d de cana", #MATO, #CANA))
