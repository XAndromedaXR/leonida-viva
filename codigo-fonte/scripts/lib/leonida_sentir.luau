-- Leonida Viva: o corpo das pessoas da rua (24/12/2026). Carregado pelo script dos moradores.
-- Cada pessoa perto de voce tem uma ficha: quanto calor e quanto frio ELA aguenta, se esta no sol ou na
-- sombra, molhada, com sede, com fome, cansada. A ficha muda com o tempo de verdade (o mesmo do app) e
-- aparece no corpo: suor, passo mais lento no calor e mais rapido no frio, cara fechada, vapor da boca.
-- O que ela resolve fazer (beber, procurar sombra, sentar, cruzar os bracos...) sai de quer().
-- Uma pessoa por vez, poucas contas; nada fica preso nela quando voce vai embora.
return function(ctx: any)
    local nat, raio, dist, clamp, agora = ctx.nat, ctx.raio, ctx.dist, ctx.clamp, ctx.agora
    local rand, max, min, abs, floor, sin, cos = math.random, math.max, math.min, math.abs, math.floor, math.sin, math.cos
    local JO = vise.joaat
    local F: any = { fichas = {}, n = 0, desmaio_em = 0.0 }
    local BRAVO = JO("agitated")

    local function nova(E: any, h: number): any
        local sente = E.sens or 26
        -- quem esta na rua ja vinha sentindo o tempo; refeicao recente ou por fazer conforme a hora
        local com_fome = if (h > 11 and h < 13.5) or (h > 18 and h < 20.5) then 0.45 + rand() * 0.55 else rand() * 0.7
        local f = { tol = rand() * 5 - 2, tolf = rand() * 6 - 3, forte = rand(), em = agora(), calor = 0.0, gelo = 0.0, molhado = 0.0, sede = rand() * 0.75,
            fome = com_fome, cansaco = rand() * 0.6, sol = false, suor = 0, passo = 1.0, passo_em = -1e9, bravo = false, vapor = 0.0, x = 0.0, y = 0.0, z = 0.0, d = 99.0 }
        f.calor = clamp((sente - 31.5 - f.tol) / 9, 0, 1) * rand()
        f.gelo = clamp((15 + f.tolf - sente) / 10, 0, 1) * (0.5 + rand() * 0.5)
        return f
    end
    -- atualiza a ficha de uma pessoa que esta em x, y, z andando a v; base = o passo natural dela
    function F.ver(h: string, x: number, y: number, z: number, v: number, d: number, hora: number, coberto: boolean?, base: number?): any
        local E = ctx.E()
        local f = F.fichas[h]
        if not f then
            f = nova(E, hora)
            F.fichas[h] = f
            F.n += 1
        end
        local dt = clamp(agora() - f.em, 0, 20)
        f.em, f.x, f.y, f.z, f.d = agora(), x, y, z, d
        local forca = E.sf or 0
        f.sol = false
        if forca > 0.15 and not coberto then
            f.sol = not raio(x + E.sx * 0.5, y + E.sy * 0.5, z + 0.8, x + E.sx * 60, y + E.sy * 60, z + 0.8 + E.sz * 60)
        end
        local sente = (E.sens or 26) + (if f.sol then 5 * forca else -1)
        local esforco = if v > 2.4 then 1 elseif v > 0.6 then 0.3 else 0
        f.calor += (clamp((sente - 31.5 - f.tol + esforco * 4) / 9, 0, 1.3) - f.calor) * clamp(dt / 90, 0, 1)
        f.gelo += (clamp((15 + f.tolf - sente + f.molhado * 6) / 10, 0, 1.2) - f.gelo) * clamp(dt / 60, 0, 1)
        local chuva = E.chuva or 0
        if chuva > 0.05 and not coberto then f.molhado = min(1, f.molhado + chuva * dt / 70)
        else f.molhado = max(0, f.molhado - dt / (if f.sol then 150 else 420)) end
        f.sede = min(1.2, f.sede + dt / 430 * (1 + 3 * f.calor + 2 * esforco)) -- 1 min de jogo real = 24 min da cidade
        f.fome = min(1.2, f.fome + dt / 1300)
        f.cansaco = min(1.2, f.cansaco + dt / 900 * (1 + 3 * esforco + 2 * f.calor + (if hora > 23 or hora < 5 then 1 else 0)))
        if d > 55 then return f end
        -- o que se ve no corpo
        local suor = floor(clamp((max(f.calor, esforco * 0.6 * clamp((sente - 18) / 12, 0, 1)) - 0.25) / 0.75, 0, 1) * 4 + 0.3) * 25
        if suor ~= f.suor then
            f.suor = suor
            nat("PED::SET_PED_SWEAT", "h,f32->", h, suor)
        end
        local passo = (base or 1) * (1 - 0.14 * min(f.calor, 1)) * (1 + 0.1 * min(f.gelo, 1)) * (1 - 0.08 * min(f.cansaco, 1)) * (if chuva > 0.1 and not coberto then 1.07 else 1)
        passo = clamp(passo, 0.8, 1.15)
        if abs(passo - f.passo) >= 0.03 or (abs(passo - 1) > 0.03 and agora() - f.passo_em > 20) then
            f.passo, f.passo_em = passo, agora()
            nat("PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", h, passo)
        end
        local bravo = f.calor > 0.78 or (f.sede > 1 and f.calor > 0.4)
        if bravo ~= f.bravo then
            f.bravo = bravo
            nat(if bravo then "PED::_PUSH_MOOD_ON_PED" else "PED::_REMOVE_MOOD_FROM_PED", "h,u32->", h, BRAVO)
        end
        return f
    end
    -- a vontade mais forte desta pessoa agora (nil = esta bem)
    function F.quer(f: any, hora: number): string?
        local E = ctx.E()
        if f.calor > 1.02 and f.tol < -0.6 and f.sol and (E.sens or 26) >= 38 and agora() > F.desmaio_em then return "desmaio" end
        if f.calor > 0.6 and f.sol then return "sombra" end
        if f.sede > 0.8 or (f.calor > 0.5 and f.sede > 0.5) then return "beber" end
        if f.gelo > 0.5 then return "frio" end
        if f.cansaco > 0.9 then return "sentar" end
        if f.fome > 0.9 and hora > 6.5 and hora < 23 then return "comer" end
        if f.calor > 0.45 and not f.sol then return "descansar" end
        return nil
    end
    -- fez o que queria: a vontade passa
    function F.aliviar(f: any, o_que: string)
        if o_que == "beber" then f.sede = 0; f.calor = max(0, f.calor - 0.15)
        elseif o_que == "comer" then f.fome = 0; f.sede = min(1, f.sede + 0.1)
        elseif o_que == "sentar" or o_que == "descansar" then f.cansaco = max(0, f.cansaco - 0.6); f.calor = max(0, f.calor - 0.2)
        elseif o_que == "sombra" then f.calor = max(0, f.calor - 0.35); f.sede = max(0, f.sede - 0.3)
        elseif o_que == "frio" then f.gelo = max(0, f.gelo - 0.25)
        elseif o_que == "desmaio" then f.calor, f.sede = 0.5, 0.2; F.desmaio_em = agora() + 900 end
    end
    -- frio de menos de 10 graus: vapor na boca de quem esta perto (no maximo 1 por quadro)
    local vapor = { asset = JO("anm_ig_media"), nome = JO("anm_igm_coldroom_breath"), prox = 0.0 }
    function F.vapor()
        local E = ctx.E()
        if (E.temp or 26) > 9.5 or agora() < vapor.prox then return end
        vapor.prox = agora() + 0.12
        local ok, tem = nat("STREAMING::HAS_NAMED_PTFX_ASSET_LOADED", "u32->b", vapor.asset)
        if not ok or tem ~= true then
            vapor.prox = agora() + 1
            if ok then nat("STREAMING::REQUEST_NAMED_PTFX_ASSET", "u32->", vapor.asset) end
            return
        end
        for h, f in pairs(F.fichas) do
            if f.d < 13 and agora() >= f.vapor and agora() - f.em < 6 then
                f.vapor = agora() + 3 + rand() * 1.6
                local o1, x, y, z = nat("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
                local o2, r = nat("ENTITY::GET_ENTITY_HEADING", "h->f32", h)
                if o1 and o2 and type(x) == "number" and type(r) == "number" and x ~= 0 then
                    nat("GRAPHICS::USE_PARTICLE_FX_ASSET", "u32->", vapor.asset)
                    nat("GRAPHICS::_TRIGGER_PARTICLE_FX_NON_LOOPED_AT_COORD", "u32,v3,v3,f32,b,b,b,b,i32->i32", vapor.nome, x - sin(r) * 0.18, y + cos(r) * 0.18, z + 0.64, 0, 0, r, 1,
                        false, false, false, false, 0)
                end
                return
            end
        end
    end
    -- ninguem fica marcado: quem sumiu da vista sai da lista; ao descarregar, o corpo volta ao normal
    local function limpar_um(h: string, f: any)
        if not vise.native.handle_valid(h) then return end
        local ok, tem = nat("ENTITY::DOES_ENTITY_EXIST", "h->b", h)
        if not ok or tem ~= true then return end
        if f.suor > 0 then nat("PED::SET_PED_SWEAT", "h,f32->", h, 0) end
        if f.bravo then nat("PED::_REMOVE_MOOD_FROM_PED", "h,u32->", h, BRAVO) end
        if abs(f.passo - 1) > 0.02 then nat("PED::_CLEAR_PED_MOVE_RATE_OVERRIDE", "h->", h) end
    end
    local prox_faxina = 0.0
    function F.faxina()
        if agora() < prox_faxina then return end
        prox_faxina = agora() + 7
        for h, f in pairs(F.fichas) do
            if agora() - f.em > 75 then
                F.fichas[h] = nil
                F.n -= 1
                pcall(limpar_um, h, f)
            end
        end
    end
    function F.limpar()
        for h, f in pairs(F.fichas) do pcall(limpar_um, h, f) end
        table.clear(F.fichas)
        F.n = 0
    end
    return F
end
