-- Leonida Viva: previsao do tempo de verdade (24/12/2026). Carregado pelo script principal.
--  * O tempo de cada dia e um ROTEIRO calculado da data do jogo: dia de sol, pancadas de verao, dia
--    chuvoso, frente fria (o vento gira para o norte e a temperatura cai), furacao... O ceu do jogo
--    segue o roteiro, e o app Tempo mostra esse mesmo roteiro com o erro de uma previsao de verdade:
--    quase nenhum amanha, bem maior daqui a 6 dias.
--  * Furacao aparece na previsao 5 dias antes (e pode desviar para o mar); tem olho, e o vento volta
--    do outro lado depois dele.
--  * Nascer e por do sol, lua (fase real da data), mare de 12 h 25 min, ondas, bandeira da praia,
--    movimento na areia, indice UV, pesca, direcao e rajadas do vento, alertas em vigor.
--  * O ano segue o oceano Pacifico (leonida_pacifico.luau, simulado mes a mes): ano neutro, El Nino, La Nina e, bem
--    raros, super El Nino e super La Nina. Eles mudam chuva, frio, frentes, tornados de inverno, furacoes, seca e mar.
--  * Entrega tudo para os outros scripts: vise.exports "leonida.tempo" (app) e "leonida.estado".
return function(ctx: any)
    local CFG, met, cal, furacao, sc, tor, nec, hud, gps = ctx.CFG, ctx.met, ctx.cal, ctx.furacao, ctx.sc, ctx.tor,
        ctx.nec, ctx.hud, ctx.gps
    local clima, vento_ctl, NORMAIS, TEMPOS, NIVEL_CEU, INGLES = ctx.clima, ctx.vento_ctl, ctx.NORMAIS, ctx.TEMPOS,
        ctx.NIVEL_CEU, ctx.INGLES
    local agora, log, avisar, nat, T, L, clamp, lerp = ctx.agora, ctx.log, ctx.avisar, ctx.nat, ctx.T, ctx.L, ctx.clamp, ctx.lerp
    local aplicar_tempo, definir_vento, mar, nivel_chuva = ctx.aplicar_tempo, ctx.definir_vento, ctx.mar, ctx.nivel_chuva
    local direcao_cardinal = ctx.direcao_cardinal
    local floor, max, min, abs, cos, sin, pi, exp = math.floor, math.max, math.min, math.abs, math.cos, math.sin, math.pi, math.exp

    local P: any = { erros = 0, campos = {}, sol = { nasce = 6.6, poe = 19.9 }, vento = 3.0, dir = 110, chuva_mm = 0.0 }

    -- ------------------------------------------------------------------ sorte fixa e calendario
    local sal = vise.storage.get("sal_clima")
    if type(sal) ~= "number" then
        sal = 1
        pcall(function() sal = floor(vise.time.now() % 999983) + 1 end)
        pcall(vise.storage.set, "sal_clima", sal)
    end
    sal = floor(sal :: number) % 1000000
    -- numero de 0 a 1 sempre igual para o mesmo dia e a mesma pergunta
    local function sorte(dia: number, k: number): number -- (a multiplicacao de 32 bits vai escrita aqui mesmo: e a conta mais usada do mod, e cada funcao chamada pesa)
        local h = (dia * 374761393 + k * 668265263 + (sal :: number) * 1442695041) % 4294967296
        h = bit32.bxor(h, bit32.rshift(h, 15))
        h = ((floor(h / 65536) * 2246822519 % 65536) * 65536 + (h % 65536) * 2246822519) % 4294967296
        h = bit32.bxor(h, bit32.rshift(h, 13))
        h = ((floor(h / 65536) * 3266489917 % 65536) * 65536 + (h % 65536) * 3266489917) % 4294967296
        return bit32.bxor(h, bit32.rshift(h, 16)) / 4294967296
    end
    P.sorte = sorte

    local DIAS_MES = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
    local function numero(a: number, m: number, d: number): number -- dias desde 1/3/0000
        local y = if m <= 2 then a - 1 else a
        local era = floor(y / 400)
        local yoe = y - era * 400
        local doy = floor((153 * ((m + 9) % 12) + 2) / 5) + d - 1
        return era * 146097 + yoe * 365 + floor(yoe / 4) - floor(yoe / 100) + doy
    end
    local function data_de(n: number): (number, number, number)
        local era = floor(n / 146097)
        local doe = n - era * 146097
        local yoe = floor((doe - floor(doe / 1460) + floor(doe / 36524) - floor(doe / 146096)) / 365)
        local doy = doe - (365 * yoe + floor(yoe / 4) - floor(yoe / 100))
        local mp = floor((5 * doy + 2) / 153)
        local m = if mp < 10 then mp + 3 else mp - 9
        return yoe + era * 400 + (if m <= 2 then 1 else 0), m, doy - floor((153 * mp + 2) / 5) + 1
    end
    -- numero do dia de hoje pelo calendario do jogo (o ano tambem vem do jogo)
    local ano, ano_em = 2026, -1e9
    function cal.numero(m: number, d: number): number
        if agora() - ano_em > 5 then
            ano_em = agora()
            local ok, a = nat("CLOCK::GET_CLOCK_YEAR", "->i32")
            if ok and type(a) == "number" and a >= 1900 and a <= 2200 then ano = a end
        end
        return numero(ano, m, d)
    end
    cal.data = data_de
    local function hoje(): number return cal.num or (730000 + cal.ano_dia) end
    -- a data do jogo so aparece com o personagem pronto; antes disso o dia ainda nao vale (e nao pode ser guardado)
    local function sem_data(): boolean return cal.num == nil and not cal.proprio end
    -- mes, dia do mes e dias no mes de qualquer dia (passado ou futuro)
    local function data(num: number): (number, number, number)
        if cal.proprio then
            local dpm = CFG.dias_por_mes
            local i = (cal.mes - 1) * dpm + (cal.dia - 1) + (num - hoje())
            return floor(i / dpm) % 12 + 1, i % dpm + 1, dpm
        end
        local _, m, d = data_de(num)
        return m, d, DIAS_MES[m]
    end
    local function dia_semana(num: number): number -- 0 = domingo
        local s = ctx.dia_semana()
        if s >= 0 then return (s + num - hoje()) % 7 end
        return (num + 3) % 7
    end

    -- ------------------------------------------------------------------ climatologia do dia
    -- frentes frias (outubro a abril): uma a cada ~5 a 8 dias
    local CHANCE_FRENTE = { 0.24, 0.24, 0.20, 0.13, 0.0, 0.0, 0.0, 0.0, 0.0, 0.09, 0.17, 0.22 }
    local FORCA_FRENTE = { 8.0, 7.5, 6.0, 4.0, 0, 0, 0, 0, 0, 3.0, 5.0, 7.0 }
    -- Cada ano tem a sua cara. El Nino (umas 3 vezes por decada): inverno mais frio e chuvoso, mais frentes e mais
    -- tornados de inverno, menos furacoes. La Nina: inverno seco e quente, mais queimadas, mais furacoes. Alem
    -- disso cada ano e um pouco mais quente ou frio, e cada mes sai mais seco ou chuvoso que a media.
    local function ano_mes(num: number): (number, number)
        if cal.proprio then
            local dpm = CFG.dias_por_mes
            local i = floor(((cal.mes - 1) * dpm + (cal.dia - 1) + (num - hoje())) / dpm)
            return 2026 + floor(i / 12), i % 12 + 1
        end
        local y, m = data_de(num)
        return y, m
    end
    -- O Pacifico de verdade: simulado mes a mes, com a mesma raridade dos ultimos 77 anos (ver leonida_pacifico.luau)
    local Pac: any = nil
    local fab_pac: any = nil
    do
        -- a escolha feita nos ajustes vale mais do que a do arquivo
        local v = vise.storage.get("cfg_pacifico")
        if type(v) == "string" then CFG.pacifico = v end
        local ok, fab = pcall(require, "leonida_pacifico")
        if ok and type(fab) == "function" then fab_pac = fab; Pac = fab(sorte, CFG.pacifico) else log("AVISO: leonida_pacifico nao carregou: " .. tostring(fab)) end
    end
    local pac_pronto = false
    local function ligar_pacifico()
        if pac_pronto or not Pac or sem_data() then return end
        pac_pronto = true
        if Pac.forcado then return end -- opcao "pacifico" escolhida no arquivo: um caso so, sempre
        local s = vise.storage.get("pacifico")
        if type(s) == "table" and type(s.v) == "number" and s.g == Pac.VERSAO then -- (g: a versao do sorteio. Com outra, o mesmo numero daria outra historia)
            Pac.seguir(clamp(floor(s.v), 0, 1000))
            return
        end
        -- primeira vez com o Pacifico simulado: continua no caso que o celular ja mostrava (o ciclo antigo, de 7 em 7 anos)
        local y, m = ano_mes(hoje())
        local safra = if m >= 7 then y else y - 1
        local b, i = floor(safra / 7), safra % 7
        local a, c = floor(sorte(b, 900) * 2), 4 + floor(sorte(b, 906) * 2)
        local quer = "neutro"
        if i == a or i == c then quer = "nino"
        elseif i == a + 1 or (i == a + 2 and sorte(b, 907) < 0.6) or (i == c + 1 and sorte(b, 908) < 0.6) then quer = "nina" end
        pcall(vise.storage.set, "pacifico", { v = Pac.escolher(y * 12 + m - 1, quer), g = Pac.VERSAO })
    end
    local function grau_pacifico(num: number): number -- graus acima (El Nino) ou abaixo (La Nina) do normal
        if not Pac then return 0 end
        local y, m = ano_mes(num)
        local _, d, nd = data(num)
        return Pac.em(y * 12 + m - 1, (d - 0.5) / nd - 0.5)
    end
    -- quanto o Pacifico manda no tempo daqui em cada mes: muito na epoca seca (novembro a abril), quase nada no verao
    local PESO_PAC = { 1, 1, 1, 0.6, 0.12, 0, 0, 0, 0, 0.25, 0.7, 0.95 }
    -- e nos furacoes, cada vez mais do comeco ao fim da temporada
    local PESO_FUR = { 1, 1, 1, 1, 0.4, 0.5, 0.6, 0.8, 1, 1.15, 1.25, 1 }
    -- a seca que vem depois de um El Nino muito forte (abril a julho): foi assim nos incendios de 1998
    local PESO_SECA = { 0, 0, 0, 0.35, 0.9, 1, 0.55, 0, 0, 0, 0, 0 }
    local PESO_ATL = { 0, 0.2, 0.6, 1, 1, 1, 0.8, 0.6, 0.4, 0.2, 0, 0 }
    -- sorteio de cada dia para chegar uma frente. Com pelo menos 3 dias entre uma e outra, da uma a cada 6 a 8 dias
    local CHANCE_BRUTA = { 0.192, 0.192, 0.172, 0.1225, 0, 0, 0, 0, 0, 0.0876, 0.153, 0.183 }
    -- poeira do Saara: levas de 2 a 4 dias, de maio a setembro (pico em junho e julho)
    local LEVA_POEIRA = { 0, 0, 0, 0, 0.025, 0.07, 0.08, 0.05, 0.015, 0, 0, 0 }
    local function poeira_dia(num: number): number
        local p = 0
        for k = 0, 3 do
            local _, m = ano_mes(num - k)
            if sorte(num - k, 950) < LEVA_POEIRA[m] then
                local dur = 2 + floor(sorte(num - k, 951) * 3)
                if k < dur then p = max(p, (0.45 + 0.55 * sorte(num - k, 952)) * (if k == 0 or k == dur - 1 then 0.6 else 1)) end
            end
        end
        return p
    end
    local SST = { 24.0, 23.8, 24.5, 25.8, 27.5, 29.0, 29.8, 30.4, 30.0, 28.6, 26.6, 25.0 }
    local normais: { [number]: any } = {}
    local planos: { [number]: any } = {}
    local ciclones: { [number]: any } = {}
    local frentes: { [number]: any } = {}
    local aceitas: { [number]: boolean } = {} -- em que dias uma frente chega mesmo
    local perto: { [number]: any } = {} -- furacoes que podem importar em cada dia
    local tardes: { [number]: number } = {} -- quanto o ceu de cada tarde mexeu no calor
    local secas: { [number]: number } = {} -- quanto o mato secou ate cada dia
    local guardados = 0
    local assinatura, arrumou = "", 0 -- (arrumou: quantas vezes a previsao inteira foi refeita; os dados do app sabem por aqui que envelheceram)
    local function conferir_cache()
        ligar_pacifico()
        local a = tostring(cal.proprio) .. tostring(CFG.furacoes) .. tostring(pac_pronto) .. tostring(if cal.proprio then cal.mes * 100 + cal.dia - hoje() else 0)
        if a ~= assinatura or guardados > 700 then
            assinatura, guardados, arrumou = a, 0, arrumou + 1
            normais, planos, ciclones, frentes, perto, tardes, secas, aceitas = {}, {}, {}, {}, {}, {}, {}, {}
        end
    end
    -- escolher o caso na hora (pagina "Ajustes" do app Tempo): "super_nino", "nino", "neutro", "nina", "super_nina" ou nil (vida real: muda sozinho, ao longo dos anos)
    function P.trocar_pacifico(quer: string?)
        if quer then pcall(vise.storage.set, "cfg_pacifico", quer) else pcall(vise.storage.remove, "cfg_pacifico") end
        CFG.pacifico = quer or "vida_real"
        if not fab_pac then return end
        Pac, pac_pronto, assinatura = fab_pac(sorte, CFG.pacifico), false, ""
        pcall(vise.storage.remove, "pacifico_super") -- o aviso do super pode sair de novo
        log("Pacifico: " .. CFG.pacifico .. " (escolhido nos ajustes)")
    end
    -- medias do mes passando aos poucos de um mes para o outro (nada muda de repente no dia 1)
    local function normal(num: number): any
        local n = normais[num]
        if n then return n end
        local m, d, nd = data(num)
        local f = (d - 0.5) / nd - 0.5
        local v = if f >= 0 then m % 12 + 1 else (m + 10) % 12 + 1
        local a, b, k = NORMAIS[m], NORMAIS[v], abs(f)
        n = { m = m, mar = lerp(SST[m], SST[v], k) }
        for _, c in ipairs({ "max", "min", "ur", "chuva", "furacao", "severo" }) do n[c] = lerp(a[c], b[c], k) end
        -- as medias do mes ja contam os dias de frente fria: sem ela, o dia fica um pouco acima da media
        local folga = 0.75 * lerp(CHANCE_FRENTE[m] * FORCA_FRENTE[m], CHANCE_FRENTE[v] * FORCA_FRENTE[v], k)
        n.max += folga; n.min += folga
        -- o jeito deste ano e deste mes
        local y = ano_mes(num)
        local ym = y * 12 + m - 1
        local vz = ym + (if f >= 0 then 1 else -1)
        local mc, ms = lerp(sorte(ym, 903), sorte(vz, 903), k) - 0.5, lerp(sorte(ym, 904), sorte(vz, 904), k) - 0.5
        n.ano_t, n.mes_t, n.mes_c = (sorte(y, 902) - 0.5) * 1.2, mc * 2.0, ms
        n.max += n.ano_t + n.mes_t; n.min += n.ano_t + n.mes_t * 0.8
        n.chuva *= 1 + 0.6 * ms
        -- o Pacifico: g = graus acima ou abaixo do normal la; e = 1 num El Nino de moderado para forte, -1 numa La Nina assim
        local g = grau_pacifico(num)
        local e, passou, w = g / 1.35, clamp((g - 1.5) / 0.8, 0, 1), lerp(PESO_PAC[m], PESO_PAC[v], k) -- passou = quanto ja e um super El Nino
        n.graus, n.enso, n.passou, n.peso = g, e, passou, w
        if e > 0 then -- a corrente de jato desce para o Golfo do Mexico: um ciclone atras do outro no inverno
            n.max -= w * 1.2 * min(e, 1.1) -- muita nuvem: dias mais frescos
            n.min -= w * (0.6 * min(e, 1.1) - 1.0 * passou) -- no super a nuvem segura o calor da noite
            n.chuva *= 1 + w * 0.5 * e
            n.severo *= 1 + w * (0.7 * e + 1.1 * passou) -- os dois maiores El Ninos deram as duas piores epocas de tornado
        else -- La Nina: o jato sobe, as frentes passam secas e o sol manda
            n.max -= w * 1.1 * e
            n.min -= w * 0.6 * e
            n.chuva *= max(0.3, 1 + w * 0.42 * e)
            n.severo *= max(0.2, 1 + w * 0.45 * e)
        end
        if Pac then
            local ultimo = Pac.indice(y * 12 - 1) -- como foi o pico, em dezembro do ano passado
            local s = lerp(PESO_SECA[m], PESO_SECA[v], k) * clamp((ultimo - 1.4) / 0.9, 0, 1) * clamp((ultimo - g) / 1.6, 0, 1)
            n.chuva *= 1 - 0.5 * s -- depois de um El Nino muito forte a chuva some e o calor aperta
            n.max += 1.2 * s
            n.depois = s
            -- o Atlantico tropical esquenta uns 5 meses depois do Pacifico
            n.mar += 0.5 * clamp(ultimo / 2, -0.6, 1) * lerp(PESO_ATL[m], PESO_ATL[v], k) - 0.3 * w * clamp(e, -0.5, 1)
        end
        n.furacao *= clamp(exp(-(if e > 0 then 0.75 else 0.42) * e * lerp(PESO_FUR[m], PESO_FUR[v], k)), 0.2, 1.9)
        n.poeira = poeira_dia(num)
        n.chuva *= 1 - 0.6 * n.poeira -- o ar seco e empoeirado abafa as pancadas (e os furacoes)
        n.furacao *= 1 - 0.7 * n.poeira
        n.chuva = clamp(n.chuva, 0.04, 0.8)
        n.mar_hoje = n.mar + (sorte(num, 10) - 0.5) * 1.2 + (sorte(floor(num / 5), 11) - 0.5) * 0.8
        normais[num] = n
        guardados += 1
        return n
    end
    -- anomalia de temperatura com memoria: dias seguidos se parecem
    local function anomalia(num: number): number
        return (sorte(num, 1) - 0.5) * 2.0 + (sorte(num - 1, 1) - 0.5) * 1.5 + (sorte(num - 2, 1) - 0.5) * 0.9
    end

    local function frente_bruta(num: number): boolean
        local n = normal(num)
        local c = CHANCE_BRUTA[n.m]
        -- num super El Nino passa um ciclone a cada 4 dias, mais ou menos (em fevereiro de 1998 foi um a cada 3)
        return c > 0 and sorte(num, 3) < c * (1 + n.peso * (if n.enso > 0 then 0.45 * n.enso + 0.9 * n.passou else 0.1 * n.enso))
    end
    local function chega_frente(num: number): boolean -- uma frente nunca chega antes de 3 dias da anterior
        local a = aceitas[num]
        if a ~= nil then return a end
        if not frente_bruta(num) then aceitas[num] = false; return false end
        local k = num -- volta ate dois dias seguidos sem nada: dali para a frente a conta da sempre o mesmo resultado
        while num - k < 60 and (frente_bruta(k) or frente_bruta(k - 1)) do k -= 1 end
        local ultima = k - 9
        for d = k + 1, num do
            local ok = d - ultima >= 3 and frente_bruta(d)
            if ok then ultima = d end
            aceitas[d] = ok
        end
        return aceitas[num] == true
    end
    local function frente(num: number): (number?, number) -- hora em que passa, queda em graus
        local f = frentes[num]
        if f == nil then
            f = { hf = nil :: number?, amp = 0 }
            if chega_frente(num) then
                local n = normal(num)
                f.hf = 4 + floor(sorte(num, 12) * 18)
                -- no El Nino o ar que vem atras e do Pacifico, menos gelado que o do Canada
                f.amp = FORCA_FRENTE[n.m] * (0.55 + 0.9 * sorte(num, 13)) * (1 - 0.15 * n.peso * clamp(n.enso, 0, 1.5))
            end
            frentes[num] = f
            guardados += 1
        end
        return f.hf, f.amp
    end
    -- frente forte de inverno e primavera: antes dela o vento traz ar quente e umido do Golfo do Mexico
    -- (o "setor quente", de onde vem os piores tornados da Florida, muitas vezes de madrugada)
    local QUENTE = { 5.0, 4.6, 3.8, 2.6, 1.6, 1.2, 1.2, 1.2, 1.2, 1.8, 3.2, 4.6 }
    -- quanto o ar esta mais frio por causa da ultima frente (t = horas absolutas)
    local function queda(t: number): number
        local n0, q = floor(t / 24), 0
        for k = 0, 4 do
            local hf, amp = frente(n0 - k)
            if hf then
                local dt = t - ((n0 - k) * 24 + hf)
                if dt > 0 then q = max(q, amp * (1 - exp(-dt / 5)) * clamp(1 - (dt - 30) / 44, 0, 1))
                elseif dt > -18 then q = q - (if sorte(n0 - k, 4) < normal(n0 - k).severo * 2.2 then QUENTE[normal(n0 - k).m] else 1.2) * (1 + dt / 18) end -- ar quente chega antes da frente
            end
        end
        return q
    end

    -- ------------------------------------------------------------------ furacoes (planejados)
    local desde = vise.storage.get("previsao_desde")
    local function ciclone_bruto(num: number): boolean
        local n = normal(num)
        if n.furacao <= 0.0005 then return false end
        local f = clamp((n.mar_hoje - 26.5) / 2.5, 0, 1.6) / max(clamp((n.mar - 26.5) / 2.5, 0, 1.6), 0.2)
        return sorte(num, 60) < n.furacao * 1.4 * CFG.chance_furacao * f
    end
    -- { cat, t = hora absoluta da chegada, desvia = vai para o mar antes de chegar }
    local function ciclone(num: number): any
        local c = ciclones[num]
        if c ~= nil then return c end
        c = false
        if type(desde) ~= "number" or desde > hoje() then -- nada de furacao nos primeiros dias com o mod
            desde = hoje()
            pcall(vise.storage.set, "previsao_desde", desde)
        end
        if CFG.furacoes and num >= (desde :: number) + 3 and ciclone_bruto(num) then
            local livre = true
            for k = 1, 10 do if ciclone_bruto(num - k) then livre = false; break end end
            if livre then
                local r = sorte(num, 61)
                if normal(num).mar_hoje >= 30 then r = min(0.999, r + (normal(num).mar_hoje - 29.5) * 0.12) end
                r = clamp(r - 0.05 * normal(num).enso, 0, 0.999) -- na La Nina o vento la em cima atrapalha menos, e ele cresce mais
                c = { num = num, t = num * 24 + floor(sorte(num, 62) * 24), desvia = sorte(num, 63) < 0.3,
                    cat = if r < 0.40 then 1 elseif r < 0.70 then 2 elseif r < 0.88 then 3 elseif r < 0.97 then 4 else 5 }
            end
        end
        ciclones[num] = c
        guardados += 1
        return c
    end
    -- furacao que importa na hora t: ciclone, horas em relacao a chegada (negativo = antes)
    local function ciclone_em(t: number): (any, number)
        local n0 = floor(t / 24)
        local lista = perto[n0]
        if lista == nil then
            lista = {}
            for num = n0 - 4, n0 + 6 do
                local c = ciclone(num)
                if c then table.insert(lista, c) end
            end
            perto[n0] = lista
            guardados += 1
        end
        for _, c in ipairs(lista) do
            local d = t - c.t
            if c.desvia then
                if d >= -120 and d < 12 then return c, d end
            elseif d >= -120 and d < 12 + c.cat + 24 * (1.2 + c.cat * 0.35) then
                return c, d
            end
        end
        return nil, 0
    end
    P.ciclone_em = ciclone_em
    -- marola: as ondas compridas que o furacao manda na frente dele. Chegam uns tres dias antes, com sol e sem vento, e ainda duram dois dias depois
    -- (e por isso que as praias da Florida ficam de bandeira vermelha com o furacao ainda no mar, ou quando ele passa longe)
    local function marola(t: number): number
        ciclone_em(t)
        local m = 0
        for _, c in ipairs(perto[floor(t / 24)] or {}) do
            local d = t - c.t
            m = max(m, (0.9 + 0.35 * c.cat) * (if d < 0 then clamp((d + 74) / 60, 0, 1) else clamp(1 - (d - 6) / 48, 0, 1)))
        end
        return m
    end
    P.marola = marola
    local VMAX = { 38, 46, 54, 63, 74 } -- m/s sustentado por categoria (Saffir-Simpson)
    local function olho(c: any): number return floor((6 + c.cat) / 2) end -- hora do olho dentro da passagem
    local function tempo_ciclone(c: any, d: number): string?
        if c.desvia then
            if d < -26 then return nil elseif d < -14 then return "clouds" elseif d < 0 then return "overcast" end
            return if d < 4 then "rain" else "clouds"
        end
        local fim = 6 + c.cat
        if d < -24 or d >= fim + 6 then return nil end
        if d < -12 then return "clouds" elseif d < -7 then return "overcast" elseif d < -4 then return "rain"
        elseif d < -2 then return "overcast" elseif d < 0 then return "rain" end
        if d < fim then return if floor(d) == olho(c) then "clouds" else "hurricane" end
        return if d < fim + 3 then "rain" else "overcast"
    end

    -- ------------------------------------------------------------------ roteiro de 24 horas de um dia
    local MOLHADO = { drizzle = true, rain = true, thunder = true, hail = true, hurricane = true }
    P.MOLHADO = MOLHADO
    -- var 0 = o que vai acontecer; var 1 = a previsao errada daquele dia
    local function plano(num: number, var: number?): any
        local v = var or 0
        local chave = num * 2 + v
        local p = planos[chave]
        if p then return p end
        local n = normal(num)
        local function r(k: number): number return sorte(num, 100 + k + v * 200) end
        local verao = n.m >= 5 and n.m <= 10
        p = { num = num, tipo = "sol", hf = nil, amp = 0 }
        local hf, amp = frente(num)
        local severo = sorte(num, 4) < n.severo * (if hf then 2.2 else 0.8)
        local ontem = frente(num - 1)
        if v == 0 and hf then
            p.tipo, p.hf, p.amp = "frente", hf, amp
            -- La Nina: a frente passa seca, so com vento e nuvem. El Nino: ela vem com um ciclone no Golfo e chove o dia quase todo
            local x, e = r(9), n.enso * n.peso
            if x < clamp(0.12 - 0.38 * e, 0.02, 0.75) and not severo then p.jeito = "seca"
            elseif x > 1 - clamp(0.08 + 0.3 * e, 0.03, 0.6) then p.jeito = "ciclone" end
            p.agua = if p.jeito == "seca" then 0.05 elseif p.jeito == "ciclone" then 1.3 else nil
        elseif v == 0 and ontem then
            p.tipo = "limpo"
        else
            local umido = clamp((n.chuva - 0.18) / 0.42, 0, 1)
            local panc, chuv = n.chuva * lerp(0.25, 0.80, umido), n.chuva * lerp(0.45, 0.22, umido)
            local q = r(0)
            if severo and v == 0 then p.tipo = "pancadas"
            elseif q < panc then p.tipo = "pancadas"
            elseif q < panc + chuv then p.tipo = "chuvoso"
            elseif q < panc + chuv + 0.16 then p.tipo = "nublado" end
        end
        p.severo = severo and (p.tipo == "frente" or p.tipo == "pancadas")
        local H: { string } = table.create(24, "clear")
        local function pinta(a: number, b: number, c: string)
            for h = max(floor(a), 0), min(floor(b), 23) do H[h + 1] = c end
        end
        local tp = p.tipo
        pinta(7, 17, "extrasunny")
        if tp == "sol" then
            if r(1) < 0.65 then -- nuvens de bom tempo no meio do dia
                local a = 10 + floor(r(2) * 4)
                pinta(a, a + 2 + floor(r(3) * 4), "clouds")
            end
            if r(4) < 0.25 then pinta(20, 23, "clouds") end
        elseif tp == "nublado" then
            pinta(0, 23, "clouds")
            local a = 6 + floor(r(1) * 6)
            local b = a + 4 + floor(r(2) * 8)
            pinta(a, b, "overcast")
            if r(3) < 0.35 then
                local g = a + 1 + floor(r(5) * (b - a - 1))
                pinta(g, g + floor(r(6) * 2), "drizzle")
            end
        elseif tp == "chuvoso" then
            pinta(0, 23, "overcast")
            local h, k = floor(r(1) * 6), 10
            for _ = 1, 4 do
                if h > 22 then break end
                local dur, f = 1 + floor(r(k) * 3), r(k + 1)
                pinta(h, h + dur - 1, if f < 0.35 then "drizzle" elseif f < 0.8 or not verao then "rain" else "thunder")
                h += dur + 2 + floor(r(k + 2) * 5)
                k += 3
            end
            if r(7) < 0.5 then
                for i = 22, 24 do if not MOLHADO[H[i]] then H[i] = "clouds" end end
            end
        elseif tp == "pancadas" then -- o verao da Florida: manha de sol, tempestade a tarde, noite limpa
            -- com o vento comum do mar, as pancadas nascem junto da costa no fim da manha e vao para o interior com a brisa; em dia de vento fraco
            -- (uns tres em dez) elas crescem no interior e voltam para a cidade no fim da tarde
            local volta = v ~= 0 or r(12) < 0.3
            local h0 = if v ~= 0 then 13 + floor(r(1) * 5) elseif volta then 16 + floor(r(1) * 4) else 11 + floor(r(1) * 5)
            local dur = 1 + floor(r(2) * 2.4)
            pinta(min(11, h0 - 2), h0 - 2, "clouds")
            pinta(h0 - 1, h0 - 1, "overcast")
            pinta(h0, h0 + dur - 1, if r(3) < 0.75 or p.severo then "thunder" else "rain")
            pinta(h0 + dur, h0 + dur, if r(5) < 0.5 then "rain" else "drizzle")
            pinta(h0 + dur + 1, h0 + dur + 1, "overcast")
            pinta(h0 + dur + 2, h0 + dur + 3, "clouds")
            if r(6) < 0.15 then pinta(h0 + dur + 4, h0 + dur + 4, "rain"); pinta(h0 + dur + 5, 23, "clouds") end
        elseif tp == "frente" then
            local f = p.hf
            local fim = f + 5
            pinta(0, f - 4, "clouds")
            pinta(f - 3, f - 2, "overcast")
            if p.jeito == "seca" then
                pinta(f - 1, f, "overcast")
                pinta(f + 1, f + 3, "clouds")
                fim = f + 4
            elseif p.jeito == "ciclone" then -- chuva horas antes, trovoada com a frente e ceu fechado ate o ciclone ir embora
                pinta(f - 9, f - 7, "overcast")
                pinta(f - 6, f - 2, "rain")
                pinta(f - 6 + floor(r(10) * 4), f - 6 + floor(r(10) * 4), "drizzle")
                pinta(f - 1, f, if p.severo or r(11) < 0.7 then "thunder" else "rain")
                pinta(f + 1, f + 2, "rain")
                pinta(f + 3, f + 3, "drizzle")
                pinta(f + 4, f + 7, "overcast")
                pinta(f + 8, f + 10, "clouds")
                fim = f + 11
            else
                pinta(f - 1, f, if p.severo then "thunder" else "rain")
                pinta(f + 1, f + 1, "drizzle")
                pinta(f + 2, f + 2, "overcast")
                pinta(f + 3, f + 4, "clouds")
            end
            for h = fim, 23 do pinta(h, h, if h >= 7 and h <= 17 then "extrasunny" else "clear") end
        end
        -- neblina de madrugada: noites calmas de novembro a abril; nevoa no verao depois de chuva
        if (tp == "sol" or tp == "nublado") and (n.m >= 11 or n.m <= 4) and r(8) < 0.16 then
            pinta(4, 7, "fog")
            pinta(8, 8, "misty")
        elseif verao and r(8) < 0.08 then
            pinta(5, 7, "misty")
        end
        p.H = H
        -- ambiente do dia para tempo severo (cisalhamento, giro e gradiente de temperatura)
        local primavera, vv, inverno = n.m >= 3 and n.m <= 5, n.m >= 6 and n.m <= 9, n.m >= 11 or n.m <= 3
        p.lapse = (if vv then 5.8 else 6.4) + r(30) * 0.8 + (if p.severo then 1.2 else 0)
        p.shear = if vv then 5 + r(31) * 7 elseif primavera then 12 + r(31) * 12 elseif inverno then 14 + r(31) * 12 else 8 + r(31) * 8
        p.srh = if vv then 15 + r(32) * 50 elseif primavera then 60 + r(32) * 140 elseif inverno then 70 + r(32) * 130 else 30 + r(32) * 80
        if p.severo then
            p.shear += 8 + r(33) * 10
            p.srh += 80 + r(34) * 220
        end
        planos[chave] = p
        guardados += 1
        return p
    end
    P.plano = plano

    -- ------------------------------------------------------------------ sinais da estacao
    local AGUA_DO_DIA: { [string]: number } = { chuvoso = 1, frente = 0.6, pancadas = 0.55, nublado = 0.1 }
    -- mato seco: pesa a chuva dos ultimos 24 dias (0 = encharcado, 1 = pronto para pegar fogo)
    local function secura(num: number): number
        local s = secas[num]
        if s then return s end
        local agua, peso = 0, 0
        for k = 1, 24 do
            local w = exp(-k / 10)
            local p = plano(num - k)
            agua += (p.agua or AGUA_DO_DIA[p.tipo] or 0) * w
            peso += w
        end
        for k = 0, 12 do -- furacao encharca tudo por quase duas semanas
            local c = ciclone(num - k)
            if c and not c.desvia then agua += 3 end
        end
        s = clamp(1 - agua / peso * 2.5, 0, 1)
        secas[num] = s
        guardados += 1
        return s
    end
    P.secura = secura
    -- sargaco: boia do Atlantico de marco a outubro, em ondas de uma a duas semanas; ha anos bem piores que outros
    local EPOCA_ALGA = { 0, 0.05, 0.25, 0.5, 0.8, 1, 1, 0.85, 0.5, 0.25, 0.05, 0 }
    local function sargaco(num: number): number
        local y, m = ano_mes(num)
        local i, f = floor(num / 9), num / 9 % 1
        local onda = lerp(sorte(i, 960), sorte(i + 1, 960), f * f * (3 - 2 * f))
        return clamp(EPOCA_ALGA[m] * (0.5 + 0.8 * sorte(y, 905)) * (onda * 1.7 - 0.3), 0, 1)
    end
    P.sargaco = sargaco
    P.normal_teste = normal -- para a bancada de testes
    -- risco de queimada na hora: mato seco + ar seco + vento + calor da tarde
    function P.risco_fogo(): number
        local s = secura(hoje())
        if s < 0.35 or nivel_chuva() > 0.05 then return 0 end
        return clamp((s - 0.35) * 1.5 * lerp(1.25, 0.45, clamp((met.ur - 30) / 55, 0, 1)) * (0.75 + min(P.vento_medio or 3, 12) * 0.045), 0, 1)
    end
    -- quanta gente a cidade tem nesta epoca: cheia no inverno (turistas do norte) e em marco, vazia em setembro
    local MOVIMENTO = { 1.08, 1.1, 1.12, 1.04, 0.98, 1.0, 1.02, 0.96, 0.9, 0.94, 1.02, 1.1 }
    function P.movimento(): number
        local num = hoje()
        local m, d, nd = data(num)
        local f = (d - 0.5) / nd - 0.5
        return lerp(MOVIMENTO[m], MOVIMENTO[if f >= 0 then m % 12 + 1 else (m + 10) % 12 + 1], abs(f))
    end
    local ESTACAO = { "w", "w", "sp", "sp", "sp", "su", "su", "su", "au", "au", "au", "w" }
    -- o ceu do jogo segue a estacao, a poeira e o ar seco de depois da frente fria
    local function ceu_da_epoca(t: number)
        local n = normal(floor(t / 24))
        local q = queda(t)
        clima.estacao = ESTACAO[n.m]
        clima.ar_seco, clima.gelado = q > 2.5, q > 5 and met.temp < 14
        P.poeira = n.poeira
        clima.poeira = n.poeira
    end

    -- ------------------------------------------------------------------ o tempo em qualquer hora
    local function tempo_em(t: number, var: number?): string
        local c, d = ciclone_em(t)
        if c then
            local x = tempo_ciclone(c, d)
            if x then return x end
        end
        local num = floor(t / 24)
        return plano(num, var).H[floor(t - num * 24) + 1] or "clear"
    end
    P.tempo_em = tempo_em
    local function curva_dia(h: number): number -- 0 = 6h (mais frio), 1 = 15h (mais quente)
        if h >= 6 and h < 15 then return 0.5 - 0.5 * cos(pi * (h - 6) / 9) end
        return 0.5 + 0.5 * cos(pi * (if h >= 15 then h - 15 else h + 9) / 15)
    end
    local function no_olho(t: number): boolean -- a hora em que o olho do furacao passa por cima
        local c, d = ciclone_em(t)
        return c ~= nil and not c.desvia and d >= 0 and floor(d) == olho(c)
    end
    local ERRO = { 0.07, 0.14, 0.22, 0.31, 0.40, 0.50 } -- chance de errar o dia com 1, 2... dias de antecedencia
    local function versao(num: number): number
        local falta = num - hoje()
        if falta <= 0 then return 0 end
        return if sorte(num, 90) < ERRO[min(falta, 6)] then 1 else 0
    end
    -- o ar tem memoria: o calor que o sol nao deu numa tarde fechada nao volta quando o ceu abre a noite
    local function ceu_da_tarde(num: number): number
        local v = versao(num)
        local k = num * 2 + v
        local x = tardes[k]
        if x then return x end
        x = 0
        for h = 11, 16 do x += (TEMPOS[tempo_em(num * 24 + h, v)] or TEMPOS.clear).dia / 6 end
        tardes[k] = x
        return x
    end
    -- a chuva evapora no caminho e desce fria: o ar encosta no termometro molhado (na Florida, de 33 para 25 a 27 graus em
    -- poucos minutos) e a tarde custa a esquentar de novo
    local MOLHA: any = { drizzle = 0.4, rain = 0.8, thunder = 1.0, hail = 1.1 }
    local function molhou(t: number, tempo: string): number -- 0 = seco, 1 = o ar ficou o da chuva
        local x, resta = MOLHA[tempo] or 0, 1
        for k = 1, 6 do -- cada hora de sol desfaz quase metade; sem sol a noite continua fresca
            local h = (t - k + 1) % 24
            resta *= if h >= 8 and h < 17 then 0.53 else 0.92
            if resta < 0.08 or x >= resta * 1.1 then break end
            x = max(x, (MOLHA[tempo_em(t - k)] or 0) * resta)
        end
        return x
    end
    local atan = math.atan
    local function termometro_molhado(g: number, ur: number): number -- conta de Stull (2011); o ar da Florida nao segura mais que uns 25
        return min(g * atan(0.151977 * math.sqrt(ur + 8.313659)) + atan(g + ur) - atan(ur - 1.676331) + 0.00391838 * ur ^ 1.5 * atan(0.023101 * ur) - 4.686035, 25)
    end
    local function temp_em(t: number, tempo: string): number
        local num = floor(t / 24)
        local hf = t - num * 24
        local n, c = normal(num), curva_dia(hf)
        -- no olho o ceu abre, mas o ar continua o da tempestade
        local ef = TEMPOS[if tempo == "clouds" and no_olho(t) then "hurricane" else tempo] or TEMPOS.clear
        local dia = ef.dia
        if hf >= 15 then
            dia = min(dia, lerp(dia, ceu_da_tarde(num), min((hf - 15) / 2.5, 1)))
        elseif hf < 6 then
            dia = min(dia, ceu_da_tarde(num - 1))
        end
        local limpo = lerp(n.min, n.max, c) + lerp(anomalia(num), anomalia(num + 1), hf / 24) - queda(t)
        local g = limpo + dia * c + ef.noite * (1 - c)
        local m = molhou(t, tempo)
        if m > 0 then g = min(g, lerp(limpo, termometro_molhado(limpo, clamp(n.ur + 14 - 28 * c, 35, 96)) + 0.5, m)) end
        return g
    end
    P.temp_em = temp_em
    -- usado pela meteorologia do script principal: temperatura e umidade de base desta hora
    function P.base(hf: number): (number, number)
        local t = hoje() * 24 + hf
        local n, c, q = normal(hoje()), curva_dia(hf), queda(t)
        local ur = n.ur + 14 * (1 - c) - 14 * c - max(q, 0) * 3.2 - 9 * n.poeira - 6 * secura(hoje())
        met.frente_fria = if q > 2 then 1 else 0
        local temp = temp_em(t, met.tempo)
        local p = plano(hoje())
        met.setor_quente = false
        if p.severo and p.tipo == "frente" and p.hf then
            local falta = p.hf - hf
            if falta > -0.6 and falta < 14 then
                met.setor_quente = true
                -- orvalho sobe ate ~20 C: o ar fica abafado mesmo em janeiro
                local td = 20 + 0.8 * (n.max - 26) / 4
                local pede = 100 * exp(17.27 * td / (237.7 + td) - 17.27 * temp / (237.7 + temp))
                ur = lerp(ur, max(ur, min(pede, 96)), clamp((14 - falta) / 7, 0, 1))
            end
        end
        return temp, ur
    end
    -- valores do dia que o resto do mod usa (tempo severo, mar, frente fria)
    function P.preparar()
        conferir_cache() -- no primeiro instante do jogo e aqui que o Pacifico fica sabendo qual e a sua historia
        local num = hoje()
        local p, n = plano(num), normal(num)
        met.anomalia, met.dia_severo = anomalia(num), p.severo
        met.mar, met.mar_normal = n.mar_hoje, n.mar
        met.lapse, met.shear_base, met.srh_base = p.lapse, p.shear, p.srh
        met.f_normal = n
        local chuva = ""
        for h = 1, 24 do if MOLHADO[p.H[h]] then chuva ..= " " .. (h - 1) end end
        log(string.format("ano: %s | ano %+.1f C, mes %+.1f C | mato seco %.0f%% | poeira %.0f%% | sargaco %.0f%%",
            P.ciclo() .. string.format(" (Pacifico %+.1f)", n.graus), n.ano_t, n.mes_t, secura(num) * 100, n.poeira * 100, sargaco(num) * 100))
        log(string.format("roteiro do dia: %s%s%s | chuva nas horas:%s", p.tipo, if p.hf then " as " .. p.hf .. "h" else "",
            if p.severo then " (severo)" else "", if chuva == "" then " nenhuma" else chuva))
    end

    -- vento de verdade: velocidade (m/s) e de onde sopra (graus, 0 = norte, 90 = leste)
    local function vento_em(t: number, tempo: string): (number, number)
        local num = floor(t / 24)
        local hf = t - num * 24
        local c, d = ciclone_em(t)
        if c and d >= -30 then
            if c.desvia then
                return 6 + 8 * clamp(1 - abs(d + 6) / 20, 0, 1), (40 - d * 3) % 360
            end
            local fim, o, vm = 6 + c.cat, olho(c), VMAX[c.cat]
            if d < 0 then return 6 + 14 * clamp((d + 24) / 24, 0, 1), 50 end
            if d < fim then
                if floor(d) == o then return 3, 140 end -- olho: calmaria
                local perto = 1 - clamp(abs(d - (o + 0.5)) / (fim * 0.6), 0, 1)
                return vm * (0.55 + 0.45 * perto), if d < o then 50 else 230 -- volta do outro lado
            end
            if d < fim + 6 then return 18 - (d - fim) * 2, 230 end
        end
        local r = sorte(num * 4 + floor(hf / 6), 40)
        local v = 1.4 + r * 1.6 + 2.6 * curva_dia(hf) * clamp((hf - 8) / 3, 0, 1) -- brisa do mar a tarde
        local dir = 110 + (sorte(num * 4 + floor(hf / 6), 41) - 0.5) * 60
        if hf < 7 or hf > 22 then dir = 280; v *= 0.7 end -- brisa da terra de madrugada
        for k = 0, 2 do
            local h0 = frente(num - k)
            if h0 then
                local dt = t - ((num - k) * 24 + h0)
                if dt >= 0 and dt < 48 then
                    v = max(v, (if plano(num - k).jeito == "ciclone" then 10.5 else 7.5) - dt * 0.09)
                    dir = (330 + dt * 2.6) % 360 -- gira de noroeste para nordeste
                    break
                end
            end
        end
        local fh, _ = frente(num)
        if fh and hf < fh and hf > fh - 14 then v = max(v, if plano(num).jeito == "ciclone" then 7 else 4.5); dir = 200 end -- antes da frente: sul
        if tempo == "thunder" then v = max(v, 9) elseif tempo == "rain" then v = max(v, 5.5)
        elseif tempo == "fog" then v = 0.6 elseif tempo == "misty" then v = min(v, 1.6) end
        return v, dir
    end
    P.vento_em = vento_em

    -- ------------------------------------------------------------------ sol, lua e mare
    local LAT = math.rad(25.8)
    local function verao_hora(num: number): number -- horario de verao dos EUA (meados de marco a comeco de novembro)
        local m, d = data(num)
        return if (m > 3 and m < 11) or (m == 3 and d >= 10) or (m == 11 and d <= 3) then 1 else 0
    end
    local function dia_do_ano(num: number): number
        local m, d = data(num)
        local s = d
        for i = 1, m - 1 do s += DIAS_MES[i] end
        return s
    end
    local function declinacao(num: number): number return math.rad(23.44) * sin(2 * pi * (284 + dia_do_ano(num)) / 365) end
    local function ler_sol()
        local num = hoje()
        local dec = declinacao(num)
        local meio = math.acos(clamp(-math.tan(LAT) * math.tan(dec), -1, 1)) * 12 / pi + 0.07
        local noon = 12.34 + verao_hora(num)
        local nasce, poe = noon - meio, noon + meio
        -- o proprio jogo informa quando o sol nasce e se poe no ceu dele: vale mais que a conta
        local ok1, a = nat("CLOCK::_GET_SUNRISE_TIME", "->f32")
        local ok2, b = nat("CLOCK::_GET_SUNSET_TIME", "->f32")
        if ok1 and ok2 and type(a) == "number" and type(b) == "number" and a > 3 and a < 10 and b > 15 and b < 23 then
            nasce, poe = a, b
        end
        P.sol.nasce, P.sol.poe = nasce, poe
    end
    local MES_LUA = 29.530588853
    local function idade_lua(t: number): number -- dias desde a lua nova (6/1/2000, 13:14 em Miami)
        return (t / 24 - 730430.5514) % MES_LUA
    end
    local function fase_mare(t: number): number
        local i = idade_lua(t)
        return 4 * pi * ((t % 24) - 12.34 - verao_hora(floor(t / 24)) - i * 24 / MES_LUA) / 24 - 2 * pi * 8.2 / 12.4206
    end
    local function altura_mare(t: number): number -- metros em relacao ao nivel medio (mare maior na lua nova e cheia)
        local num = floor(t / 24)
        local epoca = 0.11 * cos(2 * pi * (dia_do_ano(num) - 285) / 365) -- o mar fica mais alto no outono (agua quente e corrente mais fraca)
            + 0.04 * clamp(normal(num).enso, -1.2, 2) -- e no El Nino, uns dedos a mais na costa leste; na La Nina, a menos
        return epoca + 0.38 * (1 + 0.22 * cos(4 * pi * idade_lua(t) / MES_LUA)) * cos(fase_mare(t))
    end
    P.altura_mare = altura_mare
    -- "mare-rei": de setembro a novembro, uns dias em volta da lua nova e da cheia, a agua sobe pelos bueiros e alaga as ruas baixas mesmo com sol
    local REI = 0.48
    local function mare_rei(t: number): number -- 0 = nada, 1 = o pico das piores mares
        local m = data(floor(t / 24))
        if m < 9 or m > 11 then return 0 end
        return clamp((altura_mare(t) - REI) / 0.07, 0, 1)
    end
    P.mare_rei = mare_rei
    -- ressaca do furacao: o vento empilha a agua contra a costa. Sobe nas ultimas horas, tem o pico com o olho e volta quase no mesmo passo
    -- (em Miami o fundo cai depressa e a agua sobe menos que no golfo; o que passa ao largo so deixa o mar um palmo mais alto)
    local RESSACA = { 0.9, 1.2, 1.45, 1.65, 1.8 }
    local function ressaca(t: number): number
        ciclone_em(t)
        local m = 0
        for _, c in ipairs(perto[floor(t / 24)] or {}) do
            if c.desvia then
                local d = t - c.t
                m = max(m, (0.15 + 0.05 * c.cat) * (if d < 0 then clamp((d + 60) / 48, 0, 1) else clamp(1 - d / 36, 0, 1)))
            else
                local d = t - (c.t + olho(c) + 0.5)
                m = max(m, RESSACA[c.cat] * math.exp(if d < 0 then d / 6 else -d / 7))
            end
        end
        return m
    end
    -- quanto o mar do jogo esta acima (ou abaixo) do nivel do mapa, em metros: a mesma curva do app, com a mare-rei e a ressaca por cima
    -- (o mapa foi desenhado perto da mare cheia comum; dai o desconto. Acima de 1,7 m a agua passaria da beira que o mapa tem)
    local function nivel_do_mar(t: number): number
        return min(0.85 * altura_mare(t) - 0.12 + 0.3 * mare_rei(t) + ressaca(t), 1.7)
    end
    P.ressaca, P.nivel_em = ressaca, nivel_do_mar
    function P.nivel_do_mar(): number return if sem_data() then 0 else nivel_do_mar(hoje() * 24 + (P.hf or 12)) end
    function P.rei_agora(): number return if sem_data() then 0 else mare_rei(hoje() * 24 + (P.hf or 12)) end
    function P.rei_hoje(t: number): (number?, number?) -- de que horas a que horas a rua alaga hoje (a primeira cheia que ainda nao passou)
        local de: number? = nil
        for k = 0, 48 do
            local h = floor(t / 24) * 24 + k * 0.5
            if h < floor(t) - 0.5 and de == nil then continue end
            local tem = mare_rei(h) > 0
            if tem and de == nil then de = h % 24 elseif not tem and de ~= nil then return de, h % 24 end
        end
        return de, if de ~= nil then 24 else nil
    end
    local function noite_em(hf: number): boolean return hf < P.sol.nasce or hf >= P.sol.poe end
    P.noite_em = noite_em

    local SOL_NUVEM = { extrasunny = 1, clear = 0.96, clouds = 0.8, overcast = 0.45, drizzle = 0.35, rain = 0.25,
        thunder = 0.18, hail = 0.15, hurricane = 0.1, fog = 0.5, misty = 0.75 }
    local function altura_sol(hf: number): number -- seno da altura do sol (0 = horizonte, 1 = a pino)
        local dec = declinacao(hoje())
        local noon = (P.sol.nasce + P.sol.poe) / 2
        return sin(LAT) * sin(dec) + cos(LAT) * cos(dec) * cos((hf - noon) * pi / 12)
    end
    P.altura_sol = altura_sol
    P.SOL_NUVEM = SOL_NUVEM
    -- de onde vem o sol: para o leste, para o norte e para cima (0 = no horizonte)
    -- E o sol que aparece NA TELA (medido em 26/12/2026, erro de meio grau): o jogo usa o mesmo caminho o ano todo, mais baixo
    -- que o sol de verao de Miami. Sombra e cor da fumaca seguem este; calor e UV seguem a estacao (altura_sol).
    local SOL_LAT, SOL_DEC = math.rad(24.5), math.rad(-16.5)
    function P.sol_dir(hf: number): (number, number, number)
        local dia = P.sol.poe - P.sol.nasce
        local c = if hf >= P.sol.nasce and hf <= P.sol.poe then (hf - P.sol.nasce) / dia - 0.5 else 0.5 + ((hf - P.sol.poe) % 24) / (24 - dia)
        local a = 0.94 * pi * c
        return -cos(SOL_DEC) * sin(a), cos(SOL_LAT) * sin(SOL_DEC) - sin(SOL_LAT) * cos(SOL_DEC) * cos(a),
            sin(SOL_LAT) * sin(SOL_DEC) + cos(SOL_LAT) * cos(SOL_DEC) * cos(a)
    end
    -- quanto o sol esquenta (0 a 1, sem contar as nuvens): a altura dele nesta estacao, e nada depois que ele some da tela
    function P.forca_sol(hf: number): number
        local _, _, alto = P.sol_dir(hf)
        return clamp(altura_sol(hf) * 1.3, 0, 1) * clamp(alto * 8, 0, 1)
    end
    -- o sol que chega em voce agora (0 a 1): as nuvens do tempo e, se houver, a tempestade parada na frente dele
    function P.sol_aqui(hf: number): number
        local f = P.forca_sol(hf) * (SOL_NUVEM[met.tempo] or 0.6)
        local g = if ctx.ganchos then ctx.ganchos.tor else nil
        if f <= 0.02 or not g or not g.tapa_sol then return f end
        local ex, ny, alto = P.sol_dir(hf)
        local ok, tapa = pcall(g.tapa_sol, ctx.pos.x, ctx.pos.y, ex, ny, alto)
        return if ok then f * (1 - 0.85 * tapa) else f
    end
    local function uv_em(hf: number, tempo: string): number
        local s = altura_sol(hf)
        if s <= 0.05 then return 0 end
        return 12.5 * s ^ 2.42 * (SOL_NUVEM[tempo] or 1) * (1 - 0.2 * (P.poeira or 0))
    end
    P.uv_em = uv_em

    -- ------------------------------------------------------------------ praia
    local function onda_de(v: number, dir: number): number -- altura das ondas (m); vento do mar empurra mais
        local k = 0.75 + 0.35 * cos(math.rad(dir - 90))
        return clamp((0.14 + 0.018 * v * v) * k, 0.1, 9)
    end
    local ESCALA_MAR = { 0.12, 0.3, 0.7, 1.3, 2.2, 3.2, 4.2, 5.6, 7.0, 8.5 }
    local function beaufort_de(onda: number): number
        local b = 1
        for i, l in ipairs(ESCALA_MAR) do if onda >= l then b = i + 1 end end
        return b
    end
    local CURVA_PRAIA = { [0] = 0.03, 0.02, 0.01, 0.01, 0.01, 0.03, 0.08, 0.16, 0.28, 0.45, 0.62, 0.78, 0.9, 0.97, 1.0, 0.97, 0.88,
        0.72, 0.52, 0.34, 0.2, 0.12, 0.08, 0.05 }
    local CEU_PRAIA = { extrasunny = 1, clear = 1, clouds = 0.85, overcast = 0.42, misty = 0.3, fog = 0.1, drizzle = 0.15,
        rain = 0.04, thunder = 0.01, hail = 0, hurricane = 0 }
    local function gente_praia(t: number, tempo: string, temp: number, v: number): number
        local num = floor(t / 24)
        local h = floor(t - num * 24)
        local s = dia_semana(num)
        local g = CURVA_PRAIA[h] * (CEU_PRAIA[tempo] or 1) * clamp((temp - 16) / 10, 0, 1) * clamp(1 - (v - 8) / 8, 0.05, 1)
        g *= if s == 0 or s == 6 then 1 else 0.62
        local m = data(num)
        if m == 3 then g *= 1.15 end -- ferias de primavera
        return clamp(g, 0, 1)
    end
    P.gente_praia = gente_praia
    local function agua_viva(num: number): boolean -- caravelas de novembro a abril, quando o vento forte vem do mar (um a tres dias depois da frente fria); fora disso, agua-viva comum
        local m = data(num)
        if m >= 5 and m <= 10 then return sorte(num, 70) < 0.05 end
        local k = if m <= 3 then 1.25 else 0.8
        return sorte(num, 70) < (if frente(num - 1) or frente(num - 2) then 0.34 else 0.04) * k
    end
    P.agua_viva = agua_viva
    local function bandeira_de(v: number, onda: number, tempo: string): string
        if tempo == "thunder" or tempo == "hail" or tempo == "hurricane" or v > 14 or sc.ativa and sc.dist < 12000 then return "dupla" end
        if onda >= 1.5 or v >= 9 then return "vermelha" end
        return if onda >= 0.85 or v >= 6.8 then "amarela" else "verde"
    end
    -- pesca: melhor no comeco e no fim do dia, com a mare correndo e na lua nova/cheia
    local function pesca_em(t: number): number
        local hf = t % 24
        local s = 0.25
        s += 0.4 * max(exp(-((hf - P.sol.nasce) / 1.4) ^ 2), exp(-((hf - P.sol.poe) / 1.4) ^ 2))
        s += 0.2 * abs(sin(fase_mare(t)))
        s += 0.12 * abs(cos(2 * pi * idade_lua(t) / MES_LUA))
        local q = queda(t)
        if q < -0.3 then s += 0.12 elseif q > 3 then s -= 0.2 end -- peixe come antes da frente e some depois
        local tp = tempo_em(t)
        if tp == "drizzle" or tp == "overcast" then s += 0.08 elseif tp == "thunder" or tp == "hurricane" then s -= 0.35 end
        return clamp(s, 0, 1)
    end
    P.pesca_em = pesca_em

    -- ------------------------------------------------------------------ diretor: o ceu segue o roteiro
    -- nomes oficiais do Atlantico (Centro Nacional de Furacoes): seis listas, uma por ano a partir de 2025
    local NOMES = {
        "Andrea Barry Chantal Dexter Erin Fernand Gabrielle Humberto Imelda Jerry Karen Lorenzo Melissa Nestor Olga Pablo Rebekah Sebastien Tanya Van Wendy",
        "Arthur Bertha Cristobal Dolly Edouard Fay Gonzalo Hanna Isaias Josephine Kyle Leah Marco Nana Omar Paulette Rene Sally Teddy Vicky Wilfred",
        "Ana Bill Claudette Danny Elsa Fred Grace Henri Imani Julian Kate Larry Mindy Nicholas Odette Peter Rose Sam Teresa Victor Wanda",
        "Alex Bonnie Colin Danielle Earl Farrah Gaston Hermine Idris Julia Karl Lisa Martin Nicole Owen Paula Richard Shary Tobias Virginie Walter",
        "Arlene Bret Cindy Don Emily Franklin Gert Harold Idalia Jose Katia Lee Margot Nigel Ophelia Philippe Rina Sean Tammy Vince Whitney",
        "Alberto Brianna Chris Debby Ernesto Francine Gordon Holly Isaac Joyce Kirk Leslie Miguel Nadine Oscar Patty Rafael Sara Tony Valerie William",
    }
    local SURGE = { 171, 198, 215, 227, 234, 241, 246, 252, 259, 265, 275, 284, 298, 323 } -- dia do ano em que costuma surgir a 1a, a 2a, a 3a...
    local function nome_ciclone(num: number): string
        local a, m, d = data_de(num)
        if cal.proprio then a = cal.ano or a; m, d = data(num) end
        local dia, i = (m - 1) * 30.4 + d, 1
        for k, v in ipairs(SURGE) do if dia >= v then i = k end end
        i = clamp(i + floor(sorte(a, 65) * 5) - 2, 1, 21) -- temporada fraca ou agitada
        local l = string.split(NOMES[(a - 2025) % 6 + 1], " ")
        return l[i] or l[1]
    end
    P.VMAX = VMAX
    local avisos_furacao: { [string]: boolean } = {}
    local function avisar_uma(chave: string, texto: string, r: number, g: number, b: number, s: number)
        if avisos_furacao[chave] then return end
        avisos_furacao[chave] = true
        avisar(texto, r, g, b, s)
    end
    local religada = vise.storage.get("luz_voltou") -- furacao cuja falta de luz a companhia ja resolveu perto de voce
    function P.religar()
        local c = ciclone_em(P.t_agora or -1e9)
        if not c or not P.sem_luz then return end
        religada = c.num
        pcall(vise.storage.set, "luz_voltou", religada)
        P.sem_luz = false
        log("previsao: a luz voltou depois do furacao")
    end
    local function cuidar_furacao(t: number)
        P.t_agora = t
        local c, d = ciclone_em(t)
        P.sem_luz, P.dias_apos, P.apos_furacao = false, nil, nil
        if not c then
            furacao.ativo, furacao.fase, furacao.horas = false, "", 0
            P.furacao = nil
            return
        end
        local id = tostring(c.num)
        local fim = 6 + c.cat
        furacao.categoria = c.cat
        c.nome = c.nome or nome_ciclone(c.num)
        local nm = c.nome
        P.furacao = { cat = c.cat, faltam = -d, desvia = c.desvia, fim = fim, nome = nm }
        if d < 0 and d >= -48 and (not c.desvia or d < -26) then
            if d >= -6 then
                avisar_uma(id .. "chega", string.format(T("O furacão %s chega em poucas horas. Entre em casa e fique longe das janelas.",
                    "Hurricane %s arrives in a few hours. Go indoors and stay away from windows."), nm), 1, 0.35, 0.2, 15)
            elseif d >= -24 then
                avisar_uma(id .. "alerta", string.format(T("ALERTA DE FURACÃO: %s, categoria %d, deve chegar em ~%d horas. Abasteça o carro e compre água e comida.",
                    "HURRICANE WARNING: %s, category %d, expected in ~%d hours. Fill up the car and buy water and food."), nm, c.cat, -d), 1, 0.35, 0.2, 20)
            else
                avisar_uma(id .. "vig", string.format(T("VIGILÂNCIA DE FURACÃO: %s, de categoria %d, pode atingir Leonida em 2 dias.",
                    "HURRICANE WATCH: %s, category %d, could hit Leonida in 2 days."), nm, c.cat), 1, 0.6, 0.25, 15)
            end
        end
        if c.desvia then
            furacao.ativo, furacao.fase, furacao.horas = false, "", 0
            if d >= -26 and d < 0 then
                avisar_uma(id .. "desvio", string.format(T("O furacão %s desviou para o oceano. Leonida terá só vento, chuva passageira e mar perigoso.",
                    "Hurricane %s turned out to sea. Leonida will only get wind, passing showers and dangerous surf."), nm), 0.6, 1, 0.6, 15)
            end
            return
        end
        if d < -6 or d >= fim + 6 then
            furacao.ativo, furacao.fase, furacao.horas = false, "", 0
        else
            furacao.ativo = true
            furacao.fase = if d < 0 then "chegando" elseif d < fim then "landfall" else "indo"
            furacao.horas = if d < 0 then d + 6 elseif d < fim then d else d - fim
        end
        furacao.olho = d >= 0 and d < fim and floor(d) == olho(c)
        if d >= 2 then P.apos_furacao = (d - fim) / 24 end -- em dias: menor que zero = ainda passando, ja com galho no chao
        if d >= 0 and d < fim then
            avisar_uma(id .. "terra", string.format(T("FURACÃO %s, categoria %d, tocando terra em Leonida!", "HURRICANE %s, category %d, making landfall in Leonida!"), string.upper(nm), c.cat), 1, 0.3, 0.3, 20)
            if furacao.olho then
                avisar_uma(id .. "olho", T("O olho do furacão está passando. A calmaria dura pouco: NÃO saia, o pior vento volta do outro lado.",
                    "The eye of the hurricane is overhead. The calm won't last: stay in, the worst wind comes back from the other side."), 1, 0.6, 0.25, 18)
            end
            if d >= 2 and religada ~= c.num then -- a rede cai nas primeiras horas de vento de furacao e so volta com o conserto
                P.sem_luz, P.dias_apos = true, 0
                avisar_uma(id .. "luz", T("Apagão: o vento derrubou postes e fios, e a cidade ficou sem luz.", "Blackout: the wind brought down poles and lines, and the city has lost power."), 1, 0.7, 0.3, 9)
            end
        elseif d >= fim then
            P.sem_luz, P.dias_apos = religada ~= c.num, 0
            avisar_uma(id .. "foi", string.format(T("O furacão %s se afastou. Ainda há chuva forte, fios caídos e ruas alagadas.",
                "Hurricane %s has moved away. Heavy rain, downed lines and flooded streets remain."), nm), 1, 0.8, 0.3, 15)
            if d >= fim + 6 then
                P.sem_luz = religada ~= c.num
                P.dias_apos = (d - fim) / 24
                avisar_uma(id .. "fim", T("Fim do alerta de furacão. A cidade ainda está sem luz e faltam combustível e gelo por alguns dias.",
                    "Hurricane warning over. The city still has no power, and fuel and ice will be scarce for a few days."), 0.6, 1, 0.6, 15)
            end
        end
    end

    -- um super (El Nino ou La Nina) chega com um aviso no celular, uma vez so por episodio. Os normais saem no jornal e na pagina do Pacifico
    local function cuidar_pacifico(h: number)
        if not Pac or not pac_pronto or h < 8 or h > 20 then return end
        local y, m = ano_mes(hoje())
        local _, d, nd = data(hoje())
        if d / nd < 0.29 then return end -- sai com o boletim do mes, na segunda semana
        local caso, e = Pac.caso(y * 12 + m - 1)
        if not e or (caso ~= "super_nino" and caso ~= "super_nina") or y * 12 + m - 1 > e.em + 1 then return end
        if vise.storage.get("pacifico_super") == e.ini then return end
        pcall(vise.storage.set, "pacifico_super", e.ini)
        avisar(if caso == "super_nino" then T("SUPER EL NIÑO: o Pacífico passou de 2 graus acima do normal. Vem aí um inverno de muita tempestade, rua alagada e tornado.",
                "SUPER EL NIÑO: the Pacific is more than 2 degrees above normal. Expect a winter of storms, flooded streets and tornadoes.")
            else T("SUPER LA NIÑA: o Pacífico está quase 2 graus abaixo do normal. Vem aí um inverno seco, com muita queimada, e furacões mais fortes.",
                "SUPER LA NIÑA: the Pacific is almost 2 degrees below normal. Expect a dry winter with many wildfires, and stronger hurricanes."), 1, 0.6, 0.25, 18)
    end

    local panorama = -1
    -- chamado quando o relogio do jogo muda de hora (inicio = primeira vez depois de carregar)
    function P.hora(h: number, inicio: boolean?): string
        conferir_cache()
        ler_sol()
        local t = hoje() * 24 + h
        cuidar_furacao(t)
        cuidar_pacifico(h)
        ceu_da_epoca(t)
        local novo = tempo_em(t)
        P.plano_agora = novo
        if inicio then return novo end
        if h == 7 and panorama ~= hoje() then
            panorama = hoje()
            if met.dia_severo then
                avisar(string.format(T("Panorama do dia: risco de tempo severo à tarde (cisalhamento %.0f m/s).",
                    "Today's outlook: severe weather risk this afternoon (shear %.0f m/s)."), met.shear_base), 1, 0.75, 0.3, 15)
            end
        end
        if not sc.ativa or (furacao.ativo and (furacao.fase == "landfall" or sc.origem == "furacao")) then
            -- uma hora do jogo dura uns 5 minutos: o ceu percorre os degraus dentro dela, sem pressa
            local a, b = NIVEL_CEU[clima.tela] or 1, NIVEL_CEU[novo] or 1
            -- (acabou o olho: a parede de nuvens chega com tudo, em poucos minutos do jogo, junto com o vento)
            local seg = if furacao.olho then 14 elseif furacao.ativo and furacao.fase == "landfall" and no_olho(t - 1) then 6 else clamp(P.seg_hora() * 0.8 / max(abs(a - b), 1), 40, 190)
            if agora() - (P.pulou or -1e9) < 6 then -- dormiu ou o tempo pulou: acorda com o ceu ja pronto
                seg = 3
                if clima.ativo and clima.t < 1 then clima.dur = min(clima.dur, 3) end
            end
            aplicar_tempo(novo, seg)
            if clima.rever then clima.rever(min(P.seg_hora() * 0.7, 240)) end
        end
        return novo
    end
    -- ha tempestade com raios (ou furacao) prevista nas proximas horas?
    function P.trovoada(horas: number): boolean
        if furacao.ativo then return true end
        local t = hoje() * 24 + ctx.hora_minuto()
        for k = 0, horas do
            local w = tempo_em(t + k)
            if w == "thunder" or w == "hail" or w == "hurricane" then return true end
        end
        return false
    end
    -- vigilancia de tornado: ar capaz de supercelula com tornado E tempestade a caminho (ar instavel sob sol nao basta)
    function P.vigiar()
        local vig = met.scp > 1 and met.stp > 0.5 and met.cape > 500 and P.trovoada(6)
        if vig and not met.vigilancia_tornado then
            avisar(T("VIGILÂNCIA DE TORNADO: as tempestades das próximas horas podem formar tornados. Fique atento e saiba onde se abrigar.", "TORNADO WATCH: storms over the next few hours could produce tornadoes. Stay alert and know where to take shelter."), 1, 0.75, 0.2, 15)
        end
        met.vigilancia_tornado = vig
    end

    -- ------------------------------------------------------------------ passo: vento, mar e chuva acumulada
    local prox_vento, prox_mar, bf_atual, ultimo_hf = 0.0, 0.0, -1, -1.0
    local chuva_dia = -1
    local rajada = 1.0
    function P.passo(hf: number, dt: number, em_missao: boolean)
        local num = hoje()
        if chuva_dia ~= num then
            local s = vise.storage.get("chuva_hoje")
            P.chuva_mm = if chuva_dia == -1 and type(s) == "table" and s.dia == num and type(s.mm) == "number" then s.mm else 0
            chuva_dia = num
        end
        -- chuva acumulada: ~45 mm por hora de jogo com a chuva no maximo
        if ultimo_hf >= 0 then
            local dh = (hf - ultimo_hf) % 24
            if dh < 1 then P.chuva_mm += nivel_chuva() * 45 * dh end
        end
        ultimo_hf = hf
        P.hf = hf
        if agora() >= prox_vento then
            prox_vento = agora() + 2.5
            local v, dir = vento_em(num * 24 + hf, met.tempo)
            -- direcao gira aos poucos; a forca vem em rajadas
            local dif = (dir - P.dir + 180) % 360 - 180
            P.dir = (P.dir + dif * 0.12) % 360
            rajada += ((0.82 + 0.5 * (math.random() ^ 1.6)) - rajada) * 0.5
            local alvo = v * rajada
            if sc.ativa or tor.ativo then alvo = max(alvo, vento_ctl.atual) end
            P.vento += (alvo - P.vento) * 0.35
            P.vento_medio = v
            -- o jogo aguenta bem ate ~29 m/s; acima disso a forca de verdade fica nas contas do mod
            if not sc.ativa and not tor.ativo then definir_vento(min(alvo, 14 + 3 * (furacao.categoria or 1))) end
        end
        if agora() >= prox_mar then
            prox_mar = agora() + 45
            pcall(vise.storage.set, "chuva_hoje", { dia = num, mm = P.chuva_mm })
            local vento_onda, longe = onda_de(P.vento_medio or P.vento, P.dir), marola(num * 24 + hf)
            P.onda = min(9, (vento_onda * vento_onda + longe * longe) ^ 0.5)
            P.bandeira = bandeira_de(P.vento_medio or P.vento, P.onda, met.tempo)
            P.roxa = agua_viva(num) -- a roxa e hasteada junto com a outra
            P.gente = gente_praia(num * 24 + hf, met.tempo, met.temp, P.vento_medio or P.vento) * (if P.sem_luz then 0.3 else 1)
            -- o mar cresce e acalma um degrau por vez
            if CFG.mar_vivo then
                if em_missao then
                    if bf_atual ~= -1 then bf_atual = -1; mar(-1) end
                else
                    local alvo = beaufort_de((vento_onda * vento_onda + 0.36 * longe * longe) ^ 0.5) -- a marola levanta o mar sem encrespar: pesa menos aqui
                    bf_atual = if bf_atual < 0 then alvo elseif alvo > bf_atual then bf_atual + 1 elseif alvo < bf_atual then bf_atual - 1 else bf_atual
                    mar(bf_atual)
                end
            end
            P.beaufort = bf_atual
        end
    end
    function P.limpar()
        if bf_atual ~= -1 then mar(-1) end
        if not sem_data() then pcall(vise.storage.set, "chuva_hoje", { dia = hoje(), mm = P.chuva_mm }) end
        pcall(vise.exports.revoke, "leonida.tempo")
        pcall(vise.exports.revoke, "leonida.estado")
    end

    -- ------------------------------------------------------------------ textos do app
    local SEMANA = { [0] = T("Domingo", "Sunday"), T("Segunda", "Monday"), T("Terça", "Tuesday"), T("Quarta", "Wednesday"),
        T("Quinta", "Thursday"), T("Sexta", "Friday"), T("Sábado", "Saturday") }
    local SEMANA_C = { [0] = T("Dom", "Sun"), T("Seg", "Mon"), T("Ter", "Tue"), T("Qua", "Wed"), T("Qui", "Thu"), T("Sex", "Fri"), T("Sáb", "Sat") }
    local MES = if INGLES then { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December" }
        else { "janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho", "agosto", "setembro", "outubro", "novembro", "dezembro" }
    local CURTO = { extrasunny = T("Sol", "Sunny"), clear = T("Poucas nuvens", "Mostly clear"), clouds = T("Nuvens", "Partly cloudy"),
        overcast = T("Nublado", "Overcast"), drizzle = T("Garoa", "Drizzle"), rain = T("Chuva", "Rain"), thunder = T("Tempestade", "Storms"),
        hail = T("Granizo", "Hail"), fog = T("Neblina", "Fog"), misty = T("Névoa", "Mist"), hurricane = T("Furacão", "Hurricane") }
    local ROSA = if INGLES then { [0] = "north", "northeast", "east", "southeast", "south", "southwest", "west", "northwest" }
        else { [0] = "norte", "nordeste", "leste", "sudeste", "sul", "sudoeste", "oeste", "noroeste" }
    local function dir_txt(g: number): string return ROSA[floor(((g % 360) + 22.5) / 45) % 8] end
    P.dir_txt = dir_txt
    local function dec(v: number, casas: number?): string -- 0,6 em portugues e 0.6 em ingles
        local s = string.format("%." .. (casas or 1) .. "f", v)
        return if INGLES then s else (string.gsub(s, "%.", ","))
    end
    P.dec = dec

    -- pagina "estacao" do app: em que epoca estamos, como este ano esta saindo e o que e tipico de agora
    local NOME_ESTACAO = { w = T("Inverno", "Winter"), sp = T("Primavera", "Spring"), su = T("Verão", "Summer"), au = T("Outono", "Fall") }
    local JEITO_ANO = {
        super_nino = { T("Super El Niño", "Super El Niño"), T("Inverno muito chuvoso, um ciclone atrás do outro e risco alto de tornado. Poucos furacões.",
            "Very wet winter, one storm after another and a high tornado risk. Few hurricanes.") },
        nino = { T("Ano de El Niño", "El Niño year"), T("O inverno sai mais frio e chuvoso, com mais frentes e tempestades. Menos furacões.",
            "Winter runs cooler and wetter, with more fronts and storms. Fewer hurricanes.") },
        nina = { T("Ano de La Niña", "La Niña year"), T("O inverno sai seco e quente, com mais queimadas. A temporada de furacões é agitada.",
            "Winter runs dry and warm, with more wildfires. Hurricane season is busy.") },
        super_nina = { T("Super La Niña", "Super La Niña"), T("Inverno muito seco e quente, com risco alto de queimada. Furacões mais fortes e até novembro.",
            "Very dry, warm winter with a high wildfire risk. Stronger hurricanes, well into November.") },
        neutro = { T("Ano normal", "Average year"), T("Sem El Niño nem La Niña: as estações seguem a média.", "No El Niño or La Niña: the seasons follow the average.") },
    }
    local NOME_CASO = { super_nino = "Super El Niño", nino = "El Niño", neutro = T("Neutro", "Neutral"), nina = "La Niña", super_nina = "Super La Niña" }
    local CASOS = { "super_nino", "nino", "neutro", "nina", "super_nina" }
    P.NOME_CASO = NOME_CASO
    local function mes_de_hoje(): number
        local y, m = ano_mes(hoje())
        return y * 12 + m - 1
    end
    function P.ciclo(): string -- "super_nino", "nino", "neutro", "nina" ou "super_nina"
        return if Pac then (Pac.caso(mes_de_hoje())) else "neutro"
    end
    function P.pacifico(): any -- em que pe o Pacifico esta: caso, fase, forca e a previsao (nil se a biblioteca faltou)
        return if Pac then Pac.estado(mes_de_hoje()) else nil
    end
    local function com_sinal(v: number): string
        local s = dec(abs(v))
        return (if tonumber((string.gsub(s, ",", "."))) == 0 then "" elseif v > 0 then "+" else "-") .. s .. "°"
    end
    local function inverno_txt(a: number): string return string.format("%d-%02d", a, (a + 1) % 100) end
    -- titulo e explicacao do que o mar esta fazendo agora
    local function texto_pacifico(e: any, g: number): (string, string)
        local quente = e.caso == "nino" or e.caso == "super_nino"
        if e.caso == "neutro" then
            if e.fase == "vigia" then
                local nome = NOME_CASO[e.vem]
                local ch = floor((if e.vem == "nino" then e.previsao.logo_nino else e.previsao.logo_nina) * 100 + 0.5)
                return string.format(T("Vigilância de %s", "%s watch"), nome),
                    string.format(T("O mar está %s aos poucos. Chance de %s começar em até 6 meses: %d%%.", "The ocean is slowly %s. Chance of %s starting within 6 months: %d%%."),
                        if e.vem == "nino" then T("esquentando", "warming") else T("esfriando", "cooling"), nome, ch)
            end
            return T("Pacífico neutro", "Neutral Pacific"), T("O mar está perto do normal. Nem El Niño nem La Niña por enquanto.", "The ocean is near normal. No El Niño or La Niña for now.")
        end
        local FORCA: any = if quente then { fraco = T("El Niño fraco", "Weak El Niño"), moderado = T("El Niño moderado", "Moderate El Niño"), forte = T("El Niño forte", "Strong El Niño"), super = "Super El Niño" }
            else { fraco = T("La Niña fraca", "Weak La Niña"), moderado = T("La Niña moderada", "Moderate La Niña"), forte = T("La Niña forte", "Strong La Niña"), super = "Super La Niña" }
        local titulo = FORCA[e.forca]
        if e.fase == "crescendo" then
            local s = e.previsao.chance[if quente then "super_nino" else "super_nina"]
            if s >= 0.2 and e.forca ~= "super" then
                return titulo, string.format(if quente then T("O mar esquenta desde %s e ainda sobe. Chance de virar um super El Niño: %d%%.", "Warming since %s and still climbing. Chance of a super El Niño: %d%%.")
                    else T("O mar esfria desde %s e ainda desce. Chance de virar uma super La Niña: %d%%.", "Cooling since %s and still dropping. Chance of a super La Niña: %d%%."), MES[e.episodio.ini % 12 + 1], floor(s * 100 + 0.5))
            end
            return titulo, string.format(if quente then T("O mar esquenta desde %s. O pico costuma vir em dezembro.", "The ocean has been warming since %s. The peak usually comes in December.")
                else T("O mar esfria desde %s. O pico costuma vir em dezembro.", "The ocean has been cooling since %s. The peak usually comes in December."), MES[e.episodio.ini % 12 + 1])
        elseif e.fase == "auge" then
            return titulo, string.format(if quente then T("Está no auge: o mar está %s° mais quente que o normal.", "At its peak: the ocean is %s° warmer than normal.")
                else T("Está no auge: o mar está %s° mais frio que o normal.", "At its peak: the ocean is %s° cooler than normal."), dec(abs(g)))
        end
        local acaba: number? = nil -- quando a previsao cruza o limite de meio grau
        for k = 1, 12 do if abs(e.previsao.media[k]) < 0.5 then acaba = (e.ym + k) % 12 + 1; break end end
        return titulo, if acaba then string.format(T("Está perdendo força e deve acabar por volta de %s.", "It is weakening and should end around %s."), MES[acaba])
            else T("Está perdendo força devagar e ainda deve durar meses.", "It is weakening slowly and should last for months.")
    end
    local function pacifico_app(): any
        local e = P.pacifico()
        if not e then return nil end
        local g = grau_pacifico(hoje())
        local titulo, texto = texto_pacifico(e, g)
        local function c2(v: number): number return floor(v * 100 + 0.5) / 100 end
        local passado, futuro, baixo, alto, chance = {}, {}, {}, {}, {}
        for k = 0, 10 do passado[k + 1] = c2(Pac.mes(e.ym - 11 + k)) end
        passado[12] = c2(g)
        local p = e.previsao
        for k = 1, 8 do futuro[k], baixo[k], alto[k] = c2(p.media[k]), c2(p.baixo[k]), c2(p.alto[k]) end
        local maior = "neutro"
        for i, c in ipairs(CASOS) do
            chance[i] = { NOME_CASO[c], floor(p.chance[c] * 100 + 0.5), c }
            if p.chance[c] > p.chance[maior] then maior = c end
        end
        local frio = e.caso == "nina" or e.caso == "super_nina" -- numa La Nina interessa a ultima super La Nina; no resto, o ultimo super El Nino
        local a = Pac.ultimo(e.ym, if frio then "super_nina" else "super_nino")
        -- para o jornal: ha quantos meses este comecou, e o que acabou agora ha pouco
        local acabou, acabou_ha = "", 0
        if not e.episodio then
            for k = 1, 3 do
                local v = Pac.episodio(e.ym - k)
                if v then acabou, acabou_ha = Pac.de_pico(v.pico), k; break end
            end
        end
        return { valor = c2(g), desde = if e.episodio then e.ym - e.episodio.ini else 0, logo = floor((if e.vem == "nino" then p.logo_nino elseif e.vem == "nina" then p.logo_nina else 0) * 100 + 0.5),
            acabou = acabou, acabou_ha = acabou_ha, graus = com_sinal(g), caso = e.caso, fase = e.fase or "", vem = e.vem or "", forca = e.forca or "", titulo = titulo, texto = texto,
            passado = passado, futuro = futuro, baixo = baixo, alto = alto, mes = e.ym % 12 + 1, chance = chance, maior = maior, inverno = inverno_txt(p.inverno),
            ultimo = if not a then "" elseif frio then string.format(if e.caso == "super_nina" then T("Super La Niña anterior: %s", "Previous super La Niña: %s") else T("Última super La Niña: %s", "Last super La Niña: %s"), inverno_txt(a))
                else string.format(if e.caso == "super_nino" then T("Super El Niño anterior: %s", "Previous super El Niño: %s") else T("Último super El Niño: %s", "Last super El Niño: %s"), inverno_txt(a)) }
    end
    P.ano_mes = ano_mes
    local function nivel(v: number, a: string, b: string, c: string, d: string): string
        return if v < 0.12 then a elseif v < 0.4 then b elseif v < 0.7 then c else d
    end
    local function estacao_app(): any
        local num = hoje()
        local n = normal(num)
        local y, m = ano_mes(num)
        local _, dd, nd = data(num)
        local ciclo = P.ciclo()
        local jeito = JEITO_ANO[ciclo]
        local curva = {}
        for k = 1, 12 do -- o meio de cada mes deste ano
            local x = normal(if cal.proprio then num + (k - m) * CFG.dias_por_mes else numero(y, k, 15))
            curva[k] = { floor(x.max * 10) / 10, floor(x.min * 10) / 10 }
        end
        local proxima: number? = nil
        for k = 0, 6 do if frente(num + k) then proxima = k; break end end
        local fria = m >= 10 or m <= 4
        local pd = max(n.poeira, normal(num + 1).poeira * 0.8)
        local sg, sec = sargaco(num), secura(num)
        local mosq = clamp((n.min - 17) / 8, 0, 1) * clamp(1.1 - sec, 0.15, 1)
        local dif = n.ano_t + n.mes_t + 1.2 * (n.depois or 0) - n.peso * (if n.enso > 0 then 0.9 * min(n.enso, 1.1) - 0.5 * n.passou else 0.85 * n.enso)
        return {
            cod = ESTACAO[m], nome = NOME_ESTACAO[ESTACAO[m] ], titulo = jeito[1], texto = jeito[2], ciclo = ciclo, mes = m, f = (dd - 0.5) / nd, curva = curva,
            media = string.format(T("%s: de %d° a %d° em média", "%s: %d° to %d° on average"), string.upper(string.sub(MES[m], 1, 1)) .. string.sub(MES[m], 2), floor(n.min + 0.5), floor(n.max + 0.5)),
            dif = if abs(dif) < 0.45 then T("Perto do normal da época", "Near normal for the season")
                elseif dif > 0 then string.format(T("%s° mais quente que o normal", "%s° warmer than normal"), dec(dif)) else string.format(T("%s° mais frio que o normal", "%s° cooler than normal"), dec(-dif)),
            itens = {
                { T("Furacões", "Hurricanes"), if m >= 6 and m <= 11 then (if n.furacao > 0.028 then T("Auge da temporada", "Peak of the season") else T("Em temporada", "In season")) else T("De junho a novembro", "June to November"), m >= 6 and m <= 11 },
                { T("Frentes frias", "Cold fronts"), if not fria then T("De outubro a abril", "October to April") elseif proxima == 0 then T("Chega hoje", "Arriving today")
                    elseif proxima then string.format(T("Próxima: %s", "Next: %s"), SEMANA_C[dia_semana(num + proxima)]) else T("Nenhuma em 7 dias", "None in 7 days"), fria },
                { T("Mato seco", "Dry brush"), nivel(sec, T("Úmido", "Damp"), T("Baixo risco de fogo", "Low fire risk"), T("Risco de queimada", "Wildfire risk"), T("Risco alto de fogo", "High fire risk")), sec >= 0.4 },
                { T("Poeira do Saara", "Saharan dust"), if m < 5 or m > 9 then T("De maio a setembro", "May to September") else nivel(pd, T("Nenhuma agora", "None right now"), T("Fraca", "Light"), T("Moderada", "Moderate"), T("Forte", "Heavy")), pd >= 0.28 },
                { T("Algas na praia", "Beach seaweed"), nivel(sg, T("Areia limpa", "Clean sand"), T("Poucas", "Some"), T("Muitas", "A lot"), T("Praias tomadas", "Beaches covered")), sg >= 0.4 },
                { T("Mosquitos", "Mosquitoes"), nivel(mosq, T("Quase nenhum", "Hardly any"), T("Poucos", "Some"), T("Muitos ao entardecer", "Many at dusk"), T("Demais: use repelente", "Swarms: use repellent")), mosq >= 0.4 },
            },
        }
    end
    local function hm(h: number): string
        h = h % 24
        local m = floor(h * 60 + 0.5)
        return string.format("%d:%02d", floor(m / 60) % 24, m % 60)
    end
    local function hh(h: number): string
        h = floor(h) % 24
        if not INGLES then return h .. "h" end
        return (if h % 12 == 0 then 12 else h % 12) .. (if h < 12 then " AM" else " PM")
    end
    local function codigo(tempo: string, noite: boolean): string
        if tempo == "extrasunny" or tempo == "clear" then return if noite then "lua" else "sol" end
        if tempo == "clouds" then return if noite then "lua_nuvem" else "sol_nuvem" end
        return (if tempo == "overcast" then "nublado" elseif tempo == "drizzle" then "garoa" elseif tempo == "rain" then "chuva"
            elseif tempo == "thunder" then "tempestade" elseif tempo == "hail" then "granizo" elseif tempo == "hurricane" then "furacao"
            else "neblina")
    end
    local function ceu(tempo: string, hf: number): string
        local noite = noite_em(hf)
        if tempo == "hurricane" then return "furacao" elseif tempo == "thunder" or tempo == "hail" then return "tempestade"
        elseif tempo == "rain" or tempo == "drizzle" then return "chuva" elseif tempo == "fog" then return "neblina" end
        if tempo ~= "overcast" and (abs(hf - P.sol.nasce) < 0.6 or abs(hf - P.sol.poe) < 0.6) then return "poente" end
        if noite then return if tempo == "extrasunny" or tempo == "clear" then "noite" else "noite_nuvens" end
        return if tempo == "overcast" then "nublado" elseif tempo == "misty" then "neblina" elseif tempo == "clouds" then "dia_nuvens" else "dia"
    end

    -- ------------------------------------------------------------------ previsao (com erro de verdade)
    local POP = { extrasunny = 1, clear = 2, clouds = 9, overcast = 26, drizzle = 60, rain = 84, thunder = 88, hail = 90, hurricane = 100,
        fog = 4, misty = 5 }
    -- qual roteiro a previsao mostra para um dia: o certo (0) ou um errado (1). Conforme o dia chega
    -- perto, ela acerta: o mesmo sorteio com uma margem de erro cada vez menor.
    local function chance_chuva(t: number): number
        local num = floor(t / 24)
        local v = versao(num)
        local a = POP[tempo_em(t, v)] or 5
        a = max(a, (POP[tempo_em(t - 1, versao(floor((t - 1) / 24)))] or 0) * 0.45, (POP[tempo_em(t + 1, versao(floor((t + 1) / 24)))] or 0) * 0.5)
        local falta = max(num - hoje(), 0)
        a = lerp(a, normal(num).chuva * 100, 0.07 * falta) + (sorte(floor(t), 91) - 0.5) * 8
        return clamp(floor(a / 5 + 0.5) * 5, 0, 100)
    end
    function P.chance_tarde(): number -- chance de chuva entre 13h e 18h de hoje (0 a 1)
        local p = 0
        for h = 13, 18 do p = max(p, chance_chuva(hoje() * 24 + h)) end
        return p / 100
    end
    local function resumo_dia(num: number): any -- codigo, chance, minima e maxima previstas
        local v, falta = versao(num), max(num - hoje(), 0)
        local cont = { sol = 0, nuvem = 0, fechado = 0, garoa = 0, chuva = 0, raio = 0, furacao = 0 }
        local lo, hi, p = 99, -99, 0
        for h = 0, 23 do
            local t = num * 24 + h
            local w = tempo_em(t, v)
            local g = temp_em(t, w)
            lo, hi = min(lo, g), max(hi, g)
            if h >= 7 then
                p = max(p, chance_chuva(t))
                if w == "hurricane" then cont.furacao += 1 elseif w == "thunder" then cont.raio += 1 elseif w == "rain" then cont.chuva += 1
                elseif w == "drizzle" then cont.garoa += 1 end
                if h <= 18 then
                    if w == "extrasunny" or w == "clear" then cont.sol += 1 elseif w == "overcast" then cont.fechado += 1 elseif w == "clouds" then cont.nuvem += 1 end
                end
            end
        end
        local e = (sorte(num, 92) - 0.5) * 0.8 * falta
        local cod = if cont.furacao > 0 then "furacao" elseif cont.raio > 0 then "tempestade"
            elseif cont.chuva > 0 then (if cont.sol >= 5 then "chuva_sol" else "chuva") elseif cont.garoa > 0 then "garoa"
            elseif cont.fechado >= 5 then "nublado" elseif cont.nuvem >= 5 then "sol_nuvem" else "sol"
        return { cod = cod, p = p, min = floor(lo + e + 0.5), max = floor(hi + e + 0.5) }
    end

    -- proxima mudanca importante no tempo: comeco e fim da chuva nas proximas horas
    local function proxima_chuva(t: number): (number?, number?, string)
        local a, b, forte = nil, nil, "rain"
        for k = 0, 14 do
            local w = tempo_em(t + k)
            if MOLHADO[w] then
                a = a or (t + k)
                if w == "thunder" or w == "hurricane" then forte = w end
            elseif a then
                b = t + k
                break
            end
        end
        return a, b, forte
    end
    local function escrever_resumo(t: number, mx: number): string
        local h = t % 24
        local a, b, w = proxima_chuva(t)
        local cic, d = ciclone_em(t)
        if cic and d < 0 and d > -48 and (not cic.desvia or d < -26) then
            cic.nome = cic.nome or nome_ciclone(cic.num)
            return string.format(T("Furacão %s, categoria %d, a caminho: chegada em ~%d horas.", "Hurricane %s, category %d, on the way: arriving in ~%d hours."), cic.nome, cic.cat, floor(-d))
        end
        if a and a <= t then
            if b then return string.format(T("A chuva deve parar por volta das %s.", "Rain should stop around %s."), hh(b % 24)) end
            return T("Chuva pelas próximas horas.", "Rain for the next few hours.")
        end
        local nome = if w == "thunder" then T("Tempestades", "Storms") elseif w == "hurricane" then T("Furacão", "Hurricane") else T("Chuva", "Rain")
        if a then
            local quando = if a % 24 < h then T(" amanhã", " tomorrow") else ""
            if b then return string.format(T("%s%s das %s às %s. Máxima de %d°.", "%s%s from %s to %s. High of %d°."), nome, quando, hh(a % 24), hh(b % 24), mx) end
            return string.format(T("%s%s a partir das %s.", "%s%s from %s."), nome, quando, hh(a % 24))
        end
        local q, qd = queda(t), queda(t + 12)
        if qd - q > 3 then return string.format(T("Frente fria chegando: a temperatura cai %d° nas próximas horas.", "Cold front coming: temperatures drop %d° in the next hours."), floor(qd - q + 0.5)) end
        if h >= 18 or h < 5 then
            local r = resumo_dia(floor(t / 24) + (if h >= 18 then 1 else 0))
            return string.format(T("Noite sem chuva. %s: %d° de máxima, %d%% de chance de chuva.", "Dry night. %s: high of %d°, %d%% chance of rain."),
                if h >= 18 then T("Amanhã", "Tomorrow") else T("Hoje", "Today"), r.max, r.p)
        end
        local pl = plano(hoje())
        if pl.tipo == "nublado" then return string.format(T("Dia nublado, sem chuva forte. Máxima de %d°.", "Cloudy day, no heavy rain. High of %d°."), mx) end
        return string.format(T("Sol e poucas nuvens, sem chuva. Máxima de %d°.", "Sunny with few clouds and no rain. High of %d°."), mx)
    end

    -- ------------------------------------------------------------------ alertas em vigor
    local function alertas(t: number): { any }
        local l: { any } = {}
        local function por(n: number, ic: string, titulo: string, texto: string, curto: string?)
            if #l < 6 then table.insert(l, { nivel = n, icone = ic, titulo = titulo, texto = texto, curto = curto or texto }) end
        end
        local px, py = ctx.pos.x, ctx.pos.y
        if tor.ativo and tor.descida >= 0.95 then
            local onde, km = direcao_cardinal(tor.x - px, tor.y - py), dec(tor.dist / 1000)
            if sc.origem == "tromba" then
                por(2, "t_tornado", T("Tromba-d'água", "Waterspout"),
                    string.format(T("Tornado sobre a água a %s km ao %s. Saia do mar; se vier para a praia, entre num prédio.", "Tornado over water %s km to the %s. Leave the water; if it comes ashore, get inside a building."), km, onde),
                    string.format(T("A %s km ao %s. Saia do mar.", "%s km to the %s. Leave the water."), km, onde))
            else
                -- a nota F so existe depois da vistoria: durante, o servico de meteorologia informa o vento do radar
                por(3, "t_tornado", T("Tornado no chão", "Tornado on the ground"),
                    string.format(T("A %s km ao %s, indo para %s. Radar estima ventos de %s km/h. Vá para um cômodo interno, longe de janelas.", "%s km to the %s, moving %s. Radar estimates winds of %s km/h. Get into an interior room, away from windows."),
                        km, onde, direcao_cardinal(sc.vx, sc.vy), ctx.EF[tor.ef].kmh),
                    string.format(T("A %s km ao %s. Entre agora!", "%s km to the %s. Get inside now!"), km, onde))
            end
        elseif sc.ativa and sc.aviso_rotacao then
            local mx, my = sc.x + tor.ox - px, sc.y + tor.oy - py -- de onde o funil desce
            local onde, km = direcao_cardinal(mx, my), dec(math.sqrt(mx * mx + my * my) / 1000)
            por(3, "t_tornado", T("Aviso de tornado", "Tornado warning"),
                string.format(T("Rotação forte a %s km ao %s. Procure abrigo.", "Strong rotation %s km to the %s. Take shelter."), km, onde),
                string.format(T("Rotação forte a %s km ao %s.", "Strong rotation %s km to the %s."), km, onde))
        end
        local c, d = ciclone_em(t)
        if c then
            local fim = 6 + c.cat
            c.nome = c.nome or nome_ciclone(c.num)
            if c.desvia and d >= -26 then
                por(1, "t_vento", T("Furacão desviou", "Hurricane turned away"), T("Ele passa longe da costa. Vento forte e mar perigoso até amanhã.", "It is passing offshore. Strong wind and dangerous surf until tomorrow."),
                    T("Passa longe, mas o mar está perigoso.", "Passing offshore, but dangerous surf."))
            elseif d < -48 then
                por(1, "t_furacao", T("Furacão no Atlântico", "Hurricane in the Atlantic"),
                    string.format(T("%s pode chegar a Leonida em %d dias. Chance: %d%%.", "%s could reach Leonida in %d days. Chance: %d%%."), c.nome, floor(-d / 24 + 0.5), floor((40 + (d + 120) * 0.35) / 5) * 5),
                    string.format(T("Pode chegar em %d dias.", "Could arrive in %d days."), floor(-d / 24 + 0.5)))
            elseif d < -24 then
                por(2, "t_furacao", T("Vigilância de furacão", "Hurricane watch"),
                    string.format(T("%s, categoria %d, chega em ~%d horas. Abasteça o carro e guarde água.", "%s, category %d, arrives in ~%d hours. Fill up the car and store water."), c.nome, c.cat, floor(-d)),
                    string.format(T("Categoria %d, chega em ~%d horas.", "Category %d, about %d hours away."), c.cat, floor(-d)))
            elseif d < 0 then
                por(3, "t_furacao", T("Alerta de furacão", "Hurricane warning"),
                    string.format(T("%s, categoria %d, chega em ~%d horas. Ventos de até %d km/h.", "%s, category %d, arrives in ~%d hours. Winds up to %d km/h."), c.nome, c.cat, max(floor(-d), 1), floor(VMAX[c.cat] * 3.6 / 5) * 5),
                    string.format(T("Categoria %d, chega em ~%d horas.", "Category %d, about %d hours away."), c.cat, max(floor(-d), 1)))
            elseif d < fim then
                por(3, "t_furacao", string.format(T("Furacão %s, categoria %d", "Hurricane %s, category %d"), c.nome, c.cat),
                    if furacao.olho then T("O olho está passando. Fique dentro: o vento volta do outro lado.", "The eye is overhead. Stay inside: the wind returns from the other side.")
                    else T("Ventos destruidores. Fique longe das janelas até passar.", "Destructive winds. Stay away from windows until it passes."),
                    if furacao.olho then T("O olho está passando: fique dentro.", "The eye is overhead: stay inside.") else T("Fique dentro, longe das janelas.", "Stay inside, away from windows."))
            elseif d < fim + 6 then
                por(2, "t_furacao", T("Furacão se afastando", "Hurricane moving away"), T("Ainda há chuva forte, fios caídos e ruas alagadas.", "Heavy rain, downed lines and flooded streets remain."),
                    T("Fios caídos e ruas alagadas.", "Downed lines and flooded streets."))
            else
                por(1, "t_furacao", T("Cidade sem luz", "Power still out"), T("Os consertos levam dias. Muitos postos estão sem combustível.", "Repairs take days. Many gas stations are out of fuel."),
                    T("Os consertos levam dias.", "Repairs will take days."))
            end
        end
        if sc.ativa and sc.fase == "madura" and not sc.aviso_rotacao and sc.origem ~= "tromba" then
            por(2, if sc.tipo == "granizo" then "t_granizo" else "t_tempestade", T("Tempestade severa", "Severe thunderstorm"),
                string.format(T("Supercélula a %s km ao %s%s.", "Supercell %s km to the %s%s."), dec(sc.dist / 1000), direcao_cardinal(sc.x - px, sc.y - py),
                    if sc.tipo == "granizo" then T(", com granizo", ", with hail") else T(", com vento forte e raios", ", with strong wind and lightning")),
                string.format(T("A %s km ao %s%s.", "%s km to the %s%s."), dec(sc.dist / 1000), direcao_cardinal(sc.x - px, sc.y - py),
                    if sc.tipo == "granizo" then T(", com granizo", ", with hail") else T(", com raios", ", with lightning")))
        elseif met.vigilancia_tornado then
            por(2, "t_tornado", T("Vigilância de tornado", "Tornado watch"), T("O ar de hoje pode formar tornados. Fique atento aos avisos.", "Today's air can form tornadoes. Watch for warnings."),
                T("Pode haver tornado hoje: atenção.", "Tornadoes possible today: stay alert."))
        end
        if met.tempo == "thunder" and not sc.ativa then
            por(1, "t_tempestade", T("Tempestade com raios", "Thunderstorm"), T("Saia da água e do descampado. O carro fechado protege.", "Leave the water and open areas. A closed car protects you."),
                T("Saia da água e do descampado.", "Leave the water and open areas."))
        end
        if P.chuva_mm >= 60 then
            por(if P.chuva_mm >= 110 then 2 else 1, "t_chuva", T("Ruas alagadas", "Flooded streets"),
                string.format(T("Já choveu %d mm hoje. Evite ruas baixas e dirija devagar.", "%d mm of rain so far today. Avoid low streets and drive slowly."), floor(P.chuva_mm)),
                string.format(T("%d mm hoje. Evite ruas baixas.", "%d mm today. Avoid low streets."), floor(P.chuva_mm)))
        end
        local rei_de, rei_ate = P.rei_hoje(hoje() * 24 + (P.hf or 12))
        if rei_de and rei_ate and not c then -- alaga de sol a sol, sem uma gota de chuva
            local curta = hh(rei_de) == hh(rei_ate) -- menos de uma hora cheia: "das 23h as 23h" nao diz nada
            local quando = if curta then string.format(T("Por volta das %s", "Around %s"), hh(rei_de)) else string.format(T("Das %s às %s", "From %s to %s"), hh(rei_de), hh(rei_ate))
            por(1, "u_onda", T("Maré muito alta", "King tide"),
                quando .. T(" a água pode subir pelos bueiros e alagar ruas baixas perto do mar, mesmo com sol.", " water may rise through storm drains and flood low streets near the shore, even in sunshine."),
                quando .. T(": ruas baixas alagadas.", ": flooding on low streets."))
        end
        if met.sensacao >= 40.5 then
            por(2, "t_calor", T("Calor perigoso", "Dangerous heat"), string.format(T("Sensação de %d°. Beba água e fique na sombra das 11h às 16h.", "Feels like %d°. Drink water and stay in the shade from 11 AM to 4 PM."), floor(met.sensacao + 0.5)),
                string.format(T("Sensação de %d°. Fique na sombra.", "Feels like %d°. Stay in the shade."), floor(met.sensacao + 0.5)))
        elseif met.sensacao >= 38 then
            por(1, "t_calor", T("Calor forte", "Strong heat"), string.format(T("Sensação de %d°. Beba água mesmo sem sede.", "Feels like %d°. Drink water even if you're not thirsty."), floor(met.sensacao + 0.5)),
                string.format(T("Sensação de %d°. Beba água.", "Feels like %d°. Drink water."), floor(met.sensacao + 0.5)))
        end
        if met.sensacao <= 9 then
            por(1, "t_lua", T("Frio fora do normal", "Unusual cold"), string.format(T("Sensação de %d°. Vista um casaco ao sair.", "Feels like %d°. Wear a jacket outside."), floor(met.sensacao + 0.5)),
                string.format(T("Sensação de %d°. Vista um casaco.", "Feels like %d°. Wear a jacket."), floor(met.sensacao + 0.5)))
        end
        if met.tempo == "fog" then
            por(1, "t_neblina", T("Neblina densa", "Dense fog"), T("Visibilidade baixa. Dirija devagar e com farol baixo.", "Low visibility. Drive slowly with low beams."),
                T("Dirija devagar, com farol baixo.", "Drive slowly with low beams."))
        end
        local rf = P.risco_fogo()
        if rf >= 0.55 then
            por(if rf >= 0.8 then 2 else 1, "t_calor", T("Perigo de queimada", "Red flag warning"), T("Mato seco, ar seco e vento. Não acenda fogo ao ar livre e não jogue bituca pela janela.", "Dry brush, dry air and wind. No open flames, and don't throw cigarettes out the window."),
                T("Mato seco: não acenda fogo.", "Dry brush: no open flames."))
        end
        if (P.poeira or 0) > 0.6 then
            por(1, "t_neblina", T("Poeira do Saara", "Saharan dust"), T("Nuvem de pó vinda da África. Ar seco, céu leitoso e poucas pancadas de chuva.", "A plume of dust from Africa. Dry air, milky sky and few showers."),
                T("Ar seco e céu leitoso.", "Dry air and a milky sky."))
        end
        if sargaco(hoje()) >= 0.6 then
            por(1, "u_onda", T("Algas nas praias do leste", "Seaweed on east beaches"), T("Muito sargaço na areia. Ele cheira forte quando apodrece e atrai moscas.", "Lots of sargassum on the sand. It smells strong as it rots and draws flies."),
                T("Muito sargaço na areia.", "Lots of sargassum on the sand."))
        end
        local bd = P.bandeira
        if (bd == "vermelha" or bd == "dupla") and not c then
            por(1, "u_onda", if bd == "dupla" then T("Mar fechado para banho", "Water closed to swimmers") else T("Mar perigoso", "Dangerous surf"),
                T("Ondas fortes e corrente de retorno. Se for puxado, nade paralelo à praia.", "Strong waves and rip currents. If pulled out, swim parallel to shore."),
                T("Ondas fortes e corrente de retorno.", "Strong waves and rip currents."))
        end
        -- um super no Pacifico dura meses: fica no fim da lista, so como informacao (nivel 0: nao acende a bolinha nem toma o lugar do aviso do dia)
        local caso = P.ciclo()
        if caso == "super_nino" or caso == "super_nina" then
            local _, m = ano_mes(hoje())
            local fria = m >= 11 or m <= 4
            por(0, if caso == "super_nino" then "t_tempestade" else "t_calor", if caso == "super_nino" then "Super El Niño" else "Super La Niña",
                if caso == "super_nino" then (if fria then T("Inverno de muita chuva e risco maior de tornado. Olhe a previsão antes de sair.", "A very rainy winter with a higher tornado risk. Check the forecast before heading out.")
                    else T("Menos furacões nesta temporada. O próximo inverno deve ter muita chuva e tempestade.", "Fewer hurricanes this season. Next winter should bring a lot of rain and storms."))
                else (if fria or m == 5 then T("Inverno muito seco: o mato queima fácil. Não faça fogo ao ar livre.", "A very dry winter: brush burns easily. No open fires outdoors.")
                    else T("Temporada de furacões mais forte. Tenha água, comida e pilhas em casa.", "A stronger hurricane season. Keep water, food and batteries at home.")))
        end
        return l
    end
    P.alertas = alertas

    -- ------------------------------------------------------------------ dados completos para o app
    local cache = { em = "", dias = nil :: any, horas = nil :: any, hoje = nil :: any }
    local function tempo_visto(): string -- o que se ve da janela: ceu nublado com agua caindo e chuva
        local w, c = met.tempo, nivel_chuva()
        if c > 0.3 and (w == "drizzle" or not MOLHADO[w]) then return "rain" end
        return if c > 0.05 and not MOLHADO[w] then "drizzle" else w
    end
    local function atualizar_cache(t: number)
        local passo10 = floor(t * 6) .. "/" .. arrumou -- a previsao muda a cada 10 minutos do jogo (ou na hora, se a pessoa trocou o Pacifico no menu)
        if cache.em == passo10 then return end
        cache.em = passo10
        local t0, n0 = floor(t), hoje()
        local hs = {}
        for i = 0, 24 do
            local th = t0 + i
            local w = if i == 0 then tempo_visto() elseif no_olho(th) then "hurricane" else tempo_em(th, versao(floor(th / 24)))
            local h = th % 24
            hs[i + 1] = { h = h, cod = codigo(w, noite_em(h + 0.5)), p = if i == 0 and nivel_chuva() > 0.1 then 100 else chance_chuva(th),
                t = floor((if i == 0 then met.temp else temp_em(th, w)) + 0.5), txt = CURTO[w] or "" }
        end
        local ds = {}
        for i = 0, 6 do
            local r = resumo_dia(n0 + i)
            local m, d = data(n0 + i)
            r.nome = if i == 0 then T("Hoje", "Today") else SEMANA_C[dia_semana(n0 + i)]
            r.data = if INGLES then string.format("%d/%d", m, d) else string.format("%02d/%02d", d, m)
            ds[i + 1] = r
        end
        ds[1].max, ds[1].min = max(ds[1].max, floor(met.temp + 0.5)), min(ds[1].min, floor(met.temp + 0.5))
        cache.horas, cache.dias, cache.estacao, cache.pacifico = hs, ds, estacao_app(), pacifico_app()
    end

    local FASES = { [0] = T("Lua nova", "New moon"), T("Lua crescente", "Waxing crescent"), T("Quarto crescente", "First quarter"),
        T("Crescente gibosa", "Waxing gibbous"), T("Lua cheia", "Full moon"), T("Minguante gibosa", "Waning gibbous"),
        T("Quarto minguante", "Last quarter"), T("Lua minguante", "Waning crescent") }
    local BANDEIRAS = {
        verde = { T("Bandeira verde: mar calmo", "Green flag: calm sea"), T("Bom para nadar, com salva-vidas.", "Good for swimming near a lifeguard.") },
        amarela = { T("Bandeira amarela: cuidado", "Yellow flag: caution"), T("Ondas médias: não vá para o fundo.", "Moderate surf: don't go deep.") },
        vermelha = { T("Bandeira vermelha: perigo", "Red flag: danger"), T("Correnteza forte: fique na areia.", "Strong currents: stay on the sand.") },
        dupla = { T("Mar fechado para banho", "Water closed to the public"), T("Raios ou mar violento: saia da água.", "Lightning or violent surf: stay out.") },
    }

    -- bicho na agua: a roxa sobe junto com a que diz como esta o mar
    local COM_ROXA = { verde = T("Bandeiras verde e roxa", "Green and purple flags"), amarela = T("Bandeiras amarela e roxa", "Yellow and purple flags"),
        vermelha = T("Bandeiras vermelha e roxa", "Red and purple flags") }

    function P.dados(): any
        conferir_cache()
        local hf = P.hf or 12
        local num = hoje()
        local t = num * 24 + hf
        atualizar_cache(t)
        local hj = cache.dias[1]
        local noite = noite_em(hf)
        local tornado = tor.ativo and tor.descida > 0.5 and tor.dist < 12000
        local v = P.vento * 3.6
        local uv = floor(uv_em(hf, met.tempo) + 0.5)
        local uv_max = floor(uv_em((P.sol.nasce + P.sol.poe) / 2, plano(num).H[14]) + 0.5)
        local chuva = nivel_chuva()
        local ic = tempo_visto()
        local vis_km = if ic == "fog" then 0.3 elseif ic == "misty" then 3 elseif ic == "hurricane" then 0.5
            elseif chuva > 0.7 then 1.8 elseif chuva > 0.3 then 4 elseif chuva > 0.05 then 8 else 16 - 11 * (P.poeira or 0)
        local empoeirado = (P.poeira or 0) > 0.28 and (ic == "extrasunny" or ic == "clear" or ic == "clouds")
        local alrt = alertas(t)
        -- dica do dia
        local dica
        local cic, cd = ciclone_em(t)
        if cic and cd < 0 and not cic.desvia then dica = T("Encha o tanque, guarde água e comida e tire tudo da varanda antes do furacão.", "Fill the tank, store water and food and clear the porch before the hurricane.")
        elseif ic == "thunder" then dica = T("Se ouvir o trovão, o raio já pode cair perto. Espere 30 minutos depois do último.", "If you hear thunder, lightning can strike near you. Wait 30 minutes after the last one.")
        elseif met.sensacao >= 36 then dica = T("Beba água mesmo sem sede e não deixe ninguém no carro parado no sol.", "Drink water even if not thirsty, and never leave anyone in a car parked in the sun.")
        elseif uv >= 8 then dica = string.format(T("UV %d: sem protetor, a pele queima em cerca de %d minutos.", "UV %d: without sunscreen, skin burns in about %d minutes."), uv, floor(200 / uv))
        elseif empoeirado then dica = T("O pó vem da África e deixa o ar seco. Quem tem asma sofre mais; o pôr do sol fica alaranjado.", "The dust comes from Africa and dries the air. Rough on asthma, but sunsets turn orange.")
        elseif met.temp < 14 then dica = T("Dia frio para Leonida: leve um casaco, principalmente se estiver molhado.", "Cold day for Leonida: bring a jacket, especially if you're wet.")
        elseif hf > P.sol.poe - 2.5 and hf < P.sol.poe and not MOLHADO[ic] then dica = string.format(T("Pôr do sol às %s: boa hora para a praia e para pescar.", "Sunset at %s: a good time for the beach and for fishing."), hm(P.sol.poe))
        else dica = T("Pista fica mais lisa nos primeiros minutos de chuva: a água levanta o óleo do asfalto.", "Roads are slickest in the first minutes of rain: water lifts the oil off the asphalt.") end
        -- lua
        local idade = idade_lua(t)
        local cheia = floor((MES_LUA / 2 - idade) % MES_LUA + 0.5)
        local fase = floor(idade / MES_LUA * 8 + 0.5) % 8
        -- mare
        local fm, W = fase_mare(t), 2 * pi / 12.4206
        local ate_alta, ate_baixa = ((-fm) % (2 * pi)) / W, ((pi - fm) % (2 * pi)) / W
        local mare, rot = {}, {}
        for i = 0, 12 do mare[i + 1] = clamp(0.5 + altura_mare(t + i) / 1.2, 0, 1) end
        for i = 0, 4 do rot[i + 1] = if i == 0 then T("Agora", "Now") else hh(hf + i * 3) end
        local onda = P.onda or 0.4
        local g = P.gente or 0
        local melhor, mh = -1, hf
        for k = 0, 14 do
            local s = pesca_em(t + k)
            if s > melhor then melhor, mh = s, (hf + k) % 24 end
        end
        local pesca = pesca_em(t)
        local bd = P.bandeira or "verde"
        local roxa = P.roxa == true and bd ~= "dupla"
        local frio = cal.mes >= 11 or cal.mes <= 4
        local texto_roxa = if bd == "vermelha" then T("Correnteza e queimaduras: fique na areia.", "Currents and stings: stay on the sand.")
            elseif frio then T("Caravelas na água: não toque nelas.", "Man o' war in the water: don't touch.") else T("Águas-vivas na água: olhe antes de entrar.", "Jellyfish in the water: look before you swim.")
        local pista = met.pista_txt or { if chuva > 0.1 then T("Molhada", "Wet") else T("Seca", "Dry"), "" }
        local raio = { "–", T("Nenhum por perto", "None nearby") }
        if met.raio_em and agora() - met.raio_em < 900 then
            local s = agora() - met.raio_em
            raio = { dec(met.raio_km or 0) .. " km", if s < 60 then T("agora há pouco", "just now") else string.format(T("há %d min", "%d min ago"), floor(s / 60)) }
        end
        local m, dm = data(num)
        local min_luz = floor((P.sol.poe - P.sol.nasce) * 60 + 0.5)
        local sens_sub = if met.sensacao - met.temp > 2 then T("Umidade aumenta", "Humidity adds") elseif met.sensacao - met.temp < -1.5 then T("Vento esfria", "Wind cools") else T("Igual ao ar", "Same as the air")
        return {
            en = INGLES, hora = hf, lugar = L(if gps.bairro ~= "" then gps.bairro else "Leonida"),
            data = if INGLES then string.format("%s, %s %d", SEMANA[dia_semana(num)], MES[m], dm) else string.format("%s, %d de %s", SEMANA[dia_semana(num)], dm, MES[m]),
            cod = if tornado then "tornado" else codigo(ic, noite), ceu = if tornado then "tempestade" else ceu(ic, hf),
            texto = if tornado then (if sc.origem == "tromba" then T("Tromba-d'água por perto", "Waterspout nearby") else T("Tornado por perto", "Tornado nearby"))
                elseif empoeirado then T("Céu com poeira do Saara", "Hazy with Saharan dust") else TEMPOS[ic].nome,
            noite = noite, chuva = chuva, raios = ic == "thunder" or ic == "hurricane" or (sc.ativa and sc.dist < 9000), vento_n = v,
            t = floor(met.temp + 0.5), max = hj.max, min = hj.min, resumo = escrever_resumo(t, hj.max), alertas = alrt,
            horas = cache.horas, dias = cache.dias, dir8 = floor(((P.dir + 180) % 360 + 22.5) / 45) % 8,
            quadros = {
                sens = { floor(met.sensacao + 0.5) .. "°", sens_sub },
                umid = { floor(met.ur + 0.5) .. "%", if met.orvalho >= 20 then T("Ar abafado", "Muggy air") elseif met.ur < 45 or met.orvalho < 8 then T("Ar seco", "Dry air") else T("Agradável", "Comfortable") },
                vento = { floor(v + 0.5) .. " km/h", T("de ", "from ") .. dir_txt(P.dir) },
                uv = { tostring(uv), if noite then T("Sem sol", "No sun") elseif uv >= 11 then T("Extremo", "Extreme") elseif uv >= 8 then T("Muito alto", "Very high")
                    elseif uv >= 6 then T("Alto", "High") elseif uv >= 3 then T("Moderado", "Moderate") else string.format(T("Baixo, máx. %d hoje", "Low, max %d today"), uv_max) },
                orvalho = { floor(met.orvalho + 0.5) .. "°", if met.orvalho >= 24 then T("Muito abafado", "Oppressive") elseif met.orvalho >= 20 then T("Abafado", "Humid") elseif met.orvalho >= 13 then T("Confortável", "Pleasant") else T("Seco", "Dry") },
                pressao = { floor(met.pressao + 0.5) .. " hPa", if met.pressao < 1000 then T("Muito baixa", "Very low") elseif met.pressao < 1011 then T("Caindo: instável", "Falling: unsettled") elseif met.pressao > 1019 then T("Alta: tempo firme", "High: fair weather") else T("Normal", "Normal") },
                visib = { (if vis_km < 1 then floor(vis_km * 1000) .. " m" else dec(vis_km, if vis_km < 3 then 1 else 0) .. " km"), if vis_km < 1 then T("Muito baixa", "Very poor") elseif vis_km < 5 then T("Reduzida", "Reduced") else T("Boa", "Good") },
                pista = pista, raio = raio,
                chuva_dia = { dec(P.chuva_mm, if P.chuva_mm >= 10 then 0 else 1) .. " mm", if P.chuva_mm < 0.5 then T("Dia seco até agora", "Dry so far") elseif P.chuva_mm < 25 then T("Chuva normal", "Normal rain") else T("Muita chuva", "Heavy rain") },
            },
            sol = { nasce = P.sol.nasce, poe = P.sol.poe, nasce_txt = hm(P.sol.nasce), poe_txt = hm(P.sol.poe),
                dura = string.format(T("%d h %d min de luz", "%d h %d min of light"), floor(min_luz / 60), min_luz % 60) },
            estacao = cache.estacao, pacifico = cache.pacifico, dica = dica, tempestades = (function()
                local g = if ctx.ganchos then ctx.ganchos.tor else nil
                if not g or not g.para_app then return nil end
                local ok, r = pcall(g.para_app)
                return if ok then r else nil
            end)(),
            mar = {
                bandeira = bd, roxa = roxa, titulo = if roxa then COM_ROXA[bd] else BANDEIRAS[bd][1], texto = if roxa then texto_roxa else BANDEIRAS[bd][2], mare = mare, horas = rot,
                mare_txt = if ate_alta < ate_baixa then T("Subindo", "Rising") else T("Descendo", "Falling"),
                alta = T("Cheia às ", "High at ") .. hm(hf + ate_alta), baixa = T("Baixa às ", "Low at ") .. hm(hf + ate_baixa),
                agua = { floor(met.mar + 0.5) .. "°", if met.mar >= 28 then T("Morna", "Warm") elseif met.mar >= 25 then T("Agradável", "Pleasant") else T("Fresca", "Cool") },
                ondas = { dec(onda) .. " m", if onda < 0.5 then T("Mar calmo", "Calm sea") elseif onda < 0.9 then T("Ondas pequenas", "Small waves") elseif onda < 1.5 then T("Mar mexido", "Choppy") elseif onda < 3 then T("Ondas fortes", "Strong waves") else T("Mar violento", "Violent sea") },
                pesca = { if pesca >= 0.72 then T("Ótima", "Great") elseif pesca >= 0.5 then T("Boa", "Good") elseif pesca >= 0.32 then T("Regular", "Fair") else T("Fraca", "Poor"),
                    T("Melhor às ", "Best at ") .. hh(mh) },
                gente = { if g >= 0.72 then T("Lotada", "Packed") elseif g >= 0.45 then T("Cheia", "Busy") elseif g >= 0.22 then T("Movimentada", "Lively") elseif g >= 0.06 then T("Tranquila", "Quiet") else T("Vazia", "Empty"),
                    if MOLHADO[ic] then T("A chuva esvaziou", "Rain cleared it") elseif noite then T("Enche de manhã", "Busy by morning") else T("Pico às 14h", "Peak at 2 PM") },
            },
            lua = { fase = fase, nome = FASES[fase], luz = string.format(T("%d%% iluminada", "%d%% lit"), floor((1 - cos(2 * pi * idade / MES_LUA)) * 50 + 0.5)),
                cheia = if cheia == 0 or cheia >= 29 then T("Lua cheia hoje", "Full moon tonight") elseif cheia == 1 then T("Cheia amanhã", "Full tomorrow") else string.format(T("Cheia em %d dias", "Full in %d days"), cheia) },
        }
    end

    -- quantos segundos reais dura uma hora do jogo (medido em 24/12/2026: 5 s por minuto, 300 s por hora); quem diz e o proprio jogo
    local dura_hora, prox_dura = 300, 0.0
    function P.seg_hora(): number
        if agora() >= prox_dura then
            prox_dura = agora() + 20
            local ok, ms = nat("CLOCK::GET_MILLISECONDS_PER_GAME_MINUTE", "->i32")
            if ok and type(ms) == "number" and ms >= 200 and ms <= 120000 then dura_hora = ms * 0.06 end
        end
        return dura_hora
    end

    -- resumo pequeno para os outros scripts do mod (moradores, sentidos)
    function P.estado(): any
        if sem_data() then return { en = INGLES } end -- abrindo o jogo: sem o numero do dia os outros scripts esperam
        local hf = P.hf or 12
        local s = dia_semana(hoje())
        local e: any = { en = INGLES, num = hoje(), hf = hf, seg_hora = P.seg_hora(), tempo = met.tempo, temp = met.temp, sens = met.sensacao, ur = met.ur, vento = P.vento, dir = P.dir,
            chuva = nivel_chuva(), noite = noite_em(hf), nasce = P.sol.nasce, poe = P.sol.poe, fds = s == 0 or s == 6, semana = s,
            furacao = if furacao.ativo then furacao.fase else "", olho = furacao.olho == true, sem_luz = P.sem_luz == true, apos_furacao = P.apos_furacao, cat_furacao = if P.apos_furacao then furacao.categoria else nil,
            falta_furacao = if P.furacao and not P.furacao.desvia then P.furacao.faltam else 999,
            tornado = if tor.ativo and tor.descida > 0.5 then tor.dist else 1e6, tx = tor.x, ty = tor.y,
            tor_ef = if tor.ativo then tor.ef or 0 else 0, tromba = tor.ativo and sc.origem == "tromba",
            tempestade = if sc.ativa then sc.fase else nil, tfase = if tor.ativo then tor.fase else nil, mx = sc.x + tor.ox, my = sc.y + tor.oy, -- de onde o funil desce
            gente = P.gente or 0, bandeira = P.bandeira or "verde", roxa = P.roxa == true, mare_rei = mare_rei(hoje() * 24 + hf), mare_m = if ctx.ganchos and ctx.ganchos.real and ctx.ganchos.real.mar then ctx.ganchos.real.mar.h else 0, onda = P.onda or 0.4, bairro = gps.bairro, molhado = nec.molhado or 0,
            raio_seg = if met.raio_em then agora() - met.raio_em else 1e6, raio_km = met.raio_km or 99, sal = sal,
            estacao = clima.estacao or "su", mes = cal.mes, dia = cal.dia, ano = (ano_mes(hoje())), poeira = P.poeira or 0, sargaco = sargaco(hoje()), secura = secura(hoje()),
            risco_fogo = P.risco_fogo(), severo = met.dia_severo == true, pacifico = P.ciclo(), pacifico_t = grau_pacifico(hoje()) }
        e.sx, e.sy, e.sz = P.sol_dir(hf) -- de onde vem o sol e quanto ele esquenta (0 a 1)
        e.sf = P.sol_aqui(hf)
        for k, f in pairs(P.campos) do e[k] = f() end
        return e
    end
    pcall(vise.exports.provide, "leonida.tempo", function() return P.dados() end)
    pcall(vise.exports.provide, "leonida.estado", function() return P.estado() end)
    return P
end
