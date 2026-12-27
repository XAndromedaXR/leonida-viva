--!nonstrict
-- leonida_pacifico.luau: o oceano Pacifico tropical, simulado mes a mes como na vida real.
--  * O El Nino e a La Nina nao sao sorteados: nascem de uma conta. O mar perto do equador esquenta ou esfria (t),
--    o calor guardado embaixo da superficie enche e esvazia (h), o vento alisio enfraquece ou aperta, e rajadas de
--    vento ao acaso empurram um para o outro. E o "oscilador de recarga" que os cientistas usam.
--  * Os numeros da conta foram ajustados com a tabela da NOAA (indice ONI, 1950 a 2026): mesma forca, mesma duracao,
--    mesmo pico em dezembro e a mesma raridade. Em 100 anos: uns 21 El Nino comuns, 5 super El Nino, 23 La Nina
--    comuns e 5 super La Nina. Depois de um El Nino forte costuma vir La Nina, como la fora.
--  * Cinco casos: "neutro", "nino", "nina", "super_nino" (2 graus ou mais acima do normal) e "super_nina" (1,8 ou
--    mais abaixo). O super nunca aparece de repente: e um El Nino (ou La Nina) que passou do normal.
--  * A previsao dos proximos meses e um conjunto de contas com o acaso trocado, como fazem os centros de previsao.
--    Por isso ela erra de verdade, e erra mais quando feita na primavera.
--  * O VISE corta quem faz mais de 120.000 passos de uma vez (cada volta de laco e cada funcao chamada contam). Por isso as contas de
--    todos os meses ficam num laco so (rodar) e os sorteios saem em lista (acasos): meio seculo de historia custa uns 2.000 passos.
return function(sorte: any, forcado: string?): any
    local floor, cos, max, min, abs = math.floor, math.cos, math.max, math.min, math.abs
    local O: any = {}
    local function clamp(v: number, a: number, b: number): number return if v < a then a elseif v > b then b else v end

    local INICIO = 1970 * 12 -- a conta comeca em janeiro de 1970: da para contar a historia dos super El Nino
    local PI2 = math.pi * 2
    -- ajustados com a tabela da NOAA (ver ferramentas/banco/t_pacifico.luau, que confere de novo)
    local R0, RA, FI, F1, F2, EH, BQ, CC = -0.0757, 0.1633, 8.6764, 0.1911, 0.0721, 0.0331, 0.0060, 0.0059
    local S, SA, FS, BM, BH, SH = 0.2951, 0.0930, 9.6633, 0.1363, 0.0023, 0.1206
    local CRES, RUIDO = {}, {}
    for m = 0, 11 do -- o mar "pega" mais facil no segundo semestre e quase nada na primavera
        CRES[m] = R0 + RA * cos(PI2 * (m - FI) / 12)
        RUIDO[m] = S * (1 + SA * cos(PI2 * (m - FS) / 12))
    end
    O.VERSAO = 2 -- a versao do sorteio: o numero da historia so vale para ela
    -- uma lista de sorteios, de "de" a "ate_": cada um e a soma de tres (quase uma curva de sino, com desvio 1)
    local MUNDO = floor(sorte(7, 1999) * 4294967296) -- cada mundo tem os seus
    local function acasos(l: { number }, chave: number, de: number, ate_: number)
        local base = (chave * 668265263 + MUNDO * 1442695041) % 4294967296
        for n = de, ate_ do
            local h = (n * 374761393 + base) % 4294967296
            h = bit32.bxor(h, bit32.rshift(h, 15))
            h = ((floor(h / 65536) * 2246822519 % 65536) * 65536 + (h % 65536) * 2246822519) % 4294967296
            h = bit32.bxor(h, bit32.rshift(h, 13))
            h = ((floor(h / 65536) * 3266489917 % 65536) * 65536 + (h % 65536) * 3266489917) % 4294967296
            h = bit32.bxor(h, bit32.rshift(h, 16))
            l[n] = (h % 1024 + floor(h / 1024) % 1024 + floor(h / 1048576) % 1024 - 1534.5) / 512
        end
    end
    -- anda com o oceano do mes "de" ao mes "ate_". ts = a temperatura e hs = o calor de cada mes; a e b = os sorteios (o do mes n esta em n + desl);
    -- quente = o ultimo mes, antes de "de", que passou de 1,2 grau. Devolve o novo "quente"
    -- Depois do auge de um super El Nino o vento muda de lugar e o calor que sobrou embaixo da superficie vai embora: em maio ou junho ele ja acabou
    -- (foi assim em 1973, 1983, 1998, 2016 e 2024). auge = a media de tres meses mais quente dos ultimos nove meses; so importa de marco a agosto
    local function rodar(ts: { number }, hs: { number }, de: number, ate_: number, a: { number }, b: { number }, desl: number, quente: number): number
        local t, h = ts[de - 1] or 0, hs[de - 1] or 0
        for n = de, ate_ do
            local m = n % 12
            local fim = 0
            if m >= 2 and m <= 7 and n - quente <= 9 then
                local auge = 0
                for k = n - 9, n - 1 do
                    local v = ts[k] or 0
                    if v > 1.2 then auge = max(auge, if k < n - 1 then ((ts[k - 1] or 0) + v + ts[k + 1]) / 3 else v) end
                end
                fim = min(max((auge - 1.6) / 0.5, 0), 1)
            end
            local v = t + (CRES[m] - 0.15 * fim) * t + F1 * h + BQ * t * t - CC * t * t * t + RUIDO[m] * a[n + desl] * (1 + BM * min(max(t, -0.5), 2))
            h += -EH * h - F2 * t - BH * t * t + SH * b[n + desl] - 0.08 * fim * max(0, t)
            -- acima do recorde (perto de +2,7 e de -2,1) o mar quase nao tem mais para onde ir
            t = if v > 2.4 then 2.4 + (v - 2.4) * 0.5 elseif v < -2 then -2 + (v + 2) * 0.5 else v
            ts[n], hs[n] = t, h
            if t > 1.2 then quente = n end
        end
        return quente
    end

    -- ---------------------------------------------------------------- a historia (um numero por mes, sempre igual)
    local fio = 0 -- qual historia este mundo segue
    local ts: { number }, hs: { number }, ate, quente = {}, {}, INICIO - 1, -99
    local function crescer(ym: number)
        ym = min(max(ym, ate + 24), INICIO + 12 * 400) -- de dois em dois anos, para nao fazer listas a toda hora
        if ate >= ym then return end
        local a, b = {}, {}
        acasos(a, 1000 + fio * 8, ate + 1, ym)
        acasos(b, 1003 + fio * 8, ate + 1, ym)
        quente = rodar(ts, hs, ate + 1, ym, a, b, 0, quente)
        ate = ym
    end
    -- caso escolhido por quem joga (menu do jogo ou opcao "pacifico" do arquivo): todo ano com cara de super El Nino, El Nino...
    -- a forma de cada mes, de janeiro a dezembro, vem dos casos reais. O super El Nino passa do limite ja em setembro (1997, 2015 e 2026)
    local FORMA = { 0.96, 0.84, 0.64, 0.42, 0.28, 0.30, 0.44, 0.58, 0.74, 0.88, 0.97, 1.0 }
    if forcado == "super_nino" then FORMA = { 0.96, 0.82, 0.60, 0.38, 0.22, 0.46, 0.67, 0.81, 0.91, 0.97, 1.0, 1.0 } end
    local PICO = { super_nino = 2.4, nino = 1.2, neutro = 0.1, nina = -1.1, super_nina = -1.95 }
    -- "agora" e agora, em qualquer mes: na primavera ele enfraquece um pouco, mas nao deixa de ser o que foi escolhido
    local PISO = { super_nino = 0.87, nino = 0.62, nina = 0.62, super_nina = 0.93 }
    for k = 1, 12 do FORMA[k] = max(FORMA[k], PISO[forcado or ""] or 0) end
    local fixo = PICO[forcado or ""]
    local function mes(ym: number): number -- quanto o Pacifico esta acima (ou abaixo) do normal naquele mes
        if fixo then return fixo * FORMA[ym % 12 + 1] end
        if ym > ate then crescer(ym) end
        return ts[min(ym, ate)] or 0
    end
    O.mes = mes
    function O.calor(ym: number): number -- o calor guardado embaixo da superficie: cheio, vem El Nino por ai
        if fixo or ym < INICIO then return 0 end
        if ym > ate then crescer(ym) end
        return hs[min(ym, ate)]
    end
    -- indice oficial: media de tres meses
    local function indice(ym: number): number
        if fixo then return fixo * (FORMA[(ym - 1) % 12 + 1] + FORMA[ym % 12 + 1] + FORMA[(ym + 1) % 12 + 1]) / 3 end
        if ym >= ate then crescer(ym + 1) end
        return ((ts[ym - 1] or 0) + (ts[ym] or 0) + (ts[ym + 1] or 0)) / 3
    end
    O.indice = indice
    function O.em(ym: number, f: number): number -- f de -0.5 (dia 1) a 0.5 (ultimo dia): nada muda de repente
        local v = mes(if f >= 0 then ym + 1 else ym - 1)
        local a = mes(ym)
        return a + (v - a) * abs(f)
    end

    -- ---------------------------------------------------------------- os episodios
    -- El Nino = 5 medias seguidas em +0,5 ou mais; La Nina = 5 medias seguidas em -0,5 ou menos (a regra da NOAA)
    local LIM, SUPER_NINO, SUPER_NINA = 0.45, 1.95, -1.75
    local episodios: { [number]: any } = {} -- por mes: { lado, ini, fim, pico, em } ou false
    local function episodio(ym: number): any
        local e = episodios[ym]
        if e ~= nil then return e end
        local v = indice(ym)
        local lado = if v >= LIM then 1 elseif v <= -LIM then -1 else 0
        if lado == 0 then episodios[ym] = false; return false end
        local a, b = ym, ym
        -- no modo de teste todo ano e igual: cada episodio vai de junho a maio
        local de = if fixo then ym - (ym - 5) % 12 else ym - 60
        local ate_ = if fixo then de + 11 else ym + 60
        while a > de and indice(a - 1) * lado >= LIM do a -= 1 end
        while b < ate_ and indice(b + 1) * lado >= LIM do b += 1 end
        local r: any = false
        if b - a >= 4 then
            r = { lado = lado, ini = a, fim = b, pico = 0, em = a }
            for k = a, b do
                local x = indice(k)
                if x * lado > r.pico * lado then r.pico, r.em = x, k end
            end
        end
        for k = a, b do episodios[k] = r end
        return r
    end
    O.episodio = episodio
    -- o caso de agora. O super so vale depois que o mar passou mesmo do limite; antes disso e um El Nino crescendo
    local function caso(ym: number): (string, any)
        local e = episodio(ym)
        if not e then return "neutro", nil end
        local auge = 0
        for k = e.ini, ym do local x = indice(k); if x * e.lado > auge * e.lado then auge = x end end
        if e.lado > 0 then return if auge >= SUPER_NINO then "super_nino" else "nino", e end
        return if auge <= SUPER_NINA then "super_nina" else "nina", e
    end
    O.caso = caso
    local function de_pico(v: number): string
        return if v >= SUPER_NINO then "super_nino" elseif v >= LIM then "nino" elseif v <= SUPER_NINA then "super_nina"
            elseif v <= -LIM then "nina" else "neutro"
    end
    O.de_pico = de_pico

    -- ---------------------------------------------------------------- a previsao (conjunto de contas)
    local CONTAS = 48
    local previsoes: { [number]: any } = {}
    -- { chance = { super_nino, nino, neutro, nina, super_nina } para o proximo inverno, media = {12 meses}, baixo, alto,
    --   logo_nino, logo_nina = chance de comecar nos proximos 6 meses, inverno = ano em que ele comeca }
    function O.previsao(ym: number): any
        local p = previsoes[ym]
        if p then return p end
        local m = ym % 12
        -- o "proximo inverno": de janeiro a marco ainda e o que esta acontecendo
        local dez = ym - m + (if m <= 2 then -1 else 11)
        p = { chance = { super_nino = 0, nino = 0, neutro = 0, nina = 0, super_nina = 0 }, media = {}, baixo = {}, alto = {},
            logo_nino = 0, logo_nina = 0, inverno = floor(dez / 12) }
        local N = 12
        local col: { { number } } = {}
        for k = 1, N do col[k] = {} end
        -- x e hx = os ultimos meses e os proximos; cada conta escreve os proximos por cima dos da anterior
        local x: { number }, hx: { number } = {}, {}
        for k = ym - 10, ym do x[k] = mes(k) end
        hx[ym] = O.calor(ym)
        local antes = -99
        for k = ym - 9, ym do if x[k] > 1.2 then antes = k end end
        local a, b = {}, {}
        acasos(a, 100000 + ym * 2, 1, CONTAS * N)
        acasos(b, 100001 + ym * 2, 1, CONTAS * N)
        for c = 1, CONTAS do
            if fixo then
                for k = 1, N do x[ym + k] = mes(ym + k) + a[(c - 1) * N + k] * 0.035 * k end
            else
                rodar(x, hx, ym + 1, ym + N, a, b, (c - 1) * N - ym, antes)
            end
            for k = 1, N do col[k][c] = x[ym + k] end
            -- o pico do inverno: novembro a fevereiro, em medias de tres meses
            local pico = 0
            for k = dez - 1, dez + 1 do
                if k + 1 - ym <= N then
                    local v = (x[k - 1] + x[k] + x[k + 1]) / 3
                    if abs(v) > abs(pico) then pico = v end
                end
            end
            p.chance[de_pico(pico)] += 1 / CONTAS
            local quentes, frios = 0, 0
            for k = ym + 1, ym + 6 do
                local v = (x[k - 1] + x[k] + x[k + 1]) / 3
                if v >= LIM then quentes += 1 elseif v <= -LIM then frios += 1 end
            end
            if quentes >= 3 then p.logo_nino += 1 / CONTAS end
            if frios >= 3 then p.logo_nina += 1 / CONTAS end
        end
        for k = 1, N do
            local l = col[k]
            table.sort(l)
            local soma = 0
            for _, v in ipairs(l) do soma += v end
            p.media[k], p.baixo[k], p.alto[k] = soma / CONTAS, l[max(1, floor(CONTAS * 0.1))], l[floor(CONTAS * 0.9)]
        end
        previsoes[ym] = p
        return p
    end
    -- em que pe estamos: { caso, t, sobe, fase, forca, episodio, previsao }
    --   fase: "vigia" (pode comecar), "crescendo", "auge", "perdendo" ou nil (neutro, sem nada a vista)
    function O.estado(ym: number): any
        local c, e = caso(ym)
        local p = O.previsao(ym)
        local t = indice(ym)
        local r: any = { caso = c, t = t, episodio = e, previsao = p, ym = ym, sobe = p.media[2] - mes(ym) }
        if e then
            local a = abs(t)
            r.forca = if c == "super_nino" or c == "super_nina" then "super" elseif a >= 1.45 then "forte" elseif a >= 0.95 then "moderado" else "fraco"
            r.fase = if ym <= e.em - 2 then "crescendo" elseif ym <= e.em + 1 then "auge" else "perdendo"
        elseif p.logo_nino >= 0.5 then
            r.fase, r.vem = "vigia", "nino"
        elseif p.logo_nina >= 0.5 then
            r.fase, r.vem = "vigia", "nina"
        end
        return r
    end
    -- o ultimo super El Nino (ou super La Nina) antes do que estiver acontecendo agora: ano em que comecou o inverno e o pico
    function O.ultimo(ym: number, qual: string): (number?, number?)
        if fixo then return nil end
        local lado = if qual == "super_nina" then -1 else 1
        local k = ym
        local agora_ = episodio(ym)
        if agora_ then k = agora_.ini - 1 end
        while k > INICIO + 12 do
            local e = episodio(k)
            if e then
                if e.lado == lado and e.em <= ym and de_pico(e.pico) == qual then return floor((e.em + 3) / 12) - (if (e.em + 3) % 12 >= 9 then 0 else 1), e.pico end
                k = e.ini - 1
            else
                k -= 1
            end
        end
        return nil
    end

    -- ---------------------------------------------------------------- qual historia este mundo segue
    -- quem ja jogava continua no mesmo caso que o celular mostrava: procura a primeira historia que bate com ele
    function O.escolher(ym: number, quer: string?): number
        for v = 0, 24 do -- (uns 2.000 passos cada; quase sempre acha nas 4 primeiras)
            O.seguir(v)
            if quer == nil then return v end
            local c = caso(ym)
            if c == quer then return v end
        end
        O.seguir(0)
        return 0
    end
    function O.seguir(v: number)
        fio, ts, hs, ate, quente = v, {}, {}, INICIO - 1, -99
        episodios, previsoes = {}, {}
    end
    function O.fio(): number return fio end
    O.forcado = fixo ~= nil
    return O
end
-- De onde vieram os numeros (lidos em dezembro de 2026):
--  * o indice de cada mes desde 1950: NOAA, https://www.cpc.ncep.noaa.gov/products/analysis_monitoring/enso/oni/v6/index.php
--  * por que o mar esquenta e esfria sozinho: NOAA, https://climate.gov/news-features/blogs/enso/rise-el-ni%C3%B1o-and-la-ni%C3%B1a
--  * o que muda na Florida: NWS Melbourne, https://www.weather.gov/mlb/enso_florida_storminess (tempestades de inverno, frentes secas da La Nina),
--    https://www.weather.gov/mlb/enso_florida_rainfall (chuva) e https://www.weather.gov/mlb/enso_florida_severe (tornados);
--    NWS Tampa Bay, https://www.weather.gov/tbw/ENSOWinter
--  * furacoes: AOML, https://www.aoml.noaa.gov/how-does-el-nino-impact-atlantic-hurricane-season/, e FSU, https://climatecenter.fsu.edu/topics/tropical-weather
--  * o inverno e as queimadas de 1998: https://weather.gov/mfl/1998_groundhog_tor
