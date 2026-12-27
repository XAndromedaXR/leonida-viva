-- Leonida Viva: ponto de cenario feito na hora (24/12/2026).
-- Alguns gestos do jogo trazem coisas prontas (placa de SIGA/PARE, mangueira com carretel, solda com mascara, esmerilhadeira,
-- caixa de ferramentas, teodolito no tripe) e so comecam por um "ponto de cenario". Mandados no lugar, a pessoa fica parada
-- feito estatua. Esta parte cria o ponto debaixo dos pes, sem deixar que mais ninguem da rua venha usar, e apaga no fim: os
-- objetos dele somem junto. (medido no jogo em 24/12/2026)
--   local P = require("leonida_ponto")(nat)
--   local p = P.criar(h, "stand_construction_flagger", x, y, z_do_chao, rumo_em_radianos)   -- nil = nao deu
--   P.usar(h, p, 30)     -- segundos; -1 = ate receber outra ordem
--   P.apagar(p)
return function(nat: any): any
    local JO = vise.joaat
    local NADA = string.rep("\0", 16)
    local P: any = {}
    local ref = buffer.create(16)
    function P.criar(h: any, nome: string, x: number, y: number, z: number, r: number): string?
        local ok, p = nat("TASK::CREATE_SCENARIO_POINT_HASH", "h,u32,v3,f32,i32,f32,b->h", h, JO(nome), x, y, z, r, 0, -1.0, true)
        if not ok or type(p) ~= "string" or p == NADA then return nil end
        nat("TASK::_SET_SCENARIO_POINT_ALLOW_ATTRACTION", "h,b->", p, false) -- so quem a gente mandar usa este ponto
        nat("TASK::_SET_SCENARIO_POINT_PED_SPAWNING", "h,b->", p, false)
        return p
    end
    function P.usar(h: any, p: string, seg: number): boolean
        return (nat("TASK::TASK_USE_SCENARIO_POINT", "h,h,i32,i32,b,b,u32,b,f32,b,b->", h, p, 0, if seg < 0 then -1 else math.floor(seg * 1000), true, false, 0, false, -1.0, false, false))
    end
    function P.apagar(p: string)
        buffer.writestring(ref, 0, p, 16)
        nat("TASK::_DELETE_SCENARIO_POINT", "buf->", ref)
    end
    return P
end
