# Probar la radio y la cocina, paso a paso

Pensada para Windows. Los nombres de menú están en inglés, como en el editor sin traducir.
Este código todavía no se compiló: si algo falla, copiá el error y pasámelo.

## 1. Lo que tenés que tener instalado
- **Unreal Engine 5.9**: Epic Games Launcher > **Unreal Engine > Biblioteca** > **+** junto a "Versiones del motor". Ocupa muchos GB.
- **Visual Studio 2026** (la edición Community es gratis), que Unreal usa para compilar. En el instalador marcá **Desarrollo de juegos con C++**. Si ya tenés Visual Studio 2022, sirve desde la 17.14.
- [GitHub Desktop](https://desktop.github.com), para bajar el proyecto.

## 2. Bajar el proyecto
1. En GitHub Desktop: **File > Clone repository** y elegí `malvinas-longdon`. Usá una carpeta corta y sin acentos, por ejemplo `C:\Juegos\malvinas-longdon`.
2. Arriba, en **Current branch**, elegí `claude/project-thread-tk8rif`.

## 3. Compilar y abrir
1. En la carpeta, doble clic en `MalvinasLongdon.uproject`.
2. Va a decir que faltan módulos y preguntar si los compila. Poné **Yes**. La primera vez tarda.

Si dice que no se pudo compilar:
1. Clic derecho en el `.uproject` > **Generate Visual Studio project files**.
2. Abrí el archivo de solución `MalvinasLongdon` (`.sln` o `.slnx`).
3. Arriba elegí **Development Editor** y **Win64**.
4. En el **Explorador de soluciones**, clic derecho en el proyecto **MalvinasLongdon** > **Compilar**.
5. Abrí la ventana **Salida**, copiá desde el primer renglón que diga `error` y pasámelo.

## 4. Crear el mapa de la cocina
1. **File > New Level**, elegí **Empty Level** y **Create**. Se ve todo negro: está bien.
2. **File > Save Current Level As...**, creá la carpeta `Mapas` y guardalo como `Cocina`.
3. Abrí el **Content Drawer** (Ctrl + Espacio). Si no ves **C++ Classes**, tocá **Settings** (arriba a la derecha del cajón) y activá **Show C++ Classes**.
4. Entrá en **C++ Classes > MalvinasLongdon** y arrastrá **MalvinasKitchen** al mapa.
5. Con la cocina elegida, en **Details > Location** poné **X** `0`, **Y** `0`, **Z** `0`.

## 5. Poner al jugador y la radio
1. Con el botón de agregar de la barra de arriba (el cubo con un **+**) elegí **Basic > Player Start**. En **Location** poné **X** `-150`, **Y** `0`, **Z** `100`.
2. Del Content Drawer arrastrá **MalvinasRadio** al mapa. En **Location** poné **X** `65`, **Y** `-10`, **Z** `88`. Queda apoyada en la mesa.
3. Guardá con **Ctrl + S**.

## 6. Probar
1. Apretá **Play** (Alt + P) y hacé clic en la ventana del juego.
2. Caminá con **WASD** y mirá con el mouse.
3. Acercate a menos de 2,5 metros y apuntá el punto blanco a la radio.

Tendría que pasar esto:
- Arrancás de espaldas a la puerta de una cocina oscura, con una lámpara cálida sobre la mesa y luz azul por la persiana.
- Aparece **[E] Encender la radio**.
- Con **E** se prende una luz naranja arriba del cubo y salen dos subtítulos de prueba, de 4 segundos cada uno.
- El cartel cambia a **[E] Apagar la radio**. Con **E** de nuevo se apagan la luz y los subtítulos.

Para sacar una captura, con el juego en marcha apretá **Windows + Shift + S** y marcá la ventana del juego.

Para salir, **Esc**.

## 7. Cambiar textos y sonido
- **Textos**: elegí la radio en el mapa. En **Details > Radio > Lines** cambiás cada texto y su duración, y con **+** agregás más.
- **Sonido**: arrastrá un archivo `.wav` al Content Drawer. Después, en la radio, elegí el componente **Audio** y ponelo en **Sound**. Sin sonido la radio funciona igual, muda.

## 8. Si la cocina se ve muy oscura o muy clara
Las luces están calculadas, no probadas. Elegí la cocina en el mapa y, en **Details**, tocá uno de sus componentes:
- **LampLight**: la lámpara. Subí o bajá **Intensity**.
- **DawnLight**: la luz azul de afuera. También con **Intensity**.
- **Exposure**: todo junto. En **Exposure > Min EV100** y **Max EV100** poné el mismo número en los dos: más bajo es más claro.

Pasame los números que te gusten y los dejo fijos en el código.
