-- Leonida Viva: realismo do mundo (24/12/2026). Carregado pelo script principal.
--  * Trovao com o atraso de verdade: o som anda 343 m por segundo (~3 s por km), seco quando cai
--    perto, ronco comprido quando cai longe, abafado dentro de casa e do carro.
--  * Molhado: a chuva encharca aos poucos (telhado e marquise protegem), o mar encharca na hora;
--    roupa molhada com vento esfria o corpo; seca no sol, em casa e perto do fogo.
--  * Pista: a agua sobe o oleo do asfalto nos primeiros minutos (pior hora), curva e freada forte
--    escapam, acima de ~85 km/h aquaplana; o chao continua molhado e seca aos poucos depois.
--  * Mar: a mare do app acontece de verdade (duas cheias por dia); a mare-rei do outono alaga as ruas baixas com sol, e o
--    furacao empurra o mar por cima da praia.
--  * Vento lateral empurra o carro (mais a moto e o caminhao); a pe, andar contra ele cansa.
--  * Furacao: corrida aos postos nos dois dias antes (fila, bomba vazia); depois, dias sem luz,
--    postos secos e ruas mais vazias.
return function(ctx: any)
    local CFG, met, sc, furacao, nec, pos, campo, clima = ctx.CFG, ctx.met, ctx.sc, ctx.furacao, ctx.nec, ctx.pos, ctx.campo, ctx.clima
    local G = ctx.ganchos -- modulos ligados (G.prev = previsao)
    local agora, log, avisar, nat, chamar, F, id, T, L, clamp, lerp = ctx.agora, ctx.log, ctx.avisar, ctx.nat, ctx.chamar,
        ctx.F, ctx.id, ctx.T, ctx.L, ctx.clamp, ctx.lerp
    local em_veiculo, veiculo_do, abrigado, na_agua, nivel_chuva = ctx.em_veiculo, ctx.veiculo_do, ctx.abrigado, ctx.na_agua, ctx.nivel_chuva
    local vetor_vel, por_vel, velocidade = ctx.vetor_vel, ctx.por_vel, ctx.velocidade
    local BAIXOS: { [any]: boolean } = {}
    for _, n in ipairs({ "Ocean Beach", "Washington Beach", "Areias Poentes", "Key Lento", "Waxman Island", "Dalton Island", "Capri", "Bayside", "Watson Bay", "Peacock Bay" }) do BAIXOS[n] = true end
    local rand, sqrt, sin, cos, abs, max, min, floor, rad = math.random, math.sqrt, math.sin, math.cos, math.abs, math.max, math.min, math.floor, math.rad

    local R: any = { erros = 0, frio = 0.0 }
    local PASTA = "leonida_viva/sons/"

    -- quem ouve e a camera: um som a direita sai da caixa da direita
    local function ouvidos(): (number, number, number, number)
        local ok, x, y, z = nat("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
        local ok2, _, _, rz = nat("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
        if not (ok and ok2) or type(x) ~= "number" or type(rz) ~= "number" then return pos.x, pos.y, pos.z, 0 end
        return x, y, z, if ctx.cam.graus then rad(rz) else rz
    end
    local function vibrar(ms: number, forca: number)
        if CFG.vibrar_controle then nat("PAD::SET_CONTROL_SHAKE", "i32,i32,i32->", 0, floor(ms), floor(clamp(forca, 0, 255))) end
    end
    G.vibrar = vibrar

    -- ------------------------------------------------------------------ trovao com atraso
    local fila: { any } = {}
    local tocando: { any } = {}
    local TROVAO = {
        perto = { "trovao_perto1.wav", "trovao_perto2.wav" },
        medio = { "trovao_medio1.wav", "trovao_medio2.wav" },
        longe = { "trovao_longe1.wav", "trovao_longe2.wav", "trovao_longe3.wav" },
    }
    local ultimo = ""
    -- chamado a cada clarao do mod; sem lugar certo = em algum ponto da tempestade em volta
    function R.raio(x: number?, y: number?)
        local px, py = pos.x, pos.y
        if not x or not y then
            local a, d = rand() * 6.2832, 1500 + rand() ^ 1.3 * 7500
            x, y = px + cos(a) * d, py + sin(a) * d
        end
        local dx, dy = (x :: number) - px, (y :: number) - py
        local d = max(sqrt(dx * dx + dy * dy), 5)
        met.raio_km, met.raio_em = d / 1000, agora()
        if not CFG.trovao_real or not CFG.sons or d > 16000 or #fila >= 6 then return end -- alem de ~16 km nao se ouve
        table.insert(fila, { em = agora() + d / 343, d = d, ux = dx / d, uy = dy / d })
    end
    local function trovejar(r: any, dentro: boolean, no_carro: boolean)
        local tipo = if r.d < 700 then "perto" elseif r.d < 3200 then "medio" else "longe"
        if dentro and tipo == "perto" then tipo = "medio" end -- parede tira o estalo e deixa o ronco
        local l = (TROVAO :: any)[tipo]
        local arq = l[rand(1, #l)]
        if arq == ultimo and #l > 1 then arq = l[1 + (table.find(l, arq) :: number) % #l] end
        ultimo = arq
        local vol = 1.15 * (1 - (r.d / 17000) ^ 0.45)
        if dentro then vol *= 0.5 elseif no_carro then vol *= 0.7 end
        local ok, som = pcall(vise.audio.play_at, PASTA .. arq, pos.x + r.ux * 60, pos.y + r.uy * 60, pos.z + 20, { volume = max(vol, 0.04), near = 120, far = 900 })
        if ok and som then
            table.insert(tocando, { id = som, ux = r.ux, uy = r.uy, ate = agora() + 14 })
        elseif not R.avisou_som then
            R.avisou_som = true
            log("trovao: o som nao tocou (" .. tostring(som) .. ")")
        end
        if r.d < 900 then vibrar(260 + rand() * 200, 170 * (1 - r.d / 1000)) end
    end
    local function cuidar_trovao(jog)
        if #fila == 0 and #tocando == 0 then return end
        local x, y, z, h = ouvidos()
        pcall(vise.audio.listener, x, y, z, h)
        for i = #fila, 1, -1 do
            if agora() >= fila[i].em then
                local r = table.remove(fila, i) :: any
                trovejar(r, abrigado(jog), em_veiculo(jog))
            end
        end
        -- o som acompanha o jogador: um trovao a 2 km nao "fica para tras" quando o carro anda
        for i = #tocando, 1, -1 do
            local s = tocando[i]
            local ok, vivo = pcall(vise.audio.move, s.id, pos.x + s.ux * 60, pos.y + s.uy * 60, pos.z + 20)
            if not ok or not vivo or agora() > s.ate then table.remove(tocando, i) end
        end
    end

    -- ------------------------------------------------------------------ veiculos
    local F_CLASSE = { F("h->u32", id) }
    local function classe(v): number
        local ok, c = chamar("VEHICLE::GET_VEHICLE_CLASS", F_CLASSE, v)
        return if ok and type(c) == "number" then c else -1
    end
    -- moto, bicicleta, barco, buggy, carrinho ou conversivel aberto: a chuva e o vento pegam
    local aberto_cache = { v = nil :: any, ate = 0.0, r = false }
    local function veiculo_aberto(v): boolean
        if aberto_cache.v == v and agora() < aberto_cache.ate then return aberto_cache.r end
        local c = classe(v)
        local r = c == 8 or c == 13 or c == 14 or c == 22 or c == 23
        if not r then
            local ok, conv = nat("VEHICLE::IS_VEHICLE_A_CONVERTIBLE", "h,b->b", v, false)
            if ok and conv == true then
                local ok2, e = nat("VEHICLE::GET_CONVERTIBLE_ROOF_STATE", "h->u32", v)
                r = ok2 and e == 2
            end
        end
        aberto_cache.v, aberto_cache.ate, aberto_cache.r = v, agora() + 2, r
        return r
    end
    R.veiculo_aberto = veiculo_aberto
    R.classe = classe

    -- ------------------------------------------------------------------ molhado
    local F_RES = { F("i32,buf,buf,buf,buf,b->i32", id) }
    local b1, b2, b3, b4 = buffer.create(64), buffer.create(64), buffer.create(64), buffer.create(64)
    local teto = { ate = 0.0, r = false }
    -- tem marquise, ponte, arvore fechada ou varanda em cima da cabeca? (um raio para cima)
    local function coberto(jog): boolean
        if agora() < teto.ate then return teto.r end
        teto.ate, teto.r = agora() + 0.9, false
        local ok, h = nat("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32",
            pos.x, pos.y, pos.z + 1.0, pos.x, pos.y, pos.z + 16, 1 + 16 + 256, jog, 7)
        if ok and type(h) == "number" then
            buffer.fill(b1, 0, 0)
            local ok2, st = chamar("SHAPETEST::GET_SHAPE_TEST_RESULT", F_RES, h, b1, b2, b3, b4, false)
            teto.r = ok2 and st == 2 and buffer.readu32(b1, 0) ~= 0
        end
        return teto.r
    end
    R.coberto = coberto
    local F_NIVEL = { F("h,f32->", id) }
    local visto = { nivel = -1.0, em = -1e9, jog = nil :: any }
    local avisou_molhado = -1e9
    nec.molhado = clamp(tonumber(vise.storage.get("molhado")) or 0, 0, 100)
    pcall(vise.events.on, "leonida:molhar", function(d: any) -- irrigador, mangueira...
        if type(d) == "table" and CFG.molhado then nec.molhado = clamp(nec.molhado + clamp(tonumber(d.v) or 0, 0, 30), 0, 100) end
    end)
    -- a cada 0,5 s
    function R.molhar(jog, dt: number)
        if not CFG.molhado then nec.molhado, R.frio = 0, 0; return end
        local chuva = nivel_chuva()
        local v = if em_veiculo(jog) then veiculo_do(jog) else nil
        local aberto = v ~= nil and veiculo_aberto(v)
        local casa = abrigado(jog)
        local vel = velocidade(v or jog)
        local antes = nec.molhado
        local molhando = false
        if na_agua(jog) then
            local ok, s = nat("ENTITY::GET_ENTITY_SUBMERGED_LEVEL", "h->f32", jog)
            local fundo = if ok and type(s) == "number" then s else 1
            if fundo > 0.55 then nec.molhado += 70 * dt; molhando = true
            elseif fundo > 0.12 and nec.molhado < 45 then nec.molhado += 25 * dt; molhando = true end
        elseif chuva > 0.04 and not casa and (v == nil or aberto) and not coberto(jog) then
            nec.molhado += chuva * 0.9 * (if aberto and vel > 8 then 1.5 else 1) * dt -- ~2 min de chuva forte = encharcado
            molhando = true
        end
        if not molhando and nec.molhado > 0 then
            local seg -- segundos para secar por completo
            local ceu, prev = met.tempo, G.prev
            local noite = prev ~= nil and prev.noite_em(prev.hf or 12)
            if campo.perto_fogo then seg = 95
            elseif casa then seg = 250
            elseif v ~= nil and not aberto then seg = 320
            elseif not noite and (ceu == "extrasunny" or ceu == "clear" or ceu == "clouds") then seg = 290
            else seg = 700 end
            if not casa and not campo.perto_fogo then
                seg *= if met.ur > 88 then 1.6 elseif met.ur < 55 then 0.8 else 1
                seg /= 1 + min(met.vento_real or 0, 10) * 0.04 + (if vel > 4 then 0.2 else 0)
            end
            nec.molhado -= 100 / seg * dt
        end
        nec.molhado = clamp(nec.molhado, 0, 100)
        -- agua na roupa rouba calor; com vento, muito mais
        local m = nec.molhado / 100
        local w = if casa or (v ~= nil and not aberto) then 0 else (met.vento_real or 0) + (if aberto then vel * 0.6 else 0)
        R.frio = m * (2 + min(w, 15) * 0.35)
        if nec.molhado >= 65 and antes < 65 and agora() - avisou_molhado > 600 and CFG.necessidades then
            avisou_molhado = agora()
            G.dica("encharcado", T("Roupa encharcada: com vento você perde calor rápido. Seque-se em casa, no sol ou perto do fogo.",
                "Soaked clothes: with wind you lose heat fast. Dry off indoors, in the sun or by a fire."), 600, 7)
        end
        -- aparencia: o jogo seca a roupa por conta dele; aqui ela acompanha o molhado de verdade
        if (abs(nec.molhado - visto.nivel) >= 3 or (nec.molhado > 4 and agora() - visto.em > 6) or visto.jog ~= jog) and (nec.molhado > 1 or visto.nivel > 1) then
            visto.nivel, visto.em, visto.jog = nec.molhado, agora(), jog
            chamar("PED::_SET_OUTFIT_WETNESS_LEVEL", F_NIVEL, jog, m)
            chamar("PED::_SET_PED_HAIR_WETNESS", F_NIVEL, jog, m)
        end
    end

    -- ------------------------------------------------------------------ mare de verdade e agua na rua
    -- o mar, a baia e o rio sobem e descem duas vezes por dia, na mesma curva do app; no furacao a agua avanca sobre a praia.
    -- Lago do interior e piscina de cobertura usam o mesmo comando: com um deles mais perto que o mar, o nivel volta ao do mapa
    local mar = { h = 0.0, posto = nil :: number?, prox = 0.0, i = 0, alto = 1e6, baixo = 1e6, lago = false, hf = -1.0 }
    local bw = buffer.create(32)
    local function agua_em(x: number, y: number): number?
        buffer.fill(bw, 0, 0)
        local ok, tem = nat("WATER::GET_WATER_HEIGHT_NO_WAVES", "v3,buf->b", x, y, pos.z + 60, bw)
        if not ok or tem ~= true then return nil end
        local a0, a4, a8, a16 = buffer.readf32(bw, 0), buffer.readf32(bw, 4), buffer.readf32(bw, 8), buffer.readf32(bw, 16)
        local h = if a0 == 0 and a4 == 0 then a8 elseif abs(a0 - x) < 2 and abs(a4 - y) < 2 then a8 elseif abs(a0 - x) < 2 and abs(a8 - y) < 2 then a16 else a0
        return if h == h and abs(h) < 3000 then h else nil
    end
    local function cuidar_mar(dt: number)
        local prev = G.prev
        if not CFG.mar_vivo or not prev or not prev.nivel_do_mar then return end
        -- procura agua em volta, uns pontos por vez: ate 90 m bem junto (piscina), depois ate 400 m (lago)
        for _ = 1, 4 do
            mar.i += 1
            local r = if mar.i <= 120 then 90 * sqrt(mar.i / 120) else 90 + 310 * (mar.i - 120) / 40
            local h = agua_em(pos.x + cos(mar.i * 2.39996) * r, pos.y + sin(mar.i * 2.39996) * r)
            if h then if h - mar.h > 1.2 then mar.alto = min(mar.alto, r) else mar.baixo = min(mar.baixo, r) end end
            if mar.i >= 160 then
                if mar.alto < 1e6 or mar.baixo < 1e6 then mar.lago = mar.alto < mar.baixo + 20 end
                mar.i, mar.alto, mar.baixo = 0, 1e6, 1e6
            end
        end
        local alvo = if G.missao == true or mar.lago then 0 else prev.nivel_do_mar()
        local hf = prev.hf or 12
        local pulou = mar.posto == nil or abs((hf - mar.hf + 12) % 24 - 12) > 0.15 -- acabou de carregar, ou a hora pulou (dormiu)
        mar.hf = hf
        -- perto da agua a mudanca e devagar; longe dela ninguem ve
        if pulou or (campo.mar or 1e6) > 110 then mar.h = alvo else mar.h += clamp(alvo - mar.h, -dt * 0.006, dt * 0.006) end
        if mar.posto == nil or abs(mar.h - mar.posto) >= 0.002 or agora() >= mar.prox then
            mar.posto, mar.prox = mar.h, agora() + 5
            nat("WATER::_SET_GLOBAL_WATER_HEIGHT_OFFSET", "f32->", mar.h)
        end
    end
    R.mar = mar
    -- agua parada na rua sem chuva: as mesmas regulagens com que as missoes do jogo fazem poca (o minimo de molhado e de encharcado do chao)
    local rua = { v = 0.0, posto = 0.0 }
    local SOAK, WET = vise.joaat("minimum_soak"), vise.joaat("minimum_wetness")
    local function agua_na_rua(jog, alvo: number, dt: number) -- 0 = nada, 1 = rua coberta
        rua.v += clamp(alvo - rua.v, -dt / 25, dt / 20)
        local v = if rua.v < 0.02 or ctx.dentro_de_casa(jog) then 0 else rua.v
        if v == rua.posto or v > 0 and rua.posto > 0 and abs(v - rua.posto) < 0.01 then return end
        rua.posto = v
        if v > 0 then
            nat("VISE::_SET_TIMECYCLE_VAR_OVERRIDE", "u32,f32->b", SOAK, 0.95 * v ^ 0.7)
            nat("VISE::_SET_TIMECYCLE_VAR_OVERRIDE", "u32,f32->b", WET, 0.93 * min(1, v * 2.5))
        else
            nat("VISE::_CLEAR_TIMECYCLE_VAR_OVERRIDE", "u32->b", SOAK); nat("VISE::_CLEAR_TIMECYCLE_VAR_OVERRIDE", "u32->b", WET)
        end
    end

    -- ------------------------------------------------------------------ chao molhado, oleo e pocas
    local pista = { agua = 0.0, oleo = 0.7, poca = 0.0, aplicado = -1.0, poca_ap = -1.0, prox = 0.0 }
    do
        local s = vise.storage.get("pista")
        if type(s) == "table" then
            pista.agua, pista.oleo, pista.poca = clamp(tonumber(s.a) or 0, 0, 1), clamp(tonumber(s.o) or 0.7, 0, 1), clamp(tonumber(s.p) or 0, 0, 1)
        end
    end
    R.pista = pista
    clima.pocas_fora = true -- as pocas agora sao cuidadas aqui (ficam no chao depois da chuva)
    local function cuidar_chao(jog, dt: number)
        local chuva = nivel_chuva()
        local alagado = furacao.ativo and furacao.fase == "landfall" and chuva > 0.5
        -- mare muito alta do outono: a agua sobe pelos bueiros nas ruas baixas perto do mar, mesmo com sol
        -- (nas praias, nas ilhas e na beira da baia quase toda rua com menos de uns dois metros e meio; no resto da cidade, so colado na agua)
        local rei = if G.prev and G.prev.rei_agora and (pos.z < 3.6 and BAIXOS[campo.bairro] or pos.z < 6 and (campo.mar or 1e6) < 120) then G.prev.rei_agora() else 0
        if chuva > 0.04 then
            pista.agua += (min(1, 0.3 + chuva * 1.1) - pista.agua) * clamp(dt / 22, 0, 1)
            pista.oleo = max(0, pista.oleo - chuva * dt / 200) -- ~3 min de chuva forte lavam o asfalto
            pista.poca += (clamp(chuva * 1.1, 0, 1) - pista.poca) * clamp(dt / 130, 0, 1)
        else
            local prev = G.prev
            local sol = if prev then max(prev.altura_sol(prev.hf or 12), 0) else 0.5
            local ceu = met.tempo
            if ceu == "overcast" or ceu == "fog" or ceu == "misty" then sol *= 0.3 end
            if rei <= 0 then -- com a mare por cima da rua o sol nao seca nada
                pista.agua = max(0, pista.agua - dt / lerp(420, 110, sol))
                pista.poca = max(0, pista.poca - dt / lerp(900, 330, sol))
            end
            if pista.agua < 0.05 then pista.oleo = min(1, pista.oleo + dt / 2400) end
        end
        if alagado then pista.agua, pista.poca = 1, 1 end
        if rei > 0 then
            pista.agua += max(0.3 + 0.2 * rei - pista.agua, 0) * clamp(dt / 60, 0, 1)
            pista.poca += max(0.4 + 0.45 * rei - pista.poca, 0) * clamp(dt / 90, 0, 1)
        end
        met.mare_rei = rei
        agua_na_rua(jog, if alagado then 1 elseif rei > 0 then 0.5 + 0.5 * rei else 0, dt)
        if agora() < pista.prox then return end
        pista.prox = agora() + 1
        if CFG.diretor_de_clima then
            -- depois da chuva: superficies molhadas que secam devagar (chovendo, quem molha e o jogo)
            -- (este comando tem nome de vento, mas nesta versao controla o molhado do chao)
            local quer = if chuva <= 0.04 and pista.agua > 0.03 then pista.agua else -1
            if abs(quer - pista.aplicado) >= 0.015 then
                if quer < 0 then nat("MISC::_CLEAR_WIND_DIRECTION", "->") else nat("MISC::SET_WIND_DIRECTION", "f32->", quer) end
                pista.aplicado = quer
            end
            local p = max(clima.poca or 0, pista.poca)
            if abs(p - pista.poca_ap) >= 0.015 then
                pista.poca_ap = p
                if p > 0.02 then nat("MISC::_SET_PUDDLE_LEVEL_OVERRIDE", "f32->", p) else nat("MISC::_CLEAR_PUDDLE_LEVEL_OVERRIDE", "->") end
            end
        end
        met.pista_txt = if pista.agua < 0.08 then { T("Seca", "Dry"), T("Boa aderência", "Good grip") }
            elseif pista.poca > 0.65 and pista.agua > 0.7 then { T("Alagando", "Flooding"), T("Pode aquaplanar", "May hydroplane") }
            elseif pista.oleo > 0.45 and chuva > 0.04 then { T("Muito lisa", "Very slick"), T("Óleo subindo", "Oil rising") }
            else { T("Molhada", "Wet"), T("Freie antes", "Brake earlier") }
    end
    function R.guardar()
        pcall(vise.storage.set, "pista", { a = floor(pista.agua * 100) / 100, o = floor(pista.oleo * 100) / 100, p = floor(pista.poca * 100) / 100 })
        pcall(vise.storage.set, "molhado", floor(nec.molhado))
    end

    -- ------------------------------------------------------------------ carro na chuva e no vento
    local car = { v = nil :: any, classe = -1, baixo = false, ate = 0.0, livre = 0.0, x = 0.0, y = 0.0, t = 0.0, a = 0.0,
        aviso = -1e9, aqua = -1e9, vento = -1e9 }
    local FORA = { [13] = true, [14] = true, [15] = true, [16] = true, [21] = true } -- bicicleta, barco, helicoptero, aviao, trem
    -- area de lado dividida pelo peso: moto e caminhao bau sofrem mais que carro baixo
    local VELA = { [8] = 0.0030, [2] = 0.0024, [9] = 0.0024, [10] = 0.0032, [11] = 0.0030, [12] = 0.0032, [17] = 0.0032, [20] = 0.0032,
        [29] = 0.0025, [7] = 0.0013, [6] = 0.0015, [5] = 0.0016 }
    local function aderencia(v, baixa: boolean)
        if car.baixo == baixa then return end
        car.baixo = baixa
        nat("VEHICLE::SET_VEHICLE_REDUCE_GRIP", "h,b->", v, baixa)
    end
    local function cuidar_carro(jog, pz: number, dt: number)
        local v = if em_veiculo(jog) then veiculo_do(jog) else nil
        if v ~= car.v then
            if car.v and car.baixo then nat("VEHICLE::SET_VEHICLE_REDUCE_GRIP", "h,b->", car.v, false) end
            car.v, car.baixo, car.classe, car.t, car.a = v, false, if v then classe(v) else -1, 0, 0
        end
        if not v or FORA[car.classe] then return end
        local vx, vy, vz = vetor_vel(v)
        local vel = sqrt(vx * vx + vy * vy)
        -- quanto o motorista esta pedindo dos pneus (curva + freada), medido no movimento do carro
        if car.t == 0 then car.x, car.y, car.t = vx, vy, agora()
        elseif agora() - car.t >= 0.09 then
            local d = agora() - car.t
            local a = sqrt((vx - car.x) ^ 2 + (vy - car.y) ^ 2) / d
            if a < 40 then car.a += (a - car.a) * 0.5 end -- batida nao conta
            car.x, car.y, car.t = vx, vy, agora()
        end
        local moto = car.classe == 8
        if CFG.pista_molhada and pista.agua > 0.15 and vel > 11 then
            if not car.baixo and agora() >= car.livre then
                local limite = (8.2 - 2.4 * pista.agua - 1.1 * pista.agua * pista.oleo) * (0.92 + rand() * 0.25)
                local escapa = car.a > limite
                local aqua = vel > 23.5 and pista.agua > 0.5 and rand() < dt * (vel - 23.5) / 22 * (0.2 + pista.poca * 0.6)
                if escapa or aqua then
                    car.ate = agora() + (if moto then 0.10 + rand() * 0.08 elseif aqua then 0.30 + rand() * 0.35 else 0.16 + rand() * 0.2)
                    aderencia(v, true)
                    vibrar(160, if aqua then 120 else 70)
                    if aqua and agora() - car.aqua > 300 then
                        car.aqua = agora()
                        avisar(T("Aquaplanagem! O pneu perdeu o chão: tire o pé, sem frear nem virar.", "Hydroplaning! The tires lost the road: ease off, don't brake or turn."), 1, 0.75, 0.3, 6)
                    elseif escapa and agora() - car.aviso > 420 then
                        car.aviso = agora()
                        avisar(if pista.oleo > 0.45 then T("Pista muito lisa: a chuva começou agora e levantou o óleo do asfalto. Vá devagar.", "Very slick road: the rain just started and lifted the oil. Slow down.")
                            else T("Pista molhada: o carro demora mais para parar e escapa nas curvas.", "Wet road: the car takes longer to stop and slides in corners."), 1, 0.8, 0.4, 6)
                    end
                end
            end
        end
        if car.baixo and agora() >= car.ate then
            aderencia(v, false)
            car.livre = agora() + 0.22 + rand() * 0.3
        end
        -- vento de lado, em rajadas
        local w = met.vento_real or 0
        if CFG.vento_no_carro and w > 10 and vel > 4 then
            local t, g = agora(), 1
            g = 1 + 0.32 * sin(t * 0.9) * sin(t * 0.37 + 1.3) + 0.18 * sin(t * 2.3)
            w *= g * (if pz > 14 then 1.2 else 1) -- em ponte e viaduto venta mais
            local a = rad(met.vento_dir or 90)
            local rx, ry = vy / vel, -vx / vel -- direita do carro
            local lado = -sin(a) * w * rx - cos(a) * w * ry
            local emp = clamp((VELA[car.classe] or 0.0019) * lado * abs(lado), -3.2, 3.2)
            if abs(emp) > 0.12 then
                por_vel(v, vx + rx * emp * dt, vy + ry * emp * dt, vz)
                if abs(emp) > 0.7 and agora() - car.vento > 480 then
                    car.vento = agora()
                    avisar(string.format(T("Vento lateral de %.0f km/h empurrando o carro. Segure firme o volante.", "%.0f km/h crosswind pushing the car. Hold the wheel firmly."), w * 3.6), 1, 0.85, 0.5, 6)
                end
            end
        end
    end
    -- a pe: andar contra vento forte e mais lento (1 = normal)
    function R.passo_vento(jog): number
        local w = met.vento_real or 0
        if w < 12 or abrigado(jog) then return 1 end
        local vx, vy = vetor_vel(jog)
        local v = sqrt(vx * vx + vy * vy)
        if v < 0.8 then return 1 end
        local a = rad(met.vento_dir or 90)
        local contra = (sin(a) * vx + cos(a) * vy) / v -- 1 = de frente para o vento
        return 1 - clamp((w * contra - 10) / 60, 0, 0.28)
    end

    -- ------------------------------------------------------------------ postos antes e depois do furacao
    local filas: { [string]: number } = {}
    -- quanto a bomba enche (0 = nada) e o motivo. Cada posto seca numa hora diferente.
    function R.posto(nome: string, eletrico: boolean?): (number, string?)
        local prev = G.prev
        if not CFG.antes_depois_furacao or not prev then return 1, nil end
        if eletrico then -- carregador: so precisa de luz na rua
            local escuro = (furacao.ativo and furacao.fase ~= "chegando")
                or (prev.sem_luz and prev.sorte(vise.joaat(nome) % 99991, 301) < 0.85 - 0.25 * (prev.dias_apos or 0))
            if escuro then return 0, T("Carregador sem energia: a luz ainda não voltou aqui.", "Charger has no power: electricity isn't back here yet.") end
            return 1, nil
        end
        local f, chance, fila = prev.furacao, 0, 0
        if f and not f.desvia and f.faltam > 0 and f.faltam <= 48 then
            chance = lerp(0.68, 0.05, f.faltam / 48)
            fila = lerp(75, 20, f.faltam / 48)
        elseif furacao.ativo then
            return 0, T("Posto fechado por causa do furacão.", "Gas station closed because of the hurricane.")
        elseif prev.sem_luz then
            chance, fila = clamp(0.8 - 0.25 * (prev.dias_apos or 0), 0.1, 0.8), 45
        end
        if chance <= 0 then filas = {}; return 1, nil end
        if prev.sorte(vise.joaat(nome) % 99991, 300) < chance then
            return 0, if prev.sem_luz then T("Sem combustível: este posto ainda está sem luz ou não recebeu entrega. Tente outro.", "No fuel: this station still has no power or hasn't been resupplied. Try another one.")
                else T("Acabou o combustível neste posto: todo mundo veio encher o tanque antes do furacão. Tente outro.", "This station ran dry: everyone came to fill up before the hurricane. Try another one.")
        end
        -- fila: espera parado ate chegar a sua vez
        local ate = filas[nome]
        if ate == nil or agora() - ate > 240 then
            ate = agora() + fila * (0.6 + rand() * 0.6)
            filas[nome] = ate
        end
        if agora() < ate then return 0, string.format(T("Fila no posto: sua vez em ~%d s. Fique parado.", "Line at the pump: your turn in ~%d s. Stay parked."), floor((ate - agora()) / 5 + 1) * 5) end
        return 0.7, nil
    end

    -- ------------------------------------------------------------------ gente e carros na rua
    function R.densidade(d: { number })
        local prev = G.prev
        if not prev then return end
        local f = prev.furacao
        local h = if f and not f.desvia then f.faltam else 99 -- horas ate o furacao tocar a terra; negativo = ja chegou
        if h < 16 and h > -(f.fim + 6) then
            -- a rua esvazia desde a vespera: primeiro quem passeia e quem esta sentado nos bares, por ultimo os carros.
            -- No meio do furacao nao ha ninguem; no olho uns poucos saem para olhar; depois a cidade volta devagar
            local gente, carro
            if h > 0 then gente, carro = clamp((h - 2) / 13, 0, 1), clamp((h - 0.5) / 7, 0, 1)
            elseif h > -f.fim then gente, carro = if furacao.olho then 0.15 else 0, if furacao.olho then 0.05 else 0
            else local k = (-h - f.fim) / 6; gente, carro = 0.04 + 0.2 * k, 0.05 + 0.25 * k end
            d[1] = min(d[1], if gente <= 0 then 0 else 1); d[2] *= gente; d[3] *= if h <= 0 and h > -f.fim then 0 else gente; d[4] *= carro -- no olho ninguem senta no bar nem entra no mar
        elseif prev.sem_luz then
            local k = clamp(0.4 + 0.25 * (prev.dias_apos or 0), 0.4, 1)
            d[2] *= k; d[4] *= k
        end
    end

    function R.passo(jog, pz: number, dt: number)
        local prev = G.prev
        met.vento_real = max(if prev then prev.vento else 0, ctx.vento_ctl.atual)
        met.vento_dir = if prev then prev.dir else 90
        cuidar_trovao(jog)
        cuidar_mar(dt)
        cuidar_chao(jog, dt)
        cuidar_carro(jog, pz, dt)
        if agora() >= (R.prox_guardar or 0) then R.prox_guardar = agora() + 60; R.guardar() end
    end
    function R.limpar()
        R.guardar()
        if car.v and car.baixo then nat("VEHICLE::SET_VEHICLE_REDUCE_GRIP", "h,b->", car.v, false) end
        nat("MISC::_CLEAR_WIND_DIRECTION", "->")
        nat("MISC::_CLEAR_PUDDLE_LEVEL_OVERRIDE", "->")
        if rua.posto > 0 then nat("VISE::_CLEAR_TIMECYCLE_VAR_OVERRIDE", "u32->b", SOAK); nat("VISE::_CLEAR_TIMECYCLE_VAR_OVERRIDE", "u32->b", WET) end
        if mar.posto then nat("WATER::_SET_GLOBAL_WATER_HEIGHT_OFFSET", "f32->", 0.0) end
        for _, s in ipairs(tocando) do pcall(vise.audio.stop, s.id) end
        clima.pocas_fora = false
    end
    return R
end
