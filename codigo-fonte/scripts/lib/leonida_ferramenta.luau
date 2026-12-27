-- Leonida Viva: ferramenta na mao de verdade (24/12/2026).
-- Como o jogo funciona (medido em 24/12/2026, com 89 gestos):
--  * vassoura, rastelo, britadeira, prancheta... aparecem na mao meio segundo depois de o gesto comecar e continuam nela
--    depois do gesto: da para andar com a ferramenta e trabalhar com a mesma em outro lugar;
--  * quem ja tem uma coisa na mao e comeca um gesto de outra fica com a velha, e a nova cai no chao. Por isso, a velha e
--    guardada antes (some aos poucos, ou na hora se voce nao estiver olhando);
--  * placa de SIGA/PARE, mangueira, solda, esmerilhadeira, caixa de ferramentas e mais alguns gestos so comecam por um ponto
--    de cenario (leonida_ponto). As coisas do ponto surgem e somem aos poucos, e ficam no chao ate a pessoa ir embora.
--    A pessoa anda sozinha ate o ponto e pega a coisa (2,5 a 7,6 s, medido em 25/12/2026). Se alguma coisa no caminho nao
--    deixa, ela fica de bracos cruzados ao lado: aqui se nota pela mao vazia, e o gesto recomeca debaixo dos pes dela.
--  * um susto ou um tombo derruba a ferramenta: quem usa ve em F.caiu e manda a pessoa apanhar do chao.
-- Se alguma coisa nao vier, a pessoa faz um gesto parecido que nao precisa dela: ninguem varre com vassoura invisivel e
-- ninguem fica parado feito estatua.
--   local F = require("leonida_ferramenta")({ nat = nat, onde = onde, agora = function() return agora end, log = log,
--       objetos = function(x, y, z, raio, maximo) ... end, chao = function(x, y, z) ... end, vista = function(x, y, z) ... end })
--   F.cenario(h, "stand_rake", 60)   -- no lugar de comecar o cenario direto
--   F.cuidar()                       -- todo quadro
--   F.esquecer(h)                    -- a pessoa recebeu outra ordem (andar, virar, parar): segue com a ferramenta na mao
--   F.guardar(h) -> segundos         -- antes de entrar no carro: o que ela usou some aos poucos (0 = nada para guardar)
--   F.sumiu(h, ja)                   -- a pessoa volta para o jogo (ja = true: vai ser apagada agora)
--   F.limpar()                       -- o script vai desligar
-- Para as equipes, que tiram a ferramenta do carro:
--   F.quer("stand_rake") -> chave    -- ferramenta pesada deste gesto (nil = nao precisa buscar nada)
--   F.tem(h) -> chave, pesada        -- o que esta na mao agora
--   F.pegar(h, "stand_rake")         -- a ferramenta aparece na mao (F.tem diz quando); depois e so andar
--   F.tirar(h, 0.8)                  -- daqui a 0,8 s ela some da mao
--   F.preparar(h, nome, x, y, z, r)  -- a pessoa ainda vai andar ate la: sem ninguem olhando, as coisas do gesto ja ficam no lugar
--   F.apanha = true                  -- quem usa a biblioteca manda apanhar o que cai (as equipes); senao, o que caiu so some depois
--   F.caiu(h) -> x, y, z             -- a ferramenta caiu da mao e esta ali no chao (nil = esta tudo na mao, ou ja nao se acha)
--   F.tombo(h)                       -- levou um tombo e se levantou: ve ja se a ferramenta ficou no chao (depois pergunte F.caiu)
--   F.apanhar(h)                     -- a pessoa ja se abaixou ali: some do chao e volta para a mao
--   F.desistir_dela(h)               -- deixa para la: a caida some quando voce nao estiver olhando
--   F.largou(h) -> x, y, z           -- a placa, a mangueira ou a caixa que ela usou por um ponto ficou no chao ali (nil = nada)
--   F.recolher(h)                    -- a pessoa se abaixou ali: a coisa vai embora com ela
return function(o: any): any
    local nat, onde, log = o.nat, o.onde, o.log
    local JO = vise.joaat
    local floor, max = math.floor, math.max
    local NADA = string.rep("\0", 16)
    local F: any = {}
    local okp, criar_p = pcall(require, "leonida_ponto")
    local P: any = if okp and type(criar_p) == "function" then criar_p(nat) else nil

    -- gesto -> { chave, gesto sem a ferramenta, pesada = a equipe tira do carro, tarde = demora para aparecer na mao }
    local MAO: { [string]: any } = {}
    local function mao(chave: string, sem: string, pesada: boolean, gestos: string, tarde: boolean?)
        local g = { chave = chave, sem = sem, pesada = pesada, tarde = tarde == true }
        for nome in string.gmatch(gestos, "%S+") do MAO[nome] = g end
    end
    mao("rastelo", "kneel_inspect_ground", true, "stand_rake")
    mao("soprador", "stand_inspect", true, "stand_leafblower")
    mao("vassourao", "kneel_inspect_ground", true, "stand_sweep_withpushbroom")
    mao("vassoura", "kneel_inspect_ground", true, "stand_sweep_withstrawbroom")
    mao("vassoura e pa", "kneel_inspect_ground", true, "stand_sweep_withdustpan")
    mao("pegador", "kneel_inspect_ground", true, "stand_grabberarm_pickup_trash")
    mao("rocadeira", "kneel_weed", true, "stand_weedwacker_ground")
    mao("aparador", "stand_inspect", true, "stand_hedgetrimmer")
    mao("tesoura", "stand_inspect", true, "stand_hedgeclippers")
    mao("regador", "stand_inspect", true, "stand_wateringcan_planters")
    mao("britadeira", "kneel_inspect_ground", true, "prop_jackhammer_ground")
    mao("furadeira", "stand_inspect", true, "stand_drill_wall")
    mao("martelo", "kneel_inspect_ground", true, "stand_hammer_wall kneel_hammer_ground kneel_hammer_wall")
    mao("esfregao", "stand_inspect", true, "stand_mop_floor")
    mao("prancheta", "stand_inspect", false, "stand_clipboard_inventory")
    mao("tablet", "stand_cellphone", false, "stand_tablet")
    mao("pano", "stand_inspect", false, "stand_clean_table stand_clean_counter")
    mao("pano e borrifador", "stand_inspect", false, "stand_clean_window stand_clean_table_spraybottle stand_clean_counter_spraybottle")
    mao("revista", "stand_cellphone", false, "stand_read_magazine")
    mao("leitor", "kneel_browse_box", false, "kneel_scan_box_warehouseshelf stand_scan_box_warehouseshelf")
    mao("vara de pescar", "stand_wait", false, "stand_fishing")
    mao("mapa", "stand_cellphone", false, "stand_checkmap")
    mao("livro", "sit_ground", false, "sit_ground_read_book", true) -- o livro so aparece uns 6 s depois
    mao("livro de praia", "lying_ground_facedown_cellphone", false, "lying_ground_facedown_read_book", true)
    F.MAO = MAO
    -- gestos que so comecam por um ponto de cenario -> gesto parecido e as coisas que vem com ele
    local PONTO: { [string]: any } = {}
    local function ponto(nome: string, sem: string, vem: string?, pega: boolean?) -- pega: uma dessas coisas vai para a mao
        local t: any = { sem = sem, vem = {}, n = 0, pega = pega == true }
        for m in string.gmatch(vem or "", "%S+") do
            local ok, c = pcall(vise.mm3_64, "prop_am_" .. m)
            if ok and type(c) == "string" then t.vem[string.upper(c)] = true; t.n += 1 end
        end
        PONTO[nome] = t
    end
    ponto("stand_construction_flagger", "stand_armscrossed", "trafficpaddle_01a", true)
    ponto("stand_hose_lawn", "stand_inspect", "ped_gardenhose_wand_anim_01a ped_garden_hose_anim_01a")
    ponto("stand_hose_driveway", "stand_inspect", "ped_gardenhose_wand_anim_01a ped_garden_hose_anim_01a")
    ponto("kneel_anglegrinder_ground", "kneel_inspect_ground", "tool_grinder_01a tool_pipe_01a", true)
    ponto("kneel_weld_ground", "kneel_inspect_ground", "ped_welding_wand_anim_01a helmet_welding_01a ped_weldingtorch_anim_01a")
    ponto("kneel_weld_wall", "kneel_inspect", "ped_welding_wand_anim_01a helmet_welding_01a ped_weldingtorch_anim_01a")
    ponto("squat_browse_toolbox", "kneel_browse_box", "toolbox_02a_anim")
    ponto("stand_surveyconstruction", "stand_clipboard_inventory", "tool_survey_01a")
    ponto("prop_generator_repair", "stand_inspect")
    ponto("stand_drill_wall", "stand_inspect") -- a furadeira e o martelo vem na mao, mas o gesto so anda pelo ponto
    ponto("kneel_hammer_ground", "kneel_inspect_ground")
    ponto("lying_ground_sleep_pillow", "lying_ground_onback_exhausted")
    ponto("lying_ground_sunbathe_facedown", "lying_ground_sunbathe_faceup")
    ponto("sit_curb_cry", "sit_ground_exhausted")
    F.PONTO = PONTO

    local usa: { [string]: any } = {} -- quem esta comecando ou fazendo um gesto com alguma coisa
    local com: { [string]: any } = {} -- o que cada pessoa tem na mao: { chave, pesada }
    local pontos: { any } = {} -- pontos criados: { p, h = dono, nome, x, y, z, etapa = "nasce" | "fica" | "largado" | "some" }
    local surgindo: { [string]: any } = {} -- ferramenta que acabou de aparecer na mao: { t = desde quando, antes = o que ja estava }
    local sumindo: { any } = {} -- ferramenta guardada: { l = alcas, t = desde quando }
    local tirar: { [string]: number } = {} -- quem vai soltar a ferramenta, e quando
    local caiu: { [string]: any } = {} -- a ferramenta pesada que saiu da mao sem ninguem mandar: { nome, m = modelos, x, y, z, t }
    local perdidas: { any } = {} -- caidas que ninguem apanhou: somem quando voce nao estiver olhando
    local falhou: { [string]: number } = {} -- gesto ou ferramenta que o jogo nao entregou nesta sessao
    F.usa, F.com, F.pontos = usa, com, pontos

    local function visto(x: number, y: number, z: number): boolean return o.vista == nil or o.vista(x, y, z) end
    local function pessoa_vista(h: any): boolean
        local x, y, z = onde(h)
        return x ~= nil and visto(x, y, z - 1)
    end
    local function puro(h: any, nome: string, seg: number): boolean
        return (nat("TASK::TASK_START_SCENARIO_IN_PLACE_HASH", "h,u32,i32,b,u32,f32,b->", h, JO(nome), if seg < 0 then -1 else floor(seg * 1000), true, 0, -1.0, false))
    end
    F.puro = puro
    local LADO = { "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND", "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_LEFT_HAND" }
    local function do_jogo(h: any, i: number): string? -- o que o jogo pos na mao direita (1) ou na esquerda (2)
        local ok, q = nat(LADO[i], "h->h", h)
        return if ok and type(q) == "string" and q ~= NADA and vise.native.handle_valid(q) then q else nil
    end
    local function existe(q: any): boolean
        if type(q) ~= "string" or not vise.native.handle_valid(q) then return false end
        local ok, s = nat("ENTITY::DOES_ENTITY_EXIST", "h->b", q)
        return ok and s == true
    end
    local function presa(q: string): boolean
        if not existe(q) then return false end
        local ok, s = nat("ENTITY::IS_ENTITY_ATTACHED", "h->b", q)
        return ok and s == true
    end
    local function maos(h: any): { string } -- o que ha em cada mao agora (tambem o que nos prendemos de novo, que o jogo nao conta)
        local l, c = {}, com[h]
        for i = 1, 2 do
            local q, m = do_jogo(h, i), if c and c.mao then c.mao[i] else nil
            if q then table.insert(l, q) end
            if m and m.q ~= q and (if m.minha then presa(m.minha) else m.pedida ~= nil and existe(m.q)) then table.insert(l, m.q) end
        end
        return l
    end
    F.maos = maos
    local function modelo(q: string): string
        local ok, m = nat("ENTITY::GET_ENTITY_MODEL", "h->u64", q)
        return if ok and type(m) == "string" then string.upper(m) else ""
    end
    local function novas(h: any, antes: { [string]: boolean }): { string } -- so o que chegou agora (o celular que ja estava na mao nao conta)
        local l = {}
        for _, q in ipairs(maos(h)) do if not antes[modelo(q)] then table.insert(l, q) end end
        return l
    end
    local function trabalhando(h: any): boolean -- o gesto comecou mesmo? (o jogo so diz sim de 1 a 5 s depois da ordem)
        local ok, r = nat("PED::IS_PED_USING_ANY_SCENARIO", "h,b->b", h, true)
        return not ok or r == true
    end
    local function tom(l: { string }, k: number) -- 0 = invisivel, 1 = normal
        for _, q in ipairs(l) do
            if k >= 1 then nat("ENTITY::RESET_ENTITY_ALPHA", "h->", q) else nat("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", q, floor(255 * max(k, 0)), false) end
        end
    end
    local ref = buffer.create(16)
    local function apagar(l: { string })
        for _, q in ipairs(l) do
            buffer.writestring(ref, 0, q, 16)
            nat("OBJECT::DELETE_OBJECT", "buf->", ref)
        end
    end
    -- A BRITADEIRA FICA NA MAO. Quem leva uma coisa com as duas maos e passa a menos de 2 m de outra pessoa se esquiva, e nessa hora o
    -- jogo solta o que ela levava (medido em 25/12/2026: quase toda vez; as de uma mao so nao caem, e cone, carro e parede nao derrubam).
    -- Por isso ela e presa por nos no mesmo quadro, no osso PH da mao, sem distancia nem giro, que e onde o jogo prende todas: nao da para
    -- ver. A esquiva leva de 0,8 a 1 s; quando termina, o jogo solta outra vez, e e nessa hora que TASK_CARRIABLE devolve a ferramenta a
    -- ele, com a "configuracao" que o proprio jogo escolhe para ela: as duas maos nos punhos, o passo de quem leva peso, e a mesma
    -- ferramenta no gesto seguinte. Devolvida antes disso, ele solta de novo, a cada quadro.
    -- (Antes ela ficava presa por nos ate o fim, com os clipes de andar do jogo por cima. Nao serve: esses clipes mandam no corpo, mesmo
    -- pedidos so para os bracos. O parado prega a pessoa no lugar, e o de andar leva ela embora: um operario ficou quatro minutos na praca.)
    -- So um tombo de verdade derruba. As que o jogo nao carrega assim (martelo, mangueira, ou na saida de um gesto) ficam presas por nos;
    -- quando o gesto seguinte traz a dele, a nossa sai.
    local OSSO = { JO("PH_R_Hand"), JO("PH_L_Hand") }
    local NO_JOGO = 5 -- GET_CARRIABLE_ENTITY_STATE: o jogo esta carregando (0 = no meio de um gesto, 3 = solta, ou presa por nos)
    local function tombou(h: any): boolean
        local ok, v = nat("PED::IS_PED_RAGDOLL", "h->b", h)
        return ok and v == true
    end
    local function prender(h: any, i: number, q: string): boolean
        local ok, k = nat("PED::GET_PED_BONE_INDEX", "h,u32->i32", h, OSSO[i])
        if not (ok and type(k) == "number" and k >= 0) then return false end
        nat("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", q, true, true)
        F.segurou = (F.segurou or 0) + 1
        return (nat("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", q, h, k, 0, 0, 0, 0, 0, 0, false, false, false, false, 2))
    end
    local function inteira(h: any): boolean -- de longe a pessoa vira um "resumo", sem nada na mao: nao quer dizer que caiu
        local ok, r = nat("ENTITY::DOES_ENTITY_HAVE_PHYSICS", "h->b", h)
        return not ok or r == true
    end
    local function aprender(m: any, agora: number) -- como o jogo carrega esta coisa. Fica na memoria: na hora da esquiva nao da tempo de esperar
        if agora < (m.pede or 0) or m.jeito == false then return end
        m.pede = agora + 0.25
        if m.jeito == nil then
            local certo, k = nat("ENTITY::_GET_CURRENT_OPTIMAL_CARRY_CONFIG", "h,i32->i32", m.q, 0)
            m.vezes = (m.vezes or 0) + 1
            if certo and type(k) == "number" and k ~= 0 then m.jeito = k % 2 ^ 32 elseif m.vezes >= 8 then m.jeito = false end
        end
        if not m.jeito then return end
        nat("TASK::_REQUEST_CARRIABLE_CONFIG", "u32,h->", m.jeito, m.q)
        local certo, veio = nat("TASK::_HAS_REQUESTED_CARRIABLE_CONFIG_LOADED", "u32,h->b", m.jeito, m.q)
        m.pronto = certo and veio == true
        if m.pronto then m.pede = agora + 8 end
    end
    local function estado(q: string): number?
        local ok, s = nat("ENTITY::GET_CARRIABLE_ENTITY_STATE", "h->u32", q)
        return if ok and type(s) == "number" then s else nil
    end
    local function devolver(h: any, m: any, agora: number) -- a nossa solta e, no mesmo quadro, o jogo pega
        nat("ENTITY::DETACH_ENTITY", "h,b,b->", m.q, true, true)
        nat("TASK::TASK_CARRIABLE", "h,u32,h,u32,i32->", m.q, m.jeito, h, 0, 0)
        m.minha, m.pedida, m.devolvida, m.nossa, m.tentou = nil, agora, agora, true, (m.tentou or 0) + 1
        F.devolveu = (F.devolveu or 0) + 1
    end
    local function da_para_devolver(h: any, c: any, m: any): boolean
        return m.do_jogo == true and m.pronto == true and (m.tentou or 0) < 5 and not c.gesto and not tirar[h] and inteira(h)
    end
    local function segurar(agora: number)
        for h, c in pairs(com) do
            if not c.pesada or surgindo[h] then continue end
            c.mao = c.mao or {}
            for i = 1, 2 do
                local m, q = c.mao[i], do_jogo(h, i)
                if q then
                    if m and m.minha and m.minha ~= q and existe(m.minha) then apagar({ m.minha }) end -- o gesto trouxe outra igual: a nossa sai no mesmo quadro
                    if not m or m.q ~= q then m = { q = q }; c.mao[i] = m end
                    m.minha, m.pedida, m.fora = nil, nil, nil
                    if m.tentou and agora - m.devolvida > 0.4 then m.tentou = nil end -- ficou na mao: deu certo. (So conta a que ele solta na hora; quem anda logo atras de outro se esquiva varias vezes seguidas)
                    aprender(m, agora)
                elseif not m then continue
                elseif m.minha and presa(m.minha) then
                    if agora >= (m.olha or 0) then
                        m.olha = agora + 0.1
                        aprender(m, agora)
                        if tombou(h) then nat("ENTITY::DETACH_ENTITY", "h,b,b->", m.minha, true, true); c.mao[i] = nil
                        elseif agora - m.desde > 1.05 and da_para_devolver(h, c, m) then devolver(h, m, agora) end
                    end
                elseif m.pedida and agora - m.pedida < 0.2 and existe(m.q) then continue -- ele pega em um quadro
                elseif not m.minha and presa(m.q) then -- passou para a outra mao, ou o jogo ainda esta trocando de lugar
                    m.fora = m.fora or agora
                    if agora - m.fora > 0.5 then c.mao[i] = nil end
                elseif (m.minha or not c.gesto) and existe(m.q) and not tombou(h) then -- (no meio de um gesto a coisa pode sair da mao de proposito)
                    if not m.minha then m.saiu = agora end
                    if m.minha and agora - m.saiu > 0.6 and da_para_devolver(h, c, m) then devolver(h, m, agora) -- soltou ate a nossa: a esquiva acabou agora
                    elseif prender(h, i, m.q) then
                        m.minha, m.pedida, m.desde = m.q, nil, agora
                        m.do_jogo = m.do_jogo or estado(m.q) == NO_JOGO -- (so depois de presa de novo na pessoa ele diz que era dele)
                    else c.mao[i] = nil end
                else c.mao[i] = nil end
            end
        end
    end
    local function esvaziar(h: any, ja: boolean?): number -- some com o que a pessoa tem na mao; devolve quanto tempo leva
        local c, l = com[h], maos(h)
        if c and c.pesada and c.x and #l == 0 and not surgindo[h] then table.insert(perdidas, { nome = c.nome, m = c.m, x = c.x, y = c.y, z = c.z - 0.9, t = o.agora() }) end -- caiu agora ha pouco e ninguem viu
        com[h], surgindo[h], tirar[h] = nil, nil, nil
        F.desistir_dela(h)
        if #l == 0 then return 0 end
        for _, q in ipairs(l) do nat("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", q, true, true) end
        if ja or not pessoa_vista(h) then apagar(l); return 0 end
        table.insert(sumindo, { l = l, t = o.agora() })
        return 0.45
    end

    -- a ferramenta que caiu ali
    local function no_chao(c: any): { string } -- as alcas valem por um instante: procura de novo a cada vez
        local l = {}
        for _, q in ipairs(if o.objetos then o.objetos(c.x, c.y, c.z, 3, 48) else {}) do
            if c.m[modelo(q)] then
                local ok, preso = nat("ENTITY::IS_ENTITY_ATTACHED", "h->b", q)
                if not (ok and preso == true) then table.insert(l, q) end
            end
        end
        if #l == 0 and o.do_modelo and o.as_cegas and o.as_cegas() then -- a lista falhou agora: pergunta pelo modelo (a ferramenta ficava largada na rua)
            for cod in pairs(c.m) do
                for _, q in ipairs((o.do_modelo("0x" .. string.sub(cod, 3), c.x, c.y, c.z, 3))) do
                    local ok, preso = nat("ENTITY::IS_ENTITY_ATTACHED", "h->b", q)
                    if not (ok and preso == true) then table.insert(l, q) end
                end
            end
        end
        return l
    end

    local function derrubada(h: any, c: any): boolean
        local x, y, z = onde(h)
        if c.x then x, y, z = c.x, c.y, c.z end -- onde ela estava na ultima vez que foi vista na mao
        if not x then return false end
        com[h] = nil
        local u = usa[h]
        if u and u.g then usa[h] = nil end
        caiu[h] = { nome = c.nome, m = c.m, x = x, y = y, z = z - 0.9, t = o.agora() }
        log(string.format("a ferramenta caiu da mao: %s em %.1f %.1f", c.chave, x, y))
        return true
    end
    local function caiu_agora(h: any, c: any): boolean return c.pesada and c.x and not surgindo[h] and #maos(h) == 0 and inteira(h) end

    -- ---------------------------------------------------------------- as coisas que vem com o ponto
    local function coisas(pt: any): { string }
        local l = {}
        if pt.g.n == 0 or not o.objetos then return l end
        for _, q in ipairs(o.objetos(pt.x, pt.y, pt.z + 0.5, 2.1, 48)) do
            if pt.g.vem[modelo(q)] then table.insert(l, q) end
        end
        if onde(pt.h) then -- quem ja saiu andando com a placa do ponto na mao: ela tambem some aos poucos
            for _, q in ipairs(maos(pt.h)) do if pt.g.vem[modelo(q)] and not table.find(l, q) then table.insert(l, q) end end
        end
        return l
    end
    local function a_mostra(pt: any): boolean -- o ponto, ou a pessoa que saiu dele com a coisa na mao
        if visto(pt.x, pt.y, pt.z) then return true end
        local x, y, z = onde(pt.h)
        return x ~= nil and pt.g.n > 0 and visto(x, y, z - 1)
    end
    local function acabar(pt: any) -- apaga o ponto; as coisas dele somem junto
        for i, q in ipairs(pontos) do if q == pt then table.remove(pontos, i); break end end
        if P then P.apagar(pt.p) end
    end
    local function largar(pt: any) if pt.etapa ~= "some" and pt.etapa ~= "largado" then pt.etapa, pt.t = "largado", o.agora() end end
    local function sumir(pt: any): number
        if pt.etapa == "some" then return max(0, 0.8 - (o.agora() - pt.t)) end
        local na_mao = pt.g.n == 0 and onde(pt.h) ~= nil and #maos(pt.h) > 0 -- o martelo e a furadeira pertencem ao ponto: apagar agora sumiria com o que ela segura
        if na_mao and com[pt.h] then largar(pt); return 0 end -- fica ate ela guardar a ferramenta
        if not na_mao and (pt.g.n == 0 or not a_mostra(pt)) then acabar(pt); return 0 end
        pt.etapa, pt.t = "some", o.agora()
        return 0.8
    end
    local function novo_ponto(h: any, nome: string, x: number, y: number, z: number, r: number): any
        local p = if P then P.criar(h, nome, x, y, z, r) else nil
        if not p then return nil end
        local pt = { p = p, h = h, nome = nome, g = PONTO[nome], x = x, y = y, z = z, etapa = "nasce", t = o.agora() }
        table.insert(pontos, pt)
        return pt
    end
    local function meu_ponto(h: any, nome: string): any -- um ponto desta pessoa, deste gesto, bem aqui
        local x, y = onde(h)
        if not x then return nil end
        for _, pt in ipairs(pontos) do
            if pt.h == h and pt.nome == nome and pt.etapa ~= "some" and (pt.x - x) ^ 2 + (pt.y - y) ^ 2 < 5 then return pt end
        end
        return nil
    end

    -- ---------------------------------------------------------------- comecar um gesto
    local function comecar(h: any, nome: string, seg: number): boolean
        local agora = o.agora()
        local g, p = MAO[nome], PONTO[nome]
        if not g and not p then return puro(h, nome, seg) end
        if (falhou[nome] or 0) >= 2 then return puro(h, if g then g.sem else p.sem, seg) end -- o jogo nao entrega: nem tenta
        local u: any = { nome = nome, g = g, t = agora, ate = if seg < 0 then math.huge else agora + seg, prox = agora + 0.2, novo = com[h] == nil, antes = {} }
        if g and u.novo then for _, q in ipairs(maos(h)) do u.antes[modelo(q)] = true end end
        if com[h] then com[h].gesto = true end
        if p then
            local pt = meu_ponto(h, nome)
            for i = #pontos, 1, -1 do local q = pontos[i]; if q ~= pt and q.h == h and q.nome == nome then sumir(q) end end -- preparado longe daqui: nao serve mais
            if not pt then
                local x, y, z = onde(h)
                local ok, r = nat("ENTITY::GET_ENTITY_HEADING", "h->f32", h)
                if not x then return false end
                if p.n > 0 and o.cego and o.cego() and visto(x, y, z - 1) then usa[h] = { nome = nome, espera = agora + 0.3, ate = u.ate, t = agora }; return true end -- sem enxergar os objetos agora (dura 1 s), a coisa surgiria de uma vez na sua frente
                pt = novo_ponto(h, nome, x, y, (if o.chao then o.chao(x, y, z + 0.4) else nil) or z - 1, if ok and type(r) == "number" then r else 0)
            elseif pt.etapa == "largado" then pt.etapa = "fica" end
            if not pt then falhou[nome] = (falhou[nome] or 0) + 1; return puro(h, if g then g.sem else p.sem, seg) end
            u.pt = pt
            usa[h] = u
            return P.usar(h, pt.p, seg)
        end
        usa[h] = u
        return puro(h, nome, seg)
    end
    function F.cenario(h: any, nome: string, seg: number): boolean
        local agora = o.agora()
        local g = MAO[nome]
        F.esquecer(h)
        tirar[h] = nil
        for _, pt in ipairs(pontos) do if pt.h == h and pt.nome ~= nome then largar(pt) end end -- coisa preparada para outro gesto
        local c = com[h]
        if c and caiu_agora(h, c) then -- caiu no caminho, ha menos de um segundo
            if F.apanha and derrubada(h, c) then return true end -- a equipe manda buscar antes de comecar
            esvaziar(h) -- os outros pegam uma nova; a caida some quando voce nao estiver olhando
            c = nil
        end
        if c and not (g and g.chave == c.chave) then
            local espera = esvaziar(h)
            if espera > 0 then
                usa[h] = { nome = nome, espera = agora + espera, ate = if seg < 0 then math.huge else agora + seg, t = agora }
                return true
            end
        end
        return comecar(h, nome, seg)
    end
    -- outra ordem para a pessoa: o que ela tem na mao vai junto; o que veio com o ponto fica no chao
    function F.esquecer(h: any)
        local u = usa[h]
        if com[h] then com[h].gesto = nil end -- acabou o gesto: daqui em diante ela so carrega
        if not u then return end
        usa[h] = nil
        if u.pt then largar(u.pt) end
    end
    function F.guardar(h: any): number
        F.esquecer(h)
        local s = if com[h] then esvaziar(h) else 0
        for i = #pontos, 1, -1 do if pontos[i].h == h then s = max(s, sumir(pontos[i])) end end
        return s
    end
    -- as duas maos livres para carregar: sai o que esta nelas, ate o copo ou o celular que veio de uma pose de espera do jogo.
    -- O que ja foi preparado para o proximo gesto continua la
    function F.maos_livres(h: any): number
        F.esquecer(h)
        return if com[h] or #maos(h) > 0 then esvaziar(h) else 0
    end
    function F.adiar(h: any) -- parou no caminho: o que estava preparado la na frente some quando voce nao estiver olhando, e volta quando ela retomar
        for _, pt in ipairs(pontos) do if pt.h == h and not (usa[h] and usa[h].pt == pt) then largar(pt) end end
    end
    function F.sumiu(h: any, ja: boolean?)
        usa[h] = nil
        F.desistir_dela(h)
        if com[h] then esvaziar(h, ja) end
        for i = #pontos, 1, -1 do
            local pt = pontos[i]
            if pt.h == h then if ja then acabar(pt) else sumir(pt) end end
        end
    end
    function F.limpar()
        for h in pairs(table.clone(com)) do esvaziar(h, true) end
        for h in pairs(table.clone(caiu)) do F.desistir_dela(h) end
        for _, c in ipairs(perdidas) do
            local l = no_chao(c)
            for _, q in ipairs(l) do nat("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", q, true, true) end
            apagar(l)
        end
        for _, s in ipairs(sumindo) do apagar(s.l) end
        for i = #pontos, 1, -1 do acabar(pontos[i]) end
        table.clear(usa); table.clear(sumindo); table.clear(surgindo); table.clear(tirar); table.clear(perdidas)
    end

    -- ---------------------------------------------------------------- a ferramenta que caiu
    function F.caiu(h: any): (number?, number, number)
        local c = caiu[h]
        if not c then return nil, 0, 0 end
        local q = no_chao(c)[1]
        if q then
            local x, y, z = onde(q)
            if x then c.x, c.y, c.z = x, y, z; return x, y, z end
        end
        caiu[h] = nil -- nao esta mais ali
        return nil, 0, 0
    end
    function F.tombo(h: any) -- levou um tombo e se levantou: a ferramenta pesada que nao esta mais na mao ficou ali no chao
        local c = com[h]
        if F.apanha and c and caiu_agora(h, c) then derrubada(h, c) end
    end
    function F.apanhar(h: any)
        local c = caiu[h]
        caiu[h] = nil
        if not c then return end
        local l = no_chao(c)
        for _, q in ipairs(l) do nat("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", q, true, true) end
        apagar(l)
        F.pegar(h, c.nome)
    end
    function F.desistir_dela(h: any)
        local c = caiu[h]
        caiu[h] = nil
        if c then c.t = o.agora(); table.insert(perdidas, c) end
    end
    local function conferir_maos(agora: number) -- a ferramenta pesada ainda esta na mao? (tres olhadas, para nao confundir com um gesto)
        for h, c in pairs(com) do
            if c.pesada and c.m and agora - c.t > 2 and not tirar[h] and not surgindo[h] then
                if #maos(h) > 0 then
                    c.falta = nil
                    c.x, c.y, c.z = onde(h)
                elseif inteira(h) then
                    c.falta = (c.falta or 0) + 1
                    if c.falta >= 3 then if F.apanha then derrubada(h, c) else esvaziar(h) end end
                end
            end
        end
        for i = #perdidas, 1, -1 do
            local c = perdidas[i]
            if agora - c.t > 150 or not visto(c.x, c.y, c.z) then
                table.remove(perdidas, i)
                local l = no_chao(c)
                for _, q in ipairs(l) do nat("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", q, true, true) end
                if #l > 0 and visto(c.x, c.y, c.z) then table.insert(sumindo, { l = l, t = agora }) else apagar(l) end
            end
        end
    end

    -- ---------------------------------------------------------------- para as equipes
    function F.quer(nome: string?): string?
        local g = if nome then MAO[nome] else nil
        return if g and g.pesada and (falhou[g.chave] or 0) < 2 and (falhou[nome :: string] or 0) < 2 then g.chave else nil
    end
    function F.tem(h: any): (string?, boolean)
        local c = com[h]
        if c then return c.chave, c.pesada end
        return nil, false
    end
    function F.pegar(h: any, nome: string)
        local g = MAO[nome]
        F.esquecer(h)
        if not g then return end
        if com[h] then esvaziar(h, true) end
        local u: any = { nome = nome, g = g, t = o.agora(), ate = o.agora() + 9, prox = o.agora() + 0.2, novo = true, so_pegar = true, antes = {} }
        for _, q in ipairs(maos(h)) do u.antes[modelo(q)] = true end
        puro(h, nome, 9)
        usa[h] = u
    end
    local function meu_largado(h: any): (any, any)
        for _, pt in ipairs(pontos) do
            if pt.h == h and pt.etapa == "largado" and pt.g.n > 0 then
                local x, y = onde(h)
                local melhor, md = nil, 9.0
                for _, q in ipairs(coisas(pt)) do -- a que ficou mais perto dela
                    local qx, qy = onde(q)
                    local d = if qx and x then (qx - x) ^ 2 + (qy - y) ^ 2 else 1e9
                    if d < md then melhor, md = q, d end
                end
                if melhor then return pt, melhor end
            end
        end
        return nil, nil
    end
    function F.largou(h: any): (number?, number, number)
        local _, q = meu_largado(h)
        if not q then return nil, 0, 0 end
        return onde(q)
    end
    function F.recolher(h: any)
        for _, pt in ipairs(pontos) do
            if pt.h == h and pt.etapa == "largado" and pt.g.n > 0 then pt.etapa, pt.t = "some", o.agora() - 0.45 end -- some depressa, na mao de quem se abaixou
        end
    end
    function F.tirar(h: any, depois: number)
        local c = com[h]
        if not c then return end
        if F.apanha and caiu_agora(h, c) and derrubada(h, c) then return end -- ia guardar, mas ela ficou para tras
        tirar[h] = o.agora() + depois
    end
    function F.preparar(h: any, nome: string?, x: number, y: number, z: number, r: number)
        local p, ja = if nome then PONTO[nome] else nil, false
        for _, pt in ipairs(pontos) do
            if pt.h ~= h then continue end
            if p and p.n > 0 and pt.nome == nome and pt.etapa ~= "some" and (pt.x - x) ^ 2 + (pt.y - y) ^ 2 < 0.2 then -- ja estava la: parou no caminho para levantar um cone, e agora continua
                ja = true
                if pt.etapa == "largado" then pt.etapa = "fica" end
            elseif not usa[h] then largar(pt) end
        end
        if ja then return end
        if not p or p.n == 0 or (falhou[nome :: string] or 0) >= 2 or visto(x, y, z) then return end
        novo_ponto(h, nome :: string, x, y, (if o.chao then o.chao(x, y, z + 1.2) else nil) or z, r) -- as coisas chegam uns segundos depois; se voce ja estiver olhando, aparecem aos poucos
    end

    -- ---------------------------------------------------------------- todo quadro
    local prox_faxina, prox_maos = 0.0, 0.0
    local function desistir(h: any, u: any, porque: string) -- o jogo nao entregou: um gesto parecido, sem a ferramenta
        usa[h] = nil
        falhou[u.nome] = (falhou[u.nome] or 0) + 1
        if falhou[u.nome] <= 2 then log(string.format("gesto %s: %s", u.nome, porque)) end
        if u.pt then sumir(u.pt) end
        if com[h] then esvaziar(h, true) end
        if not u.so_pegar then puro(h, (u.g or PONTO[u.nome]).sem, if u.ate == math.huge then -1 else max(4, u.ate - o.agora())) end
    end
    -- a placa (ou a esmerilhadeira) ficou no chao e a pessoa de bracos cruzados ao lado? recomeca debaixo dos pes dela
    local function visita(h: any, u: any): boolean -- true = ainda nao sei
        for _, q in ipairs(maos(h)) do if u.pt.g.vem[modelo(q)] then u.na_mao = true; return false end end
        u.vazia = (u.vazia or 0) + 1
        if u.vazia < 3 then return true end
        if u.refez or #coisas(u.pt) == 0 then desistir(h, u, "a coisa do ponto nao foi para a mao"); return true end
        local x, y = onde(h)
        if not x then return false end
        log(string.format("gesto %s: nao chegou ao ponto, recomeca onde esta (a %.1f m)", u.nome, math.sqrt((u.pt.x - x) ^ 2 + (u.pt.y - y) ^ 2)))
        local agora = o.agora()
        usa[h] = { nome = u.nome, espera = agora + sumir(u.pt) + 0.1, ate = u.ate, t = agora, refez = true } -- primeiro some o que ficou la; depois nasce outro aqui
        return true
    end
    local function cuidar_gestos(agora: number)
        for h, u in pairs(usa) do
            if u.espera then -- a outra ferramenta ja foi guardada: comeca agora
                if agora >= u.espera then
                    comecar(h, u.nome, if u.ate == math.huge then -1 else max(if u.refez then 14 else 2, u.ate - agora))
                    if usa[h] == u then usa[h] = nil elseif u.refez and usa[h] then usa[h].refez = true end
                end
            elseif agora >= u.prox then
                local t = agora - u.t
                if agora > u.ate + 1.5 then
                    usa[h] = nil
                    if u.pt then largar(u.pt) end
                elseif u.g and not u.achou then
                    local l = novas(h, u.antes)
                    if #l > 0 then
                        u.achou = true
                        local ja = com[h] or {}
                        com[h] = { chave = u.g.chave, pesada = u.g.pesada, nome = u.nome, m = {}, t = agora, mao = ja.mao, gesto = not u.so_pegar }
                        for _, q in ipairs(l) do com[h].m[modelo(q)] = true end
                        if u.novo and pessoa_vista(h) then surgindo[h] = { t = agora, antes = u.antes }; tom(l, 0) end
                        u.prox = u.t + (if u.pt then 10 else 7.5)
                    elseif u.g.tarde then
                        if t > 14 then usa[h] = nil else u.prox = agora + 0.3 end
                    elseif t > (if u.pt then 8 else 4) then desistir(h, u, "a ferramenta nao apareceu na mao") end
                elseif not u.g and t < (if u.pt and u.pt.g.pega then 8.4 else 9.5) then u.prox = u.t + (if u.pt and u.pt.g.pega then 8.5 else 10)
                elseif u.pt and u.pt.g.pega and not u.na_mao and visita(h, u) then u.prox = agora + 1.5 -- olha de novo antes de decidir
                elseif u.so_pegar or trabalhando(h) then u.prox = if u.pt then u.ate + 1.6 else math.huge
                    if not u.pt then usa[h] = nil end
                elseif u.duvida then desistir(h, u, "nao saiu do lugar")
                else u.duvida, u.prox = true, agora + 1.5 end
            end
        end
    end
    function F.cuidar()
        local agora = o.agora()
        if next(usa) ~= nil then cuidar_gestos(agora) end
        if next(com) ~= nil then segurar(agora) end
        if agora > prox_maos then prox_maos = agora + 0.5; conferir_maos(agora) end
        for h, em in pairs(tirar) do if agora >= em then esvaziar(h) end end
        for h, s in pairs(surgindo) do
            local k = (agora - s.t) / 0.3
            tom(novas(h, s.antes), k)
            if k >= 1 then surgindo[h] = nil end
        end
        for i = #sumindo, 1, -1 do
            local s = sumindo[i]
            local k = 1 - (agora - s.t) / 0.4
            if k <= 0 then table.remove(sumindo, i); apagar(s.l) else tom(s.l, k) end
        end
        for i = #pontos, 1, -1 do
            local pt = pontos[i]
            local t = agora - pt.t
            if pt.etapa == "nasce" then
                local l = coisas(pt)
                if #l > 0 then
                    if pt.achou == nil then pt.achou = if visto(pt.x, pt.y, pt.z) then agora else -1e9 end
                    local k = (agora - pt.achou) / 0.7
                    if k < 1 or pt.achou > 0 then tom(l, k) end
                    if k >= 1 then pt.etapa = "fica" end
                elseif t > 3 or pt.g.n == 0 then pt.etapa = "fica" end
            elseif pt.etapa == "largado" then -- a pessoa termina de levantar e segue; o resto espera voce olhar para outro lado
                if t > 5 and agora > (pt.prox or 0) and not (pt.g.n == 0 and com[pt.h] and t < 120) then -- o martelo na mao dela e deste ponto: apagar agora sumiria com ele
                    pt.prox = agora + 0.3
                    if t > 45 or pt.g.n == 0 or not visto(pt.x, pt.y, pt.z) then sumir(pt) end
                end
            elseif pt.etapa == "some" then
                pt.some_em = pt.some_em or agora
                if o.cego and o.cego() and pt.g.n > 0 and agora - pt.some_em < 5 then pt.t = agora - (pt.foi or 0) -- sem enxergar os objetos agora (dura 1 s): espera, em vez de sumir com ela de uma vez
                else
                    pt.foi = t
                    if t >= 0.8 then acabar(pt) else tom(coisas(pt), 1 - t / 0.8) end
                end
            end
        end
        if agora > prox_faxina then -- quem sumiu sem avisar nao deixa nada para tras
            prox_faxina = agora + 4
            for h, c in pairs(com) do
                if not onde(h) then
                    for _, m in pairs(c.mao or {}) do if (m.minha or m.nossa) and existe(m.q) then apagar({ m.q }) end end
                    com[h] = nil
                end
            end
            for h in pairs(usa) do if not onde(h) then usa[h] = nil end end
            for h in pairs(caiu) do if not onde(h) then F.desistir_dela(h) end end
            for _, pt in ipairs(table.clone(pontos)) do if not onde(pt.h) then sumir(pt) end end
        end
    end
    return F
end
