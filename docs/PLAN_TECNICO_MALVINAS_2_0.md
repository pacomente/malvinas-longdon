# Malvinas 2.0 — auditoría y plan de renovación

Fecha: 26 de diciembre de 2026  
Motor confirmado: Godot 4.8 / GDScript / Forward+  
Rama de trabajo: `malvinas-2.0/auditoria-plan`

## 1. Criterios de trabajo

- La rama `main` se conserva intacta.
- Los cambios se hacen en commits pequeños y revisables.
- No se reemplaza una escena o sistema hasta inspeccionar sus dependencias.
- Cada etapa debe tener una prueba reproducible y un resultado registrado.
- No se declara una mejora como terminada hasta verificarla dentro de Godot.

## 2. Auditoría confirmada

### Proyecto y arranque
- `project.godot` declara Godot 4.8, renderizador Forward Plus y una escena inicial `res://escenas/inicio.tscn`.
- La pantalla inicial se construye en `escenas/inicio.tscn` y su lógica está en `scripts/inicio.gd`.
- El menú ya contiene accesos a la historia, capítulos, Longdon, entrenamiento, campo de tiro y salida.
- `inicio.gd` valida que la escena exista, evita dobles cargas y muestra mensajes de error/carga.

### Preferencias y rendimiento
- `scripts/opciones.gd` guarda actualmente la preferencia de balanceo de cámara en `user://opciones.cfg`.
- `scripts/rendimiento.gd` mide el rendimiento y reduce gradualmente la escala 3D cuando el promedio queda por debajo de su umbral.
- La configuración de ventana parte de un viewport de 1920×1080 y escalado de interfaz `canvas_items`.

### Contenido
- El README describe una aventura narrativa en primera persona, con prólogo histórico y escenas ambientadas en Monte Longdon.
- Hay escenas independientes para capítulos y pruebas; el campo de tiro y el entrenamiento no deben confundirse con el flujo narrativo.
- La documentación de diseño identifica contenido pendiente, entre ello voces, locución de radio y desarrollo completo de la historia.

## 3. Hallazgos y prioridades

### P0 — Experiencia de inicio
- Revisar jerarquía visual, legibilidad y navegación por teclado/joystick.
- Agrupar capítulos y pruebas para que el menú no parezca una lista de desarrollo.
- Añadir una pantalla de opciones clara y accesible.
- Comprobar que los mensajes de carga y error no queden fuera del área visible.

### P1 — Pantalla y accesibilidad
- Ofrecer modo ventana, ventana maximizada y pantalla completa.
- Ofrecer resoluciones compatibles con el monitor y conservar una opción segura de recuperación.
- Mantener la interfaz legible al cambiar relación de aspecto y tamaño de ventana.
- Centralizar preferencias persistentes sin sobrescribir valores durante la carga.
- Mantener el ajuste de balanceo de cámara y ampliar las opciones de accesibilidad.

### P2 — Presentación audiovisual
- Revisar mezcla, volumen general y niveles relativos de música, ambiente y diálogos.
- Incorporar subtítulos consistentes, tamaño legible y control de fondo/contraste.
- Revisar transiciones, fundidos y tiempos de carga.
- Mantener una dirección visual coherente entre menú, historia y escenas de prueba.

### P3 — Calidad y estabilidad
- Ejecutar las pruebas headless ya documentadas en README para cada escena.
- Registrar errores de carga, advertencias GDScript y recursos ausentes.
- Comparar rendimiento en la misma escena y resolución antes/después.
- Probar teclado, mouse y joystick, además de ventanas 16:9 y formatos alternativos.

## 4. Orden de implementación

1. Completar inventario de escenas, scripts, recursos y dependencias del menú.
2. Diseñar e implementar opciones de pantalla y accesibilidad con persistencia.
3. Reorganizar el menú sin eliminar accesos ni escenas existentes.
4. Revisar subtítulos, audio y transiciones.
5. Ejecutar pruebas automatizadas y pruebas visuales; documentar cualquier limitación.
6. Preparar una versión candidata en esta rama para revisión antes de integrar a `main`.

## 5. Condición de aceptación

Una etapa solo se considera aprobada cuando:
- el proyecto abre en Godot 4.8;
- no hay errores nuevos de parseo o referencias rotas;
- las escenas existentes siguen siendo accesibles;
- los ajustes sobreviven al reinicio;
- la interfaz sigue siendo utilizable con teclado y joystick;
- se registran resolución, escena y resultado de las pruebas.

## 6. Estado de verificación

Esta auditoría se basa en la inspección de los archivos del repositorio. No equivale a una ejecución local del proyecto: todavía no se certifican FPS, calidad visual, funcionamiento real de las escenas ni exportación de Windows. Esos resultados requieren ejecutar Godot y registrar las pruebas.
