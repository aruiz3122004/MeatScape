# MeatScape — Lista de Tareas: Pulido Visual, Fluidez y Rendimiento (Pre-Fase 3)

> **Para el agente ejecutor:** Lee primero `docs/memory.md` y `docs/progress.md`. Ejecuta las tareas **en orden** (P0 → P1 → P2). Marca cada casilla `[x]` al terminar y verifica con el protocolo de la sección final antes de pasar a la siguiente.
>
> **Reglas que NO se pueden romper (de `memory.md`):**
> - GDScript **estrictamente tipado** (variables, parámetros, retornos, `@export`).
> - **Prohibido añadir luces nuevas** (`OmniLight3D` ≤ 7, `SpotLight3D` ≤ 7 incluida la linterna). Usa `emission` en materiales cuando haga falta "luz".
> - `MeatScapeHouse.tscn` solo se modifica vía MCP (`scene_open`, `node_set_property`, `scene_create_node`, `scene_delete_node`, `editor_save_scene`). Los `Prop_*.tscn` y `.gd` sí se editan en disco + `extensions_refresh`.
> - Renderer `gl_compatibility`: **no usar el nodo `Decal`** ni efectos exclusivos de Forward+ (SSAO, SSR, SDFGI, volumetric fog). Las manchas se hacen con `QuadMesh` + alpha.

---

## Diagnóstico (causas raíz encontradas)

| Problema visible | Causa en el código |
|---|---|
| Cadáveres planos, "de papel" | Son `QuadMesh` con sprite (`corpse_*.jpg`) y `BILLBOARD_FIXED_Y` en `ColdRoomController.gd`: giran siguiendo a la cámara, no tienen volumen ni sombra. El del congelador es un quad inclinado. El gancho está dibujado en la textura **y además** existe `Chain1..3` 3D → gancho duplicado. |
| Tirón (stutter) al cargar | `ColdRoomController.make_corpse_material()` recorre 384×384 píxeles con `get_pixel/set_pixel` en GDScript ×4 texturas en `_ready()` (≈590k operaciones) y crea `ImageTexture` sin compresión VRAM ni mipmaps. |
| Charcos de sangre "círculos de caricatura" | `CSGCylinder3D` de 16 lados, opacos, color plano con `emission` (brillan en la oscuridad). |
| Vista se "buguea" al esconderse | Ver detalle en T1: (1) el tween de `rotation:y` no usa el camino angular más corto (giros de hasta 360°); (2) el clamp de yaw falla cuando `look_out_yaw_deg = 180` (BasementLocker) porque `rotation.y` se envuelve a ±π y salta al límite; (3) al salir, el estado vuelve a `PLAYING` **antes** de terminar el tween, así que `_update_crouch()` y `move_and_slide()` pelean con el tween (temblor) y el jugador camina con colisión desactivada; (4) el mouse puede mover la cámara durante la transición; (5) el bob de cámara (`camera.position.y`) no se resetea. |
| Interior del armario gris/blanco plano | `InnerCavity` (CSG resta) de `Prop_Wardrobe.tscn` no tiene material → material por defecto. Las rejillas (louvers) son restas alineadas a ejes mientras las puertas están rotadas → ranuras deformes. |
| Bordes dentados / líneas blancas (tapa del congelador) | Sin anti-aliasing configurado en `project.godot`. |
| Lámpara colgante = cono blanco | `Prop_HangingLamp.tscn`: pantalla es un cono CSG sólido; la `SpotLight3D` de techo la sobreexpone. |
| Micro-temblor general al moverse | Física a 60 Hz sin interpolación en monitores >60 Hz; además `_update_crouch()` reescribe `capsule.height` cada frame físico (fuerza actualización del shape en el servidor de física). |

---

## P0 — Escondites fluidos (prioridad máxima)

### [ ] T1. Reescribir la transición de escondite en `scripts/player/Player.gd` y `scripts/world/HidingSpot.gd`
1. **Fade a negro en lugar de "deslizar" el cuerpo a través de las puertas:**
   - En `_setup_hiding_peek_overlay()` crear un `ColorRect` `TransitionFade` (pantalla completa, `Color(0,0,0,0)`, `mouse_filter = IGNORE`) en el `HUD`, encima de todo.
   - Entrar: fade a alpha `1.0` en `0.16s` → **teletransportar** (`global_position = hide_pos`, `rotation.y = _hiding_base_yaw`, `head.rotation.x = 0`, `head.position.y = hide_eye_y`, `camera.position = Vector3.ZERO`) → fade a `0.0` en `0.24s`.
   - Salir: fade in `0.14s` → teletransportar a `_hiding_exit_pos` con `head.position.y = standing_eye_y` → reactivar colisión → fade out `0.22s`.
   - Usar un solo `Tween` (`_hiding_tween`), matar el anterior si existe, y `set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)`.
2. **Bloqueo durante la transición:** nueva `var _hiding_transition: bool = false`. Mientras sea `true`, ignorar en `_unhandled_input` todo (mouse, `interact`, `exit_ui`, linterna) y en `_physics_process` no mover al jugador.
3. **Yaw/pitch del asomado sin saltos:** reemplazar el clamp actual por offsets relativos:
   ```gdscript
   var _peek_yaw: float = 0.0     # offset relativo a _hiding_base_yaw (rad)
   var _peek_pitch: float = 0.0
   # en input:
   _peek_yaw = clampf(_peek_yaw - motion.relative.x * mouse_sensitivity * 0.72, -deg_to_rad(yaw_limit), deg_to_rad(yaw_limit))
   _peek_pitch = clampf(_peek_pitch - motion.relative.y * mouse_sensitivity * 0.62, deg_to_rad(pitch_min), deg_to_rad(pitch_max))
   # en _process (suavizado):
   rotation.y = lerp_angle(rotation.y, _hiding_base_yaw + _peek_yaw, 1.0 - exp(-14.0 * delta))
   head.rotation.x = lerpf(head.rotation.x, _peek_pitch, 1.0 - exp(-14.0 * delta))
   ```
   Resetear `_peek_yaw = 0` y `_peek_pitch = 0` al entrar.
4. **Estado de juego al salir:** `HidingSpot.exit_hiding()` ya **no** llama `GameManager.set_game_state(PLAYING)`. Lo hace `Player` en el callback final del tween, después de: `collision_shape.disabled = false`, `_is_crouching = false`, `_current_height = standing_height`, `_current_eye_y = standing_eye_y`, `velocity = Vector3.ZERO`.
   - Si el `StandCheckRay` colisiona en el punto de salida, salir agachado (`_is_crouching = true`, `_current_eye_y = crouch_eye_y`).
   - Al entrar, `GameManager.set_game_state(HIDING)` puede quedarse en `HidingSpot.enter_hiding()` (el bloqueo lo hace `_hiding_transition`).
5. **Anti doble-pulsación:** en `HidingSpot.interact()` ignorar si el jugador está en transición (`player.get("_hiding_transition") == true`) — o exponer `func is_in_hiding_transition() -> bool` en `Player.gd`.
6. **Cámara dentro del escondite:** al entrar `camera.near = 0.03` (evita que rejillas/ropa se corten); al salir restaurar `0.08`.
7. **Linterna dentro del escondite:** si se enciende estando escondido, usar `light_energy = 1.1` (a 40 cm de la puerta 3.2 quema la imagen); restaurar `3.2` al salir.
8. **UX:** sustituir el mensaje de 3.5s "Escondido en..." por un hint fijo, pequeño y discreto abajo al centro mientras se está escondido: `[ESPACIO] Salir   [Clic Der] Linterna`. Ocultarlo al salir.

**Criterio de aceptación:** en los 5 escondites (`BasementLocker`, `CamRoomCloset`, `DuctRoomUnderBed`, `BathCabinetSpot`, `AtticCornerSpot`) entrar y salir 5 veces seguidas sin giros bruscos, sin saltos de cámara al mover el mouse hasta el límite (probar especialmente `BasementLocker`, yaw 180°), sin poder caminar durante la transición, sin atravesar paredes y sin quedar atascado al salir.

### [ ] T2. Corregir `scenes/world/props/Prop_Wardrobe.tscn`
1. Asignar `material = ExtResource("1_wood")` a `InnerCavity` (las caras interiores heredan el material de la forma que resta). Opcional: material de madera más oscuro (`albedo_color` ×0.6) para el interior.
2. Reestructurar puertas: cada puerta con su propio pivote de bisagra:
   `DoorHingeL (Node3D en x=-0.6, z=0.42)` → `DoorL (CSGCombiner3D)` → `Panel (CSGBox3D)` + `LouverL1..5 (CSGBox3D operation=SUBTRACTION, como hijos del mismo combiner)` + `KnobL`. Igual para la derecha (bisagra en x=+0.6). Así las ranuras quedan perfectamente alineadas con la puerta.
3. Script nuevo `scripts/world/WardrobeDoors.gd` (en la raíz del prop) con `func open_doors() -> void` y `func close_doors() -> void`: tween de `rotation:y` de las bisagras (abierto ≈ ±70°, cerrado = ángulos entreabiertos actuales ≈ 6°/9°) en `0.25s`.
4. `HidingSpot.gd`: nuevo `@export var linked_prop: NodePath`. Si el nodo tiene `open_doors/close_doors`, llamarlos sincronizados con el fade (abrir al iniciar, cerrar mientras la pantalla está en negro). Asignar `linked_prop` vía MCP en `MeatScapeHouse.tscn` a `BasementWardrobe`, `CamRoomWardrobe`, `BathWardrobe`.
5. Mover la ropa para no tapar la vista: `CoatL` a `x=-0.50, z=-0.22`, `CoatR` a `x=0.50, z=-0.20`.
6. Revisar `hide_offset` de los 3 armarios para que el ojo quede ≈ `0.28 m` detrás de las puertas (en espacio local del armario `z ≈ +0.14`) y a la altura de las rejillas (`hide_eye_y` entre 1.30 y 1.45, rejillas en y 1.24–1.56).

**Aceptación:** captura `runtime_screenshot` desde dentro de cada armario mostrando el exterior a través de las rejillas, interior en madera oscura, sin ropa ni bordes cortados en primer plano.

### [ ] T3. Revisar escondite bajo la cama (`Prop_Bed.tscn` + `DuctRoomUnderBed`)
- Con `hide_eye_y = 0.19` y la nueva `near = 0.03`, verificar que no se vea a través del suelo ni del somier. Si hay clipping, subir a `0.22` y ajustar `pitch_max` a `12°`.
- Confirmar que el faldón de colcha no tape más del 30% superior de la vista.

---

## P0 — Cadáveres realistas en 3D

### [ ] T4. Crear cuerpo 3D procedural reutilizable
**Archivos nuevos:** `scenes/world/props/Prop_Corpse.tscn` + `scripts/world/CorpseBuilder.gd` (`@tool`, `class_name CorpseBuilder`, `extends Node3D`).

1. **Texturas nuevas** (generar con el subagente de imágenes / Nano Banana, **tileables, sin fondo verde**, 1024×1024, guardar en `assets/textures/`):
   - `tex_dead_skin.jpg` — piel humana pálida gris-azulada con livideces violáceas y moretones sutiles.
   - `tex_cloth_denim_bloody.jpg` — mezclilla oscura sucia con manchas de sangre seca.
   - `tex_cloth_shirt_bloody.jpg` — tela de camisa clara (beige/gris) con sangre seca y suciedad.
   - `tex_plastic_wrap.png` — plástico de embalaje arrugado semi-transparente con manchas de sangre (canal alpha real).
   - `tex_hair_dark.jpg` — pelo oscuro, mechones, tileable.
   Importar todas con `mipmaps/generate=true` y compresión VRAM (por defecto 3D).
2. **Materiales** en `assets/materials/`: `mat_corpse_skin.tres` (textura piel, `roughness 0.72`, `rim_enabled = true`, `rim = 0.25`, `rim_tint = 0.4` para aspecto ceroso), `mat_corpse_denim.tres`, `mat_corpse_shirt.tres`, `mat_corpse_hair.tres`, `mat_plastic_wrap.tres` (`transparency = ALPHA`, `albedo_color.a ≈ 0.55`, `roughness 0.15`, `cull_mode = DISABLED`). Todos con `uv1_triplanar = true` para evitar costuras en las cápsulas.
3. **Geometría** (construida en `_ready()` de `CorpseBuilder.gd` con `MeshInstance3D` + `CapsuleMesh`/`SphereMesh`/`BoxMesh`, **no CSG**), proporciones de adulto ≈ 1.75 m:
   - Cabeza (`SphereMesh` escalada `0.92, 1.12, 1.0`, radio 0.11), cuello, torso (cápsula achatada `scale.z 0.62`), pelvis, 2 muslos + 2 pantorrillas (cápsulas, ligeramente separadas), 2 pies (box con bordes), 2 brazos (brazo + antebrazo) y manos (box aplanada).
   - `@export_enum("hanging", "lying") var pose: String = "hanging"`:
     - `hanging`: cuerpo **invertido**, tobillos juntos atados con soga (`CylinderMesh` toroidal o 3 cilindros finos con `mat_rope_dark.tres`), brazos colgando por debajo de la cabeza con ligera apertura (±8°), cabeza ligeramente girada. El origen del nodo = punto del gancho (arriba).
     - `lying`: cuerpo boca arriba, brazos a los lados, rodillas levemente flexionadas.
   - `@export var shirt_material: Material`, `@export var pants_material: Material`, `@export var wrapped: bool = false` (si `true`, envolver torso+cabeza con una cápsula ligeramente mayor con `mat_plastic_wrap`), `@export var body_scale: float = 1.0`, `@export var head_turn_deg: float = 0.0`.
   - Las 3 víctimas deben ser distintas (ropa, altura 0.95–1.05, una envuelta en plástico).
4. **Balanceo sutil** (solo `pose == "hanging"`): en `_process` rotar el nodo raíz `rotation.z = sin(t*0.55 + fase) * deg_to_rad(1.8)`, `rotation.x = sin(t*0.41 + fase) * deg_to_rad(1.2)`, `rotation.y = sin(t*0.23 + fase) * deg_to_rad(4.0)`. Añadir `VisibleOnScreenNotifier3D` y desactivar `set_process(false)` cuando no esté en pantalla.
5. **Gancho 3D real:** gancho de carnicero (`TorusMesh` parcial o 2 cilindros curvos + punta) con `mat_metal_rusted.tres`, colgando del riel con cadena corta.
6. **Sombras:** todas las `MeshInstance3D` con `cast_shadow = ON`.

### [ ] T5. Sustituir los sprites de la Cámara Fría (`Prop_ColdRoomProps.tscn` + `ColdRoomController.gd`)
- Eliminar `CorpseQuad1..3`, `QuadMesh_hanging` y `Chain1..3`.
- Instanciar 3 `Prop_Corpse` (`pose = "hanging"`) en x = -1.65 / 0 / 1.65, colgando del riel (`y ≈ 2.78`), con la parte más baja (manos) a ≈ 0.35–0.5 m del suelo.
- Mover cada `BloodDrip*` a la posición real de las manos/cabeza de su cadáver.
- En `ColdRoomController.gd`: borrar `_apply_corpse()`, `make_corpse_material()` y los `preload` de `corpse_1..3.jpg`.

### [ ] T6. Congelador móvil del patio (`Prop_MobileFreezer.tscn` + `MobileFreezer.gd`)
- Eliminar `CorpseQuad4` y la llamada a `make_corpse_material`; instanciar `Prop_Corpse` con `pose = "lying"`, `body_scale ≈ 0.92` (debe caber en el tubo interior de 1.7 × 0.8), `wrapped = true` pero **con la cara descubierta** (el monólogo "me parece haberlo visto antes" exige ver el rostro). Para la cara: recortar **offline** el rostro de `tv_wanted_4.jpg` a un PNG con alpha (`assets/textures/face_victim4.png`) y aplicarlo en un pequeño `QuadMesh` pegado al frente de la esfera de la cabeza (alpha scissor, sin billboard).
- Material de escarcha: duplicar `mat_corpse_skin` → `mat_corpse_frozen.tres` con `albedo` más azulado y `rim` blanco intenso (simula hielo).
- `IceBed`: quitar el azul celeste emisivo; usar blanco grisáceo `Color(0.82, 0.86, 0.9)`, `roughness 0.35`, `emission_energy_multiplier ≤ 0.15`.
- `InnerTub`: material de plástico blanco sucio (`albedo 0.78, 0.8, 0.8`, roughness 0.5) con emission muy baja (0.08) para que el interior no quede negro sin añadir luces.
- Al abrir la tapa por primera vez: `CPUParticles3D` de vaho frío (8–12 partículas, `QuadMesh` con gradiente blanco alpha 0.15, vida 2.5s, `one_shot = true`).
- `MobileFreezer.gd`: el monólogo solo debe sonar **la primera vez** que se abre (`if not _discovered`).
- Reemplazar `BloodPatch` por la mancha nueva de T7.

---

## P1 — Sangre y materiales realistas

### [ ] T7. Charcos y manchas de sangre con textura (todas las escenas)
1. Generar `assets/textures/tex_blood_pool.png` y `tex_blood_smear.png` con **alpha real** (forma irregular, bordes más oscuros y gruesos, salpicaduras satélite). Si la IA de imágenes entrega fondo sólido, convertir a alpha **offline** con un script Python (Pillow) guardado en `tools/` (carpeta con archivo `.gdignore`), nunca en runtime.
2. Crear `assets/materials/mat_blood_decal.tres`: `transparency = ALPHA`, `albedo_texture = tex_blood_pool.png`, `albedo_color = Color(0.22, 0.0, 0.0, 1)`, `roughness 0.12`, `metallic 0.0`, `specular 0.7`, **sin emission**, `render_priority = 1`.
3. Reemplazar `Puddle1..3`, `TablePuddle` (ColdRoom), `BloodPatch` (Freezer) y cualquier uso de `mat_blood_puddle.tres` (`Select-String` en todo el proyecto) por `MeshInstance3D` + `QuadMesh` horizontal (rotación X −90°), a `+0.004 m` sobre el suelo, con rotación Y aleatoria y escala no uniforme (p.ej. `1.3 × 0.9`) para que ninguna se vea circular. `cast_shadow = OFF`.
4. Mantener el crecimiento de 25s de `ColdRoomController.gd` (escala), pero aplicándolo a los nuevos quads.
5. Añadir 2–3 manchas de arrastre (`tex_blood_smear.png`) del riel hacia el desagüe (`FloorDrain`) y bajo la mesa.
6. Gotas (`SphereMesh_drop` / `StandardMaterial3D_wet_blood`): quitar `emission`, usar `CapsuleMesh` diminuta (radio 0.008, alto 0.03) para que parezcan gotas que caen, y `amount = 6` por cadáver.

### [ ] T8. Lámpara colgante (`Prop_HangingLamp.tscn`)
- Convertir la pantalla en un cono **hueco**: `CSGCombiner3D` con el cono actual + un cono interior un poco menor en `SUBTRACTION`, material interior claro.
- Reducir la emisión de `mat_bulb_glow.tres` para que no sea una mancha blanca plana (`emission_energy_multiplier` ≈ 2.0, color cálido `Color(1.0, 0.85, 0.6)`).

---

## P1 — Configuración de renderizado global (`project.godot`, vía `project_set_setting`)

### [ ] T9. Anti-aliasing, filtrado y sombras
- `rendering/anti_aliasing/quality/msaa_3d = 2` (4×). Si los FPS caen > 15% en la medición de T12, bajar a `1` (2×).
- `rendering/textures/default_filters/anisotropic_filtering_level = 3` (8×) → baldosas y pisos nítidos en ángulo rasante.
- `MoonLight`: `directional_shadow_max_distance = 35.0` y `shadow_blur = 1.5` (vía MCP).
- `Flashlight` (`Player.tscn`): `shadow_bias = 0.03`, `shadow_normal_bias = 1.2`, `shadow_blur = 1.5` para eliminar acné de sombras.
- Corregir las importaciones de `corpse_*.jpg` / `tv_wanted_*.jpg` que tengan `mipmaps/generate=false` solo si siguen usándose en 3D (el TV sí: activar mipmaps en `tv_wanted_*`).

### [ ] T10. Interpolación física para movimiento sin micro-temblores
- `physics/common/physics_interpolation = true`.
- En `Player.tscn`, `Head/Camera3D`: `top_level = true` y `physics_interpolation_mode = OFF`.
- En `Player.gd` añadir `_process(delta)`:
  ```gdscript
  var head_xf: Transform3D = head.get_global_transform_interpolated()
  camera.global_transform = Transform3D(head.global_transform.basis, head_xf.origin + Vector3(0.0, _bob_offset, 0.0))
  ```
  (La rotación usa el valor actual —sin latencia de mouse— y la posición el valor interpolado.) Mover el head-bob a una variable `_bob_offset: float` en lugar de escribir `camera.position.y`.
- Tras cualquier teletransporte (entrar/salir de escondite, cinemáticas) llamar `reset_physics_interpolation()` en el jugador.
- **Si aparece cualquier regresión** (cámara desfasada, linterna separada), revertir T10 completo y anotarlo en `progress.md`.

---

## P1 — Rendimiento y memoria

### [ ] T11. Limpiezas de CPU/memoria
1. Confirmar que **no queda ninguna** llamada a `make_corpse_material` ni recorrido de píxeles en runtime (`Select-String -Pattern "get_pixel|set_pixel"` en `scripts/`).
2. Mover `corpse_1..4.jpg` a `art_source/` (con `.gdignore`) para que no se importen ni exporten. Verificar que ningún `.tscn`/`.gd` los referencia.
3. `Player._update_crouch()`: solo escribir `capsule.height`, `collision_shape.position.y` y `head.position.y` si cambiaron más de `0.001` (evita actualizar el shape de física cada frame). Quitar las llamadas vacías a `_update_stance_label()` del bucle por frame.
4. `CPUParticles3D` de goteo: desactivar `emitting` si el jugador está a más de 12 m (comprobación cada 0.5s, no cada frame).
5. **Hornear CSG estático de los props** (Godot 4.4 `CSGShape3D.bake_static_mesh()` / `bake_collision_shape()`): `Prop_Bed`, cuerpo de `Prop_Wardrobe` (no las puertas animadas), `Prop_MobileFreezer/ChestCSG`, `PrepTable`, `Prop_HangingLamp`, `Prop_BedroomDresser`, `Prop_Bookshelf`, `Prop_DiningSet`, `Prop_KitchenUnit`. Guardar mallas como `.res` en `assets/meshes/` y reemplazar el CSG por `MeshInstance3D` (+ `StaticBody3D` con el shape horneado si tenía `use_collision`). **No** hornear todavía `GroundCSG`/`UpperCSG`/`AtticCSG` de la casa (pendiente hasta cerrar el diseño de niveles).

### [ ] T12. Overlay de diagnóstico (F3) y medición antes/después
- Nuevo `scripts/systems/DebugOverlay.gd` (CanvasLayer, se añade desde `Player._ready()` solo si `OS.is_debug_build()`), tecla `F3` (añadir acción `toggle_debug` en `GameManager._ensure_input_map()`): muestra FPS, `Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME`, `RENDER_TOTAL_OBJECTS_IN_FRAME`, `MEMORY_STATIC`, `RENDER_VIDEO_MEM_USED`.
- Registrar en `progress.md` una tabla **antes / después** con esos valores en: celda inicial del sótano, cámara fría, sala, patio (junto al congelador).

---

## P2 — Detalles de UX

### [ ] T13. Pequeños ajustes de experiencia
- `MessageLabel` (arriba) y `MonologueLabel` (abajo): si llega un mensaje nuevo mientras otro está visible, hacer fade-out/fade-in de 0.15s en lugar de reemplazar el texto de golpe.
- `PromptLabel`: bajar `offset_top` a `46` para que el prompt no tape el objeto que se mira (en la captura tapaba al cadáver del congelador).
- Fade-in de 0.6s desde negro al iniciar la escena (oculta la generación procedural de `HouseDetails.gd`).

---

## Protocolo de verificación (obligatorio después de CADA tarea)
1. `extensions_refresh` → `script_check` (0 errores, 0 warnings de tipado).
2. `game_start(scene_path="main", wait_for_runtime=true)`.
3. `debugger_get_log`: sin errores ni warnings nuevos.
4. `runtime_screenshot` de la zona tocada (cámara fría de frente y de lado, interior de cada armario, congelador abierto). Comparar con las capturas del usuario: cuerpos con volumen y sombra, sin giro al rodearlos, sangre irregular sin brillo emisivo.
5. Contar luces: `OmniLight3D` ≤ 7 y `SpotLight3D` ≤ 6 de techo (+1 linterna).
6. `game_stop`.
7. Al terminar todas las tareas: actualizar `docs/progress.md` (nueva sección "Pulido Visual y Fluidez v2") y `docs/memory.md` (nuevos archivos `Prop_Corpse`, `CorpseBuilder.gd`, `WardrobeDoors.gd`, `DebugOverlay.gd`, `mat_blood_decal.tres`, regla "no runtime pixel processing").
