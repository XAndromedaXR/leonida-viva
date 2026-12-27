-- Leonida Viva: cada um se veste conforme o tempo (27/12/2026).
-- Cada tipo de pessoa do jogo tem dezenas de trajes prontos (outfit_00, outfit_01...), e o jogo sorteia um qualquer: gente de moletom com 32 graus e de
-- regata numa manha de 9. Aqui quem nao combina com o tempo troca por outro traje DO MESMO tipo de pessoa, longe dos seus olhos: calor pede regata, bermuda
-- e vestido; frente fria pede calca, moletom e jaqueta; chuva tira o maio da calcada. Cada um tem o seu jeito (uns sentem mais frio, turista aguenta mais),
-- entao a rua nunca fica de uniforme. Quem trabalha de uniforme e quem esta em missao nao e tocado. Nada fica gravado no save.
-- A lista de trajes (o que cada um leva e quanto aquece) esta em scripts/lib/leonida_trajes.luau, medida no proprio jogo.
local B = require("leonida_base")("Roupas")
local nat, eu, log, dist, clamp = B.nat, B.eu, B.log, B.dist, B.clamp
local floor, min, max, abs, rand = math.floor, math.min, math.max, math.abs, math.random
local NADA = string.rep("\0", 16)
local okT, LISTA = pcall(require, "leonida_trajes")
if not okT or type(LISTA) ~= "string" then log("lista de trajes nao encontrada: cada um fica com a roupa que o jogo deu"); return end

-- ------------------------------------------------------------------ a lista: modelo -> traje -> quanto aquece (0 a 4,5; "b" = roupa de praia)
local modelos: { [string]: { [number]: any } } = {}
local numero: { [number]: number } = {} -- codigo do traje -> numero
for k = 0, 99 do numero[vise.joaat(string.format("outfit_%02d", k))] = k end
local emprestam: { [number]: { any } } = { [0] = {}, [1] = {} } -- agasalhos de gente comum, para quem so tem roupa leve
local a_ler: { string } = {}
for linha in string.gmatch(LISTA :: string, "[^\n]+") do table.insert(a_ler, linha) end
local function ler_lista() -- aos poucos, para nao pesar na entrada
    for _ = 1, 25 do
        local l = table.remove(a_ler)
        if not l then return end
        if string.byte(l) == 43 then -- "+": este empresta
            local n, s, i, t = string.match(l, "^%+([%w_]+)|(%d)|(%a)|(.+)$")
            local c = if n then B.codigo(n) else nil
            if c then
                for k, w in string.gmatch(t :: string, "(%d+):(%d+)") do table.insert(emprestam[tonumber(s) :: number], { c = c, idade = i, k = tonumber(k), w = (tonumber(w) :: number) / 2 }) end
            end
            continue
        end
        local nome, sexo, t = string.match(l, "^([%w_]+)|(%d)|([%w%-]+)$")
        local c = if nome then B.codigo(nome) else nil
        if c then
            local trajes: any = { sexo = tonumber(sexo), quentes = 0, idade = string.match(nome :: string, "^a_%a_(%a)_") or "x",
                formal = string.find(nome :: string, "formal", 1, true) ~= nil, atleta = string.find(nome :: string, "_sport_", 1, true) ~= nil }
            for k = 1, #(t :: string) do
                local ch = string.sub(t :: string, k, k)
                if ch == "b" then trajes[k - 1] = -1 elseif ch ~= "-" then
                    local w = (tonumber(ch) or 0) / 2
                    trajes[k - 1] = w
                    if w >= 2 then trajes.quentes += 1 end
                end
            end
            modelos[string.lower(c)] = trajes
        end
    end
end

-- ------------------------------------------------------------------ quanto de roupa o tempo pede (mesma escala: camiseta e calca = 1,1; moletom e calca = 3)
local CURVA = { { 34, 0.1 }, { 30, 0.4 }, { 27, 0.8 }, { 24, 1.1 }, { 21, 1.5 }, { 18, 2.1 }, { 15, 2.8 }, { 12, 3.2 }, { 8, 4.0 } }
local function pede(sens: number): number
    if sens >= CURVA[1][1] then return CURVA[1][2] end
    for k = 2, #CURVA do
        local a, b = CURVA[k - 1], CURVA[k]
        if sens >= b[1] then return b[2] + (a[2] - b[2]) * (sens - b[1]) / (a[1] - b[1]) end
    end
    return CURVA[#CURVA][2]
end
local hoje: any = { ideal = 1.0, sens = 26.0, faixa = 0, praia = true }
local function ver_tempo()
    local E = B.E
    local s = E.sens or E.temp or 26
    -- a roupa se escolhe pelo dia, e nao pelo minuto: a sensacao anda devagar para dentro da conta
    hoje.sens = if hoje.lido then hoje.sens + clamp(s - hoje.sens, -0.4, 0.4) else s
    if abs(s - hoje.sens) > 6 then hoje.sens = s end -- mudou o dia (ou chegou a frente fria)
    hoje.lido = true
    local mes = E.mes or 5
    local v = pede(hoje.sens) + (if mes <= 2 or mes == 12 then 0.2 elseif mes >= 6 and mes <= 8 then -0.1 else 0) -- no inverno o pessoal daqui sente mais
    if (E.chuva or 0) > 0.15 then v += 0.25 end
    hoje.ideal = v
    hoje.praia = hoje.sens >= 22.5 and (E.chuva or 0) < 0.3 and (E.furacao or "") ~= "landfall"
    hoje.faixa = floor(v / 0.7) -- mudou de faixa: vale olhar todo mundo de novo
end
local function no_mar(x: number, y: number): boolean -- na areia ou a umas duas quadras dela, onde maio na calcada e normal
    local S = B.S
    if type(S) ~= "table" or type(S.mar) ~= "number" then return false end
    return S.mar - ((x - eu.x) * (S.ux or 0) + (y - eu.y) * (S.uy or 0)) < 260
end
local function faixa(f: any): (number, number)
    local lo = hoje.ideal - 1.15 + f.tol - (if f.duro then 1.0 else 0) - (if f.trajes.atleta then 1.2 else 0) -- correndo ninguem sente tanto frio
    local hi = hoje.ideal + 1.4 + f.tol
    if hoje.sens < 16 then hi = 9 end
    return lo, hi
end
local function serve(f: any, w: number?, praia: boolean): boolean -- esta roupa combina com o tempo?
    if w == nil then return true end -- traje que a lista nao conhece: fica
    if w < 0 then return praia and hoje.praia end
    local lo, hi = faixa(f)
    return w >= lo and w <= hi
end
local function emprestar(f: any): any? -- nem todo tipo de pessoa tem casaco: veste o de outra pessoa comum do mesmo sexo e idade parecida (o mesmo para a mesma semente)
    local l = emprestam[f.trajes.sexo] or {}
    local n = #l
    if n == 0 then return nil end
    local lo, hi = faixa(f)
    local i0 = floor((f.semente * 7919) % 1 * n)
    local reserva = nil :: any
    for j = 0, min(n, 500) - 1 do
        local d = l[(i0 + j) % n + 1]
        if d.w >= lo and d.w <= hi then
            local a, b = f.trajes.idade, d.idade
            if a == b or b == "x" or (a == "x" and b ~= "o") or (a == "m" and b ~= "y") then return d end
            reserva = reserva or d
        end
    end
    return reserva
end
local function escolher(f: any, praia: boolean): (number?, boolean) -- o traje do mesmo tipo de pessoa que melhor combina (sempre o mesmo para a mesma semente), e se combina mesmo
    local lo, hi = faixa(f)
    local bons, perto, falta = {}, nil :: number?, 1e9
    for k = 0, 99 do
        local w = f.trajes[k]
        if w and (w >= 0 or (praia and hoje.praia and f.de_praia)) then
            if w < 0 or (w >= lo and w <= hi) then table.insert(bons, k) end
            local d = if w < 0 then 9 else max(lo - w, w - hi)
            if d < falta then falta, perto = d, k end
        end
    end
    if #bons == 0 then return perto, false end
    -- no frio, metade escolhe entre os mais quentes que tem
    if hoje.sens < 17 and f.semente > 0.45 then
        table.sort(bons, function(a, b) return if f.trajes[a] ~= f.trajes[b] then f.trajes[a] > f.trajes[b] else a < b end)
        while #bons > 3 and #bons > f.trajes.quentes do table.remove(bons) end
    end
    return bons[floor((f.semente * 977) % 1 * #bons) + 1], true
end

-- ------------------------------------------------------------------ as pessoas em volta
local fichas: { [string]: any } = {}
local marcados: { [string]: any } = {} -- quem outro script criou e quer sempre igual (moradores): { semente, praia }
local fila: { any } = {}
local trocando: { any } = {}
local conta = { vistos = 0, trocas = 0, combinam = 0, sem_opcao = 0, seguros = 0, emprestados = 0 }
vise.events.on("leonida:vestir", function(m)
    if type(m) == "table" and type(m.quem) == "string" then
        marcados[m.quem] = { semente = tonumber(m.semente) or rand(), praia = m.praia == true, ate = B.agora + 20 }
        fichas[m.quem] = nil
    end
end)
local function traje_de(h: any): number?
    local ok, r = nat("PED::_GET_EQUIPPED_OUTFIT_FOR_PED", "h->u32", h)
    return if ok and type(r) == "number" then numero[r] else nil
end
local function devolver(req: any) if req then conta.seguros -= 1; nat("MISC::_RELEASE_OUTFIT_REQUEST", "h->", req) end end
local function esquecer(h: string)
    local f = fichas[h]
    if f then devolver(f.req); f.req = nil; fichas[h] = nil end
    marcados[h] = nil
end
local function nova(h: string): any?
    local mod = B.modelo(h)
    local t = if mod then modelos[string.lower(mod)] else nil
    if not t then return { fora = true, visto = B.agora } end -- uniforme, bicho, personagem da historia: nao e da nossa conta
    local m = marcados[h]
    local s = if m then m.semente else rand()
    conta.vistos += 1
    return { h = h, trajes = t, semente = s, tol = (((s * 613) % 1) - 0.5) * 0.7, duro = (s * 389) % 1 < 0.1, visto = B.agora, prox = 0.0, rever = 0.0, faixa = nil,
        fixo = m ~= nil, de_praia = m ~= nil and m.praia }
end
local prox_lista = 0.0
local function ver_gente()
    if B.agora < prox_lista then return end
    prox_lista = B.agora + 0.7
    ver_tempo()
    local n = 0
    for _, h in ipairs(B.listar("gente", eu.x, eu.y, eu.z, 150, 64)) do
        if h ~= eu.jog then
            local f = fichas[h]
            if not f and B.inteira(h) then f = nova(h); fichas[h] = f end
            if f then
                f.visto = B.agora
                if f.faixa == hoje.faixa and B.agora >= f.rever then f.faixa = nil end -- de vez em quando olha de novo: o jogo pode ter trocado a roupa da pessoa
                if not f.fora and f.faixa ~= hoje.faixa and not f.na_fila and B.agora >= f.prox and n < 12 then
                    n += 1
                    f.prox, f.rever = B.agora + 3 + rand() * 3, B.agora + 40 + rand() * 20
                    local x, y = B.onde(h)
                    local atual = traje_de(h)
                    if x and atual then
                        local praia = no_mar(x, y)
                        local w = if f.emprestado and f.emprestado.k == atual then f.emprestado.w else f.trajes[atual]
                        if f.atual0 == nil then f.atual0 = atual; if w == -1 then f.de_praia = true end end
                        local quer, bom, de_outro = nil :: number?, true, nil :: any
                        if (f.fixo and not f.vestiu) or not serve(f, w, praia) then -- morador: sempre a roupa dele para este tempo
                            quer, bom = escolher(f, praia)
                            if not bom and (hoje.sens < 21 or (w ~= nil and w < 0)) and not f.trajes.atleta and not f.trajes.formal then
                                de_outro = emprestar(f)
                                if de_outro then quer = de_outro.k end
                            end
                        end
                        if quer == nil or (quer == atual and (de_outro ~= nil) == (f.emprestado ~= nil)) then
                            f.faixa = hoje.faixa
                            conta.combinam += 1
                        else
                            local wq = if de_outro then de_outro.w else f.trajes[quer]
                            if w and w >= 0 and wq >= 0 and abs(wq - w) < 0.4 and not f.fixo then f.faixa = hoje.faixa; conta.sem_opcao += 1 -- nao muda nada de verdade
                            else f.na_fila = true; table.insert(fila, { h = h, f = f, k = quer, de = de_outro, em = B.agora }) end
                        end
                    end
                end
            end
        end
    end
    for h, f in pairs(fichas) do
        if f.req and B.agora > f.soltar then devolver(f.req); f.req = nil end
        if B.agora - f.visto > 25 then esquecer(h) end
    end
    for h, m in pairs(marcados) do if B.agora > m.ate and not fichas[h] then marcados[h] = nil end end
end
local function escondido(h: any): boolean -- da para trocar sem ninguem ver?
    local x, y, z = B.onde(h)
    if not x then return false end
    local d = dist(x, y, eu.x, eu.y)
    if d > 85 then return true end
    return d > 5 and not B.a_vista(x, y, z, 1.5)
end
local function cuidar_trocas()
    for i = #trocando, 1, -1 do
        local t = trocando[i]
        local fim = false
        if not B.existe(t.h) or not B.inteira(t.h) then devolver(t.req); fim = true
        elseif B.agora - t.em > 12 then devolver(t.req); t.f.prox = B.agora + 15 + rand() * 10; fim = true
        elseif B.agora >= t.prox then
            t.prox = B.agora + 0.08
            if not t.pronto then
                local ok, c = nat("MISC::_HAS_OUTFIT_REQUEST_LOADED", "h->b", t.req)
                t.pronto = ok and c == true
            end
            if t.pronto and escondido(t.h) then
                local ok, r = nat("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED", "h,h,b->b", t.h, t.req, false)
                if ok and r == true then
                    devolver(t.f.req)
                    t.f.req, t.f.faixa, t.f.vestiu, t.f.emprestado, t.f.rever = t.req, hoje.faixa, true, t.de, B.agora + 40 + rand() * 20
                    t.f.soltar = B.agora + 8 -- depois de vestida, a pessoa nao depende mais do pedido (80 s de olho no jogo em 27/12/2026: nada some)
                    conta.trocas += 1
                    if t.de then conta.emprestados += 1 end
                else devolver(t.req); t.f.prox = B.agora + 30 end
                fim = true
            end
        end
        if fim then t.f.na_fila = false; table.remove(trocando, i) end
    end
    if #trocando >= 3 or #fila == 0 or conta.seguros > 46 then return end
    for i = 1, min(#fila, 6) do -- quem esta fora da vista vai primeiro
        local p = fila[i]
        if not B.existe(p.h) or B.agora - p.em > 30 then p.f.na_fila = false; p.f.prox = B.agora + 5; table.remove(fila, i); return end
        if escondido(p.h) then
            table.remove(fila, i)
            local mod = if p.de then p.de.c else B.modelo(p.h)
            local ok, q = false, nil :: any
            if mod then ok, q = nat("VISE::_REQUEST_MODEL_OUTFIT", "u64,u32->h", mod, vise.joaat(string.format("outfit_%02d", p.k))) end
            if ok and type(q) == "string" and q ~= NADA then
                conta.seguros += 1
                table.insert(trocando, { h = p.h, f = p.f, de = p.de, req = q, em = B.agora, prox = B.agora + 0.05 })
            else p.f.na_fila = false; p.f.faixa = hoje.faixa end
            return
        end
    end
    table.insert(fila, table.remove(fila, 1)) -- os da frente estao a vista: passa a vez
end

-- ------------------------------------------------------------------ Jason e Lucia
-- O aviso: a roupa que ele veste nao combina com o dia. Em casa, e ao acordar, ele mesmo se troca com pecas que o proprio jogo tem: rosto, cabelo e sapato ficam,
-- mudam so a parte de cima e a de baixo. A roupa dele fica guardada e volta quando o tempo muda. Nada vai para o guarda-roupa nem para o save, e quem escolhe
-- uma roupa no espelho e respeitado ate dormir. (Desliga em Ajustes, no app Tempo.)
local T = B.T
local okV, Vestes = pcall(function() return require("leonida_vestes")(nat) end)
local function peso_de(h: any): number? return if okV then (Vestes.pecas(h, true)) else nil end -- quanto a roupa dele aquece
local TOPO = { "tops", "tshirts", "outerwear", "jackets", "hoodies", "sweatshirts", "shirts", "coats", "gilets", "vests", "tanktops", "dress", "dresses" }
local BAIXO = { "bottoms", "pants", "shorts", "skirts" }
local ZERO = "0x0000000000000000"
local function nova_colecao(): number?
    local ok, k = nat("MISC::_REQUEST_OUTFIT_COLLECTION", "->i32")
    return if ok and type(k) == "number" then k else nil
end
local function soltar_colecao(k: number?) if k then nat("MISC::_RELEASE_OUTFIT_COLLECTION", "i32->", k) end end
local function itens(k: number): { string }
    local t = {}
    for i = 0, 200 do
        local ok, it = nat("VISE::_GET_OUTFIT_COLLECTION_ITEM", "i32,i32->u64", k, i)
        if not ok or type(it) ~= "string" or it == ZERO then break end
        table.insert(t, it)
    end
    return t
end
local function copiar(): number?
    local k = nova_colecao()
    if k then nat("MISC::_COPY_PED_OUTFIT_TO_COLLECTION", "h,i32->b", eu.jog, k) end
    return k
end
local function tirar(k: number, nomes: { string })
    for _, nome in ipairs(nomes) do
        for _ = 1, 10 do
            local ok, r = nat("MISC::_REMOVE_OUTFIT_COLLECTION_ITEMS_WITH_TAG", "i32,u32->b", k, vise.joaat(nome))
            if not ok or r ~= true then break end
        end
    end
end
local function falta(a: { string }, b: { string }): { string } -- o que havia em a e nao ha em b
    local tem, r = {}, {}
    for _, x in ipairs(b) do tem[x] = true end
    for _, x in ipairs(a) do if not tem[x] then table.insert(r, x) end end
    return r
end
-- { de quem e o traje, numero, pecas de cima, pecas de baixo } conferidos no corpo de cada um
local LOOKS: any = {
    [1] = {
        frio = {
            { "a_m_x_aa_hiker_casual_mixed_mid_00", 3, { "0x9ED830110E9BF610" }, { "0x0CA9532A74F6C805" } }, -- moletom cinza, colete preto, jeans claro
            { "a_m_y_aa_streetwear_casual_mixed_mid_00", 20, { "0x44E21C90D33FFD8C", "0x44E21C90EB7EC713" }, { "0x44E21C900EE12870" } }, -- jaqueta bege, camiseta, jeans
            { "a_m_x_aa_motorcyclesport_casual_mixed_mid_00", 15, { "0x9ED83011D9DB9E16" }, { "0x44E21C9039C99C14" } }, -- moletom preto, calca marrom
            { "a_m_o_aa_genpopretireecasual_mixed_mixed_mid_00", 15, { "0x8B3A54BCAB4A60A6", "0xD859B1DC85D4B24F" }, { "0x44E21C90B4FCBFEB" } }, -- agasalho azul, polo listrada, calca caqui
            { "a_m_x_aa_hiphop_nightlife_mixed_mid_00", 3, { "0x44E21C9051630872", "0x44E21C901E19E80B" }, { "0x44E21C902322E6AF" } }, -- jaqueta laranja, camiseta, jeans preto
        },
        calor = {
            { "a_m_x_aa_tourist_mixed_mixed_mid_00", 39, { "0xC6AAD2B1CC65DB60" }, { "0x0CA9532AA6877DA4" } }, -- polo listrada, bermuda caqui
            { "a_m_x_aa_yachtwear_mixed_mixed_mid_00", 4, { "0x3E73C25EAC2A297B" }, { "0x44E21C908029DCD0" } }, -- camisa azul, bermuda caqui
            { "a_m_x_aa_tourist_mixed_mixed_mid_00", 30, { "0xF656C40FCC3823B6" }, { "0x44E21C9077550532" } }, -- camisa estampada, bermuda clara
        },
    },
    [0] = {
        frio = {
            { "a_f_x_aa_motorcycleclassic_casual_mixed_mid_00", 6, { "0x44E21C90394E40C4", "0x44E21C90F2D6D08A" }, { "0x44E21C906CFAA35B" } }, -- jaqueta de couro, camiseta, jeans
            { "a_f_y_aa_skatewear_casual_mixed_mid_00", 10, { "0x44E21C90068D89A5", "0xD859B1DCCE65082D" }, { "0x44E21C9039C935DA" } }, -- moletom preto aberto, camiseta, calca larga
            { "a_f_x_aa_environmentalprotestors_casual_mixed_mid_00", 10, { "0x44E21C90F3B605AE", "0xFE3C05834416BC52" }, { "0x44E21C902DA5F445" } }, -- moletom rosa, camiseta, calca justa
            { "a_f_o_aa_genpopcuban_mixed_mixed_mid_00", 1, { "0x44E21C90D2140A36", "0x44E21C9053AB8929" }, { "0x44E21C90451BD221" } }, -- casaquinho mostarda, calca preta
        },
        calor = {
            { "a_f_x_aa_speedwaycrowd_casual_mixed_mid_00", 22, { "0x44E21C901B6D606F" }, { "0x0CA9532A606177F0" } }, -- camiseta rosa, short jeans
            { "a_f_x_aa_genpop_casual_mixed_mid_00", 29, { "0x44E21C90F068613E" }, { "0x44E21C90BC52C5DD" } }, -- camiseta laranja, short preto
            { "a_f_x_aa_trailerparkcity_mixed_mixed_low_00", 19, { "0x44E21C901D0A514F" }, { "0x44E21C90CB3222F5" } }, -- regata pink, short jeans
        },
    },
}
local QUEM = { [string.lower(B.codigo("player_story000_01") or "?")] = 1, [string.lower(B.codigo("player_story000_00") or "?")] = 0 }
local CORTINA = vise.joaat("leonida_roupa")
local ele: any = { estado = "", prox = 8.0, em = 0.0, parado = 0.0, falhas = 0, escura = false }
do -- a roupa dele que ficou guardada (o jogo pode ter sido fechado no meio): "quem|tipo|numero do look|cima,cima|baixo"
    local ok, s = pcall(vise.storage.get, "dele")
    local q, tipo, n, a, b = string.match(if ok and type(s) == "string" then s else "", "^(%d)|(%a+)|(%d+)|([%w,]*)|([%w,]*)$")
    local look = q and LOOKS[tonumber(q)] and LOOKS[tonumber(q)][tipo] and LOOKS[tonumber(q)][tipo][tonumber(n)]
    if look then ele.vestindo = { quem = tonumber(q), tipo = tipo, n = tonumber(n), look = look, topo = string.split(a :: string, ","), baixo = string.split(b :: string, ",") } end
end
local function guardar()
    local v = ele.vestindo
    pcall(vise.storage.set, "dele", if v then string.format("%d|%s|%d|%s|%s", v.quem, v.tipo, v.n, table.concat(v.topo, ","), table.concat(v.baixo, ",")) else "")
end
local function cortina(fechar: boolean)
    ele.escura = fechar
    if fechar then nat("CAMERA::_INITIATE_SCREEN_FADE_OUT", "u32,i32,i32,i32,i32,b,i32,i32->", CORTINA, 280, 0, 0, 0, false, 0, 0)
    else nat("CAMERA::_REVOKE_SCREEN_FADE_OUT", "u32,i32,i32->", CORTINA, 420, 0) end
end
local function largar_troca(motivo: string?)
    if ele.escura then cortina(false) end
    soltar_colecao(ele.k); devolver(ele.req)
    ele.k, ele.req, ele.ap, ele.estado = nil, nil, nil, ""
    if motivo then ele.falhas += 1; ele.prox = B.agora + 30 * ele.falhas; log("roupa dele: " .. motivo) end
end
local function esquecer_a_dele()
    soltar_colecao(ele.k_dele)
    ele.k_dele, ele.vestindo, ele.sumiu = nil, nil, nil
    guardar()
end
local function o_que_pede(peso: number): string? -- "frio", "calor" ou "dele" (a roupa dele de volta)
    local v = ele.vestindo
    if v then
        if (v.tipo == "frio" and hoje.sens > 21.5) or (v.tipo == "calor" and hoje.sens < 24) then return "dele" end
        return nil
    end
    if hoje.sens <= 17.5 and peso < 1.9 then return "frio" end
    if hoje.sens >= 27.5 and peso >= 2 then return "calor" end
    return nil
end
local function pedir_troca(quem: number, tipo: string)
    if tipo == "dele" then
        ele.novo, ele.estado, ele.em = { dele = true }, "montar", B.agora
        return
    end
    local l = LOOKS[quem][tipo]
    if not l or #l == 0 then ele.prox = B.agora + 600; return end
    local n = floor((B.E.num or 0) * 7 % #l) + 1 -- cada dia frio, um agasalho
    local ok, q = nat("VISE::_REQUEST_MODEL_OUTFIT", "u64,u32->h", B.codigo(l[n][1]), vise.joaat(string.format("outfit_%02d", l[n][2])))
    if not ok or type(q) ~= "string" or q == NADA then ele.falhas += 1; ele.prox = B.agora + 60 * ele.falhas; return end
    conta.seguros += 1
    ele.req, ele.novo, ele.estado, ele.em = q, { quem = quem, tipo = tipo, n = n, look = l[n] }, "pedindo", B.agora
end
local function montar(): boolean -- a roupa de agora, com outra parte de cima e outra de baixo
    local novo, v = ele.novo, ele.vestindo
    if novo.dele and ele.k_dele then ele.k = ele.k_dele; ele.k_dele = nil; return true end -- a roupa inteira dele, como estava
    local k = copiar()
    if not k then return false end
    ele.k = k
    local todas = itens(k)
    if #todas == 0 then return false end
    tirar(k, TOPO)
    local meio = itens(k)
    tirar(k, BAIXO)
    local resto = itens(k)
    novo.topo, novo.baixo = falta(todas, meio), falta(meio, resto)
    for _, l in ipairs(if novo.dele then { v.topo, v.baixo } else { novo.look[3], novo.look[4] }) do
        for _, it in ipairs(l) do
            local ok, r = nat("MISC::_INSERT_OUTFIT_COLLECTION_ITEM", "i32,u64->b", k, it)
            if not (ok and r == true) then return false end -- falta uma peca: melhor nao trocar do que ficar sem roupa
        end
    end
    return true
end
local function cuidar_da_troca()
    local e = ele.estado
    if B.agora - ele.em > 9 then return largar_troca("demorou demais (" .. e .. ")") end
    if e == "pedindo" then
        local ok, c = nat("MISC::_HAS_OUTFIT_REQUEST_LOADED", "h->b", ele.req)
        if ok and c == true then ele.estado = "montar" end
    elseif e == "montar" then
        if not montar() then return largar_troca("o jogo nao aceitou uma das pecas") end
        local ok, r = nat("VISE::_LOAD_OUTFIT_COLLECTION", "i32->b", ele.k)
        if not (ok and r == true) then return largar_troca("a roupa nao carregou") end
        ele.estado = "carregando"
    elseif e == "carregando" then
        if not ele.ap then
            local ok, a = nat("MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION", "i32->h", ele.k)
            if ok and type(a) == "string" and a ~= NADA then ele.ap = a end
            return
        end
        local ok, c = nat("MISC::_HAS_OUTFIT_REQUEST_LOADED", "h->b", ele.ap)
        if ok and c == true then cortina(true); ele.estado, ele.em = "escurecendo", B.agora end
    elseif e == "escurecendo" and B.agora - ele.em > 0.34 then
        local novo = ele.novo
        local antes = if novo.dele or ele.vestindo then nil else copiar() -- a roupa inteira dele fica na mao, para voltar igual
        local ok, r = nat("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED", "h,h,b->b", eu.jog, ele.ap, false)
        if not (ok and r == true) then soltar_colecao(antes); return largar_troca("nao vestiu") end
        if novo.dele then ele.vestindo = nil else
            ele.k_dele = antes or ele.k_dele
            if ele.vestindo then novo.topo, novo.baixo = ele.vestindo.topo, ele.vestindo.baixo end
            ele.vestindo, ele.vista = novo, true
        end
        guardar()
        ele.falhas, ele.ass, ele.sumiu, ele.prox = 0, nil, nil, B.agora + 12
        largar_troca()
        conta.dele = (conta.dele or 0) + 1
        log("roupa dele: " .. (if novo.dele then "a dele de volta" else novo.tipo .. " " .. novo.n))
        if not novo.dele then
            local nome = if novo.quem == 1 then "Jason" else "Lucia"
            B.dica("roupa_trocou", if novo.tipo == "frio" then T("Dia frio", "Cold day") else T("Dia quente", "Hot day"),
                string.format(if novo.tipo == "frio" then T("%s vestiu algo mais quente.", "%s put on something warmer.") else T("%s vestiu algo mais leve.", "%s put on something lighter."), nome), 600, 6)
        end
    end
end
vise.events.on("leonida:acordou", function(m) ele.acordou = if type(m) == "table" and m.casa == true then B.agora else nil; ele.escolheu = nil end)
local function cuidar_dele()
    if B.agora < (ele.tique or 0) then return end
    ele.tique = B.agora + 0.1
    if ele.estado ~= "" then return cuidar_da_troca() end
    if B.agora < ele.prox then return end
    ele.prox = B.agora + 1
    local E = B.E
    local m = B.modelo(eu.jog)
    local quem = if m then QUEM[string.lower(m)] else nil
    if quem == nil or E.missao == true or not eu.pe or hoje.lido == nil then return end
    local v = ele.vestindo
    if v and v.quem ~= quem then return end -- a outra pessoa esta no comando: a roupa guardada e de quem saiu
    if v and B.agora > (ele.olhar or 0) then -- ainda e a nossa? (o espelho, a loja e o proprio jogo tambem trocam a roupa dele)
        ele.olhar = B.agora + 5
        local k = copiar()
        local lista = if k then itens(k) else {}
        soltar_colecao(k)
        if #lista == 0 then return end -- o jogo nao respondeu agora: pergunta de novo daqui a pouco
        if table.find(lista, v.look[3][1]) then ele.sumiu, ele.vista = nil, true
        elseif not ele.vista then esquecer_a_dele(); v = nil -- o jogo foi reaberto: ele volta com a roupa da historia, a emprestada nunca fica no save (visto em 27/12/2026)
        elseif not ele.sumiu then ele.sumiu = B.agora
        elseif B.agora - ele.sumiu > 420 then esquecer_a_dele(); v = nil end -- (no surfe ele veste outra coisa e depois volta a esta)
    end
    if v and ele.sumiu then return end
    local peso = peso_de(eu.jog)
    if not peso then return end
    local quer = o_que_pede(peso)
    ele.peso, ele.quer = peso, quer
    if E.em_casa == true and E.roupa_auto ~= false then
        if B.agora > (ele.ver_escolha or 0) then -- escolheu a roupa no espelho? entao e ela que vale, ate dormir
            ele.ver_escolha = B.agora + 4
            local k = copiar()
            local a = if k then table.concat(itens(k), " ") else nil
            soltar_colecao(k)
            if a and ele.ass and a ~= ele.ass then ele.escolheu = B.agora end
            ele.ass = a
        end
        if quer == nil then ele.parado = B.agora; return end
        if ele.escolheu and B.agora - ele.escolheu < 7200 then return end
        if eu.v > 0.4 or E.animando == true or eu.procurado > 0 then ele.parado = B.agora; return end
        local ha_pouco = ele.acordou and B.agora - ele.acordou < 90
        if B.agora - ele.parado > (if ha_pouco then 0.5 else 5) then ele.acordou = nil; pedir_troca(quem, quer) end
        return
    end
    ele.ass = nil
    if quer == nil or quer == "dele" then ele.desde = nil; return end
    ele.desde = ele.desde or B.agora
    if B.agora - ele.desde > 25 and eu.v < 8 then
        ele.desde = nil
        local sozinho = E.roupa_auto ~= false
        if quer == "frio" then
            B.dica("roupa_frio", T("Frio para essa roupa", "Too cold for these clothes"), if not sozinho then T("Vista algo mais quente.", "Put on something warmer.")
                elseif quem == 1 then T("Em casa o Jason se agasalha sozinho.", "Jason will bundle up on his own at home.") else T("Em casa a Lucia se agasalha sozinha.", "Lucia will bundle up on her own at home."), 1500, 7)
        else
            B.dica("roupa_calor", T("Roupa quente demais para hoje", "Clothes too warm for today"), if not sozinho then T("Vista algo mais leve.", "Put on something lighter.")
                elseif quem == 1 then T("Em casa o Jason veste algo mais leve.", "Jason will change into something lighter at home.") else T("Em casa a Lucia veste algo mais leve.", "Lucia will change into something lighter at home."), 1500, 7)
        end
    end
end

-- ------------------------------------------------------------------
pcall(vise.exports.provide, "leonida.roupas", function()
    return { vistos = conta.vistos, trocas = conta.trocas, combinam = conta.combinam, sem_opcao = conta.sem_opcao, emprestados = conta.emprestados, seguros = conta.seguros, fila = #fila, sens = hoje.sens,
        ideal = hoje.ideal, praia = hoje.praia, dele = string.format("peso %s quer %s estado '%s' escolheu %s parado ha %.0f s sumiu %s", tostring(ele.peso), tostring(ele.quer), tostring(ele.estado),
            if ele.escolheu then string.format("ha %.0f s", B.agora - ele.escolheu) else "nao", B.agora - (ele.parado or 0), tostring(ele.sumiu)) }
end)
vise.on_tick(function()
    if not B.quadro() then return end
    if #a_ler > 0 then ler_lista(); return end
    local E = B.E
    if E.num == nil or E.missao == true or eu.v > 38 then
        if ele.estado ~= "" then largar_troca() end -- nunca deixar a tela escura no meio
        return
    end
    ver_gente()
    cuidar_trocas()
    cuidar_dele()
end)
vise.on_unload(function()
    pcall(vise.exports.revoke, "leonida.roupas")
    for _, t in ipairs(trocando) do devolver(t.req) end
    for _, f in pairs(fichas) do devolver(f.req) end
    largar_troca()
    soltar_colecao(ele.k_dele)
    B.encerrar()
end)
if (vise :: any).__bancada then
    (vise :: any).__bancada.roupas = { fichas = fichas, fila = fila, trocando = trocando, conta = conta, hoje = hoje, modelos = modelos, serve = serve, escolher = escolher, pede = pede, faixa = faixa, ele = ele, LOOKS = LOOKS }
end
log("carregado: cada um se veste conforme o tempo")
