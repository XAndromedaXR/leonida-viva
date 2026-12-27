# Leonida Viva 2.1: a living state, with real weather, people with their own lives and a newspaper

> Got the **Complete Package**? Start with `INSTALAR-TUDO.ps1`: it installs Leonida Viva and then offers the other mods one by one (S = yes, N = no). The files mentioned here are in the `1-leonida-viva` folder.

> 🇧🇷 Português: veja [LEIA-ME.md](LEIA-ME.md). Changelog: [MUDANCAS.md](MUDANCAS.md).
>
> Fan-made mod. Not affiliated with or endorsed by Rockstar Games or Take-Two Interactive. It contains no game files.

A **Luau mod for VISE** (GTA VI 1.0.2.1). Leonida is Florida, so everything here follows the real Florida: Miami's climate month by month, the ingredients the US weather service uses to forecast tornadoes, the animals of each habitat, the holidays, the price of gas and the daily routine of the people who live there.

## Install

Made for any launcher with **VISE 0.9.5 or newer**: VIctory Suspect, Vodka, Tequila, Anachronic, Kelvaroq, Coroq and others. It was developed on VIctory Suspect 2.4.0, with VISE 1.1.0.

1. Close the game and the launcher.
2. Unzip the package anywhere, right-click `instalar.ps1` and choose **Run with PowerShell**. It finds the launcher by itself, copies only the mod's files and checks them one by one.
3. Start the game. Two apps show up on the in-game phone: **Weather** and **News**. There is no new HUD on the screen.

**By hand:** copy the package's `scripts` folder into the launcher folder, the one that holds `vise.ini`, merging it with the existing `scripts` folder. On VIctory Suspect that is `%LOCALAPPDATA%\VIctorySuspect\versions\v2.4.0`.

**Updated the launcher?** Each launcher version uses a new folder: run `instalar.ps1` again. It brings along what the mod had already saved on the previous version. VISE accepts up to 32 scripts in the `scripts` folder; Leonida Viva uses 20.

**To remove it:** run `desinstalar.ps1`. It only deletes what Leonida Viva installed.

**Settings and English:** the mod starts in Portuguese. On the in-game phone, open the **Weather** app (called *Tempo*) and go to the last page, **Settings** (*Ajustes*). ↑ and ↓ choose, **A** changes. Turn on *Inglês (ao reabrir o jogo)* and restart the game. You can also set `idioma = "en"` at the top of `scripts/leonida_viva.luau`.

## Weather and forecast

| Part | How it works |
|---|---|
| **Weather app on the phone** | Ten pages: now; next 24 hours; 7 days; sun and air; beach, tide and moon; **storms** (what is still missing for a tornado, and the latest ratings); the season; the **Pacific Ocean**; alerts; **settings**. It shows the same weather the game will get, with the error of a real forecast: almost none for tomorrow, much more 6 days out. |
| **The script of the day** | Every game date has its own weather: sun, late afternoon showers in summer, rainy days, winter cold fronts (the wind turns north and the temperature drops), dawn fog, hurricanes. The sky changes in smooth steps. |
| **Temperature** | Miami normals by month and hour, with clouds, rain, cold fronts and altitude. A summer shower cools the air a few degrees right away and leaves a cooler night. |
| **Seasons and years** | Humid summers with showers, dry winters with cold fronts, springs of dry brush. |
| **El Niño and La Niña** | The Pacific is simulated month by month, with the five real-life cases: neutral, El Niño, La Niña and, quite rare, the super versions of both. El Niño brings a colder, wetter winter with more tornadoes; La Niña brings a warmer, drier winter, more brush fires and more hurricanes. The stronger it is, the bigger the effect. In Settings you can let real life decide or lock one case. |
| **Thunder** | Arrives after the flash, 3 seconds per kilometer: a sharp crack nearby, a long rumble far away, muffled indoors or in a car. |
| **Sea** | The tide really rises and falls on the sand. Waves follow the wind, rough seas hit the seawalls, there is a beach flag (purple warns of man o' war and jellyfish) and a water temperature for each month. In the fall comes the **king tide**, which floods the low streets under a blue sky. |

## F1 to F5 tornadoes

A tornado **only forms when everything lines up**, as in real life: moist, unstable air, a low cloud base, a trigger (cold front, sea breeze, hurricane) and, for the strong ones, wind that turns with height. The Weather app lists each ingredient, with a green dot on the ones already in place.

| Origin | When | How it moves |
|---|---|---|
| Cold front | Fall, winter and spring | Southwest to northeast, fast |
| Severe weather day | Mostly spring | To the northeast |
| Sea breeze | Summer afternoons | Weak and slow, from the coast inland |
| Hurricane rainband | While the hurricane passes | Fast, to the northwest, wrapped in rain |
| Waterspout | May to October, morning and late afternoon, with light wind | Over the bays and the Keys; dies when it reaches land |

It prefers open country, swamp and neighborhoods. It almost never crosses the high-rise downtown or the hills. Most storms don't produce a tornado at all.

**Where it comes down from:** a cumulonimbus made with the game's own cloud, the same one Rockstar's missions put in the sky: a tower, an anvil on top, the rain curtain to one side and a wall cloud that lowers and rotates. Dust spins on the ground before the funnel arrives, and the tornado matures, shrinks, ropes out and dissolves. Some come wrapped in rain. The funnel is made of the game's own vapor and dust.

| Rating | Wind | What it does |
|---|---|---|
| **F1** | 138–177 km/h (86–110 mph) | Pushes cars off the road, breaks windows, knocks down branches and people |
| **F2** | 178–217 km/h (111–135 mph) | Lifts and rolls cars |
| **F3** | 218–266 km/h (136–165 mph) | Throws cars far away |
| **F4** | 267–322 km/h (166–200 mph) | Hurls cars; staying inside a house helps little |
| **F5** | over 322 km/h (200 mph) | Cars fly very far; the rarest tornado |

**The rating comes afterwards**, as in real life: a survey looks at the damage along the path and reports the strength, wind, track, width and how many buildings, trees and cars were hit. It is kept in the Weather app. A strong tornado that only crossed open fields may get a lower rating.

**To see one now:** press **Num7** (or **Alt + 7**). Each press shows the next one, from F1 to F5. Pressing it while one is on screen ends it. Facing the sea, you get a waterspout. To turn that key off, set `teclas_de_teste = false` at the top of `scripts/leonida_viva.luau`.

## Hurricanes

They happen in season (June to November), when the sea is warm. A hurricane shows up in the forecast 5 days ahead and may turn away. The day before, the alert goes off on every phone, gas stations have lines and empty pumps, the beach closes and boats stay in port. In the last hours the streets empty. Then come rising wind and rain, a dark sky, light objects dragged around, a sea that rises and floods the low streets, tornadoes in the rainbands, a blackout and the eye: the sun returns, people step out to look, and soon the wind comes back from the other side. The next morning there are branches, debris and crews on the streets, for several days. In the end it gets its **category from 1 to 5** (Saffir-Simpson scale: from 119, 154, 178, 209 and 252 km/h). The F scale is for tornadoes only.

## Nature in season

- **Brush fires:** from March to May the dry brush catches fire. The smoke column is visible for miles, the fire moves with the wind, stops at roads, scares the animals and only ends with rain, firefighters or nothing left to burn.
- **Sugar cane burns** in Ambrosia on workday mornings from October to March, and prescribed burns by rangers in winter.
- **Saharan dust:** from May to September, mostly June and July, a plume of dust crosses the ocean. For 2 to 4 days the sky turns milky, the air dries and it hardly rains.
- **Sargassum:** mostly in June and July, in waves of one to two weeks, the sea leaves seaweed along the tide line, flies included. In the morning the city cleans it up. Some years are much worse than others.
- **Seasonal insects:** fireflies, butterflies, dragonflies, mosquitoes at dusk and the lovebugs of May and September.

## Special dates

The mod uses the game's own calendar. Christmas (decorations from December 1 to January 6), New Year's with a countdown, the 4th of July, Halloween, Thanksgiving, Black Friday, Easter, Mother's and Father's Day, Valentine's Day, the Super Bowl, the Little Cuba street carnival and the long weekends.

Each date changes how many people and cars are out. On the 4th of July and New Year's Eve there are **fireworks over the water**, and the bang arrives late, as real sound does; people on the street stop, look up and film. Storms cancel the party.

## Emergency crews

- **After a tornado:** firefighters arrive with the siren on, search the rubble pile by pile and pull out whoever is trapped; the ambulance treats them and takes them to the hospital. Only then does the clean-up start.
- **After a hurricane:** they go house to house.
- **Power outage:** the utility crew stops at the pole, sets up cones and repairs it, and the lights only come back when they are done.
- **Car on fire:** firefighters arrive, move onlookers back, put it out with extinguishers and call the tow truck.
- **Someone faints in the heat:** the ambulance comes.

## Who cleans up afterwards

After a tornado, a hurricane or a crash, once the police and paramedics are gone, a crew shows up:

- the truck drives in on the road and parks nearby, and the crew gets out and sets up cones;
- they pick up the debris **piece by piece**, sweep, blow the leaves and wash the stains off the asphalt;
- the wrecked car leaves behind a **tow truck**;
- meanwhile traffic squeezes by, one direction at a time, and drivers who left their cars in fear come back once it is calm;
- after a tornado the **survey team** comes too, with a clipboard and a camera.

If there is shooting nearby, the crew runs and comes back later. It doesn't work during missions or while the police are after you.

## Wildlife

56 species, each in its own place, hour, season and weather:

- **beach:** gulls, sanderlings running with the waves, pelicans flying in line, frigatebirds, dolphins and, on nights from May to October, a sea turtle laying eggs;
- **swamp and canals:** herons fishing, spoonbills, alligators in the sun, otters, snakes at night, manatees in winter;
- **city:** pigeons, sparrows, cats at dusk, stray dogs, iguanas in the sun, raccoons at night;
- **country and woods:** deer and boars at dawn, turkeys, rabbits, armadillos, coyotes; panthers and bears are rare.

A flock takes off when you run and lands again when you stop. Dead animals attract vultures. Real cold knocks the iguanas down until it warms up. Before a tornado, birds flee over your head. The mod doesn't touch the game's own animals.

## People with their own lives

**Residents.** There are 1,407 of them in 275 homes. Each has a first and last name, an age, a home, a family, one of 25 jobs with a shift and days off, something they love and a temper. Hunger, thirst, sleep and leisure change what each one does, and their lives go on while you are away. People you often greet start greeting you. If someone dies, the household feels it, and one day somebody else moves in.

**Couples, families and grandparents.** Couples walk side by side, at the same pace, holding hands; they window-shop, go out for dinner, hug and give each other a kiss on the cheek. Parents take their kid to school, to the park and to the beach, and grandparents stroll with their grandchild. Children only appear in daytime, with their family, and nothing can hurt them: at the first sign of danger the family leaves.

**Everybody feels it.** People on the street sweat, slow down in the heat and hurry in the cold, look for shade, sit, drink water, cross their arms and run from the rain to a covered spot. Some can take more than others.

**Everyone reacts in their own way.** The weather alert goes off on phones in the street and people stop to read it. Facing a distant tornado, one films, one runs, one freezes; up close, everybody flees. Lightning nearby startles, a gale makes people hunch, good sun after gray days brings smiles, and when the power returns someone cheers. Courage, curiosity and mood differ from person to person. Faces, gestures and voices are the game's own, and Jason and Lucia have them too.

**Dressed for the weather.** There are 388 kinds of people, each with the outfits they already have in the game: tank tops, shorts and dresses in the heat; pants, hoodies and jackets in a cold front. Some feel the cold more than others, so the street never looks the same. Uniforms stay on. Jason and Lucia get a notice when their clothes don't fit the weather, and change by themselves when they wake up or stay at home, using their own wardrobe.

**Beach.** People arrive, put on sunscreen, sunbathe, read, swim, eat and leave. With lightning, rain or a red flag, everybody gets out of the water.

**Street jobs.** Garbage pickup, road work, gardeners, the utility company, parcel delivery, mail, movers, an ice cream truck with a line, cart vendors, sign spinners, parking officers and a TV crew that chases tornadoes, fires and bad crashes. Each at the right time of day.

**Situations.** There are 32, one at a time, each with its hour, place and reason: friends who run into each other, tourists asking for directions, a marriage proposal, a birthday, a fight outside a bar, a fender bender, a broken-down car, a purse snatching, a runaway dog, a gull that steals a snack, a protest against rent, the ATM line on payday...

The mod doesn't touch shopkeepers, the police or mission characters.

## Economy

Every day has its price for gas, groceries, hotels and rent, plus unemployment, tourists and a stock index. They rise and fall for a reason: good and bad years, high season, holidays, frost, hurricanes.

And it shows on the street: shopping bags on payday, a run on stores before a hurricane, empty shelves after it, more panhandlers when unemployment rises, a different price at each gas station.

**Your money is not part of this.** Nothing here charges you, pays you or touches your save.

## News app

The newspaper **reports what happens in your world**: the tornado with its survey rating, the brush fire, the rescue, the power coming back, the party, the protest, the price of gas and even your police chase. On quiet days it runs seasonal service stories. It has a front page, more news, money (with a 30-day gas chart), jobs and housing, a calendar and full stories. At night the background goes dark.

| Button | In the News app |
|---|---|
| ↑ ↓ | Pick a story |
| A | Open it |
| ← → or LB / RB | Change page or story |
| B | Back; on the front page, close |

## World sounds

Church bells on the hour, ship horns at the port (every two minutes in fog), cicadas in summer, frogs at night and after rain, sprinklers in the morning, a distant lawn mower, the ice cream truck jingle, generators and chainsaws after a hurricane, car alarms when thunder strikes overhead. Indoors and in cars everything sounds muffled. The sound files were made for the mod; the car alarm is the game's own.

## Your body and the streets

- **Footsteps on the controller:** each foot that touches the ground vibrates at the right moment, with the character's weight and the surface (sand, wood, metal...). Slopes, soft sand and soaked clothes slow you down.
- **Shooting:** camera kick, a different echo in the open, between buildings and indoors, aim that sways when you are tired or scared, ringing ears after a lot of shooting indoors.
- **Falls:** the jolt matches the height. If the character falls through the ground, they go back to the last solid spot.
- **Sleep, coffee, alcohol, flu and spoiled food** affect your body. A car parked in the sun turns into an oven.
- **Wet roads:** worst in the first minutes of rain; cars hydroplane above about 85 km/h (53 mph). Strong side winds push the car.
- **Lightning** really strikes during storms. Close hits are rare, and a closed car protects you.

**Injuries.** Gunshots, crashes, falls, fights, bites and fire leave a mark on the right part of the body. Cuts bleed: small ones stop on their own, big ones need a bandage. A hurt leg limps and takes days to heal. Bandaging is automatic: stand still for a few seconds at home, at a pharmacy, a market or a gas station, or use the game's own medkit. At the hospital a nurse walks up to you. If you are badly hurt on the street, someone calls an ambulance. Nothing is charged.

**Car trouble.** Rare, about once per hour of driving: a flat tire, an engine that overheats in the heat, a weak battery on a cold morning. Get out and stand still next to the wheel to change it. If you get stranded, wait near the car: the tow truck comes and fixes it on the spot, for free.

## Survival

Hunger, thirst, sleep and body temperature **show up in the bars the game already has**, with no new HUD:

- **Health:** well fed, it comes back faster; hungry, it comes back slowly and stops halfway; bleeding, it doesn't come back.
- **Stamina:** tired or thirsty, it refills slowly and never fully; in the heat, in the cold, soaked or limping, it runs out sooner.
- **Face and body:** sweat, a tired face, visible breath in the cold and a short game tip when things go too far.
- **Sun and shade count:** in direct sun the body feels up to 5 °C (9 °F) hotter. Too long in extreme heat can make you faint.

**Turn it on or off in game:** hold **← and → together for 2 s**, or press **Num \*** (or **Alt + S**). The choice is saved. With it off, the weather and everything else keep going.

**Eating, drinking and clothing have no button.** What counts:

- the game's own spots: fridges, vending machines, water fountains, bars, eating seated or standing;
- the game's inventory items, when the character uses one;
- food grilled on the campfire, eaten automatically when hungry;
- the clothes the character is wearing (light, medium or heavy), read from the game.

The mod never puts items in your backpack and never touches your money.

**Outdoor life:** camping in the wild with a campfire, cooking, sleeping outdoors, following tracks and hunting, fishing with Florida's real species and laws, binoculars, dirt on your body and car, fuel, electric charging and car washes.

## Controls

| Controller | Action |
|---|---|
| D-pad ↓ | Show in the corner, for 10 s, what you can do here |
| Hold ↓ (1 s) | Place action: camp (wild), sleep (near the campfire) or fish (water's edge) |
| Hold ← | Interact with the nearest spot (sit, lean). Again to get up. **Next to the campfire: puts it out** |
| Hold → | Binoculars |
| **Hold ← and → together for 2 s** | **Turn survival mode on or off** |

These actions only work on foot, standing still, not aiming, with the phone closed and outside menus. In a vehicle the D-pad stays with the game, and ↑ still opens the phone.

| Numpad | Laptop | Action |
|---|---|---|
| Alt | Alt | Show what you can do here |
| Num3 | Alt + 3 | Rest |
| Num5 / Num6 | Alt + 5 / Alt + 6 | Buy or sell the house you are at (no money is charged) |
| Num7 | Alt + 7 | Test tornado, from F1 to F5 |
| Num8 | Alt + 8 | Full weather report |
| Num + / Num − | Alt + = / Alt + − | Camp or sleep / fish |
| Num , | Alt + . | Binoculars |
| Num / | Alt + / | Put out the campfire |
| **Num \*** | **Alt + S** | **Turn survival mode on or off** |
| Home | | Interact with the nearest spot |

## Options

**On the in-game phone** (Weather app, last page, **Settings**; ↑ ↓ choose, **A** changes): the mod's weather; storms, tornadoes and hail; hurricanes; tides; wet roads and wind on the car; phone alerts; strong sun and mosquitoes; survival mode; sleep, flu and hangover; dying of hunger, thirst, heat or cold; controller vibration; dress for the weather; El Niño and La Niña; English texts. What you pick there wins over the file.

**In the files**, in the `CFG` block at the top of each one:

| File | What you can change |
|---|---|
| `leonida_viva.luau` | Language, weather, tornadoes, hurricanes, fuel and the rest |
| `leonida_sentidos.luau` | Vibration strength, gun kick, echo, wind and sea sounds |
| `leonida_moradores.luau` | `por_perto` (8, people nearby), `na_praia` (9, on the beach), `na_rua` (6, on the street): fewer people makes the game lighter |
| `leonida_limpeza.luau` | Turn each kind of crew and the tow truck on or off |
| `leonida_bichos.luau` | `bichos` (12 animals at most) and `grandes` (alligators, boars, bears...) |
| `leonida_familias.luau` | `grupos` (2 groups at a time), `criancas` (children), `maos` (holding hands) |
| `leonida_situacoes.luau` | `pausa` (seconds between situations) and `ligadas` (on or off) |
| `leonida_trabalho.luau` | Crews, solo workers and TV |
| `leonida_carro.luau` | `frequencia` (0.5 = half the car trouble) and each kind of problem |
| `leonida_ferimentos.luau` | Injuries, ambulance, nurse and days for a leg to heal |
| `leonida_sons.luau` | `volume` and each group of sounds |
| `leonida_natureza.luau`, `leonida_festas.luau`, `leonida_socorro.luau` | Turn each part on or off |

## Honest limits

- **The tornado is built from pieces the game already has:** cloud, vapor, dust and debris. A mod can't freely sculpt the game's cloud or knock down buildings and houses. That damage shows up in the survey, not on the building.
- **The same resident may show up with a different face** when you come back later. They pick their clothes by the weather.
- **In a hurricane,** the fixed beach umbrellas and chairs can't be put away, and windows in some buildings stay lit during the blackout: they are part of the map.
- **The child's face repeats:** the game has practically a single child model. The ice cream truck is the game's food truck, because there is no other.
- **Tree leaves don't change with the seasons.** What changes is the sky, the dry brush, the animals, the insects, the sea and the people.
- **A mod like this can't** replace the original gun sounds, change the hand animation at the fridge or fix internal bugs of the game and the launcher.
- **Game commands without a confirmed format are tested on the spot.** If one fails, only that part switches itself off, and `vise.log` says which one.
- It doesn't snow. In real Florida it almost never does either.

## If something goes wrong

1. The `vise.log` file, in the launcher folder, tells what happened. Copy it before starting the game again, because it restarts with every session.
2. The mod watches every new part. If the game closes twice right after using one of them, only that part is switched off, and the log shows `DISJUNTOR` with its name.
3. Each part is a separate file. To turn one off, move its file from `scripts` to `scripts\disabled`. For example, moving `leonida_bichos.luau` turns off only the wildlife.

## Files

| File | Contents |
|---|---|
| `scripts/leonida_viva.luau` | The main one: weather, survival, shops, houses, fuel |
| `scripts/leonida_tempo.luau` | The Weather and News apps on the phone |
| `scripts/leonida_noticias.luau` | The newsroom |
| `scripts/leonida_sentidos.luau` | Footsteps, weight, falls, shooting, echo, wind and sea |
| `scripts/leonida_moradores.luau` | Residents with routines, street people and the beach |
| `scripts/leonida_reacoes.luau` | How people react to the weather and to what happens |
| `scripts/leonida_roupas.luau` | Everyone dresses for the weather |
| `scripts/leonida_mar.luau` | Waves, water against seawalls and the hurricane around you |
| `scripts/leonida_limpeza.luau` | Clean-up crews, survey and tow truck |
| `scripts/leonida_bichos.luau` | Wildlife |
| `scripts/leonida_familias.luau` | Couples, families, grandparents and friends |
| `scripts/leonida_trabalho.luau` | Street jobs |
| `scripts/leonida_situacoes.luau` | The 32 situations |
| `scripts/leonida_economia.luau` | Prices, jobs, tourism and stocks |
| `scripts/leonida_socorro.luau` | Firefighters, ambulance and utility crew |
| `scripts/leonida_ferimentos.luau` | Injuries, bandages and hospital |
| `scripts/leonida_carro.luau` | Tires, engine, battery and tow truck |
| `scripts/leonida_natureza.luau` | Brush fires, sargassum and insects |
| `scripts/leonida_festas.luau` | Special dates and fireworks |
| `scripts/leonida_sons.luau` | World sounds |
| `scripts/lib/leonida_*.luau` | Forecast, Pacific, tornado, cloud and funnel, traffic, gestures and faces, outfits, body, realism, outdoor life, map data, English texts and lettering |
| `scripts/leonida_viva/` | Images and sounds |
| `plugins/LeonidaMotor.*` | Small optional piece: spawns cars that already have an owner and sends the steering wheel (read by the WheelBridge mod) straight to the car. Its source is in `motor/`. Wheel settings: `plugins/LeonidaMotor.ini` |

## Credits

- **Map data** (shops, gas stations, houses, streets, neighborhoods, scenarios, car washes, chargers): ViceNet, MIT license, © 2026 the ViceNet contributors.
- **Hospitals, garages, parks, churches and ports:** *GTA VI Landmarks Data*, [gtadb.org](https://map.gtadb.org) and contributors, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Positions were rounded and reorganized.
- **Model names and command formats:** ScriptHook VI NativeDB (modpapi/scripthook-vi, CC BY 4.0), ragetools/vi-natives, [ragetools/vi-data](https://github.com/ragetools/vi-data) and the public catalog [rage.tools](https://rage.tools).
- **Spawning people and vehicles:** the `npc_director` library that ships with VISE (MIT).
- **Drawing on the in-game phone screen:** technique found by vise-trailer (bagelshootingvertigo) and Palmshift (Piixell), also used by phone-kit (dazacode, MIT) and Vice Living. The code here was written for Leonida Viva.
- **Building doors:** if the *Open All Interiors* mod is installed, residents use its list of doors. Optional.
- **Ideas:** RDR2's *Basic Needs* and *Dynamic Seasons*.
- **Meteorology:** US weather services (NWS, SPC and NHC).

## License

MIT (see [LICENSE](LICENSE)). Third-party data keeps its own license (see Credits).
