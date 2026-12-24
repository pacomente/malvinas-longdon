# Probar la radio, paso a paso

Pensada para Windows. Los nombres de menú están en inglés, como en el editor sin traducir.
Este código todavía no se compiló: si algo falla, copiá el error y pasámelo.

## 1. Lo que tenés que tener instalado
- Unreal Engine 5 (pensado para 5.4 o más nuevo), desde Epic Games Launcher.
- Visual Studio 2022 con la carga de trabajo **Desarrollo de juegos con C++**. Unreal lo usa para compilar.
- [GitHub Desktop](https://desktop.github.com), para bajar el proyecto.

## 2. Bajar el proyecto
1. En GitHub Desktop: **File > Clone repository** y elegí `malvinas-longdon`. Usá una carpeta corta y sin acentos, por ejemplo `C:\Juegos\malvinas-longdon`.
2. Arriba, en **Current branch**, elegí `claude/project-thread-tk8rif`.

## 3. Compilar y abrir
1. En la carpeta, clic derecho en `MalvinasLongdon.uproject` > **Switch Unreal Engine version...** y elegí la que tenés instalada. En Windows 11 puede estar dentro de **Mostrar más opciones**.
2. Doble clic en `MalvinasLongdon.uproject`.
3. Va a decir que faltan módulos y preguntar si los compila. Poné **Yes**. La primera vez tarda.

Si dice que no se pudo compilar:
1. Clic derecho en el `.uproject` > **Generate Visual Studio project files**.
2. Abrí el archivo de solución `MalvinasLongdon` (`.sln` o `.slnx`).
3. Arriba elegí **Development Editor** y **Win64**.
4. En el **Explorador de soluciones**, clic derecho en el proyecto **MalvinasLongdon** > **Compilar**.
5. Abrí la ventana **Salida**, copiá desde el primer renglón que diga `error` y pasámelo.

## 4. Crear el mapa de prueba
1. **File > New Level**, elegí **Basic** y **Create**.
2. En el panel **Outliner** (arriba a la derecha) fijate si hay un **Player Start**. Si no hay, agregalo con el botón **+** de la barra de arriba (**Quickly add to the project**) > **Basic > Player Start** y dejalo sobre el piso.
3. **File > Save Current Level As...**, creá la carpeta `Mapas` y guardalo como `Prueba`.

## 5. Poner la radio
1. Abrí el **Content Drawer** (Ctrl + Espacio).
2. Si no ves **C++ Classes**, tocá **Settings** (arriba a la derecha del cajón) y activá **Show C++ Classes**.
3. Entrá en **C++ Classes > MalvinasLongdon** y arrastrá **MalvinasRadio** al mapa, cerca del Player Start. Es un cubo achatado: hace de radio hasta que tengamos un modelo.
4. Subila a la altura de los ojos: con la radio elegida, en **Details > Location**, poné **Z** en `120`.

## 6. Probar
1. Apretá **Play** (Alt + P) y hacé clic en la ventana del juego.
2. Caminá con **WASD** y mirá con el mouse.
3. Acercate a menos de 2,5 metros y apuntá el punto blanco a la radio.

Tendría que pasar esto:
- Aparece **[E] Encender la radio**.
- Con **E** se prende una luz naranja arriba del cubo y salen dos subtítulos de prueba, de 4 segundos cada uno.
- El cartel cambia a **[E] Apagar la radio**. Con **E** de nuevo se apagan la luz y los subtítulos.

Para sacar una captura, con el juego en marcha apretá **Windows + Shift + S** y marcá la ventana del juego.

Para salir, **Esc**.

## 7. Cambiar textos y sonido
- **Textos**: elegí la radio en el mapa. En **Details > Radio > Lines** cambiás cada texto y su duración, y con **+** agregás más.
- **Sonido**: arrastrá un archivo `.wav` al Content Drawer. Después, en la radio, elegí el componente **Audio** y ponelo en **Sound**. Sin sonido la radio funciona igual, muda.
