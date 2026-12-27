-- Leonida Viva: tempestade giratoria, tornado F1 a F5, tromba-d'agua, e a nota no fim.
-- Como na vida real:
--  * So nasce com TODOS os ingredientes: ar umido, instavel, giro no vento, base baixa e um
--    gatilho (frente chegando, brisa do mar a tarde, faixa de furacao). Se faltar um, nao nasce.
--  * Nasce onde faz sentido: campo, pantano, bairro e baia; quase nunca no meio dos predios
--    altos ou no morro. No verao, com vento fraco, tromba-d'agua nas baias e nas Keys.
--  * A tempestade cresce, amadurece, a base baixa e gira (nuvem-parede), a poeira gira no chao
--    antes de o funil chegar, o tornado amadurece, encolhe, vira corda e se desfaz. Tempestade
--    forte pode fazer outro logo depois (familia de tornados).
--  * O funil fica atras e a direita da chuva; gira no sentido anti-horario; o lado direito
--    (onde o giro soma com o andar da tempestade) e o mais forte.
--  * Cada forca entrega o vento e o estrago da escala oficial (EF0 a EF5).
--  * A nota sai DEPOIS, na vistoria, pelos estragos que ficaram no caminho (como o servico de
--    meteorologia americano faz). O furacao ganha a categoria dele (1 a 5, Saffir-Simpson).
return function(ctx: any)
    local CFG, met, cal, sc, tor, furacao, pos, clima, EF = ctx.CFG, ctx.met, ctx.cal, ctx.sc, ctx.tor, ctx.furacao, ctx.pos, ctx.clima, ctx.EF
    local G = ctx.ganchos
    local agora, log, avisar, nat, T, L, clamp, lerp = ctx.agora, ctx.log, ctx.avisar, ctx.nat, ctx.T, ctx.L, ctx.clamp, ctx.lerp
    local aplicar_no_ceu, definir_vento, relampago, direcao_cardinal = ctx.aplicar_tempo, ctx.definir_vento, ctx.relampago, ctx.direcao_cardinal
    local veiculo_do, abrigado, vetor_vel, por_vel = ctx.veiculo_do, ctx.abrigado, ctx.vetor_vel, ctx.por_vel
    local ferir, lataria, por_lataria, tremer = ctx.ferir, ctx.lataria, ctx.por_lataria, ctx.tremer
    local rand, sin, cos, sqrt, abs, max, min, floor = math.random, math.sin, math.cos, math.sqrt, math.abs, math.max, math.min, math.floor
    local TAU = math.pi * 2
    local NENHUM = string.rep("\0", 16)

    local seguro = require("leonida_seguro")("tornado", agora, log)
    ctx.seguro = seguro
    local chao = require("leonida_chao")
    local V = require("leonida_funil")(ctx)
    local M: any = { erros = 0, V = V, celulas = 0, chao = chao, dia = -1, n_dia = 0 }

    local function chance(p: number): boolean return rand() < p end
    local function normal(): number return (rand() + rand() + rand() + rand() - 2) * 1.732 end
    local function dec(v: number, casas: number?): string
        local s = string.format("%." .. (casas or 1) .. "f", v)
        return if ctx.INGLES then s else (string.gsub(s, "%.", ","))
    end
    -- vento oficial de cada nota, km/h (escala EF; F e o nome antigo da mesma escala)
    local FAIXA = { [0] = { 105, 137 }, { 138, 177 }, { 178, 217 }, { 218, 266 }, { 267, 322 }, { 323, 380 } }
    local function nota_do_vento(kmh: number): number
        if kmh < 105 then return -1 end
        for ef = 5, 0, -1 do if kmh >= FAIXA[ef][1] then return ef end end
        return -1
    end
    M.FAIXA = FAIXA

    -- ------------------------------------------------------------------ nome dos lugares
    local pontos: { any }? = nil
    local function nome_lugar(x: number, y: number): string
        if pontos == nil then
            pontos = {}
            local ok, D = pcall(require, "leonida_dados")
            local nomes: { string }? = nil
            if ok and type(D) == "table" then
                for l in string.gmatch((D :: any).bairros or "", "[^\n]+") do
                    if nomes == nil then
                        nomes = string.split(l, "|")
                    else
                        local i, bx, by = string.match(l, "^(%d+) (%-?[%d%.]+) (%-?[%d%.]+)")
                        if i then table.insert(pontos :: any, { tonumber(bx), tonumber(by), nomes[tonumber(i) :: number] }) end
                    end
                end
            end
        end
        local melhor, dm = nil, 1e18
        for _, p in ipairs(pontos :: any) do
            local d = (p[1] - x) ^ 2 + (p[2] - y) ^ 2
            if d < dm then melhor, dm = p[3], d end
        end
        if melhor == nil or dm > 3500 ^ 2 then return if chao.agua(x, y) then T("alto-mar", "open sea") else L("Leonida") end
        return L(melhor)
    end

    -- ------------------------------------------------------------------ ingredientes
    local PESO: { [string]: { [string]: number } } = {
        frente = { r = 1.0, p = 0.9, u = 0.8, c = 0.12, m = 0.25, b = 0.45, ["~"] = 0.25 },
        severo = { r = 1.0, p = 0.9, u = 0.8, c = 0.12, m = 0.20, b = 0.35, ["~"] = 0.15 },
        brisa = { r = 1.0, p = 0.8, u = 0.75, c = 0.08, m = 0.12, b = 0, ["~"] = 0 },
        furacao = { r = 0.9, p = 0.8, u = 0.9, c = 0.15, m = 0.15, b = 0.9, ["~"] = 0.7 },
        tromba = { b = 1.0, ["~"] = 0.8, r = 0, p = 0, u = 0, c = 0, m = 0 },
        teste = { r = 1.0, p = 1.0, u = 0.9, c = 0.25, m = 0.4, b = 0.5, ["~"] = 0.35 },
    }
    local function hora_agora(): number
        local h, m = ctx.hora_minuto()
        return h + m / 60
    end
    local function plano_de_hoje(): any
        local P = G.prev
        if not P or not P.plano then return nil end
        local ok, p = pcall(P.plano, met.dia_calculado)
        return if ok and type(p) == "table" then p else nil
    end
    -- o que esta levantando o ar agora (sem gatilho nao ha tempestade)
    local function gatilho(): string?
        local h = hora_agora()
        if furacao.ativo then
            return if furacao.fase == "landfall" and furacao.olho ~= true then "furacao" else nil
        end
        local p = plano_de_hoje()
        if p == nil then -- sem o modulo da previsao: so o dia severo do proprio mod
            return if met.dia_severo and h >= 12 and h <= 20 then "severo" else nil
        end
        if p.tipo == "frente" and p.hf and h > p.hf - 3.2 and h < p.hf + 0.7 and (p.severo or met.scp > 1) then return "frente" end
        if p.tipo == "pancadas" and h >= 11.5 and h <= 20.5 then
            local perto = false
            for k = -1, 1 do if p.H[floor(h) + 1 + k] == "thunder" then perto = true end end
            if perto then return if p.severo then "severo" elseif cal.mes >= 5 and cal.mes <= 10 then "brisa" else nil end
        end
        return nil
    end
    local GAT = {
        frente = T("frente fria chegando", "cold front arriving"), severo = T("calor da tarde e brisa do mar", "afternoon heat and sea breeze"),
        brisa = T("encontro das brisas do mar", "colliding sea breezes"), furacao = T("faixa de chuva do furacão", "hurricane rainband"),
        tromba = T("nuvem crescendo sobre água quente", "cloud growing over warm water"),
    }
    -- lista os ingredientes com o minimo de cada um; devolve tambem quantos faltam
    function M.receita(tipo: string?): ({ any }, number)
        local l: { any } = {}
        local faltam = 0
        local function item(nome: string, valor: number, casas: number, un: string, limite: number, acima: boolean)
            local ok = if acima then valor >= limite else valor <= limite
            if not ok then faltam += 1 end
            table.insert(l, { nome = nome, valor = dec(valor, casas) .. " " .. un, ok = ok,
                pede = (if acima then T("mín. ", "min ") else T("máx. ", "max ")) .. dec(limite, casas) .. " " .. un })
        end
        local q = ({
            frente = { 16, 400, 18, 150, 1300 }, severo = { 19, 1000, 15, 100, 1400 }, brisa = { 21, 800, 0, 0, 1200 },
            furacao = { 21, 300, 15, 200, 900 }, tromba = { 21, 300, 0, 0, 1100 },
        } :: any)[tipo or "severo"] or { 19, 1000, 15, 100, 1400 }
        item(T("Umidade (orvalho)", "Moisture (dew point)"), met.orvalho, 0, "\u{00B0}C", q[1], true)
        item(T("Instabilidade (CAPE)", "Instability (CAPE)"), met.cape, 0, "J/kg", q[2], true)
        if q[3] > 0 then
            item(T("Giro do vento em altura", "Wind shear aloft"), met.shear, 0, "m/s", q[3], true)
            item(T("Giro perto do chão", "Low-level spin"), met.srh, 0, "m\u{00B2}/s\u{00B2}", q[4], true)
        end
        item(T("Base da nuvem", "Cloud base"), met.lcl, 0, "m", q[5], false)
        if tipo == "tromba" then
            item(T("Mar quente", "Warm sea"), met.mar or 0, 0, "\u{00B0}C", 26, true)
            item(T("Vento fraco", "Light wind"), if G.prev then G.prev.vento_medio or G.prev.vento or 0 else 0, 0, "m/s", 7, false)
        end
        local g = if tipo then (GAT :: any)[tipo] else nil
        if g == nil then faltam += 1 end
        table.insert(l, { nome = T("Gatilho", "Trigger"), valor = g or T("nenhum", "none"), ok = g ~= nil, pede = T("algo que levante o ar", "something to lift the air") })
        return l, faltam
    end
    local function pode_tromba(px: number, py: number): boolean
        local h = hora_agora()
        if cal.mes < 5 or cal.mes > 10 or furacao.ativo then return false end
        if not ((h >= 7 and h <= 11.5) or (h >= 16 and h <= 19)) then return false end -- as horas em que elas mais aparecem
        if met.tempo == "thunder" or met.tempo == "hail" or met.tempo == "hurricane" or met.tempo == "fog" then return false end
        local q = chao.volta(px, py, 2500)
        if (q.b or 0) + (q["~"] or 0) < 0.25 then return false end
        local _, faltam = M.receita("tromba")
        return faltam == 0
    end

    -- ------------------------------------------------------------------ onde ele toca o chao
    -- sorteia entre lugares possiveis em volta; pesa o tipo do chao, o caminho e a distancia
    local function escolher_lugar(px: number, py: number, tipo: string, ux: number, uy: number, percurso: number, d1: number, d2: number, rumo: number?): (number?, number?)
        local pesos = PESO[tipo] or PESO.severo
        local cand: { any } = {}
        local total = 0
        for _ = 1, 110 do
            local a = if rumo then rumo + (rand() - 0.5) * 1.5 else rand() * TAU
            local d = d1 + (d2 - d1) * sqrt(rand())
            local x, y = px + sin(a) * d, py + cos(a) * d
            local w = pesos[chao.em(x, y)] or 0
            if w > 0 then
                local perto = 1e9
                for k = 1, 6 do
                    local s = percurso * k / 6
                    local cx, cy = x + ux * s, y + uy * s
                    w *= 0.55 + 0.45 * max(pesos[chao.em(cx, cy)] or 0, 0.05)
                    perto = min(perto, sqrt((cx - px) ^ 2 + (cy - py) ^ 2))
                end
                perto = min(perto, d)
                -- na maioria das vezes passa de lado; em cheio em voce e raro
                w *= if perto < 160 then 0.18 elseif perto < 2600 then 1.0 else 0.35
                total += w
                table.insert(cand, { x, y, w })
            end
        end
        if total <= 0 then return nil, nil end
        local r = rand() * total
        for _, c in ipairs(cand) do
            r -= c[3]
            if r <= 0 then return c[1], c[2] end
        end
        return cand[#cand][1], cand[#cand][2]
    end
    M.escolher_lugar = escolher_lugar

    -- forca: na Florida quase todos sao F0 e F1; F3 pra cima so com ambiente muito forte
    local function sortear_ef(stp: number, tipo: string): number
        if tipo == "tromba" then return if chance(0.75) then 0 else 1 end
        if tipo == "brisa" then return if chance(0.70) then 0 elseif chance(0.92) then 1 else 2 end
        if tipo == "furacao" then return if chance(0.55) then 0 elseif chance(0.75) then 1 else 2 end
        local ef = clamp(floor(0.35 + 0.9 * max(stp, 0) ^ 0.8 + normal() * 0.9 + 0.5), 0, 5)
        if ef >= 3 and stp < 1.5 then ef = 2 end
        if ef >= 4 and stp < 3.0 then ef = 3 end
        if ef >= 5 and stp < 5.0 then ef = 4 end
        return ef
    end
    M.sortear_ef = sortear_ef
    local function escolher_forma(ef: number, tipo: string): string
        local q = rand()
        if tipo == "tromba" then return if q < 0.6 then "tubo" else "corda" end
        if ef <= 0 then return if q < 0.55 then "corda" else "cone" end
        if ef == 1 then return if q < 0.65 then "cone" elseif q < 0.85 then "tubo" else "corda" end
        if ef == 2 then return if q < 0.60 then "cone" else "tubo" end
        if ef == 3 then return if q < 0.45 then "cone" elseif q < 0.75 then "tubo" else "cunha" end
        if ef == 4 then return if q < 0.30 then "cone" elseif q < 0.45 then "tubo" else "cunha" end
        return if q < 0.25 then "tubo" else "cunha"
    end

    -- ------------------------------------------------------------------ a tempestade nasce
    local NOME = {
        frente = "supercelula da frente", severo = "supercelula da tarde", brisa = "tempestade da brisa", furacao = "faixa de furacao",
        tromba = "tromba-d'agua", teste = "teste",
    }
    local teste_ef, teste_mar = 0, false
    -- tipo: frente, severo, brisa, furacao, tromba (nil = o gatilho de agora)
    function M.criar(px: number, py: number, teste: boolean, tipo_: string?, ef_: number?)
        if sc.ativa then return end
        local graus, vel, rumo
        local no_mar = false
        if teste then
            -- a tecla de teste: aparece na sua frente. Com mar na frente, mostra uma tromba-d'agua; no aperto seguinte volta aos tornados
            pcall(ctx.ler_camera)
            rumo = if ctx.cam.ok then -ctx.cam.rz else rand() * TAU
            local agua = 0
            for _, d in ipairs({ 500, 800, 1100, 1500 }) do
                local c = chao.em(px + sin(rumo) * d, py + cos(rumo) * d)
                if c == "~" or c == "b" then agua += 1 end
            end
            no_mar = agua >= 3 and not teste_mar
            teste_mar = no_mar
        end
        local tipo = if no_mar then "tromba" elseif teste then "teste" else tipo_ or gatilho() or "severo"
        if tipo == "frente" then graus, vel = 52 + normal() * 9, 15 + rand() * 7            -- frente empurra rapido para nordeste
        elseif tipo == "severo" then graus, vel = 46 + normal() * 14, 9 + rand() * 6
        elseif tipo == "brisa" then graus, vel = (if px > -3600 then 285 else 75) + normal() * 14, 2.5 + rand() * 3 -- devagar, para dentro da terra
        elseif tipo == "furacao" then graus, vel = 318 + normal() * 12, 15 + rand() * 7      -- roda com o furacao, muito rapido
        elseif tipo == "tromba" and not teste then graus, vel = rand() * 360, 2 + rand() * 3
        else -- teste: cruza de um lado para o outro
            graus, vel = math.deg(rumo) + (if rand() < 0.5 then 80 else -80), if no_mar then 3 else 8
        end
        local az = math.rad(graus)
        local ux, uy = sin(az), cos(az)

        local stp = if teste then max(met.stp, 2.5) else met.stp
        local _, faltam = M.receita(tipo)
        local ef = ef_ or sortear_ef(stp, tipo)
        if teste and not ef_ and not no_mar then
            teste_ef = teste_ef % 5 + 1 -- cada aperto da tecla mostra o proximo: F1, F2, F3, F4, F5
            ef = teste_ef
        end
        local tornadica = teste or tipo == "tromba" or (faltam == 0
            and chance(if tipo == "brisa" then 1 elseif tipo == "furacao" then 0.8 else clamp(0.2 + 0.25 * stp, 0.2, 0.92)))

        local dur = EF[ef].dur[1] + rand() * (EF[ef].dur[2] - EF[ef].dur[1])
        if tipo == "tromba" then dur = 200 + rand() * 420 elseif tipo == "furacao" or tipo == "brisa" then dur *= 0.7 end
        if teste then dur = min(dur, 260) end
        local t_cresce = if teste then 12 elseif tipo == "tromba" then 70 + rand() * 50 elseif tipo == "brisa" then 90 + rand() * 60 else 120 + rand() * 90
        local t_espera = if teste then 14 elseif tipo == "tromba" then 25 + rand() * 30 else 60 + rand() * 90
        local t_desce = if teste then 26 elseif tipo == "tromba" then 60 elseif ef >= 4 then 34 else 45

        -- O funil fica na beira da base da cumulonimbo, onde nao chove e da para ver o ceu claro por tras. Na supercelula
        -- e sempre atras e a direita da chuva (visto por quem anda com a tempestade); sc.x, sc.y = o centro da nuvem
        sc.raio = V.escolher_nuvem()
        local beira = sc.raio - 1300 -- 700 m para dentro do fim da base cheia: cabe a nuvem-parede de um F5
        local lado, tras = beira * 0.913, beira * 0.408
        if tipo == "furacao" then lado, tras = 400, 200 end
        tor.ox, tor.oy = uy * lado - ux * tras, -ux * lado - uy * tras

        local tx, ty: number?
        if tornadica then
            local d1, d2 = 1300, 5200
            if no_mar then d1, d2 = 600, 1200 elseif teste then d1, d2 = 800 + 220 * ef, 1250 + 290 * ef elseif tipo == "tromba" then d1, d2 = 700, 4200 elseif tipo == "furacao" then d1, d2 = 900, 4000 end
            tx, ty = escolher_lugar(px, py, tipo, ux, uy, vel * dur, d1, d2, rumo)
            if tx == nil and teste then tx, ty = px + sin(rumo) * d2, py + cos(rumo) * d2 end
            if tx == nil then tornadica = false end
        end
        if tipo == "tromba" and not tornadica then return end
        if tornadica and (teste or tipo == "tromba" or tipo == "brisa") then
            -- estes nascem em qualquer beira da nuvem, nao so atras: fica a de la, vista de onde voce esta
            local a = math.atan2((tx :: number) - px, (ty :: number) - py)
            tor.ox, tor.oy = sin(a) * beira, cos(a) * beira
        end
        sc.vx, sc.vy = ux * vel, uy * vel
        if tornadica then
            local t = t_cresce + t_espera + t_desce
            sc.x, sc.y = (tx :: number) - sc.vx * t - tor.ox, (ty :: number) - sc.vy * t - tor.oy
        else
            local dist, desvio = 8000 + rand() * 4000, (rand() - 0.5) * 5000
            sc.x, sc.y = px - ux * dist + uy * desvio, py - uy * dist - ux * desvio
        end
        if not teste then
            if M.dia ~= met.dia_calculado then M.dia, M.n_dia = met.dia_calculado, 0 end
            M.n_dia += 1
        end
        sc.ativa, sc.teste, sc.origem = true, teste, tipo
        sc.fase, sc.t = "crescendo", 0
        sc.dur_crescer, sc.tornado_em, sc.dur_desce = t_cresce, t_espera, t_desce
        sc.stp, sc.ef, sc.dur_tor = stp, ef, dur
        sc.granizo_cm = if tipo == "tromba" or tipo == "furacao" then 0 else met.granizo_cm
        sc.tornadica = tornadica
        sc.tipo = if tipo == "tromba" then "tromba" elseif tornadica then "tornado" elseif sc.granizo_cm >= 2.0 then "granizo" else "tempestade"
        sc.tornados = 0
        sc.longe = if tornadica then sqrt(((tx :: number) - px) ^ 2 + ((ty :: number) - py) ^ 2) / 1000 else 0 -- km ate onde ele vai tocar
        sc.aviso_tempestade, sc.aviso_rotacao = false, false
        -- o miolo da chuva: na supercelula vai a frente e a esquerda do centro; nas outras, de um lado, para nao tapar o funil de quem olha
        if tipo == "frente" or tipo == "severo" then
            sc.nx, sc.ny, sc.nr = ux * 1200 - uy * 850, uy * 1200 + ux * 850, 2050
        else
            local lx, ly = tor.ox / beira, tor.oy / beira
            local s = if rand() < 0.5 then 1 else -1
            if teste then s = if ly * sc.vx - lx * sc.vy > 0 then 1 else -1 end -- a nuvem anda e leva a chuva para longe de quem olha
            sc.nx, sc.ny, sc.nr = ly * s * 1950 - lx * 500, -lx * s * 1950 - ly * 500, 1450
        end
        sc.na_chuva = false
        M.parede = 0
        V.preparar()
        log(string.format("%s: vento %.0f m/s para %.0f graus | orvalho %.0f CAPE %.0f cisalhamento %.0f giro %.0f base %.0f STP %.1f | faltam %d ingredientes | %s",
            (NOME :: any)[tipo] or tipo, vel, graus % 360, met.orvalho, met.cape, met.shear, met.srh, met.lcl, stp, faltam,
            if tornadica then string.format("tornado F%d vai tocar em (%.0f, %.0f) %s, chao '%s', a %.1f km", ef, tx, ty, nome_lugar(tx :: number, ty :: number),
                chao.em(tx :: number, ty :: number), sqrt(((tx :: number) - px) ^ 2 + ((ty :: number) - py) ^ 2) / 1000) else "sem tornado"))
    end

    -- chance de nascer uma tempestade neste minuto real, e de que tipo
    function M.chance_agora(px: number, py: number): (number, string?)
        local g = gatilho()
        local p = 0
        -- um dia ruim faz uma ou duas tempestades assim perto de voce; so um surto faz tres
        if g ~= "furacao" and M.dia == met.dia_calculado and M.n_dia >= (if met.stp > 3 then 3 else 2) then return 0, g end
        if g == "furacao" then
            if M.celulas < 2 then p = 0.05 end
        elseif g == "frente" or g == "severo" then
            if met.scp > 1 and met.cape > 350 then
                local _, faltam = M.receita(g)
                p = if faltam == 0 then clamp(0.045 * met.scp, 0.04, 0.22) else clamp(0.014 * met.scp, 0.01, 0.07)
            end
        elseif g == "brisa" then
            local _, faltam = M.receita("brisa")
            if faltam == 0 and (met.tempo == "thunder" or met.tempo == "overcast") then p = 0.012 end
        end
        if g == nil and pode_tromba(px, py) then return 0.011, "tromba" end
        return p, g
    end
    -- uma vez por minuto real: a natureza decide se hoje, agora, nasce alguma coisa
    function M.minuto(px: number, py: number)
        if not CFG.tempo_severo or sc.ativa or G.missao then return end
        if not furacao.ativo then M.celulas = 0 end
        local p, g = M.chance_agora(px, py)
        if p > 0 and chance(p * CFG.chance_supercelula) then
            if g == "furacao" then M.celulas += 1 end
            M.criar(px, py, false, g)
        end
    end

    -- ------------------------------------------------------------------ registro para a vistoria
    local reg: any = nil
    local vistorias: { any } = {}
    local fenomenos: { any } = {}
    do
        local ok, l = pcall(vise.storage.get, "fenomenos")
        if ok and type(l) == "table" then for _, f in ipairs(l) do if type(f) == "table" then table.insert(fenomenos, f) end end end
    end
    M.fenomenos = fenomenos
    local function guardar_fenomeno(f: any)
        table.insert(fenomenos, 1, f)
        while #fenomenos > 14 do table.remove(fenomenos) end
        pcall(vise.storage.set, "fenomenos", fenomenos)
        pcall(vise.events.emit, "leonida:fenomeno", f)
    end
    pcall(vise.exports.provide, "leonida.fenomenos", function() return fenomenos end)

    local function abrir_registro()
        local h, mi = ctx.hora_minuto()
        reg = { x0 = tor.x, y0 = tor.y, dia = cal.dia, mes = cal.mes, ano = cal.ano, h = h, mi = mi, m = {}, km = 0, dur = 0, larg = 0, vmax = 0, nota = -1,
            casas = 0, destruidas = 0, predios = 0, arvores = 0, postes = 0, carros = 0, voados = 0, pessoas = 0, origem = sc.origem, passo = 0, teste = sc.teste }
    end
    -- anda 100 m: o que havia ali e o que o vento fez (quantidades tiradas do tipo do bairro)
    local function anotar_trecho(c: string, kmh: number, larg: number)
        local ef = nota_do_vento(kmh)
        if ef < 0 or reg == nil then return end
        local teto = -1
        local faixa = larg / 40
        if c == "u" or c == "c" then
            teto = 5
            local n = (if c == "u" then 0.55 else 0.30) * faixa * (0.6 + rand() * 0.8)
            if c == "u" then reg.casas += n else reg.predios += n end
            reg.destruidas += n * ({ [0] = 0, 0.01, 0.10, 0.35, 0.70, 0.95 } :: any)[ef]
            reg.arvores += faixa * 1.2 * rand()
            reg.postes += 0.35 * faixa * rand()
        elseif c == "r" then
            teto = 3 -- arvores, celeiros e casas moveis so provam ate F3...
            if chance(0.10 * min(faixa, 3)) then teto = 5; reg.casas += 1; if ef >= 3 then reg.destruidas += 1 end end -- ...uma casa bem feita prova o resto
            reg.arvores += faixa * 1.6 * rand()
            reg.postes += 0.15 * faixa * rand()
        elseif c == "p" or c == "m" then
            teto = 3
            reg.arvores += faixa * 4 * rand()
        end
        if teto >= 0 then
            local n = min(ef, teto)
            if n > reg.nota then
                reg.nota = n
                reg.kmh = if n == ef then kmh else FAIXA[n][2] - rand(1, 9)
            end
        end
    end

    local function texto_f(n: number): string return string.format("F%d (EF%d)", n, n) end
    local ADJ = { [0] = T("fraco", "weak"), T("moderado", "moderate"), T("forte", "strong"), T("severo", "severe"), T("devastador", "devastating"), T("incrível", "incredible") }
    local ADJ_F = { [0] = T("fraca", "weak"), T("moderada", "moderate"), T("forte", "strong"), T("severa", "severe"), T("devastadora", "devastating"), T("incrível", "incredible") }
    local function fechar_registro()
        if reg == nil then return end
        reg.x1, reg.y1 = tor.x, tor.y
        reg.de, reg.ate = nome_lugar(reg.x0, reg.y0), nome_lugar(tor.x, tor.y)
        reg.quando = agora() + (if reg.teste then 9 else 70)
        table.insert(vistorias, reg)
        -- quem limpa precisa saber onde
        local sobras = {}
        for _, s in ipairs(V.soltos) do table.insert(sobras, { id = s.id, x = s.x, y = s.y, z = s.z }) end
        pcall(vise.events.emit, "leonida:estrago", { tipo = "tornado", x = reg.perto_x or tor.x, y = reg.perto_y or tor.y, z = pos.z, sobras = #sobras, ef = tor.ef })
        reg = nil
    end
    -- a equipe foi a campo: da a nota pelos estragos
    local function dar_nota(r: any)
        local km, minutos = r.km / 1000, max(1, floor(r.dur / 60 + 0.5))
        local radar = nota_do_vento(r.vmax)
        local onde = if r.de == r.ate then r.de else r.de .. " \u{2192} " .. r.ate
        local f: any = { tipo = "tornado", nota = r.nota, vento = floor((r.kmh or r.vmax) + 0.5), radar = radar, km = floor(km * 10 + 0.5) / 10, larg = floor(r.larg / 10 + 0.5) * 10, min = minutos,
            onde = onde, dia = r.dia, mes = r.mes, ano = r.ano, h = r.h, mi = r.mi, casas = floor(r.casas + r.predios + 0.5), destruidas = floor(r.destruidas + 0.5),
            arvores = floor(r.arvores + 0.5), carros = r.carros, voados = r.voados, pessoas = r.pessoas, origem = r.origem }
        if r.nota < 0 then
            -- so passou por agua: nao ha estrago para medir
            f.tipo, f.nota = "tromba", max(radar, 0)
            avisar(string.format(T("VISTORIA: tromba-d'água %s. Vento estimado de %d km/h, durou %d min perto de %s. Não atingiu a terra.",
                "SURVEY: waterspout, %s. Estimated wind %d km/h, lasted %d min near %s. It did not reach land."), texto_f(f.nota), f.vento, minutos, r.de), 0.7, 0.9, 1, 16)
        else
            local estragos = {}
            local function item(n: number, um: string, varios: string, m: number, m_um: string, m_varios: string)
                if n <= 0 then return end
                table.insert(estragos, n .. " " .. (if n == 1 then um else varios) .. (if m > 0 then " (" .. m .. " " .. (if m == 1 then m_um else m_varios) .. ")" else ""))
            end
            item(f.casas, T("construção atingida", "building hit"), T("construções atingidas", "buildings hit"), f.destruidas, T("destruída", "destroyed"), T("destruídas", "destroyed"))
            item(f.arvores, T("árvore", "tree"), T("árvores", "trees"), 0, "", "")
            item(f.carros, T("carro", "car"), T("carros", "cars"), f.voados, T("arremessado", "thrown"), T("arremessados", "thrown"))
            avisar(string.format(T("VISTORIA DO TORNADO: %s, %s. Ventos de %d km/h, %s km de percurso, %d m de largura, %d min. %s. Estragos: %s.",
                "TORNADO SURVEY: %s, %s. Winds of %d km/h, %s km path, %d m wide, %d min. %s. Damage: %s."), texto_f(r.nota), ADJ[r.nota], f.vento, dec(km), f.larg, minutos, onde,
                if #estragos > 0 then table.concat(estragos, ", ") else T("só galhos e poeira", "only branches and dust")), 1, 0.85, 0.45, 22)
            if radar > r.nota then
                M.recado = { em = agora() + 23, txt = string.format(T("O radar mediu vento de F%d, mas a nota segue os estragos: havia pouca coisa no caminho.",
                    "Radar measured F%d winds, but the rating follows the damage: there was little in its path."), radar) }
            end
        end
        guardar_fenomeno(f)
        log(string.format("nota do tornado: F%d pelos estragos, F%d pelo radar | %.0f km/h, %.1f km, %.0f m, %d min | %s | casas %d destruidas %d arvores %d carros %d voaram %d pessoas %d",
            f.nota, radar, f.vento, km, f.larg, minutos, onde, f.casas, f.destruidas, f.arvores, f.carros, f.voados, f.pessoas))
    end

    -- ------------------------------------------------------------------ furacao: nota final (categoria 1 a 5)
    -- escala Saffir-Simpson do Centro Nacional de Furacoes: vento sustentado maximo, em km/h
    local CAT = { { 119, 153 }, { 154, 177 }, { 178, 208 }, { 209, 251 }, { 252, 300 } }
    local OLHO = { { 989, 980 }, { 979, 965 }, { 964, 945 }, { 944, 920 }, { 919, 898 } } -- pressao no olho, hPa (tabela classica da Saffir-Simpson)
    local MARE = { { 0.9, 1.3 }, { 1.2, 1.9 }, { 1.6, 2.6 }, { 2.2, 3.8 }, { 3.0, 5.2 } } -- maré de tempestade no sudeste da Florida, m (o fundo cai depressa; o recorde e o do Andrew, 5,2)
    local ESTRAGO = {
        T("telhas soltas, galhos quebrados, falta de luz por alguns dias", "loose shingles, broken branches, a few days without power"),
        T("telhados arrancados, árvores no chão, luz cortada por dias ou semanas", "roofs torn, trees down, power out for days to weeks"),
        T("casas bem danificadas, ruas bloqueadas, sem luz nem água por semanas", "major home damage, blocked roads, no power or water for weeks"),
        T("telhados e paredes perdidos, postes no chão, área inabitável por semanas", "roofs and walls lost, poles down, area uninhabitable for weeks"),
        T("casas destruídas, bairros isolados, área inabitável por meses", "homes destroyed, neighborhoods cut off, uninhabitable for months"),
    }
    -- pagina "Tempestades" do app Tempo: ingredientes de agora e as ultimas notas
    function M.para_app(): any
        local tipo = if sc.ativa and sc.origem ~= nil and sc.origem ~= "teste" then sc.origem else gatilho()
        if tipo == nil and pode_tromba(pos.x, pos.y) then tipo = "tromba" end
        local itens, faltam = M.receita(tipo)
        local l = {}
        for i, r in ipairs(itens) do l[i] = { r.nome, (string.gsub(r.valor, "\u{00B2}", "2")), r.ok } end
        if tipo then
            l[#l][2] = ({ frente = T("frente fria", "cold front"), severo = T("calor da tarde", "afternoon heat"), brisa = T("brisas do mar", "sea breezes"),
                furacao = T("faixa do furacão", "hurricane band"), tromba = T("água quente", "warm water") } :: any)[tipo] or l[#l][2]
        end
        local fim = if tor.ativo and tor.descida > 0.5 then (if sc.origem == "tromba" then T("Tromba-d'água na água agora", "Waterspout on the water now") else T("Tornado no chão agora: abrigue-se", "Tornado on the ground: take cover"))
            elseif faltam == 0 then (if tipo == "tromba" then T("Tudo pronto: pode formar tromba-d'água", "All set: a waterspout may form") else T("Tudo pronto: tornado possível", "All set: tornado possible"))
            elseif faltam == 1 then T("Falta 1 ingrediente", "1 ingredient missing")
            else string.format(T("Faltam %d ingredientes", "%d ingredients missing"), faltam)
        local lista = {}
        for i = 1, min(#fenomenos, 4) do
            local f = fenomenos[i]
            local data = if T("p", "e") == "e" then string.format("%d/%d", f.mes or 1, f.dia or 1) else string.format("%02d/%02d", f.dia or 1, f.mes or 1)
            local hora = string.format("%dh", f.h or 0)
            local ok, linha = pcall(function()
                if f.tipo == "furacao" then
                    return { "C" .. f.nota, "c" .. f.nota, T("Furacão", "Hurricane") .. (if f.nome then " " .. f.nome else "") .. string.format(T(", categoria %d", ", category %d"), f.nota),
                        string.format(T("%s  %d km/h  %d hPa", "%s  %d km/h  %d hPa"), data, f.vento, f.pressao),
                        string.format(T("Maré de %s m, chuva de %d mm", "Surge %s m, rain %d mm"), dec(f.mare), f.chuva) }
                end
                local agua = f.tipo == "tromba"
                local est = if agua then string.format(T("%d min na água", "%d min on water"), f.min or 1)
                    elseif (f.casas or 0) > 0 then string.format(if f.casas == 1 then T("%d construção", "%d building") else T("%d construções", "%d buildings"), f.casas)
                    else string.format(if f.arvores == 1 then T("%d árvore", "%d tree") else T("%d árvores", "%d trees"), f.arvores or 0)
                return { "F" .. f.nota, "f" .. f.nota, string.format("%s F%d, %s", if agua then T("Tromba-d'água", "Waterspout") else "Tornado", f.nota, (if agua then ADJ_F else ADJ)[f.nota] or ""),
                    string.format("%s %s  %d km/h  %s", data, hora, f.vento or 0, est), f.onde or "" }
            end)
            if ok then table.insert(lista, linha) end
        end
        return { itens = l, faltam = faltam, fim = fim, lista = lista }
    end

    local fur: any = nil
    function M.furacao_agora(): any return fur end
    local function nota_furacao(f: any)
        local cat = clamp(floor(f.cat + 0.5), 1, 5)
        local q = f.sorte
        local vento = if G.prev and G.prev.VMAX then floor(G.prev.VMAX[cat] * 3.6 + 0.5) else floor(lerp(CAT[cat][1], CAT[cat][2], 0.5) + 0.5) -- o mesmo dos alertas
        local mare = lerp(MARE[cat][1], MARE[cat][2], q)
        local olho = floor(lerp(OLHO[cat][1], OLHO[cat][2], q) + 0.5) -- a do olho; o que se mediu onde o jogador estava pode ser bem mais fraco
        guardar_fenomeno({ tipo = "furacao", nota = cat, vento = vento, pressao = olho, mare = floor(mare * 10 + 0.5) / 10, chuva = floor(f.chuva + 0.5),
            aqui = floor(f.aqui + 0.5), horas = floor(f.horas + 0.5), dia = f.dia, mes = f.mes, ano = f.ano, h = f.h, mi = 0, onde = f.onde, nome = f.nome })
        M.recado = { em = agora() + 14, seg = 24, txt = string.format(T(
            "BALANÇO DO FURACÃO%s: categoria %d de 5%s. Ventos de %d km/h, %d hPa no olho, maré de tempestade de %s m. Onde você estava: rajadas de até %d km/h e %d mm de chuva. Estragos: %s.",
            "HURRICANE REPORT%s: category %d of 5%s. Winds of %d km/h, %d hPa in the eye, storm surge %s m. Where you were: gusts up to %d km/h and %d mm of rain. Damage: %s."),
            if f.nome then " " .. string.upper(f.nome) else "", cat, if cat >= 3 then T(" (furacão maior)", " (major hurricane)") else "", vento, olho, dec(mare), f.aqui, f.chuva, ESTRAGO[cat]) }
        log(string.format("nota do furacao: categoria %d | %d km/h | %d hPa no olho, %.0f aqui | mare %.1f m | %.0f mm | aqui %.0f km/h", cat, vento, olho, f.pmin, mare, f.chuva, f.aqui))
    end
    local function passo_furacao(dt: number)
        if furacao.ativo then
            if fur == nil then
                local h = ctx.hora_minuto()
                fur = { cat = 0, pmin = 1015, chuva = 0, aqui = 0, horas = 0, sorte = rand(), dia = cal.dia, mes = cal.mes, ano = cal.ano, h = h, onde = "Leonida",
                    nome = if G.prev and G.prev.furacao then G.prev.furacao.nome else nil }
            end
            if furacao.fase == "landfall" then
                if not fur.terra then
                    fur.terra = true
                    fur.dia, fur.mes, fur.ano, fur.h = cal.dia, cal.mes, cal.ano, (ctx.hora_minuto())
                end
                fur.cat = max(fur.cat, furacao.categoria or 1)
            end
            fur.pmin = min(fur.pmin, met.pressao or 1015)
            fur.aqui = max(fur.aqui, (if G.prev then G.prev.vento else 0) * 3.6)
            local h = dt / (if G.prev and G.prev.seg_hora then G.prev.seg_hora() else 300) -- em horas do jogo
            fur.horas += h
            fur.chuva += ctx.nivel_chuva() * 45 * h -- a mesma conta da chuva do dia no app do tempo
        elseif fur ~= nil then
            fur.nome = fur.nome or (G.prev and G.prev.furacao and G.prev.furacao.nome)
            if fur.terra and fur.cat >= 1 then
                nota_furacao(fur)
                pcall(vise.events.emit, "leonida:estrago", { tipo = "furacao", x = pos.x, y = pos.y, z = pos.z, sobras = 0, ef = fur.cat })
            end
            fur = nil
        end
    end

    -- ------------------------------------------------------------------ o tornado desce
    local pocos: { number } = {}
    local prox_poco = 0.0
    local function iniciar_tornado()
        local ef = sc.ef
        local d = EF[ef]
        tor.ativo, tor.ef = true, ef
        tor.fase, tor.t = "funil", 0
        tor.dur = sc.dur_tor
        tor.descida, tor.destrocos, tor.corda, tor.k = 0, 0, 0, 0.5
        tor.toque_em = 0
        tor.largura = d.largura * (0.75 + rand() * 0.5)
        if sc.origem == "tromba" then tor.largura = 14 + rand() * 30 elseif sc.origem == "brisa" then tor.largura *= 0.7 end
        tor.forma = escolher_forma(ef, sc.origem)
        tor.multi = ef >= 3 and chance(0.35)
        -- parte deles vem escondida na chuva (quase sempre nos do furacao): os mais traicoeiros
        tor.envolto = not sc.teste and sc.origem ~= "tromba" and chance(if sc.origem == "furacao" then 0.7 elseif sc.granizo_cm >= 3 then 0.4 else 0.2)
        tor.fi = rand() * TAU
        M.desvio = 0
        sc.tornados += 1
        log(string.format("tornado F%d descendo (%s, %.0f m, dura %.0f s%s%s)", ef, tor.forma, tor.largura, tor.dur, if tor.envolto then ", na chuva" else "", if tor.multi then ", varios vortices" else ""))
    end
    function M.encerrar(quieto: boolean?)
        for _, w in ipairs(pocos) do ctx.apagar_poco(w) end
        table.clear(pocos)
        if not tor.ativo then return end
        tor.ativo, tor.fase, tor.corda, tor.destrocos = false, "", 0, 0
        if reg and not quieto then
            fechar_registro()
            avisar(if sc.origem == "tromba" then T("A tromba-d'água se desfez.", "The waterspout dissipated.")
                else T("O tornado se desfez em corda. A equipe de vistoria está a caminho.", "The tornado roped out. The survey team is on its way."), 0.6, 1, 0.6, 9)
        else
            reg = nil
        end
    end

    -- ------------------------------------------------------------------ vento do vortice num ponto
    -- devolve (x, y para onde empurra em m/s, forca total, 0..1 dentro do raio maximo)
    local function vento_em(x: number, y: number): (number, number, number, number)
        if not tor.ativo or tor.descida < 0.95 then return 0, 0, 0, 0 end
        local dx, dy = tor.x - x, tor.y - y
        local r = max(sqrt(dx * dx + dy * dy), 1)
        local R = max(tor.largura * 0.5 * (0.45 + 0.55 * tor.k), 9)
        if r > R * 9 + 300 then return 0, 0, 0, 0 end
        -- a escala ja conta o andar da tempestade: tira um pouco do giro para o total bater com a nota
        local cheio = EF[tor.ef].vento * tor.k * (if sc.origem == "tromba" then 0.85 else 1)
        local vm = max(cheio * 0.92 - 0.5 * sqrt(sc.vx * sc.vx + sc.vy * sc.vy), cheio * 0.6)
        -- o vento mais forte fica num anel dentro do funil; na borda ja caiu pela metade e fora dela despenca
        local Rc = R * 0.5
        local vt = if r < Rc then vm * r / Rc elseif r < R then vm * (Rc / r) ^ 0.75 else vm * 0.595 * (R / r) ^ 1.35
        local ux, uy = dx / r, dy / r                 -- para o centro (o ar entra)
        local gx, gy = uy, -ux                        -- anti-horario visto de cima
        -- longe do funil o ar ainda corre na direcao dele, sem perigo
        local entra = max(vt * 0.42, if r > R then (4 + 2.2 * tor.ef) * tor.k * (R / r) ^ 0.6 else 0)
        local wx = gx * vt + ux * entra
        local wy = gy * vt + uy * entra
        -- o lado direito soma o giro com o andar da tempestade
        local soma = clamp(1.5 - r / (R * 1.6), 0, 1) * 0.8
        wx += sc.vx * soma
        wy += sc.vy * soma
        return wx, wy, sqrt(wx * wx + wy * wy), clamp(1.6 - r / R, 0, 1)
    end
    M.vento_em = vento_em

    -- ------------------------------------------------------------------ carros, pessoas e coisas perto do funil
    local vistos: { [string]: any } = {}
    local queda = buffer.create(128)
    buffer.writeu32(queda, 0, 0x1D381118)
    local function derrubar(h: string, ms: number)
        buffer.writei32(queda, 4, ms)
        buffer.writei32(queda, 8, ms + 1500)
        nat("PED::_REQUEST_RAGDOLL_FOR_PED", "h,buf->b", h, queda)
    end
    local prox_carros, prox_gente, prox_entulho = 0.0, 0.0, 0.0
    -- onde procurar: no funil; se ele e largo, na parte da parede de vento mais perto de voce
    local function foco(): (number, number, number)
        local R = max(tor.largura * 0.5, 15)
        if R < 120 then return tor.x, tor.y, R * 2.2 + 25 end
        if tor.dist <= R then return pos.x, pos.y, 240 end
        return tor.x + (pos.x - tor.x) / tor.dist * R, tor.y + (pos.y - tor.y) / tor.dist * R, 240
    end
    -- O vento pode pegar centenas de metros e centenas de carros, e a lista do jogo so aguenta umas dezenas por vez
    -- (leonida_perto): cada vez olha um pedaco da area (um sim, um nao, o que fica perto de voce) e guarda quem achou.
    -- Devolve os da vez: { h, x, y, z }. Quem sumiu ou saiu da area deixa a lista.
    local Perto = require("leonida_perto")(nat)
    local PEDACO = 45
    local pegos: { any } = { { l = {}, tem = {}, vez = 0 }, { l = {}, tem = {}, vez = 0 } } -- pessoas, carros
    M.pegos = pegos
    local function esquecer_pegos() for _, g in ipairs(pegos) do table.clear(g.l); table.clear(g.tem) end end
    local function na_area(tipo: number, raio_max: number, quantos: number): { any }
        local g = pegos[tipo]
        local fx, fy, fr = foco()
        fr = min(fr, raio_max)
        g.vez += 1
        local x, y, r = fx, fy, min(fr, PEDACO)
        if fr > PEDACO then
            local d = sqrt((pos.x - fx) ^ 2 + (pos.y - fy) ^ 2)
            if g.vez % 2 == 0 and d < fr + PEDACO then
                local k = if d > fr then fr / d else 1
                x, y = fx + (pos.x - fx) * k, fy + (pos.y - fy) * k
            else
                local a, q = rand() * TAU, (fr - PEDACO * 0.5) * sqrt(rand())
                x, y = fx + cos(a) * q, fy + sin(a) * q
            end
        end
        for _, h in ipairs((Perto.listar(tipo, x, y, V.zc or pos.z, r, 20))) do
            if not g.tem[h] and #g.l < 90 then g.tem[h] = true; table.insert(g.l, h) end
        end
        local da_vez = {}
        for _ = 1, min(#g.l, quantos) do
            local h = table.remove(g.l, 1) :: string
            local ok, hx, hy, hz = false, nil, 0, 0
            if V.existe(h) then ok, hx, hy, hz = nat("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true) end
            if ok and type(hx) == "number" and (hx - fx) ^ 2 + (hy - fy) ^ 2 < (fr * 1.2 + 25) ^ 2 then
                table.insert(g.l, h)
                table.insert(da_vez, { h, hx, hy, hz })
            else g.tem[h] = nil end
        end
        return da_vez
    end
    local function estragar_carros(jog, meu, dt: number)
        if agora() < prox_carros then return end
        prox_carros = agora() + 0.15
        for _, c in ipairs(na_area(2, 240, 14)) do
            local h, x, y, z = c[1], c[2], c[3], c[4]
            if h ~= meu then
                local okm, missao = nat("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h)
                if not (okm and missao == true) then
                    local wx, wy, v = vento_em(x, y)
                    local e = vistos[h]
                    if e == nil then
                        e = { v = 0 }
                        vistos[h] = e
                    end
                    if v > 26 and not e.alarme then
                        e.alarme = true
                        if chance(0.4) then nat("VEHICLE::START_VEHICLE_ALARM", "h->", h) end
                    end
                    if v > 36 then -- F1: carro anda sozinho e sai da pista
                        if not e.pego then
                            e.pego = true
                            if reg then reg.carros += 1 end
                        end
                        local cx, cy, cz = vetor_vel(h)
                        local a = clamp((v - 36) / 45, 0, 1)
                        -- altura que o vento sustenta um carro: F2 tira do chao e rola, F3 joga, F4 arremessa, F5 voa longe
                        local teto = if v < 50 then 0 elseif v < 61 then lerp(0.6, 3, (v - 50) / 11) elseif v < 74 then lerp(3, 14, (v - 61) / 13)
                            elseif v < 90 then lerp(14, 38, (v - 74) / 16) else lerp(38, 85, clamp((v - 90) / 12, 0, 1))
                        local alt = z - (V.zc or z)
                        local sobe = if teto <= 0 then 0 elseif alt < teto then 3 + 11 * clamp((v - 50) / 42, 0, 1) else -3
                        local q = 0.22 + 0.4 * a
                        por_vel(h, lerp(cx, wx * (0.25 + 0.45 * a), q), lerp(cy, wy * (0.25 + 0.45 * a), q), if sobe ~= 0 then lerp(cz, sobe, q) else cz)
                        if sobe > 0 then
                            nat("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", h, normal() * 1.6 * a, normal() * 1.6 * a, normal() * 2 * a)
                            if not e.voou then
                                e.voou = true
                                if reg then reg.voados += 1 end
                            end
                        end
                        if (e.vidros or 0) < 4 and chance(0.25) then
                            e.vidros = (e.vidros or 0) + 1
                            nat("VEHICLE::SMASH_VEHICLE_WINDOW", "h,i32->", h, rand(0, 7))
                        end
                        por_lataria(h, max(lataria(h) - (2 + 14 * a), 30))
                    end
                end
            end
        end
    end
    local function derrubar_gente(jog, dt: number)
        if agora() < prox_gente then return end
        prox_gente = agora() + 0.35
        for _, c in ipairs(na_area(1, 180, 10)) do
            local h, x, y = c[1], c[2], c[3]
            if h ~= jog then
                local okm, missao = nat("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h)
                local okv, no_carro = nat("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false)
                if not (okm and missao == true) and okv and no_carro == false then -- sem resposta = longe demais ou no volante: deixa quieto
                    local wx, wy, v = vento_em(x, y)
                    if v > 33 then
                        if not vistos[h] then
                            vistos[h] = { gente = true }
                            if reg then reg.pessoas += 1 end
                        end
                        derrubar(h, 2500)
                        local a = clamp((v - 33) / 45, 0, 1)
                        local cx, cy, cz = vetor_vel(h)
                        por_vel(h, lerp(cx, wx * 0.5, 0.35), lerp(cy, wy * 0.5, 0.35), if v > 55 then lerp(cz, 4 + 8 * a, 0.4) else cz)
                    end
                end
            end
        end
    end
    local MONTES = { "prefab_am_rubbish_rubblepile_01", "prefab_am_rubbish_rubblepile_03", "prefab_am_rubbish_rubblepile_04", "prefab_am_bricks_rubble_riiue",
        "prefab_am_bricks_rubble_rjgse", "prop_am_rub_constructionpile_01b", "prop_am_roof_tiles_01a", "prop_am_plywood_01a", "prop_am_drywall_sheet_01a", "prop_am_wood_plank_01b" }
    local GALHOS = { "vfx_broken_branch_01", "vfx_broken_branch_02", "prop_am_palm_frond_01a", "prop_am_log_01a", "vfx_broken_banana_leaf_01" }
    local function deixar_entulho()
        if agora() < prox_entulho or tor.ef < 1 then return end
        prox_entulho = agora() + (2.6 - 0.3 * tor.ef)
        local R = max(tor.largura * 0.5, 15)
        local fx, fy, fr = foco()
        local a, d = rand() * TAU, min(fr, 150) * sqrt(rand())
        local x, y = fx + cos(a) * d, fy + sin(a) * d
        if (x - pos.x) ^ 2 + (y - pos.y) ^ 2 > 400 ^ 2 or (x - tor.x) ^ 2 + (y - tor.y) ^ 2 > (R * 1.1) ^ 2 then return end
        local c = chao.em(x, y)
        if c == "~" or c == "b" then return end
        local l = if (c == "u" or c == "c") and tor.ef >= 2 and chance(0.6) then MONTES else GALHOS
        V.espalhar(l, x, y, V.zc or pos.z)
    end

    -- a nuvem da tempestade esta entre este lugar e o sol? 0 = ceu livre, 1 = tapado. ex, ny, alto = de onde vem o sol (P.sol_dir). Com o sol
    -- baixo a luz passa por baixo da nuvem, como no fim da tarde
    function M.tapa_sol(x: number, y: number, ex: number, ny: number, alto: number): number
        local nv = V.nv
        if nv.m == nil or nv.dens < 0.05 or alto < 0.03 then return 0 end
        local tapa = 0
        for _, h in ipairs({ nv.base, (nv.base + nv.topo) / 2, nv.topo }) do
            local dx, dy = x + ex * h / alto - nv.x, y + ny * h / alto - nv.y
            tapa = max(tapa, clamp((nv.m.r - sqrt(dx * dx + dy * dy)) / 600 + 0.5, 0, 1))
        end
        return tapa * nv.dens
    end

    -- ------------------------------------------------------------------ luz caiu
    local luz: any = nil
    function M.sem_luz(x: number, y: number, seg: number)
        if luz == nil then log("a luz caiu na regiao") end
        luz = { x = x, y = y, ate = agora() + seg }
    end
    function M.escuro(): boolean -- voce esta na regiao sem luz?
        return luz ~= nil and (luz.x - pos.x) ^ 2 + (luz.y - pos.y) ^ 2 < 1500 ^ 2
    end
    vise.events.on("leonida:luz_voltou", function(m) -- a companhia de luz terminou o conserto
        if luz then luz = nil; log("a luz voltou na regiao") end
        if type(m) == "table" and m.geral == true and G.prev and G.prev.religar then G.prev.religar() end
        avisar(T("A luz voltou! A companhia terminou o conserto.", "The power is back! The crew finished the repairs."), 0.6, 1, 0.6, 7)
    end)
    local prox_luz = 0.0
    local LUZ_DO_MAPA = { "light_override_mapdata_color_mult_r", "light_override_mapdata_color_mult_g", "light_override_mapdata_color_mult_b" }
    local function passo_luz(jog)
        if agora() < prox_luz then return end
        prox_luz = agora() + 1
        local dias_sem = G.prev ~= nil and G.prev.sem_luz == true
        local apagar = dias_sem
        if luz then
            if agora() > luz.ate then
                luz = nil
                log("a luz voltou")
            elseif (luz.x - pos.x) ^ 2 + (luz.y - pos.y) ^ 2 < 1500 ^ 2 then
                apagar = true
            end
        end
        if apagar and not G.missao then
            V.por("window_emissive_intensity_multiplier", 0.04)
            local k = if ctx.dentro_de_casa(jog) then 0.3 else 0 -- postes, fachadas e letreiros apagam; o farol dos carros nao. Dentro sobra um pouco: lanterna e luz de emergencia
            for _, c in ipairs(LUZ_DO_MAPA) do V.por(c, k) end
        else
            V.soltar("window_emissive_intensity_multiplier")
            for _, c in ipairs(LUZ_DO_MAPA) do V.soltar(c) end
        end
    end

    -- ------------------------------------------------------------------ um passo do tornado
    local clarao_ate = 0.0
    local function passo_tornado(dt: number, jog, px: number, py: number, pz: number)
        local d = EF[tor.ef]
        tor.t += dt
        -- o pe do funil serpenteia; no fim fica para tras, preso no chao
        local serp = 30 * sin(tor.t * 0.05 + tor.fi) + 14 * sin(tor.t * 0.13 + tor.fi * 2)
        local vel = max(sqrt(sc.vx * sc.vx + sc.vy * sc.vy), 0.1)
        local ux, uy = sc.vx / vel, sc.vy / vel
        M.desvio = lerp(0, 260, tor.corda)
        local nx, ny = sc.x + tor.ox - uy * serp - ux * M.desvio, sc.y + tor.oy + ux * serp - uy * M.desvio
        local andou = sqrt((nx - tor.x) ^ 2 + (ny - tor.y) ^ 2)
        tor.x, tor.y = nx, ny
        local dx, dy = tor.x - px, tor.y - py
        tor.dist = sqrt(dx * dx + dy * dy)
        local c = chao.em(tor.x, tor.y)
        local agua = c == "~" or c == "b"

        if tor.fase == "funil" then
            -- desce devagar no comeco, acelera e freia perto do chao; a poeira gira antes do funil chegar
            local q = clamp(tor.t / sc.dur_desce, 0, 1)
            tor.descida = q * q * (3 - 2 * q)
            tor.destrocos = max(tor.destrocos, 0.45 * clamp((tor.descida - 0.45) / 0.55, 0, 1))
            if tor.descida >= 1 then
                tor.toque_em, tor.fase, tor.t = agora(), "maduro", 0
                abrir_registro()
                M.sirene_ate = max(M.sirene_ate or 0, agora() + 95)
                if sc.origem == "tromba" then
                    avisar(string.format(T("AVISO MARÍTIMO: tromba-d'água a %s km ao %s. Barcos devem voltar para a costa.", "MARINE WARNING: waterspout %s km to the %s. Boats should return to shore."),
                        dec(tor.dist / 1000), direcao_cardinal(dx, dy)), 0.6, 0.85, 1, 15)
                else
                    avisar(string.format(T("TORNADO NO CHÃO: a %s km ao %s, %sindo para %s a %d km/h. Radar estima ventos de %s km/h. ABRIGUE-SE!",
                        "TORNADO ON THE GROUND: %s km to the %s, %smoving %s at %d km/h. Radar estimates winds of %s km/h. TAKE COVER!"),
                        dec(tor.dist / 1000), direcao_cardinal(dx, dy), if tor.envolto then T("escondido na chuva, ", "rain-wrapped, ") else "",
                        direcao_cardinal(sc.vx, sc.vy), floor(vel * 3.6 + 0.5), d.kmh), 1, 0.2, 0.2, 22)
                    if tor.ef >= 4 then
                        avisar(T("EMERGÊNCIA DE TORNADO: risco de vida imediato. Vá para um cômodo interno, sem janelas, no andar mais baixo.",
                            "TORNADO EMERGENCY: immediate danger to life. Go to an interior room, no windows, lowest floor."), 1, 0.1, 0.1, 22)
                    end
                end
            end
            return
        end

        local frac = tor.t / tor.dur
        -- forca ao longo da vida: ganha, segura no maximo, perde
        local k = if frac < 0.25 then lerp(0.60, 1, frac / 0.25) elseif frac < 0.75 then 1 else lerp(1, 0.5, clamp((frac - 0.75) / 0.25, 0, 1))
        if c == "m" then k *= 0.85 end
        tor.k = clamp(k * (1 + 0.04 * sin(tor.t * 0.31 + tor.fi)), 0.3, 1.05)
        if sc.origem == "tromba" and not agua then tor.t += dt * 3 end -- em terra a tromba-d'agua morre logo
        if tor.fase == "maduro" then
            tor.destrocos = clamp(tor.destrocos + dt / 8, 0, 1)
            if frac > 0.78 then tor.fase = "corda" end
        elseif tor.fase == "corda" then
            tor.corda = clamp((frac - 0.78) / 0.22, 0, 1)
            tor.destrocos = 1 - 0.85 * tor.corda
            if frac >= 1 then
                tor.descida = clamp(tor.descida - dt / 7, 0, 1) -- o pe solta do chao e a corda sobe
                if tor.descida < 0.9 and reg then
                    reg.fim = true
                end
                if tor.descida <= 0 then
                    M.encerrar()
                    -- tempestade ciclica: o giro se refaz mais a frente e pode descer outro
                    if sc.stp > 2 and sc.tornados < 3 and not sc.teste and (sc.origem == "frente" or sc.origem == "severo") and chance(0.35) then
                        sc.tornado_em = sc.t + 60 + rand() * 120
                        sc.ef = sortear_ef(sc.stp, sc.origem)
                        sc.dur_tor = EF[sc.ef].dur[1] + rand() * (EF[sc.ef].dur[2] - EF[sc.ef].dur[1])
                        sc.aviso_rotacao = false
                        log("a tempestade esta se refazendo: pode vir outro tornado")
                    else
                        sc.tornadica = false
                    end
                    return
                end
            end
        end
        if tor.descida < 0.95 then return end

        -- registro para a vistoria
        local kmh = d.vento * 3.6 * min(tor.k, 1)
        if reg then
            reg.dur += dt
            reg.km += andou
            reg.passo += andou
            reg.larg = max(reg.larg, tor.largura * (0.45 + 0.55 * tor.k))
            reg.vmax = max(reg.vmax, kmh)
            if tor.dist < (reg.perto or 1e9) and not agua then reg.perto, reg.perto_x, reg.perto_y = tor.dist, tor.x, tor.y end
            if reg.passo >= 100 then
                reg.passo -= 100
                anotar_trecho(c, kmh, tor.largura * (0.45 + 0.55 * tor.k))
            end
        end

        -- transformadores e fios explodindo: clarao azul-verde no pe do funil
        if agora() > clarao_ate and (c == "u" or c == "c" or c == "r") and chance(dt * 0.08 * (tor.ef + 1) * (if c == "r" then 0.3 else 1)) then
            clarao_ate = agora() + 0.5
            local a = rand() * TAU
            V.transformador(tor.x + cos(a) * tor.largura * 0.5, tor.y + sin(a) * tor.largura * 0.5, V.zc or pz, tor.dist)
            if tor.ef >= 1 and (c == "u" or c == "c") then M.sem_luz(tor.x, tor.y, 700 + 250 * tor.ef) end
        end
        if CFG.npcs_reagem_ao_clima and tor.dist < 1500 then ctx.todos_fogem(jog) end
        if tor.dist < tor.largura * 0.5 + 500 then
            local meu = veiculo_do(jog)
            if seguro.pode("carros") then estragar_carros(jog, meu, dt) end
            if seguro.pode("gente") then derrubar_gente(jog, dt) end
            deixar_entulho()
        end

        -- succao das coisas soltas perto do vortice (latas, placas, cadeiras)
        if tor.dist < tor.largura * 0.5 + 210 and agora() >= prox_poco then
            prox_poco = agora() + 0.8
            local w = ctx.poco_gravidade(jog, tor.x, tor.y, (V.zc or pz) + 3, d.raio, d.forca * tor.k, 1.6)
            if w then
                table.insert(pocos, w)
                if #pocos > 4 then ctx.apagar_poco(table.remove(pocos, 1) :: number) end
            end
        end

        -- voce (ou o seu carro) no vento
        local wx, wy, v, dentro = vento_em(px, py)
        V.vento_perto(v, if v > 1 then wx / v else 0, if v > 1 then wy / v else 0, dentro)
        if v > 14 then
            local dentro_de_algo = abrigado(jog)
            local carro = veiculo_do(jog)
            local alvo = carro or jog
            local limiar = if carro then 34 else 24
            if v > limiar and not dentro_de_algo then
                local cx, cy, cz = vetor_vel(alvo)
                local a = clamp((v - limiar) / 40, 0, 1)
                local q = clamp(dt * (if carro then 0.55 else 1.1) * (0.35 + a), 0, 1)
                local sobe = if dentro > 0.05 and v > 50 then v * (0.12 + 0.22 * a) else cz
                por_vel(alvo, lerp(cx, wx, q), lerp(cy, wy, q), lerp(cz, sobe, q))
                if not carro and v > 33 and agora() >= (M.prox_queda or 0) then
                    M.prox_queda = agora() + 2
                    derrubar(jog, 1800)
                end
            end
            -- machuca: destroco voando; casa protege muito ate F3, pouco em F4 e F5
            local risco = clamp((v - 32) / (d.vento * 0.65), 0, 1)
            local abrigo = if dentro_de_algo then (if tor.ef >= 4 then 0.45 elseif tor.ef == 3 then 0.22 else 0.06) elseif carro then 0.7 else 1.0
            ferir(jog, d.dano * dt * abrigo * risco * tor.k, CFG.desastres_podem_matar)
            if carro then por_lataria(carro, lataria(carro) - 900 * d.dano * dt * risco) end
            local forca = clamp((v - 14) / 55, 0, 1) * (if dentro_de_algo then 0.5 else 1)
            tremer("HAND_SHAKE", 0.25 + 2.2 * forca, true)
            if CFG.vibrar_controle and G.vibrar and agora() >= (M.prox_vibra or 0) then
                M.prox_vibra = agora() + 0.35
                G.vibrar(330, 40 + 200 * forca)
            end
        elseif tor.dist < 1400 + tor.largura and G.vibrar and CFG.vibrar_controle and agora() >= (M.prox_vibra or 0) then
            -- o chao treme antes do vento chegar
            M.prox_vibra = agora() + 1.1
            G.vibrar(420, 18 + 40 * (1 - tor.dist / (1400 + tor.largura)))
        end
        if v <= 14 and tor.ef >= 2 and tor.dist < 700 + tor.largura then
            tremer("HAND_SHAKE", 0.08 + 0.05 * tor.ef * (1 - tor.dist / (700 + tor.largura)), true)
        end
    end

    -- ------------------------------------------------------------------ um passo da tempestade
    local function passo_tempestade(dt: number, jog, px: number, py: number, pz: number)
        local tromba = sc.origem == "tromba"
        -- a tempestade que nasceu numa faixa do furacao continua sendo dele quando ele comeca a ir embora (o ceu abria de repente as 16h)
        local no_furacao = furacao.ativo and (furacao.fase == "landfall" or sc.origem == "furacao")
        -- dentro do furacao o ceu ja e o dele; a tromba-d'agua aparece com sol entre nuvens
        local function ceu(t: string, s: number) if not no_furacao and not tromba then aplicar_no_ceu(t, s) end end
        local degrau = if sc.teste then 12 else 25
        sc.t += dt
        sc.x += sc.vx * dt
        sc.y += sc.vy * dt
        local dx, dy = sc.x - px, sc.y - py
        sc.dist = sqrt(dx * dx + dy * dy)
        local mx, my = sc.x + tor.ox, sc.y + tor.oy -- mesociclone: de onde o funil desce
        local dm = sqrt((mx - px) ^ 2 + (my - py) ^ 2)

        -- a cumulonimbo do proprio jogo em cima da tempestade: cresce, a base fica na altura que o ar umido manda (LCL) e
        -- a cortina de chuva cai de um lado dela. Dentro do furacao o ceu inteiro ja e dele.
        local madura = sc.fase ~= "crescendo"
        local dn = sqrt((sc.x + sc.nx - px) ^ 2 + (sc.y + sc.ny - py) ^ 2) -- ate o miolo da chuva
        if not tromba then sc.na_chuva = madura and dn < sc.nr + (if sc.na_chuva then 500 else 0) end
        -- quanto chove (medido no jogo: com o ceu de nuvens soltas, 0,1 ja desce feixes de chuva da nuvem e 0,3 apaga o horizonte)
        -- envolto na chuva: a cortina engrossa e afina, e o funil aparece e some atras dela (com 0,28 fixo ele sumia de vez, visto em 26/12/2026)
        local chuva = if tromba then 0.01 elseif sc.na_chuva then 0.8 elseif tor.ativo and tor.envolto then 0.17 + 0.09 * sin(sc.t * 0.13 + tor.fi)
            elseif sc.origem == "brisa" then 0.06 else 0.09
        if not madura then chuva *= clamp(sc.t / sc.dur_crescer * 2 - 1, 0, 1) end
        -- no furacao: base a 430 m (a do jogo, a 200 m, deixava o funil curto demais; nas faixas de chuva de verdade ela fica entre 300 e 600 m)
        V.nuvem(dt, sc.x, sc.y, if no_furacao then 0 elseif madura or sc.teste then 1 else clamp(sc.t / sc.dur_crescer, 0, 1), if no_furacao then { so_base = true, base = 430, ja = sc.teste } else {
            base = clamp(met.lcl, if tromba then 480 else 540, if tromba then 640 elseif sc.teste then 700 else 900),
            topo = if tromba then 1700 elseif sc.origem == "brisa" then 2500 else 3000 + 250 * min(sc.stp, 4), chuva = chuva, ja = sc.teste })
        -- fora da chuva o ceu fica aberto em volta da nuvem, e da para ver ela inteira; a tempestade cinza e so la dentro
        if sc.na_chuva then ceu(if sc.tipo == "granizo" and dn < sc.nr * 0.65 then "hail" else "thunder", degrau)
        elseif sc.dist < 16000 then ceu("clouds", degrau) end

        if not madura then
            if tromba and (met.tempo == "clear" or met.tempo == "extrasunny") then aplicar_no_ceu("clouds", 60) end
            if sc.t >= sc.dur_crescer then
                sc.fase, sc.t = "madura", 0
                if not tromba then
                    local extra = if sc.tipo == "granizo" then string.format(T("granizo de %s", "%s-size hail"), ctx.nome_granizo(sc.granizo_cm)) else T("ventos fortes e raios", "damaging winds and lightning")
                    avisar(string.format(T("AVISO DE TEMPESTADE SEVERA: supercélula a %.0f km ao %s, %s.", "SEVERE THUNDERSTORM WARNING: supercell %.0f km to the %s, %s."),
                        sc.dist / 1000, direcao_cardinal(dx, dy), extra), 1, 0.6, 0.25, 14)
                end
            end
        elseif not tromba then
            V.raios(clamp(1.15 - sc.dist / 14000, 0.15, 0.9))
            if sc.dist < 14000 and chance(dt / (if sc.dist < 6000 then 9 else 16)) then
                -- raio dentro da nuvem (so o clarao) ou descendo ate o chao no miolo da chuva
                local a, q = rand() * TAU, sc.nr * sqrt(rand())
                local rx, ry = sc.x + sc.nx + cos(a) * q, sc.y + sc.ny + sin(a) * q
                if chance(0.45) and (rx - px) ^ 2 + (ry - py) ^ 2 > 500 ^ 2 then nat("MISC::_FORCE_LIGHTNING_STRIKE_AT_COORDS", "v3->", rx, ry, pz) end
                relampago(rx, ry)
            end
        end

        -- vento: antes, o ar corre PARA a tempestade; depois que ela passa, sopra dela, mais frio
        if not tromba and sc.dist < 9000 then
            local passou = dx * sc.vx + dy * sc.vy > 0
            local alvo = if sc.fase == "crescendo" then 5 else clamp(12 - sc.dist / 1500, 6, 11)
            if tor.ativo and tor.descida >= 0.95 then
                local _, _, v = vento_em(px, py)
                alvo = max(alvo, min(v * 0.55, 29)) -- o vento do jogo; o resto da forca vai direto em voce e nos carros
            end
            definir_vento(alvo)
            if CFG.vento_com_direcao and agora() >= (M.prox_dir or 0) then
                M.prox_dir = agora() + 0.5
                local wx, wy = mx - px, my - py
                if passou and not tor.ativo then wx, wy = sc.vx, sc.vy end
                if tor.ativo then
                    local ax, ay, v = vento_em(px, py)
                    if v > 12 then wx, wy = ax, ay end
                end
                local alvo_g = math.deg(math.atan2(-wx, wy)) % 360
                M.dir = if M.dir then (M.dir + ((alvo_g - M.dir + 180) % 360 - 180) * 0.25) % 360 else alvo_g
                V.por("wind_override_prevailing_wind_angle", 1)
                V.por("wind_prevailing_wind_angle", M.dir, 0.5)
            end
        end

        -- a base baixa e comeca a girar: nuvem-parede; depois o funil
        local vai = sc.tornadica and sc.fase == "madura" and sc.t > sc.tornado_em - (if sc.teste then 12 else 75)
        M.parede = clamp((M.parede or 0) + (if tor.ativo or vai then dt / (if sc.teste then 9 else 40) else -dt / 45), 0, 1)
        if sc.fase == "madura" and sc.tornadica and not tor.ativo then
            if not tromba and sc.t > sc.tornado_em * 0.6 and not sc.aviso_rotacao then
                sc.aviso_rotacao = true
                M.sirene_ate = agora() + 95
                avisar(string.format(T("AVISO DE TORNADO: rotação forte no radar a %s km ao %s. Procure abrigo agora!", "TORNADO WARNING: strong radar rotation %s km to the %s. Take shelter now!"),
                    dec(dm / 1000), direcao_cardinal(mx - px, my - py)), 1, 0.3, 0.3, 18)
            end
            if sc.t >= sc.tornado_em then
                tor.x, tor.y = mx, my
                iniciar_tornado()
            end
        end
        if tor.ativo then passo_tornado(dt, jog, px, py, pz) else V.vento_perto(0, 0, 0, 0) end

        -- desenha no mundo
        if CFG.visual_tornado and (M.parede > 0.02 or tor.ativo) then
            local ex, ey = if tor.ativo then tor.x else mx, if tor.ativo then tor.y else my
            local H = V.base
            local l = max(sqrt(sc.vx * sc.vx + sc.vy * sc.vy), 0.1)
            local inclina = lerp(if tromba then 0.24 else 0.10, 0.80, tor.corda) * H -- a tromba-d'agua quase nunca e reta
            V.cena(dt, { x = ex, y = ey, topo_x = ex + sc.vx / l * inclina, topo_y = ey + sc.vy / l * inclina, dist = if tor.ativo then tor.dist else dm,
                parede = M.parede * (if tromba then 0.35 else 1), desce = if tor.ativo then tor.descida else 0, acabou = not tor.ativo,
                R = tor.largura * 0.5 * (0.45 + 0.55 * (tor.k or 1)), forma = tor.forma or "cone", corda = tor.corda, poeira = tor.destrocos,
                vento = EF[tor.ef].vento * (tor.k or 1), dir_x = sc.vx / l, dir_y = sc.vy / l, anda = l, envolto = tor.envolto, multi = tor.multi, fraco = tromba })
            if tor.ativo and seguro.pode("destrocos") then
                V.destrocos(dt, { x = tor.x, y = tor.y, dist = tor.dist, R = tor.largura * 0.5, poeira = tor.destrocos, corda = tor.corda, vento = EF[tor.ef].vento * tor.k }, tor.ef)
            end
        elseif V.montado() then
            V.desfazer()
        end

        -- foi embora
        local passou = dx * sc.vx + dy * sc.vy > 0 and sc.dist > 15000
        if tromba then passou = not sc.tornadica and M.parede <= 0.02 end
        if (passou or sc.t > 2600) and not tor.ativo then
            sc.ativa = false
            if not tromba and not no_furacao then aplicar_no_ceu(if sc.origem == "frente" then "rain" else "clouds", 90) end
            if not tromba then avisar(T("A supercélula se afastou. Fim dos avisos.", "The supercell has moved away. Warnings are over."), 0.6, 1, 0.6, 9) end
        end
    end

    -- ------------------------------------------------------------------ sons no lugar certo
    -- rugido (trem de carga), estrondo perto, nucleo, sirene da cidade mais proxima e granizo
    local vozes: { [string]: any } = {}
    local ARQ = {
        ronco = { "tornado_longe.wav", 16, 500, 8500 }, medio = { "tornado_medio.wav", 16, 250, 3600 }, perto = { "tornado_perto.wav", 16, 110, 1500 },
        nucleo = { "tornado_nucleo.wav", 16, 50, 420 }, sirene = { "sirene.wav", 30, 120, 2600 }, granizo = { "granizo.wav", 16, 60, 200 },
    }
    local ouvido = { x = 0.0, y = 0.0, z = 0.0 }
    local function voz(nome: string, ligado: boolean, x: number, y: number, z: number, vol: number, longe: number)
        local v = vozes[nome]
        if not ligado then
            if v then
                pcall(vise.audio.stop, v.id)
                vozes[nome] = nil
            end
            return
        end
        -- parede e carro abafam: o som "fica mais longe"
        local ex, ey = ouvido.x + (x - ouvido.x) * longe, ouvido.y + (y - ouvido.y) * longe
        if v and agora() < v.ate then
            pcall(vise.audio.move, v.id, ex, ey, z)
            return
        end
        local a = (ARQ :: any)[nome]
        local ok, id = pcall(vise.audio.play_at, "leonida_viva/sons/" .. a[1], ex, ey, z, { volume = vol, near = a[3], far = a[4] })
        if ok and type(id) == "number" then
            vozes[nome] = { id = id, ate = agora() + a[2] - 0.12 }
        else
            if not M.avisou_som then
                M.avisou_som = true
                log("som nao tocou: " .. a[1])
            end
            vozes[nome] = { id = -1, ate = agora() + 5 }
        end
    end
    local sirene: any = nil
    local function passo_som(jog)
        local quer_sirene = CFG.sons and agora() < (M.sirene_ate or 0)
        local toca = CFG.sons and tor.ativo and tor.descida >= 0.9
        local gelo = CFG.sons and met.tempo == "hail" and clima.t >= 0.6 and not ctx.dentro_de_casa(jog)
        if not (toca or quer_sirene or gelo) and next(vozes) == nil then return end
        local ok, x, y, z = nat("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
        local ok2, _, _, rz = nat("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
        if ok and type(x) == "number" then
            ouvido.x, ouvido.y, ouvido.z = x, y, z
            if ok2 and type(rz) == "number" then pcall(vise.audio.listener, x, y, z, if ctx.cam.graus then math.rad(rz) else rz) end
        else
            ouvido.x, ouvido.y, ouvido.z = pos.x, pos.y, pos.z
        end
        local abafa = if abrigado(jog) then 1.9 elseif veiculo_do(jog) then 1.35 else 1.0
        local forca = 0.55 + 0.11 * tor.ef
        local zt = (V.zc or pos.z) + 30
        local d = tor.dist
        if tor.fase == "corda" then forca *= 1 - 0.6 * tor.corda end
        voz("ronco", toca and d < 8000, tor.x, tor.y, zt, 1.0 * forca + 0.25, abafa)
        voz("medio", toca and d < 3500 and sc.origem ~= "tromba", tor.x, tor.y, zt, 1.2 * forca, abafa)
        voz("perto", toca and d < 1450, tor.x, tor.y, zt, 1.5 * forca, abafa)
        voz("nucleo", toca and d < 400 + tor.largura * 0.5, tor.x, tor.y, zt, 1.9 * forca, if abafa > 1.5 then 1.5 else 1)
        -- a sirene toca num bairro; no meio do mato nao se ouve
        if quer_sirene and sirene == nil then
            local melhor, dm = nil, 2400 ^ 2
            for a = -9, 9 do
                for b = -9, 9 do
                    local sx, sy = pos.x + a * 250, pos.y + b * 250
                    local c = chao.em(sx, sy)
                    if c == "u" or c == "c" then
                        local dd = (a * 250) ^ 2 + (b * 250) ^ 2
                        if dd > 350 ^ 2 and dd < dm then melhor, dm = { sx, sy }, dd end
                    end
                end
            end
            sirene = melhor or false
        elseif not quer_sirene then
            sirene = nil
        end
        if sirene then voz("sirene", quer_sirene, sirene[1], sirene[2], pos.z + 12, 1.0, abafa) else voz("sirene", false, 0, 0, 0, 0, 1) end
        voz("granizo", gelo, pos.x, pos.y, pos.z + 3, 1.0, 1)
    end

    -- ------------------------------------------------------------------ passo geral
    function M.passo(dt: number, jog, px: number, py: number, pz: number)
        seguro.passo()
        if G.missao and sc.ativa then
            log("missao comecou: a tempestade saiu do caminho")
            M.cancelar()
        end
        if G.missao then V.sem_nuvem() end -- a missao pode querer a nuvem dela
        if sc.ativa then
            V.ler_base(dt)
            passo_tempestade(dt, jog, px, py, pz)
        else
            M.parede = 0
            V.nuvem(dt, sc.x, sc.y, 0)
            if M.acesa then -- acabou de terminar: devolve o ceu, o vento e as nuvens ao jogo
                V.desfazer()
                V.raios(0)
                V.vento_perto(0, 0, 0, 0)
                V.soltar("wind_override_prevailing_wind_angle")
                V.soltar("wind_prevailing_wind_angle")
                M.dir = nil
                M.guardar_em = agora() + 12
                table.clear(vistos); esquecer_pegos()
            elseif M.guardar_em and agora() >= M.guardar_em then
                M.guardar_em = nil
                V.guardar()
            end
        end
        M.acesa = sc.ativa
        V.passo(dt)
        passo_som(jog)
        passo_furacao(dt)
        passo_luz(jog)
        if vistorias[1] and agora() >= vistorias[1].quando then dar_nota(table.remove(vistorias, 1)) end
        if M.recado and agora() >= M.recado.em then
            avisar(M.recado.txt, 1, 0.85, 0.45, M.recado.seg or 12)
            M.recado = nil
        end
        if sc.ativa and agora() >= (M.prox_log or 0) then
            M.prox_log = agora() + 20
            log(string.format("tempestade: %s, %s a %.1f km%s | %s", (NOME :: any)[sc.origem] or "?", sc.fase, sc.dist / 1000,
                if tor.ativo then string.format(" | tornado F%d %s %.0f%% a %.0f m, forca %.0f%%", tor.ef, tor.fase, tor.descida * 100, tor.dist, (tor.k or 0) * 100) else "", V.resumo()))
        end
    end
    -- some sem nota (missao, teste encerrado)
    function M.cancelar(com_nota: boolean?)
        if tor.ativo then M.encerrar(not com_nota) end
        sc.ativa, sc.tornadica = false, false
        M.sirene_ate = 0
    end
    -- quem limpa a rua pede para tirar cada peca
    pcall(vise.exports.provide, "leonida.destrocos", function()
        local l = {}
        for _, s in ipairs(V.soltos) do if not s.parar then table.insert(l, { id = s.id, x = s.x, y = s.y, z = s.z, nome = s.nome }) end end
        return l
    end)
    pcall(vise.exports.provide, "leonida.recolher", function(id) return V.recolher(tonumber(id) or -1) end)

    function M.limpar()
        for _, w in ipairs(pocos) do ctx.apagar_poco(w) end
        table.clear(pocos)
        for nome in pairs(table.clone(vozes)) do voz(nome, false, 0, 0, 0, 0, 1) end
        V.limpar()
        seguro.encerrar()
    end
    M.dar_nota, M.nota_furacao, M.nome_lugar, M.gatilho, M.pode_tromba = dar_nota, nota_furacao, nome_lugar, gatilho, pode_tromba
    return M
end
