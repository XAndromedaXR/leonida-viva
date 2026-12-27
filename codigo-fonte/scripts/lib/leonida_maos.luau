-- Leonida Viva: andar de maos dadas com a pose do proprio jogo (24/12/2026).
--   local Maos = require("leonida_maos")(B, seguro)
--   local p = Maos.dar(a, b, "d", crianca, mudou)   -- b anda a direita ("d") ou a esquerda ("e") de a
--   Maos.cuidar()                                   -- todo quadro
--   Maos.largar(p)
-- A pose poe o braco de cada um no lugar, mas a distancia certa entre os dois o jogo nao informa. Entao o modulo le a
-- posicao das duas maos e pede a quem segue para chegar mais perto ou mais longe (mudou(dx, dy)) ate elas se tocarem.
-- O que funcionou fica guardado. Se as maos nao se encontram, ou se a pose trava o passo, ele desliga sozinho.
return function(B: any, seguro: any): any
    local nat, dist, clamp, log = B.nat, B.dist, B.clamp, B.log
    local sin, cos, abs, max = math.sin, math.cos, math.abs, math.max
    local M: any = { pares = {} }
    local PRE = "gameplay@locomotion@male_generic@hand_holding@"
    local ALTA = "gameplay@locomotion@male_generic@relationship@standing@hand_holding@"
    local OSSO = { rh = vise.joaat("SKEL_R_Hand"), lh = vise.joaat("SKEL_L_Hand") }
    local sabe: any = { v = 1, nada = false, falhas = 0, travas = 0, cor = {} }
    do
        local ok, s = pcall(vise.storage.get, "maos")
        if ok and type(s) == "table" and s.v == 1 and type(s.cor) == "table" then sabe = s end
        -- ja deu certo alguma vez neste jogo: um casal parado no sinal nao pode desligar as maos dadas para sempre
        if next(sabe.cor) ~= nil then sabe.nada, sabe.falhas, sabe.travas = false, 0, 0 end
    end
    M.sabe = sabe
    local function guardar() pcall(vise.storage.set, "maos", sabe) end
    local function A(): any local a = (vise :: any).anim; return if type(a) == "table" and type(a.play) == "function" and type(a.request_dict) == "function" then a else nil end

    -- pacote e clipe para cada mao: andando, parado, e o braco levantado da crianca
    local function pose(mao: string, parado: boolean, alta: boolean): (string, string)
        if alta then
            local l = if mao == "lh" then "left" else "right"
            return ALTA .. l .. "_hand@loop@" .. l, "l_" .. l .. "_raised"
        end
        return PRE .. mao .. "@standing@normal@" .. (if parado then "idle" else "walk") .. "@stance_neutral", if parado then "idle" else "move_side"
    end
    local function onde_mao(p: any, h: any, mao: string): (number?, number, number)
        p.osso = p.osso or {}
        local id = p.osso[h]
        if not id then
            local ok, i = nat("PED::GET_PED_BONE_INDEX", "h,u32->i32", h, OSSO[mao])
            if not ok or type(i) ~= "number" or i < 0 then return nil, 0, 0 end
            id = i; p.osso[h] = i
        end
        local ok, x, y, z = nat("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", h, id)
        if not ok or type(x) ~= "number" or (x == 0 and y == 0) then return nil, 0, 0 end
        return x, y, z
    end
    local function parar_pose(p: any)
        local a = A()
        if not a or not p.tocando then p.tocando = nil; return end
        for h, q in pairs(p.tocando) do if B.inteira(h) then pcall(a.stop, h, q[1], q[2], 0.35) end end
        p.tocando = nil
    end
    local function tocar(p: any, parado: boolean): boolean
        local a = A()
        if not a or not B.inteira(p.a) or not B.inteira(p.b) then return false end
        local op = { loop = true, upper_body = true, secondary = true, movable = true, blend_in = 0.4, blend_out = 0.4, auto_request = true, timeout = 2 }
        local novo = {}
        for _, q in ipairs({ { p.a, p.ma, false }, { p.b, p.mb, p.crianca } }) do
            local d, c = pose(q[2], parado, q[3] == true and p.alta == true)
            local ok, r = pcall(a.play, q[1], d, c, op)
            if not ok or type(r) ~= "table" or r.status == "unavailable" then p.tocando = novo; parar_pose(p); return false end
            novo[q[1]] = { d, c }
        end
        for h, q in pairs(p.tocando or {}) do if novo[h] and novo[h][1] ~= q[1] then pcall(a.stop, h, q[1], q[2], 0.35) end end -- troca suave
        p.tocando, p.parado = novo, parado
        return true
    end
    local function desistir(p: any, motivo: string, grave: boolean?)
        parar_pose(p)
        p.fim = motivo
        if grave then sabe.travas += 1; M.travou = (M.travou or 0) + 1 else sabe.falhas += 1 end
        if next(sabe.cor) == nil and (sabe.travas >= 2 or sabe.falhas >= 4) then sabe.nada = true; log("maos dadas desligadas neste jogo: " .. motivo) else log("maos dadas: " .. motivo) end
        guardar()
    end
    function M.pode(): boolean return not sabe.nada and A() ~= nil and seguro.pode("maos") end
    function M.dar(a: any, b: any, lado: string, crianca: boolean, mudou: (number, number) -> ()): any
        if not M.pode() then return nil end
        for _, p in ipairs(M.pares) do if p.a == a or p.b == b or p.a == b or p.b == a then return nil end end
        local tipo = (if crianca then "c" else "a") .. lado
        local cor = sabe.cor[tipo] or { 0, 0 }
        local p = { a = a, b = b, lado = lado, ma = if lado == "d" then "rh" else "lh", mb = if lado == "d" then "lh" else "rh", crianca = crianca, alta = crianca, tipo = tipo, mudou = mudou, dx = cor[1], dy = cor[2], prox = 0, medidas = 0, t0 = B.agora }
        if p.dx ~= 0 or p.dy ~= 0 then mudou(p.dx, p.dy) end
        table.insert(M.pares, p)
        return p
    end
    function M.largar(p: any) if p and not p.fim then parar_pose(p); p.fim = "largou" end end
    function M.dadas(p: any): boolean return p ~= nil and p.fim == nil and p.tocando ~= nil and (p.certo or 0) > 0 end

    local function medir(p: any)
        p.prox_medir = B.agora + 1.3
        local ax, ay, az = onde_mao(p, p.a, p.ma)
        local bx, by, bz = onde_mao(p, p.b, p.mb)
        if not ax or not bx then
            p.cego = (p.cego or 0) + 1
            if p.cego > 3 then desistir(p, "o jogo nao diz onde estao as maos") end
            return
        end
        local d, dz = dist(ax, ay, bx, by), az - bz
        p.medidas += 1; p.d, p.dz = d, dz
        if not M.falou then M.falou = true; log(string.format("maos dadas: primeira medida %.2f m de lado, %.2f m de altura (%s)", d, dz, p.tipo)) end
        if p.crianca and p.medidas == 2 then -- braco da crianca: levantado ou nao, o que chegar mais perto
            if dz < -0.12 and p.alta then p.alta = false; tocar(p, p.parado == true); return
            elseif dz > 0.15 and not p.alta then p.alta = true; tocar(p, p.parado == true); return end
        end
        if d < 0.13 then
            p.certo = (p.certo or 0) + 1
            if p.certo == 2 then
                sabe.cor[p.tipo] = { p.dx, p.dy }; sabe.falhas, sabe.travas = 0, 0; guardar()
                if not M.contou then M.contou = true; log(string.format("maos dadas: funcionou (%.2f m, ajuste %+.2f %+.2f)", d, p.dx, p.dy)) end
            end
            return
        end
        if p.medidas > 9 and (p.certo or 0) == 0 and d > 0.3 then desistir(p, string.format("as maos ficaram a %.2f m", d)); return end
        -- leva o vetor entre as maos para a frente de quem conduz, e pede a correcao
        local _, r = nat("ENTITY::GET_ENTITY_HEADING", "h->f32", p.a)
        r = tonumber(r) or 0
        local vx, vy = ax - bx, ay - by
        local lx, ly = cos(r) * vx + sin(r) * vy, -sin(r) * vx + cos(r) * vy
        local nx, ny = clamp(p.dx + lx * 0.65, -0.34, 0.34), clamp(p.dy + ly * 0.65, -0.4, 0.4)
        if abs(nx - p.dx) > 0.04 or abs(ny - p.dy) > 0.04 then p.dx, p.dy = nx, ny; p.mudou(nx, ny) end
    end
    local function passo(p: any)
        local a = A()
        if not a or not B.existe(p.a) or not B.existe(p.b) then parar_pose(p); p.fim = "acabou"; return end
        p.prox = B.agora + 0.2
        local ax, ay, az = B.onde(p.a)
        local bx, by, bz = B.onde(p.b)
        if not ax or not bx then return end
        local d, v = dist(ax, ay, bx, by), max(B.vel(p.a), B.vel(p.b))
        local junto = d > 0.3 and d < 1.25 and abs(az - bz) < 0.5 and v < 2.3
        if not p.tocando then
            if not junto then p.junto = nil; return end
            p.junto = p.junto or B.agora
            if B.agora - p.junto < 0.7 or B.agora < (p.volta or 0) then return end
            local todos = true
            local quais: { any } = { { p.ma, false, false }, { p.mb, false, false }, { p.ma, true, false }, { p.mb, true, false } }
            if p.crianca then table.insert(quais, { p.mb, false, true }) end
            for _, q in ipairs(quais) do
                local dic = pose(q[1], q[2], q[3])
                pcall(a.request_dict, dic)
                local ok, tem = pcall(a.has_dict_loaded, dic)
                if not (ok and tem == true) then todos = false end
            end
            if not todos then
                p.pedindo = p.pedindo or B.agora
                if B.agora - p.pedindo > 8 then desistir(p, "a pose nao carregou") end
                return
            end
            p.v0, p.t_toca, p.x0, p.y0 = v, B.agora, ax, ay
            if not tocar(p, v < 0.25) then desistir(p, "o jogo nao tem a pose"); return end
            p.prox_medir = B.agora + 1.1
            return
        end
        if not junto then
            p.longe = p.longe or B.agora
            if B.agora - p.longe > 0.7 or v > 2.6 then parar_pose(p); p.longe = nil; p.junto = nil; p.volta = B.agora + 2.5 end
            return
        end
        p.longe = nil
        if p.t_toca and B.agora - p.t_toca > 1.6 then -- a pose nao pode travar o passo
            if p.v0 > 0.8 and dist(ax, ay, p.x0, p.y0) < 0.35 then desistir(p, "a pose travou o passo", true); return end
            p.t_toca = nil
        end
        if v < 0.2 then p.lento = p.lento or B.agora else p.lento = nil end
        local parado = p.lento ~= nil and B.agora - p.lento > 0.8
        if parado ~= p.parado then tocar(p, parado) end
        if B.agora >= (p.prox_medir or 0) then medir(p) end
    end
    function M.cuidar()
        for i = #M.pares, 1, -1 do
            local p = M.pares[i]
            if not p.fim and B.agora >= p.prox then
                local ok, e = pcall(passo, p)
                if not ok then log("maos: " .. tostring(e)); p.fim = "erro"; pcall(parar_pose, p) end
            end
            if p.fim then table.remove(M.pares, i) end
        end
    end
    function M.limpar() for _, p in ipairs(M.pares) do pcall(parar_pose, p) end; table.clear(M.pares) end
    return M
end
