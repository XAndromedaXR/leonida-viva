-- Leonida Viva: sentidos (24/12/2026). Script proprio.
-- O que o corpo sente em cada lugar:
--  * cada pe que toca o chao vibra o controle na hora certa (a posicao dos dois pes vem do jogo),
--    com o peso de cada personagem, o piso (areia, grama, madeira, metal...) e a velocidade;
--  * arrancada, subida, areia fofa, roupa encharcada, arma pesada e ferimento mudam o ritmo;
--  * queda: o tranco e do tamanho da altura; queda feia deixa mancando;
--  * folego e susto balancam a mira; a arma da tranco na camera e o tiro ecoa conforme o lugar;
--  * muito tiro em lugar fechado (ou explosao perto) deixa zumbido no ouvido;
--  * vento muito forte e ressaca tem som proprio, vindo do lado certo; furacao pode derrubar;
--  * se o personagem cair por dentro do chao, volta ao ultimo lugar firme.
-- Funciona sozinho. Com o leonida_viva ligado, usa o clima e o corpo de la ("leonida.estado") e
-- devolve o que descobre do lugar ("leonida.sentidos": piso, distancia do mar, tipo de lugar).

local CFG = {
    passos_no_controle = true,  -- vibracao a cada passo (Jason pesa mais que Lucia)
    forca_da_vibracao = 1.0,    -- 0.5 = metade; 1.5 = mais forte; 0 = nenhuma
    peso_ao_andar = true,       -- o corpo leva um tempo para ganhar velocidade, subida cansa, areia segura
    pes_no_chao = true,         -- ajuste completo das pernas: pe no degrau, no meio-fio e na ladeira
    rede_de_seguranca = true,   -- caiu por dentro do chao? volta ao ultimo lugar firme
    folego_na_mira = true,      -- cansado, ferido, com frio ou assustado: a mira balanca
    recuo = true,               -- tranco da arma na camera
    forca_do_recuo = 1.0,
    eco_dos_tiros = true,       -- campo aberto, entre predios e lugar fechado respondem diferente
    zumbido_no_ouvido = true,
    balas_perto = true,         -- bala passando perto assusta: coracao e mira sentem
    som_de_vento_e_mar = true,  -- vento acima de ~45 km/h e mar agitado
    escorregar = true,          -- correndo no piso molhado e virando de repente (raro)
    vento_derruba = true,       -- furacao: rajada pode derrubar quem esta na rua
}

local sqrt, abs, max, min, floor = math.sqrt, math.abs, math.max, math.min, math.floor
local sin, cos, rand = math.sin, math.cos, math.random
local JO = vise.joaat
local SONS = "leonida_viva/sons/"
local agora = 0.0

local function clamp(v: number, a: number, b: number): number return min(max(v, a), b) end
local function lerp(a: number, b: number, k: number): number return a + (b - a) * k end
local function log(s: string) vise.log("[Sentidos] " .. s) end

-- ------------------------------------------------------------------ chamadas ao jogo
-- 4 falhas seguidas = descansa 30 s; na terceira vez, desliga so aquele comando
local falhas: { [string]: any } = {}
local chamar_jogo = vise.native.call
local VIVO: any = (function(): any local ok, v = pcall(require, "leonida_vivo"); return if ok then v else function() return true end end)()
local function resultado(nome: string, ok: boolean, ...: any): (boolean, ...any)
    local f = falhas[nome]
    if ok then
        if f then f.n = 0 end
        return true, ...
    end
    if not f then f = { n = 0, vezes = 0, ate = 0 }; falhas[nome] = f end
    f.n += 1
    if f.n >= 4 then
        f.n, f.vezes = 0, f.vezes + 1
        f.ate = if f.vezes >= 3 then math.huge else agora + 30
        log((if f.vezes >= 3 then "desligado: " else "pausado 30 s: ") .. nome .. " (" .. tostring((...)) .. ")")
    end
    return false
end
local function nat(nome: string, sig: string, ...: any): (boolean, ...any)
    local f = falhas[nome]
    if f and f.ate > agora then return false end
    if not VIVO(nome, (...)) then return false end
    return resultado(nome, pcall(chamar_jogo, nome, sig, ...))
end
local function sim(nome: string, h: any): boolean -- pergunta de sim ou nao sobre o personagem
    local ok, r = nat(nome, "h->b", h)
    return ok and r == true
end

-- ------------------------------------------------------------------ estado do mod principal
local E: any = {}
local FER: any = { perna = 0, braco = 0, sangra = 0 } -- ferimentos (leonida_ferimentos)
local function ler_estado()
    local ok, e = pcall(vise.exports.call, "leonida.estado")
    E = if ok and type(e) == "table" then e else {}
    local ok2, f = pcall(vise.exports.call, "leonida.ferimentos")
    if ok2 and type(f) == "table" then FER = f else FER.perna, FER.braco, FER.sangra = 0, 0, 0 end
end

-- quem esta jogando agora
local eu: any = { jog = nil, x = 0, y = 0, z = 0, vx = 0, vy = 0, vz = 0, v = 0, vida = 1, mulher = false, massa = 1.0,
    pe = false, carro = false, nadando = false, subindo = false, solto = false, ar = false, mira = false, dentro = false,
    arma = 0, grupo = 0, muda = false, id = 0 }

-- ------------------------------------------------------------------ vibracao
local vib = { ate = 0.0, forca = 0.0 }
local function vibrar(ms: number, forca: number)
    if E.vibrar == false or E.parado == true then return end
    forca = clamp(forca * CFG.forca_da_vibracao, 0, 255)
    if forca < 10 then return end
    if agora < vib.ate and forca < vib.forca * 0.85 then return end -- nao corta um tranco maior
    vib.ate, vib.forca = agora + ms / 1000, forca
    nat("PAD::SET_CONTROL_SHAKE", "i32,i32,i32->", 0, floor(ms), floor(forca))
end

-- ------------------------------------------------------------------ piso embaixo dos pes
-- { forca do passo no controle, ritmo }
local PISO: { [string]: { number } } = {
    areia = { 0.50, 0.92 }, areia_molhada = { 0.75, 0.98 }, grama = { 0.80, 1 }, terra = { 0.90, 1 }, lama = { 0.65, 0.92 },
    cascalho = { 1.05, 0.98 }, madeira = { 1.05, 1 }, metal = { 1.18, 1 }, duro = { 1.0, 1 }, tapete = { 0.60, 1 }, agua = { 0.70, 0.95 },
}
local okpd, PISO_LIB = pcall(require, "leonida_piso")
local PISO_DE: { [number]: string } = if okpd and type(PISO_LIB) == "table" then PISO_LIB :: any else {}
local r1, r2, r3, r4, r5 = buffer.create(64), buffer.create(64), buffer.create(64), buffer.create(64), buffer.create(64)
local piso = { tipo = "duro", hash = 0, prox = 0.0, vistos = {} :: { [number]: boolean }, n = 0 }
local function sondar_piso()
    piso.prox = agora + 0.35
    local ok, h = nat("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32",
        eu.x, eu.y, eu.z + 0.3, eu.x, eu.y, eu.z - 1.8, 1 + 16, eu.jog, 7)
    if not ok or type(h) ~= "number" or h == 0 then return end
    buffer.fill(r1, 0, 0); buffer.fill(r4, 0, 0)
    local ok2, st = nat("SHAPETEST::GET_SHAPE_TEST_RESULT_INCLUDING_MATERIAL", "i32,buf,buf,buf,buf,buf->i32", h, r1, r2, r3, r4, r5)
    if not ok2 or st ~= 2 or buffer.readu32(r1, 0) == 0 then return end
    local m = buffer.readu32(r4, 0)
    piso.hash = m
    local t = PISO_DE[m]
    if not t then
        t = "duro"
        if not piso.vistos[m] and piso.n < 14 then -- pisos novos desta versao do jogo ficam no log para catalogar
            piso.vistos[m] = true
            piso.n += 1
            log(string.format("piso sem nome 0x%08X em %.0f, %.0f, %.1f (%s)", m, eu.x, eu.y, eu.z, tostring(E.bairro or "?")))
        end
    end
    piso.tipo = t
end

-- ------------------------------------------------------------------ mar: a beira mais perto
local ba, bc, bn = buffer.create(32), buffer.create(32), buffer.create(32)
local function ler_altura(b: buffer, x: number, y: number): number
    local a0, a4, a8, a16 = buffer.readf32(b, 0), buffer.readf32(b, 4), buffer.readf32(b, 8), buffer.readf32(b, 16)
    if abs(a0 - x) < 2 and abs(a4 - y) < 2 then return a8 end
    if abs(a0 - x) < 2 and abs(a8 - y) < 2 then return a16 end
    if a0 == 0 and a4 == 0 then return a8 end
    return a0
end
local function altura_agua(x: number, y: number, z: number): number?
    buffer.fill(ba, 0, 0)
    local ok, tem = nat("WATER::GET_WATER_HEIGHT_NO_WAVES", "v3,buf->b", x, y, z, ba)
    if not ok or tem ~= true then return nil end
    local h = ler_altura(ba, x, y)
    return if h == h and abs(h) < 3000 then h else nil
end
local function altura_chao(x: number, y: number, z: number): number?
    buffer.fill(bc, 0, 0); buffer.fill(bn, 0, 0)
    local ok, tem = nat("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "v3,buf,buf->b", x, y, z, bc, bn)
    if not ok or tem ~= true then return nil end
    local h = ler_altura(bc, x, y)
    return if h == h and abs(h) < 3000 then h else nil
end
local RAIOS = { 10, 24, 45, 75, 110 }
local mar: any = { d = 1e6, x = 0, y = 0, ux = 0, uy = 1, nivel = 0, em = { x = 1e9, y = 1e9 }, prox = 0, i = -1, agua = {} }
local function molhado_ali(x: number, y: number): number? -- agua aberta (sem chao por cima) neste ponto?
    local hw = altura_agua(x, y, eu.z + 3)
    if not hw or eu.z - hw > 40 or hw - eu.z > 4 then return nil end
    local hc = altura_chao(x, y, eu.z + 6)
    return if hc == nil or hc < hw - 0.25 then hw else nil
end
-- 16 direcoes x 5 distancias, 8 pontos por quadro; mar de verdade tem agua em varios pontos da mesma direcao
local function procurar_mar()
    if mar.i < 0 then
        if agora < mar.prox then return end
        local dx, dy = eu.x - mar.em.x, eu.y - mar.em.y
        mar.prox = agora + 2
        if dx * dx + dy * dy < 100 then return end
        if eu.v > 28 then mar.prox = agora + 4 end
        mar.em.x, mar.em.y, mar.i, mar.agua = eu.x, eu.y, 0, {}
    end
    local ox, oy = mar.em.x, mar.em.y
    for _ = 1, 8 do
        local dir, k = floor(mar.i / 5), mar.i % 5 + 1
        local a = dir * 0.392699
        local hw = molhado_ali(ox + cos(a) * RAIOS[k], oy + sin(a) * RAIOS[k])
        if hw then
            local l = mar.agua[dir]
            if not l then l = { n = 0, r = RAIOS[k], h = hw }; mar.agua[dir] = l end
            l.n += 1
        end
        mar.i += 1
        if mar.i >= 80 then break end
    end
    if mar.i < 80 then return end
    mar.i = -1
    local melhor, total = nil, 0
    for dir = 0, 15 do
        local l = mar.agua[dir]
        if l and l.n >= 2 then -- piscina e canal estreito nao passam
            total += l.n
            if not melhor or l.r < melhor.r or (l.r == melhor.r and l.n > melhor.n) then melhor = l; melhor.dir = dir end
        end
    end
    if melhor and total >= 6 then
        local a = melhor.dir * 0.392699
        local ux, uy = cos(a), sin(a)
        -- acha a beira exata entre o ultimo ponto seco e o primeiro molhado
        local seco, agua = 0, melhor.r
        for _, r in ipairs(RAIOS) do if r < melhor.r then seco = r end end
        for _ = 1, 4 do
            local m = (seco + agua) / 2
            if molhado_ali(ox + ux * m, oy + uy * m) then agua = m else seco = m end
        end
        mar.ux, mar.uy, mar.d, mar.nivel = ux, uy, agua, melhor.h
        mar.x, mar.y = ox + ux * agua, oy + uy * agua
    else
        mar.d = 1e6
    end
end

-- ------------------------------------------------------------------ passos
local bone_l, bone_r = JO("SKEL_L_Foot"), JO("SKEL_R_Foot")
local pes: any = { jog = nil, ok = false, prox = 0, ultimo = -1e9, n = 0, fase = 0, { id = -1, ar = false }, { id = -1, ar = false } }
local function achar_pes()
    pes.jog, pes.prox, pes.ok = eu.jog, agora + 20, false
    local ok1, a = nat("PED::GET_PED_BONE_INDEX", "h,u32->i32", eu.jog, bone_l)
    local ok2, b = nat("PED::GET_PED_BONE_INDEX", "h,u32->i32", eu.jog, bone_r)
    if ok1 and ok2 and type(a) == "number" and type(b) == "number" and a >= 0 and b >= 0 and a ~= b then
        pes[1].id, pes[2].id, pes.ok = a, b, true
        pes[1].x, pes[2].x = nil, nil
    end
end
local tiro: any = { ultimo = -1e9, ini = -1e9, n = 0 }
local function passada()
    pes.ultimo = agora
    pes.n += 1
    if not CFG.passos_no_controle or agora - tiro.ultimo < 0.35 then return end
    local v = eu.v
    local base = if v > 4.6 then 78 elseif v > 2.3 then 52 else 27
    local p = PISO[piso.tipo] or PISO.duro
    local f = base * eu.massa * p[1]
    if (E.molhado or 0) > 60 then f *= 1.08 end
    if (E.energia or 100) < 20 then f *= 1.12 end -- cansado pisa mais pesado
    if eu.vz < -0.8 then f *= 1.25 elseif eu.vz > 0.8 then f *= 0.9 end -- descendo a escada bate mais
    vibrar(if v > 2.3 then 38 else 30, f)
end
local function cuidar_passos(dt: number)
    if not eu.pe or eu.ar or eu.nadando or eu.subindo or eu.solto or eu.v < 0.45 then
        pes[1].ar, pes[2].ar, pes[1].x, pes[2].x = false, false, nil, nil
        return
    end
    if pes.jog ~= eu.jog or (not pes.ok and agora > pes.prox) then achar_pes() end
    if not pes.ok then -- sem a posicao dos pes: cadencia media de uma pessoa nessa velocidade
        pes.fase += dt * (1.35 + 0.33 * min(eu.v, 7))
        if pes.fase >= 1 then pes.fase -= 1; passada() end
        return
    end
    for i = 1, 2 do
        local p = pes[i]
        local ok, x, y, z = nat("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", eu.jog, p.id)
        if not ok or type(x) ~= "number" or (x == 0 and y == 0) then pes.ok = false; pes.prox = agora + 5; return end
        if p.x then
            local s = sqrt((x - p.x) ^ 2 + (y - p.y) ^ 2) / dt
            if s > eu.v * 1.25 + 0.2 then p.ar = true -- pe no ar, indo para a frente
            elseif p.ar and s < eu.v * 0.62 then -- parou no chao
                p.ar = false
                if agora - pes.ultimo > 0.15 then passada() end
            end
        end
        p.x, p.y, p.z = x, y, z
    end
end

-- ------------------------------------------------------------------ camera: um tremor de cada vez
local HAND = JO("HAND_SHAKE")
local cam: any = { v = 0, posto = -1, ligado = false, prox = 0, graus = false }
local function cuidar_camera(alvo: number, dt: number)
    if E.tremendo == true then cam.ligado, cam.posto = false, -1; return end -- frio, tornado e alcool sao do principal
    cam.v += (alvo - cam.v) * clamp(dt * (if alvo > cam.v then 5 else 2.2), 0, 1)
    if agora < cam.prox then return end
    cam.prox = agora + 0.1
    if cam.v > 0.035 then
        if not cam.ligado then
            cam.ligado, cam.posto = true, cam.v
            nat("CAMERA::SHAKE_GAMEPLAY_CAM", "u32,f32->", HAND, cam.v)
        elseif abs(cam.v - cam.posto) > 0.02 then
            cam.posto = cam.v
            nat("CAMERA::SET_GAMEPLAY_CAM_SHAKE_AMPLITUDE", "f32->", cam.v)
        end
    elseif cam.ligado then
        cam.ligado, cam.posto = false, -1
        nat("CAMERA::STOP_GAMEPLAY_CAM_SHAKING", "b->", false)
    end
end

-- ------------------------------------------------------------------ sons no espaco
local ouvido = { em = -1.0, x = 0.0, y = 0.0, z = 0.0, rz = 0.0 }
local function ouvir() -- quem ouve e a camera; uma vez por quadro
    if ouvido.em == agora then return end
    ouvido.em = agora
    local ok, x, y, z = nat("CAMERA::GET_GAMEPLAY_CAM_COORD", "->v3")
    local ok2, _, _, rz = nat("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
    if ok and ok2 and type(x) == "number" and type(rz) == "number" then
        if abs(rz) > 3.3 then cam.graus = true end
        ouvido.x, ouvido.y, ouvido.z = x, y, z
        ouvido.rz = if cam.graus then math.rad(rz) else rz
    else
        ouvido.x, ouvido.y, ouvido.z, ouvido.rz = eu.x, eu.y, eu.z, 0
    end
    pcall(vise.audio.listener, ouvido.x, ouvido.y, ouvido.z, ouvido.rz)
end
local function tocar(arq: string, x: number, y: number, z: number, vol: number, perto: number, longe: number): number?
    if E.sons == false or vol < 0.02 then return nil end
    ouvir()
    local ok, som = pcall(vise.audio.play_at, SONS .. arq, x, y, z, { volume = min(vol, 4), near = perto, far = longe })
    return if ok and type(som) == "number" then som else nil
end
-- som continuo: os arquivos ja entram e saem suaves (1,5 s); o proximo trecho comeca antes do fim
local function novo_laco(arq: string, dur: number): any return { arq = arq, dur = dur, voz = nil, velha = nil, erro = 0 } end
local function cuidar_laco(l: any, vol: number, ux: number, uy: number, dist: number)
    if vol < 0.03 then
        if l.voz then
            if l.velha then pcall(vise.audio.stop, l.velha.id) end
            l.velha, l.voz = l.voz, nil
            l.velha.sai = agora
        end
        if not l.velha then return end
    end
    ouvir()
    local px, py, pz = ouvido.x, ouvido.y, ouvido.z
    if vol >= 0.03 and agora > l.erro then
        local v = l.voz
        local acaba = v ~= nil and agora > v.fim - 1.5
        local mudou = v ~= nil and abs(vol - v.vol) > 0.28 * max(vol, v.vol) and agora - v.ini > 2.5
        if v == nil or acaba or mudou then
            if v then
                if l.velha then pcall(vise.audio.stop, l.velha.id) end
                l.velha = v
                v.sai = if acaba then nil else agora
            end
            local som = tocar(l.arq, px + ux * dist, py + uy * dist, pz + 2, vol, dist + 6, dist + 70)
            l.voz = if som then { id = som, vol = vol, ini = agora, fim = agora + l.dur, sai = nil } else nil
            if not som then l.erro = agora + 15 end
        end
    end
    if l.voz then pcall(vise.audio.move, l.voz.id, px + ux * dist, py + uy * dist, pz + 2) end
    if l.velha then -- some se afastando: o volume cai sem estalo
        local k = if l.velha.sai then (agora - l.velha.sai) / 1.6 else 0
        local d = dist + 70 * k
        local ok, vivo = pcall(vise.audio.move, l.velha.id, px + ux * d, py + uy * d, pz + 2)
        if k >= 1 or not ok or not vivo then pcall(vise.audio.stop, l.velha.id); l.velha = nil end
    end
end
local vento, ressaca = novo_laco("vento_forte.wav", 18), novo_laco("ressaca.wav", 24)

-- ------------------------------------------------------------------ que tipo de lugar e este (para o eco)
local lugar = { tipo = "cidade", lados = 2, dist = 30.0, prox = 0.0, teto = false }
local function raio(dx: number, dy: number, dz: number, alcance: number): number? -- distancia ate a parede, ou nil
    local x, y, z = eu.x, eu.y, eu.z + 0.6
    local ok, h = nat("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32",
        x, y, z, x + dx * alcance, y + dy * alcance, z + dz * alcance, 1 + 16, eu.jog, 7)
    if not ok or type(h) ~= "number" or h == 0 then return nil end
    buffer.fill(r1, 0, 0); buffer.fill(r2, 0, 0)
    local ok2, st = nat("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->i32", h, r1, r2, r3, r4, false)
    if not ok2 or st ~= 2 or buffer.readu32(r1, 0) == 0 then return nil end
    -- ponto da batida: tres numeros seguidos ou de 8 em 8 bytes
    local hx, hy = buffer.readf32(r2, 0), buffer.readf32(r2, 4)
    if abs(hx - x) > alcance + 2 or abs(hy - y) > alcance + 2 then hy = buffer.readf32(r2, 8) end
    local d = sqrt((hx - x) ^ 2 + (hy - y) ^ 2)
    return if d == d and d <= alcance + 2 then d else alcance * 0.5
end
local function sondar_lugar()
    lugar.prox = agora + 2.5
    local n, soma, perto = 0, 0.0, 0
    for k = 0, 5 do
        local a = k * 1.0472 + 0.3
        local d = raio(cos(a), sin(a), 0.04, 48)
        if d then
            n += 1; soma += d
            if d < 16 then perto += 1 end
        end
    end
    lugar.teto = raio(0, 0, 1, 12) ~= nil
    lugar.lados, lugar.dist = n, if n > 0 then soma / n else 60
    lugar.tipo = if eu.dentro or (lugar.teto and perto >= 3) then "fechado" elseif n >= 3 then "cidade" else "aberto"
end

-- ------------------------------------------------------------------ armas
-- { sobe (graus), lado (graus), menor intervalo entre tiros, eco, barulho no ouvido, peso ao andar }
local ARMA = {
    [JO("GROUP_PISTOL")] = { 0.55, 0.22, 0.10, 0.55, 0.10, 1.0 }, [JO("GROUP_REVOLVER")] = { 1.10, 0.30, 0.18, 0.70, 0.15, 1.0 },
    [JO("GROUP_SMG")] = { 0.26, 0.18, 0.055, 0.50, 0.07, 0.99 }, [JO("GROUP_RIFLE")] = { 0.36, 0.20, 0.07, 0.85, 0.15, 0.975 },
    [JO("GROUP_MG")] = { 0.40, 0.28, 0.06, 0.92, 0.15, 0.93 }, [JO("GROUP_SHOTGUN")] = { 1.80, 0.45, 0.28, 0.95, 0.26, 0.97 },
    [JO("GROUP_SNIPER")] = { 2.30, 0.45, 0.45, 1.05, 0.30, 0.95 }, [JO("GROUP_HEAVY")] = { 1.30, 0.40, 0.35, 1.10, 0.50, 0.91 },
}
local ARMA_PADRAO = { 0.45, 0.20, 0.09, 0.60, 0.10, 0.99 }
-- faca, soco, granada, lata, choque: sem tranco nem eco
local SEM_TIRO = {}
for _, n in ipairs({ "GROUP_UNARMED", "GROUP_MELEE", "GROUP_THROWN", "GROUP_PETROLCAN", "GROUP_FIREEXTINGUISHER", "GROUP_STUNGUN", "GROUP_DIGISCANNER", "GROUP_TRANQUILIZER" }) do SEM_TIRO[JO(n)] = true end
local DESARMADO = JO("WEAPON_UNARMED")
local grupos_vistos: { [number]: boolean } = {}
local function ler_arma()
    local ok, a = nat("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", eu.jog)
    if not ok or type(a) ~= "number" then return end
    if a ~= eu.arma then
        eu.arma, eu.grupo = a, 0
        if a ~= 0 and a ~= DESARMADO then
            local ok2, g = nat("WEAPON::GET_WEAPONTYPE_GROUP", "u32->u32", a)
            if ok2 and type(g) == "number" then
                eu.grupo = g
                if not ARMA[g] and not SEM_TIRO[g] and not grupos_vistos[g] then
                    grupos_vistos[g] = true
                    log(string.format("grupo de arma novo 0x%08X (arma 0x%08X)", g, a))
                end
            end
        end
    end
    eu.muda = false
    if eu.arma ~= 0 and eu.arma ~= DESARMADO then
        local ok3, m = nat("WEAPON::_IS_PED_CURRENT_WEAPON_SILENCED", "h->b", eu.jog)
        eu.muda = ok3 and m == true
    end
end
local function ficha(): { number }? -- nil = arma sem disparo
    if eu.arma == 0 or eu.arma == DESARMADO or SEM_TIRO[eu.grupo] then return nil end
    return ARMA[eu.grupo] or ARMA_PADRAO
end

-- folego (0 descansado .. 1 sem ar) e susto (0 calmo .. 1 adrenalina no alto)
local corpo: any = { folego = 0, susto = 0, batida = 0, som = 0, vida_antes = 1, frio = 0 }

-- tranco: a camera sobe um pouco a cada tiro e volta em parte sozinha. O mod confere se o comando
-- da camera responde como esperado; se nao responder, desliga o tranco sozinho.
local tranco: any = { h = 0, p = 0, volta = 0, prova = nil, n = 0, xy = 0, xx = 0, salto = 0, desligado = false }
local function cuidar_tranco(dt: number)
    if not CFG.recuo or tranco.desligado then return end
    local mexer = abs(tranco.h) + abs(tranco.p) > 0.01
    if not mexer and tranco.volta <= 0.02 and not tranco.prova then return end
    local ok, h = nat("CAMERA::GET_GAMEPLAY_CAM_RELATIVE_HEADING", "->f32")
    local ok2, p = nat("CAMERA::GET_GAMEPLAY_CAM_RELATIVE_PITCH", "->f32")
    if not ok or not ok2 or type(h) ~= "number" or type(p) ~= "number" then return end
    if abs(h) > 3.3 or abs(p) > 1.7 then cam.graus = true end
    local u = if cam.graus then 1 else 0.01745329
    if tranco.prova then
        -- o desvio para os lados e sorteado: se a camera anda junto com ele, o comando funciona
        -- (o coice do proprio jogo so sobe, entao nao engana esta conta)
        local pr = tranco.prova
        tranco.prova = nil
        local andou = (h - pr.h) / u
        if abs(andou) > 20 then tranco.salto += 1
        else
            tranco.n += 1
            tranco.xy += andou * pr.dh
            tranco.xx += pr.dh * pr.dh
        end
        if tranco.n >= 16 or tranco.salto >= 3 then
            local k = tranco.xy / max(tranco.xx, 1e-9) -- 1 = obedece certinho
            if k < 0.35 or k > 3 or tranco.salto >= 3 then
                tranco.desligado = true
                log(string.format("tranco da arma desligado: a camera nao obedeceu (resposta %.2f, saltos %d)", k, tranco.salto))
            elseif not tranco.contou then
                tranco.contou = true
                log(string.format("tranco da arma ok (resposta %.2f)", k))
            end
            tranco.n, tranco.xy, tranco.xx, tranco.salto = 0, 0, 0, 0
        end
    end
    local eixo_x, eixo_y = vise.input.pad_axis("RX") or 0, vise.input.pad_axis("RY") or 0
    local dh, dp = 0, 0
    if mexer then
        local k = clamp(dt * 26, 0.2, 0.75)
        dh, dp = tranco.h * k, tranco.p * k
        tranco.h -= dh; tranco.p -= dp
    elseif tranco.volta > 0.02 and agora - tiro.ultimo > 0.14 then
        if abs(eixo_x) + abs(eixo_y) > 0.18 or not eu.mira then
            tranco.volta = 0 -- o jogador ja esta corrigindo com o analogico
        else
            dp = -min(tranco.volta, tranco.volta * clamp(dt * 5, 0, 1) + 0.02)
            tranco.volta = max(0, tranco.volta + dp)
        end
    end
    if abs(dh) + abs(dp) < 0.003 then return end
    local nh, np = h + dh * u, p + dp * u
    if nat("CAMERA::_CAM_SET_GAMEPLAY_RELATIVE_HEADING_AND_PITCH", "f32,f32,f32->", nh, np, 1.0) and abs(eixo_x) + abs(eixo_y) < 0.12 and abs(dh) > 0.02 then
        tranco.prova = { h = h, dh = dh }
    end
end

local ecos: { any } = {}
local ouvido_cansado = 0.0 -- 1 = zumbido
local prox_zumbido = 0.0
local function zumbir(vol: number)
    if not CFG.zumbido_no_ouvido or agora < prox_zumbido then return end
    prox_zumbido = agora + 40
    ouvir()
    tocar("zumbido.wav", ouvido.x, ouvido.y, ouvido.z, vol, 50, 400)
end
local function disparo(f: { number })
    if agora - tiro.ultimo > 0.35 then tiro.ini, tiro.n = agora, 0 end
    tiro.n += 1
    tiro.ultimo = agora
    if agora > lugar.prox then sondar_lugar() end
    -- tranco: menor agachado ou atras de cobertura; maior correndo, cansado ou ferido
    if CFG.recuo and not tranco.desligado and eu.mira then
        local k = CFG.forca_do_recuo * (if eu.mulher then 1.08 else 0.95) * (1 + corpo.folego * 0.35 + (if eu.v > 1.2 then 0.25 else 0) + 0.5 * (FER.braco or 0))
        if eu.vida < 0.4 then k *= 1.2 end
        local sobe = f[1] * k * (0.8 + rand() * 0.4)
        tranco.p += sobe
        tranco.h += (rand() * 2 - 1) * f[2] * k
        tranco.volta = min(tranco.volta + sobe * 0.45, 4)
    end
    if not eu.muda then
        local fechado = lugar.tipo == "fechado"
        if CFG.eco_dos_tiros and agora - (tiro.eco or -1e9) > (if fechado then 0.16 else 0.26) and #ecos < 5 then
            tiro.eco = agora
            local vol = f[4] * (if fechado then 0.8 elseif lugar.tipo == "cidade" then 0.5 + 0.06 * lugar.lados else 0.62)
            if tiro.n > 2 then vol *= 0.7 end -- rajada: os ecos se somam
            local atraso = if fechado then 0.02 else clamp(lugar.dist / 343 * 2, 0.05, 0.3)
            table.insert(ecos, { em = agora + atraso, vol = vol, arq = "eco_" .. lugar.tipo .. rand(1, 2) .. ".wav" })
        end
        ouvido_cansado += f[5] * (if fechado then 1 elseif eu.carro then 0.8 else 0.1)
        if ouvido_cansado >= 1 then
            ouvido_cansado = 0.3
            zumbir(0.5)
        end
    end
end
local prox_explosao, prox_bala, explodiu = 0.0, 0.0, -1e9
local function cuidar_tiros(dt: number)
    if sim("PED::IS_PED_SHOOTING", eu.jog) then
        local f = ficha()
        if f and agora - tiro.ultimo >= f[3] then disparo(f) end
    end
    for i = #ecos, 1, -1 do
        local e = ecos[i]
        if agora >= e.em then
            table.remove(ecos, i)
            ouvir()
            local a = rand() * 6.2832
            tocar(e.arq, ouvido.x + cos(a) * 6, ouvido.y + sin(a) * 6, ouvido.z + 2, e.vol, 40, 300)
        end
    end
    ouvido_cansado = max(0, ouvido_cansado - dt * 0.055)
    if agora >= prox_explosao then
        prox_explosao = agora + 0.12
        local ok, r = nat("FIRE::IS_EXPLOSION_IN_SPHERE", "i32,v3,f32->b", -1, eu.x, eu.y, eu.z, 14.0)
        if ok and r == true and agora - explodiu > 3 then
            explodiu = agora
            corpo.susto = 1
            vibrar(420, 220)
            zumbir(0.7)
        end
    end
    if CFG.balas_perto and agora >= prox_bala and agora - tiro.ultimo > 0.3 and not eu.carro then
        prox_bala = agora + 0.05
        local ok, r = nat("MISC::IS_BULLET_IN_AREA", "v3,f32,b->b", eu.x, eu.y, eu.z + 0.5, 3.2, false)
        if ok and r == true then
            prox_bala = agora + 0.25
            corpo.susto = min(1, corpo.susto + 0.28)
            vibrar(55, 95)
        end
    end
end

-- ------------------------------------------------------------------ ritmo: o peso de cada corpo
local marcha: any = { atual = 1, posto = nil, arr = 1, rampa = 0, correndo = false, andando = false, manco_ate = 0, manco = 0 }
local function soltar_ritmo()
    if marcha.posto then
        marcha.posto = nil
        nat("PED::_CLEAR_PED_MOVE_RATE_OVERRIDE", "h->", eu.jog)
    end
    marcha.atual = 1
end
local function cuidar_ritmo(dt: number)
    if not eu.pe or eu.nadando or eu.ar or eu.subindo or eu.solto or E.missao == true or E.animando == true then
        soltar_ritmo()
        return
    end
    local alvo = clamp(E.passo or 1, 0.6, 1)
    if CFG.peso_ao_andar then
        local v = eu.v
        -- arrancada: sair do lugar e disparar levam um tempo, maior para quem pesa mais
        local andando, correndo = v > 0.5, v > 4.4
        if (andando and not marcha.andando) or (correndo and not marcha.correndo) then
            marcha.arr = min(marcha.arr, if eu.mulher then 0.93 else 0.88)
        end
        if v < 0.3 then marcha.andando = false elseif andando then marcha.andando = true end
        if v < 3.4 then marcha.correndo = false elseif correndo then marcha.correndo = true end
        marcha.arr = min(1, marcha.arr + dt * (if eu.mulher then 0.16 else 0.13))
        alvo *= marcha.arr
        -- ladeira e escada: subindo cansa, descendo segura um pouco
        local inclina = if v > 0.8 then clamp(eu.vz / v, -0.8, 0.8) else 0
        marcha.rampa += (inclina - marcha.rampa) * clamp(dt * 3, 0, 1)
        if marcha.rampa > 0.06 then alvo *= 1 - min(marcha.rampa, 0.6) * 0.28 elseif marcha.rampa < -0.12 then alvo *= 1 - min(-marcha.rampa, 0.6) * 0.10 end
        alvo *= (PISO[piso.tipo] or PISO.duro)[2]
        if (E.molhado or 0) > 40 then alvo *= 1 - (E.molhado - 40) / 60 * 0.04 end
        if ficha() then alvo *= (ARMA[eu.grupo] or ARMA_PADRAO)[6] end
        if eu.vida < 0.4 then alvo *= 1 - (0.4 - eu.vida) * 0.4 end
        if (FER.perna or 0) > 0.15 then alvo *= 1 - 0.2 * FER.perna end -- perna machucada
        if agora < marcha.manco_ate then alvo *= 1 - marcha.manco * clamp((marcha.manco_ate - agora) / 3, 0, 1) end
        if marcha.arr >= 1 and corpo.susto > 0.5 and corpo.folego < 0.6 then alvo *= 1.02 end -- adrenalina
    end
    marcha.atual += (clamp(alvo, 0.62, 1.03) - marcha.atual) * clamp(dt * 7, 0, 1)
    local r = floor(marcha.atual * 100 + 0.5) / 100
    if r >= 0.995 and r <= 1.005 then
        if marcha.posto then soltar_ritmo() end
    elseif marcha.posto ~= r then
        marcha.posto = r
        nat("PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", eu.jog, r)
    end
end

-- ------------------------------------------------------------------ queda, escorregao e chao firme
local queda: any = { ar = false, pior = 0, desde = 0, prox_escorrega = 60, prox_vento = 0, dir = nil, firme = nil, prox_firme = 0, conferiu = 0 }
local ped_queda = buffer.create(128)
local function derrubar(ms: number)
    buffer.fill(ped_queda, 0, 0)
    buffer.writeu32(ped_queda, 0, 0x1D381118) -- tombo simples (o mesmo que o jogo usa)
    buffer.writei32(ped_queda, 4, floor(ms))
    buffer.writei32(ped_queda, 8, floor(ms * 1.3))
    return nat("PED::_REQUEST_RAGDOLL_FOR_PED", "h,buf->b", eu.jog, ped_queda)
end
local function piso_molhado(): boolean
    if eu.dentro or E.abrigado == true then return false end
    return (E.pista or 0) > 0.45 and (piso.tipo == "duro" or piso.tipo == "metal" or piso.tipo == "madeira")
end
local function cuidar_queda(dt: number)
    if eu.ar and not eu.nadando and not eu.carro then
        if not queda.ar then queda.ar, queda.pior, queda.desde = true, 0, agora end
        queda.pior = min(queda.pior, eu.vz)
    elseif queda.ar then
        queda.ar = false
        local q = -queda.pior
        if eu.pe and q > 2.2 and not eu.nadando then
            vibrar(55 + min(q, 12) * 14, (q - 1.4) * 24 * eu.massa)
            corpo.folego = min(1, corpo.folego + 0.02 * q)
            if q > 7.6 then -- queda de uns 3 m para cima: machuca a perna
                marcha.manco = clamp((q - 6) * 0.05, 0.08, 0.24)
                marcha.manco_ate = agora + clamp((q - 6) * 4, 6, 22)
                corpo.susto = min(1, corpo.susto + 0.3)
            end
        end
    end
    if not eu.pe or eu.ar or eu.solto or eu.nadando or E.missao == true or E.animando == true then queda.dir = nil; return end
    -- correndo no molhado e virando de repente
    local v = eu.v
    if v > 4.6 then
        local dir = math.atan2(eu.vy, eu.vx)
        if queda.dir then
            local d = abs(dir - queda.dir)
            if d > math.pi then d = 6.2832 - d end
            local giro = d / dt
            if CFG.escorregar and giro > 2.6 and giro < 14 and agora > queda.prox_escorrega and piso_molhado() and rand() < dt * 0.5 then
                queda.prox_escorrega = agora + 600
                if derrubar(850) then vibrar(220, 170) end
            end
        end
        queda.dir = dir
    else
        queda.dir = nil
    end
    -- furacao: rajada derruba quem esta no aberto
    local w = E.vento or 0
    if CFG.vento_derruba and w > 31 and E.abrigado ~= true and not eu.dentro and agora > queda.prox_vento then
        queda.prox_vento = agora + 1
        if rand() < clamp((w - 30) / 260, 0, 0.12) * (if v > 1 then 1.5 else 0.7) then
            queda.prox_vento = agora + 25
            local a = math.rad((E.dir or 90) + 180) -- para onde o vento vai
            if derrubar(900) then
                nat("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", eu.jog, eu.vx + sin(a) * 3.4, eu.vy + cos(a) * 3.4, 1.0)
                vibrar(400, 200)
            end
        end
    end
end
local function rede_do_chao()
    if not CFG.rede_de_seguranca or eu.carro or E.missao == true then return end
    if eu.pe and not eu.ar and not eu.nadando and not eu.solto and not eu.subindo then
        if agora >= queda.prox_firme then
            queda.prox_firme = agora + 0.5
            local ok, alt = nat("ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND", "h,b->f32", eu.jog, false)
            if ok and type(alt) == "number" and alt > -0.3 and alt < 2.2 then queda.firme = { x = eu.x, y = eu.y, z = eu.z, em = agora } end
        end
        return
    end
    local f = queda.firme
    if not f or not eu.ar or agora - f.em > 25 or agora - queda.desde < 1.1 or eu.z > f.z - 5 or agora < queda.conferiu then return end
    queda.conferiu = agora + 0.3
    -- caiu mais de 5 m: existe chao por cima da cabeca, no nivel de onde veio, e nenhum embaixo?
    local cima = altura_chao(eu.x, eu.y, f.z + 1.5)
    if not cima or cima < eu.z + 3 then return end
    if altura_chao(eu.x, eu.y, eu.z + 0.3) ~= nil or altura_agua(eu.x, eu.y, eu.z) ~= nil then return end
    log(string.format("caiu por dentro do chao em %.0f, %.0f, %.0f: de volta ao lugar firme", eu.x, eu.y, eu.z))
    nat("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", f.x, f.y, f.z)
    nat("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", eu.jog, 0, 0, 0)
    nat("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", eu.jog, f.x, f.y, f.z + 0.15, false, false, false, 0.0)
    queda.ar, queda.pior = false, 0
end

-- ------------------------------------------------------------------ folego, susto e coracao
local function cuidar_corpo(dt: number)
    local v = eu.v
    local pe = eu.pe or eu.nadando
    if pe and v > 4.6 then corpo.folego += dt / (if eu.mulher then 26 else 24)
    elseif pe and v > 2.4 then corpo.folego += (0.45 - corpo.folego) * dt / 40
    elseif eu.nadando then corpo.folego += (0.5 - corpo.folego) * dt / 30
    else corpo.folego -= dt / (if v > 0.5 then 34 else 20) end
    local piso_folego = if (E.energia or 100) < 15 then 0.25 else 0
    corpo.folego = clamp(corpo.folego, piso_folego, 1)
    if eu.vida < corpo.vida_antes - 0.02 then corpo.susto = min(1, corpo.susto + 0.45) end
    corpo.vida_antes = eu.vida
    corpo.susto = max(0, corpo.susto - dt / 40)
    corpo.frio = if type(E.corpo) == "number" then clamp((35.9 - E.corpo) / 1.6, 0, 1) else 0
    -- coracao: sente quando esta muito ferido, sem ar ou no susto
    local fraco = clamp((0.30 - eu.vida) / 0.30, 0, 1)
    local forte = max(fraco, (corpo.susto - 0.55) * 1.6, (corpo.folego - 0.85) * 3)
    if forte > 0.08 and agora >= corpo.batida and eu.vida > 0 then
        local bpm = 78 + 75 * clamp(max(corpo.susto, corpo.folego * 0.9, fraco * 0.6), 0, 1)
        corpo.batida = agora + 60 / bpm
        vibrar(70, 34 + 46 * forte)
        corpo.segunda = agora + 0.27
        if fraco > 0.1 then
            ouvir()
            tocar("coracao.wav", ouvido.x, ouvido.y, ouvido.z, 0.25 + 0.45 * fraco, 50, 400)
        end
    end
    if corpo.segunda and agora >= corpo.segunda then
        corpo.segunda = nil
        vibrar(45, 26 + 26 * forte)
    end
    -- tremer de frio
    if corpo.frio > 0.1 and agora >= (corpo.prox_frio or 0) then
        corpo.prox_frio = agora + 0.18 + rand() * 0.5
        vibrar(40, 24 + 30 * corpo.frio)
    end
end
local function balanco(): number -- quanto a camera balanca agora
    if not CFG.folego_na_mira then return 0 end
    local f, s = corpo.folego, corpo.susto
    if eu.mira and ficha() then
        local b = 0.07 + 0.50 * f * f + 0.24 * s + 0.22 * corpo.frio + (if eu.vida < 0.4 then (0.4 - eu.vida) * 0.7 else 0)
        if (E.energia or 100) < 15 then b += 0.12 end
        if eu.v > 1 then b += 0.10 end
        return clamp(b, 0, 1.1)
    end
    return if eu.pe then 0.16 * f * f + 0.10 * clamp((s - 0.4) * 1.6, 0, 1) else 0
end

-- ------------------------------------------------------------------ mao: pegar e largar um objeto
local mao = { h = nil :: any, prox = 0.0 }
local function cuidar_mao()
    if agora < mao.prox then return end
    mao.prox = agora + 0.1
    local ok, h = nat("ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND", "h->h", eu.jog)
    local novo = if ok and vise.native.handle_valid(h) then h else nil
    if novo ~= mao.h then
        if novo and eu.arma == DESARMADO then vibrar(45, 46) end -- a mao fechou em alguma coisa
        mao.h = novo
    end
end

-- ------------------------------------------------------------------ vento e ressaca
local function cuidar_sons(ativo: boolean)
    local w, onda = E.vento or 0, E.onda or 0
    local vv, vm = 0, 0
    if ativo and CFG.som_de_vento_e_mar and E.sons ~= false then
        if w > 12.5 then
            vv = clamp((w - 11) / 24, 0, 1) * 0.95
            if E.olho == true then vv = 0 end -- olho do furacao: silencio
            if E.abrigado == true or eu.dentro then vv *= 0.28 elseif eu.carro then vv *= 0.45 end
        end
        if onda >= 0.9 and mar.d < 400 then
            local dx, dy = mar.x - eu.x, mar.y - eu.y
            local d = sqrt(dx * dx + dy * dy)
            vm = clamp((onda - 0.6) / 2.6, 0.12, 1) * clamp(1 - d / 170, 0, 1) ^ 1.3
            if E.abrigado == true or eu.dentro then vm *= 0.25 elseif eu.carro then vm *= 0.5 end
            if d > 1 then mar.ux, mar.uy = dx / d, dy / d end
        end
    end
    local a = math.rad(E.dir or 90)
    cuidar_laco(vento, vv, sin(a), cos(a), 24)
    cuidar_laco(ressaca, vm, mar.ux, mar.uy, 20)
end

-- ------------------------------------------------------------------ leituras espacadas
local prox: any = { estado = 0, rapido = 0, lento = 0, pernas = 0 }
local function trocou_personagem(jog: any)
    eu.jog = jog
    marcha.posto, marcha.atual, marcha.arr = nil, 1, 1
    queda.ar, queda.firme, queda.dir = false, nil, nil
    corpo.vida_antes = 2
    mao.h = nil
    prox.pernas, prox.lento, prox.rapido = 0, 0, 0
end
local function leituras()
    local jog = eu.jog
    if agora >= prox.estado then prox.estado = agora + 0.25; ler_estado() end
    if agora >= prox.lento then
        prox.lento = agora + 0.6
        local ok, h = nat("PED::IS_PED_MALE", "h->b", jog)
        eu.mulher = ok and h == false
        eu.massa = if eu.mulher then 0.74 else 1.0 -- ~61 kg e ~83 kg
        local ok2, i = nat("INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", jog)
        eu.dentro = ok2 and type(i) == "number" and i ~= 0
        local ok3, id = nat("PLAYER::PLAYER_ID", "->i32")
        if ok3 and type(id) == "number" then eu.id = id end
        ler_arma()
    end
    if agora >= prox.rapido then
        prox.rapido = agora + 0.1
        eu.pe = sim("PED::IS_PED_ON_FOOT", jog)
        local ok, c = nat("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", jog, false, false, false)
        eu.carro = ok and c == true
        eu.nadando = sim("PED::IS_PED_SWIMMING", jog)
        eu.subindo = sim("PED::IS_PED_CLIMBING", jog)
        eu.solto = sim("PED::IS_PED_RAGDOLL", jog)
        local ok2, v = nat("ENTITY::GET_ENTITY_HEALTH", "h->i32", jog)
        local ok3, m = nat("ENTITY::GET_ENTITY_MAX_HEALTH", "h,b->i32", jog, false)
        if ok2 and ok3 and type(v) == "number" and type(m) == "number" and m > 0 then eu.vida = clamp(v / m, 0, 1) end
        local ok4, mi = nat("PLAYER::IS_PLAYER_FREE_AIMING", "i32->b", eu.id)
        eu.mira = ok4 and mi == true
        if CFG.eco_dos_tiros and eu.mira and ficha() and agora > lugar.prox then sondar_lugar() end
    end
    if CFG.pes_no_chao and agora >= prox.pernas and eu.pe then
        prox.pernas = agora + 5
        nat("PED::SET_PED_LEG_IK_MODE", "h,i32->", jog, 2)
        if E.missao ~= true then
            nat("PED::SET_PED_CAN_ARM_IK", "h,b->", jog, true)
            nat("PED::SET_PED_CAN_HEAD_IK", "h,b->", jog, true)
        end
    end
end

local function parte(nome: string, f: (...any) -> (), ...: any)
    local d = falhas[nome]
    if d and d.ate > agora then return end
    local ok, e = pcall(f, ...)
    if not ok then
        d = d or { n = 0, vezes = 0, ate = 0 }
        falhas[nome] = d
        d.vezes += 1
        d.ate = if d.vezes >= 5 then math.huge else agora + 5
        log("erro em " .. nome .. (if d.vezes >= 5 then " (desligado): " else ": ") .. tostring(e))
    end
end

local passar_tempo = require("leonida_relogio")(nat)
vise.on_tick(function()
    local passou, andando
    agora, passou, andando = passar_tempo()
    local dt = clamp(passou, 0.001, 0.1)
    local ok, jog = nat("PLAYER::PLAYER_PED_ID", "->h")
    if not ok or not vise.native.handle_valid(jog) then return end
    if jog ~= eu.jog then trocou_personagem(jog) end
    local ok2, x, y, z = nat("ENTITY::GET_ENTITY_COORDS", "h,b->v3", jog, true)
    if not ok2 or type(x) ~= "number" then return end
    eu.x, eu.y, eu.z = x, y, z
    parte("leituras", leituras)
    if E.parado == true or not andando then parte("sons", cuidar_sons, false); return end -- jogo pausado
    local ok3, vx, vy, vz = nat("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", jog, 0)
    if ok3 and type(vx) == "number" then eu.vx, eu.vy, eu.vz, eu.v = vx, vy, vz, sqrt(vx * vx + vy * vy) end
    eu.ar = not eu.carro and sim("ENTITY::IS_ENTITY_IN_AIR", jog)
    if eu.pe and agora >= piso.prox and (eu.v > 0.3 or piso.hash == 0) then parte("piso", sondar_piso) end
    if eu.z < 40 then parte("mar", procurar_mar) else mar.d = 1e6 end
    parte("queda", cuidar_queda, dt)
    parte("rede", rede_do_chao)
    parte("passos", cuidar_passos, dt)
    parte("tiros", cuidar_tiros, dt)
    parte("tranco", cuidar_tranco, dt)
    parte("corpo", cuidar_corpo, dt)
    parte("ritmo", cuidar_ritmo, dt)
    parte("camera", cuidar_camera, balanco(), dt)
    parte("mao", cuidar_mao)
    parte("sons", cuidar_sons, true)
end)

-- o que os outros scripts podem perguntar
local AREIAS = { areia = true, areia_molhada = true }
pcall(vise.exports.provide, "leonida.sentidos", function()
    return { piso = piso.tipo, material = piso.hash, areia = AREIAS[piso.tipo] == true, mar = mar.d, mar_x = mar.x, mar_y = mar.y, mar_z = mar.nivel, ux = mar.ux, uy = mar.uy,
        lugar = lugar.tipo, folego = corpo.folego, susto = corpo.susto, passos = pes.n, ritmo = marcha.atual, tiro_ha = agora - tiro.ultimo, explosao_ha = agora - explodiu }
end)
vise.on_unload(function()
    if eu.jog then soltar_ritmo() end
    if cam.ligado then nat("CAMERA::STOP_GAMEPLAY_CAM_SHAKING", "b->", true) end
    for _, l in ipairs({ vento, ressaca }) do
        if l.voz then pcall(vise.audio.stop, l.voz.id) end
        if l.velha then pcall(vise.audio.stop, l.velha.id) end
    end
    pcall(vise.exports.revoke, "leonida.sentidos")
end)
pcall(function()
    (vise :: any).__bancada.sentidos = { eu = eu, CFG = CFG, corpo = corpo, marcha = marcha, mar = mar, piso = piso, lugar = lugar, tranco = tranco,
        tiro = tiro, queda = queda, pes = pes, cam = cam, vento = vento, ressaca = ressaca, estado = function() return E end }
end)
log("carregado: passos no controle, peso, queda, tiro, eco, vento e mar")
