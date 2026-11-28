# prodrafts2pdf

**Convierte notas de [Pro Drafts](https://prodrafts.app) a PDF y SVG vectoriales, conservando los nombres y la estructura de carpetas que tienes en la app.**

[English](README.md)

Pro Drafts guarda cada nota como un paquete opaco `UUID.prodrafts` (o, si exportas por WebDAV, como un paquete con el
nombre del documento). `prodrafts2pdf` lee ese paquete y reconstruye la nota como un archivo estándar: los trazos del
Apple Pencil se convierten en trazados vectoriales reales (zoom infinito, editables en Illustrator, Affinity o
Inkscape), el PDF de fondo original se conserva intacto y el resultado queda en el mismo árbol de carpetas y con el
mismo nombre que ves en la app.

> **Proyecto no oficial.** Sin afiliación ni respaldo de Pro Drafts ni de su desarrollador. El formato `.prodrafts`
> no está documentado y se ha obtenido por ingeniería inversa a partir de notas reales, así que una actualización de
> la app puede romperlo. La herramienta nunca modifica tus notas, pero guarda igualmente tus propias copias de seguridad.

## Índice

- [Características](#características)
- [Requisitos](#requisitos)
- [Instalación](#instalación)
- [Formas de obtener tus notas](#formas-de-obtener-tus-notas)
- [Inicio rápido](#inicio-rápido)
- [¿Dónde están mis notas?](#dónde-están-mis-notas)
- [Referencia de la línea de comandos](#referencia-de-la-línea-de-comandos)
- [Exportación programada y sincronización con Google Drive](#exportación-programada-y-sincronización-con-google-drive)
- [Cómo funciona](#cómo-funciona)
- [Contenido compatible](#contenido-compatible)
- [Compatibilidad por plataforma](#compatibilidad-por-plataforma)
- [Limitaciones](#limitaciones)
- [Solución de problemas](#solución-de-problemas)
- [Contribuir](#contribuir)
- [Licencia](#licencia)

## Características

- **Salida vectorial.** Los trazos, las formas y el texto son objetos vectoriales, no imágenes. Los PDF conservan el PDF de fondo original de cada página.
- **Dos formatos de salida, elegidos según la nota.** Las notas con fondos de página se convierten en **PDF**. Las notas
  de lienzo infinito (el formato antiguo de Pro Drafts) se convierten en **SVG**.
- **Una nota o toda la biblioteca.** Indica un paquete `.prodrafts`, un `.zip` exportado o la carpeta que contiene todas
  tus notas.
- **Nombres y carpetas reales.** Cruza el UUID de cada nota con la base de datos de la biblioteca de Pro Drafts y recrea
  el árbol de carpetas (`Asignatura A/Ejercicios/Tema 1 - Ejercicios.pdf`) dentro del directorio de salida.
- **Compatible con exportaciones WebDAV.** Las notas exportadas por WebDAV llevan el nombre del documento y no tienen UUID
  en el nombre del archivo, pero incluyen un `prodrafts-backup.json` con el UUID, el nombre y las carpetas. El script lo
  lee, de modo que el árbol se reconstruye incluso sin la base de datos de la biblioteca.
- **Solo lectura sobre tus datos.** Las notas de iCloud únicamente se leen. La base de datos de la biblioteca se copia a un
  directorio temporal antes de consultarla.
- **Exportaciones incrementales.** Una huella del contenido de cada nota permite saltarse las que no han cambiado.
- **Procesos por lotes seguros.** Una nota dañada no detiene el lote, los nombres duplicados no se sobrescriben entre sí y
  el directorio de salida no puede estar dentro de la carpeta de origen.
- **Representación fiel.** Trazos de grosor variable, subrayadores translúcidos, trazos borrados y movidos, imágenes
  (incluido HEIC), cuadros de texto RTF con tablas, formas y líneas, tarjetas de enlace y páginas de papel oscuro.
- **Réplica opcional en Google Drive.** [`sync.sh`](#exportación-programada-y-sincronización-con-google-drive) exporta de forma programada y sincroniza el resultado con rclone.
- **Pocas dependencias.** Tres paquetes instalables con pip; todo lo demás es la biblioteca estándar.

## Requisitos

### Python

Python **3.8 o posterior** (desarrollado y probado con 3.12).

### Paquetes de Python (obligatorios)

| Paquete | Mínimo | Uso |
|---|---|---|
| [`reportlab`](https://pypi.org/project/reportlab/) | 4.0 | Dibujar la capa vectorial y escribir las páginas PDF |
| [`pypdf`](https://pypi.org/project/pypdf/) | 4.0 | Leer los PDF de fondo y combinarlos bajo la capa vectorial |
| [`pillow`](https://pypi.org/project/pillow/) | 10.0 | Cargar y convertir las imágenes incrustadas |

Probado con reportlab 4.4, pypdf 5.9 y Pillow 12.1. El resto de lo que importa el script forma parte de la biblioteca
estándar de Python (`sqlite3`, `plistlib`, `zipfile`, `hashlib`, `json`, ...).

### Opcionales

| Qué | Para qué | Cómo |
|---|---|---|
| [`pillow-heif`](https://pypi.org/project/pillow-heif/) | Decodificar fotos HEIC (imágenes de iPhone) incrustadas en las notas | `python -m pip install pillow-heif` |
| `pdftoppm` (Poppler) | Detectar papel oscuro en PDF de fondo escaneados que no tienen relleno de página. Sin él, ese caso concreto se trata como papel claro | macOS: `brew install poppler` · Debian/Ubuntu: `sudo apt install poppler-utils` · Windows: [compilaciones de Poppler](https://github.com/oschwartz10612/poppler-windows) en el `PATH` |

Si `pillow-heif` no está instalado, las imágenes HEIC se convierten con la primera herramienta del sistema disponible:
`sips` (macOS, incluida), `heif-convert` (`libheif-examples` en Linux), ImageMagick (`magick` / `convert`) o `ffmpeg`.
Si no se encuentra ninguna, esa imagen se omite con un aviso y el resto de la nota se exporta igualmente.

## Instalación

```sh
git clone https://github.com/lluis6/prodrafts2pdf.git
cd prodrafts2pdf

python3 -m venv .venv
source .venv/bin/activate            # Windows (PowerShell): .venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt

# opcional: compatibilidad con HEIC
python -m pip install pillow-heif
```

> No copies un entorno virtual entre equipos. Un `venv` guarda rutas absolutas y paquetes compilados para una
> plataforma concreta (por ejemplo, Pillow), así que no funciona en otro sistema operativo, arquitectura ni ruta.
> Comparte `requirements.txt` y deja que cada equipo cree su propio entorno, como se indica arriba.

En macOS y Linux puedes hacer el script ejecutable y lanzarlo directamente:

```sh
chmod +x prodrafts2pdf.py
./prodrafts2pdf.py --help
```

La primera línea del script usa el `python3` de tu `PATH`, así que activa antes el entorno virtual o no encontrará los
paquetes. Si falta una dependencia, el script lo indica una sola vez, con el comando de instalación exacto para el
intérprete con el que se está ejecutando, en lugar de fallar nota por nota.

## Formas de obtener tus notas

Hay dos formas de alimentar `prodrafts2pdf`. El script y el resultado son los mismos; lo que cambia es de dónde salen las
notas y de dónde se leen sus nombres y carpetas. Elige la que encaje con tu caso.

| | A. Directorio de iCloud (macOS) | B. Exportaciones WebDAV programadas |
|---|---|---|
| Dónde están las notas | La carpeta que macOS publica para la app sincronizada con iCloud | Un servidor WebDAV al que Pro Drafts exporta de forma programada: local (NAS, servidor doméstico, contenedor) o en la nube |
| Nombres de archivo | `<UUID>.prodrafts` | `<nombre del documento>.prodrafts` (un zip) |
| Nombre y carpetas salen de | La base de datos de la biblioteca (`MainDrawBoardFile.sqlite`) | `prodrafts-backup.json` dentro de cada nota (o la base de datos, si la tienes) |
| Necesita un Mac | Sí, con la misma cuenta de iCloud | No: sirve cualquier equipo que pueda leer los archivos exportados |
| Ideal cuando | Tienes un Mac que está siempre sincronizando | Quieres trabajar con un servidor o la nube, o no tienes un Mac donde ejecutar el script |

### Método A: directorio de iCloud en macOS

Con la sincronización de iCloud activada, macOS publica cada nota como un paquete `<UUID>.prodrafts` en
`~/Library/Mobile Documents/iCloud~draft/Documents`. Apunta el script a esa carpeta; lee las notas donde están (solo
lectura) y toma los nombres y las carpetas de la base de datos que Pro Drafts guarda en el mismo Mac.

```sh
python3 prodrafts2pdf.py "$HOME/Library/Mobile Documents/iCloud~draft/Documents" --out-dir "$HOME/PDFs"
```

Ejecútalo a mano o prográmalo en el Mac (`launchd` o `cron`). El terminal o el programador necesita Acceso total al disco,
y las notas deben estar descargadas por completo desde iCloud. Más detalles en [¿Dónde están mis notas?](#dónde-están-mis-notas).

### Método B: exportaciones WebDAV programadas

Configura Pro Drafts para que exporte tus notas a una ubicación WebDAV de forma programada. El destino puede ser un
servidor de tu red o un servicio en la nube compatible con WebDAV. Cada exportación es un zip con el nombre del documento
que contiene un `prodrafts-backup.json` con el UUID, el nombre y las carpetas, así que no hace falta la base de datos.

Ejecuta el script en cualquier equipo que vea los archivos exportados como una carpeta normal: el propio servidor, un
recurso WebDAV montado o una carpeta sincronizada desde el servicio en la nube.

```sh
python3 prodrafts2pdf.py /ruta/a/carpeta/webdav --out-dir /ruta/a/PDFs -r
```

Después, prográmalo (por ejemplo, con una entrada de `cron` o un temporizador de `systemd` poco después de la exportación
de Pro Drafts). Gracias a la huella incremental, las notas que no han cambiado desde la última ejecución se omiten. Más
detalles en [Exportaciones WebDAV](#exportaciones-webdav).
En Linux, [`sync.sh`](#exportación-programada-y-sincronización-con-google-drive) hace esto y además sube el resultado a Google Drive.

### Consejos para ambos métodos

- Usa **un solo origen por cada `--out-dir`**. No alimentes la misma carpeta de salida desde el directorio de iCloud y desde una exportación WebDAV.
- El directorio de salida debe estar fuera de la carpeta de origen.
- Para combinar ambos, usa dos carpetas de salida distintas.

## Inicio rápido

Convertir una nota exportada, eligiendo tú el archivo de salida:

```sh
python3 prodrafts2pdf.py note_prodrafts.zip note.pdf
```

Convertir una nota y dejar que la biblioteca decida el nombre y las carpetas:

```sh
python3 prodrafts2pdf.py 11111111-2222-4333-8444-555555555555_prodrafts.zip --out-dir ~/Desktop/PDFs
# -> ~/Desktop/PDFs/Asignatura A/Ejercicios/Tema 1 - Ejercicios.pdf
```

Exportar **todas** tus notas a la vez (macOS, notas sincronizadas con iCloud):

```sh
python3 prodrafts2pdf.py "$HOME/Library/Mobile Documents/iCloud~draft/Documents" --out-dir "$HOME/Desktop/PDFs"
```

En [¿Dónde están mis notas?](#dónde-están-mis-notas) se explica cómo encontrar esa carpeta y qué cambiar si la tuya es distinta.

Ejemplo de resultado:

```
PDFs/
├── .prodrafts2pdf.json            # huellas para las ejecuciones incrementales
├── Asignatura A/
│   ├── Resumen.svg                # nota de lienzo infinito -> SVG
│   └── Ejercicios/
│       └── Tema 1 - Ejercicios.pdf
├── Asignatura B/
│   └── Prácticas/Práctica 1/Práctica 1 - Vista previa.pdf
└── _sin_biblioteca/               # notas sin nombre en la base de datos ni en prodrafts-backup.json
    └── 99999999-8888-4777-8666-555555555555.pdf
```

Convertir una carpeta de notas exportadas por WebDAV (archivos con el nombre del documento, sin UUID):

```sh
python3 prodrafts2pdf.py ~/webdav-export --out-dir ~/Desktop/PDFs
# Apuntes A.prodrafts        -> ~/Desktop/PDFs/Carpeta A/Apuntes A.svg
# Tema 2 - Resumen.prodrafts -> ~/Desktop/PDFs/Asignatura B/Tema 2 - Resumen.pdf
```

> El UUID de la nota se lee del nombre del archivo o carpeta (`<UUID>.prodrafts`, `<UUID>_prodrafts.zip`) o, si el nombre
> no lo tiene (exportación WebDAV), del `prodrafts-backup.json` que hay dentro del paquete. No renombres las notas cuyo
> nombre sea un UUID antes de convertirlas. Los mensajes de la consola están en español.

## ¿Dónde están mis notas?

La ruta que se pasa como `SRC` para exportarlo todo es la carpeta que contiene un paquete por nota: `<UUID>.prodrafts`
(iCloud o exportación normal) o `<nombre del documento>.prodrafts` (exportación WebDAV, ver [más abajo](#exportaciones-webdav)).

**macOS con sincronización de iCloud (el caso habitual):**

```
~/Library/Mobile Documents/iCloud~draft/Documents
```

Contiene entradas como `AAAAAAAA-BBBB-4CCC-8DDD-EEEEEEEEEEEE.prodrafts`, una por nota. Para comprobarlo, abre Terminal y ejecuta:

```sh
ls "$HOME/Library/Mobile Documents/iCloud~draft/Documents" | head
```

o, en el Finder, pulsa `Shift + Cmd + G` y pega la ruta. Después, expórtalo todo:

```sh
python3 prodrafts2pdf.py "$HOME/Library/Mobile Documents/iCloud~draft/Documents" --out-dir "$HOME/Desktop/PDFs"
```

Notas:

- Escribe la ruta **entre comillas dobles**: `Mobile Documents` contiene un espacio. Usa `"$HOME/..."` en lugar de `~/...`,
  porque `~` no se expande entre comillas.
- Elige un `--out-dir` **fuera** de esa carpeta (el script lo rechaza en caso contrario), como `~/Desktop/PDFs`.
- Si algunas notas no se han descargado por completo desde iCloud, pueden aparecer como fallidas. Abre la carpeta en el
  Finder, deja que iCloud termine y vuelve a ejecutar el comando; las notas ya exportadas se omiten.
- Si tus notas están en otro sitio (una copia en otro disco, exportaciones de otro dispositivo), indica esa carpeta.
  Sirve cualquier carpeta que contenga directamente paquetes `.prodrafts` o exportaciones `.zip`.

**Base de datos de la biblioteca** (nombres y carpetas), usada automáticamente en macOS:

```
~/Library/Containers/emmo.prodrafts/Data/Library/Application Support/Prodrafts/MainDrawBoardFile.sqlite
```

En otro equipo, copia ese archivo (y sus acompañantes `-wal` y `-shm`) y añade `--db /ruta/a/MainDrawBoardFile.sqlite`.

### Exportaciones WebDAV

Pro Drafts también puede exportar notas por WebDAV. Esos archivos se diferencian de la exportación normal:

| | Exportación normal / iCloud | Exportación WebDAV |
|---|---|---|
| Nombre del archivo | `<UUID>.prodrafts` o `<UUID>.prodrafts.zip` | El nombre del documento, p. ej. `Tema 2 - Resumen.prodrafts` |
| Formato | Carpeta o `.zip` | Un archivo zip con extensión `.prodrafts` |
| Archivo adicional dentro | ninguno | `prodrafts-backup.json` |
| Nombre y carpetas salen de | Base de datos de la biblioteca | La base de datos si contiene la nota; si no, `prodrafts-backup.json` |

`prodrafts-backup.json` tiene este aspecto (se omite la entrada `files`, con el tamaño y el SHA-256 de cada archivo):

```json
{"format": "com.emmo.prodrafts.document-backup", "version": 1,
 "uuid": "1B2C3D4E-5F60-4A7B-8C9D-0E1F2A3B4C5D", "name": "Tema 2 - Resumen",
 "folders": ["Asignatura B"], "noteType": 2,
 "createdAt": "2026-11-25T17:45:07Z", "modifiedAt": 1793634905.853619}
```

El uso es el mismo de antes: indica la carpeta (usa `-r` si WebDAV ha dejado subcarpetas) o un solo archivo. No hace
falta `--db` salvo que quieras los nombres actuales de la biblioteca (por ejemplo, si renombraste una nota después de exportarla).

## Referencia de la línea de comandos

```
prodrafts2pdf.py SRC [OUT] [--out-dir DIR] [--db FILE] [--force] [--skip-existing]
                     [--width F] [--canvas-scale F] [--hide-masked] [-r]
```

| Argumento | Descripción |
|---|---|
| `SRC` | Una carpeta o archivo `.prodrafts`, una exportación `.zip` o una carpeta que contenga varios (modo por lotes). Añade `-r` / `--recursive` para buscar también en las subcarpetas. |
| `OUT` | Archivo de salida (`.pdf`, o `.svg` para notas de lienzo infinito). Si se omite, el nombre y las carpetas salen de la biblioteca. Siempre exporta. No se permite en modo por lotes (usa `--out-dir`). |
| `--out-dir DIR` | Raíz del árbol generado cuando se omite `OUT`. Por defecto, el directorio actual. En modo por lotes no puede estar dentro de `SRC` ni contenerlo. |
| `--db FILE` | Base de datos de la biblioteca de Pro Drafts (`MainDrawBoardFile.sqlite`). Por defecto, la ruta del contenedor de la app en macOS. |
| `--force` | Vuelve a exportar aunque la nota no haya cambiado. |
| `--skip-existing` | Modo por lotes: omite cualquier nota cuyo archivo de salida ya exista, haya cambiado o no. |
| `--width F` | Factor de grosor de los trazos (por defecto `0.55`, calibrado con las miniaturas de las propias notas). |
| `--canvas-scale F` | Escala de lienzo a página (por defecto `0.5`). |
| `--hide-masked` | Oculta por completo cualquier trazo con un rango de edición, en lugar de quitar solo los segmentos borrados. |

## Exportación programada y sincronización con Google Drive

`sync.sh` es un asistente opcional para servidores Linux. Convierte tus notas y después replica los archivos exportados
en Google Drive con [rclone](https://rclone.org). Solo lo necesitas para ese flujo de trabajo; `prodrafts2pdf.py`
funciona por sí solo.

```
 ORIGEN (INPUT_DIR) ──► prodrafts2pdf.py ──► OUTPUT_DIR ──► rclone sync ──► Drive (GDRIVE_DEST)
                              │                                  │
                          export.log                         gdrive.log
```

> **Atención:** `rclone sync` deja el destino idéntico a `OUTPUT_DIR`. Los archivos del destino que no existan en
> `OUTPUT_DIR` **se borran**. Usa una carpeta de Drive dedicada a esta exportación.

### Archivos

| Archivo | En Git | Función |
|---|---|---|
| `sync.sh` | Sí | Ejecuta la exportación y después la sincronización |
| `.env.example` | Sí | Plantilla de configuración con valores de ejemplo |
| `.env` | **No** | Tu propia configuración |
| `.gitignore` | Sí | Deja `.env`, `.venv/`, los registros y `__pycache__/` fuera de Git |
| `export.log`, `gdrive.log` | No | Se crean al ejecutar el script |

### Requisitos adicionales

- Bash 4.2 o posterior (el que incluye macOS, 3.2, es demasiado antiguo)
- `flock` (paquete `util-linux`), usado al programarlo con cron
- `rclone` con un remoto de Google Drive
- El entorno virtual descrito en [Instalación](#instalación)

### 1. Configurar rclone

Instala rclone siguiendo su [guía de instalación](https://rclone.org/install/) y crea un remoto con el mismo usuario que
ejecutará el script:

```sh
rclone config          # nuevo remoto, por ejemplo "gdrive", de tipo "drive"
rclone lsd gdrive:     # comprueba que funciona
```

- Usa [tu propio ID de cliente de Google](https://rclone.org/drive/#making-your-own-client-id). El compartido de rclone
  se está retirando durante 2026.
- Publica la app de OAuth en Google Cloud. Mientras siga en modo de *prueba*, la autorización caduca a los 7 días y las
  ejecuciones programadas empiezan a fallar.
- En un servidor sin navegador, consulta la [configuración remota](https://rclone.org/remote_setup/) de rclone.
- `rclone.conf` contiene el token de acceso. Mantenlo en privado y nunca lo subas al repositorio.

### 2. Configurar `.env`

```sh
cp .env.example .env
chmod 600 .env
nano .env
```

Ejemplo:

```sh
INPUT_DIR="/srv/notes/webdav-export/"
OUTPUT_DIR="/srv/notes/pdf/"
GDRIVE_DEST="gdrive:NotesPDF"
```

| Variable | Obligatoria | Valor por defecto | Descripción |
|---|---|---|---|
| `INPUT_DIR` | Sí | | Carpeta con las notas que se convierten. Se busca de forma recursiva |
| `OUTPUT_DIR` | Sí | | Donde se escriben los PDF y SVG. Es la carpeta que se sincroniza. Debe estar fuera de `INPUT_DIR` |
| `GDRIVE_DEST` | Sí | | Destino de rclone, con el formato `remoto:carpeta` |
| `PYTHON_BIN` | No | `.venv/bin/python3` junto al script | Intérprete de Python con las dependencias instaladas |
| `RCLONE_BIN` | No | `/usr/bin/rclone` | Ruta de rclone (compruébala con `command -v rclone`) |
| `LOG_DIR` | No | La carpeta del script | Donde se escriben los registros. Se crea si no existe |
| `MAX_DELETE` | No | `50` | Número máximo de borrados permitidos en una ejecución |

Bash lee el archivo `.env`, así que usa `NOMBRE="valor"` sin espacios alrededor de `=`. Pon las rutas entre comillas: así
los espacios y caracteres como `#` no dan problemas. Como el archivo se ejecuta como código de shell, usa solo uno en el
que confíes.

Para guardar la configuración en otro sitio, o para tener varias, define `ENV_FILE`:

```sh
ENV_FILE=/ruta/a/otro.env ./sync.sh
```

### 3. Probarlo

Primero, simula la sincronización. `--dry-run` muestra qué se copiaría y borraría sin cambiar nada (necesita que
`OUTPUT_DIR` ya contenga los archivos exportados):

```sh
rclone sync "/srv/notes/pdf/" "gdrive:NotesPDF" --exclude ".*" --exclude ".*/**" --dry-run
```

Después, ejecuta el script completo. Esta ejecución es real:

```sh
chmod +x sync.sh
./sync.sh; echo "exit=$?"
```

`exit=0` significa que los dos pasos han ido bien. Para comparar ambos lados a continuación:

```sh
rclone check "/srv/notes/pdf/" "gdrive:NotesPDF" --exclude ".*" --exclude ".*/**"
```

### 4. Programarlo

Abre tu crontab con `crontab -e` (sin `sudo`) y añade una línea. Esta se ejecuta cada 15 minutos:

```cron
*/15 * * * * /usr/bin/flock -n /tmp/prodrafts2pdf.lock $HOME/prodrafts2pdf/sync.sh
```

Ajusta la ruta si has clonado el repositorio en otro sitio. `flock -n` se salta una ejecución si la anterior sigue
activa. Para forzar una ejecución a mano con el mismo bloqueo:

```sh
/usr/bin/flock -n /tmp/prodrafts2pdf.lock ./sync.sh; echo "exit=$?"
```

### Registros

`export.log` separa cada ejecución, añade fecha, hora y sangría a cada línea y termina con el código de salida:

```
========== Ejecución: 2026-01-15 10:00:00 ==========
    [2026-01-15 10:00:02] (salida del conversor)
---------- Fin: 2026-01-15 10:00:08 (exit=0) ----------
```

`gdrive.log` contiene los mensajes de rclone, con sus propias marcas de tiempo, entre las líneas `=== Inicio` y
`=== Fin`. Una ejecución sin la línea final `=== Fin` ha fallado o sigue en curso.

Los errores de configuración (falta `.env` o una variable) se muestran en el terminal, no en estos archivos. Los
registros no se rotan; usa `logrotate` o vacíalos de vez en cuando.

### Decisiones de diseño

| Decisión | Por qué |
|---|---|
| La configuración está en `.env` | El script se puede publicar y actualizar con `git pull` sin exponer ni sobrescribir rutas personales |
| Un script en lugar de dos entradas de cron | La sincronización empieza solo cuando la exportación ha terminado, dure lo que dure |
| Parar al primer error (`set -euo pipefail`) | Si el conversor termina con error, no se sincroniza nada |
| Las variables obligatorias se comprueban primero | Una ruta vacía falla con un mensaje claro antes de ejecutar nada |
| `rclone sync` en lugar de `copy` | Drive se mantiene como réplica: se suben los archivos nuevos y modificados y se borran los eliminados |
| Se excluyen los archivos y carpetas que empiezan por `.` | Los archivos ocultos, incluido el de huellas `.prodrafts2pdf.json`, son datos locales. Los excluidos que ya estén en Drive no se tocan |
| `--max-delete` | Limita el daño si la carpeta de salida se vacía por error. No protege una carpeta con menos archivos que el límite |
| `flock` en cron | Evita ejecuciones solapadas |
| Registros separados y con fecha | Permiten ver de un vistazo qué paso falló y en qué ejecución |
| Rutas de los programas configurables | cron se ejecuta con un entorno mínimo y no activa el entorno virtual |

La sincronización es en un solo sentido. Los cambios hechos directamente en la carpeta de Drive se sobrescriben o se
borran en la siguiente ejecución.

### Problemas de sincronización

| Mensaje / síntoma | Causa y solución |
|---|---|
| `flock: failed to execute ...` (`exit=69`) | No se ha podido iniciar el script. Comprueba la ruta y las dos filas siguientes |
| `Permission denied` | Ejecuta `chmod +x sync.sh`. Para guardar el permiso en Git: `git update-index --chmod=+x sync.sh` |
| `No such file or directory` aunque el archivo existe | Saltos de línea de Windows. Ejecuta `sed -i 's/\r$//' sync.sh .env` |
| `exit=1` sin ningún mensaje al usar `flock` | Otra ejecución tiene el bloqueo. Compruébalo con `pgrep -af sync.sh` |
| `no existe .../.env` | Créalo a partir de `.env.example` |
| `Falta ... en .env` | Falta una variable obligatoria o está vacía |
| `export.log` termina con un `exit` distinto de cero | La exportación ha fallado y no se ha sincronizado nada. Lee las líneas anteriores |
| Error de autorización de rclone | Ejecuta `rclone config reconnect gdrive:` (usa el nombre de tu remoto) |
| rclone se detiene por el límite de borrados | Revisa los cambios con `--dry-run`. Si son intencionados, sube `MAX_DELETE` |
| `git pull` se niega a sobrescribir `sync.sh` | Revisa `git diff sync.sh`. Para descartar los cambios locales: `git checkout sync.sh` |

Para ver cada comando que ejecuta el script: `bash -x ./sync.sh`. Para saber si cron lo ha lanzado:
`journalctl -u cron --since "20 minutes ago"`.

## Cómo funciona

```
 paquete .prodrafts ──► analiza páginas, trazos, formas, texto, imágenes
        │                                   │
        │                                   ▼
        │                    aplica borrados / movimientos, detecta papel oscuro
        │                                   │
        ▼                                   ▼
 base de datos de la ──► nombre +       dibujo vectorial ──► PDF (fondo de página + capa vectorial)
 biblioteca (copia de    ruta de                            └► SVG (lienzo infinito)
 solo lectura)           carpetas
```

1. **Abrir el paquete.** Un `.zip` (o un archivo `.prodrafts` de WebDAV, que es un zip) se extrae a un directorio
   temporal; una carpeta se lee donde está. El formato se detecta por sus archivos (ver [Contenido compatible](#contenido-compatible)).
2. **Analizar el dibujo.** El archivo binario de dibujo se decodifica en trazos con sus puntos, grosores y colores.
   Se aplican los registros de trazos borrados y movidos para que la página se vea como en la app.
3. **Leer los elementos.** Las formas, cuadros de texto, imágenes y tarjetas de enlace salen de la base de datos SQLite
   de la nota (`ZDRAFTBOARDITEM`), con su marco, rotación y opacidad.
4. **Detectar el papel.** Las páginas oscuras se convierten en papel blanco invirtiendo los tonos neutros; los colores se conservan.
5. **Dibujar.** Todo se dibuja a través de una única capa de dibujo, que escribe en un lienzo PDF de reportlab o en un
   lienzo SVG con las mismas llamadas, de modo que ambas salidas coinciden. Las páginas PDF se combinan sobre la página
   de fondo original con pypdf.
6. **Resolver nombre y carpetas.** Primero se busca el UUID: en el nombre del archivo o, si no lo tiene (WebDAV), en el
   campo `uuid` del `prodrafts-backup.json` del paquete. Después se consulta en la base de datos de la biblioteca
   (`ZBOARDFILE`: `ZNAME`, `ZUUID`, `ZFATHERFILE`) y se siguen los padres hasta la primera carpeta. La base de datos, con
   sus archivos `-wal` y `-shm`, se copia antes a un directorio temporal, una vez por ejecución. Si la nota no está en la
   base de datos, se usan `name` y `folders` de `prodrafts-backup.json` (`folders` se lee de la más externa a la más
   interna). Solo si ninguna fuente conoce la nota va a `_sin_biblioteca/`.
7. **Omitir lo que no ha cambiado.** Se guarda una huella SHA-1 (contenido de la nota, opciones de representación y el
   propio script) en `.prodrafts2pdf.json` dentro de `--out-dir`, escrito después de cada nota para que las ejecuciones
   interrumpidas continúen. En los archivos zip, la huella se calcula a partir de los archivos que contiene, no del zip,
   e ignora `prodrafts-backup.json` (su `createdAt` cambia en cada exportación), `search/` y `.DS_Store`. Por tanto,
   volver a exportar por WebDAV una nota sin cambios no la regenera.

### Dónde está la biblioteca

En macOS, la base de datos es:

```
~/Library/Containers/emmo.prodrafts/Data/Library/Application Support/Prodrafts/MainDrawBoardFile.sqlite
```

Para leerla puede ser necesario conceder a tu terminal **Acceso total al disco** (Ajustes del Sistema → Privacidad y
seguridad). Las exportaciones normales no guardan el nombre ni las carpetas dentro del paquete `.prodrafts`, y por eso se
necesita esta base de datos. Las exportaciones WebDAV sí lo hacen (en `prodrafts-backup.json`), así que funcionan sin
ella. Si ninguna fuente tiene la nota, el script avisa y usa el UUID como nombre de archivo, dentro de `_sin_biblioteca/`.

Los caracteres no válidos en nombres de archivo (`/`, `:`) se sustituyen por `-`. Los nombres duplicados en una misma
carpeta reciben un sufijo ` (2)`, ` (3)`, sin distinguir mayúsculas y minúsculas, como hace macOS.

## Contenido compatible

**Formato actual** (páginas con fondos PDF):

```
<UUID>.prodrafts/
├── meta.plist
├── pageIndex.plist                 orden de las páginas y PDF de fondo de cada una
├── drawings/*.com.apple.drawing    trazos de cada página
├── attachments/                    PDF de fondo, imágenes (PNG, HEIC, ...)
├── note.database.sqlite            formas, texto RTF, imágenes colocadas
├── thumbnail.jpeg
├── prodrafts-backup.json           solo en exportaciones WebDAV: uuid, nombre, carpetas
└── search/
```

**Formato antiguo** (lienzo infinito de una sola página): `draw.data`, `draft.database.sqlite`, `draft.data.model` y `File/`.
Las exportaciones WebDAV de este formato también incluyen `prodrafts-backup.json`.
No hay página de fondo, así que la página se ajusta al contorno del contenido más un margen y se exporta como SVG.

| Contenido | Compatibilidad |
|---|---|
| Trazos del lápiz | Vectoriales, de grosor variable, subrayadores translúcidos |
| Borrador y trazos movidos | Se quitan los segmentos borrados y los trazos movidos se dibujan en su sitio |
| PDF de fondo | Se conservan como fondo de página |
| Imágenes | PNG, JPEG, HEIC, con posición, rotación y opacidad |
| Cuadros de texto | RTF como texto real, tablas incluidas |
| Formas y líneas | Rellenos, bordes, líneas discontinuas, esquinas redondeadas |
| Tarjetas de enlace | Se dibujan como una tarjeta con título y dominio |
| Papel oscuro | Se convierte en papel blanco invirtiendo los tonos neutros |

La salida SVG usa coordenadas del tamaño de la página para los trazados (no las enormes coordenadas originales del lienzo,
que pierden precisión en algunos visores), aplica una matriz al texto y las imágenes e incluye un rectángulo blanco con
`id="fondo"` que puedes borrar para obtener un fondo transparente. El texto usa Helvetica/Arial de las fuentes del sistema
del visor.

## Compatibilidad por plataforma

| | macOS | Linux | Windows |
|---|---|---|---|
| Script y paquetes de Python | Probado | Probado | Sin probar; debería funcionar (Python puro + paquetes precompilados) |
| Búsqueda de nombres y carpetas | Automática (ruta por defecto) | Copia `MainDrawBoardFile.sqlite` (y `-wal`, `-shm`) desde un Mac y pasa `--db`. No hace falta con exportaciones WebDAV | Igual que en Linux |
| Obtención de las notas | iCloud Drive: `~/Library/Mobile Documents/iCloud~draft/Documents`, o una exportación WebDAV | Cópialas desde un Mac o usa una exportación WebDAV | Cópialas desde un Mac o usa una exportación WebDAV |

La biblioteca solo existe en los dispositivos Apple donde se ejecuta Pro Drafts, así que en otros sistemas tienes que
traer las notas y la base de datos desde un Mac, o usar exportaciones WebDAV, que llevan su propio nombre y carpetas.

## Limitaciones

- Formato no oficial obtenido por ingeniería inversa; las actualizaciones de la app pueden romperlo.
- El grosor de los trazos y la escala del lienzo están calibrados con notas concretas. Si los trazos se ven más finos o
  gruesos que en la app, ajusta `--width` y `--canvas-scale`.
- Algunas funciones de la app (por ejemplo, ciertos tipos de forma o los mapas mentales) pueden no ser compatibles. Abre una incidencia con una nota de ejemplo.
- Un paquete sin `pageIndex.plist` ni `draw.data` (por ejemplo, sin descargar por completo desde iCloud) no se puede convertir y se notifica como fallo.
- Mover o renombrar una nota en la app genera una nueva ruta de salida; el archivo anterior no se borra.
- En las exportaciones WebDAV, el nombre y las carpetas son los del momento de la exportación, salvo que la base de datos diga otra cosa.
  Las notas borradas en la app solo se detectan mediante la base de datos, porque `prodrafts-backup.json` no tiene ese indicador.
- Se supone que el orden de `folders` en `prodrafts-backup.json` va de la carpeta más externa a la más interna. Solo se ha
  comprobado con carpetas de un nivel; si las carpetas anidadas salen invertidas, abre una incidencia.
- Los mensajes de la consola y algunos nombres de salida (`_sin_biblioteca`, el id `fondo` del SVG) están en español.

## Solución de problemas

| Mensaje / síntoma | Causa y solución |
|---|---|
| `Faltan dependencias para ...` | Falta un paquete obligatorio en el Python que ejecuta el script. Ejecuta el comando `pip install` que se muestra o activa tu entorno virtual. |
| `no encuentro la nota en la biblioteca ... ni prodrafts-backup.json` | Ni la base de datos ni la propia nota conocen su nombre. Pasa `--db` o vuelve a exportarla por WebDAV. En los archivos con nombre UUID, mantén el UUID en el nombre. |
| Las notas de WebDAV acaban en `_sin_biblioteca/` | El paquete no tiene `prodrafts-backup.json` (exportación antigua). Pasa `--db` y mantén el UUID en el nombre del archivo. |
| `Operation not permitted` (macOS) | Concede a tu terminal Acceso total al disco. |
| `No encuentro pageIndex.plist ni draw.data` | La carpeta no es una nota completa (por ejemplo, sin descargar del todo desde iCloud). |
| Se vuelve a exportar todo cada vez | La huella ha cambiado: han cambiado el script, las opciones de representación o la nota. Comprueba que `.prodrafts2pdf.json` está en `--out-dir`. |
| Faltan imágenes HEIC | Instala `pillow-heif` o asegúrate de que `sips`, `heif-convert`, ImageMagick o `ffmpeg` están disponibles. |

Para los errores de `sync.sh`, consulta [Problemas de sincronización](#problemas-de-sincronización).

## Contribuir

Se aceptan incidencias y *pull requests*. Al informar de un problema de representación, una pequeña nota de ejemplo (o su
exportación zip) y una captura de cómo se ve en Pro Drafts ayudan mucho a reproducirlo. Elimina antes cualquier contenido
personal.

## Licencia

Añade aquí tu licencia (por ejemplo, MIT) e incluye un archivo `LICENSE` en el repositorio.
