-- Leonida Viva: equipes de servico (24/12/2026). Usada pelo socorro, pelo guincho, pela limpeza, pelos bombeiros do mato e
-- por quem trabalha na rua.
-- Um comboio de verdade: os carros nascem longe da sua vista, vem dirigindo pela rua, encostam em fila no meio-fio, a equipe
-- desce, cada um faz as suas tarefas andando ate o lugar certo, e no fim todos sobem e vao embora.
-- Cada carro vem na versao certa do jogo (lixo com compactador, furgao do correio, guincho...). Ferramenta pesada sai de la:
-- a pessoa busca na traseira, anda com ela na mao, trabalha com a mesma e devolve antes de trocar ou de ir embora.
-- Cone, cavalete e placa tambem: viajam no carro, alguem abre a tampa ou as portas de tras, cada um pega o seu, leva na mao, poe no
-- lugar, e no fim recolhe e guarda (25/12/2026). Se o jogo nao entregar os gestos, eles sao postos e tirados de joelhos.
-- Quem usa diz o que cada pessoa faz (o.escolher) e o que acontece quando ela termina (o.terminar).
-- Buzina e carro passando perto nao assustam quem esta trabalhando (a pessoa largaria a ferramenta no chao). Se houver tiro ou
-- explosao por perto, arma apontada, missao ou se alguem se ferir, a equipe vai embora e nada fica preso no mapa.
return function(B: any, seguro: any)
    local nat, sim, eu, dist, log = B.nat, B.sim, B.eu, B.dist, B.log
    local rand, abs = math.random, math.abs
    local sin, cos, min, max = math.sin, math.cos, math.min, math.max
    local R = require("leonida_rua")(B)
    local C = require("leonida_carga")(B, seguro)
    local E = require("leonida_estribo")(B)
    local Q: any = { obra = nil, R = R, C = C, E = E }
    local F = B.F
    if F then F.apanha = true end -- na equipe, quem derruba a ferramenta volta para apanhar
    Q.PARADO = { "stand_drink", "stand_cellphone", "stand_armscrossed", "stand_wait" }
    -- versoes prontas do jogo para os carros de servico (codigos do catalogo do VISE, MIT; vistas na tela uma a uma em 24/12/2026)
    local VIATURA: { [string]: { any } } = {
        lixo = { { "mb210", 0xFE936CAD }, { "mb210", 0xF1EA47C9 } }, -- azul, com compactador
        obra = { { "mb210", 0x5E34109D } }, -- branco da prefeitura, com armarios de ferramenta
        entulho = { { "mb210", 0x902A296F }, { "biff", 0x7F7ECE5C } }, -- cacamba
        energia = { { "burrito", 0x0391A4CD }, { "burrito", 0xED2B7801 }, { "rumpo", 0x7932635E } }, -- eletricistas, com escada
        rede = { { "tiptruck", 0xCBF469E1 }, { "tiptruck", 0xD9248445 } }, -- caminhao com cesto
        correio = { { "boxville", 0x60D7649E } },
        entrega = { { "boxville", 0x596F028B }, { "boxville", 0x596F028B }, { "boxville", 0x63FF6AD6 } },
        mudanca = { { "boxville", 0x0978E07C } }, -- branco e liso, ja com caixas la no fundo (os caminhoes bau nao tem porta de tras que abra)
        guincho = { { "towtruck", 0xC9BD063C }, { "towtruck", 0xA2B88B4D }, { "towtruck", 0x0BC580F5 }, { "towtruck", 0x61F6022A }, { "towtruck", 0xACB622E5 }, { "towtruck", 0x938581E5 } },
        jardim = { { "bison1800", 0xDB6C1337 } }, -- picape com sacos de terra
        vistoria = { { "burrito", 0xD7560EC7 }, { "burrito", 0xFD7B63C9 } },
        bichos = { { "mule", 0x4DF79B91 } },
        tv = { { "speedo", 0x3A2CF591 } }, -- branco e liso (as versoes do catalogo com letreiro sao de encanador, de cerveja e de brinquedo)
    }
    Q.VIATURA = VIATURA
    -- um carro do comboio, ja na versao certa: Q.viatura("lixo", { "gari", "gari" }, { portas = true })
    function Q.viatura(uso: string, papeis: { string }, extra: any?): any
        local l = VIATURA[uso]
        local v = l[rand(1, #l)]
        local c: any = { v[1], papeis, versao = v[2] }
        for k, x in pairs(extra or {}) do c[k] = x end
        return c
    end

    function Q.um(l: { any }): any return l[rand(1, #l)] end
    Q.rumo_de = R.rumo_de
    function Q.ultima_fala() return Q.falou or -1e9 end
    -- fala curta na legenda, so se voce estiver perto para ouvir
    function Q.dizer(h: any, pt: string, en: string, alcance: number?)
        local x, y = B.onde(h)
        if not x or dist(x, y, eu.x, eu.y) > (alcance or 18) or B.agora < Q.ultima_fala() + 3.5 then return end
        Q.falou = B.agora
        pcall(vise.subtitle.show, B.T(pt, en), 3000)
    end
    local function sirene(g: any, como: string?) -- "correndo" = luz e som; "parado" = so a luz; nil = tudo apagado
        if not g.h then return end
        if g.sirene then
            nat("VEHICLE::SET_VEHICLE_HAS_MUTED_SIRENS", "h,b->", g.h, como ~= "correndo")
            nat("VEHICLE::SET_VEHICLE_SIREN", "h,b->", g.h, como ~= nil)
        else
            local pisca = como == "parado"
            nat("VEHICLE::_SET_VEHICLE_SPECIAL_LIGHTS", "h,b->", g.h, pisca)
            nat("VEHICLE::SET_VEHICLE_INDICATOR_LIGHTS", "h,i32,b->", g.h, 0, pisca)
        end
    end
    -- a traseira de cada carro, medida no jogo em 25/12/2026, em metros a partir do fim da caixa do modelo (negativo = para tras):
    -- portas = as da carga (neste jogo 0 e 1 sao do lado esquerdo, 2 e 3 do direito, 4 e o capo e 5 a tampa de tras); para = ate onde
    -- vai o para-choque; borda = onde comeca o assoalho; piso = altura dele; cones = { distancia entre eles, onde fica a ponta (ou o meio), em pe? };
    -- sobe = quanto o fundo da caixa do modelo fica abaixo do chao, com o carro parado
    local FURGAO = { portas = { 1, 3 }, para = 0.0, borda = 0.1, piso = 0.66, sobe = 0.03, cones = { 0.42, 0.46, true } }
    local FUNDO: { [string]: any } = {
        mb210 = { portas = { 5 }, para = -0.45, borda = -0.15, piso = 1.16, sobe = 0.1, cones = { 0.5, -0.07 } }, -- a tampa fechada fica em -0,17 e, aberta, encosta no degrau
        tiptruck = { portas = {}, para = -0.09, borda = -0.09, piso = 1.26, sobe = 0.08, cones = { 0.97, -0.05, lados = true } }, -- no meio fica a base do braco que levanta o cesto
        burrito = FURGAO,
        rumpo = { portas = { 1, 3 }, para = 0.0, borda = 0.1, piso = 0.67, sobe = 0.11, cones = { 0.42, 0.46, true } },
        speedo = { portas = { 1, 3 }, para = 0.05, borda = 0.2, piso = 0.72, sobe = 0.04, cones = { 0.42, 0.55, true } },
        boxville = { portas = { 1, 3 }, para = 0.2, borda = 0.37, piso = 0.64, sobe = 0 }, -- tem um degrau a 0,35 m do chao antes da porta
        bison1800 = { portas = { 5 }, para = -0.42, borda = -0.42, piso = 0.88 },
        ambulance = { portas = { 1, 3 }, para = 0.0, borda = 0.3, piso = 0.8 },
    }
    FUNDO[tostring(0x902A296F)] = { portas = {}, para = -0.4, borda = 0, piso = 1.2 } -- chassi de cacamba: nao tem onde levar cone
    FUNDO[tostring(0xFE936CAD)] = { portas = {}, para = -1.89, borda = -1.4, piso = 0.9, cauda = 1.89 } -- compactador de lixo: a boca dele vai 1,9 m alem da caixa do modelo
    FUNDO[tostring(0xF1EA47C9)] = FUNDO[tostring(0xFE936CAD)]
    local SEM_FUNDO = { portas = {}, para = 0.0, borda = 0.0, piso = 0.8 }
    local function fundo_de(g: any): any return (g.versao and FUNDO[tostring(g.versao)]) or FUNDO[g.modelo] or SEM_FUNDO end
    function Q.traseira(g: any): number local m = B.medidas(g.modelo); return if m then m.y0 else -3 end
    -- onde se fica em pe para mexer na carga (metros para tras do meio do carro), a beirada e a altura do assoalho
    function Q.fundo(g: any): (number, number, number)
        local f, y0 = fundo_de(g), Q.traseira(g)
        return y0 + f.para, y0 + f.borda, f.piso
    end
    function Q.assoalho(g: any): number -- altura do assoalho vista do meio do carro (para prender coisas nele)
        local f, m = fundo_de(g), B.medidas(g.modelo)
        return (if m then m.z0 else -0.9) + f.piso + (f.sobe or 0.05)
    end
    function Q.beirada(g: any, lado: number): any -- a beirada da carga no mundo: a coisa passa por cima dela ao sair e ao entrar
        local _, borda, piso = Q.fundo(g)
        local x, y, z = Q.do_carro(g, lado, borda)
        local r = R.rumo_de(g.h)
        return { x = x, y = y, z = (B.chao(x, y, z + 0.6) or z - 0.9) + piso, nx = -sin(r), ny = cos(r) }
    end
    function Q.portas(g: any, abrir: boolean) -- portas da carga: furgao e ambulancia abrem as duas de tras; caminhao e picape, a tampa
        if not g.h or not B.existe(g.h) or (g.abriu ~= nil) == abrir then return end
        g.abriu = if abrir then B.agora else nil
        for _, n in ipairs(fundo_de(g).portas) do
            local ok, tem = nat("VEHICLE::_DOES_VEHICLE_HAVE_DOOR", "h,i32->b", g.h, n)
            if ok and tem == false then continue end
            if abrir then nat("VEHICLE::SET_VEHICLE_DOOR_OPEN", "h,i32,b,b->", g.h, n, false, false)
            else nat("VEHICLE::SET_VEHICLE_DOOR_SHUT", "h,i32,b->", g.h, n, false) end
        end
    end
    function Q.aberto(g: any): boolean return #fundo_de(g).portas == 0 or (g.abriu ~= nil and B.agora - g.abriu > 0.7) end -- ja da para por a mao la dentro?
    -- ponto visto do carro da equipe: lado (direita = +) e frente (tras = -), em metros
    function Q.do_carro(g: any, lado: number, frente: number): (number, number, number)
        local x, y, z = B.onde(g.h)
        local r = R.rumo_de(g.h)
        return (x or 0) + cos(r) * lado - sin(r) * frente, y + sin(r) * lado + cos(r) * frente, z
    end
    local function no_banco(g: any, banco: number): any -- quem esta neste banco (nil = vazio)
        local ok, p = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", g.h, banco)
        return if ok and B.valido(p) then p else nil
    end
    local function sentar(g: any, w: any)
        if w.estribo then E.viajar(w.h, g.h, w.estribo, g.modelo) else nat("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", w.h, g.h, w.assento) end
    end
    local function de_fora(g: any, w: any): boolean -- ainda nao entrou no carro (ou nao subiu no estribo)
        if w.a_pe or not B.existe(w.h) then return false end
        if w.estribo then return not E.em_cima(w.h) end
        return no_banco(g, w.assento) == nil
    end
    local function pela_rua(w: any): boolean return if w.estribo then w.estribo < 0 else w.assento == -1 or w.assento == 1 end -- a porta dele (ou o estribo) fica do lado dos carros
    local function entrar(g: any, w: any, v: number)
        w.deixa_passar = if pela_rua(w) and R.ocupado() and #g.leva == 0 then v else nil -- um carro esta passando daquele lado agora: espera ele ir, como qualquer um (a bancada mostrou um gari na frente dele em 25/12/2026)
        if w.deixa_passar then return end
        if w.estribo then E.voltar(w.h, g.h, w.estribo, g.modelo, v) else nat("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", w.h, g.h, 20000, w.assento, v, 0) end
    end
    -- calma: a pessoa nao larga o servico (nem a ferramenta) por causa de buzina, freada ou carro parado do lado
    local function calma(w: any, sim_ou_nao: boolean)
        if w.calma == sim_ou_nao or not B.existe(w.h) then return end
        w.calma = sim_ou_nao
        nat("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", w.h, sim_ou_nao)
        if not sim_ou_nao and (w.provas or 0) ~= 0 then w.provas = 0; nat("ENTITY::SET_ENTITY_PROOFS", "h,i32,b->", w.h, 0, false) end
    end
    -- o transito do jogo atropela quem trabalha na rua (visto em 27/12/2026: um bombeiro morreu e a equipe foi embora): batida de carro derruba, mas nao fere (8).
    -- Com voce ao volante por perto a protecao sai: a batida do seu carro conta
    local function proteger(w: any, x: number, y: number)
        local quer = (w.roupa_de_fogo and 6 or 0) + (if eu.carro and dist(x, y, eu.x, eu.y) < 45 then 0 else 8)
        if w.provas ~= quer then w.provas = quer; nat("ENTITY::SET_ENTITY_PROOFS", "h,i32,b->", w.h, quer, false) end
    end
    local function com_motorista(carro: any): boolean -- tem alguem (que nao seja voce) guiando?
        local ok, m = nat("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", carro, -1)
        return ok and B.valido(m) and m ~= eu.jog and B.inteira(m)
    end
    local function ir_embora(g: any)
        if g.h and g.gente[1] and B.existe(g.gente[1].h) then R.embora(g.gente[1].h, g.h) end
    end
    -- o = { tipo, x, y, z, comboio = { { modelo, { papeis }, sirene?, portas?, versao?, bancos? (o assento de cada um), fica? (o motorista espera ao volante),
    --       estribo? (o 2o e o 3o viajam em pe atras, um de cada lado: caminhao de lixo) } }, roupa = { papel = { modelos } },
    --       escolher(o, g, w) -> tarefa, "espera", "vez" (tem gente mexendo na carga) ou nil (acabou), terminar?(o, g, w, t, falhou), acabou?(o, certo), ao_criar?(o, g, x, y, z, rumo), ao_parar?(o, g), (numa tarefa: leva = { h, tipo, minha = true } = o que vai na mao; se cair, a pessoa volta e pega)
    --       antes_de_ir?(o, g), fim_do_grupo?(o, g), segurar?(o, g), cones?, fixos? = { nome = { modelo, x, y, z, r, raio } } (barreiras),
    --       placa? = { modelo, lugar(g) -> x, y, z, rumo }, grupo_cones? (qual carro traz os cones), teto?, longe_da_rua?, recuo?, avanco?, rumo?, vel?, fica_dentro?,
    --       colado? (o carro nao pode parar longe do servico), solto? (acidente, incendio: para ate na esquina), estaciona? (encosta no meio-fio, na faixa de estacionamento se houver lugar), passa? (o servico demora: so onde o transito consegue passar do lado; numero = metros que ele ocupa a frente do carro), desce? = { x, y } (para onde o gari vai ao descer do estribo),
    --       a_pe? = { papel, lugar(metros adiante) -> x, y, z, rumo; cen } (quem ja esta no local quando o carro chega, e no fim vai embora a pe) }
    -- recuo: metros antes do servico; avanco: metros depois dele (guincho, com a traseira virada para o carro); folga: distancia do carro da frente
    function Q.comecar(o: any): boolean
        if Q.obra or not seguro.pode("equipe") or B.cego() then return false end
        local rx, ry, rz = B.estrada(o.x, o.y, o.z)
        if not rx or dist(rx, ry, o.x, o.y) > (o.longe_da_rua or 75) or abs(rz - o.z) > 14 then return false end
        if o.servico and R.acidente(o.x, o.y, o.z, 70) then return false end -- (visto em 27/12/2026: os eletricistas pararam atravessados ao lado de um carro em chamas e a avenida nao abriu mais)
        o.duas_maos = not o.servico and (o.solto == true or (o.comboio ~= nil and o.comboio[1] ~= nil and o.comboio[1].sirene == true)) -- acidente e socorro: vem pela mao que estiver livre
        if o.duas_maos and not o.rumo then o.rumo = R.lado_livre(o.x, o.y, o.z, o.evita) end
        o.grupos, o.lista_cones, o.desde, o.longe = {}, {}, B.agora, 0
        local antes: any = nil
        for i, c in ipairs(o.comboio) do
            local f = (c.versao and FUNDO[tostring(c.versao)]) or FUNDO[c[1]] or SEM_FUNDO
            local vo = { cauda = f.cauda, solto = o.solto == true or c.sirene == true, colado = o.colado == true or i > 1, estaciona = o.estaciona == true and i == 1, passa = if i == 1 then o.passa else nil, atras = if (o.cones or 0) > 0 and i == #o.comboio then 3.4 + (o.cones - 1) * 2.5 else 0 }
            vo.a_pe_ate = o.a_pe_ate
            if o.serve_dali and i == 1 then vo.serve_dali = function(x: number, y: number, r: number): boolean return o.serve_dali(o, x, y, r) end end
            local vaga: any
            if antes == nil then
                local ali = if o.recuo or o.avanco then { solto = true } else vo -- so para achar a beira da rua: quem conta e a vaga de verdade, mais para tras ou mais para a frente
                vaga = R.encosta(o.x, o.y, o.z, c[1], o.rumo, ali)
                if vaga and o.recuo then -- para antes, sem encostar em quem esta parado ali
                    local alem = (vaga.x - o.x) * -sin(vaga.r) + (vaga.y - o.y) * cos(vaga.r) -- com fila ali, a beira livre pode ter ficado mais a frente do que o lugar: o recuo conta do lugar (o caminhao parava a 3 m do fogo)
                    vaga = R.atras(vaga, max(o.recuo + alem, 3), c[1], vo)
                end
                if vaga and o.avanco then vaga = R.encosta(vaga.x - sin(vaga.r) * o.avanco, vaga.y + cos(vaga.r) * o.avanco, vaga.z, c[1], vaga.r, vo) or vaga end
            else
                local _, comp = R.tamanho(c[1])
                vaga = R.atras(antes, antes.comp + (antes.cauda or 0) + comp + (c.folga or 2.4), c[1], vo)
            end
            if not vaga then return false end
            antes = vaga
            if c.estribo then E.preparar(-1); E.preparar(1) end
            table.insert(o.grupos, { n = i, modelo = c[1], versao = c.versao, papeis = c[2], sirene = c.sirene == true, portas = c.portas == true, bancos = c.bancos, fica = c.fica == true, estribo = c.estribo == true and E.tem(c[1]), gente = {}, leva = {},
                fase = "espera", vaga = vaga, vaga_o = vo, em = B.agora + (i - 1) * 6, t0 = B.agora, tentativas = 0, voltas = 0 })
        end
        Q.obra = o
        log(string.format("%s: equipe a caminho, a %.0f m de voce", o.tipo, dist(o.x, o.y, eu.x, eu.y)))
        return true
    end
    local function criar(g: any)
        if B.agora < g.em or B.criando() > 0 or B.cego() then return end
        local function de_novo(seg: number)
            g.saida, g.em = nil, B.agora + seg
            g.tentativas += 1
            if g.tentativas > 45 then g.fase = "acabou"; log(string.format("sem rua livre para o %s (%s)", g.modelo, tostring(R.porque))) end
        end
        local n = g.saida
        if not n then
            local x, y, z, h, andou = R.saida(g.vaga, g.tentativas)
            if not x then de_novo(0.5); return end
            n = { x = x, y = y, z = z, r = h, andou = andou or 0, pedido = {} }
            g.saida = n
        end
        if g.voltas < 8 then -- de la ate aqui, pelas ruas, sem dar a volta no bairro?
            local boa = R.caminho(n.pedido, n.x, n.y, n.z, g.vaga, n.andou)
            if boa == nil then return end
            if not boa then g.voltas += 1; de_novo(0.3); return end
        end
        if not R.serve_saida(n.x, n.y, n.z, n.r, g.tentativas) then de_novo(0.3); return end -- nesse meio tempo voce olhou para la, ou chegou um carro
        local x, y, z, h = n.x, n.y, n.z, n.r
        g.saida = nil
        g.fase, g.t0 = "criando", B.agora
        local minha = Q.obra
        B.carro(g.modelo, x, y, z, h, function(c)
            if not c then g.fase = "acabou"; log("o jogo nao criou o " .. g.modelo); return end
            if Q.obra ~= minha then B.apagar(c); return end
            g.h, g.nasceu = c, { x = x, y = y, z = z, r = h }
            nat("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", c, true, true, false)
            g.fase, g.t0 = "vestindo", B.agora
        end)
    end
    -- ------------------------------------------------------------------ cones, cavaletes e placa na mao
    local CONE = "prop_am_roadcone_02a"
    local COMO: { [string]: string } = { prop_am_roadcone_02a = "cone", prop_am_trafficbarricade_02a = "cavalete", prop_am_sign_construction_03a = "cavalete" }
    local function mao_livre(g: any): boolean return C.pode() and seguro.pode("objetos") and fundo_de(g).cones ~= nil end
    local function esvaziar(w: any, tipo: string) -- antes de pegar: a prancheta pode ficar na mao esquerda de quem leva um cone; o resto sai, ate o copo que veio de uma pose de espera
        if F and (tipo ~= "cone" or F.tem(w.h) ~= "prancheta") then F.maos_livres(w.h) end
    end
    -- o que a pessoa ia fazer espera a vez dela (pode haver mais de uma coisa esperando)
    local function adiar(w: any, t: any) t.resto = w.depois; w.depois = t end
    local function retomar(w: any): any
        local t = w.depois
        w.depois = t.resto
        t.resto = nil
        return t
    end
    -- o canto do cone i no carro: em pe no furgao; deitado na cacamba, com a ponta para tras (tres embaixo e o resto por cima)
    local function canto(g: any, i: number): (number, number, number, number)
        local f, y0 = fundo_de(g), Q.traseira(g)
        local piso, largo, ponta = Q.assoalho(g), f.cones[1], y0 + f.cones[2]
        if f.cones[3] then return ((i - 1) % 3 - 1) * largo, ponta + (i - 1) // 3 * 0.42, piso, 0 end
        if f.cones.lados then return (if i % 2 == 1 then -1 else 1) * largo, ponta + (if i <= 2 then 0.87 else 0.76), piso + 0.2, 1.78 end -- um de cada lado, e o seguinte encaixado nele
        if i <= 3 then return (i - 2) * largo, ponta + 0.76, piso + 0.2, 1.78 end
        return ((i - 4) % 2 - 0.5) * largo, ponta + 0.62, piso + 0.59, 2.2
    end
    local function por_cima(g: any, i: number): boolean return i > (if fundo_de(g).cones.lados then 2 else 3) end -- sai primeiro e volta por ultimo
    local function carregar(o: any, g: any) -- longe da vista, junto com o carro
        if not mao_livre(g) then return end
        C.preparar("cone")
        g.cones = {}
        local x, y, z = B.onde(g.h)
        for i = 1, o.cones do
            B.objeto(CONE, (x or 0) + 3, y + 3, z + 2 + i * 0.5, function(h)
                if not h then return end
                if Q.obra ~= o or not B.existe(g.h) then B.apagar(h); return end
                local lado, frente, alto, inclina = canto(g, i)
                C.arrumar(h, g.h, lado, frente, alto, inclina, true)
                table.insert(g.cones, { h = h, i = i, livre = true })
            end)
        end
    end
    local function disputa(g: any, w: any, lado: number, espaco: number): boolean -- alguem ja esta mexendo na carga bem ali, ou chega antes de mim?
        local x, y = B.onde(w.h)
        for _, v in ipairs(g.gente) do
            local t = v.tarefa
            if v ~= w and t and t.fundo and abs(t.fundo - lado) < espaco then
                local vx, vy = B.onde(v.h)
                if not x or not vx or t.fase ~= nil or dist(vx, vy, t.x, t.y) < dist(x, y, t.x, t.y) + 6 then return true end -- longe ainda: da tempo de ir na frente
            end
        end
        return false
    end
    -- uma tarefa na traseira do carro, com a pessoa na distancia certa para mexer nesta coisa. faz(t) devolve true quando ja comecou
    local function na_carga(g: any, tipo: string, lado: number, coisa: string, faz: (any) -> boolean): any
        local para, borda, piso = Q.fundo(g)
        local x, y, z = Q.do_carro(g, lado, min(para - 0.42, borda - C.recuo(coisa, piso, tipo == "guardar")))
        local ox, oy = Q.do_carro(g, lado, para + 1.5)
        return { tipo = tipo, interna = true, fundo = lado, abre = true, x = x, y = y, z = B.chao(x, y, z + 0.6) or z, ox = ox, oy = oy, seg = 11, chega = 0.3, justo = true, sem_parar = true,
            ver = function(t) if not t.fez and Q.aberto(g) then t.fez = faz(t) end end }
    end
    local function meu_lado(g: any, w: any): number return (w.banco + 2 - (#g.gente + 1) / 2) * 0.55 end
    Q.disputa, Q.na_carga, Q.meu_lado = disputa, na_carga, meu_lado
    -- antes de por um cone, a pessoa pega o dela no carro. Devolve a tarefa, "vez" (tem gente no lugar) ou nil (nao precisa, ou nao da)
    local function buscar_peca(g: any, w: any, t: any): any
        if type(t) ~= "table" or t.tipo ~= "cone" or w.peca or (t.buscas or 0) >= 2 or not mao_livre(g) or not B.existe(g.h) then return nil end
        local modelo = t.modelo or CONE
        local tipo, minha = COMO[modelo], Q.obra
        if not tipo then return nil end
        local c: any, lado, nota = nil, 0.0, -1e9
        if tipo == "cone" then
            for _, q in ipairs(g.cones or {}) do
                if q.livre and B.existe(q.h) then
                    local l = canto(g, q.i) - 0.17 -- a mao direita e que pega
                    local n = (if por_cima(g, q.i) then 4 else 0) - abs(l - meu_lado(g, w)) - (if disputa(g, w, l, 0.5) then 100 else 0)
                    if n > nota then c, lado, nota = q, l, n end
                end
            end
            if not c then return nil end -- o jogo nao criou os cones do carro
            if nota < -50 then return "vez" end
        elseif disputa(g, w, 0, 0.85) then return "vez" end
        t.buscas = (t.buscas or 0) + 1
        local t2: any = na_carga(g, "buscar", lado, tipo, function(t2: any): boolean
            if not t2.peca then return false end -- o jogo ainda esta criando
            esvaziar(w, tipo)
            C.pegar(w.h, tipo, t2.peca, true, function(certo)
                t2.acabou = true
                if certo then w.peca = { h = t2.peca, tipo = tipo, modelo = modelo } else t2.desfaz() end
            end, c == nil, Q.beirada(g, lado), t.costas)
            return true
        end)
        t2.desfaz = function() -- nao deu para pegar: o cone volta para o canto dele, e o que estava escondido some
            if not c then if t2.peca then B.apagar(t2.peca) end
            elseif B.existe(g.h) and B.existe(c.h) then
                c.livre = true
                local x, y, z, inclina = canto(g, c.i)
                C.arrumar(c.h, g.h, x, y, z, inclina, true)
            end
        end
        if c then c.livre, t2.peca = false, c.h
        else
            local x, y, z = Q.do_carro(g, 0, 0)
            B.objeto(modelo, x, y, z - 6, function(h) -- debaixo da rua: nem por um instante ela aparece solta dentro do carro
                if not h then t2.acabou, t.buscas = true, 9; return end
                if Q.obra ~= minha or t2.passou then B.apagar(h); return end
                C.esconder(h)
                t2.peca = h
            end)
        end
        return t2
    end
    local function levar_peca(w: any, t: any) -- com ele na mao: anda ate um passo antes do lugar e abaixa
        if t.levando then return end
        local cone = w.peca.tipo == "cone"
        t.levando, t.cen, t.seg, t.chega, t.justo, t.sem_parar = true, nil, 8, 0.3, true, true
        t.perto, t.lado, t.face = if cone then 0.32 else 0.54, if cone then 0.22 else 0, if cone then nil else t.r
        t.ao_chegar = function(_w) C.por(w.h, function(certo) t.acabou, t.posto = true, certo end) end
    end
    local function guardar_peca(g: any, w: any): any -- volta ao carro com o cone na mao e guarda no canto dele
        local q, o = w.peca, Q.obra
        q.desde = q.desde or B.agora
        if B.agora - q.desde > 120 or (q.idas or 0) > 2 or not B.existe(g.h) then -- nao da para chegar no carro: fica no chao e some longe da vista
            C.largar(w.h)
            Q.deixar(q.h, 3)
            w.peca = nil
            return nil
        end
        local i: any, lado, nota = nil, 0.0, -1e9
        if q.tipo == "cone" and g.cones then
            for k = 1, math.max(o.cones or 0, 3) do
                local cheio = false
                for _, c in ipairs(g.cones) do if c.i == k and c.livre and B.existe(c.h) then cheio = true end end
                if not cheio then
                    local l = canto(g, k) - 0.17
                    local n = (if por_cima(g, k) then -4 else 0) - abs(l - meu_lado(g, w)) - (if disputa(g, w, l, 0.5) then 100 else 0)
                    if n > nota then i, lado, nota = k, l, n end
                end
            end
            if i and nota < -50 then return "vez" end
        elseif disputa(g, w, 0, 0.85) then return "vez" end
        q.idas = (q.idas or 0) + 1
        C.deitar(w.h, nil)
        local ida: any = na_carga(g, "guardar", lado, q.tipo, function(t: any): boolean
            local dentro = false
            C.guardar(w.h, function(certo) t.acabou = true; if certo or dentro then w.peca = nil end end, Q.beirada(g, lado), function(h: any, giro: number?) -- a mao largou la dentro (senao, um esbarrao: a peca ficou na rua, e ainda e dele)
                dentro = true
                if i then
                    local x, y, z, inclina = canto(g, i)
                    C.arrumar(h, g.h, x, y, z, inclina)
                    local ficha: any = nil
                    for _, c in ipairs(g.cones) do if c.h == h then ficha = c end end
                    if not ficha then ficha = { h = h }; table.insert(g.cones, ficha) end
                    ficha.i, ficha.livre = i, true
                else
                    local _, borda = Q.fundo(g)
                    C.acomodar(h, g.h, lado, borda + 1.35, Q.assoalho(g), giro)
                    B.sumir(h)
                end
            end)
            return true
        end)
        if q.tipo == "cavalete" then -- vem de tras, em linha reta, com espaco para deitar o cavalete antes da tampa
            local _, borda, piso = Q.fundo(g)
            local vx, vy = Q.do_carro(g, lado, borda - C.recuo(q.tipo, piso, true) - 2.1)
            ida.via, ida.de_tras = { vx, vy }, { vx, vy }
            ida.ao_alinhar = function() C.deitar(w.h, Q.beirada(g, lado)) end
        end
        return ida
    end
    -- para um passo antes da coisa, com a mao certa na direcao dela: cx, cy = a coisa; perto = distancia; lado = quanto a mao fica para a direita
    local function aproximar(t: any, x: number, y: number)
        if not t.perto then return end
        t.cx, t.cy = t.cx or t.x, t.cy or t.y
        local q = if dist(x, y, t.cx, t.cy) > 0.2 then B.rumo(x, y, t.cx, t.cy) else (t.face or 0)
        if t.costas and t.face then q = t.face + math.pi
        elseif t.face then q = if cos(t.face - q) >= 0 then t.face else t.face + math.pi -- cavalete e placa: de frente ou de costas para eles
        elseif t.ponta and cos(q - t.ponta) > 0.15 then q = t.ponta + (if sin(q - t.ponta) >= 0 then 1 else -1) * math.pi / 2 end -- cone caido: nunca com a base dele nos pes
        local fx, fy, dx, dy = -sin(q), cos(q), cos(q), sin(q)
        t.x, t.y = t.cx - fx * t.perto - dx * t.lado, t.cy - fy * t.perto - dy * t.lado
        t.ox, t.oy = t.x + fx * 2, t.y + fy * 2
    end
    -- pegar do chao um cone, um cavalete ou a placa: devolve a tarefa com a pessoa parada um passo antes
    local function apanhar_peca(tipo_da_tarefa: string, k: any, c: any, x: number, y: number, z: number): any
        local cone = c.tipo == "cone"
        local ux, uy = C.ponta(c.h)
        local deitado = ux ~= nil
        local t: any = { tipo = tipo_da_tarefa, k = k, x = x, y = y, z = z, seg = 8, chega = 0.3, justo = true, sem_parar = true,
            perto = if deitado then 0.8 elseif cone then 0.5 else 0.6, lado = if cone then 0.17 else 0, face = if cone or deitado then nil else R.rumo_de(c.h) }
        if ux and cone then t.cx, t.cy, t.ponta = x + ux * 0.7, y + uy * 0.7, B.rumo(0, 0, ux, uy) -- pega pela ponta
        elseif ux and B.livre(x + ux * 0.9, y + uy * 0.9, z + 0.8, x + ux * 1.7, y + uy * 1.7, z + 0.8) then -- cavalete e placa: da ponta, olhando para a base, com as duas maos
            t.cx, t.cy, t.face, t.costas, t.perto = x + ux * 0.95, y + uy * 0.95, B.rumo(0, 0, ux, uy), true, 0.42
        end
        t.ao_chegar = function(w: any)
            if not B.existe(c.h) then t.acabou = true; return end
            esvaziar(w, c.tipo)
            C.pegar(w.h, c.tipo, c.h, if deitado and cone then "deitado" else false, function(certo, _obj: any, fugiu: boolean?)
                t.acabou, t.pegou, t.fugiu = true, certo, fugiu
                if certo and not c.minha then w.peca = { h = c.h, tipo = c.tipo, modelo = c.modelo } end -- minha = a caixa ou o saco que a propria pessoa vinha levando
            end)
        end
        return t
    end
    -- meio segundo depois de nascer (antes disso o jogo ignora), o carro ganha a versao certa; so entao entra a equipe
    local function vestir(g: any)
        local minha, n = Q.obra, g.nasceu
        if g.versao then nat("VEHICLE::_APPLY_VEHICLE_PRESET_BY_HASH", "h,u32->", g.h, g.versao) end
        local papeis = g.papeis
        if #papeis > 2 and not g.estribo and g.modelo == "mb210" then papeis = { papeis[1], papeis[2] } end -- na cabine deste caminhao so cabem dois
        g.faltam = #papeis
        if minha.ao_criar then B.parte("carga do carro", minha.ao_criar, minha, g, n.x, n.y, n.z, n.r) end -- caixas la dentro, por exemplo
        if g.n == (minha.grupo_cones or 1) and (minha.cones or 0) > 0 then B.parte("cones no carro", carregar, minha, g) end
        for i, papel in ipairs(papeis) do
            B.pessoa(Q.um(minha.roupa[papel]), n.x + cos(n.r) * (2.2 + i * 0.6), n.y + sin(n.r) * (2.2 + i * 0.6), n.z + 0.6, n.r, function(p)
                g.faltam -= 1
                if not p then return end
                if Q.obra ~= minha then B.apagar(p); return end
                local n = 0
                for _, v in ipairs(g.gente) do if not v.a_pe then n += 1 end end
                local w: any = { h = p, papel = papel, banco = n - 1, prox = 0, feitos = 0 } -- -1 = motorista
                w.assento = if g.bancos then g.bancos[n + 1] or w.banco else w.banco -- nos caminhoes, 1 e 2 ficam do lado de fora, no degrau atras da cabine (medido em 25/12/2026)
                if g.fica and n == 0 then w.fica, w.fim, w.pronto = true, true, true end -- o motorista espera ao volante
                if g.estribo and (n == 1 or n == 2) then w.estribo = if n == 1 then -1 else 1; calma(w, true) end -- um em cada estribo de tras
                table.insert(g.gente, n + 1, w)
                sentar(g, w)
            end, true)
        end
        g.fase = "embarcando"
    end
    local function caido(c: any): boolean
        if c.estado ~= "posto" or not B.existe(c.h) then return false end
        local ok, v = nat("ENTITY::GET_ENTITY_UPRIGHT_VALUE", "h->f32", c.h)
        local x, y = B.onde(c.h)
        return x ~= nil and ((ok and type(v) == "number" and v < 0.7) or dist(x, y, c.x, c.y) > 0.9)
    end
    local function levantar(k: any, c: any): any -- um carro esbarrou no cone: alguem vai ate onde ele parou
        local x, y, z = B.onde(c.h)
        c.estado = "caido"
        if c.tipo and C.pode() and (c.vezes or 0) < 6 then return apanhar_peca("levantar_cone", k, c, x, y, B.chao(x, y, z + 1) or c.z) end
        return { tipo = "levantar_cone", k = k, x = x, y = y, z = B.chao(x, y, z + 1) or c.z, cen = "kneel_inspect_ground", seg = 2.1, chega = 1.0 }
    end
    local function todos_terminaram(g: any): boolean
        for _, v in ipairs(g.gente) do if not v.fim and B.existe(v.h) then return false end end
        return true
    end
    local function so_a_placa(o: any): boolean -- os cones ja foram todos?
        for k, c in pairs(o.lista_cones) do if k ~= "placa" and c.estado ~= "guardado" and c.estado ~= "sem" then return false end end
        return true
    end
    local function hora_de_recolher(g: any): boolean -- quem esperava do lado do carro volta para ajudar com os cones
        local o = Q.obra
        if g.n ~= (o.grupo_cones or 1) or not todos_terminaram(g) then return false end
        for k, c in pairs(o.lista_cones) do if c.estado == "posto" and (k ~= "placa" or so_a_placa(o)) then return true end end
        return false
    end
    -- um carro parou logo atras do caminhao: primeiro ele sai dali, depois vai o cone (um cone bem na frente dele fecharia a saida, e um embaixo dele cai)
    local function trancado(o: any, ultimo: any, k: any): boolean
        if type(k) ~= "number" or not ultimo.vaga then return false end
        if R.saindo() then return true end
        local atras, lado = R.lugar_do_cone(ultimo.vaga, k, o.cones)
        return R.bico ~= nil and (atras > R.bico - 0.9 or R.atrapalha(atras, lado))
    end
    -- a proxima tarefa: uma tabela, "espera" (fica por ali) ou nil (terminou)
    local function proxima(g: any, w: any): any
        local o = Q.obra
        local dos_cones = g.n == (o.grupo_cones or 1)
        if dos_cones and (o.cones or 0) > 0 then
            local ultimo = o.grupos[#o.grupos]
            if not ultimo.chegou and ultimo.fase ~= "acabou" and ultimo.fase ~= "saindo" then ultimo = g end
            local ux, uy = B.onde(ultimo.h)
            for k = 1, o.cones do
                if o.lista_cones[k] == nil then
                    if trancado(o, ultimo, k) then
                        o.esperou_carro = o.esperou_carro or B.agora
                        if B.agora - o.esperou_carro < 40 then return "espera" end
                        continue
                    end
                    o.esperou_carro = nil
                    local x, y, z = R.cone(ultimo.vaga, k, o.cones, ux, uy, if ultimo.h then R.rumo_de(ultimo.h) else nil)
                    o.lista_cones[k] = { estado = "indo", x = x, y = y }
                    return { tipo = "cone", k = k, x = x, y = y, z = z, cen = "kneel_inspect_ground", seg = 2.6, chega = 1.2 }
                end
            end
            for k, q in pairs(o.fixos or {}) do
                if o.lista_cones[k] == nil then
                    o.lista_cones[k] = { estado = "indo", x = q.x, y = q.y, raio = q.raio }
                    return { tipo = "cone", k = k, modelo = q.modelo, r = q.r, raio = q.raio, x = q.x, y = q.y, z = q.z, cen = "kneel_inspect_ground", seg = 3.2, chega = 1.7 }
                end
            end
            -- placa de aviso: sai do carro depois que ele estaciona, para ninguem passar por cima dela na chegada (visto em 25/12/2026)
            local a = o.placa
            if a and o.lista_cones.placa == nil then
                local x, y, z, r = a.lugar(ultimo)
                o.lista_cones.placa = { estado = if x then "indo" else "sem", x = x, y = y }
                if x then return { tipo = "cone", k = "placa", modelo = a.modelo, r = r, x = x, y = y, z = z, cen = "kneel_inspect_ground", seg = 3.4, chega = 1.2, costas = true } end
            end
        end
        if dos_cones then
            for k, c in pairs(o.lista_cones) do if caido(c) then return levantar(k, c) end end
        end
        if not w.fim then
            local t = o.escolher(o, g, w)
            if t ~= nil then return t end
            w.fim = true -- o servico desta pessoa acabou
        end
        if not dos_cones then return nil end
        local restam = false
        for _, c in pairs(o.lista_cones) do if c.estado == "posto" or c.estado == "indo" or c.estado == "caido" then restam = true end end
        if not restam or not todos_terminaram(g) then return nil end
        -- todo mundo ajuda a recolher: cada um pega o cone livre mais perto, e a placa de aviso sai por ultimo
        local x, y = B.onde(w.h)
        local melhor: any, quem, qx, qy, perto = nil, nil, 0, 0, 1e9
        for k, c in pairs(o.lista_cones) do
            if c.estado == "posto" then
                local cx, cy = B.onde(c.h) -- onde ele estiver
                if not cx then cx, cy = c.x, c.y end
                local d = dist(x or cx, y, cx, cy) + (if k == "placa" then 1000 else 0)
                if d < perto then melhor, quem, qx, qy, perto = c, k, cx, cy, d end
            end
        end
        if melhor and (quem ~= "placa" or so_a_placa(o)) then
            melhor.estado = "saindo"
            if melhor.tipo and C.pode() then return apanhar_peca("tirar_cone", quem, melhor, qx, qy, melhor.z) end
            return { tipo = "tirar_cone", k = quem, x = qx, y = qy, z = melhor.z, cen = "kneel_inspect_ground", seg = 1.8, chega = 1.4 }
        end
        return if melhor then nil else "espera"
    end
    local function terminou(g: any, w: any, t: any, falhou: boolean)
        t.passou = true
        if t.desfaz and not t.fez then t.desfaz() end -- nem chegou a comecar
        if t.interna then return end -- buscar ou devolver ferramenta: a tarefa de verdade vem depois
        local o = Q.obra
        if t.tipo ~= "cone" and t.tipo ~= "tirar_cone" and t.tipo ~= "levantar_cone" then w.feitos += 1 end -- so o servico conta: quem pos os cones comeca pelo comeco
        if t.tipo == "cone" then
            local k, modelo = t.k, t.modelo or CONE
            local q = w.peca
            if q then -- estava com ele na mao
                w.peca = nil
                if C.tem(w.h) then C.largar(w.h) end -- nao chegou la: fica ali mesmo, e no fim alguem recolhe
                local x, y, z = B.onde(q.h)
                if not x then o.lista_cones[k] = { estado = "sem" }; return end
                R.desviar(q.h)
                if not falhou and dist(x, y, t.cx or t.x, t.cy or t.y) > 1.2 then x, y = t.cx or t.x, t.cy or t.y end -- caiu antes: alguem leva ate o lugar dele
                o.lista_cones[k] = { estado = "posto", h = q.h, x = x, y = y, z = B.chao(x, y, z + 0.5) or t.z, r = t.r, raio = t.raio, modelo = q.modelo, tipo = q.tipo, vezes = t.vezes, costas = t.costas }
                return
            end
            if falhou or not seguro.pode("objetos") then o.lista_cones[k] = { estado = "sem" }; return end -- nao chegou la: o cone nao aparece do nada
            B.objeto(modelo, t.x, t.y, t.z + 0.05, function(h)
                if not h then o.lista_cones[k] = { estado = "sem" }; return end
                if Q.obra ~= o then B.apagar(h); return end
                if t.r then nat("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, t.r) end
                nat("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", h, false, false)
                R.desviar(h)
                o.lista_cones[k] = { estado = "posto", h = h, x = t.x, y = t.y, z = t.z, r = t.r, raio = t.raio, modelo = modelo, tipo = if mao_livre(g) then COMO[modelo] else nil }
            end)
        elseif t.tipo == "levantar_cone" then
            local c = o.lista_cones[t.k]
            local x, y = nil, 0
            if c and B.existe(c.h) then x, y = B.onde(c.h) end
            if not x then return end
            c.vezes = (c.vezes or 0) + 1
            if t.pegou then -- esta na mao: volta para o lugar dele (ou para o carro, se ali nao para em pe)
                if c.vezes > 3 then o.lista_cones[t.k] = { estado = "guardado" }; return end
                o.lista_cones[t.k] = { estado = "indo", x = c.x, y = c.y, raio = c.raio }
                adiar(w, { tipo = "cone", k = t.k, modelo = c.modelo, r = c.r, raio = c.raio, x = c.x, y = c.y, z = c.z, vezes = c.vezes, costas = c.costas })
                return
            end
            if falhou or t.fugiu then c.estado = "posto"; if c.vezes > 2 then c.x, c.y = x, y end -- nao deu para chegar la
            elseif c.vezes > 3 then B.sumir(c.h); o.lista_cones[t.k] = { estado = "guardado" } -- ali nao para em pe: leva embora
            elseif dist(x, y, c.x, c.y) > 1.6 then B.sumir(c.h); o.lista_cones[t.k] = nil -- foi arrastado: leva e poe um no lugar certo
            else
                C.abrir(c.h) -- o cavalete batido fecha, e fechado nao para em pe
                nat("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", c.h, 0, 0, (c.r or 0) % (2 * math.pi), 2, true)
                nat("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", c.h, false, false)
                c.x, c.y, c.estado = x, y, "posto"
            end
        elseif t.tipo == "tirar_cone" then
            local c = o.lista_cones[t.k]
            if c and t.fugiu then c.estado = "posto"; return end -- foi parar longe: alguem vai la buscar
            if c and c.h and not t.pegou then
                nat("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", c.h, false, false, false) -- ninguem tropeca no que ja esta sumindo
                B.sumir(c.h)
            end
            o.lista_cones[t.k] = { estado = "guardado" }
        elseif o.terminar then o.terminar(o, g, w, t, falhou) end
    end
    -- o que ficou na rua some longe da vista
    local restos: { any } = {}
    function Q.limpar() E.limpar(); C.limpar(); R.passando(true) end -- o script saiu: ninguem fica preso no caminhao nem com uma peca na mao
    function Q.deixar(h: any, seg: number) if B.existe(h) then table.insert(restos, { h = h, ate = B.agora + seg }) end end
    local function cuidar_restos()
        for i = #restos, 1, -1 do
            local d = restos[i]
            local x, y, z = B.onde(d.h)
            if not x then table.remove(restos, i)
            elseif d.carro then -- gari que foi embora no estribo: segue viagem ate sumir de vista. Sem motorista, desce e volta a ser gente da rua
                if B.agora < d.ver then continue end
                d.ver = B.agora + 0.7
                local longe = dist(x, y, eu.x, eu.y)
                if not E.esta(d.h) then
                    table.remove(restos, i)
                    if B.existe(d.h) then nat("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", d.h, false); B.passear(d.h); B.soltar(d.h) end
                elseif E.em_cima(d.h) and longe > 60 and (longe > 200 or not B.a_vista(x, y, z, 2)) then table.remove(restos, i); E.largar(d.h); B.apagar(d.h)
                elseif E.em_cima(d.h) and not com_motorista(d.carro) then E.descer(d.h) end
            elseif B.agora > d.ate and (dist(x, y, eu.x, eu.y) > 60 or not B.a_vista(x, y, z, 1)) then table.remove(restos, i); B.apagar(d.h) end
        end
    end
    local function soltar_grupo(o: any, g: any)
        if o.fim_do_grupo then B.parte("fim do grupo", o.fim_do_grupo, o, g) end
        for _, w in ipairs(g.gente) do
            if C.tem(w.h) then C.largar(w.h) end -- num susto, o que esta nas maos cai ali mesmo
            if w.peca then Q.deixar(w.peca.h, 40); w.peca = nil end
            local t = w.tarefa
            if t then t.passou = true; if t.desfaz and not t.fez then t.desfaz() end end
            if w.estribo and E.em_cima(w.h) and B.existe(g.h) then table.insert(restos, { h = w.h, carro = g.h, ate = 0, ver = 0 }) -- vai embora no caminhao
            else
                if E.esta(w.h) then E.largar(w.h) end -- no meio do caminho entre o chao e o estribo
                calma(w, false)
                B.soltar(w.h)
            end
        end
        for _, c in ipairs(g.cones or {}) do if c.livre then Q.deixar(c.h, 1) end end -- os do carro vao embora com ele
        g.cones = nil
        for _, h in ipairs(g.leva) do B.soltar(h) end
        if g.h then B.soltar(g.h) end
        g.leva, g.gente = {}, {}
    end
    local function recolher_tudo(o: any, certo: boolean)
        for _, g in ipairs(o.grupos) do
            if g.h and g.fase ~= "acabou" then
                sirene(g, nil)
                Q.portas(g, false)
                if not certo then ir_embora(g) end
            end
            if g.fase ~= "acabou" then
                local volta: any = nil -- a equipe se desfez e o carro ficou parado na rua: quem dirigia (ou um colega) volta para ele
                if not certo and g.h and g.chegou and B.existe(g.h) and not com_motorista(g.h) and eu.carro ~= g.h then
                    for _, w in ipairs(g.gente) do if not volta and not w.a_pe and B.inteira(w.h) and not sim("ENTITY::IS_ENTITY_DEAD", w.h) and sim("PED::IS_PED_ON_FOOT", w.h) then volta = w.h end end
                end
                local carro = g.h
                soltar_grupo(o, g)
                g.fase = "acabou"
                if volta then pcall(vise.events.emit, "leonida:volante", { quem = volta, carro = carro }) end
            end
        end
        for _, c in pairs(o.lista_cones) do if c.h and c.estado ~= "guardado" then Q.deixar(c.h, if certo then 2 else 40) end end -- foram embora as pressas: os cones ficam na rua ate voce se afastar
        if o.acabou then B.parte("fim da equipe", o.acabou, o, certo) end
    end
    -- Num lugar cheio a lista do jogo para nos 40 carros mais perto: numa avenida parada, uns 35 m (visto em 27/12/2026: um carro queimou 5 minutos a 38 m, e ninguem veio).
    -- Quem procura longe da uma volta: cada chamada olha o meio e mais `n` pontos em redor, ate cobrir o raio todo
    function Q.ronda(tipo: string, raio: number): (number) -> { string }
        local pontos: { { number } }, vez = {}, 0
        local d = 46
        while d - 27 < raio do
            local q = math.ceil(2 * math.pi * d / 42)
            for i = 1, q do table.insert(pontos, { d * cos(i / q * 2 * math.pi), d * sin(i / q * 2 * math.pi) }) end
            d += 36
        end
        return function(n: number): { string }
            local l: { string }, ja: { [string]: boolean } = {}, {}
            local function olhar(x: number, y: number, r: number)
                for _, h in ipairs(B.listar(tipo, x, y, eu.z, r, 56)) do if not ja[h] then ja[h] = true; table.insert(l, h) end end
            end
            olhar(eu.x, eu.y, min(raio, 36))
            for _ = 1, min(n, #pontos) do
                vez = vez % #pontos + 1
                olhar(eu.x + pontos[vez][1], eu.y + pontos[vez][2], 27)
            end
            return l
        end
    end
    -- Apareceu mais servico ali do lado (outro carro pegou fogo): quem ja tinha acabado continua, e quem voltava para o caminhao, ou ja estava dentro dele parado na fila, desce de novo.
    -- Falso = o caminhao ja esta indo embora
    function Q.mais_servico(): boolean
        local o = Q.obra
        if not o then return false end
        local foi = false
        for _, g in ipairs(o.grupos) do
            local volta = g.fase == "guardando" or g.fase == "voltando" or g.fase == "saindo"
            if #g.gente == 0 or #g.leva > 0 or not B.existe(g.h) then continue
            elseif not volta then foi = foi or g.fase ~= "acabou" -- ainda vem vindo, ou esta no servico: ja vai ver
            elseif not g.chegou or B.vel(g.h) > 0.8 then continue end
            for _, w in ipairs(g.gente) do if not w.fica then w.pronto, w.fim, w.recolheu, w.quieto, w.deixa_passar = false, nil, nil, nil, nil end end
            g.liberado, g.partindo, g.prox_entrar = nil, nil, nil
            if volta then
                for _, w in ipairs(g.gente) do if B.existe(w.h) and sim("PED::IS_PED_ON_FOOT", w.h) then B.parar(w.h) end end
                sirene(g, "parado")
                g.fase, g.t0, foi = "parando", B.agora, true
                log(o.tipo .. ": mais servico ao lado, a equipe volta")
            elseif g.fase == "servico" then g.t0 = B.agora end
        end
        return foi
    end
    function Q.debandar(motivo: string)
        local o = Q.obra
        if not o then return end
        log(o.tipo .. ": equipe foi embora: " .. motivo)
        Q.obra = nil
        recolher_tudo(o, false)
    end
    local function comecar_gesto(w: any, t: any)
        t.fase, t.ate, t.desde = "fazendo", B.agora + t.seg, B.agora
        -- com folga: quem encerra e o B.parar. Se o tempo do gesto acaba sozinho enquanto a pessoa ainda esta saindo dele (3 a 8 s), a britadeira cai no chao (medido em 25/12/2026)
        if t.cen then B.cenario(w.h, t.cen, t.seg + (if t.sem_parar then 3 else 30)) end
        if t.ao_chegar then t.ao_chegar(w) end
    end
    -- a ferramenta pesada fica no carro: cada um tem o seu canto na traseira para pegar e devolver
    local ESTICA = { "gameplay@interaction_prop@pickup@med_box_light@default@stand@rh@mid", "rf_base" } -- o braco entra no carro e volta
    local function esticar(h: any)
        local a = (vise :: any).anim
        if type(a) == "table" and type(a.play) == "function" and B.inteira(h) then
            pcall(a.play, h, ESTICA[1], ESTICA[2], { upper_body = true, secondary = true, blend_in = 0.25, blend_out = 0.35, auto_request = true, timeout = 2 })
        end
    end
    local function no_carro(g: any, w: any, tipo: string, seg: number, ao_chegar: (any) -> (), ver: ((any) -> ())?): any
        local lado = (w.banco + 2 - (#g.gente + 1) / 2) * 0.8
        local para = Q.fundo(g)
        local x, y, z = Q.do_carro(g, lado, para - 0.45)
        local ox, oy = Q.do_carro(g, lado, para + 1.5)
        return { tipo = tipo, interna = true, fundo = lado, abre = true, x = x, y = y, z = z, ox = ox, oy = oy, seg = seg, chega = 0.8, sem_parar = tipo == "buscar", ao_chegar = ao_chegar, ver = ver }
    end
    -- a ferramenta caiu (tombo, esbarrao): a pessoa volta ate ela, se abaixa e apanha
    local ABAIXA = { "gameplay@interaction_prop@pickup@med_box_light@default@stand@2h@ground", "rf_base" }
    local function apanhar(w: any): any
        if not F or not F.caiu then return nil end
        local x, y, z = F.caiu(w.h)
        if not x then return nil end
        local px, py = B.onde(w.h)
        local d = dist(px or x, py or y, x, y)
        local k = if d > 0.1 then min(0.55 / d, 1) else 0 -- para um passo antes, com ela na frente
        return { tipo = "apanhar", interna = true, x = x + ((px or x) - x) * k, y = y + ((py or y) - y) * k, z = z, ox = x, oy = y, seg = 7, chega = 0.7, sem_parar = true,
            ao_chegar = function(w2)
                local a = (vise :: any).anim
                if type(a) == "table" and type(a.play) == "function" and B.inteira(w2.h) then pcall(a.play, w2.h, ABAIXA[1], ABAIXA[2], { blend_in = 0.3, blend_out = 0.3, auto_request = true, timeout = 2 }) end
                w2.pega = B.agora + 1.25
            end,
            ver = function(t2)
                if w.pega and B.agora >= w.pega then w.pega = nil; Q.apanhou = (Q.apanhou or 0) + 1; F.apanhar(w.h) end
                if not w.pega and F.tem(w.h) and B.agora - t2.desde > 2.6 then t2.acabou = true end
            end }
    end
    -- a placa, a esmerilhadeira, a mangueira: ninguem deixa jogada na rua. Um passo, se abaixa e leva
    local function recolher(w: any): any
        if not F or not F.largou then return nil end
        local x, y, z = F.largou(w.h)
        if not x then return nil end
        local px, py = B.onde(w.h)
        local d = dist(px or x, py or y, x, y)
        local k = if d > 0.1 then min(0.5 / d, 1) else 0
        return { tipo = "recolher", interna = true, x = x + ((px or x) - x) * k, y = y + ((py or y) - y) * k, z = z, ox = x, oy = y, seg = 2.3, chega = 0.8, sem_parar = true,
            ao_chegar = function(w2)
                local a = (vise :: any).anim
                if type(a) == "table" and type(a.play) == "function" and B.inteira(w2.h) then pcall(a.play, w2.h, ABAIXA[1], ABAIXA[2], { blend_in = 0.3, blend_out = 0.35, auto_request = true, timeout = 2 }) end
                w2.pega = B.agora + 1.0
            end,
            ver = function(_t2) if w.pega and B.agora >= w.pega then w.pega = nil; F.recolher(w.h) end end }
    end
    local function ajeitar_ferramenta(g: any, w: any, t: any): any -- o que falta fazer antes desta tarefa: buscar, devolver ou nada
        if not F or not B.existe(g.h) then return nil end
        local quer = if type(t) == "table" then F.quer(t.cen) else nil
        local tem, pesada = F.tem(w.h)
        if tem == quer then return nil end
        if ((tem and pesada) or (quer and not (w.sem and w.sem[quer]))) and disputa(g, w, (w.banco + 2 - (#g.gente + 1) / 2) * 0.8, 0.45) then return "vez" end
        if tem and pesada then
            return no_carro(g, w, "devolver", 1.7, function(w2) esticar(w2.h); F.tirar(w2.h, 0.75) end)
        end
        if quer and not (w.sem and w.sem[quer]) then
            return no_carro(g, w, "buscar", 7, function(w2) esticar(w2.h); w2.pega = B.agora + 0.45 end, function(t2)
                if w.pega and B.agora >= w.pega then w.pega = nil; F.pegar(w.h, t.cen) end
                if F.tem(w.h) == quer and B.agora - t2.desde > 1.9 then t2.acabou = true
                elseif B.agora >= t2.ate - 0.4 then w.sem = w.sem or {}; w.sem[quer] = true end
            end)
        end
        return nil
    end
    local function cone_no_caminho(x: number, y: number, x2: number, y2: number): boolean -- em linha reta a pessoa chutaria algum cone?
        local dx, dy = x2 - x, y2 - y
        local m = dx * dx + dy * dy
        if m < 0.3 then return false end
        local solta = Q.obra and Q.obra.no_chao -- a peca que um tombo acabou de jogar no caminho dos outros
        if solta and B.agora < solta.ate and not sim("ENTITY::IS_ENTITY_ATTACHED", solta.h) then
            local cx, cy = B.onde(solta.h)
            local k = if cx then ((cx - x) * dx + (cy - y) * dy) / m else -1
            if k > 0 and k < 0.97 and dist(cx, cy, x + dx * k, y + dy * k) < 0.8 then return true end
        end
        for _, c in pairs(Q.obra and Q.obra.lista_cones or {}) do
            if c.estado ~= "guardado" and c.estado ~= "sem" and c.x then
                local k = ((c.x - x) * dx + (c.y - y) * dy) / m -- vale tambem para o cone que ela acabou de por, logo na frente dos pes
                if k > 0 and k < 0.97 and dist(c.x, c.y, x + dx * k, y + dy * k) < (if m < 1 then 0.45 else c.raio or 0.8) then return true end
            end
        end
        return false
    end
    local function carro_no_caminho(x: number, y: number, x2: number, y2: number): boolean -- em linha reta a pessoa bateria num carro da equipe?
        for _, g in ipairs(Q.obra and Q.obra.grupos or {}) do
            local gx, gy = nil, 0
            if g.h and g.chegou and g.fase ~= "acabou" then gx, gy = B.onde(g.h) end
            local m = if gx then B.medidas(g.modelo) else nil
            if m then
                local r = R.rumo_de(g.h)
                local c, s = cos(r), sin(r)
                local l, f = (x - gx) * c + (y - gy) * s, (y - gy) * c - (x - gx) * s
                local dl, df = (x2 - x) * c + (y2 - y) * s, (y2 - y) * c - (x2 - x) * s
                local tras = m.y0 + min(0, fundo_de(g).para)
                local t0, t1 = 0.0, 1.0
                for i = 1, 2 do -- o trecho passa por dentro do retangulo do carro (com um palmo de folga)?
                    local p, d, a, b = l, dl, m.x0 - 0.2, m.x1 + 0.2
                    if i == 2 then p, d, a, b = f, df, tras - 0.2, m.y1 + 0.2 end
                    if abs(d) < 1e-4 then if p <= a or p >= b then t1 = -1 end
                    else
                        local q1, q2 = (a - p) / d, (b - p) / d
                        t0, t1 = math.max(t0, min(q1, q2)), min(t1, math.max(q1, q2))
                    end
                end
                if t1 - t0 > 0.01 then return true end
            end
        end
        return false
    end
    -- da traseira para a frente do caminhao (e de volta) a pessoa vai pelo lado da calcada, com espaco para o que leva na mao, e nao pelo lado dos carros (25/12/2026).
    -- Quem ja esta ao lado dele so da a volta na quina: em linha reta, a vassoura rocava nela
    local function pela_calcada(x: number, y: number, z: number, x2: number, y2: number): (any, any)
        for _, g in ipairs(Q.obra and Q.obra.grupos or {}) do
            local gx, gy = nil, 0
            if g.h and g.chegou and g.fase ~= "acabou" then gx, gy = B.onde(g.h) end
            local m = if gx then B.medidas(g.modelo) else nil
            if m then
                local r = R.rumo_de(g.h)
                local c, s = cos(r), sin(r)
                local tras, nariz = m.y0 + min(0, fundo_de(g).para), m.y1
                local function onde(px: number, py: number): number? -- -1 atras do caminhao, 1 na frente, 0 ao lado, na calcada; nil = do lado dos carros
                    local f, l = (py - gy) * c - (px - gx) * s, (px - gx) * c + (py - gy) * s
                    return if f < tras + 0.6 then -1 elseif f > nariz - 0.6 then 1 elseif l > m.x1 then 0 else nil
                end
                local de, ate = onde(x, y), onde(x2, y2)
                if de and ate and de ~= ate then
                    for _, folga in ipairs({ 1.6, 1.2, 0.8 }) do -- com folga (ele vira 0,6 m antes de cada ponto): quem leva uma ferramenta comprida nao anda rocando no caminhao
                        local lado, atras = m.x1 + folga, if folga > 1 then 1.1 else 0.5
                        local ax, ay, bx, by = gx + c * lado - s * (tras - atras), gy + s * lado + c * (tras - atras), gx + c * lado - s * (nariz + 0.6), gy + s * lado + c * (nariz + 0.6)
                        local az, bz = B.chao(ax, ay, z + 0.6), B.chao(bx, by, z + 0.6)
                        if az and bz and abs(az - bz) < 0.6 and B.livre(ax, ay, az + 0.45, bx, by, bz + 0.45) and B.livre(ax, ay, az + 1.4, bx, by, bz + 1.4) then
                            if de == 0 or ate == 0 then return if de + ate < 0 then { ax, ay } else { bx, by }, nil end
                            if de < ate then return { ax, ay }, { bx, by } else return { bx, by }, { ax, ay } end
                        end
                    end
                end
            end
        end
        return nil, nil
    end
    local function andar(w: any, t: any, x: number, y: number, z: number) -- caminho livre: em linha reta; senao, contornando
        local tx, ty = t.x, t.y
        if not t.via and carro_no_caminho(x, y, tx, ty) then
            local a, b = pela_calcada(x, y, z, tx, ty)
            if a then t.via, t.rota = a, { b } end
        end
        if t.via then tx, ty = t.via[1], t.via[2] end -- primeiro ate um ponto antes
        if dist(x, y, tx, ty) < 26 and not cone_no_caminho(x, y, tx, ty) and not carro_no_caminho(x, y, tx, ty) and B.livre(x, y, z - 0.3, tx, ty, t.z + 0.7) then B.ir_reto(w.h, tx, ty, t.z, if t.corre then 2 else 1)
        else B.ir(w.h, tx, ty, t.z, if t.corre then 2 else 1) end
    end
    local function dar(w: any, t: any, x: number, y: number, z: number) -- a pessoa larga o que faz e vai
        t.fase = nil
        aproximar(t, x, y)
        w.tarefa, w.quieto = t, nil
        t.saiu, t.passo, t.px, t.py, t.andou, t.longe = B.agora, 1, x, y, B.agora, dist(x, y, t.x, t.y)
        if t.longe > t.chega then andar(w, t, x, y, z) end
    end
    -- cone caido na rua nao espera o fim do servico: vai quem estiver mais perto e sem ferramenta pesada nem placa na mao
    local function socorrer_cone(g: any)
        local o = Q.obra
        if g.n ~= (o.grupo_cones or 1) or B.agora < (g.prox_cone or 0) then return end
        g.prox_cone = B.agora + 1.5
        for k, c in pairs(o.lista_cones) do
            if caido(c) then
                local quem, qd, qx, qy, qz = nil, 60.0, 0, 0, 0
                for _, w in ipairs(g.gente) do
                    local t = w.tarefa
                    local x, y, z = B.onde(w.h)
                    if x and B.existe(w.h) and not w.fica and not w.depois and not w.peca and not (F and select(2, F.tem(w.h))) and (t == nil
                        or (t.cen and not t.interna and not t.fixo and not t.ver and not t.ao_chegar and not string.find(t.tipo, "cone", 1, true)
                            and (t.fase == nil or (t.fase == "fazendo" and not (F and F.PONTO[t.cen]))))) then -- quem ainda esta indo para o servico tambem para e levanta
                        local d = dist(x, y, c.x, c.y)
                        if d < qd then quem, qd, qx, qy, qz = w, d, x, y, z end
                    end
                end
                if quem then
                    local t = quem.tarefa
                    if t and t.fase == nil then
                        adiar(quem, t)
                        if F then F.adiar(quem.h) end
                    elseif t then
                        t.seg = t.ate - B.agora
                        if t.seg > 5 then adiar(quem, t) else terminou(g, quem, t, false) end -- depois termina o que fazia
                    end
                    if Q.obra ~= o then return end
                    quem.pronto = false
                    dar(quem, levantar(k, c), qx, qy, qz)
                end
                return
            end
        end
    end
    -- quem ja terminou espera do lado do carro, na calcada, e nao no meio da rua
    -- a vez dela ainda nao chegou: em vez de ficar plantada la longe, vem para perto da traseira do carro, do lado da calcada
    local function fila(g: any, w: any, x: number, y: number): number? -- daqui a quanto tempo olhar de novo (nil = o de sempre)
        if Q.obra.fica_dentro or not B.existe(g.h) then return nil end
        local atras, lado = Q.fundo(g) - 2.6 - (w.banco + 1) * 0.8, 1.1
        if R.bico and R.bico + atras < 3.5 then atras, lado = min(Q.fundo(g) - 0.6, max(atras, 3 - R.bico)), R.tamanho(g.modelo) + 0.5 end -- ha um carro parado ali: do lado da calcada, fora da frente dele
        local fx, fy, fz = Q.do_carro(g, lado, atras)
        local f = w.fila
        local function vai(rota: { any }) -- da frente para a traseira vai pelo lado da calcada, com espaco para o que leva, e nao rente ao caminhao
            local p = rota[1] or { fx, fy }
            w.fila, w.quieto = { em = B.agora, longe = dist(x, y, p[1], p[2]), rota = rota }, nil
            B.ir(w.h, p[1], p[2], B.chao(p[1], p[2], fz + 0.6) or fz, 1)
        end
        if f and f.rota[1] then
            local d = dist(x, y, f.rota[1][1], f.rota[1][2])
            if d < 0.8 or B.agora - f.em > 3 then table.remove(f.rota, 1); vai(f.rota)
            elseif d < f.longe - 0.3 then f.longe, f.em = d, B.agora end
            return 0.2
        end
        local longe = dist(x, y, fx, fy)
        if longe < 1.6 or (f and B.agora - f.em < 8 and longe < f.longe - 0.1) then if f then f.longe = longe end; return nil end
        if f and B.agora - f.em < 4 then return nil end
        local _, _, z = B.onde(w.h)
        local a, b = pela_calcada(x, y, z or fz + 1, fx, fy)
        vai(if a then { a, b } else {})
        return if a then 0.2 else nil
    end
    local function esperar(g: any, w: any, x: number, y: number, z: number)
        w.quieto = true
        if Q.obra.fica_dentro then return end -- o vendedor continua na janela do furgao
        if w.estribo and w.pronto and not C.tem(w.h) then entrar(g, w, 1.0); return end -- o gari que acabou ja sobe e espera no estribo
        local function pose() B.cenario(w.h, Q.um(Q.PARADO), 90) end
        local meia = R.tamanho(g.modelo)
        local gx, gy = B.onde(g.h)
        if g.calcada == nil then -- a quantos metros do meio do carro da para esperar em cima da calcada (depois da faixa de estacionamento, se houver)
            local q = g.vaga
            local c = if q.bx and gx then R.calcada({ x = q.bx, y = q.by, z = q.z, r = q.r }) else nil
            g.calcada = if c then (q.bx - gx) * cos(q.r) + (q.by - gy) * sin(q.r) + c + 0.7 else false
        end
        local r = R.rumo_de(g.h)
        local ali = if gx then (x - gx) * cos(r) + (y - gy) * sin(r) else 0
        if R.na_pista(x, y, z) or (g.calcada and ali < g.calcada - 1.2) then
            local frente = 1.4 - (w.banco + 1) * 1.15
            local ax, ay = Q.do_carro(g, meia + 0.2, frente)
            for _, l in ipairs({ g.calcada or meia + 0.95, meia + 0.95 }) do
                local tx, ty, tz = Q.do_carro(g, l, frente)
                if l < meia + 0.5 or l > 8.5 or R.na_pista(tx, ty, tz) and l ~= g.calcada or not B.livre(ax, ay, tz + 0.9, tx, ty, tz + 0.9) then continue end
                local rx, ry
                if #g.gente > 1 then rx, ry = Q.do_carro(g, l - 0.5, 0.85) else rx, ry = Q.obra.x, Q.obra.y end -- quem espera conversa em roda, em vez de olhar para a lataria
                local t = { tipo = "esperar", interna = true, x = tx, y = ty, z = B.chao(tx, ty, tz + 1) or tz, ox = rx, oy = ry, seg = 0.4, chega = 0.8, sem_parar = true, ao_chegar = pose }
                dar(w, t, x, y, z)
                w.quieto = true
                return
            end
        end
        pose()
    end
    local function cuidar_pessoa(g: any, w: any)
        if B.agora < w.prox then return end
        w.prox = B.agora + 0.25
        local x, y, z = B.onde(w.h)
        if not x or not B.existe(w.h) then w.pronto, w.tarefa = true, nil; return end
        if sim("ENTITY::IS_ENTITY_DEAD", w.h) then Q.debandar("alguem se feriu"); return end
        if sim("PED::IS_PED_FLEEING", w.h) then
            if g.sirene and (w.sustos or 0) < 4 then -- bombeiro e socorrista: um estouro assusta, mas ninguem vai embora (visto em 27/12/2026: o segundo carro explodiu e os tres correram)
                w.sustos, w.calma, w.tombo, w.por_susto = (w.sustos or 0) + 1, nil, B.agora, true
                calma(w, true)
                nat("TASK::CLEAR_PED_TASKS", "h,b,b->", w.h, false, false)
                w.prox = B.agora + 0.9
                return
            end
            Q.debandar("a equipe se assustou")
            return
        end
        if w.fica then w.prox = B.agora + 0.6; return end
        if w.estribo and E.esta(w.h) then w.pronto = w.pronto or w.tarefa == nil; return end -- ainda descendo, ou ja subiu para esperar os outros
        local t, levantou = w.tarefa, false
        if w.tombo then -- espera ele se levantar e retoma o que fazia, do ponto onde parou
            if B.agora - w.tombo < 0.8 or (B.agora - w.tombo < 12 and (sim("PED::IS_PED_RAGDOLL", w.h) or sim("PED::IS_PED_GETTING_UP", w.h))) then w.prox = B.agora + 0.3; return end
            w.tombo, levantou = nil, true
            if F and F.tombo then F.tombo(w.h) end
            local n = rand(1, 3)
            if w.por_susto then w.por_susto = nil else Q.dizer(w.h, ({ "Ei! Olha por onde anda!", "Tá cego, é? Tem gente trabalhando aqui!", "Quase! Devagar aí!" })[n], ({ "Hey! Watch where you're going!", "You blind? People are working here!", "That was close! Slow down!" })[n]) end
            if t and (t.fase == "virando" or (t.fase == "fazendo" and t.cen)) then
                if t.fase == "fazendo" then t.seg = max(6, t.ate - B.agora) end
                t.fase, t.saiu, t.andou, t.passo, t.longe = nil, B.agora, B.agora, 1, dist(x, y, t.x, t.y)
            end
            if t and t.fase == nil then
                t.reta = nil
                if C.tem(w.h) or not (w.peca or t.leva) then andar(w, t, x, y, z) end -- o que ele levava caiu do lado: primeiro cuida disso (abaixo), sem sair andando por cima
            end
        end
        if t and t.fase == nil and t.leva and not C.tem(w.h) and B.existe(t.leva.h) and (t.leva.vezes or 0) < 3 then -- a caixa (ou o saco) caiu no caminho: volta ate ela, pega do chao e continua
            local c = t.leva
            local bx, by, bz = B.onde(c.h)
            c.vezes = (c.vezes or 0) + 1
            local volta = apanhar_peca("apanhar_carga", nil, c, bx, by, B.chao(bx, by, bz + 0.5) or bz)
            volta.interna = true
            adiar(w, t)
            dar(w, volta, x, y, z)
            return
        end
        -- o cone caiu da mao no caminho. (Quem ja vai apanhar nao recomeca a cada olhada: contava como queda nova, e na terceira a peca virava de ninguem com ele ainda a segurando.
        -- So depois de um tombo confere de novo onde ela foi parar)
        if w.peca and not C.tem(w.h) and (t == nil or (t.fase == nil and (levantou or t.tipo ~= "apanhar_carga"))) then
            local q, o, ja_ia = w.peca, Q.obra, t ~= nil and t.tipo == "apanhar_carga"
            if ja_ia then t, w.tarefa = nil, nil end
            local qx, qy, qz = B.onde(q.h)
            if qx and C.pode() and (ja_ia or (q.quedas or 0) < 3) and dist(x, y, qx, qy) < 6 then -- caiu do lado dele: ele mesmo apanha e continua
                if not ja_ia then q.quedas = (q.quedas or 0) + 1 end
                if t and t.tipo == "cone" then adiar(w, t) end -- (a ida ao carro recomeca do zero)
                local volta = apanhar_peca("apanhar_carga", nil, { h = q.h, tipo = q.tipo, modelo = q.modelo, minha = true }, qx, qy, B.chao(qx, qy, qz + 0.5) or qz)
                volta.interna, w.pronto = true, false
                dar(w, volta, x, y, z)
                return
            end
            -- foi parar longe: fica na lista dos caidos, e alguem apanha
            local alvo = if t and t.tipo == "cone" then t elseif not t and w.depois and w.depois.tipo == "cone" then w.depois else nil
            w.peca = nil
            local bx, by, bz = B.onde(q.h)
            o.caidos = (o.caidos or 0) + 1
            if bx then
                o.lista_cones[if alvo then alvo.k else "caido" .. o.caidos] = { estado = "posto", h = q.h, x = if alvo then alvo.cx or alvo.x else bx, y = if alvo then alvo.cy or alvo.y else by, z = B.chao(bx, by, bz + 0.5) or bz,
                    r = if alvo then alvo.r else nil, raio = if alvo then alvo.raio else nil, modelo = q.modelo, tipo = q.tipo, vezes = 1 }
            end
            if alvo and alvo == w.depois then retomar(w) end
            if alvo and alvo == t then w.tarefa = nil end
            return
        end
        if F and F.caiu and not w.peca and not (t and t.tipo == "apanhar") then
            local volta = apanhar(w)
            if volta then
                if t and not t.interna then adiar(w, t) end -- depois continua o que ia fazer
                w.pronto = false
                B.parar(w.h)
                dar(w, volta, x, y, z)
                return
            end
        end
        if t == nil then
            if w.pronto then
                if not w.peca and not hora_de_recolher(g) then return end
                w.pronto = false
            end
            local volta = if w.recolheu or w.peca then nil else recolher(w)
            local depois = w.depois
            if volta then w.recolheu = true; t = volta -- uma vez por gesto
            elseif w.peca and depois and depois.tipo ~= "cone" and depois.tipo ~= "guardar" and not depois.interna then t = guardar_peca(g, w) or retomar(w) -- com um cone na mao, primeiro guarda (o sinaleiro foi para o posto com ele)
            elseif depois then t = retomar(w)
            elseif w.peca then t = guardar_peca(g, w) or proxima(g, w)
            else t = proxima(g, w) end
            if Q.obra == nil then return end
            if not volta then w.recolheu = nil end
            local antes = if volta or t == "vez" then nil else ajeitar_ferramenta(g, w, t) or buscar_peca(g, w, t)
            if t == "vez" or antes == "vez" then -- tem gente mexendo na carga: espera a vez, com o que tem na mao
                if type(t) == "table" then adiar(w, t) end
                w.prox = B.agora + (fila(g, w, x, y) or 0.6)
                return
            end
            if antes then
                if type(t) == "table" then adiar(w, t) end
                t = antes
            end
            if t == nil or t == "espera" then
                if t == nil then w.pronto = true end
                if not w.quieto then esperar(g, w, x, y, z) end
                w.prox = B.agora + 1.2
                return
            end
            w.quieto, w.fila = nil, nil
            t.fase = nil
            if w.peca and t.tipo == "cone" then levar_peca(w, t) end
            aproximar(t, x, y)
            w.tarefa, t.saiu, t.passo = t, B.agora, 1
            t.px, t.py, t.andou, t.longe = x, y, B.agora, dist(x, y, t.x, t.y)
            if F and t.cen and F.PONTO[t.cen] then t.chega = min(t.chega, 0.6) end -- placa, esmerilhadeira, mangueira: as coisas ja estao no lugar exato
            if F and t.cen and not t.fixo and not t.alvo then F.preparar(w.h, t.cen, t.x, t.y, t.z, B.rumo(t.x, t.y, t.ox or t.x, t.oy or t.y + 1)) end
            if t.fixo or dist(x, y, t.x, t.y) > t.chega then if not t.fixo then andar(w, t, x, y, z) end end
            return
        end
        if t.fase == nil then
            if t.tipo == "cone" and w.peca and B.agora >= (t.olha_carro or 0) then
                t.olha_carro = B.agora + 0.4
                local o = Q.obra
                local ultimo = o.grupos[#o.grupos]
                if trancado(o, if ultimo.chegou then ultimo else g, t.k) then -- um carro parou ali enquanto ele vinha com o cone: espera do lado ele ir, como na vida real
                    t.esperou = t.esperou or B.agora
                    if B.agora - t.esperou > 45 then -- nao vai: guarda este cone no carro, e tenta de novo mais tarde
                        o.lista_cones[t.k], w.tarefa = nil, nil
                        return
                    end
                    w.prox = B.agora + (fila(g, w, x, y) or 0.5)
                    return
                elseif t.esperou then
                    t.esperou, w.fila = nil, nil
                    dar(w, t, x, y, z)
                    return
                end
            end
            if t.alvo then -- vai atras de alguem que se mexe
                local ax, ay = B.onde(t.alvo)
                if ax then t.x, t.y = ax + (t.dx or 0), ay + (t.dy or 0) end
            end
            if t.coisa and t.cx and B.agora >= (t.olha or 0) then -- a coisa pode ter sido empurrada por um carro enquanto a pessoa vinha
                t.olha = B.agora + 0.5
                local cx, cy, cz = B.onde(t.coisa)
                if cx and dist(cx, cy, t.cx, t.cy) > 0.25 and B.vel(t.coisa) < 0.4 then
                    t.cx, t.cy, t.z, t.reta, t.passo = cx, cy, B.chao(cx, cy, cz + 0.6) or t.z, nil, 1
                    aproximar(t, x, y)
                    t.andou, t.saiu, t.longe = B.agora, B.agora, dist(x, y, t.x, t.y)
                    andar(w, t, x, y, z)
                end
            end
            if t.desvia then t.desvia, t.reta = nil, nil; andar(w, t, x, y, z) end -- caiu alguma coisa por ali: confere o caminho de novo
            local d, demorou = dist(x, y, t.x, t.y), B.agora - t.saiu
            if dist(x, y, t.px, t.py) > 0.6 then t.px, t.py, t.andou = x, y, B.agora end
            if t.abre and d < 1.8 then Q.portas(g, true) end -- quem chega primeiro abre
            local passou = t.via ~= nil and (dist(x, y, t.via[1], t.via[2]) < 0.6 or B.agora - t.andou > 2.5)
            if passou then t.via = if t.rota then table.remove(t.rota, 1) else nil end
            if t.justo and not t.reta and not t.via and d < 2.6 and d > t.chega and not carro_no_caminho(x, y, t.x, t.y) and not cone_no_caminho(x, y, t.x, t.y) then -- os ultimos passos vao direto ao ponto
                t.reta = true
                B.ir_reto(w.h, t.x, t.y, t.z, 1, B.rumo(t.x, t.y, t.ox or t.x, t.oy or t.y + 1))
                if t.ao_alinhar then t.ao_alinhar() end
            elseif passou then andar(w, t, x, y, z) end
            local parado = B.agora - t.andou -- ha quanto tempo nao sai do lugar
            local rodeia = demorou > 20 + t.longe * 1.6 -- anda, anda e nao chega
            local chegou = t.fixo or d <= t.chega or (parado > 2.5 and d < t.chega + 1.6)
            if t.justo then chegou = d < 0.08 or (d < 0.5 and B.vel(w.h) < 0.12) or (parado > 2.5 and d < 0.8) end -- em cima do ponto, ja parado
            if chegou and t.de_tras and not t.reta and (t.voltas or 0) < 2 then -- veio pelo lado, com o cavalete ainda em pe: recua uns passos e vem reto, deitando ele no caminho
                t.voltas = (t.voltas or 0) + 1
                t.via, t.passo, t.andou, t.saiu, t.longe = t.de_tras, 1, B.agora, B.agora, 4
                andar(w, t, x, y, z)
            elseif chegou then
                local ox, oy = t.ox or t.x, t.oy or t.y
                -- vira de frente para o servico andando nos proprios pes, e so depois comeca o gesto
                if not t.fixo and dist(x, y, ox, oy) > 0.4 and abs(R.volta(R.rumo_de(w.h) - B.rumo(x, y, ox, oy))) > 0.3 then
                    t.fase, t.ate, w.prox = "virando", B.agora + 1.5, B.agora + 0.4
                    B.virar_para(w.h, ox, oy, z, 1300)
                else comecar_gesto(w, t) end
            elseif t.passo == 1 and (parado > 6 or rodeia) then -- nao achou caminho: tenta do outro jeito
                t.passo, t.andou = 2, B.agora
                B.ir(w.h, t.x, t.y, t.z, if t.corre then 2 else 1)
            elseif t.passo == 2 and (parado > 7 or demorou > 30 + t.longe * 1.6) then
                t.passo, t.andou = 3, B.agora
                if not B.a_vista(x, y, z, 1.5) and not B.a_vista(t.x, t.y, t.z, 1.5) then -- ninguem esta olhando: ja esta la
                    nat("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", w.h, t.x, t.y, t.z + 1, false, false, false, 0)
                else B.ir_reto(w.h, t.x, t.y, t.z, 1) end
            elseif t.passo == 3 and (parado > 8 or demorou > 42 + t.longe * 1.6) then -- nao da para chegar ali: desiste desta e segue
                w.tarefa = nil
                terminou(g, w, t, true)
            end
        elseif t.fase == "virando" then
            local ox, oy = t.ox or t.x, t.oy or t.y
            if B.agora >= t.ate or abs(R.volta(R.rumo_de(w.h) - B.rumo(x, y, ox, oy))) < 0.16 then comecar_gesto(w, t) else w.prox = B.agora + 0.1 end
        else
            if t.ver then t.ver(t) end
            if t.basta and B.agora - t.desde > 6 and t.basta() then t.ate = min(t.ate, B.agora) end -- ex.: o homem da placa sai quando os outros ja acabaram
            if B.agora >= t.ate or t.acabou then -- t.acabou: a tarefa avisa sozinha que terminou
                w.tarefa = nil
                if not t.sem_parar then B.parar(w.h) end -- sem_parar: segue com a caixa nas maos
                terminou(g, w, t, false)
            elseif t.ver then w.prox = B.agora + 0.1 end
        end
    end
    -- quem ja estava no local quando o carro chega (o mestre da obra): nasce fora da sua vista, na calcada, e vem andando
    local function chamar_a_pe(o: any, g: any)
        local e = o.a_pe
        if not e or e.veio or e.pedido or g.n ~= (o.grupo_cones or 1) or #g.gente == 0 or B.agora < (e.prox or 0) or B.criando() > 0 or (g.chegou and B.agora - g.chegou > 45) then return end
        e.prox = B.agora + 1.5
        for _, d in ipairs({ 0, 13, -13, 24, -24, 36, -36 }) do
            local x, y, z, r = e.lugar(d)
            if x and dist(x, y, eu.x, eu.y) > 14 and not B.olhando(x, y, z) then
                e.pedido = true
                B.pessoa(Q.um(o.roupa[e.papel]), x, y, z + 0.6, r, function(p)
                    e.pedido = nil
                    if not p then return end
                    if Q.obra ~= o or g.fase == "acabou" then B.apagar(p); return end
                    e.veio = true
                    local w: any = { h = p, papel = e.papel, banco = #g.papeis - 1, a_pe = true, prox = 0, feitos = 0 }
                    table.insert(g.gente, w)
                    calma(w, true)
                    local px, py, pz, _ = e.lugar(0)
                    if px then dar(w, { tipo = "ver", x = px, y = py, z = pz, ox = o.x, oy = o.y, cen = e.cen, seg = 400, chega = 1.3, basta = function() return g.chegou ~= nil end }, x, y, z + 1) end
                end, false, true)
                return
            end
        end
    end
    local function cuidar_grupo(g: any)
        local o = Q.obra
        if g.fase == "espera" then criar(g); return end
        if g.fase == "acabou" or g.fase == "criando" then
            if g.fase == "criando" and B.agora - g.t0 > 40 then g.fase = "acabou" end
            return
        end
        if not B.existe(g.h) then g.fase = "acabou"; for _, w in ipairs(g.gente) do B.soltar(w.h) end; return end
        if eu.carro == g.h then Q.debandar("levaram o carro da equipe"); return end
        local x, y = B.onde(g.h)
        x = x or 0
        if o.a_pe and g.fase ~= "vestindo" and g.fase ~= "guardando" and g.fase ~= "voltando" and g.fase ~= "saindo" then
            chamar_a_pe(o, g)
            if not g.chegou then
                for _, w in ipairs(g.gente) do if w.a_pe and w.tarefa then cuidar_pessoa(g, w); break end end -- anda ate o lugar e espera o caminhao
                if Q.obra ~= o then return end
            end
        end
        if g.fase == "vestindo" then
            if B.agora - g.t0 > 0.55 then vestir(g) end
        elseif g.fase == "embarcando" then
            if g.faltam <= 0 then
                if #g.gente == 0 then g.fase = "acabou"; B.apagar(g.h); return end
                g.sentou = g.sentou or B.agora
                local faltou = false
                for _, w in ipairs(g.gente) do if de_fora(g, w) then faltou = true end end
                if faltou and B.agora - g.sentou < 4 then
                    if B.agora > (g.prox_sentar or 0) then
                        g.prox_sentar = B.agora + 0.6
                        for _, w in ipairs(g.gente) do if de_fora(g, w) then sentar(g, w) end end
                    end
                    return
                end
                if no_banco(g, -1) == nil then g.fase = "saindo"; g.t0 = B.agora - 80; log("sem motorista no " .. g.modelo); return end
                if g.estribo and B.agora - g.sentou < 5 then -- os pes de cada um no degrau antes de sair rodando
                    for _, w in ipairs(g.gente) do if w.estribo and not E.firme(w.h) then return end end
                end
                g.fase, g.t0 = "dirigindo", B.agora
                sirene(g, "correndo")
                g.viagem = R.viagem(g.h, g.gente[1].h, g.vaga, { vel = if g.sirene then 19 else (o.vel or 11.5), vel_perto = if g.sirene then 9 else math.min(o.vel or 7, 7), sirene = g.sirene, modelo = g.modelo, vaga_o = g.vaga_o })
            end
        elseif g.fase == "dirigindo" then
            local r = R.cuidar(g.viagem)
            if r == "parou" and o.servico and not g.sirene and abs(g.viagem.lado or 0) > 4.2 then r = "nao deu"; log(string.format("%s: parou no meio da rua, a %.1f m da beira", g.modelo, abs(g.viagem.lado))) end -- servico comum so se faz encostado
            if r ~= "parou" and r ~= "nao deu" and o.duas_maos and #o.grupos == 1 and (g.viagem.d or 0) > (if g.sirene then 150 else 90) and B.agora - (g.viagem.parado or B.agora) > 45 then r = "nao deu" end -- fim de uma fila longa: outra equipe vem pela outra mao
            if r == "nao deu" and o.duas_maos and g.vaga then o.falhou_rumo = g.vaga.r end
            if r == "parou" then
                g.vaga = g.viagem.vaga
                sirene(g, "parado")
                g.fase, g.t0, g.ax, g.ay = "parando", B.agora, x, y
                if not Q.quieta then
                    log(string.format("%s encostou (%s): a %.1f m da vaga, %.1f m para o lado, %.0f graus torto, em %.0f s; do ultimo sinal %.0f m, falta de folga na esquina %.0f m", g.modelo, tostring(g.viagem.como), g.viagem.falta, g.viagem.lado,
                        math.deg(g.viagem.torto), B.agora - g.viagem.t0, g.vaga.antes or 99, g.vaga.aperto or 0))
                end
            elseif r == "nao deu" then -- preso no transito: segue a vida
                log(string.format("%s nao chegou (faltavam %.0f m; parado %.0f s em %.0f %.0f)", g.modelo, g.viagem.d or -1, B.agora - (g.viagem.parado or B.agora), x, y or 0))
                sirene(g, nil)
                ir_embora(g)
                g.fase, g.t0 = "saindo", B.agora
                g.sx, g.sy = x, y -- continua preso? Vira um carro a mais na fila, e a outra equipe ja pode sair
            end
        elseif g.fase == "parando" then
            if B.vel(g.h) < 0.25 and B.agora - g.t0 > 0.6 or B.agora - g.t0 > 5 then
                g.ax, g.ay = x, y
                if o.fica_dentro then -- atende de dentro do carro (sorvete)
                    g.fase, g.t0, g.chegou = "servico", B.agora, B.agora
                    if o.ao_parar then B.parte("ao parar", o.ao_parar, o, g) end
                    return
                end
                for _, w in ipairs(g.gente) do
                    calma(w, true)
                    if w.estribo then E.descer(w.h, o.desce and o.desce.x, o.desce and o.desce.y)
                    elseif not w.a_pe and not w.fica and not sim("PED::IS_PED_ON_FOOT", w.h) then nat("TASK::TASK_LEAVE_VEHICLE", "h,h,i32,h,u64,i32->", w.h, g.h, 0, B.NADA, 0, 0) end
                end
                g.fase, g.t0 = "descendo", B.agora
            end
        elseif g.fase == "descendo" then
            local a_pe = true
            for _, w in ipairs(g.gente) do if not w.fica and B.existe(w.h) and (E.esta(w.h) or not sim("PED::IS_PED_ON_FOOT", w.h)) then a_pe = false end end
            local passo = if a_pe or not g.sirene or B.agora - g.t0 < 4.5 then 0 elseif B.agora - g.t0 < 8.5 then 1 else 2
            if passo > 0 and passo ~= g.porta then -- porta travada pelo carro ao lado, numa fila (visto em 27/12/2026: chegaram e ficaram sentados la dentro): tenta pelo outro lado, e no fim sai de vez
                g.porta = passo
                for _, w in ipairs(g.gente) do
                    if not w.fica and not w.a_pe and not w.estribo and B.existe(w.h) and not sim("PED::IS_PED_ON_FOOT", w.h) then nat("TASK::TASK_LEAVE_VEHICLE", "h,h,i32,h,u64,i32->", w.h, g.h, if passo == 1 then 262144 else 16, B.NADA, 0, 0) end
                end
            end
            if (a_pe and B.agora - g.t0 > 1.5) or B.agora - g.t0 > (if g.sirene then 11 else 9) then
                g.porta = nil
                for _, w in ipairs(g.gente) do if E.esta(w.h) then E.largar(w.h) end end
                g.fase, g.t0, g.chegou = "servico", B.agora, B.agora
                if g.portas and g.sirene then Q.portas(g, true) end -- a ambulancia ja chega abrindo; nos outros, abre quem vai buscar alguma coisa
                if o.ao_parar then B.parte("ao parar", o.ao_parar, o, g) end
            end
        elseif g.fase == "servico" then
            g.vez = (g.vez or 0) % #g.gente + 1
            cuidar_pessoa(g, g.gente[g.vez])
            if Q.obra ~= o then return end
            socorrer_cone(g)
            if Q.obra ~= o then return end
            if B.agora - g.t0 > (o.teto or 420) then for _, w in ipairs(g.gente) do w.fim = true end end -- passou da hora: acaba o que esta fazendo, recolhe os cones e vai
            local prontos = true
            for _, w in ipairs(g.gente) do if not w.pronto or w.tarefa then prontos = false end end
            if not prontos then g.liberado = nil elseif not g.liberado then g.liberado = B.agora end
            if (g.liberado and B.agora - g.liberado > 1.5 and not (o.segurar and o.segurar(o, g))) or B.agora - g.t0 > (o.teto or 420) + 130 then
                local espera = 0
                for _, w in ipairs(g.gente) do if not E.esta(w.h) then espera = math.max(espera, B.guardar(w.h)) end end -- o que usaram no chao some aos poucos
                g.fase, g.t0 = "guardando", B.agora + espera
            end
        elseif g.fase == "guardando" then
            if B.agora >= g.t0 and not (R.ocupado() and B.agora - g.t0 < 12) then -- (com um carro passando agora, ninguem anda para o meio da rua: esperam ele ir)
                if o.antes_de_ir then B.parte("antes de ir", o.antes_de_ir, o, g) end
                Q.portas(g, false)
                for i = #g.gente, 1, -1 do
                    local w = g.gente[i]
                    if w.a_pe then -- o mestre se despede e vai embora a pe
                        table.remove(g.gente, i)
                        calma(w, false)
                        if B.existe(w.h) then
                            Q.dizer(w.h, Q.um({ "Até amanhã, pessoal!", "Bom trabalho, gente. Até mais!", "Fechou. Amanhã a gente continua." }), Q.um({ "See you tomorrow, guys!", "Good work, everybody. Later!", "That's a wrap. Same time tomorrow." }), 18)
                            B.passear(w.h)
                            B.soltar(w.h)
                        end
                    elseif not o.fica_dentro and not w.fica then
                        local px, py = B.onde(w.h)
                        entrar(g, w, if px and dist(px, py, x :: number, y) > 22 then 2.0 else 1.0) -- o caminhao ficou la atras da fila: volta correndo
                    end
                end
                g.fase, g.t0 = "voltando", B.agora
            end
        elseif g.fase == "voltando" then
            for _, w in ipairs(g.gente) do if w.deixa_passar and not R.ocupado() then entrar(g, w, w.deixa_passar) end end
            local dentro = true
            for _, w in ipairs(g.gente) do if de_fora(g, w) then dentro = false end end
            local t = B.agora - g.t0
            if (dentro and t > 1.2) or t > 23 then
                if not dentro and t < 60 then -- na sua frente ninguem aparece sentado de repente: vai de novo ate a porta, mais depressa
                    local visto = false
                    for _, w in ipairs(g.gente) do
                        local px, py, pz = B.onde(w.h)
                        if px and de_fora(g, w) and B.a_vista(px, py, pz, 1) then visto = true end
                    end
                    if visto then
                        if B.agora > (g.prox_entrar or 0) then
                            g.prox_entrar = B.agora + 14
                            for _, w in ipairs(g.gente) do if de_fora(g, w) then entrar(g, w, 2.0) end end
                        end
                        return
                    end
                end
                if not dentro then -- alguem ficou preso do lado de fora: senta sozinho, sem ficar para tras
                    for _, w in ipairs(g.gente) do if de_fora(g, w) then sentar(g, w) end end
                end
                if not g.partindo then g.partindo = B.agora; Q.portas(g, false) end
                if R.ocupado() and #g.leva == 0 and B.agora - g.partindo < 14 then return end -- alguem esta passando do lado dele agora: espera, como qualquer motorista
                sirene(g, if #g.leva > 0 then "correndo" else nil) -- levando alguem para o hospital
                for _, w in ipairs(g.gente) do if not w.estribo then calma(w, false) end end -- de volta ao transito, cada um reage como qualquer motorista
                ir_embora(g)
                g.fase, g.t0 = "saindo", B.agora
                g.sx, g.sy = x, y
            end
        elseif g.fase == "saindo" then
            local preso = g.sx ~= nil and #g.leva == 0 and B.agora - g.t0 > 18 and dist(x :: number, y, g.sx, g.sy) < 5 -- a rua a frente esta fechada (carros batidos): segue no transito como os outros, e quem vem limpar ja pode vir
            if dist(x :: number, y, eu.x, eu.y) > 170 or preso or B.agora - g.t0 > 90 then
                sirene(g, nil)
                soltar_grupo(o, g)
                g.fase = "acabou"
            end
        end
    end
    -- um carro do transito esbarrou em alguem da equipe (e nao foi o seu): ele se levanta, reclama e volta ao servico. So a pancada feia manda todos embora
    local function esbarrao(w: any, vida: number): boolean
        local ok, carro = nat("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ANY_VEHICLE", "h->b", w.h)
        local x, y = B.onde(w.h)
        if not (ok and carro == true) or not x or (eu.carro and dist(x, y, eu.x, eu.y) < 14) or sim("ENTITY::IS_ENTITY_DEAD", w.h) then return false end
        nat("ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY", "h->", w.h)
        return vida > (w.cheia or vida) * 0.7
    end
    -- quem esta calmo nao foge sozinho do que o jogo mostraria a ele: arma apontada e agressao sao vistas aqui
    local function perigo(o: any, perto: boolean): string?
        local okid, pid = nat("PLAYER::PLAYER_ID", "->i32")
        for _, g in ipairs(o.grupos) do
            for _, w in ipairs(g.gente) do
                if w.calma and B.existe(w.h) then
                    local wx, wy = B.onde(w.h)
                    if wx then proteger(w, wx, wy) end
                    if not w.tombo and not w.estribo and sim("PED::IS_PED_RAGDOLL", w.h) then w.tombo, w.por_susto = B.agora, g.sirene or nil end -- um esbarrao que nao feriu: levanta, reclama e retoma o servico
                    local ok, vida = nat("ENTITY::GET_ENTITY_HEALTH", "h->i32", w.h)
                    if ok and type(vida) == "number" then
                        w.cheia = w.cheia or vida
                        if w.vida and vida < w.vida - 8 then
                            local estouro = false -- ao lado de um incendio, quem fere bombeiro e o fogo ou outro carro que explode: ele cai, se levanta e volta (visto em 27/12/2026: foram todos embora)
                            if g.sirene and vida > w.cheia * 0.35 and B.agora - eu.tiro > 8 and not sim("ENTITY::IS_ENTITY_DEAD", w.h) then
                                local okv, voce = nat("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY", "h,h,b,b->b", w.h, eu.jog, true, true)
                                local x, y, z = B.onde(w.h)
                                if x and not (okv and voce == true) then
                                    local okf, n = nat("FIRE::GET_NUMBER_OF_FIRES_IN_RANGE", "v3,f32->i32", x, y, z, 35.0)
                                    estouro = okf and type(n) == "number" and n > 0
                                end
                            end
                            if not estouro and not esbarrao(w, vida) then return "alguem foi agredido" end
                            w.tombo = B.agora
                            if estouro then w.por_susto = true end
                            if w.peca then
                                o.no_chao = { h = w.peca.h, ate = B.agora + 12 }
                                for _, v in ipairs(g.gente) do if v ~= w and v.tarefa and v.tarefa.fase == nil then v.tarefa.desvia, v.prox = true, 0 end end
                            end
                            log(string.format("%s em %s: vida %.0f de %.0f", if estouro then "um estouro pegou" else "um carro esbarrou", w.papel or "?", vida, w.cheia))
                        end
                        w.vida = vida
                    end
                    local ok2, mira = false, nil :: any
                    if perto then ok2, mira = nat("PLAYER::IS_PLAYER_FREE_AIMING_AT_ENTITY", "i32,h->b", if okid and type(pid) == "number" then pid else 0, w.h) end
                    if ok2 and mira == true then return "arma apontada" end
                end
            end
        end
        return nil
    end
    -- calma para uma equipe trabalhar? (tempo severo, tiro, policia atras de voce e missao = nao)
    function Q.calmo(seg_sem_tiro: number?): boolean
        local ev = B.E
        return ev.missao ~= true and eu.procurado == 0 and B.agora - eu.tiro > (seg_sem_tiro or 35) and (ev.tornado or 1e6) > 5000 and (ev.furacao or "") == ""
            and (ev.vento or 0) < 17
    end
    local function cuidar_transito(o: any)
        local g = o.grupos[#o.grupos]
        if g.fase == "saindo" or g.fase == "acabou" or eu.procurado > 0 or not g.h then return end
        local x, y, z = B.onde(g.h)
        if not x then return end
        if (g.vaga.pista or 9) < 1.1 then return end -- esta na faixa de estacionamento (com os cones, se tiver): ninguem precisa parar
        local fim = g.vaga.comp + (g.vaga.cauda or 0) -- do meio do carro ao fim da traseira
        local r = R.rumo_de(g.h)
        local lixo, cones = o.grupos[1].estribo == true, o.cones or 0
        local fundo = fundo_de(g)
        local jeito: any = { meia = g.vaga.meia, traseira = fim, fim = fim, frente = g.vaga.comp, folga = 4.6, espera = 1e9,
            porta = if fundo.portas[1] == 1 then 0.85 else math.clamp(-fundo.para - (g.vaga.cauda or 0), 0, 0.6), -- as portas de tras abertas (ou a tampa) passam da traseira
            faixa = if g.vaga.bx then (g.vaga.bx - x) * cos(r) + (g.vaga.by - y) * sin(r) - 1.75 else 0 }
        for _, q in ipairs(o.grupos) do
            local qx, qy = B.onde(q.h)
            if q ~= g and qx and q.vaga and q.fase ~= "saindo" and q.fase ~= "acabou" then jeito.frente = max(jeito.frente, (qx - x) * -sin(r) + (qy - y) * cos(r) + q.vaga.comp) end
        end
        do -- o servico tambem ocupa a faixa mais adiante? (a obra fica na frente do caminhao)
            for _, q in ipairs(o.tambem or { o }) do
                local ao, la = (q.x - x) * -sin(r) + (q.y - y) * cos(r), (q.x - x) * cos(r) + (q.y - y) * sin(r)
                if abs(la) < 3.2 and ao > 0 and ao < 45 and R.na_pista(q.x, q.y, q.z + 0.3) then jeito.frente = max(jeito.frente, ao + 4.6) end
            end
        end
        if g.fase ~= "dirigindo" and (cones > 0 or jeito.frente > g.vaga.comp + 2) then
            local com_cones = cones > 0 -- (ja enquanto o caminhao encosta: os cones vem logo depois)
            R.guiar(x, y, z, r, g.vaga.meia, if com_cones then g.vaga.comp + 3.9 + (cones - 1) * 2.5 else fim, jeito.frente, if com_cones then 10 else nil) -- (trocar de faixa leva uns 10 m)
        end
        if not g.chegou then -- encostando: quem vem logo atras para uns 5 m antes de onde a traseira vai ficar, em vez de colar no para-choque e nao ter mais como sair (visto no jogo em 25/12/2026)
            local q = g.vaga
            local falta = (q.x - x) * -sin(q.r) + (q.y - y) * cos(q.r) -- quanto o carro da equipe ainda anda
            if (g.fase == "dirigindo" or g.fase == "parando") and falta < 24 and falta > -3 and cos(r - q.r) > 0.9 and abs((q.x - x) * cos(q.r) + (q.y - y) * sin(q.r)) < 5 then
                R.transito(q.x, q.y, z, q.r, fim + 4, false, 3 + rand() * 1.5, 7, falta - fim + 1)
            end
            if g.fase == "parando" or g.fase == "descendo" then R.contornar(x, y, z, r, jeito) end -- e espera a equipe descer
            return
        end
        local bandeira = false
        for _, q in ipairs(o.grupos) do
            for _, w in ipairs(q.gente) do if w.tarefa and w.tarefa.fase == "fazendo" and w.tarefa.cen == "stand_construction_flagger" then bandeira = true end end
        end
        if cones > 0 then
            local faltam = false
            jeito.fim, jeito.folga, jeito.postos = g.vaga.comp + 3.4 + (cones - 1) * 2.5, if o.a_pe then 3.8 else 3, {} -- o homem da placa fica logo depois do ultimo cone; e quem sai dali precisa de espaco para virar sem levar o cone
            for k = 1, cones do
                local c = o.lista_cones[k]
                if c == nil or c.estado == "indo" then faltam = true elseif c.estado == "posto" then table.insert(jeito.postos, { (x - c.x) * -sin(r) + (y - c.y) * cos(r), (c.x - x) * cos(r) + (c.y - y) * sin(r) }) end
            end
            jeito.montando = faltam
        end
        R.transito(x, y, z, r, jeito.fim + jeito.folga, bandeira, if lixo then 8 + rand() * 6 elseif cones > 0 then nil else 2 + rand() * 3)
        -- depois de esperar um pouco, quem ficou atras passa pela outra faixa, um de cada vez. Atras do caminhao de lixo a espera e maior: os garis trabalham ali
        -- e ninguem sai enquanto alguem da equipe anda para a porta do lado da rua
        local volta = g.fase == "voltando" or g.fase == "guardando"
        for _, w in ipairs(g.gente) do if w.estribo == -1 and E.esta(w.h) and not E.em_cima(w.h) then volta = true end end
        jeito.espera = if g.partindo or volta or (o.fechada and o.fechada(o)) then 1e9 elseif lixo then 9 elseif cones > 0 then (if jeito.montando then 0.8 else 3) else 2.5
        R.contornar(x, y, z, r, jeito)
    end
    function Q.cuidar()
        B.parte("carga", C.cuidar)
        if #E.lista > 0 then B.parte("estribo", E.cuidar) end
        B.parte("quem contorna", R.passando)
        if #restos > 0 then B.parte("restos da equipe", cuidar_restos) end
        local o = Q.obra
        if not o then return end
        if B.E.missao == true then Q.debandar("comecou uma missao"); return end
        if B.agora - eu.tiro < 1.5 and dist(eu.x, eu.y, o.x, o.y) < 70 then Q.debandar("tiros por perto"); return end
        if B.agora > (o.prox_perigo or 0) then
            o.prox_perigo = B.agora + 0.4
            local motivo = perigo(o, dist(eu.x, eu.y, o.x, o.y) < 60)
            if motivo then Q.debandar(motivo); return end
        end
        if (o.cones or 0) > 0 or not o.solto then cuidar_transito(o) end
        if o.servico and B.agora > (o.prox_acidente or 0) then -- um acidente ali enquanto a equipe ainda vinha: ela segue em frente
            o.prox_acidente = B.agora + 4
            local vindo = true
            for _, g in ipairs(o.grupos) do if g.chegou or g.fase == "saindo" or g.fase == "acabou" then vindo = false end end
            if vindo and R.acidente(o.x, o.y, o.z, 70) then Q.debandar("houve um acidente ali"); return end
        end
        o.longe = if dist(eu.x, eu.y, o.x, o.y) > 270 then o.longe + B.dt else 0
        o.vez = (o.vez or 0) % #o.grupos + 1
        cuidar_grupo(o.grupos[o.vez])
        if Q.obra ~= o then return end
        local acabou, foram = true, false
        for _, g in ipairs(o.grupos) do
            if g.fase ~= "acabou" then acabou = false end
            if g.chegou then foram = true end
        end
        if acabou or o.longe > 25 or B.agora - o.desde > (o.teto or 420) + 340 then
            log(string.format("%s: terminou em %.0f s%s", o.tipo, B.agora - o.desde, if not foram then " (ninguem chegou)" elseif acabou then "" elseif o.longe > 25 then " (voce ja estava longe)" else " (passou da hora)"))
            Q.obra = nil
            recolher_tudo(o, foram and o.longe <= 25)
        end
    end
    return Q
end
