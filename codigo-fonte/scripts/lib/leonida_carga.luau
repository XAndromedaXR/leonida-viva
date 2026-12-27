-- Leonida Viva: carregar coisas com as maos, com os gestos do proprio jogo (24 e 25/12/2026).
--   local C = require("leonida_carga")(B, seguro)
--   if C.pode() then C.pegar(h, "caixa", obj, false, function(certo) ... end) end   -- h ja esta parado na frente da coisa
--   C.pegar(h, "cone", obj, true, f, false, borda)  -- de cima do carro; borda = { x, y, z, nx, ny }: um ponto da beirada, a altura do assoalho e o lado de dentro
--   C.recuo("cone", piso, guardando)   -- a que distancia da beirada ela tem que parar
--   C.pegar(h, "cone", obj, "deitado", f)           -- caido no chao
--   B.ir(h, ...)                       -- anda com ela nas maos
--   C.por(h, function() ... end)       -- abaixa e deixa no chao
--   C.jogar(h, x, y, z, function() end) -- joga (saco no caminhao): a coisa some la dentro
--   C.guardar(h, function() end, borda, soltou)     -- ergue e poe dentro do carro; soltou(obj) = a mao largou (sem isso, a coisa some la dentro)
--   C.arrumar(obj, carro, lado, frente, altura, inclinada) -- dali ela desliza ate o canto dela e viaja presa no carro
--   C.largar(h)                        -- emergencia: solta no chao e segue
--   C.cuidar()                         -- todo quadro
--   C.sacola(h, obj, function() end)   -- sacola de loja na mao direita de quem ja esta andando; no fim (fugiu, sumiu) chama a funcao
-- A coisa acompanha as maos de verdade: o modulo le onde estao as duas maos e prende a caixa entre elas. Se o jogo
-- nao entregar os gestos, C.pode() passa a responder false e quem usa faz a tarefa sem carregar nada.
-- Tipos: "caixa" e "saco" (duas maos), "cone" (pela ponta, na mao direita, com o braco solto) e "cavalete" (duas maos, por cima).
-- Coisa alta (cone, cavalete): a mao pega na altura certa, e na hora de por ela fica no lugar assim que a base encosta no chao.
-- De dentro do carro ela sai deitada, por cima da beirada, e so fica em pe quando a base ja passou dali: a cada quadro o modulo
-- escolhe a inclinacao mais perto da que se quer aonde se chega sem atravessar a tampa (simulado com as medidas de cada carro).
-- O cavalete listrado tem uma dobradica no alto: vai fechado nas maos e no carro, e abre na hora de por no chao. A batida de um carro
-- fecha, e fechado ele nao para em pe: quem levanta pega pela ponta, ergue com a base no chao e abre de novo no lugar.
-- Cada gesto tem duas partes: a pessoa se estica (entrada) e depois ergue. O jogo deixaria os bracos cairem no fim da entrada:
-- por isso ela fica parada no ultimo quadro, e a segunda parte comeca pelo relogio (medido em 25/12/2026).
return function(B: any, seguro: any): any
    local nat, log = B.nat, B.log
    local sin, cos, min, max, abs, pi = math.sin, math.cos, math.min, math.max, math.abs, math.pi
    local IP = "gameplay@interaction_prop@"
    local C: any = { ativos = {}, sacolas = {}, indo = {} }
    local CAIXA, SACO = IP .. "carry@med_box_handles@default@2h", IP .. "carry@med_trash_bag@default@2h"
    -- gesto = { pasta, clipe, segundos ate poder andar, clipe da entrada, quanto ela dura, velocidade, mistura }
    local TIPO: { [string]: any } = {
        caixa = { chao = { IP .. "pickup@med_box_light@default@stand@2h@ground", "rf_base", 0.95, "rf_enter", 0.8 }, alto = { IP .. "pickup@med_box_light@default@stand@2h@mid", "rf_base", 1.0, "rf_enter", 0.867 },
            baixo = { IP .. "pickup@med_box_light@default@stand@2h@low", "rf_base", 1.0, "rf_enter", 0.867 }, cima = { IP .. "pickup@med_box_light@default@stand@2h@high", "rf_base", 1.3, "rf_enter", 0.8 },
            leva = { CAIXA, "grip" }, joga = { CAIXA, "throw", 5.3 }, cai = 0, reserva = { 0, 0.42, 0.12 },
            poe = { IP .. "pickup@med_box_light@default@stand@2h@ground", "rf_base", 1.6, "rf_enter", 0.8 } }, -- o "put_down" do jogo para a meio metro do chao, e a caixa cairia (medido em 25/12/2026)
        saco = { chao = { IP .. "pickup@med_trash_bag@default@stand@2h@ground", "rf_base", 1.0, "rf_enter", 0.733 }, alto = { IP .. "pickup@med_trash_bag@default@stand@2h@mid", "rf_base", 1.0, "rf_enter", 0.7 },
            leva = { SACO, "grip" }, poe = { SACO, "put_down", 4.1 }, joga = { SACO, "throw", 5.3 }, cai = 1, reserva = { 0, 0.34, -0.25 } }, -- o saco pende das maos
        -- pega = altura do punho em cima da base
        cone = { chao = { IP .. "pickup@med_tacklebox@ground@rh", "rf_base", 0.85, "rf_enter", 0.7 }, deitado = { IP .. "pickup@med_box_light@default@stand@rh@ground", "rf_base", 1.15, "rf_enter", 0.733 },
            alto = { IP .. "pickup@med_propane_tank@default@stand@rh@mid", "rf_base", 1.25, "rf_enter", 0.633 }, leva = { IP .. "carry@special_loco@shopping_bag@rh@walk", "grip_move" },
            poe = { IP .. "carry@med_tacklebox@default@rh", "put_down", 4.9 }, guarda = { IP .. "carry@med_propane_tank@default@rh@mid", "putdown_mid", 5.5 },
            uma = true, pega = 0.74, pende = 0.1, cai = 0, reserva = { 0.32, 0.02, -0.15 } },
        cavalete = { chao = { IP .. "pickup@med_box_light@default@stand@2h@low", "rf_base", 1.1, "rf_enter", 0.867 }, alto = { IP .. "pickup@med_box_light@default@stand@2h@high", "rf_base", 1.3, "rf_enter", 0.8 },
            leva = { CAIXA, "grip" }, poe = { CAIXA, "put_down", 4.8 }, guarda = { IP .. "pickup@med_box_light@default@stand@2h@high", "rf_base", 3.6, nil, nil, 0.3, 0.5 }, pega = 0.62, cai = 0, reserva = { 0, 0.5, 0.0 } },
    }
    TIPO.cavalete.caida = TIPO.caixa.chao -- derrubado por um carro: as duas maos vao ate o chao
    C.TIPO = TIPO
    local sabe: any = { v = 1, falhas = 0, nada = false }
    do
        local ok, s = pcall(vise.storage.get, "carga")
        if ok and type(s) == "table" and s.v == 1 then sabe = s end
    end
    C.sabe = sabe
    local function guardar() pcall(vise.storage.set, "carga", sabe) end
    local OSSO = { vise.joaat("SKEL_R_Hand"), vise.joaat("SKEL_L_Hand") }
    local function A(): any local a = (vise :: any).anim; return if type(a) == "table" and type(a.play) == "function" then a else nil end
    function C.pode(): boolean return not sabe.nada and A() ~= nil and seguro.pode("cargas") end
    -- pede os gestos com antecedencia (quando o caminhao sai, por exemplo); true = ja chegaram todos
    function C.preparar(tipo: string): boolean
        local a, t, todos = A(), TIPO[tipo], true
        if not a then return false end
        for _, nome in ipairs({ "chao", "alto", "leva", "poe", "joga", "deitado", "guarda", "baixo", "cima", "caida" }) do
            local q = t[nome]
            if not q then continue end
            pcall(a.request_dict, q[1])
            local ok, tem = pcall(a.has_dict_loaded, q[1])
            if not (ok and tem == true) then todos = false end
        end
        return todos
    end

    local function tocar(h: any, clipe: string, q: { any }, mais: any): boolean
        local a = A()
        if not a or not B.inteira(h) then return false end
        local op: any = { blend_in = 0.25, blend_out = 0.3, auto_request = true, timeout = 2, rate = q[6] }
        for k, v in pairs(mais) do op[k] = v end
        local ok, r = pcall(a.play, h, q[1], clipe, op)
        return ok and type(r) == "table" and r.status ~= "unavailable"
    end
    local LACO = { loop = true, upper_body = true, secondary = true, movable = true, blend_in = 0.3 }
    local function calar(h: any, q: { any }, mistura: number?)
        local a = A()
        if a and B.inteira(h) then pcall(a.stop, h, q[1], q[2], mistura or 0.3) end
    end
    -- comeca um gesto: a pessoa se estica (se ele tem entrada) e fica no ultimo quadro ate a segunda parte assumir
    local function iniciar(p: any, q: { any }): boolean
        p.q, p.q0, p.segunda = q, B.agora, q[4] == nil
        if q[4] then return tocar(p.h, q[4], q, { hold_last_frame = true }) end
        return tocar(p.h, q[2], q, { blend_in = q[7] or 0.25 })
    end
    local function seguir(p: any): number -- segundos desde o comeco da segunda parte (negativo = ainda se esticando)
        local s = B.agora - p.q0 - (if p.q[4] then p.q[5] - 0.06 else 0)
        if not p.segunda and s >= 0 then p.segunda = true; tocar(p.h, p.q[2], p.q, { blend_in = 0.12 }) end
        return s
    end
    -- onde estao as maos, vistas da propria pessoa: lado, frente e altura
    local function maos(p: any): (number?, number, number)
        local px, py, pz = B.onde(p.h)
        if not px then return nil, 0, 0 end
        local sx, sy, sz, n = 0, 0, 0, 0
        for i, nome in ipairs(OSSO) do
            if p.t.uma and i == 2 then n *= 2; sx *= 2; sy *= 2; sz *= 2; break end -- so a mao direita
            p.osso[i] = p.osso[i] or select(2, nat("PED::GET_PED_BONE_INDEX", "h,u32->i32", p.h, nome))
            local id = p.osso[i]
            if type(id) == "number" and id >= 0 then
                local ok, x, y, z = nat("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", p.h, id)
                if ok and type(x) == "number" and (x ~= 0 or y ~= 0) then sx += x; sy += y; sz += z; n += 1 end
            end
        end
        if n < 2 then return nil, 0, 0 end
        local ok, r = nat("ENTITY::GET_ENTITY_HEADING", "h->f32", p.h)
        r = if ok and type(r) == "number" then r else 0
        local dx, dy, dz = sx / n - px, sy / n - py, sz / n - pz
        if math.abs(dx) > 1.6 or math.abs(dy) > 1.6 or math.abs(dz) > 1.6 then return nil, 0, 0 end
        return dx * cos(r) + dy * sin(r), -dx * sin(r) + dy * cos(r), dz
    end
    local function volta(a: number): number return (a + pi) % (2 * pi) - pi end
    local function rumo_de(h: any): number
        local ok, r = nat("ENTITY::GET_ENTITY_HEADING", "h->f32", h)
        return if ok and type(r) == "number" then r else 0
    end
    -- giros da coisa vistos de quem olha no rumo r, e para onde aponta o topo dela
    local function giros_de(obj: any, r: number): (number, number, number)
        local ok, a, b, c = nat("ENTITY::GET_ENTITY_ROTATION", "h,i32->v3", obj, 2)
        if not ok or type(a) ~= "number" then return 0, 0, 0 end
        return volta(a), volta(b), volta(c - r)
    end
    local function topo_de(a: number, b: number, g: number): (number, number, number)
        return cos(g) * sin(b) + sin(g) * sin(a) * cos(b), sin(g) * sin(b) - cos(g) * sin(a) * cos(b), cos(a) * cos(b)
    end
    local function giros(ux: number, uy: number, uz: number): (number, number) return math.atan2(-uy, uz), math.asin(max(-1, min(1, ux))) end
    -- a dobradica do cavalete listrado: osso 6, 0,80 = aberto e 0 = fechado. A folha de tras fica parada, a 0,35 rad do eixo do modelo, e a da
    -- frente vem ate ela; alto = altura do eixo da dobradica; meio = metade da grossura fechado (medido no jogo em 25/12/2026)
    local DOBRA: { [string]: any } = {}
    local function ficha_dobra(obj: any): any
        if next(DOBRA) == nil then
            local c = B.codigo("prop_am_trafficbarricade_02a")
            if not c then return nil end
            DOBRA[string.upper(c)] = { osso = 6, aberto = 0.8, ang = 0.35, alto = 0.93, meio = 0.05 }
        end
        local m = B.modelo(obj)
        return if m then DOBRA[m] else nil
    end
    -- abre (1) ou fecha (0) o cavalete; outra coisa qualquer fica como esta
    function C.abrir(obj: any, k: number?)
        local d = ficha_dobra(obj)
        if d then nat("OBJECT::_SNAP_OBJECT_JOINT_TO_RATIO", "h,i32,f32->", obj, d.osso, d.aberto * (k or 1)) end
    end
    local function suave(k: number): number k = max(0, min(1, k)); return k * k * (3 - 2 * k) end
    local function medir_folha(p: any) -- fechado, o conjunto e uma chapa torta em relacao ao eixo do modelo: folha = quanto
        local d = p.d
        local e = if d then suave(p.abre) else 1
        p.aberta = e
        p.raio = if d then p.raio0 * e + d.meio * (1 - e) else p.raio0
        p.deita = pi / 2 + math.atan2(p.raio0, p.m.z1 - p.m.z0) * e -- a inclinacao em que uma das folhas fica na horizontal
        p.folha = if d then d.ang * (1 - e) * (if p.giro == pi then -1 else 1) else 0
        p.repouso = if d then 0.14 * (1 - e) else 0 -- levado fechado, com a base um pouco a frente dos joelhos
    end
    local function dobrar(p: any) -- fecha enquanto a pessoa ergue, e abre enquanto ela abaixa
        local d = p.d
        if d and p.preso then
            local dt = min(0.1, B.agora - (p.dobrou or B.agora))
            p.dobrou = B.agora
            local quer = if p.etapa == "pondo" then (if B.agora - p.em > 0.2 then 1 else p.abre) else 0
            if p.abre ~= quer then
                p.abre = if quer > p.abre then min(quer, p.abre + dt / 0.6) else max(quer, p.abre - dt / 0.75)
                C.abrir(p.obj, suave(p.abre))
            end
        end
        medir_folha(p)
    end
    -- onde a mao segura: em pe, na altura da pega; deitada em cima do carro, na ponta que esta mais perto
    local function punho(p: any, a: number): number
        local t = p.t
        return if t.uma then t.pega else t.pega + (p.m.z1 - 0.08 - t.pega) * max(0, min(1, a / 1.4))
    end
    -- a beirada do carro vista de quem segura: quanto a pessoa ja passou dela, e quanto cada passo para a frente ou para o lado aproxima
    local function medir_beirada(p: any)
        local b = p.borda
        local x, y, z = B.onde(p.h)
        if not b or not x then p.bd = nil; return end
        local r = rumo_de(p.h)
        p.bd = { d = (x - b.x) * b.nx + (y - b.y) * b.ny, f = cos(r) * b.ny - sin(r) * b.nx, l = cos(r) * b.nx + sin(r) * b.ny, z = b.z - z }
    end
    -- inclinada assim (a = quanto a base vai para a frente), a coisa passa por cima da beirada?
    local PONTOS = { { 1, -1 }, { 1, 1 }, { 0.5, -0.6 }, { 0.5, 0.6 } }
    local function passa(p: any, x: number, y: number, z: number, a: number): boolean
        local b, l, s, c = p.bd, punho(p, a) / cos(p.folha), sin(a), cos(a)
        local dentro = b.d + x * b.l + abs(b.l) * p.raio
        for _, k in ipairs(PONTOS) do
            if dentro + (y + l * k[1] * s + p.raio * k[2] * c) * b.f > -0.02 and z - l * k[1] * c + p.raio * k[2] * s < b.z then return false end
        end
        return true
    end
    -- a inclinacao mais perto da que se quer aonde se chega sem atravessar nada no caminho
    local function caminho(p: any, x: number, y: number, z: number, a: number, alvo: number): number
        if not passa(p, x, y, z, a) then
            while a < 2.3 and not passa(p, x, y, z, a) do a += 0.08 end
            return a
        end
        while a ~= alvo do
            local n = if alvo < a then max(alvo, a - 0.08) else min(alvo, a + 0.08)
            if not passa(p, x, y, z, n) then break end
            a = n
        end
        return a
    end
    local function inclinar(p: any, x: number, y: number, z: number): number
        local dt = min(0.5, B.agora - (p.ult or B.agora))
        p.ult = B.agora
        if p.borda then medir_beirada(p) end
        local rep, volta_a_prumo = p.repouso, if p.t.uma then 8 else 4.5 -- na mao so, cai de volta como um pendulo; com as duas, mais devagar
        if p.tombada and p.piso and (p.incl or 0) > 0 then -- caida no chao: a mao ergue a ponta, e a base fica no chao ate ela estar em pe
            local _, _, pz = B.onde(p.h)
            local a, ate = p.incl, max(0, p.incl - dt * 5)
            while pz and a > ate do
                local n = max(ate, a - 0.05)
                if pz + z - punho(p, n) / cos(p.folha) * cos(n) - p.raio * sin(n) < p.piso - 0.02 then break end
                a = n
            end
            p.incl = a
            if a <= 0 then p.tombada = nil end
            return a
        end
        if not p.borda or not p.bd then
            local a = p.incl or 0
            p.incl = if a > rep then max(rep, a - dt * volta_a_prumo) else min(rep, a + dt * 0.4)
            return p.incl
        end
        local alto = p.bd.z + 1 > (if p.t.uma then 0.72 else 0.86) -- assoalho alto demais para ela passar em pe
        local a, alvo, livre = p.incl, rep, false
        if p.etapa == "guardando" and alto then -- a base sobe na frente enquanto a mao ergue, e so entao vai para dentro
            local t = B.agora - p.em
            if p.t.uma then alvo, livre = if t < 1.05 then 1.95 * suave((t - 0.45) / 0.6) else max(1.66, 1.95 - (t - 1.05) * 1.2), t < 0.9
            else alvo, livre = (p.deita + 0.16 * (1 - suave(t / 0.6))) * (if p.deitar then 1 else suave(t / 0.5)), not p.deitar and t < 0.4 end
        elseif alto and p.deitar and p.etapa == "com" then alvo = p.deita + 0.16 -- chegando no carro: ja vem deitado, com a base um pouco acima da tampa
        elseif alto and p.etapa == "pegando" and not p.t.uma then alvo = p.deita -- cavalete e placa saem deitados numa das folhas
        elseif alto and p.etapa == "pegando" and y > 0.5 then alvo = 1.6 end
        if a == nil then a = alvo; while a < 2.3 and not passa(p, x, y, z, a) do a += 0.08 end end
        local quer = if livre then alvo else caminho(p, x, y, z, a, alvo)
        local passo = dt * (if quer <= a then volta_a_prumo elseif p.etapa == "com" then 2.6 else 10)
        p.incl = if abs(quer - a) <= passo then quer elseif quer > a then a + passo else a - passo
        if p.etapa == "com" and p.incl <= rep and not p.deitar then p.borda = nil end -- ja esta longe do carro
        return p.incl
    end
    -- lado, frente, altura e giros da coisa, vistos da pessoa, para ficar nas maos agora
    local function na_mao(p: any): (number, number, number, number, number, number)
        local x, y, z = maos(p)
        local t, m = p.t, p.m
        if not x then x, y, z = t.reserva[1], t.reserva[2], t.reserva[3] end
        local _, _, pz = B.onde(p.h)
        local rx, ry, baixo = 0.0, 0.0, m.z0
        dobrar(p)
        if p.caido and p.piso and pz then -- caida no chao: a mao ergue a ponta, e a base fica no chao ate ela estar em pe
            local alto = pz + z - p.piso
            local c = max(0, min(1, alto / t.pega))
            c = max(0, min(1, (alto - p.raio * math.sqrt(1 - c * c)) / t.pega))
            local s = math.sqrt(1 - c * c)
            local ux, uy = p.caido[1] * s, p.caido[2] * s
            rx, ry = giros(ux, uy, c)
            x -= t.pega * ux; y -= t.pega * uy; z -= t.pega * c
        elseif t.pega then
            local a0 = inclinar(p, x, y, z)
            local a = a0 + p.folha -- o conjunto fechado inclina a0; o eixo do modelo, um pouco mais ou um pouco menos
            local l, pende = punho(p, a0), (t.pende or 0) * max(0, 1 - a0)
            local barriga = if t.uma then 0 else max(0, (0.16 + p.raio) * (1 - min(1, a0 / 1.2)) - y - l * sin(a0)) -- sem entrar na barriga
            x += l * sin(pende)
            y += l * sin(a) * cos(pende) + barriga
            z -= l * cos(a) * cos(pende)
            local base = 0.0 -- a base do conjunto fechado fica para um lado do eixo
            if p.folha ~= 0 then
                local tg = sin(p.folha) / cos(p.folha)
                base = -p.d.alto * tg
                y += (p.d.alto - l) * tg * cos(a)
                z += (p.d.alto - l) * tg * sin(a)
            end
            baixo = m.z0 + min(0, base * sin(a))
            rx, ry = a, -pende
            local b, falta = p.bd, 0.0
            if p.borda and b and b.d + x * b.l + y * b.f > 0.05 then -- em cima do carro: nao afunda no assoalho
                falta = max(0, b.z - min(z + base * sin(a) - p.raio * abs(sin(a0)), z + m.z1 * cos(a) - 0.03))
                if falta > 0 then p.encostou = p.encostou or B.agora end
            end
            local passo = (B.agora - (p.ergue_em or B.agora)) * 2.5 -- sobe e desce sem pular
            p.ergue_em = B.agora
            p.ergue = if p.ergue == nil then falta else max(p.ergue - passo, min(p.ergue + passo, falta))
            z += p.ergue
        else
            if t.cai == 1 then z -= m.z1 - 0.12
            else
                local mao = if p.etapa == "pondo" and p.piso and pz then pz + z - p.piso else 9 -- altura das maos em cima do chao
                z -= (m.z0 + m.z1) / 2 + max(0, min(1, (0.95 - mao) / 0.4)) * max(0, (m.z1 - m.z0) / 2 - 0.03) -- na hora de por, a caixa escorrega ate as maos ficarem em cima dela
                if mao < 0.45 then z -= min(max(0, pz + z + m.z0 - p.piso), (0.45 - mao) / 0.16 * 0.12) end -- caixa baixa: os ultimos centimetros
            end
            y = max(y, 0.16 + (m.y1 - m.y0) / 2)
            if p.borda then
                medir_beirada(p)
                local b = p.bd
                if b and b.d + x * b.l + (y + (m.y1 - m.y0) / 2) * b.f > 0.02 then z = max(z, b.z - m.z0) else p.borda = nil end
            end
        end
        if p.piso and pz and pz + z + baixo < p.piso then z = p.piso - pz - baixo; p.encostou = p.encostou or B.agora end -- a base nunca entra no chao
        if p.giro == pi then rx, ry = -rx, -ry end -- com as costas para a pessoa
        return x, y, z, rx, ry, p.giro or 0
    end
    local function prender(p: any)
        local x, y, z, rx, ry, rz = na_mao(p)
        local d = p.de
        if d then -- do lugar onde estava ate a mao, sem pular
            local k = min(1, (B.agora - d.em) / d.seg)
            if k >= 1 then p.de = nil end
            k = k * k * (3 - 2 * k)
            x, y, z = d.x + (x - d.x) * k, d.y + (y - d.y) * k, d.z + (z - d.z) * k
            rx, ry, rz = d.rx + (rx - d.rx) * k, d.ry + (ry - d.ry) * k, d.rz + (rz - d.rz) * k
        end
        nat("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", p.obj, p.h, -1, x, y, z, rx, ry, rz, false, false, false, false, 2)
        p.preso = true
        if p.surge then -- estava escondida no carro: aparece aos poucos, ja vindo com a mao
            local k = (B.agora - p.surge) / 0.25
            if k >= 1 then p.surge = nil; nat("ENTITY::RESET_ENTITY_ALPHA", "h->", p.obj) else nat("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", p.obj, math.floor(40 + 215 * k), false) end
        end
    end
    local function agarrar(p: any) -- a mao chegou na coisa
        local hx, hy, hz = B.onde(p.h)
        local x, y, z = B.onde(p.obj)
        local r = rumo_de(p.h)
        if p.escondida then
            p.escondida = nil
            local mx, my, mz, rx, ry, rz = na_mao(p)
            p.de = { em = B.agora, seg = 0.4, x = mx, y = my + 0.35, z = mz, rx = rx, ry = ry, rz = rz }
            p.surge = B.agora
            nat("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", p.obj, 40, false)
            nat("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", p.obj, false)
            nat("ENTITY::SET_ENTITY_VISIBLE", "h,b->", p.obj, true)
        elseif x and hx and abs(x - hx) < 2.6 and abs(y - hy) < 2.6 then
            local a, b, g = giros_de(p.obj, r)
            local ux, uy, uz = topo_de(a, b, g)
            if p.t.uma then
                a, b = giros(ux, uy, uz)
                if p.borda then p.incl = max(0, a) end -- sai do carro como estava la
                g = if uz > 0.95 then (g + pi / 4) % (pi / 2) - pi / 4 else 0 -- a base do cone e quadrada: um quarto de volta da no mesmo
            elseif p.tombada then -- caida: a ponta esta do lado da pessoa, e a base la na frente
                p.giro = if cos(g) * cos(b) - sin(g) * sin(a) * sin(b) >= 0 then 0 else pi
                a, b = giros(ux, uy, uz)
                medir_folha(p)
                p.incl = max(0, a - p.folha)
                g = p.giro
                if p.giro == pi then a, b = -a, -b end
            else
                p.giro = if cos(g) >= 0 then 0 else pi -- de frente ou de costas para a pessoa: fica como estava
                if p.giro == pi and g < 0 then g += 2 * pi end
            end
            if p.deitado and uz < 0.8 then
                local n = max(0.05, math.sqrt(ux * ux + uy * uy))
                p.caido = { ux / n, uy / n }
            end
            p.de = { em = B.agora, seg = if not p.t.uma and p.borda then 0.5 else 0.28, x = (x - hx) * cos(r) + (y - hy) * sin(r), y = -(x - hx) * sin(r) + (y - hy) * cos(r), z = z - hz, rx = a, ry = b, rz = g }
        end
        if p.alto then C.indo[p.obj] = nil; nat("ENTITY::DETACH_ENTITY", "h,b,b->", p.obj, false, false) end -- viajava presa no carro
        prender(p)
    end
    local function soltar(p: any)
        if not B.existe(p.obj) then return end
        nat("ENTITY::DETACH_ENTITY", "h,b,b->", p.obj, true, true)
        nat("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", p.obj, true, true, false)
        p.preso = false
    end
    local function fim(p: any, certo: boolean)
        local f = p.pronto
        p.pronto = nil
        if f then B.parte("carga", f, certo, p.obj, p.fugiu) end
    end
    local function falhou(p: any)
        local x, y = B.onde(p.h)
        if x and B.inteira(p.h) and B.dist(x, y, B.eu.x, B.eu.y) < 60 then -- de longe o jogo nem anima as pessoas: nao conta
            sabe.falhas += 1
            if sabe.falhas >= 3 then sabe.nada = true; log("o jogo nao entregou os gestos de carregar: as tarefas seguem sem caixa na mao") end
            guardar()
        end
        C.ativos[p.h] = nil
        fim(p, false)
    end
    function C.com(h: any): boolean local p = C.ativos[h]; return p ~= nil and p.etapa == "com" end
    function C.tem(h: any): boolean return C.ativos[h] ~= nil end
    function C.ponta(obj: any): (number?, number) -- caida no chao: para onde aponta o topo dela (nil = esta em pe)
        local ux, uy, uz = topo_de(giros_de(obj, 0))
        local n = math.sqrt(ux * ux + uy * uy)
        if uz > 0.8 or n < 0.05 then return nil, 0 end
        return ux / n, uy / n
    end

    function C.esconder(obj: any) -- dentro do caminhao, ate alguem ir buscar
        nat("ENTITY::SET_ENTITY_VISIBLE", "h,b->", obj, false)
        nat("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", obj, false, false, false)
        nat("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", obj, true)
    end
    -- a que distancia da beirada a pessoa para (piso = altura do assoalho): longe o bastante para a base girar na frente da tampa
    function C.recuo(tipo: string, piso: number, guardando: boolean?): number
        if tipo == "cone" then return if piso < 0.72 then 0.5 else 0.84 end
        if tipo == "cavalete" then return if piso < 0.86 then 0.8 elseif guardando then 1.0 else 0.85 end
        return 0.42
    end
    -- como: true = de cima do carro; false = do chao; "deitado" = caida no chao; escondida = a coisa so aparece quando a mao chega nela
    -- costas: a frente da coisa (o lado -Y do modelo) fica virada para longe da pessoa
    function C.pegar(h: any, tipo: string, obj: any, como: any, pronto: (boolean, any) -> (), escondida: boolean?, borda: any?, costas: boolean?)
        local t = TIPO[tipo]
        local p: any = { h = h, t = t, tipo = tipo, obj = obj, pronto = pronto, etapa = "pacote", em = B.agora, osso = {}, gesto = if como == "deitado" then t.deitado or t.chao elseif como then t.alto else t.chao, baixo = 1e9, longe = 0,
            escondida = escondida, alto = como == true, deitado = como == "deitado" and t.uma, borda = borda, m = B.medidas(B.modelo(obj)) or { x0 = -0.2, y0 = -0.15, z0 = 0, x1 = 0.2, y1 = 0.15, z1 = 0.25 } }
        p.raio0 = (p.m.y1 - p.m.y0) / 2
        if como == true and t.baixo then -- caixa em cima de alguma coisa: o gesto certo para a altura dela
            local _, _, oz = B.onde(obj)
            local _, _, hz = B.onde(h)
            local alto = if oz and hz then oz + (p.m.z0 + p.m.z1) / 2 - hz + 1 else 1
            p.gesto = if alto < 0.9 then t.baixo elseif alto > 1.18 then t.cima else t.alto
        end
        p.giro = if costas then pi else 0
        if como ~= true then
            local x, y, z = B.onde(obj)
            if z then p.piso = if como == "deitado" then z - (p.m.x1 - p.m.x0) / 2 else z + p.m.z0 end -- a base nao passa do chao enquanto a mao desce
            if x and t.caida and C.ponta(obj) then
                p.tombada, p.gesto = true, t.caida
                p.piso = B.chao(x, y, z + 1) or p.piso
            end
        end
        if t.pega and not t.uma then p.d = ficha_dobra(obj) end
        if p.d then
            p.abre = if como == true then 0 else 1
            if como == true then C.abrir(obj, 0) -- no carro ele ja esta fechado
            else
                local ok, r = nat("OBJECT::_GET_CURRENT_OBJECT_JOINT_OPEN_RATIO", "h,i32->f32", obj, p.d.osso)
                r = if ok and type(r) == "number" then max(0, min(1, r / p.d.aberto)) else 0
                p.abre = if p.tombada or r > 0.05 then r else 1 -- em pe e lido como fechado: o jogo ainda nao tinha acordado a dobradica
            end
        end
        medir_folha(p)
        C.ativos[h] = p
        C.preparar(tipo)
    end
    function C.por(h: any, pronto: (boolean, any) -> ())
        local p = C.ativos[h]
        if not p then pronto(false, nil); return end
        p.pronto, p.etapa, p.em, p.baixo, p.topo, p.encostou, p.piso, p.borda, p.caido = pronto, "pondo", B.agora, 1e9, -1e9, nil, nil, nil, nil
        local x, y, z = B.onde(p.obj)
        if x then p.piso = B.chao(x, y, z + 0.9) end
        calar(h, p.t.leva)
        if not iniciar(p, p.t.poe) then p.em = B.agora - 9 end
    end
    function C.guardar(h: any, pronto: (boolean, any) -> (), borda: any?, soltou: ((any) -> ())?)
        local p = C.ativos[h]
        if not p then pronto(false, nil); return end
        p.pronto, p.etapa, p.em, p.piso, p.longe, p.soltou = pronto, "guardando", B.agora, nil, 0, soltou
        p.borda, p.bd, p.incl, p.encostou = borda, nil, if p.deitar then p.incl else 0.0, nil
        calar(h, p.t.leva)
        if not iniciar(p, p.t.guarda or p.t.alto) then p.em = B.agora - 9 end
    end
    -- chegando no carro com um cavalete: ele sobe para a horizontal antes de a pessoa encostar na tampa (borda = nil: desistiu, volta a ficar em pe)
    function C.deitar(h: any, borda: any?)
        local p = C.ativos[h]
        if not p or p.etapa ~= "com" or p.t.uma or not p.t.pega then return end
        p.deitar = borda ~= nil
        if borda then p.borda, p.bd, p.ult = borda, nil, B.agora end
    end
    function C.jogar(h: any, x: number, y: number, z: number, pronto: (boolean, any) -> ())
        local p = C.ativos[h]
        if not p then pronto(false, nil); return end
        p.pronto, p.etapa, p.em, p.x, p.y, p.z, p.piso, p.borda = pronto, "jogando", B.agora, x, y, z, nil, nil
        calar(h, p.t.leva)
        if not iniciar(p, p.t.joga) then p.em = B.agora - 1.8 end
    end
    function C.largar(h: any)
        local p = C.ativos[h]
        if not p then return end
        C.ativos[h] = nil
        calar(h, p.t.leva)
        if p.q then calar(h, p.q) end
        if p.preso then soltar(p); if B.existe(p.obj) then nat("OBJECT::SET_OBJECT_FORCE_VEHICLES_TO_AVOID", "h,b->", p.obj, true) end end -- caiu na rua: os carros desviam
        if p.surge and B.existe(p.obj) then nat("ENTITY::RESET_ENTITY_ALPHA", "h->", p.obj) end
        fim(p, false)
    end
    -- desliza de onde esta ate o canto dela dentro do carro (lado, frente e altura vistos do carro; inclinada = base para a frente) e viaja presa ali
    local function no_carro(c: any, x: number, y: number, z: number, rx: number, ry: number)
        if c.giro == pi then rx, ry = -rx, -ry end
        nat("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", c.obj, c.carro, -1, x, y, z, rx, ry, c.giro, false, false, false, false, 2)
    end
    function C.arrumar(obj: any, carro: any, x: number, y: number, z: number, rx: number, ja: boolean?, giro: number?)
        local c: any = { obj = obj, carro = carro, em = B.agora, x = x, y = y, z = z, rx = rx, giro = giro or 0 }
        nat("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", obj, false, false, false)
        local ox, oy, oz = B.onde(obj)
        local hx, hy, hz = B.onde(carro)
        if ja or not ox or not hx then no_carro(c, x, y, z, rx, 0); return end
        local r = rumo_de(carro)
        c.rx0, c.ry0 = giros(topo_de(giros_de(obj, r)))
        c.x0, c.y0, c.z0 = (ox - hx) * cos(r) + (oy - hy) * sin(r), -(ox - hx) * sin(r) + (oy - hy) * cos(r), oz - hz
        nat("ENTITY::DETACH_ENTITY", "h,b,b->", obj, false, false)
        no_carro(c, c.x0, c.y0, c.z0, c.rx0, c.ry0)
        C.indo[obj] = c
    end
    -- cavalete ou placa que a mao largou la dentro: assenta deitado no assoalho (piso), fechado se tem dobradica
    function C.acomodar(obj: any, carro: any, x: number, y: number, piso: number, giro: number?)
        local d = ficha_dobra(obj)
        if d then
            local s = if giro == pi then -1 else 1
            C.arrumar(obj, carro, x, y, piso + d.meio + s * d.alto * sin(d.ang), pi / 2 + s * d.ang, nil, giro)
        else C.arrumar(obj, carro, x, y, piso + 0.38, 1.6, nil, giro) end
    end
    local function cuidar_indo()
        for obj, c in pairs(C.indo) do
            local k = min(1, (B.agora - c.em) / 0.35)
            if not B.existe(obj) or not B.existe(c.carro) then C.indo[obj] = nil
            else
                if k >= 1 then C.indo[obj] = nil end
                k = k * k * (3 - 2 * k)
                no_carro(c, c.x0 + (c.x - c.x0) * k, c.y0 + (c.y - c.y0) * k, c.z0 + (c.z - c.z0) * k, c.rx0 + (c.rx - c.rx0) * k, c.ry0 * (1 - k))
            end
        end
    end

    -- ---------------------------------------------------------------- sacola de loja numa mao so
    local SACOLA = { IP .. "carry@special_loco@shopping_bag@rh@walk", "grip_move" }
    function C.sacola(h: any, obj: any, acabou: (boolean) -> (), pega: number?) -- acabou(true) = ficou caida no chao; pega = altura do cabo (cartaz, megafone): so segue a mao
        nat("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", obj, false, false, false)
        C.sacolas[h] = { h = h, obj = obj, acabou = acabou, osso = {}, m = B.medidas(B.modelo(obj)) or { z0 = 0, z1 = 0.37, y0 = -0.1, y1 = 0.1 }, em = B.agora, prox = 0, pega = pega }
        local a = A()
        if a and not pega then pcall(a.request_dict, SACOLA[1]) end
    end
    local function largar_sacola(p: any, cai: boolean)
        C.sacolas[p.h] = nil
        if p.toca then calar(p.h, SACOLA) end
        if cai and B.existe(p.obj) then p.preso = true; soltar(p) end
        B.parte("sacola", p.acabou, cai)
    end
    C.largar_sacola = function(h: any) local p = C.sacolas[h]; if p then largar_sacola(p, true) end end
    C.tirar_da_mao = function(h: any): any -- entrega a coisa que estava na mao, sem deixar cair: quem pediu cuida dela
        local p = C.sacolas[h]
        if not p then return nil end
        C.sacolas[h] = nil
        if p.toca then calar(p.h, SACOLA) end
        if not B.existe(p.obj) then return nil end
        nat("ENTITY::DETACH_ENTITY", "h,b,b->", p.obj, false, false)
        return p.obj
    end
    local function cuidar_sacolas()
        for h, p in pairs(C.sacolas) do
            if B.agora >= p.prox then
                local x, y, z = B.onde(h)
                if not x or not B.existe(h) or not B.existe(p.obj) then largar_sacola(p, false)
                elseif (not p.firme and B.sim("PED::IS_PED_FLEEING", h)) or B.sim("PED::IS_PED_RAGDOLL", h) or B.sim("ENTITY::IS_ENTITY_DEAD", h) then largar_sacola(p, true) -- no susto a sacola cai
                else
                    local d = B.dist(x, y, B.eu.x, B.eu.y)
                    if d > 130 then largar_sacola(p, false); return end
                    p.prox = B.agora + (if d < 28 then 0 elseif d < 60 then 0.1 else 0.5)
                    if not p.toca and not p.pega and B.agora - p.em < 6 then
                        local a = A()
                        local ok, tem = false, nil
                        if a then ok, tem = pcall(a.has_dict_loaded, SACOLA[1]) end
                        if ok and tem == true then p.toca = tocar(h, SACOLA[2], SACOLA, LACO) end
                    end
                    p.osso[1] = p.osso[1] or select(2, nat("PED::GET_PED_BONE_INDEX", "h,u32->i32", h, OSSO[1]))
                    local lx, ly, lz = 0.32, 0.02, -0.15 -- braco solto ao lado do corpo
                    local id = p.osso[1]
                    if type(id) == "number" and id >= 0 then
                        local ok, bx, by, bz = nat("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", h, id)
                        local ok2, r = nat("ENTITY::GET_ENTITY_HEADING", "h->f32", h)
                        if ok and ok2 and type(bx) == "number" and type(r) == "number" and (bx ~= 0 or by ~= 0) then
                            local dx, dy = bx - x, by - y
                            if math.abs(dx) < 1.2 and math.abs(dy) < 1.2 and math.abs(bz - z) < 1.4 then lx, ly, lz = dx * cos(r) + dy * sin(r), -dx * sin(r) + dy * cos(r), bz - z end
                        end
                    end
                    nat("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", p.obj, h, -1, lx, ly, lz - (p.pega or (p.m.z1 + 0.03)), 0, 0, 0, false, false, false, false, 2)
                end
            end
        end
    end

    -- a mao chegou na coisa? s = segundos da segunda parte do gesto; my e mz = mao para a frente e altura, vistas da pessoa
    local function chegou(p: any, s: number, my: number, mz: number): boolean
        if p.alto then return s > 0.5 or (s > -0.2 and p.longe > 0.4 and my < p.longe - 0.02) end -- de cima do carro: com o braco todo esticado
        if s > 0.6 then return true end
        if p.t.pega then -- coisa alta: quando a mao passa pela altura da pega
            local _, _, hz = B.onde(p.h)
            local _, _, oz = B.onde(p.obj)
            return (s > -0.3 and hz ~= nil and oz ~= nil and hz + mz < oz + p.t.pega * (if p.deitado then 0.3 else 1) - 0.04) or (s > 0 and mz > p.baixo + 0.05)
        end
        return s > -0.1 and mz > p.baixo + 0.04 -- caixa e saco: quando as maos comecam a subir
    end
    local function cuidar_pessoa(h: any, p: any)
        local t = B.agora - p.em
        if not B.existe(h) or not B.existe(p.obj) then C.ativos[h] = nil; fim(p, false); return end
        if p.preso and (B.sim("PED::IS_PED_RAGDOLL", h) or B.sim("ENTITY::IS_ENTITY_DEAD", h)) then C.largar(h); return end -- levou um tombo: cai da mao
        if p.etapa == "pacote" then
            if C.preparar(p.tipo) then
                if iniciar(p, p.gesto) then p.etapa, p.em = "pegando", B.agora else falhou(p) end
            elseif t > 4 then falhou(p) end
        elseif p.etapa == "pegando" then
            local s = seguir(p)
            local _, my, mz = maos(p)
            if s > -0.45 then p.baixo, p.longe = min(p.baixo, mz), max(p.longe, my) end
            if p.preso then prender(p)
            elseif chegou(p, s, my, mz) then
                local x, y = B.onde(h)
                local ox, oy = B.onde(p.obj)
                if not p.escondida and x and ox and B.dist(x, y, ox, oy) > 2.2 then -- um carro levou embora bem na hora: a mao fecha no vazio
                    calar(h, p.q)
                    C.ativos[h] = nil
                    p.fugiu = true
                    fim(p, false)
                    return
                end
                agarrar(p)
            end
            if s < p.q[3] then return end
            calar(h, p.q)
            if not tocar(h, p.t.leva[2], p.t.leva, LACO) then soltar(p); falhou(p); return end
            p.etapa, p.em, p.ajuste, p.piso, p.caido, p.tombada = "com", B.agora, B.agora + 0.6, nil, nil, nil
            if sabe.falhas > 0 then sabe.falhas = 0; guardar() end
            if not sabe.ok then sabe.ok = true; guardar(); log("carregando com as maos: funcionou") end
            fim(p, true)
        elseif p.etapa == "com" then
            local mexe = p.borda ~= nil or p.deitar == true or t < 1 or (p.d ~= nil and (p.abre > 0 or p.incl ~= p.repouso)) -- ainda virando entre deitada e em pe, ou o braco ainda descendo: todo quadro
            if p.t.uma then -- pendurada na mao: acompanha o balanco do braco
                if B.agora < (p.prox or 0) and not mexe then return end
                local x, y = B.onde(h)
                local d = if x then B.dist(x, y, B.eu.x, B.eu.y) else 0
                p.prox = B.agora + (if d < 28 then 0 elseif d < 60 then 0.1 else 0.5)
                prender(p)
            elseif mexe or B.agora < p.ajuste then p.firme = nil; prender(p) -- assenta nas maos e fica firme
            elseif not p.firme then p.firme = true; prender(p) end
        elseif p.etapa == "pondo" then
            seguir(p)
            local _, _, mz = maos(p)
            if p.preso then
                p.topo = max(p.topo, mz)
                if (p.encostou and B.agora - p.encostou > 0.06) or (p.topo - p.baixo > 0.25 and mz > p.baixo + 0.02) or t > 2.2 then
                    if p.d and p.abre < 1 then p.abre = 1; C.abrir(p.obj, 1) end
                    soltar(p)
                    p.solto = B.agora
                    if p.t.pega then nat("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", p.obj, false, false) end
                else p.baixo = min(p.baixo, mz); prender(p) end
            elseif not p.corta then -- a pessoa se endireita: na coisa alta, logo; na caixa, depois que ela assentou no chao
                if B.agora - p.solto > (if p.t.pega then 0.1 else 0.45) then
                    p.corta = B.agora
                    calar(h, p.q, 0.45)
                    if not p.t.pega then nat("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", p.obj, false, false) end
                end
            elseif B.agora - p.corta > 0.45 then C.ativos[h] = nil; fim(p, true) end
        elseif p.etapa == "guardando" then -- ergue por cima da beirada e solta la dentro, com o braco todo esticado
            local _, my = maos(p)
            p.longe = max(p.longe, my)
            if p.preso then
                prender(p)
                local fora = if p.q[6] then t > 0.6 else t > 0.9 and p.longe > 0.45 and my < p.longe - 0.02
                if (p.encostou and B.agora - p.encostou > 0.03) or fora or t > 2.4 then
                    p.preso, p.solta = false, B.agora
                    if p.soltou then B.parte("carga", p.soltou, p.obj, p.giro) else nat("ENTITY::SET_ENTITY_VISIBLE", "h,b->", p.obj, false) end
                end
            elseif not p.corta then
                if B.agora - p.solta > 0.25 then p.corta = B.agora; calar(h, p.q, 0.45) end
            elseif B.agora - p.corta > 0.45 then C.ativos[h] = nil; fim(p, true) end
        elseif p.etapa == "jogando" then
            local _, my, mz = maos(p)
            if p.preso then
                if (t > 1.0 and my > 0.3 and mz > 0.72) or t > 1.8 then -- no alto do arremesso
                    soltar(p)
                    nat("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", p.obj, false, true, false) -- nao bate na borda do caminhao
                    local ox, oy, oz = B.onde(p.obj)
                    if ox then nat("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", p.obj, (p.x - ox) / 0.6, (p.y - oy) / 0.6, (p.z - oz) / 0.6 + 2.9) end
                    p.voou = B.agora
                else prender(p) end
            elseif B.agora - p.voou > 0.62 and not p.sumiu then
                p.sumiu = true
                nat("ENTITY::SET_ENTITY_VISIBLE", "h,b->", p.obj, false)
            elseif p.sumiu and not p.corta then
                if t > 2.2 then p.corta = B.agora; calar(h, p.q, 0.45) end
            elseif p.corta and B.agora - p.corta > 0.45 then C.ativos[h] = nil; fim(p, true) end
        end
    end
    local vez: { any } = {}
    function C.cuidar()
        if next(C.sacolas) ~= nil then cuidar_sacolas() end
        if next(C.indo) ~= nil then cuidar_indo() end
        if next(C.ativos) == nil then return end
        table.clear(vez) -- quem termina ja pode comecar outra coisa: a lista de agora fica separada
        for _, p in pairs(C.ativos) do table.insert(vez, p) end
        for _, p in ipairs(vez) do if C.ativos[p.h] == p then cuidar_pessoa(p.h, p) end end
    end
    function C.limpar()
        for h in pairs(table.clone(C.ativos)) do C.largar(h) end
        for _, p in pairs(table.clone(C.sacolas)) do largar_sacola(p, false) end
    end
    return C
end
