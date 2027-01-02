# Malvinas - créditos y licencias

Cada recurso externo del juego, con su licencia. Los marcados CC0 se pueden usar sin pedir permiso.

## Personajes (assets/modelos: padre, madre, padre_camara, padre_living, madre_living, padre_pie, madre_pie, laura, martin, elvira, elvira_panuelo, hombre, zapato, vecino_1 a vecino_12 y gente_lejos)
- Cuerpos, caras, ropa y movimientos (desde la 0.22.0): "Microsoft Rocketbox Avatar Library", © 2020 Microsoft, licencia MIT (el texto está más abajo). https://github.com/microsoft/Microsoft-Rocketbox. Se usan 26 personas de la biblioteca, con los colores de la ropa retocados. No son personas reales del relato. Se arman con herramientas/civil_real.py.
- Zapato, camisas y camas de los que duermen, y proporciones del esqueleto: MakeHuman / MPFB, "MakeHuman system assets". CC0 1.0 - https://static.makehumancommunity.org
- Posturas de sentado, y el salto y los gestos del festejo: parten de la "Universal Animation Library", Quaternius. CC0 1.0 - https://quaternius.com/packs/universalanimationlibrary.html
- Cámara de fotos, pañuelo, gorra, mantita, carta, máquina de cortar el pelo y capa: hechos para este proyecto (herramientas/generar_padres.py y generar_vecinos.py).

## Texturas
- painted_plaster_wall: Amal Kumar, Poly Haven. CC0 1.0 - https://polyhaven.com/a/painted_plaster_wall
- asphalt_04: Jenelle van Heerden y Sergej Majboroda, Poly Haven. CC0 1.0 - https://polyhaven.com/a/asphalt_04
- concrete_pavement_02: Charlotte Baglioni, Poly Haven. CC0 1.0 - https://polyhaven.com/a/concrete_pavement_02
- bark_platanus: Dimitrios Savva, Poly Haven. CC0 1.0 - https://polyhaven.com/a/bark_platanus
- brick_wall_006: Jan Burghardt, Poly Haven. CC0 1.0 - https://polyhaven.com/a/brick_wall_006
- worn_plaster_wall: Dimitrios Savva, Poly Haven. CC0 1.0 - https://polyhaven.com/a/worn_plaster_wall
- leafy_grass, sparse_grass, weathered_planks y worn_corrugated_iron: Poly Haven. CC0 1.0 - https://polyhaven.com/textures
- hojas.png: hecha para Bahía Brava, del mismo autor de este proyecto.
- foto_laura.jpg y retrato_laura.jpg: capturas del propio juego (herramientas/revelar_foto.py). No es la foto de una persona real.
- Las demás: hechas para este proyecto (herramientas/generar_texturas.py).

## Sonidos de los capítulos dos, tres y cuatro
Grabaciones CC0 1.0 (herramientas/sonidos_base), mezcladas con herramientas/mezclar_tarde.py, mezclar_noche.py, mezclar_living.py, mezclar_calle.py, mezclar_cuartel.py y mezclar_cuadra.py. Se tomaron del paquete "game-sound-effects" de npm, que las junta y declara CC0: https://www.npmjs.com/package/game-sound-effects
- Pasos en la vereda (footstep_concrete): Kenney, "Impact Sounds". https://kenney.nl
- Puertas y crujidos del piso (doorClose, doorOpen, creak): Kenney, "RPG Audio". Golpes en la puerta (impactWood, impactPlank): Kenney, "Impact Sounds". https://kenney.nl
- Pájaros, aire libre, hojas, perro, cámara, motor, multitud, aplausos y bocinas (forest, bird, leaves, dog, camera, drill, crowd, applause, car_horn, bicycle_horn, car_start, lever, hammer, wood_chop, drum, clap): autores de OpenGameArt. El paquete no trae el nombre de cada autor; falta anotarlo. https://opengameart.org

Grabaciones reales CC0 1.0 agregadas en la 0.8.1, recortadas en herramientas/sonidos_base:
- auto_frena, auto_puerta: "1970s Ford; in; skid; out of car; footsteps" y "Car in and skids to stop; car doors", USC Cinema / Sunset Editorial. https://archive.org/details/SSE_Library_VEHICLES
- maquina_pelo: "Shave Head", qubodup. https://freesound.org/s/50856/
- marcha: "squad march.wav", martian. https://freesound.org/s/333907/
- hombres_discuten: "crowd ext medium loud walla Cuban men shouting arguing about basketball", kyles. En el juego suena detrás de una pared y no se entiende. https://freesound.org/s/362088/
- respira: "Man breathing regularly then faster", exe2be. https://freesound.org/s/512741/
- bandera_viento: "A flag flapping in the wind in the Mojave Desert", felix.blume. https://freesound.org/s/187364/
- plaza_asuncion: "220130_Asuncion_PlazaDeLaIndependentia_Morning", blaukreuz. https://freesound.org/s/747197/
- palomas: "pidgeons cooing city park.wav", pawsound. https://freesound.org/s/154865/
- palomas_vuelan: "Calm square ambience with pigeons and birds at St Saturnin Les Apt, France", Raphael.Malfliet. https://freesound.org/s/690572/
- plaza_nublada: "city square calm traffic wet quality and distant people in front of opera Marseille", kyles. https://freesound.org/s/451030/
- marcha_lejana: "protestcrowd.aiff", klangfabrik. En el juego suena a varias cuadras y no se entiende. https://freesound.org/s/131613/
- hinchada_calle: "Soccer Supporters in the Street.wav", Julien_Matthey. https://freesound.org/s/99496/
- festejo_argentino: "festejos Final Mundial de Futbol 2022 Argentina Campeon", Atilio_Sanchez. https://freesound.org/s/722993/
- grillos_noche: "Quiet Night Atmosphere – Soft Crickets (Eagle Mountain, Utah)", Goldenboy76. https://freesound.org/s/857163/
- ronquido_a: "Man Snoring - Freesound.wav", trentbh. https://freesound.org/s/233312/
- ronquido_b: "Light snores of a man sleeping", khenshom. https://freesound.org/s/500803/
- papel_carta: "Handling a letter.mp3", MarcelWagner. https://freesound.org/s/632116/
- elastico: "Bed Creak Slow", bmusic92. https://freesound.org/s/251449/

## Sonidos del campo de tiro
Grabaciones reales CC0 1.0 de freesound.org, recortadas en herramientas/sonidos_base y mezcladas con herramientas/mezclar_tiro.py:
- fusil_308: "308. calliber gun shots", Christian.Combrinck. Es el mismo cartucho del FAL, 7,62 x 51. https://freesound.org/s/764954/
- fusil_g3: "Heckler & Koch G3", areniporgen. https://freesound.org/s/712577/
- fusil_lejos: "Gun_Shot_87", SignatureSoundsOrg. https://freesound.org/s/876006/
- pistola_9mm: "9mm Pistol Gunshots", DledeSOUND. https://freesound.org/s/731942/
- recarga_fusil, manipular_fusil, gatillo_seco: "An M16 Rifle being reloaded while empty", "A rifle being moved around and handled" y "A rifle being dry fired once", serøutōnin--deprivəd. https://freesound.org/s/725397/ https://freesound.org/s/725403/ https://freesound.org/s/725402/
- recarga_pistola: "A generic 9mm pistol being reloaded once", serøutōnin--deprivəd. https://freesound.org/s/854499/
- vaina_cae: "Brass bullet shell casing drop onto concrete", GrayJoy. https://freesound.org/s/210102/
- tiro_en_tierra: "Single Rock hit Dirt.wav", worthahep88. https://freesound.org/s/319222/
- tiro_en_chapa: "S31-15 Shooting gallery; hitting metal targets.wav", craigsmith. https://freesound.org/s/675951/
- arrastre: "pine-forest--ww2-soldier--crawl--grass.wav", elonen. https://freesound.org/s/478381/
- respira_corriendo: "Heavy Breathing", Under7dude. https://freesound.org/s/163383/
- silbato: "Coach whistle", Chaos-Kid. https://freesound.org/s/817398/
- caida_tierra: "BODY FALL - V HVY - DIRT", leonelmail. https://freesound.org/s/504626/
- pasos_pasto: "Hiking Boot Footsteps on Grass", Fission9. https://freesound.org/s/521587/

## Tipografía (assets/fuentes)
- Barlow Condensed, © 2017 The Barlow Project Authors. SIL Open Font License 1.1 (ver OFL.txt)

- Letra de la carta de Ramón: Cedarville Cursive, © 2010 Kimberly Geswein. SIL Open Font License 1.1. Está en herramientas/texturas_base; en el juego va solo la imagen de la carta.

## Texto de la radio
- Comunicado N.º 1 de la Junta de Comandantes Generales, 24 de marzo de 1976. Documento histórico.
  Transcripción: https://www.educ.ar/recursos/129055

## Longdon (assets/sonidos)
Grabaciones CC0 1.0 de freesound.org:
- tiro_en_roca_1 a 4: sonido 858891, xtra1. https://freesound.org/s/858891/
- espoleta: sonido 876008, loganzsound. https://freesound.org/s/876008/

## Sonidos del combate (assets/audio)
- Combate y Ambiente (19 archivos): (las bombas se cambiaron en la 0.26.2, ver "Bombas") los mandó el autor el 25/12/2026 en Sonidos_Malvinas.zip. Según su LEEME, están sintetizados desde cero para este proyecto y no salen de películas ni de bancos de sonido.
- Archivo_Rotondo (5 archivos): recortes del video de Eduardo Rotondo, mandados por el autor, que dijo tener los derechos. El LEEME pide usarlos solo si el permiso escrito cubre también el audio. "columna_en_el_pueblo" suena en el capítulo 7, parte 1; los otros cuatro todavía no se usan.
  Crédito: Audio de archivo: Eduardo Rotondo. Usado con autorización.

## Bombas (0.26.2)

Grabaciones reales de freesound.org, todas CC0, guardadas en herramientas/sonidos_base y mezcladas con herramientas/mezclar_bombas.py. De ahí salen explosion_cerca, explosion_media, explosion_lejos y tierra_cayendo (assets/audio/Combate) y batalla_lejana_loop (assets/audio/Ambiente). Reemplazan a las sintetizadas de Sonidos_Malvinas.zip.

- canon_k55: "K-55 Artillery", qubodup, de un video del gobierno de Estados Unidos. https://freesound.org/s/184365/
- canon_ejercito: "Artillery Gunfire", qubodup. https://freesound.org/s/239137/
- canon_tiros: "Artillery Shots", qubodup. https://freesound.org/s/182822/
- explosion_tierra: "S17-25 Land explosion", craigsmith. https://freesound.org/s/674898/
- bombardeo: "S16-31 Bombardment with distant explosions", craigsmith. https://freesound.org/s/675609/
- derrumbe: "S09-15 Falling rock & dirt debris", craigsmith. https://freesound.org/s/675728/

El silbido de la granada que cae (silbido_01 a silbido_03, assets/audio/Combate) se mezcla con herramientas/mezclar_silbido.py, también de freesound.org y CC0:
- silbido_1 y silbido_2: "Incoming mortar 1" y "Incoming mortar 3", Zagge28. https://freesound.org/s/241840/ y https://freesound.org/s/241838/ . La ficha no dice si es una grabación directa o un efecto armado.
- silbido_canon: "R12-28-Cannon Shot and Whistling", craigsmith, de un archivo de efectos de cine. https://freesound.org/s/486026/

## Hecho para este proyecto
- Casa, calle, muebles, radio, sonidos, código.
- Camión militar: modelado con herramientas/generar_camion.py a partir de una imagen que mandó el autor (docs/referencias/objetivo_visual_camion.png). Sin marca ni insignias.
- Auto de la noche: modelado con herramientas/generar_auto.py, estilo sedán argentino de los setenta. Sin marca, insignia ni patente.
- Los sonidos del capítulo uno, incluidos los pasos dentro de la casa, están sintetizados con herramientas/generar_sonidos.py.

- Bandera, bombo, papelitos y letra de los cánticos del festejo: originales.
- Cuartel, peluquería y personajes del capítulo cuatro: hechos con herramientas/generar_cuartel.py y generar_conscriptos.py, sobre los mismos modelos de personas de arriba. Lugar y personas inventados, sin insignias.
- La cuadra, los que duermen, Ramón, Beto y las manos de Martín en la etapa de la noche: hechos con herramientas/generar_cuadra.py y generar_gente_cuadra.py, sobre los mismos modelos de personas. Las posturas y animaciones son originales. La carta se dibuja con herramientas/generar_carta.py.
- Pista de entrenamiento y conscriptos de uniforme: hechos con herramientas/generar_pista.py y generar_reclutas.py, sobre los mismos modelos de personas. El trote y la caminata parten de la "Universal Animation Library"; las demás animaciones son originales.
- El pueblo, los cerros, los vehículos, los soldados que marchan, la calle mojada y el cielo del capítulo siete: hechos con herramientas/generar_pueblo.py, generar_marcha.py y generar_texturas_pueblo.py. El video de Eduardo Rotondo se usó de guía para el lugar; las caras son de los mismos modelos de personas, no de quienes aparecen en él. Sin marcas, letras ni patentes.
- Soldado británico (assets/modelos/britanico.glb): hecho con herramientas/generar_britanico.py sobre los mismos personajes CC0 y movimientos que el soldado argentino. El dibujo del camuflado es propio y no lleva insignias. El fusil es el L1A1 de Sketchfab ya acreditado (CC BY-SA), que mantiene esa licencia.
- Monte Longdon: terreno, rocas, pozo, alambre, latas, tambores y cajas, hechos con herramientas/generar_monte.py. No copia un lugar exacto.
- Soldado, FAL, pistola 9 mm y campo de tiro: hechos con herramientas/generar_soldado.py, generar_armas.py y generar_campo.py. El uniforme y la mochila siguen las imágenes que mandó el autor (docs/referencias/uniforme_malvinas.jpg y soldado_argentino_1 a 7.jpg), sin insignias. Son un modelo propio: de esas imágenes no se copió ninguna malla. Los modelos de Sketchfab que se miraron como referencia no se usaron. Caminar y trotar parten de la "Universal Animation Library"; las demás posturas y las recargas son originales.

## Escaneos de Poly Haven (0.19.0)

Todos CC0, https://polyhaven.com. Preparados con herramientas/preparar_escaneados.py.

- Rocas (assets/escaneados/rocas.glb): "Rock Moss Set 01" y "Rock Moss Set 02".
- Matas (assets/escaneados/matas.glb): "Grass Medium 02" y "Wild Rooibos Bush".
- Cajones (assets/escaneados/cajones.glb): "Old Military Crate" y "Ammo Box".
- Suelo (assets/texturas): "Brown Mud 03", "Brown Mud Rocks 01" y "Burned Ground 01".
- Cielo de tormenta (assets/texturas/cielo_tormenta.jpg): "Mud Road (Pure Sky)".
- Grano de las piedras (0.23.0, assets/texturas/rock_boulder_dry_*.jpg): "Rock Boulder Dry", Dimitrios Savva y Rico Cilliers. https://polyhaven.com/a/rock_boulder_dry
- Cielo del amanecer (0.23.0, assets/texturas/cielo_amanecer.jpg): "Belfast Sunset (Pure Sky)", Dimitrios Savva, Greg Zaal y Jarod Guest, achicado y con menos color. https://polyhaven.com/a/belfast_sunset_puresky

La trinchera de "Los que quedan" (0.28.0), también de Poly Haven y CC0 (https://polyhaven.com/a/ y el nombre en minúsculas con guiones bajos):

- Rocas (assets/escaneados/rocas_longdon.glb, preparadas con herramientas/preparar_rocas_longdon.py): "Namaqualand Cliff 01" (Jenelle van Heerden, Rico Cilliers), "Namaqualand Cliff 02" (Dario Barresi, Rico Cilliers), "Rock Face 01" (Dario Barresi), "Rock Face 02" (Dario Barresi, Rico Cilliers), "Namaqualand Boulder 02" (Greg Zaal, Rico Cilliers), "03" y "05" (Jenelle van Heerden, Dario Barresi), "04" (Jenelle van Heerden), "06" y "Namaqualand Rocks 01" (Greg Zaal, Jenelle van Heerden), "Boulder 01" (Rico Cilliers).
- Pala y bidón: "Rusted Spade 01" (Blemonade) y "Metal Jerrycan Green" (Ulan Cabanilla).
- Paredes, pasto, chapas y bolsas: "Excavated Soil Wall" (Amal Kumar), "Withered Grass" (Charlotte Baglioni), "Corrugated Iron 02" (Jenelle van Heerden, Sergej Majboroda) y "Hessian 230" (colormass, Rico Cilliers).
- El terreno, la trinchera, el refugio y lo demás: hechos con herramientas/generar_trinchera.py.

El fuego y el humo de las explosiones (assets/texturas/explosion_fuego.png y explosion_humo.png) salen de una simulación propia: herramientas/simular_explosion.py. Las bocanadas del humo que queda (bocanadas.png) son ruido generado por herramientas/generar_bocanadas.py.

## El frío y los gritos lejanos de Longdon (0.19.0, assets/audio/Frio)

Grabaciones reales de freesound.org, CC0, con el volumen parejo y recortadas.

- respira_temblando_loop: "Male_Breath_Scared_Frozen_Loop_Stereo.wav". https://freesound.org/s/554906/
- se_frota_las_manos: "Person Rub Hands Together 1", FunWithSound. https://freesound.org/s/361673/
- radio_voces: hecha con el mismo gritos_lejos, pasado por radio con herramientas/pasar_por_radio.py.
- gritos_lejos: "R15-73-Small Group of Men Shouting", craigsmith. Suena lejos y no se entiende. https://freesound.org/s/480805/
- latas_alambre: "rattling of cans.wav", jpjurilla. Las latas del alambre, en "El ataque" (recortada, sin graves y con un poco de eco). La versión de partida está en herramientas/sonidos_base. https://freesound.org/s/562407/

## Los disparos del combate (0.29.1, assets/audio/Combate y assets/sonidos)

Grabaciones reales de freesound.org, CC0, mezcladas con herramientas/mezclar_disparos.py. Las versiones de partida están en herramientas/sonidos_base/tiros. Reemplazan a los tiros del paquete de 24 sonidos, que estaban hechos por computadora.

- fusil_afuera: "shooting_2.ogg", mchrpt. Un fusil tirando al aire libre: el chasquido de todos los tiros. https://freesound.org/s/660977/
- g3: "Heckler & Koch G3", areniporgen. El mismo cartucho del FAL. https://freesound.org/s/712577/
- barrett: "50CaliberOnePigRoast2012.mp3", kvgarlic. Solo los graves. https://freesound.org/s/169170/
- bosque: "Rifle kaliber 6.5-55 compressed the spike by 12 dB.wav", straget. La cola y el eco. https://freesound.org/s/410552/
- campo_lejos: "G35-14-Booming Rifle Blasts.wav", craigsmith. Los tiros de lejos. https://freesound.org/s/438579/

## Los gritos del combate (0.29.0, assets/audio/Gritos)

Grabaciones reales de freesound.org, CC0, recortadas y emparejadas con herramientas/mezclar_gritos.py. Las versiones de partida están en herramientas/sonidos_base/gritos. Son actores, archivos de sonido y gente que se grabó gritando: ninguna es de la guerra.

- orden: "R21-25-Man Yells Hold Up", craigsmith. https://freesound.org/s/481758/
- asalto: "Scream 2", ihitokage (https://freesound.org/s/656065/); "Man Screaming - Again", esmayorga (https://freesound.org/s/569083/); "R28-33-Man Long and Short Yells", craigsmith (https://freesound.org/s/482801/)
- asalto_coro: "CRWDBatl_Crowd Yells Charge", ShangusBurger. https://freesound.org/s/763823/
- dolor: "Soft Male Vocal, Short Pained/Exhertion Groans", salemaudio (https://freesound.org/s/803168/); "WoundedMaleShort", AncientWarrior (https://freesound.org/s/567989/); "Male Screams [1]", marc3122 (https://freesound.org/s/556976/)
- caida: "Wounded man scream", joseppujol (https://freesound.org/s/221544/); "Male Death 4", scorpion67890 (https://freesound.org/s/396801/); "Man Screams", Capt_Bligh1 (Sam Qualiana) (https://freesound.org/s/690702/); "Grito-hombre", esmayorga (https://freesound.org/s/356313/); "Medium Male Pain Grunts", unfa (https://freesound.org/s/610998/)
- quejido: "Medium Male Pain Grunts", unfa; "Wounded man", Ranner (https://freesound.org/s/488424/)
- nuestro: "15-GritoCuidado", ureuchiha (https://freesound.org/s/471720/); "GRITOS_LEJANOS", SAUL92 (https://freesound.org/s/365004/); "76-GritoPersona", Caap (https://freesound.org/s/427124/); "39-gritos hombre", Tomycatts (https://freesound.org/s/429336/)

## Voces de la película (0.20.0, assets/voces_pelicula)

- Película "Iluminados por el fuego" (2005), dirigida por Tristán Bauer. El audio sale del video La_Guerra_De_Malvina_Representacion.mp4 que mandó el autor del juego, cortado con herramientas/cortar_pelicula.py. Los subtítulos están en datos/voces_pelicula.csv.
- En el contraataque (0.23.0) se agregaron "Ahí es donde se combate de verdad", "Rápido, muévanse", "Viva la patria" y "Vamos, soldados".
- **Permiso:** el autor del juego declaró el 25/12/2026 que tiene el permiso escrito. **Falta guardar la copia acá: hasta que esté, el juego no se publica ni se reparte con estas voces.**
- Las voces van en su propia carpeta para poder sacarlas sin tocar lo demás. No se clonó ni se modificó ninguna.
- Los personajes del juego tienen nombre, cara y uniforme propios: no reproducen a los actores.

## Soldados: caras, cuerpos y movimientos (0.21.0)

- "Microsoft Rocketbox Avatar Library", © 2020 Microsoft, licencia MIT. https://github.com/microsoft/Microsoft-Rocketbox. Referencia: M. Gonzalez-Franco y otros, "The Rocketbox Library and the Utility of Freely Available Rigged Avatars", Frontiers in Virtual Reality, 2020.
- De ahí salen los cuerpos, las caras y los movimientos de actores del teniente, el sargento, Beto, Ramón, Sosa, los conscriptos y los británicos de la primera parte, Longdon, el pozo, el repliegue y el pueblo (assets/modelos: teniente, sargento, beto_pozo, ramon_pozo, monte_1 a 5, beto_longdon, ramon_longdon, sosa_longdon y britanico).
- Cambios (herramientas/ropa_real.py, movimientos_reales.py y gente_real.py): el uniforme pasa a verde oliva o a un camuflado propio, sin insignias ni nombres; las caras tienen tierra y frío; el cuerpo y los movimientos se adaptan al esqueleto del juego. El equipo, los fusiles y las posturas de combate son los de antes.
- La corrida de combate (0.23.0, assets/modelos/carrera.glb) sale de la misma biblioteca, con herramientas/carrera_real.py.
- Son personajes de una biblioteca: no representan a ningún soldado ni a ningún actor de la película.

Texto de la licencia:

> MIT License
>
> Copyright (c) 2020 Microsoft
>
> Permission is hereby granted, free of charge, to any person obtaining a copy
> of this software and associated documentation files (the "Software"), to deal
> in the Software without restriction, including without limitation the rights
> to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
> copies of the Software, and to permit persons to whom the Software is
> furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in all
> copies or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
> IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
> FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
> AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
> LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
> OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
> SOFTWARE.

## Ambiente de la primera parte (0.21.0)

Poly Haven, CC0, https://polyhaven.com:

- Cielo (assets/texturas/cielo_nublado.jpg): "Overcast Soil (Pure Sky)", Jarod Guest y Sergej Majboroda.
- Campamento (assets/modelos/campamento.glb): "Barrel 01", Jorge Camacho; "Metal Jerrycan Green", Ulan Cabanilla; "Wooden Military Crate", Prabhjinder Singh; "Barrel Stove", MP. El tambor y el cajón están repintados de verde, sin carteles.

Las carpas y las lomas del horizonte (lomas.glb) son propias: herramientas/generar_campamento.py. La garúa y la bruma (scripts/clima.gd) también.

## Fusil L1A1 (assets/modelos: brazos_l1a1.glb, el L1A1 de soldado.glb y sus texturas)

- "L1A1 SLR - Animated", de user77, licencia CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/). https://sketchfab.com/3d-models/l1a1-slr-animated-a7bf6558c54443e7ab9a75e07eb0a1cd
- Ese modelo parte de otros dos: los brazos y las animaciones de "battle rifle animated", de DJMaesen (bumstrum), CC BY-SA 4.0, https://sketchfab.com/3d-models/battle-rifle-animated-83307e082fe14162960712d22d25b5e4; y el fusil de "[FREE - Modular] L1A1 SLR", de Apeture_Aerospace, CC BY 4.0, https://sketchfab.com/3d-models/free-modular-l1a1-slr-d63c3e0d97464bc5b2a58cadf35e52f5
- Cambios (herramientas/preparar_l1a1.py): tamaño real, texturas más chicas, manga del color de la campera del soldado, una pose para correr y las animaciones separadas por movimiento. Los archivos modificados siguen con la licencia CC BY-SA 4.0.
- Otros cambios (0.24.0): el juego pinta de negro las piezas de plástico, y herramientas/tejer_guantes.py teje guantes de lana sobre la textura de los brazos (assets/texturas/guante_lana_*.jpg, dibujo propio sobre esa textura, también CC BY-SA 4.0).
- Los tiros del L1A1 salen de las mismas grabaciones del FAL, porque usa el mismo cartucho.

- Living y televisor del capítulo tres: modelados con herramientas/generar_living.py. La tele es inventada, sin marca. El relato del partido es original.

## Los que quedan (0.25.0)

- Música del recuerdo y de la calma (assets/sonidos/musica_recuerdo.ogg y musica_calma.ogg): originales, compuestas con herramientas/componer_quedan.py. El piano y las cuerdas suenan con el banco de sonidos FluidR3 GM, de Frank Wen, licencia MIT.
- Radio de campaña (assets/modelos/radio_campana.glb): modelo propio, sin marca ni inscripciones, hecho con herramientas/generar_radio_campana.py.
- Foto de la familia y su dorso (assets/texturas/foto_familia.jpg y foto_familia_dorso.jpg): propias, sacadas dentro del juego con herramientas/foto_familia.tscn y reveladas con herramientas/revelar_familia.py. La letra del dorso es Cedarville Cursive, de Kimberly Geswein, licencia SIL OFL 1.1.
- Los movimientos chicos del cuerpo salen de la biblioteca Microsoft Rocketbox (MIT) que ya usa el juego. Rocas, telas y sonidos: los mismos de Longdon y del pozo.

## Movimientos de los heridos (0.34.1, assets/animaciones/heridos.res)
Son capturas de movimiento de personas reales, de la base de Carnegie Mellon: "The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217." Se puede usar, copiar y modificar, también en juegos que se vendan; lo que no se puede es revender la base (https://mocap.cs.cmu.edu/faqs.php).
- Capturas: 90_18, 111_12, 111_21, 111_03, 113_08, 139_16, 140_08, 77_18, 77_20, 82_05, 91_24 y 91_26, sacadas de https://huggingface.co/datasets/codepawl/cmu-mocap-glb (mismos términos).
- Cómo se encadenaron: `herramientas/heridos/LEEME.md`.
- Las ocho animaciones que trajo el autor en `Soldado_Herido_Malvinas.zip` estuvieron en la 0.34.0 y ya no se usan.

## La distancia de casa (0.35.0)
- Avión por arriba de las nubes: "Jet fighter flyby over Bardenas Reales Spain", de JoanCalsina, CC0. https://freesound.org/s/851222/
- Pasos sobre piedra: "Walking over talus on Keno Hill", de SoundsLikeYukon, CC0. https://freesound.org/s/819795/
- Los dos se mezclan con `herramientas/mezclar_distancia.py`. Lugar, soldados, objetos, viento y radio: los mismos de Longdon y del repliegue.

## La distancia de casa, escena 2 (0.36.0)
- A-4B Skyhawk (assets/modelos/skyhawk.glb): modelo, texturas y pintura del autor del juego. Acá solo se achicaron las texturas.
- Cabina y motor desde adentro: "G10-07-Constant Jet Noise - Interior", de craigsmith, CC0. https://freesound.org/s/437922/
- Aviones que pasan cerca: "Fighter jets pass nearby", de PostProdDog, CC0. https://freesound.org/s/581098/
- Música (assets/sonidos/musica_cielo.ogg y musica_cielo_vuelta.ogg): original, compuesta con herramientas/componer_cielo.py. Suena con el banco de sonidos FluidR3 GM, de Frank Wen, licencia MIT.
- Radios de aviones de 1982 (assets/audio/Aviadores, no están en el repositorio): dos audios entregados por el autor el 30 de diciembre de 2026, que según el autor son reales y tiene permiso para usarlos en el juego. **Falta:** quién dio el permiso, cómo quiere figurar y la copia del mensaje. Se arman con herramientas/traer_aviadores.sh.
- Buques HMS Sheffield, HMS Antelope y HMS Hermes: modelos hechos por el autor del juego, entregados el 30 de diciembre de 2026. El Sheffield está en la escena 3 del capítulo IV (assets/modelos/sheffield.glb, con las texturas achicadas por herramientas/preparar_buque.py). El Antelope está en la escena 2, en la bahía (assets/modelos/antelope.glb, achicado igual). El Hermes está en la escena 4, San Carlos.
- Super Étendard y misil Exocet (assets/modelos/super_etendard.glb): hechos para el juego con herramientas/generar_super_etendard.py. Las chapas pintadas (assets/texturas/super_etendard_chapas.png), con herramientas/generar_chapas_super_etendard.py; la palabra ARMADA usa la letra Liberation Sans, licencia SIL OFL 1.1. Largo y envergadura, de https://argentina.gob.ar/armada/aviacion-naval/unidades/super-etendard
- Sonidos de la escena 3, grabaciones CC0 1.0 de freesound.org mezcladas con herramientas/mezclar_distancia.py: "back of ferry boat.wav", mrmayo, https://freesound.org/s/74916/ (el mar); "ferry outside deck motor.wav", bruno.auzet, https://freesound.org/s/570907/ (la máquina del buque); "Rocket Thrust 02", LilMati, https://freesound.org/s/515122/ (el misil). El golpe en el casco está hecho por computadora.
- Islas (assets/texturas/islas_*): propias, hechas con herramientas/generar_islas.py. Son un paisaje inventado, no un mapa.
- Cabina de los aviones, instrumentos, misiles antiaéreos y explosiones de la 0.40.0 (scripts/cabina.gd, instrumentos.gd, misil_antiaereo.gd, estallido.gd): propios, hechos por código. No copian el tablero real.
- Pintura gastada, vidrio y piloto del Skyhawk: propios, encima del modelo del autor (shaders/pintura_avion.gdshader, shaders/vidrio_cabina.gdshader).
- Nubes y mar: propios (herramientas/generar_nubes.py, shaders/nubes.gdshader y shaders/oceano.gdshader).
- Matas, alambrados, ovejas, estancias, gaviotas, chaparrones y estelas (0.39.0): propios, hechos por código (scripts/paisaje.gd, scripts/aves.gd, scripts/estelas.gd). Las piedras del valle son los mismos escaneos de Poly Haven que ya usa Longdon.
- **Sonidos del vuelo (0.41.0, assets/audio/Vuelo)**, grabaciones CC0 1.0 de freesound.org (licencia vista en la página de cada una), cortadas y mezcladas con herramientas/mezclar_vuelo.py. Los recortes de partida están en herramientas/sonidos_base:
  - El misil que sale: "M142 HIMARS Rocket Launch 8", de qubodup. https://freesound.org/s/854476/
  - El motor del misil: "Rocket Launch Boost and Burning", de TheLittleCrow. https://freesound.org/s/774245/
  - La turbina desde afuera: "Afterburner", de JSK_Productions. https://freesound.org/s/829068/
  - Aviones que pasan: "Jet Plane 6", de clif_creates. https://freesound.org/s/251962/
  - El estampido del misil que pasa: "G08-18-Aircraft-Sonic Boom", de craigsmith. https://freesound.org/s/437881/
  - Explosiones: "massive explosion", de Hugofski. https://freesound.org/s/177556/
  - Explosiones con pedazos: "S17-28 Large explosion with debris", de craigsmith. https://freesound.org/s/674899/
  - Cañones antiaéreos: "Autocannon Three Shot Burst", de qubodup. https://freesound.org/s/854186/
  - Cañones de los buques: "Navy Battleship Soundscape", de qubodup. https://freesound.org/s/162365/
  - Cañones de los buques: "Howitzer", de qubodup. https://freesound.org/s/161343/
  - Balas que pasan: "Bullet Fly By with Ricochet", de harrisonlace. https://freesound.org/s/886465/
  - Balas que pasan: "Bullet Crack", de morganpurkis. https://freesound.org/s/386854/
  - Golpes en el fuselaje: "Hard metal impact", de ronnyver. https://freesound.org/s/488589/
  - Golpes en el fuselaje: "S31-15 Shooting gallery", de craigsmith. https://freesound.org/s/675951/
  - El vidrio que se raja: "Hard Glass Impact", de deleted_user_3656686. https://freesound.org/s/418194/
  - Columnas de agua: "Big Water Splash", de qubodup. https://freesound.org/s/442773/
  - La turbina desde afuera: "Jet Fighter Views", de qubodup. https://freesound.org/s/162445/
  - La chapa que vibra: "Metal Locker Low Rattle", de IENBA. https://freesound.org/s/849833/
  - La respiración del piloto: "Heavy Breathing", de DataJuggler. https://freesound.org/s/750258/
  - El aviso del misil: "Missile Lock Warning", de Qvantor. https://freesound.org/s/882940/
  - El helicóptero: "Helicopter Fly By", de altfuture. https://freesound.org/s/175000/
- Fondo de batalla y ráfagas lejanas de la 0.42.0 (guerra_fondo, rafaga_lejos_*): mezcla de mag_rafaga, explosion_lejos_* y explosion_media_*, cuyo origen está más arriba en este archivo. No hay grabaciones nuevas.
- Incendios, trazadoras lejanas, rayos de sol y resplandores de la 0.42.0 (scripts/frente.gd, luz_de_vuelo.gd): propios, hechos por código. Los camiones quemados son el camión del juego.
- **San Carlos (0.43.0).** El HMS Hermes (assets/modelos/hermes.glb) y el HMS Antelope son del autor del juego; las texturas del Hermes están achicadas con herramientas/preparar_buque.py, y casco_sin_numero.jpg es el casco de la Antelope con el número borrado, para las otras fragatas. Los transportes, la lancha, el helicóptero, los cajones, las carpas y los vehículos de la playa son propios, hechos por código con herramientas/generar_desembarco.py.
- **Sonidos de San Carlos (0.43.0)**, CC0 1.0 de freesound.org (licencia vista en la página de cada una), mezclados con herramientas/mezclar_desembarco.py:
  - El motor de la lancha: "boat Amazon ferry 2-deck diesel barge onboard loud4 engine", de kyles. https://freesound.org/s/450552/
  - La fragata que se quema: "R30-09-Fires Burns Wood and Metal Crackling", de craigsmith. https://freesound.org/s/483323/
  - La bomba contra la chapa: mezcla de golpe_metal y explosion_escombros, que ya están más arriba en este archivo.
- **Forma del Super Étendard (0.44.2).** El modelo es propio, hecho por código. Para medirlo se miraron, sin copiar nada de ellos al juego, dos archivos de Wikimedia Commons: el plano "Dassault-Breguet Super Étendard 3-view line drawing.png" y la foto "Super Etendard ARA 204.jpg".
- **La radio (0.44.0).** El receptor, la antena, el farol, los catres, la mesa y la cocina (assets/modelos/puesto.glb) son propios, hechos por código con herramientas/generar_puesto.py. El croquis del mapa y la escala del receptor también, con herramientas/generar_papeles_puesto.py.
- **Sonidos de La radio (0.44.0)**, CC0 1.0 de freesound.org, mezclados con herramientas/mezclar_puesto.py:
  - La perilla entre emisoras: "Radio tuning-static-interference", de quantumriver. https://freesound.org/s/552160/
  - La antena: "Metal pole, assembling, disassembling, metal pipe hits with ring.wav", de SpliceSound. https://freesound.org/s/188200/
  - La lona al viento: "Strong wind in a tent, flies away at the end", de felix.blume. https://freesound.org/s/779150/
- Cañones en tierra, lanchas, helicóptero y espejos de la 0.41.0 (scripts/puesto.gd, bahia.gd, shaders/espejo.gdshader): propios, hechos por código.

## Tráiler (el video, no el juego)

- Música: original, compuesta con herramientas/componer_trailer.py. La guitarra y las cuerdas suenan con el banco de sonidos FluidR3 GM, de Frank Wen, licencia MIT.
- Bombo legüero: "Bombo Leguero 122 Bpm", de CarlosCarty, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), recortado golpe por golpe. https://freesound.org/s/451314/ . Donde se publique el tráiler hay que nombrarlo; ya figura en el cartel del final.
- Golpes de cine, CC0, de freesound.org: "Deep Cinematic Boom", de Alliare (https://freesound.org/s/825864/); "Drama Boom 02", de modusmogulus (https://freesound.org/s/802075/); "Reverse Swell 2.5s", de Qvantor (https://freesound.org/s/877966/).
- El resto de los sonidos son los del juego. No usa las voces de la película.

## Motor
- Godot Engine 4.8, © Juan Linietsky, Ariel Manzur y colaboradores. Licencia MIT - https://godotengine.org/license
