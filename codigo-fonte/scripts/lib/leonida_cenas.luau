-- Leonida Viva: cenas entre pessoas com as animacoes do proprio jogo (24/12/2026).
--   local K = require("leonida_cenas")(B, seguro)
--   K.tocar("abraco", { ele, ela }, x, y, z, rumo, function(certo) ... end)   -- nil se nao couber ali; rumo = para onde o primeiro olha
--   ... , seg, ancora = { x, y, r }) -- a cena acontece numa coisa do mapa (maquina de refrigerante, caixa eletronico)
--   K.cuidar()       -- todo quadro
--   K.parar(cena)    -- interrompe
-- Cada cena tem uma origem comum e uma marca para cada pessoa (tabela MARCAS, medida no proprio jogo). As pessoas
-- andam ate a marca, viram para o lado certo, encaixam os ultimos centimetros e so entao a animacao comeca. Se o chao
-- for torto, se houver algo no meio ou se alguem ficar para tras, a cena nao comeca (ou para na hora).
return function(B: any, seguro: any): any
    local nat, sim, dist, log = B.nat, B.sim, B.dist, B.log
    local abs, sin, cos, max, min, rad, pi = math.abs, math.sin, math.cos, math.max, math.min, math.rad, math.pi
    local PRE = "scripted@non_interactive_events@"
    local K: any = { ativas = {} }
    local D0, D1, D2, D3 = "action_ped_00", "action_ped_01", "action_ped_02", "action_ped_03"
    -- d = pacote, c = parte de cada pessoa, s = segundos, q = quem ("m" homem, "f" mulher, "?" tanto faz), o = objeto que anda junto
    local CENAS: { [string]: any } = {
        beijo = { d = "interaction@prototype@close_goodbye@kiss-cheek@stand@1m_1f", c = { D0, D1 }, s = 6, q = "mf" },
        abraco = { d = "interaction@close_goodbye@warm-embrace@generic@stand@1m_1f", c = { D0, D1 }, s = 7.9, q = "mf" },
        abraco_longo = { d = "interaction@close_goodbye@warm-embrace@generic@stand@1f_1m", c = { D0, D1 }, s = 12.1, q = "fm" },
        carinho = { d = "interaction@couples@tame@stand", c = { "stand_var_02_idle_ped_00", "stand_var_02_idle_ped_01" }, s = 17.2, q = "mf" },
        carinho2 = { d = "interaction@couples@tame@stand", c = { "stand_var_04_idle_ped_00", "stand_var_04_idle_ped_01" }, s = 17.2, q = "mf" },
        pose = { d = "ped@tourist@pose_for_photo", c = { "generic_happy_ped_00", "generic_happy_ped_01" }, s = 11.8, q = "fm" },
        foto = { d = "pose_for_photo@solo@1f1m", c = { "photo_solo_1f1m_tourist_v1_ped_00", "photo_solo_1f1m_tourist_v1_ped_01" }, s = 10.9, q = "??", o = { "photo_solo_1f1m_tourist_v1_object_00a", "prop_am_cell_phone_01a" } },
        aperto = { d = "interaction@conversation_end@hand-shake@stand@1m_1f", c = { D0, D1 }, s = 6.6, q = "??" },
        soquinho = { d = "interaction@conversation_end@fist-bump@stand@1m_1f", c = { D0, D1 }, s = 5.5, q = "??" },
        bate_aqui = { d = "interaction@prototype@conversation_end@high-five@stand@1m_1f", c = { D0, D1 }, s = 8, q = "??" },
        braco = { d = "interaction@prototype@conversation_end@hand-on-arm@stand@1f_1m", c = { D0, D1 }, s = 9.4, q = "f?" },
        tapinha = { d = "interaction@prototype@conversation_end@pat-shoulder@stand@1m_1f", c = { D0, D1 }, s = 6.2, q = "m?" },
        toque = { d = "gang@greet_handshake@elaborate@stand@2_male", c = { "action_2_male_ped_00", "action_2_male_ped_01" }, s = 4.1, q = "mm" },
        info_frente = { d = "interaction@prototype@get_directions@point-fwd@stand@1m_1f", c = { D0, D1 }, s = 9.2, q = "??" },
        info_esq = { d = "interaction@prototype@get_directions@point-left@stand@1m_1f", c = { D0, D1 }, s = 9.1, q = "??" },
        info_dir = { d = "interaction@prototype@get_directions@point-right@stand@1m_1f", c = { D0, D1 }, s = 9.5, q = "??" },
        empurra = { d = "interaction@argument@shove@2m", c = { "action_shove_2m_ped_00", "action_shove_2m_ped_01" }, s = 12.8, q = "mm" },
        derruba = { d = "interaction@argument@shove_ground@2m", c = { "action_shove_ground_2m_ped_00", "action_shove_ground_2m_ped_01" }, s = 13.1, q = "mm" },
        discute = { d = "insult@shove_interaction", c = { "action_light_exit_male_female_ped_00", "action_light_exit_male_female_ped_01" }, s = 6.2, q = "mf" },
        tapa = { d = "insult@slap_interaction@exit@agitated@stand@1m_1f", c = { D0, D1 }, s = 9.1, q = "mf" },
        esmola = { d = "homeless@give_to_homeless@genuine@1m_1f", c = { D0, D1 }, s = 6.4, q = "??" },
        compra = { d = "interaction@shop@shopping_bag_transaction@1f1m", c = { "action_bag_1f1m_ped_00", "action_bag_1f1m_ped_01" }, s = 5.9, q = "??" },
        encontro = { d = "hangouts@big_greeting", c = { "action_big_greeting_ped_00", "action_big_greeting_ped_01", "action_big_greeting_ped_02", "action_big_greeting_ped_03" }, s = 28.2, q = "????" },
        alongar = { d = "group@stretching@leg_stretch@2m_2f", c = { "leg_stretch_ped_00", "leg_stretch_ped_01", "leg_stretch_ped_02", "leg_stretch_ped_03" }, s = 38.1, q = "mmff" },
        moinho = { d = "group@stretching@windmill@2m_2f", c = { "action_windmill_2m_2f_ped_00", "action_windmill_2m_2f_ped_01", "action_windmill_2m_2f_ped_02", "action_windmill_2m_2f_ped_03" }, s = 28.7, q = "mmff" },
        yoga = { d = "group@workouts@inplace_yoga@4g", c = { "action_inplace_yoga_4g_ped_00", "action_inplace_yoga_4g_ped_01", "action_inplace_yoga_4g_ped_02", "action_inplace_yoga_4g_ped_03" }, s = 130, q = "????" },
        taichi = { d = "group@workouts@tai_chi@4g", c = { "action_tai_chi_4g_ped_00", "action_tai_chi_4g_ped_01", "action_tai_chi_4g_ped_02", "action_tai_chi_4g_ped_03" }, s = 115, q = "????" },
        danca = { d = "influencer@group_dance", c = { D0, D1, D2 }, s = 13.7, q = "???" },
        coco = { d = "general@step_in_dog_crap@annoyed@hop@g", c = { D0 }, s = 23.4, q = "?" },
        porta = { d = "ped@door_bang@menacing_g", c = { "action_menacing_g_ped_00" }, s = 50, q = "?" },
        maquina = { d = "ped@rage_machine@vending@drink_g", c = { "action_drink_g_ped_00" }, s = 49.6, q = "?" },
        caixa = { d = "rage_machine@atm@no_card@g", c = { D0 }, s = 33.4, q = "?" },
        dor = { d = "sore_joints@stand_g", c = { "action_stand_g_ped_00" }, s = 14.3, q = "?" },
        placa = { d = "work_crews@sign_spinner@proficient@g", c = { "action_proficient_g_ped_00" }, s = 36.7, q = "?", o = { "action_proficient_g_object_00a", "prop_am_sign_spin_sale_01a" } },
        placa_ruim = { d = "work_crews@sign_spinner@incompetent@g", c = { "action_incompetent_g_ped_00" }, s = 49.5, q = "?", o = { "action_incompetent_g_object_00a", "prop_am_sign_spin_sale_01a" } },
        lixo = { d = "ped@garbage_toss_and_wheel", c = { "action_pickup_ped_00" }, s = 15, q = "?" },
        recicla = { d = "homeless@transhcan_find_recycling", c = { "ped_00_action_can" }, s = 16.2, q = "?" },
        flexao = { d = "workout@pushups@loud@normal@m", c = { "action_normal_m_ped_00" }, s = 47.2, q = "m" },
        medita = { d = "strange_meditation@serious@f", c = { "action_serious_ped_00" }, s = 39.3, q = "f" },
        exibido = { d = "street_flexing@m", c = { D0 }, s = 33.6, q = "m" },
        esbarra = { d = "walk@walk_into_obstacle", c = { "action_obstacle_ped_00" }, s = 11.1, q = "?" },
        picha = { d = "bored_youth@prototype@paint_pen_tagging@standing@m", c = { "action" }, s = 11.5, q = "m" },
        telefone_m = { d = "break@talk_phone_pacing@m", c = { "action_m_ped_00" }, s = 62, q = "m" },
        telefone_f = { d = "break@talk_phone_pacing@f", c = { "action_f_ped_00" }, s = 37, q = "f" },
        iguana_a = { d = "creatures@reptile@iguana@beggar_with_iguana", c = { "idle_b_ped", "idle_b_iguana" }, s = 9.8, q = "?c", some = true },
        iguana_b = { d = "creatures@reptile@iguana@beggar_with_iguana", c = { "idle_e_ped", "idle_e_iguana" }, s = 10.4, q = "?c", some = true },
        iguana_c = { d = "creatures@reptile@iguana@beggar_with_iguana", c = { "idle_f_ped", "idle_f_iguana" }, s = 7.8, q = "?c", some = true },
        vomita = { d = "ped@vomit@1g", c = { "action_vomit_ground_g_ped_01" }, s = 26.6, q = "?" },
        orienta = { d = "vehicle@direct_vehicle", c = { "action_direct_ped_00" }, s = 16.6, q = "?" },
        fogo = { d = "interaction@prototype@bum_smoke@chill@stand@1m_1f", c = { D0, D1 }, s = 10.7, q = "m?" },
        aceno = { d = "interaction@prototype@friend_run-in@wave@from_right@single@stand@1f_1m", c = { D0, D1 }, s = 4, q = "f?" },
        brinde = { d = "hangouts@prototype@drinking_cheers_can@head-nod@1m_1f", c = { D0, D1 }, s = 3.7, q = "??" },
        dinheiro = { d = "homeless@give_to_homeless@cash@1m1f", c = { D0, D1 }, s = 18.2, q = "??" },
        moeda = { d = "homeless@give_to_homeless@toss", c = { D0, D1 }, s = 4.2, q = "??" },
        contrato = { d = "interaction@sign_clipboard@2g@proof_read", c = { D0, D1 }, s = 16.7, q = "??", o = { "action_clipboard", "prop_am_clipboard_01a" } },
        ensaio = { d = "influencer@pose_for_photo@chill@stand@1m_1f", c = { D0, D1 }, s = 20.2, q = "mf", o = { "action_object_00a", "prop_am_cell_phone_01a" } },
        ensaio2 = { d = "influencer@pose_for_photo@trendy@stand@1f_1m", c = { D0, D1 }, s = 17.4, q = "fm", o = { "action_object_00a", "prop_am_cell_phone_01a" } },
        ensaio3 = { d = "influencer@pose_for_photo@flex@stand@1m_1f", c = { D0, D1 }, s = 25.2, q = "mf", o = { "action_object_00a", "prop_am_cell_phone_01a" } },
        grupo_foto = { d = "pose_for_photo@group@3_subjects", c = { "3_sub_tourist_regular_action_ped_00", "3_sub_tourist_regular_action_ped_01", "3_sub_tourist_regular_action_ped_02", "3_sub_tourist_regular_action_ped_03" }, s = 19.8, q = "????",
            o = { "3_sub_tourist_regular_action_object_00a", "prop_am_cell_phone_01a" } },
        gaivota = { ds = { "creatures@air@bird@seagull@land@seagull_steal_food_from_person@person", "creatures@air@bird@seagull@land@seagull_steal_food_from_person@seagull" }, c = { "action_01", "action_01" }, s = 15.9, q = "?c", some = true,
            o = { "action_01", "prop_am_eat_sandwich_sub_cuban_01a", "creatures@air@bird@seagull@land@seagull_steal_food_from_person@sandwich" } },
        cao_truque = { ds = { "creatures@land@mammal@dog@medium@dog_tricks_training@owner", "creatures@land@mammal@dog@medium@dog_tricks_training@dog" }, c = { "action", "action" }, s = 21, q = "?c" },
        cao_coco = { ds = { "creatures@land@mammal@dog@medium@dog_owner_picks_up_poop@owner", "creatures@land@mammal@dog@medium@dog_owner_picks_up_poop@dog" }, c = { "action", "action" }, s = 12.7, q = "?c" },
        cao_barriga = { d = "creatures@land@mammal@dog@medium@dog_belly_rub", c = { "action_owner", "action_dog" }, s = 15, q = "?c" },
        cao_lambe = { d = "creatures@land@mammal@dog@medium@dog_lick_face", c = { "kneel_action_owner", "kneel_action_dog" }, s = 14, q = "?c" },
    }
    for _, c in pairs(CENAS) do if c.ds then c.d = c.ds[1] end end
    K.CENAS = CENAS
    local function pacote(c: any, i: number): string return PRE .. (if c.ds then c.ds[i] else c.d) end

    -- onde cada pessoa comeca, visto da origem da cena: lado e frente (metros) e rumo (graus). Medido no jogo em 24/12/2026.
    local MARCAS: { [string]: { number } } = {
        abraco = { 0, 0, 0, 0.06, 0.51, 180 }, abraco_longo = { 0, 0, 0, 0.06, 0.62, -176 }, aceno = { 0, 0, 0, -2.69, 1.38, -90 },
        alongar = { 0.49, 0.61, 52, -0.44, -0.9, -60, -0.48, 1.18, -115, 0.57, -0.83, 87 }, aperto = { -0.02, 0.96, 143, -0.08, 0.04, -4 }, bate_aqui = { 0, 0, 0, 0.23, 0.98, 180 },
        beijo = { 0, 0, 0, 0.06, 0.8, 180 }, braco = { -0.73, -0.04, -90, 0.36, -0.04, 90 }, brinde = { -0.05, 0, 0, -0.26, 0.93, -135 }, caixa = { -0.03, -0.71, 0 },
        cao_barriga = { 0, -0.55, 0, -0.04, 0.28, 91 }, cao_coco = { -0.29, -0.4, 8, 0.25, 0.39, 1 },
        cao_lambe = { 0, 0, 0, -0.02, 4.62, 180 }, cao_truque = { 0, 0, 180, -0.01, -1.5, 0 }, carinho = { 0.01, 0.06, -173, 0.09, -0.41, 3 },
        carinho2 = { -0.05, 0.41, -171, -0.04, -0.1, 3 }, coco = { -0.06, -3.45, 0 }, compra = { 0, 0, 0, -0.22, 1.06, -168 }, contrato = { 0.02, -0.08, -13, 0.32, 0.76, 161 },
        danca = { 0.94, 0.12, -29, -0.62, 0.55, -8, 0.06, 0.34, -58 }, derruba = { -0.08, 0.02, -2, 0.04, 0.85, -178 }, dinheiro = { 0.04, 0.03, 0, 0.06, 1.39, 163 },
        discute = { 0, 0, 6, 0.09, 0.77, 178 }, dor = { 0, -0.06, 4 }, empurra = { 0, -0.02, 15, -0.15, 1.14, -155 },
        encontro = { -0.29, -0.39, -46, 0.39, 0.16, 101, 1.33, -0.9, 51, -0.34, 0.37, -129 }, ensaio = { 0, 0, 0, 0.13, 2.96, 180 }, ensaio2 = { 0, 0, 0, 0.04, 2.94, 180 },
        ensaio3 = { 0, 0, 0, 0.03, 3.2, 180 }, esbarra = { -0.04, -0.15, 152 }, esmola = { 0, 0, 0, -1.22, 1.1, -95 }, exibido = { 0, 0, 0 }, flexao = { 0, 0, -3 },
        fogo = { 0, 0, 0, -0.05, 1.03, 180 }, foto = { 0.15, -0.01, 1, -0.14, 1.99, -177 }, gaivota = { -0.02, 0, -5, 1.97, -10.1, 47 },
        grupo_foto = { -0.02, 3.33, -167, 0.88, 0.91, 102, 0.37, 0.44, 0, -0.28, 0.81, -56 }, iguana_a = { 0, 0, 0, -0.09, -0.49, -89 }, iguana_b = { 0, 0, 0, -0.09, -0.49, -89 },
        iguana_c = { 0, 0, 0, -0.09, -0.49, -91 }, info_dir = { 0, 0, 0, 0.02, 1.18, 180 }, info_esq = { 0, 0, 0, 0.01, 1.12, 180 }, info_frente = { 0, 0, 0, 0, 1.13, 180 },
        lixo = { 0, 0, -4 }, maquina = { -0.13, -1.13, 7 }, medita = { 0, 0, 0 }, moeda = { 0, 0.03, -1, -0.6, 1.07, -91 },
        moinho = { -1.09, 0.61, -107, 0.68, 0.97, 136, -0.95, -0.87, -55, 0.7, -0.91, 44 }, orienta = { 0, 0, 0 }, picha = { 0, 0, 0 }, placa = { 0.88, 0.48, -177 },
        placa_ruim = { 0.88, 0.48, -177 }, porta = { 0.01, -0.01, -1 }, pose = { 0, 0, -7, 0.02, 2.26, -171 }, recicla = { -0.71, -0.3, -72 }, soquinho = { -0.05, 1, 180, 0, 0, 0 },
        taichi = { 2.62, -3.46, -26, 1.25, -4.93, -93, 0.01, 0, 0, 3.9, -2.11, 66 }, tapa = { -0.3, -0.26, 0, -0.04, 0.58, 180 }, tapinha = { -0.11, -0.11, 0, -0.04, 0.81, 180 },
        telefone_f = { 0.04, 0.05, 180 }, telefone_m = { -0.18, -0.2, 180 }, toque = { 0.01, -0.01, 17, -1.46, 0.02, -71 }, vomita = { -0.03, 0.13, 11 },
        yoga = { 0.92, 4.06, -175, 0, 0, 0, -1.26, 4.13, 168, 2.56, 4.68, 170 },
    }
    K.MARCAS = MARCAS
    -- a origem comum so vale com esta marca ligada: sem ela, cada um toca a cena onde esta (e abraca o ar)
    local ORIGEM = 2048

    local sabe: any = { v = 2, ruins = {} } -- pacotes que o jogo nao tem, de uma partida para outra
    do
        local ok, s = pcall(vise.storage.get, "cenas")
        if ok and type(s) == "table" and s.v == 2 and type(s.ruins) == "table" then sabe = s end
    end
    K.sabe = sabe
    local function guardar() pcall(vise.storage.set, "cenas", sabe) end
    local function A(): any local a = (vise :: any).anim; return if type(a) == "table" and type(a.play) == "function" and type(a.request_dict) == "function" then a else nil end
    local adiado: { [string]: number } = {}
    function K.tem(nome: string): boolean
        local c = CENAS[nome]
        return c ~= nil and MARCAS[nome] ~= nil and sabe.ruins[c.d] ~= true and (adiado[c.d] or 0) < B.agora and A() ~= nil
    end
    local ocupado: { [string]: any } = {}
    function K.ocupado(h: any): boolean return ocupado[h] ~= nil end

    -- cenas em que os dois ficam encostados ate o fim (nas brigas e despedidas um deles vai embora de proposito)
    local JUNTOS = { abraco = true, abraco_longo = true, beijo = true, carinho = true, carinho2 = true }
    local function volta(a: number): number return (a + pi) % (2 * pi) - pi end -- angulo entre -180 e 180 graus
    -- calcula a origem da cena e a marca de cada um. Devolve false se o chao nao for reto ou se houver algo no meio
    local function marcar(s: any): boolean
        local m, n = MARCAS[s.nome], #s.c.c
        local bicho = s.c.q == "?c"
        local cx, cy, perto = m[1], m[2], 1e6
        if n > 1 and not bicho then
            cx, cy = 0, 0
            for i = 1, n do
                cx += m[i * 3 - 2] / n; cy += m[i * 3 - 1] / n
                for k = i + 1, n do perto = min(perto, dist(m[i * 3 - 2], m[i * 3 - 1], m[k * 3 - 2], m[k * 3 - 1])) end
            end
        end
        -- quem chama diz para onde a primeira pessoa olha (par: na direcao da outra)
        local r = s.r
        if n == 2 and not bicho then r -= B.rumo(m[1], m[2], m[4], m[5]) elseif n <= 2 then r -= rad(m[3]) end
        local co, se = cos(r), sin(r)
        s.giro = r
        s.ox, s.oy = s.x - (cx * co - cy * se), s.y - (cx * se + cy * co)
        local z0
        if s.ancora then -- a coisa do mapa (maquina, caixa) manda no lugar; o chao e o de quem vai usar
            s.giro, s.ox, s.oy = s.ancora.r, s.ancora.x, s.ancora.y
            r, co, se = s.giro, cos(s.giro), sin(s.giro)
            z0 = B.chao(s.ox + m[1] * co - m[2] * se, s.oy + m[1] * se + m[2] * co, s.z + 0.5)
        else z0 = B.chao(s.ox, s.oy, s.z + 0.5) or B.chao(s.x, s.y, s.z + 0.5) end
        if not z0 or abs(z0 - (s.z - 0.97)) > 0.75 then s.motivo = "sem chao"; return false end
        s.oz = z0
        s.marca, s.perto = {}, perto
        local folga = if perto < 0.8 then min(1.7, 0.8 / perto) else 1 -- na chegada ninguem encosta em ninguem
        for i = 1, n do
            local mx, my = m[i * 3 - 2], m[i * 3 - 1]
            local x, y = s.ox + mx * co - my * se, s.oy + mx * se + my * co
            local ex, ey = cx + (mx - cx) * folga, cy + (my - cy) * folga
            s.marca[i] = { x = x, y = y, r = volta(r + rad(m[i * 3])), ax = s.ox + ex * co - ey * se, ay = s.oy + ex * se + ey * co, some = s.c.some == true and i > 1 }
            if not s.marca[i].some then
                local z = B.chao(x, y, z0 + 1)
                if not z or abs(z - z0) > (if s.c.o then 0.1 else 0.17) then s.motivo = "chao torto"; return false end
                if dist(x, y, s.x, s.y) > 0.6 and not B.livre(s.x, s.y, z0 + 1, x, y, z0 + 1) then s.motivo = "algo no meio"; return false end
                if not s.ancora and not (B.livre(x - 0.33, y - 0.1, z + 0.28, x + 0.33, y + 0.1, z + 0.28) and B.livre(x + 0.1, y - 0.33, z + 0.28, x - 0.1, y + 0.33, z + 0.28)) then s.motivo = "algo na marca"; return false end -- lixeira, banco, vaso
            end
        end
        return true
    end
    local function calar(s: any)
        local a = A()
        for i, h in ipairs(s.gente) do
            if s.tocou and a and i <= #s.c.c and B.inteira(h) then pcall(a.stop, h, pacote(s.c, i), s.c.c[i]) end
            if s.apagado then nat("ENTITY::RESET_ENTITY_ALPHA", "h->", h) end
        end
        s.tocou = false
        if s.obj then B.sumir(s.obj); s.obj = nil end
    end
    local function tocar(s: any): boolean
        local a = A()
        local op: any = { hold_last_frame = true, auto_request = true, timeout = 2, blend_in = 0.3, blend_out = 0.4, flags = ORIGEM,
            pos = { x = s.ox, y = s.oy, z = s.oz }, rot = { x = 0, y = 0, z = math.deg(s.giro) } }
        s.tocou = true
        if s.c.o then op.flags = ORIGEM + 256 end -- com objeto na mao, todos seguem a posicao da animacao ao pe da letra
        for i, clip in ipairs(s.c.c) do
            local ok, r = pcall(a.play, s.gente[i], pacote(s.c, i), clip, op)
            if not ok or type(r) ~= "table" or r.status == "unavailable" then
                s.motivo = if ok then "o jogo nao tem esta animacao" else tostring(r)
                return false
            end
        end
        if s.obj then -- o celular, a placa ou a prancheta anda junto, com a parte dele na mesma cena
            local oo = table.clone(op)
            oo.flags, oo.blend_in = ORIGEM + 256, 0 -- objeto so acompanha a mao se a animacao mandar na posicao dele
            nat("ENTITY::SET_ENTITY_VISIBLE", "h,b->", s.obj, true)
            pcall(a.play, s.obj, PRE .. (s.c.o[3] or s.c.d), s.c.o[1], oo)
        end
        return true
    end
    local function toca_ainda(s: any, i: number): boolean
        local a = A()
        local ok, v = pcall(a.is_playing, s.gente[i], pacote(s.c, i), s.c.c[i])
        return not ok or v == true
    end
    -- logo no comeco: cada um tem de estar na propria marca. Se alguem ficou para tras, para tudo (nada de abracar o ar)
    local function conferir(s: any): (boolean, boolean?) -- o segundo valor: esta no lugar, mas a animacao ainda nao comecou
        for i, h in ipairs(s.gente) do
            local m = s.marca[i]
            if not m.some then
                local x, y, z = B.onde(h)
                if not x then return false end
                local d = dist(x, y, m.x, m.y)
                local toca = toca_ainda(s, i)
                if d > 0.75 or abs(z - s.oz - 0.97) > 0.5 and s.c.q ~= "?c" or not toca then
                    s.motivo = string.format("pessoa %d a %.2f m da marca%s", i, d, if toca then "" else ", sem a animacao")
                    return false, d <= 0.75 and not toca
                end
            end
        end
        return true
    end
    local function encaixe(s: any): boolean -- desliza os ultimos centimetros ate a marca (0,35 s)
        local k = min(1, (B.agora - s.t0) / 0.35)
        local e = k * k * (3 - 2 * k)
        for i, h in ipairs(s.gente) do
            local m, p = s.marca[i], s.de[i]
            if p then
                nat("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", h, p.x + (m.x - p.x) * e, p.y + (m.y - p.y) * e, p.z, true, false, false, 0.0)
                nat("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, p.r + volta(m.r - p.r) * e)
            elseif m.some then nat("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", h, math.floor(255 * (1 - k)), false) end
        end
        return k >= 1
    end
    local function rumo_de(h: any): number local ok, r = nat("ENTITY::GET_ENTITY_HEADING", "h->f32", h); return if ok and type(r) == "number" then r else 0 end
    local function passo(s: any)
        for i, h in ipairs(s.gente) do
            local foi = if not B.existe(h) then "sumiu" elseif not B.inteira(h) then "longe demais" elseif sim("ENTITY::IS_ENTITY_DEAD", h) then "caiu"
                elseif (s.c.q ~= "?c" or i == 1) and sim("PED::IS_PED_FLEEING", h) then "fugiu" elseif s.c.q ~= "?c" and sim("PED::IS_PED_RAGDOLL", h) then "tropecou" else nil
            if foi then s.fim = "alguem saiu"; s.quem = string.format("%d %s aos %.1f s", i, foi, B.agora - s.t0); return end
        end
        local a = A()
        if not a then s.fim = "sem animacao"; return end
        local t = B.agora - s.t0
        if s.fase == "pedir" then
            s.prox = B.agora + 0.2
            local dic = PRE .. s.c.d
            if t < 0.1 then
                local ok, e = pcall(a.dict_exists, dic)
                if ok and e == false then sabe.ruins[s.c.d] = true; guardar(); s.fim = "pacote nao existe"; return end
            end
            local tem = true
            for i = 1, #s.c.c do
                local q = pacote(s.c, i)
                pcall(a.request_dict, q)
                local ok, v = pcall(a.has_dict_loaded, q)
                tem = tem and ok and v == true
            end
            if s.c.o and s.c.o[3] then pcall(a.request_dict, PRE .. s.c.o[3]) end
            if tem then s.fase, s.t0, s.prox = "marca", B.agora, 0
            elseif t > 5 then adiado[s.c.d] = B.agora + 90; s.fim = "pacote demorou" end
        elseif s.fase == "marca" then -- cada um anda ate a sua marca
            s.prox = B.agora + 0.15
            local longe, todos = 0, true
            s.mandei = s.mandei or {}
            for i, h in ipairs(s.gente) do
                local m = s.marca[i]
                if not m.some then
                    local x, y, z = B.onde(h)
                    local d = dist(x or 1e6, y, m.ax, m.ay)
                    longe = max(longe, d)
                    if s.mandei[i] == nil then
                        s.mandei[i] = B.agora
                        B.parar(h)
                        if d > 0.3 then B.ir_reto(h, m.ax, m.ay, z, 1, m.r) end
                    end
                    if d > 0.3 and (d > 0.55 or t < 3.5) then todos = false end
                end
            end
            if todos and t < 5 then -- quem estava num gesto do jogo (dancando, sentado) ainda esta saindo dele: a animacao nao pegaria
                for _, h in ipairs(s.gente) do
                    local ok, u = nat("PED::IS_PED_USING_ANY_SCENARIO", "h,b->b", h, true)
                    if ok and u == true then todos = false end
                end
            end
            if s.c.o and not s.pediu then -- a coisa que anda junto nasce escondida, antes de comecar
                s.pediu = true
                if seguro.pode("objetos") then
                    B.objeto(s.c.o[2], s.ox, s.oy, s.oz + 0.3, function(o)
                        s.chegou = true
                        if not o then return end
                        if s.fim then B.apagar(o); return end
                        s.obj = o
                        nat("ENTITY::SET_ENTITY_VISIBLE", "h,b->", o, s.tocou)
                        nat("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", o, false, false, false)
                    end)
                else s.chegou = true end
            end
            if (todos and (not s.c.o or s.chegou)) or t > 8 then
                if longe > 0.95 then s.fim = "nao se juntaram"; return end
                for i, h in ipairs(s.gente) do
                    local m = s.marca[i]
                    local x, y, z = B.onde(h)
                    if not m.some and x and abs(volta(rumo_de(h) - m.r)) > 0.2 then B.virar_para(h, x - sin(m.r) * 4, y + cos(m.r) * 4, z, 700) end
                end
                s.fase, s.t0, s.prox = "vira", B.agora, B.agora + 0.2
            end
        elseif s.fase == "vira" then
            local prontos = true
            for i, h in ipairs(s.gente) do if not s.marca[i].some and abs(volta(rumo_de(h) - s.marca[i].r)) > 0.35 then prontos = false end end
            if prontos or t > 1.1 then
                s.de = {}
                for i, h in ipairs(s.gente) do
                    local x, y, z = B.onde(h)
                    if x and not s.marca[i].some then s.de[i] = { x = x, y = y, z = z, r = rumo_de(h) } end
                end
                s.apagado = s.c.some == true
                s.fase, s.t0, s.prox = "encaixe", B.agora, 0
            else s.prox = B.agora + 0.1 end
        elseif s.fase == "encaixe" then
            if not encaixe(s) then return end
            if s.apagado then for i, h in ipairs(s.gente) do if s.marca[i].some then nat("ENTITY::RESET_ENTITY_ALPHA", "h->", h) end end; s.apagado = false end
            if not tocar(s) then
                sabe.ruins[s.c.d] = true; guardar()
                log("cena '" .. s.nome .. "': " .. tostring(s.motivo))
                s.fim = "nao tocou"; return
            end
            s.fase, s.t0, s.prox = "confere", B.agora, B.agora + 0.25
        elseif s.fase == "confere" then
            local certo, falta = conferir(s)
            if certo then s.fase, s.prox = "tocando", B.agora + 0.3
            elseif falta and t < (if JUNTOS[s.nome] then 1.6 else 2.6) then -- as vezes o jogo leva um instante para comecar; se nao pegou, manda de novo (abraco e aperto de mao: uma vez so, para ninguem ficar abracando o ar)
                s.prox = B.agora + 0.12
                local vez = if t > 1.6 then 2 elseif t > 0.7 then 1 else 0
                if vez > (s.de_novo or 0) then s.de_novo = vez; tocar(s) end
            else
                K.erradas = (K.erradas or 0) + 1
                if K.erradas <= 6 then log(string.format("cena '%s' interrompida: %s", s.nome, tostring(s.motivo))) end
                s.fim = "ficou errado"
            end
        elseif t >= (s.seg or s.c.s) - 0.15 then s.fim = "certo"
        else
            s.prox = B.agora + 0.3
            if JUNTOS[s.nome] then -- empurraram um dos dois: nao fica o outro abracando o ar
                local x, y = B.onde(s.gente[1])
                local x2, y2 = B.onde(s.gente[2])
                if not x or not x2 or dist(x, y, x2, y2) > s.perto + 1.1 then s.fim = "se separaram" end
            end
        end
    end
    function K.tocar(nome: string, gente: { any }, x: number, y: number, z: number, rumo: number, acabou: ((boolean, any) -> ())?, seg: number?, ancora: any?): any
        local c = CENAS[nome]
        if not K.tem(nome) or #gente < #c.c or not seguro.pode("cenas") then return nil end
        local l = {}
        for i = 1, #c.c do
            if ocupado[gente[i]] then return nil end
            l[i] = gente[i]
        end
        local s: any = { nome = nome, c = c, gente = l, x = x, y = y, z = z, r = rumo, acabou = acabou, seg = seg, ancora = ancora, fase = "pedir", t0 = B.agora, prox = 0, fim = nil, tocou = false }
        if not marcar(s) then
            K.negadas = (K.negadas or 0) + 1
            if K.negadas <= 6 then log(string.format("cena '%s' nao coube: %s", nome, tostring(s.motivo))) end
            return nil
        end
        for _, h in ipairs(l) do ocupado[h] = s end
        table.insert(K.ativas, s)
        return s
    end
    local function encerrar(s: any)
        calar(s)
        if s.fim ~= "certo" and s.fim ~= "interrompida" then
            K.negadas = (K.negadas or 0) + 1
            if K.negadas <= 6 then log(string.format("cena '%s' acabou antes: %s%s", s.nome, tostring(s.fim), if s.quem then " (" .. s.quem .. ")" else "")) end
        end
        for _, h in ipairs(s.gente) do
            ocupado[h] = nil
            if B.existe(h) then B.parar(h) end
        end
        if s.acabou then B.parte("fim da cena", s.acabou, s.fim == "certo", s) end
    end
    function K.parar(s: any) if s and not s.fim then s.fim = "interrompida" end end
    function K.cuidar()
        for i = #K.ativas, 1, -1 do
            local s = K.ativas[i]
            if not s.fim and B.agora >= s.prox then
                local ok, e = pcall(passo, s)
                if not ok then log("cena '" .. s.nome .. "': " .. tostring(e)); s.fim = "erro" end
            end
            if s.fim then table.remove(K.ativas, i); encerrar(s) end
        end
    end
    -- escolhe quem faz qual papel: devolve a lista na ordem da cena, ou nil. sexo(h) -> "m" ou "f"
    function K.papeis(nome: string, gente: { any }, sexo: (any) -> string): { any }?
        local q = CENAS[nome].q
        local livre, l = table.clone(gente), {}
        for i = 1, #q do
            local quer = string.sub(q, i, i)
            local achou = nil
            for k, h in ipairs(livre) do if quer == "?" or sexo(h) == quer then achou = k; break end end
            if not achou then return nil end
            l[i] = table.remove(livre, achou)
        end
        return l
    end
    function K.limpar() for _, s in ipairs(K.ativas) do pcall(calar, s) end; table.clear(K.ativas); table.clear(ocupado) end
    return K
end
