# 🥩 MeatScape — Notas del Parche V1.1

Actualización de balanceo de dificultad, progresión de armas, soporte para mando y mejoras de experiencia de juego (UX). Esta versión **reemplaza a la V1.0** como release principal para **Windows (64-bit)** y **macOS (Universal)**.

---

## 📦 Descarga, Integridad y Requisitos

| Plataforma | Archivo en *Assets* | Instrucciones |
| :--- | :--- | :--- |
| **Windows 10/11 (64-bit)** | `MeatScape-V1.1-Windows.zip` | Descomprime y ejecuta `MeatScape.exe` (incluye icono de Drosé, metadatos PE `1.1.0.0` y `MeatScape.exe.manifest`). |
| **macOS (Intel y Apple Silicon)** | `MeatScape-V1.1-macOS.zip` | Descomprime y abre `MeatScape.app`. |
| **Checksums SHA-256** | `SHA256SUMS.txt` | Verifica la integridad con `certutil -hashfile <archivo> SHA256` (Windows) o `shasum -a 256 <archivo>` (macOS). |

---

## 👹 El Padre — Jefe de 9 Vidas (3 Fases) y Llave Maestra

- **9 vidas en 3 fases (3 golpes por fase):** cada 3 golpes (`hp == 6` y `hp == 3`), el Padre se desvanece en una **cinemática de espíritu/humo negro** y reaparece en otra zona aleatoria de la casa.
- **Escalado progresivo:** en cada fase se vuelve **más rápido y agresivo** (mayor velocidad de patrulla, investigación y persecución, mayor distancia de visión y menor tiempo de reacción).
- **Caza prioritaria tras reaparecer:** al materializarse en su nueva ubicación aleatoria, **va directamente por el jugador**; únicamente si no te encuentra regresa a la sala de cámaras del 3.er piso con su animación de monitoreo.
- **Llave Maestra exclusiva del Padre:** se eliminó la llave gratuita del mapa. Ahora **es obligatorio derrotar al Padre** para obtener la Llave Maestra y poder abrir la Puerta Principal. El indicador de bloqueo de la puerta ahora lo informa claramente mientras siga vivo.

## 🗡️ Progresión de Armas: 3 Machetes + Pala Sin Límite

- **El machete se rompe tras cada derrota del Padre (3 veces):** en cada cambio de fase y al matarlo definitivamente, el machete equipado se rompe y te indica buscar otro.
- **Soporte con 3 machetes en el Cuarto Secreto:** se añadió un rack de madera con ganchos en la pared del fondo (oeste) de la cámara fría secreta con **3 machetes colgados verticalmente**. Además, si ya llevas un machete equipado, no puedes recoger otro para evitar desperdiciarlos.
- **Nueva arma — Pala (uso ilimitado):** al morir el Padre y despertar los zombis, aparece una **Pala** recostada contra la pared norte del patio, detrás del congelador móvil. Tiene mayor alcance (`3.6`), viewmodel propio en primera persona y **no se rompe nunca**.
- **Revelación en cinemática:** en la Escena 7 (cuando el 4to zombi sale de la heladera), se añadió una toma dedicada que muestra la **Pala materializándose con humo blanco** detrás de la heladera.

## 🪵 Puerta del Pasadizo Secreto Asegurada con Tablas

- La puerta secreta (`SecretWallPivot`) ahora aparece **clavada con tablas de madera y clavos** en ambas caras para que el jugador identifique de inmediato que debe buscar la **Palanca** (`crowbar`).
- Con la palanca equipada, debes **mantener presionado el botón de acción** (`ESPACIO` o `✕` en mando) durante **~7 segundos**, con una **barra de progreso** en el HUD y emisión periódica de ruido.

## 🎮 Soporte para Mando / Control de PlayStation y Remapeo

- **Controles por defecto estilo PlayStation / Gamepad:**
  - `Stick Izquierdo`: moverse · `Stick Derecho`: cámara (también funciona al espiar en escondites)
  - `✕`: interactuar / mantener para abrir · `□` / `R2`: atacar · `△`: linterna · `○`: agacharse
  - `L3`: correr · `Options`: pausa · `D-Pad ↑/↓`: inventario / notas · `L1 / R1`: cambiar cámara CCTV · `Share`: cerrar UI
- **Menú de Remapeo persistente (`ControlsMenu`):** accesible tanto desde el Menú Principal como desde el Menú de Pausa. Permite reasignar por separado **Teclado/Ratón** y **Mando**, restaurar los valores por defecto y guarda la configuración en `user://controls.cfg`.
- **Nuevo botón de cierre `✕`:** se reemplazó el botón inferior `CERRAR` por una **`✕`** en la esquina superior derecha del panel de Controles.

## 🧭 Mejoras de HUD y Claridad de Objetivos

- **Indicador `[P] Pausa`** agregado en la esquina superior derecha del HUD junto a `[I] Inventario` y `[N] Notas`.
- **Texto del pasadizo secreto de Drosé actualizado** en subtítulo, aviso posterior y ruta de omisión de cinemática:
  > *"DIRÍGETE AL PASADIZO SECRETO, RECOGE EL LIBRO Y APAGA LAS 7 VELAS"*

## 🖼️ Documentación

- **README.md actualizado a V1.1** con sección dedicada de **Galería de Capturas** (`menú`, `intro`, `cámaras`, `escondite`, `persecución`, `TV` y `zombies`).
- Metadatos de exportación actualizados a **`1.1.0.0`** (Windows PE / manifiesto XML) y **`1.1.0`** (macOS Universal).
