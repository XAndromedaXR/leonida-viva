-- Leonida Viva: reconhecer a pessoa (ou o bicho) que acabou de ser criada (27/12/2026).
-- O pedido de criar gente nao devolve quem nasceu: e preciso achar. Medido no jogo: quem acaba de nascer chega INVISIVEL (44 de 44), quase sempre em 0,6 s,
-- as vezes so depois de 4 a 6 s, e em alguns momentos a lista do jogo volta vazia (leonida_perto). Procurando so pelo modelo, uma pessoa comum que passava ali
-- era tomada por nossa, e a nossa ficava para sempre na rua, invisivel, com os outros batendo nela. Agora: so serve quem ainda esta invisivel; a pergunta
-- "quem esta mais perto daqui" completa a lista; e quem chega depois de o pedido desistir e apagado.
--   local Recem = require("leonida_recem")({ nat, onde, agora, eu, listar })
--   local p = Recem.pedido(x, y, z, codigo)      -- na hora de pedir: anota quem ja esta ali
--   Recem.candidatos(p)                          -- quem acabou de chegar, o mais perto do lugar primeiro
--   Recem.desistir(p); Recem.passo(apagar)       -- o que chegar atrasado (ate 60 s) e entregue a apagar(h)
return function(o: any): any
    local nat, onde, agora = o.nat, o.onde, o.agora
    local bper = buffer.create(16)
    local R: any = { atrasados = {} }
    local LADOS = { { 0, 0 }, { 1.2, 0 }, { -1.2, 0 }, { 0, 1.2 }, { 0, -1.2 } }
    local function mais_perto(x: number, y: number, z: number, r: number): string?
        buffer.fill(bper, 0, 0)
        local ok, tem = nat("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", x, y, z, r, true, true, bper, false, false, false, false)
        if not ok or tem ~= true then return nil end
        local h = buffer.readstring(bper, 0, 16)
        return if vise.native.handle_valid(h) and h ~= o.eu() then h else nil
    end
    R.mais_perto = mais_perto
    local function ali(p: any): { string } -- todos em volta do lugar, sem repetir
        local l, ja = {}, {}
        if o.listar then for _, h in ipairs(o.listar(p.x, p.y, p.z, 9, 24)) do if not ja[h] then ja[h] = true; table.insert(l, h) end end end
        for _, d in ipairs(LADOS) do
            local h = mais_perto(p.x + d[1], p.y + d[2], p.z, 3)
            if h and not ja[h] then ja[h] = true; table.insert(l, h) end
        end
        return l
    end
    function R.pedido(x: number, y: number, z: number, codigo: string?): any
        local p: any = { x = x, y = y, z = z, cod = codigo and string.upper(codigo), havia = {} }
        for _, h in ipairs(ali(p)) do p.havia[h] = true end
        return p
    end
    local function do_modelo(p: any, h: string): boolean
        if not p.cod then return true end
        local ok, m = nat("ENTITY::GET_ENTITY_MODEL", "h->u64", h)
        return ok and type(m) == "string" and string.upper(m) == p.cod
    end
    function R.candidatos(p: any, meu: ((string) -> boolean)?): { string }
        p.desde = p.desde or agora() -- a primeira pergunta e feita na hora em que o jogo aceita o pedido
        local tarde = agora() - p.desde > 3
        local l, longe = {}, {}
        for _, h in ipairs(ali(p)) do
            if not p.havia[h] and h ~= o.eu() and not (meu and meu(h)) and do_modelo(p, h) then
                local ok, vis = nat("ENTITY::IS_ENTITY_VISIBLE", "h->b", h)
                local x, y = onde(h)
                local d = if x then math.sqrt((x - p.x) ^ 2 + (y - p.y) ^ 2) else 99
                local serve = ok and vis == false
                if ok and vis == true and tarde and d < 1.5 then -- numa versao em que ela ja chegue visivel: so no lugar exato, e com dono
                    local okt, t = nat("ENTITY::GET_ENTITY_POPULATION_TYPE", "h->i32", h)
                    serve = okt and type(t) == "number" and t >= 7
                end
                if serve then longe[h] = d; table.insert(l, h) end
            end
        end
        table.sort(l, function(a, b) return longe[a] < longe[b] end)
        return l
    end
    function R.desistir(p: any)
        p.ate, p.em = agora() + 60, agora() + 0.7
        table.insert(R.atrasados, p)
    end
    -- quem chegou depois da hora: visto invisivel duas vezes, com mais de um segundo entre elas (quem tem dono aparece antes disso)
    function R.passo(apagar: (string) -> (), meu: ((string) -> boolean)?)
        for i = #R.atrasados, 1, -1 do
            local p = R.atrasados[i]
            if agora() > p.ate then table.remove(R.atrasados, i)
            elseif agora() >= p.em then
                p.em = agora() + 1.2
                local achado: string? = nil
                for _, h in ipairs(R.candidatos(p, meu)) do
                    local ok, vis = nat("ENTITY::IS_ENTITY_VISIBLE", "h->b", h)
                    if ok and vis == false then achado = h; break end
                end
                if achado and achado == p.suspeito then table.remove(R.atrasados, i); apagar(achado) else p.suspeito = achado end
                return -- um por vez
            end
        end
    end
    return R
end
