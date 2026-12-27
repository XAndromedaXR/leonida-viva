-- Leonida Viva: sons do mundo (24/12/2026).
--  * Sino das igrejas: bate as horas das 8h as 21h, chama para a missa de domingo, toca na missa do galo e no Ano-Novo.
--  * Navios no porto: tres apitos longos na saida do cruzeiro, cargueiro de vez em quando e, com neblina, um toque longo a
--    cada dois minutos, como manda a regra do mar. Na virada do ano todos apitam juntos.
--  * Cigarras nas arvores nos meses quentes (calam com chuva, frio ou se voce chega perto) e sapos a noite, no brejo,
--    na beira dos canais e em todo lugar depois da chuva.
--  * Irrigador nos gramados cedo e no fim do dia, so nos dias de rega da Florida, com o jato de agua do proprio jogo.
--  * Cortador de grama ao longe nos bairros de casas; depois de furacao ou tornado, gerador nas casas sem luz e motosserra.
--  * Alarme de carro com trovao em cima, explosao ou tornado: o alarme do proprio jogo. Apito do salva-vidas na praia.
-- Os arquivos de som foram feitos por conta (ferramentas/gerar_sons_mundo.py). Dentro de casa e do carro tudo chega abafado.
local CFG = { ligados = true, volume = 1.0, sino = true, navio = true, bichos = true, jardins = true, tempestade = true, alarme = true, praia = true }

local B = require("leonida_base")("Sons")
local seguro = require("leonida_seguro")("sons", function() return B.agora end, B.log)
local nat, sim, dist, clamp, log, eu = B.nat, B.sim, B.dist, B.clamp, B.log, B.eu
local rand, floor, min, max, abs, sin, cos, exp, pi = math.random, math.floor, math.min, math.max, math.abs, math.sin, math.cos, math.exp, math.pi
local JO = vise.joaat
local Chao: any = nil
do
    local ok, c = pcall(require, "leonida_chao")
    if ok and type(c) == "table" then Chao = c end
end

-- ------------------------------------------------------------------ o mundo agora
local X: any = { h = 12, chuva = 0, vento = 0, temp = 25, mes = 6, letra = "u", festa = "", noite = false, molhada = 0, nasce = 6.7, poe = 19, tornado = 1e6, prox = 0.0 }
local function ver_mundo()
    local E = B.E
    X.h, X.chuva, X.vento, X.temp, X.mes = tonumber(E.hf) or 12, tonumber(E.chuva) or 0, tonumber(E.vento) or 0, tonumber(E.temp) or 25, clamp(floor(tonumber(E.mes) or 6), 1, 12)
    X.nasce, X.poe = tonumber(E.nasce) or 6.7, tonumber(E.poe) or 19
    X.noite = X.h < X.nasce - 0.4 or X.h > X.poe + 0.35
    X.molhada = clamp(tonumber(E.pista) or 0, 0, 1)
    X.tornado = tonumber(E.tornado) or 1e6
    X.pior = X.tornado < 4000 or (E.furacao or "") ~= "" or E.tempo == "hurricane" -- ninguem corta grama nem canta: so o vento
    if B.agora >= X.prox then
        X.prox = B.agora + 5
        X.letra = if Chao then Chao.em(eu.x, eu.y) else "u"
        local ok, f = pcall(vise.exports.call, "leonida.festas")
        X.festa = if ok and type(f) == "table" then f.chave or "" else ""
    end
end
local function hora(a: number, b: number): boolean return if a <= b then X.h >= a and X.h < b else X.h >= a or X.h < b end

-- ------------------------------------------------------------------ vozes: o que esta tocando
local ativos: { any } = {}
local espera: { any } = {} -- toques marcados para daqui a pouco
local function ouvido(): number -- parede e vidro abafam
    return CFG.volume * (if B.S.lugar == "fechado" then 0.35 elseif eu.carro then 0.6 else 1)
end
local function tocar(arq: string, seg: number, x: number, y: number, z: number, vol: number, perto: number, longe: number): any
    if dist(x, y, eu.x, eu.y) > longe then return nil end
    if #ativos >= 12 and arq == "sino" then -- nenhuma badalada se perde: a mais antiga ja quase sumiu e da o lugar para a nova
        for i, s in ipairs(ativos) do if s.arq == "sino" then pcall(vise.audio.stop, s.id); table.remove(ativos, i); break end end
    end
    if #ativos >= 12 then return nil end
    local id = B.tocar(arq, x, y, z, vol * ouvido(), perto, longe)
    if not id then return nil end
    local s = { id = id, arq = arq, ate = B.agora + seg, x = x, y = y, z = z }
    table.insert(ativos, s)
    return s
end
local function mover(s: any, x: number, y: number, z: number)
    s.x, s.y, s.z = x, y, z
    pcall(vise.audio.move, s.id, x, y, z)
end
local function calar(s: any) if s then pcall(vise.audio.stop, s.id); s.ate = 0 end end
local function marcar(em: number, arq: string, seg: number, x: number, y: number, z: number, vol: number, perto: number, longe: number)
    table.insert(espera, { em = B.agora + em, arq, seg, x, y, z, vol, perto, longe })
end
local function cuidar_vozes()
    for i = #ativos, 1, -1 do if B.agora >= ativos[i].ate then table.remove(ativos, i) end end
    for i = #espera, 1, -1 do
        local q = espera[i]
        if B.agora >= q.em then
            table.remove(espera, i)
            if B.agora - q.em < 2 then tocar(q[1], q[2], q[3], q[4], q[5], q[6], q[7], q[8]) end
        end
    end
end
-- um som que se repete no mesmo lugar, emendando o fim no comeco (seg = duracao, borda = quanto se sobrepoe)
local function laco(l: any, arq: string, seg: number, borda: number, vol: number, perto: number, longe: number)
    if B.agora < (l.prox or 0) then return end
    local s = tocar(arq, seg, l.x, l.y, l.z, vol, perto, longe)
    l.som = s
    l.prox = B.agora + (if s then seg - borda else 3)
end

-- ------------------------------------------------------------------ sino da igreja
local hora_antes: number? = nil
local badalando = 0.0
local function badalar(l: any, n: number, passo: number, vol: number)
    local z = (B.chao(l.x, l.y, eu.z + 60) or eu.z) + 17
    badalando = B.agora + n * passo + 4
    for k = 0, n - 1 do marcar(k * passo, "sino", 8, l.x, l.y, z, vol * (0.92 + rand() * 0.08), 45, 560) end
end
local function cuidar_sino()
    local antes, h = hora_antes, X.h
    hora_antes = h
    if not antes then return end
    local andou = (h - antes) % 24
    if andou <= 0 or andou > 0.25 then return end -- o relogio pulou (voce dormiu): nada de sino atrasado
    local n, passo = 0, 2.5
    local cheia = floor(h)
    local function passou(q: number): boolean return antes < q and h >= q end
    if floor(antes) ~= cheia then
        if cheia >= 8 and cheia <= 21 then n = (cheia - 1) % 12 + 1
        elseif cheia == 0 and (X.festa == "natal" or X.festa == "ano_novo") then n = 12 end
    elseif B.E.semana == 0 and passou(9.75) then n, passo = 18, 1.3 -- faltam quinze minutos para a missa das dez
    elseif X.festa == "natal_vespera" and passou(23.5) then n, passo = 18, 1.3 end -- missa do galo
    if n == 0 or B.agora < badalando or X.pior or B.E.sem_luz == true then return end -- o martelo do sino e eletrico
    local l, d = B.perto_de("igreja", eu.x, eu.y, 520)
    if not l then return end
    badalar(l, n, passo, 1.15)
    log(string.format("sino: %d toques, igreja a %.0f m", n, d))
end

-- ------------------------------------------------------------------ navios
local PORTOS = { { x = 520, y = -215, cruzeiro = true }, { x = 1080, y = -240 }, { x = -6480, y = 3900 } } -- canal do porto de Vice City (dois pontos) e Port Gellhorn
local prox_navio, prox_neblina, saiu_em = 0.0, 0.0, -1
local NEVOA = { fog = true, misty = true }
local function porto_perto(raio: number): (any, number)
    local melhor, dm = nil, raio
    for _, p in ipairs(PORTOS) do local d = dist(p.x, p.y, eu.x, eu.y); if d < dm then melhor, dm = p, d end end
    return melhor, dm
end
local function apitar(x: number, y: number, em: number, vol: number) marcar(em, "navio", 10, x + (rand() - 0.5) * 120, y + (rand() - 0.5) * 60, 14, vol, 140, 2300) end
local function cuidar_navio()
    local E = B.E
    if X.pior then return end
    -- saida dos cruzeiros: quinta a segunda, no fim da tarde
    local s = tonumber(E.semana) or 1
    if (s >= 4 or s <= 1) and X.h >= 16.5 and X.h < 16.8 and saiu_em ~= E.num then
        saiu_em = E.num
        local p, d = porto_perto(2300)
        if p then
            for k = 0, 2 do apitar(PORTOS[1].x, PORTOS[1].y, k * 7.2, 1.5) end
            apitar(PORTOS[2].x, PORTOS[2].y, 25, 0.9) -- o rebocador responde
            log(string.format("navio: cruzeiro saindo do porto, a %.0f m", d))
        end
        prox_navio = B.agora + 400
        return
    end
    if NEVOA[E.tempo or ""] and B.agora >= prox_neblina then -- navio andando na neblina: um toque longo a cada 2 minutos, no maximo
        prox_neblina = B.agora + 105 + rand() * 15
        local mar = tonumber(B.S.mar) or 1e6
        local p = porto_perto(2300)
        if mar < 600 and type(B.S.mar_x) == "number" then
            local ux, uy = tonumber(B.S.ux) or 0, tonumber(B.S.uy) or 0
            apitar(B.S.mar_x + ux * 520, B.S.mar_y + uy * 520, 0, 1.2)
        elseif p then apitar(p.x, p.y, 0, 1.2) end
        return
    end
    if B.agora >= prox_navio then
        local primeira = prox_navio == 0
        prox_navio = B.agora + 420 + rand() * 520
        if primeira then return end
        local p, d = porto_perto(1900)
        if p then apitar(p.x, p.y, 0, 1.1); log(string.format("navio: apito no porto, a %.0f m", d)) end
    end
end

-- ------------------------------------------------------------------ cigarras e sapos
local VERDE: { [string]: number } = { m = 1, p = 0.85, r = 0.85, u = 0.5, c = 0.1, b = 0.35 }
local MES_CIGARRA = { 0, 0, 0.1, 0.45, 0.8, 1, 1, 1, 0.7, 0.35, 0.1, 0 }
local MES_SAPO = { 0.15, 0.15, 0.3, 0.5, 0.8, 1, 1, 1, 1, 0.7, 0.3, 0.2 }
local function forca_cigarras(): number
    if X.pior or X.chuva > 0.05 or X.vento > 11 or X.temp < 23 then return 0 end
    if X.h < X.nasce + 1.6 or X.h > X.poe + 0.6 then return 0 end
    local tarde = 0.62 + 0.38 * exp(-((X.h - X.poe + 0.4) / 1.3) ^ 2) -- o coro do fim da tarde
    local v = MES_CIGARRA[X.mes] * tarde * (VERDE[X.letra] or 0) * clamp((X.temp - 21) / 7, 0, 1)
    return if B.S.areia == true then v * 0.15 else v
end
local doce: any = nil -- agua doce mais perto { x, y, z }
local varrida = { x = 1e9, y = 1e9, k = 0 }
local function procurar_agua() -- um ponto por vez, em tres aneis
    if dist(eu.x, eu.y, varrida.x, varrida.y) > 38 then
        if varrida.k >= 24 or varrida.x > 1e8 or dist(eu.x, eu.y, varrida.x, varrida.y) > 110 then varrida = { x = eu.x, y = eu.y, k = 0 } end
        if doce and dist(eu.x, eu.y, doce.x, doce.y) > 75 then doce = nil end
    end
    if varrida.k >= 24 then return end
    varrida.k += 1
    local anel = floor((varrida.k - 1) / 8)
    local a, r = (varrida.k + anel * 0.5) * pi / 4, 16 + anel * 17
    local x, y = varrida.x + cos(a) * r, varrida.y + sin(a) * r
    local ag = B.agua(x, y, eu.z + 6)
    if not ag or abs(ag - eu.z) > 14 or (tonumber(B.S.mar) or 1e6) < 130 then return end
    local ch = B.chao(x, y, eu.z + 6)
    if ch and ch > ag - 0.15 then return end
    if not doce or dist(x, y, eu.x, eu.y) < dist(doce.x, doce.y, eu.x, eu.y) then doce = { x = x, y = y, z = ag } end
end
local function forca_sapos(): number
    if X.pior or X.temp < 16 or X.vento > 13 then return 0 end
    if not X.noite and not (X.letra == "p" and X.chuva > 0.12) then return 0 end
    local v = MES_SAPO[X.mes] * clamp((X.temp - 14) / 6, 0, 1)
    local umido = max(X.molhada, X.chuva * 1.4)
    local lugar = if X.letra == "p" then 0.85 elseif doce then 0.7 else 0
    if X.letra ~= "c" and B.S.areia ~= true then lugar = max(lugar, umido * 0.75 * (VERDE[X.letra] or 0.3) ^ 0.5) end
    return v * lugar * (0.75 + 0.5 * min(umido, 1))
end
local arvores: { any } = {}
local brejo: { any } = {}
local function coro(l: { any }, quantos: number, forca: number, arq: string, a: number, b: number, alto: number, longe: number)
    for i = #l, 1, -1 do
        local p = l[i]
        local d = dist(p.x, p.y, eu.x, eu.y)
        if d > b + 20 or i > quantos then table.remove(l, i) -- o que ja esta tocando termina sozinho
        elseif d < 5 and arq == "cigarras" and eu.pe then calar(p.som); table.remove(l, i); l.susto = B.agora + 9 end -- chegou perto da arvore: ela se cala
    end
    if B.agora < (l.susto or 0) then return end
    while #l < quantos do
        local ang, r = rand() * 2 * pi, a + rand() * (b - a)
        local x, y, z = eu.x + cos(ang) * r, eu.y + sin(ang) * r, eu.z
        if arq == "sapos" and doce and rand() < 0.75 then x, y = doce.x + (rand() - 0.5) * 16, doce.y + (rand() - 0.5) * 16 end
        z = (B.chao(x, y, eu.z + 8) or eu.z) + alto
        table.insert(l, { x = x, y = y, z = z, prox = B.agora + #l * (1.5 + rand() * 4) })
    end
    for _, p in ipairs(l) do laco(p, arq, 13, 1.2, clamp(forca, 0.12, 1) * (if arq == "cigarras" then 0.55 else 0.8), 5, longe) end
end
local function cuidar_bichos()
    local c = forca_cigarras()
    coro(arvores, if c < 0.1 then 0 elseif c < 0.45 then 1 elseif c < 0.75 then 2 else 3, c, "cigarras", 13, 32, 5.5, 60)
    if X.noite or X.letra == "p" then procurar_agua() end
    local s = forca_sapos()
    coro(brejo, if s < 0.1 then 0 elseif s < 0.4 then 1 elseif s < 0.8 then 2 else 3, s, "sapos", 14, 42, 0.3, 85)
    X.cigarras, X.sapos = c, s
end

-- ------------------------------------------------------------------ irrigador e cortador de grama
local GRAMA: { [number]: boolean } = {}
for nome in string.gmatch("grass grass_long grass_short grass_cropped", "%S+") do GRAMA[JO(nome)] = true end
local r1, r2, r3, r4, r5 = buffer.create(64), buffer.create(64), buffer.create(64), buffer.create(64), buffer.create(64)
local function gramado(x: number, y: number, z: number): boolean
    local ok, h = nat("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", x, y, z + 1.4, x, y, z - 1.4, 1 + 16, eu.jog, 7)
    if not ok or type(h) ~= "number" or h == 0 then return false end
    buffer.fill(r1, 0, 0); buffer.fill(r4, 0, 0)
    local ok2, st = nat("SHAPETEST::GET_SHAPE_TEST_RESULT_INCLUDING_MATERIAL", "i32,buf,buf,buf,buf,buf->i32", h, r1, r2, r3, r4, r5)
    return ok2 and st == 2 and buffer.readu32(r1, 0) ~= 0 and GRAMA[buffer.readu32(r4, 0)] == true
end
local regas: { any } = {}
local prox_rega, rega_ruim = 0.0, 0
local function dia_de_rega(): boolean -- sul da Florida: quarta, quinta, sabado e domingo; antes das 10h ou depois das 16h
    local s = tonumber(B.E.semana) or 1
    return (s == 0 or s == 3 or s == 4 or s == 6) and (hora(4.5, 10) or hora(16.5, 19.6))
end
local function fim_da_rega(i: number)
    local g = table.remove(regas, i)
    B.fim_laco(g.fx)
    if g.som and g.som.ate - B.agora > 1 then calar(g.som) end
end
local function cuidar_rega()
    local pode = dia_de_rega() and X.chuva < 0.05 and X.molhada < 0.4 and not X.pior and B.E.sem_luz ~= true and (X.letra == "u" or X.letra == "r" or X.letra == "c")
    for i = #regas, 1, -1 do
        local g = regas[i]
        local d = dist(g.x, g.y, eu.x, eu.y)
        if not pode or B.agora > g.ate or d > 100 then fim_da_rega(i)
        else
            laco(g, "irrigador", 10.5, 0.8, 0.55, 4, 46)
            if d < 5.5 and eu.pe and not eu.carro and abs(eu.z - g.z) < 3 then -- passou no jato: molha
                pcall(vise.events.emit, "leonida:molhar", { v = 4 })
                if not g.riu then g.riu = true; if eu.v < 2.5 then B.dica("irrigador", B.T("Irrigador", "Sprinkler"), B.T("Você passou no jato do irrigador e se molhou.", "You walked through a sprinkler and got wet."), 1800, 5) end end
            end
        end
    end
    if not pode or #regas >= 3 or B.agora < prox_rega or eu.v > 13 or not seguro.pode("irrigador") then return end
    prox_rega = B.agora + 1.6 + min(rega_ruim, 12)
    local ang, r = rand() * 2 * pi, 20 + rand() * 38
    local rx, ry, rz, rh = B.estrada(eu.x + cos(ang) * r, eu.y + sin(ang) * r, eu.z)
    if not rx or abs(rz - eu.z) > 8 then rega_ruim += 1; return end
    local lado = (8.5 + rand() * 5.5) * (if rand() < 0.5 then 1 else -1)
    local x, y = rx + cos(rh) * lado, ry + sin(rh) * lado
    local d = dist(x, y, eu.x, eu.y)
    local z = B.chao(x, y, rz + 3)
    if not z or d < 13 or d > 75 or abs(z - rz) > 1.6 or not gramado(x, y, z) then rega_ruim += 1; return end
    for _, g in ipairs(regas) do if dist(g.x, g.y, x, y) < 9 then return end end
    rega_ruim = 0
    local fx = B.laco("ent_core_amb", "ent_amb_fountain_sprinkler_lawn_impact", x, y, z + 0.12, rh, 1, 120, { pressure = 1, wind = clamp(X.vento / 14, 0, 1) })
    if fx then table.insert(regas, { x = x, y = y, z = z + 0.2, fx = fx, ate = B.agora + 70 + rand() * 90, prox = 0 }) end
end

local corte: any = nil -- vizinho cortando a grama, la atras das casas
local prox_corte = 0.0
local function quintal(a: number, b: number): (number?, number, number) -- atras das casas, longe da rua
    local ang, r = rand() * 2 * pi, a + rand() * (b - a)
    local rx, ry, rz, rh = B.estrada(eu.x + cos(ang) * r, eu.y + sin(ang) * r, eu.z)
    if not rx or abs(rz - eu.z) > 10 then return nil, 0, 0 end
    local lado = (22 + rand() * 8) * (if rand() < 0.5 then 1 else -1)
    local x, y = rx + cos(rh) * lado, ry + sin(rh) * lado
    if dist(x, y, eu.x, eu.y) < a * 0.8 then return nil, 0, 0 end
    return x, y, (B.chao(x, y, rz + 4) or rz) + 0.5
end
local function cuidar_corte()
    if corte then
        local c = corte
        local d = dist(c.x0, c.y0, eu.x, eu.y)
        if B.agora > c.ate or X.chuva > 0.05 or d > 190 or d < 34 then -- acabou (ou desligou para falar com voce)
            if c.som and d < 34 then calar(c.som) end
            corte = nil
            prox_corte = B.agora + 200 + rand() * 300
            return
        end
        local k = (B.agora - c.t0) * 1.15 / 17 -- vai e volta no quintal, 17 m por passada
        local p = abs((k % 2) - 1) * 17
        c.x, c.y = c.x0 + cos(c.a) * p - sin(c.a) * floor(k) * 0.5, c.y0 + sin(c.a) * p + cos(c.a) * floor(k) * 0.5
        laco(c, "cortador", 13, 1.2, 1.0, 12, 165)
        if c.som then mover(c.som, c.x, c.y, c.z) end
        return
    end
    if B.agora < prox_corte then return end
    prox_corte = B.agora + 20
    local s = tonumber(B.E.semana) or 1
    local gosto = if s == 6 then 1 elseif s == 0 then 0.6 else 0.3
    if X.pior or X.chuva > 0.02 or X.molhada > 0.25 or not hora(8.5, 18.5) or X.temp > 36 or not (X.letra == "u" or X.letra == "r") or eu.v > 14 then return end
    if MES_SAPO[X.mes] < 0.2 and rand() < 0.6 or rand() > gosto then return end -- no inverno a grama quase nao cresce
    local x, y, z = quintal(60, 105)
    if x then corte = { x0 = x, y0 = y, x = x, y = y, z = z, a = rand() * 2 * pi, t0 = B.agora, ate = B.agora + 60 + rand() * 70, prox = 0 } end
end

-- ------------------------------------------------------------------ depois da tempestade: gerador e motosserra
local geradores: { any } = {}
local estrago = { x = 0, y = 0, ate = -1 } -- onde caiu arvore, e ate que dia se corta
local prox_gerador, prox_serra = 0.0, 0.0
local function houve_estrago(d: any, raio_dias: number)
    if type(d) == "table" and type(d.x) == "number" and type(B.E.num) == "number" then
        estrago.x, estrago.y, estrago.ate = d.x, d.y, max(estrago.ate, B.E.num + raio_dias)
        pcall(vise.storage.set, "estrago", estrago)
    end
end
do
    local ok, g = pcall(vise.storage.get, "estrago")
    if ok and type(g) == "table" and type(g.ate) == "number" and type(g.x) == "number" then estrago = g end
end
pcall(vise.events.on, "leonida:socorro", function(d: any) houve_estrago(d, if type(d) == "table" and d.tipo == "furacao" then 4 else 2) end)
local function cuidar_depois()
    local E = B.E
    local sem_luz = E.sem_luz == true and not X.pior and (X.letra == "u" or X.letra == "c" or X.letra == "r")
    for i = #geradores, 1, -1 do
        local g = geradores[i]
        if not sem_luz or dist(g.x, g.y, eu.x, eu.y) > 125 then table.remove(geradores, i)
        else laco(g, "gerador", 13, 1.2, 0.85, 7, 95) end
    end
    if sem_luz and #geradores < 2 and B.agora >= prox_gerador then
        prox_gerador = B.agora + 6
        local x, y, z = quintal(28, 70)
        if x then table.insert(geradores, { x = x, y = y, z = z, prox = 0 }) end
    end
    if type(E.num) == "number" and E.num <= estrago.ate and not X.pior and X.chuva < 0.2 and hora(7.5, 18) and B.agora >= prox_serra and dist(eu.x, eu.y, estrago.x, estrago.y) < 1100 then
        prox_serra = B.agora + 26 + rand() * 45
        local x, y, z = quintal(45, 120)
        if x then for k = 0, rand(0, 1) do marcar(k * 14, "motosserra", 13.2, x, y, z + 0.6, 1.0, 14, 210) end end
    end
end

-- ------------------------------------------------------------------ alarme de carro
local alarmes: { any } = {}
local prox_alarme, raio_visto, explodiu = 0.0, 1e6, 1e6
local function vazio(h: any): boolean -- parado, sem ninguem, sem alarme tocando, e nao e de missao
    for _, a in ipairs(alarmes) do if a.h == h then return false end end
    if h == eu.carro or B.meus[h] or B.vel(h) > 0.3 then return false end
    local ok0, anda = nat("VEHICLE::IS_VEHICLE_DRIVEABLE", "h,b,b->b", h, false, false)
    if ok0 and anda == false then return false end -- queimado ou destruido
    local ok, m = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", h, -1)
    if not ok or B.valido(m) then return false end
    local ok2, tipo = nat("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->i32", h)
    return ok2 and tipo < 7 -- (7 e 8 = tem dono)
end
local function pisca(h: any, liga: boolean)
    nat("VEHICLE::SET_VEHICLE_INDICATOR_LIGHTS", "h,i32,b->", h, 0, liga)
    nat("VEHICLE::SET_VEHICLE_INDICATOR_LIGHTS", "h,i32,b->", h, 1, liga)
end
local function disparar(x: number, y: number, raio: number, quantos: number, por_que: string)
    if B.agora < prox_alarme or not CFG.alarme or not seguro.pode("alarme") then return end
    prox_alarme = B.agora + 14
    local n = 0
    for _, h in ipairs(B.listar("carro", x, y, eu.z, raio, 24)) do
        if n >= quantos or #alarmes >= 3 then break end
        if rand() < 0.6 and vazio(h) then
            n += 1
            nat("VEHICLE::SET_VEHICLE_ALARM", "h,b->", h, true)
            nat("VEHICLE::_SET_VEHICLE_ALARM_TIME", "h,i32->", h, 16000 + floor(rand() * 12000))
            nat("VEHICLE::START_VEHICLE_ALARM", "h->", h)
            table.insert(alarmes, { h = h, t0 = B.agora + n * 0.4, ate = B.agora + 14 + rand() * 9 })
        end
    end
    if n > 0 then log(string.format("alarme de carro: %d (%s)", n, por_que)) end
end
local function cuidar_alarmes()
    for i = #alarmes, 1, -1 do
        local a = alarmes[i]
        local x, y, z = B.onde(a.h)
        if not x or B.agora > a.ate or eu.carro == a.h then
            table.remove(alarmes, i)
            if x then if a.nosso then pisca(a.h, false); if a.som then calar(a.som) end end; nat("VEHICLE::SET_VEHICLE_ALARM", "h,b->", a.h, false) end
        elseif B.agora > a.t0 + 0.8 then
            if a.nosso == nil then a.nosso = not sim("VEHICLE::IS_VEHICLE_ALARM_ACTIVATED", a.h) end -- o do jogo nao tocou: vai o nosso
            if a.nosso then
                if B.agora > (a.prox or 0) then a.prox = B.agora + 10.6; a.som = tocar("alarme", 10.8, x, y, z + 0.6, 0.9, 6, 110) end
                local liga = floor(B.agora * 2.6) % 2 == 0
                if liga ~= a.liga then a.liga = liga; pisca(a.h, liga) end
            end
        end
    end
    local E = B.E
    local seg, km = tonumber(E.raio_seg) or 1e6, tonumber(E.raio_km) or 99
    if seg < raio_visto and seg < 4 and km < 0.45 and rand() < 0.6 then disparar(eu.x, eu.y, 70, if km < 0.15 then 3 else 1, "trovao") end
    raio_visto = seg
    local ha = tonumber(B.S.explosao_ha) or 1e6
    if ha < explodiu and ha < 3 then disparar(eu.x, eu.y, 65, 3, "explosao") end
    explodiu = ha
    if X.tornado < 330 and type(E.tx) == "number" and rand() < 0.05 then disparar(eu.x, eu.y, 80, 2, "tornado") end
    if E.tempo == "hail" and rand() < 0.012 then disparar(eu.x, eu.y, 55, 1, "granizo") end
end

-- ------------------------------------------------------------------ virada do ano: buzinas e navios
local virada_ate = 0.0
local prox_buzina = 0.0
pcall(vise.events.on, "leonida:virada", function()
    virada_ate = B.agora + 32
    local _, d = porto_perto(2300)
    if d < 2300 then for k = 0, 5 do local p = PORTOS[1 + k % 2]; apitar(p.x, p.y, k * 4.3, 1.4) end end
end)
local function cuidar_virada()
    if B.agora > virada_ate or B.agora < prox_buzina or not seguro.pode("buzina") then return end
    prox_buzina = B.agora + 0.5 + rand() * 1.1
    local l = B.listar("carro", eu.x, eu.y, eu.z, 95, 24)
    for _ = 1, 4 do
        local h = l[rand(1, max(1, #l))]
        if h and h ~= eu.carro and not B.meus[h] then
            local ok, m = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", h, -1)
            if ok and B.valido(m) then nat("VEHICLE::_PLAY_VEHICLE_HORN_FOR_DURATION", "h,i32->", h, 220 + floor(rand() ^ 2 * 1300)); return end
        end
    end
end

-- ------------------------------------------------------------------ salva-vidas
local prox_apito = 0.0
local function cuidar_praia()
    local S = B.S
    if B.agora < prox_apito then return end
    prox_apito = B.agora + 8
    local mes = tonumber(B.E.mes) or 6
    local inverno = mes >= 11 or mes <= 2 -- no inverno o posto abre e fecha uma hora antes
    if (tonumber(S.mar) or 1e6) > 95 or type(S.mar_x) ~= "number" or not hora(if inverno then 8 else 9, if inverno then 17.8 else 18.6) or X.pior or (tonumber(B.E.gente) or 0) < 0.08 then return end
    local b = B.E.bandeira
    local raio = (tonumber(B.E.raio_seg) or 1e6) < 500
    local passo = if raio or b == "dupla" then 32 elseif b == "vermelha" then 55 elseif b == "amarela" or B.E.roxa == true then 210 else 520
    prox_apito = B.agora + passo * (0.7 + rand() * 0.7)
    if not X.apitou and passo > 60 then X.apitou = true; return end
    X.apitou = true
    local ux, uy = tonumber(S.ux) or 0, tonumber(S.uy) or 1
    local lado = (24 + rand() * 40) * (if rand() < 0.5 then 1 else -1)
    tocar("apito", 1.9, S.mar_x - uy * lado - ux * 6, S.mar_y + ux * lado - uy * 6, (tonumber(S.mar_z) or eu.z) + 1.7, 0.8, 8, 120)
end

-- ------------------------------------------------------------------ quadro a quadro
local vez = 7 -- comeca lendo o mundo
local prox_vez = 0.0
local PARTES = {
    { "sino", "sino", cuidar_sino }, { "navio", "navio", cuidar_navio }, { "bichos", "bichos", cuidar_bichos }, { "irrigador", "jardins", cuidar_rega },
    { "cortador", "jardins", cuidar_corte }, { "depois da tempestade", "tempestade", cuidar_depois }, { "praia", "praia", cuidar_praia },
}
vise.on_tick(function()
    if not B.quadro() then return end
    seguro.passo()
    if not CFG.ligados or B.E.sons == false or B.E.num == nil then return end
    cuidar_vozes()
    if corte and corte.som then -- o cortador anda
        local c = corte
        local k = (B.agora - c.t0) * 1.15 / 17
        local p = abs((k % 2) - 1) * 17
        mover(c.som, c.x0 + cos(c.a) * p - sin(c.a) * floor(k) * 0.5, c.y0 + sin(c.a) * p + cos(c.a) * floor(k) * 0.5, c.z)
    end
    if B.agora < prox_vez then return end
    prox_vez = B.agora + 0.12 -- cada parte e vista mais ou menos uma vez por segundo
    vez = vez % 8 + 1
    if vez == 8 then
        ver_mundo()
        B.parte("alarmes", cuidar_alarmes)
    else
        local p = PARTES[vez]
        if (CFG :: any)[p[2]] then B.parte(p[1], p[3]) end
    end
    if B.agora < virada_ate then B.parte("virada", cuidar_virada) end
end)
pcall(vise.exports.provide, "leonida.sons", function() return { ativos = #ativos, cigarras = X.cigarras or 0, sapos = X.sapos or 0, irrigadores = #regas, cortador = corte ~= nil, geradores = #geradores, alarmes = #alarmes } end)
vise.on_unload(function()
    for _, s in ipairs(ativos) do calar(s) end
    for _, a in ipairs(alarmes) do pcall(function() nat("VEHICLE::SET_VEHICLE_ALARM", "h,b->", a.h, false) end) end
    pcall(vise.exports.revoke, "leonida.sons")
    B.encerrar()
    seguro.encerrar()
end)
pcall(function()
    (vise :: any).__bancada.sons = { B = B, CFG = CFG, X = X, ativos = ativos, espera = espera, arvores = arvores, brejo = brejo, regas = regas, geradores = geradores, alarmes = alarmes,
        corte = function() return corte end, estrago = function() return estrago end, doce = function() return doce end, disparar = disparar, zerar_corte = function() prox_corte = 0 end }
end)
log("carregado: sino, navios, cigarras, sapos, irrigador, cortador, gerador, motosserra, alarme e apito")
