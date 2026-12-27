-- Leonida Viva: carro que da problema (24/12/2026). Script proprio.
--  * Pneu fura rodando (mais na terra, em cima de destroco e com o carro batido). Desca e fique parado do
--    lado da roda: o personagem ajoelha e poe o estepe (um por carro).
--  * Motor esquenta no calor, em alta velocidade e quando esta batido ou vazando agua: sobe vapor do capo,
--    ferve e apaga; depois de esfriar volta a ligar.
--  * Bateria fraca: em manha fria ou com o carro parado ha dias o motor custa a pegar, ou nao pega.
--  * Ficou na mao (bateria, motor, sem estepe, sem gasolina)? Espere perto do carro: o guincho vem, o
--    mecanico conserta ali mesmo e vai embora. Posto e oficina tambem arrumam tudo. Nada e cobrado.
-- E raro de proposito (um problema a cada hora de volante, mais ou menos), nunca em missao, em fuga ou com
-- tiro por perto. So mexe no carro que voce esta dirigindo.

local CFG = {
    problemas = true,
    pneu = true, motor = true, bateria = true, guincho = true,
    frequencia = 1.0,     -- 0.5 = metade dos problemas; 2 = o dobro
    folga = 900,          -- segundos reais, no minimo, entre um problema e outro
}

local B = require("leonida_base")("Carro")
local seguro = require("leonida_seguro")("carro", function() return B.agora end, B.log)
local Q = require("leonida_equipe")(B, seguro)
local nat, sim, eu, dist, clamp, log, T = B.nat, B.sim, B.eu, B.dist, B.clamp, B.log, B.T
local rand, floor, min, max, abs, sin, cos = math.random, math.floor, math.min, math.max, math.abs, math.sin, math.cos

local fichas: { [string]: any } = {}
local n_fichas = 0
local atual: any = nil    -- o carro que voce dirige agora
local ultimo: any = nil   -- o ultimo que dirigiu
local prox_problema = B.agora + 420
local function horas(): number return (tonumber(B.E.num) or 0) * 24 + (tonumber(B.E.hf) or 12) end
local function motor_vida(h: any): number
    local ok, v = nat("VEHICLE::GET_VEHICLE_ENGINE_HEALTH", "h->f32", h)
    return if ok and type(v) == "number" and v == v then clamp(if v > 1.5 then v / 1000 else v, 0, 1) else 1
end
local function ligar(h: any, sim_ou_nao: boolean) nat("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", h, sim_ou_nao, not sim_ou_nao, not sim_ou_nao) end
local function vibrar(ms: number, forca: number) if B.E.vibrar ~= false then nat("PAD::SET_CONTROL_SHAKE", "i32,i32,i32->", 0, ms, forca) end end
local function ficha(h: any): any
    local f = fichas[h]
    if f then return f end
    n_fichas += 1
    if n_fichas > 24 then
        for k, o in pairs(fichas) do if o ~= ultimo and not B.existe(k) then fichas[k] = nil; n_fichas -= 1 end end
    end
    local ok, m = nat("ENTITY::GET_ENTITY_MODEL", "h->u64", h)
    local a, b = buffer.create(32), buffer.create(32)
    local medida = ok and type(m) == "string" and nat("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", m, a, b)
    local comp, larg = if medida then (buffer.readf32(b, 4) - buffer.readf32(a, 4)) / 2 else 0, if medida then (buffer.readf32(b, 0) - buffer.readf32(a, 0)) / 2 else 0
    f = { h = h, calor = tonumber(B.E.temp) or 26, estepe = true, rodas = {}, comp = if comp > 1.2 and comp < 6 then comp else 2.3, larg = if larg > 0.6 and larg < 1.8 then larg else 0.95 }
    fichas[h] = f
    return f
end
local function perto_do_carro(f: any, a_frente: number, ao_lado: number): (number?, number, number) -- um ponto em volta do carro
    local x, y, z = B.onde(f.h)
    if not x then return nil, 0, 0 end
    local r = Q.rumo_de(f.h)
    return x - sin(r) * a_frente + cos(r) * ao_lado, y + cos(r) * a_frente + sin(r) * ao_lado, z
end
local function onde_da_roda(f: any, roda: number): (number?, number, number)
    local tras, direita = roda >= 2, roda % 2 == 1
    return perto_do_carro(f, f.comp * (if tras then -0.62 else 0.62), f.larg * (if direita then 1 else -1))
end
local function capo(f: any, aberto: boolean)
    if aberto then nat("VEHICLE::SET_VEHICLE_DOOR_OPEN", "h,i32,b,b->", f.h, 4, false, false) else nat("VEHICLE::SET_VEHICLE_DOOR_SHUT", "h,i32,b->", f.h, 4, false) end
end
local function vapor(f: any, forca: number) -- 0 = nenhum
    if forca > 0 and not f.vapor and seguro.pode("vapor") then
        f.vapor = B.laco_em(f.h, "veh_core", "veh_engine_smoke_rad_dir", 0, f.comp * 0.78, 0.35, 1, 90, { damage = 0.6, speed = 0 })
    elseif forca <= 0 and f.vapor then B.fim_laco(f.vapor); f.vapor = nil end
    if f.vapor and abs((f.vapor_k or 0) - forca) > 0.15 then f.vapor_k = forca; B.evo(f.vapor, "damage", clamp(forca, 0.2, 1)) end
end

-- ------------------------------------------------------------------ pneu
local RODAS = { 0, 1, 4, 5 }
local function furado(h: any, r: number): boolean
    local ok, v = nat("VEHICLE::IS_VEHICLE_TYRE_BURST", "h,i32,b->b", h, r, false)
    return ok and v == true
end
local function furar(f: any): boolean
    if not seguro.pode("pneu") then return false end
    local ordem = { RODAS[rand(1, 4)], 1, 0, 4, 5 }
    for _, r in ipairs(ordem) do
        if not furado(f.h, r) then
            nat("VEHICLE::SET_VEHICLE_TYRE_BURST", "h,i32,b,f32->", f.h, r, false, 1000.0)
            if furado(f.h, r) then
                f.rodas[r] = true
                local x, y, z = onde_da_roda(f, r)
                if x then B.estalo("ent_core", "ent_sht_air_deflate", x, y, z - 0.3, 1); B.tocar("pneu", x, y, z, 1.6, 6, 90) end
                vibrar(420, 190)
                log("pneu furou (roda " .. r .. ")")
                B.aviso("tip", T("Pneu furado", "Flat tire"), if f.estepe then T("Pare num lugar seguro, desça e fique ao lado da roda: você troca pelo estepe.", "Pull over somewhere safe, get out and stand by the wheel: you'll put the spare on.")
                    else T("Sem estepe. Pare num lugar seguro e espere perto do carro: o guincho vem.", "No spare left. Pull over somewhere safe and wait by the car: a tow truck will come."), 8)
                return true
            end
        end
    end
    return false
end
local function conferir_pneus(f: any) -- furou por tiro, por prego da policia... tambem conta
    local tem = false
    for _, r in ipairs(RODAS) do
        if furado(f.h, r) then f.rodas[r] = true; tem = true else f.rodas[r] = nil end
    end
    return tem
end
local troca: any = nil
local parado = 0.0
local function cuidar_troca(dt: number) -- a pe, parado do lado da roda furada
    local f = ultimo
    if troca then
        local mexeu = false
        pcall(function() mexeu = abs(vise.input.pad_axis("LX")) > 0.45 or abs(vise.input.pad_axis("LY")) > 0.45 or vise.input.is_down("W") or vise.input.is_down("S") or vise.input.is_down("A") or vise.input.is_down("D") end)
        if not B.existe(troca.f.h) or not eu.pe or (mexeu and B.agora - troca.desde > 0.8) or B.agora - eu.tiro < 1 then
            B.parar(eu.jog)
            troca = nil
            parado = -2
        elseif B.agora >= troca.ate then
            nat("VEHICLE::SET_VEHICLE_TYRE_FIXED", "h,i32->", troca.f.h, troca.r)
            troca.f.rodas[troca.r], troca.f.estepe = nil, false
            B.parar(eu.jog)
            B.aviso("toast", T("Estepe colocado", "Spare tire on"), T("Pode seguir. O próximo furo é com o guincho ou no posto.", "You're good to go. The next flat needs a tow truck or a gas station."), 6)
            log("estepe colocado")
            troca = nil
        end
        return
    end
    if not f or not eu.pe or eu.v > 0.3 or next(f.rodas) == nil or not f.estepe or eu.procurado > 0 or B.agora - eu.tiro < 15 then parado = min(parado, 0); return end
    for r in pairs(f.rodas) do
        local x, y = onde_da_roda(f, r)
        if x and dist(x, y, eu.x, eu.y) < 1.75 then
            parado += dt
            if parado > 1.6 and seguro.pode("estepe") then
                parado = 0
                nat("ENTITY::SET_ENTITY_HEADING", "h,f32->", eu.jog, B.rumo(eu.x, eu.y, x, y))
                if B.cenario(eu.jog, "kneel_inspect", 16) then troca = { f = f, r = r, desde = B.agora, ate = B.agora + 13 } end
            end
            return
        end
    end
    parado = min(parado, 0)
end

-- ------------------------------------------------------------------ motor
local function cuidar_motor(f: any, dt: number, dirigindo: boolean)
    local ok, ligado = nat("VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING", "h->b", f.h)
    ligado = ok and ligado == true
    local amb = tonumber(B.E.temp) or 26
    local v = B.vel(f.h)
    if ligado then
        f.dano = clamp((0.6 - motor_vida(f.h)) / 0.4, 0, 1)
        local alvo = 88 + max(0, amb - 30) * 0.9 + (if v > 38 then 7 elseif v < 1 and amb > 32 then 4 else 0) + f.dano * 36 + (if f.vaza then 32 else 0)
        f.calor += (alvo - f.calor) * clamp(dt / 75, 0, 1)
    else f.calor += (amb - f.calor) * clamp(dt / 430, 0, 1) end
    vapor(f, if f.calor > 102 then clamp((f.calor - 102) / 14, 0.2, 1) elseif f.vapor and f.calor > 97 then 0.2 else 0)
    if f.calor > 103 and ligado then
        B.dica("ferve", T("Motor esquentando", "Engine overheating"), T("Está saindo vapor do capô. Pare e desligue o carro, ou ele vai apagar.", "Steam is coming from the hood. Pull over and switch off, or it will die."), 240, 7)
    end
    if f.calor >= 114 and not f.fervido then
        f.fervido = true
        f.ferveu = (f.ferveu or 0) + 1
        nat("VEHICLE::SET_VEHICLE_ENGINE_HEALTH", "h,f32->", f.h, max(0.25, motor_vida(f.h) - 0.04))
        vibrar(300, 140)
        log(string.format("motor ferveu (%.0f graus na rua)", amb))
        B.aviso("tip", T("O motor ferveu", "The engine boiled over"), if CFG.guincho then T("Espere esfriar, uns dois minutos. Ou fique perto do carro: o guincho vem completar a água.", "Let it cool for a couple of minutes. Or stay by the car: a tow truck will come and top up the water.")
            else T("Espere esfriar, uns dois minutos.", "Let it cool for a couple of minutes."), 8)
    end
    if f.fervido then
        if f.calor < 92 then
            f.fervido = nil
            if dirigindo then ligar(f.h, true) end
            B.aviso("toast", T("Motor frio", "Engine cooled"), if f.vaza then T("Pode ligar, mas a água está vazando: passe num posto ou oficina.", "You can start it, but it's leaking coolant: stop at a gas station or garage.")
                else T("Pode ligar e seguir com calma.", "You can start it and take it easy."), 6)
        elseif ligado or dirigindo then ligar(f.h, false) end
        f.calor -= dt * 0.05 -- parado, com o capo ventilando
    end
end

-- ------------------------------------------------------------------ bateria
local function som_do_motor(f: any, qual: string) local x, y, z = perto_do_carro(f, f.comp * 0.6, 0); if x then B.tocar(qual, x, y, z, 1.5, 5, 45) end end
local function cuidar_arranque(f: any)
    local a = f.arranque
    if not a then return end
    ligar(f.h, false)
    if B.agora < a.prox then return end
    if a.n > 0 then
        a.n -= 1
        a.prox = B.agora + 2.5
        som_do_motor(f, "arranque")
        vibrar(700, 45)
        return
    end
    f.arranque = nil
    if a.morre then
        f.bateria = true
        som_do_motor(f, "clique")
        log("bateria descarregada")
        B.aviso("tip", T("Bateria descarregada", "Dead battery"), T("Só faz clique. Fique perto do carro: o guincho vem dar uma carga.", "It just clicks. Stay by the car: a tow truck will come and jump-start it."), 8)
    else
        ligar(f.h, true)
        B.dica("fraca", T("Bateria fraca", "Weak battery"), T("Pegou na sorte. Rode uns minutos para carregar, ou passe numa oficina.", "It barely started. Drive a few minutes to charge it, or stop at a garage."), 600, 6)
        f.fraca = horas()
    end
end
local function entrou(f: any)
    if B.E.num == nil then return end -- a data do jogo ainda nao chegou (abrindo o jogo ja dentro do carro)
    local h = horas()
    local parado_h = if f.usado then h - f.usado else 0
    if parado_h > 1 then f.calor, f.fervido = min(f.calor, (tonumber(B.E.temp) or 26) + 12), nil end -- esfriou enquanto voce estava longe
    if CFG.bateria and B.E.carro == "carro" and not f.bateria and B.agora > prox_problema and seguro.pode("bateria") then
        local chance = 0.02 * CFG.frequencia
        if parado_h > 30 then chance += 0.12 * CFG.frequencia end
        if (tonumber(B.E.temp) or 26) < 9 then chance *= 3 end
        if f.fraca and h - f.fraca < 24 then chance += 0.3 end
        if rand() < chance then
            prox_problema = B.agora + CFG.folga
            f.arranque = { n = 1 + rand(1, 2), prox = B.agora + 0.7, morre = rand() < 0.32 }
        end
    end
end

-- ------------------------------------------------------------------ problemas na estrada
local function sorteio(f: any, dt: number)
    local v = B.vel(f.h)
    if v < 6 then return end
    local m = v * dt
    -- passou por cima de destroco
    local ok, l = pcall(vise.exports.call, "leonida.destrocos")
    if ok and type(l) == "table" and CFG.pneu and next(f.rodas) == nil then
        for _, p in ipairs(l) do
            if type(p) == "table" and type(p.x) == "number" and dist(p.x, p.y, eu.x, eu.y) < 3 and f.peca ~= p.id then
                f.peca = p.id
                if rand() < 0.12 then furar(f); return end
            end
        end
    end
    if B.agora < prox_problema then return end
    local k = CFG.frequencia
    local terra = if B.E.no_mato == true then 4 else 1
    local ruim = if motor_vida(f.h) < 0.6 then 2 else 1
    local quente = tonumber(B.E.temp) or 26
    if CFG.pneu and next(f.rodas) == nil and rand() < m / 95000 * k * terra * ruim * (if quente > 34 and v > 30 then 1.5 else 1) then
        prox_problema = B.agora + CFG.folga
        furar(f)
    elseif CFG.motor and not f.vaza and B.E.carro == "carro" and rand() < m / 190000 * k * ruim * (if quente > 32 then 2.5 else 1) and seguro.pode("motor") then
        prox_problema = B.agora + CFG.folga
        f.vaza = true -- a mangueira do radiador soltou: daqui a pouco o motor esquenta
        log("vazamento no radiador")
    end
end

-- ------------------------------------------------------------------ posto, oficina e guincho
local OFICINA = { -- "GTA VI Landmarks Data", gtadb.org e colaboradores, CC BY 4.0 (posicoes aproximadas)
    { -4953.5, -3459.8 }, { -4088.0, -2424.2 }, { -3989.9, -2999.2 }, { -3651.8, 7212.8 }, { -1129.6, 1199.3 }, { -1125.5, 1266.4 }, { -1262.5, 1197.9 }, { -999.4, 1311.6 },
    { -1126.5, 1220.9 }, { -1054.3, 1165.7 }, { -1021.1, 1272.7 }, { -1202.9, 1120.2 },
}
local function problema(f: any): string? -- o que deixa o carro na mao
    if f.bateria then return "bateria" end
    if next(f.rodas) ~= nil and not f.estepe then return "pneu" end
    if f.ferveu and (f.fervido or f.vaza) then return "motor" end
    if (tonumber(B.E.tanque) or 50) <= 0.5 and f == ultimo then return "gasolina" end
    return nil
end
local function consertar(f: any)
    for _, r in ipairs(RODAS) do if f.rodas[r] then nat("VEHICLE::SET_VEHICLE_TYRE_FIXED", "h,i32->", f.h, r) end end
    f.rodas, f.estepe, f.vaza, f.ferveu, f.fervido, f.bateria, f.fraca, f.arranque = {}, true, nil, nil, nil, nil, nil, nil
    f.calor = min(f.calor, 85)
    vapor(f, 0)
end
local na_oficina = 0.0
local function cuidar_oficina(f: any, dt: number)
    if B.vel(f.h) > 0.6 then na_oficina = 0; return end
    local perto = (tonumber(B.E.posto) or 1e9) <= 25
    if not perto then for _, p in ipairs(OFICINA) do if abs(p[1] - eu.x) < 32 and abs(p[2] - eu.y) < 32 then perto = true; break end end end
    if not perto or not (f.vaza or f.fervido or f.bateria or f.fraca or not f.estepe or next(f.rodas) ~= nil) then na_oficina = 0; return end
    na_oficina += dt
    if na_oficina > 7 then
        na_oficina = 0
        consertar(f)
        B.aviso("toast", T("Carro em dia", "Car sorted"), T("Água, bateria, pneus e estepe conferidos.", "Water, battery, tires and spare checked."), 6)
        log("arrumado no posto ou oficina")
    end
end
local FALA: { [string]: any } = {
    bateria = { "Pronto, pegou! Mas troca essa bateria logo, hein?", "There, she's running! But get a new battery soon, okay?" }, motor = { "Mangueira trocada e água nova. Vai na boa.", "New hose and fresh coolant. Take it easy." },
    pneu = { "Pneu novo no lugar. Boa viagem!", "New tire's on. Safe travels!" }, gasolina = { "Um galão resolve até o posto. Enche logo!", "A can gets you to the station. Fill up soon!" },
}
local SERVICO: { [string]: any } = {
    bateria = { "prop_generator_repair", 13 }, motor = { "vehicle_interact_car_inspectengine", 15 }, pneu = { "kneel_hammer_ground", 16 }, gasolina = { "stand_inspect", 9 },
}
local function escolher_guincho(o: any, g: any, w: any): any
    local f = o.f
    if not B.existe(f.h) or w.feitos >= 2 then return nil end
    local x, y, z, ox, oy
    if w.feitos == 0 then -- primeiro da uma olhada
        x, y, z = perto_do_carro(f, f.comp + 0.8, 0.4)
        if not x then return nil end
        local cx, cy = B.onde(f.h)
        return { tipo = "olhar", x = x, y = y, z = z, ox = cx, oy = cy, cen = "stand_inspect", seg = 6, chega = 1.6,
            ao_chegar = function() Q.dizer(w.h, "Boa! Vamos ver o que houve com ele...", "Hey there! Let's see what's wrong with it...") end }
    end
    local s = SERVICO[o.qual]
    if o.qual == "pneu" then
        local roda = next(f.rodas) or 0
        ox, oy = onde_da_roda(f, roda) -- ajoelha do lado de fora, de frente para a roda
        x, y, z = perto_do_carro(f, f.comp * (if roda >= 2 then -0.62 else 0.62), (f.larg + 0.8) * (if roda % 2 == 1 then 1 else -1))
    elseif o.qual == "gasolina" then x, y, z = perto_do_carro(f, -f.comp * 0.6, f.larg + 0.5)
    else capo(f, true); x, y, z = perto_do_carro(f, f.comp + 0.45, 0) end
    if not x then return nil end
    local cx, cy = B.onde(f.h)
    return { tipo = "consertar", x = x, y = y, z = z, ox = ox or cx, oy = oy or cy, cen = s[1], seg = s[2], chega = if o.qual == "pneu" then 0.7 else 1.5 }
end
local function terminar_guincho(o: any, g: any, w: any, t: any, falhou: boolean)
    if falhou or t.tipo ~= "consertar" then return end
    local f = o.f
    if not B.existe(f.h) then return end
    if o.qual ~= "pneu" and o.qual ~= "gasolina" then capo(f, false) end
    if o.qual == "gasolina" then pcall(vise.events.emit, "leonida:galao", {}) end
    consertar(f)
    if motor_vida(f.h) < 0.55 then nat("VEHICLE::SET_VEHICLE_ENGINE_HEALTH", "h,f32->", f.h, 0.6) end
    o.feito = true
    local fala = FALA[o.qual]
    Q.dizer(w.h, fala[1], fala[2], 25)
    B.aviso("toast", T("Carro consertado", "Car repaired"), T("O mecânico resolveu. Pode entrar e ligar.", "The mechanic fixed it. Get in and start it."), 6)
    log("mecanico consertou: " .. o.qual)
end
local esperando, prox_guincho = 0.0, 0.0
local function cuidar_guincho(dt: number)
    Q.cuidar()
    if Q.obra then return end
    local f = ultimo
    if not CFG.guincho or not f or B.agora < prox_guincho then return end
    local q = problema(f)
    local x, y, z = B.onde(f.h)
    if not q or not x or dist(x, y, eu.x, eu.y) > 30 or eu.v > 7 or not Q.calmo(30) then esperando = 0; return end
    esperando += dt
    if esperando < 14 or B.cego() then return end
    esperando = 0
    local o: any = { tipo = "guincho", qual = q, f = f, x = x, y = y, z = z, recuo = 9, solto = true, teto = 150, longe_da_rua = 45, escolher = escolher_guincho, terminar = terminar_guincho,
        acabou = function(ob) prox_guincho = B.agora + (if ob.feito then 5 else 40) end, roupa = { mecanico = { "s_m_x_aa_towtruckdriver_00", "s_m_x_aa_genmechanic_00" } }, comboio = { Q.viatura("guincho", { "mecanico" }) } }
    if Q.comecar(o) then
        B.aviso("tip", T("Guincho", "Tow truck"), T("O guincho está a caminho. Espere perto do carro.", "The tow truck is on its way. Wait by the car."), 6)
    else
        prox_guincho = B.agora + 20
        B.dica("longe", T("Guincho", "Tow truck"), T("O guincho não chega até aqui. Empurre ou volte para perto de uma rua.", "The tow truck can't get here. Get closer to a street."), 300, 6)
    end
end

-- ------------------------------------------------------------------ quadro a quadro
local prox_seg, antes = 0.0, 0.0
vise.on_tick(function()
    if not CFG.problemas or not B.quadro() then return end
    seguro.passo()
    if Q.obra then B.parte("guincho", cuidar_guincho, B.dt) end
    if atual and (atual.arranque or atual.fervido or atual.bateria) and eu.carro == atual.h and B.E.missao ~= true then -- segura o motor apagado
        if atual.arranque then B.parte("arranque", cuidar_arranque, atual) else ligar(atual.h, false) end
    end
    if troca then B.parte("estepe", cuidar_troca, B.dt) end
    if B.agora < prox_seg then return end
    local dt = clamp(B.agora - antes, 0.05, 1)
    antes, prox_seg = B.agora, B.agora + 0.25
    if B.E.missao == true or B.E.sobrevivencia == false then
        if ultimo then vapor(ultimo, 0); ultimo.arranque, ultimo.fervido, ultimo.vaza = nil, nil, nil end
        atual = nil
        return
    end
    -- entrou, saiu ou continua dirigindo?
    local h = if eu.carro and (B.E.carro == "carro" or B.E.carro == "eletrico") then eu.carro else nil
    if h then
        local ok, m = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", h, -1)
        if ok and m ~= eu.jog then h = nil end
    end
    if h and (atual == nil or atual.h ~= h) then
        if ultimo and ultimo.h ~= h then vapor(ultimo, 0) end
        atual = ficha(h)
        ultimo = atual
        B.parte("entrou", entrou, atual)
    elseif not h and atual then -- desceu ou passou para o banco do lado
        atual.usado = if B.E.num ~= nil then horas() else nil
        atual = nil
    end
    local f = ultimo
    if f and not B.existe(f.h) then
        f.vapor = nil
        fichas[f.h] = nil
        n_fichas -= 1
        ultimo, atual, f, troca = nil, nil, nil, nil
    end
    if not f then return end
    local x, y = B.onde(f.h)
    if x and dist(x, y, eu.x, eu.y) < 120 then
        if CFG.motor and B.E.carro ~= "eletrico" then B.parte("motor", cuidar_motor, f, dt, atual == f) end
        f.vez = (f.vez or 0) + 1
        if f.vez % 8 == 0 then B.parte("pneus", conferir_pneus, f) end
    end
    if atual and eu.procurado == 0 and B.agora - eu.tiro > 60 then B.parte("estrada", sorteio, atual, dt) end
    if atual then B.parte("oficina", cuidar_oficina, atual, dt) end
    if not troca then B.parte("estepe", cuidar_troca, dt) end
    if not Q.obra then B.parte("guincho", cuidar_guincho, dt) end
end)
pcall(vise.exports.provide, "leonida.carro", function()
    local f = ultimo
    return { problema = if f then (problema(f) or (if next(f.rodas) ~= nil then "pneu" elseif f.vaza then "motor" else "")) else "", calor = if f then f.calor else 0, guincho = Q.obra ~= nil }
end)
vise.on_unload(function()
    Q.obra = nil
    if troca then pcall(B.parar, eu.jog) end
    pcall(vise.exports.revoke, "leonida.carro")
    Q.limpar()
    B.encerrar()
    seguro.encerrar()
end)
pcall(function()
    (vise :: any).__bancada.carro = { Q = Q, CFG = CFG, ficha = ficha, furar = furar, atual = function() return atual end, ultimo = function() return ultimo end, troca = function() return troca end,
        liberar = function() prox_problema = 0 end }
end)
log("carregado: pneu, motor, bateria e guincho")
