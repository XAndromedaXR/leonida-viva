-- Leonida Viva: que piso e este (24/12/2026). O jogo devolve um numero para o material do chao; esta tabela diz o tipo:
-- areia, areia_molhada, grama, terra, lama, cascalho, madeira, metal, duro (asfalto, cimento, pedra), tapete ou agua.
--   local PISO_DE = require("leonida_piso")   -- PISO_DE[numero] = "grama" (nil = material sem nome conhecido)
local JO = vise.joaat
local NOMES = {
    areia = "sand_loose sand_dry_deep sand_compact sand_track", areia_molhada = "sand_wet sand_wet_deep sand_underwater",
    grama = "grass grass_long grass_short grass_cropped hay leaves twigs bushes woodchips terrain_pine_needles",
    terra = "soil dirt_track dirt clay_hard clay_soft mud_hard", lama = "mud_soft mud_deep mud_pothole mud_underwater marsh marsh_deep",
    cascalho = "gravel_small gravel_large gravel_deep gravel_train_track rumble_strip",
    madeira = "wood_floorboard wood_plywood wood_solid_small wood_solid_medium wood_solid_large wood_solid_polished wood_floor_dusty wood_hollow_small wood_hollow_medium wood_hollow_large wood_chipboard wood_old_creaky wood_high_density wood_lattice laminate",
    metal = "metal_solid_small metal_solid_medium metal_solid_large metal_hollow_small metal_hollow_medium metal_hollow_large metal_chainlink_small metal_chainlink_large metal_corrugated_iron metal_grille metal_railing metal_duct metal_garage_door metal_manhole",
    tapete = "carpet_solid carpet_solid_dusty carpet_floorboard cloth rubber rubber_hollow",
    duro = "default concrete concrete_pothole concrete_dusty tarmac tarmac_painted tarmac_pothole breeze_block rock rock_mossy stone cobblestone brick marble paving_slab sandstone_solid sandstone_brittle ceramic roof_tile roof_felt plaster_solid linoleum",
}
-- os pisos novos do GTA VI tem nome em tres partes: road_tarmac_old, terrain_gravel_small, wood_hollow_generic...
local FAMILIAS = {
    grama = "terrain_grass terrain_leaves terrain_weeds terrain_hay", terra = "terrain_dirt terrain_soil terrain_clay", lama = "terrain_mud terrain_marsh terrain_swamp",
    cascalho = "terrain_gravel terrain_rubble terrain_shell terrain_shells", areia = "terrain_sand", madeira = "wood_solid wood_hollow", metal = "metal_solid metal_hollow",
    duro = "road_tarmac road_concrete road_asphalt road_brick road_cobblestone terrain_rock terrain_stone terrain_coral ceramic_solid stone_solid", tapete = "carpet_solid carpet_hollow rubber_solid rubber_hollow",
}
local JEITOS = "generic old new small medium large short long tall deep dry wet loose compact soft hard painted worn underwater"
local PISO_DE: { [number]: string } = {}
for tipo, lista in pairs(FAMILIAS) do
    for nome in string.gmatch(lista, "%S+") do
        PISO_DE[JO(nome)] = tipo
        for jeito in string.gmatch(JEITOS, "%S+") do PISO_DE[JO(nome .. "_" .. jeito)] = if tipo == "areia" and (jeito == "wet" or jeito == "underwater") then "areia_molhada" else tipo end
    end
end
for tipo, lista in pairs(NOMES) do
    for nome in string.gmatch(lista, "%S+") do PISO_DE[JO(nome)] = tipo end
end
-- materiais novos sem nome conhecido, vistos no jogo em 25/12/2026: cimento de calcada, degrau de pedra, calcada de blocos
for _, n in ipairs({ 0x93A0E045, 0xEA6F5EAD, 0xE70C9C92 }) do PISO_DE[n] = "duro" end
return PISO_DE
