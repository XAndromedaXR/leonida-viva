-- Leonida Viva: as contas da economia (24/12/2026). So numeros: nao chama nada do jogo.
--   local Eco = require("leonida_contas")(T)
--   Eco.ler(B.E, chave_da_festa, folga)      -- em que dia estamos
--   Eco.hoje()                               -- tudo do dia: gasolina, mercado, emprego, turismo, aluguel, bolsa...
--   Eco.gasolina(n), Eco.posto(n, nome), Eco.bolsa(n, hora), Eco.noticias(n)     -- qualquer dia, passado ou futuro
--   Eco.furacoes = { dia, ... }              -- os dias em que um furacao bateu (quem usa guarda)
-- Cada partida tem a sua economia (o sal do tempo entra na conta) e ela e sempre a mesma para o mesmo dia.
-- O que mexe com os preços: a fase da economia (anos bons e ruins), a epoca do ano, o dia da semana, a temporada de
-- turistas, os feriados e os furacoes, como na Florida.
return function(T: any): any
    local floor, sin, cos, exp, min, max, abs, pi = math.floor, math.sin, math.cos, math.exp, math.min, math.max, math.abs, math.pi
    local function clamp(v: number, a: number, b: number): number return if v < a then a elseif v > b then b else v end
    local Eco: any = { furacoes = {} }
    local base: any = { num = 0, ano = 2026, doy = 1, sem = 4, sal = 1, hf = 12, falta_h = 999, chave = "", folga = false }
    Eco.base = base
    local ANTES = { 0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334 }
    function Eco.ler(E: any, chave: string?, folga: boolean?)
        base.num, base.ano, base.sal = tonumber(E.num) or 0, tonumber(E.ano) or 2026, tonumber(E.sal) or 1
        base.mes, base.dia = clamp(tonumber(E.mes) or 1, 1, 12), tonumber(E.dia) or 1
        base.doy = ANTES[base.mes] + base.dia
        base.sem = tonumber(E.semana) or 1
        base.hf = tonumber(E.hf) or 12
        base.falta_h = tonumber(E.falta_furacao) or 999
        base.sem_luz = E.sem_luz == true
        base.chave, base.folga = chave or "", folga == true
    end

    -- ---------------------------------------------------------------- sorte de cada dia (a mesma conta do tempo)
    local function sorte(dia: number, k: number): number -- (a multiplicacao de 32 bits vai escrita aqui mesmo: e a conta mais usada do mod, e cada funcao chamada pesa)
        local h = (dia * 374761393 + k * 668265263 + base.sal * 1442695041) % 4294967296
        h = bit32.bxor(h, bit32.rshift(h, 15))
        h = ((floor(h / 65536) * 2246822519 % 65536) * 65536 + (h % 65536) * 2246822519) % 4294967296
        h = bit32.bxor(h, bit32.rshift(h, 13))
        h = ((floor(h / 65536) * 3266489917 % 65536) * 65536 + (h % 65536) * 3266489917) % 4294967296
        return bit32.bxor(h, bit32.rshift(h, 16)) / 4294967296
    end
    local function onda(x: number, k: number, periodo: number): number -- sobe e desce devagar, de -1 a 1
        local i = floor(x / periodo)
        local f = x / periodo - i
        f = f * f * (3 - 2 * f)
        return (sorte(i, k) * (1 - f) + sorte(i + 1, k) * f) * 2 - 1
    end
    local function ano(n: number): number return base.ano + (base.doy - 1 + n - base.num) / 365.25 end
    local function dia_do_ano(n: number): number return (base.doy - 1 + n - base.num) % 365.25 + 1 end
    local function semana(n: number): number return (base.sem + n - base.num) % 7 end -- 0 = domingo
    local function bissexto(a: number): number return if a % 4 == 0 and (a % 100 ~= 0 or a % 400 == 0) then 1 else 0 end
    local function data(n: number): (number, number, number) -- mes, dia e ano de qualquer dia
        if n == base.num then return base.mes, base.dia, base.ano end
        local a = base.ano
        local d = base.doy + (if base.mes > 2 then bissexto(a) else 0) + n - base.num
        while d < 1 do a -= 1; d += 365 + bissexto(a) end
        while d > 365 + bissexto(a) do d -= 365 + bissexto(a); a += 1 end
        for m = 12, 1, -1 do
            local ini = ANTES[m] + (if m > 2 then bissexto(a) else 0)
            if d > ini then return m, d - ini, a end
        end
        return 1, 1, a
    end
    Eco.data, Eco.semana = data, semana

    -- ---------------------------------------------------------------- o pano de fundo
    local function ciclo(n: number): number -- anos bons (1) e ruins (-1), em ciclos de uns nove anos
        return clamp(0.68 * sin(2 * pi * (ano(n) / 9.2 + sorte(0, 811))) + 0.42 * onda(n, 812, 420), -1, 1)
    end
    local function nivel(n: number): number return exp(0.027 * (ano(n) - 2026)) * (1 + 0.013 * onda(n, 813, 260)) end -- custo de vida desde 2026
    local function inflacao(n: number): number return clamp((nivel(n) / nivel(n - 365) - 1) * 100 + 0.8 * ciclo(n - 120), -0.8, 9) end
    local TURISMO = { 0.90, 0.95, 1.0, 0.86, 0.66, 0.62, 0.68, 0.54, 0.36, 0.46, 0.66, 0.84 }
    local function furacao(n: number): number -- dias desde o ultimo furacao (negativo = vem ai); 999 = nenhum
        local d = 999
        for _, f in ipairs(Eco.furacoes) do local k = n - f; if k >= -1 and k < d then d = k end end
        if n == base.num and base.falta_h < 110 and -base.falta_h / 24 < d then d = -base.falta_h / 24 end
        return d
    end
    local function turismo(n: number): number
        local m = (dia_do_ano(n) - 1) / 365.25 * 12 - 0.5
        local i = floor(m)
        local v = TURISMO[i % 12 + 1] * (1 - (m - i)) + TURISMO[(i + 1) % 12 + 1] * (m - i)
        local s, f = semana(n), furacao(n)
        if s == 6 or s == 0 or s == 5 then v += 0.05 end
        if f < 0 then v *= 0.45 elseif f < 21 then v *= 0.35 + 0.65 * f / 21 end
        return clamp(v + 0.07 * ciclo(n) + 0.03 * onda(n, 814, 9), 0.05, 1)
    end
    Eco.ciclo, Eco.turismo, Eco.nivel = ciclo, turismo, nivel

    -- ---------------------------------------------------------------- gasolina ($ por galao)
    -- na Florida o preço da um salto na terça e vai caindo ate a segunda seguinte
    local SERROTE = { [0] = -0.02, -0.05, 0.13, 0.11, 0.08, 0.05, 0.02 }
    local function gasolina(n: number): number
        local p = 3.08 * nivel(n) ^ 0.6 + 0.2 * ciclo(n) + 0.13 * cos(2 * pi * (dia_do_ano(n) - 172) / 365.25) + 0.3 * onda(n, 821, 44) + 0.14 * onda(n, 822, 11) + SERROTE[semana(n)]
        local f = furacao(n)
        if f < 0 then p += 0.05 * (5 + f) elseif f < 20 then p += 0.34 * (1 - f / 20) end
        return max(1.9, floor(p * 100 + 0.5) / 100)
    end
    Eco.gasolina = gasolina
    local function codigo(s: string): number local h = 7; for i = 1, #s do h = (h * 31 + string.byte(s, i)) % 1000003 end; return h end
    function Eco.posto(n: number, nome: string): number -- cada posto cobra um pouco diferente
        return max(1.9, floor((gasolina(n) + (sorte(codigo(nome), 823) - 0.45) * 0.34) * 100 + 0.5) / 100)
    end
    function Eco.recarga(n: number): number return floor((0.41 * nivel(n) + 0.02 * onda(n, 824, 60)) * 100 + 0.5) / 100 end -- eletrico, por kWh

    -- ---------------------------------------------------------------- mercado
    local function gripe(n: number): number -- gripe aviaria: alguns invernos o ovo dispara
        local a = ano(n) + 0.45
        local safra = floor(a)
        local forca = sorte(safra, 831)
        if forca < 0.62 then return 0 end
        local d = (a - safra - 0.62 - 0.1 * sorte(safra, 832)) * 365 -- dias desde o pico (fim do inverno)
        return max(0, 1 - abs(d) / 85) * (0.5 + 1.6 * (forca - 0.62))
    end
    local function geada(n: number): number -- frio nas laranjas de Ambrosia: suco mais caro ate o verao
        local a = floor(ano(n))
        if sorte(a, 833) > 0.3 then return 0 end
        local d = dia_do_ano(n) - 28
        return if d < 0 or d > 170 then 0 else 0.3 * (1 - d / 170)
    end
    local ITENS = { -- chave, nome, preço de 2026, quanto falta quando vem furacao (os preços da loja do proprio jogo servem de base)
        { "agua", "Água (24 garrafas)", "Water (24-pack)", 5.99, 1.0 }, { "gelo", "Gelo (saco)", "Ice (bag)", 3.49, 0.9 }, { "pao", "Pão de forma", "Loaf of bread", 3.19, 0.9 }, { "leite", "Leite (galão)", "Milk (gallon)", 4.09, 0.6 },
        { "ovos", "Ovos (dúzia)", "Eggs (dozen)", 3.49, 0.5 }, { "cafe", "Café moído", "Ground coffee", 6.79, 0.2 }, { "laranja", "Suco de laranja", "Orange juice", 4.39, 0.3 }, { "carne", "Carne moída (libra)", "Ground beef (lb)", 6.09, 0.5 },
        { "cerveja", "Cerveja (6 latas)", "Beer (6-pack)", 14.99, 0.3 }, { "pilha", "Pilhas (8)", "Batteries (8-pack)", 10.99, 1.0 },
    }
    local function preco(i: number, n: number): number
        local t = ITENS[i]
        local p = t[4] * nivel(n) * (1 + 0.045 * onda(n, 840 + i, 24) + 0.02 * onda(n, 860 + i, 6))
        if t[1] == "ovos" then p *= 1 + gripe(n) elseif t[1] == "laranja" then p *= 1 + geada(n) elseif t[1] == "carne" then p *= 1 + 0.07 * max(0, cos(2 * pi * (dia_do_ano(n) - 175) / 365.25)) end
        return floor(p * 10 + 0.5) / 10 - 0.01
    end
    local function falta(n: number): number -- 0 = prateleira cheia; 1 = vazia
        local f = furacao(n)
        if f >= 7 then return 0 elseif f >= 0 then return 0.85 * (1 - f / 7) end
        return clamp((4 + f) / 3.6, 0, 0.92)
    end
    Eco.falta = falta
    function Eco.mercado(n: number): { any }
        local l, v = {}, falta(n)
        for i, t in ipairs(ITENS) do
            local p, q = preco(i, n), preco(i, n - 30)
            table.insert(l, { chave = t[1], nome = T(t[2], t[3]), preco = p, var = p / q - 1, falta = v * t[5] > 0.55 })
        end
        return l
    end

    -- ---------------------------------------------------------------- emprego, salario, casa e hotel
    local function desemprego(n: number): number
        local p = 3.7 - 1.7 * ciclo(n - 60) + 0.7 * (0.68 - turismo(n)) + 0.12 * onda(n, 871, 33)
        local f = furacao(n)
        if f > 2 and f < 80 then p += 1.3 * (1 - f / 80) end
        return clamp(floor(p * 10 + 0.5) / 10, 1.9, 11)
    end
    Eco.desemprego = desemprego
    local function salario_minimo(n: number): number -- por hora: 14 ate setembro de 2026, 15 depois, e segue o custo de vida
        local a = ano(n)
        return if a < 2026.745 then 14 else floor(15 * max(1, exp(0.027 * floor(a - 2026.745))) * 4 + 0.5) / 4
    end
    local function aluguel(n: number): number return floor(2140 * nivel(n) ^ 1.15 * (1 + 0.05 * ciclo(n - 90) + 0.01 * onda(n, 872, 40)) / 5 + 0.5) * 5 end
    local function hotel(n: number): number
        local m, d = data(n)
        local p = (92 + 205 * turismo(n) ^ 1.4) * nivel(n)
        if (m == 12 and d >= 27) or (m == 1 and d <= 2) then p *= 1.6 elseif m == 3 then p *= 1.12 end
        return floor(p + 0.5)
    end
    local function seguro_da_casa(n: number): number -- por ano; sobe depois de cada furacao
        local k = 1
        for _, f in ipairs(Eco.furacoes) do if n - f > 1 and n - f < 420 then k += 0.09 end end
        return floor(4900 * nivel(n) ^ 1.3 * k / 10 + 0.5) * 10
    end
    local function pagamento(n: number): boolean return semana(n) == 5 and floor((n + base.sal % 2 * 7) / 7) % 2 == 0 end -- sexta sim, sexta nao
    Eco.pagamento = pagamento
    function Eco.dias_para_pagamento(n: number): number for k = 0, 14 do if pagamento(n + k) then return k end end; return 0 end

    -- ---------------------------------------------------------------- lojas: liquidacao e movimento
    local function liquidacao(n: number, chave: string): (number, string?)
        local m, d = data(n)
        if chave == "black_friday" then return 0.4, T("Black Friday: até 40% de desconto", "Black Friday: up to 40% off") end
        if (m == 12 and d >= 26) or (m == 1 and d <= 4) then return 0.3, T("Queima de estoque de fim de ano: 30%", "Year-end clearance: 30% off") end
        if chave == "memorial" or chave == "quatro" or chave == "trabalho" then return 0.2, T("Promoção de feriado: 20%", "Holiday sale: 20% off") end
        if m == 8 and d <= 14 then return 0.12, T("Volta às aulas: material e roupa sem imposto", "Back to school: tax-free supplies and clothes") end
        if sorte(floor(n / 7), 881) < 0.16 then return 0.15, T("Promoção da semana no centro: 15%", "Downtown weekly sale: 15% off") end
        return 0, nil
    end
    local function compras(n: number, chave: string): number -- vontade de ir as lojas hoje (1 = dia comum)
        local v = 1 + 0.18 * ciclo(n) + 0.25 * (turismo(n) - 0.6)
        local s, f = semana(n), furacao(n)
        if s == 6 then v += 0.25 elseif s == 0 then v += 0.12 end
        if pagamento(n) or pagamento(n - 1) then v += 0.45 end
        v += liquidacao(n, chave) * 1.6
        local m, d = data(n)
        if m == 12 and d < 25 then v += 0.15 + 0.4 * max(0, (d - 10) / 14) end
        if f < 0 and f > -3.2 then v += 1.1 * (1 + f / 3.2) + 0.3 elseif f >= 0 and f < 2 then v *= 0.35 end
        return clamp(v, 0.3, 2.6)
    end
    Eco.compras = compras

    -- ---------------------------------------------------------------- bolsa (empresas do proprio jogo)
    local EMPRESAS = { -- nome, preço, quanto segue a economia, a gasolina, os turistas e o que um furacao faz
        { "Alpha Gas", 68.4, 0.10, 0.55, 0.05, 0.03 }, { "eCola", 52.1, 0.06, 0, 0.10, -0.02 }, { "Vapid", 31.7, 0.30, -0.25, 0, 0.05 },
        { "Sahara", 142.3, 0.22, -0.08, 0, -0.01 }, { "GoPostal", 24.9, 0.14, -0.12, 0, -0.05 }, { "Weazel", 44.6, 0.12, 0, 0.04, 0.04 },
    }
    local function pregao(n: number): number local s = semana(n); return if s == 6 then n - 1 elseif s == 0 then n - 2 else n end
    local function acao(i: number, n: number): number
        local e = EMPRESAS[i]
        local f = furacao(n)
        local x = 0.05 * (ano(n) - 2026) + e[3] * ciclo(n + 40) + e[4] * (gasolina(n) - SERROTE[semana(n)] - 3.1) * 0.6 + e[5] * (turismo(n) - 0.6) + 0.11 * onda(n, 900 + i, 75) + 0.045 * onda(n, 920 + i, 13) + 0.017 * onda(n, 940 + i, 2.3)
        if f >= -2 and f < 25 then x += e[6] * (1 - max(0, f) / 25) end
        local m = data(n)
        if e[1] == "Sahara" and (m == 11 or m == 12) then x += 0.05 end
        return e[2] * exp(x)
    end
    function Eco.bolsa(n: number, hf: number): any
        local h = pregao(n)
        local fechada = h ~= n or base.folga and n == base.num
        local antes = pregao(h - 1)
        local k = if fechada or hf >= 16 then 1 elseif hf < 9.5 then 0 else (hf - 9.5) / 6.5 -- ao longo do pregao
        local l, soma, soma0 = {}, 0, 0
        for i, e in ipairs(EMPRESAS) do
            local a, b = acao(i, antes), acao(i, h)
            local p = a + (b - a) * k
            if k > 0 and k < 1 then p *= 1 + 0.004 * onda(n * 24 + hf, 960 + i, 0.7) * sin(pi * k) end
            table.insert(l, { nome = e[1], preco = floor(p * 100 + 0.5) / 100, var = p / a - 1 })
            soma += p / e[2]; soma0 += a / e[2]
        end
        return { lista = l, indice = floor(soma / #EMPRESAS * 4200 + 0.5), var = soma / soma0 - 1, aberta = not fechada and hf >= 9.5 and hf < 16 }
    end

    -- ---------------------------------------------------------------- tudo do dia
    function Eco.hoje(): any
        local n, chave = base.num, base.chave
        local g = gasolina(n)
        local liq, liq_nome = liquidacao(n, chave)
        local hist = {}
        for k = 29, 0, -1 do table.insert(hist, gasolina(n - k)) end
        return { num = n, gasolina = g, gasolina_var = g / gasolina(n - 7) - 1, gasolina_mes = g / gasolina(n - 30) - 1, hist_gas = hist, recarga = Eco.recarga(n), mercado = Eco.mercado(n), falta = falta(n), desemprego = desemprego(n),
            desemprego_antes = desemprego(n - 30), salario = salario_minimo(n), aluguel = aluguel(n), aluguel_var = aluguel(n) / aluguel(n - 365) - 1, hotel = hotel(n), seguro = seguro_da_casa(n), inflacao = floor(inflacao(n) * 10 + 0.5) / 10, turismo = turismo(n), ciclo = ciclo(n),
            falas = Eco.falas(n), pagamento = pagamento(n), falta_pagamento = Eco.dias_para_pagamento(n), compras = compras(n, chave), liquidacao = liq, liquidacao_nome = liq_nome or "", bolsa = Eco.bolsa(n, base.hf), caranguejo = Eco.temporada(n) }
    end
    function Eco.temporada(n: number): string -- pesca da Florida: caranguejo-de-pedra e lagosta
        local m, d = data(n)
        if (m == 10 and d >= 15) or m > 10 or m < 5 then return T("Caranguejo-de-pedra liberado até 1º de maio", "Stone crab season open until May 1") end
        if (m == 8 and d >= 6) or m == 9 or m == 10 then return T("Lagosta liberada até 31 de março", "Lobster season open until March 31") end
        return T("Caranguejo e lagosta: pesca fechada", "Crab and lobster: season closed")
    end
    local function usd(v: number, casas: number?): string -- $1,234.50 em ingles, $1.234,50 em portugues
        local int, dec = string.match(string.format("%." .. (casas or 2) .. "f", v), "^(%-?%d+)%.?(%d*)$")
        local s = int or "0"
        while true do local r, k = string.gsub(s, "^(%-?%d+)(%d%d%d)", "%1" .. T(".", ",") .. "%2"); s = r; if k == 0 then break end end
        return "$" .. s .. (if dec and dec ~= "" then T(",", ".") .. dec else "")
    end
    Eco.usd = usd
    local function pct(v: number): string local s = string.format("%.1f", abs(v) * 100); return (if T("a", "b") == "a" then (string.gsub(s, "%.", ",")) else s) .. "%" end
    Eco.pct = pct

    -- o que o povo comenta na rua sobre dinheiro: { portugues, ingles, peso }
    function Eco.falas(n: number): { any }
        local l = {}
        local function f_(p: number, pt: string, en: string) table.insert(l, { pt, en, p }) end
        local g, v = gasolina(n), gasolina(n) / gasolina(n - 7) - 1
        if v > 0.04 then f_(2.5, "A gasolina subiu de novo: " .. usd(g) .. " o galão.", "Gas went up again: " .. usd(g) .. " a gallon.") elseif v < -0.045 then f_(1.5, "A gasolina baixou. Vou encher o tanque hoje.", "Gas is down. Filling up today.") end
        if g > 3.75 then f_(1.5, "Encher o tanque tá custando os olhos da cara.", "Filling the tank costs an arm and a leg.") end
        if gripe(n) > 0.35 then f_(2, usd(preco(5, n)) .. " por uma dúzia de ovos! Eu, hein.", usd(preco(5, n)) .. " for a dozen eggs! No way.") end
        local t = turismo(n)
        if t > 0.88 then f_(2, "É turista pra todo lado. Não acho nem vaga pra estacionar.", "Tourists everywhere. Can't even find parking.") elseif t < 0.42 then f_(1.5, "Nessa época a cidade fica só pra gente. Uma beleza.", "This time of year we get the city to ourselves. Lovely.") end
        local d = desemprego(n)
        if d > 4.5 then f_(1.6, "Mandaram meu primo embora essa semana.", "My cousin got laid off this week.") elseif d < 2.7 then f_(1.2, "Tão contratando em tudo que é canto.", "They're hiring everywhere.") end
        f_(0.9, "Meu aluguel foi pra " .. usd(aluguel(n), 0) .. ". Assim não dá.", "My rent went up to " .. usd(aluguel(n), 0) .. ". This is crazy.")
        local m, dd = data(n)
        if m == 8 then f_(1, "Sábado eu vou mergulhar atrás de lagosta.", "Diving for lobster this Saturday.") elseif m == 10 and dd >= 15 or m == 11 then f_(1, "Já tem caranguejo-de-pedra fresco na marina.", "Fresh stone crab at the marina already.") end
        local dias = Eco.dias_para_pagamento(n)
        if dias == 1 or dias == 2 then f_(1.6, "Tô contando moeda até o pagamento.", "Counting pennies till payday.") end
        return l
    end
    -- as noticias de dinheiro de um dia qualquer: { chave, titulo, texto, peso }
    function Eco.noticias(n: number): { any }
        local l = {}
        local function n_(chave: string, peso: number, tp: string, te: string, cp: string, ce: string) table.insert(l, { chave = chave, titulo = T(tp, te), texto = T(cp, ce), peso = peso }) end
        local m, d = data(n)
        local g, v = gasolina(n), gasolina(n) / gasolina(n - 7) - 1
        local va = gasolina(n - 1) / gasolina(n - 8) - 1
        if v > 0.05 and va <= 0.05 then
            n_("gasolina", 3, "Gasolina sobe " .. pct(v) .. " em uma semana", "Gas jumps " .. pct(v) .. " in a week", "A média no estado chegou a " .. usd(g) .. " o galão. Vale procurar: a diferença entre um posto e outro passa de 20 centavos.",
                "The state average hit " .. usd(g) .. " a gallon. Shop around: prices vary by more than 20 cents between stations.")
        elseif v < -0.05 and va >= -0.05 then
            n_("gasolina", 2, "Gasolina cai " .. pct(v) .. " e alivia o bolso", "Gas drops " .. pct(v) .. ", drivers get a break", "O galão está saindo por " .. usd(g) .. " em média.", "A gallon now averages " .. usd(g) .. ".")
        end
        local ov = gripe(n)
        if ov > 0.35 and gripe(n - 1) <= 0.35 then
            n_("ovos", 3, "Dúzia de ovos já custa " .. usd(preco(5, n)), "A dozen eggs now costs " .. usd(preco(5, n)), "A gripe aviária derrubou a produção. Tem mercado limitando duas caixas por pessoa.", "Bird flu has cut supply. Some stores are limiting shoppers to two cartons.")
        end
        if geada(n) > 0 and geada(n - 1) == 0 then n_("laranja", 2, "Geada castiga os laranjais", "Freeze hits the orange groves", "O suco de laranja deve ficar mais caro até o verão.", "Orange juice is expected to stay pricey until summer.") end
        if semana(n) == 5 and d <= 7 then
            local a, b = desemprego(n), desemprego(n - 28)
            local sobe = a > b + 0.05
            n_("emprego", 3, (if sobe then "Desemprego sobe para " elseif a < b - 0.05 then "Desemprego cai para " else "Desemprego fica em ") .. pct(a / 100), (if sobe then "Unemployment rises to " elseif a < b - 0.05 then "Unemployment falls to " else "Unemployment holds at ") .. pct(a / 100),
                if sobe then "Hotéis e restaurantes foram os que mais cortaram vagas no mês." else "Construção e turismo puxaram as contratações do mês.", if sobe then "Hotels and restaurants cut the most jobs this month." else "Construction and tourism led hiring this month.")
        end
        if d == 12 then n_("aluguel", 2, "Aluguel médio chega a " .. usd(aluguel(n), 0), "Average rent reaches " .. usd(aluguel(n), 0), "É " .. pct(aluguel(n) / aluguel(n - 365) - 1) .. " a mais que há um ano para um apartamento de um quarto.", "That's " .. pct(aluguel(n) / aluguel(n - 365) - 1) .. " more than a year ago for a one-bedroom.") end
        if m == 12 and d == 2 then n_("turismo", 3, "Começa a alta temporada", "High season begins", "Os turistas do norte estão chegando. A diária média já passa de " .. usd(hotel(n), 0) .. ".", "Snowbirds are arriving. The average hotel night is already over " .. usd(hotel(n), 0) .. ".")
        elseif m == 3 and d == 3 then n_("turismo", 3, "Hotéis cheios para o spring break", "Hotels fill up for spring break", "Quase não há quarto na praia. Diária média: " .. usd(hotel(n), 0) .. ".", "Hardly a room left on the beach. Average night: " .. usd(hotel(n), 0) .. ".")
        elseif m == 9 and d == 5 then n_("turismo", 2, "Setembro vazio: hotéis baixam o preço", "Slow September: hotels cut rates", "Diária média cai para " .. usd(hotel(n), 0) .. ", a mais barata do ano.", "The average night falls to " .. usd(hotel(n), 0) .. ", the cheapest of the year.")
        elseif m == 10 and d == 15 then n_("pesca", 2, "Abre a temporada do caranguejo-de-pedra", "Stone crab season opens", "Os barcos saíram de madrugada. Só se tira uma garra, e o bicho volta para o mar.", "Boats left before dawn. Only one claw is taken and the crab goes back to the sea.")
        elseif m == 8 and d == 6 then n_("pesca", 2, "Começa a temporada da lagosta", "Lobster season begins", "Mergulhadores lotaram as marinas desde cedo.", "Divers packed the marinas from early morning.")
        elseif m == 10 and d == 3 then n_("cana", 1, "Ambrosia começa a moer a cana", "Ambrosia starts crushing sugar cane", "A safra vai até março. Dá para ver a fumaça da queima de longe.", "The harvest runs until March. You can see the smoke from miles away.")
        elseif m == 9 and d == 30 then n_("salario", 2, "Salário mínimo passa a " .. usd(salario_minimo(n + 2)) .. " a hora", "Minimum wage goes to " .. usd(salario_minimo(n + 2)) .. " an hour", "O novo valor já vale para quem trabalha em loja, hotel e cozinha.", "The new rate covers retail, hotel and kitchen workers.") end
        local f = furacao(n)
        if n == base.num and falta(n) > 0.3 and f < 0 then
            n_("falta", 5, "Corrida aos mercados antes do furacão", "Run on stores ahead of the hurricane", "Água, pão e pilhas estão sumindo das prateleiras. As filas nos postos dobram o quarteirão.", "Water, bread and batteries are flying off the shelves. Gas lines wrap around the block.")
        elseif f >= 2 and f < 3 then n_("seguro", 3, "Seguro da casa deve subir depois do furacão", "Home insurance set to rise after the hurricane", "A conta média já é de " .. usd(seguro_da_casa(n), 0) .. " por ano.", "The average bill is already " .. usd(seguro_da_casa(n), 0) .. " a year.") end
        if semana(n) >= 1 and semana(n) <= 5 then
            local melhor, vm = nil, 0.024
            for i, e in ipairs(EMPRESAS) do local x = acao(i, n) / acao(i, pregao(n - 1)) - 1; if abs(x) > vm then melhor, vm = { e[1], x }, abs(x) end end
            if melhor then
                local s = melhor[2] > 0
                n_("bolsa", 1, melhor[1] .. (if s then " sobe " else " cai ") .. pct(melhor[2]) .. " na bolsa", melhor[1] .. (if s then " gains " else " drops ") .. pct(melhor[2]), (if s then "Foi a ação que mais subiu no pregão. " else "Foi a maior queda do pregão. ") .. "O índice das empresas de Leonida foi a " .. string.gsub(usd(Eco.bolsa(n, 17).indice, 0), "^%$", "") .. " pontos.", (if s then "It was the day's biggest gainer. " else "It was the day's biggest loser. ") .. "The Leonida index closed at " .. string.gsub(usd(Eco.bolsa(n, 17).indice, 0), "^%$", "") .. " points.")
            end
        end
        table.sort(l, function(a: any, b: any) return a.peso > b.peso end)
        return l
    end
    return Eco
end
