# 🥩 MeatScape — Notas del Parche V1.2

Actualización enfocada en la **corrección integral de errores visuales del mapa** (texturas, Z-fighting, geometría CSG y sombras), **nuevas animaciones y cinemáticas articuladas para Drosé** y la integración completa con la base de **V1.1**. Esta versión **reemplaza a la V1.1** como release principal para **Windows (64-bit)** y **macOS (Universal)**.

---

## 📦 Descarga, Integridad y Requisitos

| Plataforma | Archivo en *Assets* | Instrucciones |
| :--- | :--- | :--- |
| **Windows 10/11 (64-bit)** | `MeatScape-V1.2-Windows.zip` | Descomprime y ejecuta `MeatScape.exe` (incluye icono de Drosé, metadatos PE `1.2.0.0` y `MeatScape.exe.manifest`). |
| **macOS (Intel y Apple Silicon)** | `MeatScape-V1.2-macOS.zip` | Descomprime y abre `MeatScape.app`. |
| **Checksums SHA-256** | `SHA256SUMS.txt` | Verifica la integridad con `certutil -hashfile <archivo> SHA256` (Windows) o `shasum -a 256 <archivo>` (macOS). |

---

## 🧱 Correcciones de Texturas, Geometría, Z-Fighting y Sombras del Mapa

- **Lámparas colgantes y del sótano:**
  - `LampBasementCell`, `LampBasementHall` y `LampColdRoom` ajustadas a `y = -0.28` para que no atraviesen el suelo de madera de la Planta Baja.
  - `LampColdRoom` y `ColdRoomBulb` reubicados en `(-6.5, -0.28, 3.3)` / `(-6.5, -0.95, 3.3)` para evitar colisionar con los cadáveres colgados.
  - El resto de lámparas colgantes quedaron a ras de sus techos (`3.32`, `6.92`, `10.32`).
- **Recortes CSG y muros de Planta Alta:**
  - Todos los recortes de resta (`*DoorCut`, `*StairCut`, `Duct*Cut`, `PatioShutterCut`, `RitualPassageCut`, `GroundBasementCut`) se re-emparentaron directamente al muro o losa que cortan, eliminando las franjas de papel tapiz en los umbrales de las puertas y sobre los pisos.
  - Los 4 muros exteriores de Planta Alta se sellaron a `height = 3.60 m` (eliminando la rendija superior de 4 cm) y las baldosas (`GroundKitchenTile`, `BathFloorTile`, `SecretFloorTile`) se extendieron a ras de muro.
  - `_assign_csg_subtraction_materials()` ahora recorre los árboles CSG de forma recursiva.
- **Marcos y hojas de puertas:**
  - Jambas y dinteles empotrados `2.5 cm` hacia el interior del vano con un tono de madera más oscuro para cubrir el borde cortado del muro sin Z-fighting.
  - Hojas de puerta con holgura precisa (`door_width - 0.008`), paneles de relieve sutil (`0.09`) y **`uv1_world_triplanar = false`** para evitar líneas brillantes y que la textura se deslice al abrir/cerrar.
- **Descanso de escaleras:**
  - La malla visual del descanso superior se ajustó al hueco exacto (`0.105 m`) eliminando el Z-fighting con los pisos superiores (manteniendo la colisión completa para navegación).
- **Cámaras de seguridad (`CAM-01`..`CAM-09`):**
  - `SecurityCamera.tscn` actualizado con `MountPlate` superior y `Bracket` centrado.
  - Las 9 cámaras fueron ancladas a ras de techo y separadas **`0.32 m`** de las paredes adyacentes para evitar recortes en esquinas.
- **Ducto de ventilación:**
  - `Entry Collar` y `Exit Collar` ajustados sin rendijas de 1 cm ni solapamientos coplanares con los tramos horizontales, remetiéndose `2 cm` detrás de los muros.
  - Se ampliaron `DuctEntryCut` / `DuctExitCut` y se agregó `DuctEntryFloorRelief` bajo la entrada superior para eliminar definitivamente la franja de papel tapiz en el piso del ducto.
  - Marcos metálicos completos de 3 lados en ambas bocas.
- **Puerta del patio y Cuarto del Ritual:**
  - Umbral de la puerta del patio reemplazado por un puente exacto de concreto (`0.30 × 0.28 × 1.66 m`) con moldura superior de madera.
  - `RitualRoom/Ceiling` remetido detrás de `GroundSouthWall` (`z ≥ 9.30`) eliminando la distorsión en el borde del techo de la Sala, y `RitualPassageBlocker` centrado en `y = 1.18` sin hueco superior.
- **Sombras de la linterna:**
  - `Flashlight` (`Player.tscn`) configurada con `shadow_reverse_cull_face = true`, `shadow_bias = 0.08`, `shadow_normal_bias = 1.6` y `shadow_blur = 1.8`, eliminando las bandas diagonales de acné de sombras sobre muros planos CSG.
  - `MoonLight` y `BasementCellBulb` fijadas con `shadow_enabled = false` desde la escena.
- **Delantal del Padre y la Madre:**
  - Panel frontal y tirantes separados/inclinados fuera de la cápsula del torso en `EnemyBase.gd` (y ajustado también en `BadEndingCinematic.gd`) para eliminar el Z-fighting al mover la cámara.

---

## 👁️ Animaciones y Cinemáticas Pulidas de Drosé

- **Nuevo rig articulado completo (`EnemyBase.gd`):** jerarquía independiente con `hips`, `spine`, `neck`, `head`, `jaw`, piernas/rodillas, brazos/codos con 3 garras por mano, 6 jirones de sombra desprendibles, 8 volutas orbitales, **grietas carmesí/naranja incrustadas** y emisores `CPUParticles3D` de humo y brasas (manteniendo el presupuesto de `7 OmniLight3D` y `6 SpotLight3D`).
- **Debilitamiento y estado debilitado (`play_weakened_dissolve` / `apply_weakened_stun`):**
  - Cinemática con dolly suave, temblor de cámara y audio escalonado.
  - Onda expansiva carmesí desde el suelo → arqueo hacia atrás y alarido con mandíbula abierta → caída de rodillas sujetándose el pecho mientras los jirones se desprenden hacia arriba y el cuerpo se vuelve translúcido → mirada furiosa ascendente.
  - Durante la persecución debilitada: postura encorvada, cojera asimétrica, temblor, opacidad fantasmal parpadeante, grietas pulsantes y humo/brasas continuos.
- **Derrota y desvanecimiento (`play_banishment_death`):**
  - Toma 1: el Libro del Ritual cae sobre los leños y arde en la chimenea con llamas 3D y chispas mientras sube `EmberLight`.
  - Toma 2: contrapicado con acercamiento y shake; agonía incandescente llevándose las garras a la cabeza → desplome extendiendo el brazo izquierdo hacia la cámara → disolución progresiva de **extremidades → torso y grietas → cabeza**, dejando **los ojos carmesí suspendidos en el humo**, parpadeando dos veces antes de extinguirse.
  - Toma 3: restauración serena de la luz y transición al escape limpio.

---

## ✅ Base V1.1 Integrada

Todas las mejoras y mecánicas de **V1.1** están integradas y verificadas en esta build:
- **El Padre (9 vidas / 3 fases × 3 golpes)** con desvanecimiento en humo negro, caza prioritaria y drop exclusivo de la **Llave Maestra**.
- **3 machetes colgados** en el Cuarto Secreto (se rompe 1 por fase) y **Pala sin límite de uso** revelada con humo blanco en el patio.
- **Puerta del cuarto secreto asegurada con tablas** (requiere palanca y mantener acción ~7 s).
- **Soporte completo para mando / PlayStation** y menú de remapeo persistente (`ControlsMenu`).
