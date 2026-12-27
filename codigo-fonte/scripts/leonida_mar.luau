-- Leonida Viva: mar grosso e furacao em volta de voce (26/12/2026). Script proprio.
-- O mar do jogo tem um limite de altura perto da praia. Por cima dele entram aqui os efeitos do proprio jogo:
--  * quando o mar cresce (vento forte, frente fria, as ondas compridas de um furacao ao largo), fileiras de onda quebram no
--    raso: a crista branca nasce na profundidade certa para a altura da onda, cai em espuma, anda ate a areia e escorre;
--  * onda que bate em muro, pier e pedra levanta agua;
--  * furacao: o sol some atras da tempestade, a rua fica cinza e pesada, e o vento carrega folha, papel e borrifo;
--  * coisas leves soltas na rua e na praia sao arrastadas pelo vento, e os barcos ja foram para lugar seguro.
-- Nao cria gente nem carro; dos objetos soltos, no maximo seis por vez, e recolhe todos. Em missao fica quieto e devolve tudo.

local CFG = {
    arrebentacao = true,      -- ondas quebrando na praia
    batida_no_muro = true,    -- agua batendo em muro, pier e pedra
    ceu_de_furacao = true,    -- ceu fechado, sem sol, durante o furacao
    folhas_ao_vento = true,    -- folha, papel e borrifo no ar com vento muito forte
    coisas_arrastadas = true,  -- folha de palmeira, galho, caixa de papelao, engradado...
}

local B = require("leonida_base")("Mar")
local nat, eu, clamp, log = B.nat, B.eu, B.clamp, B.log
local rand, sqrt, abs, floor, min, max, sin, cos, pi = math.random, math.sqrt, math.abs, math.floor, math.min, math.max, math.sin, math.cos, math.pi
local function lerp(a: number, b: number, t: number): number return a + (b - a) * t end
local function suave(t: number): number t = clamp(t, 0, 1); return t * t * (3 - 2 * t) end

-- ------------------------------------------------------------------ camera e nivel do mar
local cam = { x = 0.0, y = 0.0, z = 0.0, fx = 1.0, fy = 0.0, graus = false }
local function ler_cam()
    local ok, x, y, z = nat("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
    if ok and type(x) == "number" and x == x and abs(x) > 0.01 then cam.x, cam.y, cam.z = x, y, z else cam.x, cam.y, cam.z = eu.x, eu.y, eu.z + 1 end
    local ok2, _, _, rz = nat("CAMERA::GET_FINAL_RENDERED_CAM_ROT", "i32->v3", 2)
    if ok2 and type(rz) == "number" and rz == rz then
        if abs(rz) > 3.3 then cam.graus = true end
        if cam.graus then rz = math.rad(rz) end
        cam.fx, cam.fy = -sin(rz), cos(rz)
    end
end
local NATURAL = 0.30 -- altura do mar no mapa, sem mare
local nivel = NATURAL
local bw = buffer.create(16)
local function agua_viva(x: number, y: number): number -- altura da agua com as ondas do jogo
    buffer.fill(bw, 0, 0)
    local ok, tem = nat("WATER::GET_WATER_HEIGHT", "v3,buf->b", x, y, nivel + 0.5, bw)
    local h = if ok and tem == true then buffer.readf32(bw, 0) else nivel
    return if h == h and abs(h - nivel) < 4 then h else nivel
end

-- ------------------------------------------------------------------ o fundo do mar em quadradinhos de 7 m, guardado na memoria
local LADO, ALCANCE = 7, 14 -- metros; quadradinhos para cada lado (98 m: mais longe o jogo nao responde)
local ALTO = 900.0          -- chao mais alto que a agua sem fundo por baixo (muro, casa, barranco)
local fundo: { [number]: number } = {}
local nf, orcamento = 0, 0
local function chave(ix: number, iy: number): number return (ix + 8192) * 16384 + iy + 8192 end
local function ler_fundo(ix: number, iy: number): number?
    local k = chave(ix, iy)
    local h = fundo[k]
    if h then return h end
    if orcamento <= 0 then return nil end
    orcamento -= 1
    local c = B.chao(ix * LADO, iy * LADO, nivel + 1.4)
    if not c then c = if B.chao(ix * LADO, iy * LADO, nivel + 45) then ALTO else nil end
    if not c then return nil end -- longe demais: o chao ainda nao chegou
    fundo[k] = c; nf += 1
    return c
end
local function fundo_em(x: number, y: number): number? -- entre os quadradinhos ja lidos
    local fx, fy = x / LADO, y / LADO
    local ix, iy = floor(fx), floor(fy)
    local a, b = fundo[chave(ix, iy)], fundo[chave(ix + 1, iy)]
    local c, d = fundo[chave(ix, iy + 1)], fundo[chave(ix + 1, iy + 1)]
    if not (a and b and c and d) or max(a, b, c, d) >= ALTO then return nil end
    fx -= ix; fy -= iy
    return lerp(lerp(a, b, fx), lerp(c, d, fx), fy)
end

-- mar aberto ou baia? Do lado de fora de uma praia de mar aberto nao ha loja nem casa nenhuma por quilometros
local fora: { [string]: number } = {}
local terra: { number } = {} -- x, y dos lugares conhecidos do mapa
do
    local ok, D = pcall(require, "leonida_dados")
    for _, texto in ipairs(if ok and type(D) == "table" then { (D :: any).lugares or "", (D :: any).marcos or "" } else {}) do
        for x, y in string.gmatch(texto, "%a+|(%-?[%d%.]+)|(%-?[%d%.]+)|") do table.insert(terra, tonumber(x) :: number); table.insert(terra, tonumber(y) :: number) end
    end
end
local function largura_da_agua(x: number, y: number, ox: number, oy: number): number -- 1 = mar aberto; perto de 0,2 = canal
    local k = floor(x / 150) .. ":" .. floor(y / 150) .. ":" .. floor(math.atan2(oy, ox) / 0.8)
    local v = fora[k]
    if v then return v end
    v = 1
    for i, d in ipairs({ 350, 700, 1300, 2200 }) do
        local px, py, r2 = x + ox * d, y + oy * d, (0.6 * d) ^ 2
        for n = 1, #terra, 2 do
            if (terra[n] - px) ^ 2 + (terra[n + 1] - py) ^ 2 < r2 then v = ({ 0.2, 0.35, 0.5, 0.65 })[i]; break end
        end
        if v < 1 then break end
    end
    fora[k] = v
    return v
end

-- ------------------------------------------------------------------ onde a onda quebra e onde ela bate
local N = 2 * ALCANCE + 1
local costa: any = { em_x = 1e9, em_y = 1e9, nivel = 0, i = 0, pronto = false, prox = 0, vale = 0, d = {}, x0 = 0, y0 = 0, perto = {}, longe = {}, muro = {} }
local lista_i: { any } = {}
for ix = -ALCANCE, ALCANCE do for iy = -ALCANCE, ALCANCE do
    if ix * ix + iy * iy <= ALCANCE * ALCANCE then table.insert(lista_i, { ix, iy, ix * ix + iy * iy }) end
end end
table.sort(lista_i, function(a, b) return a[3] < b[3] end)
-- quantos metros faltam dali ate a areia seca (entre os quadradinhos)
local function ate_a_areia(x: number, y: number): number?
    local fx, fy = x / LADO - costa.x0, y / LADO - costa.y0
    local ix, iy = floor(fx), floor(fy)
    if ix < 0 or iy < 0 or ix >= N - 1 or iy >= N - 1 then return nil end
    local d, k = costa.d, iy * N + ix
    local a, b, c, e = d[k], d[k + 1], d[k + N], d[k + N + 1]
    if not a or max(a, b, c, e) > 400 then return nil end
    fx -= ix; fy -= iy
    return lerp(lerp(a, b, fx), lerp(c, e, fx), fy)
end
local function para_a_areia(x: number, y: number): (number?, number) -- rumo da praia, visto de um trecho de uns 40 m
    local r = 2.6 * LADO
    local a, b, c, d = ate_a_areia(x - r, y), ate_a_areia(x + r, y), ate_a_areia(x, y - r), ate_a_areia(x, y + r)
    if not (a and b and c and d) then return nil, 0 end
    local gx, gy = a - b, c - d
    local g = sqrt(gx * gx + gy * gy)
    if g < 0.7 * r then return nil, 0 end -- no meio de um canal: nao ha um lado so
    return gx / g, gy / g
end
local function mapear() -- le o fundo em volta aos poucos; no fim mede a distancia ate a areia e separa os lugares
    if costa.i == 0 then
        if B.agora < costa.prox then return end
        costa.prox = B.agora + 1.5
        if costa.pronto and B.dist(cam.x, cam.y, costa.em_x, costa.em_y) < 14 and abs(nivel - costa.nivel) < 0.12 and B.agora < costa.vale then return end
        if nf > 9000 then table.clear(fundo); nf = 0 end
        costa.cx, costa.cy, costa.ax, costa.ay = floor(cam.x / LADO + 0.5), floor(cam.y / LADO + 0.5), cam.x, cam.y
    end
    orcamento = 14
    while costa.i < #lista_i do
        local c = lista_i[costa.i + 1]
        if not ler_fundo(costa.cx + c[1], costa.cy + c[2]) and orcamento <= 0 then return end
        costa.i += 1
    end
    costa.i, costa.pronto, costa.vale = 0, true, B.agora + 20
    costa.em_x, costa.em_y, costa.nivel, costa.x0, costa.y0 = costa.ax, costa.ay, nivel, costa.cx - ALCANCE, costa.cy - ALCANCE
    local d, seco = table.create(N * N, 999), false
    d[0] = 999
    for iy = 0, N - 1 do for ix = 0, N - 1 do
        local h = fundo[chave(costa.x0 + ix, costa.y0 + iy)]
        local e = h ~= nil and h > nivel - 0.12
        d[iy * N + ix] = if e then 0 else 999
        seco = seco or e
    end end
    if seco then -- distancia ate o seco mais perto: uma passada para la e outra para ca
        for iy = 0, N - 1 do for ix = 0, N - 1 do
            local k = iy * N + ix
            local v = d[k]
            if v > 0 then
                if ix > 0 then v = min(v, d[k - 1] + LADO) end
                if iy > 0 then
                    v = min(v, d[k - N] + LADO)
                    if ix > 0 then v = min(v, d[k - N - 1] + LADO * 1.414) end
                    if ix < N - 1 then v = min(v, d[k - N + 1] + LADO * 1.414) end
                end
                d[k] = v
            end
        end end
        for iy = N - 1, 0, -1 do for ix = N - 1, 0, -1 do
            local k = iy * N + ix
            local v = d[k]
            if v > 0 then
                if ix < N - 1 then v = min(v, d[k + 1] + LADO) end
                if iy < N - 1 then
                    v = min(v, d[k + N] + LADO)
                    if ix < N - 1 then v = min(v, d[k + N + 1] + LADO * 1.414) end
                    if ix > 0 then v = min(v, d[k + N - 1] + LADO * 1.414) end
                end
                d[k] = v
            end
        end end
    end
    costa.d = d
    local perto, longe, muro = {}, {}, {}
    if seco then
        for _, c in ipairs(lista_i) do
            local ix, iy = costa.cx + c[1], costa.cy + c[2]
            local h = fundo[chave(ix, iy)]
            local p = if h then nivel - h else -1
            if p > 0.55 then
                local da = d[(iy - costa.y0) * N + ix - costa.x0]
                if p < 4.5 and da > 16 and da < 130 then table.insert(if p < 1.5 then perto else longe, { x = ix * LADO, y = iy * LADO, p = p }) end
                if da < 2 * LADO then
                    for _, v in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
                        local q = fundo[chave(ix + v[1], iy + v[2])]
                        if q and q > nivel + 0.7 then table.insert(muro, { x = ix * LADO, y = iy * LADO, p = p, ux = v[1], uy = v[2] }); break end
                    end
                end
            end
        end
    end
    costa.perto, costa.longe, costa.muro = perto, longe, muro
end
local function escolher(l: { any }, perto: number, limite: number): any -- um lugar da lista, de preferencia na frente da camera
    local melhor, nota = nil, 0
    for _ = 1, min(#l, 12) do
        local c = l[rand(1, #l)]
        local dx, dy = c.x - cam.x, c.y - cam.y
        local d = sqrt(dx * dx + dy * dy)
        if d > perto and d < limite then
            local n = (0.35 + max((dx * cam.fx + dy * cam.fy) / d, 0)) * (0.4 + rand())
            if n > nota then melhor, nota = c, n end
        end
    end
    if melhor and melhor.mar == nil then -- tem agua do mar ali? (piscina e lago ficam em outra altura)
        local h = B.agua(melhor.x, melhor.y, nivel + 2)
        melhor.mar = h ~= nil and abs(h - nivel) < 0.6
        if not melhor.ux then local ux, uy = para_a_areia(melhor.x, melhor.y); melhor.ux, melhor.uy = ux, uy; melhor.mar = melhor.mar and ux ~= nil end
        if melhor.mar then melhor.ab = largura_da_agua(melhor.x, melhor.y, -melhor.ux, -melhor.uy) end
    end
    return if melhor and melhor.mar then melhor else nil
end

-- ------------------------------------------------------------------ a onda inteira: crista, queda e espuma escorrendo
local PACOTE = "ent_core"
local FASES = { { f = "ent_wtr_shorewave_crest", k = 1.0 }, { f = "ent_wtr_shorewave_slump", k = 1.0 }, { f = "ent_wtr_shorewave_wash", k = 0.8 } }
local vivos: { any } = {}
local surfe = { ate = 0.0, x = 0.0, y = 0.0 }
pcall(vise.events.on, "surf.state", function(s: any)
    if type(s) == "table" and s.board == true and type(s.x) == "number" then surfe.ate, surfe.x, surfe.y = B.agora + 2, s.x, s.y end
end)
local function lancar(c: any, altura: number, n: number)
    if B.agora < surfe.ate and B.dist(c.x, c.y, surfe.x, surfe.y) < 90 then return end -- ali quem faz a onda e a prancha
    local vao = 4.6 + altura * 1.1
    local da = ate_a_areia(c.x, c.y)
    if not da then return end
    local pico, k = rand(1, n), 0.88 + rand() * 0.24
    local v = sqrt(9.8 * clamp(c.p, 0.5, 2.6)) * 0.85
    for i = 1, n do
        local q = (i - (n + 1) / 2) * vao + (rand() - 0.5) * 1.6
        local x, y = c.x - c.uy * q, c.y + c.ux * q
        for _ = 1, 2 do -- acompanha a curva da praia: a mesma distancia da areia
            local e = ate_a_areia(x, y)
            if e then local s = clamp(e - da, -9, 9); x += c.ux * s; y += c.uy * s end
        end
        local h, e = fundo_em(x, y), ate_a_areia(x, y)
        if h and e and nivel - h > 0.45 and abs(e - da) < 8 then
            local rola = clamp((e - 9) / v, 3.2, 10) -- segundos rolando ate perto da areia
            table.insert(vivos, { x = x, y = y, ux = c.ux, uy = c.uy, v = v, h0 = altura, esc = (1.2 + altura * 4.6) * k * (0.85 + rand() * 0.3) * (1 - 0.3 * abs(i - pico) / n),
                em = B.agora + abs(i - pico) * 0.2 + rand() * 0.15, fx = {}, r = math.atan2(-c.ux, c.uy),
                de = { 0, 1.5, rola - 0.8 }, ate = { 2.6, rola + 0.6, rola + 4 } })
        end
    end
end
local function cuidar_ondas()
    for i = #vivos, 1, -1 do
        local e = vivos[i]
        local t = B.agora - e.em
        if t >= e.ate[3] then
            for j = 1, 3 do if e.fx[j] then B.fim_laco(e.fx[j]) end end
            table.remove(vivos, i)
        elseif t >= 0 then
            local freia = e.ate[2]
            local d = e.v * (if t < freia then t - 0.02 * t * t else freia - 0.02 * freia * freia + 1.6 * (1 - math.exp(-(t - freia) / 1.6)) * 0.6) -- no fim sobe a areia e para
            local x, y = e.x + e.ux * d, e.y + e.uy * d
            local z, chao = agua_viva(x, y), fundo_em(x, y)
            local p = if chao then nivel - chao else 1
            if chao and chao > z then z = chao + 0.04 end
            local k = clamp((0.6 + 1.05 * max(p, 0.1)) / e.h0, 0.4, 1) -- a onda baixa conforme o fundo sobe
            local dc = sqrt((x - cam.x) ^ 2 + (y - cam.y) ^ 2)
            if dc < 16 then k *= lerp(0.4, 1, dc / 16) end -- colada na camera a espuma cobria a tela inteira de branco
            for j, f in ipairs(FASES) do
                local id = e.fx[j]
                if t >= e.de[j] and t < e.ate[j] and p > -0.55 then
                    if id == nil then
                        id = B.laco(PACOTE, f.f, x, y, z, e.r, e.esc * f.k * k, 400, { scale = 1 })
                        e.fx[j] = id or false
                    elseif id then
                        nat("GRAPHICS::SET_PARTICLE_FX_LOOPED_OFFSETS", "i32,v3,v3->", id, x, y, z, 0, 0, e.r)
                        nat("GRAPHICS::SET_PARTICLE_FX_LOOPED_SCALE", "i32,f32->", id, e.esc * f.k * k)
                    end
                    if id then
                        local u = (t - e.de[j]) / (e.ate[j] - e.de[j])
                        local s = min(1, u * 4, (1 - u) * 2.5)
                        if j == 1 then B.evo(id, "crest", s) else B.evo(id, "slump", s); if j == 3 then B.evo(id, "crest", s) end end
                    end
                elseif id then B.fim_laco(id); e.fx[j] = false end
            end
        end
    end
end
local function largar_ondas()
    for _, e in ipairs(vivos) do for j = 1, #FASES do if e.fx[j] then B.fim_laco(e.fx[j]) end end end
    vivos = {}
end

local prox_onda, prox_fora, prox_batida = 0.0, 0.0, 0.0
local mar_agora = { onda = 0.0, altura = 0.0 }
local function altura_ali(c: any, altura: number, vento: number): number -- no raso so cabe onda baixa; na baia so o vento faz onda
    local h = min(altura, 0.6 + 1.05 * c.p)
    return if c.ab >= 1 then h else min(h, 1.7 * c.ab * clamp((vento - 9) / 20, 0, 1))
end
local function cuidar_costa(E: any)
    local onda, vento = tonumber(E.onda) or 0, tonumber(E.vento) or 0
    if E.olho == true then onda = max(onda, 4) end -- no olho o vento para, mas o mar continua revolto
    mar_agora.onda = onda
    if onda < 0.9 or cam.z > nivel + 70 or eu.v > 45 then return end
    local altura = clamp(0.3 + onda * 0.42, 0.5, 2.8) -- com que altura ela chega perto da areia
    mar_agora.altura = altura
    mapear()
    if not costa.pronto then return end
    local k = clamp((onda - 0.9) / 4, 0, 1)
    if CFG.arrebentacao and #vivos < 64 then
        if B.agora >= prox_onda and #costa.perto > 0 then
            prox_onda = B.agora + lerp(8, 3.2, k) * (0.7 + rand() * 0.6)
            local c = escolher(costa.perto, 12, 98)
            local h = if c then altura_ali(c, altura, vento) * (0.75 + rand() * 0.35) else 0
            if h > 0.45 then lancar(c, h, floor(lerp(5, 10, k) * (0.8 + rand() * 0.4) + 0.5)) end
        end
        if altura > 1.0 and B.agora >= prox_fora and #costa.longe > 0 then -- mar grosso: a onda ja quebra la fora
            prox_fora = B.agora + lerp(8, 3.6, k) * (0.7 + rand() * 0.6)
            local c = escolher(costa.longe, 25, 98)
            local h = if c then altura_ali(c, altura, vento) * (0.8 + rand() * 0.35) else 0
            if h > 0.6 then lancar(c, h, floor(lerp(5, 9, k) + 0.5)) end
        end
    end
    if CFG.batida_no_muro and B.agora >= prox_batida and #costa.muro > 0 and onda > 1.2 then
        prox_batida = B.agora + lerp(4.5, 0.7, k) * (0.5 + rand())
        local c = escolher(costa.muro, 5, 80)
        local h = if c then min(altura, if c.ab >= 1 then altura else (0.5 + c.ab) * clamp((vento - 10) / 22, 0, 1) * 1.8) else 0
        if h > 0.4 then
            local a, b = 0.0, LADO + 0.0 -- acha a beira do muro entre os dois quadradinhos
            for _ = 1, 4 do
                local m = (a + b) / 2
                local g = B.chao(c.x + c.ux * m, c.y + c.uy * m, nivel + 1.4)
                if g and g < nivel - 0.2 then a = m else b = m end
            end
            local q = (rand() - 0.5) * LADO
            local x, y = c.x + c.ux * (a - 0.2) - c.uy * q, c.y + c.uy * (a - 0.2) + c.ux * q
            B.estalo(PACOTE, if rand() < 0.6 then "ent_wtr_splash_wall" else "ent_wtr_splash_rock", x, y, agua_viva(x, y), h * (0.55 + rand() * 0.6), math.atan2(-c.ux, c.uy))
            nat("GRAPHICS::_SET_TRIGGERED_PARTICLE_FX_NON_LOOPED_EVOLUTION", "u32,f32->", vise.joaat("speed"), 1)
        end
    end
end

-- ------------------------------------------------------------------ ceu do furacao: sem sol, cinza e pesado
local CEU = { light_dir_sun_mult = 0.0, postfx_desaturation = 0.5, color_temperature_tint = 0.2, postfx_exposure = 0.95,
    postfx_color_grading_global_gain_r = 1.13, postfx_color_grading_global_gain_g = 0.98, postfx_color_grading_global_gain_b = 1.07, -- tira o tom esverdeado: cinza de tempestade
    gpu_drop_fx_size_x_multiplier = 3.0, gpu_drop_fx_size_y_multiplier = 2.0 } -- a chuva sem sol quase nao se ve: pingo maior, riscado pelo vento
local CORRIGE = vise.joaat("postfx_color_grading_enabled")
local ceu: any = { w = 0.0, posto = false, prox = 0 }
local function soltar_ceu()
    if not ceu.posto then return end
    ceu.posto = false
    for nome in pairs(CEU) do nat("VISE::_CLEAR_TIMECYCLE_VAR_OVERRIDE", "u32->b", vise.joaat(nome)) end
    nat("VISE::_CLEAR_TIMECYCLE_VAR_OVERRIDE", "u32->b", CORRIGE)
end
local function cuidar_ceu(E: any)
    local quer = CFG.ceu_de_furacao and E.tempo == "hurricane" and E.olho ~= true and E.missao ~= true
    if not quer and ceu.w <= 0 and not ceu.posto then return end
    ceu.w = clamp(ceu.w + (if quer then B.dt / 45 elseif E.olho == true then -B.dt / 25 else -B.dt / 110), 0, 1)
    if B.agora < ceu.prox then return end
    ceu.prox = B.agora + (if ceu.w > 0 and ceu.w < 1 then 0.25 else 2.5) -- cheio: confere de vez em quando
    if ceu.w <= 0 then soltar_ceu(); return end
    local w = suave(ceu.w)
    nat("VISE::_SET_TIMECYCLE_VAR_OVERRIDE", "u32,f32->b", CORRIGE, 1)
    for nome, alvo in pairs(CEU) do
        local ok, b = nat("VISE::_GET_TIMECYCLE_VAR", "u32->f32", vise.joaat(nome)) -- o valor do proprio jogo naquela hora (o nosso nao aparece aqui)
        if ok and type(b) == "number" and b == b then
            if nome == "postfx_exposure" then alvo = b + alvo * clamp((tonumber(E.sz) or 0) * 3, 0, 1) end -- so de dia: a noite fica escura mesmo
            nat("VISE::_SET_TIMECYCLE_VAR_OVERRIDE", "u32,f32->b", vise.joaat(nome), lerp(b, alvo, w))
        end
    end
    ceu.posto = true
end

-- ------------------------------------------------------------------ folhas, papel e borrifo no ar
local ar: any = { fx = {}, prox = 0, w = 0 }
local function largar_ar() for _, id in ipairs(ar.fx) do B.fim_laco(id) end; ar.fx = {} end
local function cuidar_ar(E: any)
    local vento = tonumber(E.vento) or 0
    local quer = CFG.folhas_ao_vento and vento > 17 and E.olho ~= true and E.missao ~= true and E.abrigado ~= true
    if not quer then if #ar.fx > 0 then largar_ar() end; return end
    if B.agora < ar.prox then return end
    ar.prox = B.agora + 0.4
    local a = math.rad(tonumber(E.dir) or 90) -- de onde o vento vem: seno = leste, cosseno = norte
    local ox, oy = sin(a), cos(a)
    local w = clamp((vento - 15) / 22, 0.15, 1)
    if #ar.fx == 0 then
        for _, tipo in ipairs({ "woodland", "city", "countryside" }) do -- folha, papel e galho fino
            local id = B.laco("core", "region_wind_debris_" .. tipo, cam.x, cam.y, cam.z, 0, 1, 80, { wind = 1, windsim = 1 })
            if id then table.insert(ar.fx, id) end
        end
        if #ar.fx == 0 then ar.prox = B.agora + 20; return end
    end
    for i, id in ipairs(ar.fx) do -- um pouco contra o vento, para as folhas passarem por voce
        local lado = (i - 2) * 9
        nat("GRAPHICS::SET_PARTICLE_FX_LOOPED_OFFSETS", "i32,v3,v3->", id, cam.x + ox * 9 - oy * lado + cam.fx * 8, cam.y + oy * 9 + ox * lado + cam.fy * 8, cam.z + 1.5, 0, 0, 0)
        B.evo(id, "wind", w); B.evo(id, "windstrong", w)
    end
end

-- ------------------------------------------------------------------ coisas leves que o vento arrasta
local LEVES = { -- modelo, quanto o vento carrega (1 = quase na velocidade dele), so na praia
    { "prop_am_palm_frond_01a", 0.42 }, { "prop_am_palm_frond_01a", 0.42 }, { "prop_am_palm_frond_01a", 0.42 }, { "vfx_broken_banana_leaf_01", 0.5 }, { "vfx_broken_branch_01", 0.3 },
    { "vfx_broken_branch_02", 0.3 }, { "prefab_am_rubbish_cardboard_01", 0.5 }, { "prop_am_box_cardboard_01a", 0.45 }, { "prop_am_crate_plastic_01a", 0.32 },
    { "prop_am_beach_bucket_01a", 0.45, true }, { "prop_am_lounger_01a", 0.2, true }, { "prop_am_beachball_01a", 0.75, true } }
local soltas: { any } = {}
local prox_solta, soltando = 0.0, false
local function vel(h: string): (number, number, number)
    local ok, x, y, z = nat("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", h, 0)
    if ok and type(x) == "number" then return x, y, z end
    return 0, 0, 0
end
local function largar_soltas() for _, s in ipairs(soltas) do B.apagar(s.h) end; soltas = {} end
local function cuidar_soltas(E: any)
    local vento = tonumber(E.vento) or 0
    local quer = CFG.coisas_arrastadas and vento > 20 and E.tempo == "hurricane" and E.olho ~= true and E.missao ~= true
    if not quer and #soltas == 0 then return end
    local a = math.rad(tonumber(E.dir) or 90)
    local ox, oy = sin(a), cos(a) -- de onde vem; as coisas vao para o outro lado
    for i = #soltas, 1, -1 do
        local s = soltas[i]
        local x, y, z = B.onde(s.h)
        local d = if x then B.dist(x, y, eu.x, eu.y) else 1e6
        if not x or d > 95 or (z :: number) < nivel - 1.5 or ((not quer or B.agora > s.ate) and not B.a_vista(x, y, z :: number, 1.5)) then
            table.remove(soltas, i); B.apagar(s.h)
        elseif quer and B.agora >= s.prox then
            s.prox = B.agora + 0.12 + rand() * 0.2
            -- a rajada pega, arrasta, solta e pega de novo; de vez em quando levanta do chao e rola
            local raj = clamp(0.35 + 0.75 * sin(B.agora * s.ritmo + s.fase), 0, 1)
            local cx, cy, cz = vel(s.h)
            local v = vento * s.leva * raj
            if v > 1.5 then
                local k = 0.16 + 0.2 * raj
                local lado = sin(B.agora * 1.7 + s.fase * 2) * v * 0.18
                local pulo = if rand() < 0.10 * raj then 1.2 + rand() * 2.6 * s.leva / 0.4 else 0
                nat("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", s.h, lerp(cx, -ox * v - oy * lado, k), lerp(cy, -oy * v + ox * lado, k), cz + pulo)
                if pulo > 0 then nat("ENTITY::SET_ENTITY_ANGULAR_VELOCITY", "h,v3->", s.h, (rand() - 0.5) * 7, (rand() - 0.5) * 7, (rand() - 0.5) * 9) end
            end
        end
    end
    if not quer or soltando or B.agora < prox_solta or #soltas >= 6 or E.abrigado == true then return end
    prox_solta = B.agora + 1.2 + rand() * 2.5
    local r, l = 30 + rand() * 32, (rand() - 0.5) * 44 -- nasce contra o vento e passa por voce
    local x, y = eu.x + ox * r - oy * l, eu.y + oy * r + ox * l
    local z = B.chao(x, y, eu.z + 2.5)
    if not z or abs(z - eu.z) > 5 then return end
    local molhado = z < nivel + 0.1
    if molhado or (B.a_vista(x, y, z, 1.5) and r < 46) then return end
    local areia = z < nivel + 2.2 and #costa.perto > 0
    local que = LEVES[rand(1, #LEVES)]
    if que[3] and not areia then que = LEVES[1] end
    soltando = true
    B.objeto(que[1], x, y, z + 0.5, function(h)
        soltando = false
        if not h then return end
        nat("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, rand() * 360)
        nat("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, false)
        nat("ENTITY::SET_ENTITY_DYNAMIC", "h,b->", h, true)
        nat("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", h, -ox * vento * 0.2, -oy * vento * 0.2, 1.5)
        table.insert(soltas, { h = h, leva = que[2] * (0.8 + 0.4 * rand()), fase = rand() * 6.28, ritmo = 0.7 + rand() * 0.9, prox = 0, ate = B.agora + 22 + rand() * 14 })
    end, false)
end

-- ------------------------------------------------------------------ quadro a quadro
local barcos = true
vise.on_tick(function()
    if not B.quadro() then return end
    local E = B.E
    if not E.num then return end -- sem o leonida_viva nao ha tempo de verdade: nada a fazer
    ler_cam()
    if E.missao == true then
        if #vivos > 0 then largar_ondas() end
        if #ar.fx > 0 then largar_ar() end
        if #soltas > 0 then largar_soltas() end
        B.parte("ceu", cuidar_ceu, E)
        return
    end
    nivel = NATURAL + (tonumber(E.mare_m) or 0)
    B.parte("costa", cuidar_costa, E)
    B.parte("ondas", cuidar_ondas)
    B.parte("ceu", cuidar_ceu, E)
    B.parte("ar", cuidar_ar, E)
    B.parte("soltas", cuidar_soltas, E)
    -- na vespera os barcos vao para a marina: o jogo para de por barco novo no mar
    local solto = not ((tonumber(E.falta_furacao) or 999) < 24 and (tonumber(E.falta_furacao) or 999) > -14)
    if solto ~= barcos then barcos = solto; nat("VEHICLE::SET_RANDOM_BOATS", "b->", solto) end
end)
vise.on_unload(function()
    largar_ondas(); largar_ar(); largar_soltas(); soltar_ceu()
    if not barcos then nat("VEHICLE::SET_RANDOM_BOATS", "b->", true) end
    B.encerrar()
end)
pcall(vise.exports.provide, "leonida.mar", function() return { vivos = #vivos, perto = #costa.perto, longe = #costa.longe, muro = #costa.muro, altura = mar_agora.altura, ceu = ceu.w, folhas = #ar.fx, soltas = #soltas } end)
