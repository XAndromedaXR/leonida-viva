-- Leonida Viva: moradores (24/12/2026). Script proprio.
-- Gente com vida propria:
--  * centenas de moradores fixos no mapa, cada um com nome e sobrenome, idade, casa, familia, emprego, turno,
--    folga, gosto e jeito de ser (leonida_gente): 25 empregos, com o uniforme que o jogo tem para cada um;
--  * casais, filhos crescidos e pais idosos na mesma casa; quem morre deixa saudade e outra pessoa vem morar;
--  * necessidades (fome, sede, sono, lazer, conversa) que mudam o que cada um faz em cada hora;
--  * a vida deles continua mesmo longe de voce: quem voce viu saindo de casa as 8h esta no trabalho as 10h;
--  * chuva, calor, frio, noite, fim de semana e furacao mudam os planos;
--  * eles lembram de voce: quem voce cumprimenta sempre passa a te chamar;
--  * as pessoas comuns da rua tambem sentem: cada uma aguenta mais ou menos calor e frio, sua, cansa, tem
--    sede e fome, procura a sombra, senta, cruza os bracos no frio, corre da chuva para um lugar coberto;
--    no calor extremo alguem pode passar mal, e quem esta perto para para ajudar;
--  * praia: gente chega, passa protetor, toma sol, le, entra no mar, come, tira foto, caminha na beira
--    e vai embora; com raio, chuva ou bandeira vermelha todo mundo sai da agua.
-- Nunca mexe em atendente de loja, policia nem em gente de missao; so apaga quem este script criou.
-- Usa a biblioteca do proprio launcher para criar pessoas (npc_director, licenca MIT).

local CFG = {
    moradores = true,        -- pessoas com casa, trabalho e rotina
    por_perto = 8,           -- quantos moradores podem estar perto de voce ao mesmo tempo (0 a 14)
    praia_viva = true,       -- banhistas com rotina de praia
    na_praia = 9,            -- quantos banhistas nossos, no maximo (dia cheio)
    rua_viva = true,         -- pessoas comuns da rua com calor, sede, cansaco, pressa e abrigo da chuva
    na_rua = 6,              -- quantas pessoas comuns podem estar cuidando de si ao mesmo tempo
    cumprimentos = true,     -- conhecidos te cumprimentam (voz do jogo + legenda curta)
}

local sqrt, abs, max, min, floor = math.sqrt, math.abs, math.max, math.min, math.floor
local sin, cos, rand = math.sin, math.cos, math.random
local JO = vise.joaat
local NADA = string.rep("\0", 16)
local agora = 0.0

local function clamp(v: number, a: number, b: number): number return min(max(v, a), b) end
local function log(s: string) vise.log("[Moradores] " .. s) end
local function dist(ax: number, ay: number, bx: number, by: number): number return sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end

-- ------------------------------------------------------------------ chamadas ao jogo (4 falhas seguidas = descansa)
local falhas: { [string]: any } = {}
local chamar_jogo = vise.native.call
local VIVO: any = (function(): any local ok, v = pcall(require, "leonida_vivo"); return if ok then v else function() return true end end)() -- nunca perguntar nada a quem o jogo ja resumiu: trava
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
local function sim(nome: string, h: any): boolean
    local ok, r = nat(nome, "h->b", h)
    return ok and r == true
end
local function entre_os_dois(nome: string, a: any, b: any): boolean -- o que a esta fazendo com b
    local ok, r = nat(nome, "h,h->b", a, b)
    return ok and r == true
end
local function onde(h: any): (number?, number, number)
    local ok, x, y, z = nat("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
    if ok and type(x) == "number" and not (x == 0 and y == 0) then return x, y, z end
    return nil, 0, 0
end

-- ------------------------------------------------------------------ sorteio fixo: o mesmo morador e sempre igual
local function mul(a: number, b: number): number
    local alto, baixo = floor(a / 65536), a % 65536
    return ((alto * b % 65536) * 65536 + baixo * b) % 4294967296
end
local function sorte(a: number, b: number): number
    local h = bit32.bxor(mul(a % 4294967296, 374761393), mul((b + 77) % 4294967296, 668265263))
    h = mul(bit32.bxor(h, bit32.rshift(h, 13)), 1274126177)
    h = mul(bit32.bxor(h, bit32.rshift(h, 16)), 2246822519)
    return bit32.bxor(h, bit32.rshift(h, 13)) / 4294967296
end
local function um_de(lista: { any }, s: number): any return lista[floor(s * #lista) % #lista + 1] end

-- ------------------------------------------------------------------ relogio do jogo, em minutos corridos
local rel: any = { t = 0.0, h = 12.0, dia = 0, sem = 0, ok = false, prox = 0.0 }
local function dias_de(a: number, m: number, d: number): number -- m de 1 a 12
    local y = if m <= 2 then a - 1 else a
    local era = floor(y / 400)
    local yoe = y - era * 400
    local doy = floor((153 * (m + (if m > 2 then -3 else 9)) + 2) / 5) + d - 1
    return era * 146097 + yoe * 365 + floor(yoe / 4) - floor(yoe / 100) + doy - 719468
end
local function ler_relogio()
    if agora < rel.prox then return end
    rel.prox = agora + 0.5
    local o1, h = nat("CLOCK::GET_CLOCK_HOURS", "->i32")
    local o2, m = nat("CLOCK::GET_CLOCK_MINUTES", "->i32")
    local o3, a = nat("CLOCK::GET_CLOCK_YEAR", "->i32")
    local o4, me = nat("CLOCK::GET_CLOCK_MONTH", "->i32")
    local o5, d = nat("CLOCK::GET_CLOCK_DAY_OF_MONTH", "->i32")
    local o6, s = nat("CLOCK::GET_CLOCK_DAY_OF_WEEK", "->i32")
    if not (o1 and o2 and o3 and o4 and o5) then return end
    rel.dia = dias_de(a, me + 1, d)
    rel.h = h + m / 60
    rel.t = rel.dia * 1440 + h * 60 + m
    rel.sem = if o6 and type(s) == "number" then s else (rel.dia + 4) % 7
    rel.ok = true
    rel.ddia = rel.dia - dias_de(a, 1, 1) + 1
    if agora < (rel.prox_mundo or 0) then return end
    rel.prox_mundo = agora + 5 -- feriado, fogos, economia e se voce esta machucado
    local k1, f = pcall(vise.exports.call, "leonida.festas")
    f = if k1 and type(f) == "table" then f else {}
    rel.chave, rel.folga = if f.chave ~= "" then f.chave else nil, f.folga == true
    rel.show = if f.show == true and type(f.sx) == "number" then { x = f.sx, y = f.sy } else nil
    local k2, ec = pcall(vise.exports.call, "leonida.economia")
    rel.eco = if k2 and type(ec) == "table" then ec else nil
    rel.desemprego = if rel.eco and type(rel.eco.desemprego) == "number" then clamp(rel.eco.desemprego / 100, 0.01, 0.2) else 0.035
    local k3, fe = pcall(vise.exports.call, "leonida.ferimentos")
    rel.ferido = k3 and type(fe) == "table" and (tonumber(fe.sangra) or 0) > 0.15
end
local function semana(dia: number): number return (rel.sem + dia - rel.dia) % 7 end -- 0 = domingo
local function entre(h: number, de: number, ate: number): boolean
    return if de <= ate then h >= de and h < ate else h >= de or h < ate
end

-- ------------------------------------------------------------------ o que vem dos outros scripts
local E: any, S: any = {}, {}
local prox_estado = 0.0
local function ler_estado()
    if agora < prox_estado then return end
    prox_estado = agora + 0.5
    local ok, e = pcall(vise.exports.call, "leonida.estado")
    E = if ok and type(e) == "table" then e else {}
    local ok2, s = pcall(vise.exports.call, "leonida.sentidos")
    S = if ok2 and type(s) == "table" then s else {}
    if E.missao == nil then
        local ok3, m = pcall(vise.story.is_mission_active)
        E.missao = ok3 and m == true
    end
end
local FORTE = { thunder = true, hail = true, hurricane = true }
local NOMES: any = nil -- nomes reais das placas, quando o Real Florida Overhaul esta instalado
local function T(pt: string, en: string): string
    if NOMES == nil then
        local ok, m = pcall(require, "leonida_nomes")
        NOMES = if ok and type(m) == "table" and type(m.texto) == "function" then m else false
    end
    local s = if E.en == true then en else pt
    return if NOMES then NOMES.texto(s, E.en == true) else s
end

local eu: any = { jog = nil, x = 0, y = 0, z = 0, v = 0, pe = false, tiro = -1e9 }

-- ------------------------------------------------------------------ chao, calcada, agua e areia
local b3, bw, bc, bn = buffer.create(32), buffer.create(32), buffer.create(32), buffer.create(32)
local r1, r2, r3, r4, r5 = buffer.create(64), buffer.create(64), buffer.create(64), buffer.create(64), buffer.create(64)
local function altura(b: buffer, x: number, y: number): number
    local a0, a4, a8, a16 = buffer.readf32(b, 0), buffer.readf32(b, 4), buffer.readf32(b, 8), buffer.readf32(b, 16)
    if abs(a0 - x) < 2 and abs(a4 - y) < 2 then return a8 end
    if abs(a0 - x) < 2 and abs(a8 - y) < 2 then return a16 end
    if a0 == 0 and a4 == 0 then return a8 end
    return a0
end
local function chao(x: number, y: number, z: number): number?
    buffer.fill(bc, 0, 0); buffer.fill(bn, 0, 0)
    local ok, tem = nat("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "v3,buf,buf->b", x, y, z, bc, bn)
    if not ok or tem ~= true then return nil end
    local h = altura(bc, x, y)
    return if h == h and abs(h) < 3000 then h else nil
end
local function agua(x: number, y: number, z: number): number?
    buffer.fill(bw, 0, 0)
    local ok, tem = nat("WATER::GET_WATER_HEIGHT_NO_WAVES", "v3,buf->b", x, y, z, bw)
    if not ok or tem ~= true then return nil end
    local h = altura(bw, x, y)
    return if h == h and abs(h) < 3000 then h else nil
end
-- lugar de pe perto de um ponto do mapa: primeiro na calcada, depois qualquer lugar ao ar livre
local function lugar_de_pe(x: number, y: number, z: number, raio: number): (number?, number, number)
    for k = 1, 2 do
        buffer.fill(b3, 0, 0)
        local ok, r = nat("PATH::GET_SAFE_COORD_FOR_PED", "v3,b,buf,i32->b", x, y, z, k == 1, b3, 14)
        if ok and r == true then
            local a, b, c = buffer.readf32(b3, 0), buffer.readf32(b3, 4), buffer.readf32(b3, 8)
            if abs(b - y) > raio then b, c = c, buffer.readf32(b3, 16) end
            if dist(a, b, x, y) < raio and abs(c - z) < 14 then return a, b, c end
        end
    end
    return nil, 0, 0
end
local AREIA: { [number]: boolean } = {}
for _, n in ipairs({ "sand_loose", "sand_compact", "sand_wet", "sand_track", "sand_dry_deep", "sand_wet_deep", "terrain_sand", "terrain_sand_dry", "terrain_sand_wet", "terrain_sand_loose",
    "terrain_sand_compact", "terrain_sand_deep", "terrain_sand_soft", "terrain_sand_hard", "terrain_sand_generic" }) do AREIA[JO(n)] = true end
local function raio(x: number, y: number, z: number, x2: number, y2: number, z2: number, em: number?): (boolean, number) -- bateu?, material
    local ok, h = nat("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", x, y, z, x2, y2, z2, em or 17, eu.jog, 7)
    if not ok or type(h) ~= "number" or h == 0 then return false, 0 end
    buffer.fill(r1, 0, 0); buffer.fill(r4, 0, 0)
    local ok2, st = nat("SHAPETEST::GET_SHAPE_TEST_RESULT_INCLUDING_MATERIAL", "i32,buf,buf,buf,buf,buf->i32", h, r1, r2, r3, r4, r5)
    if not ok2 or st ~= 2 or buffer.readu32(r1, 0) == 0 then return false, 0 end
    return true, buffer.readu32(r4, 0)
end
local function a_vista(x: number, y: number, z: number): boolean -- a camera enxerga este ponto?
    local ok, r = nat("CAMERA::IS_SPHERE_VISIBLE", "v3,f32->b", x, y, z + 0.9, 1.2)
    return not ok or r == true
end

-- ------------------------------------------------------------------ quem esta por perto (lista do proprio jogo)
local perto: any = { lista = {}, n = 0, prox = 0 }
local blista = buffer.create(64)
local function ler_perto(): { string }
    local fora: { string } = {}
    buffer.fill(blista, 0, 0)
    if not nat("PED::GET_PED_NEARBY_PEDS", "h,buf,i32->", eu.jog, blista, -1) then return fora end
    local e = buffer.readu32(blista, 0) + buffer.readu32(blista, 4) * 4294967296
    if e < 65536 then return fora end
    local ok, cab = pcall(vise.memory.read, e, 0x30)
    if not ok or not cab or buffer.readu32(cab, 0x10) ~= 0x10 then return fora end
    local n = min(buffer.readu32(cab, 0x08), 32)
    if n < 1 then return fora end
    local ok2, itens = pcall(vise.memory.read, e + 0x28, n * 16)
    if not ok2 or not itens then return fora end
    for i = 0, n - 1 do
        local h = buffer.readstring(itens, i * 16, 16)
        if h ~= eu.jog and vise.native.handle_valid(h) then table.insert(fora, h) end
    end
    return fora
end

-- ------------------------------------------------------------------ ordens para uma pessoa
-- vassoura, rastelo, mangueira... tem de estar de verdade com a pessoa: leonida_ferramenta cuida disso
local Fer: any = nil
do
    local ok, f = pcall(require, "leonida_ferramenta")
    local okp, criar_perto = pcall(require, "leonida_perto")
    local Perto: any = if okp and type(criar_perto) == "function" then criar_perto(nat, { agora = function() return agora end, eu = eu, onde = onde }) else nil
    if ok and type(f) == "function" then
        Fer = f({ nat = nat, onde = onde, agora = function() return agora end, log = log, chao = chao,
            objetos = if Perto then function(x: number, y: number, z: number, r: number, n: number) return (Perto.listar(Perto.OBJETO, x, y, z, r, n)) end else nil,
            do_modelo = if Perto then Perto.do_modelo else nil, as_cegas = function() return Perto ~= nil and Perto.as_cegas == true end,
            vista = function(x: number, y: number, z: number) return dist(x, y, eu.x, eu.y) < 75 and a_vista(x, y, z) end })
    end
end
local Passos: any = nil -- caminhada longa em pedacos, sempre a pe (senao o jogo manda a pessoa pegar uma bicicleta de aluguel)
do
    local ok, f = pcall(require, "leonida_passos")
    if ok and type(f) == "function" then Passos = f({ nat = nat, onde = onde, agora = function() return agora end }) end
end
local function outra_ordem(h: any) if Fer then Fer.esquecer(h) end; if Passos then Passos.esquecer(h) end end
local function cenario(h: any, nome: string, seg: number): boolean
    if Passos then Passos.esquecer(h) end
    if Fer then return Fer.cenario(h, nome, seg) end
    return (nat("TASK::TASK_START_SCENARIO_IN_PLACE_HASH", "h,u32,i32,b,u32,f32,b->", h, JO(nome), floor(seg * 1000), true, 0, -1.0, false))
end
local function no_mapa(h: any, x: number, y: number, z: number, r: number, seg: number) -- banco, cadeira, maquina... mais perto
    outra_ordem(h)
    nat("TASK::TASK_USE_NEAREST_SCENARIO_TO_COORD", "h,v3,f32,i32,b,b,b,b->", h, x, y, z, r, floor(seg * 1000), false, false, false, false)
end
local function parar(h: any) outra_ordem(h); nat("TASK::CLEAR_PED_TASKS", "h,b,b->", h, false, false) end
local function passear(h: any) outra_ordem(h); nat("TASK::TASK_WANDER_STANDARD", "h,f32,i32->", h, 40000.0, 0) end
local function virar_para(h: any, outro: any, ms: number) outra_ordem(h); nat("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32,f32,f32,f32->", h, outro, ms, 0.0, 0.0, 0.0) end
local function rumo(x: number, y: number, x2: number, y2: number): number return math.atan2(-(x2 - x), y2 - y) end -- 0 = +Y
local RETO = { [1] = "0xFFFFFFFF3F800000", [2] = "0xFFFFFFFF40000000" } -- 1 = andando, 2 = correndo, sem limite de tempo
local function ir_reto(h: any, x: number, y: number, z: number, v: number)
    outra_ordem(h)
    nat("TASK::TASK_GO_STRAIGHT_TO_COORD", "h,v3,u64,u64,u64,u64,u64,u64,u64,u64->", h, x, y, z, RETO[v], "0x0", "0x00000000471C4000",
        "0x0", "0x0", "0x0", "0x0", "0x0")
end
local function ir_desviando(h: any, x: number, y: number, z: number, v: number)
    outra_ordem(h)
    if Passos then Passos.ir(h, x, y, z, v); return end
    nat("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", h, x, y, z, v, NADA, false, 0, -1.0)
end
local bfala = buffer.create(0x60)
local FALA = { oi = 0x9C023ECA, amigo = 0x9123729A, obrigado = 0x697B520F, tchau = 0x9AE2B3FC, festa = 0x8A9AE125, xinga = 0xA2BF3AD2 }
local function falar(h: any, o_que: string, com: any?): boolean
    buffer.fill(bfala, 0, 0)
    buffer.writeu32(bfala, 0x10, FALA[o_que])
    buffer.writeu32(bfala, 0x18, 0xFFFFFFFF)
    buffer.writeu32(bfala, 0x1C, 0xA7D938A5)
    buffer.writeu32(bfala, 0x24, 4)
    buffer.writeu32(bfala, 0x28, 2)
    if com then buffer.writestring(bfala, 0x2C, com, 16) end
    buffer.writeu32(bfala, 0x40, 2); buffer.writeu32(bfala, 0x44, 0x00010101)
    local ok, r = nat("AUDIO::PLAY_PED_AMBIENT_SPEECH_NATIVE", "h,buf->b", h, bfala)
    return ok and r == true
end

-- ------------------------------------------------------------------ o corpo de cada um (calor, frio, sede, cansaco)
local sentir: any = nil
do
    local ok, f = pcall(require, "leonida_sentir")
    if ok and type(f) == "function" then
        ok, f = pcall(f, { nat = nat, raio = raio, dist = dist, clamp = clamp, agora = function() return agora end, E = function() return E end })
        sentir = if ok then f else nil
    end
    if not sentir then
        log("AVISO: leonida_sentir nao carregou: " .. tostring(f))
        sentir = { fichas = {}, ver = function() end, quer = function() return nil end, aliviar = function() end, vapor = function() end, faxina = function() end, limpar = function() end }
    end
end

-- ------------------------------------------------------------------ mapa: casas e lugares
local okD, D = pcall(require, "leonida_dados")
if not okD or type(D) ~= "table" then D = {} end
local LUGAR: { [string]: { any } } = { comida = {}, bar = {}, cafe = {}, mercado = {}, bebidas = {}, posto = {}, igreja = {}, praca = {} }
for _, texto in ipairs({ (D :: any).lugares or "", (D :: any).marcos or "" }) do
    for tipo, x, y, nome in string.gmatch(texto, "([^|\n]+)|([^|\n]+)|([^|\n]+)|([^\n]*)") do
        if LUGAR[tipo] and tonumber(x) then table.insert(LUGAR[tipo], { x = tonumber(x), y = tonumber(y), nome = nome, tipo = tipo }) end
    end
end
local bairros: { any } = {}
do
    local nomes: { string } = {}
    local primeira = true
    for linha in string.gmatch((D :: any).bairros or "", "[^\n]+") do
        if primeira then
            primeira = false
            for n in string.gmatch(linha, "[^|]+") do table.insert(nomes, n) end
        else
            local i, x, y = string.match(linha, "^(%d+) (%-?%d+) (%-?%d+)")
            if i then table.insert(bairros, { x = tonumber(x), y = tonumber(y), nome = nomes[tonumber(i) :: number] or "" }) end
        end
    end
end
local casas: { any } = {}
-- a cidade e montada aos poucos, um pedaco por quadro: o VISE corta quem da voltas demais de uma vez
local obra: any = { fase = 1, l = 1, i = 0, k = 0, predios = 0 }
local montar_casas: () -> boolean
do -- enderecos que existem no mapa (mod Open All Interiors, se estiver instalado); sem ele, ruas dos bairros
    local SERVE = { "apts", "apart", "apto", "condo", "residen", "house", "motel", "hotel", "heights", "tower", "villa", "trailer", "shack", "cabin", "court", "loft", "manor" }
    local NAO = { "courthouse", "opera", "storage", "stash", "warehouse", "in house", "steak", "cell tower", "abandoned", "coffee", "waffle", "guard", "station", "gas", "chop", "power", "control", "bank" }
    local vistos: { [string]: any } = {}
    local function por(nome: string, x: number, y: number, z: number)
        local n = string.lower(nome)
        local serve = false
        for _, p in ipairs(SERVE) do if string.find(n, p, 1, true) then serve = true; break end end
        if not serve then return end
        for _, p in ipairs(NAO) do if string.find(n, p, 1, true) then return end end
        local k = floor(x / 14) .. ":" .. floor(y / 14)
        local c = vistos[k]
        if c then c.n += 1; c.z = min(c.z, z); return end
        c = { nome = nome, x = x, y = y, z = z, n = 1, hotel = string.find(n, "hotel", 1, true) ~= nil or string.find(n, "motel", 1, true) ~= nil }
        vistos[k] = c
        table.insert(casas, c)
    end
    local listas: { any } = {}
    local function ler(ok: boolean, l: any)
        if ok and type(l) == "table" then table.insert(listas, l) end
    end
    ler(pcall(require, "open_access_interiors"))
    ler(pcall(require, "open_access_interiors2"))
    ler(pcall(require, "open_access_interiors3"))
    montar_casas = function(): boolean -- true quando acabou
        if obra.fase == 1 then
            local l = listas[obra.l]
            if not l then obra.fase, obra.i, obra.predios = 2, 0, #casas; return false end
            for _ = 1, 50 do
                obra.i += 1
                local r = l[obra.i]
                if not r then obra.l += 1; obra.i = 0; break end
                pcall(por, r[1], r[2], r[3], r[4])
            end
            return false
        end
        for _ = 1, 20 do -- onde nao ha predio conhecido, casa de rua
            obra.i += 1
            local b = bairros[obra.i]
            if not b then
                listas, vistos = {}, {}
                log(string.format("%d casas no mapa (%d predios com porta)", #casas, obra.predios))
                return true
            end
            local longe = true
            for _, c in ipairs(casas) do if abs(c.x - b.x) < 90 and abs(c.y - b.y) < 90 then longe = false; break end end
            if longe then table.insert(casas, { nome = b.nome, x = b.x, y = b.y, n = 1, rua = true }) end
        end
        return false
    end
end
local function perto_de(tipo: string, x: number, y: number, raio_max: number, s: number): any -- um dos 3 mais perto, sempre o mesmo para a pessoa
    local a, b, c, da, db, dc = nil, nil, nil, raio_max, raio_max, raio_max
    for _, l in ipairs(LUGAR[tipo]) do
        local d = dist(x, y, l.x, l.y)
        if d < da then a, b, c, da, db, dc = l, a, b, d, da, db
        elseif d < db then b, c, db, dc = l, b, d, db
        elseif d < dc then c, dc = l, d end
    end
    if c and s > 0.8 then return c end
    if b and s > 0.5 then return b end
    return a
end

-- ------------------------------------------------------------------ quem e cada morador
local Quem: any = (require("leonida_gente") :: any)(sorte, T)
local gente: { any } = {} -- todos os moradores
local guardado: any = { modelos = {}, amigos = {}, mortos = {}, n = 0 }
pcall(function()
    local g = vise.storage.get("gente")
    if type(g) == "table" then
        for k in pairs(guardado) do if type(g[k]) == type(guardado[k]) then guardado[k] = g[k] end end
    end
end)
local sujo, prox_guardar = false, 0.0
local function guardar()
    if not sujo or agora < prox_guardar then return end
    sujo, prox_guardar = false, agora + 60
    pcall(vise.storage.set, "gente", guardado)
end

local function criar_morador(c: any, i: number, k: number): any
    local s = i * 16 + k
    local troca = guardado.mortos[tostring(s)] -- o antigo morreu: outra pessoa aluga o quarto
    if troca then s += 100000 * (1 + (troca.n or 0)) end
    local m: any = { id = i * 16 + k, s = s, casa = c, x = c.x, y = c.y, z = c.z }
    Quem.pessoa(m, i, k, c.hotel == true, troca ~= nil) -- nome, idade, familia, gosto e jeito
    if troca then m.novo, m.antes = troca.dia, troca.nome end
    m.falante, m.esporte, m.noite, m.sol = sorte(s, 4), sorte(s, 5), sorte(s, 6), sorte(s, 7)
    if m.jeito == "reservado" then m.falante *= 0.5 elseif m.jeito == "alegre" or m.jeito == "brincalhao" then m.falante = min(1, m.falante + 0.3) end
    if m.gosto == "treino" then m.esporte = max(m.esporte, 0.75) elseif m.gosto == "preguica" then m.esporte *= 0.4
    elseif m.gosto == "danca" or m.gosto == "musica" then m.noite = min(1, m.noite + 0.25) end
    if m.idade > 62 then m.esporte *= 0.6; m.noite *= 0.3 end
    m.passo = 1.45 - max(0, m.idade - 45) * 0.009 + (sorte(s, 8) - 0.5) * 0.16 + (if m.jeito == "apressado" then 0.12 elseif m.jeito == "calmo" then -0.07 else 0) -- m/s
    -- trabalho: perto de casa, em lugar que existe
    if c.hotel and sorte(s, 10) < 0.7 then m.turista = true
    elseif m.idade >= 66 then m.aposentado = true
    else
        local oficio, lugar = Quem.emprego(m, c, perto_de)
        local o = Quem.OFICIO[oficio]
        m.oficio, m.de, m.ate_h = oficio, o[1] + (sorte(s, 14) - 0.5) * 0.7, o[2]
        m.folga = Quem.folgas(m)
        if lugar then m.trab = lugar
        else -- trabalha num ponto do bairro (rua, praca, predio)
            local a, r = sorte(s, 17) * 6.2832, 45 + sorte(s, 18) * 200
            m.trab = { x = c.x + cos(a) * r, y = c.y + sin(a) * r, nome = c.nome, tipo = oficio }
        end
        m.dentro = o.dentro == true
    end
    m.acorda = if m.oficio then (m.de - 1.3) % 24 elseif m.aposentado then 5.6 + sorte(s, 14) * 1.6 else 8 + sorte(s, 14) * 2.2
    m.fome, m.sede, m.sono, m.lazer, m.papo = 0.5 + 0.4 * sorte(s, 20), 0.7, 0.6, 0.4 + 0.4 * sorte(s, 21), sorte(s, 22)
    m.ato, m.ate, m.chega, m.sai, m.em = "casa", 0, 0, 0, 0
    return m
end
local function montar() -- um pedaco por quadro: primeiro as casas, depois quem mora nelas
    if obra.fase < 3 then
        if montar_casas() then obra.fase, obra.i, obra.k = 3, 1, 0 end
        return
    end
    for _ = 1, 12 do
        local c = casas[obra.i]
        if not c or #gente >= 1500 then
            obra.fase = 4
            log(string.format("cidade montada: %d moradores com casa e rotina", #gente))
            return
        end
        obra.k += 1
        local m = criar_morador(c, obra.i, obra.k)
        table.insert(gente, m)
        if (obra.k - 1) % 3 == 0 then obra.lar = {} end -- quem divide o mesmo apartamento
        table.insert(obra.lar, m)
        if #obra.lar > 1 then
            Quem.ligar(obra.lar)
            for _, o in ipairs(obra.lar) do
                for _, v in ipairs(obra.lar) do if o.antes and not v.novo and v.papel and v.papel ~= "colega" then v.luto = { nome = o.antes, dia = o.novo } end end
            end
        end
        if obra.k >= (if c.rua then 3 else min(3 + c.n * 2, 12)) then obra.i += 1; obra.k = 0 end -- predio com mais apartamentos tem mais gente
    end
end

-- ------------------------------------------------------------------ a vida de cada um
-- cada decisao: o que fazer, onde e por quanto tempo; o caminho leva o tempo de verdade
local FORA = { trabalho = true, comer_fora = true, beber = true, pausa = true, correr = true, passear = true, sentar = true, compras = true, papo = true,
    regar = true, praia = true, porta = true, pescar = true }
local function ir(m: any, t: number, ato: string, x: number, y: number, minutos: number, nome: string?)
    local d = dist(m.x, m.y, x, y)
    m.ox, m.oy, m.sai = m.x, m.y, t
    m.a_pe = d < 320
    -- longe de voce o caminho rende mais (onibus, carona); perto de voce vale o passo de verdade
    m.chega = t + (if d < 3 then 0 elseif m.a_pe then d / 7 else 5 + d / 70)
    m.x, m.y, m.dura = x, y, minutos
    m.ato, m.ate, m.lugar = ato, m.chega + minutos, nome
    m.no_lugar = false
end
local function decidir(m: any, t: number)
    local dia = floor(t / 1440)
    local h = (t - dia * 1440) / 60
    -- 1) o que o tempo e a ultima atividade fizeram com a pessoa
    local hs = clamp((t - m.em) / 60, 0, 14)
    m.em = t
    local a = m.ato
    local dormia = a == "dormir"
    m.fome = m.fome - hs * (if dormia then 0.045 else 0.115)
    m.sede = m.sede - hs * (if dormia then 0.05 else 0.15) * (if (E.sens or 25) > 32 then 1.5 else 1)
    m.sono = m.sono + hs * (if dormia then 0.125 else -0.056)
    m.lazer = m.lazer - hs * (if a == "trabalho" then 0.07 else 0.03)
    m.papo = m.papo - hs * 0.05
    if a == "comer_fora" or a == "comer" then m.fome = 1; m.sede = min(1, m.sede + 0.5)
    elseif a == "beber" then m.sede = 1; m.sono += 0.05
    elseif a == "correr" then m.lazer += 0.4; m.sede -= 0.25; m.correu = dia
    elseif a == "praia" or a == "pescar" then m.lazer += 0.7
    elseif a == "passear" or a == "sentar" or a == "bar" then m.lazer += 0.35; m.papo += 0.2
    elseif a == "papo" then m.papo = 1
    elseif a == "compras" then m.comprou = dia end
    for _, k in ipairs({ "fome", "sede", "sono", "lazer", "papo" }) do m[k] = clamp(m[k], 0, 1) end

    if a == "casa" or a == "dormir" or a == "comer" then m.farda = false end -- chegou em casa: tira o uniforme
    local s = sorte(m.s, floor(t / 7) % 100000 + 1000) -- acaso deste momento
    local s2 = sorte(m.s, floor(t / 7) % 100000 + 200000)
    local vale = abs(t - rel.t) < 200 -- o tempo de agora so conta para o que acontece agora
    local chuva = vale and (E.chuva or 0) > 0.12
    local feio = vale and (FORTE[E.tempo or ""] == true or (E.falta_furacao or 999) < 8 or (E.furacao or "") ~= "" or (E.tornado or 1e6) < 3000)
    local quente, frio = vale and (E.sens or 25) > 35, vale and (E.sens or 25) < 12
    local casa = m.casa
    -- 2) furacao: abastecer antes e ficar em casa
    if feio then ir(m, t, "casa", casa.x, casa.y, 60 + s * 60); return end
    if vale and (E.falta_furacao or 999) < 40 and h > 7 and h < 20 and m.comprou ~= dia then
        local l = perto_de(if s < 0.6 then "mercado" else "posto", m.x, m.y, 1500, 0) or perto_de("comida", m.x, m.y, 900, 0)
        if l then ir(m, t, "compras", l.x, l.y, 12 + s * 15, l.nome); return end
    end
    -- 3) sono
    local acorda = m.acorda
    local ate_acordar = (acorda - h) % 24
    local de_plantao = m.de and entre(h, m.de - 0.4, m.ate_h) and not m.folga[semana(if h < 5 and m.ate_h < m.de then dia - 1 else dia)]
    local o = if m.oficio then Quem.OFICIO[m.oficio] else nil
    if de_plantao then -- sem emprego neste trimestre, ou feriado
        m.desempregado = sorte(m.s, 400 + dia // 90) < (rel.desemprego or 0.035)
        if m.desempregado or (vale and rel.folga and not o.essencial and (o[3] == true or sorte(m.s, dia % 5000) < 0.6)) then de_plantao = false end
        m.farda = de_plantao
    end
    if not de_plantao and (m.sono < 0.14 or ate_acordar < 7.6 - m.noite * 1.6) and ate_acordar > 0.3 then
        ir(m, t, "dormir", casa.x, casa.y, clamp(ate_acordar, 1, 9) * 60 + s * 20)
        return
    end
    -- 4) trabalho, com almoco, agua e pausa
    if de_plantao then
        local w = m.trab
        if m.fome < 0.36 then
            local l = perto_de("comida", w.x, w.y, 330, sorte(m.s, dia % 1000))
            if l and l ~= w and not chuva then ir(m, t, "comer_fora", l.x, l.y, 14 + s * 10, l.nome) else ir(m, t, if chuva then "comer" else "comer_fora", w.x, w.y, 16) end
        elseif m.sede < 0.3 then
            local l = if s < 0.5 then perto_de("cafe", w.x, w.y, 220, 0) else nil
            if l then ir(m, t, "beber", l.x, l.y, 6 + s * 5, l.nome) else ir(m, t, "beber", w.x, w.y, 6) end
        elseif a == "trabalho" and s < (if o.anda then 0.12 else 0.3) then ir(m, t, "pausa", if o.anda then m.x else w.x, if o.anda then m.y else w.y, 6 + s2 * 6)
        elseif o.anda then -- de porta em porta
            local ang, r = s2 * 6.2832, 25 + s * 95
            ir(m, t, "trabalho", w.x + cos(ang) * r, w.y + sin(ang) * r, 3 + s * 6, w.nome)
        else ir(m, t, "trabalho", w.x, w.y, min(35 + s * 45, max(8, ((m.ate_h - h) % 24) * 60)), w.nome) end
        return
    end
    -- 5) comer e beber
    if m.fome < 0.34 then
        local l = if s < 0.55 and not chuva then perto_de("comida", m.x, m.y, 450, sorte(m.s, dia % 1000 + 40)) else nil
        if l then ir(m, t, "comer_fora", l.x, l.y, 16 + s2 * 14, l.nome) else ir(m, t, "comer", casa.x, casa.y, 25 + s2 * 20) end
        return
    end
    if m.sede < 0.3 then
        local l = if not chuva then perto_de("cafe", m.x, m.y, 330, sorte(m.s, 41)) else nil
        if l and h > 6 and h < 19 then ir(m, t, "beber", l.x, l.y, 8 + s * 8, l.nome) else ir(m, t, "casa", casa.x, casa.y, 12); m.sede = 1 end
        return
    end
    -- 6) tempo livre
    if chuva then ir(m, t, "casa", casa.x, casa.y, 25 + s * 40); return end
    if m.fe > 0.62 and m.missa ~= dia and semana(dia) == 0 and h > 8.5 and h < 10.8 then -- domingo de manha: igreja
        m.missa = dia
        local l = perto_de("igreja", casa.x, casa.y, 1300, 0)
        if l then ir(m, t, "igreja", l.x, l.y, 70 + s * 20, l.nome); return end
    end
    if h >= 18.5 and h < 22 and m.jantou ~= dia and vale and (m.niver == rel.ddia or (rel.eco and rel.eco.pagamento == true and s < 0.4) or (rel.chave == "namorados" and m.par and s < 0.7)) then
        m.jantou = dia -- aniversario, dia do pagamento, dia dos namorados: janta fora
        local l = perto_de("comida", casa.x, casa.y, 700, sorte(m.s, dia % 1000 + 60))
        if l then ir(m, t, "comer_fora", l.x, l.y, 40 + s2 * 40, l.nome); return end
    end
    if m.esporte > 0.6 and m.correu ~= dia and not quente and (entre(h, 5.8, 9) or entre(h, 17.3, 20.5)) then
        local ang, r = s * 6.2832, 110 + s2 * 160
        ir(m, t, "correr", casa.x + cos(ang) * r, casa.y + sin(ang) * r, 14 + s2 * 12)
        return
    end
    if h >= 19 and m.noite > 0.45 and s < 0.55 then
        local l = perto_de("bar", casa.x, casa.y, 800, sorte(m.s, 43))
        if l then ir(m, t, "bar", l.x, l.y, 60 + s2 * 90, l.nome); return end
    end
    if h > 6.5 and h < (if m.noite > 0.6 then 23 else 21) and (m.lazer < 0.75 or s < 0.5) then
        if m.comprou ~= dia and s < 0.16 * clamp(if rel.eco then tonumber(rel.eco.compras) or 1 else 1, 0.4, 2.5) then
            local l = perto_de("mercado", casa.x, casa.y, 700, 0) or perto_de("posto", casa.x, casa.y, 700, 0)
            if l then ir(m, t, "compras", l.x, l.y, 10 + s2 * 15, l.nome); return end
        end
        local ang, r = s2 * 6.2832, 35 + sorte(m.s, floor(t) % 9973) * 150
        local x, y = casa.x + cos(ang) * r, casa.y + sin(ang) * r
        if s2 < 0.4 and s < 0.68 then -- a praca do bairro
            local p = perto_de("praca", casa.x, casa.y, 420, sorte(m.s, 45))
            if p then x, y = p.x + cos(ang * 3) * 14, p.y + sin(ang * 3) * 14 end
        end
        if quente and h > 11 and h < 16 then ir(m, t, "casa", casa.x, casa.y, 40 + s * 40)
        elseif s < 0.42 then ir(m, t, "passear", x, y, 10 + s2 * 22)
        elseif s < 0.68 then ir(m, t, "sentar", x, y, 14 + s2 * 26)
        elseif s < 0.80 and not casa.hotel and h < 19 then ir(m, t, "regar", casa.x, casa.y, 12 + s2 * 12)
        elseif s < 0.90 and not frio then ir(m, t, "porta", casa.x, casa.y, 10 + s2 * 20)
        else ir(m, t, "casa", casa.x, casa.y, 25 + s2 * 50) end
        return
    end
    ir(m, t, "casa", casa.x, casa.y, 30 + s * 50)
end
local function viver(m: any, t: number) -- poe a vida da pessoa em dia (ela viveu enquanto voce estava longe)
    if m.ate < t - 1500 then
        m.x, m.y, m.ato, m.ate, m.chega, m.em = m.casa.x, m.casa.y, "casa", t - 1200, 0, t - 1260
    end
    local voltas = 0
    while m.ate <= t and voltas < 60 do
        decidir(m, m.ate)
        voltas += 1
    end
end
local function posicao(m: any, t: number): (number, number, boolean) -- x, y, esta no caminho?
    if t < m.chega and m.chega > m.sai then
        local k = clamp((t - m.sai) / (m.chega - m.sai), 0, 1)
        return m.ox + (m.x - m.ox) * k, m.oy + (m.y - m.oy) * k, true
    end
    return m.x, m.y, false
end
local function na_rua(m: any, t: number): boolean -- da para ver esta pessoa do lado de fora agora?
    if t < m.chega then return m.a_pe == true end
    if m.ato == "trabalho" then return not m.dentro end
    return FORA[m.ato] == true
end

-- ------------------------------------------------------------------ rostos: modelos das pessoas que o jogo ja poe em cada regiao
local rostos: any = { vistos = {}, n = 0, prox = 0 }
local function regiao(praia: boolean?): string
    if praia then return "praia" end
    return if type(E.bairro) == "string" and E.bairro ~= "" then E.bairro else "geral"
end
local function aprender(h: any, na_areia: boolean)
    if rostos.vistos[h] then return end
    rostos.vistos[h] = true
    rostos.n += 1
    if rostos.n > 500 then rostos.vistos, rostos.n = {}, 0 end
    if not sim("PED::IS_PED_HUMAN", h) or sim("ENTITY::IS_ENTITY_A_MISSION_ENTITY", h) then return end
    local ok, tipo = nat("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->i32", h)
    if not ok or tipo ~= 6 then return end -- so gente comum da rua
    local ok2, usa = nat("PED::IS_PED_USING_ANY_SCENARIO", "h,b->b", h, false)
    if ok2 and usa == true and not na_areia then return end -- pode ser atendente de uniforme
    local ok3, mod = nat("ENTITY::GET_ENTITY_MODEL", "h->u64", h)
    if not ok3 or type(mod) ~= "string" or #mod < 6 then return end
    local r = regiao(na_areia)
    local l = guardado.modelos[r]
    if not l then
        if guardado.n >= 40 then return end
        l = {}
        guardado.modelos[r] = l
        guardado.n += 1
    end
    for _, it in ipairs(l) do if it[1] == mod then return end end
    if #l >= 16 then return end
    table.insert(l, { mod, if sim("PED::IS_PED_MALE", h) then 1 else 0 })
    sujo = true
end
local function rosto(m: any, praia: boolean): string? -- sempre o mesmo para a mesma pessoa na mesma regiao
    local u = if m.farda and not praia then Quem.uniforme(m) else nil -- a caminho, no trabalho ou voltando: de uniforme
    if u then
        rostos.cod = rostos.cod or {}
        if rostos.cod[u] == nil then
            local ok, c = pcall(vise.mm3_64, u)
            rostos.cod[u] = if ok and type(c) == "string" then c else ""
        end
        local c = rostos.cod[u]
        if c ~= "" and ((rostos.sem or {})[c] or 0) < 3 then return c end
    end
    local l = guardado.modelos[regiao(praia)]
    if praia and (not l or #l < 2) then return nil end -- ninguem de roupa social no mar: espera ver banhistas
    if not l or #l < 3 then
        l = nil
        for r, outra in pairs(guardado.modelos) do if r ~= "praia" and #outra >= 3 and (not l or #outra > #(l :: any)) then l = outra end end
        if not l then return nil end
    end
    local sexo = if m.mulher then 0 else 1
    local n = 0
    for _, it in ipairs(l) do if it[2] == sexo then n += 1 end end
    if n == 0 then return nil end
    local alvo = floor(sorte(m.s, 30) * n)
    for _, it in ipairs(l) do
        if it[2] == sexo then
            if alvo == 0 then return it[1] end
            alvo -= 1
        end
    end
    return nil
end

-- ------------------------------------------------------------------ em cena: os que estao de pe perto de voce
local okN, Nd = pcall(require, "npc_director")
local elenco: any = nil
if okN and type(Nd) == "table" and Nd.Director then
    local ok, d = pcall(Nd.Director.new, { auto_cleanup_on_unload = true, default_cleanup_mode = "delete", prune_dead_on_tick = false })
    elenco = if ok then d else nil
end
if not elenco then log("biblioteca npc_director nao encontrada: so as pessoas comuns da rua ficam mais vivas") end
local cena: { any } = {}     -- { h, m, etapa, ... }
local meus: { [string]: any } = {}
local nascendo: any = nil
local caminho = { falhas = 0, certos = 0 } -- o comando de andar desviando funciona nesta versao do jogo?

local function andar(p: any, x: number, y: number, z: number, v: number, reto: boolean?)
    p.tx, p.ty, p.tz, p.tv = x, y, z, v
    p.andando, p.parado_desde, p.saiu = true, agora + 1.5, agora
    p.reto = reto == true or caminho.falhas > caminho.certos + 5
    if p.reto then ir_reto(p.h, x, y, z, v) else ir_desviando(p.h, x, y, z, v) end
end
local function sair_de_cena(p: any, modo: string)
    for i, o in ipairs(cena) do if o == p then table.remove(cena, i); break end end
    meus[p.h] = nil
    if p.vaga then p.vaga.dono = nil end
    if p.m.cena == p then p.m.cena = nil end
    if Fer then Fer.sumiu(p.h, modo ~= "soltar") end
    if modo == "soltar" then elenco:release(p.h) else elenco:delete(p.h) end
end
local function sumir(p: any) -- entrou pela porta: some suave
    if not p.sumindo then p.sumindo = agora; parar(p.h) end
end

local COMO: { [string]: { string } } = {
    comer_fora = { "stand_eat_handheldfood", "stand_eat_handheldfood", "stand_drink" }, beber = { "stand_drink", "stand_drink_cellphone", "stand_drink" },
    pausa = { "stand_cellphone", "stand_smoke", "stand_stretch", "stand_drink" }, passear = { "stand_cellphone", "stand_browse_window", "stand_checkmap", "stand_generic", "stand_cellphone_camera" },
    sentar = { "sit_ground_cellphone", "sit_ground_read_book", "stand_read_magazine", "stand_cellphone" }, compras = { "stand_browse_window", "stand_cellphone", "stand_wait" },
    papo = { "stand_generic", "stand" }, regar = { "stand_wateringcan_planters", "stand_hose_lawn", "stand_rake" }, porta = { "stand_smoke", "stand_cellphone", "stand_armscrossed", "stand_drink" },
    correr = { "stand_stretch", "stand_exhausted", "stand_stretch_arms" }, pescar = { "stand_fishing" },
}
local function atuar(p: any) -- comeca (ou varia) o que a pessoa veio fazer
    local m = p.m
    local l = if m.ato == "trabalho" then (Quem.FAZ[m.oficio] or Quem.FAZ.loja) else (COMO[m.ato] or COMO.passear)
    p.vez = (p.vez or 0) + 1
    p.etapa = "fazendo"
    p.troca = agora + 32 + rand() * 45
    if m.ato == "sentar" and p.vez == 1 then -- banco de verdade, se houver um por perto
        no_mapa(p.h, p.x, p.y, p.z, 22, 75)
        p.no_banco, p.troca = agora + 16, agora + 75
        return
    end
    local sens = E.sens or 25
    local f = sentir.fichas[p.h]
    local q = if f and p.vez > 1 and m.ato ~= "dormir" then sentir.quer(f, rel.h) else nil
    if q == "beber" or q == "sombra" or q == "descansar" or q == "frio" then -- o corpo pede antes do resto
        sentir.aliviar(f, if q == "sombra" then "beber" else q)
        cenario(p.h, if q == "frio" then "stand_armscrossed" elseif q == "descansar" then "stand_exhausted" else "stand_drink", 15)
        p.troca = agora + 15
        return
    end
    if (m.ato == "passear" or m.ato == "porta") and sens < 15 and rand() < 0.6 then cenario(p.h, "stand_armscrossed", 60); return end
    if m.ato == "trabalho" and sens > 33 and not m.dentro and p.vez % 3 == 0 then -- sol a pino: enxuga o suor e bebe agua
        cenario(p.h, if rand() < 0.5 then "stand_exhausted" else "stand_drink", 14)
        p.troca = agora + 14
        return
    end
    if rel.show and m.ato ~= "trabalho" and p.ceu then cenario(p.h, um_de({ "stand_cheer", "stand_cellphone_camera", "stand_cellphone_camera_overhead", "stand_cheer_drink" }, rand()), 60); return end
    local gosta = if m.ato ~= "trabalho" and rel.h > 6 and (p.vez + m.id) % 5 < 3 then Quem.habito(m, m.ato) else nil
    cenario(p.h, gosta or l[(p.vez + m.id) % #l + 1], 600)
end
local function seguir(p: any) -- olha a agenda e faz o proximo passo com o corpo
    local m, t = p.m, rel.t
    p.sumindo, p.no_banco = nil, nil
    if m.ate <= t then decidir(m, t) end
    local d = dist(p.x, p.y, m.x, m.y)
    if d > 14 or (t < m.chega and d > 4) then
        -- trechos de ate 70 m: a calcada de longe ainda nao esta carregada
        local k = min(1, 70 / d)
        local gx, gy = p.x + (m.x - p.x) * k, p.y + (m.y - p.y) * k
        local x, y, z = lugar_de_pe(gx, gy, p.z, 26)
        if x and dist(x, y, p.x, p.y) > 3 then
            local pressa = m.ato == "correr" or (E.chuva or 0) > 0.25 or (m.ato == "trabalho" and t > m.sai + (m.chega - m.sai) * 1.3)
            p.etapa = "indo"
            andar(p, x, y, z, if pressa then 2 else 1)
            return
        end
        p.sem_rota = (p.sem_rota or 0) + 1
        if p.sem_rota <= 2 then p.etapa = "indo"; p.andando = false; p.troca = agora + 14; passear(p.h); return end
    end
    p.sem_rota = 0
    if not m.no_lugar then -- chegou com as proprias pernas: o tempo da atividade conta a partir de agora
        m.no_lugar, m.chega = true, min(m.chega, t)
        if m.ato ~= "dormir" and m.ato ~= "trabalho" then m.ate = t + (m.dura or 15) end
    end
    if not na_rua(m, t) then -- vai entrar: some pela porta quando ninguem esta olhando
        if p.etapa ~= "entrando" then
            p.etapa, p.ate_entrar, p.troca = "entrando", agora + 30, math.huge
            cenario(p.h, "stand_cellphone", 60)
        end
        return
    end
    if m.ato == "correr" then
        if m.volta_dada then atuar(p); return end
        m.volta_dada = true
        m.ox, m.oy, m.x, m.y, m.sai = m.x, m.y, m.casa.x, m.casa.y, t -- corre de volta para casa
        m.chega = t + dist(m.ox, m.oy, m.x, m.y) / 3 / 2.5
        m.ate = m.chega + 6
        seguir(p)
        return
    end
    atuar(p)
end

-- cumprimento: conhecidos te chamam; quem voce tratou mal, nao
local ultimo_oi = 0.0
local function cumprimentar(p: any)
    local m = p.m
    local k = tostring(m.id)
    local a = guardado.amigos[k] or 0
    if not CFG.cumprimentos or m.oi_dia == rel.dia or agora < ultimo_oi + 9 or a < -1 or not eu.pe or eu.v > 3 then return end
    if m.falante < 0.22 and a < 3 then return end -- gente reservada
    m.oi_dia, ultimo_oi = rel.dia, agora
    a = min(a + 1, 30)
    guardado.amigos[k] = a
    sujo = true
    if p.etapa == "fazendo" and p.vaga == nil and m.ato ~= "sentar" then
        p.pausa = agora + 3.2
        virar_para(p.h, eu.jog, 3000)
    end
    falar(p.h, if a >= 3 then "amigo" else "oi", eu.jog)
    local texto = Quem.frase(m, { h = rel.h, E = E, amigo = a, chave = rel.chave, eco = rel.eco, dia_do_ano = rel.ddia, semana = rel.sem, dia = rel.dia,
        molhado = (tonumber(E.molhado) or 0) > 0.6, ferido = rel.ferido })
    if texto ~= "" then pcall(vise.subtitle.show, (if a >= 3 then m.nome .. ": " else "") .. texto, 3000) end
end

-- ------------------------------------------------------------------ praia
local praia: any = { sim = false, visto = -1e9, vagas = {}, prox = 0, i = 0, x = 1e9, y = 1e9, prox_gente = 0 }
local function na_areia_agora(): boolean
    local mar = S.mar or 1e6
    if mar > 95 then return false end
    if S.areia == true then return true end
    local b = if type(E.bairro) == "string" then E.bairro else ""
    return mar < 40 and (string.find(b, "Beach", 1, true) ~= nil or string.find(b, "Praia", 1, true) ~= nil)
end
local function cuidar_vagas() -- lugares na areia, entre a beira e uns 34 m para dentro
    if dist(S.mar_x, S.mar_y, praia.x, praia.y) > 45 then
        praia.x, praia.y, praia.ux, praia.uy, praia.i = S.mar_x, S.mar_y, S.ux, S.uy, 0
        for i = #praia.vagas, 1, -1 do
            local v = praia.vagas[i]
            if not v.dono and dist(v.x, v.y, praia.x, praia.y) > 90 then table.remove(praia.vagas, i) end
        end
    end
    if praia.i >= 60 or #praia.vagas >= 34 then return end
    for _ = 1, 2 do
        praia.i += 1
        local ao_longo, para_dentro = (rand() * 2 - 1) * 72, 7 + rand() ^ 1.2 * 28
        local x = praia.x - praia.ux * para_dentro - praia.uy * ao_longo
        local y = praia.y - praia.uy * para_dentro + praia.ux * ao_longo
        local z = chao(x, y, eu.z + 4)
        local livre = z ~= nil and agua(x, y, eu.z + 4) == nil or (z ~= nil and (agua(x, y, eu.z + 4) :: number) < z - 0.15)
        if z and livre and abs(z - eu.z) < 5 then
            local bateu, mat = raio(x, y, z + 1, x, y, z - 1)
            if bateu and (AREIA[mat] or (S.areia == true and mat == S.material)) then
                local ok = true
                for _, v in ipairs(praia.vagas) do if dist(v.x, v.y, x, y) < 3.4 then ok = false; break end end
                if ok then table.insert(praia.vagas, { x = x, y = y, z = z }) end
            end
        end
    end
end
local function ponto_no_mar(p: any): (number?, number, number) -- agua pela cintura, em frente a vaga
    local lado = -(p.x - S.mar_x) * S.uy + (p.y - S.mar_y) * S.ux
    local bx, by = S.mar_x - S.uy * lado, S.mar_y + S.ux * lado
    local mx, my, mz = nil, 0, 0
    for _, r in ipairs({ 3, 6, 9, 13, 17 }) do
        local x, y = bx + S.ux * r, by + S.uy * r
        local a, c = agua(x, y, eu.z + 5), chao(x, y, eu.z + 5)
        if a and c then
            local fundo = a - c
            if fundo > 1.25 then break end
            if fundo > 0.15 then mx, my, mz = x, y, c end
            if fundo > 0.7 then break end
        end
    end
    return mx, my, mz
end
local function mar_proibido(): boolean
    return E.bandeira == "vermelha" or E.bandeira == "dupla" or FORTE[E.tempo or ""] == true or (E.raio_seg or 1e6) < 240
end
local function praia_acabou(): boolean -- hora de recolher tudo e ir embora
    return FORTE[E.tempo or ""] == true or (E.raio_seg or 1e6) < 240 or (E.chuva or 0) > 0.22 or (E.furacao or "") ~= ""
end
local function roteiro(m: any): { any } -- o dia de praia desta pessoa
    local r: { any } = {}
    local function mais(o: string, a: number, b: number) table.insert(r, { o, a + rand() * (b - a) }) end
    local forte = (E.sens or 28) > 25 and rel.h > 9 and rel.h < 17
    if m.pesca then mais("stand_fishing", 240, 420); return r end
    if m.vigia then for _ = 1, 6 do mais("stand_binoculars", 40, 80); mais("stand_armscrossed", 20, 45) end; return r end
    if rel.h > 19 or rel.h < 6 then -- noite: conversa, bebida e musica
        for _ = 1, 3 do mais(um_de({ "sit_ground_drink", "sit_ground", "stand_drink", "stand_dance_latin_low", "sit_ground_smoke", "sit_ground_cellphone" }, rand()), 40, 90) end
        return r
    end
    if forte then mais(if rand() < 0.5 then "sit_ground_applysuntanlotion" else "stand_applysuntanlotion", 14, 22) end
    if m.esporte > 0.72 and rand() < 0.6 then
        mais(um_de({ "stand_stretch", "kneel_pushups_ground", "lying_plank", "stand_squats", "lying_ground_situps", "sit_ground_yoga" }, rand()), 25, 50)
        mais("caminhar", 40, 80)
    end
    if forte then
        mais("lying_ground_sunbathe_faceup", 60, 130)
        if rand() < 0.65 then mais("mar", 30, 70) end
        mais(um_de({ "lying_ground_sunbathe_facedown", "lying_ground_facedown_read_book", "lying_ground_facedown_cellphone", "sit_ground_read_book" }, rand()), 60, 120)
    else
        mais(um_de({ "sit_ground", "sit_ground_read_book", "sit_ground_cellphone", "stand_cellphone_camera" }, rand()), 50, 110)
    end
    mais(um_de({ "sit_ground_drink", "sit_ground_eat_handheldfood", "stand_drink" }, rand()), 30, 60)
    if rand() < 0.5 then mais(um_de({ "stand_cellphone_camera_selfie", "stand_camera_takephoto", "kneel_photograph" }, rand()), 14, 24) end
    if rand() < 0.55 then mais("caminhar", 40, 90) end
    if forte and rand() < 0.5 then mais("mar", 30, 60) end
    mais(um_de({ "sit_ground", "lying_ground_sunbathe_faceup", "sit_ground_cellphone" }, rand()), 40, 90)
    return r
end
local function passo_praia(p: any)
    local v = p.vaga
    if praia_acabou() or p.indo_embora then
        if p.etapa ~= "embora" then -- junta as coisas e sai pelo lado da cidade
            p.etapa, p.indo_embora = "embora", true
            local a = (rand() - 0.5) * 30
            local x, y = p.x - (S.ux or 0) * 85 - (S.uy or 0) * a, p.y - (S.uy or 0) * 85 + (S.ux or 0) * a
            local z = chao(x, y, p.z + 6) or p.z
            andar(p, x, y, z, if praia_acabou() then 2 else 1)
            p.fim = agora + 60
        elseif not p.andando or agora > p.fim then p.etapa = "fora"; passear(p.h) end
        return
    end
    if not p.rot then p.rot, p.i = roteiro(p.m), 0 end
    p.i += 1
    local r = p.rot[p.i]
    if not r then p.indo_embora = true; passo_praia(p); return end
    local o, seg = r[1], r[2]
    if o == "mar" then
        local x, y, z = nil, 0, 0
        if not mar_proibido() then x, y, z = ponto_no_mar(p) end
        if not x then p.troca = agora + 1; p.etapa = "fazendo"; return end
        p.etapa, p.volta, p.no_mar = "entrando_no_mar", seg, true
        andar(p, x, y, z, 1, true)
    elseif o == "caminhar" then -- ida e volta pela areia molhada
        local lado = if rand() < 0.5 then -1 else 1
        local d = 28 + rand() * 30
        local x, y = S.mar_x - S.ux * 2.5 - S.uy * d * lado, S.mar_y - S.uy * 2.5 + S.ux * d * lado
        local z = chao(x, y, eu.z + 5)
        if not z then p.troca = agora + 1; p.etapa = "fazendo"; return end
        p.etapa = "caminhando"
        andar(p, x, y, z, if p.m.esporte > 0.8 then 2 else 1, true)
    elseif p.vaga and dist(p.x, p.y, v.x, v.y) > 2.2 then -- volta para o seu lugar antes de deitar
        p.i -= 1
        p.etapa = "voltando"
        andar(p, v.x, v.y, v.z, 1, true)
    else
        p.etapa = "fazendo"
        p.troca = agora + seg
        cenario(p.h, o, seg + 20)
    end
end

-- ------------------------------------------------------------------ pessoa em cena: uma olhada por vez
local function cuidar_de(p: any)
    local m = p.m
    local x, y, z = onde(p.h)
    if not x or not sim("ENTITY::DOES_ENTITY_EXIST", p.h) then sair_de_cena(p, "soltar"); return end
    local ok, v = nat("ENTITY::GET_ENTITY_SPEED", "h->f32", p.h)
    p.x, p.y, p.z, p.v = x, y, z, if ok and type(v) == "number" then v else 0
    p.d = dist(x, y, eu.x, eu.y)
    if p.sumindo then -- entrando em casa
        local k = clamp((agora - p.sumindo) / 0.7, 0, 1)
        nat("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", p.h, floor(255 * (1 - k)), false)
        if k >= 1 then sair_de_cena(p, "apagar") end
        return
    end
    local okm, morto = nat("ENTITY::IS_ENTITY_DEAD", "h->b", p.h)
    if okm and morto == true then
        local k = tostring(m.id)
        if not m.turista_dia then guardado.mortos[k] = { n = ((guardado.mortos[k] or {}).n or 0) + 1, dia = rel.dia, nome = m.nome }; sujo = true end
        for _, v in ipairs({ m.par or false, m.filho or false, m.pai or false }) do if v then (v :: any).luto = { nome = m.nome, dia = rel.dia } end end
        m.morto = true
        sair_de_cena(p, "soltar")
        return
    end
    -- longe, ou longe e fora da vista: sai de cena e a vida segue no papel
    if p.d > 175 or (p.d > 130 and not a_vista(x, y, z)) or (p.etapa == "fora" and p.d > 60 and not a_vista(x, y, z)) then
        if not p.praia and not m.no_lugar then -- o resto do caminho segue no papel
            m.ox, m.oy, m.sai = x, y, rel.t
            m.chega = rel.t + dist(x, y, m.x, m.y) / 7
            m.ate = max(m.ate, m.chega + 4)
        end
        sair_de_cena(p, "apagar")
        return
    end
    if p.etapa == "entrando" and (agora > p.ate_entrar or p.d > 45 or not a_vista(x, y, z)) then sumir(p); return end
    if E.missao == true then
        if not a_vista(x, y, z) then sair_de_cena(p, "apagar") end
        return
    end
    -- tornado em cima: larga tudo e corre para o outro lado
    if (E.tornado or 1e6) < 4500 and E.tx and E.tromba ~= true and agora > (p.corre or 0) and dist(x, y, E.tx, E.ty) < 480 + 130 * (E.tor_ef or 1) then
        local d = max(dist(x, y, E.tx, E.ty), 1)
        p.corre, p.susto, p.andando = agora + 12, agora + 15, false
        parar(p.h)
        nat("TASK::TASK_FLEE_COORD", "h,v3,i32,u64->", p.h, x + (E.tx - x) / d * 40, y + (E.ty - y) / d * 40, z, 4, "0x0")
        if caminho.Em then caminho.Em.cara(p.h, "panico", 16, 6); if rand() < 0.4 then caminho.Em.voz(p.h, "medo") end end
        return
    end
    -- susto, briga ou tombo: quem manda e o jogo
    if sim("PED::IS_PED_FLEEING", p.h) or sim("PED::IS_PED_RAGDOLL", p.h) then
        p.susto = agora + 12
        p.andando = false
        return
    end
    if p.susto then
        if agora < p.susto then return end
        p.susto = nil
        m.oi_dia = rel.dia
        if p.praia then p.indo_embora = true; passo_praia(p) else m.ate = rel.t; ir(m, rel.t, "casa", m.casa.x, m.casa.y, 60); seguir(p) end
        return
    end
    -- como voce o tratou (botao de cumprimentar/provocar do proprio jogo)
    if p.d < 8 and agora > (p.prox_trato or 0) then
        local mal = entre_os_dois("PED::_GET_IS_PED_INSULTING_PED", eu.jog, p.h) or entre_os_dois("PED::_GET_IS_PED_INSULTING_PED", p.h, eu.jog)
        local bem = not mal and (entre_os_dois("PED::_GET_IS_PED_SAYING_HELLO_TO_PED", eu.jog, p.h)
            or entre_os_dois("PED::_GET_IS_PED_SAYING_HELLO_TO_PED", p.h, eu.jog))
        if bem or mal then
            local k = tostring(m.id)
            guardado.amigos[k] = clamp((guardado.amigos[k] or 0) + (if bem then 1 else -3), -6, 30)
            sujo = true
            p.prox_trato = agora + (if bem then 60 else 20)
            m.oi_dia = rel.dia
            return
        end
    end
    if p.d < 3.6 and agora - eu.tiro > 30 then cumprimentar(p) end
    if p.pausa then
        if agora < p.pausa then return end
        p.pausa = nil
        if p.praia then p.troca = agora elseif p.etapa == "fazendo" then atuar(p) end
    end
    if rel.show and not p.praia and p.etapa == "fazendo" and m.ato ~= "trabalho" and agora > (p.ceu or 0) then -- fogos: para e olha
        p.ceu, p.troca, p.no_banco = agora + 25 + rand() * 20, agora + 1.7, nil
        nat("TASK::TASK_TURN_PED_TO_FACE_COORD", "h,v3,i32->", p.h, rel.show.x, rel.show.y, p.z, 1600)
        return
    end
    if p.praia and p.etapa ~= "embora" and p.etapa ~= "fora" and praia_acabou() then -- raio ou chuva: larga tudo e sai
        p.andando = false
        passo_praia(p)
        return
    end
    -- no caminho: chegou, empacou ou segue
    if p.andando then
        if dist(x, y, p.tx, p.ty) < (if p.v < 0.3 then 2.6 else 1.3) then
            p.andando = false
            caminho.certos += if p.reto then 0 else 1
            if p.etapa == "entrando_no_mar" then
                p.etapa, p.troca, p.prox_mexer = "no_mar", agora + (p.volta or 40), agora + 5
                nat("TASK::TASK_STAND_STILL", "h,i32->", p.h, -1)
            elseif p.praia then passo_praia(p)
            else seguir(p) end
        elseif p.v > 0.25 then p.parado_desde = agora
        elseif agora - p.parado_desde > 3.5 then
            if not p.reto then caminho.falhas += 1 end
            p.travou = (p.travou or 0) + 1
            if p.travou <= 2 then andar(p, p.tx, p.ty, p.tz, p.tv, not p.reto)
            else
                p.travou, p.andando = 0, false
                if p.praia then passo_praia(p) else m.x, m.y, m.chega = x, y, min(m.chega, rel.t); seguir(p) end
            end
        end
        return
    end
    if p.praia then
        if p.etapa == "no_mar" then
            if agora >= p.troca or mar_proibido() then p.no_mar = false; passo_praia(p)
            elseif agora >= p.prox_mexer then -- anda um pouco na agua, sem ir para o fundo
                p.prox_mexer = agora + 6 + rand() * 6
                local nx, ny = x - S.uy * (rand() * 8 - 4) - S.ux * rand() * 1.5, y + S.ux * (rand() * 8 - 4) - S.uy * rand() * 1.5
                ir_reto(p.h, nx, ny, chao(nx, ny, z + 2) or z, 1)
            end
        elseif p.etapa ~= "fora" and agora >= (p.troca or 0) then passo_praia(p) end
        return
    end
    if rel.t >= m.ate then parar(p.h); seguir(p); return end
    if p.no_banco and agora > p.no_banco then
        p.no_banco = nil
        local o1, usa = nat("TASK::IS_PED_ACTIVE_IN_SCENARIO", "h,b->b", p.h, false)
        if not (o1 and usa == true) then atuar(p) end -- nao havia banco livre
        return
    end
    if agora >= (p.troca or 0) then
        if p.etapa == "indo" then seguir(p) else atuar(p) end
    end
    -- comecou a chover forte: quem esta de folga corre para casa
    if (E.chuva or 0) > 0.3 and m.ato ~= "trabalho" and m.ato ~= "casa" and p.etapa == "fazendo" then
        ir(m, rel.t, "casa", m.casa.x, m.casa.y, 40)
        seguir(p)
    end
end

-- quem acabou de nascer se reconhece por ainda estar invisivel; quem chega tarde demais e apagado, para nao sobrar gente invisivel no mapa
local Recem: any = require("leonida_recem")({ nat = nat, onde = onde, agora = function() return agora end, eu = function() return eu.jog end })
local mais_perto = Recem.mais_perto
local function ja_e_meu(h: string): boolean return meus[h] ~= nil end
local function nascer(m: any, x: number, y: number, z: number, r: number, eh_praia: boolean, vaga: any?): boolean
    local mod = rosto(m, eh_praia)
    if not mod then return false end
    local vizinho = mais_perto(x, y, z, 9)
    if vizinho then -- alguem em cima do lugar: espera, para nao confundir quem e quem
        local vx, vy = onde(vizinho)
        if vx and dist(vx, vy, x, y) < 3.5 then return false end
    end
    nascendo = { m = m, desde = agora }
    local novo = Recem.pedido(x, y, z, mod)
    nascendo.novo = novo
    if vaga then vaga.dono = m end
    local id = elenco:spawn_async({ model = mod, x = x, y = y, z = z, heading = r, snap_ground = true, behavior = "none", block_non_temp_events = false,
        mission_entity = true, visible = false, tag = "leonida", search_radius = 8, timeout_ms = 8000,
        async_candidates = function() return Recem.candidatos(novo, ja_e_meu) end }, function(h: any)
        nascendo = nil
        rostos.sem = rostos.sem or {}
        rostos.sem[mod] = if h then nil else (rostos.sem[mod] or 0) + 1 -- uniforme que o jogo nao carrega: vai de roupa comum
        if not h then
            if vaga then vaga.dono = nil end
            m.descanso = agora + 60
            Recem.desistir(novo)
            return
        end
        if dist(x, y, eu.x, eu.y) < 80 and a_vista(x, y, z) then -- demorou para chegar, e agora voce esta olhando para la: ainda invisivel, volta outra hora
            elenco:delete(h)
            if vaga then vaga.dono = nil end
            m.descanso = agora + 12
            return
        end
        nat("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, true)
        nat("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", h, 255, false)
        local p: any = { h = h, m = m, x = x, y = y, z = z, v = 0, d = dist(x, y, eu.x, eu.y), praia = eh_praia, vaga = vaga, etapa = "nasceu", desde = agora }
        m.cena = p
        meus[h] = p
        table.insert(cena, p)
        nat("PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", h, clamp(m.passo / 1.4, 0.82, 1.08)) -- cada um no seu passo
        if not m.farda or eh_praia then vise.events.emit("leonida:vestir", { quem = h, semente = sorte(m.s, 77), praia = eh_praia }) end -- a roupa dele para o tempo de hoje
        if eh_praia then passo_praia(p) else seguir(p) end
    end)
    return id ~= 0
end

local relevantes: { any } = {}
local prox_rel, prox_nascer, i_rel = 0.0, 0.0, 0
local function escolher_relevantes() -- quem mora, trabalha ou esta num raio de 500 m (uma parte por vez)
    if i_rel == 0 then
        if agora < prox_rel then return end
        relevantes.novos = {}
    end
    local fim = min(i_rel + 160, #gente)
    for i = i_rel + 1, fim do
        local m = gente[i]
        local w = m.trab
        if not m.morto and (dist(m.casa.x, m.casa.y, eu.x, eu.y) < 500 or (w and dist(w.x, w.y, eu.x, eu.y) < 420) or m.cena) then table.insert(relevantes.novos, m) end
    end
    i_rel = fim
    if i_rel >= #gente then
        i_rel, prox_rel = 0, agora + 6
        relevantes = relevantes.novos
    end
end
local volta_i = 0
local function cuidar_moradores()
    escolher_relevantes()
    -- a vida segue para todos os que importam (alguns por quadro)
    for _ = 1, min(6, #relevantes) do
        volta_i = volta_i % #relevantes + 1
        local m = relevantes[volta_i]
        if not m.cena then viver(m, rel.t) end
    end
    if not elenco or nascendo or agora < prox_nascer or E.missao == true or eu.v > 32 or agora - eu.tiro < 25 then return end
    prox_nascer = agora + 0.6
    local n = 0
    for _, p in ipairs(cena) do if not p.praia then n += 1 end end
    if n >= (if praia.sim then floor(CFG.por_perto / 2) else CFG.por_perto) then return end -- na praia a vez e dos banhistas
    local melhor, nota, mx, my = nil, 1e9, 0, 0
    for _, m in ipairs(relevantes) do
        if not m.cena and not m.morto and agora > (m.descanso or 0) and na_rua(m, rel.t) and m.ato ~= "praia" then
            local x, y, no_caminho = posicao(m, rel.t)
            local d = dist(x, y, eu.x, eu.y)
            -- quem ja vai entrar em casa ou no trabalho nao vale a pena trazer
            local fica = if no_caminho then (FORA[m.ato] == true and (m.ato ~= "trabalho" or not m.dentro)) or dist(x, y, m.x, m.y) > 45 else m.ate - rel.t > 7
            if d > 24 and d < 105 and fica then
                local k = abs(d - 60) + rand() * 25
                if k < nota then melhor, nota, mx, my = m, k, x, y end
            end
        end
    end
    if not melhor then return end
    melhor.descanso = agora + 4
    local x, y, z = lugar_de_pe(mx, my, eu.z + 0.5, 24)
    if not x then melhor.descanso = agora + 25; return end
    local d = dist(x, y, eu.x, eu.y)
    if d < 20 or (d < 80 and a_vista(x, y, z)) then return end -- ninguem aparece do nada na sua frente
    for _, p in ipairs(cena) do if dist(p.x, p.y, x, y) < 2.5 then return end end
    melhor.volta_dada = nil
    if nascer(melhor, x, y, z, rumo(x, y, melhor.x, melhor.y), false) then prox_nascer = agora + 1.6 else melhor.descanso = agora + 45 end
end

local function cuidar_praia()
    if agora >= praia.prox then
        praia.prox = agora + 1
        if na_areia_agora() then praia.visto = agora end
        praia.sim = CFG.praia_viva and agora - praia.visto < 40 and (S.mar or 1e6) < 140 and S.mar_x ~= nil and E.missao ~= true
    end
    if not praia.sim then return end
    cuidar_vagas()
    if not elenco or nascendo or agora < praia.prox_gente or praia_acabou() or agora - eu.tiro < 40 then return end
    praia.prox_gente = agora + 1.2
    local g = if type(E.gente) == "number" then E.gente else (if rel.h > 9 and rel.h < 18 then 0.7 else 0.1)
    local n, vigia, pesca = 0, false, false
    for _, p in ipairs(cena) do
        if p.praia and p.etapa ~= "fora" then
            n += 1
            vigia, pesca = vigia or p.m.vigia == true, pesca or p.m.pesca == true
        end
    end
    local alvo = floor(CFG.na_praia * min(1, g * 1.25) + 0.5)
    if g > 0.02 then alvo = max(alvo, 1) end
    if n >= alvo then return end
    -- uma vaga livre que a camera nao esta vendo
    local livre = {}
    for _, v in ipairs(praia.vagas) do
        if not v.dono then
            local d = dist(v.x, v.y, eu.x, eu.y)
            if d > 12 and d < 95 and (d > 82 or not a_vista(v.x, v.y, v.z)) then table.insert(livre, v) end
        end
    end
    if #livre == 0 then return end
    local v = livre[floor(rand() * #livre) + 1]
    -- morador da vizinhanca de folga que gosta de sol; se nao houver, turista (o mesmo durante o dia)
    local m = nil
    for _, o in ipairs(relevantes) do
        if not o.cena and not o.morto and o.sol > 0.5 and o.praia_dia ~= rel.dia and (o.ato == "casa" or o.ato == "passear" or o.ato == "sentar") and rel.t >= o.chega and agora > (o.descanso or 0) then m = o; break end
    end
    if not m then
        praia.i_turista = ((praia.i_turista or 0) + 1) % 40
        local s = 900000 + rel.dia % 1000 * 64 + praia.i_turista
        m = criar_morador({ nome = "", x = v.x, y = v.y, n = 1, hotel = true }, s, 0)
        m.turista_dia = rel.dia
        local usados = {}
        for _, p in ipairs(cena) do usados[p.m.nome] = true end
        Quem.nome_livre(m, usados) -- ninguem com o nome de quem ja esta por perto
    end
    m.vigia, m.pesca = nil, nil
    if not vigia and g > 0.15 and rel.h > 8.5 and rel.h < 18 then m.vigia = true
    elseif not pesca and (rel.h < 8 or rel.h > 17.5) and rand() < 0.4 then m.pesca = true end
    if nascer(m, v.x, v.y, v.z, rumo(v.x, v.y, v.x + (S.ux or 0), v.y + (S.uy or 1)), true, v) then
        m.praia_dia = rel.dia
        m.x, m.y, m.ato, m.chega, m.ate = v.x, v.y, "praia", rel.t, rel.t + 150
        praia.prox_gente = agora + 2.2
    else praia.prox_gente = agora + 12 end
end

-- ------------------------------------------------------------------ rua viva: as pessoas comuns tambem sentem
local rua: any = { espera = {}, ocupado = {}, seco = {}, ativos = {}, usados = {}, fugas = {}, n = 0, prox = 6, abrigos = {}, prox_abrigo = 0, i = 0, sombras = {}, vez = 0, prox_corpo = 0, desmaios = 0 }
local POLICIA = { [0xA49E591C] = true, [0x11CA4541] = true }
local de_farda: any = (function(): any local ok, f = pcall(require, "leonida_fardas"); return if ok then f else function() return false end end)()
local function comum(h: any, socorro: boolean?): boolean -- pedestre comum, livre, que podemos ajudar a viver?
    local r = rua.ativos[h]
    if meus[h] then return false end
    if socorro then -- para acudir alguem vale tambem quem bebia agua, descansava ou ja fez algo ha pouco
        if r and (r.caido or r.de or r.par) then return false end
    elseif r or (rua.usados[h] or -1e9) > agora then return false end
    if not sim("PED::IS_PED_ON_FOOT", h) or sim("ENTITY::IS_ENTITY_A_MISSION_ENTITY", h) or not sim("PED::IS_PED_HUMAN", h) then return false end
    if sim("PED::IS_PED_FLEEING", h) or sim("PED::IS_PED_RAGDOLL", h) or sim("ENTITY::IS_ENTITY_DEAD", h) then return false end
    local o1, usa = nat("PED::IS_PED_USING_ANY_SCENARIO", "h,b->b", h, false)
    if not o1 or (usa == true and not r) then return false end -- atendente, vendedor, gente sentada: ja tem o que fazer
    local o2, tipo = nat("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->i32", h)
    if o2 and tipo ~= 6 then return false end
    local o3, g = nat("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", h)
    if o3 and POLICIA[g] then return false end
    local o4, m = nat("ENTITY::GET_ENTITY_MODEL", "h->u64", h) -- garcom, caixa, seguranca, obra...: esta trabalhando
    return not (o4 and type(m) == "string" and de_farda(m))
end
-- teto que segura a chuva: marquise e varanda (mapa) ou ponto de onibus e guarda-sol de mesa (objeto baixo); braco de semaforo e poste nao
local function teto(x: number, y: number, z: number): boolean
    return raio(x, y, z + 1.2, x, y, z + 10, 1) or raio(x, y, z + 1.2, x, y, z + 4.3, 16)
end
local function procurar_abrigo(sombra: boolean?, perto_de: any?) -- marquise, toldo, ponto de onibus: chao com teto por cima (ou na sombra)
    if agora < rua.prox_abrigo then return end
    rua.prox_abrigo = agora + (if sombra then 0.6 else 0.25)
    local l = if sombra then rua.sombras else rua.abrigos
    for i = #l, 1, -1 do -- a sombra anda com o sol: vale por alguns minutos
        if dist(l[i].x, l[i].y, eu.x, eu.y) > 85 or (sombra and agora - l[i].em > 200) then table.remove(l, i) end
    end
    if #l >= (if sombra then 10 else 14) then return end
    local a, r = rand() * 6.2832, 6 + rand() * 42
    local cx, cy, cz = eu.x, eu.y, eu.z
    if perto_de and rand() < 0.6 then cx, cy, cz, r = perto_de.x, perto_de.y, perto_de.z, 3 + rand() * 32 end -- em volta de quem esta se molhando
    local x, y, z = lugar_de_pe(cx + cos(a) * r, cy + sin(a) * r, cz + 0.5, 18)
    if not x then return end
    for _, o in ipairs(l) do if dist(o.x, o.y, x, y) < 3 then return end end
    local tem
    if sombra then tem = raio(x + E.sx * 0.5, y + E.sy * 0.5, z + 1.5, x + E.sx * 60, y + E.sy * 60, z + 1.5 + E.sz * 60) else tem = teto(x, y, z) and teto(x + cos(a) * 0.8, y + sin(a) * 0.8, z) end
    if tem then table.insert(l, { x = x, y = y, z = z, n = 0, em = agora }) end
end
local function vontade(): (string?, number, boolean) -- o que alguem sente vontade de fazer agora: cenario, segundos, usa o mapa?
    local h, sens, s = rel.h, E.sens or 26, rand()
    if praia.sim and s < 0.35 then return um_de({ "stand_cellphone_camera_selfie", "stand_camera_takephoto", "stand_applysuntanlotion", "sit_ground" }, rand()), 18, false end
    if sens > 33 and h > 9 and h < 18 then
        if s < 0.4 then return "stand_drink", 16, false elseif s < 0.6 then return "stand_exhausted", 11, false elseif s < 0.8 then return "mapa", 45, true end
        return "stand_applysuntanlotion", 14, false
    end
    if sens < 14 then return if s < 0.6 then "stand_armscrossed" else "stand_smoke", 16, false end
    if entre(h, 11.3, 14) or entre(h, 18, 20.5) then
        if s < 0.45 then return "stand_eat_handheldfood", 28, false elseif s < 0.7 then return "mapa", 50, true end
    elseif entre(h, 6, 9.5) then
        if s < 0.4 then return "stand_drink_cellphone", 22, false elseif s < 0.55 then return "stand_stretch_arms", 7, false end
    elseif entre(h, 22, 5) then
        if s < 0.3 then return "stand_stretch_arms", 7, false elseif s < 0.45 then return "stand_smoke", 26, false end
    end
    if s < 0.62 then return "stand_cellphone", 20, false end
    if s < 0.78 then return "mapa", 55, true end
    if s < 0.86 then return "stand_browse_window", 14, false end
    return "stand_checkmap", 12, false
end
local function largar_rua(h: any, r: any, descanso: number)
    rua.ativos[h] = nil
    rua.n -= 1
    rua.usados[h] = agora + descanso
    if r.abrigo then r.abrigo.n -= 1 end
    if r.abrigo_sol then r.abrigo_sol.n -= 1 end
end
local function ir_fazer(h: any, x: number, y: number, z: number, faz: string, seg: number, pressa: boolean): any -- anda ate la e faz
    local r = { desde = agora, ate = agora + 30, x = x, y = y, faz = faz, seg = seg }
    ir_desviando(h, x, y, z, if pressa then 2 else 1)
    rua.ativos[h] = r
    rua.n += 1
    return r
end
-- os dois mais proximos largam o que faziam e correm para la: um se ajoelha, o outro liga pedindo socorro
local function chamar_ajuda(de: any, x: number, y: number, z: number, alcance: number, seg: number): number
    local l: { any } = {}
    for _, q in ipairs(perto.lista) do
        if q ~= de then
            local qx, qy = onde(q)
            local d = if qx then dist(qx, qy, x, y) else 1e9
            if d < alcance and comum(q, true) then table.insert(l, { h = q, d = d, a = math.atan2(qy - y, qx - x) }) end
        end
    end
    table.sort(l, function(a, b) return a.d < b.d end)
    for i = 1, min(2, #l) do
        local q = l[i]
        local r = rua.ativos[q.h]
        if r then parar(q.h); largar_rua(q.h, r, 0) end
        local longe = if i == 1 then 1.0 else 2.3
        ir_fazer(q.h, x + cos(q.a) * longe, y + sin(q.a) * longe, z, if i == 1 then "kneel_inspect" else "stand_cellphone", seg, true).de = de
    end
    return min(2, #l)
end
-- calor demais por tempo demais: a pessoa cai; duas pessoas de perto param, uma ajuda e a outra liga pedindo socorro
local bqueda = buffer.create(128)
local function passar_mal(h: any, x: number, y: number, z: number, f: any)
    sentir.aliviar(f, "desmaio")
    buffer.fill(bqueda, 0, 0)
    buffer.writeu32(bqueda, 0, 0x1D381118)
    buffer.writei32(bqueda, 4, 32000)
    buffer.writei32(bqueda, 8, 41000)
    if not nat("PED::_REQUEST_RAGDOLL_FOR_PED", "h,buf->b", h, bqueda) then return end
    rua.ativos[h] = { desde = agora, ate = agora + 42, caido = true }
    rua.n += 1
    rua.desmaios += 1
    log("alguem passou mal com o calor")
    chamar_ajuda(h, x, y, z, 24, 26)
    pcall(vise.events.emit, "leonida:caido", { x = x, y = y, z = z, motivo = "calor", quem = h })
end
do
    local ok, criar = pcall(require, "leonida_emocao")
    if ok and type(criar) == "function" then rua.Em = (criar :: any)({ nat = nat, agora = function() return agora end }) end
    caminho.Em = rua.Em
end
vise.events.on("leonida:ocupar", function(m) -- outro script do mod precisa desta pessoa agora (tornado, alerta no celular, susto)
    if type(m) ~= "table" or type(m.quem) ~= "string" then return end
    local r, seg = rua.ativos[m.quem], tonumber(m.seg) or 10
    rua.ocupado[m.quem] = max(rua.ocupado[m.quem] or 0, agora + seg)
    if r then largar_rua(m.quem, r, seg) else rua.usados[m.quem] = max(rua.usados[m.quem] or 0, agora + seg) end
end)
vise.events.on("leonida:atendendo", function(m) -- a ambulancia esta vindo: espera sentado
    local r = if type(m) == "table" then rua.ativos[m.quem] else nil
    if r and r.caido then r.espera = true; r.ate = max(r.ate, agora + (tonumber(m.ate) or 120)) end
end)
vise.events.on("leonida:liberado", function(m) -- atendido: levanta e segue a vida
    local r = if type(m) == "table" then rua.ativos[m.quem] else nil
    if r and r.caido then r.ate = min(r.ate, agora + 3) end
end)
vise.events.on("leonida:desmaio", function(m) -- voce desmaiou na rua: quem esta por perto corre para ajudar
    if type(m) ~= "table" or type(m.x) ~= "number" or E.missao == true or agora - eu.tiro < 40 then return end
    if chamar_ajuda(eu.jog, m.x, m.y, m.z or eu.z, 22, 12) > 0 then pcall(vise.subtitle.show, T("Ei! Você está bem? Alguém chama ajuda!", "Hey! Are you okay? Somebody call for help!"), 3200) end
end)
-- o que o corpo desta pessoa pede agora; devolve o registro do que ela foi fazer
local function atender(h: any, x: number, y: number, z: number, f: any, q: string): any
    if q == "desmaio" then passar_mal(h, x, y, z, f); return nil end
    if q == "sombra" then
        local ab, md = nil, 34
        for _, a in ipairs(rua.sombras) do
            local da = dist(a.x, a.y, x, y)
            if a.n < 3 and da < md then ab, md = a, da end
        end
        sentir.aliviar(f, if ab then "sombra" else "beber")
        if ab then
            local r = ir_fazer(h, ab.x + (rand() - 0.5) * 1.4, ab.y + (rand() - 0.5) * 1.4, ab.z, if rand() < 0.55 then "stand_exhausted" else "stand_drink", 16 + rand() * 14, false)
            r.abrigo_sol = ab
            ab.n += 1
            return nil
        end
        q = "beber"
    else sentir.aliviar(f, q) end
    local r: any = { desde = agora, ate = agora + 18 }
    if q == "beber" then if not cenario(h, "stand_drink", 26) then return nil end; r.ate = agora + 13 + rand() * 7
    elseif q == "comer" then if not cenario(h, "stand_eat_handheldfood", 40) then return nil end; r.ate = agora + 24 + rand() * 10
    elseif q == "frio" then if not cenario(h, "stand_armscrossed", 28) then return nil end; r.ate = agora + 9 + rand() * 9
    elseif q == "descansar" then if not cenario(h, "stand_exhausted", 28) then return nil end; r.ate = agora + 11 + rand() * 7
    elseif q == "sentar" then r.mapa = true; r.ate = agora + 60 + rand() * 25; no_mapa(h, x, y, z, 18, 60) end
    return r
end
-- uma pessoa por vez: atualiza a ficha de quem esta por perto (suor, passo, humor, vapor da respiracao)
local function sentir_um()
    sentir.vapor()
    sentir.faxina()
    if agora < rua.prox_corpo or #perto.lista == 0 or E.sens == nil or E.missao == true then return end
    rua.prox_corpo = agora + 0.15
    rua.vez = rua.vez % #perto.lista + 1
    local h = perto.lista[rua.vez]
    local x, y, z = onde(h)
    if not x then return end
    local d = dist(x, y, eu.x, eu.y)
    if d > 60 or not sim("PED::IS_PED_ON_FOOT", h) then return end
    local p = meus[h]
    if not sentir.fichas[h] and not p and (not sim("PED::IS_PED_HUMAN", h) or sim("ENTITY::IS_ENTITY_A_MISSION_ENTITY", h) or sim("ENTITY::IS_ENTITY_DEAD", h)) then return end
    local ok, v = nat("ENTITY::GET_ENTITY_SPEED", "h->f32", h)
    local r = rua.ativos[h]
    sentir.ver(h, x, y, z, if ok and type(v) == "number" then v else 0, d, rel.h, r ~= nil and r.abrigo ~= nil and r.chegou == true, if p then clamp(p.m.passo / 1.4, 0.82, 1.08) else 1)
end
-- furacao em cima: quem ainda esta na rua, na areia ou nadando larga tudo e corre para dentro (do lado do mar, para longe dele)
local function esvaziar_rua(apressados: boolean?) -- furacao em cima: fogem; nas ultimas horas antes dele: vao embora depressa
    if agora < (rua.prox_fuga or 0) then return end
    rua.prox_fuga = agora + 0.4
    for k = 1, min(8, #perto.lista) do
        rua.i = rua.i % #perto.lista + 1
        local h = perto.lista[rua.i]
        if not meus[h] and (rua.fugas[h] or -1e9) < agora and sim("PED::IS_PED_ON_FOOT", h) and sim("PED::IS_PED_HUMAN", h) and not sim("ENTITY::IS_ENTITY_A_MISSION_ENTITY", h)
            and not sim("ENTITY::IS_ENTITY_DEAD", h) and not sim("PED::IS_PED_RAGDOLL", h) then
            local o, g = nat("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", h)
            local x, y, z = onde(h)
            local no_mar = x ~= nil and (S.mar or 1e6) < 260 and ((z :: number) < 1.9 + (E.mare_m or 0) or sim("ENTITY::IS_ENTITY_IN_WATER", h)) -- na agua ou na areia baixa
            local rv = rua.ativos[h]
            if x and apressados and ((rv and rv.caido) or (rua.ocupado[h] or -1e9) > agora or sim("PED::IS_PED_FLEEING", h)) then rua.fugas[h] = agora + 6
            elseif x and not (o and POLICIA[g]) and dist(x, y, eu.x, eu.y) < 130 and (E.olho ~= true or no_mar) then
                local r = rua.ativos[h]
                if r then largar_rua(h, r, 60) end
                rua.fugas[h], rua.usados[h] = agora + 35, agora + 60
                local ux, uy = S.ux, S.uy
                if (S.mar or 1e6) > 500 or not ux then local a = math.rad(E.dir or 90); ux, uy = math.sin(a), math.cos(a) end -- longe do mar: a favor do vento
                if apressados then
                    local a, m = (rand() - 0.5) * 1.4, 55 + rand() * 40
                    parar(h)
                    ir_desviando(h, x - (ux * cos(a) - uy * sin(a)) * m, y - (uy * cos(a) + ux * sin(a)) * m, z, if rand() < 0.7 then 2 else 1)
                else nat("TASK::TASK_FLEE_COORD", "h,v3,i32,u64->", h, x + ux * 40, y + uy * 40, z, 4, "0x0") end
                return
            end
        end
    end
end
-- aguaceiro: quem conversava, esperava ou estava sentado sem teto nao fica ali parado. A gente que o jogo poe em lugar
-- marcado nao sai sozinha: corre para a marquise mais perto; sem nenhuma por ali, vai embora andando
rua.servico = {} -- quem esta trabalhando nao larga o posto por causa da chuva
for _, n in ipairs({ "stand_construction_flagger", "prop_hostessbooth_stand", "stand_shopkeeper", "stand_counter_shopkeeper", "stand_guard_unarmed", "stand_guard_rifle", "stand_guard_rifle_bored",
    "stand_police_guard", "prop_djbooth_latin", "prop_djbooth_techno", "prop_djbooth_joh", "prop_djbooth_hiphop", "prop_cashdrawer_teller", "prop_flattopgrill_cook_meat", "prop_flattopgrill_cook_veggies",
    "prop_bbqgas_cook_burgers", "stand_counter_computer", "stand_counter_laptop", "stand_counter_chop_veggies", "stand_surveyconstruction", "stand_patrol_military",
    "stand_sweep_withpushbroom", "stand_sweep_withstrawbroom", "stand_sweep_withdustpan", "stand_clean_window" }) -- quem varre largaria a vassoura na calcada
    do rua.servico[JO(n)] = true end
local function sem_teto(h: any): (number?, number, number)
    if meus[h] or rua.ativos[h] or (rua.ocupado[h] or -1e9) > agora or (rua.seco[h] or -1e9) > agora then return nil, 0, 0 end
    if not sim("PED::IS_PED_ON_FOOT", h) or not sim("PED::IS_PED_HUMAN", h) or sim("ENTITY::IS_ENTITY_A_MISSION_ENTITY", h) then return nil, 0, 0 end
    if sim("PED::IS_PED_FLEEING", h) or sim("PED::IS_PED_RAGDOLL", h) or sim("ENTITY::IS_ENTITY_DEAD", h) then return nil, 0, 0 end
    local o1, tipo = nat("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->i32", h)
    if not o1 or type(tipo) ~= "number" or tipo < 4 or tipo > 6 then return nil, 0, 0 end
    local o2, v = nat("ENTITY::GET_ENTITY_SPEED", "h->f32", h)
    if not o2 or type(v) ~= "number" or v > 0.5 then return nil, 0, 0 end -- quem ja vai andando e com o resto do codigo
    local o3, g = nat("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", h)
    if o3 and POLICIA[g] then return nil, 0, 0 end
    local o4, m = nat("ENTITY::GET_ENTITY_MODEL", "h->u64", h)
    if o4 and type(m) == "string" and de_farda(m) then return nil, 0, 0 end
    local o5, faz = nat("TASK::_GET_SCENARIO_TYPE_OF_POINT_PED_IS_USING", "h->u32", h)
    if o5 and rua.servico[faz] then return nil, 0, 0 end
    local x, y, z = onde(h)
    if not x or dist(x, y, eu.x, eu.y) > 75 or teto(x, y, z) then return nil, 0, 0 end
    return x, y, z
end
local function embaixo(ab: any): (number, number) -- um canto livre que ainda esteja debaixo do teto
    for _ = 1, 4 do
        local x, y = ab.x + (rand() - 0.5) * 2.2, ab.y + (rand() - 0.5) * 2.2
        if teto(x, y, ab.z) then return x, y end
    end
    return ab.x, ab.y
end
local function sair_da_chuva()
    if agora < (rua.prox_molhado or 0) or #perto.lista == 0 or rua.n >= CFG.na_rua + 22 then return end
    rua.prox_molhado = agora + 0.25
    for k = 1, min(3, #perto.lista) do
        rua.j = (rua.j or 0) % #perto.lista + 1
        local h = perto.lista[rua.j]
        local x, y, z = sem_teto(h)
        if x then
            local ab, md = nil, 60
            for _, a in ipairs(rua.abrigos) do
                local da = dist(a.x, a.y, x, y)
                if a.n < 4 and da < md then ab, md = a, da end
            end
            rua.molhado = { x = x, y = y, z = z }
            local v = (rua.espera[h] or 0) + 1
            if not ab and v < 5 then rua.espera[h] = v; rua.seco[h] = agora + 2.5; return end -- ainda procurando um teto por ali
            rua.espera[h] = nil
            parar(h)
            if not ab then passear(h); rua.usados[h], rua.seco[h] = agora + 60, agora + 60; return end
            ab.n += 1
            local r: any = { desde = agora, ate = agora + 140 + rand() * 160, abrigo = ab, ox = x, oy = y }
            r.x, r.y = embaixo(ab)
            ir_desviando(h, r.x, r.y, ab.z, 2)
            rua.ativos[h] = r
            rua.n += 1
            return
        end
    end
end
local function cuidar_rua()
    if (E.tempo == "hurricane" or E.furacao == "landfall") and E.missao ~= true then -- no olho so a praia continua proibida
        esvaziar_rua()
        if E.olho ~= true then return end
    elseif (E.falta_furacao or 999) < 3 and (E.vento or 0) > 14 and E.missao ~= true and CFG.rua_viva and agora - eu.tiro >= 40 then
        esvaziar_rua(true) -- quem ainda esta na rua corre para casa
        return
    end
    local chove = (E.chuva or 0) > 0.14
    if chove and E.missao ~= true then
        procurar_abrigo(false, rua.molhado)
        if CFG.rua_viva and agora - eu.tiro >= 40 and not rel.show then sair_da_chuva() end
    elseif (E.sens or 26) > 31 and (E.sf or 0) > 0.3 and E.missao ~= true then procurar_abrigo(true) end
    if agora < rua.prox then return end
    rua.prox = agora + 0.5
    if agora > (rua.prox_faxina or 60) then -- quem ja foi embora sai das listas
        rua.prox_faxina = agora + 60
        for h, t in pairs(rua.usados) do if t < agora then rua.usados[h], rua.espera[h] = nil, nil end end
        for h, t in pairs(rua.fugas) do if t < agora then rua.fugas[h] = nil end end
        for h, t in pairs(rua.ocupado) do if t < agora then rua.ocupado[h] = nil end end
        for h, t in pairs(rua.seco) do if t < agora then rua.seco[h] = nil end end
    end
    local tenso = agora - eu.tiro < 40 or E.missao == true
    for h, r in pairs(rua.ativos) do
        if chove and not r.abrigo and not r.caido and not r.molhou then -- comecou a chover: larga o lanche, o telefone, a conversa...
            r.molhou = true
            local x, y, z = onde(h)
            if x and not teto(x, y, z) then r.ate = min(r.ate, agora + 1.5 + rand() * 6) end
        end
        if not sim("ENTITY::DOES_ENTITY_EXIST", h) then largar_rua(h, r, 1)
        elseif r.caido then -- desmaiado: fica no chao; depois senta e espera a ambulancia, ou levanta sozinho e sai devagar
            if r.espera and not r.sentou and agora > r.desde + 34 then r.sentou = true; cenario(h, "sit_ground_exhausted", 240) end
            if agora >= r.ate then parar(h); passear(h); largar_rua(h, r, 400) end
        elseif sim("PED::IS_PED_FLEEING", h) or sim("PED::IS_PED_RAGDOLL", h) then largar_rua(h, r, 120) -- o jogo assume
        elseif tenso then parar(h); largar_rua(h, r, 200); passear(h)
        elseif r.faz then
            local x, y = onde(h)
            if x and not r.chegou and dist(x, y, r.x, r.y) < 1.7 then
                r.chegou, r.ate = true, agora + r.seg
                cenario(h, r.faz, r.seg + 10)
            end
            if agora > r.ate then parar(h); passear(h); largar_rua(h, r, 200) end
        elseif r.abrigo then
            local x, y = onde(h)
            local falta = if x then dist(x, y, r.x, r.y) else 1e9
            local _, v = nat("ENTITY::GET_ENTITY_SPEED", "h->f32", h)
            if not r.chegou and (falta < 0.9 or (falta < 2.6 and agora > r.desde + 3 and (tonumber(v) or 1) < 0.3)) then
                r.chegou, r.vira = true, agora + 1.3
                outra_ordem(h) -- de frente para a rua, olhando a chuva
                nat("TASK::TASK_TURN_PED_TO_FACE_COORD", "h,v3,i32->", h, r.ox or eu.x, r.oy or eu.y, eu.z, 1200)
            elseif r.vira and agora > r.vira then
                r.vira = nil
                cenario(h, um_de({ "stand_armscrossed", "stand_wait", "stand_cellphone" }, rand()), 300)
            end
            if not chove or agora > r.ate or (not r.chegou and agora > r.desde + 25) then parar(h); passear(h); largar_rua(h, r, 90) end
        elseif r.par then
            if agora >= r.ate then parar(h); passear(h); largar_rua(h, r, 260) end
        elseif agora >= r.ate then parar(h); passear(h); largar_rua(h, r, 240)
        elseif r.mapa and agora > r.desde + 14 and not r.visto then
            r.visto = true
            local ok, usa = nat("TASK::IS_PED_ACTIVE_IN_SCENARIO", "h,b->b", h, false)
            if not (ok and usa == true) then passear(h); largar_rua(h, r, 60) end
        end
    end
    if tenso or not CFG.rua_viva or #perto.lista == 0 or rel.show then return end -- na hora dos fogos quem cuida da rua e o leonida_festas
    if not chove and rua.n < CFG.na_rua + 2 then -- primeiro quem esta precisando mesmo
        for k = 1, min(5, #perto.lista) do
            local h = perto.lista[(rua.i + k) % #perto.lista + 1]
            local f = sentir.fichas[h]
            local q = if f and agora - f.em < 12 and f.d > 4 and f.d < 55 then sentir.quer(f, rel.h) else nil
            if q and comum(h) and (q == "desmaio" or rand() < 0.5) then
                local x, y, z = onde(h)
                local r = if x then atender(h, x, y, z, f, q) else nil
                if r then rua.ativos[h] = r; rua.n += 1 end
                rua.i += k
                return
            end
        end
    end
    if rua.n >= (if chove then CFG.na_rua + 4 else CFG.na_rua) or rand() > (if chove then 0.8 else 0.35) then return end
    rua.i = rua.i % #perto.lista + 1
    local h = perto.lista[rua.i]
    if not comum(h) then return end
    local x, y, z = onde(h)
    if not x then return end
    local d = dist(x, y, eu.x, eu.y)
    if d < 5 or d > 60 then return end
    local r: any = { desde = agora, ate = agora + 20 }
    if chove then
        local fc = sentir.fichas[h]
        if (if fc then fc.forte > 0.78 else rand() < 0.25) then rua.usados[h] = agora + 60; return end -- tem gente que nao liga para chuva
        local ab, md = nil, 45
        for _, a in ipairs(rua.abrigos) do
            local da = dist(a.x, a.y, x, y)
            if a.n < 3 and da < md then ab, md = a, da end
        end
        if not ab then return end
        ab.n += 1
        r.abrigo, r.ate = ab, agora + 100 + rand() * 80
        r.x, r.y = embaixo(ab)
        r.ox, r.oy = x, y
        ir_desviando(h, r.x, r.y, ab.z, 2)
    else
        -- dois conhecidos que se cruzam param para conversar
        local outro = perto.lista[rua.i % #perto.lista + 1]
        if outro ~= h and rand() < 0.3 and comum(outro) then
            local x2, y2 = onde(outro)
            if x2 and dist(x, y, x2, y2) < 5 and dist(x, y, x2, y2) > 0.9 then
                local seg = 14 + rand() * 18
                for _, q in ipairs({ { h, outro }, { outro, h } }) do
                    virar_para(q[1], q[2], floor(seg * 1000))
                    rua.ativos[q[1]] = { desde = agora, ate = agora + seg, par = q[2] }
                    rua.n += 1
                end
                falar(h, if rand() < 0.5 then "amigo" else "oi", outro)
                return
            end
        end
        local nome, seg, mapa = vontade()
        if not nome then return end
        r.ate = agora + seg * (0.8 + rand() * 0.5)
        if mapa then
            r.mapa = true
            r.ate += 14
            no_mapa(h, x, y, z, 16, seg)
        elseif not cenario(h, nome, seg + 10) then return end
    end
    rua.ativos[h] = r
    rua.n += 1
end

-- ------------------------------------------------------------------ quadro a quadro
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
local passar_tempo, vez = require("leonida_relogio")(nat), 0
vise.on_tick(function()
    local passou, andando
    agora, passou, andando = passar_tempo()
    local dt = clamp(passou, 0.001, 0.25)
    if obra.fase < 4 then parte("montagem", montar) end
    ler_estado()
    if E.parado == true or not andando then return end -- jogo pausado
    local ok, jog = nat("PLAYER::PLAYER_PED_ID", "->h")
    if not ok or not vise.native.handle_valid(jog) then return end
    eu.jog = jog
    local x, y, z = onde(jog)
    if not x then return end
    eu.x, eu.y, eu.z = x, y, z
    parte("relogio", ler_relogio)
    if not rel.ok then return end
    if agora >= (eu.prox or 0) then
        eu.prox = agora + 0.25
        local o1, v = nat("ENTITY::GET_ENTITY_SPEED", "h->f32", jog)
        eu.v = if o1 and type(v) == "number" then v else 0
        eu.pe = sim("PED::IS_PED_ON_FOOT", jog)
        if min(S.tiro_ha or 1e9, S.explosao_ha or 1e9) < 3 or sim("PED::IS_PED_SHOOTING", jog) then eu.tiro = agora end
    end
    if agora >= perto.prox then
        perto.prox = agora + 2
        perto.lista = ler_perto()
        local areia = praia.sim and agora - praia.visto < 5
        for _, h in ipairs(perto.lista) do if not meus[h] then parte("rostos", aprender, h, areia) end end
    end
    if elenco then
        parte("elenco", elenco.tick, elenco, dt)
        if Fer then parte("ferramenta", Fer.cuidar) end
        if Passos then parte("passos", Passos.cuidar) end
        if nascendo and agora - nascendo.desde > 15 then nascendo = nil end
        if #Recem.atrasados > 0 then parte("atrasados", Recem.passo, function(h: string) elenco:delete(h) end, ja_e_meu) end
        if #cena > 0 then -- duas pessoas por quadro: cada uma e vista varias vezes por segundo
            for _ = 1, min(2, #cena) do
                vez = vez % #cena + 1
                local p = cena[vez]
                if p then parte("pessoa", cuidar_de, p) end
                if #cena == 0 then break end
            end
        end
        for _, p in ipairs(cena) do if p.sumindo and p ~= cena[vez] then parte("pessoa", cuidar_de, p); break end end
    end
    if CFG.moradores then parte("moradores", cuidar_moradores) end
    parte("praia", cuidar_praia)
    parte("rua", cuidar_rua)
    parte("corpo", sentir_um)
    if rua.Em then rua.Em.cuidar() end
    guardar()
end)

pcall(vise.exports.provide, "leonida.moradores", function()
    return { em_cena = #cena, na_rua = rua.n, conhecidos = #relevantes, praia = praia.sim == true, total = #gente, sentindo = sentir.n or 0, desmaios = rua.desmaios }
end)
vise.on_unload(function()
    prox_guardar = 0
    guardar()
    for h in pairs(rua.ativos) do pcall(parar, h) end
    if rua.Em then pcall(rua.Em.limpar) end
    if Fer then pcall(Fer.limpar) end
    if Passos then pcall(Passos.limpar) end
    if elenco then -- pedido ha um instante, ou atrasado: ja pode estar no mundo, sem dono e invisivel
        if nascendo and nascendo.novo then table.insert(Recem.atrasados, nascendo.novo) end
        for _, q in ipairs(Recem.atrasados) do
            local ok, l = pcall(Recem.candidatos, q, ja_e_meu)
            if ok then for _, h in ipairs(l) do pcall(elenco.delete, elenco, h) end end
        end
    end
    pcall(sentir.limpar)
    pcall(vise.exports.revoke, "leonida.moradores")
end)
pcall(function()
    (vise :: any).__bancada.moradores = { gente = gente, cena = cena, rua = rua, praia = praia, rel = rel, eu = eu, guardado = guardado, viver = viver, decidir = decidir,
        posicao = posicao, na_rua = na_rua, relevantes = function() return relevantes end, casas = casas, caminho = caminho, CFG = CFG, perto = perto,
        obra = obra, montar = montar, sentir = sentir, Quem = Quem, rosto = rosto }
end)
log("carregado: montando casas e moradores")
