--!nonstrict
-- Leonida Viva: o que alguem veste e quanto isso aquece (27/12/2026).
-- As roupas das pessoas da rua respondem pelas etiquetas do tempo do proprio jogo ("weatheringcategories": coats, hoodies, shorts...). As roupas do
-- Jason e da Lucia na historia nao respondem a essa pergunta (visto no jogo em 27/12/2026: tudo dava "nao", e o mod achava que ele estava sem nada),
-- mas cada peca delas tem a mesma etiqueta no guarda-roupa. Ai a roupa e copiada para uma lista, so para ler, e cada etiqueta e procurada nela.
-- Nada e vestido, trocado nem guardado aqui.
-- Uso: local Vestes = require("leonida_vestes")(nat)   local peso, nomes = Vestes.pecas(pessoa, e_quem_joga)
return function(nat: any): any
    local V: any = {}
    -- quanto cada peca aquece, da mais quente para a mais leve (uma peca com duas etiquetas conta uma vez so, pela mais quente)
    local PECAS: any = { { "coats", 3 }, { "jackets", 2.2 }, { "hoodies", 2.2 }, { "sweatshirts", 2 }, { "gilets", 1 }, { "shirts", 0.8 }, { "pants", 0.8 }, { "wraps", 0.6 }, { "basebottoms", 0.5 },
        { "dress", 0.4 }, { "gloves", 0.4 }, { "tshirts", 0.3 }, { "boots", 0.3 }, { "skirts", 0.1 }, { "tanktops", 0 }, { "shorts", 0 }, { "swimsuit", 0 }, { "bras", 0 } }
    local function i32(h: number): number return if h >= 2147483648 then h - 4294967296 else h end
    local CAT = i32(vise.joaat("weatheringcategories"))
    for _, p in ipairs(PECAS) do p[3] = vise.joaat(p[1]); p[4] = i32(p[3]) end
    function V.pecas(h: any, guarda_roupa: boolean?): (number?, string) -- quanto a roupa aquece (nil = o jogo nao disse) e o que e
        local peso, l = 0, {}
        for _, p in ipairs(PECAS) do
            local ok, r = nat("PED::_IS_PED_WEARING_ITEM_WITH_TAG", "h,i32,i32->b", h, CAT, p[4])
            if ok and r == true then peso += p[2]; table.insert(l, p[1]) end
        end
        if #l == 0 and guarda_roupa then
            local ok, k = nat("MISC::_REQUEST_OUTFIT_COLLECTION", "->i32")
            if ok and type(k) == "number" then
                local ok2, r2 = nat("MISC::_COPY_PED_OUTFIT_TO_COLLECTION", "h,i32->b", h, k)
                if ok2 and r2 ~= false then
                    for _, p in ipairs(PECAS) do
                        local ok3, r = nat("MISC::_REMOVE_OUTFIT_COLLECTION_ITEMS_WITH_TAG", "i32,u32->b", k, p[3])
                        if ok3 and r == true then peso += p[2]; table.insert(l, p[1]) end
                    end
                end
                nat("MISC::_RELEASE_OUTFIT_COLLECTION", "i32->", k)
            end
        end
        return if #l > 0 then peso else nil, table.concat(l, "+")
    end
    return V
end
