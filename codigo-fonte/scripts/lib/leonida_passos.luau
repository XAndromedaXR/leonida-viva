--!nonstrict
-- Leonida Viva: caminhada longa so a pe.
-- Mandada para longe, a pessoa pega uma bicicleta de aluguel se houver uma estacao por perto: medido no jogo em 26/12/2026, 3 de 32 a 68 m e nenhuma de 64
-- a 27 e a 38 m. Quem carrega uma caixa, passeia com os filhos ou vai fiscalizar o carro ao lado nao faz isso. Aqui a caminhada longa vai em pedacos de
-- uns 30 m: o proprio jogo diz por onde se anda (calcada, faixa, portao) e a ordem e sempre para um ponto desse caminho.
-- Ainda assim 1 de 32 foi buscar a bicicleta no meio do caminho: a trava ve quando a pessoa resolve montar, cancela, e ela segue a pe, de ponto em ponto.
-- Uso: local Passos = require("leonida_passos")({ nat = nat, onde = onde, agora = function() return B.agora end })
--      Passos.ir(h, x, y, z, v)   -- v: 1 = andando, 2 = correndo
--      Passos.esquecer(h)         -- antes de qualquer outra ordem para ela
--      Passos.cuidar()            -- todo quadro
local NADA = string.rep("\0", 16)
local PASSO, LONGE, RESTO = 30.0, 38.0, 31.0 -- metros: cada pedaco, ate onde uma ordem so basta, e o tamanho do ultimo pedaco (a ordem sai uns 7 m antes)
local ANDANDO, RETO = 81, 78 -- os numeros das ordens para o jogo (medidos em 26/12/2026: 81 = ir desviando, 78 = ir reto, 182 = cenario, 187 = virar, 252 = passear, 55 = fugir)
local VEL_RETO = { "0xFFFFFFFF3F800000", "0xFFFFFFFF40000000" } -- andar e correr, no formato que a ordem de ir reto pede
local CAMINHO = "PATH::_NAVMESH_"

return function(o: any): any
    local nat, onde, agora = o.nat, o.onde, o.agora
    local P: any = { n = 0, travas = 0, recusas = 0 }
    local longas: { [any]: any } = {}
    P.longas = longas
    local function dist(x: number, y: number, x2: number, y2: number): number return math.sqrt((x2 - x) ^ 2 + (y2 - y) ^ 2) end
    local function mandar(h: any, x: number, y: number, z: number, v: number)
        nat("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", h, x, y, z, v, NADA, false, 0, -1.0)
    end
    -- o jogo so atende um pedido de caminho por vez: de quatro feitos juntos, tres ficavam sem resposta (medido em 26/12/2026). Os outros esperam a vez.
    local ocupado = false
    local function largar(w: any) if w.id then nat(CAMINHO .. "CLEAR_REQUESTED_PATH", "i32->b", w.id); w.id = nil; ocupado = false end end
    function P.esquecer(h: any)
        local w = longas[h]
        if w then longas[h] = nil; largar(w) end
    end
    local function pedir(h: any, w: any): boolean
        local hx, hy, hz = onde(h)
        if not hx then return false end
        local ok, id = nat("PATH::NAVMESH_REQUEST_PATH", "h,v3,v3,i32->i32", h, hx, hy, hz, w.x, w.y, w.z, 0)
        if not (ok and type(id) == "number" and id > 0) then P.recusas += 1; P.resposta = id; return false end
        w.id, w.em, w.prox, ocupado = id, agora(), agora() + 0.1, true
        return true
    end
    function P.ir(h: any, x: number, y: number, z: number, v: number)
        P.esquecer(h)
        local hx, hy = onde(h)
        if hx and dist(hx, hy, x, y) > LONGE then
            -- a bicicleta e escolhida no instante da ordem longa (3 de 16 pegaram mesmo com ela trocada 0,3 s depois): primeiro o caminho, que chega em uns
            -- 0,3 s, e so entao a primeira ordem, ja curta
            local w: any = { x = x, y = y, z = z, v = v, desde = agora(), prox = agora() }
            if not ocupado then pedir(h, w) end -- recusado (o pedido anterior acabou de ser largado): tenta de novo daqui a pouco
            longas[h] = w
            return
        end
        mandar(h, x, y, z, v)
    end
    -- o ponto a s metros do comeco do caminho
    local function ponto(w: any, s: number): (number, number, number)
        local p = w.pts
        for i = 2, #p do
            if p[i].s >= s then
                local a, b = p[i - 1], p[i]
                local f = if b.s - a.s > 0.01 then (s - a.s) / (b.s - a.s) else 1
                return a.x + (b.x - a.x) * f, a.y + (b.y - a.y) * f, a.z + (b.z - a.z) * f
            end
        end
        return p[#p].x, p[#p].y, p[#p].z
    end
    local function ler(h: any, w: any): boolean? -- true = tem caminho, false = nao tem, nil = o jogo ainda procura
        local ok, pronto = nat(CAMINHO .. "REQUESTED_PATH_QUERY_STATUS", "i32->u32", w.id)
        if not (ok and pronto == 1) then return if agora() - w.em < 1.2 then nil else false end
        local okn, n = nat(CAMINHO .. "REQUESTED_PATH_NUM_WAYPOINTS", "i32->i32", w.id)
        local pts: { any } = {}
        for k = 0, math.min(if okn and type(n) == "number" then n else 0, 60) - 1 do
            local okw, x, y, z = nat(CAMINHO .. "REQUESTED_PATH_WAYPOINT_BY_INDEX", "i32,i32->v3", w.id, k)
            if okw and type(x) == "number" then
                local a = pts[#pts]
                table.insert(pts, { x = x, y = y, z = z, s = if a then a.s + dist(a.x, a.y, x, y) else 0 })
            end
        end
        local fim = pts[#pts]
        if #pts < 2 or dist(fim.x, fim.y, w.x, w.y) > 4 or fim.s > 400 then return false end
        w.pts, w.total = pts, fim.s
        return true
    end
    -- ------------------------------------------------------------------ a trava da bicicleta
    local function montando(h: any): boolean -- resolveu pegar um veiculo no meio da caminhada?
        local ok, v = nat("PED::GET_VEHICLE_PED_IS_ENTERING", "h,b->h", h, false)
        return ok and type(v) == "string" and v ~= NADA -- (IS_PED_GETTING_INTO_A_VEHICLE nao serve: diz sim para todo mundo que recebe esta ordem, medido em 26/12/2026)
    end
    local function andado(w: any, x: number, y: number): number -- quantos metros do caminho ja ficaram para tras
        local p, melhor, em = w.pts, 1e9, 0
        for i = 2, #p do
            local a, b = p[i - 1], p[i]
            local ux, uy, l = b.x - a.x, b.y - a.y, b.s - a.s
            local f = if l > 0.01 then math.clamp(((x - a.x) * ux + (y - a.y) * uy) / (l * l), 0, 1) else 0
            local d = dist(x, y, a.x + ux * f, a.y + uy * f)
            if d < melhor then melhor, em = d, a.s + l * f end
        end
        return em
    end
    local function reto(h: any, w: any) -- anda ate o proximo ponto do caminho, sem escolha de como ir
        local p = w.pts[w.i]
        nat("TASK::TASK_GO_STRAIGHT_TO_COORD", "h,v3,u64,u64,u64,u64,u64,u64,u64,u64->", h, p.x, p.y, p.z, VEL_RETO[w.v] or VEL_RETO[1], "0x0", "0x00000000471C4000",
            "0x0", "0x0", "0x0", "0x0", "0x0")
    end
    local function travar(h: any, w: any, x: number, y: number)
        P.travas += 1
        nat("TASK::CLEAR_PED_TASKS", "h,b,b->", h, false, false)
        local s = andado(w, x, y)
        w.i = #w.pts
        for i, p in ipairs(w.pts) do if p.s > s + 1.5 then w.i = i; break end end
        w.a_pe, w.travou = true, agora()
        w.prox = agora() + 0.4 -- primeiro ela larga a bicicleta
        w.mandou = false
    end
    -- o jogo so avisa quando ela ja esta com a mao no guidao, e quem comecou a subir nao para no meio (visto em 26/12/2026): espera acabar, desce e segue a pe
    local function em_cima(h: any, w: any, t: number): boolean
        local ok, em = nat("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false)
        if not (ok and em == true) then return montando(h) end
        if t > (w.desce or 0) then
            w.desce = t + 4
            local okv, v = nat("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", h, false)
            if okv and type(v) == "string" and v ~= NADA then nat("TASK::TASK_LEAVE_VEHICLE", "h,h,i32,h,u64,i32->", h, v, 0, NADA, 0, 0) end
        end
        return true
    end
    local function trecho(h: any, w: any) -- a proxima ordem: mais um pedaco, ou o resto do caminho
        if w.total - w.s <= RESTO then w.fim = true; w.ax, w.ay = w.x, w.y; mandar(h, w.x, w.y, w.z, w.v); return end
        w.ate = w.s + PASSO
        local x, y, z = ponto(w, w.ate)
        w.ax, w.ay = x, y
        mandar(h, x, y, z, w.v)
    end
    function P.cuidar()
        if next(longas) == nil then return end
        local t = agora()
        for h, w in pairs(longas) do
            if t < w.prox then continue end
            local x, y = onde(h)
            if not x then P.esquecer(h); continue end
            if not w.id and not w.pts then -- na fila
                if t - w.desde > 6 then longas[h] = nil; mandar(h, w.x, w.y, w.z, w.v)
                elseif not ocupado and not pedir(h, w) then w.prox = t + 0.1 end
                continue
            end
            w.prox = t + 0.15
            if w.id then
                local tem = ler(h, w)
                if tem == nil then continue end
                largar(w)
                P.n += 1
                if tem then w.s = 0; w.prox = t + 0.6; trecho(h, w)
                else longas[h] = nil; mandar(h, w.x, w.y, w.z, w.v) end -- sem caminho conhecido: a ordem de sempre
                continue
            end
            if w.a_pe then -- travada: de ponto em ponto, reto, ate o fim
                if em_cima(h, w, t) then
                    w.mandou, w.prox = false, t + 0.25
                    if t - w.travou > 20 then P.esquecer(h) end
                    continue
                end
                if not w.mandou then w.mandou = true; w.prox = t + 0.5; reto(h, w); continue end
                local p = w.pts[w.i]
                local ok, s = nat("TASK::GET_SCRIPT_TASK_STATUS", "h,u32,b->i32", h, RETO, false)
                local chegou = dist(x, y, p.x, p.y) < 1.2 + 0.8 * (w.v - 1)
                if chegou and w.i >= #w.pts then P.esquecer(h)
                elseif chegou then w.i += 1; w.prox = t + 0.3; reto(h, w)
                elseif ok and s ~= 1 and s ~= 0 and s ~= 2 then P.esquecer(h) end
                continue
            end
            local ok, s = nat("TASK::GET_SCRIPT_TASK_STATUS", "h,u32,b->i32", h, ANDANDO, false)
            if ok and s ~= 1 and s ~= 0 and s ~= 2 then P.esquecer(h) -- recebeu outra ordem (ou fugiu, ou caiu): esta caminhada acabou
            elseif ok and s == 1 and montando(h) then travar(h, w, x, y) -- monta por conta desta ordem mesmo (entrar no caminhao e outra ordem)
            elseif w.fim then if dist(x, y, w.ax, w.ay) < 1.5 then P.esquecer(h) end -- ultimo pedaco: so a trava continua de olho
            elseif dist(x, y, w.ax, w.ay) < 7 + 4 * (w.v - 1) then w.s = w.ate; w.prox = t + 0.6; trecho(h, w) end -- antes de chegar, para nao parar no meio
        end
    end
    function P.limpar() for h in pairs(table.clone(longas)) do P.esquecer(h) end end
    return P
end
