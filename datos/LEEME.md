# Cómo cambiar los textos

## dialogos.csv (capítulo 1), dialogos_2.csv (capítulo 2), dialogos_3.csv (capítulo 3), dialogos_4.csv (capítulo 4), dialogos_longdon.csv (los gritos de Longdon), dialogos_quedan.csv (los que quedan), dialogos_distancia.csv (la distancia de casa) y dialogos_final.csv (el pozo, el repliegue, el pueblo otra vez y el 14 de junio)
En el juego descargado, estas tablas están en la carpeta `datos`, al lado de `Malvinas.exe`. Cambiala, guardala y abrí el juego de nuevo. Si algo quedó mal, el juego te dice qué y usa los textos originales.

Se abre con Excel, Google Sheets o el Bloc de notas. Al guardar, elegí **CSV UTF-8** para no perder los acentos.

| Columna | Qué es |
|---|---|
| `id` | Nombre de la línea. No se ve en el juego |
| `personaje` | Quién habla. Sale arriba del subtítulo |
| `texto` | Lo que dice |
| `segundos` | Cuánto queda en pantalla. Vacío = según el largo del texto. Con **E** se adelanta |
| `voz` | Nombre del archivo de audio, sin `.wav`, `.ogg` ni `.mp3`. Si existe, el subtítulo dura lo que la grabación |
| `sigue` | El `id` de la línea que viene después. Vacío = termina la charla |

**Respuestas para elegir:** repetí el mismo `id` en 2 o 3 filas seguidas. Cada fila es una opción y puede seguir en una línea distinta. Con `segundos` en `0`, el personaje no la dice en voz alta (sirve para quedarse callado).

**Voces:** creá una carpeta `voces` al lado de `Malvinas.exe` y poné ahí las grabaciones, con el nombre que dice la columna `voz`.

## sonidos.csv (los sonidos del combate)
También está en la carpeta `datos` del juego descargado. Cada fila es un sonido:

| Columna | Qué es |
|---|---|
| `id` | Nombre del sonido. No lo cambies: el juego lo busca así |
| `archivos` | El archivo, sin `.wav`. Si hay varios, van separados por una barra vertical, y el juego elige uno al azar |
| `canal` | `Armas`, `Explosiones`, `Voces`, `Ambiente`, `Musica` u `Oido` |
| `volumen_db` | `0` es como vino. `-6` es bastante más bajo; `6`, bastante más alto |
| `tono` | Cuánto varía el tono cada vez. `0.04` es un 4 % |
| `alcance` | Hasta cuántos metros se escucha a todo volumen |
| `bucle` | `si` para los que se repiten sin parar |
| `nota` | Para vos. El juego no la usa |

**Cambiar un sonido:** creá una carpeta `sonidos` al lado de `Malvinas.exe`, con las mismas subcarpetas, y poné ahí el `.wav` con el mismo nombre. Por ejemplo: `sonidos/Combate/fal_cerca_01.wav`.

## radio_comunicado_1.json
El texto de la radio: cada línea con su duración. Este archivo está solo en el proyecto, no en la carpeta del juego descargado.
