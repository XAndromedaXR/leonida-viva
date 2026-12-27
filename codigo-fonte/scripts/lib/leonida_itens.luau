-- Leonida Viva: o que cada comida e bebida do proprio jogo faz no corpo (24/12/2026).
-- O codigo de cada item vem do catalogo publico do jogo (ragetools/vi-data, items.json); o efeito de cada tipo e nosso.
-- Uso: local achar, nova_mao = require("leonida_itens")(T)
--   local e = achar(codigo)   -- nil = nao e de comer nem de beber
--   e = { chave, tipo = agua | bebida | refri | cafe | alcool | comida | lanche | kit | nada, sede, fome, energia, frio, msg, goles }
--   local mao = nova_mao(nat, { viu = f(codigo, e), gole = f(e, parte), fim = f(e) })
--   mao(jogador, agora, codigo, no_mundo)   -- a cada 0,1 s; devolve true com a mao na boca
local TIPOS: { [string]: any } = {
    -- bebidas
    agua = { "agua", "Bebeu água", "Drank water", sede = 45, frio = 0.15, goles = 4 },
    coco = { "agua", "Bebeu água de coco", "Drank coconut water", sede = 42, energia = 3, frio = 0.1 },
    refri = { "refri", "Tomou um refrigerante", "Had a soda", sede = 32, energia = 4 },
    refri_g = { "refri", "Tomou um copão de refrigerante", "Had a big soda", sede = 55, energia = 6 },
    suco = { "bebida", "Tomou um suco", "Had some juice", sede = 34, fome = 4, energia = 3 },
    limonada = { "bebida", "Tomou uma limonada", "Had a lemonade", sede = 36, energia = 2, frio = 0.1 },
    cha = { "bebida", "Tomou um chá", "Had some tea", sede = 28, energia = 5 },
    raspadinha = { "bebida", "Tomou uma raspadinha", "Had a slushie", sede = 30, energia = 3, frio = 0.3 },
    vitamina = { "bebida", "Tomou uma vitamina", "Had a smoothie", sede = 24, fome = 14, energia = 4 },
    milkshake = { "bebida", "Tomou um milk-shake", "Had a milkshake", sede = 20, fome = 18, energia = 3, frio = 0.1 },
    proteina = { "bebida", "Tomou um shake de proteína", "Had a protein shake", sede = 20, fome = 18, energia = 5, goles = 4 },
    energetico = { "cafe", "Tomou um energético", "Had an energy drink", sede = 18, energia = 26 },
    cafe = { "cafe", "Tomou um café", "Had a coffee", sede = 8, energia = 22 },
    cafezinho = { "cafe", "Tomou um cafezinho", "Had an espresso", sede = 3, energia = 24, goles = 2 },
    cafe_leite = { "cafe", "Tomou um café com leite", "Had a latte", sede = 12, fome = 5, energia = 18 },
    cafe_gelado = { "cafe", "Tomou um café gelado", "Had an iced latte", sede = 24, energia = 18, frio = 0.2 },
    cerveja = { "alcool", "Tomou uma cerveja", "Had a beer", sede = 10 },
    vinho = { "alcool", "Tomou uma taça de vinho", "Had a glass of wine", sede = 5 },
    espumante = { "alcool", "Tomou uma taça de espumante", "Had a glass of champagne", sede = 5 },
    drinque = { "alcool", "Tomou um drinque", "Had a cocktail", sede = 7 },
    dose = { "alcool", "Tomou uma dose", "Had a shot", sede = 1, goles = 1 },
    -- comidas
    combo = { "comida", "Comeu um combo", "Had a full meal", fome = 52, sede = 20 },
    prato = { "comida", "Comeu um prato quente", "Had a hot meal", fome = 42, sede = -2 },
    hamburguer = { "comida", "Comeu um hambúrguer", "Ate a burger", fome = 38, sede = -5 },
    sanduiche = { "comida", "Comeu um sanduíche", "Ate a sandwich", fome = 34, sede = -3 },
    taco = { "comida", "Comeu tacos", "Ate tacos", fome = 30, sede = -3 },
    cachorro = { "comida", "Comeu um cachorro-quente", "Ate a hot dog", fome = 28, sede = -4 },
    cafe_manha = { "comida", "Tomou um café da manhã", "Had breakfast", fome = 28, sede = -3, energia = 3 },
    pizza = { "comida", "Comeu uma fatia de pizza", "Ate a slice of pizza", fome = 24, sede = -4 },
    salgado = { "comida", "Comeu um salgado", "Ate a savory pastry", fome = 20, sede = -3 },
    cereal = { "lanche", "Comeu cereal", "Ate some cereal", fome = 24, energia = 3 },
    barrinha = { "lanche", "Comeu uma barrinha", "Ate a snack bar", fome = 15, energia = 5, sede = -3 },
    doce = { "lanche", "Comeu um doce", "Ate a pastry", fome = 14, energia = 4, sede = -3 },
    salgadinho = { "lanche", "Comeu um salgadinho", "Ate some chips", fome = 12, sede = -6 },
    petisco = { "lanche", "Comeu um petisco", "Ate a bite", fome = 12, sede = -2 },
    sorvete = { "lanche", "Tomou um sorvete", "Had an ice cream", fome = 10, sede = 4, energia = 2, frio = 0.3 },
    chocolate = { "lanche", "Comeu um chocolate", "Ate some chocolate", fome = 9, energia = 6, sede = -3 },
    fruta = { "lanche", "Comeu uma fruta", "Ate some fruit", fome = 9, sede = 8, energia = 2 },
    -- outros
    adrenalina = { "nada", "Adrenalina", "Adrenaline", energia = 25 },
    kit = { "kit", "Curativo", "First aid" },
    nada = { "nada", "", "" }, -- cigarro, caixa de cerveja fechada, municao...: conhecido, sem efeito no corpo
}
local CODIGOS = [[
agua 69BC5388 54A26FAD 80FCF4FA B71C4296 5D349346
coco 0DB663CA 84E16624
refri 40E3C482 74D97430 AA685F49 140FB29A 65F8D66F C16EC68A 3F9C09B6 27438502 1DB7DCA8 AB867DF1 CCB4EFEE C56E5B95 C93A2EE0 19915FA3 342A3550 464A9E5E
refri 4990FB84 547DC52A 6212154E 84C1307F 8D5A713A 1A5650DC 93F6104D 5A0A8A9B 994BD97C 3EFBB9FC D52E7E79 292B28DD 37E10BF1 74E110A7 8C80E5FC B85AD916
refri 064B74FA 49BDAFAA 8B9002AC 0ED3CE50 13E4A4A1 166EC762 9A73D0F5 E23C6012 2C19F463 85B861F2 C3B52E66 01FE50F5 65136655 75801783 776EC55F AA9A3D95 E67473E4
refri_g 92603F35 CD2C02F4 4AB92FEC 4B1BFEE2 37CB8A11 3A795D9D 2836B918 A6056683 0DEA8480 99534D1F 115FBD3A 91FF8CA8
suco 7D78B996 96FB4B5B 1E481A7A 9AD1C50D C793DFAE 2CD2D99F 4E00D208 9F5B62D9 8CD6ECFA
limonada 1AF48C70 98981D83 A94423B1
cha 93E4D941 40532CB8 17169BF3 F76D968C 115CF094
raspadinha 220E03B2 4B9A56CA 5A07F3A5 6A96BD85 16ECE883 BE8F2345 2A8F6B6F 5E920DC3 1BAC8C01 653EE8F7
vitamina 24E8FFC5 B6332257 258B0101 B438459D 0547EBB7 6DCAEA85 917931E1 DF981C54 F309C73B 6E1ABAAE 4451671C
milkshake 85921911 C0A2E2AB 14F100E4 38D67A2E 55BACA9F 69215D58 BF11C481 05D43B8B
proteina 559C7B9F E05B994B E3993CA6
energetico F1141769 2A9057EE 84E37E58 A358F334 DD932259
cafe 08C43C79 422829A1 980A7E5E B1162090 EB2F2D22 F6F998E4 9088C936 001C44E7 05D934AD 50DA89D7 6B4582D8 976D3D8E AE2A825C B722805D E92E30F3
cafezinho F40AE860 18D42EA8
cafe_leite BC449001 D56562A8 4DE05583 DCA20F76 801C928C BD6D5385
cafe_gelado CEABBA1B
cerveja 9A004546 A3E67035 A8B4C17A 1B00D542 367DE062 644970A6 6CE9804C F6267653 BD76596E 49A19CB4 7936C965 868BC293 8E2245EF E2066C90 5432B06B B71DFB36 71E14C35 9B086567 8019DF14
cerveja 17DFA60F 866B1ADE 03EDEA23 D123A7B0 82FD0B7D 9A754A3D 10C90225 C9DABB95 6F30B383 82C50F74 B95F78D2 DBD9DB1F F27B3598 1F206A98 54511C20 D8F22377 8A9873EA D399E63C
vinho 4C3A3065 B04826AD C6D70677 2E232A99 092F4A6C 77969DA8 17ACB3C9 78511F25 0E84BD6B 1DF57EE6 80D4B024 ED97D4EA F5D15DCB D5386869 0B943D53 140FDF46 76EEB4A2 871ABCB8 F4EBD0A0
vinho 97A17189 8B8121A8 C06CA316 823BCD3C BD58BDCD 23BEFBD1 508594EC 9562D01E C0333875 DF49AD05 F3E54EC0
espumante 507F402D DD0AC33A 1232AB7D D39A2562 7B59C3A3 18F783FC 306514F9
drinque 6761F7F5 A2DED0A5 6BD13AB5 BF90DB24 566012A9 1B09EF4B C64BF4EE 8941FADB 1F0B266B 3A34221E E66A67E8 017D512A 0110FAC4 E77E6A8C F3FA6F5C E390D3F5 ED869C68 560BCF31 36DDD474
drinque 12974411 CFC9952A 5B8B48C4 336373B9 AA203560 B549DE5D 4357264A DE112231 840E18D4 16EDF035 34AE4211 67633201 D5D022E7 3E8B4804 5B24B1B1 A6BDC9FF 0CD0CEDD 1BA98B42 26B27BC7 0E9E2038
dose 2A91A3B2 269DA594 F1F30F1F 2649913B F9F68569 083521E6
combo 725F9AC8 903C0738 D6C1E1F1 3FF4FB72 417EC42C 4470E54F 6C83D70D F1E20B0F 15DA2829 4C52060A D3983B19 56A43A69 44314837 0337F9EA 4F7F8C5B 3D3ADA7D 7FA287CA EE1EEA37 877CE24C 34C3CBFA 186F2C52
prato 084E4017 5CFD3336 CFA0513A 5FCB92CD
hamburguer 2E68FCC6 D14F014F FC4A19D5 5335525D A5692751 79F84220 F0B0863F BDCF6458 58DD77E8
sanduiche B34B51F9 C8C5B969 B91C1A16 152A5231 9F8148BA A2DD9CF2 4CDDC18F F7FFC993 DFD0351D 631CC8B4 27D2F782 75207F7A 830B1D68 B63B38F6 E1AD7349 522E6737 5671B699 BCC97AB7 F0218820 5EC06554
taco 45EADEEE 0FBFDE55 F7A4B231 1282E3DB
cachorro 342C6FB4 58C85228 C592A013 A6222DC2
cafe_manha BE016FFA D51DD931 AF99A4B8 CE64984F
pizza 92D8F570 A0A290F7 9D3B8A1D
salgado 835296DD 14EB6F31 43DB61F5 6D7F58CB A48FAACF
cereal 8C89F165 36E74621
barrinha 71368DCF 2BEDA44A 9ACF60DC FB46C2FD 52E466E7 830AD3DE 918F1678 65428BA3 903BEE40 BF5AF20F
doce EF98FD0E B8399391 31937DF3 42FBAF03 66BBE465 EA94B33A
salgadinho 590FF684 C2AF49A0 F3B3957B 1BFBEE46 E4679774 1E9FA0BA 30C97AC1 B6422E07 71000841 3E18C39A 52E1F510 5CB22C9C F488EA4B 716FEA13 D1AF50E3 703BDA1B 9898EB23 B4EE1FBB
petisco 9323DAC4 F4FB87A5
sorvete 49833B94 6400F08F 5AA9DDE1
chocolate 016F1802 306775F6 63D38F18 9EA4C770 B6D72077 6D98A2A2 891444F2
fruta F7680B7A 4406FED0 810F012B 6B36D3C5
adrenalina 11B52F05
kit D2801C3F 5D2BDB2E
nada BFD0C5C4 E7DB948F A73AAF14 3C9C3511 D36B5C2B 86C4F67D DBECA8C0 083E46A4 A1DE5A95 1B91FBFB AEF4A2D2 2C9435B6 0C6E5DB4 98C9086D 5377EBC6 A97B9828 38586BE1 A6D437AF 06210773 2D06662E 019ACBB9
nada 0BB543A8 192069E0 9B848BA9 EA3D1BF4 0FF86874 E7429709 CA85179B 546CF15C A20B0C97 6897989F 84648FA4
]]
-- ------------------------------------------------------------------ o que esta na mao, gole a gole
-- No jogo, pegar nao e beber: a garrafa fica na mao e cada aperto do botao e um gole. O estado que o jogo informa so
-- vale para uma das maos (com a garrafa vazia numa e a nova na outra, ele fala da vazia), entao vale o gesto: a mao ir
-- ate a boca. Medido no jogo (24/12/2026): segurando, a mao fica a 50 cm ou mais da cabeca; bebendo, a 25-28 cm.
-- Goles contados no jogo: cerveja 6 (o primeiro aperto so abre), agua 4, cafe 5, shake 4.
local PERTO, LONGE = 0.335, 0.4
local GOLES, MORDIDAS = 5, 4
local function nova_mao(achar: (number) -> any, nat: any, vez: any): (any, number, number, boolean) -> boolean
    local r: any = nil
    local osso: any = {}
    -- distancia da mao mais perto da cabeca; nil = o jogo nao informou
    local function distancia(jog: any): number?
        if osso.jog ~= jog then
            osso = { jog = jog }
            for k, nome in pairs({ d = "SKEL_R_Hand", e = "SKEL_L_Hand", c = "SKEL_Head" }) do
                local ok, i = nat("PED::GET_PED_BONE_INDEX", "h,u32->i32", jog, vise.joaat(nome))
                if ok and type(i) == "number" and i >= 0 then osso[k] = i end
            end
        end
        if not (osso.c and osso.d and osso.e) then return nil end
        local ok, cx, cy, cz = nat("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", jog, osso.c)
        if not ok or type(cx) ~= "number" then return nil end
        local menor = 9.0
        for _, k in ipairs({ "d", "e" }) do
            local okm, x, y, z = nat("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", jog, osso[k])
            if not okm or type(x) ~= "number" then return nil end
            menor = math.min(menor, math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2 + (z - cz) ^ 2))
        end
        return if menor > 0.05 then menor else nil
    end
    local function engolir(parte: number)
        r.goles += 1
        r.parte += parte
        vez.gole(r.e, parte)
        if r.parte > 0.99 then r.parte, r.inteiro = 0, true; vez.fim(r.e) end -- a xicara pode ser enchida de novo: recomeca
    end
    -- sumiu da mao: sozinho logo depois da boca = comeu ou bebeu tudo; largado pela metade vale o que foi
    local function acabar(agora: number, sozinho: boolean)
        local q = r
        r = nil
        if not q or not q.e or q.parte <= 0 then return end
        if sozinho and agora - q.boca_em < 3 then vez.gole(q.e, 1 - q.parte); vez.fim(q.e)
        elseif q.parte >= 0.4 then vez.fim(q.e) end
    end
    return function(jog: any, agora: number, id: number, no_mundo: boolean): boolean
        if id == 0 then
            if r then
                r.sumiu = r.sumiu or agora
                if agora - r.sumiu >= 0.6 then acabar(agora, not r.no_mundo) end
            end
            return false
        end
        if r and r.id ~= id then acabar(agora, false) end
        if not r then
            r = { id = id, e = achar(id), desde = agora, goles = 0, parte = 0, boca_em = -1e9 }
            vez.viu(id, r.e)
        end
        r.sumiu, r.no_mundo = nil, no_mundo
        local e = r.e
        if not e then return false end
        if no_mundo then r.boca = nil; return false end -- pegando, largando ou servindo: a mao passa perto do rosto
        if e.na_hora then -- kit medico e adrenalina: nao vao a boca
            if not r.inteiro and agora - r.desde >= 1 then engolir(1) end
            return false
        end
        if not (e.sede or e.fome or e.energia) then return false end
        local d = distancia(jog)
        if not d then -- sem a posicao das maos: vale inteiro depois de um tempo na mao
            if not r.inteiro and agora - r.desde >= 4 then engolir(1) end
            return false
        end
        if d < PERTO then
            r.boca = r.boca or agora
            r.boca_em = agora
            if not r.contou and agora - r.boca >= 0.6 then
                r.contou = true
                if not (r.inteiro and e.comida) then engolir(1 / e.goles) end
            end
            return true
        elseif d > LONGE then
            r.boca, r.contou = nil, false
        end
        return r.boca ~= nil
    end
end

return function(T: (string, string) -> string): ((number) -> any, (any, any) -> any)
    local efeitos: { [string]: any } = {}
    for chave, l in pairs(TIPOS) do
        local comida = l[1] == "comida" or l[1] == "lanche"
        efeitos[chave] = { chave = chave, tipo = l[1], msg = T(l[2], l[3]), sede = l.sede, fome = l.fome, energia = l.energia, frio = l.frio,
            comida = comida, goles = l.goles or (if comida then MORDIDAS else GOLES), na_hora = chave == "kit" or chave == "adrenalina" }
    end
    local por_codigo: { [number]: any } = {}
    for linha in string.gmatch(CODIGOS, "[^\n]+") do
        local chave, resto = string.match(linha, "^(%S+)%s+(.+)$")
        if chave and resto then
            for hx in string.gmatch(resto, "%x+") do
                local n = tonumber(hx, 16)
                if n then por_codigo[n] = efeitos[chave] end
            end
        end
    end
    local function achar(codigo: number): any return por_codigo[codigo] end
    return achar, function(nat: any, vez: any): any return nova_mao(achar, nat, vez) end
end
