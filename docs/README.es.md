<h1 align="center">Pomemo Notch</h1>

<p align="center"><strong>Un temporizador Pomodoro y un bloc de notas junto a la cámara de tu Mac.</strong></p>

<p align="center">
  <a href="../README.md">English</a> · <a href="README.ja.md">日本語</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.ko.md">한국어</a> · <strong>Español</strong>
</p>

<p align="center"><img src="kitty.png" width="336" alt="Pomemo Notch"></p>

**Versión del código fuente** · Haz clic en el gato del Dock para abrir el panel. En Ajustes puedes escribir los minutos de concentración y descanso (1–99), elegir entre la muesca y la barra de menús y cambiar el tema, el idioma (inglés o japonés) y el atajo. ■ detiene la sesión y vuelve al inicio de concentración.

<p align="center"><img src="settings.png" width="652" alt="Pomemo Notch · Settings"></p>

### DMG · v0.3.0

<p align="center">
  <a href="https://github.com/yootaki/pomemo-notch/releases/download/v0.3.0/Pomemo-Notch-0.3.0-universal-unnotarized.dmg"><strong>↓ Descargar para Mac · DMG</strong></a> &nbsp;·&nbsp; <a href="https://github.com/yootaki/pomemo-notch/releases/tag/v0.3.0">v0.3.0</a><br>
  <sub>macOS 14+ &nbsp;·&nbsp; Apple silicon &amp; Intel &nbsp;·&nbsp; Sin notarización de Apple</sub>
</p>

Al iniciar **25 minutos de concentración**, verás una carita rosa a la izquierda de la cámara y la cuenta atrás a la derecha. Si se te ocurre algo, abre el panel, anótalo y pulsa <kbd>Esc</kbd> para volver al trabajo. El tiempo sigue corriendo. Empieza tu **descanso de 5 minutos** cuando quieras.

En los Mac sin muesca, el temporizador aparece centrado en la parte superior de la pantalla. La interfaz está en japonés.

<details>
<summary>Ver las capturas por separado</summary>

| Concentración | Descanso |
| :---: | :---: |
| <img src="panel.png" width="336" alt="Concentración · 25:00"> | <img src="break.png" width="336" alt="Descanso · 05:00"> |
| <img src="timer.png" width="296" alt="Concentración · 18:34"> | <img src="break-timer.png" width="296" alt="Descanso · 03:23"> |

</details>

## Instalar desde el DMG

Abre el DMG, arrastra **Pomemo Notch** a **Aplicaciones** y abre la app desde esa carpeta. El temporizador aparecerá en la barra de menús.

> **Sin notarización de Apple**<br>
> macOS puede bloquear el primer inicio. Esta versión lleva una firma ad hoc y carece de firma de Developer ID y de notarización de Apple. Si aparece un aviso, consulta la [guía de Apple](https://support.apple.com/es-es/102445) antes de abrirla.

<details>
<summary>Verificar la descarga</summary>

Guarda el [archivo SHA-256](https://github.com/yootaki/pomemo-notch/releases/download/v0.3.0/Pomemo-Notch-0.3.0-universal-unnotarized.dmg.sha256) junto al DMG y ejecuta este comando en esa carpeta. El resultado debe ser `OK`. Si la verificación falla, elimina la descarga.

```sh
shasum -a 256 -c Pomemo-Notch-0.3.0-universal-unnotarized.dmg.sha256
```

</details>

## Compilar desde el código fuente

Necesitas **macOS 14 o posterior** y Xcode o las herramientas de línea de comandos con Swift 5.9 o posterior. Si aún no las tienes, ejecuta `xcode-select --install`. La app no tiene dependencias externas.

```sh
git clone https://github.com/yootaki/pomemo-notch.git
cd pomemo-notch
bash build.sh
open "build/Pomemo Notch.app"
```

Elige tema, blanco o negro para el Dock. Las notificaciones adjuntan el gato elegido. macOS controla el icono del remitente y la visibilidad de la imagen. Para fijar el icono actual en Finder, vuelve a compilar con este comando.

```sh
export POMEMO_ICON=current
bash build.sh
```

Cuando aparezca `Pomodoro checks passed`, la compilación y las pruebas habrán terminado. El script aplica una firma ad hoc para usar la app en tu Mac. Si quieres conservarla, ciérrala y muévela de `build/` a Aplicaciones.

## Cómo se usa

Haz clic en el icono de Pomemo Notch en la barra de menús o pulsa <kbd>⌃</kbd> + <kbd>⌥</kbd> + <kbd>⇧</kbd> + <kbd>⌘</kbd> + <kbd>P</kbd> para abrir o cerrar el panel.

| Control | Acción |
| --- | --- |
| **開始** | Inicia el intervalo actual. Tú decides cuándo empezar cada sesión o descanso. |
| **一時停止** / **再開** | Pausa o reanuda la cuenta atrás. |
| ↺ | Restablece la duración del intervalo actual. |
| **一時メモ** | Escribe una nota. Se guarda automáticamente. Vacía el campo para borrarla. |
| **Pomemo Notchを終了** | Haz clic derecho en el icono de la barra de menús y elige esta opción para salir. |

## Notificaciones y privacidad

La primera vez que inicies el temporizador, macOS pedirá permiso para mostrar notificaciones. Si la app está abierta, te avisará al final de cada intervalo mediante una notificación local o un sonido del sistema si las notificaciones no están disponibles. La nota nunca aparece en los avisos.

La app guarda la nota y el estado del temporizador en `UserDefaults` en tu Mac y no envía datos a la red. La nota reaparece al abrir la app. Evita guardar contraseñas o claves de API. Si el intervalo terminó con la app cerrada, el siguiente quedará a la espera.

<details>
<summary><strong>Desarrollo, pruebas y solución de problemas</strong></summary>

[main.swift](../main.swift) contiene el temporizador, la interfaz y las pruebas. [FaceFrames.swift](../FaceFrames.swift) carga los fotogramas del gato. Durante la compilación se verifica la firma y se prueban las pausas, la reanudación, la restauración del estado, los cambios de intervalo y la posición del temporizador con y sin muesca. Puedes repetir las pruebas con este comando.

```sh
"build/Pomemo Notch.app/Contents/MacOS/PomemoNotch" --self-test
```

Si la sincronización de una carpeta provoca errores de firma, usa un directorio temporal.

```sh
out="$(mktemp -d)"
BUILD_DIR="$out" bash build.sh
open "$out/Pomemo Notch.app"
```

Al [informar de un problema](https://github.com/yootaki/pomemo-notch/issues), indica tu versión de macOS, si tu pantalla tiene muesca y los pasos para reproducirlo. Oculta los datos personales de las notas y notificaciones antes de compartir capturas.

</details>

---

[Licencia MIT](../LICENSE) · © 2026 yootaki
