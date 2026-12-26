# Malvinas 2.0 — Auditoría inicial y plan técnico

**Estado:** auditoría estática inicial; no es una certificación de ejecución.
**Motor objetivo:** Godot 4.8 / Forward+
**Rama de trabajo:** `malvinas-2.0/auditoria-plan`
**Base auditada:** `a6628e9748dce1ae234a93963eb87912ec3ad2a0`
**Alcance aprobado:** renovación integral, con cambios pequeños, verificables y reversibles.

## 1. Reglas de trabajo

1. No modificar `main` directamente. Todo cambio va en esta rama y mediante commits pequeños.
2. Antes de tocar un sistema, registrar archivos, dependencias y escenas que lo usan.
3. No reemplazar assets ni cambiar formatos en lote sin una prueba comparativa.
4. Cada etapa debe incluir: objetivo, archivos afectados, prueba reproducible, resultado y criterio de aceptación.
5. No afirmar que algo está arreglado hasta abrir el proyecto en Godot 4.8, ejecutar las escenas afectadas y revisar la salida de errores.
6. Mantener una copia de referencia y comparar capturas, audio y rendimiento antes/después.
7. Priorizar inmersión, claridad narrativa, accesibilidad y rendimiento; evitar efectos que oculten problemas de base.

## 2. Inventario confirmado

El árbol de la rama base contiene **1.637 archivos**. El proyecto declara Godot **4.8**, renderizador **Forward+**, resolución de referencia 1920×1080 y escena inicial `res://escenas/inicio.tscn`.

Sistemas centrales identificados:
- `scripts/jugador.gd` y `escenas/jugador.tscn`: controlador en primera persona, cámara, movimiento, interacción y pasos.
- `scripts/personaje.gd`: animación de personajes mediante `AnimationPlayer`, seguimiento de mirada y desplazamiento guionado.
- `scripts/sonidos.gd`, `scripts/tabla_sonidos.gd`, `datos/sonidos.csv`: reproducción, tabla de audio, canales y sonidos espaciales.
- `scripts/efectos_tiro.gd`, `scripts/sala_de_sonidos.gd`: efectos audiovisuales y escena de prueba de audio.
- `scripts/capitulo.gd` y scripts/escenas de capítulo: lógica narrativa compartida y específica.
- `docs/DISENO.md`, `docs/VOCES.md`, `docs/CREDITOS.md`: diseño, voces y atribuciones/licencias.

## 3. Hallazgos estáticos y riesgos

### A. Movimiento y cámara
- El controlador está explícitamente diseñado para el protagonista de 13 años: altura de ojos exportada de 1,43 m y velocidades bajas orientadas a exploración narrativa.
- La cámara usa balanceo procedural pequeño; esto no sustituye animación corporal, interacción física ni una puesta en escena completa.
- Los pasos se disparan por distancia recorrida y toman el recurso del nodo `Piso`. Hay que comprobar sincronía, selección de superficie y transición entre caminar, correr y detenerse.
- **Riesgo:** no sabemos todavía si las sensaciones descritas como “animación mala” provienen del movimiento, del rig, de clips, de retargeting, de cámara o de una combinación. Hace falta inspección visual de los modelos y sus animaciones.

### B. Personajes y animación
- `Personaje` reproduce clips por nombre mediante `AnimationPlayer`; el desplazamiento guionado escala el clip y mueve el nodo con Tween.
- Se identificaron riesgos de referencias asumidas (`AnimationPlayer`/`Skeleton3D` en índice cero), nombres de clip inválidos y órdenes de movimiento superpuestas.
- **Cambio aplicado en esta rama:** se valida la existencia del reproductor y del esqueleto, se advierten clips ausentes, se rechazan escalas no positivas y se cancela el Tween anterior antes de iniciar otro movimiento. La espera del movimiento también comprueba si el Tween sigue vigente.
- **Pendiente:** esto endurece el código, pero no demuestra que los rigs, ciclos, root motion o sincronía de pies estén visualmente bien. Hace falta validar cada modelo y clip en Godot.

### C. Audio
- Existe una arquitectura central con canales, variaciones, atenuación espacial, bucles y una tabla CSV.
- El sistema también programa eventos con temporizadores y aplica un tratamiento global de audición.
- **Riesgo:** el diseño de audio por sí solo no garantiza mezcla correcta. Debemos revisar buses y efectos, archivos reales, niveles percibidos, loops, prioridad, transiciones, perspectiva del oyente y sincronización con eventos visuales.
- `docs/CREDITOS.md` señala que algunos recursos de OpenGameArt todavía requieren completar autores. La revisión de licencias debe preceder a una distribución pública.

### D. Render y presentación
- Forward+ está habilitado, pero esto no acredita calidad visual ni rendimiento.
- **Pendiente de inspección en ejecución:** iluminación, exposición, niebla, sombras, materiales, vegetación, densidad de escena, LOD, escalado y consistencia entre capítulos.

### E. Integridad y compatibilidad
- El proyecto incluye herramientas y recursos generados. Antes de cambiar assets o importaciones hay que verificar dependencias, rutas, UID, configuración de importación y tamaño de los paquetes.
- La auditoría actual no ejecutó Godot, no importó recursos y no midió FPS, memoria ni errores de runtime. Todo resultado de esas pruebas queda **pendiente**.

## 4. Arquitectura objetivo

- **Jugador:** separar locomoción, cámara, interacción y feedback audiovisual; mantener controles accesibles y parámetros por contexto narrativo.
- **Animación:** definir una convención de rigs y nombres; centralizar estados/transiciones; usar mezcla y sincronización con movimiento real; validar cada personaje con una escena de prueba.
- **Personajes:** separar desplazamiento, orientación, mirada, gestos y diálogo; evitar que un Tween genérico sea el único mecanismo de locomoción.
- **Audio:** mantener fuentes y datos separados del código; establecer buses y prioridades; usar mezclas por contexto; sincronizar eventos a señales/animaciones y documentar cada asset/licencia.
- **Presentación:** crear una escena de benchmark y una escena visual de referencia para comparar iluminación, materiales, cámara y rendimiento.
- **Combate histórico:** tratarlo como puesta en escena narrativa y experiencia audiovisual; priorizar legibilidad, ritmo, seguridad del jugador y coherencia histórica, sin convertir la documentación en instrucciones operativas de armas reales.

## 5. Plan por fases y entregables

### Fase 0 — Reproducibilidad y línea base
**Entregables:** versión exacta del editor, importación limpia, ejecución de escena inicial, lista de errores/advertencias, escenas críticas identificadas, capturas de referencia y métricas de rendimiento.
**Aceptación:** el proyecto abre y ejecuta en Godot 4.8; los fallos quedan clasificados y reproducibles.

### Fase 1 — Auditoría de animación
**Entregables:** catálogo de rigs y clips; tabla de personajes/escenas; evaluación de loops, transiciones, retargeting, root motion y sincronía de pies; escena de prueba.
**Aceptación:** locomoción sin deslizamiento evidente, transiciones suaves y comportamiento repetible en una escena aislada.

### Fase 2 — Renovación del jugador y cámara
**Entregables:** especificación de movimiento por contexto, cámara configurable, feedback de movimiento, pasos vinculados a superficie y pruebas de accesibilidad.
**Aceptación:** respuesta consistente a teclado y mando; sin vibración no deseada, cortes ni pasos fuera de sincronía.

### Fase 3 — Renovación de audio
**Entregables:** mapa de buses, inventario de archivos y licencias, hoja de mezcla por escena, pruebas de espacialización y sincronización.
**Aceptación:** diálogos inteligibles, ambientes continuos sin cortes, eventos sincronizados y niveles consistentes en auriculares y parlantes.

### Fase 4 — Renovación visual
**Entregables:** escena benchmark, guía de materiales, configuración de iluminación/exposición, atmósfera por capítulo y perfil de rendimiento.
**Aceptación:** identidad visual consistente y mejora medible sin degradar la tasa de cuadros objetivo.

### Fase 5 — Secuencias de acción y narrativa
**Entregables:** secuencias bloqueadas, cámaras y cortes revisados, reacciones de personajes, audio/animación sincronizados y pruebas de continuidad.
**Aceptación:** el jugador entiende qué ocurre, dónde debe mirar y qué cambió en la escena; no hay eventos audiovisuales desfasados.

### Fase 6 — Optimización y release candidate
**Entregables:** perfil de CPU/GPU/memoria, revisión de LOD/oclusiones/recursos, pruebas de Windows, checklist de licencias y empaquetado.
**Aceptación:** build reproducible, sin errores bloqueantes conocidos y con presupuesto de rendimiento documentado.

## 6. Primer lote de trabajo — solo diagnóstico

1. Confirmar versión del editor y resultado de importación limpia.
2. Abrir `escenas/inicio.tscn` y recorrer una escena representativa de personaje y una escena de acción.
3. Inspeccionar modelos, esqueletos y clips reales; generar catálogo de animaciones.
4. Ejecutar `escenas/sala_de_sonidos.tscn` y documentar cada problema audible con marca de tiempo, escena y dispositivo.
5. Crear benchmark visual reproducible y registrar resolución, renderer, FPS y memoria.
6. No cambiar todavía el controlador, los rigs, los buses ni los recursos de audio hasta cerrar este diagnóstico.

## 7. Registro de cambios

| Fecha | Rama | Cambio | Validación |
|---|---|---|---|
| 2026-12-26 | `malvinas-2.0/auditoria-plan` | Se agrega auditoría y hoja de ruta. | Documento creado; no requiere runtime |
| 2026-12-26 | `malvinas-2.0/auditoria-plan` | Se endurece `scripts/personaje.gd`: validación de nodos/clips, cancelación de movimientos anteriores y protección de esperas asíncronas. | Revisión estática; pendiente de Godot 4.8 |
| 2026-12-26 | `malvinas-2.0/auditoria-plan` | Se valida la presencia y tipo de `Skeleton3D` y `AnimationPlayer` en `scripts/soldado.gd`, además del nodo raíz de animación. | Revisión estática; pendiente de Godot 4.8 |
| 2026-12-26 | `malvinas-2.0/auditoria-plan` | Se protege el setter de sordera en `scripts/sonidos.gd`: rango limitado, bus/efecto comprobados y filtro validado antes de modificarlo. | Revisión estática; pendiente de prueba de audio |
| 2026-12-26 | `malvinas-2.0/auditoria-plan` | Se valida que exista el hueso `head` antes de crear el modificador de mirada en `scripts/cuello.gd`; si falta, se omite ese efecto con advertencia. | Revisión estática; pendiente de validar rigs en Godot 4.8 |
| 2026-12-26 | `malvinas-2.0/auditoria-plan` | En `scripts/jugador.gd`, los pasos y el ritmo de marcha dejan de avanzar durante el tiempo en el aire; al aterrizar retoman desde el último apoyo. | Revisión estática; pendiente de probar saltos, caídas y escaleras en Godot 4.8 |

## 8. Próximo paso necesario

Para continuar con la auditoría de ejecución se necesita abrir el proyecto con Godot 4.8 en Windows y compartir el registro de importación/ejecución, más capturas o un video breve de las escenas donde se perciben los problemas. Esta etapa documental no sustituye esa validación.

## Auditoría visual y de rendimiento: Monte Longdon

### Configuración observada

La escena `escenas/longdon.tscn` usa un `WorldEnvironment` con cielo panorámico y estos efectos activos:

- SSAO: radio 0.7 e intensidad 2.6.
- Glow: intensidad 0.55 y bloom 0.04.
- Niebla convencional: densidad 0.004.
- Niebla volumétrica: densidad 0.022, longitud 90 y detalle 1.6.
- Tonemapping con exposición 1.3 y saturación 0.58.

La escena también genera geometría de colisión para superficies del terreno, usa navegación para los personajes y crea cuerpos físicos para objetos sueltos. Son áreas a perfilar; su coste real depende del hardware, la resolución y la cantidad de objetos visibles.

### Evaluación del escalado dinámico

`scripts/rendimiento.gd` ya intenta sostener 57 FPS: después de la carga inicial mide ventanas de dos segundos y reduce la escala 3D en pasos de 0.1, hasta 0.5, usando FSR. La interfaz 2D permanece en la resolución de ventana.

No se debe presentar esto como una medición de rendimiento ni como garantía de 60 FPS. Tampoco se debe bajar la calidad visual de forma global sin comparar capturas y rendimiento.

### Plan de pruebas visuales

1. Capturar la misma vista de Longdon con la configuración actual y con escalas 3D de 1.0, 0.8, 0.6 y 0.5.
2. Comparar lectura del terreno, siluetas, humo, bengalas, visibilidad a distancia y legibilidad de la interfaz.
3. Medir FPS y tiempos de cuadro en una escena quieta y durante la secuencia con más actividad.
4. Probar por separado SSAO, glow y niebla volumétrica; no desactivar varios efectos a la vez porque impediría identificar qué mejora el rendimiento.
5. Mantener los valores actuales como referencia hasta disponer de mediciones reproducibles.

### Estado

Auditoría estática de configuración completada. No se ejecutó Godot 4.8 ni se midieron FPS, tiempos de cuadro o calidad en hardware real. No se cambió la iluminación ni la niebla de la escena para evitar degradar la dirección artística sin evidencia.


## Menú inicial: carga de capítulos

Se reforzó `scripts/inicio.gd` para que:

- Ignore dobles pulsaciones mientras ya se está intentando cambiar de escena.
- Compruebe que la ruta seleccionada exista como recurso `PackedScene`.
- Compruebe el código devuelto por `change_scene_to_file()`.
- Reactive los botones y muestre un mensaje si la carga falla, en lugar de dejar el menú bloqueado.
- Centralice el bloqueo/desbloqueo de botones en una única función.

Se verificó estáticamente que las trece rutas configuradas por el menú existen en el árbol del repositorio. Esto no valida que todas sus dependencias se importen o instancien correctamente en Godot.

