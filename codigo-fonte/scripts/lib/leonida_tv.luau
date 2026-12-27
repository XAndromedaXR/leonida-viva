-- Leonida Viva: a equipe de reportagem (26/12/2026). A camera no ombro do cinegrafista e o microfone na mao de quem fala.
--   local TV = require("leonida_tv")(B)
--   TV.por(h, obj, "camera")   -- a camera na mao direita, pela alca de cima, com a lente para a frente
--   TV.por(h, obj, "mao")      -- o microfone na mao direita, com o braco solto
--   TV.no_carro(obj, lugar)    -- a coisa no canto dela, dentro do carro: lugar = { carro, x, y, z, rx, ry, rz }
--   TV.tirar(h, obj, pronto, modo, do_chao) -- estica o braco ate a coisa (a 0,8 m, na frente da mao direita) e volta com ela: pronto(certo). modo = "camera" ou "mao"
--   TV.guardar(h, pronto, lugar) -- o contrario: ela volta para o canto dela (sem lugar, some la dentro)
--   TV.filmar(h, sim)          -- parado, com a camera no ombro; false = volta para a mao, pela alca
--   TV.no_ar(h, serio)         -- o microfone vai a boca, e a outra mao acompanha a fala; TV.fora_do_ar(h) abaixa
--   TV.entregar(h): any        -- para de cuidar e devolve a coisa, sem soltar (quem chamou assume)
--   TV.largar(h)               -- tombo ou susto: cai no chao
--   TV.tem(h): any             -- o que a pessoa leva (nil = nada)
--   TV.cuidar()                -- todo quadro
-- O jogo prende as coisas na mao de antes do ajuste do braco (SET_IK_TARGET). Por isso, no ar, o microfone fica preso no corpo, na frente
-- da boca, e e a mao que vai ate ele. Os lugares sao vistos da pessoa: direita, frente e altura.
-- O punho foi medido dedo por dedo no jogo (26/12/2026), a partir do osso SKEL_R_Hand. O osso PH_R_Hand so serve quando a pose foi feita
-- para a propria coisa (a camera no ombro): nas outras ele anda solto, a ate 27 cm da mao.
return function(B: any): any
    local nat = B.nat
    local sin, cos, max, min, abs = math.sin, math.cos, math.max, math.min, math.abs
    local IP = "gameplay@interaction_prop@"
    local TV: any = { com = {} }
    local FA = "scripted@story@clb_video@ig5_rude_fan"
    local FILMA = { "wait_video_cameraman", "crowd_loop_video_cameraman", "lucia_idle_video_cameraman" }
    local PUNHO_FECHADO = { IP .. "carry@special_loco@hammer@rh@idle", "grip_idle" } -- braco solto e mao fechada: o microfone aponta para a frente e para baixo
    local PELA_ALCA = { IP .. "carry@med_briefcase@default@rh", "grip" } -- como quem leva uma maleta
    local NO_AR = { IP .. "carry@sml_item_generic@default@rh", "grip_tube_01" } -- a mao meio aberta em volta do microfone
    -- os gestos, em segundos: entra = fim da entrada; chave = a mao chega na coisa; fim = ela ja esta junto do corpo (medidos no jogo)
    local TIRA = { IP .. "pickup@med_propane_tank@default@stand@rh@mid", entra = 0.633, chave = 0.68, fim = 1.85 } -- na altura do peito, a 0,81 m
    local APANHA = { IP .. "pickup@med_box_light@default@stand@rh@ground", entra = 0.733, chave = 1.0, fim = 2.2 } -- no chao, a 0,82 m
    local GUARDA = { IP .. "carry@med_propane_tank@default@rh@mid", "putdown_mid", chave = 1.7, fim = 3.4 }
    local CONVERSA = { [true] = "gameplay@gestures@amb@male@common@standing", [false] = "gameplay@gestures@amb@female@common@standing" }
    local LACO = { loop = true, upper_body = true, secondary = true, movable = true, blend_in = 0.35 }
    -- o microfone na mao: 8 cm acima da ponta de baixo. Do ponto em que ela segura ate o punho, com ele na boca
    local PEGADA, PUNHO = 0.085, { 0.06, -0.03, -0.045 }
    local ARCO = 0.07
    TV.IK, TV.SOBE = 4, 0.8 -- o jeito de levar a mao ate o microfone, e em quantos segundos ele sobe ou desce

    local function A(): any local a = (vise :: any).anim; return if type(a) == "table" and type(a.play) == "function" then a else nil end
    local function tocar(h: any, pasta: string, clipe: string, op: any): boolean
        local a = A()
        if not a or not B.inteira(h) then return false end
        local o: any = { blend_in = 0.3, blend_out = 0.3, auto_request = true, timeout = 3 }
        for k, v in pairs(op) do o[k] = v end
        local ok, r = pcall(a.play, h, pasta, clipe, o)
        return ok and type(r) == "table" and r.status ~= "unavailable"
    end
    local function calar(h: any, pasta: string, clipe: string, mistura: number?)
        local a = A()
        if a and B.inteira(h) then pcall(a.stop, h, pasta, clipe, mistura or 0.3) end
    end

    -- ---------------------------------------------------------------- contas de giro (ordem 2 do jogo: R = Rz.Rx.Ry)
    type Q4 = { number }
    local function quat(rx: number, ry: number, rz: number): Q4
        local cx, sx, cy, sy, cz, sz = cos(rx / 2), sin(rx / 2), cos(ry / 2), sin(ry / 2), cos(rz / 2), sin(rz / 2)
        local w, x, y, z = cz * cx, cz * sx, sz * sx, sz * cx -- z e depois x
        return { w * cy - y * sy, x * cy - z * sy, w * sy + y * cy, x * sy + z * cy } -- e depois y
    end
    local function vezes(a: Q4, b: Q4): Q4
        return { a[1] * b[1] - a[2] * b[2] - a[3] * b[3] - a[4] * b[4], a[1] * b[2] + a[2] * b[1] + a[3] * b[4] - a[4] * b[3],
            a[1] * b[3] - a[2] * b[4] + a[3] * b[1] + a[4] * b[2], a[1] * b[4] + a[2] * b[3] - a[3] * b[2] + a[4] * b[1] }
    end
    local function girar(q: Q4, x: number, y: number, z: number): (number, number, number)
        local r = vezes(vezes(q, { 0, x, y, z }), { q[1], -q[2], -q[3], -q[4] })
        return r[2], r[3], r[4]
    end
    local function giros(q: Q4): (number, number, number)
        local w, x, y, z = q[1], q[2], q[3], q[4]
        return math.asin(max(-1, min(1, 2 * (y * z + w * x)))), math.atan2(-2 * (x * z - w * y), 1 - 2 * (x * x + y * y)), math.atan2(-2 * (x * y - w * z), 1 - 2 * (x * x + z * z))
    end
    local function entre(a: Q4, b: Q4, k: number): Q4
        local s = if a[1] * b[1] + a[2] * b[2] + a[3] * b[3] + a[4] * b[4] < 0 then -1 else 1
        local r = { a[1] + (s * b[1] - a[1]) * k, a[2] + (s * b[2] - a[2]) * k, a[3] + (s * b[3] - a[3]) * k, a[4] + (s * b[4] - a[4]) * k }
        local n = math.sqrt(r[1] * r[1] + r[2] * r[2] + r[3] * r[3] + r[4] * r[4])
        for i = 1, 4 do r[i] /= n end
        return r
    end
    local function suave(k: number): number k = max(0, min(1, k)); return k * k * (3 - 2 * k) end
    -- como a coisa fica presa num osso: a frente (y) e o alto (z) dela vistos do osso, o meio do punho e o ponto dela que fica ali
    local function eixos(yx: number, yy: number, yz: number, zx: number, zy: number, zz: number): Q4
        local n = math.sqrt(yx * yx + yy * yy + yz * yz)
        yx, yy, yz = yx / n, yy / n, yz / n
        local e = zx * yx + zy * yy + zz * yz
        zx, zy, zz = zx - e * yx, zy - e * yy, zz - e * yz
        n = math.sqrt(zx * zx + zy * zy + zz * zz)
        zx, zy, zz = zx / n, zy / n, zz / n
        local xz = yx * zy - yy * zx
        return quat(math.asin(max(-1, min(1, yz))), math.atan2(-xz, zz), math.atan2(-yx, yy))
    end
    local function encaixe(osso_dela: string, q: Q4, punho: { number }, ponto: { number }): any
        local x, y, z = girar(q, ponto[1], ponto[2], ponto[3])
        local a, b, c = giros(q)
        return { osso = osso_dela, q = q, punho = punho, ponto = ponto, p = { punho[1] - x, punho[2] - y, punho[3] - z }, a = a, b = b, c = c }
    end
    local ALCA = { 0, -0.07, 0.262 } -- o meio da alca de cima da camera; a lente dela aponta para -y
    local NA_MAO: { [string]: any } = {
        ombro = encaixe("PH_R_Hand", quat(0, 0, 0), { 0, 0, 0 }, { 0, 0, 0 }),
        alca = encaixe("SKEL_R_Hand", eixos(-0.16, -0.99, 0.01, -0.86, 0.03, 0.51), { 0.080, 0.001, -0.029 }, ALCA),
        mao = encaixe("SKEL_R_Hand", eixos(0.86, -0.51, 0, 0.51, 0.86, 0.02), { 0.084, 0.005, -0.033 }, { 0, 0, PEGADA }),
    }
    NA_MAO.pega = NA_MAO.alca
    local DE_PE = quat(0, 0, math.pi)
    -- enquanto o braco esta sendo levado, o jogo conta a mao ja levada, e segui-la faria a coisa fugir junto. Por isso a subida e a descida
    -- vao entre lugares guardados: o de antes de subir (t.baixo) ou estes, medidos no jogo { lugar, giro, punho }
    local PARADA: { [string]: any } = {
        ombro = { { 0.120, 0.026, 0.480 }, { -0.1300, -0.0118, -0.0149, -0.9913 } },
        alca = { { 0.252, -0.114, -0.421 }, { -0.0275, -0.0489, -0.0611, -0.9966 }, { 0.266, -0.022, -0.101 } },
        mao = { { 0.260, -0.095, -0.146 }, { 0.3262, -0.9012, -0.2740, -0.0795 }, { 0.250, -0.018, -0.128 } },
    }

    -- ---------------------------------------------------------------- onde estao os ossos e as coisas, vistos da pessoa
    local function rumo_de(h: any): number
        local ok, r = nat("ENTITY::GET_ENTITY_HEADING", "h->f32", h)
        return if ok and type(r) == "number" then r else 0
    end
    local function osso(t: any, nome: string): (number?, number, number, number) -- numero do osso, e onde ele esta
        t.osso[nome] = t.osso[nome] or select(2, nat("PED::GET_PED_BONE_INDEX", "h,u32->i32", t.h, vise.joaat(nome)))
        local k = t.osso[nome]
        local px, py, pz = B.onde(t.h)
        if type(k) ~= "number" or k < 0 or not px then return nil, 0, 0, 0 end
        local ok, x, y, z = nat("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", t.h, k)
        if not ok or type(x) ~= "number" or (x == 0 and y == 0) then return nil, 0, 0, 0 end
        local r = rumo_de(t.h)
        local dx, dy = x - px, y - py
        return k, dx * cos(r) + dy * sin(r), -dx * sin(r) + dy * cos(r), z - pz
    end
    local function na_mao(t: any): (any, any) -- lugar e giro da coisa quando ela segue a mao
        local m = NA_MAO[t.modo] or NA_MAO.mao
        local k, x, y, z = osso(t, m.osso)
        if not k then return nil, nil end
        local ok, a, b, c = nat("ENTITY::_GET_WORLD_ROTATION_OF_ENTITY_BONE", "h,i32,b,i32->v3", t.h, k, false, 2)
        if not ok or type(a) ~= "number" then return nil, nil end
        local q = vezes(quat(0, 0, -rumo_de(t.h)), quat(a, b, c))
        local dx, dy, dz = girar(q, m.punho[1], m.punho[2], m.punho[3])
        x, y, z = x + dx, y + dy, z + dz
        q = if t.modo == "pega" then DE_PE else vezes(q, m.q) -- pegando ou pondo a camera: de pe e com a lente para a frente, sem acompanhar o giro da mao
        dx, dy, dz = girar(q, m.ponto[1], m.ponto[2], m.ponto[3])
        return { x - dx, y - dy, z - dz }, q
    end
    local function agora_esta(t: any): (any, any) -- onde a coisa esta neste instante
        local px, py, pz = B.onde(t.h)
        local x, y, z = B.onde(t.obj)
        local ok, a, b, c = nat("ENTITY::GET_ENTITY_ROTATION", "h,i32->v3", t.obj, 2)
        if not px or not x or not ok or type(a) ~= "number" then return nil, nil end
        local r = rumo_de(t.h)
        local dx, dy = x - px, y - py
        if abs(dx) > 3 or abs(dy) > 3 then return nil, nil end
        return { dx * cos(r) + dy * sin(r), -dx * sin(r) + dy * cos(r), z - pz }, vezes(quat(0, 0, -r), quat(a, b, c))
    end
    -- na frente da boca: a altura vem da cabeca de cada um; o topo aponta para os labios, e o logotipo para quem assiste
    local function na_boca(t: any): (any, any)
        local k, hx, hy, hz = osso(t, "SKEL_Head")
        if not k then hx, hy, hz = 0, 0.02, 0.59 end
        local g = { hx + 0.04, hy + 0.27, hz - 0.22 }
        local ax, ay, az = hx - g[1], hy + 0.12 - g[2], hz - 0.01 - g[3]
        local n = math.sqrt(ax * ax + ay * ay + az * az)
        ax, ay, az = ax / n, ay / n, az / n
        local yx, yy, yz = ay * ax, ay * ay - 1, ay * az
        n = math.sqrt(yx * yx + yy * yy + yz * yz)
        yx, yy, yz = yx / n, yy / n, yz / n
        local xz = yx * ay - yy * ax
        t.punho = { g[1] + PUNHO[1], g[2] + PUNHO[2], g[3] + PUNHO[3] }
        t.g = g
        return { g[1] - ax * PEGADA, g[2] - ay * PEGADA, g[3] - az * PEGADA }, quat(math.asin(max(-1, min(1, yz))), math.atan2(-xz, az), math.atan2(-yx, yy))
    end
    local function atar(t: any, k: number, p: any, a: number, b: number, c: number)
        nat("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", t.obj, t.h, k, p[1], p[2], p[3], a, b, c, false, false, false, false, 2)
    end

    local function no_lugar(t: any): (any, any) -- o canto da coisa no carro, visto da pessoa
        local l = t.lugar
        local ok, x, y, z = nat("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", l.carro, l.x, l.y, l.z)
        local ok2, a, b, c = nat("ENTITY::GET_ENTITY_ROTATION", "h,i32->v3", l.carro, 2)
        local px, py, pz = B.onde(t.h)
        if not ok or not ok2 or not px or type(x) ~= "number" or type(a) ~= "number" then return nil, nil end
        local r = rumo_de(t.h)
        local dx, dy = x - px, y - py
        if abs(dx) > 3 or abs(dy) > 3 then return nil, nil end
        return { dx * cos(r) + dy * sin(r), -dx * sin(r) + dy * cos(r), z - pz }, vezes(quat(0, 0, -r), vezes(quat(a, b, c), quat(l.rx or 0, l.ry or 0, l.rz or 0)))
    end
    function TV.no_carro(obj: any, l: any)
        nat("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", obj, false, false, false)
        nat("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", obj, l.carro, -1, l.x, l.y, l.z, l.rx or 0, l.ry or 0, l.rz or 0, false, false, false, false, 2)
    end
    local function guardar_parada(t: any) -- onde a coisa e o punho estao com o braco solto, antes de subir
        if not t.firme then return end
        local p, q = agora_esta(t)
        local tem, x, y, z = osso(t, "SKEL_R_Hand")
        if p and tem then t.baixo = { p, q, { x, y, z } } end
    end
    local function passar(t: any, modo: string, seg: number) -- da pose de agora para outra, deslizando
        local p, q = agora_esta(t)
        t.modo, t.firme = modo, false
        t.de = if p then { em = B.agora, seg = seg, p = p, q = q } else nil
    end
    -- da mao solta ate a boca (e de volta): a mao e o microfone vao juntos, num arco pela frente do corpo
    local function altura_da_boca(t: any): number -- 0 = na mao solta, 1 = na boca
        if t.desce then return 1 - suave((B.agora - t.desce) / TV.SOBE) end
        return if t.sobe then suave((B.agora - t.sobe) / TV.SOBE) else 0
    end
    local function subir(t: any): (any, any)
        local k = altura_da_boca(t)
        if t.desce and k <= 0 then t.desce, t.modo = nil, "mao"; return nil, nil end
        if k >= 1 then return t.p, t.q end
        local b = t.baixo or PARADA.mao
        local p0, q0 = b[1], b[2]
        local x, y, z = girar(q0, 0, 0, PEGADA)
        local g = t.g
        x, y, z = p0[1] + x, p0[2] + y, p0[3] + z
        local q = entre(q0, t.q, k)
        x, y, z = x + (g[1] - x) * k, y + (g[2] - y) * k + ARCO * sin(math.pi * k), z + (g[3] - z) * k
        local dx, dy, dz = girar(q, 0, 0, PEGADA)
        return { x - dx, y - dy, z - dz }, q
    end
    local function prender(t: any)
        if t.solto then return end -- ainda no lugar dela (ou ja de volta la)
        if t.firme and not t.de then
            if B.agora < (t.confere or 0) then return end
            t.confere = B.agora + 1.5 -- de longe a pessoa pode ter virado resumo e voltado: confere que ainda esta presa
            if B.sim("ENTITY::IS_ENTITY_ATTACHED", t.obj) then return end
        end
        local p, q
        if t.modo == "boca" then p, q = subir(t) end
        if t.modo == "boca" then -- (se acabou de descer, ja e a mao de novo)
        elseif t.modo == "la" then
            p, q = no_lugar(t)
            if not p then TV.no_carro(t.obj, t.lugar); t.solto = true; return end
        else
            local k = if t.alca and t.de then (B.agora - t.de.em) / t.de.seg else 1
            if k < 0.88 or k < 1 and t.modo == "alca" then
                local b = if t.modo == "ombro" then PARADA.ombro else t.baixo or PARADA.alca
                p, q = b[1], b[2]
            else p, q = na_mao(t) end
        end
        if not p then return end
        if t.de then
            local k = suave((B.agora - t.de.em) / t.de.seg)
            if k >= 1 then t.de, t.alca = nil, nil else
                local d = t.de
                local a = if t.alca then math.sin(math.pi * k) else 0 -- a camera passa pela frente do peito, sem entrar no corpo
                p = { d.p[1] + (p[1] - d.p[1]) * k + 0.05 * a, d.p[2] + (p[2] - d.p[2]) * k + 0.14 * a, d.p[3] + (p[3] - d.p[3]) * k }
                q = entre(d.q, q, k)
                if t.alca then
                    local x, y, z = girar(q, ALCA[1], ALCA[2], ALCA[3])
                    t.alca.x, t.alca.y, t.alca.z = p[1] + x, p[2] + y, p[3] + z
                end
            end
        end
        if not t.de and t.modo == "la" then TV.no_carro(t.obj, t.lugar); t.solto = true; return end
        local m = NA_MAO[t.modo]
        if not t.de and m and t.modo ~= "pega" and t.osso[m.osso] then
            atar(t, t.osso[m.osso], m.p, m.a, m.b, m.c) -- dali em diante o proprio jogo leva
        else
            local a, b, c = giros(q)
            atar(t, -1, p, a, b, c)
        end
        t.firme = not t.de and t.modo ~= "pega" and not (t.modo == "boca" and (t.desce ~= nil or altura_da_boca(t) < 1)) -- (no primeiro instante da descida ele ainda esta na boca)
    end
    -- a camera vai da mao para o ombro (e volta) segura pela alca de cima; perto do ombro a mao larga a alca e pega o punho dela
    local function levar_alca(t: any)
        local c, d = t.alca, t.de
        if not c or not d or not c.x then return end
        local k = (B.agora - d.em) / d.seg
        if c.sobe and k > 0.66 or not c.sobe and k < 0.2 then return end
        local a = 1.75 * (if c.sobe then k / 0.66 else (1 - k) / 0.8) -- o antebraco vai deitando: o punho passa de cima para tras da alca
        nat("PED::SET_IK_TARGET", "h,i32,h,i32,v3,i32,i32,i32->", t.h, 4, t.h, -1, c.x, c.y - 0.085 * sin(a), c.z + 0.085 * cos(a), TV.IK, 100, 220)
    end
    -- o braco acompanha: do lugar em que a pose deixaria a mao ate o microfone (e de volta)
    local function levar_mao(t: any)
        if t.alca then levar_alca(t); return end
        local alvo = t.punho
        if not alvo or t.modo ~= "boca" then return end
        local k = altura_da_boca(t)
        local x, y, z = alvo[1], alvo[2], alvo[3]
        if k < 1 then
            local m = (t.baixo or PARADA.mao)[3]
            x, y, z = m[1] + (x - m[1]) * k, m[2] + (y - m[2]) * k + ARCO * sin(math.pi * k), m[3] + (z - m[3]) * k
        end
        nat("PED::SET_IK_TARGET", "h,i32,h,i32,v3,i32,i32,i32->", t.h, 4, t.h, -1, x, y, z, t.ik or TV.IK, 120, 200)
    end

    -- ---------------------------------------------------------------- o que os outros chamam
    function TV.tem(h: any): any local t = TV.com[h]; return if t then t.obj else nil end
    function TV.onde(h: any): (any, any, number?, number?, number?) -- (para medir) lugar e giro da coisa e lugar do punho, vistos da pessoa
        local t = TV.com[h]
        if not t then return nil, nil end
        local p, q = agora_esta(t)
        local _, x, y, z = osso(t, "SKEL_R_Hand")
        return p, q, x, y, z
    end
    local function novo(h: any, obj: any, modo: string): any
        local t: any = { h = h, obj = obj, modo = "mao", camera = modo == "camera", osso = {}, em = B.agora }
        TV.com[h] = t
        nat("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", obj, false, false, false)
        return t
    end
    function TV.preparar()
        local a = A()
        if not a then return end
        for _, p in ipairs({ FA, PUNHO_FECHADO[1], PELA_ALCA[1], NO_AR[1], TIRA[1], APANHA[1], GUARDA[1], CONVERSA[true], CONVERSA[false] }) do pcall(a.request_dict, p) end
    end
    local function segurar(t: any, pose: any, mistura: number?) -- a pose de quem carrega (a mao fechada, ou a camera no ombro), por cima do que o corpo faz
        if t.segura and (pose == nil or t.segura[1] ~= pose[1] or t.segura[2] ~= pose[2]) then calar(t.h, t.segura[1], t.segura[2], mistura) end
        t.segura = pose
        LACO.blend_in = mistura or 0.35
        if pose then tocar(t.h, pose[1], pose[2], LACO) end
    end
    local function na_mao_dela(t: any, seg: number) -- levando: a camera pela alca, o microfone no punho
        passar(t, if t.camera then "alca" else "mao", seg)
        segurar(t, if t.camera then PELA_ALCA else PUNHO_FECHADO)
    end
    function TV.por(h: any, obj: any, modo: string)
        na_mao_dela(novo(h, obj, modo), 0.6)
    end
    function TV.tirar(h: any, obj: any, pronto: (boolean) -> (), modo: string?, do_chao: boolean?)
        local t = novo(h, obj, modo or "mao")
        t.gesto, t.pronto, t.clipe, t.solto = "tirando", pronto, if do_chao then APANHA else TIRA, true
        if B.F and B.F.maos_livres then B.F.maos_livres(h) end
        if not tocar(h, t.clipe[1], "rf_enter", { hold_last_frame = true, blend_in = 0.25 }) then t.em = B.agora - 9 end
    end
    local function calar_tudo(t: any, mistura: number?)
        if t.segura then calar(t.h, t.segura[1], t.segura[2], mistura) end
        if t.conversa then calar(t.h, t.conversa[1], t.conversa[2], mistura) end
        if t.corpo then calar(t.h, FA, t.corpo, mistura) end
        t.segura, t.conversa, t.corpo, t.filma, t.erguer, t.alca = nil, nil, nil, false, nil, nil
    end
    function TV.guardar(h: any, pronto: (boolean) -> (), lugar: any?)
        local t = TV.com[h]
        if not t then pronto(false); return end
        calar_tudo(t)
        t.gesto, t.pronto, t.em, t.lugar, t.desce, t.sobe, t.punho = "guardando", pronto, B.agora, lugar, nil, nil, nil
        if t.camera or t.modo ~= "mao" then passar(t, if t.camera then "pega" else "mao", 0.5) end
        if not tocar(h, GUARDA[1], GUARDA[2], { blend_in = 0.3 }) then t.em = B.agora - 9 end
    end
    function TV.filmar(h: any, sim: boolean)
        local t = TV.com[h]
        if not t or not t.camera or t.gesto or (t.filma == true) == sim then return end
        t.filma, t.troca = sim, B.agora + 6
        if sim then
            guardar_parada(t)
            t.erguer = B.agora + 0.2 -- primeiro a camera sai do lado do corpo, e so entao ele se apruma para filmar
            passar(t, "ombro", 0.95)
        else
            t.erguer = nil
            calar(h, FA, t.corpo or FILMA[1], 0.6)
            t.corpo = nil
            na_mao_dela(t, 0.9) -- a camera desce e vai na mao
        end
        t.alca = { sobe = sim }
    end
    function TV.no_ar(h: any, serio: boolean?, clipe: string?)
        local t = TV.com[h]
        if not t or t.camera or t.gesto or t.modo == "boca" and not t.desce then return end
        if not t.desce then guardar_parada(t) end
        t.sobe = if t.desce then B.agora - TV.SOBE + min(B.agora - t.desce, TV.SOBE) else B.agora -- (ainda descendo: sobe de onde esta)
        t.modo, t.firme, t.de, t.desce = "boca", false, nil, nil
        t.p, t.q = na_boca(t)
        if t.pose_no_ar ~= false then segurar(t, NO_AR, TV.SOBE * 0.7) end
        local ok, homem = nat("PED::IS_PED_MALE", "h->b", h)
        if clipe == "" then return end -- (so para o teste: sem a pose de conversa)
        t.conversa = { CONVERSA[ok and homem == true], clipe or (if serio then "neut_neg_loop_mid_lr_001" else "neut_pos_loop_mid_lr_001") }
        tocar(h, t.conversa[1], t.conversa[2], { loop = true, blend_in = 0.5 })
    end
    function TV.fora_do_ar(h: any)
        local t = TV.com[h]
        if not t or t.modo ~= "boca" or t.desce then return end
        t.desce, t.firme = B.agora - TV.SOBE + min(B.agora - (t.sobe or 0), TV.SOBE), false
        t.sobe = nil
        segurar(t, PUNHO_FECHADO, TV.SOBE * 0.7)
        if t.conversa then calar(h, t.conversa[1], t.conversa[2], TV.SOBE); t.conversa = nil end
    end
    function TV.entregar(h: any): any
        local t = TV.com[h]
        if not t then return nil end
        TV.com[h] = nil
        calar_tudo(t)
        return t.obj
    end
    function TV.largar(h: any)
        local t = TV.com[h]
        if not t then return end
        TV.com[h] = nil
        calar_tudo(t)
        if B.existe(t.obj) then
            nat("ENTITY::DETACH_ENTITY", "h,b,b->", t.obj, true, true)
            nat("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", t.obj, true, true, false)
        end
        if t.pronto then t.pronto(false) end
        if TV.caiu then B.parte("tv", TV.caiu, t.obj) end
    end

    local function cuidar_gesto(t: any)
        local s = B.agora - t.em
        if t.gesto == "tirando" then
            local c = t.clipe
            if not t.segunda and s >= c.entra - 0.06 then t.segunda = true; tocar(t.h, c[1], "rf_base", { blend_in = 0.12 }) end
            if t.solto and s >= c.chave then -- a mao chegou: daqui em diante a coisa vai com ela
                t.solto = nil
                passar(t, if t.camera then "pega" else "mao", 0.28)
            end
            if s < c.fim then return end
            calar(t.h, c[1], "rf_base", 0.45)
            if t.camera then na_mao_dela(t, 0.45) else segurar(t, PUNHO_FECHADO, 0.45) end
        else
            if not t.foi and s >= GUARDA.chave then
                t.foi = true
                if t.lugar and B.existe(t.lugar.carro) then passar(t, "la", 0.3) else t.lugar = nil; nat("ENTITY::SET_ENTITY_VISIBLE", "h,b->", t.obj, false) end
            end
            if s < GUARDA.fim then return end
            calar(t.h, GUARDA[1], GUARDA[2], 0.4)
            TV.com[t.h] = nil
            if t.lugar then TV.no_carro(t.obj, t.lugar) else B.sumir(t.obj) end
        end
        local f = t.pronto
        t.gesto, t.pronto = nil, nil
        if f then f(true) end
    end
    function TV.cuidar()
        for h, t in pairs(TV.com) do
            if not B.existe(h) or not B.existe(t.obj) then
                TV.com[h] = nil
                if t.pronto then t.pronto(false) end
            elseif B.sim("PED::IS_PED_RAGDOLL", h) or B.sim("ENTITY::IS_ENTITY_DEAD", h) or B.sim("PED::IS_PED_FLEEING", h) then TV.largar(h)
            else
                if t.gesto then B.parte("tv", cuidar_gesto, t) end
                if TV.com[h] == t then
                    if t.erguer and B.agora >= t.erguer then
                        t.erguer, t.corpo = nil, FILMA[1]
                        tocar(h, FA, FILMA[1], { loop = true, blend_in = 0.55 })
                        segurar(t, { FA, FILMA[1] }, 0.55)
                    end
                    prender(t)
                    levar_mao(t)
                    if t.filma and B.agora > t.troca and B.inteira(h) then -- ele muda o peso de perna e acompanha a cena
                        t.troca = B.agora + 5 + math.random() * 5
                        local novo_clipe = FILMA[math.random(1, #FILMA)]
                        if novo_clipe ~= t.corpo then
                            t.corpo = novo_clipe
                            tocar(h, FA, novo_clipe, { loop = true, blend_in = 0.7 })
                            segurar(t, { FA, novo_clipe })
                        end
                    end
                end
            end
        end
    end
    -- a luz em cima da camera, de noite: ilumina quem esta falando. O jogo so tem luz de lampada (para todos os lados): se ela ficasse na camera, o rosto
    -- iluminado seria o do cinegrafista. Por isso ela fica a 1 m de quem fala, do lado da camera (forcas medidas no jogo em 26/12/2026: 1,6 e 6 mal se viam).
    function TV.luz(h: any, quem: any)
        local t = TV.com[h]
        local x, y, z = B.onde(h)
        if not t or not t.filma or not x or B.dist(x, y, B.eu.x, B.eu.y) > 80 then return end
        local qx, qy, qz = B.onde(quem)
        if not qx or B.dist(x, y, qx, qy) > 12 then return end
        local d = math.max(B.dist(x, y, qx, qy), 0.1)
        local k = math.min(1.0, d * 0.45) / d
        nat("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", qx + (x - qx) * k, qy + (y - qy) * k, qz + 0.78, 255, 242, 222, 5.5, 12.0)
    end
    return TV
end
