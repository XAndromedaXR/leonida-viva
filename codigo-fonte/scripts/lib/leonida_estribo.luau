-- Leonida Viva: viajar em pe no estribo de tras do caminhao de lixo, descer e subir (25/12/2026).
--   local E = require("leonida_estribo")(B)
--   E.tem("mb210")                              -- este caminhao tem estribo?
--   E.viajar(h, carro, lado, modelo)            -- ja comeca em cima dele (longe da vista); lado: -1 esquerda, 1 direita
--   E.firme(h)                                  -- os pes ja estao na altura certa? (acertar antes de sair rodando)
--   E.descer(h, x, y, pronto)                   -- desce andando para o lado de onde vai (x, y); pronto() = ja esta no chao e livre
--   E.voltar(h, carro, lado, modelo, v, pronto) -- anda ate o estribo e sobe; pronto() = ja esta em cima
--   E.em_cima(h) / E.esta(h)                    -- viajando / em qualquer parte do caminho
--   E.largar(h)                                 -- solta ja (susto, tiro, carro sumiu)
--   E.cuidar()                                  -- todo quadro
-- Nos caminhoes deste jogo os bancos 1 e 2 sao os degraus atras da cabine, e ali so existe a pose de viajar: sem gesto de subir nem de descer,
-- quem senta fica preso (medido em 25/12/2026). O lugar do gari e o estribo de tras, com a barra para segurar. As poses e os gestos sao os da
-- lateral da van da tropa de choque: o degrau dela fica a 0,45 m do chao, o do caminhao a 0,48. O corpo vai preso ao caminhao e, para subir e
-- descer, segue o mesmo caminho que o gesto faria sozinho; a mao de cima e levada ate a barra (SET_IK_TARGET com a opcao 4: o punho vai ao ponto pedido).
return function(B: any): any
    local nat = B.nat
    local min, max, abs, pi = math.min, math.max, math.abs, math.pi
    local E: any = { lista = {}, altura = {} }
    -- visto da origem do caminhao, para o lado direito (o esquerdo e o espelho): corpo (lado, frente), altura do degrau, e o punho na barra (lado, frente, altura)
    local CARRO: { [string]: any } = { mb210 = { lado = 1.45, frente = -5.10, degrau = -0.695, chao = -1.17, punho = { 1.16, -5.33, 0.95 } } }
    local V = "gameplay@vehicles@car@"
    local SOLA = 0.05 -- o osso da ponta do pe fica 5 cm acima da sola
    local EM_PE = 0.99 -- o corpo de quem esta em pe, acima do chao
    -- caminho do corpo em cada gesto, do lado esquerdo: segundo, para a direita, para a frente, quanto da altura ja fez (0 a 1), giro em graus (+ = esquerda)
    local SOBE = { { 0, 0 }, { 0.05, 0.03 }, { 0.14, 0.2 }, { 0.24, 0.47 }, { 0.34, 0.76 }, { 0.43, 0.94 }, { 0.52, 1 } }
    local DESCE: { [string]: any } = {
        tras = { "get_out_walk_45", "get_out_walk_-45", { { 0, 0, 0, 0, 0 }, { 0.05, -0.01, -0.06, 0.10, 11 }, { 0.14, -0.03, -0.17, 0.30, 34 }, { 0.24, -0.05, -0.29, 0.55, 60 }, { 0.34, -0.06, -0.41, 0.78, 86 }, { 0.43, -0.06, -0.51, 0.95, 106 },
            { 0.52, -0.06, -0.62, 1, 123 }, { 0.61, -0.07, -0.73, 1, 133 }, { 0.71, -0.11, -0.83, 1, 135 }, { 0.81, -0.15, -0.92, 1, 135 } } },
        lado = { "get_out_walk_90", "get_out_walk_-90", { { 0, 0, 0, 0, 0 }, { 0.09, 0, 0, 0, 0 }, { 0.14, -0.01, -0.06, 0.04, 11 }, { 0.18, -0.02, -0.11, 0.13, 22 }, { 0.23, -0.03, -0.16, 0.26, 33 }, { 0.28, -0.05, -0.21, 0.45, 44 },
            { 0.32, -0.07, -0.25, 0.63, 53 }, { 0.37, -0.09, -0.29, 0.82, 61 }, { 0.42, -0.12, -0.31, 0.96, 67 }, { 0.46, -0.14, -0.32, 1, 70 }, { 0.56, -0.21, -0.31, 1, 71 }, { 0.65, -0.28, -0.28, 1, 71 } } },
    }
    local function pasta(s: number, qual: string): string return V .. string.gsub(qual, "LADO", if s < 0 then "ext_left_1" else "ext_right_1") end
    local VIAJA, SUBINDO, SOLTANDO, SAINDO = "in_seat@van@riot@LADO@normal@base", "enter@van@riot@LADO@normal", "exit@van@riot@LADO@normal@common", "exit@van@riot@LADO@normal@no_door"
    local JO = vise.joaat
    local function A(): any local a = (vise :: any).anim; return if type(a) == "table" and type(a.play) == "function" then a else nil end
    function E.tem(modelo: string): boolean return CARRO[modelo] ~= nil and A() ~= nil end
    -- pede os gestos com antecedencia; true = ja chegaram todos
    function E.preparar(lado: number): boolean
        local a = A()
        if not a then return false end
        local tudo = true
        for _, q in ipairs({ VIAJA, SUBINDO, SOLTANDO, SAINDO }) do
            local p = pasta(lado, q)
            pcall(a.request_dict, p)
            local ok, veio = pcall(a.has_dict_loaded, p)
            if not ok or veio ~= true then tudo = false end
        end
        return tudo
    end
    local function tocar(e: any, qual: string, clipe: string, o: any)
        local a = A()
        if not a then return end
        o.auto_request, o.timeout = true, 3
        e.pasta, e.clipe, e.em, e.comecou = pasta(e.s, qual), clipe, B.agora, nil
        pcall(a.play, e.h, e.pasta, clipe, o)
    end
    -- em que segundo o gesto esta de verdade (o jogo demora um pouco para comecar); depois que comecou, anda pelo relogio
    local function segundo(e: any, dura: number): number
        if e.comecou then return B.agora - e.comecou end
        local ok, f = nat("ENTITY::GET_ENTITY_ANIM_CURRENT_TIME", "h,u32,u32->f32", e.h, JO(e.pasta), JO(e.clipe))
        if ok and type(f) == "number" and f > 0 and f < 0.5 then e.comecou = B.agora - f * dura elseif B.agora - e.em > 0.5 then e.comecou = B.agora end
        return if e.comecou then B.agora - e.comecou else 0
    end
    local function rumo_de(h: any): number local ok, r = nat("ENTITY::GET_ENTITY_HEADING", "h->f32", h); return if ok and type(r) == "number" then r else 0 end
    local function volta(a: number): number return (a + pi) % (2 * pi) - pi end
    local function visto(carro: any, x: number, y: number, z: number): (number, number, number) -- lado, frente e altura vistos do caminhao, ate numa ladeira
        local ok, l, f, a = nat("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS", "h,v3->v3", carro, x, y, z)
        if ok and type(l) == "number" then return l, f, a end
        return 0, 0, 0
    end
    local function ponto(carro: any, lado: number, frente: number, alto: number?): (number, number, number)
        local ok, x, y, z = nat("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", carro, lado, frente, alto or 0)
        if ok and type(x) == "number" then return x, y, z end
        local cx, cy, cz = B.onde(carro)
        return cx or 0, cy, cz
    end
    local function osso(e: any, nome: string): (number?, number, number)
        local ok, i = nat("PED::GET_PED_BONE_INDEX", "h,u32->i32", e.h, JO(nome))
        if not ok or type(i) ~= "number" or i < 0 then return nil, 0, 0 end
        local ok2, x, y, z = nat("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", e.h, i)
        if not ok2 or type(x) ~= "number" then return nil, 0, 0 end
        return visto(e.carro, x, y, z)
    end
    local function prender(e: any, l: number, f: number, a: number, r: number)
        nat("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", e.h, e.carro, -1, l, f, a, 0, 0, r, false, false, false, true, 2)
        e.preso = true
    end
    local function soltar(e: any)
        if e.preso and B.existe(e.h) then nat("ENTITY::DETACH_ENTITY", "h,b,b->", e.h, true, true) end
        e.preso = nil
    end
    local function de(h: any): any
        for _, e in ipairs(E.lista) do if e.h == h then return e end end
        return nil
    end
    function E.esta(h: any): boolean return de(h) ~= nil end
    function E.em_cima(h: any): boolean local e = de(h); return e ~= nil and e.fase == "viaja" end
    function E.firme(h: any): boolean local e = de(h); return e == nil or e.pes == true end
    local function novo(h: any, carro: any, lado: number, modelo: string): any
        local e = de(h)
        if not e then e = { h = h }; table.insert(E.lista, e) end
        e.carro, e.s, e.modelo, e.m, e.t0, e.comecou = carro, lado, modelo, CARRO[modelo], B.agora, nil
        e.a = E.altura[h] or 0.265
        return e
    end
    local function lugar(e: any) prender(e, e.s * e.m.lado, e.m.frente, e.a, 0) end
    local function pose(e: any, mistura: number)
        local v = B.vel(e.carro)
        local quer = if v > (if e.pose == "sit_fast" then 6 else 8) then "sit_fast" elseif v > (if e.pose == "sit" then 2 else 1) then "sit_slow" else "sit"
        local a = A()
        if e.pose == quer and B.agora >= (e.prox_ver or 0) and a then -- continua tocando?
            e.prox_ver = B.agora + 1.5
            local ok, sim = pcall(a.is_playing, e.h, e.pasta, e.clipe)
            if ok and sim == false then e.pose = nil end
        end
        if e.pose == quer then return end
        e.pose, e.prox_ver = quer, B.agora + 2.5
        tocar(e, VIAJA, quer, { loop = true, blend_in = mistura })
    end
    -- a mao de cima (direita no estribo esquerdo, esquerda no direito) segura a barra: tem que ser pedido a cada quadro
    local function segurar(e: any, mistura: number)
        local p = e.m.punho
        nat("PED::SET_IK_TARGET", "h,i32,h,i32,v3,i32,i32,i32->", e.h, if e.s < 0 then 4 else 3, e.carro, -1, e.s * p[1], p[2], p[3], 4, mistura, 250)
    end
    -- os pes no degrau: cada corpo tem a sua altura de perna, medida uma vez com a pose ja tocando e o caminhao parado
    local function acertar_pes(e: any)
        if e.pes or B.agora - e.t0 < 0.8 or not e.pose or B.vel(e.carro) > 0.5 then return end
        local x1, _, a1 = osso(e, "SKEL_L_Toe0")
        local x2, _, a2 = osso(e, "SKEL_R_Toe0")
        if not x1 or not x2 then return end
        e.pes = true
        local falta = e.m.degrau + SOLA - min(a1, a2)
        if abs(falta) < 0.3 then
            e.a += falta
            E.altura[e.h] = e.a
            lugar(e)
        end
    end
    function E.viajar(h: any, carro: any, lado: number, modelo: string)
        local e = novo(h, carro, lado, modelo)
        e.fase, e.pose, e.pes, e.pronto = "viaja", nil, E.altura[h] ~= nil, nil
        lugar(e)
        pose(e, 0)
    end
    function E.descer(h: any, x: number?, y: number?, pronto: (() -> ())?)
        local e = de(h)
        if not e or e.fase ~= "viaja" then if pronto and not e then pronto() end; return end
        local caminho = "tras"
        if x and y then -- para onde ele vai: para o lado do estribo dele, ou para tras do caminhao
            local _, _, z = B.onde(e.carro)
            local l, f = visto(e.carro, x, y, z)
            if l * e.s > e.m.lado + 1.2 and f > e.m.frente - 1.5 then caminho = "lado" end
        end
        e.fase, e.sai, e.pronto, e.t0, e.chao = "solta", DESCE[caminho], pronto, B.agora, nil
        tocar(e, SOLTANDO, "get_out_start_nodoor", { blend_in = 0.2, blend_out = 0.2, hold_last_frame = true })
    end
    -- onde ficar de pe, de frente para o caminhao, para comecar a subir
    function E.ponto(carro: any, lado: number, modelo: string): (number, number, number, number)
        local m = CARRO[modelo]
        local x, y, z = ponto(carro, lado * (m.lado + 0.34), m.frente + 0.08)
        return x, y, B.chao(x, y, z) or z + m.chao, volta(rumo_de(carro) + lado * pi / 2)
    end
    -- ele passa por fora e entra de frente para o caminhao, em vez de chegar de lado e girar parado
    local function por_fora(e: any): (number, number, number)
        local x, y, z = ponto(e.carro, e.s * (e.m.lado + 1.15), e.m.frente - 0.6)
        return x, y, B.chao(x, y, z) or z + e.m.chao
    end
    function E.voltar(h: any, carro: any, lado: number, modelo: string, v: number, pronto: (() -> ())?)
        local antes = de(h)
        if antes and antes.fase == "viaja" then if pronto then pronto() end; return end
        if antes and (antes.fase == "sobe" or antes.fase == "chega") then return end -- ja esta subindo
        local e = novo(h, carro, lado, modelo)
        e.fase, e.pronto, e.v = "vai", pronto, v
        local x, y, z = por_fora(e)
        E.preparar(lado)
        B.ir(h, x, y, z, v)
    end
    function E.largar(h: any)
        for i, e in ipairs(E.lista) do
            if e.h == h then
                soltar(e)
                table.remove(E.lista, i)
                if B.inteira(h) and e.fase ~= "vai" then nat("TASK::CLEAR_PED_TASKS", "h,b,b->", h, false, false) end
                return
            end
        end
    end
    -- valor da tabela no segundo t: { t, a, b, c... }
    local function na_tabela(q: any, t: number, k: number): number
        for i = 2, #q do
            if t < q[i][1] then
                local u = (t - q[i - 1][1]) / (q[i][1] - q[i - 1][1])
                return q[i - 1][k] + (q[i][k] - q[i - 1][k]) * max(u, 0)
            end
        end
        return q[#q][k]
    end
    local FASE: { [string]: any } = {}
    function FASE.viaja(e: any)
        pose(e, 0.5)
        acertar_pes(e)
        segurar(e, 250)
    end
    function FASE.solta(e: any)
        segurar(e, 250)
        if segundo(e, 0.867) >= 0.8 then
            e.fase = "desce"
            tocar(e, SAINDO, e.sai[if e.s < 0 then 1 else 2], { blend_in = 0.12, blend_out = 0.35 })
        end
    end
    function FASE.desce(e: any)
        local q = e.sai[3]
        local s = segundo(e, 2.4)
        local fim = q[#q][1]
        local t = min(s, fim)
        local l, f = e.s * (e.m.lado - na_tabela(q, t, 2)), e.m.frente + na_tabela(q, t, 3)
        if not e.chao then -- altura do corpo em pe na rua, vista do caminhao
            local x, y, z = ponto(e.carro, l, f)
            e.chao = (B.chao(x, y, z + 0.3) or z + e.m.chao) - z + EM_PE
        end
        if t < 0.24 then segurar(e, 250) end -- larga a barra quando o pe chega no chao
        prender(e, l, f, e.a + (e.chao - e.a) * na_tabela(q, t, 4), -e.s * math.rad(na_tabela(q, t, 5)))
        if s >= fim then
            soltar(e)
            e.fase, e.t0 = "anda", B.agora
        end
    end
    function FASE.anda(e: any, i: number) -- os ultimos passos o proprio gesto da, ja solto
        if B.agora - e.t0 < 0.75 then return end
        table.remove(E.lista, i)
        if e.pronto then B.parte("estribo", e.pronto) end
    end
    function FASE.vai(e: any)
        local x, y = B.onde(e.h)
        local px, py, pz, r = E.ponto(e.carro, e.s, e.modelo)
        local vx, vy, vz = por_fora(e)
        if B.dist(x or vx, y, vx, vy) < 0.8 or B.dist(x or px, y, px, py) < 0.6 then
            e.fase, e.t0, e.la, e.virou = "chega", B.agora, nil, nil
            B.ir_reto(e.h, px, py, pz, 1.0, r)
        elseif B.agora - e.t0 > 6 and B.vel(e.h) < 0.15 and B.agora > (e.prox_ir or 0) then -- parou no caminho
            e.prox_ir = B.agora + 5
            B.ir(e.h, vx, vy, vz, e.v)
        end
    end
    function FASE.chega(e: any)
        local x, y, z = B.onde(e.h)
        local px, py, pz, r = E.ponto(e.carro, e.s, e.modelo)
        local d = B.dist(x or px, y, px, py)
        local torto = abs(volta(rumo_de(e.h) - r))
        local t = B.agora - e.t0
        if not e.la and (d < 0.25 or (d < 0.5 and t > 0.5 and B.vel(e.h) < 0.1)) then e.la = B.agora end
        if not e.la then
            if t > 5 then
                e.fase, e.t0 = "vai", B.agora
                local vx, vy, vz = por_fora(e)
                B.ir(e.h, vx, vy, vz, e.v)
            end
            return
        end
        if torto > 0.35 and B.agora - e.la < 2.5 then -- termina de virar para o caminhao antes de por o pe no estribo
            if not e.virou then e.virou = true; nat("TASK::TASK_ACHIEVE_HEADING", "h,f32,i32->", e.h, r % (2 * pi), 2000) end
            return
        end
        if not E.preparar(e.s) and B.agora - e.la < 5 then return end
        e.fase, e.pose = "sobe", nil
        local l, f, a = visto(e.carro, x or px, y, z)
        e.de = { l, f, a, volta(rumo_de(e.h) - rumo_de(e.carro)) }
        tocar(e, SUBINDO, "get_in", { blend_in = 0.2, blend_out = 0.2, hold_last_frame = true })
    end
    function FASE.sobe(e: any)
        local s = segundo(e, 2.2)
        local k = na_tabela(SOBE, s, 2)
        local q = e.de
        if e.comecou then prender(e, q[1] + (e.s * e.m.lado - q[1]) * k, q[2] + (e.m.frente - q[2]) * k, q[3] + (e.a - q[3]) * k, q[4] * (1 - k)) end
        if s > 0.28 then segurar(e, 300) end
        if s > 2.05 then
            local f = e.pronto
            e.fase, e.t0, e.pronto = "viaja", B.agora, nil
            pose(e, 0.25)
            if f then B.parte("estribo", f) end
        end
    end
    function E.cuidar()
        for i = #E.lista, 1, -1 do
            local e = E.lista[i]
            if not B.existe(e.h) then table.remove(E.lista, i); E.altura[e.h] = nil
            elseif not B.existe(e.carro) or not B.inteira(e.h) then -- o caminhao sumiu, ou a pessoa caiu
                soltar(e)
                table.remove(E.lista, i)
            else FASE[e.fase](e, i) end
        end
    end
    function E.limpar() for _, e in ipairs(E.lista) do soltar(e) end; E.lista = {} end
    return E
end
