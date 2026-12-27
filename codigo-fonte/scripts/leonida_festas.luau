-- Leonida Viva: datas especiais (24/12/2026). Script proprio. Usa o calendario do proprio jogo.
--  * Natal (enfeites de 1o de dezembro a 6 de janeiro), Ano-Novo, 4 de julho, Halloween, Acao de Gracas,
--    Black Friday, Pascoa, dia das maes e dos pais, Carnaval de Little Cuba, Super Bowl, feriados prolongados.
--  * Fogos em cima da agua no 4 de julho (21 h) e na virada do ano, com contagem; e fogos de quintal pelo bairro
--    nas noites em volta. O estouro chega atrasado, como o som de verdade (343 m por segundo).
--  * Quem esta na rua para, olha para o ceu, filma e comemora. Papai Noel, rena, boneco de neve, abobora e
--    baloes aparecem nas pracas e nas portas das lojas.
--  * Cada data muda o movimento de gente e de carros ("leonida.festas", lido pelo leonida_viva).
-- Chuva forte, vento forte, furacao e tornado cancelam a festa. Nada acontece durante missao.

local CFG = { enfeites = true, fogos = true, quintal = true, gente = true, contagem = true }

local B = require("leonida_base")("Festas")
local seguro = require("leonida_seguro")("festas", function() return B.agora end, B.log)
local nat, eu, dist, clamp, log, T = B.nat, B.eu, B.dist, B.clamp, B.log, B.T
local rand, floor, min, max, abs, sin, cos = math.random, math.floor, math.min, math.max, math.abs, math.sin, math.cos

-- ------------------------------------------------------------------ calendario
local function pascoa(a: number): (number, number) -- mes e dia do domingo de Pascoa
    local g, c = a % 19, a // 100
    local h = (c - c // 4 - (8 * c + 13) // 25 + 19 * g + 15) % 30
    local i = h - (h // 28) * (1 - (h // 28) * (29 // (h + 1)) * ((21 - g) // 11))
    local l = i - (a + a // 4 + i + 2 - c + c // 4) % 7
    local m = 3 + (l + 40) // 44
    return m, l + 28 - 31 * (m // 4)
end
-- pe e carro: { das, ate, quantas vezes o movimento normal }
local DATAS: { [string]: any } = {
    natal_vespera = { "Véspera de Natal", "Christmas Eve", "As lojas fecham cedo e a cidade esvazia para a ceia. À meia-noite ainda soltam uns fogos.", "Stores close early and the city empties for dinner. A few fireworks go off at midnight.",
        pe = { { 10, 17, 1.2 }, { 19, 24, 0.45 } }, carro = { { 10, 17, 1.15 }, { 19, 24, 0.45 } } },
    natal = { "Natal", "Christmas Day", "Manhã vazia, cada um em casa com a família. À tarde a praia e as praças enchem.", "Empty morning, everyone home with family. Beaches and parks fill up in the afternoon.",
        folga = true, pe = { { 0, 1, 1.4 }, { 5, 12, 0.4 }, { 13, 18, 1.15 } }, carro = { { 0, 24, 0.55 } } },
    reveillon = { "Véspera de Ano-Novo", "New Year's Eve", "Contagem à meia-noite, com fogos em cima da água. A rua enche a partir das nove.", "Countdown at midnight with fireworks over the water. Streets fill up from nine o'clock.",
        pe = { { 17, 21, 1.15 }, { 21, 24, 2.0 } }, carro = { { 17, 22, 1.15 }, { 22, 24, 1.4 } } },
    ano_novo = { "Ano-Novo", "New Year's Day", "A cidade dorme até tarde.", "The city sleeps in.",
        folga = true, pe = { { 0, 3, 3.0 }, { 5, 11, 0.35 }, { 13, 19, 1.1 } }, carro = { { 0, 3, 1.7 }, { 4, 12, 0.4 } } },
    quatro = { "4 de julho", "Independence Day", "Churrasco e praia o dia todo. Os fogos começam às nove da noite, em cima da água.", "Barbecue and beach all day. Fireworks start at nine tonight, over the water.",
        folga = true, pe = { { 10, 20, 1.25 }, { 20, 23, 1.7 } }, carro = { { 5, 10, 0.55 }, { 11, 20, 1.1 }, { 22, 24, 1.5 } } },
    halloween = { "Halloween", "Halloween", "Abóboras nas portas e festa em todo bar à noite.", "Pumpkins at every door and a party in every bar tonight.", pe = { { 17, 24, 1.35 } }, carro = {} },
    gracas = { "Dia de Ação de Graças", "Thanksgiving", "Dia de ficar em casa com a família: a rua esvazia depois do almoço.", "A day at home with family: streets empty after lunch.",
        folga = true, pe = { { 5, 24, 0.5 } }, carro = { { 9, 13, 1.1 }, { 13, 24, 0.5 } } },
    black_friday = { "Black Friday", "Black Friday", "Liquidação: as lojas abrem cedo e o trânsito em volta delas trava.", "Sales day: stores open early and traffic around them jams.", pe = { { 5, 20, 1.45 } }, carro = { { 5, 20, 1.25 } } },
    namorados = { "Dia dos Namorados (EUA)", "Valentine's Day", "Os casais saem para jantar: restaurante cheio à noite.", "Couples go out for dinner: restaurants are full tonight.", pe = { { 18, 23, 1.3 } }, carro = { { 18, 22, 1.1 } } },
    super_bowl = { "Domingo de Super Bowl", "Super Bowl Sunday", "Às seis e meia da tarde todo mundo some para ver o jogo.", "At six thirty everyone disappears to watch the game.", pe = { { 11, 17, 1.15 }, { 18.3, 22, 0.35 } }, carro = { { 18.3, 22, 0.3 }, { 22, 23, 1.5 } } },
    memorial = { "Memorial Day", "Memorial Day", "Feriado prolongado que abre o verão: praia cheia.", "The long weekend that opens summer: packed beaches.", folga = true, pe = { { 9, 19, 1.3 } }, carro = { { 5, 10, 0.6 }, { 15, 20, 1.2 } } },
    trabalho = { "Dia do Trabalho (EUA)", "Labor Day", "Feriado prolongado que fecha o verão.", "The long weekend that closes summer.", folga = true, pe = { { 9, 19, 1.25 } }, carro = { { 5, 10, 0.6 }, { 15, 20, 1.2 } } },
    calle = { "Carnaval de Little Cuba", "Little Cuba Street Carnival", "Música e dança na rua o dia todo em Little Cuba.", "Music and dancing in the streets of Little Cuba all day.", pe = { { 10, 21, 1.4 } }, carro = {} },
    pascoa = { "Páscoa", "Easter Sunday", "Igreja de manhã e parque com a família à tarde.", "Church in the morning, park with the family in the afternoon.", pe = { { 8, 17, 1.15 } }, carro = { { 5, 9, 0.7 } } },
    maes = { "Dia das Mães", "Mother's Day", "Os restaurantes lotam no almoço.", "Restaurants fill up at lunch.", pe = { { 11, 16, 1.25 } }, carro = { { 11, 16, 1.1 } } },
    pais = { "Dia dos Pais (EUA)", "Father's Day", "Pescaria, churrasco e praia com os filhos.", "Fishing, barbecue and beach with the kids.", pe = { { 9, 18, 1.15 } }, carro = {} },
    primavera = { "Férias de primavera", "Spring Break", "Os estudantes tomam a praia até de madrugada.", "College students take over the beach until late.", pe = { { 10, 24, 1.2 } }, carro = {} },
}
local function data_de(a: number, m: number, d: number, s: number): string? -- s: 0 = domingo
    if m == 12 then return if d == 24 then "natal_vespera" elseif d == 25 then "natal" elseif d == 31 then "reveillon" else nil end
    if m == 1 then return if d == 1 then "ano_novo" else nil end
    if m == 7 then return if d == 4 then "quatro" else nil end
    if m == 10 then return if d == 31 then "halloween" else nil end
    if m == 11 then return if s == 4 and d >= 22 and d <= 28 then "gracas" elseif s == 5 and d >= 23 and d <= 29 then "black_friday" else nil end
    if m == 2 then return if d == 14 then "namorados" elseif s == 0 and d >= 8 and d <= 14 then "super_bowl" else nil end
    if m == 9 then return if s == 1 and d <= 7 then "trabalho" else nil end
    if m == 6 then return if s == 0 and d >= 15 and d <= 21 then "pais" else nil end
    if m == 5 then return if s == 1 and d >= 25 then "memorial" elseif s == 0 and d >= 8 and d <= 14 then "maes" else nil end
    if m == 3 or m == 4 then
        local pm, pd = pascoa(a)
        if pm == m and pd == d then return "pascoa" end
        if m == 3 and s == 0 and d >= 9 and d <= 15 then return "calle" end
        if m == 3 and d >= 8 and d <= 28 then return "primavera" end
    end
    return nil
end
local DIAS = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
local function amanha(a: number, m: number, d: number, s: number): (number, number, number, number)
    local n = if m == 2 and (a % 4 == 0 and (a % 100 ~= 0 or a % 400 == 0)) then 29 else DIAS[m] or 31
    d, s = d + 1, (s + 1) % 7
    if d > n then d, m = 1, m + 1 end
    if m > 12 then m, a = 1, a + 1 end
    return a, m, d, s
end
local cal: any = { num = -1, chave = nil, tema = nil, proximas = {}, hf = 12.0, lido = 0.0, avisado = -1 }
local function hora(): number return cal.hf + min((B.agora - cal.lido) / B.seg_hora(), 1 / 60) end -- hora do jogo, com os segundos (o jogo so conta minutos)
local function ver_calendario()
    local E = B.E
    if type(E.num) ~= "number" or type(E.mes) ~= "number" then return end
    if E.hf ~= cal.cru then cal.cru, cal.hf, cal.lido = E.hf, tonumber(E.hf) or 12, B.agora end
    if E.num == cal.num then return end
    cal.num = E.num
    local a, m, d, s = tonumber(E.ano) or 2026, E.mes, tonumber(E.dia) or 1, tonumber(E.semana) or 0
    cal.ano, cal.mes, cal.dia, cal.chave = a, m, d, data_de(a, m, d, s)
    cal.tema = if m == 12 or (m == 1 and d <= 6) then "natal" elseif (m == 10 and d >= 15) or (m == 11 and d == 1) then "halloween" elseif m == 7 and d <= 5 then "quatro" else nil
    cal.proximas = {}
    for k = 1, 45 do
        a, m, d, s = amanha(a, m, d, s)
        local c = data_de(a, m, d, s)
        if c and not (c == "primavera" and (cal.chave == "primavera" or #cal.proximas > 0 and cal.proximas[#cal.proximas].chave == "primavera")) then
            table.insert(cal.proximas, { dias = k, chave = c, pt = DATAS[c][1], en = DATAS[c][2], mes = m, dia = d })
            if #cal.proximas >= 4 then break end
        end
    end
    if cal.chave then log(string.format("%d/%d: %s", E.mes, E.dia or 0, DATAS[cal.chave][1])) end
end
local function vezes(l: any, h: number): number
    local v = 1
    for _, i in ipairs(l or {}) do if h >= i[1] and h < i[2] then v = i[3] end end
    return v
end
local function tempo_ruim(): boolean
    local E = B.E
    return (E.chuva or 0) > 0.35 or (E.vento or 0) > 15 or (E.furacao or "") ~= "" or (E.tornado or 1e6) < 9000 or (E.raio_seg or 1e6) < 60
end

-- ------------------------------------------------------------------ fogos
local CORES = { { 1, 0.25, 0.2 }, { 1, 0.78, 0.35 }, { 0.35, 1, 0.45 }, { 0.4, 0.6, 1 }, { 0.85, 0.4, 1 }, { 1, 1, 1 }, { 1, 0.55, 0.15 } }
local BANDEIRA = { CORES[1], CORES[6], CORES[4] } -- 4 de julho: vermelho, branco e azul
local foguetes: { any } = {}
local prox_estouro = 0.0
local function lancar(x: number, y: number, z: number, alto: number, porte: number, cor: any)
    if #foguetes >= 22 then return end
    table.insert(foguetes, { x = x, y = y, z = z, alto = alto, t = B.agora, sobe = 0.9 + alto / 95, porte = porte, cor = cor, vira = rand() * 6.28 })
    local d = dist(x, y, eu.x, eu.y)
    if d < 520 then B.tocar("fogos_sobe", x, y, z + 20, 1.1 * porte, 45, 520) end
    if d < 240 then B.estalo("exp_core", "sp_exp_grd_firework_lead", x, y, z, porte) end
end
local function estourar(f: any, d: number)
    f.te, f.z = B.agora, f.z + f.alto
    local vivos = 0
    for _, o in ipairs(foguetes) do if o.id then vivos += 1 end end
    if vivos < 8 and B.fx_pronto("scr_placeholder") then
        f.id = B.laco("scr_placeholder", if rand() < 0.6 then "scr_placeholder_firework" elseif rand() < 0.6 then "scr_placeholder_firework_burst" else "scr_placeholder_firework_points",
            f.x, f.y, f.z, f.vira, (1.1 + rand() * 0.5) * f.porte, 3000, { LOD = if d > 1100 then 1 else 0 })
        if f.id then nat("GRAPHICS::SET_PARTICLE_FX_LOOPED_COLOUR", "i32,f32,f32,f32,b->", f.id, f.cor[1], f.cor[2], f.cor[3], false) end
    end
    if d < 230 then B.estalo("exp_core", "sp_exp_grd_firework_burst", f.x, f.y, f.z, f.porte) end
    f.som = B.agora + math.sqrt(d * d + f.alto * f.alto) / 343 -- a luz chega antes
end
local function cuidar_foguetes()
    local luzes = 0
    local fora, escuro = B.E.abrigado ~= true, B.E.noite == true or (tonumber(B.E.sf) or 1) < 0.2
    for i = #foguetes, 1, -1 do
        local f = foguetes[i]
        local d = dist(f.x, f.y, eu.x, eu.y)
        if not f.te then
            if B.agora - f.t >= f.sobe then estourar(f, d) end
        else
            local te = B.agora - f.te
            if f.id and te > 1.55 then B.fim_laco(f.id); f.id = nil end
            if f.som and B.agora >= f.som then
                f.som = nil
                if B.agora >= prox_estouro then
                    prox_estouro = B.agora + 0.16
                    B.tocar("fogos_estouro" .. tostring(rand(1, 3)), f.x, f.y, f.z, 2.4 * f.porte, 130, 2600)
                    if d < 900 and rand() < 0.35 then B.tocar("fogos_crepita", f.x, f.y, f.z, 1.3 * f.porte, 80, 900) end
                end
            end
            if escuro and luzes < 2 and te < 1.3 and d < 900 then -- o clarao colorido na agua, nas paredes e nas pessoas
                luzes += 1
                local k = math.exp(-te * 3) * f.porte
                local r, g, b = floor(f.cor[1] * 255), floor(f.cor[2] * 255), floor(f.cor[3] * 255)
                nat("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", f.x, f.y, f.z, r, g, b, 120, 9 * k)
                if fora then
                    local u = 11 / max(d, 11)
                    nat("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", eu.x + (f.x - eu.x) * u, eu.y + (f.y - eu.y) * u, eu.z + 15, r, g, b, 42, 1.7 * k * clamp(420 / d, 0.25, 1.2))
                end
            end
            if te > 2 and not f.som then table.remove(foguetes, i) end
        end
    end
end
-- de onde sobem: em cima da agua, a uns 450 m; sem agua por perto, da praca mais proxima
local PRACAS = B.lugares("praca")
local palco: any = nil
local busca: any = nil
local function procurar_palco() -- 6 pontos por quadro
    if not busca then busca = { k = 0, x = nil, y = 0, z = 0, nota = 1e9 } end
    for _ = 1, 6 do
        local k = busca.k
        if k >= 96 then
            if busca.x then palco = { x = busca.x, y = busca.y, z = busca.z, agua = true }
            else
                local melhor, dm = nil, 1500
                for _, p in ipairs(PRACAS) do local d = dist(p.x, p.y, eu.x, eu.y); if d > 170 and d < dm then melhor, dm = p, d end end
                if melhor then palco = { x = melhor.x, y = melhor.y, z = max(eu.z - 2, 2), agua = false }
                elseif B.E.no_mato == true then palco = { fora = true }
                else
                    local r = B.rumo(eu.x, eu.y, -517, -17)
                    palco = { x = eu.x - sin(r) * 620, y = eu.y + cos(r) * 620, z = eu.z, agua = false }
                end
            end
            busca = nil
            return
        end
        busca.k += 1
        local a, r = (k % 24) / 24 * 6.2832, ({ 440, 620, 300, 860 })[k // 24 + 1]
        local x, y = eu.x + cos(a) * r, eu.y + sin(a) * r
        local z = B.agua(x, y, 40)
        if z and abs(z) < 12 then
            local g = B.chao(x, y, 60)
            if not g or g < z then
                local nota = abs(r - 440) + rand() * 60
                if nota < busca.nota then busca.x, busca.y, busca.z, busca.nota = x, y, z, nota end
            end
        end
    end
end
local SHOWS: any = { ano_novo = { 0, 0.85 }, quatro = { 21, 21.75 }, natal = { 0, 0.16 } }
local QUINTAL: any = { reveillon = { { 18.5, 23.4, 12 }, { 23.4, 24, 5 } }, ano_novo = { { 0, 0.7, 3 }, { 0.7, 2.2, 9 } }, quatro = { { 19.8, 21, 9 }, { 21.75, 23.8, 7 } }, natal_vespera = { { 21, 24, 26 } }, natal = { { 0, 0.5, 7 } } }
local show: any = nil
local function PALAVRA(x: number, y: number): (string, string) -- para que lado olhar
    local a = floor(((math.deg(math.atan2(x - eu.x, y - eu.y)) + 360 + 22.5) % 360) / 45) + 1
    return ({ "norte", "nordeste", "leste", "sudeste", "sul", "sudoeste", "oeste", "noroeste" })[a], ({ "north", "northeast", "east", "southeast", "south", "southwest", "west", "northwest" })[a]
end
local function comecar_show(chave: string, fim: number)
    show = { chave = chave, x = palco.x, y = palco.y, z = palco.z, t0 = B.agora, dura = max(20, (fim - hora()) * B.seg_hora()), prox = 0, dx = 0, dy = 0 }
    local r = B.rumo(eu.x, eu.y, show.x, show.y)
    show.dx, show.dy = cos(r), sin(r) -- fileira de barcas de lado para quem ve
    log(string.format("fogos (%s) por %.0f s, a %.0f m%s", chave, show.dura, dist(show.x, show.y, eu.x, eu.y), if palco.agua then ", em cima da agua" else ""))
    pcall(vise.events.emit, "leonida:show", { x = show.x, y = show.y, chave = chave, fase = "comeco" })
end
local prox_quintal = 0.0
local function cuidar_fogos()
    if #foguetes > 0 then cuidar_foguetes() end
    local h, c = hora(), cal.chave
    if not CFG.fogos or not c or B.E.missao == true then show = nil; return end
    local s = SHOWS[c]
    if show then
        local p = (B.agora - show.t0) / show.dura
        if p >= 1 or tempo_ruim() or show.chave ~= c then
            pcall(vise.events.emit, "leonida:show", { x = show.x, y = show.y, chave = c, fase = "fim" })
            show = nil; return
        end
        if B.agora >= show.prox then
            local fraco = if show.chave == "natal" then 2.4 else 1
            show.prox = B.agora + (if p < 0.06 then 0.5 elseif p > 0.8 then 0.24 + rand() * 0.16 else 0.8 + 0.45 * sin(p * 40) + rand() * 0.5) * fraco
            local lado = (rand(1, 5) - 3) * 26 + (rand() - 0.5) * 8
            local cor = if show.chave == "quatro" and rand() < 0.75 then BANDEIRA[rand(1, 3)] else CORES[rand(1, #CORES)]
            lancar(show.x + show.dx * lado, show.y + show.dy * lado, show.z, 95 + rand() * 80 + (if p > 0.8 then 25 else 0), 1.15, cor)
        end
        return
    end
    local antes = if c == "reveillon" then 24 - h elseif s then s[1] - h else 99 -- quanto falta para o proximo show
    if (antes < 0.45 and antes > 0) or (s and h >= s[1] and h < s[2] - 0.05) then
        if tempo_ruim() then return end
        if not palco or (not palco.fora and dist(palco.x, palco.y, eu.x, eu.y) > 1700) then palco = nil; if seguro.pode("fogos") then procurar_palco() end; return end
        B.fx_pronto("scr_placeholder") -- pede o efeito com folga
        if palco.fora then return end
        if antes > 0 and antes < 0.2 and cal.avisado_show ~= cal.num and c ~= "natal_vespera" and B.E.abrigado ~= true then
            cal.avisado_show = cal.num
            local pt, en = PALAVRA(palco.x, palco.y)
            B.aviso("tip", T("Vai começar", "Starting soon"), T("Fogos " .. (if palco.agua then "em cima da água" else "no céu da cidade") .. ": olhe para o " .. pt .. ".", "Fireworks " .. (if palco.agua then "over the water" else "over the city") .. ": look " .. en .. "."), 8)
        end
        if s and h >= s[1] then comecar_show(c, s[2]) end
        return
    end
    if palco and antes > 1 and not s then palco = nil end
    -- fogos de quintal pelo bairro
    local q = CFG.quintal and QUINTAL[c]
    if not q or B.agora < prox_quintal or B.E.no_mato == true or tempo_ruim() then return end
    for _, i in ipairs(q) do
        if h >= i[1] and h < i[2] then
            prox_quintal = B.agora + i[3] * (0.35 + rand() * 1.3)
            if not seguro.pode("fogos") or not B.fx_pronto("scr_placeholder") then return end
            local a, r = rand() * 6.28, 130 + rand() * 420
            local x, y = eu.x + cos(a) * r, eu.y + sin(a) * r
            local z = B.chao(x, y, eu.z + 40) or eu.z
            local n = if rand() < 0.3 then rand(2, 4) else 1
            for k = 1, n do lancar(x + k * 1.5, y, z, 38 + rand() * 34, 0.55, CORES[rand(1, #CORES)]); foguetes[#foguetes].t += (k - 1) * 0.7 end
        end
    end
end

-- ------------------------------------------------------------------ quem esta na rua para e olha
local publico: { [string]: any } = {}
local n_publico, prox_publico, prox_voz = 0, 0.0, 0.0
local OLHAR = { "stand_cheer", "stand_cellphone_camera_overhead", "stand_cellphone_camera", "stand_cheer_drink", "stand_armscrossed", "stand_cellphone_camera_overhead" }
local DANCA = { "stand_dance_latin_low", "stand_dance_latin_med", "stand_dance_latin_high", "stand_cheer", "stand_drink" }
local function soltar_publico(h: string)
    publico[h] = nil
    n_publico -= 1
    if B.comum(h, true) then B.parar(h); B.passear(h) end
end
local function cuidar_publico()
    if B.agora < prox_publico then return end
    prox_publico = B.agora + 1.1
    local h = hora()
    local vira = cal.chave == "reveillon" and h > 23.93
    local baile = cal.chave == "calle" and h > 11 and h < 21.5 and dist(eu.x, eu.y, -1117, 222) < 420 and not tempo_ruim()
    local olhando = show ~= nil or vira
    for p, r in pairs(publico) do
        local x, y = B.onde(p)
        if not x or dist(x, y, eu.x, eu.y) > 75 or not B.comum(p, true) or B.agora > r.ate or (r.fogos and not olhando) then soltar_publico(p); break end
        if r.gesto and B.agora >= r.em then -- ja se virou para olhar
            B.cenario(p, r.gesto, 120)
            r.gesto = nil
        end
    end
    if not CFG.gente or B.E.missao == true or eu.procurado > 0 or B.agora - eu.tiro < 8 or not (olhando or baile) then return end
    if n_publico < (if baile then 7 else 11) and seguro.pode("publico") then
        for _, p in ipairs(B.listar("gente", eu.x, eu.y, eu.z, 42, 28)) do
            if not publico[p] and B.comum(p) then
                local x, y, z = B.onde(p)
                if x and abs(z - eu.z) < 9 then
                    local g = (if baile then DANCA else OLHAR)[rand(1, if baile then #DANCA else #OLHAR)]
                    local alvo = if olhando then show or palco else nil
                    local vira_para = alvo ~= nil and alvo.x ~= nil
                    publico[p] = { ate = B.agora + (if baile then 35 + rand() * 50 else 60 + rand() * 60), fogos = olhando, gesto = if vira_para then g else nil, em = B.agora + 1.5 }
                    n_publico += 1
                    if vira_para then B.virar_para(p, alvo.x, alvo.y, z + 1, 1400) else B.cenario(p, g, 120) end -- vira nos proprios pes e so depois faz o gesto
                    break -- um de cada vez: ninguem se mexe em coro
                end
            end
        end
    end
    if olhando and B.agora >= prox_voz then
        prox_voz = B.agora + 2.5 + rand() * 4
        for p in pairs(publico) do if rand() < 0.4 then B.falar(p, "festa"); break end end
    end
end
-- 10, 9, 8... no Ano-Novo
local contou = 99
local function contagem()
    local h = hora()
    if cal.chave == "reveillon" and h > 23.9 and B.E.missao ~= true and CFG.contagem and not tempo_ruim() then
        local n = math.ceil((24 - h) * B.seg_hora())
        if n >= 1 and n <= 10 and n < contou then contou = n; pcall(vise.subtitle.show, tostring(n) .. "...", 1100) end
    elseif contou < 99 and cal.chave == "ano_novo" then
        contou = 99
        B.aviso("banner", T("Feliz Ano-Novo!", "Happy New Year!"), tostring(cal.ano or ""), 7)
        pcall(vise.events.emit, "leonida:virada", { ano = cal.ano })
        for p in pairs(publico) do B.falar(p, "festa") end
    elseif contou < 99 and cal.chave ~= "reveillon" then contou = 99 end
end

-- ------------------------------------------------------------------ enfeites das pracas e das portas
local ABOBORAS = { "prop_am_pumpkin_01a", "prop_am_pumpkin_02a", "prop_am_pumpkin_01b", "prop_am_pumpkin_02b", "prop_am_pumpkin_01c", "prop_am_pumpkin_02c" }
local PRACA: any = {
    natal = { { "prop_am_excon_santa_01a", 0, 0 }, { "prop_am_excon_reindeer_01a", 2.3, 0.7 }, { "prop_am_excon_reindeer_01a", -2.3, 0.7 }, { "prop_am_excon_snowman_01a", 4.2, -0.6 }, { "prop_am_excon_snowman_01a", -4.2, -0.6 },
        { "prop_am_excon_candycane_01a", 1.5, -1.6 }, { "prop_am_excon_candycane_01a", -1.5, -1.6 }, { "prop_am_excon_candycane_01a", 5.6, -1.4 }, { "prop_am_excon_candycane_01a", -5.6, -1.4 } },
    halloween = { { "prop_am_excon_halloween_skull_xl_01a", 0, 0 }, { ABOBORAS[1], 1.6, -0.9 }, { ABOBORAS[2], 2.1, -0.4 }, { ABOBORAS[3], -1.6, -0.9 }, { ABOBORAS[4], -2.2, -0.5 }, { ABOBORAS[5], 0.6, -1.7 }, { ABOBORAS[6], -0.5, -1.8 }, { ABOBORAS[1], 3.2, -1.2 }, { ABOBORAS[3], -3.3, -1.1 } },
    quatro = { { "prop_am_balloon_display_arch_01a", 0, 0 }, { "prop_am_balloon_bunch_01a", 3.4, 0.6 }, { "prop_am_balloon_bunch_01a", -3.4, 0.6 }, { "prop_am_balloon_display_01a", 2.1, -0.9 }, { "prop_am_balloon_display_01a", -2.1, -0.9 } },
}
local PORTA: any = {
    natal = { "prop_am_excon_snowman_01a", "prop_am_excon_candycane_01a", "prop_am_excon_candycane_01a", "prop_am_excon_santa_01a", "prop_am_excon_snowman_01a" },
    halloween = ABOBORAS,
    quatro = { "prop_am_balloon_display_01a", "prop_am_balloon_display_01a", "prop_am_balloon_display_05a" },
}
local LUZ: any = { natal = { { 255, 214, 160 }, { 255, 70, 50 }, { 80, 255, 90 } }, halloween = { { 255, 130, 30 } }, quatro = { { 255, 90, 80 }, { 240, 240, 255 }, { 90, 130, 255 } } }
local LOJAS: { any } = {}
for _, tipo in ipairs({ "cafe", "comida", "mercado", "bebidas", "bar" }) do for _, l in ipairs(B.lugares(tipo)) do table.insert(LOJAS, l) end end
local montes: { [any]: any } = {} -- praca ou loja enfeitada -> { x, y, tema, itens }
local n_itens, prox_enfeite, vez_loja, erros = 0, 0.0, 0, 0
local function desmontar(k: any, ja: boolean?)
    local m = montes[k]
    montes[k] = nil
    for _, h in ipairs(m.itens) do n_itens -= 1; if ja then B.apagar(h) else B.sumir(h) end end
end
local function por(m: any, modelo: string, x: number, y: number, z: number, rumo: number)
    n_itens += 1
    B.objeto(modelo, x, y, z + 0.05, function(h)
        if not h then n_itens -= 1; if not B.olhando(x, y, z) then erros += 1 end; return end -- (se voce olhou para la na hora, a peca so nao aparece)
        if montes[m.k] ~= m then n_itens -= 1; B.apagar(h); return end
        nat("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, rumo)
        nat("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", h, false, false)
        table.insert(m.itens, h)
    end, dist(x, y, eu.x, eu.y) < 70)
end
local function serve(x: number, y: number, z: number): number? -- altura do chao se der para por algo ali
    local g = B.chao(x, y, z + 2.2)
    if not g or abs(g - z) > 0.9 then return nil end
    local a = B.agua(x, y, g + 1)
    if a and a > g then return nil end
    local rx, ry, rz = B.estrada(x, y, g)
    if rx and dist(rx, ry, x, y) < 5.5 and abs(rz - g) < 4 then return nil end
    return g
end
local function escondido(x: number, y: number, z: number): boolean return dist(x, y, eu.x, eu.y) > 70 or not B.a_vista(x, y, z, 2.5) end
local CANTOS = { { 0, 0 }, { 13, 4 }, { -13, -4 }, { -4, 13 }, { 4, -13 }, { 22, 22 }, { -22, -22 } } -- pontos da praca para experimentar
local function cabem(cx: number, cy: number, cz: number, r: number, tema: string): { any } -- as pecas que ficam firmes ali
    local dx, dy = -sin(r), cos(r)
    local l = {}
    for _, o in ipairs(PRACA[tema]) do
        local x, y = cx + dy * o[2] - dx * o[3], cy - dx * o[2] - dy * o[3]
        local z = serve(x, y, cz)
        if z and B.livre(cx, cy, cz + 1, x, y, z + 1) then table.insert(l, { o[1], x, y, z }) end
    end
    return l
end
local function cuidar_enfeites()
    if B.agora < prox_enfeite then return end
    prox_enfeite = B.agora + 0.6
    for k, m in pairs(montes) do
        local d = dist(m.x, m.y, eu.x, eu.y)
        if d > 165 or (m.tema ~= cal.tema and escondido(m.x, m.y, eu.z)) then desmontar(k, d > 120); return end
    end
    local tema = cal.tema
    if not CFG.enfeites or not tema or erros > 8 or B.E.missao == true or (B.E.furacao or "") ~= "" or B.criando() > 0 or n_itens > 20 or eu.v > 30 or not seguro.pode("enfeites") then return end
    for i, p in ipairs(PRACAS) do
        local d = dist(p.x, p.y, eu.x, eu.y)
        local k = "p" .. i
        if d > 260 and p.erro then p.erro = nil end -- voltou outro dia: tenta de novo
        if not montes[k] and d < 105 and d > 14 and (p.erro or 0) < 4 then
            -- experimenta um canto por vez e fica com o que cabe mais pecas (perto da rua quase nada cabe)
            p.canto = (p.canto or 0) + 1
            local o = CANTOS[p.canto]
            local cx, cy, cz = B.calcada(p.x + o[1], p.y + o[2], eu.z, 28)
            if cx then
                if not escondido(cx, cy, cz) then p.canto -= 1; return end
                local r = B.rumo(cx, cy, eu.x, eu.y) -- de frente para quem chega
                local l = cabem(cx, cy, cz, r, tema)
                if not p.melhor or #l > #p.melhor.l then p.melhor = { x = cx, y = cy, z = cz, r = r, l = l } end
            end
            local b = p.melhor
            if p.canto < #CANTOS and not (b and #b.l >= #PRACA[tema] - 1) then prox_enfeite = B.agora + 0.15; return end
            p.canto, p.melhor = nil, nil
            if not b or #b.l < 3 or not escondido(b.x, b.y, b.z) then p.erro = (p.erro or 0) + 1; return end
            local m = { k = k, x = b.x, y = b.y, z = b.z, tema = tema, itens = {}, praca = true }
            montes[k] = m
            for _, i in ipairs(b.l) do por(m, i[1], i[2], i[3], i[4], b.r) end
            return
        end
    end
    if n_itens > 14 then return end
    for _ = 1, 40 do -- portas de lojas: uma por vez
        vez_loja = vez_loja % #LOJAS + 1
        local l = LOJAS[vez_loja]
        local k = "l" .. vez_loja
        local d = dist(l.x, l.y, eu.x, eu.y)
        if d < 95 and d > 16 and not montes[k] and (l.nao or 0) < B.agora then
            l.nao = B.agora + 60
            local cx, cy, cz = B.calcada(l.x, l.y, eu.z, 13)
            if not cx or not escondido(cx, cy, cz) then return end
            local rx, ry = B.estrada(cx, cy, cz)
            local dr = if rx then dist(rx, ry, cx, cy) else 0
            if dr < 3 or dr > 24 then return end
            local ux, uy = (cx - rx) / dr, (cy - ry) / dr -- da rua para a parede
            local m = { k = k, x = cx, y = cy, z = cz, tema = tema, itens = {} }
            for lado = -1, 1, 2 do
                local x, y = cx + ux * 1.2 - uy * lado * 1.7, cy + uy * 1.2 + ux * lado * 1.7
                local z = serve(x, y, cz)
                if z and B.livre(cx, cy, cz + 0.7, x, y, z + 0.7) and (tema ~= "natal" or lado == 1 or rand() < 0.6) then
                    montes[k] = m
                    por(m, PORTA[tema][rand(1, #PORTA[tema])], x, y, z, B.rumo(ux, uy, 0, 0))
                end
            end
            return
        end
    end
end
local function luzes_dos_enfeites() -- pisca-pisca nas pracas, de noite
    if (tonumber(B.E.sf) or 1) > 0.25 then return end
    local n = 0
    for _, m in pairs(montes) do
        if n < 3 and #m.itens > 0 and dist(m.x, m.y, eu.x, eu.y) < (if m.praca then 85 else 38) then
            n += 1
            local l = LUZ[m.tema]
            local c = l[floor(B.agora / 1.6) % #l + 1]
            local k = 0.75 + 0.25 * sin(B.agora * 3.9)
            nat("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", m.x, m.y, m.z + 3.2, c[1], c[2], c[3], if m.praca then 11 else 5.5, (if m.praca then 9 else 5) * k)
        end
    end
end
local musica: any = { prox = 0 }
local function musica_de_natal() -- caixinha de musica na praca enfeitada
    if B.agora < musica.prox then return end
    musica.prox = B.agora + 2
    if cal.tema ~= "natal" or hora() < 9 or hora() > 22.5 or tempo_ruim() then return end
    for _, m in pairs(montes) do
        if m.praca and #m.itens > 2 and dist(m.x, m.y, eu.x, eu.y) < 48 then
            musica.prox = B.agora + 45
            musica.som = B.tocar("natal", m.x, m.y, m.z + 2, 0.8, 5, 50)
            return
        end
    end
end

-- ------------------------------------------------------------------ quadro a quadro
local prox_devagar = 0.0
vise.on_tick(function()
    if not B.quadro() then return end
    seguro.passo()
    B.parte("fogos", cuidar_fogos)
    B.parte("publico", cuidar_publico)
    B.parte("enfeites", cuidar_enfeites)
    if next(montes) then B.parte("luzes", luzes_dos_enfeites); B.parte("musica", musica_de_natal) end
    if B.agora < prox_devagar then return end
    prox_devagar = B.agora + 0.25
    B.parte("calendario", ver_calendario)
    B.parte("contagem", contagem)
    if cal.chave and cal.avisado ~= cal.num and hora() >= 8 and B.E.missao ~= true and eu.procurado == 0 then
        cal.avisado = cal.num
        local d = DATAS[cal.chave]
        if hora() < 21 then B.aviso("tip", T(d[1], d[2]), T(d[3], d[4]), 9) end
        pcall(vise.events.emit, "leonida:festa", { chave = cal.chave, pt = d[1], en = d[2], corpo_pt = d[3], corpo_en = d[4] })
    end
end)
pcall(vise.exports.provide, "leonida.festas", function()
    local d = if cal.chave and not tempo_ruim() then DATAS[cal.chave] else nil
    local h = hora()
    return { pe = if d then vezes(d.pe, h) else 1, carro = if d then vezes(d.carro, h) else 1, chave = cal.chave or "", nome = if cal.chave then T(DATAS[cal.chave][1], DATAS[cal.chave][2]) else "", folga = d ~= nil and d.folga == true,
        tema = cal.tema or "", show = show ~= nil, sx = if show then show.x else 0, sy = if show then show.y else 0, sz = if show then show.z else 0, publico = n_publico, proximas = cal.proximas }
end)
vise.on_unload(function()
    show = nil
    for p in pairs(table.clone(publico)) do pcall(soltar_publico, p) end
    if musica.som then pcall(vise.audio.stop, musica.som) end
    pcall(vise.exports.revoke, "leonida.festas")
    B.encerrar()
    seguro.encerrar()
end)
pcall(function()
    (vise :: any).__bancada.festas = { CFG = CFG, cal = cal, pascoa = pascoa, data_de = data_de, foguetes = foguetes, publico = publico, montes = montes, show = function() return show end, hora = hora, palco = function() return palco end,
        PRACAS = PRACAS, LOJAS = LOJAS, itens = function() return n_itens end, vezes = vezes }
end)
log(string.format("carregado: %d pracas e %d lojas para enfeitar", #PRACAS, #LOJAS))
