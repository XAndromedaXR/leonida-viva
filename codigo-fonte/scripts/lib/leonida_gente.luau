-- Leonida Viva: quem e cada morador (24/12/2026). Usada pelo leonida_moradores.
-- Nome e sobrenome conforme a origem da familia, quem mora com quem (casal, filho, pai, mae, colegas), idade,
-- emprego com o uniforme que o jogo tem, jeito de ser, um gosto que aparece no que a pessoa faz, e falas proprias.
-- Tudo sai de um sorteio fixo por pessoa: a Rosa do 3o andar e sempre a mesma Rosa.
--   local Quem = require("leonida_gente")(sorte, T)
return function(sorte: (number, number) -> number, T: (string, string) -> string): any
    local floor, max, min = math.floor, math.max, math.min
    local Q: any = {}
    local function lista(s: string): { string } return string.split(s, " ") end
    local function um_de(l: { any }, s: number): any return l[floor(s * #l) + 1] or l[1] end

    -- ------------------------------------------------------------------ nomes, por origem da familia
    local NOMES: { [string]: any } = {
        latina = {
            f = lista("Marta Rosa Carmen Yolanda Luz Camila Sofia Paola Lorena Beatriz Marisol Pilar Valeria Ximena Daniela Graciela Ileana Mercedes Caridad Odalys Yanet Alina Teresa Noemi Elena Miriam Isabel Lourdes"),
            m = lista("Carlos Hector Luis Omar Jorge Manny Diego Raul Felipe Ernesto Javier Orlando Rolando Ulises Yordan Alexis Julio Rigoberto Mauricio Pablo Esteban Nelson Reinaldo Arturo Ramiro Fidel Osvaldo Tito"),
            s = lista("Perez Rodriguez Garcia Hernandez Gonzalez Fernandez Diaz Valdes Medina Acosta Herrera Suarez Fuentes Montero Rivas Cabrera Quintero Batista Morales Soto Vega Alonso Castillo Guerra"),
        },
        anglo = {
            f = lista("Ashley Megan Dana Amber Heather Tiffany Wanda Brenda Joyce Renee Kelly Linda Peggy Courtney Paige Holly Donna Lauren Debbie Erin"),
            m = lista("Mike Tony Kevin Ray Eddie Walter Chris Frank Vince Gus Pete Wilson Randy Doug Kyle Travis Hank Roy Cody Earl Scott Glenn"),
            s = lista("Miller Baker Cooper Turner Parker Collins Murphy Reed Hayes Sullivan Foster Griffin Palmer Boyd Fletcher Nolan Harper Dalton Pruitt Wade"),
        },
        negra = {
            f = lista("Keisha Denise Tasha Gloria Shanice Ebony Monique Jasmine Yvette Tanya Nia Imani Loretta Regina Vanessa Simone"),
            m = lista("Darnell Andre Marcus Otis Terrence Dwayne Jamal Reggie Malik Curtis Leon Isaiah Cedric Desmond Lamar Clarence"),
            s = lista("Washington Jefferson Robinson Coleman Brooks Banks Freeman Dawson Gaines Booker Simmons Whitfield Mosley Bryant"),
        },
        haitiana = {
            f = lista("Nadege Mirlande Fabiola Guerda Claudette Ketly Islande Josette Roseline Marjorie"),
            m = lista("Jean Wilner Emmanuel Frantz Stanley Fritz Jacques Evens Ronald Gerard"),
            s = lista("Baptiste Toussaint Charles Joseph Desir Etienne Duval Laurent Augustin Moise"),
        },
        brasileira = {
            f = lista("Juliana Patricia Fernanda Leticia Renata Aline Bruna Simone Marcia Luciana"),
            m = lista("Bruno Thiago Rodrigo Marcelo Gustavo Leandro Caio Fabio Sergio Wagner"),
            s = lista("Silva Souza Oliveira Santos Pereira Ribeiro Barbosa Cardoso Moura Teixeira"),
        },
    }
    local function origem(s: number): string
        return if s < 0.44 then "latina" elseif s < 0.70 then "anglo" elseif s < 0.86 then "negra" elseif s < 0.95 then "haitiana" else "brasileira"
    end

    -- ------------------------------------------------------------------ gosto e jeito
    local GOSTOS = { "cafe", "cigarro", "celular", "leitura", "fotos", "treino", "danca", "pesca", "plantas", "religiao", "preguica", "curioso", "escrita", "futebol", "cozinha", "musica" }
    local JEITOS = { "alegre", "reservado", "ranzinza", "apressado", "calmo", "brincalhao", "preocupado", "alegre", "calmo" }
    -- o que cada gosto muda no que a pessoa faz quando esta parada
    local HABITO: { [string]: { [string]: string } } = {
        cafe = { pausa = "stand_drink_cellphone", passear = "stand_drink", porta = "stand_drink", sentar = "sit_ground_drink" },
        cigarro = { pausa = "stand_smoke", passear = "stand_smoke", porta = "stand_smoke", sentar = "sit_ground_smoke", compras = "stand_smoke" },
        celular = { pausa = "stand_cellphone", passear = "stand_cellphone_camera_selfie", porta = "stand_cellphone", sentar = "sit_ground_cellphone", compras = "stand_cellphone" },
        leitura = { pausa = "stand_read_magazine", porta = "stand_read_magazine", sentar = "sit_ground_read_book" },
        fotos = { pausa = "stand_cellphone_camera", passear = "stand_camera_takephoto", porta = "stand_cellphone_camera_overhead", sentar = "kneel_photograph" },
        treino = { pausa = "stand_stretch_arms", passear = "stand_stretch", porta = "stand_squats", sentar = "sit_ground_yoga" },
        danca = { pausa = "stand_dance_latin_low", passear = "stand_dance_latin_low", porta = "stand_dance_latin_med" },
        pesca = { passear = "stand_binoculars", porta = "stand_drink", sentar = "sit_ground_drink" },
        plantas = { porta = "stand_wateringcan_planters", passear = "kneel_inspect_ground", pausa = "stand_drink" },
        religiao = { sentar = "sit_ground_read_book", porta = "stand_read_magazine", pausa = "stand_wait" },
        preguica = { pausa = "stand_stretch_arms", passear = "stand_wait", porta = "stand_armscrossed", sentar = "sit_ground" },
        curioso = { pausa = "stand_inspect", passear = "stand_browse_window", porta = "stand_binoculars", sentar = "sit_ground_cellphone" },
        escrita = { pausa = "stand_write_notebook", porta = "stand_write_notebook", sentar = "stand_write_notebook" },
        futebol = { pausa = "stand_cellphone", passear = "stand_cellphone", porta = "stand_drink", sentar = "sit_ground_cellphone" },
        cozinha = { pausa = "stand_eat_handheldfood", passear = "stand_eat_handheldfood", porta = "stand_eat_handheldfood", sentar = "sit_ground_eat_handheldfood" },
        musica = { pausa = "stand_dance_hiphop_low", passear = "stand_dance_hiphop_low", porta = "stand_dance_hiphop_low", sentar = "sit_ground_cellphone" },
    }
    function Q.habito(m: any, ato: string): string? -- o que esta pessoa, em especial, gosta de fazer aqui
        local h = HABITO[m.gosto]
        return if h then h[ato] else nil
    end

    -- ------------------------------------------------------------------ empregos
    -- { comeca, termina, folga: true = fim de semana, "dom" = domingo, false = dois dias sorteados }
    -- u = uniforme (nome do modelo do jogo), q = quem tem este uniforme, dentro = nao se ve da rua, anda = de porta em porta
    -- essencial = trabalha ate em feriado
    local OFICIO: { [string]: any } = {
        loja_manha = { 6.5, 14.5, false, loja = true },
        loja_tarde = { 14, 22, false, loja = true },
        comercial = { 9, 18, true, u = { "officeworkercasual_00", "officeworkermid_00" }, q = "mf", dentro = true },
        banco = { 8.5, 17, true, u = { "banktellermid_00", "banktellerlow_00" }, q = "mf", dentro = true },
        aula = { 8, 14.5, true, dentro = true },
        professor = { 7.3, 15.8, true, dentro = true },
        bar = { 17.5, 2, false, u = { "barstaffcasual_00", "barstaffmid_00" }, q = "mf", loja = true, essencial = true },
        seguranca = { 20, 5, false, u = { "securityguard_00" }, q = "mf", essencial = true },
        vigia = { 8, 18, false, u = { "securityguard_00" }, q = "mf", essencial = true },
        gari = { 5, 12.5, "dom", u = { "sanitationworker_00" }, q = "mf", essencial = true },
        jardineiro = { 7, 15.5, true, u = { "landscaper_00", "landscaperlow_00" }, q = "m" },
        obra = { 7, 16.5, true, u = { "constructionworker_00", "contractor_00", "construction_uniform_mixed_mid_00" }, q = "m" },
        manutencao = { 8, 17, true, u = { "utilitiesworker_00", "municipalworker_00", "municipalworkerservice_00" }, q = "m" },
        limpeza = { 6, 13, false, u = { "industrialcleaner_00" }, q = "mf" },
        enfermagem = { 7, 19, false, u = { "medicalstaff_00" }, q = "mf", dentro = true, essencial = true },
        carteiro = { 8, 16, "dom", u = { "postalworker_00" }, q = "mf", anda = true },
        entregador = { 9, 18, false, u = { "deliverydriverindependent_00", "deliverydrivercorporate_00", "deliverydriverfood_00" }, q = "m", anda = true },
        mecanico = { 8, 17.5, "dom", u = { "genmech_00" }, q = "mf" },
        taxista = { 6, 17, false, u = { "taxidriver_00" }, q = "m", essencial = true },
        manobrista = { 17, 1, false, u = { "valet_00" }, q = "m", essencial = true },
        hotel = { 7, 16, false, u = { "hotelstaffcasual_00" }, q = "mf", essencial = true },
        motorista = { 5, 14, false, u = { "driverbus_00" }, q = "mf", dentro = true, essencial = true },
        vendedor = { 10, 19, false, u = { "concessionstaff_00", "foodtruckstaff_00" }, q = "mf" },
        fotografo = { 9, 18, false, u = { "photographer_00" }, q = "m", anda = true },
        academia = { 6, 14, "dom", u = { "gymstaffcasual_00" }, q = "mf" },
        fiscal = { 8, 17, true, u = { "parkingattendant_00" }, q = "mf", anda = true },
    }
    Q.OFICIO = OFICIO
    local BALCAO: { [string]: { string } } = { -- uniforme de loja, pelo tipo do lugar
        comida = { "restaurantstaffcasual_00", "kitchenstaffcasual_00" }, cafe = { "baristafranchise_00", "baristahipstaff_00" }, posto = { "gasstation_uniform_mixed_mid_00" },
    }
    Q.FAZ = { -- o que se ve de cada trabalho do lado de fora
        loja = { "stand_sweep_withpushbroom", "stand_clean_window", "stand_clipboard_inventory", "stand_sweep_withstrawbroom" },
        gari = { "stand_sweep_withpushbroom", "stand_grabberarm_pickup_trash", "stand_sweep_withdustpan" },
        jardineiro = { "stand_rake", "stand_leafblower", "stand_hedgeclippers", "stand_wateringcan_planters", "stand_hedgetrimmer", "stand_weedwacker_ground", "stand_hose_lawn", "kneel_weed" },
        obra = { "stand_surveyconstruction", "stand_construction_flagger", "kneel_hammer_ground", "stand_clipboard_inventory", "kneel_inspect_ground", "kneel_anglegrinder_ground" },
        manutencao = { "kneel_inspect_ground", "stand_inspect", "stand_tablet", "kneel_weld_ground", "stand_write_notebook" },
        seguranca = { "stand_guard_unarmed", "stand_guard_unarmed", "stand_cellphone" },
        vigia = { "stand_guard_unarmed", "stand_armscrossed", "stand_guard_unarmed", "stand_write_notebook" },
        limpeza = { "stand_clean_window", "stand_sweep_withdustpan", "stand_mop_floor", "stand_hose_driveway" },
        carteiro = { "stand_clipboard_inventory", "stand_tablet", "stand_browse_lowshelf" },
        entregador = { "stand_tablet", "stand_clipboard_inventory", "stand_cellphone" },
        mecanico = { "kneel_inspect", "stand_inspect", "kneel_anglegrinder_ground", "stand_write_notebook", "stand_drink" },
        taxista = { "stand_smoke", "stand_cellphone", "stand_drink", "stand_read_magazine", "stand_wait" },
        manobrista = { "stand_wait", "stand_guard_unarmed", "stand_armscrossed", "stand_wait" },
        hotel = { "stand_wait", "stand_tablet", "stand_sweep_withstrawbroom", "stand_clipboard_inventory" },
        vendedor = { "stand_wait", "stand_clipboard_inventory", "stand_drink", "stand_wait" },
        fotografo = { "stand_camera_takephoto", "kneel_photograph", "stand_camera_takephoto", "stand_tablet" },
        academia = { "stand_stretch", "stand_squats", "stand_stretch_arms", "stand_burpee", "stand_write_notebook" },
        fiscal = { "stand_write_notebook", "stand_tablet", "stand_inspect", "stand_cellphone_camera" },
    }
    function Q.uniforme(m: any): string? -- modelo com o uniforme do emprego (nil = vai de roupa comum)
        local o = OFICIO[m.oficio or ""]
        if not o then return nil end
        local l, q = o.u, o.q or "mf"
        if not l and o.loja and m.trab then l = BALCAO[m.trab.tipo] end
        if not l or not string.find(q, if m.mulher then "f" else "m", 1, true) then return nil end
        return (if m.mulher then "s_f_x_aa_" else "s_m_x_aa_") .. um_de(l, sorte(m.s, 31))
    end
    -- sorteia o emprego: loja e bar so onde existem; o resto, pelo peso de cada profissao na cidade
    local PESOS = { { "comercial", 15 }, { "obra", 10 }, { "jardineiro", 8 }, { "entregador", 7 }, { "limpeza", 6 }, { "enfermagem", 6 }, { "gari", 5 }, { "manutencao", 5 }, { "hotel", 5 },
        { "professor", 4 }, { "mecanico", 4 }, { "vigia", 4 }, { "taxista", 3 }, { "motorista", 3 }, { "banco", 3 }, { "carteiro", 3 }, { "vendedor", 3 }, { "manobrista", 2 }, { "academia", 2 },
        { "fotografo", 1.5 }, { "fiscal", 1.5 } }
    local soma = 0
    for _, p in ipairs(PESOS) do soma += p[2] end
    function Q.emprego(m: any, c: any, perto_de: (string, number, number, number, number) -> any): (string?, any)
        local s = m.s
        local sorteio = sorte(s, 9)
        if m.idade <= 23 and sorteio < 0.5 then return "aula", nil end
        if sorteio < 0.30 then
            local tipo = um_de({ "comida", "comida", "cafe", "mercado", "posto", "bebidas" }, sorte(s, 11))
            local l = perto_de(tipo, c.x, c.y, 900, sorte(s, 12)) or perto_de("comida", c.x, c.y, 900, sorte(s, 12))
            if l then return (if sorte(s, 13) < 0.55 then "loja_manha" else "loja_tarde"), l end
        elseif sorteio < 0.38 then
            local l = perto_de("bar", c.x, c.y, 900, sorte(s, 12))
            if l then return (if sorte(s, 13) < 0.65 then "bar" else "seguranca"), l end
        end
        local alvo = sorte(s, 32) * soma
        local o = "comercial"
        for _, p in ipairs(PESOS) do
            alvo -= p[2]
            if alvo <= 0 then o = p[1]; break end
        end
        -- quem trabalha para bar, restaurante ou loja fica na porta deles
        local onde: any = nil
        if o == "manobrista" or o == "taxista" then onde = perto_de(if sorte(s, 33) < 0.6 then "comida" else "bar", c.x, c.y, 900, sorte(s, 12))
        elseif o == "vigia" then onde = perto_de("mercado", c.x, c.y, 900, sorte(s, 12))
        elseif o == "mecanico" then onde = perto_de("posto", c.x, c.y, 900, sorte(s, 12)) end
        return o, onde
    end
    function Q.folgas(m: any): { [number]: boolean } -- dias da semana de folga (0 = domingo)
        local f = OFICIO[m.oficio][3]
        if f == true then return { [0] = true, [6] = true } end
        if f == "dom" then return { [0] = true } end
        return { [floor(sorte(m.s, 15) * 7)] = true, [floor(sorte(m.s, 16) * 7)] = true }
    end

    -- ------------------------------------------------------------------ quem mora com quem
    -- cada apartamento tem 3 pessoas: casal com filho crescido ou pai idoso, mae ou pai com os filhos, colegas, ou cada um por si
    local function lar(i: number, ap: number, hotel: boolean): any
        local s = 700000 + i * 32 + ap
        local r = sorte(s, 50)
        local tipo = if hotel then (if r < 0.6 then "casal" else "soltos") elseif r < 0.46 then "casal" elseif r < 0.62 then "mono" elseif r < 0.78 then "colegas" else "soltos"
        local o = origem(sorte(s, 51))
        return { s = s, tipo = tipo, origem = o, sobrenome = um_de(NOMES[o].s, sorte(s, 52)), base = 24 + floor(sorte(s, 53) ^ 1.15 * 50), mulher0 = sorte(s, 54) < 0.5, iguais = sorte(s, 55) < 0.06 }
    end
    -- preenche nome, idade, origem e o papel na casa; sozinho = pessoa de fora da familia (quem veio morar no lugar de alguem)
    function Q.pessoa(m: any, i: number, k: number, hotel: boolean, sozinho: boolean)
        local s = m.s
        local pos = (k - 1) % 3
        local l = lar(i, (k - 1) // 3, hotel)
        if k < 1 or sozinho then l.tipo = "soltos" end
        local o, sobre = l.origem, l.sobrenome
        m.mulher = sorte(s, 1) < 0.5
        m.idade = 19 + floor(sorte(s, 3) ^ 1.25 * 60)
        if l.tipo == "casal" then
            if pos == 0 then m.mulher, m.idade, m.papel = l.mulher0, l.base, "par"
            elseif pos == 1 then
                m.mulher = if l.iguais then l.mulher0 else not l.mulher0
                m.idade, m.papel = max(21, l.base + floor(sorte(s, 3) * 9) - 4), "par"
                if sorte(s, 34) < 0.35 then sobre = um_de(NOMES[o].s, sorte(s, 35)) end -- nem todo casal usa o mesmo sobrenome
            elseif hotel then o, sobre = origem(sorte(s, 36)), nil
            elseif l.base >= 43 then m.idade, m.papel = max(19, l.base - 23 - floor(sorte(s, 3) * 7)), "filho"
            else m.idade, m.papel = min(86, l.base + 23 + floor(sorte(s, 3) * 8)), "avo" end
        elseif l.tipo == "mono" then
            local b = 42 + (l.base - 24) // 2
            if pos == 0 then m.idade, m.papel = b, "cabeca" else m.idade, m.papel = max(19, b - 21 - floor(sorte(s, 3) * 8)), "filho" end
        else
            if l.tipo == "colegas" then m.idade, m.papel = 20 + floor(sorte(s, 3) * 13), "colega" end
            o, sobre = origem(sorte(s, 36)), nil
        end
        local N = NOMES[o]
        m.origem = o
        local nomes = if m.mulher then N.f else N.m
        m.nome = nomes[(i * 7 + k * 11 + floor(sorte(s, 2) * 3)) % #nomes + 1] -- vizinhos de predio nao repetem nome
        m.sobrenome = sobre or um_de(N.s, sorte(s, 35))
        m.gosto, m.jeito = um_de(GOSTOS, sorte(s, 37)), um_de(JEITOS, sorte(s, 38))
        m.niver = 1 + floor(sorte(s, 39) * 365) -- dia do ano em que faz aniversario
        m.fe = if m.gosto == "religiao" then 1 else sorte(s, 41) * (if o == "haitiana" or o == "negra" then 1.15 else 1)
    end
    -- liga as pessoas do mesmo apartamento (l = as que ja foram criadas, na ordem)
    function Q.ligar(l: { any })
        local a, b, c = l[1], l[2], l[3]
        if a and b and a.papel == "par" and b.papel == "par" then a.par, b.par = b, a end
        if c and a then
            if c.papel == "filho" or c.papel == "avo" then
                for _, p in ipairs({ a, b }) do if p and p.papel == "par" then if c.papel == "filho" then p.filho = c else p.pai = c end end end
                if c.papel == "filho" then c.pai = a elseif c.papel == "avo" then c.filho = a end
            end
        end
        if a and a.papel == "cabeca" then
            for _, f in ipairs({ b, c }) do if f and f.papel == "filho" then a.filho = f; f.pai = a end end
        end
    end
    function Q.nome_livre(m: any, usados: { [string]: boolean }) -- outro nome, se o dele ja esta por perto
        local N = NOMES[m.origem]
        local nomes = if m.mulher then N.f else N.m
        local k = table.find(nomes, m.nome) or 1
        for _ = 1, #nomes do
            if not usados[nomes[k]] then break end
            k = k % #nomes + 1
        end
        m.nome = nomes[k]
    end

    -- ------------------------------------------------------------------ o que cada um tem a dizer
    local TRABALHO: { [string]: { { string } } } = {
        loja = { { "Entra, fica à vontade.", "Come on in, look around." }, { "Hoje o movimento tá fraco.", "Slow day today." } },
        bar = { { "Aparece lá mais tarde.", "Swing by later tonight." }, { "Sexta-feira isso aqui ferve.", "This place gets wild on Fridays." } },
        gari = { { "O povo suja, a gente limpa.", "They litter, we clean." }, { "Olha o tanto de copo no chão...", "Look at all these cups..." } },
        jardineiro = { { "Com essa chuva a grama não para de crescer.", "With this rain the grass won't quit growing." }, { "Meio-dia ninguém aguenta esse sol.", "Nobody can take this sun at noon." } },
        obra = { { "Cuidado onde pisa.", "Watch your step." }, { "Era pra ter acabado mês passado.", "This was supposed to be done last month." } },
        manutencao = { { "Amanhã quebra de novo, certeza.", "It'll break again tomorrow, bet." }, { "Quem fez essa fiação, meu Deus...", "Who did this wiring, my God..." } },
        limpeza = { { "Acabei de limpar aí, hein?", "I just cleaned that, you know." } },
        enfermagem = { { "Doze horas de plantão. Só quero minha cama.", "Twelve-hour shift. I just want my bed." }, { "Noite de lua cheia no pronto-socorro... nem te conto.", "Full moon at the ER... don't even ask." } },
        aula = { { "Tenho prova amanhã.", "Got a test tomorrow." }, { "Não estudei nada.", "I didn't study at all." } },
        professor = { { "Trinta provas pra corrigir hoje.", "Thirty tests to grade tonight." } },
        comercial = { { "Reunião que podia ser um e-mail.", "Another meeting that could've been an email." }, { "Faltam {fds} dias pra sexta.", "{fds} days till Friday." } },
        banco = { { "Todo mundo quer empréstimo hoje.", "Everybody wants a loan today." } },
        seguranca = { { "Noite tranquila, por enquanto.", "Quiet night, so far." } },
        vigia = { { "Tô de olho.", "I'm keeping an eye out." } },
        carteiro = { { "Só conta pra pagar, igual todo mês.", "Nothing but bills, same as every month." }, { "O cachorro da casa amarela me odeia.", "The dog in the yellow house hates me." } },
        entregador = { { "Ninguém atende o interfone nesse prédio.", "Nobody ever answers the buzzer here." }, { "Mais dezoito entregas até as seis.", "Eighteen more stops before six." } },
        mecanico = { { "Carro fazendo barulho? Não espera quebrar.", "Car making noise? Don't wait till it breaks." } },
        taxista = { { "Aeroporto a essa hora? Uma hora e meia.", "Airport at this hour? Ninety minutes." }, { "Esses aplicativos acabaram com a praça.", "Those apps killed the taxi business." } },
        manobrista = { { "Hoje estacionei um carro que vale três casas.", "Parked a car today worth three houses." } },
        hotel = { { "Checkout às onze, e sempre tem um que reclama.", "Checkout's at eleven, and there's always one who complains." } },
        motorista = { { "Oito horas de trânsito por dia. Todo dia.", "Eight hours of traffic a day. Every day." } },
        vendedor = { { "Água gelada! Refrigerante!", "Cold water! Soda!" }, { "Tá calor, é bom pros negócios.", "It's hot out. Good for business." } },
        fotografo = { { "A luz tá perfeita agora.", "The light's perfect right now." } },
        academia = { { "Bora treinar? A primeira aula é grátis.", "Wanna train? First class is free." } },
        fiscal = { { "Parou na faixa, é multa.", "Parked on the line, that's a ticket." } },
    }
    local GOSTO: { [string]: { { string } } } = {
        cafe = { { "Sem café eu não funciono.", "I don't function without coffee." }, { "Já é o quarto café de hoje.", "That's my fourth coffee today." } },
        cigarro = { { "Eu sei, preciso parar de fumar.", "I know, I gotta quit smoking." } },
        celular = { { "Você viu esse vídeo?", "Did you see this video?" } },
        leitura = { { "Tô lendo um livro que não dá pra largar.", "I'm on a book I can't put down." } },
        fotos = { { "Fica aí parado, a foto ficou ótima.", "Hold it there, that's a great shot." } },
        treino = { { "Dez quilômetros hoje. Tô morto.", "Six miles today. I'm dead." } },
        danca = { { "Sábado eu vou dançar até cair.", "Saturday I'm dancing till I drop." } },
        pesca = { { "Peguei um robalo desse tamanho ontem.", "Caught a snook this big yesterday." }, { "Maré boa hoje cedo.", "Good tide this morning." } },
        plantas = { { "Minhas orquídeas abriram.", "My orchids finally bloomed." } },
        religiao = { { "Vai com Deus.", "God bless you." }, { "Domingo te espero na igreja.", "I'll see you at church on Sunday." } },
        preguica = { { "Hoje eu não faço nada.", "I'm doing nothing today." } },
        curioso = { { "Você sabe o que tão construindo ali?", "You know what they're building over there?" } },
        escrita = { { "Tô escrevendo uma história sobre essa cidade.", "I'm writing a story about this city." } },
        futebol = { { "Viu o jogo ontem? Que roubo.", "See the game last night? What a robbery." } },
        cozinha = { { "Hoje tem arroz com feijão preto lá em casa.", "Black beans and rice at my place tonight." } },
        musica = { { "Essa música não sai da minha cabeça.", "Can't get this song out of my head." } },
    }
    local JEITO: { [string]: { { string } } } = {
        alegre = { { "Que dia lindo, né?", "Beautiful day, huh?" }, { "Tudo ótimo por aqui!", "Doing great over here!" } },
        reservado = { { "Oi.", "Hi." } },
        ranzinza = { { "Esse trânsito tá cada dia pior.", "Traffic gets worse every day." }, { "No meu tempo não era assim.", "It wasn't like this in my day." } },
        apressado = { { "Tô atrasado, depois a gente fala!", "I'm late, talk later!" } },
        calmo = { { "Sem pressa, a vida é uma só.", "No rush, life's short." } },
        brincalhao = { { "Você tá me seguindo?", "Are you following me?" }, { "Se correr o bicho pega!", "Run and it'll catch you!" } },
        preocupado = { { "Toma cuidado por aí, tá?", "Be careful out there, okay?" } },
    }
    local FESTA: { [string]: { string } } = {
        natal_vespera = { "Boas festas!", "Happy holidays!" }, natal = { "Feliz Natal!", "Merry Christmas!" }, reveillon = { "Feliz Ano-Novo adiantado!", "Happy almost New Year!" },
        ano_novo = { "Feliz Ano-Novo!", "Happy New Year!" }, quatro = { "Feliz 4 de julho!", "Happy Fourth!" }, halloween = { "Feliz Halloween!", "Happy Halloween!" },
        gracas = { "Feliz Ação de Graças!", "Happy Thanksgiving!" }, black_friday = { "Já viu os preços hoje? Loucura.", "Seen the prices today? Crazy." }, namorados = { "Já comprou as flores?", "Got the flowers yet?" },
        super_bowl = { "Vai ver o jogo onde?", "Where you watching the game?" }, pascoa = { "Feliz Páscoa!", "Happy Easter!" }, maes = { "Já ligou pra sua mãe hoje?", "Called your mom today?" },
        pais = { "Hoje eu mando na churrasqueira.", "I'm in charge of the grill today." }, calle = { "Vai no carnaval em Little Cuba?", "Going to the carnival in Little Cuba?" },
        memorial = { "Feriadão! Praia lotada.", "Long weekend! The beach is packed." }, trabalho = { "Feriado, finalmente.", "A day off, finally." }, primavera = { "Essa molecada não dorme.", "These kids never sleep." },
    }
    -- ctx = { h, t, E, amigo, chave, folga, eco, dia_do_ano, semana, molhado, ferido }
    function Q.frase(m: any, ctx: any): string
        local E, h = ctx.E, ctx.h
        local op: { any } = {}
        local function mais(par: { string }, peso: number) table.insert(op, { par[1], par[2], peso }) end
        local function algum(l: { { string } }?, peso: number) if l then mais(l[math.random(1, #l)], peso) end end
        local t = E.temp or 25
        local amigo = ctx.amigo or 0
        -- o que esta acontecendo agora pesa mais
        if (E.falta_furacao or 999) < 60 then mais({ "Já comprou água? O furacão vem aí.", "Got water yet? The hurricane's coming." }, 8) end
        if E.sem_luz == true then mais({ "Tá sem luz aí também?", "Is your power out too?" }, 5) end
        if (E.raio_seg or 1e6) < 60 then mais({ "Esse raio foi pertinho!", "That lightning was close!" }, 5) end
        if ctx.ferido then mais({ "Você tá sangrando! Vai num hospital!", "You're bleeding! Get to a hospital!" }, 9) end
        if ctx.molhado and (E.chuva or 0) < 0.05 then mais({ "Caiu na piscina?", "Fell in the pool?" }, 3) end
        if (E.chuva or 0) > 0.1 then mais({ "Vai se molhar, corre!", "You'll get soaked, run!" }, 4)
        elseif (E.sens or t) > 35 then mais({ "Tá um forno hoje, hein?", "It's an oven out here, huh?" }, 3)
        elseif t < 13 then mais({ "Que frio é esse?", "What is this cold?" }, 4) end
        if (E.poeira or 0) > 0.4 then mais({ "Essa poeira do Saara acaba com o meu carro.", "This Saharan dust is killing my car." }, 3) end
        if (E.sargaco or 0) > 0.6 then mais({ "Tá sentindo esse cheiro? É a alga na praia.", "Smell that? It's the seaweed on the beach." }, 2) end
        if ctx.chave and FESTA[ctx.chave] then mais(FESTA[ctx.chave], 7) end
        -- a vida dele
        if m.niver == ctx.dia_do_ano then mais({ "Hoje é meu aniversário! " .. m.idade .. " anos!", "It's my birthday! " .. m.idade .. " today!" }, 12) end
        if m.luto and (ctx.dia or 0) - (m.luto.dia or -1e9) < 25 then
            mais({ "Ainda não acredito que " .. m.luto.nome .. " se foi.", "I still can't believe " .. m.luto.nome .. " is gone." }, 14)
        end
        if m.novo and (ctx.dia or 0) - m.novo < 30 then mais({ "Mudei pra cá faz pouco tempo.", "I just moved in." }, 6) end
        if m.desempregado then mais({ "Tô procurando emprego. Sabe de alguma coisa?", "I'm looking for work. Heard of anything?" }, 6) end
        if m.ato == "trabalho" or m.ato == "pausa" then
            local o = OFICIO[m.oficio or ""]
            algum(TRABALHO[m.oficio or ""] or (if o and o.loja then TRABALHO.loja else nil), 5)
        end
        if m.ato == "comer_fora" then mais({ "Tá servido?", "Want some?" }, 3) end
        if m.ato == "correr" then mais({ "Bora correr!", "Come run!" }, 5) end
        if (m.sono or 1) < 0.2 and (h < 9 or h > 20) then mais({ "Tô morrendo de sono.", "I'm dead tired." }, 1.6) end
        algum(GOSTO[m.gosto], 1.6)
        algum(JEITO[m.jeito], 2)
        -- a economia do dia
        local eco = ctx.eco
        if eco then
            for _, f in ipairs(eco.falas or {}) do mais({ f[1], f[2] }, f[3]) end -- gasolina, ovo, aluguel, turistas, emprego
            if (eco.falta or 0) > 0.4 then mais({ "Fui no mercado e não tinha mais nada na prateleira.", "Went to the store and the shelves were empty." }, 5) end
            if eco.pagamento == true and m.oficio then mais({ "Caiu o pagamento. Hoje eu janto fora!", "Payday. I'm eating out tonight!" }, 5) end
            if (eco.liquidacao or 0) > 0.15 then mais({ "Tá tudo em promoção no centro.", "Everything's on sale downtown." }, 2) end
        end
        -- so conta da familia para quem ja conhece
        if amigo >= 3 then
            local p, f, v = m.par, m.filho, m.pai
            if p and not p.morto then
                mais({ (if p.mulher then "A " else "O ") .. p.nome .. " mandou um abraço.", p.nome .. " says hi." }, 3)
                mais({ "Se eu esquecer o pão, " .. (if p.mulher then "a " else "o ") .. p.nome .. " me mata.", "If I forget the bread, " .. p.nome .. " will kill me." }, 2)
            end
            if f and not f.morto and f.idade < m.idade then
                mais({ (if f.mulher then "A " else "O ") .. f.nome .. " ainda mora com a gente. " .. f.idade .. " anos!", f.nome .. " still lives with us. " .. f.idade .. " years old!" }, 1.5)
            end
            if v and not v.morto and v.idade > m.idade then
                mais({ "Vou levar " .. (if v.mulher then "a " else "o ") .. v.nome .. " no médico hoje.", "Taking " .. v.nome .. " to the doctor today." }, 1.5)
            end
        end
        if amigo == 2 then mais({ "Prazer, eu sou " .. (if m.mulher then "a " else "o ") .. m.nome .. " " .. m.sobrenome .. ".", "Nice to meet you, I'm " .. m.nome .. " " .. m.sobrenome .. "." }, 14)
        elseif amigo >= 5 then mais({ "Você de novo! Tudo certo?", "You again! All good?" }, 2) end
        if h >= 5 and h < 12 then mais({ "Bom dia!", "Good morning!" }, 2.5) elseif h >= 12 and h < 18 then mais({ "Boa tarde!", "Good afternoon!" }, 2.5) else mais({ "Boa noite!", "Good evening!" }, 2.5) end
        -- sorteio pelo peso, sem repetir a ultima
        local total = 0
        for _, o in ipairs(op) do if o[1] == m.ultima_frase then o[3] = 0 end; total += o[3] end
        local r = math.random() * total
        local e = op[#op]
        for _, o in ipairs(op) do r -= o[3]; if r <= 0 and o[3] > 0 then e = o; break end end
        m.ultima_frase = e[1]
        local fds = tostring((5 - (ctx.semana or 1)) % 7)
        if fds == "0" and string.find(e[1], "{fds}", 1, true) then return T("Hoje é sexta!", "It's Friday!") end
        if fds == "1" and string.find(e[1], "{fds}", 1, true) then return T("Amanhã é sexta.", "Tomorrow's Friday.") end
        return (string.gsub(T(e[1], e[2]), "{fds}", fds))
    end
    return Q
end
