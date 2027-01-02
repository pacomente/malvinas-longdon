# Diseño

> **Falta el diseño completo.** Hasta ahora llegaron solo la idea general, dos descripciones de imagen, un boceto y dos imágenes de referencia. Acá está eso, sin agregados.

## Idea general
Juego narrativo en primera persona, sobre un conscripto ficticio de La Plata: prólogo 1976-1982 y batalla de Monte Longdon.

El juego se hace en Godot 4.8 (antes iba a ser en Unreal).

## Referencias visuales

### Trinchera en Monte Longdon
Captura de videojuego en primera persona, estilo Unreal Engine 5 realista, formato 16:9. Noche del 11 de junio de 1982, Monte Longdon, Islas Malvinas. Manos con guantes de lana gastados sostienen un fusil FAL desde una trinchera embarrada. Monte rocoso, turba y pasto mojado, niebla y llovizna. Una bengala blanca ilumina el cielo, trazadoras a lo lejos. Al lado, un conscripto argentino ficticio de 19 años, con casco y campera verde oliva, mira hacia la oscuridad. Sobrio, tenso, cinematográfico. Sin sangre, texto ni interfaz.

Objetivo visual (imagen de referencia, no es una captura del juego):

![Objetivo visual de la trinchera](referencias/objetivo_visual_monte_longdon.png)

Boceto:

![Boceto de la trinchera](referencias/boceto_monte_longdon.png)

### Capítulo uno: cocina en La Plata
Captura de videojuego narrativo en primera persona, estilo Unreal Engine 5 realista, formato 16:9. Madrugada del 24 de marzo de 1976, cocina de una casa trabajadora en La Plata, Argentina, vista desde la puerta a la altura de un chico de 13 años. Radio antigua encendida sobre un mantel de hule, mate y pava. Padre y madre ficticios, con ropa de los 70, escuchan en silencio, preocupados. Luz azul por la persiana entreabierta, lámpara cálida, azulejos viejos. Íntimo, tenso, cinematográfico. Sin texto ni interfaz.

Objetivo visual (imagen de referencia, no es una captura del juego):

![Objetivo visual de la cocina](referencias/objetivo_visual_cocina.png)

#### Secuencia
1. Martín, de 13 años, se despierta en su pieza. Se escucha la radio de fondo.
2. Objetivo: "Andá a la cocina".
3. Se acerca a la radio y escucha el comunicado.
4. Se habilita la charla con mamá y papá.
5. Objetivo: "Mirá por la ventana".
6. Pasa un camión militar, fundido a negro y texto "1977".

#### Diálogo
- **Mamá:** Volvé a la cama, Martín. Hoy no hay escuela.
- **Martín (elige):** "¿Qué pasó?" / "¿Quién habla en la radio?" / (quedarse callado)
- **Papá:** Los militares. Tomaron el gobierno.
- **Mamá:** Bajá la voz, que se escucha todo.
- **Papá:** Escuchame bien: de lo que se habla en esta casa, afuera ni una palabra.

Agregado al programarlo, no estaba en el diseño: entre los pasos 3 y 5 aparece el objetivo "Hablá con mamá o papá".

## Misión de apertura: combate en Longdon
Pedido del 25 de diciembre, con prioridad sobre la historia: "antes de seguir la historia, hacé 5 minutos de combate divertidos en primera persona. Esta misión abre el juego y después se amplía como batalla final". Reutiliza lo que ya existe. Por etapas, esperando la prueba de cada una. No se agrega historia hasta que disparar sea divertido.

- **Etapa 1, disparar:** FAL con retroceso, recarga, trabas, impactos en tierra y roca, fogonazo y sonido con eco. Granadas. Agacharse, cuerpo a tierra y asomarse desde una cobertura.
- **Etapa 2, enemigos:** soldados británicos que se cubren, avanzan por parejas, flanquean y tiran bengalas. De noche se los ve por fogonazos y siluetas. Que fallen los primeros tiros, para que el jugador reaccione.
- **Etapa 3, la misión "Longdon":** 0:00 Martín se despierta en el pozo por una explosión. 0:30 defender el pozo de la primera oleada. 1:30 correr hasta la ametralladora MAG y cubrir a Beto. 2:30 se acaba la munición: buscar cajas entre el fuego. 3:30 Ramón grita desde la ladera: ir a buscarlo y cargarlo, disparando solo con una mano. 4:30 una explosión cercana: zumbido, negro, "Seis años antes".
- **Etapa 4, compañeros:** Beto y Ramón disparan, se cubren y avisan por dónde vienen. Beto: "¡Izquierda, Martín! ¡Atrás de la piedra!" Sosa: "¡Nadie se queda atrás! ¡Nadie!" Ramón: "¡Martín! ¡Acá!"
- **Etapa 5, ritmo:** tres dificultades, puntos de control cada minuto y nunca más de 40 segundos sin algo para hacer.

**Etapa 1 hecha (0.15.0):** "Longdon, 1982", lo primero del menú (escenas/longdon.tscn). Martín se despierta en el pozo por una explosión, de noche y sin enemigos. El fusil es el modelo animado que eligió el autor; se llama FAL y también tira en ráfaga. Lo que eligió Claude y falta probar: 5 cargadores y 4 granadas; una traba cada unos 55 tiros, que se saca con R; asomarse con Q y E; granada con G y culatazo con V; el eco del monte; y el orden de los objetivos (latas del alambre, tambores con una granada, cubrirse, cajas de munición). A Martín todavía no lo hieren ni las explosiones.

**Etapa 2, los enemigos (0.16.0):** el 25/12 el autor pidió el combate de verdad ("estamos en una guerra, tenemos que estar cagando disparos con los ingleses"), así que las latas, los tambores y los objetivos de práctica salieron de la misión. También pidió que la zona tenga un motivo: el Longdon es una loma de roca larga y angosta que domina el acceso a Puerto Argentino; lo defendía una compañía del Regimiento 7 de La Plata y los británicos atacaron la noche del 11 al 12 de junio, desde el oeste y en silencio, con campos minados al sur (https://en.wikipedia.org/wiki/Battle_of_Mount_Longdon). En el juego, la mina que pisa uno de ellos ladera abajo despierta a Martín. Suben tres oleadas (8, 10 y 12 soldados) hacia el pozo y hay 13 segundos de respiro entre una y otra.
- La ladera baja fuerte y después se aplana: desde el pozo se domina todo lo que sube, que es la razón de pelear ahí. No copia el lugar exacto.
- Se mueven de roca en roca (scripts/ataque.gd): de cada pareja corre uno mientras el otro tira, algunas rodean por los costados y nunca tiran más de cinco a la vez. Los dos primeros tiros de cada uno siempre erran. Si una bala les pasa cerca, se agachan.
- Dos tiros de FAL al cuerpo o uno a la cabeza los voltean; también la granada (hasta 7 m, si no hay una roca en el medio) y el culatazo. Caen sin sangre y quedan en la ladera.
- A los costados se cruzan ráfagas de ametralladora con trazadoras: se pelea en todo el monte, no solo en el pozo.
- A Martín cada tiro le saca entre 11 y 18 de 100. Los bordes de la pantalla se oscurecen y un arco marca de dónde vino. A los 4 segundos sin golpes se repone. Si cae, vuelve al principio de esa oleada.
- Todos esos números los eligió Claude y falta que el autor los pruebe.

**Etapa 4, los compañeros (0.17.0):** adelantada porque el autor la pidió después de la 0.16.0 ("¿Y tus compañeros?"). Beto pelea a la izquierda del pozo, Ramón adelante a la derecha y Sosa más lejos; en cada respiro Sosa corre al otro costado. Cada uno tiene su parapeto de piedras.
- Se asoman, les tiran a los que ven, se agachan, recargan y se cubren cuando Martín tira una granada (scripts/companero.gd). Ayudan sin ganar la pelea: en la prueba, solos no terminan la primera oleada en 40 segundos.
- Los británicos reparten los tiros: a Martín le toca un poco más de la mitad. A los compañeros los pueden herir; quedan 9 segundos agachados y vuelven. No mueren, porque la historia los necesita.
- Avisan solo si es verdad: cuando uno rodea por un lado que Martín no está mirando (scripts/gritos.gd). Ninguna línea se repite antes de 30 segundos. Por ahora son subtítulos.
- Las líneas están en datos/dialogos_longdon.csv. Son del autor: "¡Izquierda, Martín! ¡Atrás de la piedra!", "¡Ahí vienen, a la derecha!", "¡Cubrime, estoy cargando!", "¡Me dieron! ¡No me dejen!", "¡Granada! ¡Al piso!", "¡No me queda nada!" y "¡Nadie se queda atrás! ¡Nadie!". Las demás las escribió Claude y falta que el autor las apruebe.
- Si Martín los mira de cerca, aparece el nombre.

**Imagen:** noche azulada, humo y bengalas cada 20 o 30 segundos. Subir el brillo de las siluetas para que se entienda la acción. Sin gore. 60 FPS.

El pedido menciona C++ y pasos en el editor. Sigue valiendo la elección de Godot: se programa en GDScript y el autor no compila ni usa el editor.

### Después: ampliar la misión
Segundo texto del 25 de diciembre. Da por hecha la misión, así que va después de lo anterior: "La misión Longdon ya existe. No la rehagas: mejorala con lo que sigue. Objetivo: combate nocturno intenso, con sonido de cine bélico. Personajes, diálogos y escenas originales: no copies ninguna película."

- **Etapa 1, sistema de sonido:** atenuación y clases separadas (armas, explosiones, voces, ambiente, música). Cada sonido sale de una tabla, para cambiar el archivo sin tocar código. Provisorios con origen y licencia anotados. Disparos: versión cerca y lejos, con eco del monte. Balas que pasan silbando cerca de la cabeza. Explosiones: golpe grave, tierra que cae y zumbido de oído. Viento constante, radio con estática, respiración que se acelera. "Hacé SOLO la etapa 1 y frená. Después te paso los sonidos reales, antes de la etapa 2."
- **Etapa 2, combate en cuatro momentos:** la espera (silencio, viento, un ruido en la oscuridad; una bengala muestra al enemigo muy cerca). La defensa (tres oleadas; FAL, granadas y MAG). El caos (el pozo queda destruido; avanzar de piedra en piedra, juntar munición y ayudar a heridos). El repliegue (bajar el monte cubriendo a los compañeros, con artillería cayendo atrás).
- **Etapa 3, voces de combate:** gritos según lo que pasa, sin repetir la misma línea en 30 segundos. Solo subtítulos hasta que el autor grabe las voces. Recargar: "¡Cubrime, estoy cargando!" Enemigo: "¡Ahí vienen, a la derecha!" Granada: "¡Granada! ¡Al piso!" Herido: "¡Me dieron! ¡No me dejen!" Sin munición: "¡No me queda nada!" Repliegue: "¡Abajo, vamos, no paren!"
- **Etapa 4, sensación:** temblor de cámara, tierra en la pantalla, visión borrosa al ser alcanzado y sonido apagado tras una explosión. Todo se puede reducir en opciones.
- **Etapa 5, ritmo:** picos de acción y pausas de 15 segundos para respirar. 60 FPS.

**Sonidos (25/12/2026):** el autor mandó 24 archivos y la forma de conectarlos. Están en assets/audio, la tabla en datos/sonidos.csv y la lógica en scripts/sonidos.gd. El 25/12 el autor pidió no más salas de prueba ("estamos haciendo un juego"): la sala salió del menú y del juego exportado, y el combate usa estos sonidos sin esperar otra aprobación. Reglas suyas: FAL al azar entre tres, con variación de tono, y fal_lejos a más de 150 m; MAG con un fogonazo cada 0,085 s; explosión cercana con temblor, zumbido y el resto bajo por 3 s; la lejana llega a 340 m por segundo; silba el tiro que pasa a menos de 2 m; la bengala se prende a los 2,2 s; viento siempre y batalla lejana antes de cada ataque. "Cercana" es a menos de 40 m: ese número lo eligió Claude.

En Godot, MetaSounds y Sound Classes son canales de audio (buses) y la Data Table es datos/sonidos.csv.

Orden del 25/12: primero "El pueblo" (capítulo siete, parte 1) y después la etapa 1 de esta misión, que va a abrir el juego.

**La imagen y el comienzo (0.19.0):** el 25/12 el autor vio la 0.18.0 y pidió que se parezca al video que mandó: "se ve muy mal todo, no parece nada de una guerra", "cómo comienza y cosas así", "las voces y el frío del video, para que se sienta". Se rehizo:

- **La imagen:** noche casi negra, y las bengalas, la artillería y los fuegos iluminan el humo desde atrás. Rocas, pasto, barro y cielo escaneados. Fuego y humo simulados. Beto, Ramón y Sosa con casco con red, capucha recogida, bufanda y la cara sucia. El pozo de los días anteriores usa el mismo monte y la misma ropa.
- **El comienzo:** antes del combate, unos 40 segundos en el pozo con Beto y Ramón, a oscuras, tiritando alrededor de una lata con brasas y hablando bajito. Sosa los calla, tapan la lata y estalla la mina. Se saltea con Espacio.
- **La batalla:** soldados que suben por los costados, fuera de donde llega Martín, tiran y caen (scripts/lejanos.gd).
- Las escenas, los personajes y las líneas son propios. El audio de la película espera el permiso escrito.

### El primer ataque como el boceto (0.24.0)

La persona rechazó la misión "El contraataque" entera, así que quedó afuera de la historia y del menú. Lo que sigue es dejar bien un tramo corto de Longdon, comparado con docs/referencias/objetivo_visual_monte_longdon.png.

- Luz: noche azul cerrada. Casi todo lo alumbran la bengala, las explosiones y los fogonazos. Las piedras están mojadas.
- scripts/contraluz.gd: la bengala aclara el aire a lo lejos y los británicos se recortan en oscuro. shaders/silueta.gdshader les apaga los brillos de lejos, que los confundían con las piedras. Un borde claro alrededor los hacía parecer fantasmas.
- Los británicos salen más cerca, tiran hasta ocho a la vez, tres de cada cinco veces de pie, y los que llegan cerca cambian de piedra hacia los costados (`rodean` en scripts/ataque.gd). En el primer ataque suben 14 y después 6 más.
- Los compañeros aguantan más y no se agachan con cada tiro: con ocho tirando casi no contestaban.
- Martín lleva guantes de lana y, al correr, el fusil cruzado sobre el pecho. La lista de teclas aparece con la H.
- Para mirarlo: pruebas/fotos_boceto (encuadre armado), fotos_combate (el ataque de verdad), fotos_correr y medir_vista (cuántos británicos se ven por segundo).

### Cómo sigue la historia después de Longdon
El 25 de diciembre el autor mandó un video de 20 minutos ("La Guerra De Malvina Representacion") "para que haga la historia". Es un montaje de la película *Iluminados por el fuego* (Tristán Bauer, 2005). De ahí se toma el recorrido: la arenga, el hambre y el maltrato, el combate de noche, el amigo herido, el repliegue y el final en el pueblo. Las escenas, los personajes y los diálogos del juego son propios, como pidió el autor ("no copies ninguna película"). El audio de la película no se usa hasta que confirme que tiene el permiso escrito de sus dueños.

1. **El pozo (antes del ataque):** días de frío, hambre y espera. Un oficial promete que ya está ganado; Beto, por lo bajo, pregunta cuándo se come. Martín, Beto y Ramón reparten lo poco que tienen.
2. **La noche del 11 de junio:** el combate, con Beto, Ramón y Sosa al lado. Ya empezado: es la misión Longdon.
3. **"¡Martín! ¡Acá!":** a Ramón lo hieren ladera abajo. Hay que ir a buscarlo y cargarlo, tirando con una sola mano.
4. **El repliegue:** al amanecer bajan hacia Puerto Argentino con Ramón a cuestas, entre humo y artillería. Martín elige con qué se queda y qué deja para poder llevarlo.
5. **El pueblo otra vez:** la misma calle del capítulo siete, ahora con humo, heridos y silencio.
6. **La mañana del 14 de junio:** empieza a nevar. Dejan los fusiles y los cascos. Un oficial les habla del regreso, y Martín mira a los que están y a los que faltan.

El 25/12 a las 19:24 UTC el autor pidió hacer todo seguido ("hace todo y usando todo") y dijo que manda después el permiso escrito de la película. Hasta entonces no hay nada de ella en el juego.

**Hecho en la 0.18.0** (los diálogos los escribió Claude y falta que el autor los apruebe; por ahora son subtítulos):
- **El pozo** (escenas/pozo.tscn): tres días de junio. La promesa del oficial y la primera guardia; la lluvia, sacar agua con el jarro, una sola lata para tres (se guarda en `LaLata`) y la carta de mamá; el atardecer del 11, cuando Ramón pide que no lo dejen ahí. Viene después de "El pueblo".
- **"¡Martín! ¡Acá!"** (en Longdon, después de la tercera oleada): hieren a Ramón cuando baja a buscar munición. Martín sale del pozo por atrás, lo levanta y lo trae del hombro: camina lento, no apunta, no recarga ni tira granadas y dispara con una mano. Después, la explosión y "Seis años antes".
- **El repliegue** (escenas/repliegue.tscn): la huella al amanecer con Ramón del hombro y tres tandas de artillería, que hay que pasar atrás de las piedras. Martín elige dejar el fusil, la mochila o nada (`QueDejo`). Si no deja nada, camina más lento y tiene que elegir en el descanso.
- **El pueblo otra vez y el 14 de junio** (escenas/final_pueblo.tscn): la misma calle con humo y heridos, la casa de sanidad donde queda Ramón, la nevada, la entrega de fusiles y cascos, y las palabras del oficial. Lo que Martín dejó en el camino vuelve en esas charlas. Al final, los muertos de la guerra: 649 argentinos, 255 británicos y 3 habitantes de las islas.
- Ramón vive: se va en el buque hospital. Es una decisión de Claude, para que el autor la confirme.
- En el menú, Longdon sigue primero, porque abre el juego. Al terminar "El pozo" se pasaba a "El repliegue", para no repetir la batalla; desde la 0.25.0, en el medio está "Los que quedan".

## Mejoras del capítulo uno
Pedidas el 24 de diciembre de 2026. Van en cinco etapas, una por vez; cada una se prueba antes de seguir. El capítulo dos no empieza hasta terminar estas. Objetivo general: 60 FPS.

1. **Movimiento:** caminar con aceleración suave, balanceo leve de cámara (se puede desactivar), pasos según el piso, altura de un chico de 13 años.
2. **Voces:** cada línea de la tabla tiene audio y subtítulo sincronizados. Si falta el audio, el subtítulo dura según el largo del texto. La radio suena desde su lugar, con filtro de parlante viejo y estática. Lista de líneas a grabar, con nombre de archivo y emoción.
3. **Animaciones:** mamá parada y papá sentado, con respiración, gestos al hablar y mirada que sigue a Martín. Estados: quieto, hablando, escuchando. Explicar cómo importar y adaptar animaciones de Mixamo.
4. **Camión** (adelantado en la 0.4.0: forma, lona, ruedas que giran y faros; el modelo cambió al de `docs/referencias/objetivo_visual_camion.png`, sin marca ni insignias. Falta la curva y el temblor de vidrios)**:** Unimog 416 verde oliva con caja de lona, sin inventar insignias. Pasa despacio de noche siguiendo una curva, con ruedas que giran, faros que entran por la persiana, motor que se acerca y se aleja y un leve temblor de vidrios. Modelo provisorio fácil de reemplazar.
5. **Ambiente:** madrugada, luz cálida en la cocina y azul afuera, polvo en el aire, reloj, perro lejano. Menú de pausa, volumen y tamaño de subtítulos.

**Radio:** a las 3:21 suena una marcha militar y la interrumpe un locutor. Texto propio, inspirado en los hechos:

> Se comunica a la población que, desde esta madrugada, el país se encuentra bajo el control de las Fuerzas Armadas. Se recomienda permanecer en los hogares y acatar las disposiciones de la autoridad militar.

Reemplaza al Comunicado N.º 1 en la etapa 2.

**Reglas:** no usar voces clonadas de personas reales. Anotar cada recurso externo y su licencia en [CREDITOS.md](CREDITOS.md).

### Estado de las mejoras
El 24 de diciembre de 2026 el capítulo uno se dio por terminado con la etapa 1 (movimiento) hecha. Las etapas 2 a 5 y el texto nuevo de la radio quedaron sin hacer.

## Capítulo dos: "1977"
Reutiliza casa, diálogos, voces e interacción. Cuatro etapas, una por vez; cada una se prueba antes de seguir.

**Tono:** sobrio y respetuoso. Personajes ficticios, sin nombrar víctimas ni represores reales. Aviso de contenido sensible al empezar.

### Etapa 1: la tarde
Vereda con dos fachadas. Charla con Laura y foto que queda en el inventario; se puede mirar cuando quieras.

- **Laura:** ¿Terminaste el libro o lo usás para trabar la puerta?
- **Martín (elige):** "Me falta el final" / "Es medio aburrido" / "¿Me prestás otro?"
- **Laura:** Cuando lo termines, me contás. Vení, que nos sacan una foto.
- **Laura:** Guardala vos. Yo pierdo todo.

Agregado al programarlo, no estaba en el diseño: la foto la saca el papá con una cámara instantánea, los objetivos "Hablá con Laura" y "Volvé a casa", y el título "La Plata, 1977".

### Etapa 2: la noche
Martín se despierta por una frenada. Se corta la luz. Objetivo: "Mirá qué pasa". Camina a oscuras; si corre, el piso cruje.

- **Papá (susurra):** Alejate de la ventana.

### Etapa 3: la persiana
Se mira por las rendijas, con visión limitada. Ford Falcon sin patente, tres hombres de civil sin rostro visible. Casi todo se entiende por el sonido: golpes, voces tapadas, puertas del auto, motor que se va. El jugador puede apartarse. No hay forma de intervenir ni de perder. Sin golpes ni sangre en pantalla.

- **Laura (desde afuera):** ¡Avisenle a mi mamá!

Después, 10 segundos de silencio total.

Modelo del Falcon propuesto: https://cults3d.com/es/modelo-3d/juegos/ford-falcon-rural-ghia-clasico-argentino (falta el archivo y confirmar la licencia).

### Etapa 4: la mañana
Vereda vacía, un zapato. Elvira golpea la puerta.

- **Elvira:** ¿Escucharon algo anoche? Lo que sea.
- **Mamá:** No, Elvira. Dormíamos.
- **Elvira:** ¿Y vos, Martín?
- **Martín (elige):** "Vi un auto" / "No vi nada" / (bajar la mirada)

La elección se guarda en `VioLaVerdad` (Conto, Nego, Callo) y se usa en capítulos siguientes. Final: Martín mira la foto en su pieza. Fundido a negro: "1978".

Agregado al programar las etapas 2 a 4, no estaba en el diseño: el objetivo "Mirá la foto", y que Elvira encuentra el zapato al irse. Lo de afuera pasa igual aunque el jugador no se asome. El auto es un modelo propio, porque el archivo propuesto no llegó.

## Capítulo tres: "1978"
Reutiliza los sistemas existentes. Cuatro etapas, una por vez; cada una se prueba antes de seguir. Rendimiento: 60 FPS; la gente del fondo sin IA ni sombras.

### Etapa 1: el living
25/6/1978, tele blanco y negro. El partido no se ve: solo reflejo de luz en las caras y un relato original, sin audio real ni marcas. El jugador puede acomodar la antena.

- **Papá:** ¡No la toques! Así, así. Quedate ahí parado.
- **Martín (elige):** "¿Todo el partido?" / "Se me duerme el brazo" / (aguantar)

Llega el gol y se escucha gritar a todo el barrio.

- **Papá:** ¡Vamos a la calle! ¡Dale, Martín!

Agregado al programarlo, no estaba en el diseño: mamá también está en el living, el texto del relato, los objetivos "Acomodá la antena" y "Salí a la calle", y que atardece (la final empezó a las 15 y tuvo alargue, así que el último gol fue casi de noche).

### Etapa 2: la calle
Una sola cuadra, de noche. 12 personajes animados cerca y siluetas simples al fondo. Papelitos con Niagara (en Godot: partículas GPU), bocinas, bombos. Interacciones: agitar una bandera, tirar papelitos, abrazar a un vecino. Cánticos originales.

### Etapa 3: Elvira
Está quieta entre la gente, con pañuelo blanco y la foto de Laura. Al acercarse, el festejo se va apagando hasta oírse solo la respiración. Primera línea según `VioLaVerdad`:

- **Conto:** "Vos fuiste el único que me dijo algo."
- **Nego:** "Vos dormías esa noche, ¿no?"
- **Callo:** "Aquella mañana miraste para abajo. Yo te vi."
- **Elvira:** Ya hace más de un año. En la comisaría me dicen que se habrá ido con un novio.
- **Martín (elige):** "Tengo una foto de ella" / "Lo siento, Elvira" / (irse)
- Si muestra la foto, Elvira la mira y se la devuelve: "Guardala. Que alguien más la tenga."

La elección se guarda en `MostroLaFoto`.

- **Papá:** Vamos, Martín. Ahora.

El festejo vuelve de golpe, a todo volumen.

`VioLaVerdad` se elige en la etapa 4 del capítulo dos (`scripts/decisiones.gd`). Si alguien empieza directo por el capítulo tres, vale Callo.

### Etapa 4: la vuelta
Pieza de Martín. La fiesta se oye lejos.

- **Papá (desde la puerta):** No es que no me importe. Es que te tengo a vos.

Fundido a negro: "1981".

Agregado al programar las etapas 2 a 4, no estaba en el diseño: la letra de los dos cánticos, los objetivos "Festejá con el barrio" y "Acercate a Elvira", que la foto que lleva Elvira es un retrato de Laura en blanco y negro, y que quien va directo hacia ella puede saltearse los festejos.

## Capítulo cuatro: "1981"
Reutiliza los sistemas existentes. Cinco etapas, una por vez; cada una se prueba antes de seguir. Tono: humor entre compañeros y dureza sin crueldad gratuita. Personajes ficticios.

### Etapa 1: la llegada
Cuartel de día, fila de conscriptos, corte de pelo frente al espejo. Es la primera vez que se ve la cara de Martín. Charla con Beto y Ramón.

- **Beto:** ¿Acá dan de comer o hay que ganárselo?
- **Ramón:** Yo con que no haga frío, me arreglo.
- **Sosa:** ¡Silencio! Acá se habla cuando yo digo.

Agregado al programarla, no estaba en el diseño: el título "El cuartel, 1981", los objetivos "Hablá con Beto" y "Es tu turno: entrá a la peluquería", el peluquero (no habla), dos conscriptos más en la fila, la bandera y el camión en el patio. La fila va de civil porque todavía no les dieron la ropa; Sosa lleva uniforme verde sin insignias.

### Etapa 2: entrenamiento (fuera de la historia por ahora)
Desde el 25 de diciembre de 2026 se juega solo desde el inicio: a los conscriptos los mandaron casi sin preparación, y el autor decide más adelante si la pista queda. La historia no puede dar por hecho que `AyudoARamon` tiene valor.

Pista que enseña correr, agacharse, cuerpo a tierra y saltar, con barra de resistencia. Ramón se cae.

- **Sosa:** ¡Nadie para! ¡Sigan!

El jugador puede ayudarlo o seguir. Se guarda en `AyudoARamon` ("Si" o "No"). Si lo ayuda, todo el grupo repite la pista.

- **La pista:** 66 metros. Barras a 22 m (1,30 de alto), alambre de púa sobre barro de 33 a 38 m (64 cm), troncos a 47 y 51 m, bolsas de arena a 55 m.
- **Resistencia:** corriendo alcanza para 10 segundos (40 metros). Cada salto gasta una décima. Se recupera caminando y, más rápido, quieto. Si llega a cero, no se puede correr hasta juntar un 30 %. La barra se pone roja y se oye el jadeo.
- **Ramón** corre adelante, espera al jugador con las manos en las rodillas y se lleva puesto el primer tronco.

Agregado al programarla, no estaba en el diseño: el título "El entrenamiento", los objetivos con las teclas, el cartel "Ayudar a Ramón", el cartel "Todo el grupo repite la pista", el silbato, dos conscriptos más, y qué pasa si el jugador sigue: desde la llegada ve a Ramón levantarse solo y terminar la pista. En la segunda vuelta Martín arranca cansado y Ramón no se cae.

### Etapa 3: el FAL
Polígono de tiro con blancos de papel. Apuntar, contener la respiración, disparar, recargar. Retroceso fuerte y sonido potente. El arma se traba una vez y hay que destrabarla: vuelve a pasar en Longdon.

- **Sosa:** No es un juguete. Pesa, patea y falla. Como ustedes.

### Etapa 4: la noche
Cuadra con cuchetas. Ramón recibe una carta y le pide a Martín que se la lea en voz baja.

> Hijo, acá todos bien. La perra tuvo cría y te guardamos uno. Volvé pronto.

- **Ramón:** Leela otra vez.
- Beto ve la foto de Laura. **Beto:** ¿Tu novia?
- **Martín (elige):** "Mi vecina" / "Se la llevaron" / (guardar la foto)

La elección se guarda en `HabloDeLaura`: `Vecina`, `Llevaron` o `Callo` (guardar la foto sin contestar).

- **La cuadra:** 7,40 por 16 metros, dieciséis cuchetas de dos camas. La de Martín es la de abajo; Beto duerme en la de arriba de al lado y Ramón, enfrente.
- **La carta** se lee entera las dos veces, en las manos de Martín. La primera, con la hoja cerca; la segunda, más baja, para ver a Ramón mientras escucha.

Agregado al programarla, no estaba en el diseño: el título "La noche", los objetivos "Acercate a Ramón" y "Volvé a tu cucheta", la linterna colgada con la que se lee, que Ramón se guarde la carta contra el pecho, que a Beto se le vaya la sonrisa si Martín contesta "Se la llevaron", y el final acostado mirando el elástico de arriba.

### Etapa 5: la baja
Los tres se despiden en la puerta del cuartel.

- **Beto:** Cuando abra la panadería, ustedes no pagan.
- **Ramón:** Eso dicen todos.

Fundido a negro: "1982".

## La primera parte (0.20.0): la arenga, la noche y el frente

Pedido del 26/12/2026: la primera parte del video con todo su guion y su audio, la historia continua y la imagen de Longdon en todo el juego. Reemplaza, para esta parte, la regla de no copiar ninguna película.

1. **La arenga.** De día, en formación. El teniente habla, se grita "¡Viva la patria!" (E), suena la alerta y hay que tirarse (Z). Pasa un avión y caen tres bombas.
2. **La noche del sargento.** De rodillas frente a la pistola. Después, gatear hasta el pozo.
3. **Al frente.** El sargento manda a juntar las cosas y a llevar un cajón a las primeras líneas. El camino oscurece y termina en Longdon.

Orden de la historia, sin volver al menú: primera parte, Longdon, 1976, 1977, 1978, 1981, la noche, el pueblo, el pozo, los que quedan (desde la 0.25.0), el repliegue, 14 de junio.

## Capítulos cinco y seis: "1982"
**Cambio del 25 de diciembre de 2026, pedido por el autor ("saquemos eso y vamos directo abril"):** la plaza sale de la historia. No van las etapas 1 a 4 (la plaza, la marcha, la corrida y el festejo) y `AQuienAyudo` no se va a guardar nunca. La etapa 1 se llegó a construir; sus archivos quedan en el repositorio, fuera del menú y del juego exportado. Sigue en pie la etapa 5, la citación, que es la entrada a abril y guarda `Bolso`.

Un solo mapa de la plaza con dos versiones: represión y festejo. Cinco etapas, una por vez; cada una se prueba antes de seguir. Tono: sin bajar línea, cada personaje piensa distinto. Sin figuras históricas en pantalla. 60 FPS, multitud en capas.

### Etapa 1: la plaza
Plaza de Mayo simplificada: pirámide, palmeras, fachada de la Casa Rosada al fondo y dos calles de salida. Lo demás, tapado por edificios y humo.

- **Medidas:** 97 metros de ancho entre edificios y unos 115 desde la entrada hasta la Casa Rosada. Las proporciones son de juego, no las reales. Las calles de salida miden 10 metros de ancho y 55 de largo.
- **Zaguanes:** de 1,60 por 1,75 metros, varios en cada calle y algunos en los costados de la plaza. Ya se puede entrar en ellos, para la etapa 3.
- **Las dos versiones** se eligen en `scripts/plaza.gd`. Lo que es solo de una va adentro del nodo `Represion` o del nodo `Festejo` de `escenas/plaza.tscn`.

Agregado al programarla, no estaba en el diseño: faroles, bancos, fuentes, cercos y la bandera de la Casa Rosada. No están el Cabildo, la Catedral ni el monumento a Belgrano: en su lugar hay edificios inventados.

### Etapa 2: la marcha (30 de marzo de 1982)
Caminata con papá entre la gente. Carteles "Paz, pan y trabajo". Cánticos originales.

- **Papá:** Seis años callado, Martín. Hoy no.
- **Martín (elige):** "Vamos juntos" / "¿Y si nos agarran?" / "Mamá está asustada"

### Etapa 3: la corrida
Gases, caballos que se oyen antes de verse, gente que corre. Objetivo: "Salí de la plaza con papá". Esconderse en zaguanes y cruzar entre patrullas. El gas nubla la vista y hace toser. El jugador no tiene armas ni puede pelear. Si lo ven, reintenta desde el último zaguán. Papá tropieza y un muchacho pide ayuda: solo da tiempo a uno. Se guarda en `AQuienAyudo` (Papa, Muchacho).

### Etapa 4: el festejo (2 de abril de 1982)
Mismo mapa, de día, con banderas y papelitos. En el piso todavía queda un cartel pisoteado de la marcha: se puede levantar.

- **Papá:** Hace tres días nos corrían de acá.
- **Martín (elige):** "Pero las islas son nuestras" / "No entiendo nada" / (mirar la plaza)
- **Papá:** Las dos cosas pueden ser ciertas, hijo.
- Aparece Beto con una bandera. **Beto:** ¿Y si nos llaman?
- **Martín:** Ya hicimos la colimba.
- **Beto:** Por eso.

### Etapa 5: la citación
La cocina del capítulo uno, misma mesa y misma radio. Mamá tiene un papel en la mano y no habla. El jugador lo lee: "Preséntese en el Regimiento 7".

- **Mamá:** Decime que es un error.

Martín prepara el bolso y elige 3 objetos de 6: foto de Laura (siempre va), pulóver, libro, radio chica, cartas, chocolate, cuchillo de bolsillo. La lista se guarda en `Bolso` y cambia escenas en las islas. Fundido a negro: "Abril de 1982".

## Capítulo siete, la llegada al pueblo
Texto del autor del 25 de diciembre de 2026, posterior a las cinco etapas de más abajo. Rehace la llegada y agrega la escena de los planos; después sigue la escena de Sosa en el monte. Falta que el autor diga cómo se combina con las etapas 1 a 3. Cuatro partes, una por vez: **empezar solo por la 1**. Las referencias son de un video de 1982.

Imagen: cielo gris rosado, colores lavados y luz fría. Personajes ficticios: no se copian caras reales.

### Parte 1: el pueblo
Calle asfaltada y mojada que refleja el cielo, casas de madera blanca con techos de color, cercos, postes y la bahía al costado. Dos filas de soldados caminan por los bordes con mochilas muy cargadas. Martín va en la fila; se oyen botas, viento y pocas palabras.

**Hecho (0.14.0)**, desde el inicio, "Capítulo 7: el pueblo" (escenas/capitulo_7_pueblo.tscn). Sigue la marcha del video: el edificio blanco, el buzón y la señal, las casas, el chalet de techo rojo, el cerco y la bahía, la máquina amarilla. El sonido de la columna es el del video. Son 30 soldados; Ramón y Beto van justo delante de Martín. Lo que agregó Claude: el título "Puerto Argentino, abril de 1982", el objetivo "Seguí a la fila", que la fila espere a Martín si se queda, y que Ramón y Beto giren la cabeza hacia la bahía. Nadie habla con subtítulos: las palabras son las de la grabación. La mochila de Martín no se ve, pero camina más lento.

### Parte 2: el campo
Pasto amarillento junto al agua, tambores rojos, mochilas en el piso, un arco de fútbol, camión con lona, helicóptero y un edificio blanco con cruz roja. Grupos que charlan, fuman, leen y se ríen.

### Parte 3: los planos
Seis comandos con boina se inclinan sobre un plano apoyado en cajones de madera. Uno señala con guantes gastados, otro piensa con la mano en la boca. El jugador puede acercarse y espiar unos segundos.

- **Comando:** ¿Te perdiste, pibe?
- **Martín (elige):** "¿Por dónde vienen?" / "Busco a mi grupo" / (seguir mirando)
- **Comando:** Por donde menos te guste. Andá, abrigate.

### Parte 4: el humor
Suena una explosión lejana. Todos miran, silencio, y alguien hace un chiste. Beto se ríe; Ramón no.

## Capítulo siete: "La llegada", primer texto
Cinco etapas, una por vez. Tono: humor nervioso, frío y espera. Sin combate. El mapa del monte es el mismo de la batalla: hay que dejarlo preparado. 60 FPS. Sin empezar.

### Etapa 1: despedida y avión
Un minuto en la puerta del cuartel. Mamá le acomoda el cuello a Martín.

- **Mamá:** Escribime. Aunque sea una línea.

Corte al avión: interior oscuro, soldados en el piso, turbulencia, luz roja.

- **Beto:** Primera vez que vuelo y ni ventanilla me dieron.
- **Ramón:** ¿Hace mucho frío allá?
- **Martín (elige):** "Como en La Plata" / "Más del que pensás" / "Quedate cerca mío"

### Etapa 2: la pista de aterrizaje
Se abre la puerta: luz blanca, viento fuerte, llovizna de costado. Vuela una gorra.

- **Ramón:** ¿Eso es el mar?
- **Beto:** Eso es el mar. Y nosotros del lado equivocado.
- **Sosa:** ¡A caminar! ¡El que se queda, se congela!

### Etapa 3: la caminata
Terreno abierto con pasto, turba y rocas. Sistema nuevo de frío: baja con viento y ropa mojada; sube con reparo, fuego o cerca de compañeros. Si es bajo, tiembla la mano y se empaña la vista. Se muestra en el cuerpo, sin barra en pantalla. Ramón se atrasa. Si `AyudoARamon` es verdadero, le pide ayuda a Martín; si no, la rechaza.

### Etapa 4: el pozo
Cavar entre tres con pala. A mitad de camino el pozo se llena de agua y hay que poner piedras y chapas. Aparecen los objetos de `Bolso`: pulóver, menos frío; radio chica, noticias; chocolate, se comparte; libro, escena con Ramón; cartas, escribir a casa; cuchillo, abrir latas. Sosa les deja una manta sin decir nada y se va.

### Etapa 5: la primera noche
Guardia. Oscuridad, viento y luces lejanas del pueblo. Un ruido: el jugador apunta. Es una oveja.

- **Beto:** Casi matás la cena.

Se ríen los tres. Martín mira la foto de Laura. Fundido a negro: "1 de mayo".

## Campo de tiro: prueba del soldado armado
Pedido del 25 de diciembre: ver al soldado con un arma y comprobar movimientos, disparos y cambio de arma antes de seguir la historia. Es una escena aparte, fuera de los capítulos. Se abre desde el inicio.

- **Movimiento:** caminar 1,7 m/s, correr 4, agachado 1, cuerpo a tierra 0,55.
- **FAL:** 20 cartuchos, 650 por minuto, tiro a tiro o ráfaga. Recarga de 3 segundos.
- **Pistola 9 mm:** 13 cartuchos, tiro a tiro. Recarga de 2,2 segundos. Mientras se usa, el FAL va en la espalda.
- **L1A1:** el fusil de los británicos, pariente del FAL. Modelo y animaciones de Sketchfab, elegidos por el autor (ver CREDITOS.md). 20 cartuchos, solo tiro a tiro. Recarga de 2 segundos, o 2,7 si quedó vacío, porque además tira del cerrojo. Golpe con la G. Está para compararlo con el FAL.
- **Puntería:** la mira real del arma, sin retícula. Desde la cadera el tiro se abre; agachado o cuerpo a tierra se abre y patea menos.
- **Cámaras:** primera persona, desde atrás, de costado y de frente.
- **Blancos:** chapas a 10, 25, 50 y 100 metros, que caen y se levantan, y papel a 15.

- **Soldado:** casco, chaqueta con charreteras, correaje con cartucheras, cantimplora y rollo atrás, pantalón con bolsillos metido en los borceguíes. Con la M se pone una mochila grande. Sigue las siete imágenes del autor (docs/referencias/soldado_argentino_1 a 7).

Elegido al programarlo, para confirmar: la pistola como segunda arma, los cartuchos sin límite y la ráfaga. Los FAL militares salían de fábrica con ráfaga, a diferencia del SLR británico, que era solo de tiro a tiro ([American Rifleman](https://www.americanrifleman.org/articles/2017/3/16/when-argentina-had-to-choose-a-new-service-rifle), [gunsopedia](https://gunsopedia.com/FAL)).

## Personajes, movimientos y ambiente (0.21.0)
Pedido del 26 de diciembre: "hay que mejorar las animaciones, los personajes, que quede todo bien hecho con los audios, porque parece de cartón, mejora los gráficos el ambiente".

- **Soldados:** caras, cuerpos y movimientos de la biblioteca Rocketbox (ver CREDITOS.md) sobre el esqueleto que ya tenía el juego.
- **Cara (`scripts/cara.gd`):** los labios salen del texto del subtítulo y de la fuerza de la grabación. Además parpadea y tiene gestos: enojo en los mandos; frío, miedo o tristeza en los conscriptos.
- **Cuerpo (`scripts/caminante.gd`):** si un movimiento tiene variantes (Arenga_1, Arenga_2...), las va encadenando. La cabeza sigue a quien le habla. Con frío, sale vapor de la boca.
- **La arenga:** en "No existe el frío. No existe el hambre" el teniente se mete entre las filas y se lo dice a Martín a un metro.
- **Ambiente:** cielo nublado real, lomas, bruma, garúa (`scripts/clima.gd`), campamento (`scripts/campamento.gd`) y farol.
- **Para rehacer un soldado:** su generador de siempre, y después `ropa_real.py`, `movimientos_reales.py` y `gente_real.py`.

### Errores corregidos (0.21.1)
- El pasto y los arbustos habían perdido la transparencia y cada hoja se dibujaba con un cuadrado negro (`herramientas/recortar_matas.py`).
- Los de la columna llevan el mismo fusil que en Longdon (`herramientas/sacar_fusil.py`) y no les salta de la espalda a la mano. Cuerpo a tierra queda acostado al lado.
- El fuego contra el avión sale de un puesto detrás de las carpas y solo una bala de cada tres deja estela.
- Al hablarle a la cara, el teniente mira a Martín. El sargento apunta a Martín y respira mientras lo hace, y el farol está sobre un cajón para que el brazo no le tape el pecho con su sombra.
- Los cascos bajan en la nuca y los pies no se clavan en el suelo.
- El camino: lajas grises en mogotes desparejos, cajones escaneados y mochilas en lugar de cajas lisas. En el repliegue la bruma ya no se ve como manchas blancas.

## Más combate y los personajes que faltaban (0.22.0)
Pedido del 26 de diciembre: "necesito que sigamos con los otros, necesitamos mas accion y arregla los otros". Se leyó así: más combate en Longdon, y los personajes de La Plata y del cuartel a la altura de los de Malvinas.

### Longdon
- **La MAG (`scripts/ametralladora.gd`):** en la segunda parte del combate Martín se sube a la ametralladora con la E y Beto le da la cinta. Tiros de a 100 por cinta, 700 por minuto, con trazadoras. Se baja con la E.
- **La corrida:** cuando se acaban las cintas hay que ir a buscar más a un cajón (`scripts/caja_cintas.gd`), a unos 12 metros, con ellos subiendo. Se pueden llevar 4.
- **Ellos:** 72 en las oleadas y 6 más si Martín hace la corrida (antes, 30), más 4 en el rescate de Ramón. Nunca hay más de 26 a la vista: los caídos más viejos se van.
- **Morteros y ametralladora de ellos:** caen piques cerca del pozo y una ráfaga barre la cresta; el que está agachado no recibe.
- Las líneas nuevas de Beto y Ramón (`lg_50` a `lg_58`) y todos estos números los eligió Claude, para confirmar.

### La Plata y el cuartel
- **Personas:** las 39 figuras pasan a la biblioteca Rocketbox con su propia ropa (`herramientas/civil_real.py`), sobre el esqueleto de siempre: cada escena conserva sus posturas y lo que tienen en las manos. Los que duermen en la cuadra: `herramientas/dormido_real.py`.
- **Cara:** todos parpadean y mueven la boca con lo que dicen.
- **Movimientos de actores:** estar parado, caminar, hablar, cantar y aplaudir.
- **El corte de pelo:** la cabeza cambia por franjas junto con los mechones (`shaders/cara_corte.gdshader`).
- **Quiénes son:** Laura es una chica de la edad de Martín; Elvira usa anteojos; Beto y Ramón tienen la misma cara que en Malvinas.
- **Para rehacer uno:** su generador de siempre, `movimientos_reales.py ... civil`, `civil_real.py`, `compartir_texturas.py` e importar.

## El contraataque y la imagen de Longdon (0.23.0)
Pedido del 26 de diciembre: "se ve muy mal", "correr parece cualquiera", "también usa otras escenas", "busca y recrea escenas".

### El contraataque (`scripts/contraataque.gd`): fuera de la historia
**El 26 de diciembre la persona rechazó la misión entera.** No está en la historia ni en el menú; quedan los archivos. Se piensa de nuevo cuando apruebe el tramo de Longdon. Lo que sigue describe cómo era.
- **En qué se basa:** en la madrugada del 12 de junio de 1982 hubo un contraataque argentino en Longdon que los hizo retroceder, hasta que lo frenó el fuego de mortero (argentina.gob.ar). Las personas, los diálogos y los detalles son inventados.
- **Cómo se juega:** Martín sube con Beto, Sosa y cuatro conscriptos. Tres tramos de piedra en piedra, desde el segundo con una ametralladora enfrente (`scripts/nido_mag.gd`); hay que callarla, subir al nido, usarla contra los que vienen por la izquierda y volver cuando empiezan los morteros.
- **La ametralladora de ellos:** tira a ráfagas y se calla para cambiar la cinta: ahí se corre. La atienden dos; si le pasan balas cerca, agacha la cabeza.
- **Si le dan:** vuelve a la última línea tomada, con el pelotón entero.
- **Luz:** va de la noche al amanecer a medida que se avanza.
- Va entre el pozo y el repliegue. Las líneas `ca_01` a `ca_18` y los números los eligió Claude, para confirmar.
- `scripts/combate.gd` tiene lo que comparten Longdon y esta misión.
- Si cambia el lugar del nido o del camión, hay que cambiarlo también en `herramientas/hornear_caminos.gd` y volver a correrlo.

### Imagen y movimiento
- **Borroso:** las texturas del suelo no tenían versiones chicas para lejos, y `scripts/rendimiento.gd` bajaba la resolución hasta la mitad. Ahora primero saca efectos y no baja del 72 %.
- **Correr:** los soldados usan una corrida de actor a 4,6 m/s; en primera persona cambian el paso, la cámara y cómo se lleva el fusil.
- **Piedras mojadas** (`shaders/roca_mojada.gdshader`) y **acero gastado** en la MAG (`shaders/acero_gastado.gdshader`).
- La lista de teclas se va a los 11 segundos y vuelve con la H.
- **Explosiones y humo** (`scripts/explosion.gd`, `scripts/fuego.gd`): tierra en chorros, terrones con bulto, chispas en rayitas y humo de muchas bocanadas. De día las anteriores se veían como una bola negra con cuadraditos. Para mirarlas cuadro por cuadro: `pruebas/fotos_explosion`.

### Lo que sumó la rama `malvinas-2.0/auditoria-plan`
- Entró hasta `178ec82`: protecciones en personajes, soldados, sonidos, menú y preferencias, marcas de bala que se reponen, resolución que vuelve de a poco cuando sobra, y la cámara que tiembla cuando le pegan a Martín.
- Cambios al unirla: el menú espera dos cuadros (con uno, "Cargando..." nunca se dibujaba); después de bajar la resolución espera 45 segundos para probar otra vez la que no alcanzó; el aviso de animación faltante sale una sola vez.
- Los carteles "Impacto" y "Neutralizado" quedaron como color de la cruz de la mira: clara si le pega, roja si lo baja. El cartel no llegaba a verse, porque la cruz que ya existía lo borraba en el acto.
- Hasta `bf03143`: garúa y bruma en Longdon, vapor al respirar, y un temblor apenas perceptible cuando pasa una bala cerca. La bruma va más baja y menos clara; el vapor sale de la boca real (agachado también), solo a menos de 14 metros, y el de Martín no aparece al apuntar.
- `pruebas/probar_inicio` abre cada capítulo desde su botón.

## Malvinas 2.0, capítulo III: "Los que quedan" (0.25.0)

Texto del autor del 26 de diciembre de 2026. 1982, Monte Longdon, continuación directa. "No vamos a cambiar la historia original": siguen Martín, Beto, Ramón y Sosa. Es la numeración de Malvinas 2.0; no reemplaza al capítulo tres "1978".

**Idea central:** que el jugador sienta que acompaña a cuatro personas que tienen miedo, recuerdos, familia y motivos para querer volver a casa.

**Lugar en la historia** (propuesta de Claude): entre "El pozo" y "El repliegue". La escena 1 es la noche del 11 de junio, un rato antes del ataque; la batalla ya se jugó en Longdon, "Esa noche subieron." pasó del final del pozo al final de la última escena hecha (hoy, la 2).

### Las escenas
Las cinco del texto del autor, enteras, más tres de su lámina: el 27 de diciembre pidió agregarlas ("agregalo"). El orden es propuesta de Claude.

| Escena | De dónde sale | Qué pasa | Dura | Estado |
|---|---|---|---|---|
| 1. La calma antes de la tormenta | Texto 1, lámina 1 | Martín y Beto conversan. Ramón intenta descansar. Sosa escucha la radio. El viento domina el paisaje. | 4 min | Hecha en la 0.25.0 |
| 2. La noche cambia | Texto 2 | Se corta la calma. Explosiones a la distancia y comunicaciones confusas. La música desaparece. | 5 min | Hecha en la 0.26.0 |
| 3. El ataque enemigo | Lámina 2 | Empieza el ataque británico y el combate se intensifica. | a definir | Hecha en la 0.27.0 |
| 4. Defensa en la posición | Lámina 3 | Resistir y cubrir a los compañeros. | 4 min | Hecha en la 0.30.0 |
| 5. Los compañeros | Texto 3 | El jugador vuelve a encontrarse con su escuadrón. Cada uno reacciona distinto. Ramón se bloquea emocionalmente y Sosa intenta mantener unido al grupo. | 8 min | Hecha en la 0.31.0 |
| 6. La decisión | Texto 4, lámina 4 | Martín decide cómo acompañar a sus compañeros ante una situación crítica. Lo que elige cambia los diálogos y la relación entre ellos. | 6 min | Hecha en la 0.32.0 |
| 7. Los que quedan | Texto 5, lámina 5 | El amanecer. El grupo contempla lo sucedido. Martín encuentra una fotografía familiar en su bolsillo. Termina con la voz de la madre. | 4 min | Hecha en la 0.33.0 |
| 8. El regreso | Lámina 6 | La vuelta, con el helicóptero. Si se hace, el final de la foto (`_la_voz`) se puede pasar acá. | a definir | Sin empezar |

Para no repetir la misión Longdon, las escenas 3 y 4 muestran otro rato de esa misma noche, con su combate como base.

### El final (texto del autor, cierra la escena 8)
El capítulo termina con Martín mirando la fotografía de su familia. La cámara se acerca lentamente. Se escucha la voz de su madre, recordando aquella mañana de 1976: «Martín, nunca dejes de aprender». La imagen se funde a negro. Aparece: CAPÍTULO IV / LA DISTANCIA DE CASA.

Esa frase hoy **no se dice** en la cocina de 1976. Para que sea un recuerdo, hay que sumarla ahí; está para decidir con el autor. Del capítulo IV solo existe el título.

### La lámina de guía (27 de diciembre de 2026)
"Acá tenés algo para que te guíes": `docs/referencias/lamina_los_que_quedan.jpg`. El texto manda en la historia; la lámina guía la imagen, los personajes y el combate. El cuadro 1 (los compañeros de espaldas, cielo gris, bandera al fondo) es la apertura de la escena 1. Paleta: grises, verde oliva, marrones, ocre y celeste.

Quedan por definir al llegar a cada escena:
- El helicóptero de la 8: de quién es y a quién se lleva. En "14 de junio" Ramón se va en el buque hospital, y las dos cosas tienen que cerrar.
- "Cada decisión puede salvar una vida... o costarla": si un compañero puede morir.
- El minimapa, la lista de objetivos, la barra de vida y la munición 30/120: hoy el juego muestra un solo objetivo y casi nada en pantalla, y el FAL lleva 20 tiros.
- "Acá no se rinde nadie..." y los escenarios Campamento, Puerto Argentino y Costa Atlántica: no tienen escena todavía.

### Diálogos principales (del autor, palabra por palabra)
Beto y Martín:
> BETO: ¿Sabés qué es lo primero que voy a hacer cuando vuelva?
> MARTÍN: ¿Qué?
> BETO: Voy a dormir tres días seguidos.
> MARTÍN: Sos un vago.
> BETO: Y vos vas a visitar a tu vieja, ¿no?
> MARTÍN: Sí. Hace mucho que no la veo.
> BETO: Entonces tenemos que volver.
>
> *La cámara permanece unos segundos sobre Martín.*

Sosa y Ramón:
> RAMÓN: Sosa... ¿vos creés que vamos a salir de esta?
> SOSA: No sé, Ramón. Pero mientras estemos juntos, nadie está solo.
> RAMÓN: Tengo una carta en la mochila.
> SOSA: ¿Para quién?
> RAMÓN: Para mi familia.
>
> *Silencio. Se escucha el viento.*

Con actuación facial, pausas, respiración y animaciones corporales. "Nada de personajes quietos hablando como muñecos."

### Los personajes
- **Martín:** protagonista, 19 años. Evolución emocional y recuerdos de su familia.
- **Beto:** compañero cercano. Humor, amistad y lealtad.
- **Ramón:** reservado. Tiene una historia familiar que se conoce más adelante.
- **Sosa:** el más experimentado. Protector y figura de referencia.

### Imagen y sonido (del autor)
- Fríos: exterior, niebla, lluvia, noches y montañas. Cálidos: recuerdos, hogares, fotografías, fuego y amaneceres. El contraste es fundamental: 1976, cálido y familiar; 1982, frío, hostil y desolador.
- Música ambiental original con cuerdas y piano, y emocional en los recuerdos de Martín. Nada de música permanente en el combate: el silencio también cuenta la historia.
- Viento constante de intensidad variable, radio militar con interferencias, pasos sobre barro, piedras y agua, respiración, silencios en las cinemáticas.
- Recursos pedidos: los cuatro en 3D con rostro y expresiones; el monte, pasto, rocas; viento, lluvia y niebla; noche, amanecer y fuego; cámaras y transiciones; voces, radio y ambiente; objetos, cartas y fotografías; comportamiento de los compañeros.

### Cómo está hecha la escena 1
- `escenas/los_que_quedan.tscn` y `scripts/los_que_quedan.gd`: el reparo entre las piedras, atrás del pozo, y los tiempos de la escena. Textos en `datos/dialogos_quedan.csv`.
- `scripts/actuacion.gd` acomoda el cuerpo de alguien sentado: manos, espalda, piernas, respiración, frío y cabeza, con los movimientos chicos de un actor encima. `scripts/interprete.gd` junta ese cuerpo con su cara y el vapor. Una postura nueva es una línea en `POSTURAS`.
- `scripts/cine.gd`: planos con foco, pulso de mano y franjas. `scripts/brasas.gd`: la lata, única luz cálida del monte. `scripts/recuerdo.gd`: la cocina de 1976; es la única parte con música (`herramientas/componer_quedan.py`).
- Se juega un tramo: Martín se levanta y va a escuchar la radio. Espacio adelanta las cinemáticas y E, cada línea.
- **Escrito por Claude, falta que el autor lo apruebe:** lo que se oye en la radio y la charla de Martín con Sosa (`radio_1` a `radio_7`), el recuerdo de la cocina, sin palabras, y el final en que para el viento.
- Pruebas: `probar_quedan` (la escena entera, con los diálogos tal cual), `fotos_quedan` (cada plano) y `video_quedan` (la filma como se juega).

### Arreglos de la escena 1 (0.25.1)

- **Casco:** la cinta del casco se metía en la mejilla y asomaba de a pedazos (lo vio la persona). Pasaba en los once modelos de soldados: `herramientas/ajustar_casco.py` la apoya sobre la piel y se corre después de `gente_real.py`. A los cuatro de esta escena, que cambian de cara al arrancar, se la vuelve a apoyar `scripts/interprete.gd`.
- **Caras:** tierra y hollín distintos en cada uno; Martín ya no se ve tan pálido.
- **Manos:** acompañan lo que dicen, cada una por su lado. Beto las baja al terminar y Sosa abre una al contestar.
- **La mamá:** la sonrisa ya no le deja las cejas duras.
- **La luz no se toca:** a la persona le gusta la oscuridad del plano de Ramón con la mochila.
- **Altura del casco (0.25.2):** quedaba muy alto, porque la cara que usan los cuatro está 4,5 cm más abajo que la del modelo con casco. Ahora `scripts/interprete.gd` lo baja hasta las cejas de cada uno. En otros soldados el pelo atravesaba el casco y al británico le flotaban las tiras de arpillera: lo corrige `herramientas/ajustar_casco.py`. Para revisarlo: `pruebas/fotos_cascos`.

### Cómo está hecha la escena 2 (0.26.0)
- `escenas/la_noche_cambia.tscn` y `scripts/la_noche_cambia.gd`, que hereda de la escena 1: mismo reparo, misma gente, mismos planos. La escena 1 pasa a esta sin menú en el medio.
- **La música desaparece:** en la calma entra bajita `musica_calma` (original, `herramientas/componer_quedan.py calma`) y se corta en seco con el primer resplandor. Quedan más de dos segundos de silencio hasta que llega el estampido, y no vuelve a haber música.
- **Las explosiones a la distancia:** `scripts/fuego_lejano.gd` prende el resplandor atrás de las lomas, alumbra las caras y hace llegar el sonido con el retraso de la distancia. Las de cerca son las de siempre (`explosion.gd`); ahora también sacuden las cámaras de `cine.gd`.
- **Las comunicaciones confusas:** frases cortadas que se contradicen, voces encimadas que no se entienden (`radio_voces`, hecha con `herramientas/pasar_por_radio.py`) y, cuando Sosa contesta, solo ruido.
- **Lo que se juega:** tapar la lata para que no los vean, ir agachado hasta el pozo y mirar el valle, volver y agarrar el fusil. Una bengala agarra a los británicos caminando en el campo abierto: unos se tiran, otros se agachan, uno corre. Con la siguiente ya no están.
- La primera explosión es la mina que pisó un soldado británico y que cortó el avance en silencio sobre Longdon. En la escena nadie lo sabe.
- **Escrito por Claude, falta que el autor lo apruebe:** todas las líneas de la escena (`lq_30` a `lq_53`), porque su texto cuenta la situación y no trae diálogos, y las tres acciones.
- Pruebas: `probar_noche` y `video_quedan` con `ESCENA=noche`.

### Arreglos de las escenas 1 y 2 (0.26.2)
El autor: "mejora los sonidos de las bombas", los personajes quedan "re duros" y "Beto, está muy duro las manos".
- **Manos:** los dedos se doblaban para atrás en los cuatro. Ahora se cierran hacia la palma, cada dedo distinto, con el pulgar cruzado (`_dedos` en `scripts/actuacion.gd`). Para revisarlas: `pruebas/fotos_manos`.
- **Cuerpo:** el torso sigue a la cabeza con retraso, cambian el peso de lado, mueven los pies, y cuando no hacen nada se soplan las manos, se tocan el cuello, la nariz o el casco. La cara no repite el gesto con la misma fuerza.
- **Susto:** cada explosión los encoge y les hace parpadear, más cuanto más cerca (`_oir` en `scripts/interprete.gd`).
- **Bombas:** grabaciones reales en tres distancias: menos de 40 m, de 40 a 220 m y más lejos (`EXPLOSION_MEDIA` en `scripts/sonidos.gd`). Se mezclan con `herramientas/mezclar_bombas.py`. Cambian en todo el juego, también en Longdon.
- **Valle:** los británicos avanzan agachados y se tiran al piso cuando prende la bengala. La línea `valle_3` pasó a "No sé... Se tiraron al piso."
- **Pozo:** agachado adentro se veía el cielo por abajo de las piedras del borde, también en Longdon. `herramientas/asentar_parapeto.py` las entierra sin cambiar la altura.

### Cómo está hecha la escena 3 (0.27.0)
"Comienza el ataque británico. El combate se intensifica."
- `escenas/el_ataque.tscn` y `scripts/el_ataque.gd`, que hereda de Longdon (`scripts/longdon.gd`): el mismo monte, los mismos británicos y la misma batalla alrededor, pero sin MAG, sin oleadas contadas y sin herido. La escena 2 pasa a esta, y esta a la 4.
- **A oscuras:** los tres corren a su puesto y Sosa prohíbe tirar. Doce británicos suben agachados sin que se los vea: se oyen los pasos en la turba y las latas del alambre. La bengala los muestra a trece metros. Si Martín tira antes, los descubre y empieza igual, con otra línea.
- **Beto se queda sin nada:** hay que sacar cargadores del cajón y llevárselos bajo fuego. Se va por adentro de la trinchera. Después se meten por la izquierda.
- **Ramón deja de tirar:** está sentado contra su piedra, con las manos en el casco y el fusil a un costado. Martín se le agacha enfrente. Ese Ramón es un `Interprete`, como en las escenas 1 y 2; el que pelea es un `Companero`, y se cambian cuando Martín mira para otro lado.
- **Lo peor:** 62 segundos con británicos por todos lados. A la mitad Ramón vuelve a tirar solo, sin que nadie se lo pida.
- **El final:** una explosión cae sobre el puesto de Beto. Martín lo llama y no contesta. "Siguen viniendo." La escena no dice si está vivo: se sabe en la 4.
- Si Martín cae, vuelve a empezar la parte en la que estaba, no toda la escena.
- **Escrito por Claude, falta que el autor lo apruebe:** todas las líneas (`lq_54` a `lq_76`), que Beto se quede sin municiones, que Ramón se quiebre y vuelva, y el final con Beto sin contestar.
- Pruebas: `probar_ataque` (la juega entera `pruebas/jugar_ataque.gd`, con teclas simuladas) y `video_ataque`.

### El lugar rehecho: la trinchera (0.28.0)
Después de probar la 0.27.0, el autor dijo que el lugar, los pozos de los compañeros y las rocas se veían mal, y pidió un lugar más grande, más detallado y con trincheras como las de Malvinas. Las animaciones quedaron como estaban.
- **La trinchera:** 27 metros en zigzag que unen los cuatro puestos, separados más del doble que antes: Beto en la punta izquierda (x -12), Sosa (-6), Martín (0) y Ramón en la punta derecha (8,3). Tiene 0,86 m de hondo más el parapeto: parado se tira por arriba, agachado no se ve a nadie. Atrás sale un ramal hasta el refugio, techado con palos, chapas, panes de turba y piedras. Martín ya no sale al descubierto: va por adentro hasta Beto y hasta Ramón.
- **De dónde sale:** crónicas de las posiciones de Longdon (pozos rodeados de piedras apiladas en U, turba que se llena de agua). No copia una posición exacta.
- `herramientas/generar_trinchera.py` cava la trinchera a partir de una lista de puntos (`FRENTE`, `ATRAS`, `REFUGIO`, `SUBIDA`): de ahí salen el suelo, las paredes, el parapeto y dónde no crece pasto. Las rocas están en `monte_trinchera_rocas.json`.
- Orden para rehacerlo: `preparar_rocas_longdon.py` (solo si cambian las rocas), `generar_trinchera.py`, `compartir_texturas.py assets/modelos`, importar, `hornear_caminos.gd -- monte_trinchera`. Las texturas que pide son las de `assets/modelos/comunes` y las de Poly Haven, con el nombre que usa el programa.
- Lo usan las escenas 1, 2 y 3 del capítulo. La misión Longdon y El pozo siguen con el monte anterior.
- Para mirarlo: `pruebas/fotos_trinchera` (con luz de día o de noche) y `video_ataque` con "llegada" y "corrida".

### Los que atacan y los gritos (0.29.0)
Después de probar la 0.28.0, el autor dijo que los enemigos estaban "re cerca", que se veían duros y que en esa guerra hubo muchos gritos. Aclaró que los quiere un poco más lejos, "porque estaban en una montaña", y que "cada vez subían más".
- **La distancia:** la bengala los muestra a unos 18 metros (antes 13), cruzando el alambre y subiendo. Salen de más abajo, a 30 o 38 metros. En cada parte de la escena hay más y llegan más arriba: hasta 16 metros de los pozos al principio, 13 con Beto, 11 con Ramón y 8 al final (`LLEGAN_A` y `SIEMPRE_HAY` en `scripts/el_ataque.gd`).
- **El cuerpo:** `scripts/punteria.gd` suma respiración, vaivén, la cabeza que busca y un resorte en la espalda que siente cada tiro, cada frenada y cada golpe. Nadie arranca ni frena de golpe, cada uno corre a su ritmo y más o menos agachado, y alguno tropieza. Se cubren encogidos, cambian el cargador y a veces tiran cuerpo a tierra.
- **Las caídas:** ya no son dos animaciones. `scripts/caida.gd` simula el cuerpo: afloja las rodillas, sigue con la velocidad que traía y se apoya en el suelo y en las piedras. Sin sangre. Cuando queda quieto se congela y no gasta más.
- **Los gritos:** `scripts/voceria.gd` reparte 35 gritos reales (`herramientas/mezclar_gritos.py`): los que se llaman, los que suben gritando, los que reciben un tiro, los que caen y los nuestros. Más seguido cuantos más suben, y con cada oleada grande gritan muchos a la vez. Mientras vienen en silencio, y mientras Martín le habla a Ramón, no grita nadie. Vale también para la misión Longdon.
- Para mirarlos de cerca: `pruebas/fotos_enemigos`.

### Los disparos (0.29.1)
Después de probar la 0.29.0, el autor dijo que los disparos "parecen plástico" y que a los gritos les falta fuerza.
- **De dónde venía:** el FAL y la MAG del combate eran los del paquete de 24 sonidos, hechos por computadora: casi todo un zumbido grave, sin chasquido ni eco. Ahora salen de grabaciones reales (`herramientas/mezclar_disparos.py`).
- **Por distancia:** `fal_cerca` hasta 7 metros, con el golpe en el pecho; `fal_ajeno` hasta 150, sin ese empujón y con el rebote de la ladera; `fal_lejos` más allá. Seis tomas distintas de los dos primeros, cuatro de la MAG suelta y una ráfaga armada con doce.
- **La bala que pasa** es un chasquido seco: va más rápido que el sonido.
- **Los gritos** van todos emparejados al mismo volumen, se oyen de más lejos y, mientras alguien grita, los tiros bajan apenas (el canal Armas tiene un compresor que escucha a Voces).

### Cómo está hecha la escena 4 (0.30.0)
"Deberás resistir y cubrir a tus compañeros." El 28 de diciembre el autor pidió "la otra ecena 4". No dijo nada de los disparos, de los gritos ni del final de la escena 3.
- `escenas/la_defensa.tscn` hereda de `el_ataque.tscn`, y `scripts/la_defensa.gd` de `ElAtaque`. Las partes de la pelea salen de `_partes()`; cada escena pone las suyas, y hasta dónde llegan los británicos y cuántos hay en `llegan_a` y `siempre_hay`.
- **Nadie contesta:** la explosión con la que terminó la 3 tapó de tierra el puesto de Beto y el tramo de trinchera que llega hasta él (`DERRUMBES`: la tierra se arma al empezar). Sosa decide ir a buscarlo.
- **Cubrir a Sosa:** cruza arrastrándose por arriba, a la vista de todos. Avanza solo mientras los tiros de Martín pasan cerca de los que suben por la izquierda; si no, se queda pegado al piso y lo pide. No se muere: la historia lo necesita.
- **La tierra:** Sosa desentierra a Beto con las manos y Martín pelea desde el puesto de él. Si un británico llega a 10 metros, deja de cavar. A la mitad, a Ramón se le vienen por la derecha.
- **Beto vive**, pero quedó sordo por la explosión. Vuelve lo de dormir tres días, de la escena 1. Se queda sentado al lado de Sosa cargando cargadores.
- **La última:** 72 segundos, con los cajones vacíos. Cuando a Martín le quedan pocas balas, Beto le tira un cargador: lo que Martín hizo por él en la escena 3. Sosa grita lo de la lámina, "Acá no se rinde nadie".
- **El final:** los británicos se van ladera abajo, para el fuego y se oye el viento. Aclara apenas (el amanecer es de la escena 7). Martín los nombra uno por uno desde su pozo; Beto tarda, porque no oye. "Todavía eran cuatro." No se juntan: el reencuentro es la escena 5. Desde la 0.31.0 pasa directo a ella.
- La luz va de noche cerrada a la primera claridad durante la escena (`alba`, de 0 a 1).
- **Escrito por Claude, falta que el autor lo apruebe:** todas las líneas (`lq_77` a `lq_108`), que Beto viva y quede sordo, y que se nombren al final.
- Pruebas: `probar_defensa` (la juega `pruebas/jugar_defensa.gd`), `fotos_defensa` y `video_defensa`, que empieza en la parte que se le pida.

### Cómo está hecha la escena 5 (0.31.0)
"El jugador vuelve a encontrarse con su escuadrón. Cada uno reacciona distinto. Ramón se bloquea emocionalmente y Sosa intenta mantener unido al grupo." El 28 de diciembre, después de la 0.30.0, el autor dijo "esta bien, vamos la ecena". Su texto no trae diálogos.
- `escenas/los_companeros.tscn` y `scripts/los_companeros.gd`, que hereda de la escena 2: el mismo reparo de la calma, con la pelea encima. El poncho caído, la radio volcada, la lata casi apagada y un cielo gris que todavía no es el amanecer. No hay combate ni música.
- **Silencio:** a Martín le tiemblan las manos. Sosa los llama y se vuelve caminando.
- **Cada uno distinto:** Beto habla fuerte porque no se oye y hace chistes; cuando Martín le contesta tampoco lo oímos nosotros, y le lee los labios. Sosa cuenta: cargadores, granadas, tipos. Le dan tres.
- **Ramón no vino.** Hay que ir por adentro de la trinchera. Está sentado afuera, abrazado al fusil, mirando a los que levantan a los suyos entre la niebla. No contesta. Martín le saca el fusil y se le sienta al lado sin hablar. Recién entonces Ramón dice lo que oyó toda la noche.
- **La lata:** queda una brasa. Se destapa y se sopla cuatro veces (`SOPLIDOS`) hasta que prende.
- **Una galleta para cuatro.** Sosa pone reglas para que nadie quede solo. Ramón no come ni contesta, y Sosa lo cubre: "Ramón lo está pensando". Después a Sosa le tiemblan las manos: "Es el frío".
- **El final:** la radio ordena el repliegue. "Acá puesto tres. Somos cuatro." Ramón: "Yo me quedo." Ahí empieza la escena 6.
- **Escrito por Claude, falta que el autor lo apruebe:** todas las líneas (`lq_109` a `lq_153`), lo que Ramón vio y oyó, y "Yo me quedo".
- Pruebas: `probar_companeros` (la juega `pruebas/jugar_companeros.gd`; partes "entera", "espacio" y "lugar") y `fotos_companeros`, que empieza en la parte que se le pida y saca fotos o filma.

### Cómo está hecha la escena 6 (0.32.0)
"Martín decide cómo acompañar a sus compañeros ante una situación crítica. Lo que elige cambia los diálogos y la relación entre ellos." De la lámina: "Cada decisión puede salvar una vida... o costarla". El 28 de diciembre, después de la 0.31.0, el autor dijo "Sigamos la escena 6". Su texto no trae diálogos.
- `escenas/la_decision.tscn` y `scripts/la_decision.gd`, que hereda de la escena 5: mismo lugar, misma luz, y sigue de "Yo me quedo".
- **La situación:** la radio avisa que con la primera luz la artillería propia va a tirar sobre la loma, porque creen que ya no queda nadie. Sosa contesta que son cuatro y no lo oyen. Se va con Beto a buscar por dónde bajar, y deja a Martín con Ramón.
- **Por qué no baja:** "Uno de esos es mío." Es el que oyó llamar a la madre.
- **Primera elección, con palabras:** quedarse con él, llevarlo a la rastra o preguntarle por la carta de la escena 1. Cada una es una charla distinta, con otra actuación. Se guarda en `ComoLoAcompano`. Espacio no la saltea.
- **Segunda elección, con el cuerpo:** caen antes de hora. Beto está lejos, de espaldas, y no oye; Ramón no se mueve. Hay 13 segundos (`HAY_TIEMPO`) para tirar a Beto al suelo o cubrir a Ramón. Si no elige, es Ramón el que cubre a Martín. Se guarda en `AQuienCubrio`.
- **Después:** Martín busca al otro entre el humo. Lo que dicen depende de las dos elecciones: son siete caminos. Si cubrió a Ramón, Beto vio que corría para el otro lado.
- **Lo que no cambia:** no se muere ninguno, porque los cuatro siguen en el repliegue y en "14 de junio". Ramón ahora quiere bajar y no puede: le dieron en la pierna, que es como empieza el repliegue. La última explosión desmaya a Martín, y ahí Sosa lo despierta.
- **En el repliegue** se acuerdan: Beto en el camino (`aviso_`) y Ramón en el descanso (`juntos_`).
- **Sonido nuevo:** el silbido de la granada que cae (`herramientas/mezclar_silbido.py`).
- **Escrito por Claude, falta que el autor lo apruebe:** todas las líneas (`lq_154` a `lq_225` y `fin_dec_01` a `fin_dec_11`), las opciones, que tire la artillería propia y que no muera nadie.
- **0.32.1:** el 28 de diciembre, después de probarla, el autor dijo "Dale un toque más y estaría", sin decir qué. Se tocó lo más flojo: las que caen mientras corre pegan más cerca, dejan cráter y sacuden la vista (`CAEN`); Sosa se agacha y Beto no; se ve a Martín tirar a Beto y el fogonazo antes del negro; la vista se acerca a Ramón mientras habla y él se mueve; y la radio se escucha en las caras de Ramón y Beto. Los diálogos no cambiaron.
- Pruebas: `probar_decision` (la juega `pruebas/jugar_decision.gd`; una parte por camino) y `fotos_decision`.

### Cómo está hecha la escena 7 (0.33.0)
"El amanecer. El grupo contempla lo sucedido. Martín encuentra una fotografía familiar en su bolsillo." Y el final que mandó el autor: Martín mira la foto, la cámara se acerca, la voz de la madre («Martín, nunca dejes de aprender»), negro, "CAPÍTULO IV / LA DISTANCIA DE CASA". El 29 de diciembre pidió "Siga en la otra cena 7".
- `escenas/el_amanecer.tscn` y `scripts/el_amanecer.gd`, que hereda de la escena 6. El mismo lugar, por primera vez con sol: sale enfrente, del otro lado del valle, y les da en la cara. No hay combate.
- **Despierta:** en primera persona, tirado. Sosa: "Ya está. Pararon."
- **Lo que quedó:** Martín camina y mira tres cosas, en el orden que quiera: la lata apagada, el pozo, y a Sosa, que ata una cruz con dos tablas de cajón para alguien que no tenía encima nada con el nombre. No se dice quién era.
- **Los cuatro:** en los mismos lugares y con el mismo encuadre con que empezó el capítulo. Beto vuelve a oír de un lado. Ramón y Beto se acuerdan de lo que Martín eligió en la escena 6 (`am_quedarse_`, `am_rastra_`, `am_carta_`, `am_por_`). "Siempre fuimos cuatro." "No. Éramos más."
- **La foto:** Sosa les pide que lleven algo con el nombre. Martín busca en el bolsillo (E), la mira y la da vuelta (E). La sacó `herramientas/foto_familia.tscn` con los personajes del capítulo 1 y la gastó `herramientas/revelar_familia.py`.
- **La foto de Laura (0.33.1):** el autor avisó que faltaba. Es la primera que sale del bolsillo, porque Martín la lleva siempre (capítulo 6). Beto la vio en el capítulo 4 y se acuerda de lo que Martín le contestó (`HabloDeLaura`, líneas `am_laura_`). Después la guarda y encuentra la de la familia.
- **El final** está aparte, en `_la_voz()`. La música es la del recuerdo de la escena 1.
- **La cocina de 1976:** la madre dice ahora esa misma línea (`charla_5` en `datos/dialogos.csv`), así lo que Martín recuerda pasó de verdad.
- **El repliegue** no vuelve a despertar a Martín si viene de acá (`Decisiones.viene_del_amanecer`); desde el menú empieza como siempre.
- **Escrito por Claude, falta que el autor lo apruebe:** las líneas `lq_226` a `lq_266` y `lq_268` a `lq_273`, la cruz y lo que dice el dorso de la foto. La de la madre es del autor.
- Dura unos 4 minutos. Pruebas: `probar_amanecer` (la juega `pruebas/jugar_amanecer.gd`) y `fotos_amanecer`.

### Los heridos (0.34.0 y 0.34.1)
Pedido: "aca te dejo animaciones si te sirven", "se puede usar tambien los imgleses". Después de ver la 0.34.0: "se ve muy duro, debe ser natural". Desde la 0.34.1 son movimientos grabados de personas reales, encadenados en escenas completas: nunca se quedan en una postura suelta esperando la siguiente.
- `Soldado.quejarse()` hace una atrás de la otra, sin el fusil en las manos; `levantarse()` lo devuelve como estaba. `se_corre()` dice cuánto camina o gatea.
- **Ingleses:** de los que caen de pie, 4 de cada 10 quedan heridos (hasta 4 a la vez), de cuatro maneras, cada una con su espejo: de espaldas, de rodillas, después de unos pasos agarrándose la panza, o yéndose a gatas cuesta abajo. Se dan vuelta, tratan de levantarse y no pueden. Al final se quedan quietos. Para la batalla cuentan como caídos. Solo donde el suelo es parejo: si no, se desploman como antes.
- **Ramón en Longdon:** cae de espaldas, se incorpora como puede y queda sentado agarrándose la pierna. Levanta el brazo cuando llama a Martín. Del hombro, renguea, también en el repliegue y en el 14 de junio.
- **Los compañeros** a los que les dan en su puesto se sientan de espaldas al parapeto y después se levantan.
- **Escena 6:** Ramón, con la pierna herida, mueve la espalda con el dolor.
- Pruebas: `probar_longdon -- quedan`, `fotos_enemigos -- <carpeta> herido` y `video_heridos`.

## Malvinas 2.0, capítulo IV: "La distancia de casa" (0.36.0)
Pedido del 29 de diciembre de 2026. Es un capítulo nuevo, que sigue a "Los que quedan"; no es el capítulo cuatro ("1981") de la primera parte. Se hace de a una escena, y se espera la prueba del autor después de cada una. **Hechas: las escenas 1 a 4.**

### Las escenas y en qué están
| Escena | Qué pasa | Estado |
|---|---|---|
| 1. Después de la batalla | Los cuatro, a la mañana, y el jugador recorre | Hecha en 0.35.0. El autor dijo de seguir |
| 2. El cielo en guerra | Cinemática de la aviación argentina | Hecha en 0.36.0. En 0.37.0 suma los audios de pilotos del autor. **Se juega desde la 0.38.0**, espera la prueba del autor |
| 3. El Atlántico Sur | El HMS Sheffield | Hecha en 0.37.0. **Se juega desde la 0.38.0**, espera la prueba del autor |
| 4. San Carlos | El desembarco británico y el ataque a la HMS Antelope | Hecha y jugable en 0.43.0, espera la prueba del autor |
| 5. La radio | Sosa busca noticias; Beto y Martín | Falta | Hecha y jugable en 0.44.0, espera la prueba del autor 
| 6. El recuerdo | La foto y la cocina de 1976 | Falta |
| 7. Puerto Argentino | La ciudad, para recorrer | Falta. Hay que verificar el traslado (abajo) |
| 8. Los que faltan | Martín y Beto; la carta | Falta |
| 9. La última conversación | Los cuatro, qué van a hacer cuando vuelvan | Falta |
| 10. La distancia de casa | El pensamiento de Martín y el final | Falta |

### Fechas revisadas
| Hecho | Fecha | Fuente |
|---|---|---|
| Misil Exocet contra el HMS Sheffield, desde aviones Super Étendard de la Armada Argentina que salieron de Río Grande | 4 de mayo de 1982. Se hundió el 10, mientras lo remolcaban | https://en.wikipedia.org/wiki/HMS_Sheffield_(D80) |
| Desembarco británico en San Carlos | 21 de mayo de 1982 | https://www.royalnavy.mod.uk/news/2021/may/21/20210521-san-carlos |
| Ataques aéreos argentinos en San Carlos | 21 al 25 de mayo. HMS Ardent alcanzada el 21, HMS Antelope el 23 | https://en.wikipedia.org/wiki/HMS_Antelope_(F170) |
| Combate de Monte Longdon | noche del 11 al 12 de junio | https://wikiwand.com/en/articles/Battle_of_Mount_Longdon |
| Rendición en Puerto Argentino | 14 de junio | la misma |

- El Sheffield y San Carlos pasaron **antes** de Longdon. Las escenas 3 y 4 tienen que mostrarse como hechos anteriores, con su fecha en pantalla. Una radio que da esas noticias el 12 de junio no puede presentarlas como nuevas.
- **Falta verificar para la escena 7:** a qué hora y por qué camino bajaron los del Regimiento 7 a Puerto Argentino la mañana del 12 de junio, y cómo vivían los civiles esos días. Hasta tenerlo, el traslado de los cuatro es ficción y no se escribe como hecho histórico.
- Entre el combate y la rendición hay solo dos días: las escenas 5 a 10 tienen que entrar entre el 12 y el 14 de junio.

### Cómo está hecha la escena 1
- Lugar: el principio de la huella que baja de Longdon al pueblo, la misma del repliegue, con piedras nuevas donde se apoyan. `escenas/despues_de_la_batalla.tscn`, `scripts/despues_de_la_batalla.gd`.
- Empieza en negro con viento, radio y pasos sobre piedra. Tres planos lentos: el valle, una mochila tirada, y la loma con humo y los tres sentados. Después, las líneas del autor.
- El jugador recupera el control: tiene que hablar con los tres, y puede mirar la radio, la mochila, los borceguíes y el monte. No puede alejarse: "nadie se separa del grupo".
- Cuando Sosa los llama, Martín se sienta con Beto. Pasa un avión por arriba de las nubes y no se ve. La cámara sube y los deja: ahí empieza la escena 2.
- Va entre "El amanecer" y "El repliegue". Desde el menú muestra el nombre del capítulo; viniendo del amanecer no lo repite.
- Sosa camina con movimientos grabados de personas (`scripts/interprete_de_pie.gd`), con la misma cara que cuando está sentado.
- Sin música.
- **Escrito por Claude, falta que el autor lo apruebe:** las líneas `iv_07` a `iv_28` (las charlas al recorrer, la radio, los objetos y el avión), el rótulo de la fecha, los objetos y el avión del final.

### Desde la 0.38.0, las escenas se juegan
Pedido del autor (30 de diciembre): "sino sería re aburrido que siempre estén mirando nada más, debe tener acción". Vale para todas las escenas que faltan: la película queda solo entre las partes jugables.
- **Escena 2, el jugador maneja un A-4B** (el modelo del autor), con sus tres compañeros al lado: baja por las nubes hasta el agua, entra a un valle de las islas, lo cruza mientras le tiran, ataca un buque en una bahía y vuelve a casa con los que quedan.
- **Escena 3, el jugador maneja un Super Étendard**: vuela a menos de 40 metros para que el radar del buque no lo vea, sube dos veces a más de 70 para buscar con su radar, pone la señal en el medio y suelta el misil. Después sigue la película. El jugador no es Martín, que no participó.
- **Controles:** mouse o W A S D para manejar, Shift para más motor, clic o E para tirar, Espacio para adelantar.
- **Si falla:** si se estrella o lo derriban, vuelve a empezar esa parte. En el valle y en la bahía aguanta ocho golpes.
- **Los audios de los pilotos van enteros en la escena 2:** el largo empieza con el vuelo y termina en la vuelta; el corto suena en el ataque.
- **Los buques de la bahía** son el modelo HMS Antelope del autor. No se nombran ni se ve hundirse a ninguno, Desde la 0.43.0 las fragatas de esta escena van sin número: F170 es solo la Antelope de la escena 4.
- **Simplificado:** las distancias y los tiempos están muy acortados, y el radar es mucho más simple que el real. El valle y la bahía son inventados.
- **Al soltar las bombas:** el avión pasa solo por arriba de los mástiles y la cámara muestra el golpe atrás. Después, el negro y la radio.
- **Escrito por Claude, falta que el autor lo apruebe:** el ataque en la bahía, los objetivos y los avisos en pantalla.
- **Código:** `scripts/pilotaje.gd` (el mando y la cámara), `scripts/tablero_vuelo.gd` (altura, radar y daño), `scripts/antiaerea.gd` (los disparos desde tierra y desde los buques). `pruebas/bot_vuelo.gd` maneja solo en las pruebas.
- **No se probó** con una persona al mando, ni la velocidad en una placa de video real.

### El Atlántico Sur, al nivel de las otras escenas de vuelo (0.43.2)

Pedido del autor el 2 de enero de 2027: que la misión de los dos aviones tenga los gráficos y los detalles de las otras. La historia, los textos y los objetivos no cambiaron. El avión sigue siendo el Super Étendard gris, como eligió el autor.

- **Avión:** chapas, tornillos, tapas y alerones dibujados (herramientas/generar_chapas_super_etendard.py, los lee pintura_avion.gdshader con `con_chapas`), tobera con gajos y chapa quemada, piloto con casco, visera, máscara y chaleco, asiento, antenas, cañones, luces de las alas y el triángulo del asiento eyectable. No se agregaron insignias: las del 82 no se pudieron confirmar.
- **Mar:** surcos.gd. Lo que pasa a ras levanta una cortina de agua y deja un camino blanco, que pinta oceano.gdshader (`surcos`).
- **Chubasco:** chubasco.gd. Se atraviesa entre los 19.800 y los 17.000 metros del buque. No toca el sol ni el cielo, porque obligaría a recalcular los reflejos.
- **Tiro:** el misil deja un rastro que queda en el aire, y el compañero también tira el suyo. Los dos aviones tiraron ese día.
- **Sheffield:** gris azulado, humo en la chimenea, agua en la proa y un helicóptero cerca. El golpe usa Estallido, y el incendio es más grande.
- **Los que ayudaron:** el HMS Arrow, al costado y tirando agua, y un helicóptero que da vueltas. El Arrow era una Tipo 21: se usa la fragata del autor sin número. Que el Arrow se puso al costado y combatió el fuego: https://en.wikipedia.org/wiki/HMS_Sheffield_(D80) y https://britishempire.co.uk/forces/armycampaigns/southamerica/falklands/arrow.htm
- **Decidido por Claude, falta que el autor lo apruebe:** el chubasco y su lugar, el helicóptero que acompaña al Sheffield antes del ataque, y cómo se ven el Arrow y las mangueras.
- **Costo**, sin placa de video, mismo tramo del vuelo: entre 311 y 342 ms por cuadro, contra 322 y 336 antes. Es la misma velocidad; 3 MB más de memoria de video. Falta medirlo en una placa real.
- Fotos rápidas del avión, el buque o el misil sueltos: pruebas/fotos_mar.tscn.

### El menú, en el orden de la historia (0.42.6)
Pedido del autor: "podemos acomodar todo los capitulos y ordenado como comienza la historia?".
- Las escenas van numeradas y separadas por partes, en el mismo orden en que se juegan con "Comenzar la historia": empieza en la guerra, vuelve a 1976 y sigue hasta el 14 de junio. El orden de la historia no cambió.
- Ahora tienen botón propio las que solo se alcanzaban jugando: la noche y la mañana de 1977, el festejo y la vuelta de 1978, y "Rumbo al frente".
- Los nombres de las partes y de algunas escenas los puso Claude. Los carteles de dentro del juego no cambiaron.
- La lista está en `scripts/inicio.gd` (`COLUMNAS`). Una escena nueva se agrega ahí; `probar_inicio` comprueba que cada una pase a la que sigue.

### Ajustes de gráficos (0.42.5)
Pedido del autor: "hay q agregar en el menu ajustes coso de graficos".
- **Dónde:** botón "Ajustes" del inicio y botón "Gráficos" de la pausa. Es la misma pantalla (`scripts/ajustes.gd`), con teclado, joystick o mouse.
- **Qué tiene:** calidad (automática, baja, media, alta, máxima), resolución del 3D, sombras, luz y niebla, suavizado de bordes, pasto y detalle lejano, pantalla completa o ventana, sincronización vertical, límite de FPS y mostrar FPS.
- **Automática** es la de fábrica y es lo que el juego hacía hasta ahora. Con otra calidad el juego no toca nada solo.
- **Código:** `scripts/opciones.gd` guarda y tiene los perfiles; `scripts/rendimiento.gd` los aplica. Volando, las sombras, la luz y los bordes esperan a que termine el vuelo, porque cambiarlos en el aire congela el juego.
- **Pasto:** todo MultiMesh de matas va en el grupo `Rendimiento.GRUPO_MATAS`, con las matas en orden al azar.
- **El menú** pasó a tres columnas: los últimos botones, con Salir, quedaban fuera de la pantalla.
- **Corregido:** al volver al menú en pleno vuelo, la imagen quedaba con el suavizado del aire.
- **Medido sin placa de video:** Baja dibuja entre 2,2 y 2,4 veces más rápido que Alta en "Los que quedan" y el capítulo 2. `pruebas/calidades.tscn` lo repite; `pruebas/probar_ajustes.tscn` prueba los ajustes.

### Requisitos (estimados)
| | Mínimo | Recomendado |
|---|---|---|
| Sistema | Windows 10 de 64 bits | Windows 11 de 64 bits |
| Procesador | 4 núcleos, x86-64 con SSE4.2 | 6 núcleos |
| Memoria | 8 GB | 16 GB |
| Placa | integrada, o con 2 GB, y Direct3D 12 (12_0) | con 4 GB o más, tipo GTX 1650 o RX 570 |
| Disco | 1,5 GB libres | 1,5 GB libres, SSD |

Lo de Windows, SSE4.2 y Direct3D 12 sale de la documentación de Godot. Lo demás se estimó con la memoria de video medida (hasta 683 MB a 640x360, más lo que suma la pantalla completa). Falta medir cuadros por segundo en placas reales.

### Cómo está hecha la escena 4, San Carlos (0.43.0)

El autor la pidió como reconstrucción de algo anterior a Longdon: transportes, helicópteros, aeronaves, humo sobre el mar, rescate y movimiento en la bahía. Martín no participa. Va después de la escena 3 y antes del repliegue. Dura unos cuatro minutos, sin música.

| Parte | Qué se ve |
|---|---|
| El Hermes | En negro, "21 de mayo de 1982. Veintidós días antes." El portaaviones del autor en el mar, un helicóptero que lo pasa y la cubierta |
| El desembarco | La bahía desde arriba, una lancha con gente, los soldados que bajan en la orilla y la playa con cajones, carpas y vehículos |
| El ataque (**se juega**) | 23 de mayo, en un A-4B del autor, uno de cuatro. El estrecho pegado al agua, el cabo, las bombas contra la Antelope, la salida entre los buques anclados y el canal hacia el mar |
| Sin explotar | El agujero en el casco, al atardecer |
| La noche | Una bomba explota mientras la desarman, vista desde la playa |
| El rescate | Lanchas y un helicóptero al lado de la fragata que se quema |
| La mañana | La Antelope se hunde, y los muertos de los dos lados |

- **Hechos revisados:** desembarco del 21 de mayo en San Carlos; ataque del 23 de mayo de cuatro A-4B del Grupo 5 de Caza a la HMS Antelope; las bombas entraron y no explotaron; una explotó cuando la desarmaban; las lanchas sacaron a la tripulación; murieron el primer teniente Luciano Guadagnini, el camarero Mark Stephens y el sargento James Prescott. En pantalla no se los nombra. Fuentes: https://www.royalnavy.mod.uk/news/2021/may/24/20210524-antelope-explodes , https://en.wikipedia.org/wiki/HMS_Antelope_(F170) , https://www.argentina.gob.ar (Fuerza Aérea) y https://www.type21club.org/hms-antelope
- **Dudas:** el hundimiento figura como 23 de mayo en un lugar y 24 en la mayoría (Royal Navy): se usa el 24. La hora de la explosión no se dice. Que el Hermes estaba al este de las islas es conocimiento general, sin fuente anotada.
- **Simplificado o inventado:** la bahía es parecida pero no es un mapa; las distancias están acortadas; los transportes, las lanchas y los helicópteros son tipos genéricos, sin nombre. Los cuatro aviones y el orden de sus pasadas están resumidos en una sola corrida. La salida por el canal del norte es del juego.
- **Escrito por Claude, falta que el autor lo apruebe:** los diez carteles, el orden de las tomas, los objetivos en pantalla, el recorrido del vuelo y la cantidad de buques.
- **Código:** `scripts/san_carlos.gd` (la escena), `scripts/bahia_san_carlos.gd` (el lugar, los buques, la noche y el alba), `scripts/flota.gd` (lanchas, helicópteros, transportes y gente), `scripts/averia.gd` (el agujero, el fuego y el humo de un buque, también los del Sheffield), `scripts/desembarcado.gd`. Modelos: `herramientas/generar_desembarco.py`. Sonidos: `herramientas/mezclar_desembarco.py`.
- **Pruebas:** `probar_san_carlos` (entera, espacio, cadena), `fotos_san_carlos` (PARTE=hermes, desembarco, vuelo, bombas, noche, rescate, alba) y `pesar`, que mide cuánto cuesta dibujar cada cosa de la bahía.

### Más liviano en tierra (0.44.1)

El registro de la computadora del autor (AMD Ryzen 3 7330U, placa integrada, 1366x768, Direct3D 12) con la 0.42.4: 13 y 12 minutos jugados, sin cierres ni errores. Cuadros por segundo: El Atlántico Sur, unos 53; El cielo en guerra, entre 33 y 55 volando; con Martín en el cerro, entre 22 y 37. Lo que sigue alivia el cerro sin cambiar la imagen:

- **Soldados:** al calzarles el casco y la bufanda, la malla se rehacía sin sus versiones livianas, y cada uno mandaba 51.000 caras por pasada a cualquier distancia. `Interprete.lejanas()` se las devuelve: **toda malla rehecha por código tiene que pasarlas**.
- **Suelo:** `Terreno.partir()` lo corta en pedazos de 24 m, para dibujar solo los que se ven. El choque sigue siendo uno.
- **Pasto:** a más de 45 m los parches se juntan de a nueve (`Matorral.PARCHE_LEJOS`) y usan antes las matas con menos caras. Los arbustos no: con menos caras pierden las hojas.
- **Rocas:** `Pedregal.DETALLE`, también para sus sombras.
- Medido sin placa de video, con las dos versiones a la vez: la vista de Martín para abajo baja un 22 % y la toma de cerca de los soldados, un 11 % (las caras, de 1,47 a 0,82 millones). En esas dos vistas la imagen cambia menos de 0,2 sobre 255 en promedio. Falta ver los cuadros por segundo en la placa del autor.
- Probado y descartado: esconder lo que tapa la loma (tapa poco), y saltear texturas del suelo con `textureGrad` (sale más borroso).
- `pruebas/desarmar_tierra.tscn` dice cuánto cuesta cada cosa del cerro.

### Más liviano en una placa integrada (0.42.4)
Pedido del autor: "solo hay q optimizar y que no pierda los graficos". Con Direct3D 12 el juego ya no se cierra en su PC, pero anotaba errores en cada cuadro (24 GB de registro).
- **El tablero de la cabina** (`scripts/instrumentos.gd`): lo fijo se pinta una sola vez en una lámina. En el valle, los pedidos a la placa bajan de 1875 a 695 por cuadro, y la imagen es la misma.
- **El cielo** se vuelve a calcular solo cuando cambia la altura o la hora (`Vuelo._iluminar`), y las nubes no leen el detalle donde no hay nube.
- **Corregido en la 0.42.4:** en la 0.42.3 el atardecer de la escena 3 se iba corriendo de color, porque `MarDeGuerra._iluminar` mezclaba sobre lo ya mezclado.
- **Placa integrada** (`scripts/rendimiento.gd`): arranca con MSAA 2x y resolución 0.72 con FSR, que es adonde llegaba sola. Piloteando la resolución no sube.
- **Registro propio** (`scripts/registro.gd`): `registro.txt`, corto, con la placa, los cuadros por segundo y los primeros errores distintos. Al pasar 400 errores deja de anotarlos. El `godot.log` queda apagado, y los que ocupen más de 20 MB se borran al abrir el juego.
- `pruebas/guiones.tscn` mide cuánto tarda el código de cada cosa.
- **Sin saber todavía:** qué error es y cuántos cuadros por segundo hace en esa placa. Lo dice el registro nuevo.

### Abrir con DirectX (0.42.2)
En la PC del autor (placa AMD integrada) la 0.42.1 también se cerró. Windows guardó cinco informes iguales: el programa de la placa para Vulkan (`amdvlk64.dll` 31.0.21914.18001) falla siempre en el mismo punto. No era el peso del vuelo.
- En Windows el juego ahora dibuja con Direct3D 12 (`rendering_device/driver.windows`). Para volver a Vulkan: `Malvinas.exe --rendering-driver vulkan`.
- El registro (`%APPDATA%\Godot\app_userdata\Malvinas\logs`) se escribe en el momento: antes, si se cerraba de golpe, quedaba vacío. Cada tres segundos anota la escena, los cuadros por segundo y la memoria de video.
- **Sin probar por Claude:** Direct3D 12, porque desde la nube no hay Windows.

### Que no se cierre volando (0.42.1)
Pedido del autor después de la 0.42.0: "optimiza el juego, porque me crashea", "es en la parte de los aviones", y que los gráficos queden como están.
- **Lo que más pesaba:** el suelo de las islas se llevaba alrededor del 80 % de cada cuadro. Ahora el detalle fino se calcula solo donde se ve (`shaders/islas.gdshader`) y los cerros del horizonte llevan menos puntos (`scripts/vuelo.gd`). Volando se apaga la sombra de los rincones, que no se nota y obligaba a dibujar la tierra dos veces.
- **Lo que congelaba:** si la placa no llegaba, `scripts/rendimiento.gd` cambiaba el suavizado de los bordes en pleno vuelo, y eso obliga a preparar todos los materiales de nuevo. Acá, sin placa de video, fue un cuadro de 34 segundos. **No volver a cambiar el MSAA en el aire:** se elige antes de despegar (`Rendimiento.suavizado_volando`).
- **Para medir:** `pruebas/aguante.tscn` juega los vuelos sola y avisa los cuadros lentos y la memoria; `pruebas/desarmar.tscn` saca las cosas de a una y mide cuánto pesa cada una.
- **Sin probar:** en Windows ni en una placa de video real. Que esto fuera el cierre que vio el autor es una deducción.

### El toque que faltaba: luz, guerra y detalle (0.42.0)

Pedido del autor sobre la 0.41.0: "Más detalles, más ruido de guerra, más iluminación gráfico, le falta un toque y estaría."

- **Luz.** El sol de la mañana bajó y quedó adelante a la izquierda (`Vuelo.atardecer`); las sombras de los cerros se volvieron a hornear para ese sol con `herramientas/generar_islas.py`: si se cambia uno, hay que cambiar el otro. Rayos entre las nubes, velo del lente y resplandor de las explosiones en `shaders/pelicula.gdshader`, manejados por `scripts/luz_de_vuelo.gd`. Lo que explota llama a `Vuelo.brillar` y además alumbra de verdad el suelo, el mar y los aviones.
- **La batalla de alrededor** (`scripts/frente.gd`): once incendios con su humo en el valle (los chicos son camiones quemados), artillería que cae en las laderas, ametralladoras que le tiran a otros, granadas lejos y otra pareja de A-4B que pasa por arriba y en la bahía le pega al segundo buque. Nada de eso lastima al jugador.
- **Ruido.** Un fondo de batalla de 26 segundos que no para y ráfagas lejanas, hechos con las grabaciones del juego. Con un misil cerca todo eso baja: el misil queda unos 8 dB por arriba.
- **Inventado por Claude, falta que el autor lo apruebe:** los incendios del valle, los camiones, la otra pareja de aviones y su ataque al segundo buque. No representan un día ni un lugar.

### Que se escuche y se vea real (0.41.0)
Pedido del autor después de la 0.40.0: "sigue faltando más realismo, más gráficos, más detalles que se noten, más cosas como el ruido del misil, cualquier cosa es el ruido".
- **El misil:** se oye salir (tarda lo que tarda el sonido en llegar), el motor cambia de tono según se acerca o se aleja, y al pasar pegado hay un chasquido y un zumbido. Al explotar cerca, tiembla todo (`scripts/misil_antiaereo.gd`).
- **El avión:** la turbina y el viento cambian con la velocidad, la altura y las fuerzas G. La chapa vibra, el piloto respira en la máscara más agitado cuando lo corren, y cada golpe suena en el fuselaje y en el vidrio. Desde la cabina, lo de afuera llega apagado; con V se oye entero (`scripts/ruidos_vuelo.gd`).
- **La batalla:** cañones antiaéreos, balas que pasan zumbando, cañones de los buques y columnas de agua, con grabaciones reales (`herramientas/mezclar_vuelo.py`).
- **La cabina:** marcos oscuros y gastados, espejos que reflejan, el vidrio se raja con los golpes, chispas y una luz roja.
- **El valle:** los que tiran se ven: cañones dobles que apuntan, bolsas de arena, gente, carpa y cajones (`scripts/puesto.gd`). La tierra vuela donde pegan. Las paredes de los cerros son de piedra con repisas y rajaduras.
- **La bahía:** lanchas de desembarco con gente y estela, un helicóptero con una carga colgando y humo en la costa (`scripts/bahia.gd`).
- **Ojo:** muchas piezas nuevas en un mismo cuadro trabaron a Godot (quedaba congelado al entrar a la bahía). Por eso `PuestoAntiaereo.juntar` las une en una malla. Después de agregar cosas hay que probar con el dibujo prendido; sin dibujo no aparece.
- **Decidido por Claude, falta que el autor lo apruebe:** las lanchas, el helicóptero, los puestos y el aviso sonoro del misil. El aviso es del juego: no está comprobado que el A-4B tuviera uno.
- **Sin probar:** la mezcla de oído y la velocidad en una placa de video real.

### Más realismo en las escenas 2 y 3 (0.40.0)
Pedido del autor después de la 0.39.0: "Más realismo, más gráficos, más detalles que se noten, más cosas, necesito que se hagan bien las cosas".
- **La cabina:** el vuelo empieza desde los ojos del piloto y con V se pasa a la vista de afuera; queda la que eligió el jugador (`scripts/cabina.gd`, `scripts/instrumentos.gd`). Los relojes muestran lo que hace el avión de verdad: velocidad, altura, horizonte, rumbo, trepada, fuerzas G, vueltas y temperatura, más luces de aviso. La mira se ve enfocada a lo lejos. La palanca, el acelerador y las manos se mueven con el mando. La armó Claude: los modelos de los aviones traen el interior vacío. No copia el tablero real de cada avión.
- **La imagen:** volando se apaga el suavizado que promedia cuadros, que borroneaba el suelo y el mar, y se usa otro (MSAA y SMAA). Si la placa no llega, `scripts/rendimiento.gd` lo baja.
- **Las islas:** el doble de puntos en cada sentido, quebradas y arroyos cavados por una simulación de lluvia, costillas de cuarcita y la sombra de un cerro sobre otro (`herramientas/generar_islas.py`). Van en pedazos de un kilómetro con dos calidades. El sol de la mañana está más bajo y de costado; si se cambia, hay que hacer de nuevo las sombras.
- **El mar:** olas chicas, espuma en encaje donde rompe la ola y agua turquesa abajo.
- **El fuego:** misiles que siguen al avión y se esquivan doblando fuerte o pegándose al agua (`scripts/misil_antiaereo.gd`), torretas de los buques que apuntan y tiran (`scripts/artilleria_naval.gd`), y una explosión con pedazos, estelas, segundas explosiones y humo negro que queda (`scripts/estallido.gd`). Después de soltar las bombas se ve el buque desde el agua.
- **El cuatro:** antes del ataque le pegan y sigue echando humo. Es el que no contesta después.
- **Decidido por Claude, falta que el autor lo apruebe:** los misiles, que al cuatro le peguen en la bahía, y empezar en la cabina. La velocidad y el giro de los misiles están pensados para que se puedan esquivar, no son los reales.
- **Sin probar:** la velocidad en una placa de video real.

### Más detalle en las escenas 2 y 3 (0.39.0)
Pedido del autor después de la 0.38.0: "falta más mejoras, mejorar más gráfico, detalles más".
- **El valle:** el suelo tiene pasto, turba y piedra nítidos de cerca (`shaders/islas.gdshader`), y arriba hay matas, piedras sueltas, ríos de piedra, peñascos, alambrados, ovejas y tres estancias (`scripts/paisaje.gd`). Todo es inventado y sale siempre igual.
- **La bahía:** costa y cerros a los dos lados y al fondo, con el mismo relieve de las islas girado (`Vuelo.agregar_costa`).
- **Los aviones:** humo del motor, vapor en las puntas de las alas al doblar y humo negro según el daño (`scripts/estelas.gd`); la tobera brilla y el aire caliente tiembla. Una luz de relleno que solo toca a los aviones evita que sean una sombra a contraluz.
- **El aire:** cielo más azul, sombras de nubes en el suelo y el agua, chaparrones lejos en la escena 3 y gaviotas (`scripts/aves.gd`). A ras del agua, el vidrio se salpica.
- **El fuego:** trazadoras finas, fogonazos en las bocas y nubes negras más tupidas.
- **Sin probar:** la velocidad en una placa de video real. Lo más pesado son las matas y las nubes.

### Cómo está hecha la escena 2
Dura casi tres minutos y va de la escena 1 al repliegue. `escenas/el_cielo_en_guerra.tscn`, `scripts/el_cielo_en_guerra.gd` (hereda de la escena 1) y `scripts/vuelo.gd` (el cielo, el mar y los aviones).
- **La ida (73 s, sin cortes de música):** cuatro A-4B salen de adentro de una nube, bajan por el manto y quedan a trece metros de las olas. Los planos caen con la música, que se corta en seco. Hasta la 0.37.0 no se veía ningún ataque; desde la 0.38.0 la bajada, el valle y la bahía se juegan.
- **El silencio:** negro y radio. Contestan dos y tres; el cuatro no contesta.
- **La vuelta:** al atardecer vuelven tres, y el lugar del cuarto queda vacío. No se cuenta qué le pasó.
- **Martín:** la tarde del 12 de junio. El jugador sube el volumen de la radio, y los cuatro escuchan las noticias. Terminan mirando un cielo sin aviones.
- El avión es el modelo del autor. Los cuatro llevan la misma matrícula (C-251), así que ningún plano muestra dos matrículas legibles a la vez.
- **0.36.1 y 0.36.2, pedido del autor ("falta más aspecto realismo y colores", "los aviones", "colores en el cielo", "y la isla también"):** los aviones tienen pintura gastada, hollín, metal pelado, vidrio y piloto; el cielo, el mar y el atardecer tienen más color; al bajar aparecen las islas a la derecha, con cerros, pasto, turba, piedra y playas; y la tarde de Martín tiene luz baja y cálida. Las islas son inventadas: no copian un lugar exacto.
- **Voces de la escuadrilla:** se probaron en la 0.36.3 con un audio del autor y no le gustaron ("sin voces, no me gustó", 30 de diciembre). La escena queda sin voces, solo con subtítulos.
- **Audios de pilotos (0.37.0):** dos audios de 1982 que entregó el autor suenan de fondo arriba de las nubes, en la bajada y, fuerte, en el ataque. Entre "Desde acá, nadie habla" y el ataque no se oye nada. No están en el repositorio, que es público: se arman con `herramientas/traer_aviadores.sh`. Falta saber quién dio el permiso.
- Las nubes son un volumen (`shaders/nubes.gdshader`) y el mar son olas con espuma (`shaders/oceano.gdshader`). **No se midió la velocidad en una placa de video real.**

### El Super Étendard, con la forma del de verdad (0.44.2)

El autor pidió "diseñar bien el avión". El de la 0.43.2 tenía el detalle, pero la forma no era la de un Super Étendard: la cabina muy alta, las tomas como cajas, el ala corta y casi sin flecha atrás, la deriva chica. Se rehízo midiendo un plano de tres vistas, y las marcas salen de una foto del 3-A-204 de la Armada.

- **Medidas:** `herramientas/medidas_super_etendard.py`. Las usan el modelo y el dibujo de las chapas, así no se separan.
- **Cuerpo:** una sola cúpula ancha que arranca en la boca de las tomas; la trompa angosta sale de adentro. Radomo oscuro con su junta, parabrisas largo, cubierta que se mete en el lomo, conducto oscuro y chapa separadora en cada toma.
- **Ala:** flecha atrás, puntas redondeadas y el escalón del borde de ataque donde se pliega. Deriva larga que nace en el lomo, con la punta blanca.
- **Marcas:** 02 y 03 en la trompa, matrícula entera en el lomo, ARMADA abajo de la deriva y la bandera con el sol en el timón. La foto es posterior a 1982: **no está confirmado que en mayo de 1982 llevaran el número de la trompa ni la bandera de ese tamaño.** El emblema de la escuadrilla que se ve en la foto no se puso.
- Al cambiar la cabina se movieron los ojos del piloto, la tobera y la punta del ala en `mar_de_guerra.gd`.

### Cómo está hecha la escena 5, La radio (0.44.0)
`escenas/la_radio.tscn`, `scripts/la_radio.gd` (hereda de la escena 1) y `scripts/puesto_de_radio.gd` (el campamento). Dura unos cuatro minutos, sin música. Va entre San Carlos y el repliegue.
- **Lugar:** el campamento al costado de la huella, el 12 de junio de 1982 al atardecer. El receptor en un puesto de bolsas de arena, la antena, la mesa con el croquis, los catres, la cocina, las carpas y las frazadas tendidas.
- **Qué juega el jugador:** camina hasta Sosa; sigue el cable, levanta la antena y ata dos vientos; corre al parapeto cuando caen granadas (si no llega en 11 segundos, vuelve a intentar); gira la perilla (mouse o A y D) hasta encontrar la emisora y la sostiene; recorre el campamento y persigue la foto, que se vuela dos veces.
- **Del autor, palabra por palabra:** las ocho líneas `puesto_1` a `puesto_8`, Beto que se sienta junto a Martín y la fotografía.
- **Lo que queda para la escena 6:** la foto en la mano y el color que se pone cálido. Ahí termina.
- **Escrito por Claude, falta que el autor lo apruebe:** la antena caída, las granadas, sintonizar, la foto que se vuela, la fecha, los objetivos, las líneas `antena_`, `sintonia_`, `foto_`, `mapa_`, `catres_`, `pava_` y `cartas_` (`iv_55` a `iv_68`). Lo que se entiende de la radio es ficción, no un comunicado real.
- **El croquis** es propio, sin escala: los cerros están en su lugar aproximado y las curvas son inventadas.
- Pruebas: `probar_radio` (entera, descubierto, perilla, espacio, cadena), `fotos_radio` y el jugador automático `jugar_radio.gd`.

### Cómo está hecha la escena 3
Dura casi tres minutos y medio y va de la escena 2 al repliegue. `escenas/el_atlantico_sur.tscn`, `scripts/el_atlantico_sur.gd` (hereda de la escena 2) y `scripts/mar_de_guerra.gd` (el mar, los aviones, el buque y el misil; hereda de `vuelo.gd`).
- **Es algo que ya pasó.** Empieza en negro con el hundimiento del ARA General Belgrano (2 de mayo, 323 muertos) y la fecha: 4 de mayo de 1982, treinta y nueve días antes de la tarde de Martín. Martín no participa.
- **Qué se ve:** dos Super Étendard pegados al agua; el Sheffield navegando; los aviones suben, uno suelta el misil y se van; el misil sobre las olas; una luz en el horizonte vista desde la cubierta; el golpe de lejos, con el sonido que llega después; el fuego; la tarde; el buque escorado; y el mismo mar, vacío.
- **Tono:** sin música y sin festejo. No se ven heridos. Los muertos de los dos lados se nombran.
- **La radio:** los cuatro, y las tres líneas del autor palabra por palabra.
- **Simplificado:** los dos aviones tiraron un misil cada uno; acá se ve uno. El vuelo duró mucho más. El lugar exacto del agujero es el del modelo del autor, a estribor y al medio.
- **Escrito por Claude, falta que el autor lo apruebe:** los carteles, la frase de la radio (`iv_43`) y el orden de las tomas.
- Fuentes: [Armada Argentina](https://www.argentina.gob.ar/node/375532) (los aviones y Río Grande), [Belgrano](https://www.argentina.gob.ar/node/254433), [Parlamento británico](https://api.parliament.uk/historic-hansard/written-answers/2000/nov/10/falklands-war) (20 muertos), [Wikipedia](https://en.wikipedia.org/wiki/HMS_Sheffield_(D80)) (se hundió el 10 de mayo).
- Pruebas: `probar_atlantico` (entera, espacio, cadena), `fotos_atlantico` y `ver_mar`.
- **Escrito por Claude, falta que el autor lo apruebe:** las líneas `iv_29` a `iv_42`, los carteles, que falte un avión a la vuelta y la música. Lo que dice la radio de Martín es ficción, no un comunicado real.

| Hecho que aparece | Fuente |
|---|---|
| El Grupo 5 de Caza voló con A-4B desde Río Gallegos, con reabastecimiento en vuelo | https://skyhawk.org/node/275 |
| Los ataques se hacían muy bajo, sobre las olas | https://theaviationist.com/2012/05/25/hms-broadsword |
| Murieron 55 integrantes de la Fuerza Aérea Argentina | https://www.argentina.gob.ar/node/313573 |

- **Sin confirmar:** desde qué fecha llevaron los aviones las franjas amarillas que tiene el modelo.

### El guion completo (del autor, palabra por palabra)
Esta es la versión completa del capítulo IV, incorporando el cambio de escenario que decidimos: la escena 7 transcurre en Puerto Argentino y no volvemos a repetir otro combate en Monte Longdon.

La campaña combina acción terrestre, aviación, guerra naval, exploración, personajes y acontecimientos históricos.

Época: junio de 1982, con recuerdos de acontecimientos anteriores de la guerra.

Duración objetivo: 40-50 minutos.

Personajes principales: Martín, Beto, Ramón y Sosa.

#### 1. ESCENA — DESPUÉS DE LA BATALLA
La pantalla comienza en negro.

Se escucha el viento, algunas comunicaciones de radio y pasos sobre las piedras.

La cámara muestra lentamente el paisaje después de los acontecimientos del capítulo III.

Martín está junto a Beto.

BETO: — Martín... ¿estás bien?

MARTÍN: — Sí. ¿Vos?

BETO: — Estoy acá. Eso es lo importante.

Sosa se acerca.

SOSA: — Tenemos que mantenernos juntos. Nadie se separa del grupo.

Ramón permanece sentado, mirando hacia el horizonte.

MARTÍN: — Ramón, ¿qué te pasa?

RAMÓN: — Nada... estoy pensando.

El jugador recupera el control.

Gameplay:
- Explorar el entorno.
- Conversar con los compañeros.
- Observar objetos del escenario.
- Escuchar comunicaciones ambientales.
- Activar una secuencia narrativa al reunirse el grupo.

#### 2. ESCENA — EL CIELO EN GUERRA
La cámara abandona temporalmente a Martín.

Comienza una secuencia cinematográfica sobre la aviación argentina durante la guerra.

Se muestran aeronaves históricas, paisajes del Atlántico Sur y operaciones aéreas, con reconstrucción visual basada en fotografías y documentación histórica.

El jugador presencia el contexto de la guerra desde otra perspectiva.

Audio:
- Motores de aviación.
- Comunicaciones de radio.
- Viento a gran altura.
- Música cinematográfica original.

La escena termina regresando a Martín, que escucha las noticias por radio.

#### 3. ESCENA — EL ATLÁNTICO SUR
Una reconstrucción histórica del episodio del HMS Sheffield.

La secuencia presenta el contexto de la acción aeronaval argentina y el posterior impacto sobre el buque británico.

La cámara muestra el mar, las aeronaves, los barcos y las consecuencias del ataque, sin convertirlo en una fantasía ni atribuirle a Martín una participación que no tuvo.

Transición narrativa:

La radio de Martín transmite noticias sobre las operaciones navales.

BETO: — ¿Escuchaste eso?

MARTÍN: — Sí...

SOSA: — La guerra está pasando en todos lados.

#### 4. ESCENA — SAN CARLOS
Otra secuencia histórica, dedicada al desembarco británico en San Carlos.

La cámara presenta:
- Buques de transporte.
- Helicópteros.
- Aeronaves.
- Humo sobre el mar.
- Operaciones de rescate.
- El movimiento de las fuerzas en la bahía.

La escena debe transmitir la dimensión del conflicto.

Importante: San Carlos ocurrió en mayo de 1982, antes de Monte Longdon. Por eso aparece como reconstrucción de un acontecimiento anterior, no como algo que sucede después del capítulo III.

#### 5. ESCENA — LA RADIO
Volvemos al campamento.

Martín encuentra a Sosa intentando escuchar una transmisión.

MARTÍN: — ¿Hay noticias?

SOSA: — Pocas. Las comunicaciones no están funcionando bien.

RAMÓN: — ¿Cuándo vamos a saber qué está pasando?

SOSA: — Cuando tengamos información confirmada.

Beto se sienta junto a Martín.

BETO: — ¿Te acordás de lo que me dijiste?

MARTÍN: — ¿Qué cosa?

BETO: — Que cuando volvieras ibas a visitar a tu vieja.

MARTÍN: — Me acuerdo.

El jugador puede explorar el campamento y encontrar una fotografía.

#### 6. ESCENA — EL RECUERDO
Martín observa la fotografía de su familia.

La pantalla cambia progresivamente de color.

Vuelve a aparecer la casa de 1976.

Su madre prepara el desayuno. Su padre lee el diario.

Se escucha una conversación de aquella mañana.

MADRE: — Martín, no te olvides de llevar tus cosas.

MARTÍN: — ¡Ya voy, mamá!

La cámara vuelve a 1982.

Martín guarda la fotografía.

Esta escena conecta directamente los capítulos II y IV.

#### 7. ESCENA — PUERTO ARGENTINO
Nuevo escenario

Esta será una de las grandes incorporaciones del capítulo.

Dejamos el paisaje montañoso y pasamos a un entorno urbano.

La secuencia comienza con una transición que explica el desplazamiento del grupo y sitúa la escena en el contexto de los últimos días de la guerra. La cronología y la situación de la unidad deberán verificarse antes de fijar el traslado como hecho histórico.

Diseño del mapa
- Calles con edificios históricos.
- Casas con interiores explorables.
- Zona portuaria.
- Puestos de comunicaciones.
- Vehículos militares.
- Personajes secundarios.
- Objetos y documentos.
- Efectos de viento, lluvia y niebla.

Desarrollo narrativo

Martín observa la ciudad.

BETO: — Nunca pensé que terminaríamos acá.

MARTÍN: — Es diferente a lo que imaginaba.

RAMÓN: — ¿Creés que la gente de acá quiere que nos vayamos?

SOSA: — No hagamos suposiciones. Estamos viviendo una situación que ninguno de nosotros eligió.

El jugador puede recorrer el entorno, hablar con personajes secundarios y conocer la vida de la población local durante el conflicto.

Gameplay adicional:
- Exploración de calles.
- Interacciones con civiles.
- Búsqueda de objetos narrativos.
- Conversaciones opcionales.
- Cinemáticas ambientales.

#### 8. ESCENA — LOS QUE FALTAN
Martín y Beto conversan.

MARTÍN: — ¿Te acordás cuando llegamos?

BETO: — Sí. Pensábamos que todo iba a ser diferente.

MARTÍN: — Éramos otros.

BETO: — Seguimos siendo nosotros, Martín.

La cámara muestra los objetos que quedaron en el campamento.

El jugador encuentra una carta escrita por uno de los personajes secundarios.

La historia empieza a mostrar las consecuencias de la guerra sin recurrir a escenas gráficas.

#### 9. ESCENA — LA ÚLTIMA CONVERSACIÓN
Los cuatro protagonistas se reúnen.

RAMÓN: — ¿Qué van a hacer cuando volvamos?

BETO: — Yo voy a comer hasta no poder más.

MARTÍN: — No cambiás nunca.

SOSA: — Yo voy a descansar. Hace demasiado tiempo que no descanso.

RAMÓN: — Yo quiero ver a mis hermanos.

Martín mira el horizonte.

MARTÍN: — Yo quiero volver a desayunar con mis viejos.

Silencio.

La cámara muestra a los cuatro juntos.

#### 10. ESCENA — LA DISTANCIA DE CASA
La música original empieza a sonar.

Martín saca la fotografía de su bolsillo.

MARTÍN (PENSAMIENTO):

— A veces uno no entiende cuánto significa su casa hasta que está demasiado lejos de ella.

La cámara se aleja lentamente.

La imagen se oscurece.

FIN DEL CAPÍTULO IV

Continuará en el Capítulo V.

### Lo que hay que producir (del autor)
**Bocetos de los escenarios.** Estos son los cuatro ambientes principales que necesitamos desarrollar visualmente.
- Monte Longdon: Rocas, barro, pastizales, niebla y terreno irregular.
- Puerto Argentino: Calles, casas, edificios, puerto e interiores.
- Campamento: Radios, mapas, camas, mochilas y equipamiento.
- Atlántico Sur: Mar dinámico, barcos, nubes, humo y efectos meteorológicos.

**Personajes y animaciones.** Los cuatro personajes tienen que verse y comportarse de manera diferente.

| Personaje | Animaciones necesarias |
|---|---|
| Martín | Caminar, correr, mirar, interactuar y expresar emociones |
| Beto | Conversar, gesticular, sentarse y reaccionar |
| Ramón | Mirar hacia abajo, caminar, conversar y expresar preocupación |
| Sosa | Dar indicaciones, hablar por radio y reaccionar al entorno |

Además, necesitamos sincronización labial, movimiento de cabeza, expresiones faciales y animaciones de transición.

**Colores y dirección artística.** 1982 — Guerra. 1976 — Recuerdos. Explosiones y fuego. (El mensaje trajo los títulos sin la lista de colores.)

**Sonido y música.** Necesitamos producir:
- Voces argentinas naturales y diferenciadas.
- Radio militar con interferencias.
- Viento variable según el escenario.
- Pasos diferentes sobre barro, piedras y superficies interiores.
- Motores de aviones y barcos.
- Lluvia y ambiente marítimo.
- Música original para las escenas emocionales.
- Audio espacial 3D para las conversaciones.

**Conexión con el Capítulo V: EL FINAL DE UNA GUERRA.** El siguiente capítulo abordará los últimos días del conflicto, la rendición del 14 de junio de 1982 y lo que sucede con los cuatro compañeros.

No adelantaremos sus destinos: queremos que el jugador los descubra durante la campaña.

## Tráiler

- **Tráiler del avance (30 de diciembre de 2026), pedido del autor:** "un tráiler de todo el juego que hicimos hasta ahora", "el tráiler es cómo va el avance del juego", sin voces. Título del autor: MALVINAS, la historia de un soldado conscripto. Dura 1:51 y va de la cocina de 1976 a los aviones. No muestra el repliegue ni el 14 de junio, para no adelantar el final. Los carteles los escribió Claude.
- `pruebas/limpio.tscn` corre cualquier escena de filmación y guarda los cuadros sin subtítulos ni carteles.
- El primero (26 de diciembre) duraba un minuto y terminaba en la batalla; sus archivos están en el historial.
- Un minuto, todo filmado dentro del juego. Primera mitad tranquila (1976, 1981, la llegada, el pozo) y segunda en la batalla de Longdon; la música es una milonga propia y cada corte cae en un compás.
- Pasos: `pruebas/trailer_longdon.tscn` filma las tomas de Longdon cuadro por cuadro (usa `pruebas/toma.gd`, que sirve para cualquier escena), `herramientas/componer_trailer.py` hace la música y `herramientas/montar_trailer.py` corta, colorea, pone títulos y mezcla.
- De ahí salió un arreglo del juego: `scripts/agarre.gd` cierra el pulgar y el índice de los compañeros sobre el fusil. De cerca se veía que no lo tenían.
- No lleva las voces de la película hasta tener guardada la copia del permiso.
