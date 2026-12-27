-- Leonida Viva: ferimentos (24/12/2026). Script proprio.
--  * Tiro, batida, queda, destroco no vento, briga, mordida e fogo deixam marca no lugar certo do corpo.
--  * Corte sangra: a vida escorre aos poucos, pinga no chao e para sozinho se for pequeno; o grande so com
--    curativo. Perna machucada manca, gasta mais folego e leva dias (do jogo) para sarar.
--  * Curativo sozinho, sem botao: parado alguns segundos em casa, na farmacia, no mercado ou no posto; ou
--    usando o kit medico do proprio jogo. Ferido feio na rua, alguem chama a ambulancia.
--  * Hospital: a enfermeira vem ate voce e trata tudo (pontos, limpeza, vida cheia). Nao cobra nada.
--  * Corte sem cuidado por mais de um dia inflama. Cada personagem tem os seus ferimentos, guardados.
-- As barras (leonida_barras), o passo (leonida_sentidos) e o app leem isto em "leonida.ferimentos".
-- Em missao e com o modo sobrevivencia desligado nada acontece e nada fica preso no personagem.

local CFG = {
    ferimentos = true,
    ambulancia = true,     -- ferido feio na rua: alguem chama o socorro
    enfermeira = true,     -- atendimento no hospital com gente de verdade
    dias_perna = 3.0,      -- dias do jogo para uma perna bem machucada sarar sem cuidado
}

local B = require("leonida_base")("Ferimentos")
local seguro = require("leonida_seguro")("ferimentos", function() return B.agora end, B.log)
local nat, sim, eu, dist, clamp, log, T = B.nat, B.sim, B.eu, B.dist, B.clamp, B.log, B.T
local rand, floor, min, max, abs = math.random, math.floor, math.min, math.max, math.abs

-- parte do corpo: nome, osso para o sangue
local PARTE: { [string]: any } = {
    cabeca = { "na cabeça", "on your head", 21030 }, tronco = { "no corpo", "on your body", 14412 },
    braco_e = { "no braço esquerdo", "on your left arm", 37873 }, braco_d = { "no braço direito", "on your right arm", 46065 },
    perna_e = { "na perna esquerda", "on your left leg", 65478 }, perna_d = { "na perna direita", "on your right leg", 6884 },
}
local OSSO: { [number]: string } = {}
for parte, l in pairs({
    cabeca = { 21030, 14283, 14284, 14285, 31086, 39317, 12844 }, tronco = { 14410, 14411, 14412, 14413, 14414, 14415, 56200, 11569, 30226, 54802, 23553, 24816, 24817, 24818, 57597, 11816, 64729, 10706 },
    braco_e = { 37873, 53675, 34606, 45509, 61163, 18905, 37709 }, braco_d = { 46065, 54187, 22798, 40269, 28252, 57005, 7966 },
    perna_e = { 65478, 55120, 45454, 53081, 58271, 63931, 14201, 2108 }, perna_d = { 6884, 43312, 33646, 41273, 51826, 36864, 52301, 20781 },
}) do for _, o in ipairs(l) do OSSO[o] = parte end end
local NOME: { [string]: any } = {
    tiro = { "Tiro", "Gunshot wound" }, batida = { "Pancada", "Impact injury" }, tombo = { "Machucado da queda", "Fall injury" }, corte = { "Corte", "Cut" },
    briga = { "Hematoma", "Bruise" }, mordida = { "Mordida", "Bite" }, fogo = { "Queimadura", "Burn" },
}

-- ------------------------------------------------------------------ guardado: uma lista por personagem
local guardado: any = vise.storage.get("ferimentos")
if type(guardado) ~= "table" or guardado.v ~= 1 then guardado = { v = 1, m = {}, f = {} } end
local quem = "m"
local function lista(): { any } return guardado[quem] end
local sujo, prox_guardar = false, 0.0
local function guardar(ja: boolean?)
    if not sujo or (not ja and B.agora < prox_guardar) then return end
    prox_guardar, sujo = B.agora + 20, false
    pcall(vise.storage.set, "ferimentos", guardado)
end
local function horas(): number? -- relogio do jogo em horas corridas
    local n, h = tonumber(B.E.num), tonumber(B.E.hf)
    return if n and h then n * 24 + h else nil
end

-- ------------------------------------------------------------------ o resumo que o resto do mod le
local R: any = { sangra = 0.0, perna = 0.0, dor = 0.0, braco = 0.0, n = 0 }
local function somar()
    local s, pior, perna, dor, braco = 0.0, 0.0, 0.0, 0.0, 0.0
    for _, f in ipairs(lista()) do
        s += f.s * 0.4
        pior = max(pior, f.s)
        local g = f.g * (if f.ok then 0.6 else 1)
        if f.p == "perna_e" or f.p == "perna_d" then perna = max(perna, g) end
        if f.p == "braco_e" or f.p == "braco_d" then braco = max(braco, g) end
        dor = max(dor, g * 0.8 + (if f.inf then 0.3 else 0))
    end
    R.sangra, R.perna, R.dor, R.braco, R.n = clamp(s + pior * 0.6, 0, 1), clamp(perna, 0, 1), clamp(dor, 0, 1), clamp(braco, 0, 1), #lista()
end
local function descrever(f: any): string return T(NOME[f.t][1], NOME[f.t][2]) .. " " .. T(PARTE[f.p][1], PARTE[f.p][2]) end

-- ------------------------------------------------------------------ o que aparece no corpo
local corpo = { manco = 0.0, sangue = 0.0, jog = nil :: any }
local function aplicar(ligado: boolean)
    local jog = eu.jog
    if not jog then return end
    if corpo.jog ~= jog then corpo.jog, corpo.manco, corpo.sangue = jog, 0, 0 end
    local manco = if ligado and R.perna > 0.2 then floor(R.perna * 5 + 0.5) / 5 else 0
    if manco ~= corpo.manco and seguro.pode("mancar") then
        corpo.manco = manco
        nat("PED::_FAKE_SET_PED_LOCO_INJURED", "h,b,f32->", jog, manco > 0, manco)
    end
    local sangue = if ligado and R.sangra > 0.08 then floor(R.sangra * 5 + 0.7) / 5 else 0
    if sangue ~= corpo.sangue and seguro.pode("sangue") then
        local pior = nil
        for _, f in ipairs(lista()) do if not pior or f.s > pior.s then pior = f end end
        if sangue > 0 and pior then nat("PED::_SET_BLEEDING_WOUND_EFFECT_ON_PED", "h,i32,i32,v3,v3,f32->", jog, 2, PARTE[pior.p][3], 0, 0.1, 0, 0, 0, -1, min(sangue, 1)) end
        nat("PED::_UPDATE_BLEEDING_WOUND_EFFECT_ON_PED", "h,f32->", jog, min(sangue, 1))
        corpo.sangue = sangue
    end
end

-- ------------------------------------------------------------------ vida do jogo
local vida = { v = -1, m = 0, prox = 0.0, acum = 0.0, acum_ate = 0.0, morto = false, fome = 0.0, sede = 0.0, comeu = -1e9, kit = -1e9, vz = 0.0, rapido = -1e9, cai = -1e9 }
local function ler_vida(): (number?, number)
    local o1, v = nat("ENTITY::GET_ENTITY_HEALTH", "h->i32", eu.jog)
    local o2, m = nat("PED::GET_PED_MAX_HEALTH", "h->i32", eu.jog)
    if not o1 or not o2 or type(v) ~= "number" or type(m) ~= "number" or m <= 0 then return nil, 0 end
    return v, m
end
local function por_vida(v: number) nat("ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", eu.jog, floor(v), B.NADA, false, false); vida.v = floor(v) end

-- ------------------------------------------------------------------ tratar
local function curativo(onde: string): boolean
    local fez = false
    for _, f in ipairs(lista()) do if not f.ok then f.ok, fez = true, true; f.s = if f.t == "tiro" and f.g > 0.5 then min(f.s, 0.06) else 0; f.inf = nil end end
    if not fez then return false end
    somar(); sujo = true
    log("curativo feito (" .. onde .. ")")
    return true
end
local function hospital(silencio: boolean?)
    local l = lista()
    if #l == 0 and not silencio then return end
    for i = #l, 1, -1 do
        local f = l[i]
        f.ok, f.s, f.inf, f.g, f.hosp = true, 0, nil, f.g * (if f.hosp then 1 else 0.4), true
        if f.g < 0.12 then table.remove(l, i) end
    end
    somar(); sujo = true
    nat("PED::CLEAR_PED_BLOOD_DAMAGE", "h->", eu.jog)
    nat("PED::_RESET_PED_LIMB_HEALTH", "h->", eu.jog)
    if not silencio then
        vida.subir = true -- a vida volta ate o fim em poucos segundos
        B.aviso("toast", T("Hospital", "Hospital"), if #l > 0 then T("Pontos, limpeza e remédio. Pega leve por um ou dois dias.", "Stitches, cleaning and meds. Take it easy for a day or two.")
            else T("Tudo limpo e tratado. Pode ir.", "All cleaned and treated. You're good to go."), 7)
        log("tratado no hospital")
    end
    guardar(true)
end

-- ------------------------------------------------------------------ apareceu um ferimento
local SEM_OSSO: { [string]: { string } } = {
    tiro = { "tronco", "braco_e", "braco_d", "perna_e", "perna_d" }, batida = { "tronco", "braco_e", "braco_d", "cabeca", "perna_e" }, tombo = { "perna_e", "perna_d", "perna_d", "perna_e", "braco_e" },
    corte = { "braco_e", "braco_d", "cabeca", "perna_e" }, briga = { "cabeca", "tronco" }, mordida = { "perna_e", "perna_d", "braco_d" }, fogo = { "braco_e", "braco_d", "tronco" },
}
local bosso = buffer.create(16)
local function onde_pegou(tipo: string): string
    buffer.fill(bosso, 0, 0)
    local ok, tem = nat("PED::GET_PED_LAST_DAMAGE_BONE", "h,buf->b", eu.jog, bosso)
    if ok and tem == true and tipo ~= "tombo" then
        local o = buffer.readi32(bosso, 0)
        if OSSO[o] then return OSSO[o] end
        if o ~= 0 then log("osso ainda sem nome: " .. o) end
    end
    local l = SEM_OSSO[tipo]
    return l[rand(1, #l)]
end
local function ferir(q: number, tipo: string)
    local p = onde_pegou(tipo)
    local g, s = 0.2, 0.0
    if tipo == "tiro" then g, s = clamp(q * 2.2, 0.35, 1), clamp(q * 2, 0.3, 1)
    elseif tipo == "batida" then g, s = clamp(q * 1.8, 0.2, 1), if q > 0.2 then 0.35 else 0.1
    elseif tipo == "tombo" then g, s = clamp(q * 2, 0.25, 1), if q > 0.25 then 0.22 else 0.06
    elseif tipo == "corte" then g, s = clamp(q * 1.8, 0.2, 0.9), clamp(q * 1.8, 0.2, 0.8)
    elseif tipo == "briga" then g, s = clamp(q * 1.2, 0.15, 0.6), if q > 0.18 then 0.12 else 0
    elseif tipo == "mordida" then g, s = clamp(q * 2, 0.3, 1), clamp(q * 2, 0.35, 0.9)
    else g = clamp(q * 1.6, 0.2, 0.8) end
    local l = lista()
    local f = nil
    for _, o in ipairs(l) do if o.p == p then f = o; break end end
    if f then -- o mesmo lugar outra vez: piora
        f.g, f.s, f.ok, f.hosp = min(1, max(f.g, g) + 0.1), min(1, f.s + s), false, nil
        if g > 0.3 then f.t = tipo end
    else
        f = { t = tipo, p = p, g = g, s = s, ok = false, h = 0 }
        table.insert(l, f)
        if #l > 6 then table.sort(l, function(a, b) return a.g > b.g end); table.remove(l) end
    end
    f.g0 = max(f.g0 or 0, f.g)
    somar(); sujo = true
    log(string.format("%s em %s: gravidade %.0f%%, sangue %.0f%% (perdeu %.0f%% da vida)", tipo, p, f.g * 100, f.s * 100, q * 100))
    if f.s > 0.16 then
        B.dica("sangra", descrever(f), T("Está sangrando. Faça um curativo: fique parado alguns segundos em casa, na farmácia, no mercado ou no posto, ou use um kit médico.",
            "You're bleeding. Patch it up: stand still for a few seconds at home, a pharmacy, a store or a gas station, or use a medkit."), 90, 7)
    elseif f.g > 0.45 and (p == "perna_e" or p == "perna_d") then
        B.dica("perna", descrever(f), T("Você vai mancar por alguns dias. No hospital sara bem mais rápido.", "You'll limp for a few days. A hospital makes it heal much faster."), 120, 7)
    end
end
-- por que a vida caiu?
local function causa(q: number): string?
    if sim("FIRE::IS_ENTITY_ON_FIRE", eu.jog) then return "fogo" end
    if (B.E.tornado or 1e6) < 400 or (B.E.vento or 0) > 24 then return "corte" end -- destroco voando
    if B.agora - vida.cai < 1.2 then return if q >= 0.03 then "tombo" else nil end
    if eu.carro then return if B.agora - vida.rapido < 1.5 then "batida" elseif (B.S.tiro_ha or 1e9) < 1.5 then "tiro" else "batida" end
    local carro = sim("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ANY_VEHICLE", eu.jog)
    local gente = sim("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ANY_PED", eu.jog)
    nat("ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY", "h->", eu.jog)
    if carro then return "batida" end
    if (B.S.tiro_ha or 1e9) < 1.5 then return "tiro" end
    if (B.S.explosao_ha or 1e9) < 1.5 then return "corte" end
    if gente then
        for _, h in ipairs(B.listar("gente", eu.x, eu.y, eu.z, 5, 8)) do
            local ok, humano = nat("PED::IS_PED_HUMAN", "h->b", h)
            if h ~= eu.jog and ok and humano == false then return "mordida" end
        end
        return "briga"
    end
    return nil -- fome, sede, afogamento: nao deixa ferida
end
local PISO: { [string]: number } = { tiro = 0.03, batida = 0.05, tombo = 0.04, corte = 0.05, briga = 0.06, mordida = 0.05, fogo = 0.06 }
local function olhar_vida(dt: number)
    -- caindo ou correndo: explica o proximo tranco
    local o1, _, _, vz = nat("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", eu.jog, 0)
    if o1 and type(vz) == "number" and vz < -5.5 then vida.cai = B.agora end
    if eu.carro and eu.v > 9 then vida.rapido = B.agora end
    if B.agora < vida.prox then return end
    vida.prox = B.agora + 0.1
    local v, m = ler_vida()
    if not v then return end
    local fome, sede = tonumber(B.E.fome) or 0, tonumber(B.E.sede) or 0
    if fome > vida.fome + 1 or sede > vida.sede + 1 or (tonumber(B.E.comeu) or 1e9) < 1.5 then vida.comeu = B.agora end
    vida.fome, vida.sede = fome, sede
    local kit = (tonumber(B.E.kit) or 1e9) < 1.5 and B.agora - vida.kit > 8 -- o kit medico do jogo na mao
    if v <= 0 or sim("ENTITY::IS_ENTITY_DEAD", eu.jog) then vida.morto = true; vida.v = v; return end
    if vida.morto then -- acordou no hospital
        vida.morto, vida.v, vida.m = false, v, m
        hospital(true)
        return
    end
    if vida.v < 0 or vida.m ~= m then vida.v, vida.m = v, m; return end
    local d = (vida.v - v) / m
    vida.v = v
    if kit then vida.kit = B.agora end
    if (kit or d <= -0.06 and not vida.subir and B.agora - vida.comeu > 4) and #lista() > 0 then -- usou o kit, ou a vida subiu de uma vez
        if curativo("kit medico") then B.aviso("toast", T("Curativo feito", "Wound dressed"), T("O sangue parou. Agora é descansar.", "The bleeding stopped. Now get some rest."), 5) end
        return
    end
    if d <= 0 then return end
    if d >= 0.03 or vida.acum > 0 then
        vida.acum += d
        if vida.acum_ate == 0 then vida.acum_ate = B.agora + 0.45 end -- um tranco so, mesmo que a vida caia em dois tempos
    elseif (B.E.tornado or 1e6) < 400 then
        vida.acum += d
        if vida.acum_ate == 0 then vida.acum_ate = B.agora + 2.5 end
    end
end
local function fechar_golpe()
    if vida.acum_ate == 0 or B.agora < vida.acum_ate then return end
    local q = vida.acum
    vida.acum, vida.acum_ate = 0.0, 0.0
    local c = causa(q)
    if c and q >= PISO[c] then ferir(q, c) end
end

-- ------------------------------------------------------------------ sangrar, sarar, inflamar
local relogio = { h = nil :: number?, prox = 0.0, deve = 0.0, poca = 0.0 }
local function passar(dt: number)
    local l = lista()
    if #l == 0 then relogio.h = horas(); return end
    -- sangue: a vida escorre; parado estanca mais depressa
    if R.sangra > 0.02 and vida.v > 0 and vida.m > 0 then
        relogio.deve += R.sangra * 0.0035 * vida.m * dt * (if eu.v > 3 then 1.4 else 1)
        -- cada ponto perdido faz o jogo guardar o celular: com ele na mao a conta espera (e para em 3 pontos)
        if select(2, pcall(function() return (vise :: any).gameui.phone.is_open() end)) == true then relogio.deve = min(relogio.deve, 3)
        elseif relogio.deve >= 1 then
            local n = floor(relogio.deve)
            relogio.deve -= n
            local piso = if B.E.pode_morrer == true then 0 else floor(vida.m * 0.1)
            if vida.v - n >= piso then por_vida(vida.v - n) end
        end
        if R.sangra > 0.45 and eu.pe and eu.v < 0.3 then
            relogio.poca += dt
            if relogio.poca > 9 and seguro.pode("poca") then relogio.poca = -30; nat("GRAPHICS::_ADD_BLOOD_POOLS_FOR_PED", "h->", eu.jog) end
        else relogio.poca = min(relogio.poca, 0) end
    end
    local estanca = dt / (if eu.v > 3 then 620 elseif eu.v > 0.6 then 330 else 210)
    local h = horas()
    local dh = if h and relogio.h then clamp(h - relogio.h, 0, 72) else 0 -- dormir tambem conta
    relogio.h = h
    local mudou = false
    for i = #l, 1, -1 do
        local f = l[i]
        if f.s > 0 then
            local preso = if not f.ok and f.g > 0.6 then 0.22 else 0 -- corte fundo so para com curativo
            f.s = max(f.s - estanca - (if f.ok then dt / 60 else 0) - dh * 0.05, min(f.s, preso))
            if f.s < 0.02 then f.s = 0 end
            mudou = true
        end
        if dh > 0 then
            f.h = (f.h or 0) + dh
            local perna = f.p == "perna_e" or f.p == "perna_d"
            local dias = (if perna then CFG.dias_perna else 2.0) * (0.4 + (f.g0 or f.g)) * (if f.ok then 0.55 else 1) * (if f.inf then 1.8 else 1)
            f.g -= dh / 24 / dias
            if not f.ok and not f.inf and f.h > 24 and f.g > 0.2 and (f.t == "corte" or f.t == "tiro" or f.t == "mordida") then
                f.inf = true
                B.dica("inflamou", descrever(f), T("O machucado inflamou. Passe na farmácia ou no hospital.", "The wound got infected. Visit a pharmacy or a hospital."), 300, 7)
            end
            if f.g <= 0.05 then table.remove(l, i) end
            mudou = true
        end
    end
    if mudou then somar(); sujo = true end
end

-- ------------------------------------------------------------------ onde se tratar
local HOSPITAL = { -- "GTA VI Landmarks Data", gtadb.org e colaboradores, CC BY 4.0 (posicoes aproximadas)
    { -2958.1, 4498.4 }, { -1418.0, 2873.2 }, { -6876.5, -123.4 }, { -2004.1, -5189.8 }, { -4872.5, -3423.2 }, { 1036.6, 2105.6 }, { -1052.9, 912.1 }, { -1176.5, 1070.5 },
}
local FARMACIA = { { 1764.9, 852.6 }, { 1878.8, 958.6 }, { 1749.8, 1292.0 }, { 1450.1, 488.8 }, { -1217.0, 1053.1 }, { -1093.7, 6483.6 } }
local function perto_de(l: { any }, r: number): boolean
    for _, p in ipairs(l) do if abs(p[1] - eu.x) < r and abs(p[2] - eu.y) < r and dist(p[1], p[2], eu.x, eu.y) < r then return true end end
    return false
end
local parado = 0.0
local atendimento: any = nil
local function chamar_enfermeira(): boolean
    if not CFG.enfermeira or not B.elenco or B.criando() > 0 or not seguro.pode("enfermeira") then return false end
    for _ = 1, 6 do
        local a, r = rand() * 6.2832, 13 + rand() * 14
        local x, y, z = B.calcada(eu.x + math.cos(a) * r, eu.y + math.sin(a) * r, eu.z, 14)
        if x and dist(x, y, eu.x, eu.y) > 8 and abs(z - eu.z) < 3 and not B.a_vista(x, y, z, 1.5) then
            local eu_mesmo: any = { fase = "vindo", desde = B.agora, x = eu.x, y = eu.y }
            atendimento = eu_mesmo
            B.pessoa(if rand() < 0.6 then "s_f_x_aa_medicalstaff_00" else "s_m_x_aa_medicalstaff_00", x, y, z, 0, function(h)
                if atendimento ~= eu_mesmo then if h then B.apagar(h) end; return end
                if not h then atendimento = nil; return end
                eu_mesmo.h = h
                B.ir(h, eu.x, eu.y, eu.z, 1)
                B.dica("enfermeira", T("Hospital", "Hospital"), T("Alguém da equipe está vindo. Espere aqui.", "Someone from the staff is coming. Wait here."), 60, 5)
            end, false, true)
            return true
        end
    end
    return false
end
local function acabar_atendimento()
    local a = atendimento
    atendimento = nil
    if a and a.h then B.parar(a.h); B.passear(a.h); B.soltar(a.h) end
end
local function cuidar_atendimento()
    local a = atendimento
    if not a then return end
    if B.agora - a.desde > 60 or dist(eu.x, eu.y, a.x, a.y) > 30 or not eu.pe or (a.h and not B.existe(a.h)) then acabar_atendimento(); return end
    if not a.h then return end
    local x, y = B.onde(a.h)
    if not x then return end
    local d = dist(x, y, eu.x, eu.y)
    if a.fase == "vindo" then
        if d < 1.8 then
            a.fase, a.ate = "tratando", B.agora + 9
            nat("ENTITY::SET_ENTITY_HEADING", "h,f32->", a.h, B.rumo(x, y, eu.x, eu.y))
            B.cenario(a.h, if R.perna > 0.3 then "kneel_inspect" else "stand_clipboard_inventory", 12)
            pcall(vise.subtitle.show, T("Deixa eu ver isso... vai arder um pouco.", "Let me take a look... this will sting a bit."), 3200)
        elseif B.agora > (a.prox or 0) then
            a.prox = B.agora + 2.5
            B.ir(a.h, eu.x, eu.y, eu.z, 1)
        end
    elseif a.fase == "tratando" then
        if d > 5 then a.fase = "vindo"
        elseif B.agora >= a.ate then hospital(); acabar_atendimento() end
    end
end
local pediu_socorro = -1e9
local function procurar_ajuda(dt: number)
    if atendimento then cuidar_atendimento(); return end
    if R.n == 0 then parado = 0; return end
    parado = if eu.pe and eu.v < 0.4 then parado + dt else 0
    local falta = false
    for _, f in ipairs(lista()) do if not f.hosp then falta = true end end
    if parado > 3 and falta and eu.procurado == 0 and perto_de(HOSPITAL, 60) then
        parado = -6
        if not chamar_enfermeira() then parado = -2; vida.sem_enfermeira = (vida.sem_enfermeira or 0) + 1 end
        if (vida.sem_enfermeira or 0) >= 3 then vida.sem_enfermeira = 0; hospital() end -- ninguem para vir: trata na recepcao
        return
    end
    if parado > 6 then
        local sem = false
        for _, f in ipairs(lista()) do if not f.ok then sem = true end end
        local E = B.E
        local loja = (tonumber(E.loja) or 1e9) < 9 and (E.loja_tipo == "mercado" or E.loja_tipo == "posto")
        local onde = if E.em_casa == true then "casa" elseif perto_de(FARMACIA, 22) then "farmacia" elseif loja then "loja" else nil
        parado = 0
        if sem and onde and curativo(onde) then
            B.aviso("toast", T("Curativo feito", "Wound dressed"), if onde == "farmacia" then T("Limpo, com remédio e bem enfaixado.", "Cleaned, medicated and well bandaged.")
                else T("O sangue parou. O hospital cura mais rápido.", "The bleeding stopped. A hospital heals it faster."), 5)
        end
    end
    if CFG.ambulancia and (R.sangra > 0.45 or (R.dor > 0.5 and vida.v < vida.m * 0.3)) and eu.pe and eu.v < 1 and eu.procurado == 0 and B.agora - eu.tiro > 25
        and B.agora - pediu_socorro > 600 and B.E.em_casa ~= true and #B.listar("gente", eu.x, eu.y, eu.z, 25, 6) > 1 then
        pediu_socorro = B.agora
        pcall(vise.events.emit, "leonida:caido", { x = eu.x, y = eu.y, z = eu.z, motivo = "ferido", quem = eu.jog })
        B.dica("socorro", T("Socorro", "Help"), T("Alguém viu o sangue e chamou a ambulância. Fique por aqui.", "Someone saw the blood and called an ambulance. Stay around here."), 300, 7)
    end
end
vise.events.on("leonida:liberado", function(m) -- os socorristas terminaram com voce
    if type(m) ~= "table" or m.quem ~= eu.jog or eu.jog == nil or R.n == 0 then return end
    curativo("ambulancia")
    for _, f in ipairs(lista()) do f.g *= 0.8 end
    somar()
    if vida.v > 0 and vida.v < vida.m * 0.6 then por_vida(vida.m * 0.6) end
end)

-- ------------------------------------------------------------------ quadro a quadro
local prox_quem, prox_lento, antes = 0.0, 0.0, 0.0
vise.on_tick(function()
    if not CFG.ferimentos or not B.quadro() then return end
    seguro.passo()
    if B.agora >= prox_quem then
        prox_quem = B.agora + 2
        local q = if sim("PED::IS_PED_MALE", eu.jog) then "m" else "f"
        if q ~= quem or corpo.jog ~= eu.jog then
            quem = q
            vida.v, vida.acum, vida.acum_ate, relogio.h = -1, 0, 0, nil
            somar()
        end
    end
    local vale = B.E.missao ~= true and B.E.sobrevivencia ~= false and B.E.num ~= nil
    if not vale then
        vida.v, relogio.h = -1, nil
        if atendimento then acabar_atendimento() end
        if B.agora >= prox_lento then prox_lento = B.agora + 0.5; B.parte("corpo", aplicar, false) end
        return
    end
    B.parte("vida", olhar_vida, B.dt)
    B.parte("golpe", fechar_golpe)
    if vida.subir and vida.v > 0 then
        local alvo = min(vida.m, vida.v + max(1, vida.m * 0.25 * B.dt))
        por_vida(alvo)
        if alvo >= vida.m then vida.subir = nil end
    end
    if B.agora >= prox_lento then
        local dt = clamp(B.agora - antes, 0.05, 1)
        antes, prox_lento = B.agora, B.agora + 0.5
        B.parte("sarar", passar, dt)
        B.parte("ajuda", procurar_ajuda, dt)
        B.parte("corpo", aplicar, true)
        guardar()
    end
end)
pcall(vise.exports.provide, "leonida.ferimentos", function()
    if B.E.sobrevivencia == false then return { sangra = 0, perna = 0, dor = 0, braco = 0, n = 0 } end
    return { sangra = R.sangra, perna = R.perna, dor = R.dor, braco = R.braco, n = R.n }
end)
vise.on_unload(function()
    sujo = true
    guardar(true)
    pcall(aplicar, false)
    pcall(vise.exports.revoke, "leonida.ferimentos")
    B.encerrar()
    seguro.encerrar()
end)
pcall(function() (vise :: any).__bancada.ferimentos = { R = R, lista = lista, vida = vida, corpo = corpo, ferir = ferir, curativo = curativo, hospital = hospital, CFG = CFG, atendimento = function() return atendimento end } end)
log("carregado: cortes, pernas, curativo e hospital")
