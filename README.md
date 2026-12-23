# 🥩 MeatScape

**Terror de supervivencia en primera persona (3D) con vigilancia estratégica CCTV.**  
Desarrollado en **Godot 4.4** (`gl_compatibility`).

> **Versión actual:** `V1.0` — Disponible para descargar en formato `.exe` listo para jugar en la sección de [Releases](../../releases/tag/V1.0).  
> **Licencia:** [MIT](./LICENSE)

---

<details>
<summary><h2>📖 ¿De qué trata el juego?</h2></summary>

Eres el empleado de una carnicería. Tu jefe —en quien confiabas plenamente— te invita a cenar junto con su familia. Tras beber el vino que te sirven, pierdes el conocimiento y despiertas esposado dentro de un sótano de cemento crudo.

Al explorar la casa de **4 niveles** (Sótano, Planta Baja con Patio, Planta Alta y Ático), descubres carteles de **`WANTED`** de **4 personas desaparecidas** en el televisor CRT de la sala, una cámara fría secreta repleta de cadáveres y un congelador móvil en el patio. Pronto entiendes la verdad: la familia no solo vende carne humana… **hay algo mucho más antiguo y oscuro sellado dentro de la casa.**

**MeatScape** combina el sigilo y la tensión de *Granny / Slendrina* con la vigilancia estratégica por cámaras de seguridad al estilo *Five Nights at Freddy's*, escondites 3D reales (armarios con rendijas y camas) y combate cuerpo a cuerpo limitado.

</details>

<details>
<summary><h2>👹 Los Enemigos</h2></summary>

La casa está habitada por distintos tipos de amenazas, cada una con comportamiento y zonas propias:

<details>
<summary><h3>👨‍👩‍👧‍👦 La Familia (5 miembros)</h3></summary>

| Enemigo | Zona principal | Comportamiento y características |
| :--- | :--- | :--- |
| **La Madre** | Sótano y toda la casa | Patrulla agresivamente desde el inicio; puede recorrer cualquier planta. |
| **El Hijo** | Planta Media (interior) y Sótano | Vigila pasillos, habitaciones y zonas cercanas al sótano y cuarto secreto. |
| **La Hija** | Planta Alta y Ático | Protege el cuarto de cámaras CCTV, la galería y el acceso al ático. |
| **El Perro** | Patio exterior | Rápido y territorial; custodia el patio y la caseta donde se oculta el fusible. |
| **El Padre (El Jefe)** | Toda la casa + Cuarto de Cámaras | **No aparece al inicio.** Llega por la Puerta Principal tras **2 bajas** en la familia. Es más rápido, requiere **6 golpes** para caer (aturdimiento corto de `1.25s`) y al recoger el machete sube al cuarto de cámaras a vigilarte por `CAM-01`..`CAM-09`. |

</details>

<details>
<summary><h3>🧟 Los 4 Desaparecidos (Zombis Revividos)</h3></summary>

Al **matar al Padre**, un espíritu oscuro emerge del jarrón negro de la sala y **revive a los 4 desaparecidos**:
- **Víctimas #1, #2 y #3:** Se levantan desde la **Cámara Fría secreta** del sótano.
- **Víctima #4:** Sale del **Congelador Móvil** ubicado en el patio.

Persiguen al jugador con agresividad tras una secuencia de cámaras CCTV.

</details>

<details>
<summary><h3>👁️ Drosé (El Ente Inmortal)</h3></summary>

Cuando **no queda ningún enemigo mortal vivo** (los 5 miembros de la familia y los 4 zombis derrotados), el jarrón negro de la sala estalla y despierta **Drosé**: una entidad sobrenatural inmortal de humo negro y ojos rojos.

- Provoca un **apagón total** en la casa (solo parpadea una luz tenue).
- **Destruye el sistema eléctrico** de la Puerta Principal.
- Abre un **pasadizo secreto** detrás de la estantería de la sala al dejar caer un libro.
- **No puedes matarlo con armas** — si te atrapa, activa el **Final Malo**. Solo puedes escapar usando el **Fusible de Emergencia** del ático o desterrarlo mediante el **Ritual**.

</details>

</details>

<details>
<summary><h2>🏁 Posibles Finales</h2></summary>

El juego cuenta con **3 finales narrativos** (más la pantalla de derrota estándar):

| Final | Cómo se activa | Qué ocurre |
| :--- | :--- | :--- |
| **Final Verdadero — Escape Limpio (Drosé Desterrado)** | Desactivar el ritual de Drosé en el **Cuarto del Ritual** (apagar las 7 velas y quemar el Libro del Ritual en la chimenea de la sala). | Drosé es desterrado, la luz vuelve a la casa y la policía llega al amanecer sin presencia maligna en la ventana. |
| **Final Normal — Escape con Drosé Libre** | Escapar por la **Puerta Principal** completando los 3 bloqueos **sin** haber realizado el ritual de destierro. | Logras huir y llega la policía al amanecer, pero al hacer zoom en la ventana del segundo piso aparece la silueta de **Drosé** observando con ojos rojos. |
| **Final Malo — Poseído** | Ser atrapado por **Drosé** una vez que despierta. | Cinemática de 5 escenas: Drosé entra en tu cuerpo, te revela el pacto original del Padre en el círculo de velas, posee a la familia y sella parte de sí mismo de vuelta en el jarrón negro. |
| **Derrota (Game Over)** | Ser atrapado por cualquier miembro de la familia o zombi. | Pantalla de jumpscare/captura con opción de reintentar o volver al menú principal (incluye un mensaje especial si te atrapa el perro). |

</details>

<details>
<summary><h2>🔑 Cómo Ganar el Juego</h2></summary>

<details>
<summary><h3>Ruta 1 — Escape por la Puerta Principal (3 Bloqueos)</h3></summary>

Para abrir la **Puerta Principal** del vestíbulo debes desactivar **3 sistemas de seguridad**:

1. **Candado** → Requiere el **`Cortacadenas` (`bolt_cutters`)**.
2. **Cerradura de llave** → Requiere la **`Llave Maestra` (`keys`)**, ubicada dentro del **Cuarto Secreto / Cámara Fría** del sótano (necesitas la **`Palanca` / `crowbar`** para abrirla).
3. **Panel eléctrico** → Requiere el **`Fusible` (`fuse`)**, oculto detrás de la caseta del perro en el patio.
   - *Nota:* Si Drosé despierta y quema el panel eléctrico, aparece un **`Fusible de Emergencia` (`spare_fuse`)** en el **Ático** como vía alternativa de escape.

</details>

<details>
<summary><h3>Ruta 2 — Destierro de Drosé (Final Verdadero)</h3></summary>

Si eliminas a toda la familia (5 miembros) y a los 4 zombis revividos, **Drosé** despertará y abrirá el **pasadizo secreto** tras la estantería de la sala:

1. Entra al **Cuarto del Ritual**.
2. Recoge el **Libro del Ritual** (`ESPACIO`).
3. **Apaga las 7 velas** del círculo ritual interactuando con cada una (`ESPACIO`).
4. Lleva el libro a la **Chimenea de la Sala** y **quémalo**.
5. Drosé se desvanece, se restaura la energía de la casa y se dispara el **Final Verdadero**.

</details>

<details>
<summary><h3>🗡️ Combate, Sigilo y Cámaras CCTV</h3></summary>

- **Cuchillo (Cocina):** Arma cuerpo a cuerpo inicial, limitada a **2 bajas** antes de romperse.
- **Machete (Cuarto Secreto):** Arma definitiva sin límite de uso. Recogerlo hace que el Padre vigile las cámaras CCTV.
- **Escondites reales:** Métete dentro de **armarios** o **debajo de camas** con `ESPACIO`. Eres inmune dentro salvo que un enemigo te vea entrar.
- **Ducto de ventilación:** Conecta niveles y solo se puede cruzar **agachado** (`Ctrl` o `C`).
- **Cámaras CCTV:** Usa el monitor del Cuarto de Cámaras o el PC del Ático para vigilar el movimiento enemigo (`CAM-01`..`CAM-09`). ¡Cuidado! Las cámaras también pueden delatarte si te ven durante `2.5s`.

</details>

</details>

<details>
<summary><h2>🎮 Controles</h2></summary>

| Tecla / Botón | Acción |
| :--- | :--- |
| `W / A / S / D` | Moverse |
| `Shift` | Correr (genera ruido audible para los enemigos) |
| `Ctrl` / `C` | Agacharse (sigilo y acceso al ducto de ventilación) |
| `ESPACIO` | Interactuar (puertas, ítems, escondites, velas, TV, cámaras, notas) |
| `Clic Izquierdo` / `F` | Atacar (con cuchillo o machete equipado) |
| `Clic Derecho` | Encender / apagar linterna |
| `I` | Abrir / cerrar inventario (checklist de ítems) |
| `N` | Abrir / cerrar cuaderno de notas y pistas |
| `A / D` o `← / →` | Cambiar de cámara en modo CCTV |
| `P` | Menú de pausa |
| `F11` / `Alt + Enter` | Alternar pantalla completa |
| `Esc` / `Tab` | Cerrar interfaz, salir de escondite/monitor o saltar cinemática |

</details>

<details>
<summary><h2>⬇️ Descargar y Jugar (Release V1.0 — Windows y macOS)</h2></summary>

1. Ve a la pestaña de **[Releases](../../releases/tag/V1.0)** de este repositorio.
2. Descarga el paquete correspondiente a tu sistema operativo:
   - **Windows 10/11 (64-bit):** **`MeatScape-V1.0-Windows.zip`** (contiene `MeatScape.exe` con icono de Drosé, metadatos PE y `MeatScape.exe.manifest`). Descomprime y ejecuta `MeatScape.exe`.
   - **macOS (Universal — Intel y Apple Silicon):** **`MeatScape-V1.0-macOS.zip`**. Descomprime para obtener `MeatScape.app`.
3. **Verificación de integridad:** Puedes comprobar el hash SHA-256 de cada archivo con `SHA256SUMS.txt` incluido en la release.

<details>
<summary><h3>🛡️ ¿Por qué aparece aviso de "archivo no reconocido" en Windows o macOS?</h3></summary>

- **Windows (SmartScreen / Navegador):** Aunque el juego incluye icono oficial, metadatos de aplicación (`ProductName`, `FileDescription`, `Copyright`) y manifiesto XML (`requestedExecutionLevel asInvoker`), los navegadores y Windows SmartScreen muestran advertencias en ejecutables indie que **no están firmados con un certificado de firma de código de pago (OV/EV)**. Se empaqueta en `.zip` y se adjunta `SHA256SUMS.txt` para facilitar la descarga segura y verificación.
  - Si aparece SmartScreen: haz clic en **"Más información"** → **"Ejecutar de todas formas"**.
- **macOS (Gatekeeper):** Al exportarse desde Windows sin certificado de Apple Developer ID/notarización, macOS puede bloquear la primera apertura.
  - Opción 1: **Clic derecho** sobre `MeatScape.app` → **Abrir** → **Abrir**.
  - Opción 2 (Terminal): `xattr -cr /ruta/a/MeatScape.app`

</details>

> **Requisitos recomendados:** Windows 10/11 (64-bit) o macOS 10.12+ (Intel) / 11.0+ (Apple Silicon) con soporte para OpenGL 3.3 (`gl_compatibility`).

</details>

<details>
<summary><h2>🌿 Ramas del Repositorio</h2></summary>

| Rama | Propósito |
| :--- | :--- |
| **`main`** | Rama principal y estable del repositorio; refleja la versión publicada y visible del juego. |
| **`features`** | Rama de trabajo para documentar cambios, mejoras y correcciones de bugs en la jugabilidad. Todos los cambios de cada parche pasan primero por aquí antes de integrarse a `main`. |

</details>

<details>
<summary><h2>📄 Licencia</h2></summary>

Este proyecto se distribuye bajo la **Licencia MIT**.  
Consulta el archivo [LICENSE](./LICENSE) para más detalles.

```text
MIT License — Copyright (c) 2026 Andres Ruiz (aruiz3122004)
```

</details>
