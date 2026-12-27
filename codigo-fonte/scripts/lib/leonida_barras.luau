-- Leonida Viva: o corpo nas barras do proprio jogo (24/12/2026). Carregado pelo script principal.
--  * Sem HUD proprio: fome, sede, calor, frio, sono, gripe e ferimentos mexem na vida e no folego que
--    o jogo ja mostra. Bem alimentado, a vida volta mais depressa; com fome ela volta devagar e para no
--    meio; sangrando nao volta. Cansado ou com sede, o folego enche devagar e nao chega ate o fim; no
--    calor, no frio, com a roupa encharcada ou mancando, ele acaba antes.
--  * Sol e sombra: um raio na direcao do sol diz se voce esta no sol ou na sombra de um predio, de uma
--    arvore ou de um guarda-sol. No sol direto o corpo sente ate 5 graus a mais.
--  * Rosto cansado, assustado ou contente; no frio de menos de 10 graus sai vapor da boca.
--  * Calor extremo por tempo demais: a vista escurece e voce desmaia por alguns segundos (raro).
-- So este arquivo mexe nesses multiplicadores. Se outro mod (ou o jogo) puser um valor dele, o nosso
-- multiplica por cima. Em missao, com o modo sobrevivencia desligado, na troca de personagem e ao
-- descarregar, tudo volta ao que era.
return function(ctx: any)
    local CFG, met, nec, campo, pos, tor = ctx.CFG, ctx.met, ctx.nec, ctx.campo, ctx.pos, ctx.tor
    local G = ctx.ganchos
    local agora, log, nat, chamar, F, id, T, clamp = ctx.agora, ctx.log, ctx.nat, ctx.chamar, ctx.F, ctx.id, ctx.T, ctx.clamp
    local em_veiculo, veiculo_do, a_pe, na_agua, abrigado, velocidade = ctx.em_veiculo, ctx.veiculo_do, ctx.a_pe, ctx.na_agua,
        ctx.abrigado, ctx.velocidade
    local rand, max, min, abs, floor, sin, cos = math.random, math.max, math.min, math.abs, math.floor, math.sin, math.cos

    -- sol = quanto do sol direto pega em voce agora (0 a 1); no_sol = nil quando nao da para saber
    local B: any = { erros = 0, sol = 0.0, no_sol = nil, comeu_ate = 0.0, animo_ate = 0.0, contente_ate = 0.0 }
    local SEM_FERIDA = { sangra = 0, perna = 0, dor = 0 }
    B.ferido = SEM_FERIDA

    -- ------------------------------------------------------------------ os multiplicadores do jogo
    -- vida = recarga da vida; teto = ate onde ela volta sozinha (-1 = o normal do jogo);
    -- volta = recarga do folego; gasto = quanto o folego gasta
    local NORMAL: { [string]: number } = { vida = 1, teto = -1, volta = 1, gasto = 1 }
    local LER: { [string]: string } = { volta = "PED::_GET_STAMINA_RECHARGE_MULTIPLIER", gasto = "PED::_GET_STAMINA_DEPLETION_MULTIPLIER" }
    local posto: any = nil -- { jog, k = fator nosso, val = valor escrito, base = valor de quem mais mexe, em }
    local function por(nome: string, jog: any, v: number)
        if nome == "vida" then
            local ok, p = nat("PLAYER::PLAYER_ID", "->i32")
            if ok and type(p) == "number" then nat("PLAYER::SET_PLAYER_HEALTH_RECHARGE_MULTIPLIER", "i32,f32->", p, v) end
        elseif nome == "teto" then nat("PED::_SET_MAX_HEALTH_RECHARGE_PERCENT", "h,f32->", jog, v)
        elseif nome == "volta" then nat("PED::_SET_STAMINA_RECHARGE_MULTIPLIER", "h,f32->", jog, v)
        else nat("PED::_SET_STAMINA_DEPLETION_MULTIPLIER", "h,f32->", jog, v) end
    end
    local function base_de(nome: string, jog: any): number
        local b = posto.base[nome] or 1
        local ler = LER[nome]
        if not ler then return b end
        local ok, v = nat(ler, "h->f32", jog)
        if not ok or type(v) ~= "number" or v ~= v or v < 0.05 or v > 10 then return b end
        local meu = posto.val[nome]
        if meu and abs(v - meu) < 0.02 then return b end -- continua o que nos pusemos
        posto.base[nome] = v
        return v
    end
    local function devolver()
        local p = posto
        posto = nil
        if not p or not vise.native.handle_valid(p.jog) then return end
        for nome in pairs(p.k) do por(nome, p.jog, if nome == "teto" then -1 else p.base[nome] or 1) end
    end
    local function aplicar(jog: any, alvo: { [string]: number })
        if posto and posto.jog ~= jog then devolver() end
        if not posto then posto = { jog = jog, k = {}, val = {}, base = {}, em = {} } end
        for nome, k in pairs(alvo) do
            local antes = posto.k[nome]
            local neutro = abs(k - NORMAL[nome]) < 0.02
            if neutro then k = NORMAL[nome] end -- a barra do jogo volta exatamente ao que era
            if antes == nil and neutro then
                -- nunca mexemos e nao precisa
            elseif antes == nil or abs(k - antes) >= 0.03 or (neutro and antes ~= NORMAL[nome]) or agora() - posto.em[nome] > 10 then
                local v = if nome == "teto" then k else k * base_de(nome, jog)
                por(nome, jog, v)
                posto.em[nome] = agora()
                if neutro then posto.k[nome], posto.val[nome] = nil, nil else posto.k[nome], posto.val[nome] = k, v end
            end
        end
    end

    -- ------------------------------------------------------------------ quanto o corpo cobra
    local function reta(v: number, a: number, b: number, na: number, nb: number): number
        return na + (nb - na) * clamp((v - a) / (b - a), 0, 1)
    end
    local function alvos(): ({ [string]: number }, number)
        local fome, sede, energia, corpo = nec.fome, nec.sede, nec.energia, nec.corpo
        local c, f = G.corpo, B.ferido
        local doente = c ~= nil and (c.febre or 0) > 0
        local calor, frio = clamp((corpo - 37.7) / 1.3, 0, 1), clamp((36.1 - corpo) / 1.1, 0, 1)
        local vida = reta(fome, 0, 40, 0.1, 1) * reta(sede, 0, 30, 0.25, 1)
        if fome > 75 and sede > 70 and energia > 45 then vida = 1.25 end
        if agora() < B.comeu_ate then vida += 0.35 end
        if doente then vida *= 0.6 end
        vida *= 1 - 0.5 * f.dor
        if f.sangra > 0.02 then vida = 0 end
        local volta = reta(energia, 0, 50, 0.35, 1) * reta(sede, 0, 40, 0.5, 1) * (1 - 0.45 * calor) * (1 - 0.35 * frio) * (1 - 0.35 * f.dor)
        if doente then volta *= 0.7 end
        if agora() < B.animo_ate then volta = volta * 1.3 + 0.1 end
        local gasto = 1 + 0.45 * calor + 0.2 * frio + reta(energia, 0, 30, 0.35, 0) + 0.5 * f.perna + clamp((met.sensacao - 33) / 40, 0, 0.2)
        if (nec.molhado or 0) > 50 then gasto += 0.15 end
        if nec.roupa == 3 and met.sensacao > 27 then gasto += 0.2 end
        if doente then gasto += 0.3 end
        local cheio = min(reta(energia, 0, 40, 0.5, 1), reta(sede, 0, 15, 0.6, 1), reta(fome, 0, 10, 0.7, 1), 1 - 0.25 * calor, 1 - 0.35 * f.dor)
        return { vida = clamp(vida, 0, 1.6), teto = if fome < 12 or sede < 8 then 0.35 else -1, volta = clamp(volta, 0.15, 1.5), gasto = min(gasto, 1.9) }, max(cheio, 0.4)
    end
    -- cansado: o folego nao enche ate o fim (o que passar do teto escorre aos poucos)
    local function segurar_folego(jog: any, teto: number, dt: number)
        if teto > 0.985 then return end
        local ok, v = nat("PED::_GET_PED_STAMINA", "h->f32", jog)
        local ok2, m = nat("PED::_GET_PED_MAX_STAMINA", "h->f32", jog)
        if not ok or not ok2 or type(v) ~= "number" or type(m) ~= "number" or m <= 0 or m ~= m or v ~= v then return end
        local sobra = v - m * teto
        if sobra > m * 0.005 then nat("PED::CHANGE_PED_STAMINA", "h,f32->b", jog, -min(sobra, m * 0.12 * dt)) end
    end
    local function dar_folego(parte: number)
        local jog = B.jog
        if not jog or not vise.native.handle_valid(jog) then return end
        local ok, m = nat("PED::_GET_PED_MAX_STAMINA", "h->f32", jog)
        if ok and type(m) == "number" and m > 0 and m < 1e5 then nat("PED::CHANGE_PED_STAMINA", "h,f32->b", jog, m * parte) end
    end
    -- quando piora, a barra do proprio jogo aparece por um instante (ela costuma ficar escondida)
    local medidor = { vida = 0, folego = 0, prox = 0.0 }
    local function mostrar_barra(vida: number, folego: number)
        local nv, nf = floor((1 - min(vida, 1)) * 3 + 0.02), floor((1 - min(folego, 1)) * 4 + 0.02)
        if agora() >= medidor.prox and (nv > medidor.vida or nf > medidor.folego) then
            medidor.prox = agora() + 60
            nat("HUD::_NOTIFY_HUD_METER_CHANGED", "i32->", if nv > medidor.vida then 0 else 1)
        end
        medidor.vida, medidor.folego = nv, nf
    end

    -- ------------------------------------------------------------------ sol ou sombra
    local F_RES = { F("i32,buf,buf,buf,buf,b->i32", id) }
    local b1, b2, b3, b4 = buffer.create(64), buffer.create(64), buffer.create(64), buffer.create(64)
    local prox_sol, alvo_sol = 0.0, 0.0
    local function cuidar_sol(jog: any, dt: number)
        if agora() >= prox_sol then
            prox_sol = agora() + 1.2
            alvo_sol, B.no_sol = 0, false
            local p = G.prev
            if p and p.sol_dir and not abrigado(jog) then
                local ex, ny, up = p.sol_dir(p.hf or 12)
                local forca = p.sol_aqui(p.hf or 12)
                local v = if em_veiculo(jog) then veiculo_do(jog) else nil
                if v and not (G.real and G.real.veiculo_aberto(v)) then forca = 0 end -- dentro do carro quem conta e o calor do carro
                if up > 0.09 and forca > 0.08 then
                    local ok, h = nat("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32",
                        pos.x + ex * 0.5, pos.y + ny * 0.5, pos.z + 0.75, pos.x + ex * 70, pos.y + ny * 70, pos.z + 0.75 + up * 70, 1 + 16 + 256, v or jog, 7)
                    local tapado = false
                    if ok and type(h) == "number" then
                        buffer.fill(b1, 0, 0)
                        local ok2, st = chamar("SHAPETEST::GET_SHAPE_TEST_RESULT", F_RES, h, b1, b2, b3, b4, false)
                        tapado = ok2 and st == 2 and buffer.readu32(b1, 0) ~= 0
                    end
                    if not tapado then alvo_sol, B.no_sol = forca, true end
                end
            end
        end
        B.sol += (alvo_sol - B.sol) * clamp(dt / 6, 0, 1)
    end

    -- ------------------------------------------------------------------ rosto
    local HUMOR: { [string]: number } = { cansado = 0x8F43E955, assustado = 0xDD86AA56, panico = 0xDE533BC6, contente = 0x2C823F84 }
    local rosto: any = { nome = nil, jog = nil, ate = 0.0 }
    local function por_rosto(jog: any, nome: string?)
        if rosto.nome == nome and rosto.jog == jog then return end
        if nome == nil then
            if rosto.nome and rosto.jog == jog then nat("PED::_CLEAR_PLAYER_FACIAL_MOOD", "h->", jog) end
        else
            nat("PED::_SET_PLAYER_FACIAL_MOOD", "h,u32,i32->", jog, HUMOR[nome], 2)
        end
        rosto.nome, rosto.jog, rosto.ate = nome, jog, agora() + 4
    end
    local function cuidar_rosto(jog: any)
        if agora() < rosto.ate and rosto.jog == jog then return end -- a cara nao fica trocando
        local quer: string? = nil
        B.cara = nil
        if tor.ativo and tor.descida > 0.6 and tor.dist < 700 then quer = "panico"
        elseif (B.susto or 0) > 0.7 or B.ferido.sangra > 0.35 then quer = "assustado"
        elseif nec.energia < 22 or nec.corpo > 38.3 or (G.corpo and (G.corpo.sombra or 0) > 0.45) then quer = "cansado"
        elseif agora() < B.contente_ate then quer = "contente" end
        B.cara = quer
        if vise.exports.has("leonida.reacoes") then -- quem poe a cara e o leonida_reacoes, que junta isto com o que acontece em volta
            rosto.nome, rosto.jog, rosto.ate = nil, jog, agora() + 0.5
            return
        end
        por_rosto(jog, quer)
    end

    -- ------------------------------------------------------------------ vapor da respiracao no frio
    local vapor = { prox = 0.0, pediu = false, asset = vise.joaat("anm_ig_media"), nome = vise.joaat("anm_igm_coldroom_breath") }
    local function cuidar_vapor(jog: any)
        if met.temp > 9.5 or agora() < vapor.prox then return end
        vapor.prox = agora() + 1
        if abrigado(jog) or na_agua(jog) or em_veiculo(jog) or not a_pe(jog) then return end
        local ok, tem = nat("STREAMING::HAS_NAMED_PTFX_ASSET_LOADED", "u32->b", vapor.asset)
        if not ok then vapor.prox = agora() + 600; return end
        if tem ~= true then
            nat("STREAMING::REQUEST_NAMED_PTFX_ASSET", "u32->", vapor.asset)
            return
        end
        local okr, r = nat("ENTITY::GET_ENTITY_HEADING", "h->f32", jog)
        r = if okr and type(r) == "number" then r else 0
        local v = velocidade(jog)
        nat("GRAPHICS::USE_PARTICLE_FX_ASSET", "u32->", vapor.asset)
        nat("GRAPHICS::_TRIGGER_PARTICLE_FX_NON_LOOPED_AT_COORD", "u32,v3,v3,f32,b,b,b,b,i32->i32", vapor.nome,
            pos.x - sin(r) * (0.16 + v * 0.05), pos.y + cos(r) * (0.16 + v * 0.05), pos.z + 0.64, 0, 0, r, if v > 3 then 1.25 else 1, false, false, false, false, 0)
        vapor.prox = agora() + (if v > 4 then 1.4 elseif v > 1.4 then 2.5 else 3.7) * (0.85 + rand() * 0.3)
    end

    -- ------------------------------------------------------------------ desmaio (calor ou exaustao extremos)
    local desmaio = { desde = 0.0, prox = 0.0 }
    local ped_queda = buffer.create(128)
    local function cuidar_desmaio(jog: any)
        local c = G.corpo
        local calor = nec.corpo >= 39.4 or (nec.sede <= 0 and nec.corpo > 38.5)
        local sono = nec.energia <= 0.5 and c ~= nil and c.saude.acordado > 44
        if not (calor or sono) or not a_pe(jog) or em_veiculo(jog) or na_agua(jog) or (B.perigo or 0) > 0 or tor.ativo then desmaio.desde = 0; return end
        if agora() < desmaio.prox then return end
        if desmaio.desde == 0 then
            desmaio.desde = agora()
            G.dica("desmaio", if calor then T("A vista está escurecendo. Saia do sol agora.", "Your vision is going dark. Get out of the sun now.")
                else T("Você não aguenta mais ficar de pé. Durma.", "You can't stay on your feet anymore. Sleep."), 60, 7)
        elseif agora() - desmaio.desde > 28 then
            desmaio.desde, desmaio.prox = 0, agora() + 420
            campo.cochilo = agora() + 3.4
            buffer.fill(ped_queda, 0, 0)
            buffer.writeu32(ped_queda, 0, 0x1D381118) -- tombo simples (o mesmo que o jogo usa)
            buffer.writei32(ped_queda, 4, 4300)
            buffer.writei32(ped_queda, 8, 5600)
            nat("PED::_REQUEST_RAGDOLL_FOR_PED", "h,buf->b", jog, ped_queda)
            nec.corpo = min(nec.corpo, 38.3)
            nec.energia = max(nec.energia, 9)
            log("corpo: desmaiou (" .. (if calor then "calor" else "sono") .. ")")
            pcall(vise.events.emit, "leonida:desmaio", { x = pos.x, y = pos.y, z = pos.z, motivo = if calor then "calor" else "sono" })
        end
    end

    -- ------------------------------------------------------------------ chamado a cada 0,5 s pelas necessidades
    local prox_ler = 0.0
    function B.passo(jog: any, dt: number)
        B.jog = jog
        cuidar_vapor(jog)
        if not CFG.necessidades or not CFG.barras_do_jogo or G.missao then
            B.sol, B.no_sol = 0, nil
            if posto then devolver() end
            if rosto.nome then por_rosto(jog, nil) end
            return
        end
        if agora() >= prox_ler then -- o que os outros scripts sabem do corpo
            prox_ler = agora() + 1
            local ok, f = pcall(vise.exports.call, "leonida.ferimentos")
            B.ferido = if ok and type(f) == "table" and type(f.sangra) == "number" then f else SEM_FERIDA
            local ok2, s = pcall(vise.exports.call, "leonida.sentidos")
            B.susto = if ok2 and type(s) == "table" then tonumber(s.susto) or 0 else 0
            B.perigo = if ok2 and type(s) == "table" and min(s.tiro_ha or 1e9, s.explosao_ha or 1e9) < 40 then 1 else 0
        end
        cuidar_sol(jog, dt)
        local alvo, cheio = alvos()
        aplicar(jog, alvo)
        segurar_folego(jog, cheio, dt)
        mostrar_barra(alvo.vida, min(cheio, alvo.volta + 0.1))
        cuidar_rosto(jog)
        cuidar_desmaio(jog)
    end
    -- comeu ou bebeu: folego na hora e alguns minutos de recarga melhor
    local BEBER: { [string]: number } = { agua = 0.35, bebida = 0.2, refri = 0.3, cafe = 0.45 }
    local COMER: { [string]: boolean } = { comida = true, lanche = true, assado = true }
    function B.consumiu(tipo: string)
        if not CFG.necessidades or not CFG.barras_do_jogo then return end
        local g = BEBER[tipo]
        if g then
            dar_folego(g)
            B.animo_ate = max(B.animo_ate, agora() + (if tipo == "cafe" then 420 else 240))
        end
        if COMER[tipo] then
            B.comeu_ate = agora() + 150
            if nec.fome > 70 then B.contente_ate = agora() + 25 end
        elseif tipo == "alcool" then B.contente_ate = agora() + 40 end
    end
    function B.dormiu(_horas: number, bem: boolean)
        desmaio.desde = 0
        if bem then
            B.animo_ate = agora() + 600
            dar_folego(1)
        end
    end
    function B.limpar()
        devolver()
        if rosto.nome and vise.native.handle_valid(rosto.jog) then nat("PED::_CLEAR_PLAYER_FACIAL_MOOD", "h->", rosto.jog) end
        rosto.nome = nil
    end
    B.posto = function(): any return posto end -- para a bancada de testes
    return B
end
