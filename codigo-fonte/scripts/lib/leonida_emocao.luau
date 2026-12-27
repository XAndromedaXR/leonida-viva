-- Leonida Viva: rosto, gesto e voz das pessoas (27/12/2026).
-- So usa o que o proprio jogo tem: as expressoes prontas do rosto, os gestos de quem esta no frio, no calor, na chuva,
-- no vento ou com medo, e as falas dele. Nada e inventado nem carregado de fora.
-- Uso: local Em = require("leonida_emocao")({ nat = nat, agora = function() return agora end })
--   Em.cara(h, "panico", 12)      rosto que fica por alguns segundos
--   Em.expressao(h, "susto")      expressao curta, uma vez
--   Em.gesto(h, "vento", true)    gesto do corpo; true = a pessoa continua andando (so da cintura para cima)
--   Em.voz(h, "medo")             a voz da propria pessoa
--   Em.cuidar()                   uma vez por quadro: tira do rosto o que ja passou
return function(ctx: any): any
    local nat, agora = ctx.nat, ctx.agora
    local JO, rand, floor = vise.joaat, math.random, math.floor
    local Em: any = { caras = {}, n = 0, gestos = 0 }

    -- ------------------------------------------------------------------ rosto
    local CARA: { [string]: string } = {
        normal = "moodnormal", assustado = "moodscared", panico = "moodpanic", contente = "moodhappy", cansado = "moodtired", sono = "moodsleeping",
        triste = "moodsad", choque = "moodshocked", bravo = "moodangry", nervoso = "moodnervous", preocupado = "moodconcerned", vento = "moodwindy",
        satisfeito = "moodcontented", exausto = "moodexhausted", enjoo = "moodsick", nojo = "mooddisgust", curioso = "moodcurious", animado = "moodexcited",
        tedio = "moodbored", frustrado = "moodfrustrated",
    }
    Em.CARA = CARA
    function Em.cara(h: any, nome: string, seg: number, forca: number?): boolean -- forca 0 a 6: a mais forte aparece
        local cod = CARA[nome]
        if not cod then return false end
        local c = Em.caras[h]
        if c and c.nome == nome and agora() < c.ate then
            c.ate = math.max(c.ate, agora() + seg)
            if agora() - c.posto > 15 then c.posto = agora(); nat("PED::_SET_PLAYER_FACIAL_MOOD", "h,u32,i32->", h, JO(cod), c.forca) end -- o jogo as vezes troca a cara
            return true
        end
        if c and agora() < c.ate and (forca or 3) < c.forca then return false end -- ja esta com uma cara mais forte
        if not nat("PED::_SET_PLAYER_FACIAL_MOOD", "h,u32,i32->", h, JO(cod), forca or 3) then return false end
        if not c then Em.n += 1 end
        Em.caras[h] = { nome = nome, ate = agora() + seg, forca = forca or 3, posto = agora() }
        return true
    end
    function Em.tirar(h: any)
        if not Em.caras[h] then return end
        Em.caras[h] = nil
        Em.n -= 1
        nat("PED::_CLEAR_PLAYER_FACIAL_MOOD", "h->", h)
    end
    local function pacote(nome: string): boolean -- pede ao jogo e diz se ja chegou
        local ok, tem = nat("STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", JO(nome))
        if ok and tem == true then return true end
        if ok then nat("STREAMING::REQUEST_ANIM_DICT", "u32->", JO(nome)) end
        return false
    end
    local ROSTOS = "face@face_human@gen_male@oneshots"
    local EXPRESSAO: { [string]: { string } } = {
        susto = { "gm_os_surprised_scared_01", "gm_os_surprised_scared_02" }, surpresa = { "gm_os_surprised_happy_01" }, alivio = { "gm_os_relief_02" },
        triste = { "gm_os_sad_01", "gm_os_sad_02" }, bocejo = { "gm_os_yawnlong_01" }, riso = { "gm_os_happy_long_01" }, bravo = { "gm_os_angry_03" },
        piscar = { "gm_os_flinch_left_01", "gm_os_flinch_right_03" }, curioso = { "gm_os_curious_l_01" }, pasmo = { "gm_os_appalled_01" },
        nojo = { "gm_os_disgust_01" }, satisfeito = { "gm_os_contented_02" },
    }
    function Em.expressao(h: any, nome: string): boolean
        local l = EXPRESSAO[nome]
        if not l or not pacote(ROSTOS) then return false end
        return (nat("PED::PLAY_FACIAL_ANIM", "h,u32,u32->", h, JO(l[rand(#l)]), JO(ROSTOS)))
    end

    -- ------------------------------------------------------------------ gestos do corpo: pacote e "clipe=segundos ..." para homem e mulher
    local M, W, R = "gameplay@locomotion@male_generic@", "gameplay@locomotion@female_generic@", "gameplay@gestures@amb@"
    local AMB = "fidgets@standing@environmental@"
    local CRU: { [string]: any } = {
        chuva = { { M .. AMB .. "rainy", "rainy_01=4.8 rainy_02=6.9 rainy_03=6.3 rainy_04=6.8 rainy_05=6.7" }, { W .. AMB .. "rainy", "rainy_01=5.2 rainy_02=5.7 rainy_03=7.6 rainy_04=4.5 rainy_05=5.2" } },
        chuva_forte = { { M .. AMB .. "heavy_rain", "heavy_rain_01=5.3 heavy_rain_03=6.0" }, { W .. AMB .. "heavy_rain", "heavy_rain_01=4.8 heavy_rain_02=6.1 heavy_rain_03=5.5" } },
        vento = { { M .. AMB .. "stormy", "stormy_01=7.0 stormy_02=9.3 stormy_03=8.1 stormy_04=8.5" }, { W .. AMB .. "stormy", "stormy_01=7.3 stormy_02=7.7 stormy_03=8.7" } },
        sol = { { M .. AMB .. "sunny", "sunny_01=4.2 sunny_02=5.3 sunny_03=3.8 sunny_04=4.7 sunny_05=5.1" }, { W .. AMB .. "sunny", "sunny_01=4.0 sunny_02=3.4 sunny_03=4.5 sunny_04=4.7 sunny_05=2.6 sunny_06=4.4" } },
        tosse = { { M .. AMB .. "smoke", "cough=2.5" } },
        fumaca = { { M .. AMB .. "smoke", "cough=2.5 wave_left_hand=4.1" } },
        mau_cheiro = { { M .. AMB .. "bad_smell", "var01=3.6 var02=5.2 var03=4.5 var04=3.3 var05=4.2" } },
        suor = { { M .. "fidgets@high@hot@stance_neutral", "l_sweat_wipe_01=4.3 l_sweat_wipe_02=5.6 r_sweat_wipe=6.0 neck_sweat_wipe=4.2" } },
        abanar = { { M .. "fidgets@medium@hot@stance_neutral", "both_arm_fan=7.7 r_arm_fan=7.6 l_arm_fan=6.2" } },
        medo = { { M .. "emotion@scared@standing@idle", "idle=13.4" }, { W .. "emotion@scared@standing@idle", "idle=13.4" } },
        panico = { { M .. "emotion@panic@standing@idle@stance_neutral", "idle=9" }, { W .. "emotion@panic@standing@idle@stance_neutral", "idle=9" } },
        alivio = { { M .. "emotion@relieved@standing@idle@stance_neutral", "idle=4.3" }, { W .. "emotion@relieved@standing@idle@stance_neutral", "idle=4.3" } },
        triste = { { M .. "emotion@sad@standing@idle", "idle=6.3" } },
        choque = { { R .. "male@neutral@reacts@shocked_high", "high_var_01=2.3 high_var_02=3.6 high_var_03=4.3 high_var_04=3.8 high_var_05=3.8 high_var_06=4.1 high_var_07=3.9 high_var_08=4.2 high_var_09=3.1" },
            { R .. "female@neutral@reacts@shocked_high", "high_var_01=2.6 high_var_02=1.0 high_var_03=2.5 high_var_04=3.0" } },
        susto = { { R .. "male@neutral@reacts@shocked_low", "low_var_01=3.4 low_var_02=3.7 low_var_03=3.5 low_var_04=3.8 low_var_05=4.1 low_var_06=3.2 low_var_07=1.6 low_var_08=3.5" },
            { R .. "female@neutral@reacts@shocked_low", "low_var_01=3.7 low_var_02=2.3 low_var_03=2.2 low_var_04=1.9 low_var_05=1.2 low_var_06=1.4 low_var_07=2.2" } },
        irritado = { { R .. "male@neutral@reacts@annoyed", "annoyed_01=3.7 annoyed_02=4.0 annoyed_03=3.7 annoyed_04=4.2 annoyed_05=4.1" },
            { R .. "female@neutral@reacts@annoyed", "annoyed_01=2.7 annoyed_02=1.8 annoyed_03=2.8 annoyed_04=2.6" } },
    }
    local GESTO: { [string]: any } = {}
    for nome, par in pairs(CRU) do
        GESTO[nome] = {}
        for i, p in ipairs(par) do
            local l = {}
            for clipe, seg in string.gmatch(p[2], "([%w_]+)=([%d%.]+)") do table.insert(l, { clipe, tonumber(seg) }) end
            GESTO[nome][i] = { pacote = p[1], l = l }
        end
    end
    Em.GESTO = GESTO
    local sexo: { [string]: number } = {}
    local n_sexo = 0
    function Em.homem(h: any): boolean -- guarda a resposta: cada pessoa so e perguntada uma vez
        local s = sexo[h]
        if s == nil then
            local ok, r = nat("PED::IS_PED_MALE", "h->b", h)
            if not ok then return true end
            n_sexo += 1
            if n_sexo > 400 then table.clear(sexo); n_sexo = 1 end
            s = if r == true then 1 else 0
            sexo[h] = s
        end
        return s == 1
    end
    local anim: any = (vise :: any).anim
    function Em.gesto(h: any, nome: string, andando: boolean?, max_seg: number?): number? -- devolve quantos segundos dura
        local g = GESTO[nome]
        if not g or type(anim) ~= "table" or type(anim.play) ~= "function" then return nil end
        local p = if g[2] and not Em.homem(h) then g[2] else g[1]
        local c = p.l[rand(#p.l)]
        local dur = if max_seg then math.min(c[2], max_seg) else c[2]
        local op: any = { auto_request = true, timeout = 2, blend_in = 0.3, blend_out = 0.45, duration_ms = floor(dur * 1000) }
        if andando then op.upper_body, op.secondary = true, true end
        local ok, r = pcall(anim.play, h, p.pacote, c[1], op)
        if not ok or (type(r) == "table" and (r.status == "unavailable" or r.status == "error")) or r == false then return nil end
        Em.gestos += 1
        Em.ultimo_pacote, Em.ultimo_clipe = p.pacote, c[1]
        return dur
    end
    function Em.parar_gesto(h: any, pac: string, clipe: string) -- para so este gesto (o que a pessoa faz por baixo continua)
        if type(anim) == "table" and type(anim.stop) == "function" then pcall(anim.stop, h, pac, clipe) end
    end

    -- ------------------------------------------------------------------ voz: o codigo de uma fala e o nome dela pela conta "um de cada vez", sem o fecho
    local function parcial(s: string): number
        local h = 0
        for i = 1, #s do
            h = bit32.band(h + string.byte(s, i), 0xFFFFFFFF)
            h = bit32.band(h + bit32.lshift(h, 10), 0xFFFFFFFF)
            h = bit32.bxor(h, bit32.rshift(h, 6))
        end
        return h
    end
    Em.parcial = parcial
    -- conferidas no jogo em 27/12/2026 (lab_voz): so entram falas que as pessoas da rua sabem dizer
    local VOZ: { [string]: { string } } = {
        medo = { "generic_frightened_high", "generic_frightened", "cower", "plead" }, pasmo = { "generic_shocked_high", "generic_shocked", "generic_impressed" },
        palavrao = { "generic_curse_high" }, animado = { "generic_excited", "generic_impressed" }, estrondo = { "explosion_reaction", "generic_shocked_high" },
        riso = { "laugh_med", "giggle" }, risada = { "laugh_high" }, suspiro = { "sigh_high" }, tosse = { "cough" }, tanto_faz = { "whatever" }, batida = { "crash_generic" },
    }
    Em.VOZ = VOZ
    local bfala = buffer.create(0x60)
    local function dizer(h: any, cod: number): boolean
        buffer.fill(bfala, 0, 0)
        buffer.writeu32(bfala, 0x10, cod)
        buffer.writeu32(bfala, 0x18, 0xFFFFFFFF); buffer.writeu32(bfala, 0x1C, 0xA7D938A5)
        buffer.writeu32(bfala, 0x24, 4); buffer.writeu32(bfala, 0x28, 2)
        buffer.writeu32(bfala, 0x40, 2); buffer.writeu32(bfala, 0x44, 0x00010101)
        local ok, r = nat("AUDIO::PLAY_PED_AMBIENT_SPEECH_NATIVE", "h,buf->b", h, bfala)
        return ok and r == true
    end
    function Em.voz(h: any, nome: string): boolean -- cada voz do jogo sabe umas falas e nao outras: tenta ate duas
        local l = VOZ[nome]
        if not l then return false end
        local i = rand(#l)
        if dizer(h, parcial(l[i])) then return true end
        return #l > 1 and dizer(h, parcial(l[i % #l + 1]))
    end

    -- ------------------------------------------------------------------ o que ja passou sai do rosto
    local prox = 0.0
    function Em.cuidar()
        if agora() < prox then return end
        prox = agora() + 0.4
        local feitos = 0
        for h, c in pairs(Em.caras) do
            if agora() >= c.ate then
                Em.tirar(h)
                feitos += 1
                if feitos >= 6 then return end
            end
        end
    end
    function Em.limpar()
        for h in pairs(table.clone(Em.caras)) do pcall(Em.tirar, h) end
    end
    return Em
end
