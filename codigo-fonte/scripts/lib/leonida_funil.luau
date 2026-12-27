-- Leonida Viva: o tornado VISTO no mundo, feito com as nuvens e os efeitos do proprio jogo.
--  * Nuvem-mae: a cumulonimbo volumetrica que as missoes da Rockstar colocam no ceu ("custom cloud
--    group"), com base escura, sombra e cortina de chuva de verdade, anda com a tempestade. O funil
--    sai da base dela.
--  * Nuvem-parede: um pedaco baixo e escuro que gira devagar embaixo da base, antes do funil.
--  * Funil: andares de fumaca do proprio jogo, do chao ate a base, cada um na largura daquela
--    altura, girando no sentido anti-horario: corda, cone, tubo ou cunha. Escura no tornado (o tom da
--    base), clara na tromba-d'agua.
--  * Poeira (ou agua) girando no chao, destrocos de verdade no ar, folhas e po no vento perto
--    de voce, neblina densa por dentro e o clarao azul-verde dos transformadores.
-- Tudo fica preso num objeto minusculo parado perto do jogador (a "ancora"): o lugar de cada
-- emissor e refeito a cada quadro. Se o jogo nao criar a ancora, os emissores sao renovados no
-- lugar; se nem assim abrirem, sobra o desenho antigo na tela.
return function(ctx: any)
    local CFG, met, pos, clima = ctx.CFG, ctx.met, ctx.pos, ctx.clima
    local G = ctx.ganchos
    local agora, log, nat, clamp, lerp = ctx.agora, ctx.log, ctx.nat, ctx.clamp, ctx.lerp
    local chao = require("leonida_chao")
    local rand, sin, cos, sqrt, abs, max, min, floor = math.random, math.sin, math.cos, math.sqrt, math.abs, math.max, math.min, math.floor
    local TAU = math.pi * 2
    local NENHUM = string.rep("\0", 16)

    local V: any = { erros = 0, modo = "", base = 520.0, base_lida = -1.0, abertos = 0, recusados = 0, limite = 110, soltos = {} }

    -- ------------------------------------------------------------------ variaveis do ceu do jogo
    local hashes: { [string]: number } = {}
    local function H(nome: string): number
        local h = hashes[nome]
        if h == nil then
            h = vise.joaat(nome) % 4294967296
            hashes[nome] = h
        end
        return h
    end
    local presas: { [string]: number } = {}
    local recusou: { [string]: boolean } = {}
    local function por(nome: string, v: number, folga: number?)
        if recusou[nome] then return end
        local antes = presas[nome]
        if antes ~= nil and abs(antes - v) <= (folga or 0.002) then return end
        local ok, r = nat("VISE::_SET_TIMECYCLE_VAR_OVERRIDE", "u32,f32->b", H(nome), v)
        if ok and r == true then
            presas[nome] = v
        elseif antes == nil then
            recusou[nome] = true
            log("ceu do jogo: nao aceitou " .. nome)
        end
    end
    local function soltar(nome: string)
        if presas[nome] ~= nil then
            nat("VISE::_CLEAR_TIMECYCLE_VAR_OVERRIDE", "u32->b", H(nome))
            presas[nome] = nil
        end
    end
    local function ler(nome: string): number?
        local ok, v = nat("VISE::_GET_TIMECYCLE_VAR", "u32->f32", H(nome))
        if ok and type(v) == "number" and v == v then return v end
        return nil
    end
    V.por, V.soltar, V.ler = por, soltar, ler

    -- ------------------------------------------------------------------ nuvem-mae: a cumulonimbo do proprio jogo
    -- Medido em 26/12/2026: o mundo anda METADE da posicao pedida, com o norte invertido. x, y = centro da base da
    -- nuvem com a posicao em (0, 0); r = raio da base (m). A base e o topo obedecem a cloud_height e cloud_height_top,
    -- e rain_probabiliy (o nome no jogo e assim mesmo) diz quanto da base chove: 0 nada, 1 tudo; no ceu ja com nuvens 0,05 a 0,1 da a cortina de um lado (0,35 cobre tudo de cinza), no ceu limpo 0,3 a 0,4.
    local AT = "local_atmosphere_"
    -- As tres tem o mesmo disco: meio em (2270, -5500), beirada a 3600 m e base cheia, sem buraco, ate uns 3000 m. A 2 tem tambem uma cauda
    -- comprida para o norte (medido olhando reto para cima, com regua na tela, em 26/12/2026)
    local MASSAS: { any } = { { i = 5, x = 2270, y = -5500, r = 3600 }, { i = 1, x = 2270, y = -5500, r = 3600 }, { i = 2, x = 2270, y = -5500, r = 3600 } }
    local nv: any = { grupo = -1, dens = 0.0, testou = false, prox = 0.0, x = 0.0, y = 0.0, base = 0.0, topo = 0.0, chuva = 0.0 }
    V.nv = nv
    local function achar_grupo()
        nv.testou = true
        local txt = ""
        for _, g in ipairs({ 1, 0 }) do
            local d = ler(AT .. "custom_cloud_group_" .. g .. "_density")
            txt ..= string.format(" grupo %d=%s", g, if d then string.format("%.2f", d) else "nao existe")
            if nv.grupo < 0 and d ~= nil and d < 0.02 then nv.grupo = g end
        end
        log(string.format("nuvem-mae:%s | base %s m, topo %s m | usando grupo %d", txt, tostring(ler(AT .. "cloud_height")), tostring(ler(AT .. "cloud_height_top")), nv.grupo))
    end
    -- escolhe a nuvem da proxima tempestade e diz o raio da base dela (m)
    function V.escolher_nuvem(): number
        local m = MASSAS[rand(1, #MASSAS)]
        for _, q in ipairs(MASSAS) do if q.i == CFG.nuvem_mae_forma then m = q end end
        nv.quer = m
        return m.r
    end
    local function ceu_do_jogo() -- o que o jogo quer agora, sem o nosso
        nv.jb = ler(AT .. "cloud_height") or 200
        nv.jt = ler(AT .. "cloud_height_top") or 1500
        nv.jc = ler(AT .. "rain_probabiliy") or 0
    end
    -- devolve o ceu ao jogo na hora (missao comecou, mod desligado)
    function V.sem_nuvem()
        if nv.m == nil then return end
        for _, n in ipairs({ "index", "density", "position_x", "position_y" }) do soltar(AT .. "custom_cloud_group_" .. nv.grupo .. "_" .. n) end
        for _, n in ipairs({ "cloud_height", "cloud_height_top", "rain_probabiliy" }) do soltar(AT .. n) end
        nv.m, nv.dens = nil, 0
    end
    -- x, y = centro da base no mundo; alvo = 0 (some) a 1 (cumulonimbo formada);
    -- q = { base =, topo = (m), chuva = 0 a 1 (nil = a do jogo), ja = teste, sem demora }
    function V.nuvem(dt: number, x: number, y: number, alvo: number, q: any)
        if not CFG.nuvem_mae then alvo = 0 end
        local so_base = CFG.nuvem_mae and q ~= nil and q.so_base == true -- dentro do furacao o ceu inteiro ja e a nuvem: so a altura da base muda
        if (alvo > 0 or so_base) and not nv.testou then achar_grupo() end
        if nv.grupo < 0 or (alvo <= 0 and nv.m == nil and not so_base) then return end
        if nv.m == nil then
            nv.m = nv.quer or MASSAS[1]
            ceu_do_jogo()
            nv.base, nv.topo, nv.chuva = nv.jb, nv.jt, nv.jc
        end
        if agora() >= (nv.prox_jogo or 0) then
            nv.prox_jogo = agora() + 2
            ceu_do_jogo()
        end
        local fica = q ~= nil and (alvo > 0 or so_base)
        nv.so_base = so_base
        if q ~= nil then nv.ja = q.ja == true end
        nv.dens += clamp(alvo - nv.dens, -dt / (if nv.ja then 25 else 70), dt / (if nv.ja then 9 else 90)) -- cresce e some devagar, como nuvem
        local function ir(v: number, para: number, passo: number): number return v + clamp(para - v, -passo * dt, passo * dt) end
        nv.base = ir(nv.base, if fica then q.base else nv.jb, if nv.ja then 45 else 6)
        nv.topo = ir(nv.topo, if fica and q.topo then q.topo else nv.jt, if nv.ja then 200 else 25)
        nv.chuva = ir(nv.chuva, if fica and q.chuva then q.chuva else nv.jc, if nv.ja then 0.12 else 0.012)
        if not fica and nv.dens <= 0.004 and abs(nv.base - nv.jb) < 2 and abs(nv.topo - nv.jt) < 12 and abs(nv.chuva - nv.jc) < 0.01 then
            V.sem_nuvem()
            return
        end
        if fica then nv.x, nv.y = x, y end
        if agora() < nv.prox then return end
        nv.prox = agora() + 0.1
        local p = AT .. "custom_cloud_group_" .. nv.grupo .. "_"
        por(p .. "index", nv.m.i)
        por(p .. "position_x", 2 * (nv.x - nv.m.x), 1)
        por(p .. "position_y", -2 * (nv.y - nv.m.y), 1)
        por(p .. "density", nv.dens, 0.004)
        por(AT .. "cloud_height", nv.base, 1)
        por(AT .. "cloud_height_top", nv.topo, 5)
        por(AT .. "rain_probabiliy", nv.chuva, 0.005)
    end
    -- raios do proprio jogo dentro da tempestade (0 = devolve ao jogo)
    function V.raios(forca: number)
        if forca <= 0 then
            for _, n in ipairs({ "vfx_lightning_chance", "vfx_lightning_distance_min", "vfx_lightning_distance_max" }) do soltar(n) end
            return
        end
        por("vfx_lightning_chance", clamp(forca, 0, 1), 0.02)
        por("vfx_lightning_distance_min", 600, 1)
        por("vfx_lightning_distance_max", 6500, 1)
    end
    -- altura da base das nuvens que esta na tela (o funil sai exatamente dela)
    function V.ler_base(dt: number)
        if nv.m ~= nil and (nv.dens > 0.05 or nv.so_base) then -- a base e a que o mod pediu
            V.base, V.base_lida, V.base_pronta = nv.base, nv.base, true
            return
        end
        if agora() >= (V.prox_base or 0) then
            V.prox_base = agora() + 2
            local b = ler(AT .. "cloud_height")
            V.base_lida = if b ~= nil and b > 120 and b < 4500 then b else -1
        end
        local alvo = if V.base_lida > 0 then clamp(V.base_lida, 240, 1150) else clamp(met.lcl, 420, 900)
        if V.base_pronta then
            V.base += clamp(alvo - V.base, -6 * dt, 6 * dt)
        else
            V.base, V.base_pronta = alvo, true
        end
    end

    -- ------------------------------------------------------------------ objetos do jogo (ancora e destrocos)
    local fila: { any } = {}
    local pedido: any = nil
    local validos: { [string]: any } = {}
    local function modelo(nome: string): string?
        local m = validos[nome]
        if m == nil then
            local ok, h = pcall(vise.mm3_64, nome)
            m = false
            if ok and type(h) == "string" then
                local ok2, v = nat("STREAMING::IS_MODEL_VALID", "u64->b", h)
                if ok2 and v == true then m = h end
            end
            validos[nome] = m
        end
        return if m then m else nil
    end
    local function existe(h: any): boolean
        if type(h) ~= "string" or h == NENHUM then return false end
        local ok, v = nat("ENTITY::DOES_ENTITY_EXIST", "h->b", h)
        return ok and v == true
    end
    local meus: { [string]: boolean } = {}
    V.meus, V.existe = meus, existe
    local function apagar(h: string)
        meus[h] = nil
        if existe(h) then nat("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(h)) end
    end
    V.apagar_objeto = apagar
    -- objetos de um modelo em volta de um ponto: pela lista segura do que esta perto (no maximo 3 m) e pela pergunta do
    -- modelo, que acha tambem os recem-nascidos que a lista as vezes esquece (26/12/2026)
    local Perto = require("leonida_perto")(nat)
    local function lugar(p: any, h: string): any -- { alca, x, y, z } se for do modelo e nao for nosso
        if meus[h] or not existe(h) then return nil end
        local ok, mm = nat("ENTITY::GET_ENTITY_MODEL", "h->u64", h)
        if not ok or type(mm) ~= "string" or string.upper(mm) ~= string.upper(p.m) then return nil end
        local ok2, x, y, z = nat("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
        return if ok2 and type(x) == "number" then { h, x, y, z } else nil
    end
    local function em_volta(p: any, tudo: boolean?): { any }
        local l = {}
        local achados = Perto.listar(3, p.x, p.y, p.z, if p.solto then 3.0 else 1.5, 60)
        if tudo then for _, h in ipairs((Perto.do_modelo(p.m, p.x, p.y, p.z, 3))) do table.insert(achados, h) end end
        for _, h in ipairs(achados) do
            local q = lugar(p, h)
            if q then table.insert(l, q) end
        end
        return l
    end
    -- o que acabou de nascer: nem nosso, nem o que ja estava ali. Objeto do cenario muda de alca a cada pergunta: compara o lugar
    local function novo(p: any, q: any): boolean
        for _, a in ipairs(p.antes) do if abs(a[2] - q[2]) + abs(a[3] - q[3]) + abs(a[4] - q[4]) < 0.05 then return false end end
        return true
    end
    local function procurar(p: any): string?
        local _, h = Perto.do_modelo(p.m, p.x, p.y, p.z, if p.solto then 3.0 else 1.5, function(k: string): boolean
            local q = lugar(p, k)
            return q ~= nil and novo(p, q)
        end)
        if h then return h end
        local melhor: string?, perto = nil, math.huge
        for _, q in ipairs(em_volta(p)) do
            local d = (q[2] - p.x) ^ 2 + (q[3] - p.y) ^ 2
            if d < perto and novo(p, q) then melhor, perto = q[1], d end
        end
        return melhor
    end
    -- pede um objeto do jogo; chama pronto(handle) quando ele aparece, ou pronto(nil) se nao vier
    function V.objeto(nome: string, x: number, y: number, z: number, pronto: (string?) -> (), solto: boolean?)
        local m = modelo(nome)
        if m == nil or #fila >= 24 then
            pronto(nil)
            return
        end
        table.insert(fila, { m = m, nome = nome, x = x, y = y, z = z, pronto = pronto, solto = solto == true })
    end
    local function passo_objetos()
        if pedido == nil then
            pedido = table.remove(fila, 1)
            if pedido == nil then return end
            pedido.em, pedido.fase, pedido.vezes = agora(), "pedir", 0
        end
        local p = pedido
        if p.fase == "pedir" then
            if agora() < p.em then return end
            p.antes = em_volta(p, true)
            local ok, r = nat("VISE::_CREATE_OBJECT", "u64,v3,b->i32", p.m, p.x, p.y, p.z, p.solto)
            p.vezes += 1
            if ok and r == 1 then
                p.fase, p.em, p.prazo = "achar", agora() + 0.12, agora() + 5
            elseif p.vezes >= 6 or not ok then
                pedido = nil
                p.pronto(nil)
            else
                p.em = agora() + 0.5 -- fila do jogo cheia: tenta de novo
            end
        elseif agora() >= p.em then
            p.em = agora() + 0.12
            local h = procurar(p)
            if h then
                meus[h] = true
                nat("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, false, false, false)
                nat("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, true)
                nat("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
                pedido = nil
                p.pronto(h)
            elseif agora() >= p.prazo then
                pedido = nil
                p.pronto(nil)
            end
        end
    end
    local function mover(h: string, x: number, y: number, z: number)
        nat("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", h, x, y, z, false, false, false, 0.0)
    end

    -- ------------------------------------------------------------------ ancora
    local anc: any = { h = nil, x = 0.0, y = 0.0, z = 0.0, estado = "nada", falhas = 0, c = 1.0, s = 0.0, giro = 0.0 }
    local ANC_ALT = 70
    local function ler_giro_ancora()
        nat("ENTITY::SET_ENTITY_HEADING", "h,f32->", anc.h, 0.0)
        local ok, r = nat("ENTITY::GET_ENTITY_HEADING", "h->f32", anc.h)
        local a = if ok and type(r) == "number" then r else 0
        anc.c, anc.s, anc.giro = cos(a), sin(a), a
    end
    local function cuidar_ancora()
        if anc.estado == "pronta" then
            if not existe(anc.h) then
                anc.h, anc.estado = nil, "nada"
                anc.falhas += 1
                log("ancora do tornado sumiu: pedindo outra")
                return
            end
            local dx, dy = pos.x - anc.x, pos.y - anc.y
            if dx * dx + dy * dy > 250 * 250 or abs(pos.z + ANC_ALT - anc.z) > 160 then
                anc.x, anc.y, anc.z = pos.x, pos.y, pos.z + ANC_ALT
                mover(anc.h, anc.x, anc.y, anc.z)
            end
        elseif anc.estado == "nada" and anc.falhas < 3 then
            anc.estado = "pedida"
            local x, y, z = pos.x + 2, pos.y + 2, pos.z + ANC_ALT
            V.objeto("prop_am_camera_action_01a", x, y, z, function(h)
                if h then
                    anc.h, anc.x, anc.y, anc.z, anc.estado = h, x, y, z, "pronta"
                    nat("ENTITY::SET_ENTITY_LOD_DIST", "h,i32->", h, 3000)
                    ler_giro_ancora()
                    log("ancora do tornado pronta")
                else
                    anc.falhas += 1
                    anc.estado = "nada"
                    if anc.falhas >= 3 then log("ancora do tornado: o jogo nao criou o objeto; efeitos renovados no lugar") end
                end
            end)
        end
    end

    -- ------------------------------------------------------------------ emissores
    local FX = {
        -- o corpo do funil: fumaca sem brasa, que pode nascer no ar e nao se importa com o vento
        vapor = { a = "anm_story0_bil_pent", n = "anm_story0_bil_pent_fire_ext_plume_LOD", corte = 12000, evo = { fire = 0.0, lifetime = 0.25, outwardSpeed = 0.0 }, pedir = true },
        -- a mesma fumaca em escuro. As duas ignoram a cor pedida (medido em 26/12/2026): o tom do funil sai da troca de uma pela outra
        escura = { a = "anm_fire", n = "anm_fire_smoke_plume", corte = 12000, evo = { fire = 0.0, lifetime = 0.25, outwardSpeed = 0.0 }, pedir = true, k = 2.45 },
        -- a tromba-d'agua: jato de vapor sem velocidade, correndo pelo eixo do tubo. Liso, sem chama, aceita cor e se ve a 5 km (comparado em
        -- 26/12/2026 com fumacas e com rastros de foguete, que tem um foguinho na ponta). Uns 2,2 m de largura no tamanho 1
        bruma = { a = "ent_core_amb", n = "ent_amb_steam_vent_round_lrg", corte = 12000,
            evo = { wind = 0.0, lifespan = 0.9, radius = 0.0, transparency = 0.0, speed = 0.0, count = 1.0, pscale = 0.3 } },
        -- o mesmo vapor espalhado e curto: o anel de borrifo que a tromba levanta da agua. Uns 3,3 m de largura no tamanho 1
        borrifo = { a = "ent_core_amb", n = "ent_amb_steam_vent_round_lrg", corte = 12000,
            evo = { wind = 0.0, lifespan = 0.3, radius = 1.0, transparency = 0.0, speed = 0.2, count = 1.0, pscale = 0.3 } },
        -- massa larga de fundo chato, que aceita cor (reserva)
        massa = { a = "ent_kit", n = "ent_amb_kit_amo_sugar_cane_field_smoke", corte = 12000, evo = { wind = 0.0 }, larg = 17 },
        -- terra levantada em volta do pe, e o entulho miudo voando
        poeira = { a = "ent_core_amb", n = "ent_amb_smoke_factory_stack_thick_lrg", corte = 9000, evo = { wind = 0.0 } },
        entulho = { a = "anm_puzz_substn", n = "anm_puzz_substn_swirling_debris", corte = 3000, evo = { grow = 1.0, swirlingdust = 1.0 }, pedir = true },
        neblina = { a = "anm_fire", n = "anm_fog_volume", raio = 4, alt = 4, corte = 400, evo = { radius = 1.0, density = 0.8 }, pedir = true },
        vento_u = { a = "core", n = "region_wind_debris_city", evo = { wind = 1.0, windstrong = 1.0 } },
        vento_r = { a = "core", n = "region_wind_debris_countryside", evo = { wind = 1.0, windstrong = 1.0, effectspeed = 1.0 } },
        vento_p = { a = "core", n = "region_wind_debris_woodland", evo = { wind = 1.0, windstrong = 1.0, effectspeed = 1.0 } },
        vento_m = { a = "core", n = "region_wind_debris_woodland_pine", evo = { wind = 1.0, windstrong = 1.0 } },
        po = { a = "ent_core_amb", n = "ent_amb_wind_dust_lrg", evo = { wind = 1.0, radius = 1.0, count = 1.0 } },
    }
    FX.vapor.reserva, FX.escura.reserva = FX.massa, FX.vapor
    local pedidos_fx: { [string]: number } = {}
    local function asset_pronto(f: any): boolean
        if not f.pedir then return true end
        local t = pedidos_fx[f.a]
        if t ~= nil then
            local ok, r = nat("STREAMING::HAS_NAMED_PTFX_ASSET_LOADED", "u32->b", H(f.a))
            if ok and r == true then return true end
        end
        if t == nil or agora() - t > 6 then -- ainda nao veio (ou o jogo descarregou): pede de novo
            if t ~= nil then
                f.faltas = (f.faltas or 0) + 1
                if f.faltas >= 4 and f.reserva then -- nao vem mesmo: usa a outra fumaca, que o jogo ja tem na memoria
                    log("tornado: sem " .. f.n .. ", usando " .. f.reserva.n)
                    f.a, f.n, f.evo, f.pedir, f.k = f.reserva.a, f.reserva.n, f.reserva.evo, nil, nil
                    return true
                end
            end
            pedidos_fx[f.a] = agora()
            nat("STREAMING::REQUEST_NAMED_PTFX_ASSET", "u32->", H(f.a))
        end
        return false
    end
    -- abre um efeito continuo; devolve o numero dele ou nil. rumo = para que lado ele olha (radianos),
    -- vida = quanto a fumaca dura (0 a 1)
    local function abrir(f: any, x: number, y: number, z: number, esc: number, solto: boolean?, rumo: number?, vida: number?): number?
        if not asset_pronto(f) then return nil end
        for _, a in ipairs({ f.a, "core" }) do
            nat("GRAPHICS::USE_PARTICLE_FX_ASSET", "u32->", H(a))
            local ok, h
            if V.modo == "ancora" and not solto then
                local dx, dy = x - anc.x, y - anc.y
                ok, h = nat("GRAPHICS::_START_PTFX_LOOPED_ON_ENTITY", "u32,h,v3,v3,f32,b,b,b,b,i32->i32", H(f.n), anc.h,
                    dx * anc.c + dy * anc.s, dy * anc.c - dx * anc.s, z - anc.z, 0, 0, (rumo or 0) - anc.giro, esc, false, false, false, false, 0)
            else
                ok, h = nat("GRAPHICS::_START_PTFX_LOOPED_AT_COORD", "u32,v3,v3,f32,b,b,b,b,i32->i32", H(f.n), x, y, z, 0, 0, rumo or 0, esc,
                    false, false, false, false, 0)
            end
            if ok and type(h) == "number" and h > 0 then
                if f.corte then nat("GRAPHICS::SET_PARTICLE_FX_LOOPED_FAR_CLIP_DIST", "i32,f32->", h, f.corte) end
                for n, v in pairs(f.evo) do nat("GRAPHICS::SET_PARTICLE_FX_LOOPED_EVOLUTION", "i32,u32,f32,b->", h, H(n), if n == "lifetime" and vida then vida else v, false) end
                V.abertos += 1
                return h
            end
            if f.a == "core" then break end
        end
        V.recusados += 1
        return nil
    end
    local function fechar(h: number?, ja: boolean?)
        if not h then return end
        nat("GRAPHICS::STOP_PARTICLE_FX_LOOPED", "i32,b->", h, false) -- para de soltar; o que esta no ar some sozinho
        if ja then nat("GRAPHICS::REMOVE_PARTICLE_FX", "i32,b->", h, false) end
    end
    V.fx = { FX = FX, abrir = abrir, fechar = fechar }
    function V.preparar() for _, f in pairs(FX) do asset_pronto(f) end end -- pede os efeitos assim que a tempestade nasce

    -- ------------------------------------------------------------------ forma do funil
    -- raio (m) na altura u (0 = chao, 1 = base da nuvem), a partir do raio no chao
    local function raio_em(u: number, R: number, forma: string): number
        if forma == "cunha" then return R * (0.95 + 0.50 * u ^ 1.6) end           -- mais larga que alta
        if forma == "tubo" then return R * (0.80 + 0.25 * u + 0.80 * u ^ 6) end   -- cano de fogao
        if forma == "corda" then return R * (0.75 + 0.45 * u + 1.40 * u ^ 8) end  -- corda fina
        if forma == "tromba" then return R * (0.80 + 0.20 * u + 1.90 * u ^ 6) end -- tromba-d'agua: tubo liso que abre como um trompete na nuvem
        return R * (0.42 + 0.95 * u ^ 1.15 + 0.90 * u ^ 5)                        -- cone, abrindo na nuvem
    end
    V.raio_em = raio_em
    -- quantos em volta de cada andar e a que distancia do meio (fracao do raio daquela altura)
    local function anel(r: number): (number, number)
        if r < 60 then return 1, 0 end
        if r < 120 then return 2, 0.34 end
        if r < 220 then return 3, 0.46 end
        if r < 480 then return 5, 0.62 end
        return 7, 0.72
    end
    -- a fumaca fica no ar onde nasceu: quanto mais depressa o tornado anda, menos ela pode durar, senao vira rastro
    local function vida_de(r: number, anda: number): number return clamp(0.055 * r / max(anda, 1), 0.2, 0.9) end
    local function larg_de(vida: number): number return 11 + 10 * vida end -- largura (m) no tamanho 1
    -- a tromba-d'agua: um fio de vapor so, no eixo; cada emissor corre para cima e para baixo no seu pedaco, passando do vizinho
    local function montar_tromba(alt: number): { any }
        local n = clamp(math.ceil(alt / 14), 24, 64)
        local lista: { any } = {}
        for a = 1, n do table.insert(lista, { papel = "tubo", f = FX.bruma, u = (a - 0.5) / n, du = 1.35 / n, w = 4 * (0.9 + rand() * 0.2), fase = a * 5.2, esc = 9 }) end
        return lista
    end
    local em: { any } = {} -- emissores em cena
    local cena: any = nil  -- o que esta montado (tornado e nuvem-parede)

    local function montar_corpo(R: number, alt: number, forma: string, anda: number)
        local lim = max(V.limite - 30, 24)
        local folga = 1.0
        local lista: { any }
        for _ = 1, 16 do
            lista = {}
            local z, n = 0.0, 0
            while z < alt * 0.99 and #lista < 170 do
                local u = z / alt
                local r = raio_em(u, R, forma)
                local k, fr = anel(r)
                local esc = clamp(2 * r * (1 - fr) / larg_de(vida_de(r, anda)), 1.2, 16)
                local vao = max(3.2 * esc, 8) * folga
                n += 1
                -- cada fumaca sobe e desce no vao ate a vizinha: assim a coluna fica inteira, sem mostrar as bolinhas
                for i = 1, k do
                    table.insert(lista, { papel = "corpo", f = FX.vapor, u = u, ang = n * 2.4 + i * TAU / k, fr = fr, i = i, k = k,
                        du = 0.9 * vao / alt, w = clamp(90 / vao, 2.2, 6) * (0.85 + rand() * 0.3), fase = rand() * TAU })
                end
                z += vao
            end
            if #lista > lim then folga *= 1.12 elseif #lista < min(46, lim * 0.8) then folga *= 0.86 else break end
        end
        for i, e in ipairs(lista) do
            e.u2 = (i - 0.5) / #lista       -- lugar de cada um quando o funil vira corda (fila unica)
            e.lim = 0.08 + 0.84 * ((i * 0.618034) % 1) -- a partir de que tom ele troca para a fumaca escura
        end
        return lista
    end

    -- ------------------------------------------------------------------ luz e cor
    local function suave(q: number): number
        q = clamp(q, 0, 1)
        return q * q * (3 - 2 * q)
    end
    -- o sol que aparece na tela (o mesmo caminho o ano todo; medido em 26/12/2026, erro de meio grau)
    local sol = { x = 0.0, y = 0.0, z = 1.0 }
    V.sol = sol
    local SOL_LAT, SOL_DEC = math.rad(24.5), math.rad(-16.5)
    local function luz(dx: number, dy: number): (number, number)
        local h, m = ctx.hora_minuto()
        local hh = h + m / 60
        local ok, k = nat("CLOCK::_GET_SKY_TIME_OF_DAY", "->f32") -- 0,25 = nasce; 0,75 = se poe
        if not ok or type(k) ~= "number" or k ~= k then k = 0.25 + (hh - 7) / 22.5 end
        local a = (k - 0.5) * TAU * 0.94
        sol.x, sol.y = -cos(SOL_DEC) * sin(a), cos(SOL_LAT) * sin(SOL_DEC) - sin(SOL_LAT) * cos(SOL_DEC) * cos(a)
        sol.z = sin(SOL_LAT) * sin(SOL_DEC) + cos(SOL_LAT) * cos(SOL_DEC) * cos(a)
        local dia = if hh >= 7.5 and hh <= 17.8 then 1.0 elseif hh >= 5.8 and hh < 7.5 then (hh - 5.8) / 1.7
            elseif hh > 17.8 and hh <= 19.8 then 1 - (hh - 17.8) / 2 else 0
        -- sol atras do tornado: silhueta escura; sol nas suas costas: um pouco mais claro
        local contra = (cos(math.atan2(dx, dy) - math.atan2(sol.x, sol.y)) + 1) / 2
        cena.contra = contra
        local cinza = lerp(0.52, lerp(0.74, 0.46, contra), 0.35 + 0.65 * dia)
        return cinza * lerp(0.55, 1.0, dia), dia
    end
    -- O jogo clareia a fumaca toda conforme o ceu que a CAMERA tem em cima (medido em 26/12/2026: o mesmo tornado e escuro para quem
    -- esta embaixo da nuvem e varias vezes mais claro, meio bege, para quem esta fora dela, com o sol de qualquer lado). Aqui ela volta
    -- ao tom da base da nuvem: devolve o ganho e quanto tirar do amarelo do sol.
    local LUZ = { sol = 16, sobra = 0.08 } -- quantas vezes o ceu aberto clareia a fumaca; quanto desse claro continua
    V.luz = LUZ
    local ABERTO = { overcast = 0.5, drizzle = 0.4, rain = 0.3, thunder = 0.15, hail = 0.15, hurricane = 0.1, fog = 0.5, misty = 0.8 } -- ceu fechado
    local function acertar_luz(cx: number, cy: number): (number, number, number)
        local q = ABERTO[ctx.clima.tela] or 1
        if nv.m ~= nil then
            local d = sqrt((cx - nv.x) ^ 2 + (cy - nv.y) ^ 2) / (nv.m.r + 400) -- 0 = bem no meio da nuvem, 1 = ja fora dela
            q *= lerp(1, suave((d - 0.35) / 0.6), clamp(nv.dens, 0, 1))
        end
        local kt = LUZ.sol * lerp(0.35, 1, clamp(sol.z * 2.5, 0, 1)) * q
        return (1 + LUZ.sobra * kt) / (1 + kt), kt / (1 + kt), q
    end
    -- a fumaca recebe a luz do lugar: embaixo da nuvem fica quase preta, por isso os numeros passam de 1.
    -- topo, corda = em cima do tom do funil; o resto = em cima do cinza (ou da cor do chao, na poeira)
    local COR = { funil = 4.4, tromba = 5.6, topo = 0.55, corda = 1.5, parede = 0.24, poeira = 3.2, agua = 4.6, alfa = 0.9, veu = 0.65, fita = 1.4 }
    V.cor = COR
    local SOLO = {
        r = { 0.41, 0.36, 0.30 }, p = { 0.34, 0.33, 0.28 }, m = { 0.36, 0.33, 0.28 }, u = { 0.41, 0.39, 0.37 },
        c = { 0.45, 0.44, 0.43 }, b = { 0.80, 0.86, 0.90 }, ["~"] = { 0.80, 0.86, 0.90 },
    }

    -- ------------------------------------------------------------------ altura do chao embaixo do tornado
    local bz, bn = buffer.create(16), buffer.create(16)
    local solo = { z = 0.0, prox = 0.0, tem = false }
    local function altura_do_chao(x: number, y: number, d: number): number
        if agora() >= solo.prox then
            solo.prox = agora() + 0.4
            local alvo: number? = nil
            local c = chao.em(x, y)
            if d < 1100 then
                for _, zt in ipairs({ pos.z + 30, pos.z + 120 }) do
                    local ok, r = nat("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "v3,buf,buf->b", x, y, zt, bz, bn)
                    if ok and r == true then
                        alvo = buffer.readf32(bz, 0)
                        break
                    end
                end
            end
            if alvo == nil then alvo = if c == "~" or c == "b" then 0.0 elseif c == "m" then max(pos.z, 25) else min(max(pos.z, 1), 14) end
            solo.alvo = alvo
            if not solo.tem then solo.z, solo.tem = alvo, true end
        end
        return solo.z
    end

    -- ------------------------------------------------------------------ montar e desmontar
    local function escolher_modo(): boolean
        if V.modo == "ancora" or V.modo == "lugar" then
            if V.modo == "ancora" and anc.estado ~= "pronta" then
                -- a ancora sumiu: o que estava preso nela morreu junto
                for _, e in ipairs(em) do e.h = nil end
                if anc.falhas >= 3 then V.modo = "lugar"; log("tornado: efeitos renovados no lugar") end
                return V.modo == "lugar"
            end
            return true
        end
        if V.modo == "desenho" then return false end
        if anc.estado == "pronta" then
            V.modo = "ancora"
        elseif anc.falhas >= 3 then
            V.modo = "lugar"
        else
            return false
        end
        log("tornado: modo " .. V.modo)
        return true
    end
    local function tirar_todos(ja: boolean?)
        for _, e in ipairs(em) do
            fechar(e.h, ja)
            e.h = nil
        end
        table.clear(em)
        cena = nil
    end

    -- um passo da tempestade giratoria. t = {
    --   x, y (ponto no chao), topo_x, topo_y (onde o funil encontra a nuvem), dist,
    --   parede 0..1, desce 0..1, R raio no chao (m), forma, corda 0..1, poeira 0..1, vento m/s,
    --   dir_x, dir_y (para onde a tempestade anda), anda (m/s), envolto, multi, fraco (tromba-d'agua) }
    local ordem = 0
    function V.cena(dt: number, t: any)
        cuidar_ancora()
        if not escolher_modo() then return end
        local alt_base = V.base
        local zc = altura_do_chao(t.x, t.y, t.dist)
        solo.z += clamp((solo.alvo or zc) - solo.z, -25 * dt, 25 * dt)
        zc = solo.z
        local H_ = max(alt_base - zc, 180)

        -- monta: nuvem-parede sempre; corpo e poeira quando o funil comeca a descer
        if cena == nil then
            cena = { t0 = agora(), corpo = false, giro_p = rand() * TAU }
            -- o abaixamento largo da base de onde o funil nasce, com a mesma fumaca da boca dele: 4 no meio e 8 em volta. A tromba-d'agua de tempo
            -- bom nao tem. (Com vapor em tufos, separados num anel ou juntos no meio, viravam bolas no ceu: o usuario viu em 26/12/2026)
            for i = 1, if t.fraco then 0 else 12 do
                table.insert(em, { papel = "parede", f = FX.vapor, ang = i * TAU / (if i <= 4 then 4 else 8), k = 0.9 + rand() * 0.2, meio = i <= 4,
                    lim = 0.08 + 0.84 * ((i * 0.618034) % 1), fase = rand() * TAU, w = 1.4 + rand() * 0.5 })
            end
        end
        if t.desce > 0 and not cena.corpo then
            cena.corpo, cena.R, cena.forma = true, max(t.R, 6), if t.fraco then "tromba" else t.forma
            local corpo = if t.fraco then montar_tromba(H_) else montar_corpo(cena.R, H_, cena.forma, t.anda or 8)
            cena.du = 1.5 / #corpo
            for _, e in ipairs(corpo) do table.insert(em, e) end
            local nk = if t.fraco then 8 else clamp(floor(6 + t.R / 40), 6, 13)
            for i = 1, nk do -- um em cada tres sobe pela saia do funil; os outros ficam rente ao chao
                table.insert(em, { papel = "poeira", f = if t.fraco then FX.borrifo else FX.vapor, ang = i * TAU / nk + rand() * 0.5, k = 0.8 + rand() * 0.4, alto = i % 3 == 0,
                    lim = if t.fraco then nil elseif i % 2 == 0 then 0.5 else 9 }) -- na sombra da nuvem, metade da terra levantada fica escura
            end
            if not t.fraco then
                for i = 1, 2 do table.insert(em, { papel = "entulho", f = FX.entulho, ang = i * math.pi, k = 1 }) end
            end
            log(string.format("tornado na tela: forma %s, raio %.0f m, base %.0f m, chao %.0f m, %d emissores (%s)", t.forma, t.R, alt_base, zc, #em, V.modo))
        elseif t.desce <= 0 and cena.corpo and t.acabou then
            for i = #em, 1, -1 do
                local e = em[i]
                if e.papel == "corpo" or e.papel == "tubo" or e.papel == "poeira" or e.papel == "entulho" then
                    fechar(e.h)
                    table.remove(em, i)
                end
            end
            cena.corpo = false
        end

        -- cor da nuvem conforme o sol e a hora (refeita a cada meio segundo)
        if agora() >= (cena.prox_cor or 0) then
            cena.prox_cor = agora() + 0.5
            local okc, cx, cy = nat("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
            if not okc or type(cx) ~= "number" then cx, cy = pos.x, pos.y end
            cena.cinza, cena.dia = luz(t.x - cx, t.y - cy)
            cena.lg, cena.lw, cena.fora = acertar_luz(cx, cy)
            local c = chao.em(t.x, t.y)
            cena.solo = (SOLO :: any)[c] or SOLO.r
            cena.agua = c == "~" or c == "b"
        end
        local cinza, cs = cena.cinza * (if t.fraco then COR.tromba else COR.funil), cena.solo
        local ks = if cena.agua then COR.agua else COR.poeira

        local lx, ly = t.topo_x - t.x, t.topo_y - t.y
        local ll = max(sqrt(lx * lx + ly * ly), 1)
        local px, py = -ly / ll, lx / ll                  -- para o lado do eixo
        local tempo = agora() - cena.t0
        local ponta = 1 - t.desce                          -- altura (0..1) da ponta do funil
        local fila_unica = suave(t.corda * 1.7)            -- 0 = aneis do funil, 1 = corda
        local fino = 1 - 0.84 * suave(t.corda * 1.4)       -- a corda afina o funil inteiro
        local ondas = (0.010 + 0.10 * t.corda + (if t.fraco then 0.022 else 0)) * H_ -- a tromba-d'agua e mais sinuosa
        local dobra = lerp(1.25, 2.3, suave(t.corda * 1.4)) -- a corda sobe reta e dobra la em cima
        local vt = max(t.vento, 15)
        local anda = t.anda or 8
        cena.giro_p += dt * 0.085                          -- a nuvem-parede da uma volta em ~75 s
        cena.giro_m = ((cena.giro_m or 0) + dt * clamp(vt / max(t.R * 1.2, 20), 0.15, 1.2)) % TAU -- os vortices menores giram juntos
        local rw = clamp(raio_em(1, max(t.R, 20), "cone") * 2, 290, 700) -- raio da nuvem-parede
        -- tom da tromba-d'agua: clara vista de fora com o sol de frente; embaixo da nuvem a luz e pouca e o vapor pede mais cor; contra a luz, cinza
        local kt = COR.fita * lerp(1.85, 1, cena.fora) * (1 - 0.3 * cena.contra)
        local novos = 0
        ordem = (ordem + 1) % 6
        -- com muita fumaca em cena, metade muda de lugar num quadro e metade no outro
        local passo = if #em > 56 then 2 else 1
        local dtp = dt * passo

        for i = 1 + ordem % passo, #em, passo do
            local e = em[i]
            local x, y, z, esc, alfa, vida, cr, cg, cb = 0.0, 0.0, 0.0, 1.0, 1.0, 0.3, cinza, cinza, cinza
            local rumo = 0.0
            local lg, lw = cena.lg, cena.lw
            if e.papel == "corpo" then
                local fila = max(fila_unica, clamp(ponta * 2.5, 0, 1))
                local u = clamp(lerp(e.u, e.u2, fila) + lerp(e.du, cena.du, fila) * sin(tempo * e.w + e.fase), 0, 1)
                if ponta > 0.001 then u = lerp(ponta, 1, u) end -- descendo (ou subindo no fim): estica da nuvem ate a ponta, que e fina
                local boca = suave((u - 0.76) / 0.24) * (1 - fila_unica) -- la em cima ele se abre e se desfaz dentro da base, sem corte
                local r = raio_em(u, max(t.R, 5), cena.forma) * fino * (1 + 0.5 * boca)
                if ponta > 0.001 then r *= lerp(1, clamp((u - ponta) / 0.38, 0.03, 1) ^ 0.65, min(ponta * 5, 1)) end
                local fr = e.fr * (1 - fila_unica)
                alfa = COR.alfa * (1 - 0.35 * suave((u - 0.8) / 0.2)) * (1 - 0.6 * boca) * lerp(0.7, 1, clamp((r - 9) / 30, 0, 1))
                -- no fim a corda se parte: some primeiro perto do chao
                if t.corda > 0.7 then alfa *= clamp(1 - (t.corda - 0.7) / 0.3 * (1.35 - u), 0, 1) end
                e.ang += dtp * clamp(vt / max(r, 12), 0.12, 2.4)
                local a, menor = e.ang, 1.0
                if t.multi and u < 0.3 and e.k > 1 then -- varios vortices: "dedos" girando em volta do pe
                    local m = clamp((0.3 - u) / 0.14, 0, 1) * (1 - fila_unica)
                    if m > 0.4 then a = cena.giro_m + e.i * TAU / e.k + u * 3 end
                    fr, menor = lerp(fr, 0.92, m), 1 - 0.45 * m
                end
                local curva = u ^ dobra
                local onda = sin(u * 5.2 - tempo * 0.35) * ondas * u * (1.4 - u) + sin(u * 9.1 + tempo * 0.22) * ondas * 0.35 * u
                x = t.x + lx * curva + px * onda + cos(a) * fr * r
                y = t.y + ly * curva + py * onda + sin(a) * fr * r
                z = zc + u * H_ - 3
                vida = vida_de(r, anda)
                esc = clamp(max(2 * r * (1 - fr) / larg_de(vida) * menor, 1.2 + 0.9 * fila_unica), 0.5, 16)
                z = min(z, alt_base - 0.27 * esc * larg_de(vida) + 8) -- la em cima entra na base sem aparecer por cima dela
                -- andar de uma fumaca so (funil fino e corda): vizinhos olham quase para o mesmo lado, senao a borda fica serrilhada
                rumo = if e.k == 1 or fila_unica > 0.4 then tempo * 0.9 + u * 7 else a + math.pi + 0.4
                -- em cima da cor da base da nuvem; embaixo misturado com a terra que ele levanta; a corda e mais clara
                local tom = lerp(1, COR.topo, suave((u - 0.5) / 0.5)) * lerp(1, COR.corda, fila_unica)
                local s = clamp(1 - u / 0.22, 0, 1) * t.poeira * (if cena.agua then 0.35 else 0.7)
                cr = lerp(cinza * tom * 0.98, cs[1] * ks, s)
                cg = lerp(cinza * tom * 0.99, cs[2] * ks, s)
                cb = lerp(cinza * tom * 1.02, cs[3] * ks, s)
                if t.envolto then alfa *= 0.7 end
            elseif e.papel == "tubo" then
                e.fase = (e.fase + dtp * e.w * lerp(0.4, 1, clamp(e.esc / 9, 0, 1))) % TAU -- tubo fino corre mais devagar, senao sai pontilhado
                local u = clamp(e.u + e.du * sin(e.fase), 0, 1)
                if ponta > 0.001 then u = lerp(ponta, 1, u) end
                local r = raio_em(u, max(t.R, 5), "tromba") * fino
                if ponta > 0.001 then r *= lerp(1, clamp((u - ponta) / 0.38, 0.05, 1) ^ 0.65, min(ponta * 5, 1)) end
                local curva = u ^ dobra
                local onda = sin(u * 5.2 - tempo * 0.35) * ondas * u * (1.4 - u) + sin(u * 9.1 + tempo * 0.22) * ondas * 0.35 * u
                x = t.x + lx * curva + px * onda
                y = t.y + ly * curva + py * onda
                z = zc + u * H_ - 1
                esc = clamp(2 * r / 2.2, 2.4, 40)
                alfa = COR.veu * lerp(0.7, 1, cena.fora) * (1 - suave((u - 0.68) / 0.28)) -- la em cima se desfaz dentro da base
                if t.corda > 0.7 then alfa *= clamp(1 - (t.corda - 0.7) / 0.3 * (1.35 - u), 0, 1) end
                -- e escurece junto com ela. Embaixo da nuvem a base e quase preta: sem isto sobrava um risco claro onde o tubo entra (visto em 26/12/2026)
                local tom = kt * lerp(1, lerp(0.24, 0.6, cena.fora), suave((u - 0.5) / 0.4))
                cr, cg, cb = tom * lerp(0.90, 0.93, cena.fora), tom * 0.97, tom * lerp(1.27, 1.14, cena.fora) -- na sombra da nuvem, cinza-azulado
                lg, lw = 1, 0
            elseif e.papel == "parede" then
                -- cada uma varre o seu pedaco do disco, passando da vizinha, e o disco inteiro gira devagar
                e.fase = (e.fase + dtp * e.w) % TAU
                local a = e.ang + cena.giro_p + (if e.meio then 0.8 else 0.5) * sin(e.fase)
                local d = rw * ((if e.meio then 0.25 else 0.6) + 0.12 * sin(e.fase * 0.7 + e.ang * 3))
                x, y = t.topo_x + cos(a) * d, t.topo_y + sin(a) * d
                vida = 0.9
                esc = clamp(rw * 0.62 * e.k / larg_de(vida), 3, 16)
                z = alt_base - 0.27 * esc * larg_de(vida) + 8 - (if e.meio then 0.14 else 0.03) * rw * t.parede
                rumo = a + math.pi + 0.4
                alfa = clamp(t.parede * 1.3, 0, 1) * COR.parede
                cr, cg, cb = cinza * COR.topo * 0.98, cinza * COR.topo * 0.99, cinza * COR.topo * 1.02
            elseif e.papel == "poeira" then -- terra (ou agua) levantada girando em volta do pe
                local r = max(raio_em(0, max(t.R, 8), cena.forma) * fino, 6)
                e.ang += dtp * clamp(vt / max(r * 1.3, 10), 0.15, 2.6)
                local d = r * ((if cena.agua then 1.0 else 1.3) + 0.25 * sin(tempo * 0.7 + e.k * 9)) + 6
                if e.alto then d *= 0.8 end
                x, y = t.x + cos(e.ang) * d, t.y + sin(e.ang) * d
                z = zc - 2 + (if e.alto and not t.fraco then min(r * 0.55, 95) * e.k + 14 else 0)
                vida = clamp(vida_de(r, anda) * 1.4, 0.3, 0.9)
                esc = clamp((r * (if cena.agua then 0.55 else 0.9) + 13) / larg_de(vida), 1.2, 14) * e.k * (0.5 + 0.5 * t.poeira)
                rumo = e.ang + math.pi
                alfa = clamp(t.poeira * 1.1, 0, 0.8) * (1 - 0.6 * t.corda)
                cr, cg, cb = cs[1] * ks, cs[2] * ks, cs[3] * ks
                lw = 0
                if t.fraco then -- so um anel baixo, umas duas vezes e meia mais largo que o tubo: borrifo na agua, areia na praia
                    d = r * (1.45 + 0.15 * sin(tempo * 0.7 + e.k * 9)) + 5
                    x, y, z = t.x + cos(e.ang) * d, t.y + sin(e.ang) * d, zc - 1
                    esc = clamp((r * 0.9 + 5) / 3.3, 2, 12) * e.k * (0.5 + 0.5 * t.poeira)
                    alfa = clamp(t.poeira * 1.1, 0, 1) * 0.5 * (1 - 0.6 * t.corda)
                    if cena.agua then cr, cg, cb = kt * 1.05, kt * 1.12, kt * 1.2 else cr, cg, cb = cs[1] * kt * 1.6, cs[2] * kt * 1.6, cs[3] * kt * 1.6 end
                    lg = 1
                end
            else -- galhos e folhas girando: so de perto e em terra
                local r = max(raio_em(0, max(t.R, 8), cena.forma) * fino, 6)
                e.ang += dtp * 0.5
                x, y = t.x + cos(e.ang) * r * 0.5, t.y + sin(e.ang) * r * 0.5
                z = zc
                esc = clamp(r / 9, 1.5, 9)
                alfa = if t.dist < 1200 and not cena.agua and t.poeira > 0.3 and t.corda < 0.7 then 1 else 0
                cr, cg, cb = 1, 1, 1
                lg, lw = 1, 0
            end
            cr, cg, cb = cr * lg * (1 - 0.03 * lw), cg * lg * (1 - 0.02 * lw), cb * lg * (1 + 0.04 * lw)
            -- clara ou escura? No tornado, a escura: a clara fica bege, solta da base (comparado no jogo de manha a tarde, de baixo e de
            -- fora da nuvem). A tromba-d'agua de tempo bom e clara; contra a luz, escura. Da terra levantada, metade e escura
            local quer = e.f
            local liso = esc -- cada fumaca tem uma largura no tamanho 1 (medido); k iguala as outras a clara
            if e.lim then
                local w = V.tom or (if e.papel == "poeira" and cena.agua then 0 elseif t.fraco then cena.contra else 1)
                if suave((w - 0.2) / 0.6) + (if e.fx == FX.escura then 0.05 else -0.05) > (if t.fraco then 0.5 else e.lim) then quer = FX.escura end
            end
            if e.h == nil then e.fx = quer end

            if e.h and quer ~= e.fx and novos < 1 and agora() >= (cena.troca or 0) and V.modo ~= "lugar" then
                -- troca de fumaca: nasce a nova no mesmo lugar e a velha para de soltar
                novos += 1
                cena.troca = agora() + 0.1
                esc = liso * (quer.k or 1)
                local novo = abrir(quer, x, y, z, esc, false, rumo, vida)
                if novo then
                    fechar(e.h)
                    e.h, e.fx, e.nasceu, e.esc, e.vida, e.alfa, e.cr = novo, quer, agora(), esc, vida, -1, -1
                end
            end
            esc = liso * (e.fx.k or 1)
            if e.h == nil then
                -- abre no maximo 2 por quadro; tenta de novo em 3 s se o jogo recusar
                if alfa > 0.03 and novos < 2 and agora() >= (e.tentar or 0) and t.dist < 5500 then
                    novos += 1
                    e.h = abrir(e.fx, x, y, z, esc, false, rumo, vida)
                    e.tentar = agora() + 3
                    e.nasceu, e.esc, e.vida, e.alfa, e.cr = agora() + rand() * 0.6, esc, vida, -1, -1
                    if e.h == nil and V.abertos == 0 and V.recusados >= 14 and t.dist < 3500 then
                        V.modo = "desenho"
                        log("tornado: o jogo nao abriu nenhum efeito; usando o desenho na tela")
                        tirar_todos(true)
                        return
                    end
                end
            elseif alfa <= 0.01 and (e.papel ~= "corpo" or t.corda > 0.5) then
                fechar(e.h)
                e.h = nil
                e.tentar = agora() + 1.5
            elseif V.modo == "lugar" then
                -- sem ancora: cada emissor fica ~2,5 s parado e nasce outro no lugar novo
                if agora() - e.nasceu > 2.5 and novos < 2 then
                    novos += 1
                    e.fx = quer
                    esc = liso * (quer.k or 1)
                    local novo = abrir(quer, x, y, z, esc, false, rumo, vida)
                    if novo then
                        fechar(e.h)
                        e.h, e.nasceu, e.esc, e.vida, e.alfa, e.cr = novo, agora(), esc, vida, -1, -1
                    else
                        e.nasceu = agora() - 1.5
                    end
                end
            else
                local dx, dy = x - anc.x, y - anc.y
                nat("GRAPHICS::SET_PARTICLE_FX_LOOPED_OFFSETS", "i32,v3,v3->", e.h, dx * anc.c + dy * anc.s, dy * anc.c - dx * anc.s, z - anc.z, 0, 0, (rumo - anc.giro) % TAU)
            end
            -- tamanho, transparencia e cor mudam devagar: um sexto dos emissores por quadro
            if e.h and ((i - 1) % 6 == ordem or e.alfa == -1) then
                if abs(esc - e.esc) > e.esc * 0.03 then
                    e.esc = esc
                    nat("GRAPHICS::SET_PARTICLE_FX_LOOPED_SCALE", "i32,f32->", e.h, esc)
                end
                if e.f == FX.vapor and abs(vida - e.vida) > 0.07 then
                    e.vida = vida
                    nat("GRAPHICS::SET_PARTICLE_FX_LOOPED_EVOLUTION", "i32,u32,f32,b->", e.h, H("lifetime"), vida, false)
                end
                if abs(alfa - e.alfa) > 0.02 then
                    e.alfa = alfa
                    nat("GRAPHICS::SET_PARTICLE_FX_LOOPED_ALPHA", "i32,f32->", e.h, alfa)
                end
                if abs(cr - e.cr) + abs(cg - (e.cg or 9)) + abs(cb - (e.cb or 9)) > 0.03 then
                    e.cr, e.cg, e.cb = cr, cg, cb
                    nat("GRAPHICS::SET_PARTICLE_FX_LOOPED_COLOUR", "i32,f32,f32,f32,b->", e.h, cr, cg, cb, false)
                end
                -- o jogo tirou este efeito (longe demais, limite dele): abre outro
                if agora() >= (e.conferir or 0) then
                    e.conferir = agora() + 4 + rand() * 2
                    local ok, vivo = nat("GRAPHICS::DOES_PARTICLE_FX_LOOPED_EXIST", "i32->b", e.h)
                    if ok and vivo == false then e.h = nil end
                end
            end
        end
        V.emissores = #em
    end
    -- a tempestade acabou: os efeitos param de soltar vapor e o resto se desfaz sozinho
    function V.desfazer()
        if cena ~= nil then
            tirar_todos(false)
            log(string.format("tornado saiu da tela (%d efeitos abertos, %d recusados)", V.abertos, V.recusados))
        end
        V.abertos, V.recusados = 0, 0
        V.limite = 110
        if V.modo == "desenho" then V.modo = "" end -- na proxima tempestade tenta de novo
        solo.tem = false
    end

    -- ------------------------------------------------------------------ perto de voce: vento com folhas e po
    local perto: any = { h = nil, po = nil, neb = nil, x = 0.0, y = 0.0, prox = 0.0 }
    local function calar_perto()
        fechar(perto.h); fechar(perto.po); fechar(perto.neb)
        perto.h, perto.po, perto.neb = nil, nil, nil
    end
    -- vento = m/s no lugar do jogador; ux, uy = para onde ele sopra; dentro = 0..1 (dentro do funil)
    function V.vento_perto(vento: number, ux: number, uy: number, dentro: number)
        if vento < 17 or not CFG.visual_tornado then
            if perto.h or perto.po or perto.neb then calar_perto() end
            return
        end
        local dx, dy = pos.x - perto.x, pos.y - perto.y
        if agora() < perto.prox and dx * dx + dy * dy < 18 * 18 then return end
        perto.prox, perto.x, perto.y = agora() + 5, pos.x, pos.y
        local c = chao.em(pos.x, pos.y)
        local f = if c == "u" or c == "c" then FX.vento_u elseif c == "p" then FX.vento_p elseif c == "m" then FX.vento_m else FX.vento_r
        local x, y = pos.x - ux * 7, pos.y - uy * 7 -- nasce contra o vento e passa por voce
        local a, b, n = perto.h, perto.po, perto.neb
        perto.h = abrir(f, x, y, pos.z, 1.0 + clamp((vento - 17) / 40, 0, 1), true)
        perto.po = if c ~= "~" and c ~= "b" then abrir(FX.po, x, y, pos.z - 0.8, 2.0 + clamp(vento / 25, 0, 3), true) else nil
        perto.neb = if dentro > 0.15 then abrir(FX.neblina, pos.x, pos.y, pos.z, 6 + 14 * dentro, true) else nil
        fechar(a); fechar(b); fechar(n)
    end

    -- ------------------------------------------------------------------ destrocos de verdade no ar
    local PECAS = {
        geral = { "vfx_broken_branch_01", "vfx_broken_branch_02", "prop_am_palm_frond_01a", "prop_am_box_cardboard_05a", "prop_am_plywood_01a", "vfx_broken_banana_leaf_01" },
        casa = { "prop_am_plywood_01a", "prop_am_roof_tiles_01a", "vfx_shingle_01a", "prop_am_drywall_sheet_01a", "prop_am_wood_plank_01b", "prop_am_roof_3tab_shingle_01a",
            "prop_am_insulation_roll_01a", "prop_am_fencetech_picket_02_2m", "prop_am_mailbox_res_01a", "prop_am_bbq_01a", "vfx_broken_branch_01", "prop_am_palm_frond_01a" },
        forte = { "prop_am_log_01a", "prop_am_wood_planks_01a", "prop_am_plywood_01a", "prop_am_roof_tiles_01c", "prop_am_dumpster_02a", "prop_am_wood_plank_01b" },
    }
    V.PECAS = PECAS
    local ar: { any } = {}
    local ar_max, ar_prox = 0, 0.0
    -- quantas pecas voando em volta do funil (so perto: de longe nao se ve)
    function V.destrocos(dt: number, t: any, ef: number)
        ar_max = if t.dist < 900 and t.poeira > 0.4 and t.corda < 0.6 then min(5 + ef * 2, 14) else 0
        if ar_max > #ar and agora() >= ar_prox and #fila < 3 and not (cena and cena.agua) then -- da agua ele nao tira telha nem placa
            ar_prox = agora() + 0.35
            local c = chao.em(t.x, t.y)
            local l = if ef >= 3 and rand() < 0.4 then PECAS.forte elseif c == "u" or c == "c" then PECAS.casa else PECAS.geral
            local nome = l[rand(1, #l)]
            V.objeto(nome, pos.x + rand() * 6 - 3, pos.y + rand() * 6 - 3, pos.z + 62 + rand() * 6, function(h)
                if not h then return end
                nat("ENTITY::SET_ENTITY_LOD_DIST", "h,i32->", h, 900)
                table.insert(ar, { h = h, nome = nome, ang = rand() * TAU, r = 0.7 + rand() * 0.9, z = 4 + rand() * 30, vz = 3 + rand() * 9,
                    g1 = rand() * 6, g2 = rand() * 6, v1 = 1 + rand() * 4, v2 = 1 + rand() * 4, ate = agora() + 14 + rand() * 40 })
            end, true)
        end
        if #ar == 0 then return end
        local r0 = max(t.R, 12)
        for i = #ar, 1, -1 do
            local p = ar[i]
            p.ang += dt * clamp(max(t.vento, 20) * 0.7 / (r0 * p.r), 0.2, 2.2)
            p.z += p.vz * dt
            if p.z > 40 + 45 * (ef + 1) then p.vz = -abs(p.vz) * 1.3 elseif p.z < 3 then p.vz = abs(p.vz); p.r = 0.7 + rand() * 0.9 end
            p.g1 += p.v1 * dt
            p.g2 += p.v2 * dt
            local d = r0 * p.r * (1 + p.z / 260)
            local x, y, z = t.x + cos(p.ang) * d, t.y + sin(p.ang) * d, solo.z + p.z
            mover(p.h, x, y, z)
            nat("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", p.h, p.g1 % TAU, 0, p.g2 % TAU, 2, false)
            if #ar > ar_max or t.corda > 0.6 or agora() > p.ate then
                -- o vento larga a peca: ela sai voando de lado, cai de verdade e fica no chao
                table.remove(ar, i)
                local v = max(t.vento, 20) * 0.45
                V.largar(p.h, p.nome, x, y, z, -sin(p.ang) * v, cos(p.ang) * v)
            end
        end
    end

    -- ------------------------------------------------------------------ destrocos que ficam no chao
    -- soltos = { { id, h, nome, x, y, z, em } }; a equipe de limpeza recolhe (V.recolher)
    local prox_id = 0
    function V.largar(h: string, nome: string, x: number, y: number, z: number, vx: number, vy: number)
        local dx, dy = x - pos.x, y - pos.y
        if dx * dx + dy * dy > 420 * 420 or #V.soltos >= 44 then -- longe o chao do jogo nem existe: a peca cairia para sempre
            apagar(h)
            return
        end
        nat("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, true, true, false)
        nat("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, false)
        nat("ENTITY::SET_ENTITY_DYNAMIC", "h,b->", h, true)
        nat("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", h, vx, vy, -2)
        nat("ENTITY::SET_ENTITY_LOD_DIST", "h,i32->", h, 220)
        prox_id += 1
        table.insert(V.soltos, { id = prox_id, h = h, nome = nome, x = x, y = y, z = z, em = agora(), parar = agora() + 8 })
    end
    function V.deixar(h: string, nome: string, x: number, y: number, z: number, giro: number)
        local alvo = z
        local ok, r = nat("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "v3,buf,buf->b", x, y, z + 25, bz, bn)
        if ok and r == true then alvo = buffer.readf32(bz, 0) end
        if chao.agua(x, y) or #V.soltos >= 44 then
            apagar(h)
            return
        end
        nat("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", h, 0, 0, giro % TAU, 2, false)
        mover(h, x, y, alvo + 0.12)
        nat("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", h, false, false)
        nat("ENTITY::SET_ENTITY_LOD_DIST", "h,i32->", h, 220)
        nat("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, true, true, false)
        prox_id += 1
        table.insert(V.soltos, { id = prox_id, h = h, nome = nome, x = x, y = y, z = alvo, em = agora() })
    end
    -- espalha um monte de entulho num lugar por onde o tornado passou
    function V.espalhar(lista: { string }, x: number, y: number, z: number)
        if #V.soltos + #fila >= 40 then return end
        local nome = lista[rand(1, #lista)]
        V.objeto(nome, pos.x + rand() * 8 - 4, pos.y + rand() * 8 - 4, pos.z + 58 + rand() * 6, function(h)
            if h then V.deixar(h, nome, x, y, z, rand() * TAU) end
        end)
    end
    local sumindo: { any } = {} -- pecas que a equipe recolheu: somem em 0,8 s
    function V.recolher(id: number): boolean
        for i, s in ipairs(V.soltos) do
            if s.id == id then
                table.remove(V.soltos, i)
                table.insert(sumindo, { h = s.h, ate = agora() + 0.8 })
                return true
            end
        end
        return false
    end
    local function passo_sumir()
        for i = #sumindo, 1, -1 do
            local s = sumindo[i]
            local k = (s.ate - agora()) / 0.8
            if k <= 0 then
                table.remove(sumindo, i)
                apagar(s.h)
            else
                nat("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", s.h, math.floor(255 * k), false)
            end
        end
    end
    local prox_varrer = 0.0
    local function varrer_soltos()
        if agora() < prox_varrer then return end
        prox_varrer = agora() + 5
        for i = #V.soltos, 1, -1 do
            local s = V.soltos[i]
            if s.parar and agora() >= s.parar then -- ja parou de rolar: guarda onde ficou
                s.parar = nil
                local ok, x, y, z = nat("ENTITY::GET_ENTITY_COORDS", "h,b->v3", s.h, true)
                if ok and type(x) == "number" then
                    s.x, s.y, s.z = x, y, z
                    if z < pos.z - 60 then s.em = -1e9 end -- atravessou o chao: tira
                end
            end
            local dx, dy = s.x - pos.x, s.y - pos.y
            -- longe de voce ninguem ve: a prefeitura limpou
            if dx * dx + dy * dy > 700 * 700 or agora() - s.em > 2400 or not existe(s.h) then
                apagar(s.h)
                table.remove(V.soltos, i)
            end
        end
    end

    -- ------------------------------------------------------------------ transformador explodindo
    local flash: any = nil
    function V.transformador(x: number, y: number, z: number, d: number)
        flash = { x = x, y = y, z = z + 7, ate = agora() + 0.18 + rand() * 0.35, forca = 1, f2 = rand() < 0.5 }
        if d < 600 then
            nat("GRAPHICS::USE_PARTICLE_FX_ASSET", "u32->", H("exp_core"))
            nat("GRAPHICS::_TRIGGER_PARTICLE_FX_NON_LOOPED_AT_COORD", "u32,v3,v3,f32,b,b,b,b,i32->i32", H("sp_exp_sparks_med"), x, y, z + 7, 0, 0, 0, 1.6,
                false, false, false, false, 0)
        end
    end
    local function passo_flash()
        if flash == nil then return end
        if agora() > flash.ate then
            if flash.f2 then
                flash.f2, flash.ate = false, agora() + 0.12 + rand() * 0.2 -- pisca duas vezes
            else
                flash = nil
                return
            end
        end
        local k = 0.6 + rand() * 0.4
        nat("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", flash.x, flash.y, flash.z, floor(110 * k), floor(235 * k), floor(255 * k), 190.0, 40.0 * k)
    end

    -- ------------------------------------------------------------------ passo geral e FPS
    -- se o quadro ficar pesado com o tornado na tela, usa menos emissores no proximo
    local q = { media = 0.0, antes = 0.0, prox = 0.0, vezes = 0 }
    function V.passo(dt: number)
        passo_objetos()
        varrer_soltos()
        if #sumindo > 0 then passo_sumir() end
        passo_flash()
        q.media += (min(dt, 0.2) - q.media) * min(dt / 3, 1)
        if cena == nil then
            q.antes, q.prox = q.media, agora() + 12
        elseif cena.corpo and agora() >= q.prox then
            q.prox = agora() + 6
            -- so quando o jogo quase para, e por 12 s seguidos (um engasgo ao carregar o mapa nao conta)
            q.vezes = if q.antes > 0 and q.media > q.antes * 1.7 and q.media > 0.045 then q.vezes + 1 else 0
            if q.vezes >= 2 and V.limite > 64 then
                q.vezes = 0
                V.limite = max(64, floor(V.limite * 0.8))
                -- fecha um a cada quatro do corpo agora mesmo
                local n = 0
                for i = #em, 1, -1 do
                    if em[i].papel == "corpo" then
                        n += 1
                        if n % 4 == 0 then
                            fechar(em[i].h)
                            table.remove(em, i)
                        end
                    end
                end
                log(string.format("tornado: %.0f ms por quadro (antes %.0f): menos emissores (limite %d)", q.media * 1000, q.antes * 1000, V.limite))
            end
        end
    end
    -- a ancora e as pecas prontas somem quando nao ha tempestade
    function V.guardar()
        if #fila > 0 then table.clear(fila) end
        for i = #ar, 1, -1 do
            apagar(ar[i].h)
            ar[i] = nil
        end
        calar_perto()
        if anc.h then
            apagar(anc.h)
            anc.h = nil
        end
        anc.estado, anc.falhas = "nada", 0
        if V.modo ~= "desenho" then V.modo = "" end
    end
    function V.limpar()
        tirar_todos(true)
        V.guardar()
        for _, s in ipairs(V.soltos) do apagar(s.h) end
        table.clear(V.soltos)
        for h in pairs(table.clone(meus)) do apagar(h) end
        for nome in pairs(table.clone(presas)) do soltar(nome) end
        nv.dens = 0
    end
    function V.resumo(): string
        return string.format("modo %s, %d emissores, base %.0f m (jogo %.0f), nuvem-mae %.2f, %d pecas no ar, %d no chao, luz %s", if V.modo == "" then "-" else V.modo,
            #em, V.base, V.base_lida, nv.dens, #ar, #V.soltos, V.dizer())
    end
    function V.montado(): boolean return cena ~= nil end
    -- para os testes no jogo: quanto ceu aberto, contra a luz e quantas fumacas estao escuras
    function V.dizer(): string
        if cena == nil or cena.fora == nil then return "-" end
        local n, k = 0, 0
        for _, e in ipairs(em) do if e.lim then n += 1; if e.fx == FX.escura then k += 1 end end end
        return string.format("fora %.2f contra %.2f escuras %d/%d", cena.fora, cena.contra or -1, k, n)
    end
    V._em, V._anc = em, anc -- para a bancada de testes
    return V
end
