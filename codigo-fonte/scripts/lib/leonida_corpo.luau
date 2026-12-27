-- Leonida Viva: o corpo de verdade (24/12/2026). Carregado pelo script principal.
--  * Sono: conta as horas acordado. Depois de 20 h o corpo pesa, a vista escurece nas bordas; depois
--    de 34 h os olhos fecham sozinhos por um instante (perigoso no volante). Dormir zera.
--  * Cafe: tira o sono por umas 5 horas do jogo e depois cobra. Cafe demais da tremedeira.
--  * Alcool: cada dose sobe, o corpo elimina devagar; tontura, sede, e ressaca no dia seguinte.
--  * Gripe: ficar molhado e com frio por muito tempo; aparece horas depois e dura cerca de um dia
--    (repouso e casa quente encurtam). Febre, cansaco, espirros.
--  * Comida estragada: quanto mais dias o assado ficou na mochila, maior o risco de passar mal.
--  * Carro parado no sol vira forno; com o motor ligado o ar esfria aos poucos.
-- Os efeitos vao para as necessidades do script principal (sede, energia, temperatura, passo).
return function(ctx: any)
    local CFG, met, nec, cal, campo = ctx.CFG, ctx.met, ctx.nec, ctx.cal, ctx.campo
    local G = ctx.ganchos
    local agora, log, nat, chamar, F, id, T, clamp, lerp = ctx.agora, ctx.log, ctx.nat, ctx.chamar, ctx.F, ctx.id, ctx.T,
        ctx.clamp, ctx.lerp
    -- recados do corpo saem na caixa de dica do proprio jogo
    local function avisar(texto: string, _r: number, _g: number, _b: number, seg: number?) G.dica(texto, texto, 20, seg) end
    local em_veiculo, veiculo_do, velocidade, abrigado, em_casa_propria = ctx.em_veiculo, ctx.veiculo_do, ctx.velocidade,
        ctx.abrigado, ctx.em_casa_propria
    local rand, floor, max, min, abs, exp = math.random, math.floor, math.max, math.min, math.abs, math.exp

    -- lidos pelas necessidades: multiplicadores e somas
    local C: any = { erros = 0, energia_k = 1.0, sede_k = 1.0, fome_k = 1.0, febre = 0.0, passo_k = 1.0, folego = 0.0, estado = "", carro_temp = 23.0 }
    -- estado do corpo (horas contadas no relogio do jogo)
    local s: any = { acordado = 5.0, cafe_ate = 0, cafes = 0, cafe_em = 0, alcool = 0.0, pico = 0.0, ressaca_ate = 0,
        frio = 0.0, gripe_ini = 0, gripe_fim = 0, intox_ini = 0, intox_fim = 0, protetor_ate = 0 }
    do
        local g = vise.storage.get("corpo")
        if type(g) == "table" then
            for k, v in pairs(s) do if type(g[k]) == "number" then s[k] = g[k] end end
        end
    end
    function C.guardar()
        local o = {}
        for k, v in pairs(s) do o[k] = floor(v * 100 + 0.5) / 100 end
        pcall(vise.storage.set, "corpo", o)
    end
    local function hora_abs(): number
        local p = G.prev
        return (cal.num or cal.ano_dia) * 24 + (if p and p.hf then p.hf else math.max(cal.ultima_hora, 0))
    end
    local ultimo_t: number? = nil
    -- datas do futuro (carregou um save mais antigo): recomeca essas contas
    local function conferir_datas(t: number)
        for _, k in ipairs({ "cafe_ate", "ressaca_ate", "gripe_fim", "intox_fim", "protetor_ate" }) do
            if s[k] > t + 72 then s[k] = 0 end
        end
        if s.gripe_ini > t + 24 then s.gripe_ini, s.gripe_fim = 0, 0 end
        if s.intox_ini > t + 24 then s.intox_ini, s.intox_fim = 0, 0 end
    end

    -- ------------------------------------------------------------------ o que entra no corpo
    local COMIDA_RUA = { comida = true } -- lanche de pacote e fruta (tipo "lanche") nao estragam
    function C.consumiu(tipo: string, dias: number?)
        if not CFG.corpo_real or not CFG.necessidades then return end
        local t = hora_abs()
        if tipo == "cafe" then
            s.cafes = if t - s.cafe_em > 6 then 1 else s.cafes + 1
            s.cafe_em, s.cafe_ate = t, t + 5
            if s.cafes >= 4 then avisar(T("Café demais: coração acelerado e mãos tremendo.", "Too much coffee: racing heart and shaky hands."), 1, 0.8, 0.5, 5) end
        elseif tipo == "alcool" then
            s.alcool = min(3.2, s.alcool + 0.24)
            s.pico = max(s.pico, s.alcool)
            if s.alcool > 0.6 and s.alcool - 0.24 <= 0.6 then avisar(T("O álcool bateu. Não dirija.", "The alcohol kicked in. Don't drive."), 1, 0.8, 0.6, 6) end
        elseif tipo == "assado" or COMIDA_RUA[tipo] then
            local d = dias or 0
            local risco = if tipo ~= "assado" then 0.012 elseif d <= 0 then 0.01 elseif d == 1 then 0.08 elseif d == 2 then 0.35 else 0.75
            if s.intox_fim < t and rand() < risco then
                s.intox_ini = t + 1 + rand() * 2.5
                s.intox_fim = s.intox_ini + 5 + rand() * 5
                C.vomitos = 0
                log(string.format("corpo: comida estragada, passa mal em %.1f h", s.intox_ini - t))
            end
        end
        C.guardar()
    end
    -- o jogador passou protetor (cena do proprio jogo): protege do sol por 2 horas do jogo
    local PROTETOR = {}
    for _, n in ipairs({ "stand_applysuntanlotion", "sit_ground_applysuntanlotion", "sit_beachchair_applysuntanlotion" }) do
        PROTETOR[vise.joaat(n) % 4294967296] = true
    end
    function C.cenario(codigo: number)
        if PROTETOR[codigo] and s.protetor_ate < hora_abs() + 1.5 then
            s.protetor_ate = hora_abs() + 2
            avisar(T("Protetor solar passado: protege por umas 2 horas.", "Sunscreen on: protects for about 2 hours."), 0.8, 0.95, 1, 5)
        end
    end
    function C.com_protetor(): boolean return s.protetor_ate > hora_abs() end

    -- dormiu (ou o tempo pulou): bem = cama ou acampamento perto do fogo
    function C.dormiu(horas: number, bem: boolean)
        if not CFG.corpo_real then return end
        local t = hora_abs()
        if bem then
            s.acordado = max(0, s.acordado - horas * 2.6)
            if horas >= 6 then s.acordado = min(s.acordado, 2) end
            if s.gripe_fim > t then
                s.gripe_fim -= horas * 1.3 -- repouso encurta a gripe
                if s.gripe_fim <= t then avisar(T("Você acordou melhor: a gripe passou.", "You woke up better: the flu is gone."), 0.6, 1, 0.7, 6) end
            end
        else
            s.acordado += horas * 0.5
        end
        s.alcool = max(0, s.alcool - horas * 0.15)
        s.frio = 0
        ultimo_t = nil
        C.guardar()
    end

    -- ------------------------------------------------------------------ carro parado no sol
    local estacionados: { [string]: any } = {}
    local n_est = 0
    local dentro = { v = nil :: any, temp = 23.0, avisou = -1e9 }
    local function calor_do_sol(): number -- quantos graus o sol poe dentro de um carro fechado
        local p = G.prev
        if not p then return 0 end
        local k = p.altura_sol(p.hf or 12)
        if k <= 0.05 then return 0 end
        local ceu = met.tempo
        local c = if ceu == "extrasunny" or ceu == "clear" then 1 elseif ceu == "clouds" then 0.8 elseif ceu == "overcast" then 0.4 else 0.2
        return 24 * min(1, k * 1.15) * c
    end
    local function cuidar_carro(jog, t: number, dt: number)
        local v = if em_veiculo(jog) then veiculo_do(jog) else nil
        if v ~= dentro.v then
            if dentro.v then -- saiu: guarda a hora e a temperatura em que ficou
                n_est += 1
                if n_est > 60 then estacionados, n_est = {}, 0 end
                estacionados[dentro.v] = { t = t, temp = dentro.temp }
            end
            dentro.v = v
            if v then
                local e = estacionados[v]
                local alvo = met.temp + calor_do_sol()
                -- carro desconhecido: ficou parado um bom tempo
                local h = if e then (t - e.t) else 2
                dentro.temp = lerp(if e then e.temp else met.temp, alvo, 1 - exp(-max(h, 0) / 0.45))
                local aberto = G.real ~= nil and G.real.veiculo_aberto(v)
                if not aberto and dentro.temp > 42 and agora() - dentro.avisou > 240 then
                    dentro.avisou = agora()
                    avisar(string.format(T("O carro ficou no sol: %.0f °C lá dentro. Ligue o motor e espere o ar esfriar.", "The car sat in the sun: %.0f °C inside. Start the engine and let the AC cool it."), dentro.temp), 1, 0.75, 0.4, 6)
                end
            end
        end
        if not v then return end
        if G.real and G.real.veiculo_aberto(v) then
            dentro.temp = met.sensacao - min(velocidade(v), 25) * (if met.temp < 24 then 0.35 else 0.1) -- vento na pele
        else
            local ok, lig = nat("VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING", "h->b", v)
            local ligado = not ok or lig == true
            if ligado then dentro.temp += (22.5 - dentro.temp) * clamp(dt / 38, 0, 1) -- ar-condicionado
            else dentro.temp += (met.temp + calor_do_sol() - dentro.temp) * clamp(dt / 75, 0, 1) end
        end
        C.carro_temp = dentro.temp
    end

    -- ------------------------------------------------------------------ passo (a cada 0,5 s)
    local prox_espirro, prox_vomito, prox_salvar = 0.0, 0.0, 60.0
    local avisos: { [string]: number } = {}
    local function avisar_cada(chave: string, seg: number, texto: string, r: number, g: number, b: number)
        if agora() - (avisos[chave] or -1e9) < seg then return end
        avisos[chave] = agora()
        avisar(texto, r, g, b, 6)
    end
    local function reagir(jog, nome: string, seg: number, msg: string?): boolean
        return if G.reagir then G.reagir(jog, nome, seg, msg) == true else false
    end
    function C.passo(jog, dt: number)
        C.energia_k, C.sede_k, C.fome_k, C.febre, C.passo_k, C.folego, C.estado = 1, 1, 1, 0, 1, 0, ""
        local t = hora_abs()
        cuidar_carro(jog, t, dt)
        if not CFG.corpo_real or not CFG.necessidades then return end
        local dh = if ultimo_t then t - ultimo_t else 0
        if dh < 0 or dh > 0.9 then dh = 0 end -- salto de relogio: quem conta e C.dormiu
        if ultimo_t == nil then conferir_datas(t) end
        ultimo_t = t

        -- sono atrasado
        local repouso = nec.descansando or campo.repouso
        s.acordado = clamp(s.acordado + (if repouso then -dh * 0.8 else dh), 0, 72)
        local cafe = s.cafe_ate > t
        if not cafe and s.cafe_ate > 0 then
            s.cafe_ate = 0
            nec.energia = clamp(nec.energia - 9, 0, 100)
            avisar(T("O efeito do café passou: o cansaço voltou.", "The coffee wore off: the tiredness is back."), 0.9, 0.8, 0.6, 5)
        end
        local ac = s.acordado - (if cafe then 7 else 0)
        local sono = clamp((ac - 20) / 16, 0, 1) -- 0 descansado, 1 = 36 h sem dormir
        if sono > 0 then
            C.energia_k += sono * 0.9
            C.passo_k = min(C.passo_k, 1 - sono * 0.07)
            C.estado = if sono > 0.6 then T("Morto de sono - durma um pouco", "Dead tired - get some sleep") else T("Com sono", "Sleepy")
            if ac >= 22 then avisar_cada("sono", 900, string.format(T("Você está há %d horas sem dormir. O fôlego e a vista pioram.", "You've been awake for %d hours. Stamina and eyesight get worse."), floor(s.acordado)), 0.8, 0.85, 1) end
            -- cochilo de um instante
            if ac >= 34 and rand() < dt / 55 then
                campo.cochilo = agora() + 0.7 + rand() * 0.8
                if em_veiculo(jog) then avisar_cada("volante", 240, T("Você cochilou no volante! Pare e durma.", "You dozed off at the wheel! Pull over and sleep."), 1, 0.5, 0.4) end
            end
        end
        if cafe and s.cafes >= 4 then C.sede_k += 0.4 end

        -- bebida servida pelo proprio jogo (bar, festa): o jogo sabe o quanto o personagem bebeu
        if agora() >= (C.prox_bebida or 0) then
            C.prox_bebida = agora() + 3
            local okb, nivel = nat("PED::_HOW_DRUNK_IS_PED", "h->f32", jog)
            C.jogo_bebado = okb and type(nivel) == "number" and nivel > 0.05 and nivel <= 10
            if C.jogo_bebado then
                s.alcool = max(s.alcool, min(nivel, 1) * 1.6)
                s.pico = max(s.pico, s.alcool)
            end
        end
        -- alcool: o corpo elimina ~0,15 g/L por hora
        if s.alcool > 0 then
            s.alcool = max(0, s.alcool - 0.15 * dh)
            C.sede_k += min(s.alcool, 2) * 0.5
            C.passo_k = min(C.passo_k, 1 - clamp((s.alcool - 0.5) * 0.06, 0, 0.12))
            if s.alcool > 0.5 and C.estado == "" then C.estado = T("Alcoolizado", "Drunk") end
            if s.alcool < 0.08 then
                if s.pico > 0.8 then
                    s.ressaca_ate = t + 5 + s.pico * 3
                    avisar(T("Ressaca: dor de cabeça e boca seca. Água e descanso ajudam.", "Hangover: headache and dry mouth. Water and rest help."), 1, 0.85, 0.6, 7)
                end
                s.alcool, s.pico = 0, 0
            end
        end
        local ressaca = s.ressaca_ate > t
        if ressaca then
            C.sede_k += 0.6; C.energia_k += 0.4
            if C.estado == "" then C.estado = T("De ressaca", "Hungover") end
        end

        -- gripe: horas de roupa molhada com frio
        local gelado = (nec.molhado or 0) > 45 and (nec.corpo < 36.2 or met.sensacao < 18)
        if gelado and not abrigado(jog) then s.frio = min(1.2, s.frio + dt / 260) else s.frio = max(0, s.frio - dt / 900) end
        if s.frio >= 1 and s.gripe_fim < t then
            s.frio = 0
            if rand() < 0.65 then
                s.gripe_ini = t + 6 + rand() * 6
                s.gripe_fim = s.gripe_ini + 20 + rand() * 16
                log(string.format("corpo: pegou gripe, sintomas em %.1f h", s.gripe_ini - t))
            end
        end
        local gripado = s.gripe_ini > 0 and t >= s.gripe_ini and t < s.gripe_fim
        if gripado then
            avisar_cada("gripe", 5400, T("Você pegou uma gripe por ficar molhado no frio. Descanse, beba água e fique aquecido.", "You caught the flu from being wet in the cold. Rest, drink water and stay warm."), 1, 0.8, 0.5)
            C.febre = 0.9
            C.energia_k += 0.5; C.sede_k += 0.3
            C.passo_k = min(C.passo_k, 0.95)
            C.folego = 1.2
            C.estado = T("Gripado", "Flu")
            if repouso or em_casa_propria() then s.gripe_fim -= dh * 0.6 end
            if agora() >= prox_espirro then
                prox_espirro = agora() + 70 + rand() * 130
                if G.vibrar then G.vibrar(180, 120) end
                if not reagir(jog, "stand_ill", 4, nil) then avisar_cada("espirro", 200, T("Atchim!", "Achoo!"), 0.9, 0.9, 1) end
            end
        elseif s.gripe_fim > 0 and t >= s.gripe_fim then
            s.gripe_ini, s.gripe_fim = 0, 0
            avisar(T("A gripe passou.", "The flu is over."), 0.6, 1, 0.7, 5)
        end

        -- comida estragada
        local passando = s.intox_ini > 0 and t >= s.intox_ini and t < s.intox_fim
        if passando then
            avisar_cada("intox", 5400, T("A comida não caiu bem: enjoo e fraqueza por algumas horas. Beba água aos poucos.", "The food didn't sit well: nausea and weakness for a few hours. Sip water."), 1, 0.75, 0.45)
            C.sede_k += 0.9; C.energia_k += 0.5; C.fome_k = 0.4
            C.passo_k = min(C.passo_k, 0.93)
            C.folego = max(C.folego, 1.5)
            C.estado = T("Passando mal do estômago", "Upset stomach")
            if (C.vomitos or 0) < 2 and agora() >= prox_vomito then
                prox_vomito = agora() + 25
                if reagir(jog, "kneel_vomit_drunk", 7, nil) then
                    C.vomitos = (C.vomitos or 0) + 1
                    prox_vomito = agora() + 200 + rand() * 200
                    nec.fome = clamp(nec.fome - 15, 0, 100)
                    nec.sede = clamp(nec.sede - 15, 0, 100)
                end
            end
        elseif s.intox_fim > 0 and t >= s.intox_fim then
            s.intox_ini, s.intox_fim, C.vomitos = 0, 0, 0
            avisar(T("O estômago melhorou.", "Your stomach is better."), 0.6, 1, 0.7, 5)
        end

        -- quanto a vista piora (as bordas escurecem e a cor some um pouco)
        C.sombra = clamp(sono * 0.55 + (if gripado then 0.2 else 0) + (if passando then 0.25 else 0) + clamp((nec.corpo - 38.2) * 0.5, 0, 0.5)
            + clamp((15 - nec.energia) / 40, 0, 0.35) + clamp((10 - nec.sede) / 30, 0, 0.3), 0, 0.9)
        C.palido = clamp(sono * 0.3 + (if gripado then 0.15 else 0) + (if ressaca then 0.12 else 0) + clamp((10 - nec.sede) / 40, 0, 0.25), 0, 0.5)
        if agora() >= prox_salvar then prox_salvar = agora() + 60; C.guardar() end
    end

    -- ------------------------------------------------------------------ vista e equilibrio (todo passo)
    local FILTROS = { sombra = "postfx_vignette_intensity", palido = "postfx_desaturation" } -- a cor do jogo: 1 = normal, 0,5 = palida, 2 = viva
    local f: any = { sombra = { v = 0.0 }, palido = { v = 0.0 }, desligado = false, prox = 0.0 }
    local tonto = { v = 0.0, ligado = false, prox = 0.0 }
    local DRUNK, F_TREMOR = 0x38208C89, { F("u32,f32->", id) }
    local F_PARAR, F_AMP = { F("b->", id) }, { F("f32->", id) }
    local function filtro(nome: string, alvo: number)
        local e, var = f[nome], (FILTROS :: any)[nome]
        e.v += clamp(alvo - e.v, -0.02, 0.02)
        local h = vise.joaat(var)
        if e.v < 0.015 then
            if e.ligado then
                e.ligado = false
                nat("VISE::_CLEAR_TIMECYCLE_VAR_OVERRIDE", "u32->b", h)
            end
            return
        end
        if not e.ligado then -- parte do valor que o jogo esta usando agora
            local ok, b = nat("VISE::_GET_TIMECYCLE_VAR", "u32->f32", h)
            if not ok or type(b) ~= "number" or b ~= b then f.desligado = true; log("corpo: filtro de tela indisponivel (" .. var .. ")"); return end
            e.base, e.ligado = b, true
        end
        if abs(e.v - (e.ap or -1)) > 0.008 then
            e.ap = e.v
            nat("VISE::_SET_TIMECYCLE_VAR_OVERRIDE", "u32,f32->b", h, clamp(if nome == "palido" then e.base * (1 - e.v) else e.base + e.v, 0, 1.5))
        end
    end
    function C.visual(dt: number)
        -- cochilo de um instante: os olhos fecham e abrem
        local fecha = if (campo.cochilo or 0) > agora() then 1 else 0
        if fecha == 1 or (campo.piscada or 0) > 0 then
            campo.piscada = clamp((campo.piscada or 0) + (if fecha == 1 then 5 else -4) * dt, 0, 0.96)
        end
        if agora() < f.prox then return end
        f.prox = agora() + 0.1
        local on = CFG.corpo_real and CFG.necessidades
        if not f.desligado and CFG.filtros_de_tela then
            filtro("sombra", if on then C.sombra or 0 else 0)
            filtro("palido", if on then C.palido or 0 else 0)
        end
        -- tontura: camera balanca de leve conforme o alcool
        local alvo = if on and not C.jogo_bebado then clamp((s.alcool - 0.45) * 0.55, 0, 1.1) else 0
        tonto.v += clamp(alvo - tonto.v, -0.02, 0.02)
        if agora() >= tonto.prox then
            tonto.prox = agora() + 1
            if tonto.v > 0.05 then
                if not tonto.ligado then
                    tonto.ligado = true
                    chamar("CAMERA::SHAKE_GAMEPLAY_CAM", F_TREMOR, DRUNK, tonto.v)
                else
                    chamar("CAMERA::SET_GAMEPLAY_CAM_SHAKE_AMPLITUDE", F_AMP, tonto.v)
                end
            elseif tonto.ligado then
                tonto.ligado = false
                chamar("CAMERA::STOP_GAMEPLAY_CAM_SHAKING", F_PARAR, false)
            end
            C.tremendo = tonto.ligado
        end
    end
    function C.limpar()
        C.guardar()
        for nome, var in pairs(FILTROS) do
            if f[nome].ligado then nat("VISE::_CLEAR_TIMECYCLE_VAR_OVERRIDE", "u32->b", vise.joaat(var)) end
        end
        if tonto.ligado then chamar("CAMERA::STOP_GAMEPLAY_CAM_SHAKING", F_PARAR, true) end
    end
    C.saude = s
    return C
end
