# MeatScape — Registro de Progreso y Hoja de Ruta

**Última actualización:** 2026-12-22  
**Escena principal activa:** `res://scenes/world/MeatScapeHouse.tscn`  
**Estado general:** **Fases 1 y 2 completadas + Pulido visual, escondites 3D, lore y estabilidad listos para validar antes de iniciar Fase 3.**

---

## ✅ Fase 1 — Infraestructura, Jugador FPS y Casa de 4 Niveles (COMPLETADA)
- [x] Arquitectura de carpetas (`scenes/`, `scripts/`, `assets/materials/`, `assets/textures/`, `docs/`).
- [x] `GameManager.gd` como autoload con estados de juego, reloj in-game, alertas, `emit_noise()`, inventario, notas y bloqueos de Puerta Principal.
- [x] `InputMap` remapeado: `ESPACIO` interactuar, `Clic Derecho` linterna, `I` inventario, `N` notas, `Ctrl/C` agacharse, `Shift` correr.
- [x] `Player.tscn` / `Player.gd` con movimiento FPS fluido, agachado suave (`0.85m`), `StandCheckRay`, `SpotLight3D` y `InteractRay` (`2.5m`).
- [x] Casa de 4 niveles interconectados:
  - Nivel -1: Sótano (celda inicial con puerta de seguro, pasillo, cámara fría secreta oculta tras estantería deslizante).
  - Nivel 0: Planta Baja (cocina, comedor, sala con TV, vestíbulo con Puerta Principal de 3 bloqueos, estudio del jefe, lavandería y patio cerrado con persiana enrollable).
  - Nivel 1: Planta Alta (cuarto de cámaras, habitación del ducto, galería y baño).
  - Nivel 2: Ático con PC antiguo conectado al sistema de cámaras.
- [x] Escaleras reparadas mediante `StaircaseBuilder.gd` (`ConvexPolygonShape3D` exacto + descanso superior `BoxShape3D`, escala uniforme `(1, 1, 1)`).
- [x] Ducto de ventilación real (`VentDuct.tscn`) pegado al muro norte, transitable solo agachado.

## ✅ Fase 2 — Cámaras CCTV, Reloj Día/Noche, Escondites y Pulido (COMPLETADA)
- [x] 9 cámaras de seguridad (`CAM-01`..`CAM-09`) con puntería real (`use_look_target`) y detección de línea de visión del jugador (`2.5s` → `BUSQUEDA INSISTENTE`).
- [x] Monitor CCTV (`SubViewport`) accesible desde el Cuarto de Cámaras (Piso 2) y el PC del Ático.
- [x] Ciclo Día/Noche (`DayNightCycle.gd`) conectado a `MoonLight` y `WorldEnvironment`.
- [x] 6 relojes de pared en vivo (`Prop_WallClock`) distribuidos por la casa.
- [x] 7 puertas de madera interactivas (`Prop_RoomDoor`) colocadas en todos los marcos de habitaciones.
- [x] Texturas realistas generadas con Nano Banana + 4 retratos `"WANTED"` y 4 sprites de cadáveres con chroma-key `#00FF00`.
- [x] Televisor CRT (`Prop_CRT_TV`) inicia apagado real, animación de encendido CRT y carrusel de los 4 rostros `"WANTED"`.
- [x] Cámara fría secreta con 3 cadáveres colgando, goteo de sangre (`CPUParticles3D`) y charcos que crecen y se detienen a los `25s`.
- [x] HUD minimalista limpio (sin barra superior de reloj/alerta ni panel inferior de estado); solo `[I] Inventario   [N] Notas` discreto arriba a la derecha + lienzos `[I]` (checklist tachado) y `[N]` (cuaderno de pistas).

## 🔧 Pulido Reciente Pre-Fase 3 (APLICADO)
- [x] **Corrección de colisión puerta/isla de cocina (`HouseDetails.gd`):** Isla movida contra la pared oeste de la cocina (`-10.35, 0, -4.8`), tocador de cocina movido al muro norte (`-4.2, 0, -8.45`), vestíbulo y caja cerca de la puerta del patio despejados.
- [x] **Eliminación de parpadeo del mapa (8-light limit + Z-fighting):**
  - Presupuesto de luces ajustado en `MeatScapeHouse.tscn`: **7 `OmniLight3D`** y **6 `SpotLight3D` de techo** (+ 1 linterna = 7 ≤ 8 por malla en `gl_compatibility`).
  - Losas de piso (`GroundFloorMain`, `UpperFloor`, `AtticFloor`) remetidas y alturas de muros interiores ajustadas para eliminar caras coplanares.
  - `Prop_Rug.tscn` reescrito con `MeshInstance3D` no solapados y alfombra del baño elevada a `y = 3.635`.
- [x] **Escondites con vista 3D real:**
  - `Prop_Wardrobe.tscn` reconstruido **hueco por dentro** con ropa colgando, dos puertas de madera ligeramente entreabiertas y rejillas horizontales louver reales (`CSG` resta) para asomarse por la rendija 3D.
  - `Prop_Bed.tscn` reconstruido con 4 patas, somier elevado (`0.44m` libres debajo), listones y faldón de colcha colgante en 3D.
  - `Player.gd` reemplaza las barras negras 2D falsas por una viñeta radial sutil, con ángulos de visión naturales y soporte de linterna dentro del escondite.
- [x] **Congelador móvil en el patio con el 4to desaparecido + monólogo:**
  - `Prop_MobileFreezer.tscn` + `MobileFreezer.gd` (ruedas, manija de empuje, tapa abatible animada, hielo y `corpse_4.jpg`).
  - Al abrirlo con `ESPACIO`, se revela el 4to cuerpo `"WANTED"` y se muestra el monólogo del protagonista: **`"Cielos... me parece haberlo visto antes..."`**.
  - Actualizada la Cámara Fría del sótano para mantener 3 cuerpos colgados (4 desaparecidos totales sin duplicación).
- [x] Documentación persistente creada en `docs/memory.md` y `docs/progress.md` (`docs/progess.md`).

## ✅ Pulido Visual y Fluidez v2 (EJECUTADO)
- [x] **T1–T2 Escondites fluidos:** `Player.gd` y `HidingSpot.gd` reescritos con fade a negro (`TransitionFade`), bloqueo `_hiding_transition`, yaw/pitch relativo sin saltos a 180°, `camera.near = 0.03` dentro del escondite, linterna atenuada (`1.1`), hint inferior discreto y salida que respeta `StandCheckRay`. `Prop_Wardrobe.tscn` actualizado con interior en madera oscura, bisagras `DoorHingeL/R` animadas (`WardrobeDoors.gd`), rejillas louver alineadas y `linked_prop` conectado en `MeatScapeHouse.tscn` (`BasementLocker`, `CamRoomCloset`, `BathCabinetSpot`).
- [x] **T4–T6 Cadáveres 3D:** Creados `CorpseBuilder.gd` y `Prop_Corpse.tscn` con primitivas 3D, texturas seamless (`tex_dead_skin.jpg`, `tex_cloth_denim_bloody.jpg`, `tex_cloth_shirt_bloody.jpg`, `tex_plastic_wrap.png`), balanceo con `VisibleOnScreenNotifier3D` y gancho 3D real. Reemplazados los sprites planos en `Prop_ColdRoomProps.tscn` (3 colgados) y `Prop_MobileFreezer.tscn` (acostado, envuelto en plástico, rostro `face_victim4.png`, vaho frío al abrir, centrado dentro del congelador).
- [x] **T7–T8 Sangre y lámpara:** Texturas irregulares con alpha real (`tex_blood_pool.png`, `tex_blood_smear.png`), `mat_blood_decal.tres` / `mat_blood_smear.tres` sin emisión, manchas de arrastre y gotas en cápsula (`amount = 6`). `Prop_HangingLamp.tscn` con cono hueco `CSGCombiner3D` y bombilla cálida (`emission_energy_multiplier = 2.0`).
- [x] **T9–T13 Render, rendimiento y UX:** MSAA 3D 4× (`2`), filtrado anisotrópico 8× (`3`), interpolación física activada, sombras ajustadas en `MoonLight` y `Flashlight`, mipmaps en `tv_wanted_*.jpg`, `corpse_*.jpg` movidos a `art_source/` (con `.gdignore`), `DebugOverlay.gd` (`F3`, solo debug build), `PromptLabel` bajado a `offset_top = 46`, y fade-in inicial de `0.6s`.

---

## ✅ Fase 3 — IA de la Familia (5 Enemigos) y Condición de Escape/Captura (COMPLETADA)
- [x] Configurar `NavigationRegion3D` con `NavigationMesh` horneado en toda la casa (excluyendo `VentDuct`).
- [x] Colocar spawns interactuables de los ítems clave (`bolt_cutters`, `keys`, `fuse`, `crowbar`) con `Prop_KeyItemPickup.tscn` y `KeyItemPickup.gd`.
- [x] Crear `EnemyBase.tscn` / `EnemyBase.gd` (`CharacterBody3D` + `NavigationAgent3D` + visión + escucha de ruido) con estados: `PATROL`, `INVESTIGATE`, `CHASE`, `CHECK_HIDING`, `INSISTENT_SEARCH`, zonas perimetrales, máximo 2 cazadores simultáneos, pisadas 3D y reacción a linterna/avistamiento lejano.
- [x] Instanciar los 5 miembros de la familia (`father`, `mother`, `son`, `daughter`, `dog`).
- [x] Jumpscare / Game Over con botón Reintentar y pantalla de Victoria (`GameEndScreen.gd`).
- [x] Música procedural de tensión/persecución (`ChaseAudio.gd`), monitor CCTV vinculado a `world_3d` principal, barandillas de escalera separadas en capa de colisión 3 (`collision_layer = 4`) para no atascar a los enemigos, y rendijas del armario ampliadas.
- [x] **Mejoras de jugabilidad v3 (Armarios, Cámaras, Combate Sigiloso y Roles de Familia):**
  - Visibilidad clara desde el interior de los armarios (`Prop_Wardrobe.tscn` con rejillas amplias, `WardrobeDoors.gd` más entreabiertas, cámara acercada a las rendijas, limpieza de prompt/crosshair al esconderse).
  - Inmunidad total dentro de armarios/escondites salvo que un enemigo te vea entrar (`HidingSpot.gd` + `EnemyBase.gd`).
  - Monitor CCTV reparado (`Player.gd` consume el evento `interact` y `CameraSystem.gd` ignora cierres en el mismo frame de apertura).
  - Sistema de armas blancas (Cuchillo en la Cocina y Machete en el Cuarto Secreto), vista en primera persona, ataque con animación (`[Clic Izq]` / `F`), 3 golpes para matar permanentemente con animaciones de golpe/muerte y cohesión creciente entre los miembros sobrevivientes.
  - Comportamiento de roles actualizado: Hija (solo planta alta), Hijo (sótano y planta media, entrando a la celda y al cuarto secreto), Madre (toda la casa), Perro (patio y alrededores, sin sótano), Padre (no aparece al inicio; llega en un momento aleatorio tras matar al primer miembro de la familia).

## ✅ Fase 4 — Cinemática Lore de Introducción y Menú Principal (COMPLETADA)
- [x] Creado `MainMenu.tscn` / `MainMenu.gd`: menú principal 3D siniestro en vivo (mesa de carnicero ensangrentada, cuchillo clavado, lámpara oscilante parpadeante, silueta del Jefe al fondo, drone ambiental procedural, modal de controles y opciones `JUGAR`, `JUGAR (SALTAR INTRO)`, `CONTROLES`, `SALIR`).
- [x] Creado `IntroCinematic.tscn` / `IntroCinematic.gd`: cinemática siniestra de **8 escenas** en primera persona (1: trabajo en la carnicería, 2: invitación del Jefe, 3: duda y aceptación, *salto en el tiempo*, 4: cena con TODA la familia — Padre, Madre, Hijo, Hija y Perro —, 5: beber el vino, 6: mareo/distorsión cromática mientras todos giran a mirarte con ojos rojos, 7: arrastrado esposado al sótano, *salto en el tiempo*, 8: despertar en el catre y soltarse las esposas; saltable con `[ESPACIO / ESC]`).
- [x] Balanceo de plantas y combate: 1 familiar por planta al inicio (Madre en Sótano, Hijo en Planta Media interior, Perro confinado al Patio, Hija en Planta Alta/Ático, Padre llega tras la primera baja y recorre toda la casa) + aturdimiento de **2.0 segundos** al herir a cualquier familiar con cuchillo/machete.
- [x] Optimización y mejora gráfica: MSAA 2× + atlas de sombras 2048 + `glow`/bloom sutil + gradación de color Filmic en `WorldEnvironment`, sombras cúbicas desactivadas en `OmniLight3D` estáticas, throttling de raycasts/puertas en `EnemyBase.gd` y MSAA desactivado en `CameraSystem` SubViewport.
- [x] Flujo completo conectado: `MainMenu.tscn` (`application/run/main_scene`, solo `JUGAR`, `CONTROLES`, `SALIR`) → `IntroCinematic.tscn` → `MeatScapeHouse.tscn` + botón `MENÚ PRINCIPAL` en `GameEndScreen.gd` (con texto del perro `"Te mató el perro, jaja..."`).
- [x] Cinemáticas in-game (`InGameCinematics.gd`): llegada del **Padre** entrando por la Puerta Principal tras **2 bajas** (más resistente: 6 golpes, mayor velocidad, aturdimiento de 1.25s, sin carteles de golpes restantes), **cinemática del Padre subiendo al cuarto de cámaras al recoger el machete** (recorre `CAM-01..CAM-09` en orden con **mini-monitor PiP** en el HUD; si te ve, sale a perseguirte), y evento sobrenatural de **8 escenas** al **matar al Padre** (espíritu negro desde el jarrón de la sala → revive a los 3 cadáveres del cuarto secreto y al de la heladera del patio en modo **zombie** → salen por cámara CCTV → animación de apagado de pantalla CRT y regreso a tu posición exacta).
- [x] Reubicación de ítems, armas y escondites: **Llave Maestra** dentro del cuarto secreto (requiere palanca), **Fusible** detrás de la caseta del perro en el patio, **Cuchillo limitado a 2 bajas** y **Machete sin límite de uso**, más 5 armarios escondite adicionales en Cocina, Sala, Vestíbulo, Patio y Pasillo Alto para cubrir todas las cámaras.
- [x] **Optimización de lag, transición rápida tras la intro y limpieza de textos de armas:**
  - **Cuchillo y machete sin texto invasivo:** agregado `silent_pickup` en `Interactable.gd` y activado en `KeyItemPickup.gd` para `"knife"` y `"machete"` (se elimina el mensaje de "3 golpes para matar"; el indicador del HUD `[Clic Izq] Atacar` permanece).
  - **Salto de intro (`ESC`/`ESPACIO`) sin congelamiento:** precarga en hilo (`ResourceLoader.load_threaded_request`) de `MeatScapeHouse.tscn` desde `MainMenu.gd` e `IntroCinematic.gd`, cancelación del tween `_seq_tween` al saltar, aviso discreto `"Cargando..."` y espera limpia antes de `change_scene_to_packed`.
  - **Caché de audio procedural:** `ChaseAudio.gd` convierte la síntesis en `static func warm_cache()` (ejecutada en `WorkerThreadPool` durante la intro) y `EnemyBase.gd` cachea los pasos por `enemy_role` en `static var _step_cache`.
  - **Rendimiento de renderizado:** `HouseDetails._apply_render_polish_and_perf()` ahora corre síncrono al inicio de `_ready()` (un solo bake CSG), desactiva sombras en todas las `Light3D` bajo `Lights` (`OmniLight3D` y `SpotLight3D`) y en `MoonLight`, añade `distance_fade` (`18m`/`4m`), reduce `camera.far` de `150.0` a `60.0` en `Player.gd` y baja el filtrado anisotrópico a `2` en `project.godot`.
- [x] **Pantalla completa adaptable, Arco de Drosé, Cuarto del Ritual y Final Malo:**
  - **Pantalla completa:** `project.godot` (`1280×720`, `canvas_items` + `expand`), `GameManager.gd` (`F11` / `Alt+Enter`, `PROCESS_MODE_ALWAYS`, `toggle_fullscreen()`), botón en `MainMenu.gd` y `PauseMenu.gd`.
  - **Despertar de Drosé (5 escenas en `InGameCinematics.gd`):** al eliminar a los 5 miembros de la familia y los 4 cadáveres revividos, sale humo negro del jarrón → estalla el jarrón → se materializa **Drosé** (ente negro inmortal de ojos rojos) → apagón/titileo y destrucción del sistema eléctrico de la Puerta Principal (genera un `Fusible de Emergencia` en el Ático como escape alternativo) → cae un libro de la estantería de la sala abriendo el pasadizo secreto (`"DIRÍGETE AL PASADIZO SECRETO"`).
  - **Cuarto del Ritual (`RitualRoom.gd`):** oculto tras la estantería de la sala (`RitualPassageCut` en `MeatScapeHouse.tscn`), con **7 velas interactivas** en círculo, el **Libro del Ritual** y trigger en la **Chimenea** de la sala. Al apagar las 7 velas y quemar el libro, `play_drose_banishment()` desvanece a Drosé, restaura la luz y salta a `EscapeCinematic.tscn` **sin** silueta en la ventana.
  - **Final Malo (`BadEndingCinematic.tscn` / `.gd`):** si Drosé atrapa al jugador, cinemática de 5 escenas (Drosé entra al cuerpo → ojos rojos → flashback del Padre de espaldas en el círculo de velas con su diálogo del pacto → posesión de la familia → remanente sellado en el jarrón negro) + panel `FINAL MALO — POSEÍDO`.
  - **Variante de escape (`EscapeCinematic.gd`):** si `not GameManager.drose_banished`, aparece la silueta de Drosé con ojos rojos en la ventana del 2do piso con zoom final; si fue desterrado con el ritual, el escape policial cierra limpio.
- [x] **Ajustes de pantalla completa, trigger de Drosé y cinemáticas limpias:**
  - Desactivada la opción `"Incrustar Juego en la Próxima Reproducción"` en el editor Godot 4.4 en vivo (causa del bloqueo de `window_set_mode`), endurecido `GameManager.toggle_fullscreen()` con `Window.mode` + restauración de tamaño/posición y botón conectado a `_on_fullscreen_pressed()` en `MainMenu.gd` y `PauseMenu.gd`.
  - Corregido `GameManager.register_enemy_killed()` + `_check_drose_awakening_condition()` para que **Drosé** despierte siempre cuando **no quede ningún enemigo mortal vivo** (5 familiares + 4 zombies derrotados, sin importar el orden).
  - Eliminados todos los subtítulos narrativos obvios en `InGameCinematics.gd`, `IntroCinematic.gd` y `BadEndingCinematic.gd` (solo quedan diálogos hablados y `"DIRÍGETE AL PASADIZO SECRETO"`).
  - Mejoradas las animaciones de `BadEndingCinematic.gd`: posesión escalonada de los 5 familiares con sacudida, humo y ojos rojos individuales en Escena 4, y Drosé entrando físicamente al jarrón negro diciendo: `"Una parte de mí yacerá en este jarrón, para cuando tenga que despertar..."` en Escena 5.
