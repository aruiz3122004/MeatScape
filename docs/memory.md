# MeatScape — Memoria Persistente del Proyecto (IA / Arquitectura)

> **Instrucción para cualquier agente de IA:** Lee siempre este archivo junto con `docs/progress.md` antes de proponer o ejecutar cambios en el proyecto.

## 1. Visión y Lore del Juego
- **Título:** MeatScape
- **Género:** Terror de supervivencia en primera persona (3D) + vigilancia estratégica CCTV (fusión *Granny* / *Slendrina* de DVloper + *Five Nights at Freddy's*).
- **Estética objetivo:** Low-poly oscuro y opresivo, materiales desgastados/sucios con texturas generadas (Nano Banana), iluminación tenue, niebla ambiental y linterna estrecha (`SpotLight3D`).
- **Premisa / Lore:** El jugador es empleado de una carnicería. Su jefe (en quien confía) lo invita a cenar, le droga el vino y despierta encerrado en un sótano de cemento crudo. Al explorar la casa descubre noticias `"WANTED"` de 4 personas desaparecidas y revela que el jefe almacena cadáveres para vender carne humana.
- **Objetivo final:** Escapar por la **Puerta Principal** desactivando 3 bloqueos lógicos:
  1. **Candado** → requiere `bolt_cutters` (Cortacadenas)
  2. **Cerradura de llave** → requiere `keys` (Llave Maestra)
  3. **Panel eléctrico** → requiere `fuse` (Fusible)

## 2. Reglas Técnicas Obligatorias (Godot 4.4)
- **Motor / Renderizador:** Godot 4.4 (`gl_compatibility` / OpenGL).
- **GDScript estrictamente tipado:** Todas las variables, parámetros, retornos, señales y `@export` deben llevar tipo explícito.
- **Escena principal activa:** `res://scenes/world/MeatScapeHouse.tscn` (configurada en `project.godot` → `application/run/main_scene`).
  - *Escenas obsoletas (no usar):* `House.tscn` y `HouseMain.tscn`.
- **Regla crítica de Godot MCP (pestañas abiertas):**
  - **NUNCA** edites `MeatScapeHouse.tscn` directamente en disco si está abierto en una pestaña del editor (Godot auto-guarda las pestañas abiertas antes de `game_start` y sobrescribe cambios en disco).
  - Usa siempre las herramientas MCP (`scene_open`, `node_set_property`, `scene_create_node`, `scene_delete_node`, `editor_save_scene`) para modificar `MeatScapeHouse.tscn`.
  - Los scripts `.gd` y sub-escenas `Prop_*.tscn` que no estén abiertas en pestañas sí pueden editarse en disco seguidos de `extensions_refresh`.
- **Regla de iluminación en `gl_compatibility` (límite de 8 luces por malla):**
  - OpenGL `gl_compatibility` admite **máximo 8 `OmniLight3D` y 8 `SpotLight3D` por malla** de forma independiente.
  - Como `GroundCSG`, `UpperCSG` y `AtticCSG` son `CSGCombiner3D` unificados, mantener el total global de **`OmniLight3D` ≤ 7** y de **`SpotLight3D` ≤ 7** (6 de techo + 1 linterna del jugador) para evitar parpadeos por light-culling.
- **Regla anti Z-Fighting en CSG:**
  - Las losas de piso (`GroundFloorMain`, `UpperFloor`, `AtticFloor`) van remetidas dentro de los muros exteriores (`22.0 × 18.0`), y los muros interiores se cortan a la cara inferior de la losa superior (`height = 3.32m`).
  - Las alfombras (`Prop_Rug.tscn`) usan `MeshInstance3D` sin solapamiento coplanar y se elevan `+0.035m` cuando van sobre pisos con baldosa (`BathFloorTile`).
- **Regla de escala en físicas / escaleras:**
  - Todas las instancias de `Prop_Staircase` deben mantener `scale = Vector3(1, 1, 1)` y construir la rampa mediante `StaircaseBuilder.gd` (`ConvexPolygonShape3D` + descanso superior `BoxShape3D`).
- **Regla de no procesamiento de píxeles en runtime:** No usar `get_pixel`/`set_pixel` ni `ImageTexture` procedural en `_ready()` para cadáveres o manchas; usar texturas importadas en `assets/textures/` y `mat_blood_decal.tres`.
- **Verificación obligatoria:** Al terminar cambios significativos, ejecutar `extensions_refresh`, `script_check` (0 errores), `game_start(scene_path="main", wait_for_runtime=true)`, revisar `debugger_get_log` y capturas `runtime_screenshot`, y cerrar con `game_stop`.

## 3. Controles Actuales (`InputMap`)
- `W / A / S / D` → Moverse
- `Shift` → Correr (emite ruido fuerte)
- `Ctrl / C` → Agacharse (altura `0.85m` para cruzar el ducto de ventilación)
- **`ESPACIO`** → Interactuar (puertas, escondites, TV, cámaras, congelador, notas, ítems, salir de escondite)
- **`Clic Derecho`** → Encender / apagar linterna (también usable dentro de escondites)
- `I` → Abrir/cerrar lista de inventario (checklist con tachado)
- `N` → Abrir/cerrar cuaderno de notas y pistas
- `A / D` o `Flecha Izq / Der` → Cambiar cámara en modo CCTV
- `Esc / Tab` → Cerrar interfaz / salir de escondite o monitor

## 4. Estructura de Carpetas y Mapa de Sistemas
- `res://scenes/world/MeatScapeHouse.tscn` — Casa principal de 4 niveles (Sótano, Planta Baja + Patio, Planta Alta, Ático).
- `res://scripts/autoload/GameManager.gd` — Estado global (`PLAYING`, `HIDING`, `VIEWING_CAMERAS`, `CAUGHT`, `ESCAPED`), reloj in-game (`22:00` inicio), nivel de alerta (`CALM`, `SUSPICIOUS`, `INSISTENT_SEARCH`), `emit_noise()`, inventario, notas, bloqueos de puerta principal y señal `monologue_requested`.
- `res://scenes/player/Player.tscn` + `res://scripts/player/Player.gd` — Controlador FPS, agachado suave, linterna, `InteractRay` (2.5m), HUD minimalista sin cajas invasivas, overlays `[I]`/`[N]`, subtítulos de monólogo (`MonologueLabel`) y viñeta radial sutil en escondites.
- `res://scripts/world/HouseDetails.gd` — Generación procedural de marcos y 7 puertas interactivas (`Prop_RoomDoor`), 5 relojes extra, muebles con holgura verificada para giros de puerta, congelador móvil del patio y notas de lore.
- `res://scenes/world/VentDuct.tscn` + `VentDuctBuilder.gd` — Ducto de ventilación transitable únicamente agachado, pegado detrás del muro norte (`(-6.5, 3.6, -9.15)` → `(8.6, 0.0, -9.15)`).
- `res://scenes/systems/` — `CameraSystem.tscn`, `SecurityCamera.tscn` (9 cámaras `CAM-01`..`CAM-09` con detección activa de línea de visión), `DayNightCycle.tscn`.
- `res://scenes/world/props/` — `Prop_Staircase`, `Prop_RoomDoor`, `Prop_WallClock`, `Prop_CRT_TV` (`TVController.gd`), `Prop_ColdRoomProps` (`ColdRoomController.gd`), `Prop_MobileFreezer` (`MobileFreezer.gd`), `Prop_Wardrobe` (hueco 3D real con puertas entreabiertas y rejillas louver), `Prop_Bed` (hueco inferior 3D real con patas y faldón de colcha), `Prop_Rug`, etc.
- `res://assets/textures/` — Texturas generadas con Nano Banana (concreto, madera, papel tapiz, baldosa, metal oxidado, reloj, lona ensangrentada, `tv_wanted_1..4.jpg`, `corpse_1..4.jpg`).

## 5. Distribución de los 4 Desaparecidos ("WANTED")
El televisor CRT de la Sala muestra en bucle los 4 rostros `"WANTED"` (`tv_wanted_1..4.jpg`) al encenderse:
1. **Víctima #1 (`corpse_1.jpg`)** — Colgada en el riel de la Cámara Fría secreta (Sótano).
2. **Víctima #2 (`corpse_2.jpg`)** — Colgada en el riel de la Cámara Fría secreta (Sótano).
3. **Víctima #3 (`corpse_3.jpg`)** — Colgada en el riel de la Cámara Fría secreta (Sótano).
4. **Víctima #4 (`corpse_4.jpg`)** — Dentro del **Congelador Móvil con ruedas del Patio** (`Prop_MobileFreezer`). Al abrirlo con `ESPACIO`, se revela el cuerpo y el protagonista dice: *"Cielos... me parece haberlo visto antes..."*.
