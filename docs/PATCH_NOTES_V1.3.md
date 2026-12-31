# 🥩 MeatScape — Notas del Parche V1.3

Actualización narrativa y visual que incorpora la **nueva cinemática final extendida con James y Caelum ("Continuará...")**, **cinemáticas de posesión de Drosé rediseñadas**, **nuevo contenido de lore en el ático y la heladera**, **combate cuerpo a cuerpo más contundente** y la **extracción de los personajes en escenas `.tscn` independientes**. Esta versión **reemplaza a la V1.2** como release principal para **Windows (64-bit)** y **macOS (Universal)**.

---

## 📦 Descarga, Integridad y Requisitos

| Plataforma | Archivo en *Assets* | Instrucciones |
| :--- | :--- | :--- |
| **Windows 10/11 (64-bit)** | `MeatScape-V1.3-Windows.zip` | Descomprime y ejecuta `MeatScape.exe` (incluye icono de Drosé, metadatos PE `1.3.0.0` y `MeatScape.exe.manifest`). |
| **macOS (Intel y Apple Silicon)** | `MeatScape-V1.3-macOS.zip` | Descomprime y abre `MeatScape.app`. |
| **Checksums SHA-256** | `SHA256SUMS.txt` | Verifica la integridad con `certutil -hashfile <archivo> SHA256` (Windows) o `shasum -a 256 <archivo>` (macOS). |

---

## 🎬 Nueva Cinemática Final Extendida ("Continuará...")

- **Secuencia unificada en ambos finales** (derrotes o no a Drosé):
  - **Casa de Ronald:** tras escapar, aparece **James** (nuevo personaje creado sobre la estructura física de Ronald, con barba oscura, camisa morada, pantalón gris, chaqueta larga y sombrero negros) caminando de espalda hacia el cadáver tendido boca arriba de su hermano en un charco de sangre y dice: *«Ronald, hermano...»*.
  - **`"Hace 1 Año..."`:** transición a una cámara de piedra oscura y siniestra con círculo ritual y 6 velas donde **Caelum** (con anatomía conectada) sostiene **2 libros del ritual** y le entrega el segundo ejemplar a James: *«Hijo mío, te otorgo un ejemplar del libro, guárdalo y úsalo sabiamente...»*.
  - **Regreso al presente y resurrección:** James muestra su ejemplar del libro sobre Ronald; un destello carmesí, humo oscuro/carmesí y una sacudida brusca encienden **simultáneamente en rojo** tanto los ojos de **James** como los de **Ronald**.
  - **Ambulancia y Drosé:** al amanecer, una ambulancia blanca con franja y cruz roja retira los cuerpos en bolsas blancas mientras se realiza un zoom hacia **Drosé** en la ventana del segundo piso (en ambos finales), acompañado de dos **parpadeos subliminales muy sutiles** de `personajes/caelum_ojo_cristal.png`.
- **Pantalla final `"Continuará..."`:** reemplaza el texto `"¡ESCAPASTE!"` en `EscapeCinematic.gd` y `GameEndScreen.gd`, con los botones **`VOLVER A JUGAR`**, **`MENÚ PRINCIPAL`** y **`SALIR`**.

---

## 👁️ Cinemáticas de Posesión de Drosé Mejoradas

- **`InGameCinematics.gd` (`play_zombie_awakening()`):**
  - Espíritu de sombra rediseñado con núcleo alargado oscuro, capucha, ojos rojos parpadeantes, 4 zarcillos giratorios y estela continua `CPUParticles3D` de humo negro.
  - Nuevos dollies de cámara, inclinación holandesa (`_cin_dutch_deg`), sacudidas por impacto, cortes carmesí (`_macabre_cut()`), estallidos de humo negro + partículas carmesí, encendido de ojos rojos en cada cadáver poseído y convulsiones irregulares crecientes antes de soltarse.
  - Se conservan intactas la escena de apertura de la heladera con la pala y la secuencia CCTV con apagado CRT.
- **`BadEndingCinematic.gd`:**
  - Espectro con zarcillos oscuros y estela de partículas al poseer a cada familiar, pulso carmesí, retroceso/sacudida de cámara y convulsión multi-eje más intensa.

---

## 🗂️ Personajes Extraídos (`personajes/`)

Se agregaron escenas `.tscn` autocontenidas (sin scripts de IA) listas para reutilizar o inspeccionar:
- `personajes/ronald.tscn`
- `personajes/james.tscn`
- `personajes/drose.tscn` (además de `personajes/drose_sombra.tscn`)
- `personajes/cadaver_1.tscn`, `cadaver_2.tscn`, `cadaver_3.tscn` y `cadaver_4.tscn` (sin rostro realista pegado)

---

## 📰 Lore, Ático, Heladera y Diálogos

- **Ático:**
  - Cuadro derecho con la imagen `personajes/caelum_ojo_cristal.png` y cuadro negro contiguo con los ojos rojos de Drosé.
  - Nota de la recepcionista sobre Drosé (`personajes/nota_recepcionista_drose.png`) en el piso del ático, interactuable mediante el nuevo tipo `image_note`.
- **Heladera Móvil (`Prop_MobileFreezer.tscn`):**
  - Se eliminó el rostro realista (`face_victim4.png`) del 4to cadáver tanto en la heladera como en la variante `4` de zombi en `EnemyBase.gd`.
  - Se colocó el recorte de periódico envejecido **`assets/textures/nota_periodico_arthur_cox.png`** sobre la tapa de la heladera con el retrato de la TV, el titular **`"ARTHUR COX fue declarado desaparecido el jueves 5 de octubre"`** y la nota escrita con sangre al pie: **`"Esto es por papá  -James"`**.
- **Renombre en diálogos y textos:** se reemplazó **`"El Jefe"`** por **`Ronald`** en cinemáticas, textos de interacción y pantalla de fin de juego.

---

## 🗡️ Combate Cuerpo a Cuerpo Más Realista

- Velocidades y sonidos diferenciados por arma en `Player.gd`.
- *Hit-stop*, retroceso de cámara, destello carmesí de impacto, partículas `CPUParticles3D` (sangre, humo de Drosé e impacto en pared) y manchas de sangre.
- *Knockback* al recibir daño, quejidos 3D diferenciados por rol enemigo y mejoras en *jumpscare* en `EnemyBase.gd`.

---

## ✅ Verificación

- Importación completa en **Godot 4.4** (`--headless --editor --quit`).
- Pruebas headless exitosas para: `Prop_MobileFreezer.tscn` (`Corpse4.face_texture == null`, `NewspaperNote` válido), todas las escenas en `personajes/` (`ronald`, `james`, `drose`, `cadaver_1..4`), `EscapeCinematic.tscn` en ambos finales (`drose_banished = false` y `true`), `InGameCinematics.gd`, `BadEndingCinematic.gd`, `EnemyBase.gd`, `GameEndScreen.gd` y presupuesto de luces intacto (`OmniLight3D = 7`, `SpotLight3D = 6`).
